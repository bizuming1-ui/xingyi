/**
 * Screen wall = one room per slave PC, the master joins all of them.
 *
 *   slave   WallSlave.start()  ──▶ createRoom(id = password) + share the screen      (a normal Xingyi room)
 *   master  WallHub.add(code)  ──▶ joinRoom(id = password) for every slave on the wall (a normal Xingyi guest)
 *
 * Nothing new is invented on the wire: rendezvous (4 MQTT brokers + ntfy), the encrypted broker lane,
 * WebRTC negotiation with ICE restarts, the automatic low-frame-rate fallback picture and the reconnect
 * logic are the proven 44.0-era room code in client.ts / relay.ts / server.ts. This file only
 *   - gives each slave its own room whose id is the pairing password,
 *   - lets the master hold several such rooms at once and keep re-joining a slave that restarts,
 *   - races the same-browser transport (BroadcastChannel) against the internet transport.
 */
import type { Session } from "../lib/session";
import { createRoom, joinRoom } from "../lib/session";
import { getSettings } from "../lib/settings";
import { Store } from "../lib/store";
import { createVirtualDesktop } from "./simdesk";
import { newCode, parseCode, roomOf } from "./wallcode";

const sleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

/* ================================================================== slave */

export type SlavePhase = "idle" | "starting" | "sharing" | "paused" | "error";

export interface Viewer {
  id: string;
  name: string;
}

export interface SlaveState {
  phase: SlavePhase;
  code: string;
  name: string;
  source: "" | "screen" | "sim";
  viewers: Viewer[];
  note: string;
  startedAt: number;
}

const SLAVE_IDLE: SlaveState = { phase: "idle", code: "", name: "", source: "", viewers: [], note: "", startedAt: 0 };
const SAVED_CODE = "xy.wall.slave.code";

const ss = {
  get: (k: string) => {
    try {
      return sessionStorage.getItem(k);
    } catch {
      return null;
    }
  },
  set: (k: string, v: string | null) => {
    try {
      if (v === null) sessionStorage.removeItem(k);
      else sessionStorage.setItem(k, v);
    } catch {
      /* storage unavailable */
    }
  },
};

/** human explanation of why getDisplayMedia failed */
export function explainShareError(e: unknown): string {
  const err = e as { name?: string; message?: string };
  switch (err?.name) {
    case "NotAllowedError":
      return "没有选择屏幕:你点了取消,或浏览器/系统禁止了屏幕录制(macOS:系统设置 → 隐私与安全 → 屏幕录制 → 允许浏览器,然后重启浏览器)。再运行一次 /share 即可。";
    case "NotFoundError":
      return "没有找到可共享的屏幕。";
    case "NotReadableError":
      return "系统拒绝读取屏幕(可能被其它程序占用)。";
    case "AbortError":
      return "屏幕共享被中断,再运行一次 /share。";
    default:
      return err?.message || "无法开始屏幕共享";
  }
}

export class WallSlave {
  state = new Store<SlaveState>(SLAVE_IDLE);
  session: Session | null = null;
  private unsub?: () => void;

  get active() {
    return this.state.get().phase !== "idle" && this.state.get().phase !== "error";
  }

  /**
   * Create the slave's room, show its password and ask the browser for the screen.
   * For source "screen" this MUST run synchronously inside a click / Enter handler
   * (browsers only allow the screen picker after a user gesture); everything before the
   * getDisplayMedia call is synchronous on purpose.
   */
  start(o: { source: "screen" | "sim"; name?: string; fresh?: boolean; code?: string; hue?: number }): string {
    this.teardown();
    const saved = o.source === "screen" && !o.fresh ? ss.get(SAVED_CODE) : null;
    const code = o.code ?? (saved && parseCode(saved).ok ? saved : newCode());
    if (o.source === "screen") ss.set(SAVED_CODE, code);
    const name = (o.name?.trim() || getSettings().name || "从机").slice(0, 24);

    const session = createRoom({ id: roomOf(code), mode: "stun", writeMode: "everyone", local: true, relay: true });
    this.session = session;
    session.client.setName(name);
    this.state.set({ phase: "starting", code, name, source: o.source, viewers: [], note: "请在浏览器弹出的窗口里选择要共享的屏幕…", startedAt: Date.now() });

    const sync = () => {
      if (this.session !== session) return;
      const st = session.client.state;
      const viewers = (st.room?.users ?? []).filter((u) => !u.you).map((u) => ({ id: u.id, name: u.name }));
      const cur = this.state.get();
      let phase = cur.phase;
      let note = cur.note;
      if (st.localStream && (phase === "starting" || phase === "paused")) {
        phase = "sharing";
        note = "";
      } else if (!st.localStream && phase === "sharing") {
        phase = "paused";
        note = "屏幕共享已停止(浏览器的“停止共享”按钮)。运行 /share 继续,密码不变。";
      }
      if (viewers.length !== cur.viewers.length || viewers.some((v, i) => v.id !== cur.viewers[i]?.id || v.name !== cur.viewers[i]?.name) || phase !== cur.phase || note !== cur.note) {
        this.state.patch({ viewers, phase, note });
      }
    };
    this.unsub = session.client.store.subscribe(sync);

    const custom = o.source === "sim" ? createVirtualDesktop(name, o.hue ?? Math.floor(Math.random() * 360)) : undefined;
    // synchronous up to the getDisplayMedia call inside startShare
    session.client.startShare(o.source, custom).then(sync, (e) => {
      if (this.session !== session) return;
      custom?.stop();
      this.teardown();
      this.state.set({ ...SLAVE_IDLE, phase: "error", note: explainShareError(e) });
    });
    return code;
  }

  /** continue sharing in the same room after the browser's own “stop sharing” (password unchanged); needs a user gesture */
  reshare(): boolean {
    const s = this.session;
    if (!s) return false;
    this.state.patch({ phase: "starting", note: "请选择要共享的屏幕…" });
    s.client.startShare("screen").catch((e) => {
      if (this.session === s) this.state.patch({ phase: "paused", note: explainShareError(e) });
    });
    return true;
  }

  /** kick everybody who is connected right now (the password stays valid for new connections) */
  kickAll(): number {
    const s = this.session;
    if (!s) return 0;
    const others = (s.client.state.room?.users ?? []).filter((u) => !u.you);
    others.forEach((u) => s.client.kick(u.id));
    return others.length;
  }

  stop() {
    this.teardown();
    ss.set(SAVED_CODE, null);
    this.state.set(SLAVE_IDLE);
  }

  private teardown() {
    this.unsub?.();
    this.unsub = undefined;
    const s = this.session;
    this.session = null;
    try {
      s?.stop();
    } catch {
      /* already closed */
    }
  }
}

/* ================================================================== master */

export type SlavePhaseM = "connecting" | "waiting" | "online";

export interface WallSlaveEntry {
  id: string;
  code: string;
  room: string;
  origin: "user" | "sim";
  phase: SlavePhaseM;
  note: string;
  session: Session | null;
  since: number;
  attempts: number;
}

export type AddResult = { ok: true; entry: WallSlaveEntry; dup: boolean } | { ok: false; reason: string };

const CODES_KEY = "xy.wall.codes";
export const MAX_SLAVES = 16;

/** `local: false` forces the internet path only (used by the self test to prove it without the shortcut) */
export const wallOpts = { local: true };

/** join one slave's room: same-browser transport and internet transport race, first one wins */
function connectBoth(room: string, onNote: (s: string) => void, signal: AbortSignal): Promise<Session> {
  return new Promise<Session>((resolve, reject) => {
    const ac = new AbortController();
    let done = false;
    let fails = 0;
    const onAbort = () => {
      ac.abort();
      if (!done) {
        done = true;
        reject(new Error("Cancelled"));
      }
    };
    signal.addEventListener("abort", onAbort);
    const settle = (s: Session) => {
      if (done) {
        s.stop();
        return;
      }
      done = true;
      signal.removeEventListener("abort", onAbort);
      ac.abort(); // cancels the transport that lost the race
      resolve(s);
    };
    const fail = (e: unknown) => {
      fails++;
      if (fails >= 2 && !done) {
        done = true;
        signal.removeEventListener("abort", onAbort);
        reject(e instanceof Error ? e : new Error(String(e)));
      }
    };
    if (wallOpts.local) joinRoom(room, "local", undefined, () => undefined).then(settle, fail);
    else fails = 1;
    joinRoom(room, "relay", undefined, onNote, ac.signal).then(settle, fail);
  });
}

function waitClosed(s: Session, signal: AbortSignal): Promise<void> {
  return new Promise<void>((resolve) => {
    let unsub: () => void = () => undefined;
    const finish = () => {
      unsub();
      signal.removeEventListener("abort", finish);
      resolve();
    };
    const check = () => {
      if (s.client.state.status === "closed") finish();
    };
    signal.addEventListener("abort", finish);
    unsub = s.client.store.subscribe(check);
    check();
  });
}

export class WallHub {
  slaves = new Store<WallSlaveEntry[]>([]);
  /** id of the slave shown large (null = even grid) */
  focus = new Store<string | null>(null);
  private aborts = new Map<string, AbortController>();
  private seq = 0;

  get list() {
    return this.slaves.get();
  }

  private patch(id: string, p: Partial<WallSlaveEntry>) {
    this.slaves.set((l) => l.map((e) => (e.id === id ? { ...e, ...p } : e)));
  }

  /** add one password; it starts connecting at once and keeps retrying until removed */
  add(text: string, origin: "user" | "sim" = "user"): AddResult {
    const p = parseCode(text);
    if (!p.ok) return { ok: false, reason: p.reason };
    const have = this.list.find((e) => e.code === p.code);
    if (have) return { ok: true, entry: have, dup: true };
    if (this.list.length >= MAX_SLAVES) return { ok: false, reason: `屏幕墙最多同时显示 ${MAX_SLAVES} 台从机` };
    const entry: WallSlaveEntry = { id: `s${++this.seq}-${p.code.slice(-4)}`, code: p.code, room: p.room, origin, phase: "connecting", note: "正在寻找从机…", session: null, since: Date.now(), attempts: 0 };
    this.slaves.set((l) => [...l, entry]);
    this.persist();
    const ac = new AbortController();
    this.aborts.set(entry.id, ac);
    void this.run(entry.id, entry.room, ac.signal);
    return { ok: true, entry, dup: false };
  }

  remove(id: string) {
    const e = this.list.find((x) => x.id === id);
    if (!e) return false;
    this.aborts.get(id)?.abort();
    this.aborts.delete(id);
    try {
      e.session?.stop();
    } catch {
      /* already closed */
    }
    this.slaves.set((l) => l.filter((x) => x.id !== id));
    if (this.focus.get() === id) this.focus.set(null);
    this.persist();
    return true;
  }

  clear(origin?: "user" | "sim") {
    this.list.filter((e) => !origin || e.origin === origin).forEach((e) => this.remove(e.id));
  }

  /** put back the passwords of the last visit (a page reload must not make the wall go blank) */
  restore(): number {
    let n = 0;
    try {
      const raw = JSON.parse(localStorage.getItem(CODES_KEY) ?? "[]") as unknown;
      if (Array.isArray(raw)) {
        for (const c of raw) if (typeof c === "string" && this.add(c).ok) n++;
      }
    } catch {
      /* corrupt storage: start with an empty wall */
    }
    return n;
  }

  private persist() {
    try {
      localStorage.setItem(CODES_KEY, JSON.stringify(this.list.filter((e) => e.origin === "user").map((e) => e.code)));
    } catch {
      /* storage unavailable */
    }
  }

  /** connect → watch → reconnect, for the whole life of the entry */
  private async run(id: string, room: string, signal: AbortSignal) {
    let attempt = 0;
    while (!signal.aborted) {
      attempt++;
      this.patch(id, { phase: attempt === 1 ? "connecting" : "waiting", attempts: attempt, session: null, note: attempt === 1 ? "正在寻找从机…" : "等待从机上线…(从机需保持共享页面打开)" });
      try {
        const s = await connectBoth(room, (n) => !signal.aborted && this.patch(id, { note: n }), signal);
        if (signal.aborted) {
          s.stop();
          return;
        }
        this.patch(id, { phase: "online", session: s, note: "", since: Date.now() });
        attempt = 0;
        await waitClosed(s, signal);
        const why = s.client.state.reason;
        try {
          s.stop();
        } catch {
          /* closed already */
        }
        if (signal.aborted) return;
        this.patch(id, { phase: "waiting", session: null, note: `从机已断开${why ? `(${why})` : ""},自动重连中…` });
      } catch (e) {
        if (signal.aborted) return;
        this.patch(id, { phase: "waiting", session: null, note: "还没找到这台从机,继续等待…" });
        void e;
      }
      await sleep(Math.min(8000, 1500 + attempt * 500));
    }
  }
}

/** one shared instance for the page (state survives switching between tabs of the wall UI) */
export const wallHub = new WallHub();
export const wallSlave = new WallSlave();
