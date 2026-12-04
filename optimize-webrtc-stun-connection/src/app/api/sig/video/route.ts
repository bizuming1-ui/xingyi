import { putFrame, takeFrame } from "@/server/hub";

export const dynamic = "force-dynamic";
export const runtime = "nodejs";

const KEY_RE = /^[A-Za-z0-9_.-]{4,120}$/;
const MAX_FRAME = 700_000;
const NO_STORE = { "Cache-Control": "no-store" };

/** PUT ?k=<key> (binary body) - the sharer uploads its newest (encrypted) JPEG frame. */
export async function PUT(req: Request) {
  const k = new URL(req.url).searchParams.get("k") ?? "";
  if (!KEY_RE.test(k)) return new Response(null, { status: 400, headers: NO_STORE });
  const len = Number(req.headers.get("content-length") ?? 0);
  if (len > MAX_FRAME) return new Response(null, { status: 413, headers: NO_STORE });
  const buf = new Uint8Array(await req.arrayBuffer());
  if (!buf.length || buf.length > MAX_FRAME) return new Response(null, { status: 413, headers: NO_STORE });
  const seq = putFrame(k, buf);
  return Response.json({ ok: true, seq }, { headers: NO_STORE });
}

/** GET ?k=<key>&after=<seq> - long poll for a frame newer than `after` (204 = nothing yet). */
export async function GET(req: Request) {
  const u = new URL(req.url);
  const k = u.searchParams.get("k") ?? "";
  if (!KEY_RE.test(k)) return new Response(null, { status: 400, headers: NO_STORE });
  const after = Number(u.searchParams.get("after")) || 0;
  const f = await takeFrame(k, after, 20_000, req.signal);
  if (!f) return new Response(null, { status: 204, headers: NO_STORE });
  return new Response(f.buf as unknown as BodyInit, {
    status: 200,
    headers: { ...NO_STORE, "Content-Type": "application/octet-stream", "X-Seq": String(f.seq), "Access-Control-Expose-Headers": "X-Seq" },
  });
}
