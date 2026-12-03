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
  stun: string[];
  turn: TurnServer[];
  fontSize: number;
}

const KEY = "screegoSimSettings.v1";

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
  stun: ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302", "stun:stun.cloudflare.com:3478"],
  turn: [],
  fontSize: 14,
};

export function loadSettings(): Settings {
  try {
    const raw = JSON.parse(localStorage.getItem(KEY) ?? "{}");
    const s = { ...defaults, ...(raw && typeof raw === "object" ? raw : {}) } as Settings;
    if (!s.name) s.name = randomName();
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
  const stun = s.stun.filter(Boolean);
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
