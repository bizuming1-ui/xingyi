/**
 * Same-origin rendezvous hub. This replaces "hope a public MQTT broker is reachable" with a
 * mailbox that lives on the very server that served the page - so ANY visitor can reach it
 * (plain HTTPS on 443, long-poll, no WebSocket / odd ports needed).
 *
 *  - topic mailbox : publish / long-poll, used for signalling AND for the encrypted data lane
 *  - video slot    : latest JPEG frame per sharer, the TCP fallback when WebRTC cannot connect
 *
 * State is ephemeral on purpose (everything expires in seconds). It is kept on `globalThis`
 * so every route bundle of the same Node process sees the same hub.
 */

export interface HubMsg {
  seq: number;
  topic: string;
  payload: string;
  ts: number;
}

interface Waiter {
  topics: Set<string>;
  wake: () => void;
}

interface VideoSlot {
  seq: number;
  buf: Uint8Array | null;
  ts: number;
  waiters: Set<() => void>;
}

interface HubState {
  epoch: string;
  seq: number;
  topics: Map<string, HubMsg[]>;
  waiters: Map<string, Set<Waiter>>;
  video: Map<string, VideoSlot>;
  sweeper?: ReturnType<typeof setInterval>;
}

const TTL_MS = 120_000;
const REPLAY_MS = 25_000;
const MAX_PER_TOPIC = 500;
const MAX_TOPICS = 6000;
const VIDEO_TTL_MS = 60_000;

const g = globalThis as unknown as { __xingyiHub?: HubState };

function hub(): HubState {
  if (!g.__xingyiHub) {
    const h: HubState = {
      epoch: Math.random().toString(36).slice(2, 10) + Date.now().toString(36),
      seq: 0,
      topics: new Map(),
      waiters: new Map(),
      video: new Map(),
    };
    h.sweeper = setInterval(() => sweep(h), 15_000);
    (h.sweeper as unknown as { unref?: () => void }).unref?.();
    g.__xingyiHub = h;
  }
  return g.__xingyiHub;
}

function sweep(h: HubState) {
  const now = Date.now();
  for (const [t, list] of h.topics) {
    while (list.length && now - list[0].ts > TTL_MS) list.shift();
    if (!list.length) h.topics.delete(t);
  }
  for (const [k, v] of h.video) {
    if (now - v.ts > VIDEO_TTL_MS && !v.waiters.size) h.video.delete(k);
  }
}

export const TOPIC_RE = /^[A-Za-z0-9][A-Za-z0-9/_.-]{2,199}$/;

export function publish(items: [string, string][]): number {
  const h = hub();
  const now = Date.now();
  const touched = new Set<string>();
  for (const [topic, payload] of items) {
    if (!h.topics.has(topic) && h.topics.size >= MAX_TOPICS) continue;
    const m: HubMsg = { seq: ++h.seq, topic, payload, ts: now };
    let list = h.topics.get(topic);
    if (!list) h.topics.set(topic, (list = []));
    list.push(m);
    if (list.length > MAX_PER_TOPIC) list.splice(0, list.length - MAX_PER_TOPIC);
    touched.add(topic);
  }
  for (const t of touched) {
    const ws = h.waiters.get(t);
    if (ws) [...ws].forEach((w) => w.wake());
  }
  return h.seq;
}

function collect(h: HubState, topics: string[], since: number): HubMsg[] {
  const out: HubMsg[] = [];
  const minTs = since <= 0 ? Date.now() - REPLAY_MS : 0;
  for (const t of topics) {
    const list = h.topics.get(t);
    if (!list) continue;
    for (const m of list) if (m.seq > since && m.ts >= minTs) out.push(m);
  }
  return out.sort((a, b) => a.seq - b.seq);
}

export interface PollResult {
  epoch: string;
  seq: number;
  msgs: [string, string][];
}

/** Long poll: resolves as soon as a message for one of `topics` is newer than `since`. */
export function poll(topics: string[], since: number, epoch: string | undefined, waitMs: number, signal?: AbortSignal): Promise<PollResult> {
  const h = hub();
  // the server restarted since the client last asked: its cursor is meaningless
  if (epoch !== h.epoch) since = 0;
  const done = (): PollResult => {
    const msgs = collect(h, topics, since);
    return { epoch: h.epoch, seq: h.seq, msgs: msgs.map((m) => [m.topic, m.payload]) };
  };
  const first = done();
  if (first.msgs.length || waitMs <= 0 || !topics.length || signal?.aborted) return Promise.resolve(first);
  return new Promise((resolve) => {
    const w: Waiter = { topics: new Set(topics), wake: () => finish() };
    let timer: ReturnType<typeof setTimeout> | null = null;
    let settled = false;
    const finish = () => {
      if (settled) return;
      settled = true;
      if (timer) clearTimeout(timer);
      signal?.removeEventListener("abort", finish);
      for (const t of w.topics) {
        const set = h.waiters.get(t);
        set?.delete(w);
        if (set && !set.size) h.waiters.delete(t);
      }
      resolve(done());
    };
    for (const t of w.topics) {
      let set = h.waiters.get(t);
      if (!set) h.waiters.set(t, (set = new Set()));
      set.add(w);
    }
    timer = setTimeout(finish, Math.min(waitMs, 25_000));
    signal?.addEventListener("abort", finish);
  });
}

/* ------------------------------------------------------------------ video relay */

export function putFrame(key: string, buf: Uint8Array): number {
  const h = hub();
  let slot = h.video.get(key);
  if (!slot) {
    if (h.video.size > 400) return 0;
    h.video.set(key, (slot = { seq: 0, buf: null, ts: 0, waiters: new Set() }));
  }
  slot.seq++;
  slot.buf = buf;
  slot.ts = Date.now();
  [...slot.waiters].forEach((w) => w());
  return slot.seq;
}

export function takeFrame(key: string, after: number, waitMs: number, signal?: AbortSignal): Promise<{ seq: number; buf: Uint8Array } | null> {
  const h = hub();
  const cur = h.video.get(key);
  if (cur?.buf && cur.seq !== after) return Promise.resolve({ seq: cur.seq, buf: cur.buf });
  if (signal?.aborted || waitMs <= 0) return Promise.resolve(null);
  return new Promise((resolve) => {
    let slot = h.video.get(key);
    if (!slot) h.video.set(key, (slot = { seq: 0, buf: null, ts: Date.now(), waiters: new Set() }));
    const s = slot;
    let timer: ReturnType<typeof setTimeout> | null = null;
    let settled = false;
    const finish = () => {
      if (settled) return;
      settled = true;
      if (timer) clearTimeout(timer);
      signal?.removeEventListener("abort", finish);
      s.waiters.delete(finish);
      resolve(s.buf && s.seq !== after ? { seq: s.seq, buf: s.buf } : null);
    };
    s.waiters.add(finish);
    timer = setTimeout(finish, Math.min(waitMs, 25_000));
    signal?.addEventListener("abort", finish);
  });
}
