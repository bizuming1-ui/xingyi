import { publish, TOPIC_RE } from "@/server/hub";

export const dynamic = "force-dynamic";
export const runtime = "nodejs";

const NO_STORE = { "Cache-Control": "no-store" };

/** POST { m: [[topic, payload], ...] } - drop messages into the mailbox. */
export async function POST(req: Request) {
  let body: { m?: unknown };
  try {
    const len = Number(req.headers.get("content-length") ?? 0);
    if (len > 1_500_000) return Response.json({ ok: false }, { status: 413, headers: NO_STORE });
    body = await req.json();
  } catch {
    return Response.json({ ok: false }, { status: 400, headers: NO_STORE });
  }
  const items: [string, string][] = [];
  if (Array.isArray(body.m)) {
    for (const it of body.m.slice(0, 300)) {
      if (!Array.isArray(it) || typeof it[0] !== "string" || typeof it[1] !== "string") continue;
      if (!TOPIC_RE.test(it[0]) || it[1].length > 400_000) continue;
      items.push([it[0], it[1]]);
    }
  }
  const seq = items.length ? publish(items) : 0;
  return Response.json({ ok: true, n: items.length, seq }, { headers: NO_STORE });
}
