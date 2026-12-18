import type { ICEServer } from "./protocol";
import { getSettings, type Settings } from "./settings";

import { DEFAULT_STUN } from "./settings";
export { DEFAULT_STUN };

const norm = (u: string) => u.trim().replace(/^(stuns?:)\/\//, "$1");

/**
 * Optional TURN relay baked in at build time (VITE_TURN_URLS="turns:host:443?transport=tcp,turn:host:3478",
 * VITE_TURN_USERNAME, VITE_TURN_CREDENTIAL). Public credential-less TURN services no longer exist
 * (openrelay.metered.ca is gone), so a static site can only relay media through a TURN you provide.
 */
function builtinTurn(): ICEServer[] {
  const env = import.meta.env;
  const urls = String(env.VITE_TURN_URLS ?? "").split(/[\s,]+/).filter(Boolean);
  if (!urls.length) return [];
  return [{ urls, username: String(env.VITE_TURN_USERNAME ?? ""), credential: String(env.VITE_TURN_CREDENTIAL ?? "") }];
}

export function userTurn(s: Settings = getSettings()): ICEServer[] {
  return s.turn
    .filter((t) => t.urls.trim())
    .map((t) => ({
      urls: t.urls.split(/[\s,]+/).filter(Boolean),
      username: t.username,
      credential: t.credential,
    }));
}

/**
 * ICE servers for one peer connection. `base` is what the room owner handed out; we always merge
 * it with our own built-in list so a guest in a different region still gets servers it can reach.
 *  level 0: STUN only (what the room mode asked for)
 *  level 1+: additionally any TURN server configured in Settings, and STUN even for "local" rooms
 */
export function iceFor(base: ICEServer[] | undefined, level = 0, s: Settings = getSettings()): ICEServer[] {
  const stun = new Set<string>();
  const out: ICEServer[] = [];
  const add = (urls: string[]) => urls.map(norm).filter(Boolean).forEach((u) => /^stuns?:/i.test(u) && stun.add(u));
  const baseList = base ?? [];
  const wantsStun = baseList.length > 0 || level >= 1;
  baseList.forEach((srv) => {
    if (srv.urls.some((u) => /^turns?:/i.test(u))) out.push(srv);
    else add(srv.urls);
  });
  if (wantsStun) {
    add(s.stun.filter(Boolean));
    add(DEFAULT_STUN);
  }
  // relay candidates are only chosen when no direct path works, so they cost nothing otherwise
  if (wantsStun || level >= 1) {
    for (const t of builtinTurn()) if (!out.some((o) => o.urls.join() === t.urls.join())) out.push(t);
  }
  if (level >= 1) {
    for (const t of userTurn(s)) if (!out.some((o) => o.urls.join() === t.urls.join())) out.push(t);
  }
  return [...out, ...(stun.size ? [{ urls: [...stun].slice(0, 10) }] : [])];
}

/** RTCPeerConnection config shared by every connection we create. */
export function rtcConfig(ice: ICEServer[], s: Settings = getSettings()): RTCConfiguration {
  return {
    iceServers: ice,
    iceCandidatePoolSize: ice.length ? 2 : 0,
    bundlePolicy: "max-bundle",
    ...(s.forceRelay ? { iceTransportPolicy: "relay" as const } : {}),
  };
}

/** Batches local ICE candidates so signalling channels see few, small messages. */
export function candidateBatcher(send: (c: RTCIceCandidateInit[]) => void, delay = 120) {
  let buf: RTCIceCandidateInit[] = [];
  let t: ReturnType<typeof setTimeout> | null = null;
  const flush = () => {
    if (t) clearTimeout(t);
    t = null;
    if (buf.length) send(buf.splice(0));
  };
  return {
    push(c: RTCIceCandidate | null) {
      if (!c) return flush();
      buf.push(typeof c.toJSON === "function" ? c.toJSON() : (c as unknown as RTCIceCandidateInit));
      if (!t) t = setTimeout(flush, delay);
    },
    flush,
  };
}

/* ---------------- network diagnosis ---------------- */

export interface NetReport {
  done: boolean;
  stun: { url: string; ok: boolean; ms: number; addr?: string }[];
  publicIp?: string;
  ipv6: boolean;
  nat: "unknown" | "none" | "cone" | "symmetric" | "blocked";
  summary: string;
}

/** Ask every STUN server individually what our public address looks like. */
export async function probeNetwork(onUpdate?: (r: NetReport) => void, s: Settings = getSettings()): Promise<NetReport> {
  const urls = [...new Set([...s.stun.filter(Boolean), ...DEFAULT_STUN].map(norm))].slice(0, 8);
  const report: NetReport = { done: false, stun: [], ipv6: false, nat: "unknown", summary: "Testing…" };
  const mapped = new Map<string, string>();
  const t0 = performance.now();
  await Promise.all(
    urls.map(
      (url) =>
        new Promise<void>((resolve) => {
          let pc: RTCPeerConnection;
          try {
            pc = new RTCPeerConnection({ iceServers: [{ urls: [url] }] });
          } catch {
            report.stun.push({ url, ok: false, ms: 0 });
            return resolve();
          }
          let found = false;
          let ended = false;
          const finish = () => {
            if (ended) return;
            ended = true;
            clearTimeout(timer);
            if (!found) report.stun.push({ url, ok: false, ms: 0 });
            try {
              pc.close();
            } catch {
              /* noop */
            }
            onUpdate?.({ ...report, stun: [...report.stun] });
            resolve();
          };
          const timer = setTimeout(finish, 4500);
          pc.createDataChannel("probe");
          pc.onicecandidate = (e) => {
            const c = e.candidate;
            if (!c) return finish();
            if (!/ typ srflx/.test(c.candidate)) return;
            const m = c.candidate.match(/ ([0-9a-fA-F.:]+) (\d+) typ srflx/);
            if (!m) return;
            if (m[1].includes(":")) report.ipv6 = true;
            else if (!found) {
              found = true;
              report.stun.push({ url, ok: true, ms: Math.round(performance.now() - t0), addr: `${m[1]}:${m[2]}` });
              mapped.set(url, `${m[1]}:${m[2]}`);
              report.publicIp = m[1];
            }
          };
          pc.createOffer()
            .then((o) => pc.setLocalDescription(o))
            .catch(finish);
        }),
    ),
  );
  const ports = new Set([...mapped.values()].map((v) => v.split(":").pop()));
  const ips = new Set([...mapped.values()].map((v) => v.split(":")[0]));
  if (mapped.size === 0) {
    report.nat = "blocked";
    report.summary =
      "No STUN server answered. UDP seems blocked on this network (or a VPN/firewall interferes). Rooms still open through the broker channel, but live screen video needs UDP or a TURN server.";
  } else if (mapped.size >= 2 && (ports.size > 1 || ips.size > 1)) {
    report.nat = "symmetric";
    report.summary =
      "Symmetric NAT detected (the public port changes per destination). Direct P2P with STUN only often fails here — add a TURN server in Settings for a guaranteed video path.";
  } else {
    report.nat = mapped.size >= 2 ? "cone" : "unknown";
    report.summary = `STUN works (${mapped.size}/${urls.length} servers answered)${report.ipv6 ? ", IPv6 available" : ""}. This network should allow direct P2P.`;
  }
  report.done = true;
  onUpdate?.({ ...report, stun: [...report.stun] });
  return report;
}
