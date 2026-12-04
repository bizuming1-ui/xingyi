import type { Msg, TransportKind } from "./protocol";
import type { Store } from "./store";

/** Which lane a relay pipe currently uses: direct WebRTC, the broker fallback or nothing yet. */
export interface LaneInfo {
  lane: "rtc" | "broker" | "none";
  since: number;
}

/**
 * A Pipe is the browser-side replacement for Screego's WebSocket: a reliable, ordered,
 * JSON message channel between one client and the room owner (the "server").
 */
export interface Pipe {
  readonly kind: TransportKind;
  readonly open: boolean;
  /** optional live information about the underlying lane (relay pipes) */
  readonly info?: Store<LaneInfo>;
  /** frames sent but not yet acknowledged (relay pipes) - lets callers skip droppable traffic */
  readonly backlog?: number;
  send(msg: Msg): void;
  close(reason?: string): void;
  onmessage: ((m: Msg) => void) | null;
  onclose: ((reason: string) => void) | null;
}

export abstract class PipeBase implements Pipe {
  abstract readonly kind: TransportKind;
  open = true;
  private h: ((m: Msg) => void) | null = null;
  private q: Msg[] = [];
  onclose: ((reason: string) => void) | null = null;
  private closedReason: string | null = null;

  get onmessage() {
    return this.h;
  }
  set onmessage(fn: ((m: Msg) => void) | null) {
    this.h = fn;
    if (fn) {
      const q = this.q;
      this.q = [];
      q.forEach((m) => fn(m));
    }
  }
  protected deliver(m: Msg) {
    if (this.h) this.h(m);
    else this.q.push(m);
  }
  protected fireClose(reason: string) {
    if (!this.open && this.closedReason !== null) return;
    this.open = false;
    this.closedReason = reason;
    queueMicrotask(() => this.onclose?.(reason));
  }
  abstract send(msg: Msg): void;
  abstract close(reason?: string): void;
}

/** In-memory pipe pair - the room owner's own client talks to its own server through one. */
class LoopPipe extends PipeBase {
  readonly kind: TransportKind = "loopback";
  peer!: LoopPipe;
  send(msg: Msg) {
    if (!this.open) return;
    const s = JSON.stringify(msg);
    queueMicrotask(() => {
      if (this.peer.open) this.peer.deliver(JSON.parse(s));
    });
  }
  close(reason = "closed") {
    if (!this.open) return;
    this.fireClose(reason);
    if (this.peer.open) this.peer.fireClose(reason);
  }
}

export function createLoopbackPair(): [Pipe, Pipe] {
  const a = new LoopPipe(),
    b = new LoopPipe();
  a.peer = b;
  b.peer = a;
  return [a, b];
}

/** Pipe on top of an RTCDataChannel (used by relay + manual bootstraps). */
export class DCPipe extends PipeBase {
  constructor(
    private dc: RTCDataChannel,
    private pc: RTCPeerConnection,
    readonly kind: TransportKind,
  ) {
    super();
    dc.onmessage = (e) => {
      try {
        this.deliver(JSON.parse(e.data as string));
      } catch {
        /* ignore malformed */
      }
    };
    dc.onclose = () => this.fireClose("Connection lost");
    pc.addEventListener("connectionstatechange", () => {
      if (pc.connectionState === "failed" || pc.connectionState === "closed")
        this.fireClose("Connection lost");
    });
  }
  send(msg: Msg) {
    if (this.dc.readyState === "open") this.dc.send(JSON.stringify(msg));
  }
  close(reason = "closed") {
    this.fireClose(reason);
    try {
      this.dc.close();
      this.pc.close();
    } catch {
      /* noop */
    }
  }
}
