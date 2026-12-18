import { RoomClient } from "./client";
import { deckPub } from "./deck";
import { listenLocal, connectLocal } from "./local";
import { STARTER_FILES } from "./languages";
import { createLoopbackPair, type Pipe } from "./pipe";
import type { AgentEntry, RoomMode, WriteMode } from "./protocol";
import { connectRelay, listenRelay } from "./relay";
import { SimServer } from "./server";
import { getSettings, iceForMode } from "./settings";
import { simBrowserCtl } from "./simdesktop";
import { Store, uid } from "./store";

export interface Session {
  client: RoomClient;
  server?: SimServer;
  role: "owner" | "guest";
  roomId: string;
  /** number of reachable public rendezvous brokers (owner only) */
  brokers: Store<number>;
  transports: { local: boolean; relay: boolean };
  /** set on a slave (从机) session: the pairing password the host pastes into its wall */
  pair?: { code: string; sim: boolean };
  stop(): void;
}

export interface CreateOpts {
  id: string;
  mode: RoomMode;
  writeMode: WriteMode;
  password?: string;
  local: boolean;
  relay: boolean;
  /** overrides the display name of the owner (used by slaves, so a wall of slaves shows distinct names) */
  ownerName?: string;
}

export function createRoom(o: CreateOpts): Session {
  const server = new SimServer({
    id: o.id,
    mode: o.mode,
    writeMode: o.writeMode,
    password: o.password || undefined,
    ownerName: o.ownerName || getSettings().name,
    files: STARTER_FILES,
    ice: (m) => iceForMode(m),
  });
  const brokers = new Store(0);
  const stops: (() => void)[] = [];
  if (o.local) stops.push(listenLocal(o.id, (p) => server.attach(p)));
  if (o.relay) stops.push(listenRelay(o.id, (p) => server.attach(p), (n) => brokers.set(n)));

  const [serverSide, clientSide] = createLoopbackPair();
  const client = new RoomClient();
  server.attachOwner(serverSide);
  client.connect(clientSide);

  const stop = () => {
    stops.splice(0).forEach((f) => f());
    client.leave();
    server.closeAll("Owner Left");
  };
  window.addEventListener("pagehide", stop, { once: true });
  return { client, server, role: "owner", roomId: o.id, brokers, transports: { local: o.local, relay: o.relay }, stop };
}

export function joinWithPipe(pipe: Pipe, id: string, password?: string): Session {
  const client = new RoomClient();
  client.connect(pipe, { id, password });
  window.addEventListener("pagehide", () => client.leave(), { once: true });
  return {
    client,
    role: "guest",
    roomId: id,
    brokers: new Store(0),
    transports: { local: false, relay: false },
    stop: () => client.leave(),
  };
}

export async function joinRoom(
  id: string,
  transport: "relay" | "local",
  password: string | undefined,
  onStatus: (s: string) => void,
  signal?: AbortSignal,
): Promise<Session> {
  const code = id.trim();
  const pipe = transport === "local" ? await connectLocal(code) : await connectRelay(code, onStatus, signal);
  const session = joinWithPipe(pipe, code, password);
  // if the owner drops out from under us (network change, sleep, flaky Wi-Fi) rebuild the pipe and re-join
  if (transport === "relay") session.client.reconnector = () => connectRelay(code, () => undefined);
  return session;
}

export const randomRoomId = () => {
  const a = new Uint8Array(5);
  crypto.getRandomValues(a);
  const pick = (n: number, s: string) => s[n % s.length];
  const words = ["alpha", "bravo", "cedar", "delta", "ember", "fjord", "gamma", "hazel", "ivory", "jolly", "karma", "lunar"];
  return `${words[a[0] % words.length]}-${words[a[1] % words.length]}-${pick(a[2], "23456789")}${pick(a[3], "abcdefghjkmnpqrstuvwxyz")}${pick(a[4], "23456789")}`;
};

/**
 * Where guests can open this app. A preview / dev / file address only works for its owner, so
 * the host may paste the real public address (Settings -> Public site address) and every invite
 * link is built from that. Query noise such as `?embed=true` is never copied into invites.
 */
export function siteBase(): string {
  const custom = getSettings().publicUrl.trim() || deckPub();
  let u: URL | null = null;
  if (custom) {
    try {
      u = new URL(/^[a-z][a-z0-9+.-]*:\/\//i.test(custom) ? custom : "https://" + custom);
    } catch {
      /* fall back to the current address */
    }
  }
  u ??= new URL(location.href);
  u.hash = "";
  u.search = "";
  // a bare "/repo" would redirect to "/repo/" on most hosts; start from the final address
  if (!u.pathname.endsWith("/") && !/\.[a-z0-9]+$/i.test(u.pathname)) u.pathname += "/";
  return u.toString();
}

export type Reach = "public" | "preview" | "local" | "file";

/** Can people on other networks open the address in the browser bar? (ignores the public-address override) */
export function reachability(): Reach {
  const { protocol, hostname } = location;
  if (protocol === "file:") return "file";
  if (deckPub()) return "public";
  if (/(^|\.)arena\.(site|ai)$/i.test(hostname)) return "preview";
  if (hostname === "localhost" || /^(127\.|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)/.test(hostname) || hostname.endsWith(".local")) return "local";
  return "public";
}

export function inviteLink(id: string, transport: "relay" | "local" = "relay", locked = false) {
  return `${siteBase()}#/r/${encodeURIComponent(id)}?t=${transport}${locked ? "&pw=1" : ""}`;
}

/* ------------------------------------------------------------------------------------------------
 * Slave (从机) pairing.  A slave runs `/pair` on the web page: it opens a private room whose code
 * IS the pairing password (80 random bits, so it cannot be guessed; brokers only ever see its
 * hash and the data lane is encrypted with a key derived from it), starts sharing at once, and
 * shows the password. The host pastes any number of such passwords into its wall and joins every
 * slave room as an ordinary guest - the same, unchanged transport the normal rooms use.
 * --------------------------------------------------------------------------------------------- */
const PAIR_ALPHABET = "23456789abcdefghjkmnpqrstuvwxyz"; // 31 symbols, no 0/1/i/l/o look-alikes

export function newPairCode(): string {
  const out: string[] = [];
  const buf = new Uint8Array(64);
  while (out.length < 16) {
    crypto.getRandomValues(buf);
    for (const b of buf) {
      if (b < 248 && out.length < 16) out.push(PAIR_ALPHABET[b % 31]); // 248 = 31 * 8: no modulo bias
    }
  }
  const t = out.join("");
  return `px-${t.slice(0, 4)}-${t.slice(4, 8)}-${t.slice(8, 12)}-${t.slice(12, 16)}`;
}

const PAIR_RE = /px-[a-z0-9]{4}-[a-z0-9]{4}-[a-z0-9]{4}-[a-z0-9]{4}/g;

/**
 * Pulls every pairing password out of whatever the user pasted: bare passwords (any case, with or
 * without spaces / missing dashes), several of them separated by space, comma or line break, or
 * a whole host link such as `https://…/#/p/px-….`
 */
export function parsePairCodes(raw: string): string[] {
  const found: string[] = [];
  const add = (c: string) => {
    if (!found.includes(c)) found.push(c);
  };
  const text = raw.toLowerCase();
  for (const m of text.match(PAIR_RE) ?? []) add(m);
  if (found.length) return found;
  // loose form: px followed by 16 symbols, whatever separates them (e.g. "PX K7M2 Q9XP 4TAB C3DE")
  const flat = text.replace(/[^a-z0-9]+/g, "");
  for (const m of flat.matchAll(/px([a-z0-9]{16})/g)) add(`px-${m[1].slice(0, 4)}-${m[1].slice(4, 8)}-${m[1].slice(8, 12)}-${m[1].slice(12, 16)}`);
  return found;
}

/** One-click address for the host: opens the wall with this slave already connecting. */
export function pairLink(code: string) {
  return `${siteBase()}#/p/${code}`;
}

export interface SlaveOpts {
  /** "screen" asks the browser for the real desktop, "sim" streams the built-in simulated browser */
  source: "screen" | "sim";
  name?: string;
  /** simulator: only reachable from this very browser (BroadcastChannel), needs no internet */
  localOnly?: boolean;
}

/**
 * Starts a slave: creates the pairing room and begins sharing. Call it straight from a click /
 * key handler so the browser still honours the screen-capture permission prompt.
 */
export function createSlave(o: SlaveOpts): Session {
  const code = newPairCode();
  const s = createRoom({
    id: code,
    mode: "stun",
    writeMode: "everyone",
    local: true,
    relay: !o.localOnly,
    ownerName: o.name?.trim() || undefined,
  });
  s.pair = { code, sim: o.source === "sim" };
  // pairing = the host may command this slave from its wall (the slave can switch it off in the agent panel;
  // it only has an effect while this page is linked to the slave's own computer-use agent)
  s.server?.agentSet({ remote: true });
  s.client.startShare(o.source, "browser").catch((e: Error) => {
    s.client.notify(e.name === "NotAllowedError" ? "屏幕共享被取消 / Screen sharing was cancelled — press “开始共享” to retry" : `Could not start sharing: ${e.message}`);
  });
  if (o.source === "sim") attachSimAgent(s);
  return s;
}

/**
 * A simulated slave behaves like a slave whose computer-use agent is linked: it accepts tasks from the
 * host wall and performs them in its fake browser, reporting progress exactly like the real agent does
 * (say lines, task start / done / stopped), so the wall's dispatch + progress tracking is the same code path.
 */
function attachSimAgent(s: Session) {
  const server = s.server;
  // the simulated stream is created synchronously inside startShare()
  const ctl = simBrowserCtl(s.client.store.get().localStream);
  if (!server || !ctl) return;
  const push = (e: Omit<AgentEntry, "id" | "ts">) => server.agentPush([{ id: uid(6), ts: Date.now(), ...e }]);
  server.agentSet({ linked: true, key: true, remote: true, remoteAllowed: true, machine: server.cfg.ownerName || "simulator" });
  server.onAgentCmd = (text) => {
    server.agentSet({ busy: true });
    push({ k: "task", t: text, state: "start" });
    void ctl
      .run(text, (line, c) => push({ k: "say", t: line, c }))
      .then((r) => {
        push({ k: "task", t: text, state: r === "done" ? "done" : "stopped" });
        if (ctl.pending() === 0) server.agentSet({ busy: false });
      });
  };
  server.onAgentStop = () => {
    ctl.stop();
    push({ k: "sys", t: "已停止当前任务和队列。" });
  };
  const stop = s.stop;
  s.stop = () => {
    ctl.stop();
    stop();
  };
}
