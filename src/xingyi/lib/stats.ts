export interface SessionStats {
  bitrateKbps: number;
  fps: number;
  /** cumulative frames decoded (viewer) / encoded (sharer): > 0 proves video really flows */
  frames: number;
  width: number;
  height: number;
  codec: string;
  lossPct: number;
  jitterMs: number;
  rttMs: number;
  localType: string;
  remoteType: string;
  protocol: string;
  limit: string;
}

export interface StatsCursor {
  bytes: number;
  ts: number;
}

/* eslint-disable @typescript-eslint/no-explicit-any */
export async function readStats(
  pc: RTCPeerConnection,
  role: "host" | "client",
  prev?: StatsCursor,
): Promise<{ stats: SessionStats; cursor: StatsCursor }> {
  const report = await pc.getStats();
  const byId = new Map<string, any>();
  let rtp: any = null;
  let transport: any = null;
  const pairs: any[] = [];
  report.forEach((r: any) => {
    byId.set(r.id, r);
    if (r.kind === "video" && r.type === (role === "client" ? "inbound-rtp" : "outbound-rtp")) rtp = r;
    if (r.type === "transport") transport = r;
    if (r.type === "candidate-pair") pairs.push(r);
  });
  const pair =
    (transport && byId.get(transport.selectedCandidatePairId)) ||
    pairs.find((p) => p.nominated && p.state === "succeeded") ||
    pairs.find((p) => p.state === "succeeded");
  const bytes = rtp ? (role === "client" ? rtp.bytesReceived : rtp.bytesSent) ?? 0 : 0;
  const ts = rtp?.timestamp ?? performance.now();
  const kbps = prev && ts > prev.ts ? Math.max(0, ((bytes - prev.bytes) * 8) / (ts - prev.ts)) : 0;
  const lost = rtp?.packetsLost ?? 0;
  const recv = rtp?.packetsReceived ?? 0;
  const codec = rtp?.codecId ? byId.get(rtp.codecId) : null;
  const local = pair ? byId.get(pair.localCandidateId) : null;
  const remote = pair ? byId.get(pair.remoteCandidateId) : null;
  return {
    cursor: { bytes, ts },
    stats: {
      bitrateKbps: Math.round(kbps),
      fps: Math.round(rtp?.framesPerSecond ?? 0),
      frames: (role === "client" ? rtp?.framesDecoded : rtp?.framesEncoded) ?? 0,
      width: rtp?.frameWidth ?? 0,
      height: rtp?.frameHeight ?? 0,
      codec: codec ? String(codec.mimeType ?? "").replace("video/", "") : "",
      lossPct: recv + lost > 0 ? Math.round((lost / (recv + lost)) * 1000) / 10 : 0,
      jitterMs: Math.round((rtp?.jitter ?? 0) * 1000),
      rttMs: Math.round((pair?.currentRoundTripTime ?? 0) * 1000),
      localType: local?.candidateType ?? "",
      remoteType: remote?.candidateType ?? "",
      protocol: local?.protocol ?? "",
      limit: rtp?.qualityLimitationReason && rtp.qualityLimitationReason !== "none" ? rtp.qualityLimitationReason : "",
    },
  };
}

export const connectionPath = (s?: SessionStats) => {
  if (!s || !s.localType) return "";
  if (s.localType === "relay" || s.remoteType === "relay") return "relay (TURN)";
  if (s.localType === "host" && s.remoteType === "host") return "direct (LAN)";
  return "direct (P2P)";
};
