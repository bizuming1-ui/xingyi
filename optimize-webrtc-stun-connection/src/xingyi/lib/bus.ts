import type { Channel } from "./channel";
import { MiniMqtt } from "./mqtt";
import { hash53, NtfyChannel } from "./ntfy";
import { ServerChannel } from "./serverChannel";
import { uid } from "./store";

/**
 * Rendezvous bus. Every message goes out on *all* transports at once and is de-duplicated on
 * arrival, so two peers only need ONE transport in common to find each other - which matters when
 * a network blocks some brokers or ports. Nothing sensitive is sent in clear: the data lane is
 * AES-GCM encrypted, and the only plain data are SDP / ICE blobs that are public by nature.
 */
export const BROKERS = [
  "wss://broker.emqx.io:8084/mqtt",
  "wss://broker-cn.emqx.io:8084/mqtt",
  "wss://broker.hivemq.com:8884/mqtt",
  "wss://test.mosquitto.org:8081/",
];
const NS = "sgo2";

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export type Json = Record<string, any>;

/** The room code never appears on a broker: topics only contain its hash. */
export const roomTopic = (room: string) => {
  const r = room.trim().toLowerCase();
  return `${NS}/${hash53(r)}${hash53(r, 3)}`;
};

export class Bus {
  channels: Channel[] = [];
  private seen = new Set<string>();
  private root: string;
  constructor(
    room: string,
    private onMsg: (box: string, data: Json, via: Channel) => void,
    private onStatus?: (connected: number, total: number) => void,
  ) {
    this.root = roomTopic(room);
  }

  start(boxes: string[], opts: { ntfy?: boolean } = {}) {
    const mk = (c: Channel) => {
      boxes.forEach((b) => c.subscribe(this.topic(b)));
      c.onconnect = c.ondisconnect = () => this.onStatus?.(this.count, this.channels.length);
      c.onmessage = (topic, payload) => {
        let data: Json;
        try {
          data = JSON.parse(payload) as Json;
        } catch {
          return;
        }
        if (!data || typeof data !== "object") return;
        if (data.m) {
          if (this.seen.has(data.m)) return;
          this.seen.add(data.m);
          if (this.seen.size > 1500) this.seen.delete(this.seen.values().next().value as string);
        }
        this.onMsg(topic.slice(this.topic("").length), data, c);
      };
      this.channels.push(c);
      c.connect();
    };
    // the same-origin server channel goes first: it is the one every visitor can always reach
    mk(new ServerChannel());
    BROKERS.forEach((url) => mk(new MiniMqtt(url, "sgo-" + uid(14))));
    if (opts.ntfy !== false) mk(new NtfyChannel());
  }

  private topic(box: string) {
    return `${this.root}/${box}`;
  }

  /** Publish on every transport. `bulk` frames skip transports that cannot take high rates. */
  publish(box: string, data: Json, o: { weak?: boolean; bulk?: boolean } = {}) {
    const payload = JSON.stringify({ ...data, m: uid(12) });
    const t = this.topic(box);
    let ok = false;
    for (const c of this.channels) {
      if (o.bulk && !c.bulk && c.bulk !== undefined) continue;
      if (c.publish(t, payload, o.weak)) ok = true;
    }
    return ok;
  }

  get count() {
    return this.channels.filter((c) => c.connected).length;
  }
  get bulkCount() {
    return this.channels.filter((c) => c.connected && c.bulk !== false).length;
  }
  get connected() {
    return this.count > 0;
  }
  stop() {
    this.channels.forEach((c) => c.close());
    this.channels = [];
  }
}
