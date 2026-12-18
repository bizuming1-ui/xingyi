import { ArrowLeft, ClipboardPaste, Loader2, Maximize2, Minimize2, MonitorOff, MonitorUp, Plus, RefreshCw, Trash2, X } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { maskCode } from "../lib/pair";
import { useStore } from "../lib/store";
import { wall, type WallEntry } from "../lib/wall";
import { cn } from "../utils/cn";
import { Button, inputCls } from "./ui";
import { Stage } from "./Stage";

const DOT: Record<WallEntry["phase"], string> = {
  live: "bg-emerald-400",
  waiting: "bg-amber-400",
  connecting: "bg-sky-400 animate-pulse",
  retrying: "bg-rose-400 animate-pulse",
};
const LABEL: Record<WallEntry["phase"], string> = { live: "直播中", waiting: "等待共享", connecting: "连接中", retrying: "重试中" };

const noShare = () => undefined;

function WallTile({ e, focused, onFocus }: { e: WallEntry; focused: boolean; onFocus: () => void }) {
  return (
    <div className="min-h-0 min-w-0 flex flex-col rounded-xl border border-slate-800 bg-slate-900/60 overflow-hidden" data-room={e.room} data-phase={e.phase}>
      <div className="flex items-center gap-2 px-2.5 h-9 shrink-0 border-b border-slate-800 bg-slate-950/60">
        <span className={cn("h-2.5 w-2.5 rounded-full shrink-0", DOT[e.phase])} />
        <span className="text-sm font-medium truncate">{e.name || "从机"}</span>
        <span className="text-[11px] font-mono text-slate-500 truncate hidden sm:inline">{maskCode(e.code)}</span>
        <span className="text-[11px] text-slate-400 ml-auto shrink-0">{LABEL[e.phase]}</span>
        <Button variant="ghost" size="icon" className="h-7 w-7" title={focused ? "返回网格" : "放大这一台"} onClick={onFocus}>
          {focused ? <Minimize2 size={14} /> : <Maximize2 size={14} />}
        </Button>
        <Button variant="ghost" size="icon" className="h-7 w-7" title="立即重连" onClick={() => wall.retry(e.room)}>
          <RefreshCw size={14} />
        </Button>
        <Button variant="ghost" size="icon" className="h-7 w-7" title="移除这台从机" onClick={() => wall.remove(e.room)}>
          <X size={14} className="text-rose-400" />
        </Button>
      </div>
      <div className="flex-1 min-h-0 bg-black/40">
        {e.phase === "live" && e.session ? (
          <Stage client={e.session.client} onShare={noShare} />
        ) : (
          <div className="h-full grid place-items-center p-4 text-center">
            <div className="max-w-xs space-y-2">
              {e.phase === "waiting" ? <MonitorOff className="mx-auto text-amber-300" /> : <Loader2 className="mx-auto animate-spin text-sky-300" />}
              <div className="text-sm text-slate-300">{e.note}</div>
              {e.tries >= 3 && (
                <Button size="sm" onClick={() => wall.remove(e.room)}>
                  <Trash2 size={13} /> 配对码不对?移除
                </Button>
              )}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}

/** columns for n tiles: 1 → 1, 2 → 2, 3-4 → 2, 5-9 → 3, more → 4 */
const colsFor = (n: number) => (n <= 1 ? 1 : n <= 4 ? 2 : n <= 9 ? 3 : 4);

export function Wall({ onBack, initialText, restore = true }: { onBack?: () => void; initialText?: string; restore?: boolean }) {
  const entries = useStore(wall.entries);
  const [text, setText] = useState("");
  const [msg, setMsg] = useState<{ ok: boolean; t: string } | null>(null);
  const [focus, setFocus] = useState<string | null>(null);
  const input = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (restore) wall.start();
    if (initialText) submit(initialText);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  function submit(raw: string) {
    const r = wall.addText(raw);
    if (!r.found) setMsg({ ok: false, t: "没有找到配对码。配对码长这样:XY-K7M2-9QDA-X4PT-HW3C(在从机网页运行 share 得到)。" });
    else if (r.added.length) setMsg({ ok: true, t: `已添加 ${r.added.length} 台从机${r.known.length ? `(另有 ${r.known.length} 台已在墙上)` : ""},正在连接…` });
    else setMsg({ ok: true, t: "这台从机已经在屏幕墙上了。" });
    if (r.added.length) setText("");
  }

  const paste = async () => {
    try {
      const t = await navigator.clipboard.readText();
      if (t) submit(t);
      else setMsg({ ok: false, t: "剪贴板是空的。" });
    } catch {
      setMsg({ ok: false, t: "浏览器不允许读取剪贴板,请点输入框后按 Ctrl+V 粘贴。" });
      input.current?.focus();
    }
  };

  const focused = focus && entries.find((e) => e.room === focus) ? focus : null;
  const shown = focused ? entries.filter((e) => e.room === focused) : entries;
  const cols = colsFor(shown.length);
  const rows = Math.ceil(shown.length / cols);
  const live = entries.filter((e) => e.phase === "live").length;

  return (
    <div className="flex flex-col bg-slate-950 text-slate-100 h-full">
      <header className="shrink-0 flex flex-wrap items-center gap-2 px-3 py-2 border-b border-slate-800">
        {onBack && (
          <Button variant="ghost" size="icon" onClick={onBack} title="返回">
            <ArrowLeft size={16} />
          </Button>
        )}
        <div className="h-8 w-8 rounded-lg bg-gradient-to-br from-violet-500 to-fuchsia-500 grid place-items-center">
          <MonitorUp size={16} />
        </div>
        <div className="mr-2">
          <div className="font-bold text-sm leading-tight">主机 · 屏幕墙</div>
          <div className="text-[11px] text-slate-400">
            {entries.length ? `${live}/${entries.length} 台从机直播中` : "粘贴从机的配对码"}
          </div>
        </div>
        <div className="flex flex-1 min-w-[260px] gap-2 max-w-2xl">
          <input
            ref={input}
            className={cn(inputCls, "font-mono")}
            value={text}
            placeholder="粘贴配对码,如 XY-K7M2-9QDA-X4PT-HW3C(可一次粘贴多个)"
            onChange={(e) => setText(e.target.value)}
            onPaste={(e) => {
              const t = e.clipboardData.getData("text");
              if (t && /X[YS]/i.test(t)) {
                e.preventDefault();
                submit(t);
              }
            }}
            onKeyDown={(e) => e.key === "Enter" && submit(text)}
            data-testid="wall-input"
          />
          <Button variant="primary" onClick={() => submit(text)} data-testid="wall-add">
            <Plus size={15} /> 连接
          </Button>
          <Button onClick={paste} title="从剪贴板粘贴并连接">
            <ClipboardPaste size={15} />
          </Button>
        </div>
        {entries.length > 0 && (
          <Button variant="ghost" size="sm" onClick={() => confirm("移除屏幕墙上的所有从机?") && wall.removeAll()}>
            <Trash2 size={13} /> 全部移除
          </Button>
        )}
      </header>

      {msg && <div className={cn("shrink-0 px-4 py-1.5 text-xs", msg.ok ? "bg-emerald-500/10 text-emerald-200" : "bg-rose-500/10 text-rose-200")}>{msg.t}</div>}

      {entries.length > 1 && (
        <div className="shrink-0 flex gap-1.5 px-3 py-1.5 overflow-x-auto border-b border-slate-800">
          <button onClick={() => setFocus(null)} className={cn("rounded-md px-2.5 h-7 text-xs shrink-0", !focused ? "bg-slate-700 text-white" : "bg-slate-900 text-slate-400 hover:text-slate-200")}>
            全部 · 网格
          </button>
          {entries.map((e) => (
            <button
              key={e.room}
              onClick={() => setFocus(e.room)}
              className={cn("flex items-center gap-1.5 rounded-md px-2.5 h-7 text-xs shrink-0", focused === e.room ? "bg-slate-700 text-white" : "bg-slate-900 text-slate-400 hover:text-slate-200")}
            >
              <span className={cn("h-2 w-2 rounded-full", DOT[e.phase])} /> {e.name || maskCode(e.code).slice(-9)}
            </button>
          ))}
        </div>
      )}

      <div className="flex-1 min-h-0 overflow-auto p-2">
        {entries.length === 0 ? (
          <div className="h-full grid place-items-center">
            <div className="max-w-md text-center space-y-3 text-slate-400 text-sm">
              <div className="mx-auto h-14 w-14 rounded-2xl bg-violet-600/15 border border-violet-500/30 grid place-items-center">
                <MonitorUp className="text-violet-300" />
              </div>
              <div className="text-slate-200 text-base font-semibold">屏幕墙是空的</div>
              <p>在每台从机的网页里运行 <code className="text-emerald-300">share</code>,把得到的配对码粘贴到上面的输入框。可以连接任意多台从机,它们会同时显示在这里。</p>
            </div>
          </div>
        ) : (
          <div
            className="h-full grid gap-2"
            style={{
              gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))`,
              gridTemplateRows: `repeat(${rows}, minmax(${focused ? 320 : 230}px, 1fr))`,
            }}
          >
            {shown.map((e) => (
              <WallTile key={e.room} e={e} focused={!!focused} onFocus={() => setFocus(focused ? null : e.room)} />
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
