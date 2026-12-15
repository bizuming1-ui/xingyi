import { onTick } from "./ticker";

/**
 * Last-resort screen path. When a viewer cannot get a WebRTC video route (symmetric NAT, UDP blocked,
 * no TURN), the sharer snapshots the shared screen as small JPEGs and sends them through the room
 * pipe - which already runs over the AES-GCM encrypted broker lane. It is a low frame rate picture,
 * but it works through any network that can reach the room at all.
 *
 *  - only runs while at least one viewer asked for it (see `framewant` in server.ts)
 *  - unchanged screens cost nothing (cheap change detection, keep-alive every few seconds)
 *  - JPEG quality adapts so a frame stays small enough for public brokers
 */
export interface FrameMsg {
  n: number;
  w: number;
  h: number;
  /** base64 JPEG (no data: prefix) */
  d: string;
}

const KEEPALIVE_MS = 5000;
const TARGET_MIN = 18_000;
const TARGET_MAX = 42_000;

export function startFrameEncoder(stream: MediaStream, pace: () => number, emit: (f: FrameMsg) => void): () => void {
  const vt = stream.getVideoTracks()[0];
  if (!vt) return () => undefined;

  const video = document.createElement("video");
  video.muted = true;
  video.playsInline = true;
  video.srcObject = new MediaStream([vt]);
  void video.play().catch(() => undefined);

  const canvas = document.createElement("canvas");
  const ctx = canvas.getContext("2d");
  const probe = document.createElement("canvas");
  probe.width = 48;
  probe.height = 27;
  const pctx = probe.getContext("2d", { willReadFrequently: true });
  if (!ctx || !pctx) return () => undefined;

  let prev: Uint8ClampedArray | null = null;
  let quality = 0.5;
  let seq = 0;
  let last = 0;
  let stopped = false;

  /** mean absolute difference of a 48x27 thumbnail against the last frame we sent */
  const changed = () => {
    pctx.drawImage(video, 0, 0, probe.width, probe.height);
    const cur = pctx.getImageData(0, 0, probe.width, probe.height).data;
    if (!prev) return cur;
    let sum = 0;
    for (let i = 0; i < cur.length; i += 4) sum += Math.abs(cur[i] - prev[i]) + Math.abs(cur[i + 1] - prev[i + 1]) + Math.abs(cur[i + 2] - prev[i + 2]);
    return sum / (cur.length / 4) > 1.2 ? cur : null;
  };

  const capture = () => {
    if (stopped || video.readyState < 2 || !video.videoWidth) return;
    const now = Date.now();
    const gap = Math.max(250, pace());
    if (now - last < gap * 0.85) return;
    let thumb: Uint8ClampedArray | null;
    try {
      thumb = changed();
    } catch {
      return;
    }
    if (!thumb && now - last < KEEPALIVE_MS) return;

    const maxW = gap >= 900 ? 960 : 1280;
    const scale = Math.min(1, maxW / video.videoWidth);
    const w = Math.max(2, Math.round(video.videoWidth * scale));
    const h = Math.max(2, Math.round(video.videoHeight * scale));
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w;
      canvas.height = h;
    }
    ctx.drawImage(video, 0, 0, w, h);
    let url: string;
    try {
      url = canvas.toDataURL("image/jpeg", quality);
    } catch {
      return;
    }
    const d = url.slice(url.indexOf(",") + 1);
    if (d.length > TARGET_MAX) quality = Math.max(0.28, quality - 0.08);
    else if (d.length < TARGET_MIN) quality = Math.min(0.72, quality + 0.05);
    if (thumb) prev = thumb;
    last = now;
    emit({ n: ++seq, w, h, d });
  };

  // main-thread timer for a smooth pace, plus the worker tick so a hidden tab keeps sending
  const timer = setInterval(capture, 250);
  const unTick = onTick(capture);
  return () => {
    stopped = true;
    clearInterval(timer);
    unTick();
    video.pause();
    video.srcObject = null;
  };
}
