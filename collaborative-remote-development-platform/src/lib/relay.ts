import { MiniMqtt } from "./mqtt";
import type { Pipe } from "./pipe";
import { createGuestHandshake, createHostHandshake, type HostHandshake } from "./rtc";
import { uid } from "./store";

/**
 * Serverless rendezvous: public MQTT brokers act as a mailbox so a guest that only knows the
 * room code can reach the owner's browser. After the SDP exchange all traffic is direct WebRTC.
 */
const BROKERS = [
  "wss://broker.emqx.io:8084/mqtt",
  "wss://broker.hivemq.com:8884/mqtt",
  "wss://test.mosquitto.org:8081/",
];
const NS = "screego-sim/v1";

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type Json = Record<string, any>;

class RelayBus {
  private clients: MiniMqtt[] = [];
  private seen = new Set<string>();
  constructor(
    private room: string,
    private onMsg: (box: string, data: Json) => void,
    private onStatus: (connected: number) => void,
  ) {}

  start(boxes: string[]) {
    this.clients = BROKERS.map((url) => {
      const c = new MiniMqtt(url, "sgo-" + uid(12));
      boxes.forEach((b) => c.subscribe(this.topic(b)));
      c.onconnect = c.ondisconnect = () => this.onStatus(this.clients.filter((x) => x.connected).length);
      c.onmessage = (topic, payload) => {
        try {
          const data = JSON.parse(payload) as Json;
          if (data.m) {
            if (this.seen.has(data.m)) return;
            this.seen.add(data.m);
            if (this.seen.size > 500) this.seen.delete(this.seen.values().next().value as string);
          }
          this.onMsg(topic.slice(this.topic("").length), data);
        } catch {
          /* ignore */
        }
      };
      c.connect();
      return c;
    });
  }
  private topic(box: string) {
    return `${NS}/${this.room}/${box}`;
  }
  publish(box: string, data: Json) {
    const payload = JSON.stringify({ ...data, m: uid(10) });
    this.clients.forEach((c) => c.publish(this.topic(box), payload));
  }
  get connected() {
    return this.clients.some((c) => c.connected);
  }
  stop() {
    this.clients.forEach((c) => c.close());
  }
}

/** Owner side: answer hello messages with an offer; hand every established pipe to `attach`. */
export function listenRelay(room: string, attach: (p: Pipe) => void, onStatus: (n: number) => void): () => void {
  const pending = new Map<string, { hs: HostHandshake; offerMsg: Json; t: ReturnType<typeof setTimeout> }>();
  const done = new Set<string>();
  const bus = new RelayBus(
    room,
    async (_box, d) => {
      if (d.t === "hello" && d.cid && !done.has(d.cid)) {
        const ex = pending.get(d.cid);
        if (ex) return bus.publish("c/" + d.cid, ex.offerMsg);
        const slot = { hs: null as unknown as HostHandshake, offerMsg: {} as Json, t: 0 as unknown as ReturnType<typeof setTimeout> };
        pending.set(d.cid, slot);
        try {
          const hs = await createHostHandshake("relay");
          slot.hs = hs;
          slot.offerMsg = { t: "offer", sdp: hs.offer, cid: d.cid };
          slot.t = setTimeout(() => {
            hs.cancel();
            pending.delete(d.cid);
          }, 70000);
          bus.publish("c/" + d.cid, slot.offerMsg);
        } catch {
          pending.delete(d.cid);
        }
      } else if (d.t === "answer" && d.cid) {
        const p = pending.get(d.cid);
        if (!p || done.has(d.cid)) return;
        done.add(d.cid);
        try {
          const pipe = await p.hs.accept(d.sdp);
          clearTimeout(p.t);
          pending.delete(d.cid);
          attach(pipe);
        } catch {
          pending.delete(d.cid);
        }
      }
    },
    onStatus,
  );
  bus.start(["srv"]);
  return () => {
    bus.stop();
    pending.forEach((p) => {
      clearTimeout(p.t);
      p.hs?.cancel();
    });
  };
}

/** Guest side: announce ourselves, receive the offer, answer, wait for the data channel. */
export function connectRelay(room: string, onStatus: (s: string) => void, signal?: AbortSignal): Promise<Pipe> {
  return new Promise((resolve, reject) => {
    const cid = uid(8);
    let started = false;
    let finished = false;
    const finish = (err?: Error, pipe?: Pipe) => {
      if (finished) return;
      finished = true;
      clearInterval(hello);
      clearTimeout(timeout);
      setTimeout(() => bus.stop(), 1500);
      if (pipe) resolve(pipe);
      else reject(err ?? new Error("Failed"));
    };
    const bus = new RelayBus(
      room,
      async (_box, d) => {
        if (d.t !== "offer" || d.cid !== cid || started) return;
        started = true;
        onStatus("Offer received, negotiating peer connection…");
        try {
          const g = await createGuestHandshake(d.sdp, "relay");
          bus.publish("srv", { t: "answer", cid, sdp: g.answer });
          const pipe = await g.pipe;
          finish(undefined, pipe);
        } catch (e) {
          finish(e as Error);
        }
      },
      (n) => onStatus(n ? `Rendezvous: ${n} broker(s) connected` : "Connecting to rendezvous brokers…"),
    );
    bus.start(["c/" + cid]);
    const hello = setInterval(() => {
      if (!started && bus.connected) bus.publish("srv", { t: "hello", cid });
    }, 2500);
    const timeout = setTimeout(
      () => finish(new Error("Room not found or the host is offline (no answer from any broker)")),
      55000,
    );
    signal?.addEventListener("abort", () => finish(new Error("Cancelled")));
  });
}
