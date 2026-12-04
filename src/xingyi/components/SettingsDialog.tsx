import { Loader2, Plus, Settings as SettingsIcon, Stethoscope, Trash2 } from "lucide-react";
import { useMemo, useState } from "react";
import { DEFAULT_STUN, probeNetwork, type NetReport } from "../lib/ice";
import { defaults, useSettings, type DisplayMode } from "../lib/settings";
import { Button, Field, inputCls, Modal, Toggle } from "./ui";
import { PublicUrlField } from "./Reach";

function codecOptions(): { value: string; label: string }[] {
  const out = [
    { value: "DEFAULT", label: "Preset: browser default" },
    { value: "BEST_QUALITY", label: "Preset: best quality (VP9 profile 2)" },
  ];
  try {
    const caps = RTCRtpReceiver.getCapabilities("video")?.codecs ?? [];
    const seen = new Set<string>();
    for (const c of caps) {
      if (/rtx|red|ulpfec|flexfec/i.test(c.mimeType)) continue;
      const v = c.sdpFmtpLine ? `${c.mimeType};${c.sdpFmtpLine}` : c.mimeType;
      if (seen.has(v)) continue;
      seen.add(v);
      out.push({ value: v, label: v.replace("video/", "").replace(";", "  ·  ") });
    }
  } catch {
    /* unsupported */
  }
  return out;
}

const sel = inputCls + " pr-8";

function NetworkTest() {
  const [rep, setRep] = useState<NetReport | null>(null);
  const [busy, setBusy] = useState(false);
  const run = async () => {
    setBusy(true);
    setRep(null);
    try {
      await probeNetwork(setRep);
    } catch {
      /* WebRTC unavailable */
    }
    setBusy(false);
  };
  const tone = rep?.nat === "symmetric" || rep?.nat === "blocked" ? "border-amber-500/40 bg-amber-500/10 text-amber-100" : "border-emerald-500/30 bg-emerald-500/10 text-emerald-100";
  return (
    <div className="rounded-xl border border-slate-800 bg-slate-950/50 p-3 space-y-2">
      <div className="flex items-center gap-2">
        <Button size="sm" onClick={run} disabled={busy}>
          {busy ? <Loader2 size={13} className="animate-spin" /> : <Stethoscope size={13} />} Test my network
        </Button>
        <span className="text-xs text-slate-500">Probes every STUN server, detects NAT type, UDP blocking and IPv6.</span>
      </div>
      {rep && (
        <>
          {rep.done && <div className={"rounded-lg border p-2 text-xs leading-relaxed " + tone}>{rep.summary}</div>}
          <div className="grid gap-x-4 gap-y-0.5 sm:grid-cols-2 text-[11px] font-mono">
            {[...rep.stun].sort((a, b) => a.url.localeCompare(b.url)).map((r) => (
              <div key={r.url} className={r.ok ? "text-emerald-300" : "text-slate-500"}>
                {r.ok ? "✓" : "✗"} {r.url.replace("stun:", "")} {r.ok ? `→ ${r.addr}` : ""}
              </div>
            ))}
          </div>
        </>
      )}
    </div>
  );
}

export function SettingsDialog({ onClose }: { onClose: () => void }) {
  const [s, set] = useSettings();
  const codecs = useMemo(codecOptions, []);
  const updTurn = (i: number, p: Partial<(typeof s.turn)[number]>) => set({ turn: s.turn.map((t, j) => (j === i ? { ...t, ...p } : t)) });
  return (
    <Modal
      onClose={onClose}
      wide
      title={
        <>
          <SettingsIcon size={16} className="text-violet-400" /> Settings
        </>
      }
    >
      <div className="grid gap-5 sm:grid-cols-2">
        <Field label="Display name">
          <input className={inputCls} value={s.name} maxLength={32} onChange={(e) => set({ name: e.target.value })} />
        </Field>
        <Field label="Editor font size">
          <input className={inputCls} type="number" min={10} max={24} value={s.fontSize} onChange={(e) => set({ fontSize: Math.min(24, Math.max(10, +e.target.value || 14)) })} />
        </Field>
      </div>

      <h3 className="text-sm font-semibold text-slate-200 mt-6 mb-3">Screen sharing (applies to your next share)</h3>
      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Frame rate">
          <select className={sel} value={s.framerate} onChange={(e) => set({ framerate: +e.target.value })}>
            {[5, 10, 15, 24, 30, 45, 60].map((f) => (
              <option key={f} value={f}>
                {f} fps
              </option>
            ))}
          </select>
        </Field>
        <Field label="Max resolution">
          <select
            className={sel}
            value={`${s.width}x${s.height}`}
            onChange={(e) => {
              const [w, h] = e.target.value.split("x").map(Number);
              set({ width: w, height: h });
            }}
          >
            <option value="0x0">Native (no limit)</option>
            <option value="1280x720">1280 × 720</option>
            <option value="1920x1080">1920 × 1080</option>
            <option value="2560x1440">2560 × 1440</option>
            <option value="3840x2160">3840 × 2160</option>
          </select>
        </Field>
        <Field label="Max video bitrate" hint="Caps the encoder per viewer. Auto lets WebRTC congestion control decide.">
          <select className={sel} value={s.bitrate} onChange={(e) => set({ bitrate: +e.target.value })}>
            <option value={0}>Auto</option>
            {[1000, 2500, 5000, 8000, 15000, 25000].map((b) => (
              <option key={b} value={b}>
                {b / 1000} Mbit/s
              </option>
            ))}
          </select>
        </Field>
        <Field label="Preferred codec">
          <select className={sel} value={s.preferCodec} onChange={(e) => set({ preferCodec: e.target.value })}>
            {codecs.map((c) => (
              <option key={c.value} value={c.value}>
                {c.label}
              </option>
            ))}
          </select>
        </Field>
        <Field label="Display mode (viewer)">
          <select className={sel} value={s.displayMode} onChange={(e) => set({ displayMode: e.target.value as DisplayMode })}>
            <option value="FitToWindow">Fit to window</option>
            <option value="FitWidth">Fit width</option>
            <option value="FitHeight">Fit height</option>
            <option value="OriginalSize">Original size</option>
          </select>
        </Field>
        <div className="space-y-3 pt-5">
          <Toggle checked={s.shareAudio} onChange={(v) => set({ shareAudio: v })} label="Share system / tab audio" />
          <Toggle checked={s.showCursor} onChange={(v) => set({ showCursor: v })} label="Show mouse cursor" />
        </div>
      </div>

      <h3 className="text-sm font-semibold text-slate-200 mt-6 mb-1">Network (ICE)</h3>
      <p className="text-xs text-slate-500 mb-3">
        Rooms in <b>STUN</b> mode use direct P2P. A built-in list of {DEFAULT_STUN.length} STUN servers (global + mainland-China friendly) is always used; anything you add below is merged in. Connections retry automatically and fall back to your TURN servers if direct P2P fails.
      </p>
      <div className="space-y-4">
        <Field label="Public site address 公开网址 (guests open this — leave empty if the address in your browser bar is already public)">
          <PublicUrlField />
        </Field>
        <NetworkTest />
        <Field label="Extra STUN servers (one per line, optional)">
          <textarea
            rows={2}
            placeholder="stun:stun.example.com:3478"
            className="w-full rounded-lg bg-slate-950 border border-slate-700 p-2 text-xs font-mono outline-none focus:border-violet-500"
            value={s.stun.join("\n")}
            onChange={(e) => set({ stun: e.target.value.split("\n").map((x) => x.trim()) })}
            onBlur={() => set({ stun: s.stun.filter(Boolean) })}
          />
        </Field>
        <div className="space-y-2">
          <div className="text-xs font-medium text-slate-400">TURN servers (optional — last-resort relay for symmetric NATs / strict firewalls)</div>
          {s.turn.map((t, i) => (
            <div key={i} className="grid gap-2 sm:grid-cols-[1.4fr_1fr_1fr_auto]">
              <input className={inputCls} placeholder="turn:host:3478?transport=udp" value={t.urls} onChange={(e) => updTurn(i, { urls: e.target.value })} />
              <input className={inputCls} placeholder="username" value={t.username} onChange={(e) => updTurn(i, { username: e.target.value })} />
              <input className={inputCls} placeholder="credential" type="password" value={t.credential} onChange={(e) => updTurn(i, { credential: e.target.value })} />
              <Button variant="ghost" size="icon" onClick={() => set({ turn: s.turn.filter((_, j) => j !== i) })}>
                <Trash2 size={14} className="text-rose-400" />
              </Button>
            </div>
          ))}
          <Button size="sm" onClick={() => set({ turn: [...s.turn, { urls: "", username: "", credential: "" }] })}>
            <Plus size={13} /> Add TURN server
          </Button>
        </div>
        <Toggle
          checked={s.relayFallback}
          onChange={(v) => set({ relayFallback: v })}
          label={<span>Fallback picture when WebRTC video cannot connect <span className="text-slate-500 text-xs">(保底画面:低帧率,经加密通道,保证对方一定能看到)</span></span>}
        />
        <Toggle checked={s.forceRelay} onChange={(v) => set({ forceRelay: v })} label="Force relay only (iceTransportPolicy = relay) — for testing TURN" />
      </div>

      <div className="mt-6 flex justify-between">
        <Button variant="ghost" onClick={() => set({ ...defaults, name: s.name, publicUrl: s.publicUrl })}>
          Reset to defaults
        </Button>
        <Button variant="primary" onClick={onClose}>
          Done
        </Button>
      </div>
    </Modal>
  );
}
