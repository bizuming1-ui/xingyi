import { DocClient } from "./doc";
import type { Op } from "./ot";
import type { Pipe } from "./pipe";
import { AGENT_CFG0 } from "./protocol";
import type {
  AgentCfg,
  AgentEntry,
  ChatMsg,
  FileSnap,
  ICEServer,
  LogEntry,
  Msg,
  RoomInfo,
  RoomUser,
  RunEntry,
  TransportKind,
} from "./protocol";
import { createSimDesktop } from "./simdesktop";
import { readStats, type SessionStats, type StatsCursor } from "./stats";
import { Store, uid } from "./store";
import { getSettings, type Settings } from "./settings";
import { iceFor, rtcConfig } from "./ice";
import { startFrameEncoder } from "./framerelay";
import { onTick } from "./ticker";

/** connectionState with a fallback for browsers that only expose iceConnectionState */
export const connState = (pc: RTCPeerConnection): RTCPeerConnectionState =>
  (pc.connectionState as RTCPeerConnectionState | undefined) ??
  ({ new: "new", checking: "connecting", connected: "connected", completed: "connected", failed: "failed", disconnected: "disconnected", closed: "closed" } as Record<string, RTCPeerConnectionState>)[pc.iceConnectionState] ??
  "new";

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** latest fallback picture received from one sharer */
export interface FrameInfo {
  from: string;
  src: string;
  w: number;
  h: number;
  n: number;
  ts: number;
  /** measured frames per second */
  fps: number;
  kb: number;
}

export interface RemoteStream {
  sid: string;
  peer: string;
  stream: MediaStream;
}

export interface SessionInfo {
  sid: string;
  role: "host" | "client";
  peer: string;
  conn: RTCPeerConnectionState;
  ice: RTCIceConnectionState;
  since: number;
  stats?: SessionStats;
}

export interface ClientState {
  status: "connecting" | "connected" | "closed";
  reason?: string;
  /** progress note while (re)connecting */
  note?: string;
  /** lane of the control pipe: direct WebRTC, broker fallback, none yet (relay transport only) */
  lane?: "rtc" | "broker" | "none";
  /** media-session recovery state, shown while a stream is not flowing yet */
  recovery?: { attempt: number; level: number; why: string; at: number };
  transport: TransportKind;
  room?: RoomInfo;
  me?: RoomUser;
  files: { id: string; name: string }[];
  chat: ChatMsg[];
  runs: RunEntry[];
  /** computer-use chat (shared by the whole room) */
  agent: AgentEntry[];
  agentCfg: AgentCfg;
  localStream?: MediaStream;
  sharingSource?: "screen" | "sim";
  remote: RemoteStream[];
  sessions: SessionInfo[];
  toast?: { id: number; text: string };
  /** viewer side: we asked the sharer for the low-frame-rate fallback picture */
  fbWant: boolean;
  /** sharer side: how many viewers currently rely on the fallback picture */
  fbViewers: number;
}

export interface RemoteCursor {
  user: string;
  file: string;
  anchor: number;
  head: number;
}

interface Sess {
  pc: RTCPeerConnection;
  role: "host" | "client";
  peer: string;
  pending: RTCIceCandidateInit[];
  remoteSet: boolean;
  stopTick?: () => void;
  cursor?: StatsCursor;
  level: number;
  startedAt: number;
  connectedAt: number;
  disconnectedAt: number;
  restarted: boolean;
  gaveUp: boolean;
  statsBusy: boolean;
}

const rtcCodecPref = (v: string): { mimeType: string; sdpFmtpLine?: string } | undefined => {
  if (!v || v === "DEFAULT") return undefined;
  if (v === "BEST_QUALITY") return { mimeType: "video/VP9", sdpFmtpLine: "profile-id=2" };
  const [mimeType, sdpFmtpLine] = v.split(";");
  return { mimeType, sdpFmtpLine: sdpFmtpLine || undefined };
};

export class RoomClient {
  store = new Store<ClientState>({
    status: "connecting",
    transport: "loopback",
    files: [],
    chat: [],
    runs: [],
    agent: [],
    agentCfg: AGENT_CFG0,
    remote: [],
    sessions: [],
    fbWant: false,
    fbViewers: 0,
  });
  logs = new Store<LogEntry[]>([]);
  /** fallback pictures by sharer id (separate store: it changes every frame) */
  frames = new Store<Record<string, FrameInfo>>({});
  docs = new Map<string, DocClient>();
  cursors = new Map<string, RemoteCursor>();
  private cursorSubs = new Set<() => void>();
  private pipe: Pipe | null = null;
  private sess = new Map<string, Sess>();
  private stopSim?: () => void;
  private logId = 0;
  private toastId = 0;
  private cursorTimer: ReturnType<typeof setTimeout> | null = null;
  private lastCursor = "";
  private closedReason?: string;
  private first = true;
  private leaving = false;
  private reconnecting = false;
  private joinInfo?: { id: string; password?: string };
  private unsubInfo?: () => void;
  private retries = new Map<string, number>();
  private stash = new Map<string, Msg[]>();
  private stopEnc?: () => void;
  private fbPace = 1200;
  private fbForced = false;
  private fbBad = 0;
  private fbGood = 0;
  private stopFbWatch?: () => void;
  /** set by the session: builds a fresh pipe to the room owner (guests only) */
  reconnector?: () => Promise<Pipe>;

  constructor(private getCfg: () => Settings = getSettings) {
    this.stopFbWatch = onTick(() => this.fbWatch());
  }

  get state() {
    return this.store.get();
  }

  /* ---------------- connection ---------------- */
  connect(pipe: Pipe, join?: { id: string; password?: string }) {
    this.pipe = pipe;
    this.first = true;
    if (join) this.joinInfo = join;
    this.unsubInfo?.();
    this.unsubInfo = undefined;
    this.store.patch({ transport: pipe.kind, status: "connecting", lane: pipe.info?.get().lane });
    if (pipe.info) {
      const info = pipe.info;
      this.unsubInfo = info.subscribe(() => this.store.patch({ lane: info.get().lane }));
    }
    pipe.onmessage = (m) => this.receive(m);
    pipe.onclose = (reason) => {
      if (this.pipe === pipe) this.onClose(reason);
    };
    if (join) this.send("join", { ...join, username: this.getCfg().name });
  }

  leave() {
    this.leaving = true;
    this.pipe?.close("You left the room");
    this.onClose("You left the room");
  }

  /** Lost the owner unexpectedly: rebuild the pipe and re-join instead of giving up. */
  private async reconnectLoop(reason: string) {
    this.reconnecting = true;
    this.stopLocal(true);
    [...this.sess.keys()].forEach((s) => this.closeSession(s));
    this.unsubInfo?.();
    this.unsubInfo = undefined;
    this.pipe = null;
    this.fbForced = false;
    this.fbBad = this.fbGood = 0;
    this.frames.set({});
    this.store.patch({ fbWant: false, fbViewers: 0 });
    this.logSys("reconnect", reason);
    for (let i = 1; i <= 6 && !this.leaving; i++) {
      this.store.patch({ status: "connecting", note: `Connection lost — reconnecting (try ${i}/6)…`, remote: [], sessions: [], recovery: undefined });
      try {
        const pipe = await this.reconnector!();
        if (this.leaving) return void pipe.close("You left the room");
        this.reconnecting = false;
        this.connect(pipe, this.joinInfo);
        return;
      } catch {
        await sleep(Math.min(6000, 1000 * i));
      }
    }
    this.reconnecting = false;
    this.finalClose(reason || "Connection lost");
  }

  private onClose(reason: string) {
    if (this.state.status === "closed" || this.reconnecting) return;
    const fatal = this.leaving || this.closedReason !== undefined;
    if (!fatal && this.reconnector && this.joinInfo) {
      void this.reconnectLoop(reason);
      return;
    }
    this.finalClose(reason);
  }

  private finalClose(reason: string) {
    if (this.state.status === "closed") return;
    this.unsubInfo?.();
    this.stopFbWatch?.();
    this.stopFbWatch = undefined;
    this.stopLocal(false);
    [...this.sess.keys()].forEach((s) => this.closeSession(s));
    this.frames.set({});
    this.logSys("closed", this.closedReason ?? reason);
    this.store.patch({ status: "closed", reason: this.closedReason ?? reason, localStream: undefined, sharingSource: undefined, note: undefined, recovery: undefined });
  }

  /* ---------------- logging ---------------- */
  private addLog(dir: LogEntry["dir"], type: string, info: string) {
    const e: LogEntry = { id: ++this.logId, ts: Date.now(), dir, type, info };
    this.logs.set((l) => (l.length > 300 ? [...l.slice(-250), e] : [...l, e]));
  }
  private logSys(type: string, info: string) {
    this.addLog("sys", type, info);
  }
  private summarize(type: string, p: any): string {
    switch (type) {
      case "hostice":
      case "clientice":
        return `${p.sid} ${p.value?.candidate?.split(" ")[7] ?? ""} ${p.value?.candidate?.split(" ")[4] ?? ""}`;
      case "hostoffer":
      case "clientanswer":
        return `${p.sid} sdp(${p.value?.sdp?.length ?? 0}b)`;
      case "hostsession":
      case "clientsession":
        return `sid=${p.id} peer=${p.peer} ice=${(p.iceServers ?? []).length}`;
      case "room":
        return `${p.users?.length ?? 0} user(s): ${(p.users ?? []).map((u: RoomUser) => u.name + (u.streaming ? "▶" : "")).join(", ")}`;
      case "op":
        return `file=${p.file} ops=${JSON.stringify(p.op).slice(0, 60)}`;
      case "snapshot":
        return `${p.files?.length ?? 0} files`;
      case "endshare":
        return String(p);
      case "chat":
        return String(p.text ?? "").slice(0, 60);
      default:
        return typeof p === "string" ? p : p ? JSON.stringify(p).slice(0, 80) : "";
    }
  }

  send(type: string, payload: unknown = {}) {
    if (type !== "cursor" && type !== "vframe") this.addLog("out", type, this.summarize(type, payload));
    this.pipe?.send({ type, payload });
  }

  /* ---------------- incoming ---------------- */
  private receive(m: Msg, replayed = false) {
    const p = m.payload;
    if (!replayed && m.type !== "cursor" && m.type !== "vframe") this.addLog("in", m.type, this.summarize(m.type, p));
    if (this.first && !replayed) {
      this.first = false;
      if (m.type !== "room") {
        if (m.type === "error") this.closedReason = String(p);
        this.pipe?.close(String(p ?? "unexpected first event"));
        return;
      }
    }
    switch (m.type) {
      case "room": {
        const room = p as RoomInfo;
        const me = room.users.find((u) => u.you);
        this.store.patch({ room, me, status: "connected", note: undefined });
        const fr = this.frames.get();
        if (Object.keys(fr).some((id) => !room.users.some((x) => x.id === id && x.streaming))) {
          this.frames.set(Object.fromEntries(Object.entries(fr).filter(([id]) => room.users.some((x) => x.id === id && x.streaming))));
        }
        for (const [id] of this.cursors) if (!room.users.some((u) => u.id === id)) this.cursors.delete(id);
        this.cursorSubs.forEach((f) => f());
        return;
      }
      case "snapshot":
        this.docs.clear();
        (p.files as FileSnap[]).forEach((f) => this.docs.set(f.id, new DocClient(f, this.sendOp)));
        this.store.patch({
          files: (p.files as FileSnap[]).map((f) => ({ id: f.id, name: f.name })),
          chat: p.chat ?? [],
          runs: p.runs ?? [],
          agent: p.agent ?? [],
          agentCfg: p.agentCfg ?? AGENT_CFG0,
        });
        return;
      case "agent":
        this.store.patch({ agent: p.reset ? [] : [...this.state.agent, ...(p.entries as AgentEntry[])].slice(-400) });
        return;
      case "agentcfg":
        this.store.patch({ agentCfg: p as AgentCfg });
        return;
      case "op":
        this.docs.get(p.file)?.remote(p.op as Op);
        return;
      case "ack":
        this.docs.get(p.file)?.ack();
        return;
      case "resync": {
        const snap = p as FileSnap;
        const d = this.docs.get(snap.id);
        if (d) d.reset(snap);
        else this.docs.set(snap.id, new DocClient(snap, this.sendOp));
        this.notify("Document re-synchronised with the owner");
        return;
      }
      case "fs":
        if (p.action === "create") {
          const f = p.file as FileSnap;
          this.docs.set(f.id, new DocClient(f, this.sendOp));
          this.store.patch({ files: [...this.state.files, { id: f.id, name: f.name }] });
        } else if (p.action === "delete") {
          this.docs.delete(p.id);
          this.store.patch({ files: this.state.files.filter((f) => f.id !== p.id) });
        } else if (p.action === "rename") {
          const d = this.docs.get(p.id);
          if (d) d.name = p.name;
          this.store.patch({ files: this.state.files.map((f) => (f.id === p.id ? { ...f, name: p.name } : f)) });
        }
        return;
      case "chat":
        this.store.patch({ chat: [...this.state.chat.slice(-199), p as ChatMsg] });
        return;
      case "run": {
        const e = p as RunEntry;
        const runs = this.state.runs;
        const i = runs.findIndex((r) => r.rid === e.rid);
        this.store.patch({ runs: i >= 0 ? runs.map((r, j) => (j === i ? e : r)) : [...runs.slice(-39), e] });
        return;
      }
      case "cursor":
        this.cursors.set(p.user, p as RemoteCursor);
        this.cursorSubs.forEach((f) => f());
        return;
      case "toast":
        this.notify(String(p));
        return;
      case "error":
        this.closedReason = String(p);
        this.notify(String(p));
        return;
      case "closed":
        this.closedReason = String(p);
        return;
      case "hostsession":
        void this.startHost(p.id, p.peer, p.iceServers, p.level ?? 0);
        return;
      case "clientsession":
        this.startClient(p.id, p.peer, p.iceServers, p.level ?? 0);
        return;
      case "hostoffer":
        if (!this.sess.has(p.sid)) return this.keep(p.sid, m);
        void this.onHostOffer(p.sid, p.value);
        return;
      case "clientanswer": {
        const s = this.sess.get(p.sid);
        if (!s) return this.keep(p.sid, m);
        void s.pc
          .setRemoteDescription(p.value)
          .then(() => this.flushIce(s))
          .catch((e) => this.logSys("rtc-error", String(e)));
        return;
      }
      case "hostice":
      case "clientice": {
        const s = this.sess.get(p.sid);
        if (s) this.addIce(s, p.value);
        else this.keep(p.sid, m);
        return;
      }
      case "endshare":
        this.closeSession(p as string);
        return;
      case "framewant":
        this.fbPace = Math.min(3000, Math.max(250, Number(p.ms) || 1200));
        this.store.patch({ fbViewers: Math.max(0, Number(p.n) || 0) });
        this.syncEncoder();
        return;
      case "vframe":
        this.onFrame(p);
        return;
    }
  }

  /* ---------------- fallback picture (low-fps screen through the encrypted lane) ---------------- */
  private onFrame(p: { from: string; n: number; w: number; h: number; d: string }) {
    if (typeof p.d !== "string" || typeof p.from !== "string") return;
    const now = Date.now();
    const old = this.frames.get()[p.from];
    const dt = old ? now - old.ts : 0;
    const inst = dt > 0 ? 1000 / dt : 0;
    this.frames.set({
      ...this.frames.get(),
      [p.from]: {
        from: p.from,
        src: "data:image/jpeg;base64," + p.d,
        w: p.w,
        h: p.h,
        n: p.n,
        ts: now,
        fps: old ? Math.round((old.fps * 0.6 + inst * 0.4) * 10) / 10 : 0,
        kb: Math.round(p.d.length / 1024),
      },
    });
  }

  /** sharer side: encode frames while at least one viewer needs them */
  private syncEncoder() {
    const stream = this.state.localStream;
    const run = !!stream && this.state.fbViewers > 0 && this.getCfg().relayFallback;
    if (run && !this.stopEnc && stream) {
      this.logSys("fallback", "sending low-fps picture for viewers without a video route");
      this.stopEnc = startFrameEncoder(
        stream,
        () => this.fbPace,
        (f) => this.send("vframe", f),
      );
    } else if (!run && this.stopEnc) {
      this.stopEnc();
      this.stopEnc = undefined;
    }
  }

  /** Is real WebRTC video from this peer flowing? */
  isHealthy(peer: string): boolean {
    const now = Date.now();
    for (const [sid, s] of this.sess) {
      if (s.role !== "client" || s.peer !== peer || connState(s.pc) !== "connected") continue;
      const frames = this.state.sessions.find((x) => x.sid === sid)?.stats?.frames ?? 0;
      if (frames > 0 || (s.connectedAt > 0 && now - s.connectedAt < 4000)) return true;
    }
    return false;
  }

  /** viewer side: ask the sharer(s) for the fallback picture, or stop asking */
  setFallback(on: boolean, forced = false) {
    if (on && !this.getCfg().relayFallback) return;
    this.fbForced = on && forced;
    if (this.state.fbWant === on) return;
    this.store.patch({ fbWant: on });
    this.send("framereq", { on });
  }

  /** viewer-side button: do not wait for the automatic switch-over */
  useFallbackNow() {
    this.setFallback(true, true);
  }

  private fbWatch() {
    if (this.state.status !== "connected" || !this.getCfg().relayFallback) return;
    const others = (this.state.room?.users ?? []).filter((u) => u.streaming && !u.you);
    const now = Date.now();
    if (!others.length) {
      this.fbBad = this.fbGood = 0;
      if (this.state.fbWant) this.setFallback(false);
      return;
    }
    if (others.every((u) => this.isHealthy(u.id))) {
      this.fbBad = 0;
      this.fbGood ||= now;
      if (this.state.fbWant && !this.fbForced && now - this.fbGood > 6000) this.setFallback(false);
    } else {
      this.fbGood = 0;
      this.fbBad ||= now;
      if (!this.state.fbWant && now - this.fbBad > 9000) this.setFallback(true);
    }
  }

  notify(text: string) {
    this.store.patch({ toast: { id: ++this.toastId, text } });
  }

  private sendOp = (file: string, rev: number, op: Op) => this.send("op", { file, rev, op });

  /* ---------------- WebRTC sessions (port of useRoom.ts) ---------------- */
  private rtcConfig(ice: ICEServer[], level: number): RTCConfiguration {
    return rtcConfig(iceFor(ice, level), this.getCfg());
  }

  /** signalling for a session we have not created yet (messages can overtake `*session`) */
  private keep(sid: string, m: Msg) {
    const l = this.stash.get(sid) ?? [];
    if (l.length < 80) l.push(m);
    this.stash.set(sid, l);
    if (this.stash.size > 20) this.stash.delete(this.stash.keys().next().value as string);
    setTimeout(() => this.stash.delete(sid), 20000);
  }
  private replay(sid: string) {
    const l = this.stash.get(sid);
    this.stash.delete(sid);
    l?.forEach((m) => this.receive(m, true));
  }

  private newSess(pc: RTCPeerConnection, role: "host" | "client", peer: string, level: number): Sess {
    return { pc, role, peer, pending: [], remoteSet: false, level, startedAt: Date.now(), connectedAt: 0, disconnectedAt: 0, restarted: false, gaveUp: false, statsBusy: false };
  }

  private trackSession(sid: string, s: Sess) {
    const upd = () =>
      this.store.patch({
        sessions: this.state.sessions.map((x) => (x.sid === sid ? { ...x, conn: connState(s.pc), ice: s.pc.iceConnectionState } : x)),
      });
    const changed = () => {
      upd();
      const st = connState(s.pc);
      if (st === "failed") this.giveUp(sid, s, "ICE failed");
      else if (st === "closed") this.closeSession(sid);
    };
    s.pc.addEventListener("connectionstatechange", changed);
    s.pc.addEventListener("iceconnectionstatechange", changed);
    this.store.patch({
      sessions: [
        ...this.state.sessions.filter((x) => x.sid !== sid),
        { sid, role: s.role, peer: s.peer, conn: connState(s.pc), ice: s.pc.iceConnectionState, since: Date.now() },
      ],
    });
    // watchdog + stats, driven by a worker tick so a backgrounded owner keeps recovering sessions
    s.stopTick = onTick(() => void this.watch(sid, s));
  }

  private async watch(sid: string, s: Sess) {
    if (s.gaveUp || this.sess.get(sid) !== s) return;
    const now = Date.now();
    const st = connState(s.pc);
    if (st === "connected") {
      if (!s.connectedAt) {
        s.connectedAt = now;
        if (this.state.recovery) this.store.patch({ recovery: undefined });
      }
      s.disconnectedAt = 0;
      s.restarted = false;
      if (now - s.connectedAt > 8000) this.retries.delete(s.role + ":" + s.peer); // stable: forget past failures
      if (s.statsBusy) return;
      s.statsBusy = true;
      try {
        const r = await readStats(s.pc, s.role, s.cursor);
        s.cursor = r.cursor;
        this.store.patch({ sessions: this.state.sessions.map((x) => (x.sid === sid ? { ...x, stats: r.stats } : x)) });
      } catch {
        /* pc closed */
      }
      s.statsBusy = false;
      return;
    }
    if (st === "disconnected") {
      s.disconnectedAt ||= now;
      // a brief network blip: the sharer renegotiates ICE on the same session first
      if (s.role === "host" && !s.restarted && now - s.disconnectedAt > 3000) {
        s.restarted = true;
        void this.iceRestart(sid, s);
      }
      if (now - s.disconnectedAt > 12000) this.giveUp(sid, s, "connection dropped");
      return;
    }
    // new / connecting / failed: not up within the allowed time -> try again with more help
    if (now - s.startedAt > 13000 + s.level * 5000) this.giveUp(sid, s, "no route within " + Math.round((now - s.startedAt) / 1000) + "s");
  }

  private async iceRestart(sid: string, s: Sess) {
    try {
      await s.pc.setLocalDescription(await s.pc.createOffer({ iceRestart: true }));
      this.send("hostoffer", { sid, value: s.pc.localDescription });
      this.logSys("ice-restart", sid);
    } catch (e) {
      this.logSys("rtc-error", String(e));
    }
  }

  /** The session cannot come up. Drop it and ask the room for a fresh one, one level stronger. */
  private giveUp(sid: string, s: Sess, why: string) {
    if (s.gaveUp) return;
    s.gaveUp = true;
    const key = s.role + ":" + s.peer;
    const n = (this.retries.get(key) ?? 0) + 1;
    this.retries.set(key, n);
    const level = Math.min(3, n);
    const delay = Math.min(8000, 600 * 2 ** (n - 1));
    this.logSys("session", `${sid} ${why} → retry #${n} (level ${level}) in ${delay}ms`);
    this.closeSession(sid);
    this.store.patch({ recovery: { attempt: n, level, why, at: Date.now() + delay } });
    setTimeout(() => {
      if (this.state.status === "connected") this.send("retry", { sid, level });
    }, delay);
  }

  /** viewer-side button: do not wait for the back-off */
  retryNow() {
    for (const [sid, s] of this.sess) this.giveUp(sid, s, "manual retry");
  }

  private addIce(s: Sess, c: RTCIceCandidateInit) {
    if (s.remoteSet) s.pc.addIceCandidate(c).catch(() => undefined);
    else s.pending.push(c);
  }
  private flushIce(s: Sess) {
    s.remoteSet = true;
    s.pending.splice(0).forEach((c) => s.pc.addIceCandidate(c).catch(() => undefined));
  }

  private async startHost(sid: string, peer: string, ice: ICEServer[], level = 0) {
    const stream = this.state.localStream;
    if (!stream) return;
    const cfg = this.getCfg();
    const pc = new RTCPeerConnection(this.rtcConfig(ice, level));
    const s = this.newSess(pc, "host", peer, level);
    this.sess.set(sid, s);
    pc.onicecandidate = (e) => e.candidate && this.send("hostice", { sid, value: e.candidate });
    this.trackSession(sid, s);
    stream.getTracks().forEach((t) => pc.addTrack(t, stream));

    const pref = rtcCodecPref(cfg.preferCodec);
    const vt = stream.getVideoTracks()[0];
    const tr = pc.getTransceivers().find((t) => t.sender.track === vt);
    if (pref && tr && "setCodecPreferences" in tr) {
      const exact: RTCRtpCodec[] = [],
        mime: RTCRtpCodec[] = [],
        rest: RTCRtpCodec[] = [];
      (RTCRtpReceiver.getCapabilities("video")?.codecs ?? []).forEach((c) => {
        if (c.mimeType.toLowerCase() === pref.mimeType.toLowerCase()) (c.sdpFmtpLine === pref.sdpFmtpLine ? exact : mime).push(c);
        else rest.push(c);
      });
      try {
        tr.setCodecPreferences([...exact, ...mime, ...rest]);
      } catch (e) {
        this.logSys("codec", String(e));
      }
    }
    try {
      await pc.setLocalDescription(await pc.createOffer());
      this.send("hostoffer", { sid, value: pc.localDescription });
      this.replay(sid);
      const sender = pc.getSenders().find((x) => x.track === vt);
      if (sender && (cfg.bitrate > 0 || cfg.framerate > 0)) {
        const params = sender.getParameters();
        if (!params.encodings?.length) params.encodings = [{}];
        if (cfg.bitrate > 0) params.encodings[0].maxBitrate = cfg.bitrate * 1000;
        if (cfg.framerate > 0) params.encodings[0].maxFramerate = cfg.framerate;
        (params as any).degradationPreference = "maintain-resolution";
        await sender.setParameters(params).catch(() => undefined);
      }
    } catch (e) {
      this.logSys("rtc-error", String(e));
    }
  }

  private startClient(sid: string, peer: string, ice: ICEServer[], level = 0) {
    const pc = new RTCPeerConnection(this.rtcConfig(ice, level));
    const s = this.newSess(pc, "client", peer, level);
    this.sess.set(sid, s);
    pc.onicecandidate = (e) => e.candidate && this.send("clientice", { sid, value: e.candidate });
    this.trackSession(sid, s);
    const stream = new MediaStream();
    let notified = false;
    pc.ontrack = (e) => {
      stream.addTrack(e.track);
      if (!notified) {
        notified = true;
        this.store.patch({ remote: [...this.state.remote.filter((r) => r.sid !== sid), { sid, peer, stream }] });
      }
    };
    this.replay(sid);
  }

  private async onHostOffer(sid: string, offer: RTCSessionDescriptionInit) {
    const s = this.sess.get(sid);
    if (!s) return;
    try {
      await s.pc.setRemoteDescription(offer);
      this.flushIce(s);
      const answer = await s.pc.createAnswer();
      await s.pc.setLocalDescription(answer);
      this.send("clientanswer", { sid, value: answer });
    } catch (e) {
      this.logSys("rtc-error", String(e));
    }
  }

  private closeSession(sid: string) {
    const s = this.sess.get(sid);
    if (s) {
      s.stopTick?.();
      try {
        s.pc.close();
      } catch {
        /* noop */
      }
      this.sess.delete(sid);
    }
    if (this.state.sessions.some((x) => x.sid === sid) || this.state.remote.some((r) => r.sid === sid))
      this.store.patch({
        sessions: this.state.sessions.filter((x) => x.sid !== sid),
        remote: this.state.remote.filter((r) => r.sid !== sid),
      });
  }

  /* ---------------- sharing ---------------- */
  async startShare(source: "screen" | "sim", custom?: { stream: MediaStream; stop: () => void }) {
    if (this.state.localStream) return;
    const cfg = this.getCfg();
    let stream: MediaStream;
    if (custom) {
      // a caller-supplied picture (the wall simulator's virtual desktops); stopped together with the share
      stream = custom.stream;
      this.stopSim = custom.stop;
    } else if (source === "sim") {
      const sim = createSimDesktop(cfg.framerate || 30);
      stream = sim.stream;
      this.stopSim = sim.stop;
    } else {
      if (!navigator.mediaDevices) throw new Error("mediaDevices is undefined - are you using https?");
      if (typeof navigator.mediaDevices.getDisplayMedia !== "function")
        throw new Error("Your browser does not support screen sharing (getDisplayMedia).");
      stream = await navigator.mediaDevices.getDisplayMedia({
        video: {
          frameRate: cfg.framerate,
          cursor: cfg.showCursor ? "always" : "never",
          ...(cfg.width > 0 && { width: { max: cfg.width } }),
          ...(cfg.height > 0 && { height: { max: cfg.height } }),
        } as MediaTrackConstraints,
        audio: cfg.shareAudio
          ? ({ echoCancellation: false, autoGainControl: false, noiseSuppression: false, googAutoGainControl: false } as MediaTrackConstraints)
          : false,
      });
    }
    const vt = stream.getVideoTracks()[0];
    if (vt) {
      try {
        vt.contentHint = "detail";
      } catch {
        /* unsupported */
      }
      vt.addEventListener("ended", () => this.stopShare());
    }
    this.store.patch({ localStream: stream, sharingSource: source });
    this.send("share", {});
    this.syncEncoder();
  }

  private stopLocal(patch = true) {
    this.stopEnc?.();
    this.stopEnc = undefined;
    this.state.localStream?.getTracks().forEach((t) => t.stop());
    this.stopSim?.();
    this.stopSim = undefined;
    if (patch) this.store.patch({ localStream: undefined, sharingSource: undefined, fbViewers: 0 });
  }

  stopShare() {
    if (!this.state.localStream) return;
    for (const [sid, s] of this.sess) if (s.role === "host") this.closeSession(sid);
    this.stopLocal();
    this.send("stopshare", {});
  }

  /* ---------------- room actions ---------------- */
  setName(name: string) {
    this.send("name", { username: name });
  }
  /** computer-use chat: a typed / spoken command for the agent running on the host's PC */
  agentCmd(text: string) {
    if (text.trim()) this.send("agent", { op: "cmd", text });
  }
  agentStop() {
    this.send("agent", { op: "stop" });
  }
  agentRemote(on: boolean) {
    this.send("agent", { op: "remote", on });
  }
  agentClear() {
    this.send("agent", { op: "clear" });
  }
  sendChat(text: string) {
    if (text.trim()) this.send("chat", { text });
  }
  createFile(name: string, text = "") {
    this.send("fs", { action: "create", name, text });
  }
  deleteFile(id: string) {
    this.send("fs", { action: "delete", id });
  }
  renameFile(id: string, name: string) {
    this.send("fs", { action: "rename", id, name });
  }
  publishRun(entry: RunEntry) {
    this.send("run", { entry });
  }
  setPerm(user: string, canEdit: boolean) {
    this.send("perm", { user, canEdit });
  }
  kick(user: string) {
    this.send("kick", { user });
  }
  setWriteMode(mode: "everyone" | "selected") {
    this.send("writemode", { mode });
  }

  sendCursor(file: string, anchor: number, head: number) {
    const key = `${file}:${anchor}:${head}`;
    if (key === this.lastCursor) return;
    this.lastCursor = key;
    if (this.cursorTimer) return;
    this.cursorTimer = setTimeout(() => {
      this.cursorTimer = null;
      const [f, a, h] = this.lastCursor.split(":");
      this.send("cursor", { file: f, anchor: +a, head: +h });
    }, 90);
  }
  onCursors(fn: () => void) {
    this.cursorSubs.add(fn);
    return () => {
      this.cursorSubs.delete(fn);
    };
  }

  uid = uid;
}
