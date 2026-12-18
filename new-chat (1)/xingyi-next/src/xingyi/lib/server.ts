import { apply, transform, type Op } from "./ot";
import type { Pipe } from "./pipe";
import {
  AGENT_CFG0,
  USER_COLORS,
  type AgentCfg,
  type AgentEntry,
  type ChatMsg,
  type FileSnap,
  type ICEServer,
  type LogEntry,
  type Msg,
  type RoomInfo,
  type RoomMode,
  type RoomUser,
  type RunEntry,
  type TransportKind,
  type WriteMode,
} from "./protocol";
import { Store, uid } from "./store";

/**
 * SimServer is a faithful, in-browser port of Screego's Go server (ws/room.go, ws/rooms.go,
 * ws/event_*.go): one room, users, P2P sessions between a sharer ("host") and every other
 * user ("client"), and a signalling relay. On top it is the authority of the shared workspace.
 */
export interface ServerConfig {
  id: string;
  mode: RoomMode;
  writeMode: WriteMode;
  password?: string;
  ownerName: string;
  files: { name: string; text: string }[];
  ice: (mode: RoomMode) => ICEServer[];
}

interface SUser {
  id: string;
  name: string;
  pipe: Pipe;
  streaming: boolean;
  owner: boolean;
  canEdit: boolean;
  joined: boolean;
  transport: TransportKind;
  color: string;
  /** viewer asked for the low-frame-rate fallback picture (its WebRTC video does not flow) */
  wantFrames: boolean;
  /** last `framewant` value sent to this user while sharing (avoid repeating it) */
  wantSent: string;
}

interface SFile {
  id: string;
  name: string;
  text: string;
  history: Op[];
}

const clean = (s: unknown, max: number) =>
  String(s ?? "")
    .replace(/[\u0000-\u001f]/g, " ")
    .trim()
    .slice(0, max);

const validFileName = (n: string) => /^[\w.\- ]{1,64}$/.test(n) && !n.startsWith(".");

export class SimServer {
  users = new Map<string, SUser>();
  sessions = new Map<string, { host: string; client: string; created: number }>();
  files: SFile[] = [];
  chat: ChatMsg[] = [];
  runs: RunEntry[] = [];
  /** computer-use chat log + switches (the agent itself lives in the host's PowerShell, see deck.ts) */
  agent: AgentEntry[] = [];
  agentCfg: AgentCfg = { ...AGENT_CFG0 };
  onAgentCmd?: (text: string, from: "host" | "remote", name: string) => void;
  onAgentStop?: () => void;
  closed = false;
  logs = new Store<LogEntry[]>([]);
  private logId = 0;
  private colorIdx = 0;

  constructor(public cfg: ServerConfig) {
    cfg.files.forEach((f) => this.files.push({ id: uid(8), name: f.name, text: f.text, history: [] }));
    this.log("room", `created "${cfg.id}" mode=${cfg.mode} write=${cfg.writeMode}${cfg.password ? " (password)" : ""}`);
  }

  /* ---------------- agent deck ---------------- */
  agentPush(entries: AgentEntry[]) {
    if (!entries.length) return;
    this.agent = [...this.agent, ...entries].slice(-400);
    this.broadcast("agent", { entries });
  }

  agentSet(p: Partial<AgentCfg>) {
    this.agentCfg = { ...this.agentCfg, ...p };
    this.broadcast("agentcfg", this.agentCfg);
  }

  private handleAgent(u: SUser, p: { op?: string; text?: unknown; on?: unknown }) {
    const cfg = this.agentCfg;
    const may = u.owner || (cfg.remote && cfg.remoteAllowed);
    switch (p.op) {
      case "cmd": {
        const text = clean(p.text, 2000);
        if (!text) return;
        if (!may) {
          this.agentPush([{ id: uid(6), ts: Date.now(), k: "sys", t: "The host has not allowed commands from room members.", state: "error" }]);
          return;
        }
        const e: AgentEntry = { id: uid(6), ts: Date.now(), k: "user", t: text, by: u.id, byName: u.name, color: u.color };
        if (!cfg.linked || !this.onAgentCmd) {
          this.agentPush([e, { id: uid(6), ts: Date.now(), k: "sys", t: "No computer-use agent is linked on the host (run the CU installer in PowerShell 7).", state: "error" }]);
          return;
        }
        this.agentPush([e]);
        this.log("agent", `${u.name}: ${text.slice(0, 80)}`);
        this.onAgentCmd(text, u.owner ? "host" : "remote", u.name);
        return;
      }
      case "stop":
        if (may) this.onAgentStop?.();
        return;
      case "remote":
        if (u.owner) this.agentSet({ remote: !!p.on });
        return;
      case "clear":
        if (u.owner) {
          this.agent = [];
          this.broadcast("agent", { entries: [], reset: true });
        }
        return;
    }
  }

  /* ---------------- logging ---------------- */
  log(type: string, info: string) {
    const e: LogEntry = { id: ++this.logId, ts: Date.now(), dir: "srv", type, info };
    this.logs.set((l) => (l.length > 300 ? [...l.slice(-250), e] : [...l, e]));
  }

  snapshot() {
    return {
      id: this.cfg.id,
      mode: this.cfg.mode,
      writeMode: this.cfg.writeMode,
      locked: !!this.cfg.password,
      users: [...this.users.values()].map((u) => ({
        id: u.id,
        name: u.name,
        owner: u.owner,
        streaming: u.streaming,
        canEdit: u.canEdit,
        transport: u.transport,
        joined: u.joined,
      })),
      sessions: [...this.sessions.entries()].map(([id, s]) => ({
        id,
        host: this.users.get(s.host)?.name,
        client: this.users.get(s.client)?.name,
        ageSec: Math.round((Date.now() - s.created) / 1000),
      })),
      files: this.files.map((f) => ({ id: f.id, name: f.name, rev: f.history.length, size: f.text.length })),
      iceServers: this.cfg.ice(this.cfg.mode),
    };
  }

  /* ---------------- connections ---------------- */
  private newUser(pipe: Pipe, owner: boolean): SUser {
    const u: SUser = {
      id: uid(10),
      name: "guest",
      pipe,
      streaming: false,
      owner,
      canEdit: owner || this.cfg.writeMode === "everyone",
      joined: false,
      transport: pipe.kind,
      color: USER_COLORS[this.colorIdx++ % USER_COLORS.length],
      wantFrames: false,
      wantSent: "",
    };
    this.users.set(u.id, u);
    pipe.onmessage = (m) => this.handle(u, m);
    pipe.onclose = (reason) => this.removeUser(u, reason);
    return u;
  }

  attachOwner(pipe: Pipe) {
    const u = this.newUser(pipe, true);
    u.name = clean(this.cfg.ownerName, 32) || "host";
    u.joined = true;
    this.log("create", `owner ${u.name} (${u.id})`);
    this.broadcastRoom();
    this.sendSnapshot(u);
  }

  attach(pipe: Pipe) {
    if (this.closed) return pipe.close("Room closed");
    const u = this.newUser(pipe, false);
    this.log("connect", `${pipe.kind} connection ${u.id} awaiting join`);
    setTimeout(() => {
      if (!u.joined && this.users.has(u.id)) this.fail(u, "Join timeout");
    }, 40000);
  }

  private send(u: SUser, type: string, payload?: unknown) {
    u.pipe.send({ type, payload });
  }

  private fail(u: SUser, reason: string) {
    this.send(u, "error", reason);
    this.log("error", `${u.id}: ${reason}`);
    setTimeout(() => u.pipe.close(reason), 400);
    this.users.delete(u.id);
  }

  private sendSnapshot(u: SUser) {
    const files: FileSnap[] = this.files.map((f) => ({ id: f.id, name: f.name, text: f.text, rev: f.history.length }));
    this.send(u, "snapshot", { files, chat: this.chat, runs: this.runs, agent: this.agent, agentCfg: this.agentCfg });
  }

  /* ---------------- room info ---------------- */
  broadcastRoom() {
    for (const cur of this.users.values()) {
      if (!cur.joined) continue;
      const users: RoomUser[] = [...this.users.values()]
        .filter((x) => x.joined)
        .map((x) => ({
          id: x.id,
          name: x.name,
          streaming: x.streaming,
          you: x === cur,
          owner: x.owner,
          canEdit: x.canEdit,
          transport: x.transport,
          color: x.color,
        }));
      users.sort((a, b) => {
        if (a.owner !== b.owner) return a.owner ? -1 : 1;
        if (a.streaming !== b.streaming) return a.streaming ? -1 : 1;
        return a.name.localeCompare(b.name);
      });
      const info: RoomInfo = {
        id: this.cfg.id,
        mode: this.cfg.mode,
        writeMode: this.cfg.writeMode,
        locked: !!this.cfg.password,
        users,
      };
      this.send(cur, "room", info);
    }
  }

  private broadcast(type: string, payload: unknown, except?: SUser) {
    for (const u of this.users.values()) if (u.joined && u !== except) this.send(u, type, payload);
  }

  /* ---------------- sessions (Room.newSession) ---------------- */
  private newSession(host: SUser, client: SUser, level = 0) {
    const id = uid(12);
    this.sessions.set(id, { host: host.id, client: client.id, created: Date.now() });
    const ice = this.cfg.ice(this.cfg.mode);
    this.send(host, "hostsession", { id, peer: client.id, iceServers: ice, level });
    this.send(client, "clientsession", { id, peer: host.id, iceServers: ice, level });
    this.log("session", `${host.name} → ${client.name} [${id}] level=${level} ice=${ice.length ? ice.map((s) => s.urls.join("|")).join(",") : "none (local)"}`);
  }

  /** A peer gave up on a media session (ICE failed / timed out): replace it with a fresh one. */
  private retrySession(u: SUser, sid: string, level: number) {
    const s = this.sessions.get(sid);
    if (!s || (s.host !== u.id && s.client !== u.id)) return; // stale or duplicate request
    const host = this.users.get(s.host);
    const client = this.users.get(s.client);
    this.sessions.delete(sid);
    if (host) this.send(host, "endshare", sid);
    if (client) this.send(client, "endshare", sid);
    this.log("retry", `${sid} requested by ${u.name}, next level ${level}`);
    if (host && client && host.streaming) this.newSession(host, client, Math.min(3, Math.max(0, Math.floor(level) || 0)));
  }

  private endSessionsOf(u: SUser, asHost: boolean) {
    for (const [sid, s] of [...this.sessions]) {
      if ((asHost && s.host === u.id) || (!asHost && (s.host === u.id || s.client === u.id))) {
        const h = this.users.get(s.host),
          c = this.users.get(s.client);
        if (h && h !== u) this.send(h, "endshare", sid);
        if (c && c !== u) this.send(c, "endshare", sid);
        if (asHost && h === u) this.send(u, "endshare", sid);
        this.sessions.delete(sid);
        this.log("endshare", sid);
      }
    }
  }

  /* ---------------- fallback picture (see framerelay.ts) ---------------- */
  /** Tell every sharer how many viewers need fallback frames and how fast to produce them. */
  private syncFrameWant() {
    for (const sharer of this.users.values()) {
      if (!sharer.streaming || !sharer.joined) continue;
      const want = [...this.users.values()].filter((v) => v !== sharer && v.joined && v.wantFrames);
      // viewers on the slow broker lane get ~1 frame/s, direct/loopback ones may take more
      const slow = want.some((v) => (v.pipe.info?.get().lane ?? "rtc") !== "rtc");
      const key = `${want.length}:${slow ? 1200 : 400}`;
      if (key === sharer.wantSent) continue;
      sharer.wantSent = key;
      this.send(sharer, "framewant", { n: want.length, ms: slow ? 1200 : 400 });
    }
  }

  private relayFrame(u: SUser, p: { n?: number; w?: number; h?: number; d?: string }) {
    if (!u.streaming || typeof p.d !== "string" || p.d.length > 300_000) return;
    for (const v of this.users.values()) {
      if (v === u || !v.joined || !v.wantFrames) continue;
      this.send(v, "vframe", { from: u.id, n: p.n, w: p.w, h: p.h, d: p.d });
    }
    this.syncFrameWant(); // lanes may have changed since the last frame
  }

  private removeUser(u: SUser, reason: string) {
    if (!this.users.has(u.id)) return;
    this.endSessionsOf(u, false);
    this.users.delete(u.id);
    if (u.wantFrames) this.syncFrameWant();
    this.log("leave", `${u.name} (${reason})`);
    if (u.owner) return this.closeAll("Owner Left");
    if (u.joined) this.broadcastRoom();
  }

  closeAll(reason: string) {
    if (this.closed) return;
    this.closed = true;
    this.log("close", reason);
    const all = [...this.users.values()];
    this.users.clear();
    this.sessions.clear();
    for (const u of all) {
      if (!u.owner) {
        this.send(u, "closed", reason);
        setTimeout(() => u.pipe.close(reason), 300);
      } else u.pipe.close(reason);
    }
  }

  /* ---------------- message handling ---------------- */
  private handle(u: SUser, m: Msg) {
    if (this.closed || !this.users.has(u.id)) return;
    const p = m.payload ?? {};
    if (!u.joined) {
      if (m.type !== "join") return this.fail(u, "Unknown Event: " + m.type);
      if (p.id && String(p.id).trim().toLowerCase() !== this.cfg.id.toLowerCase()) return this.fail(u, "Room not found");
      if (this.cfg.password && p.password !== this.cfg.password) return this.fail(u, "Invalid room password");
      u.name = clean(p.username, 32) || "guest";
      u.joined = true;
      this.log("join", `${u.name} (${u.id}) via ${u.transport}`);
      this.broadcastRoom();
      this.sendSnapshot(u);
      for (const other of this.users.values()) if (other.streaming && other !== u) this.newSession(other, u);
      return;
    }
    switch (m.type) {
      case "name":
        u.name = clean(p.username, 32) || u.name;
        this.broadcastRoom();
        return;
      case "share":
        if (u.streaming) return;
        u.streaming = true;
        this.log("share", u.name);
        for (const other of this.users.values()) if (other !== u && other.joined) this.newSession(u, other);
        this.broadcastRoom();
        u.wantSent = "";
        this.syncFrameWant();
        return;
      case "stopshare":
        this.stopShare(u);
        return;
      case "hostice":
      case "hostoffer": {
        const s = this.sessions.get(p.sid);
        if (s && s.host === u.id) {
          const c = this.users.get(s.client);
          if (c) this.send(c, m.type, p);
        }
        if (m.type === "hostoffer") this.log("hostoffer", p.sid);
        return;
      }
      case "retry":
        this.retrySession(u, String(p.sid), Number(p.level) || 0);
        return;
      case "clientice":
      case "clientanswer": {
        const s = this.sessions.get(p.sid);
        if (s && s.client === u.id) {
          const h = this.users.get(s.host);
          if (h) this.send(h, m.type, p);
        }
        if (m.type === "clientanswer") this.log("clientanswer", p.sid);
        return;
      }
      case "framereq": {
        const on = !!p.on;
        if (u.wantFrames === on) return;
        u.wantFrames = on;
        this.log("fallback", `${u.name} ${on ? "needs" : "no longer needs"} the low-fps picture`);
        this.syncFrameWant();
        return;
      }
      case "vframe":
        return this.relayFrame(u, p);
      case "chat": {
        const text = clean(p.text, 2000);
        if (!text) return;
        const msg: ChatMsg = { id: uid(6), user: u.id, name: u.name, color: u.color, text, ts: Date.now() };
        this.chat = [...this.chat.slice(-199), msg];
        this.broadcast("chat", msg);
        return;
      }
      case "agent":
        return this.handleAgent(u, p);
      case "op":
        return this.handleOp(u, p);
      case "fs":
        return this.handleFs(u, p);
      case "cursor":
        this.broadcast("cursor", { user: u.id, file: p.file, anchor: p.anchor, head: p.head }, u);
        return;
      case "run": {
        const e = p.entry as RunEntry;
        if (!e?.rid) return;
        const entry: RunEntry = { ...e, user: u.id, userName: u.name, lines: (e.lines ?? []).slice(0, 600) };
        const i = this.runs.findIndex((r) => r.rid === entry.rid);
        if (i >= 0) this.runs[i] = entry;
        else this.runs = [...this.runs.slice(-39), entry];
        this.broadcast("run", entry);
        if (entry.status !== "running") this.log("run", `${u.name} ${entry.file} → ${entry.status}`);
        return;
      }
      case "perm":
        if (!u.owner) return;
        {
          const t = this.users.get(p.user);
          if (t && !t.owner) {
            t.canEdit = !!p.canEdit;
            this.log("perm", `${t.name} canEdit=${t.canEdit}`);
            this.broadcastRoom();
            // anything they have in flight is invalid now: resync their files
            if (!t.canEdit) this.files.forEach((f) => this.send(t, "resync", this.snap(f)));
          }
        }
        return;
      case "writemode":
        if (!u.owner) return;
        this.cfg.writeMode = p.mode === "selected" ? "selected" : "everyone";
        for (const x of this.users.values()) if (!x.owner) x.canEdit = this.cfg.writeMode === "everyone";
        this.log("writemode", this.cfg.writeMode);
        this.broadcastRoom();
        return;
      case "kick": {
        if (!u.owner) return;
        const t = this.users.get(p.user);
        if (t && !t.owner) this.fail(t, "You were removed by the owner");
        if (t && !t.owner) {
          this.endSessionsOf(t, false);
          if (t.joined) this.broadcastRoom();
        }
        return;
      }
      default:
        return;
    }
  }

  private stopShare(u: SUser) {
    if (!u.streaming) return;
    u.streaming = false;
    u.wantSent = "";
    this.endSessionsOf(u, true);
    this.log("stopshare", u.name);
    this.broadcastRoom();
  }

  private snap(f: SFile): FileSnap {
    return { id: f.id, name: f.name, text: f.text, rev: f.history.length };
  }

  /** Authoritative OT: transform against everything the client has not seen yet. */
  private handleOp(u: SUser, p: { file: string; rev: number; op: Op }) {
    const f = this.files.find((x) => x.id === p.file);
    if (!f) return;
    if (!u.canEdit) return this.send(u, "resync", this.snap(f));
    try {
      if (!Array.isArray(p.op) || !Number.isInteger(p.rev) || p.rev < 0 || p.rev > f.history.length)
        throw new Error("bad revision");
      let op = p.op;
      for (let i = p.rev; i < f.history.length; i++) op = transform(op, f.history[i])[0];
      f.text = apply(f.text, op);
      f.history.push(op);
      this.send(u, "ack", { file: f.id });
      this.broadcast("op", { file: f.id, op, user: u.id }, u);
    } catch (e) {
      this.log("resync", `${u.name} ${f.name}: ${(e as Error).message}`);
      this.send(u, "resync", this.snap(f));
    }
  }

  private handleFs(u: SUser, p: { action: string; id?: string; name?: string; text?: string }) {
    if (!u.canEdit) return this.send(u, "error", "Editing is disabled for you");
    const name = clean(p.name, 64);
    switch (p.action) {
      case "create": {
        if (!validFileName(name) || this.files.some((f) => f.name === name)) return this.send(u, "toast", "Invalid or duplicate file name");
        const f: SFile = { id: uid(8), name, text: String(p.text ?? "").slice(0, 400000), history: [] };
        this.files.push(f);
        this.broadcast("fs", { action: "create", file: this.snap(f), by: u.id });
        this.log("fs", `create ${name}`);
        return;
      }
      case "delete": {
        const i = this.files.findIndex((f) => f.id === p.id);
        if (i < 0) return;
        const [f] = this.files.splice(i, 1);
        this.broadcast("fs", { action: "delete", id: f.id, by: u.id });
        this.log("fs", `delete ${f.name}`);
        return;
      }
      case "rename": {
        const f = this.files.find((x) => x.id === p.id);
        if (!f) return;
        if (!validFileName(name) || this.files.some((x) => x.name === name && x !== f))
          return this.send(u, "toast", "Invalid or duplicate file name");
        this.log("fs", `rename ${f.name} → ${name}`);
        f.name = name;
        this.broadcast("fs", { action: "rename", id: f.id, name, by: u.id });
        return;
      }
    }
  }
}
