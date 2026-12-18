import type { Channel } from "./channel";

/**
 * Signalling over plain HTTPS (port 443) through ntfy.sh. Many school / office networks block the
 * non-standard ports public MQTT brokers listen on (8084, 8884, 8081); 443 is almost never blocked.
 * ntfy also replays the last seconds of a topic on subscribe, so a hello is not lost when the host
 * connects a moment later. It is rate limited, therefore only used for signalling (`bulk = false`).
 */
const BASE = "https://ntfy.sh";

/** Public, stable string hash (cyrb53) - topic names are not secret. */
export function hash53(s: string, seed = 0) {
  let h1 = 0xdeadbeef ^ seed,
    h2 = 0x41c6ce57 ^ seed;
  for (let i = 0; i < s.length; i++) {
    const ch = s.charCodeAt(i);
    h1 = Math.imul(h1 ^ ch, 2654435761);
    h2 = Math.imul(h2 ^ ch, 1597334677);
  }
  h1 = Math.imul(h1 ^ (h1 >>> 16), 2246822507) ^ Math.imul(h2 ^ (h2 >>> 13), 3266489909);
  h2 = Math.imul(h2 ^ (h2 >>> 16), 2246822507) ^ Math.imul(h1 ^ (h1 >>> 13), 3266489909);
  return (4294967296 * (2097151 & h2) + (h1 >>> 0)).toString(36);
}
const ntopic = (t: string) => `sgo-${hash53(t)}${hash53(t, 7)}`;

export class NtfyChannel implements Channel {
  readonly name = "ntfy.sh";
  readonly bulk = false;
  connected = false;
  closed = false;
  onconnect?: () => void;
  ondisconnect?: () => void;
  onmessage?: (topic: string, payload: string) => void;

  private topics = new Map<string, string>(); // ntfy topic -> logical topic
  private open = new Set<string>();
  private ctl = new Map<string, AbortController>();
  private fails = new Map<string, number>();
  private lastSeen = new Map<string, number>();
  private queue: { nt: string; body: string }[] = [];
  private sending = false;
  private blockedUntil = 0;
  private lastWeak = 0;

  connect() {
    this.topics.forEach((_, nt) => this.stream(nt));
  }

  subscribe(topic: string) {
    const nt = ntopic(topic);
    if (this.topics.has(nt)) return;
    this.topics.set(nt, topic);
    this.lastSeen.set(nt, Math.floor(Date.now() / 1000) - 25);
    if (!this.closed) this.stream(nt);
  }

  private setOpen(nt: string, v: boolean) {
    const was = this.connected;
    if (v) this.open.add(nt);
    else this.open.delete(nt);
    this.connected = this.open.size > 0;
    if (this.connected && !was) this.onconnect?.();
    if (!this.connected && was) this.ondisconnect?.();
  }

  private async stream(nt: string) {
    if (this.closed || this.ctl.has(nt) || typeof fetch === "undefined") return;
    const ctl = new AbortController();
    this.ctl.set(nt, ctl);
    try {
      const since = this.lastSeen.get(nt)!;
      const res = await fetch(`${BASE}/${nt}/json?since=${since}`, { signal: ctl.signal, cache: "no-store" });
      if (!res.ok || !res.body) throw new Error("http " + res.status);
      const reader = res.body.getReader();
      const dec = new TextDecoder();
      let buf = "";
      for (;;) {
        const { value, done } = await reader.read();
        if (done) break;
        buf += dec.decode(value, { stream: true });
        let i: number;
        while ((i = buf.indexOf("\n")) >= 0) {
          const line = buf.slice(0, i).trim();
          buf = buf.slice(i + 1);
          if (!line) continue;
          let ev: { event?: string; time?: number; message?: string };
          try {
            ev = JSON.parse(line);
          } catch {
            continue;
          }
          if (ev.event === "open") {
            this.fails.set(nt, 0);
            this.setOpen(nt, true);
          } else if (ev.event === "message" && typeof ev.message === "string") {
            if (ev.time) this.lastSeen.set(nt, Math.max(this.lastSeen.get(nt) ?? 0, ev.time));
            this.onmessage?.(this.topics.get(nt)!, ev.message);
          }
        }
      }
    } catch {
      /* network error / abort: retry below */
    }
    this.ctl.delete(nt);
    this.setOpen(nt, false);
    if (this.closed) return;
    const n = (this.fails.get(nt) ?? 0) + 1;
    this.fails.set(nt, n);
    setTimeout(() => this.stream(nt), Math.min(30000, 1500 * 2 ** Math.min(n - 1, 4)));
  }

  publish(topic: string, payload: string, weak = false) {
    if (this.closed || payload.length > 3600) return false;
    const now = Date.now();
    if (now < this.blockedUntil) return false;
    if (weak) {
      if (now - this.lastWeak < 5000) return false;
      this.lastWeak = now;
    }
    if (this.queue.length > 40) this.queue.shift();
    this.queue.push({ nt: ntopic(topic), body: payload });
    void this.pump();
    return true;
  }

  private async pump() {
    if (this.sending) return;
    this.sending = true;
    while (this.queue.length && !this.closed) {
      const m = this.queue.shift()!;
      try {
        const r = await fetch(`${BASE}/${m.nt}`, { method: "POST", body: m.body });
        if (r.status === 429) {
          this.blockedUntil = Date.now() + 45000;
          this.queue.length = 0;
        }
      } catch {
        /* offline: drop, callers retransmit */
      }
      await new Promise((r) => setTimeout(r, 220));
    }
    this.sending = false;
  }

  close() {
    this.closed = true;
    this.queue.length = 0;
    this.ctl.forEach((c) => c.abort());
    this.ctl.clear();
    this.open.clear();
    this.connected = false;
  }
}
