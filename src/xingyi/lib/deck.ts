/**
 * Deck = the link between this page and the computer-use agent (CU) that runs in PowerShell 7 on the
 * host's PC.  The page never talks to the agent directly from a guest: guests send "agent" messages
 * through the room, the room server (which lives in the HOST's browser) forwards them here, and this
 * file POSTs them to the loopback bridge the CU script opened (http://127.0.0.1:<port>, one random token).
 *
 *   guest / host chat  ──room──▶  SimServer.onAgentCmd  ──POST /cu/cmd──▶  CU (PowerShell)
 *   everybody's chat   ◀─room──   SimServer.agentPush   ◀──SSE /cu/events──  CU output
 */
import { AGENT_CFG0, type AgentCfg, type AgentEntry } from "./protocol";
import { Store, uid } from "./store";

/**
 * The part of a room server the agent link needs. `SimServer` satisfies it as is (room view), and so
 * does `WallDeck` below (host wall: no room of its own, only the chat dock on the right).
 */
export interface AgentHost {
  readonly agentCfg: AgentCfg;
  agentPush(entries: AgentEntry[]): void;
  agentSet(p: Partial<AgentCfg>): void;
  onAgentCmd?: (text: string, from: "host" | "remote", name: string) => void;
  onAgentStop?: () => void;
}

export interface BridgeInfo {
  base: string;
  token: string;
  /** the public address invite links must use when this page was opened from the loopback bridge */
  pub?: string;
}

const KEY = "xy.deck";

function load(): BridgeInfo | null {
  try {
    const raw = sessionStorage.getItem(KEY);
    if (!raw) return null;
    const v = JSON.parse(raw) as BridgeInfo;
    return v && typeof v.base === "string" && typeof v.token === "string" ? v : null;
  } catch {
    return null;
  }
}

/** current bridge (null = this page has no agent) */
export const deck = new Store<BridgeInfo | null>(load());

export function setBridge(info: BridgeInfo | null) {
  try {
    if (info) sessionStorage.setItem(KEY, JSON.stringify(info));
    else sessionStorage.removeItem(KEY);
  } catch {
    /* storage unavailable */
  }
  deck.set(info);
}

/** accepts "17341.<token>", "cu=17341.<token>" or the whole launch URL printed by the PowerShell script */
export function parseBridge(text: string): BridgeInfo | null {
  const m = text.match(/(?:cu=)?(\d{2,5})\.([0-9a-f]{32,128})/i);
  if (!m) return null;
  const pub = text.match(/[#&?]pub=([^&\s]+)/);
  let p: string | undefined;
  try {
    p = pub ? decodeURIComponent(pub[1]) : undefined;
  } catch {
    p = undefined;
  }
  return { base: `http://127.0.0.1:${m[1]}`, token: m[2].toLowerCase(), pub: p };
}

/** call once before the first render: picks #cu=<port>.<token>&pub=<url> out of the address and removes it */
export function captureBridgeFromHash() {
  try {
    const h = location.hash;
    if (!/[#&]cu=/.test(h)) return;
    const info = parseBridge(h.replace(/^#/, ""));
    if (info) setBridge({ ...info, pub: info.pub ?? deck.get()?.pub });
    if (/[#&]go=roles(&|$)/.test(h)) setRoles(true);
    const rest = h.replace(/^#/, "").replace(/(^|&)(cu|pub|go)=[^&]*/g, "").replace(/^&/, "");
    history.replaceState(null, "", location.pathname + location.search + (rest ? "#" + rest : ""));
  } catch {
    /* a malformed address must never stop the app */
  }
}

/* ------------------------------------------------------------------------------------------------
 * Auto link (CU 55): the PowerShell script opens this page as  http://127.0.0.1:<port>/#cu=<port>.<token>&go=roles
 * "go=roles" = skip the lobby and show the role choice (主机 / 从机) - or the share-screen console when this PC already
 * has a role. The page learns what the cluster is doing from ONE server-sent event kind ("cluster", a JSON snapshot that
 * never contains the pair code) and drives it with a few  /web ...  commands sent to the loopback bridge (this PC only).
 * --------------------------------------------------------------------------------------------- */
const GO_KEY = "xy.go";

function loadGo(): boolean {
  try {
    return sessionStorage.getItem(GO_KEY) === "1";
  } catch {
    return false;
  }
}

/** true = this tab was opened by the CU script and should show the role flow instead of the lobby */
export const goRoles = new Store<boolean>(loadGo());

export function setRoles(on: boolean) {
  try {
    sessionStorage.setItem(GO_KEY, on ? "1" : "0");
  } catch {
    /* storage unavailable */
  }
  goRoles.set(on);
}

export interface ClusterState {
  v: number;
  ver: string;
  role: "solo" | "master" | "slave";
  phase: string;
  name: string;
  ip: string;
  key: boolean;
  shareKey: boolean;
  fw: string;
  win: boolean;
  err: string;
  busy: string;
  wall: boolean;
  saved: string;
  sas: string;
  door: { on: boolean; open: boolean; until: number; port: number; count: number; last: string };
  slaves: { name: string; alive: boolean; busy: boolean; addr: string; key: boolean }[];
  master: { name: string; addr: string; connected: boolean; fault: string };
  seek: { on: boolean; state: string; err: string; cands: { k: string; name: string; open: boolean }[]; sas: string; rounds: number };
}

export type CuLink = "off" | "connecting" | "ok" | "lost";

/** newest cluster snapshot of the linked CU (null = none seen yet, e.g. an older CU without auto link) */
export const cluster = new Store<ClusterState | null>(null);
export const cuLink = new Store<CuLink>("off");

/** listens to the cluster events of the linked CU; returns the stop function */
export function watchCluster(): () => void {
  const info = deck.get();
  if (!info) return () => undefined;
  let stopped = false;
  let es: EventSource | undefined;
  let retry: ReturnType<typeof setTimeout> | undefined;
  let last = 0;
  let boot = "";
  cuLink.set("connecting");
  const open = () => {
    if (stopped) return;
    const src = new EventSource(`${info.base}/cu/events?t=${encodeURIComponent(info.token)}&since=${last}`);
    es = src;
    src.onopen = () => {
      cuLink.set("ok");
      // a restarted CU numbers its events from 1 again: start over so no snapshot is missed
      fetch(`${info.base}/cu/hello?t=${encodeURIComponent(info.token)}`, { cache: "no-store" })
        .then((r) => r.json())
        .then((h: { boot?: string }) => {
          if (stopped || es !== src) return;
          if (boot && h.boot && boot !== h.boot) {
            last = 0;
            cluster.set(null);
            src.close();
            open();
          }
          boot = h.boot ?? boot;
        })
        .catch(() => undefined);
    };
    src.onmessage = (m) => {
      try {
        const ev = JSON.parse(m.data) as { id?: number; k?: string; t?: string };
        if (typeof ev.id === "number") last = Math.max(last, ev.id);
        if (ev.k === "cluster" && ev.t) cluster.set(JSON.parse(ev.t) as ClusterState);
      } catch {
        /* ignore a malformed frame */
      }
    };
    src.onerror = () => {
      cuLink.set("lost");
      if (src.readyState === EventSource.CLOSED && !stopped) retry = setTimeout(open, 3000);
    };
  };
  open();
  return () => {
    stopped = true;
    clearTimeout(retry);
    es?.close();
    cuLink.set("off");
  };
}

/** sends one command line to the linked CU as the host of this page; null = accepted, otherwise the reason */
export async function cuSend(text: string): Promise<string | null> {
  const d = deck.get();
  if (!d) return "这个页面没有连接 Computer Use";
  try {
    const r = await fetch(`${d.base}/cu/cmd?t=${encodeURIComponent(d.token)}`, {
      method: "POST",
      headers: { "Content-Type": "text/plain;charset=UTF-8" },
      body: JSON.stringify({ text, from: "host", name: "页面" }),
    });
    const j = (await r.json().catch(() => ({}))) as { ok?: boolean; error?: string };
    return r.ok && j.ok ? null : (j.error ?? `HTTP ${r.status}`);
  } catch (e) {
    return (e as Error).message;
  }
}

const isLoopback = () => /^(127\.0\.0\.1|localhost|\[::1\])$/.test(location.hostname);

/** invite links must not point at 127.0.0.1: use the public address the launcher passed along */
export function deckPub(): string {
  const d = deck.get();
  return d?.pub && isLoopback() ? d.pub : "";
}

interface BridgeEvent {
  id: number;
  ts: number;
  k: string;
  t?: string;
  c?: string;
  x?: string;
}

interface Hello {
  ok: boolean;
  boot: string;
  busy: boolean;
  key: boolean;
  machine: string;
  remoteAllowed: boolean;
}

export class AgentLink {
  private es?: EventSource;
  private stopped = false;
  private lastId = 0;
  private boot = "";
  private retry?: ReturnType<typeof setTimeout>;

  constructor(
    private server: AgentHost,
    private info: BridgeInfo,
  ) {}

  private url(path: string, q = "") {
    return `${this.info.base}${path}?t=${encodeURIComponent(this.info.token)}${q}`;
  }

  private push(e: Omit<AgentEntry, "id" | "ts"> & { id?: string; ts?: number }) {
    this.server.agentPush([{ id: e.id ?? uid(6), ts: e.ts ?? Date.now(), ...e } as AgentEntry]);
  }

  async start() {
    this.server.onAgentCmd = (text, from, name) => void this.cmd(text, from, name);
    this.server.onAgentStop = () => void this.post("/cu/stop", {});
    await this.connect();
  }

  stop() {
    this.stopped = true;
    clearTimeout(this.retry);
    this.es?.close();
    this.server.onAgentCmd = undefined;
    this.server.onAgentStop = undefined;
    this.server.agentSet({ linked: false, busy: false });
  }

  private async connect() {
    if (this.stopped) return;
    try {
      const r = await fetch(this.url("/cu/hello"), { cache: "no-store" });
      if (!r.ok) throw new Error("HTTP " + r.status);
      const h = (await r.json()) as Hello;
      if (this.boot && this.boot !== h.boot) this.lastId = 0;
      this.boot = h.boot;
      this.server.agentSet({ linked: true, busy: h.busy, key: h.key, machine: h.machine, remoteAllowed: h.remoteAllowed, remote: h.remoteAllowed ? this.server.agentCfg.remote : false });
      this.open();
    } catch {
      this.server.agentSet({ linked: false, busy: false });
      this.retry = setTimeout(() => void this.connect(), 3000);
    }
  }

  private open() {
    this.es?.close();
    const es = new EventSource(this.url("/cu/events", `&since=${this.lastId}`));
    this.es = es;
    es.onmessage = (m) => {
      try {
        this.onEvent(JSON.parse(m.data) as BridgeEvent);
      } catch {
        /* ignore a malformed frame */
      }
    };
    es.onerror = () => {
      this.server.agentSet({ linked: false, busy: false });
      if (es.readyState === EventSource.CLOSED && !this.stopped) {
        this.retry = setTimeout(() => void this.connect(), 3000);
      }
    };
    es.onopen = () => this.server.agentSet({ linked: true });
  }

  private onEvent(ev: BridgeEvent) {
    if (ev.id <= this.lastId) return;
    this.lastId = ev.id;
    const base = { id: "b" + ev.id, ts: ev.ts };
    switch (ev.k) {
      case "say":
        this.push({ ...base, k: "say", t: ev.t ?? "", c: ev.c });
        return;
      case "task":
        this.push({ ...base, k: "task", t: ev.t ?? "", state: (ev.x as AgentEntry["state"]) || "start" });
        return;
      case "sys":
        this.push({ ...base, k: "sys", t: ev.t ?? "" });
        return;
      case "state":
        try {
          const s = JSON.parse(ev.x ?? "{}") as { busy?: boolean; key?: boolean };
          this.server.agentSet({ busy: !!s.busy, key: s.key !== false });
        } catch {
          /* ignore */
        }
        return;
    }
  }

  private async post(path: string, body: unknown): Promise<Response> {
    return fetch(this.url(path), { method: "POST", headers: { "Content-Type": "text/plain;charset=UTF-8" }, body: JSON.stringify(body) });
  }

  private async cmd(text: string, from: "host" | "remote", name: string) {
    try {
      const r = await this.post("/cu/cmd", { text, from, name });
      const j = (await r.json().catch(() => ({}))) as { ok?: boolean; error?: string; queued?: number };
      if (!r.ok || !j.ok) {
        this.push({ k: "sys", t: j.error ?? `The agent refused the command (HTTP ${r.status}).`, state: "error" });
      } else if ((j.queued ?? 0) > 0) {
        this.push({ k: "task", t: `queued (${j.queued} ahead)`, state: "queued" });
      }
    } catch (e) {
      this.push({ k: "sys", t: "Could not reach the local agent: " + (e as Error).message, state: "error" });
      this.server.agentSet({ linked: false });
      void this.connect();
    }
  }
}

/* ------------------------------------------------------------------------------------------------
 * Host wall command dock.
 *
 * The wall (主机屏幕墙) is not a room, so it has no room server to hang the agent link on. `WallDeck`
 * is a tiny stand-in with exactly the surface `AgentLink` needs: output of the host's CU (dispatch
 * plan, per-slave progress, summary) lands in `entries`, a command typed in the dock goes out via
 * `send()` → loopback bridge → host CU → its cluster scheduler → the slaves' CUs.
 * --------------------------------------------------------------------------------------------- */
export class WallDeck implements AgentHost {
  entries = new Store<AgentEntry[]>([]);
  cfg = new Store<AgentCfg>({ ...AGENT_CFG0, remote: true });
  onAgentCmd?: (text: string, from: "host" | "remote", name: string) => void;
  onAgentStop?: () => void;

  get agentCfg(): AgentCfg {
    return this.cfg.get();
  }
  agentPush(entries: AgentEntry[]) {
    if (entries.length) this.entries.set((l) => [...l, ...entries].slice(-400));
  }
  agentSet(p: Partial<AgentCfg>) {
    this.cfg.patch(p);
  }
  /** false = the host CU is not linked (nothing was sent) */
  send(text: string): boolean {
    const t = text.trim();
    if (!t || !this.cfg.get().linked || !this.onAgentCmd) return false;
    this.agentPush([{ id: uid(6), ts: Date.now(), k: "user", t, by: "wall", byName: "主机", color: "#a78bfa" }]);
    this.onAgentCmd(t, "host", "主机");
    return true;
  }
  stop() {
    this.onAgentStop?.();
  }
}

/* ------------------------------------------------------------------------------------------------
 * Task planner for the wall (used when commands go straight to the slaves' rooms instead of through
 * the host CU's cluster scheduler).  Deterministic and explainable - no model call:
 *
 *   "从机1搜索A;从机2搜索B"                 one task per slave, all at once
 *   "所有从机打开浏览器搜索江门"              the same task on every slave
 *   "主机打开浏览,搜索X,从机打开浏览器,搜索Y"  a segment starts at an actor word (主机 / 从机 / 从机N /
 *                                          a slave's name / 所有从机); the following comma-separated
 *                                          steps belong to it
 *   "搜索A;搜索B;搜索C"                     separate tasks (; 。 newline) go to the least loaded slaves
 *   "打开浏览器,搜索X"                       ONE task without an actor goes to ONE idle slave
 * --------------------------------------------------------------------------------------------- */
export interface PlanSlave {
  code: string;
  name: string;
  /** 0 = idle; bigger = busier (running / already assigned) */
  load: number;
}
export interface PlanItem {
  target: "slave" | "host";
  code?: string;
  name: string;
  text: string;
}
export interface Plan {
  items: PlanItem[];
  notes: string[];
}
export interface PlanOpts {
  /** text without an actor word: give it to one slave ("pick", commands) or to all ("all", chat) */
  free?: "pick" | "all";
  /** split on ; 。 and line breaks into independent tasks (commands) - off for chat */
  split?: boolean;
}

type Actor = { k: "all" } | { k: "host" } | { k: "any" } | { k: "slave"; code: string; name: string } | { k: "bad"; what: string };

const CN_NUM: Record<string, number> = { 一: 1, 二: 2, 两: 2, 三: 3, 四: 4, 五: 5, 六: 6, 七: 7, 八: 8, 九: 9, 十: 10 };
const isWord = (c: string) => /[A-Za-z0-9_-]/.test(c);

function readActor(clause: string, slaves: PlanSlave[]): { actor: Actor; rest: string } | null {
  const t = clause.trim();
  const at = t.startsWith("@");
  const c = t.replace(/^@/, "").replace(/^请\s*/, "");
  if (!c) return null;
  const tail = (n: number) =>
    c
      .slice(n)
      .replace(/^\s*[:：]\s*/, "")
      .replace(/^(请|来|去|负责)\s*/, "")
      .trim();
  // a slave's own name (longest first, so "模拟从机-10" wins over "模拟从机-1")
  for (const s of [...slaves].sort((a, b) => b.name.length - a.name.length)) {
    if (!s.name || !c.toLowerCase().startsWith(s.name.toLowerCase())) continue;
    const next = c.charAt(s.name.length);
    if (next && isWord(next) && isWord(s.name.slice(-1))) continue;
    return { actor: { k: "slave", code: s.code, name: s.name }, rest: tail(s.name.length) };
  }
  let m = c.match(/^(所有的?从机|全部从机|每台从机|全体从机|各从机|所有电脑|所有机器|everyone|all slaves)(?![A-Za-z])/i);
  // bare "所有/全体/大家/all" only count with an "@" or a clear "…都/一起/同时" (so "大家好" stays a greeting)
  if (!m) m = at ? c.match(/^(所有|全体|全部|大家|everyone|all)(?![A-Za-z])/i) : c.match(/^(所有|全体|全部|大家)(?=\s*(都|一起|同时|并行|同步))/);
  if (m) return { actor: { k: "all" }, rest: tail(m[0].length) };
  m = c.match(/^(主机|本机|host)(?![A-Za-z])/i);
  if (m) return { actor: { k: "host" }, rest: tail(m[0].length) };
  m = c.match(/^(?:从机|slave)\s*(\d+|[一二两三四五六七八九十])(?!\d)/i);
  if (m) {
    const n = /^\d+$/.test(m[1]) ? Number(m[1]) : CN_NUM[m[1]];
    const s = slaves[n - 1];
    return { actor: s ? { k: "slave", code: s.code, name: s.name } : { k: "bad", what: `没有第 ${n} 台从机(现在在线 ${slaves.length} 台)` }, rest: tail(m[0].length) };
  }
  m = c.match(/^(?:从机|slave)(?![A-Za-z])/i);
  if (m) return { actor: { k: "any" }, rest: tail(m[0].length) };
  return null;
}

export function planTasks(input: string, slaves: PlanSlave[], o: PlanOpts = {}): Plan {
  const free = o.free ?? "pick";
  const notes: string[] = [];
  const items: PlanItem[] = [];
  const text = input.trim();
  if (!text) return { items, notes };

  interface Seg {
    actor: Actor | null;
    body: string;
    orig: string;
  }
  const segs: Seg[] = [];
  const lines = o.split === false ? [text] : text.split(/[\n;；。]+/).map((l) => l.trim()).filter(Boolean);
  for (const line of lines) {
    const toks = line.split(/([,，])/); // clause, separator, clause, …
    let cur: Seg | null = null;
    for (let i = 0; i < toks.length; i += 2) {
      const clause = toks[i];
      const sep = i > 0 ? toks[i - 1] : "";
      const a = readActor(clause, slaves);
      if (a) {
        cur = { actor: a.actor, body: a.rest, orig: clause.trim() };
        segs.push(cur);
      } else if (cur) {
        cur.body += (cur.body ? sep : "") + clause.trim();
        cur.orig += sep + clause.trim();
      } else {
        cur = { actor: null, body: clause.trim(), orig: clause.trim() };
        segs.push(cur);
      }
    }
  }

  const load = new Map(slaves.map((s) => [s.code, s.load]));
  const bump = (code: string) => load.set(code, (load.get(code) ?? 0) + 1);
  const pick = (): PlanSlave | null => {
    let best: PlanSlave | null = null;
    for (const s of slaves) if (!best || (load.get(s.code) ?? 0) < (load.get(best.code) ?? 0)) best = s;
    if (best) bump(best.code);
    return best;
  };

  // pass 1: everything with an explicit actor (so free tasks can steer around those slaves)
  const later: Seg[] = [];
  for (const seg of segs) {
    const a = seg.actor;
    if (a && a.k === "bad") {
      notes.push(a.what);
    } else if (!a || a.k === "any") {
      later.push(seg);
    } else if (!seg.body) {
      notes.push(`「${seg.orig}」后面没有内容,已忽略`);
    } else if (a.k === "host") {
      items.push({ target: "host", name: "主机", text: seg.orig });
    } else if (a.k === "all") {
      if (!slaves.length) notes.push("没有在线的从机");
      for (const s of slaves) {
        bump(s.code);
        items.push({ target: "slave", code: s.code, name: s.name, text: seg.body });
      }
    } else {
      bump(a.code);
      items.push({ target: "slave", code: a.code, name: a.name, text: seg.body });
    }
  }
  // pass 2: "从机…" / no actor → the least loaded slave
  for (const seg of later) {
    if (!seg.body) {
      notes.push(`「${seg.orig}」后面没有内容,已忽略`);
      continue;
    }
    if (!slaves.length) {
      notes.push("没有在线的从机");
      continue;
    }
    if (!seg.actor && free === "all") {
      for (const s of slaves) items.push({ target: "slave", code: s.code, name: s.name, text: seg.body });
      continue;
    }
    const s = pick()!;
    items.push({ target: "slave", code: s.code, name: s.name, text: seg.body });
  }
  if (items.length === 1 && segs.length === 1 && !segs[0].actor && slaves.length > 1 && free === "pick") {
    notes.push("没有指明谁来做:已分给最空闲的一台。想让每台都做,请说「所有从机…」;想分开做,用「从机1…;从机2…」或用分号隔开多个任务。");
  }
  return { items, notes };
}
