import { RoomClient } from "./client";
import { listenLocal, connectLocal } from "./local";
import { STARTER_FILES } from "./languages";
import { createLoopbackPair, type Pipe } from "./pipe";
import type { RoomMode, WriteMode } from "./protocol";
import { connectRelay, listenRelay } from "./relay";
import { SimServer } from "./server";
import { getSettings, iceForMode } from "./settings";
import { Store } from "./store";
import { loadServerIce } from "./serverIce";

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
}

export function createRoom(o: CreateOpts): Session {
  void loadServerIce();
  const server = new SimServer({
    id: o.id,
    mode: o.mode,
    writeMode: o.writeMode,
    password: o.password || undefined,
    ownerName: getSettings().name,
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
  // TURN servers from this host (normally already fetched at page load; never wait long for them)
  await Promise.race([loadServerIce(), new Promise((r) => setTimeout(r, 1500))]);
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

export function inviteLink(id: string, transport: "relay" | "local" = "relay", locked = false) {
  const base = location.href.split("#")[0];
  return `${base}#/r/${encodeURIComponent(id)}?t=${transport}${locked ? "&pw=1" : ""}`;
}
