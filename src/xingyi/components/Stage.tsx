import {
  Activity,
  Camera,
  Expand,
  ImageIcon,
  LayoutGrid,
  Loader2,
  LogOut,
  Maximize,
  MonitorUp,
  PictureInPicture2,
  Plus,
  RefreshCw,
  ScanLine,
  Volume2,
  VolumeX,
  Wand2,
  X,
} from "lucide-react";
import { useCallback, useEffect, useRef, useState, type ReactNode } from "react";
import type { FrameInfo, RoomClient } from "../lib/client";
import { createSlave, joinRoom, parsePairCodes, type Session } from "../lib/session";
import { useStore } from "../lib/store";
import { useSettings, type DisplayMode } from "../lib/settings";
import { connectionPath } from "../lib/stats";
import { cn } from "../utils/cn";
import { Badge, Button, inputCls } from "./ui";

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
  quiet,
}: {
  sid?: string;
  stream: MediaStream;
  name: string;
  local: boolean;
  client: RoomClient;
  color: string;
  /** start muted (a wall of several slaves must not play several sound tracks at once) */
  quiet?: boolean;
}) {
  const st = useStore(client.store);
  const [settings] = useSettings();
  const vref = useRef<HTMLVideoElement>(null);
  const box = useRef<HTMLDivElement>(null);
  const [mode, setMode] = useState<DisplayMode>(settings.displayMode);
  const [muted, setMuted] = useState(local || !!quiet);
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

export function Stage({
  client,
  onShare,
  viewOnly,
  quiet,
}: {
  client: RoomClient;
  onShare: (src: "screen" | "sim") => void;
  /** host wall: only show what the other side shares, never offer to share from here */
  viewOnly?: boolean;
  quiet?: boolean;
}) {
  const st = useStore(client.store);
  const users = st.room?.users ?? [];
  const nameOf = (id: string) => users.find((u) => u.id === id)?.name ?? "peer";
  const colorOf = (id: string) => users.find((u) => u.id === id)?.color ?? "#a78bfa";
  const frames = useStore(client.frames);
  // sharers whose real video does not flow but whose fallback picture does
  const now = Date.now();
  const fbSharers = users.filter((u) => u.streaming && !u.you && frames[u.id] && now - frames[u.id].ts < 20000 && !client.isHealthy(u.id));
  const remote = st.remote.filter((r) => !fbSharers.some((u) => u.id === r.peer));
  const showLocal = !viewOnly && !!st.localStream;
  const tiles = (showLocal ? 1 : 0) + remote.length + fbSharers.length;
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
          ) : viewOnly ? null : (
            <p className="text-sm text-slate-400 mt-1.5">Share your screen and everyone in the room sees it in real time, peer-to-peer.</p>
          )}
          {!someoneStreaming && viewOnly && <p className="text-sm text-slate-400 mt-1.5">已连接从机,等待它开始共享屏幕… Connected — waiting for the slave to start sharing.</p>}
          {!someoneStreaming && !viewOnly && (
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
      {showLocal && st.localStream && (
        <Tile key="local" stream={st.localStream} name="You" local client={client} color={colorOf(st.me?.id ?? "")} />
      )}
      {fbSharers.map((u) => (
        <FrameTile key={"fb-" + u.id} frame={frames[u.id]} name={u.name} client={client} color={u.color} />
      ))}
      {remote.map((r) => (
        <Tile key={r.sid} sid={r.sid} stream={r.stream} name={nameOf(r.peer)} local={false} client={client} color={colorOf(r.peer)} quiet={quiet} />
      ))}
    </div>
  );
}

/* ------------------------------------------------------------------------------------------------
 * Host wall (主机): paste any number of slave passwords, every slave's screen appears in a grid.
 * Each slave is an independent, ordinary room guest connection (see session.createSlave), so one
 * slow or lost slave never disturbs the others.
 * --------------------------------------------------------------------------------------------- */
interface Slave {
  code: string;
  transport: "relay" | "local";
  phase: "connecting" | "live" | "error";
  note: string;
  err?: string;
  session?: Session;
  /** a simulated slave that lives in this very page */
  sim?: boolean;
}

function CellShell({
  title,
  sub,
  dot,
  badge,
  focused,
  hidden,
  onFocus,
  onRemove,
  children,
}: {
  title: string;
  sub: string;
  dot: string;
  badge?: ReactNode;
  focused: boolean;
  hidden: boolean;
  onFocus: () => void;
  onRemove: () => void;
  children: ReactNode;
}) {
  return (
    <div className={cn("min-h-0 min-w-0 flex flex-col rounded-xl border border-slate-800 bg-slate-900/60 overflow-hidden", hidden && "hidden", focused && "col-span-full row-span-full")}>
      <div className="flex items-center gap-2 px-2.5 h-9 shrink-0 border-b border-slate-800 bg-slate-900/80">
        <span className="h-2 w-2 rounded-full shrink-0" style={{ background: dot }} />
        <span className="text-sm font-medium text-slate-100 truncate">{title}</span>
        <span className="hidden sm:inline text-[11px] font-mono text-slate-500 truncate">{sub}</span>
        <span className="flex-1" />
        {badge}
        <Button variant="ghost" size="icon" className="h-7 w-7" title={focused ? "返回全部 / Show all" : "放大 / Focus"} onClick={onFocus}>
          {focused ? <LayoutGrid size={14} /> : <Maximize size={14} />}
        </Button>
        <Button variant="ghost" size="icon" className="h-7 w-7" title="移除这台从机 / Remove" onClick={onRemove}>
          <X size={14} className="text-rose-400" />
        </Button>
      </div>
      <div className="flex-1 min-h-0">{children}</div>
    </div>
  );
}

function LiveCell({ slave, session, focused, hidden, onFocus, onRemove, onRetry }: { slave: Slave; session: Session; focused: boolean; hidden: boolean; onFocus: () => void; onRemove: () => void; onRetry: () => void }) {
  const st = useStore(session.client.store);
  const owner = st.room?.users.find((u) => u.owner);
  const closed = st.status === "closed";
  const dot = closed ? "#f43f5e" : st.status === "connecting" ? "#f59e0b" : owner?.streaming ? "#22c55e" : "#94a3b8";
  return (
    <CellShell
      title={owner?.name ?? "从机"}
      sub={slave.code}
      dot={dot}
      focused={focused}
      hidden={hidden}
      onFocus={onFocus}
      onRemove={onRemove}
      badge={
        <Badge className="hidden md:inline-flex">
          {closed ? "已断开" : st.status === "connecting" ? st.note ?? "重连中…" : owner?.streaming ? "共享中" : "未共享"}
          {!closed && st.transport === "relay" ? (st.lane === "rtc" ? " · P2P" : st.lane === "broker" ? " · 中继" : "") : ""}
        </Badge>
      }
    >
      {closed ? (
        <div className="h-full grid place-items-center p-4 text-center">
          <div className="space-y-3">
            <p className="text-sm text-slate-300">从机已断开:{st.reason ?? "连接丢失"}</p>
            <p className="text-xs text-slate-500">从机页面仍然打开时,点击重连即可恢复同一个密码。</p>
            <Button variant="primary" onClick={onRetry}>
              <RefreshCw size={14} /> 重连
            </Button>
          </div>
        </div>
      ) : (
        <Stage client={session.client} onShare={() => undefined} viewOnly quiet />
      )}
    </CellShell>
  );
}

export function SlaveWall({ initial, sim, onExit }: { initial: string[]; sim: boolean; onExit: () => void }) {
  const [slaves, setSlaves] = useState<Slave[]>([]);
  const [text, setText] = useState("");
  const [msg, setMsg] = useState("");
  const [focus, setFocus] = useState<string | null>(null);
  const res = useRef(new Map<string, { ctl: AbortController; session?: Session; simRoom?: Session }>());
  const simN = useRef(0);

  const patch = useCallback((code: string, p: Partial<Slave>) => setSlaves((l) => l.map((s) => (s.code === code ? { ...s, ...p } : s))), []);

  /** (re)connects one slave; the simulated room (if any) is kept by `res` across retries */
  const connect = useCallback(
    (code: string, transport: "relay" | "local", simRoom?: Session) => {
      const prev = res.current.get(code);
      prev?.ctl.abort();
      prev?.session?.stop();
      const ctl = new AbortController();
      const keepSim = simRoom ?? prev?.simRoom;
      res.current.set(code, { ctl, simRoom: keepSim });
      const fresh: Slave = { code, transport, phase: "connecting", note: "正在寻找从机… Looking for the slave…", sim: !!keepSim };
      setSlaves((l) => (l.some((s) => s.code === code) ? l.map((s) => (s.code === code ? fresh : s)) : [...l, fresh]));
      joinRoom(code, transport, undefined, (n) => patch(code, { note: n }), ctl.signal)
        .then((session) => {
          if (ctl.signal.aborted) return session.stop();
          const r = res.current.get(code);
          if (r) r.session = session;
          patch(code, { phase: "live", session });
        })
        .catch((e: Error) => {
          if (!ctl.signal.aborted) patch(code, { phase: "error", err: e.message || "连接失败" });
        });
    },
    [patch],
  );

  const remove = useCallback((code: string) => {
    const r = res.current.get(code);
    r?.ctl.abort();
    r?.session?.stop();
    r?.simRoom?.stop();
    res.current.delete(code);
    setSlaves((l) => l.filter((s) => s.code !== code));
    setFocus((f) => (f === code ? null : f));
  }, []);

  const addCodes = (raw: string) => {
    const codes = parsePairCodes(raw);
    if (!codes.length) {
      setMsg("没有识别到有效的从机密码(格式 px-xxxx-xxxx-xxxx-xxxx)。请回到从机网页,重新复制密码。");
      return false;
    }
    const dup = codes.filter((c) => res.current.has(c));
    codes.filter((c) => !res.current.has(c)).forEach((c) => connect(c, "relay"));
    setMsg(dup.length ? `已连接/正在连接:${dup.join(", ")}(已跳过重复项)` : `已添加 ${codes.length} 台从机,正在连接…`);
    return true;
  };

  const addSim = useCallback(() => {
    simN.current += 1;
    const room = createSlave({ source: "sim", localOnly: true, name: `模拟从机-${simN.current}` });
    connect(room.pair!.code, "local", room);
  }, [connect]);

  useEffect(() => {
    setSlaves([]);
    initial.forEach((c) => connect(c, "relay"));
    if (sim) addSim();
    const store = res.current;
    return () => {
      store.forEach((r) => {
        r.ctl.abort();
        r.session?.stop();
        r.simRoom?.stop();
      });
      store.clear();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // keep the real (non-simulated) slave passwords in the address, so a reload re-opens the same wall
  useEffect(() => {
    const codes = slaves.filter((s) => !s.sim).map((s) => s.code);
    history.replaceState(null, "", location.pathname + location.search + (codes.length ? `#/p/${codes.join(",")}` : ""));
  }, [slaves]);

  const n = slaves.length;
  const cols = focus ? 1 : n <= 1 ? 1 : n <= 4 ? 2 : n <= 9 ? 3 : 4;
  const live = slaves.filter((s) => s.phase === "live").length;

  return (
    <div className="h-full flex flex-col bg-slate-950 text-slate-100">
      <header className="flex flex-wrap items-center gap-2 px-3 py-2 border-b border-slate-800 bg-slate-900/70 backdrop-blur shrink-0">
        <div className="flex items-center gap-2 mr-1">
          <div className="h-7 w-7 rounded-lg bg-gradient-to-br from-violet-500 to-fuchsia-500 grid place-items-center">
            <LayoutGrid size={15} />
          </div>
          <div className="leading-tight">
            <div className="text-sm font-semibold">主机 · 从机屏幕墙</div>
            <div className="text-[11px] text-slate-500">
              {live}/{n} 台在线 · 可同时显示多台
            </div>
          </div>
        </div>
        <input
          className={cn(inputCls, "flex-1 min-w-[220px] max-w-xl font-mono")}
          value={text}
          placeholder="粘贴从机密码 px-xxxx-xxxx-xxxx-xxxx(可一次粘贴多个)后按回车"
          onChange={(e) => setText(e.target.value)}
          onPaste={(e) => {
            const pasted = e.clipboardData.getData("text");
            if (parsePairCodes(pasted).length) {
              e.preventDefault();
              if (addCodes(pasted)) setText("");
            }
          }}
          onKeyDown={(e) => {
            if (e.key === "Enter" && text.trim() && addCodes(text)) setText("");
          }}
        />
        <Button
          variant="primary"
          disabled={!text.trim()}
          onClick={() => {
            if (addCodes(text)) setText("");
          }}
        >
          <Plus size={15} /> 添加从机
        </Button>
        <Button onClick={addSim} title="在本页内创建一台模拟从机(模拟浏览器),不需要第二台电脑即可测试整个流程">
          <Wand2 size={15} /> <span className="hidden md:inline">浏览器模拟器</span>
        </Button>
        {focus && (
          <Button onClick={() => setFocus(null)}>
            <LayoutGrid size={15} /> 全部
          </Button>
        )}
        <span className="flex-1" />
        <Button variant="ghost" onClick={onExit} title="返回大厅">
          <LogOut size={15} className="text-rose-400" /> <span className="hidden sm:inline">退出</span>
        </Button>
      </header>
      {msg && <div className="px-3 py-1.5 text-xs text-slate-300 bg-slate-900/60 border-b border-slate-800">{msg}</div>}

      {n === 0 ? (
        <div className="flex-1 grid place-items-center p-6">
          <div className="max-w-md text-center space-y-3">
            <div className="mx-auto h-16 w-16 rounded-2xl bg-violet-600/15 border border-violet-500/30 grid place-items-center">
              <MonitorUp className="text-violet-300" />
            </div>
            <h2 className="text-lg font-semibold">还没有从机</h2>
            <ol className="text-sm text-slate-400 text-left list-decimal pl-6 space-y-1">
              <li>在从机的浏览器打开本网站,在「从机」卡片里运行指令 <code className="text-emerald-300">/pair</code>。</li>
              <li>选择要共享的屏幕,页面顶部会出现配对密码,点「复制密码」。</li>
              <li>回到这里,把密码粘贴到上面的输入框 —— 从机屏幕立刻出现。重复即可添加更多从机。</li>
            </ol>
            <p className="text-xs text-slate-500">没有第二台电脑?点击「浏览器模拟器」,马上看到一台模拟从机的完整流程。</p>
          </div>
        </div>
      ) : (
        <div className="flex-1 min-h-0 overflow-auto p-2 grid gap-2" style={{ gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))`, gridAutoRows: focus ? "minmax(0, 1fr)" : "minmax(240px, 1fr)" }}>
          {slaves.map((s) => {
            const common = { focused: focus === s.code, hidden: !!focus && focus !== s.code, onFocus: () => setFocus(focus === s.code ? null : s.code), onRemove: () => remove(s.code) };
            if (s.session && s.phase === "live") return <LiveCell key={s.code} slave={s} session={s.session} onRetry={() => connect(s.code, s.transport)} {...common} />;
            return (
              <CellShell key={s.code} title={s.phase === "error" ? "连接失败" : "正在连接…"} sub={s.code} dot={s.phase === "error" ? "#f43f5e" : "#f59e0b"} {...common}>
                <div className="h-full grid place-items-center p-4 text-center">
                  {s.phase === "error" ? (
                    <div className="space-y-3 max-w-sm">
                      <p className="text-sm text-rose-300">{s.err}</p>
                      <p className="text-xs text-slate-500">请确认:从机网页仍然打开着、密码完整无误、两台电脑都能访问互联网。</p>
                      <Button variant="primary" onClick={() => connect(s.code, s.transport)}>
                        <RefreshCw size={14} /> 重试
                      </Button>
                    </div>
                  ) : (
                    <div className="flex items-center gap-2 text-sm text-slate-300">
                      <Loader2 size={15} className="animate-spin text-violet-400" /> {s.note}
                    </div>
                  )}
                </div>
              </CellShell>
            );
          })}
        </div>
      )}
    </div>
  );
}
