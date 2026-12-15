import { useSyncExternalStore } from "react";
import type { ICEServer, RoomMode } from "./protocol";

export type DisplayMode = "FitToWindow" | "FitWidth" | "FitHeight" | "OriginalSize";

export interface TurnServer {
  urls: string;
  username: string;
  credential: string;
}

export interface Settings {
  name: string;
  displayMode: DisplayMode;
  /** "DEFAULT" | "BEST_QUALITY" | "video/VP9;profile-id=2" style value */
  preferCodec: string;
  framerate: number;
  width: number;
  height: number;
  /** max video bitrate in kbit/s, 0 = browser decides */
  bitrate: number;
  shareAudio: boolean;
  showCursor: boolean;
  forceRelay: boolean;
  /** when direct WebRTC video cannot be established, send a low-frame-rate picture through the encrypted broker lane */
  relayFallback: boolean;
  stun: string[];
  turn: TurnServer[];
  fontSize: number;
  /** address guests should open (set when this page is served from a private preview / dev host) */
  publicUrl: string;
}

/**
 * Built-in STUN servers. Every entry was probed for a live Binding response. The list mixes
 * servers that are reachable from mainland China (miwifi, bilibili, hitv), global anycast ones
 * (Cloudflare, Twilio, Google) and a port-443 one (Nextcloud) that survives strict firewalls.
 * Google's servers are blocked in some regions, so we never rely on a single provider.
 */
export const DEFAULT_STUN = [
  "stun:stun.cloudflare.com:3478",
  "stun:stun.l.google.com:19302",
  "stun:global.stun.twilio.com:3478",
  "stun:stun.miwifi.com:3478",
  "stun:stun.chat.bilibili.com:3478",
  "stun:stun.hitv.com:3478",
  "stun:stun.nextcloud.com:443",
  "stun:stun1.l.google.com:19302",
  "stun:stun.sipgate.net:3478",
  "stun:stun.freeswitch.org:3478",
];

const KEY = "screegoSimSettings.v2";
const OLD_KEY = "screegoSimSettings.v1";

const adjectives = ["brave", "calm", "swift", "bright", "quiet", "lucky", "witty", "eager", "fuzzy", "noble"];
const animals = ["otter", "falcon", "lynx", "panda", "gecko", "heron", "koala", "raven", "tiger", "whale"];
export const randomName = () =>
  `${adjectives[Math.floor(Math.random() * 10)]}-${animals[Math.floor(Math.random() * 10)]}`;

export const defaults: Settings = {
  name: "",
  displayMode: "FitToWindow",
  preferCodec: "DEFAULT",
  framerate: 30,
  width: 0,
  height: 0,
  bitrate: 0,
  shareAudio: false,
  showCursor: true,
  forceRelay: false,
  relayFallback: true,
  stun: [],
  turn: [],
  fontSize: 14,
  publicUrl: "",
};

export function loadSettings(): Settings {
  try {
    let raw = JSON.parse(localStorage.getItem(KEY) ?? "null");
    if (!raw) {
      // migrate from v1 (its STUN list is dropped: the built-in list is better and always merged in)
      raw = JSON.parse(localStorage.getItem(OLD_KEY) ?? "{}");
      if (raw && typeof raw === "object") delete raw.stun;
    }
    const s = { ...defaults, ...(raw && typeof raw === "object" ? raw : {}) } as Settings;
    // a damaged / hand-edited entry must never take the whole page down
    const str = (v: unknown) => (typeof v === "string" ? v : "");
    s.name = str(s.name) || randomName();
    s.relayFallback = s.relayFallback !== false;
    s.publicUrl = str(s.publicUrl);
    s.stun = Array.isArray(s.stun) ? s.stun.filter((x) => typeof x === "string") : [];
    s.turn = (Array.isArray(s.turn) ? s.turn : [])
      .filter((x) => x && typeof x === "object")
      .map((x) => ({ urls: str(x.urls), username: str(x.username), credential: str(x.credential) }));
    return s;
  } catch {
    return { ...defaults, name: randomName() };
  }
}

let current: Settings = loadSettings();
const subs = new Set<() => void>();

export const getSettings = () => current;
export function saveSettings(s: Settings) {
  current = s;
  try {
    localStorage.setItem(KEY, JSON.stringify(s));
  } catch {
    /* storage unavailable */
  }
  subs.forEach((f) => f());
}

export function useSettings(): [Settings, (s: Partial<Settings>) => void] {
  const s = useSyncExternalStore(
    (fn) => {
      subs.add(fn);
      return () => {
        subs.delete(fn);
      };
    },
    () => current,
  );
  return [s, (p) => saveSettings({ ...current, ...p })];
}

/** ICE servers a room of the given mode hands out (mirrors Room.newSession in ws/room.go). */
export function iceForMode(mode: RoomMode, s: Settings = current): ICEServer[] {
  const stun = [...new Set([...s.stun.map((x) => x.trim()).filter(Boolean), ...DEFAULT_STUN])];
  const turn = s.turn
    .filter((t) => t.urls.trim())
    .map((t) => ({
      urls: t.urls.split(/[\s,]+/).filter(Boolean),
      username: t.username,
      credential: t.credential,
    }));
  switch (mode) {
    case "local":
      return [];
    case "stun":
      return stun.length ? [{ urls: stun }] : [];
    case "turn":
      return [...turn, ...(stun.length ? [{ urls: stun }] : [])];
  }
}

/** ICE servers used to bootstrap the control channel itself. */
export function iceForBootstrap(s: Settings = current): ICEServer[] {
  return iceForMode("turn", s);
}
