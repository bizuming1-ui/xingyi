import { RoomClient } from "./client";
import { deckPub } from "./deck";
import { listenLocal, connectLocal } from "./local";
import { STARTER_FILES } from "./languages";
import { createLoopbackPair, type Pipe } from "./pipe";
import type { RoomMode, WriteMode } from "./protocol";
import { connectRelay, listenRelay } from "./relay";
import { SimServer } from "./server";
import { getSettings, iceForMode } from "./settings";
import { Store } from "./store";

export interface Session {
  client: RoomClient;
  server?: SimServer;
  role: "owner" | "guest";
  roomId: string;
  /** number of reachable public rendezvous brokers (owner only) */
  brokers: Store<number>;
  transports: { local: boolean; relay: boolean };
  stop(): void;
}

export interface CreateOpts {
  id: string;
  mode: RoomMode;
  writeMode: WriteMode;
  password?: string;
  local: boolean;
  relay: boolean;
  /** display name of the owner (default: the name from Settings) */
  ownerName?: string;
}

export function createRoom(o: CreateOpts): Session {
  const server = new SimServer({
    id: o.id,
    mode: o.mode,
    writeMode: o.writeMode,
    password: o.password || undefined,
    ownerName: o.ownerName ?? getSettings().name,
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
