/**
 * Deck = the link between this page and the computer-use agent (CU) that runs in PowerShell 7 on the
 * host's PC.  The page never talks to the agent directly from a guest: guests send "agent" messages
 * through the room, the room server (which lives in the HOST's browser) forwards them here, and this
 * file POSTs them to the loopback bridge the CU script opened (http://127.0.0.1:<port>, one random token).
 *
 *   guest / host chat  ──room──▶  SimServer.onAgentCmd  ──POST /cu/cmd──▶  CU (PowerShell)
 *   everybody's chat   ◀─room──   SimServer.agentPush   ◀──SSE /cu/events──  CU output
 */
import type { SimServer } from "./server";
import type { AgentEntry } from "./protocol";
import { Store, uid } from "./store";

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
    const rest = h.replace(/^#/, "").replace(/(^|&)(cu|pub)=[^&]*/g, "").replace(/^&/, "");
    history.replaceState(null, "", location.pathname + location.search + (rest ? "#" + rest : ""));
  } catch {
    /* a malformed address must never stop the app */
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
    private server: SimServer,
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
