import { Activity, Camera, Expand, ImageIcon, Maximize, MonitorUp, PictureInPicture2, RefreshCw, ScanLine, Volume2, VolumeX, Wand2 } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import type { FrameInfo, RoomClient } from "../lib/client";
import { useStore } from "../lib/store";
import { useSettings, type DisplayMode } from "../lib/settings";
import { connectionPath } from "../lib/stats";
import { cn } from "../utils/cn";
import { Badge, Button } from "./ui";

const MODES: { id: DisplayMode; label: string }[] = [
  { id: "FitToWindow", label: "Fit to window" },
  { id: "FitWidth", label: "Fit width" },
  { id: "FitHeight", label: "Fit height" },
  { id: "OriginalSize", label: "Original size" },
];

function Tile({
  sid,
  stream,
  name,
  local,
  client,
  color,
}: {
  sid?: string;
  stream: MediaStream;
  name: string;
  local: boolean;
  client: RoomClient;
  color: string;
}) {
  const st = useStore(client.store);
  const [settings] = useSettings();
  const vref = useRef<HTMLVideoElement>(null);
  const box = useRef<HTMLDivElement>(null);
  const [mode, setMode] = useState<DisplayMode>(settings.displayMode);
  const [muted, setMuted] = useState(local);
  const [showStats, setShowStats] = useState(false);
  const [res, setRes] = useState("");

  useEffect(() => {
    const v = vref.current;
    if (!v) return;
    v.srcObject = stream;
    v.muted = muted;
    v.play().catch(() => {
      // autoplay with sound is blocked until a user gesture: fall back to muted playback
      v.muted = true;
      setMuted(true);
      v.play().catch(() => undefined);
    });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [stream]);

  useEffect(() => {
    if (vref.current && !local) vref.current.muted = muted;
  }, [muted, local]);

  const sessions = local ? st.sessions.filter((s) => s.role === "host") : st.sessions.filter((s) => s.sid === sid);
  const connected = sessions.filter((s) => s.conn === "connected");
  const main = connected[0] ?? sessions[0];
  const stats = main?.stats;
  const hasAudio = stream.getAudioTracks().length > 0;

  const snapshot = () => {
    const v = vref.current;
    if (!v || !v.videoWidth) return;
    const c = document.createElement("canvas");
    c.width = v.videoWidth;
    c.height = v.videoHeight;
    c.getContext("2d")!.drawImage(v, 0, 0);
    const a = document.createElement("a");
    a.href = c.toDataURL("image/png");
    a.download = `screen-${name}-${Date.now()}.png`;
    a.click();
  };

  const videoCls = {
    FitToWindow: "w-full h-full object-contain",
    FitWidth: "w-full h-auto",
    FitHeight: "h-full w-auto",
    OriginalSize: "w-auto h-auto max-w-none max-h-none",
  }[mode];

  return (
    <div ref={box} className="group relative rounded-xl overflow-hidden bg-black border border-slate-800 min-h-[160px] flex flex-col">
      <div className={cn("flex-1 min-h-0 overflow-auto flex", mode === "FitToWindow" || mode === "FitHeight" ? "items-center justify-center" : "items-start")}>
        <video
          ref={vref}
          autoPlay
          playsInline
          muted={muted}
          onLoadedMetadata={(e) => setRes(`${e.currentTarget.videoWidth}×${e.currentTarget.videoHeight}`)}
          onResize={(e) => setRes(`${e.currentTarget.videoWidth}×${e.currentTarget.videoHeight}`)}
          className={cn("bg-black", videoCls)}
        />
      </div>

      <div className="absolute top-2 left-2 flex flex-wrap items-center gap-1.5 pointer-events-none">
        <span className="flex items-center gap-1.5 rounded-md bg-black/60 backdrop-blur px-2 py-1 text-xs text-white">
          <span className="h-2 w-2 rounded-full animate-pulse" style={{ background: color }} />
          {local ? "You are sharing" : name}
        </span>
        {main && <Badge className="bg-black/60 backdrop-blur border-transparent">{connectionPath(stats) || main.conn}</Badge>}
        {local && <Badge className="bg-black/60 backdrop-blur border-transparent">{connected.length} viewer(s)</Badge>}
        {local && st.fbViewers > 0 && (
          <Badge className="bg-amber-500/20 text-amber-200 border-transparent backdrop-blur" title="These viewers cannot get a direct video route and receive a low-frame-rate picture through the encrypted lane">
            +{st.fbViewers} via fallback picture
          </Badge>
        )}
        {res && <Badge className="bg-black/60 backdrop-blur border-transparent">{res}</Badge>}
      </div>

      {showStats && (
        <div className="absolute top-10 left-2 rounded-lg bg-black/75 backdrop-blur p-2.5 text-[11px] font-mono text-slate-200 space-y-0.5 pointer-events-none">
          <div>
            state: {main?.conn ?? "—"} / ice {main?.ice ?? "—"}
          </div>
          <div>
            path: {stats?.localType || "?"} ↔ {stats?.remoteType || "?"} ({stats?.protocol || "?"})
          </div>
          <div>
            video: {stats?.width ? `${stats.width}×${stats.height}` : "—"} @ {stats?.fps ?? 0} fps · {stats?.codec || "—"}
          </div>
          <div>bitrate: {stats?.bitrateKbps ?? 0} kbit/s</div>
          <div>
            rtt: {stats?.rttMs ?? 0} ms · jitter {stats?.jitterMs ?? 0} ms · loss {stats?.lossPct ?? 0}%
          </div>
          {stats?.limit && <div className="text-amber-300">limited by: {stats.limit}</div>}
        </div>
      )}

      <div className="absolute bottom-2 left-1/2 -translate-x-1/2 flex items-center gap-0.5 rounded-lg bg-black/70 backdrop-blur px-1 py-0.5 opacity-0 group-hover:opacity-100 focus-within:opacity-100 transition-opacity">
        {!local && (
          <Button variant="ghost" size="icon" title={muted ? "Unmute" : "Mute"} onClick={() => setMuted((m) => !m)}>
            {muted ? <VolumeX size={15} /> : <Volume2 size={15} />}
          </Button>
        )}
        {!local && !hasAudio && <span className="text-[10px] text-slate-500 px-1">no audio</span>}
        <Button
          variant="ghost"
          size="icon"
          title={"Display: " + MODES.find((m) => m.id === mode)!.label}
          onClick={() => setMode(MODES[(MODES.findIndex((m) => m.id === mode) + 1) % MODES.length].id)}
        >
          <ScanLine size={15} />
        </Button>
        <Button variant="ghost" size="icon" title="Stats" onClick={() => setShowStats((s) => !s)} className={showStats ? "text-violet-300" : ""}>
          <Activity size={15} />
        </Button>
        <Button variant="ghost" size="icon" title="Save screenshot" onClick={snapshot}>
          <Camera size={15} />
        </Button>
        {"requestPictureInPicture" in HTMLVideoElement.prototype && (
          <Button variant="ghost" size="icon" title="Picture in picture" onClick={() => vref.current?.requestPictureInPicture().catch(() => undefined)}>
            <PictureInPicture2 size={15} />
          </Button>
        )}
        <Button variant="ghost" size="icon" title="Fullscreen" onClick={() => (document.fullscreenElement ? document.exitFullscreen() : box.current?.requestFullscreen())}>
          <Maximize size={15} />
        </Button>
      </div>
    </div>
  );
}

/** Low-frame-rate picture that reached us through the encrypted lane because WebRTC video cannot connect. */
function FrameTile({ frame, name, client, color }: { frame: FrameInfo; name: string; client: RoomClient; color: string }) {
  const box = useRef<HTMLDivElement>(null);
  const save = () => {
    const a = document.createElement("a");
    a.href = frame.src;
    a.download = `screen-${name}-${Date.now()}.jpg`;
    a.click();
  };
  return (
    <div ref={box} className="group relative rounded-xl overflow-hidden bg-black border border-amber-500/30 min-h-[160px] flex flex-col">
      <div className="flex-1 min-h-0 flex items-center justify-center">
        <img src={frame.src} alt={`${name}'s screen`} className="w-full h-full object-contain bg-black" draggable={false} />
      </div>
      <div className="absolute top-2 left-2 flex flex-wrap items-center gap-1.5 pointer-events-none">
        <span className="flex items-center gap-1.5 rounded-md bg-black/60 backdrop-blur px-2 py-1 text-xs text-white">
          <span className="h-2 w-2 rounded-full animate-pulse" style={{ background: color }} />
          {name}
        </span>
        <Badge className="bg-amber-500/20 text-amber-200 border-transparent backdrop-blur" title="WebRTC video could not connect; this picture travels through the encrypted room lane">
          保底画面 · 低帧率 fallback
        </Badge>
        <Badge className="bg-black/60 backdrop-blur border-transparent">
          {frame.w}×{frame.h} · {frame.fps > 0 ? frame.fps.toFixed(1) : "…"} fps · {frame.kb} KB
        </Badge>
      </div>
      <div className="absolute bottom-2 left-1/2 -translate-x-1/2 flex items-center gap-0.5 rounded-lg bg-black/70 backdrop-blur px-1 py-0.5 opacity-0 group-hover:opacity-100 focus-within:opacity-100 transition-opacity">
        <Button variant="ghost" size="sm" title="Try the live HD video again" onClick={() => client.retryNow()}>
          <RefreshCw size={13} /> 重试高清
        </Button>
        <Button variant="ghost" size="icon" title="Save picture" onClick={save}>
          <Camera size={15} />
        </Button>
        <Button variant="ghost" size="icon" title="Fullscreen" onClick={() => (document.fullscreenElement ? document.exitFullscreen() : box.current?.requestFullscreen())}>
          <Maximize size={15} />
        </Button>
      </div>
    </div>
  );
}

/** Live explanation of what the media connection is doing, with recovery state and a manual retry. */
function ConnectingInfo({ client }: { client: RoomClient }) {
  const st = useStore(client.store);
  const [now, setNow] = useState(Date.now());
  const [t0] = useState(Date.now());
  useEffect(() => {
    const t = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(t);
  }, []);
  const s = st.sessions.find((x) => x.role === "client");
  const secs = Math.round((now - t0) / 1000);
  const rec = st.recovery;
  return (
    <div className="mt-1.5 space-y-2">
      <p className="text-sm text-slate-400">
        Negotiating a direct WebRTC route (offer → answer → ICE over STUN, TURN relay as backup). 正在建立点对点画面连接,通常几秒内完成。
      </p>
      <div className="mx-auto inline-flex flex-col items-start gap-0.5 rounded-lg bg-slate-900/80 border border-slate-800 px-3 py-2 text-[11px] font-mono text-slate-300 text-left">
        <span>
          route: {s ? `${s.conn} · ice ${s.ice}` : rec ? "restarting session" : "waiting for the sharer's offer"} · {secs}s
        </span>
        <span>control lane: {st.lane === "rtc" ? "direct P2P" : st.lane === "broker" ? "encrypted broker fallback" : st.transport}</span>
        {rec && (
          <span className="text-amber-300">
            attempt {rec.attempt + 1}
            {rec.level >= 1 ? " · extended ICE (relay fallback if configured)" : ""} · last: {rec.why}
          </span>
        )}
      </div>
      {secs >= 9 && !st.fbWant && (
        <p className="text-xs text-amber-200/90">
          Direct video is taking long — switching to the fallback picture automatically. 直连较慢,即将自动切换到保底画面(低帧率,但一定能看到)。
        </p>
      )}
      {secs >= 20 && (
        <p className="text-xs text-amber-200/90">
          Want smooth HD? This network may block UDP / use a strict NAT: add a TURN server in Settings (⚙) on both sides, then press “Retry now”. 想要流畅高清,请在设置里添加 TURN 服务器后重试。
        </p>
      )}
      {st.fbWant && (
        <p className="text-xs text-emerald-200/90">已请求保底画面,等待第一帧(通常 1–3 秒)… Fallback picture requested, waiting for the first frame.</p>
      )}
      <div className="flex flex-wrap justify-center gap-2">
        <Button size="sm" onClick={() => client.retryNow()}>
          <RefreshCw size={13} /> Retry now
        </Button>
        {!st.fbWant && (
          <Button size="sm" variant="primary" onClick={() => client.useFallbackNow()} title="Show a low-frame-rate picture through the encrypted lane right now">
            <ImageIcon size={13} /> 立即显示保底画面
          </Button>
        )}
      </div>
    </div>
  );
}

export function Stage({ client, onShare }: { client: RoomClient; onShare: (src: "screen" | "sim") => void }) {
  const st = useStore(client.store);
  const users = st.room?.users ?? [];
  const nameOf = (id: string) => users.find((u) => u.id === id)?.name ?? "peer";
  const colorOf = (id: string) => users.find((u) => u.id === id)?.color ?? "#a78bfa";
  const frames = useStore(client.frames);
  // sharers whose real video does not flow but whose fallback picture does
  const now = Date.now();
  const fbSharers = users.filter((u) => u.streaming && !u.you && frames[u.id] && now - frames[u.id].ts < 20000 && !client.isHealthy(u.id));
  const remote = st.remote.filter((r) => !fbSharers.some((u) => u.id === r.peer));
  const tiles = (st.localStream ? 1 : 0) + remote.length + fbSharers.length;
  const someoneStreaming = users.some((u) => u.streaming);

  if (tiles === 0)
    return (
      <div className="h-full flex items-center justify-center p-6 bg-[radial-gradient(ellipse_at_top,rgba(124,58,237,0.12),transparent_60%)]">
        <div className="max-w-sm text-center">
          <div className="mx-auto mb-4 h-16 w-16 rounded-2xl bg-violet-600/15 border border-violet-500/30 grid place-items-center">
            {someoneStreaming ? <Expand className="text-violet-300 animate-pulse" /> : <MonitorUp className="text-violet-300" />}
          </div>
          <h3 className="text-lg font-semibold text-slate-100">{someoneStreaming ? "Connecting to the stream…" : "Nobody is sharing yet"}</h3>
          {someoneStreaming ? (
            <ConnectingInfo client={client} />
          ) : (
            <p className="text-sm text-slate-400 mt-1.5">Share your screen and everyone in the room sees it in real time, peer-to-peer.</p>
          )}
          {!someoneStreaming && (
            <div className="mt-5 flex flex-wrap justify-center gap-2">
              <Button variant="primary" onClick={() => onShare("screen")}>
                <MonitorUp size={15} /> Share my screen
              </Button>
              <Button onClick={() => onShare("sim")} title="Animated canvas stream — tests the pipeline without permissions">
                <Wand2 size={15} /> Simulated desktop
              </Button>
            </div>
          )}
        </div>
      </div>
    );

  return (
    <div className={cn("h-full p-2 grid gap-2 auto-rows-fr", tiles > 1 ? "grid-cols-1 xl:grid-cols-2" : "grid-cols-1")}>
      {st.localStream && (
        <Tile key="local" stream={st.localStream} name="You" local client={client} color={colorOf(st.me?.id ?? "")} />
      )}
      {fbSharers.map((u) => (
        <FrameTile key={"fb-" + u.id} frame={frames[u.id]} name={u.name} client={client} color={u.color} />
      ))}
      {remote.map((r) => (
        <Tile key={r.sid} sid={r.sid} stream={r.stream} name={nameOf(r.peer)} local={false} client={client} color={colorOf(r.peer)} />
      ))}
    </div>
  );
}
