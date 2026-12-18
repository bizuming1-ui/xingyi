/**
 * Space-bar voice commands for the agent chat.
 *   "cu"      record 16 kHz mono WAV in the browser and let the CU on this PC transcribe it with its own
 *             engines (local Whisper / cloud / Windows speech + the CU lexicon). Works where Google speech
 *             is unreachable.  Needs the local bridge.
 *   "browser" the browser's built-in SpeechRecognition (Chrome / Edge). Works for guests, needs no bridge.
 *   "auto"    "cu" when this page is linked to a bridge, otherwise "browser".
 */
import type { BridgeInfo } from "./deck";

export type VoiceEngine = "auto" | "browser" | "cu";

export interface VoiceRun {
  stop(): Promise<string>;
  cancel(): void;
}

export interface VoiceOpts {
  engine: VoiceEngine;
  lang: string;
  bridge: BridgeInfo | null;
  onInterim?: (text: string) => void;
  onLevel?: (v: number) => void;
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type AnyRec = any;

const speechCtor = (): AnyRec => {
  const w = window as AnyRec;
  return w.SpeechRecognition || w.webkitSpeechRecognition;
};

export const browserVoiceOk = () => !!speechCtor();
export const micOk = () => !!navigator.mediaDevices?.getUserMedia;

export function defaultLang() {
  const l = navigator.language || "en-US";
  return /^zh/i.test(l) ? "zh-CN" : l;
}

export function resolveEngine(engine: VoiceEngine, bridge: BridgeInfo | null): "browser" | "cu" {
  if (engine === "cu") return "cu";
  if (engine === "browser") return "browser";
  return bridge && micOk() ? "cu" : "browser";
}

export async function startVoice(o: VoiceOpts): Promise<VoiceRun> {
  const which = resolveEngine(o.engine, o.bridge);
  if (which === "cu") {
    if (!o.bridge) throw new Error("The CU engine needs the local agent (not linked on this page).");
    return startRecorded(o, o.bridge);
  }
  return startBrowser(o);
}

/* ---------------- browser SpeechRecognition ---------------- */
function startBrowser(o: VoiceOpts): VoiceRun {
  const SR = speechCtor();
  if (!SR) throw new Error("This browser has no speech recognition (use Chrome / Edge, or type the command).");
  const rec = new SR();
  rec.lang = o.lang;
  rec.continuous = true;
  rec.interimResults = true;
  let text = "";
  let err = "";
  rec.onresult = (e: AnyRec) => {
    let s = "";
    for (let i = 0; i < e.results.length; i++) s += e.results[i][0].transcript;
    text = s;
    o.onInterim?.(s);
  };
  rec.onerror = (e: AnyRec) => {
    err = String(e.error || "");
  };
  rec.start();
  const finish = () => {
    const t = text.trim();
    if (!t && err && err !== "no-speech" && err !== "aborted") {
      throw new Error(err === "network" ? "Speech service unreachable from this browser (network). Link the local agent to use its own engine." : "Speech recognition: " + err);
    }
    return t;
  };
  return {
    stop: () =>
      new Promise<string>((resolve, reject) => {
        const done = () => {
          try {
            resolve(finish());
          } catch (e) {
            reject(e);
          }
        };
        const t = setTimeout(done, 3500);
        rec.onend = () => {
          clearTimeout(t);
          done();
        };
        try {
          rec.stop();
        } catch {
          clearTimeout(t);
          done();
        }
      }),
    cancel: () => {
      rec.onend = null;
      try {
        rec.abort();
      } catch {
        /* already stopped */
      }
    },
  };
}

/* ---------------- recorded WAV -> bridge STT ---------------- */
async function startRecorded(o: VoiceOpts, b: BridgeInfo): Promise<VoiceRun> {
  if (!micOk()) throw new Error("No microphone access in this browser (needs https or 127.0.0.1).");
  const stream = await navigator.mediaDevices.getUserMedia({ audio: { channelCount: 1, echoCancellation: true, noiseSuppression: true } });
  const AC = (window.AudioContext || (window as AnyRec).webkitAudioContext) as typeof AudioContext;
  const ctx = new AC();
  const src = ctx.createMediaStreamSource(stream);
  const proc = ctx.createScriptProcessor(4096, 1, 1);
  const chunks: Float32Array[] = [];
  proc.onaudioprocess = (e) => {
    const d = e.inputBuffer.getChannelData(0);
    chunks.push(new Float32Array(d));
    let s = 0;
    for (let i = 0; i < d.length; i += 8) s += d[i] * d[i];
    o.onLevel?.(Math.min(1, Math.sqrt(s / (d.length / 8)) * 6));
  };
  src.connect(proc);
  proc.connect(ctx.destination);
  const close = () => {
    try {
      proc.disconnect();
      src.disconnect();
    } catch {
      /* already disconnected */
    }
    stream.getTracks().forEach((t) => t.stop());
    void ctx.close().catch(() => undefined);
  };
  return {
    cancel: close,
    stop: async () => {
      const rate = ctx.sampleRate;
      close();
      let n = 0;
      for (const c of chunks) n += c.length;
      if (n < rate * 0.35) return "";
      const all = new Float32Array(n);
      let k = 0;
      for (const c of chunks) {
        all.set(c, k);
        k += c.length;
      }
      const wav = toWav16k(all, rate);
      const r = await fetch(`${b.base}/cu/stt?t=${encodeURIComponent(b.token)}`, { method: "POST", headers: { "Content-Type": "application/octet-stream" }, body: wav });
      const j = (await r.json().catch(() => ({}))) as { ok?: boolean; text?: string; error?: string };
      if (!r.ok || !j.ok) throw new Error(j.error || `The agent could not transcribe the audio (HTTP ${r.status}).`);
      return (j.text ?? "").trim();
    },
  };
}

/** Float32 mono at any rate -> 16 kHz 16-bit PCM WAV (box-filter downsample) */
export function toWav16k(pcm: Float32Array, rate: number): Blob {
  const out = 16000;
  const ratio = rate / out;
  const len = Math.max(1, Math.floor(pcm.length / ratio));
  const buf = new ArrayBuffer(44 + len * 2);
  const v = new DataView(buf);
  const str = (off: number, s: string) => {
    for (let i = 0; i < s.length; i++) v.setUint8(off + i, s.charCodeAt(i));
  };
  str(0, "RIFF");
  v.setUint32(4, 36 + len * 2, true);
  str(8, "WAVE");
  str(12, "fmt ");
  v.setUint32(16, 16, true);
  v.setUint16(20, 1, true);
  v.setUint16(22, 1, true);
  v.setUint32(24, out, true);
  v.setUint32(28, out * 2, true);
  v.setUint16(32, 2, true);
  v.setUint16(34, 16, true);
  str(36, "data");
  v.setUint32(40, len * 2, true);
  for (let i = 0; i < len; i++) {
    const a = Math.floor(i * ratio);
    const z = Math.min(pcm.length, Math.max(a + 1, Math.floor((i + 1) * ratio)));
    let s = 0;
    for (let j = a; j < z; j++) s += pcm[j];
    const x = Math.max(-1, Math.min(1, s / (z - a)));
    v.setInt16(44 + i * 2, x < 0 ? x * 0x8000 : x * 0x7fff, true);
  }
  return new Blob([buf], { type: "audio/wav" });
}
