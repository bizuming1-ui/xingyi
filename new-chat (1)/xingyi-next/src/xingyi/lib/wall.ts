import { parsePairCodes, type PairCode, type PairTransport } from "./pair";
import { joinRoom, type Session } from "./session";
import { Store } from "./store";

/**
 * Host side (主机) of the pairing flow: the screen wall.
 *
 * Every pasted pair code becomes one *entry*. An entry joins that slave's room as an ordinary
 * guest (the existing joinRoom / RoomClient / Stage code), and keeps doing so until the host
 * removes it: if the slave is not online yet, the slave restarts, or the network drops, the entry
 * simply retries with back-off. Any number of entries can run side by side.
 */
export type WallPhase = "connecting" | "waiting" | "live" | "retrying";

export interface WallEntry {
  room: string;
  code: string;
  transport: PairTransport;
  addedAt: number;
  phase: WallPhase;
  /** human readable progress / reason line */
  note: string;
  /** the slave's display name once known */
  name: string;
  tries: number;
  session?: Session;
}

const KEY = "xy.wall.v1";

interface Ctl {
  stopped: boolean;
  abort: AbortController;
  wake?: () => void;
}

class Wall {
  entries = new Store<WallEntry[]>([]);
  private ctls = new Map<string, Ctl>();
  private started = false;

  /** restore the codes the host had open before (relay codes only; simulated ones are per tab) */
  start() {
    if (this.started) return;
    this.started = true;
    try {
      const saved = JSON.parse(localStorage.getItem(KEY) ?? "[]") as string[];
      if (Array.isArray(saved)) saved.forEach((c) => typeof c === "string" && this.addText(c, false));
    } catch {
      /* corrupt storage: start empty */
    }
  }

  /** add every pair code found in `text`; returns how many were new and how many were already there */
  addText(text: string, persist = true): { added: PairCode[]; known: PairCode[]; found: number } {
    const found = parsePairCodes(text);
    const added: PairCode[] = [];
    const known: PairCode[] = [];
    for (const p of found) {
      if (this.ctls.has(p.room)) known.push(p);
      else {
        this.add(p);
        added.push(p);
      }
    }
    if (persist && added.length) this.save();
    return { added, known, found: found.length };
  }

  private add(p: PairCode) {
    const e: WallEntry = {
      room: p.room,
      code: p.code,
      transport: p.transport,
      addedAt: Date.now(),
      phase: "connecting",
      note: "正在寻找从机…",
      name: "",
      tries: 0,
    };
    this.entries.set((l) => [...l, e]);
    const ctl: Ctl = { stopped: false, abort: new AbortController() };
    this.ctls.set(p.room, ctl);
    void this.run(p.room, p.transport, ctl);
  }

  remove(room: string) {
    const ctl = this.ctls.get(room);
    if (!ctl) return;
    ctl.stopped = true;
    ctl.abort.abort();
    ctl.wake?.();
    this.ctls.delete(room);
    const e = this.entries.get().find((x) => x.room === room);
    this.entries.set((l) => l.filter((x) => x.room !== room));
    try {
      e?.session?.stop();
    } catch {
      /* already closed */
    }
    this.save();
  }

  removeAll() {
    [...this.ctls.keys()].forEach((r) => this.remove(r));
  }

  /** skip the back-off and try right now */
  retry(room: string) {
    this.ctls.get(room)?.wake?.();
  }

  has(room: string) {
    return this.ctls.has(room);
  }

  private save() {
    try {
      const codes = this.entries.get().filter((e) => e.transport === "relay").map((e) => e.code);
      localStorage.setItem(KEY, JSON.stringify(codes));
    } catch {
      /* storage unavailable */
    }
  }

  private patch(room: string, p: Partial<WallEntry>) {
    this.entries.set((l) => l.map((e) => (e.room === room ? { ...e, ...p } : e)));
  }

  private sleep(ctl: Ctl, ms: number) {
    return new Promise<void>((resolve) => {
      const t = setTimeout(done, ms);
      function done() {
        clearTimeout(t);
        ctl.wake = undefined;
        resolve();
      }
      ctl.wake = done;
    });
  }

  private async run(room: string, transport: PairTransport, ctl: Ctl) {
    let fails = 0;
    while (!ctl.stopped) {
      this.patch(room, { phase: fails ? "retrying" : "connecting", note: fails ? `重新连接中…(第 ${fails + 1} 次)` : "正在寻找从机…" });
      let session: Session;
      try {
        session = await joinRoom(room, transport, undefined, (s) => !ctl.stopped && this.patch(room, { note: s }), ctl.abort.signal);
      } catch (err) {
        if (ctl.stopped) return;
        fails++;
        const why = (err as Error)?.message ?? "";
        this.patch(room, {
          phase: "retrying",
          tries: fails,
          note: /not found|No room/i.test(why)
            ? "还没找到这台从机:请确认配对码无误,且从机的网页保持打开并已运行 share。每隔几秒自动重试。"
            : `连接失败:${why || "未知原因"} · 自动重试中`,
        });
        await this.sleep(ctl, Math.min(12000, 1500 * fails));
        continue;
      }
      if (ctl.stopped) {
        session.stop();
        return;
      }
      fails = 0;
      this.patch(room, { session, tries: 0 });
      const reason = await this.watch(room, session, ctl);
      try {
        session.stop();
      } catch {
        /* already closed */
      }
      if (ctl.stopped) return;
      this.patch(room, { session: undefined, phase: "retrying", note: reason || "连接中断,正在重连…" });
      await this.sleep(ctl, 1500);
    }
  }

  /** mirror the guest client's state into the entry; resolves when the session is finally closed */
  private watch(room: string, session: Session, ctl: Ctl): Promise<string> {
    return new Promise((resolve) => {
      const apply = () => {
        const st = session.client.state;
        if (st.status === "closed") {
          off();
          resolve(st.reason ?? "");
          return;
        }
        const peer = (st.room?.users ?? []).find((u) => !u.you);
        if (st.status === "connecting") this.patch(room, { phase: "connecting", note: st.note ?? "正在加入从机…" });
        else if (peer?.streaming) this.patch(room, { phase: "live", note: "", name: peer.name });
        else this.patch(room, { phase: "waiting", note: peer ? "从机已在线,但还没开始共享屏幕:请在从机网页运行 share。" : "已连接,等待从机…", name: peer?.name ?? "" });
      };
      const off = session.client.store.subscribe(apply);
      // "retry now" and "remove" both wake the watcher, which ends this session and lets run() decide
      ctl.wake = () => {
        off();
        resolve("");
      };
      apply();
    });
  }
}

export const wall = new Wall();
