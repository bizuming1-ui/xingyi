import type { Channel } from "./channel";

/**
 * Signalling + data lane through the SAME server that served this page (HTTPS long-poll).
 * Unlike public MQTT brokers / ntfy it is never blocked by a firewall that let the page load,
 * it has no odd ports, no rate limit and it is the fastest rendezvous path. It stays one
 * channel among the others (redundancy), but it is the one that makes joining dependable.
 */
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export class ServerChannel implements Channel {
  readonly name = "xingyi-server";
  readonly bulk = true;
  connected = false;
  closed = false;
  onconnect?: () => void;
  ondisconnect?: () => void;
  onmessage?: (topic: string, payload: string) => void;

  private topics = new Set<string>();
  private cursor = 0;
  private epoch = "";
  private started = false;
  private pollCtl: AbortController | null = null;
  private queue: { t: string; p: string; tries: number }[] = [];
  private flushing = false;
  private flushTimer: ReturnType<typeof setTimeout> | null = null;
  private fails = 0;
  private firstPoll = true;
  private kick = () => this.pollCtl?.abort();

  connect() {
    if (this.started || this.closed) return;
    this.started = true;
    if (typeof window !== "undefined") {
      window.addEventListener("online", this.kick);
      document.addEventListener("visibilitychange", this.kick);
    }
    void this.loop();
  }

  subscribe(topic: string) {
    if (this.topics.has(topic)) return;
    this.topics.add(topic);
    if (this.started) this.kick(); // restart the running poll with the new topic list
  }

  publish(topic: string, payload: string): boolean {
    if (this.closed) return false;
    if (this.queue.length > 400) this.queue.splice(0, this.queue.length - 300);
    this.queue.push({ t: topic, p: payload, tries: 0 });
    if (!this.flushTimer && !this.flushing) this.flushTimer = setTimeout(() => void this.flush(), 12);
    return true;
  }

  close() {
    this.closed = true;
    this.pollCtl?.abort();
    if (this.flushTimer) clearTimeout(this.flushTimer);
    if (typeof window !== "undefined") {
      window.removeEventListener("online", this.kick);
      document.removeEventListener("visibilitychange", this.kick);
    }
    this.setConnected(false);
  }

  private setConnected(v: boolean) {
    if (this.connected === v) return;
    this.connected = v;
    if (v) this.onconnect?.();
    else this.ondisconnect?.();
  }

  /* ---------- upstream: batched, strictly in order ---------- */
  private async flush() {
    this.flushTimer = null;
    if (this.flushing || this.closed || !this.queue.length) return;
    this.flushing = true;
    while (this.queue.length && !this.closed) {
      const batch = this.queue.splice(0, 60);
      try {
        const r = await fetch("/api/sig/pub", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ m: batch.map((b) => [b.t, b.p]) }),
          cache: "no-store",
        });
        if (!r.ok) throw new Error(String(r.status));
        this.setConnected(true);
        this.fails = 0;
      } catch {
        // keep signalling messages for a couple of retries; the pipe re-sends data frames itself
        const keep = batch.filter((b) => ++b.tries <= 3);
        this.queue.unshift(...keep);
        this.fails++;
        if (this.fails >= 3) this.setConnected(false);
        await sleep(Math.min(3000, 300 * this.fails));
      }
    }
    this.flushing = false;
  }

  /* ---------- downstream: long poll ---------- */
  private async loop() {
    while (!this.closed) {
      if (!this.topics.size) {
        await sleep(120);
        continue;
      }
      const ctl = (this.pollCtl = new AbortController());
      let aborted = false;
      try {
        const r = await fetch("/api/sig/poll", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ t: [...this.topics], s: this.cursor, e: this.epoch, w: this.firstPoll ? 0 : 20000 }),
          signal: ctl.signal,
          cache: "no-store",
        });
        if (!r.ok) throw new Error(String(r.status));
        const j = (await r.json()) as { e: string; seq: number; m: [string, string][] };
        this.firstPoll = false;
        this.epoch = j.e;
        this.cursor = j.seq;
        this.fails = 0;
        this.setConnected(true);
        for (const [t, p] of j.m) {
          try {
            this.onmessage?.(t, p);
          } catch (e) {
            console.error(e);
          }
        }
      } catch {
        aborted = ctl.signal.aborted;
        if (!aborted) {
          this.fails++;
          if (this.fails >= 2) this.setConnected(false);
          await sleep(Math.min(4000, 250 * 2 ** Math.min(this.fails, 4)));
        }
      }
    }
  }
}
