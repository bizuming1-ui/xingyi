import { poll, TOPIC_RE } from "@/server/hub";

export const dynamic = "force-dynamic";
export const runtime = "nodejs";

const NO_STORE = { "Cache-Control": "no-store" };

/** POST { t: topics[], s: cursor, e: epoch, w: waitMs } - long poll for new messages. */
export async function POST(req: Request) {
  let body: { t?: unknown; s?: unknown; e?: unknown; w?: unknown };
  try {
    body = await req.json();
  } catch {
    return Response.json({ ok: false }, { status: 400, headers: NO_STORE });
  }
  const topics = Array.isArray(body.t) ? body.t.filter((x): x is string => typeof x === "string" && TOPIC_RE.test(x)).slice(0, 12) : [];
  const since = Number(body.s) > 0 ? Number(body.s) : 0;
  const wait = Math.max(0, Math.min(25_000, Number(body.w) || 0));
  const epoch = typeof body.e === "string" ? body.e : undefined;
  const r = await poll(topics, since, epoch, wait, req.signal);
  return Response.json({ ok: true, e: r.epoch, seq: r.seq, m: r.msgs }, { headers: NO_STORE });
}
