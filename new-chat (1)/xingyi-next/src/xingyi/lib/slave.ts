import { newPairCode, parsePairCodes, type PairTransport } from "./pair";
import { createRoom, type Session } from "./session";
import { Store } from "./store";

/**
 * Slave side (从机) of the pairing flow. One command → one pair code + a live screen share.
 *
 * It re-uses the room machinery that already existed (SimServer + RoomClient + serverless relay):
 * the slave simply opens a private room whose id is the pair code and shares its screen into it.
 * The host's "screen wall" joins that room as a viewer. Nothing in the old code paths changes.
 */
export type SlavePhase = "idle" | "starting" | "live" | "paused" | "error";
export type ShareSource = "screen" | "sim";

export interface SlaveState {
  phase: SlavePhase;
  /** pair code of the current room ("" = none yet) */
  code: string;
  name: string;
  source?: ShareSource;
  /** names of the hosts currently watching */
  viewers: string[];
  /** reachable rendezvous channels (relay transport only) */
  brokers: number;
  error?: string;
  since?: number;
}

export interface SlaveOpts {
  transport: PairTransport;
  /** remember the pair code in this browser so a page reload keeps the same code */
  persist: boolean;
  name?: string;
}

const CODE_KEY = "xy.slave.code";
const NAME_KEY = "xy.slave.name";

const store = {
  get(k: string): string {
    try {
      return localStorage.getItem(k) ?? "";
    } catch {
      return "";
    }
  },
  set(k: string, v: string) {
    try {
      if (v) localStorage.setItem(k, v);
      else localStorage.removeItem(k);
    } catch {
      /* storage unavailable: the code simply is not remembered */
    }
  },
};

export const defaultSlaveName = () => {
  let n = store.get(NAME_KEY);
  if (!n) {
    n = `从机-${Math.floor(1000 + Math.random() * 9000)}`;
    store.set(NAME_KEY, n);
  }
  return n;
};

/** turns the browser's cryptic capture errors into a sentence a person can act on */
export function explainShareError(e: unknown): string {
  const err = e as { name?: string; message?: string };
  if (err?.name === "NotAllowedError" || err?.name === "AbortError") return "没有选择要共享的屏幕(或浏览器拒绝了权限)。请再运行一次 share,并在弹窗里选一块屏幕后点“共享”。";
  if (err?.name === "NotFoundError") return "浏览器没有找到可共享的屏幕。";
  if (err?.name === "NotReadableError") return "系统阻止了屏幕捕获(macOS 请在 系统设置 → 隐私与安全 → 屏幕录制 里允许浏览器)。";
  return err?.message || "无法开始屏幕共享";
}

export class SlaveLink {
  state = new Store<SlaveState>({ phase: "idle", code: "", name: "", viewers: [], brokers: 0 });
  private session?: Session;
  private unsubs: (() => void)[] = [];
  private busy = false;
  /** a room that is still flushing its goodbye to the hosts (see closeRoom) */
  private closing?: Promise<void>;

  constructor(private opts: SlaveOpts) {
    const code = opts.persist ? this.savedCode() : "";
    this.state.patch({ name: opts.name ?? defaultSlaveName(), code });
  }

  private savedCode(): string {
    const c = parsePairCodes(store.get(CODE_KEY))[0];
    return c && c.transport === this.opts.transport ? c.code : "";
  }

  get name() {
    return this.state.get().name;
  }

  setName(n: string) {
    const name = n.trim().slice(0, 32);
    if (!name) return;
    if (this.opts.persist) store.set(NAME_KEY, name);
    this.state.patch({ name });
    this.session?.client.setName(name);
  }

  /**
   * Start (or resume) sharing. MUST be called straight from a click / key handler: browsers only
   * show the screen picker while the user gesture is fresh, so there is deliberately no `await`
   * between this call and `getDisplayMedia`.
   */
  async share(source: ShareSource = "screen"): Promise<string> {
    const cur = this.state.get();
    if (this.busy || cur.phase === "starting") throw new Error("正在启动,请稍候…");
    if (cur.phase === "live") return cur.code;
    this.busy = true;
    const fresh = !this.session;
    try {
      // only after stop/renew: let the previous room finish saying goodbye (<1 s) so the code can be reused cleanly
      if (this.closing) await this.closing;
      if (!this.session) {
        const pc = cur.code ? parsePairCodes(cur.code)[0] : undefined;
        const p = pc ?? newPairCode(this.opts.transport);
        this.state.patch({ phase: "starting", code: p.code, error: undefined, source, viewers: [] });
        if (this.opts.persist) store.set(CODE_KEY, p.code);
        this.open(p.room);
      } else {
        this.state.patch({ phase: "starting", error: undefined, source });
      }
      await this.session!.client.startShare(source);
      this.state.patch({ phase: "live", since: Date.now() });
      this.sync();
      return this.state.get().code;
    } catch (e) {
      const msg = explainShareError(e);
      // a half-created room that never shared anything is useless: close it, keep the code for next time
      if (fresh) this.closeRoom();
      this.state.patch({ phase: "error", error: msg });
      throw new Error(msg);
    } finally {
      this.busy = false;
    }
  }

  private open(room: string) {
    const relay = this.opts.transport === "relay";
    const s = createRoom({
      id: room,
      mode: "stun",
      writeMode: "selected",
      local: !relay,
      relay,
      ownerName: this.state.get().name,
    });
    this.session = s;
    this.unsubs.push(
      s.client.store.subscribe(() => this.sync()),
      s.brokers.subscribe(() => this.sync()),
    );
  }

  /** mirror the room's state into the slave's own store */
  private sync() {
    const s = this.session;
    if (!s) return;
    const st = s.client.state;
    const cur = this.state.get();
    const viewers = (st.room?.users ?? []).filter((u) => !u.you).map((u) => u.name);
    let phase = cur.phase;
    if (cur.phase === "live" || cur.phase === "paused") phase = st.localStream ? "live" : "paused";
    if (st.status === "closed") phase = "idle";
    const same = phase === cur.phase && s.brokers.get() === cur.brokers && viewers.join("\n") === cur.viewers.join("\n");
    if (!same) this.state.patch({ phase, viewers, brokers: s.brokers.get() });
  }

  /** stop sharing and close the room; the pair code stays remembered (run share again to reuse it) */
  stop() {
    this.closeRoom();
    this.state.patch({ phase: "idle", viewers: [], brokers: 0, error: undefined, since: undefined });
  }

  /** forget the code: every host that still has it loses access, next share makes a new one */
  renew() {
    this.closeRoom();
    if (this.opts.persist) store.set(CODE_KEY, "");
    this.state.patch({ phase: "idle", code: "", viewers: [], brokers: 0, error: undefined, since: undefined });
  }

  private closeRoom() {
    this.unsubs.splice(0).forEach((f) => f());
    const s = this.session;
    this.session = undefined;
    if (!s) return;
    // 1. stop capturing at once: the browser's "sharing" indicator must disappear the moment the user says stop
    try {
      s.client.stopShare();
    } catch {
      /* not sharing */
    }
    // 2. tell the hosts the room is closing, and only then tear the transports down. Stopping the transports
    //    first would cut the very channel the goodbye travels on, and every host tile would stay "live" for ~50 s.
    try {
      s.server?.closeAll("Owner Left");
    } catch {
      /* already closed */
    }
    const done = new Promise<void>((resolve) =>
      setTimeout(() => {
        try {
          s.stop();
        } catch {
          /* already closed */
        }
        if (this.closing === done) this.closing = undefined;
        resolve();
      }, 900),
    );
    this.closing = done;
  }
}

/** the one slave instance of this browser tab (the console page and the Lobby share it) */
let single: SlaveLink | undefined;
export const slave = () => (single ??= new SlaveLink({ transport: "relay", persist: true }));
