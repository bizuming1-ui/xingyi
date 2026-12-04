/**
 * Text Operational Transformation (retain / insert / delete components).
 * An Op is an array: positive number = retain n, negative number = delete n, string = insert.
 * Algorithm follows the classic Jupiter / ot.js design, with the room owner acting as the
 * central (authoritative) server - exactly the role the Go server plays in Screego.
 */
export type Op = (number | string)[];

const isRetain = (o: unknown): o is number => typeof o === "number" && o > 0;
const isDelete = (o: unknown): o is number => typeof o === "number" && o < 0;
const isInsert = (o: unknown): o is string => typeof o === "string";

class Builder {
  ops: Op = [];
  retain(n: number) {
    if (n <= 0) return this;
    const last = this.ops[this.ops.length - 1];
    if (isRetain(last)) this.ops[this.ops.length - 1] = last + n;
    else this.ops.push(n);
    return this;
  }
  insert(s: string) {
    if (!s) return this;
    const n = this.ops.length;
    const last = this.ops[n - 1];
    if (isInsert(last)) this.ops[n - 1] = last + s;
    else if (isDelete(last)) {
      // canonical form: inserts go before deletes
      if (isInsert(this.ops[n - 2])) this.ops[n - 2] = (this.ops[n - 2] as string) + s;
      else this.ops.splice(n - 1, 0, s);
    } else this.ops.push(s);
    return this;
  }
  delete(n: number) {
    n = Math.abs(n);
    if (n === 0) return this;
    const last = this.ops[this.ops.length - 1];
    if (isDelete(last)) this.ops[this.ops.length - 1] = last - n;
    else this.ops.push(-n);
    return this;
  }
}

export const opBaseLength = (op: Op) =>
  op.reduce<number>((l, o) => (isRetain(o) ? l + o : isDelete(o) ? l - o : l), 0);

export const opTargetLength = (op: Op) =>
  op.reduce<number>((l, o) => (isRetain(o) ? l + o : isInsert(o) ? l + o.length : l), 0);

export const isNoop = (op: Op) => op.length === 0 || (op.length === 1 && isRetain(op[0]));

export function apply(str: string, op: Op): string {
  if (opBaseLength(op) !== str.length) throw new Error("OT: base length mismatch");
  const out: string[] = [];
  let i = 0;
  for (const o of op) {
    if (isRetain(o)) {
      out.push(str.slice(i, i + o));
      i += o;
    } else if (isInsert(o)) out.push(o);
    else i -= o;
  }
  return out.join("");
}

export function compose(a: Op, b: Op): Op {
  if (opTargetLength(a) !== opBaseLength(b)) throw new Error("OT: compose length mismatch");
  const res = new Builder();
  let i1 = 0,
    i2 = 0;
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  let o1: any = a[i1++],
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    o2: any = b[i2++];
  for (;;) {
    if (o1 === undefined && o2 === undefined) break;
    if (isDelete(o1)) {
      res.delete(o1);
      o1 = a[i1++];
      continue;
    }
    if (isInsert(o2)) {
      res.insert(o2);
      o2 = b[i2++];
      continue;
    }
    if (o1 === undefined || o2 === undefined) throw new Error("OT: compose too short");
    if (isRetain(o1) && isRetain(o2)) {
      if (o1 > o2) {
        res.retain(o2);
        o1 -= o2;
        o2 = b[i2++];
      } else if (o1 === o2) {
        res.retain(o1);
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        res.retain(o1);
        o2 -= o1;
        o1 = a[i1++];
      }
    } else if (isInsert(o1) && isDelete(o2)) {
      if (o1.length > -o2) {
        o1 = o1.slice(-o2);
        o2 = b[i2++];
      } else if (o1.length === -o2) {
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        o2 += o1.length;
        o1 = a[i1++];
      }
    } else if (isInsert(o1) && isRetain(o2)) {
      if (o1.length > o2) {
        res.insert(o1.slice(0, o2));
        o1 = o1.slice(o2);
        o2 = b[i2++];
      } else if (o1.length === o2) {
        res.insert(o1);
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        res.insert(o1);
        o2 -= o1.length;
        o1 = a[i1++];
      }
    } else if (isRetain(o1) && isDelete(o2)) {
      if (o1 > -o2) {
        res.delete(o2);
        o1 += o2;
        o2 = b[i2++];
      } else if (o1 === -o2) {
        res.delete(o2);
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        res.delete(o1);
        o2 += o1;
        o1 = a[i1++];
      }
    } else throw new Error("OT: compose unreachable");
  }
  return res.ops;
}

/** transform(a, b) -> [a', b'] such that apply(apply(s,a),b') == apply(apply(s,b),a'). `a` wins insert ties. */
export function transform(a: Op, b: Op): [Op, Op] {
  if (opBaseLength(a) !== opBaseLength(b)) throw new Error("OT: transform length mismatch");
  const a2 = new Builder(),
    b2 = new Builder();
  let i1 = 0,
    i2 = 0;
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  let o1: any = a[i1++],
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    o2: any = b[i2++];
  for (;;) {
    if (o1 === undefined && o2 === undefined) break;
    if (isInsert(o1)) {
      a2.insert(o1);
      b2.retain(o1.length);
      o1 = a[i1++];
      continue;
    }
    if (isInsert(o2)) {
      a2.retain(o2.length);
      b2.insert(o2);
      o2 = b[i2++];
      continue;
    }
    if (o1 === undefined || o2 === undefined) throw new Error("OT: transform too short");
    let min: number;
    if (isRetain(o1) && isRetain(o2)) {
      if (o1 > o2) {
        min = o2;
        o1 -= o2;
        o2 = b[i2++];
      } else if (o1 === o2) {
        min = o1;
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        min = o1;
        o2 -= o1;
        o1 = a[i1++];
      }
      a2.retain(min);
      b2.retain(min);
    } else if (isDelete(o1) && isDelete(o2)) {
      if (-o1 > -o2) {
        o1 -= o2;
        o2 = b[i2++];
      } else if (o1 === o2) {
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        o2 -= o1;
        o1 = a[i1++];
      }
    } else if (isDelete(o1) && isRetain(o2)) {
      if (-o1 > o2) {
        min = o2;
        o1 += o2;
        o2 = b[i2++];
      } else if (-o1 === o2) {
        min = o2;
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        min = -o1;
        o2 += o1;
        o1 = a[i1++];
      }
      a2.delete(min);
    } else if (isRetain(o1) && isDelete(o2)) {
      if (o1 > -o2) {
        min = -o2;
        o1 += o2;
        o2 = b[i2++];
      } else if (o1 === -o2) {
        min = o1;
        o1 = a[i1++];
        o2 = b[i2++];
      } else {
        min = o1;
        o2 += o1;
        o1 = a[i1++];
      }
      b2.delete(min);
    } else throw new Error("OT: transform unreachable");
  }
  return [a2.ops, b2.ops];
}

export interface TextChange {
  from: number;
  to: number;
  insert: string;
}

/** Build an op from non-overlapping changes expressed in the coordinates of the original document. */
export function fromChanges(docLength: number, changes: TextChange[]): Op {
  const b = new Builder();
  let pos = 0;
  for (const c of changes) {
    b.retain(c.from - pos);
    b.delete(c.to - c.from);
    b.insert(c.insert);
    pos = c.to;
  }
  b.retain(docLength - pos);
  return b.ops;
}

/** Convert an op to changes in original-document coordinates (usable as one CodeMirror dispatch). */
export function toChanges(op: Op): TextChange[] {
  const out: TextChange[] = [];
  let pos = 0;
  for (const o of op) {
    if (isRetain(o)) pos += o;
    else if (isInsert(o)) out.push({ from: pos, to: pos, insert: o });
    else {
      out.push({ from: pos, to: pos - o, insert: "" });
      pos -= o;
    }
  }
  return out;
}

/** Map a position through an op (used for remote cursors). */
export function transformPosition(pos: number, op: Op): number {
  let idx = 0;
  let p = pos;
  for (const o of op) {
    if (idx > pos) break;
    if (isRetain(o)) idx += o;
    else if (isInsert(o)) {
      p += o.length;
    } else {
      p -= Math.min(-o, Math.max(0, pos - idx));
      idx += -o;
    }
  }
  return Math.max(0, p);
}

/** Fallback diff: single replace between two strings. */
export function diffToOp(oldText: string, newText: string): Op {
  let s = 0;
  const max = Math.min(oldText.length, newText.length);
  while (s < max && oldText[s] === newText[s]) s++;
  let e = 0;
  while (e < max - s && oldText[oldText.length - 1 - e] === newText[newText.length - 1 - e]) e++;
  return fromChanges(oldText.length, [
    { from: s, to: oldText.length - e, insert: newText.slice(s, newText.length - e) },
  ]);
}
