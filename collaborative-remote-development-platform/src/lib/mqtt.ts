/**
 * Minimal MQTT 3.1.1 client over WebSocket (QoS 0 publish/subscribe only).
 * Used purely as a tiny public "signalling mailbox" to bootstrap WebRTC - nothing sensitive
 * travels through the broker, everything else flows through encrypted peer-to-peer channels.
 */
const enc = new TextEncoder();
const dec = new TextDecoder();

const str = (s: string) => {
  const b = enc.encode(s);
  return [b.length >> 8, b.length & 0xff, ...b];
};
const remLen = (n: number) => {
  const out: number[] = [];
  do {
    let d = n % 128;
    n = Math.floor(n / 128);
    if (n > 0) d |= 0x80;
    out.push(d);
  } while (n > 0);
  return out;
};

export class MiniMqtt {
  private ws: WebSocket | null = null;
  private buf = new Uint8Array(0);
  private ping: ReturnType<typeof setInterval> | null = null;
  private subs: string[] = [];
  private pid = 1;
  connected = false;
  closed = false;
  onconnect?: () => void;
  ondisconnect?: () => void;
  onmessage?: (topic: string, payload: string) => void;

  constructor(
    readonly url: string,
    private clientId: string,
  ) {}

  connect() {
    if (this.closed) return;
    let ws: WebSocket;
    try {
      ws = new WebSocket(this.url, "mqtt");
    } catch {
      return;
    }
    ws.binaryType = "arraybuffer";
    this.ws = ws;
    this.buf = new Uint8Array(0);
    ws.onopen = () => {
      const vh = [0, 4, 0x4d, 0x51, 0x54, 0x54, 4, 0x02, 0, 60];
      const payload = str(this.clientId);
      this.write(0x10, [...vh, ...payload]);
    };
    ws.onmessage = (e) => this.onData(new Uint8Array(e.data as ArrayBuffer));
    ws.onclose = ws.onerror = () => {
      if (this.ws !== ws) return;
      this.cleanup();
      if (!this.closed) setTimeout(() => this.connect(), 4000);
    };
  }

  private cleanup() {
    if (this.ping) clearInterval(this.ping);
    this.ping = null;
    if (this.connected) {
      this.connected = false;
      this.ondisconnect?.();
    }
    try {
      this.ws?.close();
    } catch {
      /* noop */
    }
    this.ws = null;
  }

  private write(header: number, body: number[] | Uint8Array) {
    if (!this.ws || this.ws.readyState !== WebSocket.OPEN) return;
    const b = body instanceof Uint8Array ? Array.from(body) : body;
    this.ws.send(new Uint8Array([header, ...remLen(b.length), ...b]));
  }

  private onData(chunk: Uint8Array) {
    const merged = new Uint8Array(this.buf.length + chunk.length);
    merged.set(this.buf);
    merged.set(chunk, this.buf.length);
    this.buf = merged;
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
      this.packet(type, flags, body);
    }
  }

  private packet(type: number, flags: number, body: Uint8Array) {
    if (type === 2) {
      // CONNACK
      if (body[1] !== 0) return this.cleanup();
      this.connected = true;
      this.ping = setInterval(() => this.write(0xc0, []), 30000);
      this.subs.forEach((t) => this.sendSub(t));
      this.onconnect?.();
    } else if (type === 3) {
      const tl = (body[0] << 8) | body[1];
      const topic = dec.decode(body.slice(2, 2 + tl));
      let off = 2 + tl;
      if ((flags >> 1) & 3) off += 2;
      this.onmessage?.(topic, dec.decode(body.slice(off)));
    }
  }

  private sendSub(topic: string) {
    const id = this.pid++ & 0xffff || 1;
    this.write(0x82, [id >> 8, id & 0xff, ...str(topic), 0]);
  }

  subscribe(topic: string) {
    if (!this.subs.includes(topic)) this.subs.push(topic);
    if (this.connected) this.sendSub(topic);
  }

  publish(topic: string, payload: string) {
    if (!this.connected) return false;
    this.write(0x30, [...str(topic), ...enc.encode(payload)]);
    return true;
  }

  close() {
    this.closed = true;
    this.cleanup();
  }
}
