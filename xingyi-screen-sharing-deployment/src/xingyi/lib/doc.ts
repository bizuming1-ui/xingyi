import { apply, compose, transform, type Op } from "./ot";
import type { FileSnap } from "./protocol";

export type DocEvent = { t: "remote"; op: Op } | { t: "reset" };
type SendOp = (file: string, rev: number, op: Op) => void;

/**
 * Client half of the OT protocol (ot.js style): at most one operation is in flight; further
 * local edits are composed into a buffer until the server acknowledges.
 */
export class DocClient {
  id: string;
  name: string;
  text: string;
  rev: number;
  private state: "sync" | "await" | "buffer" = "sync";
  private out: Op | null = null;
  private buf: Op | null = null;
  private subs = new Set<(e: DocEvent) => void>();

  constructor(
    snap: FileSnap,
    private sendOp: SendOp,
  ) {
    this.id = snap.id;
    this.name = snap.name;
    this.text = snap.text;
    this.rev = snap.rev;
  }

  subscribe(fn: (e: DocEvent) => void) {
    this.subs.add(fn);
    return () => {
      this.subs.delete(fn);
    };
  }
  private emit(e: DocEvent) {
    this.subs.forEach((f) => f(e));
  }

  get pending() {
    return this.state !== "sync";
  }

  /** A local edit that has already been applied to the editor. */
  local(op: Op) {
    this.text = apply(this.text, op);
    if (this.state === "sync") {
      this.state = "await";
      this.out = op;
      this.sendOp(this.id, this.rev, op);
    } else if (this.state === "await") {
      this.state = "buffer";
      this.buf = op;
    } else this.buf = compose(this.buf!, op);
  }

  /** An operation from the server, already ordered after everything we have acknowledged. */
  remote(op: Op) {
    let o = op;
    if (this.state === "await") {
      [this.out, o] = transform(this.out!, o);
    } else if (this.state === "buffer") {
      [this.out, o] = transform(this.out!, o);
      [this.buf, o] = transform(this.buf!, o);
    }
    this.text = apply(this.text, o);
    this.rev++;
    this.emit({ t: "remote", op: o });
  }

  ack() {
    this.rev++;
    if (this.state === "await") {
      this.state = "sync";
      this.out = null;
    } else if (this.state === "buffer") {
      this.out = this.buf;
      this.buf = null;
      this.state = "await";
      this.sendOp(this.id, this.rev, this.out!);
    }
  }

  reset(snap: FileSnap) {
    this.name = snap.name;
    this.text = snap.text;
    this.rev = snap.rev;
    this.state = "sync";
    this.out = this.buf = null;
    this.emit({ t: "reset" });
  }
}
