import { DocClient } from "./doc";
import type { Op } from "./ot";
import type { Pipe } from "./pipe";
import type {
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
  transport: TransportKind;
  room?: RoomInfo;
  me?: RoomUser;
  files: { id: string; name: string }[];
  chat: ChatMsg[];
  runs: RunEntry[];
  localStream?: MediaStream;
  sharingSource?: "screen" | "sim";
  remote: RemoteStream[];
  sessions: SessionInfo[];
  toast?: { id: number; text: string };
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
  timer?: ReturnType<typeof setInterval>;
  cursor?: StatsCursor;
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
    remote: [],
    sessions: [],
  });
  logs = new Store<LogEntry[]>([]);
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

  constructor(private getCfg: () => Settings = getSettings) {}

  get state() {
    return this.store.get();
  }

  /* ---------------- connection ---------------- */
  connect(pipe: Pipe, join?: { id: string; password?: string }) {
    this.pipe = pipe;
    this.store.patch({ transport: pipe.kind, status: "connecting" });
    pipe.onmessage = (m) => this.receive(m);
    pipe.onclose = (reason) => this.onClose(reason);
    if (join) this.send("join", { ...join, username: this.getCfg().name });
  }

  leave() {
    this.pipe?.close("You left the room");
    this.onClose("You left the room");
  }

  private onClose(reason: string) {
    if (this.state.status === "closed") return;
    this.stopLocal(false);
    [...this.sess.keys()].forEach((s) => this.closeSession(s));
    this.logSys("closed", this.closedReason ?? reason);
    this.store.patch({ status: "closed", reason: this.closedReason ?? reason, localStream: undefined, sharingSource: undefined });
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
    if (type !== "cursor") this.addLog("out", type, this.summarize(type, payload));
    this.pipe?.send({ type, payload });
  }

  /* ---------------- incoming ---------------- */
  private receive(m: Msg) {
    const p = m.payload;
    if (m.type !== "cursor") this.addLog("in", m.type, this.summarize(m.type, p));
    if (this.first) {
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
        this.store.patch({ room, me, status: "connected" });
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
        });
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
        void this.startHost(p.id, p.peer, p.iceServers);
        return;
      case "clientsession":
        this.startClient(p.id, p.peer, p.iceServers);
        return;
      case "hostoffer":
        void this.onHostOffer(p.sid, p.value);
        return;
      case "clientanswer": {
        const s = this.sess.get(p.sid);
        if (s) void s.pc.setRemoteDescription(p.value).then(() => this.flushIce(s)).catch((e) => this.logSys("rtc-error", String(e)));
        return;
      }
      case "hostice":
      case "clientice": {
        const s = this.sess.get(p.sid);
        if (s) this.addIce(s, p.value);
        return;
      }
      case "endshare":
        this.closeSession(p as string);
        return;
    }
  }

  notify(text: string) {
    this.store.patch({ toast: { id: ++this.toastId, text } });
  }

  private sendOp = (file: string, rev: number, op: Op) => this.send("op", { file, rev, op });

  /* ---------------- WebRTC sessions (port of useRoom.ts) ---------------- */
  private rtcConfig(ice: ICEServer[]): RTCConfiguration {
    return { iceServers: ice, ...(this.getCfg().forceRelay ? { iceTransportPolicy: "relay" as const } : {}) };
  }

  private trackSession(sid: string, s: Sess) {
    const upd = () =>
      this.store.patch({
        sessions: this.state.sessions.map((x) =>
          x.sid === sid ? { ...x, conn: s.pc.connectionState, ice: s.pc.iceConnectionState } : x,
        ),
      });
    s.pc.addEventListener("connectionstatechange", () => {
      upd();
      if (s.pc.connectionState === "failed" || s.pc.connectionState === "closed") {
        this.logSys("session", `${sid} ${s.pc.connectionState}`);
        this.closeSession(sid);
      }
    });
    s.pc.addEventListener("iceconnectionstatechange", upd);
    this.store.patch({
      sessions: [
        ...this.state.sessions.filter((x) => x.sid !== sid),
        { sid, role: s.role, peer: s.peer, conn: s.pc.connectionState, ice: s.pc.iceConnectionState, since: Date.now() },
      ],
    });
    s.timer = setInterval(async () => {
      if (s.pc.connectionState !== "connected") return;
      try {
        const r = await readStats(s.pc, s.role, s.cursor);
        s.cursor = r.cursor;
        this.store.patch({ sessions: this.state.sessions.map((x) => (x.sid === sid ? { ...x, stats: r.stats } : x)) });
      } catch {
        /* pc closed */
      }
    }, 1000);
  }

  private addIce(s: Sess, c: RTCIceCandidateInit) {
    if (s.remoteSet) s.pc.addIceCandidate(c).catch(() => undefined);
    else s.pending.push(c);
  }
  private flushIce(s: Sess) {
    s.remoteSet = true;
    s.pending.splice(0).forEach((c) => s.pc.addIceCandidate(c).catch(() => undefined));
  }

  private async startHost(sid: string, peer: string, ice: ICEServer[]) {
    const stream = this.state.localStream;
    if (!stream) return;
    const cfg = this.getCfg();
    const pc = new RTCPeerConnection(this.rtcConfig(ice));
    const s: Sess = { pc, role: "host", peer, pending: [], remoteSet: false };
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

  private startClient(sid: string, peer: string, ice: ICEServer[]) {
    const pc = new RTCPeerConnection(this.rtcConfig(ice));
    const s: Sess = { pc, role: "client", peer, pending: [], remoteSet: false };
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
      if (s.timer) clearInterval(s.timer);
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
  async startShare(source: "screen" | "sim") {
    if (this.state.localStream) return;
    const cfg = this.getCfg();
    let stream: MediaStream;
    if (source === "sim") {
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
  }

  private stopLocal(patch = true) {
    this.state.localStream?.getTracks().forEach((t) => t.stop());
    this.stopSim?.();
    this.stopSim = undefined;
    if (patch) this.store.patch({ localStream: undefined, sharingSource: undefined });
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
