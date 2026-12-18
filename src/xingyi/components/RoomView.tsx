import {
  Activity,
  BookOpen,
  Bot,
  Check,
  ChevronDown,
  Code2,
  Columns2,
  Copy,
  Loader2,
  Lock,
  LogOut,
  MonitorOff,
  MonitorUp,
  PanelBottomOpen,
  Settings,
  UserPlus,
  Users,
  Wand2,
  MonitorPlay,
} from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { AgentLink, deck } from "../lib/deck";
import { useStore } from "../lib/store";
import { pairLink, type Session } from "../lib/session";
import { cn } from "../utils/cn";
import { AgentPanel } from "./AgentPanel";
import { BottomPanel } from "./BottomPanel";
import { GuideDialog } from "./Guide";
import { Inspector } from "./Inspector";
import { InviteDialog } from "./InviteDialog";
import { SettingsDialog } from "./SettingsDialog";
import { Stage } from "./Stage";
import { Badge, Button, copyText } from "./ui";
import { Workspace } from "./Workspace";

type View = "split" | "screen" | "code";

/** Slave (从机) pairing password: copy it into the host's wall. */
function PairBanner({ code, hosts, sharing, onShare }: { code: string; hosts: number; sharing: boolean; onShare: () => void }) {
  const [done, setDone] = useState<"" | "code" | "link">("");
  const copy = (what: "code" | "link") => {
    void copyText(what === "code" ? code : pairLink(code));
    setDone(what);
    setTimeout(() => setDone(""), 1600);
  };
  return (
    <div className="shrink-0 flex flex-wrap items-center gap-x-3 gap-y-1.5 px-3 py-2 border-b border-emerald-500/30 bg-emerald-500/10">
      <Badge className="bg-emerald-500/20 text-emerald-200 border-transparent">从机已就绪</Badge>
      <span className="text-xs text-slate-300">配对密码</span>
      <code className="font-mono text-base sm:text-lg font-semibold tracking-wide text-emerald-200 select-all">{code}</code>
      <Button variant="success" size="sm" onClick={() => copy("code")}>
        {done === "code" ? <Check size={13} /> : <Copy size={13} />} 复制密码
      </Button>
      <Button size="sm" onClick={() => copy("link")} title="主机打开此链接即自动连接这台从机">
        {done === "link" ? <Check size={13} className="text-emerald-400" /> : <Copy size={13} />} 复制主机链接
      </Button>
      {!sharing && (
        <Button variant="primary" size="sm" onClick={onShare}>
          <MonitorUp size={13} /> 开始共享屏幕
        </Button>
      )}
      <span className="text-xs text-slate-400">
        {hosts > 0 ? `主机已连接 ×${hosts}` : "等待主机粘贴密码…"} · 请保持本页打开,不要刷新
      </span>
    </div>
  );
}

export function RoomView({ session, onLeave }: { session: Session; onLeave: () => void }) {
  const { client } = session;
  const st = useStore(client.store);
  const [view, setView] = useState<View>("split");
  const [pct, setPct] = useState(50);
  const [panelOpen, setPanelOpen] = useState(true);
  const [dialog, setDialog] = useState<null | "invite" | "settings" | "inspector" | "guide">(null);
  const [menu, setMenu] = useState(false);
  const [copied, setCopied] = useState(false);
  const [toast, setToast] = useState<string | null>(null);
  const wrap = useRef<HTMLDivElement>(null);
  // right column: the computer-use chat while somebody shares, the editor otherwise (either can be picked by hand)
  const [right, setRight] = useState<"agent" | "code">("code");
  const bridge = useStore(deck);
  const anySharing = (st.room?.users ?? []).some((u) => u.streaming) || !!st.localStream;
  useEffect(() => {
    setRight(anySharing ? "agent" : "code");
  }, [anySharing]);

  // the host's page is the only one that talks to the local agent; guests go through the room
  useEffect(() => {
    if (session.role !== "owner" || !session.server || !bridge) return;
    const link = new AgentLink(session.server, bridge);
    void link.start();
    return () => link.stop();
  }, [session, bridge]);

  useEffect(() => {
    if (!st.toast) return;
    setToast(st.toast.text);
    const t = setTimeout(() => setToast(null), 4000);
    return () => clearTimeout(t);
  }, [st.toast]);

  useEffect(() => {
    if (!menu) return;
    const close = () => setMenu(false);
    window.addEventListener("mousedown", close);
    return () => window.removeEventListener("mousedown", close);
  }, [menu]);

  const share = async (src: "screen" | "sim") => {
    setMenu(false);
    try {
      await client.startShare(src);
    } catch (e) {
      const err = e as Error;
      client.notify(err.name === "NotAllowedError" ? "Screen sharing was cancelled or denied" : `Could not start sharing: ${err.message}`);
    }
  };

  const startDrag = (e: React.PointerEvent) => {
    e.preventDefault();
    const el = wrap.current;
    if (!el) return;
    const move = (ev: PointerEvent) => {
      const r = el.getBoundingClientRect();
      setPct(Math.min(75, Math.max(25, ((ev.clientX - r.left) / r.width) * 100)));
    };
    const up = () => {
      window.removeEventListener("pointermove", move);
      window.removeEventListener("pointerup", up);
    };
    window.addEventListener("pointermove", move);
    window.addEventListener("pointerup", up);
  };

  const leave = () => {
    session.stop();
    onLeave();
  };

  const users = st.room?.users ?? [];
  const roomId = st.room?.id ?? session.roomId;
  const sharing = !!st.localStream;
  const transportLabel =
    st.transport === "relay"
      ? st.lane === "rtc"
        ? "direct P2P"
        : st.lane === "broker"
          ? "broker lane (P2P pending)"
          : "connecting…"
      : { loopback: "host", local: "same browser", relay: "P2P relay", manual: "P2P manual" }[st.transport];

  const views: [View, string, typeof Columns2][] = [
    ["split", "Split", Columns2],
    ["screen", "Screen", MonitorPlay],
    ["code", "Code", Code2],
  ];

  return (
    <div className="h-full flex flex-col bg-slate-950 text-slate-100">
      {/* top bar */}
      <header className="relative z-40 flex items-center gap-2 px-3 h-12 border-b border-slate-800 bg-slate-900/70 backdrop-blur shrink-0">
        <div className="flex items-center gap-2 min-w-0">
          <div className="h-7 w-7 rounded-lg bg-gradient-to-br from-violet-500 to-fuchsia-500 grid place-items-center shrink-0">
            <MonitorUp size={15} className="text-white" />
          </div>
          <button
            title="Copy room code"
            onClick={() => {
              copyText(roomId);
              setCopied(true);
              setTimeout(() => setCopied(false), 1400);
            }}
            className="flex items-center gap-1.5 font-mono text-sm text-slate-100 hover:text-violet-300 truncate"
          >
            {roomId}
            {copied ? <Check size={13} className="text-emerald-400" /> : <Copy size={12} className="text-slate-500" />}
          </button>
          <span className="hidden md:flex items-center gap-1.5">
            <Badge title="Connection mode (like Screego)">{st.room?.mode ?? "…"}</Badge>
            <Badge title="Transport to the room owner">{transportLabel}</Badge>
            {st.room?.locked && (
              <Badge>
                <Lock size={10} /> locked
              </Badge>
            )}
            <Badge>
              <Users size={10} /> {users.length}
            </Badge>
          </span>
        </div>

        <div className="flex-1" />

        <div className="hidden sm:flex p-0.5 rounded-lg bg-slate-950 border border-slate-800">
          {views.map(([id, label, Icon]) => (
            <button
              key={id}
              onClick={() => setView(id)}
              className={cn("flex items-center gap-1.5 px-2.5 h-7 rounded-md text-xs font-medium", view === id ? "bg-slate-800 text-white" : "text-slate-500 hover:text-slate-300")}
            >
              <Icon size={13} /> <span className="hidden lg:inline">{label}</span>
            </button>
          ))}
        </div>

        {sharing ? (
          <Button variant="danger" onClick={() => client.stopShare()}>
            <MonitorOff size={15} /> <span className="hidden sm:inline">Stop sharing</span>
          </Button>
        ) : (
          <div className="relative flex" onMouseDown={(e) => e.stopPropagation()}>
            <Button variant="primary" className="rounded-r-none" onClick={() => share("screen")}>
              <MonitorUp size={15} /> <span className="hidden sm:inline">Share screen</span>
            </Button>
            <Button variant="primary" size="icon" className="rounded-l-none border-l border-violet-400/40 w-7" onClick={() => setMenu((m) => !m)} aria-label="More share options">
              <ChevronDown size={14} />
            </Button>
            {menu && (
              <div className="absolute right-0 top-10 z-30 w-64 rounded-xl bg-slate-900 border border-slate-700 shadow-2xl p-1.5">
                <button onClick={() => share("screen")} className="w-full flex items-start gap-2.5 p-2 rounded-lg hover:bg-slate-800 text-left">
                  <MonitorUp size={16} className="mt-0.5 text-violet-300" />
                  <span>
                    <span className="block text-sm text-slate-100">Screen / window / tab</span>
                    <span className="block text-[11px] text-slate-500">getDisplayMedia — your real desktop</span>
                  </span>
                </button>
                <button onClick={() => share("sim")} className="w-full flex items-start gap-2.5 p-2 rounded-lg hover:bg-slate-800 text-left">
                  <Wand2 size={16} className="mt-0.5 text-fuchsia-300" />
                  <span>
                    <span className="block text-sm text-slate-100">Simulated desktop</span>
                    <span className="block text-[11px] text-slate-500">Animated canvas — test WebRTC without permissions</span>
                  </span>
                </button>
              </div>
            )}
          </div>
        )}

        <Button onClick={() => setDialog("invite")}>
          <UserPlus size={15} /> <span className="hidden md:inline">Invite</span>
        </Button>
        <Button variant="ghost" size="icon" title="部署 & 使用向导 / Guide" onClick={() => setDialog("guide")}>
          <BookOpen size={16} />
        </Button>
        <Button variant="ghost" size="icon" title="Inspector" onClick={() => setDialog("inspector")}>
          <Activity size={16} />
        </Button>
        <Button variant="ghost" size="icon" title="Settings" onClick={() => setDialog("settings")}>
          <Settings size={16} />
        </Button>
        <Button variant="ghost" size="icon" title="Leave room" onClick={leave}>
          <LogOut size={16} className="text-rose-400" />
        </Button>
      </header>

      {session.pair && (
        <PairBanner
          code={session.pair.code}
          hosts={users.filter((u) => !u.owner).length}
          sharing={sharing}
          onShare={() => share(session.pair?.sim ? "sim" : "screen")}
        />
      )}

      {/* mobile view switch */}
      <div className="sm:hidden flex border-b border-slate-800 shrink-0">
        {views.map(([id, label, Icon]) => (
          <button key={id} onClick={() => setView(id)} className={cn("flex-1 flex items-center justify-center gap-1.5 h-9 text-xs", view === id ? "text-white border-b-2 border-violet-500" : "text-slate-500")}>
            <Icon size={13} /> {label}
          </button>
        ))}
      </div>

      {/* main */}
      <div ref={wrap} className="flex-1 min-h-0 flex flex-col lg:flex-row" style={{ "--pct": `${pct}%` } as React.CSSProperties}>
        <section
          className={cn(
            "min-h-0 min-w-0 bg-slate-950",
            view === "code" && "hidden",
            view === "screen" ? "flex-1" : "h-[38vh] lg:h-auto lg:[flex-basis:var(--pct)] lg:shrink-0 lg:grow-0",
          )}
        >
          <Stage client={client} onShare={share} />
        </section>

        {view === "split" && (
          <div onPointerDown={startDrag} className="hidden lg:block w-1.5 cursor-col-resize bg-slate-800 hover:bg-violet-500/60 active:bg-violet-500 transition-colors shrink-0" />
        )}

        <section className={cn("min-h-0 min-w-0 flex-1 flex flex-col", view === "screen" && "hidden")}>
          <div className="flex items-center gap-1 px-2 h-8 shrink-0 border-b border-slate-800 bg-slate-950">
            {(
              [
                ["agent", "Agent", Bot],
                ["code", "Code", Code2],
              ] as const
            ).map(([id, label, Icon]) => (
              <button key={id} onClick={() => setRight(id)} className={cn("flex items-center gap-1.5 px-2.5 h-6 rounded-md text-xs font-medium", right === id ? "bg-slate-800 text-white" : "text-slate-500 hover:text-slate-300")}>
                <Icon size={12} /> {label}
                {id === "agent" && st.agentCfg.busy && <span className="h-1.5 w-1.5 rounded-full bg-amber-400 animate-pulse" />}
              </button>
            ))}
          </div>
          {right === "agent" && (
            <div className="flex-1 min-h-0">
              <AgentPanel session={session} active={dialog === null} />
            </div>
          )}
          <div className={cn("flex-1 min-h-0 flex flex-col", right === "agent" && "hidden")}>
          <div className="flex-1 min-h-0">
            <Workspace client={client} />
          </div>
          {panelOpen ? (
            <div className="h-[36%] min-h-[180px] shrink-0">
              <BottomPanel session={session} onClose={() => setPanelOpen(false)} />
            </div>
          ) : (
            <button onClick={() => setPanelOpen(true)} className="h-8 shrink-0 flex items-center justify-center gap-2 text-xs text-slate-400 hover:text-slate-100 border-t border-slate-800 bg-slate-950">
              <PanelBottomOpen size={14} /> Console · Chat · People
            </button>
          )}
          </div>
        </section>
      </div>

      {dialog === "invite" && <InviteDialog session={session} onClose={() => setDialog(null)} />}
      {dialog === "settings" && <SettingsDialog onClose={() => setDialog(null)} />}
      {dialog === "guide" && <GuideDialog onClose={() => setDialog(null)} />}
      {dialog === "inspector" && <Inspector session={session} onClose={() => setDialog(null)} />}

      {toast && (
        <div className="fixed bottom-5 left-1/2 -translate-x-1/2 z-[60] max-w-[90vw] rounded-xl bg-slate-800 border border-slate-600 px-4 py-2.5 text-sm text-slate-100 shadow-2xl">
          {toast}
        </div>
      )}

      {st.status === "connecting" && (
        <div className="fixed inset-0 z-[70] bg-slate-950/80 backdrop-blur-sm grid place-items-center p-6">
          <div className="max-w-sm text-center space-y-4">
            <div className="flex items-center justify-center gap-3 text-slate-200">
              <Loader2 className="animate-spin" /> {st.note ?? "Joining room…"}
            </div>
            {st.note && (
              <Button onClick={leave}>
                <LogOut size={14} /> Leave
              </Button>
            )}
          </div>
        </div>
      )}
      {st.status === "closed" && (
        <div className="fixed inset-0 z-[70] bg-slate-950/90 backdrop-blur-sm grid place-items-center p-6">
          <div className="max-w-sm text-center">
            <div className="mx-auto mb-4 h-14 w-14 rounded-2xl bg-rose-500/15 border border-rose-500/30 grid place-items-center">
              <LogOut className="text-rose-300" />
            </div>
            <h2 className="text-lg font-semibold">Disconnected</h2>
            <p className="text-sm text-slate-400 mt-1.5">{st.reason || "The connection to the room was closed."}</p>
            <Button variant="primary" className="mt-5" onClick={leave}>
              Back to lobby
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}
