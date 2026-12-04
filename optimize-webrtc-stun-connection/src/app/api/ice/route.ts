import { createHmac } from "crypto";

export const dynamic = "force-dynamic";
export const runtime = "nodejs";

interface IceServer {
  urls: string[];
  username?: string;
  credential?: string;
}

interface Cached {
  at: number;
  ttl: number;
  turn: IceServer[];
  source: string;
}

const g = globalThis as unknown as { __xingyiIce?: Cached };

const list = (v: string | undefined) => (v ?? "").split(/[\s,]+/).filter(Boolean);

/** Free public relay, only ever used when nothing of your own is configured (best effort). */
const PUBLIC_TURN: IceServer[] = [
  {
    urls: [
      "turn:openrelay.metered.ca:80",
      "turn:openrelay.metered.ca:443",
      "turn:openrelay.metered.ca:443?transport=tcp",
      "turns:openrelay.metered.ca:443?transport=tcp",
    ],
    username: "openrelayproject",
    credential: "openrelayproject",
  },
];

async function timedJson(url: string, init?: RequestInit): Promise<unknown> {
  const ctl = new AbortController();
  const t = setTimeout(() => ctl.abort(), 4500);
  try {
    const r = await fetch(url, { ...init, signal: ctl.signal, cache: "no-store" });
    if (!r.ok) throw new Error(String(r.status));
    return await r.json();
  } finally {
    clearTimeout(t);
  }
}

const onlyTurn = (arr: unknown): IceServer[] => {
  if (!Array.isArray(arr)) return [];
  const out: IceServer[] = [];
  for (const s of arr as { urls?: string | string[]; username?: string; credential?: string }[]) {
    const urls = (Array.isArray(s.urls) ? s.urls : s.urls ? [s.urls] : []).filter((u) => /^turns?:/i.test(u));
    if (urls.length) out.push({ urls, username: s.username, credential: s.credential });
  }
  return out;
};

async function build(): Promise<Omit<Cached, "at">> {
  const env = process.env;

  // 1) your own coturn / any TURN server (shared secret => short-lived credentials)
  const urls = list(env.TURN_URLS);
  if (urls.length && env.TURN_SECRET) {
    const username = `${Math.floor(Date.now() / 1000) + 6 * 3600}:xingyi`;
    const credential = createHmac("sha1", env.TURN_SECRET).update(username).digest("base64");
    return { ttl: 3 * 3600_000, source: "turn-secret", turn: [{ urls, username, credential }] };
  }
  // 2) static TURN credentials
  if (urls.length && env.TURN_USERNAME) {
    return { ttl: 3600_000, source: "turn-static", turn: [{ urls, username: env.TURN_USERNAME, credential: env.TURN_CREDENTIAL ?? "" }] };
  }
  // 3) Cloudflare Realtime TURN (free tier)
  if (env.CF_TURN_KEY_ID && env.CF_TURN_API_TOKEN) {
    try {
      const j = (await timedJson(`https://rtc.live.cloudflare.com/v1/turn/keys/${env.CF_TURN_KEY_ID}/credentials/generate-ice-servers`, {
        method: "POST",
        headers: { Authorization: `Bearer ${env.CF_TURN_API_TOKEN}`, "Content-Type": "application/json" },
        body: JSON.stringify({ ttl: 86400 }),
      })) as { iceServers?: unknown };
      const turn = onlyTurn(j.iceServers);
      if (turn.length) return { ttl: 6 * 3600_000, source: "cloudflare", turn };
    } catch {
      /* fall through */
    }
  }
  // 4) Metered.ca TURN
  if (env.METERED_DOMAIN && env.METERED_API_KEY) {
    try {
      const j = await timedJson(`https://${env.METERED_DOMAIN}/api/v1/turn/credentials?apiKey=${encodeURIComponent(env.METERED_API_KEY)}`);
      const turn = onlyTurn(j);
      if (turn.length) return { ttl: 3600_000, source: "metered", turn };
    } catch {
      /* fall through */
    }
  }
  // 5) public best-effort relay; the server-side video relay remains the guaranteed path
  return { ttl: 3600_000, source: "public", turn: PUBLIC_TURN };
}

/** GET /api/ice -> { turn: [...], source } : TURN servers every peer should add to its ICE list. */
export async function GET() {
  let c = g.__xingyiIce;
  if (!c || Date.now() - c.at > c.ttl) {
    const b = await build();
    c = g.__xingyiIce = { ...b, at: Date.now() };
  }
  return Response.json({ turn: c.turn, source: c.source }, { headers: { "Cache-Control": "no-store" } });
}
