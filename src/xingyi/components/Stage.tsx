import {
  Activity,
  Camera,
  Expand,
  ImageIcon,
  LayoutGrid,
  Loader2,
  LogOut,
  Maximize,
  Link2,
  MessageSquare,
  MonitorUp,
  PanelRightClose,
  PanelRightOpen,
  PictureInPicture2,
  Plus,
  RefreshCw,
  ScanLine,
  Send,
  Square,
  Unplug,
  Volume2,
  VolumeX,
  Wand2,
  X,
  Zap,
} from "lucide-react";
import { useCallback, useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import type { FrameInfo, RoomClient } from "../lib/client";
import { AgentLink, deck, parseBridge, planTasks, setBridge, WallDeck, type PlanSlave } from "../lib/deck";
import type { AgentCfg, AgentEntry } from "../lib/protocol";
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

/* ------------------------------------------------------------------------------------------------
 * Command dock (右侧指挥聊天) of the host wall.
 *
 *  - chat:    host ⇄ slaves through each slave room's chat (slaves answer in their own page); a slave
 *             can address another slave with "@name …" - the wall relays it.
 *  - command: one box, two routes.
 *      cluster = the host's own computer-use agent (page linked via its loopback bridge): it plans the
 *                task and its cluster scheduler spreads the work over the slaves joined in PowerShell.
 *      direct  = this page plans (planTasks) and sends every slave its own task through that slave's
 *                room, all at the same moment, then tracks each slave's progress until all are done.
 *      auto    = cluster when the host CU is linked and real slaves exist, direct otherwise.
 * --------------------------------------------------------------------------------------------- */
type FeedKind = "me" | "chat" | "say" | "task" | "sys" | "plan" | "user";
interface FeedItem {
  key: string;
  kind: FeedKind;
  who: string;
  /** which slave the line came from ("" = host wall / host CU) */
  from?: string;
  color?: string;
  text: string;
  tone?: string;
  state?: AgentEntry["state"];
}
interface LiveSlave {
  code: string;
  name: string;
  session: Session;
  sim: boolean;
  cfg: AgentCfg;
  me: string;
}
interface Part {
  code: string;
  name: string;
  base: Set<string>;
  end?: string;
}
interface Batch {
  parts: Part[];
  reported: boolean;
}

const TONES: Record<string, string> = {
  Red: "text-rose-400",
  DarkRed: "text-rose-500",
  Yellow: "text-amber-300",
  DarkYellow: "text-amber-400",
  Green: "text-emerald-400",
  DarkGreen: "text-emerald-500",
  Cyan: "text-cyan-300",
  DarkCyan: "text-cyan-400",
  White: "text-slate-50",
  Gray: "text-slate-300",
  DarkGray: "text-slate-500",
  Magenta: "text-fuchsia-300",
  Blue: "text-sky-400",
};

const EXAMPLES = ["所有从机打开浏览器,搜索江门职业技术学院", "从机1搜索WebRTC;从机2搜索Rust async runtime", "主机打开浏览器,搜索天气,从机打开浏览器,搜索江门"];

function liveOf(slaves: Slave[]): LiveSlave[] {
  const out: LiveSlave[] = [];
  for (const s of slaves) {
    if (s.phase !== "live" || !s.session) continue;
    const st = s.session.client.store.get();
    if (st.status === "closed") continue;
    out.push({ code: s.code, name: st.room?.users.find((u) => u.owner)?.name ?? s.code, session: s.session, sim: !!s.sim, cfg: st.agentCfg, me: st.me?.id ?? "" });
  }
  return out;
}

function CommandDock({ slaves, onClose }: { slaves: Slave[]; onClose: () => void }) {
  const wallDeck = useMemo(() => new WallDeck(), []);
  const bridge = useStore(deck);
  const hostCfg = useStore(wallDeck.cfg);
  const hostEntries = useStore(wallDeck.entries);
  const [tick, setTick] = useState(0);
  const [log, setLog] = useState<(FeedItem & { seq: number })[]>([]);
  const [mode, setMode] = useState<"cmd" | "chat">("cmd");
  const [route, setRoute] = useState<"auto" | "cluster" | "direct">("auto");
  const [text, setText] = useState("");
  const [linkOpen, setLinkOpen] = useState(false);
  const [linkText, setLinkText] = useState("");
  const box = useRef<HTMLDivElement>(null);
  const stick = useRef(true);
  const counter = useRef(0);
  const order = useRef(new Map<string, number>());
  const relayed = useRef(new Set<string>());
  const known = useRef(new Map<string, Session>());
  const batches = useRef<Batch[]>([]);

  // the host's page is the only one that talks to the host's computer-use agent
  useEffect(() => {
    if (!bridge) {
      wallDeck.agentSet({ linked: false, busy: false });
      return;
    }
    const link = new AgentLink(wallDeck, bridge);
    void link.start();
    return () => link.stop();
  }, [bridge, wallDeck]);

  // re-render when any slave room changes (throttled)
  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | undefined;
    const bump = () => {
      if (timer !== undefined) return;
      timer = setTimeout(() => {
        timer = undefined;
        setTick((t) => t + 1);
      }, 60);
    };
    const offs = slaves.flatMap((s) => (s.session ? [s.session.client.store.subscribe(bump)] : []));
    bump();
    return () => {
      offs.forEach((f) => f());
      if (timer !== undefined) clearTimeout(timer);
    };
  }, [slaves]);

  const live = liveOf(slaves);
  const addLog = useCallback((kind: FeedKind, who: string, t: string, extra?: Partial<FeedItem>) => {
    counter.current += 1;
    const key = `l:${counter.current}`;
    setLog((l) => [...l, { key, seq: counter.current, kind, who, text: t, ...extra }].slice(-300));
  }, []);

  /* slave ⇄ slave relay ("@name …") and completion tracking */
  useEffect(() => {
    const cur = liveOf(slaves);
    const out: [FeedKind, string, string][] = [];
    for (const L of cur) {
      const st = L.session.client.store.get();
      const fresh = known.current.get(L.code) !== L.session;
      if (fresh) known.current.set(L.code, L.session);
      for (const m of st.chat) {
        const k = L.code + ":" + m.id;
        if (relayed.current.has(k)) continue;
        relayed.current.add(k);
        if (fresh || m.user === L.me || Date.now() - m.ts > 5 * 60_000 || !m.text.trim().startsWith("@")) continue;
        const others = cur.filter((x) => x.code !== L.code).map((x) => ({ code: x.code, name: x.name, load: 0 }));
        const plan = planTasks(m.text, others, { free: "all", split: false });
        for (const it of plan.items) {
          if (it.target !== "slave" || it.text === m.text.trim()) continue;
          cur.find((x) => x.code === it.code)?.session.client.sendChat(`[来自 ${L.name}] ${it.text}`);
          out.push(["sys", "转发", `${L.name} → ${it.name}:${it.text}`]);
        }
      }
    }
    for (const b of batches.current) {
      if (b.reported) continue;
      for (const p of b.parts) {
        if (p.end) continue;
        const L = cur.find((x) => x.code === p.code);
        if (!L) {
          p.end = "lost";
          continue;
        }
        const hit = L.session.client.store.get().agent.find((e) => e.k === "task" && (e.state === "done" || e.state === "error" || e.state === "stopped") && !p.base.has(e.id));
        if (hit) p.end = hit.state;
      }
      if (b.parts.every((p) => p.end)) {
        b.reported = true;
        const ok = b.parts.filter((p) => p.end === "done").length;
        const bad = b.parts.filter((p) => p.end !== "done").map((p) => `${p.name}(${p.end === "lost" ? "掉线" : p.end === "stopped" ? "已停止" : "出错"})`);
        out.push(["sys", "汇总", bad.length ? `${ok}/${b.parts.length} 台完成;未完成:${bad.join("、")}` : `✔ 全部 ${ok} 台从机已完成任务`]);
      }
    }
    out.forEach(([k, w, t]) => addLog(k, w, t));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [tick]);

  /* one merged, ordered feed: host log + host CU + every slave's chat and agent output */
  const feed = useMemo(() => {
    const cand: FeedItem[] = [...log];
    for (const L of liveOf(slaves)) {
      const st = L.session.client.store.get();
      for (const m of st.chat) if (m.user !== L.me) cand.push({ key: `c:${L.code}:${m.id}`, kind: "chat", who: m.name, from: L.name, color: m.color, text: m.text });
      for (const e of st.agent) {
        if (e.k === "user" && e.by === L.me) continue;
        cand.push({ key: `a:${L.code}:${e.id}`, kind: e.k, who: e.byName ?? L.name, from: L.name, color: e.color, text: e.t, tone: e.c, state: e.state });
      }
    }
    for (const e of hostEntries) cand.push({ key: `h:${e.id}`, kind: e.k === "user" ? "me" : e.k, who: e.k === "user" ? "我 → 主机 CU" : "主机 CU", text: e.t, tone: e.c, state: e.state });
    const fresh = cand.filter((c) => !order.current.has(c.key));
    for (const c of fresh) {
      counter.current += 1;
      order.current.set(c.key, (c as { seq?: number }).seq ?? counter.current);
    }
    return cand.sort((a, b) => (order.current.get(a.key) ?? 0) - (order.current.get(b.key) ?? 0)).slice(-300);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [log, tick, slaves, hostEntries]);

  useEffect(() => {
    const el = box.current;
    if (el && stick.current) el.scrollTop = el.scrollHeight;
  }, [feed.length]);

  const planSlaves = (): PlanSlave[] =>
    liveOf(slaves).map((L) => ({
      code: L.code,
      name: L.name,
      load: (L.cfg.busy ? 1 : 0) + batches.current.reduce((n, b) => n + b.parts.filter((p) => !p.end && p.code === L.code).length, 0),
    }));

  const submit = (override?: string) => {
    const raw = (override ?? text).trim();
    if (!raw) return;
    setText("");
    stick.current = true;
    const now = liveOf(slaves);
    const ps = planSlaves();

    if (mode === "chat") {
      if (!now.length) return addLog("sys", "系统", "没有在线的从机,消息没有发出。", { state: "error" });
      const plan = planTasks(raw, ps, { free: "all", split: false });
      const names = new Set<string>();
      for (const it of plan.items) {
        if (it.target !== "slave") continue;
        now.find((x) => x.code === it.code)?.session.client.sendChat(it.text);
        names.add(it.name);
      }
      addLog("me", names.size ? `我 → ${names.size === now.length && now.length > 1 ? "全体从机" : [...names].join("、")}` : "我", raw);
      plan.notes.forEach((n) => addLog("sys", "提示", n));
      if (plan.items.some((i) => i.target === "host")) addLog("sys", "提示", "「主机」就是你自己,这一段没有发出。");
      return;
    }

    // command
    const hostOn = hostCfg.linked;
    const via = route === "auto" ? (hostOn && now.some((x) => !x.sim) && !raw.startsWith("@") ? "cluster" : "direct") : route;
    if (via === "cluster") {
      if (!wallDeck.send(raw)) addLog("sys", "系统", "主机的 Computer Use 还没有链接:点上方「连接主机 CU」,粘贴 PowerShell 里打印的启动链接;或把路线切到「直发」。", { state: "error" });
      return;
    }
    if (!now.length) return addLog("sys", "系统", "没有在线的从机。先在左侧添加从机,或点「浏览器模拟器」。", { state: "error" });
    const plan = planTasks(raw, ps, { free: "pick" });
    const lines: string[] = [];
    const parts: Part[] = [];
    const notes = [...plan.notes];
    for (const it of plan.items) {
      if (it.target === "host") {
        if (wallDeck.send(it.text)) lines.push(`主机 ← ${it.text}`);
        else notes.push("「主机…」这一段要由主机的 Computer Use 执行,但它还没有链接,已跳过。");
        continue;
      }
      const L = now.find((x) => x.code === it.code);
      if (!L) continue;
      const client = L.session.client;
      if (!L.cfg.linked) {
        client.sendChat(`[任务] ${it.text}`);
        lines.push(`${it.name} ← ${it.text}  (它的网页没有链接 Computer Use,已改发聊天消息)`);
      } else if (!(L.cfg.remote && L.cfg.remoteAllowed)) {
        client.sendChat(`[任务] ${it.text}`);
        lines.push(`${it.name} ← ${it.text}  (它没有允许远程指令,已改发聊天消息)`);
      } else {
        parts.push({ code: L.code, name: L.name, base: new Set(client.store.get().agent.map((e) => e.id)) });
        client.agentCmd(it.text);
        lines.push(`${it.name} ← ${it.text}`);
      }
    }
    if (parts.length) batches.current.push({ parts, reported: false });
    addLog("me", "我 → 指令(直发)", raw);
    if (lines.length) addLog("plan", "调度", `已同时派发 ${lines.length} 项:\n` + lines.map((l) => "• " + l).join("\n"));
    notes.forEach((n) => addLog("sys", "提示", n));
  };

  const stopAll = () => {
    wallDeck.stop();
    liveOf(slaves).forEach((L) => L.session.client.agentStop());
    batches.current.forEach((b) => (b.reported = true));
    addLog("sys", "系统", "已向主机 CU 和所有从机发出「停止」。");
  };

  const link = () => {
    const info = parseBridge(linkText);
    if (!info) return addLog("sys", "系统", "没有识别到链接:请粘贴 PowerShell 里打印的整行启动链接(含 cu=端口.令牌)。", { state: "error" });
    setBridge(info);
    setLinkText("");
    setLinkOpen(false);
  };

  const dot = (L: LiveSlave) => (!L.cfg.linked ? "#64748b" : L.cfg.busy ? "#f59e0b" : "#22c55e");
  const clusterNow = route === "cluster" || (route === "auto" && hostCfg.linked && live.some((x) => !x.sim));

  return (
    <aside className="h-full min-h-0 flex flex-col bg-slate-950 border-l border-slate-800">
      <div className="flex items-center gap-2 px-3 h-11 shrink-0 border-b border-slate-800 bg-slate-900/80">
        <MessageSquare size={15} className="text-violet-300" />
        <span className="text-sm font-semibold">指挥聊天</span>
        <Badge className="text-emerald-300">{live.length} 台从机</Badge>
        <span className="flex-1" />
        <Button variant="danger" size="sm" onClick={stopAll} title="停止主机 CU 与所有从机正在做的任务">
          <Square size={11} /> 停止全部
        </Button>
        <Button variant="ghost" size="icon" className="h-7 w-7" onClick={onClose} title="收起">
          <PanelRightClose size={15} />
        </Button>
      </div>

      <div className="px-3 py-2 border-b border-slate-800 space-y-2 shrink-0">
        <div className="flex flex-wrap gap-1.5">
          <button className="rounded-md border border-slate-700 bg-slate-900 px-2 py-0.5 text-[11px] text-slate-300 hover:bg-slate-800" onClick={() => setText((t) => (t.startsWith("@全体") ? t : "@全体 " + t))}>
            @全体
          </button>
          {live.map((L) => (
            <button
              key={L.code}
              className="flex items-center gap-1.5 rounded-md border border-slate-700 bg-slate-900 px-2 py-0.5 text-[11px] text-slate-200 hover:bg-slate-800"
              title={`${L.cfg.linked ? (L.cfg.busy ? "正在执行任务" : "空闲,可接任务") : "网页未链接 Computer Use:只能聊天"} · ${L.code}`}
              onClick={() => setText((t) => `@${L.name} ` + t.replace(/^@\S+\s*/, ""))}
            >
              <span className="h-1.5 w-1.5 rounded-full" style={{ background: dot(L) }} />
              {L.name}
              {L.cfg.linked ? <Zap size={10} className="text-emerald-400" /> : null}
            </button>
          ))}
          {!live.length && <span className="text-[11px] text-slate-500">还没有在线的从机</span>}
        </div>
        <div className="flex items-center gap-2 text-[11px]">
          <span className={cn("h-2 w-2 rounded-full", hostCfg.linked ? (hostCfg.busy ? "bg-amber-400 animate-pulse" : "bg-emerald-400") : "bg-slate-600")} />
          <span className="text-slate-300 truncate">{hostCfg.linked ? `主机 CU 已连接${hostCfg.machine ? " · " + hostCfg.machine : ""}${hostCfg.busy ? "(工作中)" : ""}` : "主机 CU 未连接"}</span>
          <span className="flex-1" />
          {hostCfg.linked ? (
            <button className="flex items-center gap-1 text-slate-400 hover:text-rose-300" onClick={() => setBridge(null)}>
              <Unplug size={12} /> 断开
            </button>
          ) : (
            <button className="flex items-center gap-1 text-violet-300 hover:text-violet-200" onClick={() => setLinkOpen((v) => !v)}>
              <Link2 size={12} /> 连接主机 CU
            </button>
          )}
        </div>
        {linkOpen && !hostCfg.linked && (
          <div className="flex gap-1.5">
            <input
              className={cn(inputCls, "flex-1 font-mono text-xs h-8")}
              placeholder="粘贴启动链接,如 http://127.0.0.1:17341/#cu=17341.xxxx"
              value={linkText}
              onChange={(e) => setLinkText(e.target.value)}
              onKeyDown={(e) => e.key === "Enter" && link()}
            />
            <Button size="sm" variant="primary" onClick={link}>
              连接
            </Button>
          </div>
        )}
      </div>

      <div
        ref={box}
        className="flex-1 min-h-0 overflow-y-auto px-3 py-2 space-y-1.5"
        onScroll={(e) => {
          const el = e.currentTarget;
          stick.current = el.scrollHeight - el.scrollTop - el.clientHeight < 40;
        }}
      >
        {feed.length === 0 && (
          <div className="text-xs text-slate-500 space-y-2 pt-2">
            <p>在这里和从机聊天,或给它们下达任务。从机的回复、任务进度、汇总都会出现在这条时间线里。</p>
            <p className="text-slate-400">试试(点一下填入输入框):</p>
            {EXAMPLES.map((ex) => (
              <button key={ex} className="block w-full text-left rounded-lg border border-slate-800 bg-slate-900/60 px-2.5 py-1.5 text-slate-300 hover:border-violet-500/50" onClick={() => setText(ex)}>
                {ex}
              </button>
            ))}
          </div>
        )}
        {feed.map((f) => (
          <FeedRow key={f.key} f={f} />
        ))}
      </div>

      <div className="border-t border-slate-800 p-2.5 space-y-2 shrink-0 bg-slate-900/60">
        <div className="flex items-center gap-1.5 text-[11px]">
          <div className="flex rounded-lg border border-slate-700 overflow-hidden">
            {(["cmd", "chat"] as const).map((m) => (
              <button key={m} className={cn("px-2.5 py-1", mode === m ? "bg-violet-600 text-white" : "bg-slate-900 text-slate-300 hover:bg-slate-800")} onClick={() => setMode(m)}>
                {m === "cmd" ? "⚡ 指令" : "💬 聊天"}
              </button>
            ))}
          </div>
          {mode === "cmd" && (
            <div className="flex rounded-lg border border-slate-700 overflow-hidden" title="自动:主机 CU 已连接就走集群调度,否则由本页直发给各从机">
              {([["auto", "自动"], ["cluster", "集群"], ["direct", "直发"]] as const).map(([r, label]) => (
                <button key={r} className={cn("px-2 py-1", route === r ? "bg-slate-700 text-white" : "bg-slate-900 text-slate-400 hover:bg-slate-800")} onClick={() => setRoute(r)}>
                  {label}
                </button>
              ))}
            </div>
          )}
          <span className="flex-1" />
          {mode === "cmd" && <span className="text-slate-500 truncate">{clusterNow ? "→ 主机 CU 智能分配" : "→ 本页直发各从机"}</span>}
        </div>
        <div className="flex items-end gap-2">
          <textarea
            className={cn(inputCls, "flex-1 resize-none min-h-[44px] max-h-32 py-2 leading-snug")}
            rows={2}
            value={text}
            placeholder={mode === "cmd" ? "下达任务…  例:从机1搜索A;从机2搜索B(Enter 发送,Shift+Enter 换行)" : "给从机发消息…  @名字 只发给某一台(Enter 发送)"}
            onChange={(e) => setText(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing) {
                e.preventDefault();
                submit();
              }
            }}
          />
          <Button variant="primary" className="h-10" disabled={!text.trim()} onClick={() => submit()} title="发送">
            <Send size={15} />
          </Button>
        </div>
      </div>
    </aside>
  );
}

function FeedRow({ f }: { f: FeedItem }) {
  const tag = f.from ? <span className="mr-1.5 rounded bg-slate-800 px-1 py-px text-[10px] text-slate-400">{f.from}</span> : null;
  switch (f.kind) {
    case "me":
      return (
        <div className="flex justify-end">
          <div className="max-w-[88%] rounded-xl rounded-br-sm bg-violet-600/90 px-3 py-1.5 text-sm text-white whitespace-pre-wrap break-words">
            <div className="text-[10px] text-violet-200/80 mb-0.5">{f.who}</div>
            {f.text}
          </div>
        </div>
      );
    case "chat":
    case "user":
      return (
        <div className="flex">
          <div className="max-w-[88%] rounded-xl rounded-bl-sm bg-slate-800 px-3 py-1.5 text-sm text-slate-100 whitespace-pre-wrap break-words">
            <div className="text-[10px] mb-0.5" style={{ color: f.color ?? "#94a3b8" }}>
              {f.kind === "user" ? "⚡ " : ""}
              {f.who}
              {f.from && f.from !== f.who ? ` · ${f.from}` : ""}
            </div>
            {f.text}
          </div>
        </div>
      );
    case "say":
      return (
        <div className={cn("font-mono text-[12px] leading-snug whitespace-pre-wrap break-words", TONES[f.tone ?? ""] ?? "text-slate-300")}>
          {tag}
          {f.text}
        </div>
      );
    case "task": {
      const st = f.state ?? "start";
      const icon = { start: "▶", done: "✔", error: "✖", stopped: "■", queued: "⏳" }[st];
      const cls = { start: "text-sky-300", done: "text-emerald-300", error: "text-rose-300", stopped: "text-amber-300", queued: "text-slate-400" }[st];
      return (
        <div className={cn("text-xs rounded-md border border-slate-800 bg-slate-900/70 px-2 py-1 break-words", cls)}>
          {tag}
          {icon} {f.text}
        </div>
      );
    }
    case "plan":
      return <div className="rounded-lg border border-emerald-500/30 bg-emerald-500/10 px-2.5 py-1.5 text-xs text-emerald-100 whitespace-pre-wrap break-words">{f.text}</div>;
    default:
      return (
        <div className={cn("text-center text-[11px] break-words", f.state === "error" ? "text-rose-300" : "text-amber-200/90")}>
          {tag}
          {f.who && f.who !== "系统" && f.who !== "主机 CU" ? `[${f.who}] ` : ""}
          {f.text}
        </div>
      );
  }
}

export function SlaveWall({ initial, sim, onExit }: { initial: string[]; sim: boolean; onExit: () => void }) {
  const [slaves, setSlaves] = useState<Slave[]>([]);
  const [text, setText] = useState("");
  const [msg, setMsg] = useState("");
  const [focus, setFocus] = useState<string | null>(null);
  const [dock, setDock] = useState(() => typeof window === "undefined" || window.innerWidth >= 768);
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
        <Button onClick={() => setDock((v) => !v)} title="右侧指挥聊天:和从机聊天、下达任务、智能分配">
          {dock ? <PanelRightClose size={15} /> : <PanelRightOpen size={15} />} <span className="hidden lg:inline">指挥聊天</span>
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

      <div className="flex-1 min-h-0 flex relative">
        <div className="flex-1 min-w-0 min-h-0 flex flex-col">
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
        {/* the dock stays mounted while collapsed, so chat history, relays and task tracking never stop */}
        <div className={cn("min-h-0 shrink-0 w-full md:w-[380px] lg:w-[420px] absolute inset-y-0 right-0 z-20 md:static", !dock && "hidden")}>
          <CommandDock slaves={slaves} onClose={() => setDock(false)} />
        </div>
      </div>
    </div>
  );
}
