import { Bot, Eraser, Loader2, Mic, Send, Settings2, ShieldAlert, Square, Terminal, Unplug, X } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";
import { deck, parseBridge, setBridge } from "../lib/deck";
import type { AgentEntry } from "../lib/protocol";
import type { Session } from "../lib/session";
import { useStore } from "../lib/store";
import { defaultLang, resolveEngine, startVoice, type VoiceEngine, type VoiceRun } from "../lib/voice";
import { cn } from "../utils/cn";

const COLORS: Record<string, string> = {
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

const ls = (k: string, d: string) => {
  try {
    return localStorage.getItem(k) ?? d;
  } catch {
    return d;
  }
};
const lsSet = (k: string, v: string) => {
  try {
    localStorage.setItem(k, v);
  } catch {
    /* storage unavailable */
  }
};

type Phase = "idle" | "rec" | "busy";

/**
 * The whole right-hand column while somebody shares: one chat log with the computer-use agent.
 * Type + Enter, or press SPACE (empty box) to talk and SPACE again to send.
 */
export function AgentPanel({ session, active }: { session: Session; active: boolean }) {
  const { client } = session;
  const st = useStore(client.store);
  const bridge = useStore(deck);
  const owner = session.role === "owner";
  const cfg = st.agentCfg;
  const may = owner || (cfg.remote && cfg.remoteAllowed);
  const canSend = may && cfg.linked;

  const [text, setText] = useState("");
  const [phase, setPhase] = useState<Phase>("idle");
  const [interim, setInterim] = useState("");
  const [level, setLevel] = useState(0);
  const [pending, setPending] = useState<string | null>(null);
  const [cfgOpen, setCfgOpen] = useState(false);
  const [engine, setEngine] = useState<VoiceEngine>(() => (ls("xy.voice.engine", "auto") as VoiceEngine));
  const [lang, setLang] = useState(() => ls("xy.voice.lang", defaultLang()));
  const [connect, setConnect] = useState("");
  const run = useRef<VoiceRun | null>(null);
  const box = useRef<HTMLDivElement>(null);
  const stick = useRef(true);
  const inputRef = useRef<HTMLInputElement>(null);

  // keep the newest line in view unless the reader scrolled up
  useEffect(() => {
    const el = box.current;
    if (el && stick.current) el.scrollTop = el.scrollHeight;
  }, [st.agent.length, pending, interim]);

  const send = useCallback(
    (t: string) => {
      const v = t.trim();
      if (!v) return;
      client.agentCmd(v);
      setText("");
      setPending(null);
      stick.current = true;
    },
    [client],
  );

  // a recognised voice command is sent after a short grace period (cancel / edit in time)
  useEffect(() => {
    if (pending === null) return;
    const t = setTimeout(() => send(pending), 1600);
    return () => clearTimeout(t);
  }, [pending, send]);

  const stopVoice = useCallback(async () => {
    const r = run.current;
    if (!r) return;
    run.current = null;
    setPhase("busy");
    try {
      const t = await r.stop();
      if (!t) client.notify("没听清 / Nothing was recognised");
      else setPending(t);
    } catch (e) {
      client.notify((e as Error).message);
    } finally {
      setPhase("idle");
      setInterim("");
      setLevel(0);
    }
  }, [client]);

  const cancelVoice = useCallback(() => {
    run.current?.cancel();
    run.current = null;
    setPhase("idle");
    setInterim("");
    setLevel(0);
  }, []);

  const startMic = useCallback(async () => {
    if (!canSend) {
      client.notify(cfg.linked ? "The host has not allowed commands from room members." : "No agent is linked yet.");
      return;
    }
    setPending(null);
    setPhase("busy");
    try {
      run.current = await startVoice({ engine, lang, bridge, onInterim: setInterim, onLevel: setLevel });
      setPhase("rec");
    } catch (e) {
      setPhase("idle");
      client.notify((e as Error).message);
    }
  }, [bridge, canSend, cfg.linked, client, engine, lang]);

  const toggleVoice = useCallback(() => {
    if (phase === "rec") void stopVoice();
    else if (phase === "idle") void startMic();
  }, [phase, startMic, stopVoice]);

  // SPACE anywhere in the column (outside other editors) = voice; Esc cancels
  useEffect(() => {
    if (!active) return;
    const onKey = (e: KeyboardEvent) => {
      const el = e.target as HTMLElement | null;
      const typing = !!el && (el.isContentEditable || el.tagName === "TEXTAREA" || (el.tagName === "INPUT" && el !== inputRef.current) || el.tagName === "SELECT");
      if (typing || e.ctrlKey || e.metaKey || e.altKey || e.isComposing) return;
      if (e.key === "Escape") {
        if (phase === "rec") cancelVoice();
        else if (pending !== null) setPending(null);
        return;
      }
      if (e.key === " " || e.code === "Space") {
        if (el === inputRef.current && text.trim() && phase === "idle") return; // a normal space inside a typed command
        e.preventDefault();
        // a focused button would also "click" on the key-up of SPACE (e.g. Stop sharing): take the focus away first
        if (el && /^(BUTTON|A|SUMMARY)$/.test(el.tagName)) el.blur();
        toggleVoice();
      } else if (e.key === "Enter" && phase === "rec") {
        e.preventDefault();
        void stopVoice();
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [active, cancelVoice, pending, phase, stopVoice, text, toggleVoice]);

  useEffect(() => () => run.current?.cancel(), []);

  const doConnect = () => {
    const info = parseBridge(connect);
    if (!info) {
      client.notify("Paste the address printed by the PowerShell window (…#cu=17341.<token>).");
      return;
    }
    setBridge(info);
    setConnect("");
  };

  const status = cfg.linked ? (cfg.busy ? "执行中 · working" : "待命 · ready") : owner ? "未连接本机 CU · not linked" : "主机未连接 CU";
  const dot = cfg.linked ? (cfg.busy ? "bg-amber-400 animate-pulse" : "bg-emerald-400") : "bg-slate-600";
  const eng = resolveEngine(engine, bridge);

  return (
    <div className="h-full flex flex-col bg-slate-950 min-h-0">
      <div className="flex items-center gap-2 px-3 h-10 shrink-0 border-b border-slate-800">
        <Bot size={15} className="text-violet-300" />
        <span className="text-sm font-medium text-slate-100">Computer Use</span>
        <span className="flex items-center gap-1.5 text-[11px] text-slate-400 min-w-0">
          <span className={cn("h-2 w-2 rounded-full shrink-0", dot)} />
          <span className="truncate">{status}</span>
          {cfg.linked && cfg.machine && <span className="hidden xl:inline text-slate-600 truncate">· {cfg.machine}</span>}
        </span>
        <div className="flex-1" />
        {cfg.busy && may && (
          <button onClick={() => client.agentStop()} className="flex items-center gap-1 h-7 px-2 rounded-md bg-rose-500/15 text-rose-300 hover:bg-rose-500/25 text-xs" title="Stop the running task (takes effect at the next action)">
            <Square size={11} /> Stop
          </button>
        )}
        {owner && (
          <label className="flex items-center gap-1.5 text-[11px] text-slate-400 cursor-pointer select-none" title="Let people in this room give the agent commands (off = only you)">
            <input type="checkbox" className="accent-violet-500" checked={cfg.remote} disabled={!cfg.remoteAllowed} onChange={(e) => client.agentRemote(e.target.checked)} />
            <span className="hidden md:inline">允许成员指挥</span>
          </label>
        )}
        <button onClick={() => setCfgOpen((v) => !v)} className="h-7 w-7 grid place-items-center rounded-md text-slate-500 hover:text-slate-200 hover:bg-slate-800" title="Voice settings">
          <Settings2 size={14} />
        </button>
        {owner && (
          <button onClick={() => client.agentClear()} className="h-7 w-7 grid place-items-center rounded-md text-slate-500 hover:text-slate-200 hover:bg-slate-800" title="Clear the log">
            <Eraser size={14} />
          </button>
        )}
      </div>

      {cfgOpen && (
        <div className="px-3 py-2 border-b border-slate-800 bg-slate-900/60 flex flex-wrap items-center gap-3 text-xs text-slate-300">
          <label className="flex items-center gap-1.5">
            语音引擎
            <select
              className="bg-slate-950 border border-slate-700 rounded px-1.5 py-1"
              value={engine}
              onChange={(e) => {
                setEngine(e.target.value as VoiceEngine);
                lsSet("xy.voice.engine", e.target.value);
              }}
            >
              <option value="auto">auto</option>
              <option value="cu">本机 CU (Whisper/云)</option>
              <option value="browser">浏览器 SpeechRecognition</option>
            </select>
          </label>
          <label className="flex items-center gap-1.5">
            语言
            <select
              className="bg-slate-950 border border-slate-700 rounded px-1.5 py-1"
              value={lang}
              onChange={(e) => {
                setLang(e.target.value);
                lsSet("xy.voice.lang", e.target.value);
              }}
            >
              {[...new Set([lang, "zh-CN", "en-US", "ja-JP", "ko-KR"])].map((l) => (
                <option key={l}>{l}</option>
              ))}
            </select>
          </label>
          <span className="text-slate-500">当前: {eng === "cu" ? "本机 CU 引擎" : "浏览器引擎"}</span>
          {owner && bridge && (
            <button className="flex items-center gap-1 text-slate-400 hover:text-rose-300" onClick={() => setBridge(null)}>
              <Unplug size={12} /> 断开本机 CU
            </button>
          )}
        </div>
      )}

      <div
        ref={box}
        onScroll={(e) => {
          const el = e.currentTarget;
          stick.current = el.scrollHeight - el.scrollTop - el.clientHeight < 60;
        }}
        className="flex-1 min-h-0 overflow-y-auto px-3 py-3 space-y-1.5"
      >
        {!cfg.linked && owner && (
          <div className="rounded-xl border border-violet-500/30 bg-violet-500/5 p-3 text-xs text-slate-300 space-y-2">
            <div className="flex items-center gap-2 text-violet-200 font-medium">
              <Terminal size={14} /> 连接本机 Computer Use
            </div>
            <p className="text-slate-400 leading-relaxed">
              在这台电脑的 <b>PowerShell 7</b> 里粘贴 CU 44.0 安装块并回车，它会自动打开本页并连接。若是手动打开的本页，请把 PowerShell 里打印的 <code className="text-violet-300">cu=…</code> 地址粘贴到这里：
            </p>
            <div className="flex gap-2">
              <input value={connect} onChange={(e) => setConnect(e.target.value)} onKeyDown={(e) => e.key === "Enter" && doConnect()} placeholder="http://127.0.0.1:17341/#cu=17341.xxxxxxxx…" className="flex-1 min-w-0 h-8 rounded-md bg-slate-900 border border-slate-700 px-2 text-xs font-mono outline-none focus:border-violet-500" />
              <button onClick={doConnect} className="h-8 px-3 rounded-md bg-violet-600 hover:bg-violet-500 text-white text-xs">
                连接
              </button>
            </div>
          </div>
        )}
        {!cfg.linked && !owner && (
          <div className="rounded-xl border border-slate-800 bg-slate-900/50 p-3 text-xs text-slate-400">主机还没有连接 Computer Use。连接后，这里会显示它的全部工作记录。</div>
        )}
        {cfg.linked && !cfg.remote && !owner && (
          <div className="rounded-xl border border-amber-500/20 bg-amber-500/5 p-3 text-xs text-amber-200/80 flex gap-2">
            <ShieldAlert size={14} className="shrink-0 mt-0.5" /> 你可以观看，但只有主机授权（“允许成员指挥”）后才能下达命令。
          </div>
        )}
        {cfg.linked && !cfg.key && owner && (
          <div className="rounded-xl border border-amber-500/30 bg-amber-500/5 p-3 text-xs text-amber-200">首次使用：请在 PowerShell 窗口里输入一次 DeepSeek API key，之后会记住。</div>
        )}
        {st.agent.length === 0 && cfg.linked && (
          <div className="text-xs text-slate-500 leading-relaxed pt-2">
            在下面输入任务，或在输入框为空时按 <kbd className="px-1.5 py-0.5 rounded bg-slate-800 text-slate-300">空格</kbd> 开始说话，再按一次空格发送。执行时，主机上的共享界面会自动最小化，结束后恢复。
          </div>
        )}
        {st.agent.map((e) => (
          <Line key={e.id} e={e} />
        ))}
        {pending !== null && (
          <div className="rounded-lg border border-violet-500/40 bg-violet-500/10 p-2.5 text-sm text-slate-100">
            <div className="text-[11px] text-violet-300 mb-1">即将发送 · sending…（Esc 取消）</div>
            <div className="break-words">{pending}</div>
            <div className="flex gap-2 mt-2">
              <button onClick={() => send(pending)} className="h-7 px-2.5 rounded-md bg-violet-600 hover:bg-violet-500 text-xs text-white">
                立即发送
              </button>
              <button
                onClick={() => {
                  setText(pending);
                  setPending(null);
                  inputRef.current?.focus();
                }}
                className="h-7 px-2.5 rounded-md bg-slate-800 hover:bg-slate-700 text-xs"
              >
                编辑
              </button>
              <button onClick={() => setPending(null)} className="h-7 px-2.5 rounded-md bg-slate-800 hover:bg-slate-700 text-xs">
                取消
              </button>
            </div>
          </div>
        )}
      </div>

      {phase === "rec" && (
        <div className="px-3 py-2 border-t border-rose-500/30 bg-rose-500/10 text-xs text-rose-200 flex items-center gap-3">
          <span className="h-2.5 w-2.5 rounded-full bg-rose-500 animate-pulse" />
          <span className="shrink-0">录音中 · 再按空格发送，Esc 取消</span>
          <span className="flex-1 h-1.5 rounded bg-rose-950 overflow-hidden">
            <span className="block h-full bg-rose-400 transition-[width] duration-75" style={{ width: `${Math.round(level * 100)}%` }} />
          </span>
          {interim && <span className="truncate max-w-[45%] text-rose-100/80">{interim}</span>}
        </div>
      )}

      <form
        className="p-2.5 border-t border-slate-800 flex items-center gap-2 shrink-0"
        onSubmit={(e) => {
          e.preventDefault();
          if (phase === "rec") void stopVoice();
          else if (canSend) send(text);
        }}
      >
        <button
          type="button"
          onClick={toggleVoice}
          disabled={phase === "busy" || !canSend}
          className={cn("h-9 w-9 shrink-0 grid place-items-center rounded-lg border disabled:opacity-40", phase === "rec" ? "bg-rose-500 border-rose-400 text-white" : "bg-slate-900 border-slate-700 text-slate-300 hover:text-white hover:border-slate-500")}
          title="Voice (SPACE)"
        >
          {phase === "busy" ? <Loader2 size={16} className="animate-spin" /> : <Mic size={16} />}
        </button>
        <input
          ref={inputRef}
          value={text}
          onChange={(e) => setText(e.target.value)}
          disabled={!canSend}
          placeholder={canSend ? "给电脑下达任务… 例如：打开记事本写一首诗   (空格 = 语音)" : cfg.linked ? "等待主机授权指挥…" : "等待连接本机 Computer Use…"}
          className="flex-1 min-w-0 h-9 rounded-lg bg-slate-900 border border-slate-700 px-3 text-sm outline-none focus:border-violet-500 disabled:opacity-50"
        />
        <button type="submit" disabled={!canSend || (!text.trim() && phase !== "rec")} className="h-9 w-9 shrink-0 grid place-items-center rounded-lg bg-violet-600 hover:bg-violet-500 text-white disabled:opacity-40" title="Send (Enter)">
          <Send size={15} />
        </button>
        {pending !== null && (
          <button type="button" onClick={() => setPending(null)} className="h-9 w-9 shrink-0 grid place-items-center rounded-lg bg-slate-800 text-slate-300" title="Cancel">
            <X size={15} />
          </button>
        )}
      </form>
    </div>
  );
}

function Line({ e }: { e: AgentEntry }) {
  if (e.k === "user") {
    return (
      <div className="flex flex-col items-end">
        {e.byName && (
          <span className="text-[10px] mb-0.5" style={{ color: e.color }}>
            {e.byName}
          </span>
        )}
        <div className="max-w-[92%] rounded-2xl rounded-br-md bg-violet-600/90 px-3 py-2 text-sm text-white break-words whitespace-pre-wrap">{e.t}</div>
      </div>
    );
  }
  if (e.k === "task") {
    const label = { start: "▶ 开始执行", done: "✓ 完成", stopped: "■ 已停止", error: "✕ 出错", queued: "⏳ 排队" }[e.state ?? "start"];
    const tone = e.state === "done" ? "text-emerald-300 bg-emerald-500/10" : e.state === "error" ? "text-rose-300 bg-rose-500/10" : e.state === "stopped" ? "text-amber-300 bg-amber-500/10" : "text-cyan-300 bg-cyan-500/10";
    return (
      <div className={cn("rounded-md px-2.5 py-1 text-xs flex gap-2", tone)}>
        <span className="shrink-0">{label}</span>
        <span className="truncate text-slate-300/80">{e.t}</span>
      </div>
    );
  }
  if (e.k === "sys") return <div className={cn("text-center text-[11px] py-1", e.state === "error" ? "text-rose-300" : "text-amber-300/80")}>{e.t}</div>;
  return <div className={cn("font-mono text-[12px] leading-snug whitespace-pre-wrap break-words", COLORS[e.c ?? "Gray"] ?? "text-slate-300")}>{e.t}</div>;
}
