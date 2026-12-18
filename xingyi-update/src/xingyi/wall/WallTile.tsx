import { Camera, Expand, ImageIcon, Loader2, Maximize, MonitorUp, RefreshCw, Shrink, Volume2, VolumeX, X } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { Badge, Button } from "../components/ui";
import { useStore } from "../lib/store";
import { connectionPath } from "../lib/stats";
import { cn } from "../utils/cn";
import type { WallSlaveEntry } from "./wall";

interface Props {
  entry: WallSlaveEntry;
  index: number;
  focused: boolean;
  onFocus: () => void;
  onRemove: () => void;
}

const dot: Record<string, string> = { online: "bg-emerald-400", waiting: "bg-amber-400", connecting: "bg-sky-400" };

/** One slave on the master's wall. Shows the live video, or the fallback picture, or exactly what is going on. */
export function WallTile({ entry, index, focused, onFocus, onRemove }: Props) {
  const box = useRef<HTMLDivElement>(null);
  const [muted, setMuted] = useState(true);
  const [res, setRes] = useState("");
  const [snapErr, setSnapErr] = useState(false);
  const live = entry.session ? <Live key={entry.since} entry={entry} muted={muted} setRes={setRes} /> : null;

  const snapshot = () => {
    const v = box.current?.querySelector("video");
    const img = box.current?.querySelector("img");
    const src = v && v.videoWidth ? v : img && img.naturalWidth ? img : null;
    if (!src) return setSnapErr(true);
    const c = document.createElement("canvas");
    c.width = src instanceof HTMLVideoElement ? src.videoWidth : (src as HTMLImageElement).naturalWidth;
    c.height = src instanceof HTMLVideoElement ? src.videoHeight : (src as HTMLImageElement).naturalHeight;
    c.getContext("2d")!.drawImage(src, 0, 0);
    const a = document.createElement("a");
    a.href = c.toDataURL("image/png");
    a.download = `slave-${index + 1}-${Date.now()}.png`;
    a.click();
  };

  return (
    <div ref={box} className={cn("group relative rounded-xl overflow-hidden bg-black border border-slate-800 flex min-h-[140px]", focused ? "h-full" : "aspect-video")}>
      {live}
      {!entry.session && (
        <div className="m-auto text-center px-4">
          <Loader2 className="mx-auto mb-2 animate-spin text-slate-500" size={22} />
          <p className="text-sm text-slate-300">{entry.note || "正在连接…"}</p>
          <p className="mt-1 text-[11px] font-mono text-slate-600">{entry.code}</p>
        </div>
      )}

      <div className="absolute top-2 left-2 right-2 flex items-center gap-1.5 pointer-events-none">
        <span className="flex items-center gap-1.5 rounded-md bg-black/65 backdrop-blur px-2 py-1 text-xs text-white">
          <span className={cn("h-2 w-2 rounded-full", dot[entry.phase] ?? "bg-slate-500", entry.phase === "online" && "animate-pulse")} />#{index + 1}
        </span>
        {res && <Badge className="bg-black/65 backdrop-blur border-transparent">{res}</Badge>}
        {snapErr && <Badge className="bg-rose-500/30 border-transparent">还没有画面可截图</Badge>}
      </div>

      <div className="absolute bottom-2 left-1/2 -translate-x-1/2 flex items-center gap-0.5 rounded-lg bg-black/75 backdrop-blur px-1 py-0.5 opacity-0 group-hover:opacity-100 focus-within:opacity-100 transition-opacity">
        <Button variant="ghost" size="icon" title={muted ? "取消静音" : "静音"} onClick={() => setMuted((m) => !m)}>
          {muted ? <VolumeX size={15} /> : <Volume2 size={15} />}
        </Button>
        <Button variant="ghost" size="icon" title="截图" onClick={snapshot}>
          <Camera size={15} />
        </Button>
        <Button variant="ghost" size="icon" title={focused ? "恢复平铺" : "放大这一台"} onClick={onFocus}>
          {focused ? <Shrink size={15} /> : <Expand size={15} />}
        </Button>
        <Button variant="ghost" size="icon" title="全屏" onClick={() => (document.fullscreenElement ? document.exitFullscreen() : box.current?.requestFullscreen())}>
          <Maximize size={15} />
        </Button>
        <Button variant="ghost" size="icon" title="从墙上移除" onClick={onRemove}>
          <X size={15} />
        </Button>
      </div>
    </div>
  );
}

function Live({ entry, muted, setRes }: { entry: WallSlaveEntry; muted: boolean; setRes: (s: string) => void }) {
  const client = entry.session!.client;
  const st = useStore(client.store);
  const frames = useStore(client.frames);
  const vref = useRef<HTMLVideoElement>(null);
  const [t0] = useState(Date.now());
  const [now, setNow] = useState(Date.now());
  useEffect(() => {
    const t = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(t);
  }, []);

  const users = st.room?.users ?? [];
  const sharer = users.find((u) => u.streaming && !u.you);
  const fr = sharer ? frames[sharer.id] : undefined;
  const useFb = !!(sharer && fr && now - fr.ts < 20000 && !client.isHealthy(sharer.id));
  const remote = sharer ? st.remote.find((r) => r.peer === sharer.id) : st.remote[0];
  const stream = !useFb ? remote?.stream : undefined;
  const sess = st.sessions.find((s) => s.role === "client");
  const secs = Math.round((now - t0) / 1000);

  useEffect(() => {
    const v = vref.current;
    if (!v || !stream) return;
    v.srcObject = stream;
    v.play().catch(() => {
      v.muted = true;
      v.play().catch(() => undefined);
    });
  }, [stream]);

  useEffect(() => {
    if (vref.current) vref.current.muted = muted;
  }, [muted]);

  useEffect(() => {
    if (useFb && fr) setRes(`${fr.w}×${fr.h} · 保底画面`);
  }, [useFb, fr, setRes]);

  return (
    <>
      {stream && (
        <video
          ref={vref}
          autoPlay
          playsInline
          muted
          onLoadedMetadata={(e) => setRes(`${e.currentTarget.videoWidth}×${e.currentTarget.videoHeight}`)}
          onResize={(e) => setRes(`${e.currentTarget.videoWidth}×${e.currentTarget.videoHeight}`)}
          className="w-full h-full object-contain bg-black"
        />
      )}
      {useFb && fr && <img src={fr.src} alt="" className="w-full h-full object-contain bg-black" />}

      {!stream && !useFb && (
        <div className="m-auto text-center px-4">
          {sharer ? (
            <>
              <Loader2 className="mx-auto mb-2 animate-spin text-violet-300" size={22} />
              <p className="text-sm text-slate-200">{sharer.name} 的画面连接中… {secs}s</p>
              <p className="mt-1 text-[11px] text-slate-500">{sess ? `${sess.conn} · ice ${sess.ice}` : "等待从机发起画面连接"}</p>
              <div className="mt-2 flex justify-center gap-1.5">
                <Button size="sm" onClick={() => client.retryNow()}>
                  <RefreshCw size={12} /> 重试
                </Button>
                {!st.fbWant && (
                  <Button size="sm" variant="primary" onClick={() => client.useFallbackNow()} title="直连慢时,立即改用低帧率但一定能看到的保底画面">
                    <ImageIcon size={12} /> 保底画面
                  </Button>
                )}
              </div>
              {secs >= 9 && !st.fbWant && <p className="mt-1.5 text-[11px] text-amber-200/90">直连较慢,即将自动切换为保底画面…</p>}
            </>
          ) : (
            <>
              <MonitorUp className="mx-auto mb-2 text-slate-500" size={24} />
              <p className="text-sm text-slate-200">已连上从机{users.find((u) => !u.you) ? `「${users.find((u) => !u.you)!.name}」` : ""}</p>
              <p className="mt-1 text-[11px] text-slate-500">等待从机选择要共享的屏幕…</p>
            </>
          )}
        </div>
      )}

      <div className="absolute top-2 right-2 flex items-center gap-1.5 pointer-events-none">
        {sharer && (
          <span className="rounded-md bg-black/65 backdrop-blur px-2 py-1 text-xs text-white">{sharer.name}</span>
        )}
        {sess && stream && <Badge className="bg-black/65 backdrop-blur border-transparent">{connectionPath(sess.stats) || sess.conn}</Badge>}
        {useFb && <Badge className="bg-amber-500/25 text-amber-200 border-transparent backdrop-blur">保底</Badge>}
      </div>
    </>
  );
}
