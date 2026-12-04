import type { ICEServer } from "./protocol";

/**
 * TURN servers handed out by this server (/api/ice). They are appended to every ICE list, so a
 * peer pair that STUN alone cannot connect (symmetric NAT, mobile CGNAT, strict firewall) still
 * finds a relayed path - while pairs that CAN connect directly keep using the direct path,
 * because ICE always prefers host/srflx candidates over relay ones.
 */
let turn: ICEServer[] = [];
let source = "none";
let loadedAt = 0;
let inflight: Promise<void> | null = null;

export const serverTurn = (): ICEServer[] => turn;
export const serverTurnSource = () => source;

export function loadServerIce(force = false): Promise<void> {
  if (!force && loadedAt && Date.now() - loadedAt < 20 * 60_000) return Promise.resolve();
  if (inflight) return inflight;
  inflight = (async () => {
    try {
      const ctl = new AbortController();
      const t = setTimeout(() => ctl.abort(), 4000);
      const r = await fetch("/api/ice", { cache: "no-store", signal: ctl.signal });
      clearTimeout(t);
      if (!r.ok) return;
      const j = (await r.json()) as { turn?: ICEServer[]; source?: string };
      if (Array.isArray(j.turn)) {
        turn = j.turn.filter((s) => s && Array.isArray(s.urls) && s.urls.length);
        source = j.source ?? "server";
        loadedAt = Date.now();
      }
    } catch {
      /* offline / blocked: STUN keeps working */
    } finally {
      inflight = null;
    }
  })();
  return inflight;
}
