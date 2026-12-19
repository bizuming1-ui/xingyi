import {
  AlertTriangle,
  BookOpen,
  Braces,
  Check,
  Cloud,
  Copy,
  Dices,
  Globe2,
  Loader2,
  Lock,
  MonitorUp,
  Network,
  Plus,
  QrCode,
  Radio,
  Server,
  Settings as SettingsIcon,
  Terminal,
  Wand2,
  Sparkles,
  Users,
  Wifi,
  X,
} from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { ReachNotice } from "./Reach";
import { createGuestHandshake, decodeCode, encodeCode } from "../lib/rtc";
import type { RoomMode, WriteMode } from "../lib/protocol";
import { createRoom, createSlave, joinRoom, joinWithPipe, parsePairCodes, randomRoomId, type Session } from "../lib/session";
import { useSettings } from "../lib/settings";
import { cn } from "../utils/cn";
import { BUILD } from "../lib/build";
import { SettingsDialog } from "./SettingsDialog";
import { GuideDialog, guideSeen, markGuideSeen } from "./Guide";
import { Badge, Button, copyText, Field, inputCls, Toggle } from "./ui";

export interface LobbyInit {
  join?: { id: string; t: "relay" | "local"; pw: boolean };
  offer?: string;
  /** slave passwords from a #/p/ host link */
  pair?: string[];
}

const MODES: { id: RoomMode; title: string; desc: string; icon: typeof Wifi }[] = [
  { id: "stun", title: "STUN", desc: "Direct P2P across the internet (default)", icon: Globe2 },
  { id: "local", title: "Local", desc: "Same LAN / same machine, no ICE servers", icon: Wifi },
  { id: "turn", title: "TURN", desc: "Relay through your TURN server (Settings)", icon: Network },
];

export function Lobby({
  init,
  onSession,
  onWall,
}: {
  init: LobbyInit;
  onSession: (s: Session) => void;
  /** open the host wall (主机), optionally with passwords already pasted / a simulated slave */
  onWall: (codes: string[], sim: boolean) => void;
}) {
  const [settings, setSettings] = useSettings();
  const [showSettings, setShowSettings] = useState(false);
  // first visit (and not arriving through an invite link): open the step-by-step guide once
  const [showGuide, setShowGuide] = useState(() => !init.join && !init.offer && !guideSeen());
  const closeGuide = () => {
    markGuideSeen();
    setShowGuide(false);
  };

  // create
  const [roomId, setRoomId] = useState(randomRoomId);
  const [mode, setMode] = useState<RoomMode>("stun");
  const [writeMode, setWriteMode] = useState<WriteMode>("everyone");
  const [password, setPassword] = useState("");
  const [relay, setRelay] = useState(true);
  const [local, setLocal] = useState(true);

  // join
  const [code, setCode] = useState(init.join?.id ?? "");
  const [joinPw, setJoinPw] = useState("");
  const [transport, setTransport] = useState<"relay" | "local">(init.join?.t ?? "relay");
  const [joining, setJoining] = useState(false);
  const [status, setStatus] = useState("");
  const [error, setError] = useState("");
  const abort = useRef<AbortController | null>(null);

  // manual guest
  const [offer, setOffer] = useState(init.offer ?? "");
  const [answer, setAnswer] = useState("");
  const [manualBusy, setManualBusy] = useState(false);
  const [manualErr, setManualErr] = useState("");
  const [manualPw, setManualPw] = useState("");
  const [copied, setCopied] = useState(false);
  const manualCancel = useRef<(() => void) | null>(null);

  // slave (从机): the command box. `/pair` opens a private room, starts sharing and prints the password.
  const [cmd, setCmd] = useState("/pair");
  const [cmdLog, setCmdLog] = useState<{ k: "in" | "out" | "err"; t: string }[]>([]);
  const logCmd = (k: "in" | "out" | "err", t: string) => setCmdLog((l) => [...l.slice(-5), { k, t }]);
  const runCmd = () => {
    const line = cmd.trim();
    if (!line) return;
    logCmd("in", line);
    const [head, ...rest] = line.split(/\s+/);
    const h = head.toLowerCase();
    if (h === "/help" || h === "help" || h === "?") {
      logCmd("out", "/pair            共享真实屏幕并生成配对密码");
      logCmd("out", "/pair sim        共享内置的模拟浏览器(没有屏幕权限时测试用)");
      logCmd("out", "/pair <名称>     同上,并指定这台从机在主机上显示的名称");
      return;
    }
    if (h !== "/pair" && h !== "pair" && h !== "/slave") {
      logCmd("err", `未知指令 “${head}”。输入 /help 查看可用指令。`);
      return;
    }
    const useSim = rest[0]?.toLowerCase() === "sim";
    const name = (useSim ? rest.slice(1) : rest).join(" ").trim();
    if (!useSim && !caps.display) {
      logCmd("err", "此浏览器 / 地址不支持屏幕共享(需要 https:// 或 localhost)。可先运行 /pair sim 测试。");
      return;
    }
    if (name) setSettings({ name });
    logCmd("out", "正在生成密码并请求屏幕共享…");
    try {
      // must run synchronously inside this click / key handler: the browser only shows the capture prompt then
      onSession(createSlave({ source: useSim ? "sim" : "screen", name: name || settings.name }));
    } catch (e) {
      logCmd("err", (e as Error).message || "失败");
    }
  };

  // host (主机): paste slave passwords
  const [hostText, setHostText] = useState("");
  const [hostErr, setHostErr] = useState("");
  const openWall = () => {
    const codes = parsePairCodes(hostText);
    if (!codes.length) {
      setHostErr("没有识别到有效的从机密码(格式 px-xxxx-xxxx-xxxx-xxxx)。请回到从机网页重新复制。");
      return;
    }
    onWall(codes, false);
  };

  const doJoin = async () => {
    const id = code.trim();
    if (!id) return;
    setError("");
    setJoining(true);
    setStatus("Looking for the room…");
    const ctl = (abort.current = new AbortController());
    try {
      onSession(await joinRoom(id, transport, joinPw || undefined, setStatus, ctl.signal));
    } catch (e) {
      if (!ctl.signal.aborted) setError((e as Error).message);
    }
    setJoining(false);
  };

  // auto-join from an invite link (unless a password is needed)
  const autoRan = useRef(false);
  useEffect(() => {
    if (init.join && !init.join.pw && !autoRan.current) {
      autoRan.current = true;
      void doJoin();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const create = () => {
    const id = roomId.trim() || randomRoomId();
    onSession(createRoom({ id, mode, writeMode, password: password || undefined, local, relay }));
  };

  const startManual = async () => {
    setManualBusy(true);
    setManualErr("");
    setAnswer("");
    try {
      const d = await decodeCode(offer);
      if (d.kind !== "offer") throw new Error("That is not an invite code (expected SGO…O.)");
      const g = await createGuestHandshake(d.sdp, "manual");
      manualCancel.current = g.cancel;
      setAnswer(await encodeCode("answer", g.answer));
      const pipe = await g.pipe;
      onSession(joinWithPipe(pipe, "", manualPw || undefined));
    } catch (e) {
      setManualErr((e as Error).message || "Failed");
      setManualBusy(false);
    }
  };

  const caps = {
    rtc: typeof RTCPeerConnection !== "undefined",
    display: !!navigator.mediaDevices?.getDisplayMedia,
    secure: window.isSecureContext,
  };

  return (
    <div className="min-h-full bg-slate-950 text-slate-100 relative overflow-x-hidden">
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_80%_50%_at_50%_-10%,rgba(124,58,237,0.28),transparent),radial-gradient(ellipse_50%_40%_at_90%_30%,rgba(236,72,153,0.10),transparent)]" />
      <div className="relative max-w-6xl mx-auto px-4 sm:px-6 py-6 sm:py-10">
        <header className="flex items-center justify-between mb-8 sm:mb-12">
          <div className="flex items-center gap-3">
            <div className="h-10 w-10 rounded-xl bg-gradient-to-br from-violet-500 to-fuchsia-500 grid place-items-center shadow-lg shadow-violet-900/40">
              <MonitorUp size={20} />
            </div>
            <div>
              <div className="font-bold text-lg leading-tight tracking-tight">Xingyi 星驿</div>
              <div className="text-xs text-slate-400">
                screen sharing · pair programming · 100% in your browser
                <span
                  className="ml-2 rounded bg-slate-800/80 px-1.5 py-0.5 font-mono text-[10px] text-slate-400 align-middle"
                  title="页面版本 / page build: 两台电脑必须显示同一个数字 (both PCs must show the same number)"
                >
                  build {BUILD}
                </span>
              </div>
            </div>
          </div>
          <div className="flex items-center gap-2">
            <Button variant="primary" onClick={() => setShowGuide(true)}>
              <BookOpen size={15} /> <span className="hidden sm:inline">部署 &amp; 使用向导</span>
            </Button>
            <Button onClick={() => setShowSettings(true)}>
              <SettingsIcon size={15} /> <span className="hidden sm:inline">Settings</span>
            </Button>
          </div>
        </header>

        <section className="mb-8 sm:mb-10 max-w-3xl">
          <h1 className="text-3xl sm:text-5xl font-extrabold tracking-tight leading-[1.08]">
            Share your screen.
            <br />
            <span className="bg-gradient-to-r from-violet-400 to-fuchsia-400 bg-clip-text text-transparent">Code together.</span>
          </h1>
          <p className="mt-4 text-slate-400 text-base sm:text-lg leading-relaxed">
            A browser-native re-implementation of the <span className="text-slate-200">Screego</span> signalling server plus a real-time multi-language workspace. Send a link — your guest sees your
            screen over WebRTC and edits <Chips /> with you.
          </p>
        </section>

        <div className="mb-6 max-w-3xl empty:hidden">
          <ReachNotice onGuide={() => setShowGuide(true)} />
        </div>

        {(!caps.rtc || !caps.secure) && (
          <div className="mb-6 flex gap-2.5 rounded-xl border border-amber-500/30 bg-amber-500/10 p-3 text-sm text-amber-200">
            <AlertTriangle size={18} className="shrink-0 mt-0.5" />
            <div>
              {!caps.rtc && <div>This browser has no WebRTC support — sharing will not work.</div>}
              {!caps.secure && <div>Screen capture needs a secure context (https:// or localhost). You can still view and edit.</div>}
            </div>
          </div>
        )}

        <div className="grid gap-5 md:grid-cols-2 mb-5">
          {/* SLAVE */}
          <div className="rounded-2xl border border-emerald-500/30 bg-slate-900/70 backdrop-blur p-5 sm:p-6 space-y-3">
            <div className="flex items-center gap-2">
              <Terminal size={18} className="text-emerald-400" />
              <h2 className="font-semibold text-lg">从机 · 运行指令得到密码</h2>
              <Badge className="ml-auto">Slave</Badge>
            </div>
            <p className="text-xs text-slate-400 leading-relaxed">
              在<b className="text-slate-200">被查看的那台电脑</b>上运行 <code className="text-emerald-300">/pair</code>:选择要共享的屏幕后,页面顶部立刻出现一个配对密码,复制到主机即可。无需 PowerShell、无需安装任何东西。
            </p>
            <div className="rounded-lg bg-slate-950 border border-slate-700 p-2.5 font-mono text-xs space-y-1 min-h-[52px]">
              {cmdLog.length === 0 && <div className="text-slate-600">输入 /help 查看指令 · 默认 /pair</div>}
              {cmdLog.map((l, i) => (
                <div key={i} className={l.k === "in" ? "text-slate-300" : l.k === "err" ? "text-rose-300" : "text-emerald-300"}>
                  {l.k === "in" ? "› " : "  "}
                  {l.t}
                </div>
              ))}
            </div>
            <div className="flex gap-2">
              <input
                className={cn(inputCls, "font-mono")}
                value={cmd}
                onChange={(e) => setCmd(e.target.value)}
                onKeyDown={(e) => e.key === "Enter" && runCmd()}
                spellCheck={false}
                autoCapitalize="off"
                placeholder="/pair"
              />
              <Button variant="success" onClick={runCmd}>
                运行
              </Button>
            </div>
          </div>

          {/* HOST */}
          <div className="rounded-2xl border border-violet-500/30 bg-slate-900/70 backdrop-blur p-5 sm:p-6 space-y-3">
            <div className="flex items-center gap-2">
              <MonitorUp size={18} className="text-violet-400" />
              <h2 className="font-semibold text-lg">主机 · 粘贴密码看屏幕</h2>
              <Badge className="ml-auto">Host</Badge>
            </div>
            <p className="text-xs text-slate-400 leading-relaxed">
              把从机给出的密码粘贴到这里,从机的屏幕就会出现在主机的屏幕墙里。<b className="text-slate-200">可一次粘贴多个密码</b>(空格、逗号或换行分隔),也可以进入后继续添加。
            </p>
            <textarea
              rows={2}
              value={hostText}
              onChange={(e) => {
                setHostText(e.target.value);
                setHostErr("");
              }}
              onKeyDown={(e) => {
                if (e.key === "Enter" && !e.shiftKey) {
                  e.preventDefault();
                  openWall();
                }
              }}
              placeholder="px-xxxx-xxxx-xxxx-xxxx"
              spellCheck={false}
              className="w-full rounded-lg bg-slate-950 border border-slate-700 p-2 text-sm font-mono outline-none focus:border-violet-500"
            />
            {hostErr && <p className="text-xs text-rose-300">{hostErr}</p>}
            <div className="flex gap-2">
              <Button variant="primary" className="flex-1 justify-center" onClick={openWall}>
                连接从机,显示屏幕
              </Button>
              <Button onClick={() => onWall([], true)} title="在本页创建一台模拟从机(模拟浏览器),单机即可测试完整流程">
                <Wand2 size={15} /> 浏览器模拟器
              </Button>
            </div>
          </div>
        </div>

        <div className="grid gap-5 lg:grid-cols-5">
          {/* CREATE */}
          <div className="lg:col-span-3 rounded-2xl border border-slate-800 bg-slate-900/70 backdrop-blur p-5 sm:p-6 space-y-5">
            <div className="flex items-center gap-2">
              <Plus size={18} className="text-violet-400" />
              <h2 className="font-semibold text-lg">Create a room</h2>
              <Badge className="ml-auto">you are the server</Badge>
            </div>
            <div className="grid sm:grid-cols-2 gap-4">
              <Field label="Your name">
                <input className={inputCls} value={settings.name} maxLength={32} onChange={(e) => setSettings({ name: e.target.value })} />
              </Field>
              <Field label="Room code">
                <div className="flex gap-2">
                  <input className={cn(inputCls, "font-mono")} value={roomId} onChange={(e) => setRoomId(e.target.value.replace(/[^\w-]/g, ""))} maxLength={40} />
                  <Button size="icon" className="h-9 w-9" title="Generate" onClick={() => setRoomId(randomRoomId())}>
                    <Dices size={15} />
                  </Button>
                </div>
              </Field>
            </div>

            <div>
              <div className="text-xs font-medium text-slate-400 mb-1.5">Connection mode</div>
              <div className="grid sm:grid-cols-3 gap-2">
                {MODES.map((m) => (
                  <button
                    key={m.id}
                    onClick={() => setMode(m.id)}
                    className={cn("text-left rounded-xl border p-3 transition-colors", mode === m.id ? "border-violet-500 bg-violet-500/10" : "border-slate-700 hover:border-slate-600 bg-slate-950/40")}
                  >
                    <div className="flex items-center gap-2 text-sm font-semibold">
                      <m.icon size={15} className={mode === m.id ? "text-violet-300" : "text-slate-500"} /> {m.title}
                    </div>
                    <div className="text-[11px] text-slate-500 mt-1 leading-snug">{m.desc}</div>
                  </button>
                ))}
              </div>
            </div>

            <div className="grid sm:grid-cols-2 gap-x-6 gap-y-3">
              <Field label="Password (optional)">
                <div className="relative">
                  <Lock size={13} className="absolute left-3 top-3 text-slate-600" />
                  <input className={cn(inputCls, "pl-8")} type="password" value={password} onChange={(e) => setPassword(e.target.value)} placeholder="no password" />
                </div>
              </Field>
              <div className="space-y-2.5 sm:pt-5">
                <Toggle checked={writeMode === "selected"} onChange={(v) => setWriteMode(v ? "selected" : "everyone")} label="Guests join view-only" />
                <Toggle checked={relay} onChange={setRelay} label={<span>Online invites <span className="text-slate-500 text-xs">(relay)</span></span>} />
                <Toggle checked={local} onChange={setLocal} label={<span>Same-browser tabs</span>} />
              </div>
            </div>

            <Button variant="primary" size="md" className="w-full h-11 text-base justify-center" onClick={create}>
              <Sparkles size={16} /> Create room &amp; start
            </Button>
          </div>

          {/* JOIN */}
          <div className="lg:col-span-2 space-y-5">
            <div className="rounded-2xl border border-slate-800 bg-slate-900/70 backdrop-blur p-5 sm:p-6 space-y-4">
              <div className="flex items-center gap-2">
                <Users size={18} className="text-emerald-400" />
                <h2 className="font-semibold text-lg">Join a room</h2>
              </div>
              <Field label="Room code">
                <input className={cn(inputCls, "font-mono")} value={code} onChange={(e) => setCode(e.target.value.trim())} placeholder="e.g. cedar-lunar-4k7" disabled={joining} onKeyDown={(e) => e.key === "Enter" && doJoin()} />
              </Field>
              <div className="grid grid-cols-2 gap-3">
                <Field label="Password">
                  <input className={inputCls} type="password" value={joinPw} onChange={(e) => setJoinPw(e.target.value)} placeholder={init.join?.pw ? "required" : "if any"} disabled={joining} />
                </Field>
                <Field label="Reach host via">
                  <select className={inputCls} value={transport} onChange={(e) => setTransport(e.target.value as "relay" | "local")} disabled={joining}>
                    <option value="relay">Internet</option>
                    <option value="local">This browser</option>
                  </select>
                </Field>
              </div>
              {joining ? (
                <div className="space-y-2">
                  <div className="flex items-center gap-2 text-sm text-slate-300">
                    <Loader2 size={15} className="animate-spin text-emerald-400" /> {status}
                  </div>
                  <Button className="w-full justify-center" onClick={() => abort.current?.abort()}>
                    <X size={14} /> Cancel
                  </Button>
                </div>
              ) : (
                <Button variant="success" className="w-full h-10 justify-center" onClick={doJoin} disabled={!code.trim()}>
                  Join room
                </Button>
              )}
              {error && <p className="text-sm text-rose-300 bg-rose-500/10 border border-rose-500/30 rounded-lg p-2.5">{error}</p>}
            </div>

            <div className="rounded-2xl border border-slate-800 bg-slate-900/70 backdrop-blur p-5 sm:p-6 space-y-3">
              <div className="flex items-center gap-2">
                <QrCode size={18} className="text-sky-400" />
                <h2 className="font-semibold">Join with an invite code</h2>
              </div>
              <p className="text-xs text-slate-500">Offline / firewalled? Paste the host’s code, send your answer code back. No broker involved.</p>
              <textarea
                rows={2}
                value={offer}
                onChange={(e) => setOffer(e.target.value)}
                placeholder="SGO1O.…"
                disabled={manualBusy}
                className="w-full rounded-lg bg-slate-950 border border-slate-700 p-2 text-xs font-mono outline-none focus:border-violet-500"
              />
              {!answer && (
                <div className="flex gap-2">
                  <input className={inputCls} type="password" value={manualPw} onChange={(e) => setManualPw(e.target.value)} placeholder="password (if any)" />
                  <Button onClick={startManual} disabled={manualBusy || !offer.trim()}>
                    {manualBusy ? <Loader2 size={14} className="animate-spin" /> : null} Create answer
                  </Button>
                </div>
              )}
              {answer && (
                <div className="space-y-2">
                  <div className="text-xs text-slate-400">Send this answer code to the host, then wait for the connection:</div>
                  <div className="flex gap-2">
                    <input readOnly value={answer} onFocus={(e) => e.currentTarget.select()} className={cn(inputCls, "font-mono text-xs")} />
                    <Button
                      onClick={() => {
                        copyText(answer);
                        setCopied(true);
                        setTimeout(() => setCopied(false), 1500);
                      }}
                    >
                      {copied ? <Check size={14} className="text-emerald-400" /> : <Copy size={14} />}
                    </Button>
                  </div>
                  <div className="flex items-center gap-2 text-sm text-slate-300">
                    <Loader2 size={14} className="animate-spin text-sky-400" /> Waiting for the host…
                    <Button
                      size="sm"
                      variant="ghost"
                      onClick={() => {
                        manualCancel.current?.();
                        setAnswer("");
                        setManualBusy(false);
                      }}
                    >
                      Cancel
                    </Button>
                  </div>
                </div>
              )}
              {manualErr && <p className="text-sm text-rose-300">{manualErr}</p>}
            </div>
          </div>
        </div>

        {/* how it works */}
        <section className="mt-12 grid gap-4 sm:grid-cols-3">
          {[
            { icon: Server, t: "Your tab is the server", d: "The Go server's rooms, users and P2P sessions (hostsession → hostoffer → clientanswer → ICE) run in the owner's browser." },
            { icon: Cloud, t: "Serverless rendezvous", d: "Guests find you by room code over public MQTT brokers and ntfy (port 443), BroadcastChannel (same browser) or copy-paste codes. Nothing is installed on a server: this page is one static HTML file you can host anywhere. Media & code flow peer-to-peer." },
            { icon: Braces, t: "Operational Transform", d: "Concurrent edits converge through an OT engine with the owner as authority — plus live cursors, shared run output and chat." },
          ].map((x) => (
            <div key={x.t} className="rounded-xl border border-slate-800/80 bg-slate-900/40 p-4">
              <x.icon size={18} className="text-violet-400 mb-2" />
              <div className="font-semibold text-sm">{x.t}</div>
              <p className="text-xs text-slate-400 mt-1 leading-relaxed">{x.d}</p>
            </div>
          ))}
        </section>
        <p className="mt-6 text-center text-xs text-slate-600 flex items-center justify-center gap-1.5">
          <Radio size={11} /> Based on the protocol of github.com/screego/server — no backend, nothing is uploaded to a server we control.
        </p>
      </div>
      {showSettings && <SettingsDialog onClose={() => setShowSettings(false)} />}
      {showGuide && <GuideDialog onClose={closeGuide} />}
    </div>
  );
}

function Chips() {
  const items: [string, string][] = [
    ["C", "#60a5fa"],
    ["C++", "#818cf8"],
    ["Rust", "#fb923c"],
    ["Python", "#facc15"],
    ["CUDA", "#4ade80"],
    ["JS/TS", "#38bdf8"],
  ];
  return (
    <span className="inline-flex flex-wrap gap-1 align-middle">
      {items.map(([n, c]) => (
        <span key={n} className="px-1.5 py-0.5 rounded text-[11px] font-bold text-slate-950" style={{ background: c }}>
          {n}
        </span>
      ))}
    </span>
  );
}
