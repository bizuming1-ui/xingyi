/**
 * Wire protocol. The first group is a 1:1 mirror of Screego's WebSocket protocol
 * (ui/src/message.ts + ws/outgoing): room, hostsession, clientsession, hostoffer,
 * clientanswer, hostice, clientice, endshare, share, stopshare, name, join, create.
 * The second group are extensions that make the room a collaborative IDE.
 */
export type RoomMode = "local" | "stun" | "turn";
export type WriteMode = "everyone" | "selected";
export type TransportKind = "loopback" | "local" | "relay" | "manual";

export interface ICEServer {
  urls: string[];
  credential?: string;
  username?: string;
}

export interface RoomUser {
  id: string;
  name: string;
  streaming: boolean;
  you: boolean;
  owner: boolean;
  canEdit: boolean;
  transport: TransportKind;
  color: string;
}

export interface RoomInfo {
  id: string;
  mode: RoomMode;
  writeMode: WriteMode;
  locked: boolean;
  users: RoomUser[];
}

export interface P2PSession {
  id: string;
  peer: string;
  iceServers: ICEServer[];
}

export interface FileSnap {
  id: string;
  name: string;
  text: string;
  rev: number;
}

export interface ChatMsg {
  id: string;
  user: string;
  name: string;
  color: string;
  text: string;
  ts: number;
}

export interface RunLine {
  k: "out" | "err" | "info";
  t: string;
}

export interface RunEntry {
  rid: string;
  user: string;
  userName: string;
  file: string;
  lang: string;
  status: "running" | "done" | "error";
  code?: number | null;
  lines: RunLine[];
  ms?: number;
  ts: number;
}

export interface Msg {
  type: string;
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  payload?: any;
}

export const USER_COLORS = [
  "#f472b6",
  "#38bdf8",
  "#a3e635",
  "#fbbf24",
  "#c084fc",
  "#fb7185",
  "#2dd4bf",
  "#fb923c",
  "#818cf8",
  "#4ade80",
];

export interface LogEntry {
  id: number;
  ts: number;
  dir: "in" | "out" | "sys" | "srv";
  type: string;
  info: string;
}

/* ---------------- Agent deck (computer-use chat) ---------------- */
export interface AgentEntry {
  id: string;
  ts: number;
  /** user = a command typed / spoken in the room, say = a line printed by CU, task = task state change, sys = notice */
  k: "user" | "say" | "task" | "sys";
  t: string;
  /** console colour of a "say" line (PowerShell colour name) */
  c?: string;
  by?: string;
  byName?: string;
  color?: string;
  state?: "queued" | "start" | "done" | "stopped" | "error";
}

export interface AgentCfg {
  /** the host's page is connected to the local CU bridge */
  linked: boolean;
  busy: boolean;
  /** room members other than the host may give commands (host switch, default off) */
  remote: boolean;
  /** the bridge allows remote commands at all (CU44_REMOTE=off in PowerShell disables it) */
  remoteAllowed: boolean;
  key: boolean;
  machine: string;
}

export const AGENT_CFG0: AgentCfg = { linked: false, busy: false, remote: false, remoteAllowed: true, key: true, machine: "" };
