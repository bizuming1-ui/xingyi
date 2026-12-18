import { ArrowLeft, Check, Copy, Link2, MonitorUp, Power, RefreshCw, Terminal, Users, Wand2 } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { maskCode, wallLink } from "../lib/pair";
import { siteBase } from "../lib/session";
import { slave as getSlave, type ShareSource, type SlaveLink } from "../lib/slave";
import { useStore } from "../lib/store";
import { cn } from "../utils/cn";
import { Badge, Button, copyText } from "./ui";

interface Line {
  k: "in" | "out" | "ok" | "err";
  t: string;
}

const HELP = [
  "share            生成配对码并开始共享屏幕(浏览器会弹出“选择要共享的屏幕”,选一块点“共享”)",
  "sim              和 share 一样,但共享一块模拟桌面(不需要权限,用于测试)",
  "code             再显示一次配对码         copy   复制配对码        link   复制主机链接",
  "stop             停止共享并关闭房间(配对码保留,再运行 share 沿用同一个码)",
  "renew            作废当前配对码(已连接的主机会被断开),下次 share 生成新码",
  "name <名字>      给这台从机起名,主机屏幕墙上会显示",
  "status           查看当前状态          clear   清屏          help   帮助",
];

const PHASE: Record<string, { label: string; cls: string }> = {
  idle: { label: "未共享", cls: "bg-slate-800 text-slate-300" },
  starting: { label: "启动中…", cls: "bg-amber-500/20 text-amber-200" },
  live: { label: "共享中", cls: "bg-emerald-500/20 text-emerald-200" },
  paused: { label: "已暂停 · 再运行 share 继续", cls: "bg-amber-500/20 text-amber-200" },
  error: { label: "出错", cls: "bg-rose-500/20 text-rose-200" },
};

export function SlaveConsole({ onBack, onWall, link }: { onBack: () => void; onWall: () => void; link?: SlaveLink }) {
  const slave = link ?? getSlave();
  const st = useStore(slave.state);
  const [lines, setLines] = useState<Line[]>([
    { k: "out", t: "Xingyi 从机控制台 — 输入 share 回车,即可得到配对码并共享本机屏幕。输入 help 查看全部指令。" },
  ]);
  const [input, setInput] = useState("");
  const [copied, setCopied] = useState("");
  const hist = useRef<string[]>([]);
  const hpos = useRef(-1);
  const logEnd = useRef<HTMLDivElement>(null);
  const prevPhase = useRef(st.phase);

  const say = (k: Line["k"], t: string) => setLines((l) => [...l.slice(-200), { k, t }]);

  useEffect(() => {
    logEnd.current?.scrollIntoView({ block: "end" });
  }, [lines]);

  // phase changes that did not come from a command (screen sharing ended from the browser bar, room closed …)
  useEffect(() => {
    if (prevPhase.current === "live" && st.phase === "paused") say("err", "屏幕共享已结束(你在浏览器里点了“停止共享”)。再运行 share 即可继续,配对码不变。");
    prevPhase.current = st.phase;
  }, [st.phase]);

  const flash = (what: string) => {
    setCopied(what);
    setTimeout(() => setCopied((c) => (c === what ? "" : c)), 1500);
  };

  const showCode = (code: string) => {
    say("ok", `配对码:${code}`);
    say("out", "把它复制到【主机】网页的“屏幕墙”里,几秒后就能看到这台电脑的屏幕。");
  };

  const doShare = (source: ShareSource) => {
    // no await before this call: the browser needs the click / Enter key as the user gesture for the screen picker
    say("out", source === "sim" ? "正在启动模拟桌面…" : "正在生成配对码,并请求屏幕共享权限…");
    slave
      .share(source)
      .then((code) => {
        showCode(code);
        if (source === "screen") say("out", "共享已开始。请保持本网页(标签页)打开;你可以切换到别的窗口工作。");
      })
      .catch((e: Error) => say("err", e.message));
  };

  const run = (raw: string) => {
    const text = raw.trim();
    if (!text) return;
    say("in", text);
    hist.current.unshift(text);
    hpos.current = -1;
    const [cmd, ...rest] = text.replace(/^\//, "").split(/\s+/);
    const arg = rest.join(" ");
    switch (cmd.toLowerCase()) {
      case "share":
      case "start":
      case "共享":
        return doShare("screen");
      case "sim":
        return doShare("sim");
      case "code":
      case "密码": {
        const c = slave.state.get().code;
        return c ? showCode(c) : say("err", "还没有配对码,先运行 share。");
      }
      case "copy": {
        const c = slave.state.get().code;
        if (!c) return say("err", "还没有配对码,先运行 share。");
        void copyText(c);
        flash("code");
        return say("ok", "配对码已复制。");
      }
      case "link": {
        const c = slave.state.get().code;
        if (!c) return say("err", "还没有配对码,先运行 share。");
        void copyText(wallLink(siteBase(), c));
        flash("link");
        return say("ok", "主机链接已复制:在主机浏览器打开它,就会自动把这台从机加入屏幕墙。");
      }
      case "stop":
        slave.stop();
        return say("ok", "已停止共享。配对码仍然保留,再运行 share 会沿用同一个码。");
      case "renew":
        slave.renew();
        return say("ok", "旧配对码已作废。下次 share 会生成新的配对码。");
      case "name":
        if (!arg) return say("out", `当前名字:${slave.name}`);
        slave.setName(arg);
        return say("ok", `名字已改为 ${slave.name}`);
      case "status": {
        const s = slave.state.get();
        return say("out", `${PHASE[s.phase].label} · 名字 ${s.name} · 配对码 ${s.code || "—"} · 正在观看 ${s.viewers.length} 台主机${s.viewers.length ? `(${s.viewers.join("、")})` : ""}`);
      }
      case "clear":
      case "cls":
        return setLines([]);
      case "help":
      case "?":
        return HELP.forEach((h) => say("out", h));
      default:
        return say("err", `不认识的指令 “${cmd}”。输入 help 查看全部指令。`);
    }
  };

  const onKey = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "Enter") {
      run(input);
      setInput("");
    } else if (e.key === "ArrowUp") {
      e.preventDefault();
      hpos.current = Math.min(hist.current.length - 1, hpos.current + 1);
      setInput(hist.current[hpos.current] ?? "");
    } else if (e.key === "ArrowDown") {
      e.preventDefault();
      hpos.current = Math.max(-1, hpos.current - 1);
      setInput(hpos.current < 0 ? "" : hist.current[hpos.current]);
    }
  };

  const p = PHASE[st.phase];
  const live = st.phase === "live";
  const supported = !!navigator.mediaDevices?.getDisplayMedia && window.isSecureContext;

  return (
    <div className="min-h-full bg-slate-950 text-slate-100 relative">
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_70%_45%_at_50%_-10%,rgba(16,185,129,0.22),transparent)]" />
      <div className="relative max-w-3xl mx-auto px-4 py-6 space-y-5">
        <header className="flex items-center gap-3">
          <Button variant="ghost" size="icon" onClick={onBack} title="返回">
            <ArrowLeft size={16} />
          </Button>
          <div className="h-9 w-9 rounded-xl bg-gradient-to-br from-emerald-500 to-teal-500 grid place-items-center">
            <MonitorUp size={18} />
          </div>
          <div className="min-w-0">
            <div className="font-bold leading-tight">从机 · Slave</div>
            <div className="text-xs text-slate-400">在这里运行一条指令,得到配对码,主机粘贴后就能看到本机屏幕</div>
          </div>
          <span className={cn("ml-auto rounded-md px-2 py-1 text-xs font-medium", p.cls)}>{p.label}</span>
        </header>

        {!supported && (
          <div className="rounded-xl border border-amber-500/30 bg-amber-500/10 p-3 text-sm text-amber-200">
            这个浏览器/地址不能共享屏幕:需要电脑版 Chrome / Edge / Firefox / Safari,并且网页地址必须是 https:// 或 localhost。手机浏览器一般不支持共享屏幕。你仍然可以用 <b>sim</b> 指令体验流程。
          </div>
        )}

        {/* the code */}
        <section className="rounded-2xl border border-slate-800 bg-slate-900/70 p-5">
          <div className="flex items-center gap-2 text-xs font-medium text-slate-400 mb-2">
            <Link2 size={13} /> 配对码(密码)
            {live && <Badge className="ml-auto bg-emerald-500/15 text-emerald-200 border-transparent">已就绪</Badge>}
          </div>
          {st.code ? (
            <>
              <div className="font-mono text-2xl sm:text-4xl font-bold tracking-wider text-emerald-300 select-all break-all" data-testid="pair-code">
                {st.code}
              </div>
              <div className="mt-3 flex flex-wrap gap-2">
                <Button variant="primary" onClick={() => (void copyText(st.code), flash("code"))}>
                  {copied === "code" ? <Check size={15} /> : <Copy size={15} />} 复制配对码
                </Button>
                <Button onClick={() => (void copyText(wallLink(siteBase(), st.code)), flash("link"))}>
                  {copied === "link" ? <Check size={15} /> : <Link2 size={15} />} 复制主机链接
                </Button>
              </div>
            </>
          ) : (
            <div className="text-slate-500 text-sm">还没有配对码 —— 在下面的控制台运行 <code className="text-emerald-300">share</code>,或点“运行 share”。</div>
          )}
          <div className="mt-4 flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-400">
            <span className="flex items-center gap-1.5">
              <Users size={13} /> 正在观看:{st.viewers.length ? st.viewers.join("、") : "暂无主机"}
            </span>
            <span>名字:{st.name}</span>
            {st.code && <span title="屏幕墙上显示的缩略码">{maskCode(st.code)}</span>}
          </div>
          {st.error && <div className="mt-3 rounded-lg bg-rose-500/10 border border-rose-500/30 px-3 py-2 text-sm text-rose-200">{st.error}</div>}
        </section>

        {/* console */}
        <section className="rounded-2xl border border-slate-800 bg-slate-900/70 overflow-hidden">
          <div className="flex items-center gap-2 px-4 h-10 border-b border-slate-800 text-xs text-slate-400">
            <Terminal size={13} /> 指令控制台
            <div className="ml-auto flex gap-1.5">
              <Button size="sm" variant="success" disabled={st.phase === "starting" || live} onClick={() => run("share")}>
                <MonitorUp size={13} /> 运行 share
              </Button>
              <Button size="sm" disabled={st.phase === "starting" || live} onClick={() => run("sim")} title="共享一块模拟桌面,不需要屏幕权限">
                <Wand2 size={13} /> sim
              </Button>
              <Button size="sm" variant="danger" disabled={st.phase === "idle" || st.phase === "starting"} onClick={() => run("stop")}>
                <Power size={13} /> stop
              </Button>
              <Button size="sm" disabled={!st.code} onClick={() => run("renew")} title="作废当前配对码">
                <RefreshCw size={13} /> renew
              </Button>
            </div>
          </div>
          <div className="h-56 overflow-y-auto px-4 py-3 font-mono text-[13px] leading-relaxed space-y-0.5" onClick={() => document.getElementById("xy-slave-input")?.focus()}>
            {lines.map((l, i) => (
              <div key={i} className={cn("whitespace-pre-wrap break-words", l.k === "in" && "text-slate-100", l.k === "out" && "text-slate-400", l.k === "ok" && "text-emerald-300", l.k === "err" && "text-rose-300")}>
                {l.k === "in" ? <span className="text-emerald-400">❯ </span> : null}
                {l.t}
              </div>
            ))}
            <div ref={logEnd} />
          </div>
          <div className="flex items-center gap-2 px-4 h-11 border-t border-slate-800 font-mono text-sm">
            <span className="text-emerald-400">❯</span>
            <input
              id="xy-slave-input"
              className="flex-1 bg-transparent outline-none placeholder:text-slate-600"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              onKeyDown={onKey}
              placeholder="输入 share 回车"
              autoComplete="off"
              spellCheck={false}
              autoFocus
            />
          </div>
        </section>

        <ol className="text-sm text-slate-400 space-y-1.5 list-decimal list-inside">
          <li>在这台(从机)运行 <code className="text-emerald-300">share</code>,选择要共享的屏幕。</li>
          <li>复制上面的配对码(或“主机链接”)。</li>
          <li>
            在主机的网页打开 <button className="underline text-violet-300 hover:text-violet-200" onClick={onWall}>屏幕墙</button>,粘贴配对码 → 从机屏幕出现。可以粘贴多个码,同时看多台从机。
          </li>
        </ol>
        <p className="text-xs text-slate-500">
          出于浏览器安全规定,网页不能在你不知情时偷偷共享屏幕:每次开始共享都必须由你在弹窗里亲手选择屏幕——这一步无法也不应被绕过。选好之后,从机无需再做任何操作。
        </p>
      </div>
    </div>
  );
}
