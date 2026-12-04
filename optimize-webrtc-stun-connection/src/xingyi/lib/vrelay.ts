import { laneCrypto } from "./hybrid";
import { hash53 } from "./ntfy";

/**
 * Last-resort video path. When WebRTC cannot be established between two networks (symmetric NAT
 * on both sides, UDP blocked, no TURN reachable) the sharer turns its screen into a stream of
 * small JPEG frames and uploads them over plain HTTPS to this server; viewers download the newest
 * frame and paint it into a canvas whose captureStream() feeds the normal video tile.
 *
 * It is TCP/443 only, so it works wherever the page itself loaded. Frames are AES-GCM encrypted
 * with the room-code key (same as the data lane), the server only ever sees ciphertext.
 * Frame rate / quality adapt to the measured upload time, and unchanged screens are not re-sent.
 */

export const relayKey = (room: string, sharer: string) => {
  const r = room.trim().toLowerCase();
  return `v${hash53(r)}${hash53(r, 5)}-${sharer}`;
};

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** setInterval that keeps firing at full speed in a background tab (workers are not throttled). */
function fastTick(ms: number, fn: () => void): () => void {
  try {
    const url = URL.createObjectURL(new Blob([`setInterval(function(){postMessage(0)},${ms})`], { type: "text/javascript" }));
    const w = new Worker(url);
    w.onmessage = fn;
    let fallback: ReturnType<typeof setInterval> | null = null;
    w.onerror = () => {
      w.terminate();
      fallback = setInterval(fn, ms);
    };
    return () => {
      w.terminate();
      URL.revokeObjectURL(url);
      if (fallback) clearInterval(fallback);
    };
  } catch {
    const t = setInterval(fn, ms);
    return () => clearInterval(t);
  }
}

/* ------------------------------------------------------------------ sharer */

export class RelaySender {
  private video = document.createElement("video");
  private canvas = document.createElement("canvas");
  private tiny = document.createElement("canvas");
  private ctx = this.canvas.getContext("2d", { alpha: false })!;
  private tctx = this.tiny.getContext("2d", { willReadFrequently: true })!;
  private stopTick: (() => void) | null = null;
  private running = false;
  private busy = false;
  private quality = 0.62;
  private scale = 1;
  private minGap = 120;
  private lastSent = 0;
  private lastSig: Uint8ClampedArray | null = null;
  private errors = 0;
  frames = 0;

  constructor(
    stream: MediaStream,
    private key: string,
    private room: string,
  ) {
    this.video.muted = true;
    this.video.playsInline = true;
    this.video.srcObject = new MediaStream(stream.getVideoTracks());
    this.tiny.width = 32;
    this.tiny.height = 18;
  }

  start() {
    if (this.running) return;
    this.running = true;
    void this.video.play().catch(() => undefined);
    this.stopTick = fastTick(80, () => void this.step());
  }

  stop() {
    this.running = false;
    this.stopTick?.();
    this.stopTick = null;
    this.video.pause();
    this.video.srcObject = null;
  }

  private changed(): boolean {
    try {
      this.tctx.drawImage(this.canvas, 0, 0, 32, 18);
      const d = this.tctx.getImageData(0, 0, 32, 18).data;
      const prev = this.lastSig;
      this.lastSig = d;
      if (!prev) return true;
      let diff = 0;
      for (let i = 0; i < d.length; i += 4) diff += Math.abs(d[i] - prev[i]) + Math.abs(d[i + 1] - prev[i + 1]) + Math.abs(d[i + 2] - prev[i + 2]);
      return diff > 120;
    } catch {
      return true;
    }
  }

  private async step() {
    if (!this.running || this.busy) return;
    const v = this.video;
    if (v.readyState < 2 || !v.videoWidth) {
      if (v.paused) void v.play().catch(() => undefined);
      return;
    }
    const now = performance.now();
    if (now - this.lastSent < this.minGap) return;
    const sc = Math.min(1, 1280 / Math.max(v.videoWidth, v.videoHeight)) * this.scale;
    const w = Math.max(16, Math.round(v.videoWidth * sc));
    const h = Math.max(16, Math.round(v.videoHeight * sc));
    if (this.canvas.width !== w || this.canvas.height !== h) {
      this.canvas.width = w;
      this.canvas.height = h;
      this.lastSig = null;
    }
    this.ctx.drawImage(v, 0, 0, w, h);
    // an unchanged screen only needs a heartbeat frame every couple of seconds
    if (!this.changed() && now - this.lastSent < 2000) return;

    this.busy = true;
    try {
      const blob = await new Promise<Blob | null>((res) => this.canvas.toBlob(res, "image/jpeg", this.quality));
      if (!blob || !this.running) return;
      const plain = new Uint8Array(await blob.arrayBuffer());
      const enc = await (await laneCrypto(this.room)).encBytes(plain);
      const t0 = performance.now();
      const r = await fetch(`/api/sig/video?k=${encodeURIComponent(this.key)}`, {
        method: "PUT",
        headers: { "Content-Type": "application/octet-stream" },
        body: enc as BufferSource,
        cache: "no-store",
      });
      if (!r.ok) throw new Error(String(r.status));
      const ms = performance.now() - t0;
      this.errors = 0;
      this.frames++;
      // adapt: big frames -> lower quality, then lower resolution; fast uploads -> recover
      if (plain.length > 110_000) {
        if (this.quality > 0.36) this.quality = Math.max(0.35, this.quality - 0.07);
        else this.scale = Math.max(0.5, this.scale - 0.1);
      } else if (plain.length < 45_000 && ms < 250) {
        if (this.scale < 1) this.scale = Math.min(1, this.scale + 0.05);
        else this.quality = Math.min(0.78, this.quality + 0.03);
      }
      this.minGap = Math.min(700, Math.max(90, ms * 0.7));
    } catch {
      this.errors++;
      this.minGap = Math.min(3000, 400 * this.errors);
    } finally {
      this.lastSent = performance.now();
      this.busy = false;
    }
  }
}

/* ------------------------------------------------------------------ viewer */

export class RelayViewer {
  readonly canvas = document.createElement("canvas");
  readonly stream: MediaStream;
  private ctx = this.canvas.getContext("2d", { alpha: false })!;
  private ctl = new AbortController();
  private running = false;
  private seq = 0;
  frames = 0;

  constructor(
    private room: string,
    private key: string,
    private onFrame: (first: boolean) => void,
  ) {
    this.canvas.width = 16;
    this.canvas.height = 16;
    // some browsers only produce frames from canvases that are attached to the document
    this.canvas.style.cssText = "position:fixed;left:-9999px;top:0;width:1px;height:1px;opacity:0;pointer-events:none";
    document.body.appendChild(this.canvas);
    this.stream = (this.canvas as HTMLCanvasElement & { captureStream(fps?: number): MediaStream }).captureStream();
  }

  start() {
    if (this.running) return;
    this.running = true;
    void this.loop();
  }

  stop() {
    this.running = false;
    this.ctl.abort();
    this.stream.getTracks().forEach((t) => t.stop());
    this.canvas.remove();
  }

  private async paint(bytes: Uint8Array) {
    const blob = new Blob([bytes as BlobPart], { type: "image/jpeg" });
    let w = 0;
    let h = 0;
    let src: CanvasImageSource;
    let close: (() => void) | undefined;
    if (typeof createImageBitmap === "function") {
      const bmp = await createImageBitmap(blob);
      src = bmp;
      w = bmp.width;
      h = bmp.height;
      close = () => bmp.close();
    } else {
      const url = URL.createObjectURL(blob);
      const img = new Image();
      await new Promise<void>((res, rej) => {
        img.onload = () => res();
        img.onerror = () => rej(new Error("decode"));
        img.src = url;
      });
      URL.revokeObjectURL(url);
      src = img;
      w = img.naturalWidth;
      h = img.naturalHeight;
    }
    if (this.canvas.width !== w || this.canvas.height !== h) {
      this.canvas.width = w;
      this.canvas.height = h;
    }
    this.ctx.drawImage(src, 0, 0);
    close?.();
  }

  private async loop() {
    let bad = 0;
    while (this.running) {
      const t0 = Date.now();
      try {
        const r = await fetch(`/api/sig/video?k=${encodeURIComponent(this.key)}&after=${this.seq}&n=${Math.random().toString(36).slice(2, 8)}`, {
          cache: "no-store",
          signal: this.ctl.signal,
        });
        if (r.status === 204) {
          if (Date.now() - t0 < 300) await sleep(300);
          continue;
        }
        if (!r.ok) throw new Error(String(r.status));
        this.seq = Number(r.headers.get("x-seq")) || this.seq + 1;
        const plain = await (await laneCrypto(this.room)).decBytes(new Uint8Array(await r.arrayBuffer()));
        if (!plain) continue;
        await this.paint(plain);
        bad = 0;
        this.frames++;
        this.onFrame(this.frames === 1);
      } catch {
        if (!this.running) return;
        bad++;
        await sleep(Math.min(3000, 400 * bad));
      }
    }
  }
}
