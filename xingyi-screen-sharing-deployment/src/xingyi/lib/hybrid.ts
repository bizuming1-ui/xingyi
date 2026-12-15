import { PipeBase, type LaneInfo } from "./pipe";
import type { Msg } from "./protocol";
import { Store } from "./store";
import { onTick } from "./ticker";

/* ------------------------------------------------------------------ *
 *  Encryption for the broker lane (AES-GCM, key derived from room code)
 * ------------------------------------------------------------------ */
const te = new TextEncoder();
const td = new TextDecoder();

function b64(u: Uint8Array) {
  let s = "";
  for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode(...u.subarray(i, i + 0x8000));
  return btoa(s);
}
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));

export interface LaneCrypto {
  enc(plain: string): Promise<string>;
  dec(cipher: string): Promise<string | null>;
  /** binary variants (video relay frames): [1][iv 12][ciphertext] or [0][plain] without WebCrypto */
  encBytes(plain: Uint8Array): Promise<Uint8Array>;
  decBytes(cipher: Uint8Array): Promise<Uint8Array | null>;
}

const keyCache = new Map<string, Promise<LaneCrypto>>();

/** Derive the lane cipher for a room. Without WebCrypto (plain http) frames travel unencrypted. */
export function laneCrypto(roomCode: string): Promise<LaneCrypto> {
  const room = roomCode.trim().toLowerCase();
  let p = keyCache.get(room);
  if (!p) {
    p = (async (): Promise<LaneCrypto> => {
      const subtle = globalThis.crypto?.subtle;
      if (!subtle)
        return {
          enc: async (s) => "p:" + s,
          dec: async (s) => (s.startsWith("p:") ? s.slice(2) : null),
          encBytes: async (u) => {
            const o = new Uint8Array(u.length + 1);
            o.set(u, 1);
            return o;
          },
          decBytes: async (u) => (u[0] === 0 ? u.slice(1) : null),
        };
      const base = await subtle.importKey("raw", te.encode(room), "PBKDF2", false, ["deriveKey"]);
      const key = await subtle.deriveKey(
        { name: "PBKDF2", salt: te.encode("sgo2-lane-v1"), iterations: 60000, hash: "SHA-256" },
        base,
        { name: "AES-GCM", length: 256 },
        false,
        ["encrypt", "decrypt"],
      );
      return {
        enc: async (plain) => {
          const iv = crypto.getRandomValues(new Uint8Array(12));
          const ct = new Uint8Array(await subtle.encrypt({ name: "AES-GCM", iv }, key, te.encode(plain)));
          const out = new Uint8Array(12 + ct.length);
          out.set(iv);
          out.set(ct, 12);
          return "e:" + b64(out);
        },
        encBytes: async (plain) => {
          const iv = crypto.getRandomValues(new Uint8Array(12));
          const ct = new Uint8Array(await subtle.encrypt({ name: "AES-GCM", iv }, key, plain as BufferSource));
          const out = new Uint8Array(13 + ct.length);
          out[0] = 1;
          out.set(iv, 1);
          out.set(ct, 13);
          return out;
        },
        decBytes: async (u) => {
          if (u[0] !== 1 || u.length < 14) return null;
          try {
            return new Uint8Array(await subtle.decrypt({ name: "AES-GCM", iv: u.slice(1, 13) }, key, u.slice(13)));
          } catch {
            return null;
          }
        },
        dec: async (s) => {
          if (!s.startsWith("e:")) return null;
          try {
            const raw = unb64(s.slice(2));
            const pt = await subtle.decrypt({ name: "AES-GCM", iv: raw.slice(0, 12) }, key, raw.slice(12));
            return td.decode(pt);
          } catch {
            return null;
          }
        },
      };
    })();
    keyCache.set(room, p);
  }
  return p;
}

/* ------------------------------------------------------------------ *
 *  HybridPipe: one reliable, ordered message pipe over TWO lanes
 * ------------------------------------------------------------------ */
interface Frame {
  q?: number; // sequence number (data frames)
  a?: number; // cumulative ack: highest contiguous q received
  d?: string; // data part
  e?: 1; // last part of a message
  x?: 1; // bye
  r?: string; // bye reason
}

const CHUNK = 12000;
const DEAD_MS = 50000;

/**
 * Reliability (sequence numbers, cumulative acks, retransmission, in-order delivery, chunking)
 * lives here, so the two lanes can be plain unreliable carriers:
 *   lane "rtc"    - RTCDataChannel, used whenever it is open (fast, direct, DTLS-encrypted)
 *   lane "broker" - encrypted frames through public MQTT brokers (works through any NAT)
 * The pipe is usable the moment the broker lane is, upgrades to the data channel when WebRTC
 * connects, and silently falls back when it breaks - the room never notices.
 */
export class HybridPipe extends PipeBase {
  readonly kind = "relay" as const;
  readonly info = new Store<LaneInfo>({ lane: "none", since: Date.now() });

  private nextQ = 1;
  private unacked = new Map<number, { f: Frame; at: number; tries: number }>();
  private expect = 1;
  private ooo = new Map<number, Frame>();
  private parts: string[] = [];
  private lastRx = Date.now();
  private lastTx = 0;
  private lastCursor = 0;
  private lastFrame = 0;
  private ackTimer: ReturnType<typeof setTimeout> | null = null;
  private ackVia: "rtc" | "broker" = "rtc";
  private rtcSuspect = 0;
  private closing = 0;
  private dead = false;
  private dc: RTCDataChannel | null = null;
  private pc: RTCPeerConnection | null = null;
  private brokerSend: ((frame: string) => void) | null = null;
  private brokerUp: () => boolean = () => true;
  private stopTick: () => void;
  private hooks: (() => void)[] = [];
  /** called when an established data channel dies (so the owner of the pipe can rebuild it) */
  rtcLost?: () => void;

  constructor() {
    super();
    this.stopTick = onTick(() => this.tick());
  }

  /** hook invoked once, when the pipe is fully torn down */
  onTeardown(fn: () => void) {
    if (this.dead) fn();
    else this.hooks.push(fn);
  }

  setBroker(send: ((frame: string) => void) | null, up: () => boolean = () => true) {
    this.brokerSend = send;
    this.brokerUp = up;
    this.refresh();
    if (send) this.resendAll();
  }

  get backlog() {
    return this.unacked.size;
  }

  get rtcActive() {
    return !!this.dc && this.dc.readyState === "open" && Date.now() > this.rtcSuspect;
  }

  setRtc(dc: RTCDataChannel, pc: RTCPeerConnection) {
    if (this.dead) return;
    this.dc = dc;
    this.pc = pc;
    const up = () => {
      if (this.dc !== dc) return;
      this.rtcSuspect = 0;
      this.refresh();
      this.resendAll();
    };
    const down = () => {
      if (this.dc !== dc) return;
      this.dc = null;
      this.refresh();
      this.resendAll();
      this.rtcLost?.();
    };
    dc.onmessage = (e) => typeof e.data === "string" && this.receive(e.data, "rtc");
    dc.onclose = down;
    const pcState = () => {
      if (pc.connectionState === "failed" || pc.connectionState === "closed" || pc.iceConnectionState === "failed") down();
    };
    pc.addEventListener("connectionstatechange", pcState);
    pc.addEventListener("iceconnectionstatechange", pcState);
    if (dc.readyState === "open") up();
    else dc.onopen = up;
  }

  private refresh() {
    const lane: LaneInfo["lane"] = this.rtcActive ? "rtc" : this.brokerSend && this.brokerUp() ? "broker" : "none";
    if (lane !== this.info.get().lane) this.info.set({ lane, since: Date.now() });
  }

  /* ---------- sending ---------- */
  private transmit(f: Frame, both = false) {
    const s = JSON.stringify({ ...f, a: this.expect - 1 });
    this.lastTx = Date.now();
    let sent = false;
    if (this.rtcActive) {
      try {
        this.dc!.send(s);
        sent = true;
      } catch {
        /* fall through to broker */
      }
    }
    if ((!sent || both) && this.brokerSend) {
      try {
        this.brokerSend(s);
      } catch {
        /* noop */
      }
    }
  }

  private enqueue(f: Frame) {
    f.q = this.nextQ++;
    this.unacked.set(f.q, { f, at: Date.now(), tries: 0 });
    this.transmit(f);
  }

  send(msg: Msg) {
    if (!this.open) return;
    if (msg.type === "cursor") {
      // cursor updates are cosmetic: thin them out on the slow lane and never let them pile up
      const now = Date.now();
      if (this.unacked.size > 40 || (!this.rtcActive && now - this.lastCursor < 350)) return;
      this.lastCursor = now;
    }
    if (msg.type === "vframe") {
      // fallback video frames are droppable: never let them queue up in front of chat / edits
      const now = Date.now();
      if (this.unacked.size > 6 || (!this.rtcActive && now - this.lastFrame < 600)) return;
      this.lastFrame = now;
    }
    const json = JSON.stringify(msg);
    const n = Math.max(1, Math.ceil(json.length / CHUNK));
    for (let i = 0; i < n; i++) {
      const f: Frame = { d: json.slice(i * CHUNK, (i + 1) * CHUNK) };
      if (i === n - 1) f.e = 1;
      this.enqueue(f);
    }
  }

  private resendAll() {
    let n = 0;
    for (const u of this.unacked.values()) {
      u.at = Date.now();
      this.transmit(u.f);
      if (++n >= 40) break;
    }
  }

  /* ---------- receiving ---------- */
  receive(raw: string, lane: "rtc" | "broker") {
    if (this.dead) return;
    let f: Frame;
    try {
      f = JSON.parse(raw) as Frame;
    } catch {
      return;
    }
    if (!f || typeof f !== "object") return;
    this.lastRx = Date.now();
    if (typeof f.a === "number") {
      for (const q of [...this.unacked.keys()]) if (q <= f.a) this.unacked.delete(q);
    }
    if (typeof f.q !== "number") return;
    this.ackVia = lane;
    if (f.q === this.expect) {
      this.consume(f);
      this.expect++;
      for (let g = this.ooo.get(this.expect); g; g = this.ooo.get(this.expect)) {
        this.ooo.delete(this.expect);
        this.consume(g);
        this.expect++;
      }
    } else if (f.q > this.expect && this.ooo.size < 600) this.ooo.set(f.q, f);
    if (!this.ackTimer)
      this.ackTimer = setTimeout(() => {
        this.ackTimer = null;
        this.sendAck(this.ackVia);
      }, 40);
  }

  private consume(f: Frame) {
    if (f.x) {
      this.closing = Date.now();
      this.fireClose(f.r || "closed by peer");
      return;
    }
    this.parts.push(f.d ?? "");
    if (f.e) {
      const j = this.parts.join("");
      this.parts = [];
      try {
        this.deliver(JSON.parse(j) as Msg);
      } catch (e) {
        console.error("pipe deliver", e);
      }
    }
  }

  private sendAck(via: "rtc" | "broker", both = false) {
    const s = JSON.stringify({ a: this.expect - 1 });
    this.lastTx = Date.now();
    if (via === "rtc" && this.rtcActive) {
      try {
        this.dc!.send(s);
      } catch {
        /* noop */
      }
      if (!both) return;
    }
    this.brokerSend?.(s);
  }

  /* ---------- housekeeping ---------- */
  private tick() {
    if (this.dead) return;
    const now = Date.now();
    if (this.closing) {
      if (!this.unacked.size || now - this.closing > 3500) return this.teardown();
      this.resendAll();
      return;
    }
    if (now - this.lastRx > DEAD_MS) {
      this.fireClose("Connection lost");
      return this.teardown();
    }
    let n = 0;
    for (const u of this.unacked.values()) {
      const rto = Math.min(8000, 1500 * 2 ** Math.min(u.tries, 2));
      if (now - u.at < rto) continue;
      u.at = now;
      u.tries++;
      // the data channel looks open but nothing gets acknowledged: stop trusting it for a while
      if (u.tries === 3 && this.rtcActive) this.rtcSuspect = now + 30000;
      this.transmit(u.f, u.tries >= 2);
      if (++n >= 25) break;
    }
    if (now - this.lastTx > 4000) this.sendAck(this.rtcActive ? "rtc" : "broker", true);
    this.refresh();
  }

  close(reason = "closed") {
    if (!this.open) return;
    this.enqueue({ x: 1, r: reason });
    this.closing = Date.now();
    this.fireClose(reason);
  }

  /** drop a pipe that never became usable */
  discard() {
    this.fireClose("cancelled");
    this.teardown();
  }

  private teardown() {
    if (this.dead) return;
    this.dead = true;
    this.stopTick();
    if (this.ackTimer) clearTimeout(this.ackTimer);
    const { dc, pc } = this;
    setTimeout(() => {
      try {
        dc?.close();
        pc?.close();
      } catch {
        /* noop */
      }
    }, 500);
    this.dc = this.pc = null;
    this.brokerSend = null;
    this.info.set({ lane: "none", since: Date.now() });
    this.hooks.splice(0).forEach((f) => f());
  }
}
