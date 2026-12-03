import { PipeBase, type Pipe } from "./pipe";
import type { Msg, TransportKind } from "./protocol";
import { uid } from "./store";

/** Same-browser transport (BroadcastChannel). Zero network - perfect for two tabs / demos. */
const chan = (room: string) => new BroadcastChannel("screego-sim-local:" + room);

class BCPipe extends PipeBase {
  readonly kind: TransportKind = "local";
  constructor(
    private bc: BroadcastChannel,
    private from: string,
    private to: string,
    private owns: boolean,
  ) {
    super();
  }
  feed(m: Msg) {
    this.deliver(m);
  }
  remoteClosed() {
    this.fireClose("Connection closed");
  }
  send(msg: Msg) {
    if (this.open) this.bc.postMessage({ k: "d", from: this.from, to: this.to, data: JSON.stringify(msg) });
  }
  close(reason = "closed") {
    if (!this.open) return;
    this.bc.postMessage({ k: "bye", from: this.from, to: this.to });
    this.fireClose(reason);
    if (this.owns) this.bc.close();
  }
}

export function listenLocal(room: string, attach: (p: Pipe) => void): () => void {
  const bc = chan(room);
  const pipes = new Map<string, BCPipe>();
  bc.onmessage = (e) => {
    const d = e.data;
    if (d.k === "hello") {
      if (!pipes.has(d.cid)) {
        const p = new BCPipe(bc, "srv", d.cid, false);
        pipes.set(d.cid, p);
        bc.postMessage({ k: "welcome", cid: d.cid });
        attach(p);
      } else bc.postMessage({ k: "welcome", cid: d.cid });
    } else if (d.k === "d" && d.to === "srv") pipes.get(d.from)?.feed(JSON.parse(d.data));
    else if (d.k === "bye" && d.to === "srv") {
      pipes.get(d.from)?.remoteClosed();
      pipes.delete(d.from);
    }
  };
  return () => {
    pipes.forEach((p) => p.close("Room closed"));
    bc.close();
  };
}

export function connectLocal(room: string): Promise<Pipe> {
  return new Promise((resolve, reject) => {
    const bc = chan(room);
    const cid = uid(8);
    const pipe = new BCPipe(bc, cid, "srv", true);
    const t = setTimeout(() => {
      bc.close();
      reject(new Error("No room with this code is open in this browser"));
    }, 3000);
    bc.onmessage = (e) => {
      const d = e.data;
      if (d.k === "welcome" && d.cid === cid) {
        clearTimeout(t);
        resolve(pipe);
      } else if (d.k === "d" && d.to === cid) pipe.feed(JSON.parse(d.data));
      else if (d.k === "bye" && d.to === cid) pipe.remoteClosed();
    };
    bc.postMessage({ k: "hello", cid });
    window.addEventListener("pagehide", () => pipe.close(), { once: true });
  });
}
