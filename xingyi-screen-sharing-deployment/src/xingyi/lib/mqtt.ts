/**
 * Minimal MQTT 3.1.1 client over WebSocket (QoS 0 publish/subscribe only).
 * Used purely as a tiny public "signalling mailbox" - nothing sensitive travels through the broker.
 *
 * Hardened for flaky networks: connect timeout, exponential back-off reconnect, keep-alive with
 * dead-connection detection, automatic re-subscription and no giant argument spreads.
 */
import type { Channel } from "./channel";

const enc = new TextEncoder();
const dec = new TextDecoder();

const concat = (parts: Uint8Array[]) => {
  let n = 0;
  parts.forEach((p) => (n += p.length));
  const out = new Uint8Array(n);
  let o = 0;
  parts.forEach((p) => {
    out.set(p, o);
    o += p.length;
  });
  return out;
};
const u16 = (n: number) => new Uint8Array([(n >> 8) & 0xff, n & 0xff]);
const str = (s: string) => {
  const b = enc.encode(s);
  return concat([u16(b.length), b]);
};
const remLen = (n: number) => {
  const out: number[] = [];
  do {
    let d = n % 128;
    n = Math.floor(n / 128);
    if (n > 0) d |= 0x80;
    out.push(d);
  } while (n > 0);
  return new Uint8Array(out);
};
const packet = (header: number, body: Uint8Array) => concat([new Uint8Array([header]), remLen(body.length), body]);

const KEEPALIVE = 45; // seconds announced to the broker
const CONNECT_TIMEOUT = 9000;

export class MiniMqtt implements Channel {
  private ws: WebSocket | null = null;
  private buf: Uint8Array<ArrayBufferLike> = new Uint8Array(0);
  private ping: ReturnType<typeof setInterval> | null = null;
  private connTimer: ReturnType<typeof setTimeout> | null = null;
  private retryTimer: ReturnType<typeof setTimeout> | null = null;
  private subs: string[] = [];
  private pid = 1;
  private fails = 0;
  private lastRx = 0;
  connected = false;
  closed = false;
  onconnect?: () => void;
  ondisconnect?: () => void;
  onmessage?: (topic: string, payload: string) => void;

  constructor(
    readonly url: string,
    private clientId: string,
  ) {}

  get name() {
    try {
      return new URL(this.url.replace(/^wss?:/, "https:")).host;
    } catch {
      return this.url;
    }
  }

  connect() {
    if (this.closed || this.ws) return;
    let ws: WebSocket;
    try {
      ws = new WebSocket(this.url, "mqtt");
    } catch {
      return this.scheduleRetry();
    }
    ws.binaryType = "arraybuffer";
    this.ws = ws;
    this.buf = new Uint8Array(0);
    this.connTimer = setTimeout(() => {
      if (this.ws === ws && !this.connected) this.drop(ws);
    }, CONNECT_TIMEOUT);
    ws.onopen = () => {
      const vh = new Uint8Array([0, 4, 0x4d, 0x51, 0x54, 0x54, 4, 0x02, 0, KEEPALIVE]);
      ws.send(packet(0x10, concat([vh, str(this.clientId)])));
    };
    ws.onmessage = (e) => {
      this.lastRx = Date.now();
      if (e.data instanceof ArrayBuffer) this.onData(new Uint8Array(e.data));
    };
    ws.onclose = ws.onerror = () => this.drop(ws);
  }

  private drop(ws: WebSocket) {
    if (this.ws !== ws) return;
    this.cleanup();
    this.scheduleRetry();
  }

  private scheduleRetry() {
    if (this.closed || this.retryTimer) return;
    this.fails++;
    const wait = Math.min(15000, 800 * 2 ** Math.min(this.fails - 1, 5)) + Math.random() * 400;
    this.retryTimer = setTimeout(() => {
      this.retryTimer = null;
      this.connect();
    }, wait);
  }

  private cleanup() {
    if (this.ping) clearInterval(this.ping);
    if (this.connTimer) clearTimeout(this.connTimer);
    this.ping = this.connTimer = null;
    const was = this.connected;
    this.connected = false;
    const ws = this.ws;
    this.ws = null;
    if (ws) {
      ws.onopen = ws.onmessage = ws.onclose = ws.onerror = null;
      try {
        ws.close();
      } catch {
        /* noop */
      }
    }
    if (was) this.ondisconnect?.();
  }

  private write(p: Uint8Array) {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) return false;
    try {
      this.ws.send(p);
      return true;
    } catch {
      return false;
    }
  }

  private onData(chunk: Uint8Array) {
    this.buf = this.buf.length ? concat([this.buf, chunk]) : chunk;
    for (;;) {
      if (this.buf.length < 2) return;
      let mult = 1,
        len = 0,
        i = 1,
        d: number;
      do {
        if (i >= this.buf.length) return;
        d = this.buf[i++];
        len += (d & 127) * mult;
        mult *= 128;
      } while (d & 128);
      if (this.buf.length < i + len) return;
      const type = this.buf[0] >> 4;
      const flags = this.buf[0] & 0x0f;
      const body = this.buf.slice(i, i + len);
      this.buf = this.buf.slice(i + len);
      this.handle(type, flags, body);
    }
  }

  private handle(type: number, flags: number, body: Uint8Array) {
    if (type === 2) {
      // CONNACK
      if (body[1] !== 0) {
        const ws = this.ws;
        if (ws) this.drop(ws);
        return;
      }
      if (this.connTimer) clearTimeout(this.connTimer);
      this.connTimer = null;
      this.fails = 0;
      this.connected = true;
      this.lastRx = Date.now();
      this.ping = setInterval(() => {
        // the broker answers PINGREQ; silence for 2.5 keep-alive periods means the socket is dead
        if (Date.now() - this.lastRx > KEEPALIVE * 2500) {
          const ws = this.ws;
          if (ws) this.drop(ws);
          return;
        }
        this.write(new Uint8Array([0xc0, 0]));
      }, 20000);
      this.subs.forEach((t) => this.sendSub(t));
      this.onconnect?.();
    } else if (type === 3) {
      if (body.length < 2) return;
      const tl = (body[0] << 8) | body[1];
      const topic = dec.decode(body.slice(2, 2 + tl));
      let off = 2 + tl;
      if ((flags >> 1) & 3) off += 2;
      this.onmessage?.(topic, dec.decode(body.slice(off)));
    }
  }

  private sendSub(topic: string) {
    const id = this.pid++ & 0xffff || 1;
    this.write(packet(0x82, concat([u16(id), str(topic), new Uint8Array([0])])));
  }

  subscribe(topic: string) {
    if (!this.subs.includes(topic)) this.subs.push(topic);
    if (this.connected) this.sendSub(topic);
  }

  publish(topic: string, payload: string) {
    if (!this.connected) return false;
    // a congested uplink: drop instead of queueing seconds of stale data (the pipe retransmits what matters)
    if (this.ws && this.ws.bufferedAmount > 1_500_000) return false;
    return this.write(packet(0x30, concat([str(topic), enc.encode(payload)])));
  }

  close() {
    this.closed = true;
    if (this.retryTimer) clearTimeout(this.retryTimer);
    this.retryTimer = null;
    this.cleanup();
  }
}
