import { ArrowLeft, Check, Copy, FlaskConical, Link2, MonitorUp, Plus, Radio, Square, Users, Wand2 } from "lucide-react";
import { useCallback, useEffect, useMemo, useRef, useState, useSyncExternalStore, type ReactNode } from "react";
import { Badge, Button, copyText, inputCls } from "../components/ui";
import { siteBase } from "../lib/session";
import { useStore, type Store } from "../lib/store";
import { cn } from "../utils/cn";
import { cuLinked } from "./cu";
import { Console, type Line } from "./Console";
import { fleetSize, HELP, runCommand, stopFleet, type CmdEnv, type Role } from "./commands";
import type { Kind } from "./selftest";
import { wallHub, wallSlave } from "./wall";
import { extractCodes } from "./wallcode";
import { WallTile } from "./WallTile";

/** #/wall            master      #/wall/slave   slave      #/wall/sim   simulator
 *  ?add=<code,…>     put these slaves on the wall at once (the slave's “quick link”)
 *  ?sim=1 (slave) / ?auto=1 &net=1 (sim)   start a virtual slave / run the self test automatically */
function parseWallHash(): { role: Role; q: URLSearchParams } {
  const h = location.hash.replace(/^#/, "");
  const [path, query = ""] = h.split("?");
  const role: Role = /^\/wall\/slave/.test(path) ? "slave" : /^\/wall\/sim/.test(path) ? "sim" : "master";
  return { role, q: new URLSearchParams(query) };
}

export const isWallHash = () => /^#\/wall(\/|\?|$)/.test(location.hash);

let restored = false;
let consumed = "";

export function WallApp({ onExit }: { onExit: () => void }) {
  const first = useMemo(parseWallHash, []);
  const [role, setRoleState] = useState<Role>(first.role);
  const [lines, setLines] = useState<Line[]>([]);
  const seq = useRef(0);

  const print = useCallback((t: string, k: Kind = "out") => {
    setLines((l) => [...l.slice(-400), { id: ++seq.current, k, t }]);
  }, []);

  const setRole = useCallback((r: Role) => {
    setRoleState(r);
    try {
      history.replaceState(null, "", `${location.pathname}${location.search}#/wall${r === "master" ? "" : "/" + r}`);
    } catch {
      /* ignore */
    }
  }, []);

  const env: CmdEnv = useMemo(() => ({ hub: wallHub, slave: wallSlave, print, setRole, clear: () => setLines([]) }), [print, setRole]);
  const run = useCallback((text: string) => void runCommand(text, env), [env]);

  // first visit: greeting + restore the passwords of the last visit + whatever the address asks for
  useEffect(() => {
    const key = location.hash;
    if (consumed === key) return;
    consumed = key;
    print("星驿 · 屏幕墙。从机电脑运行 /share 得到密码;主机电脑粘贴密码即可看到从机屏幕。输入 /help 查看全部命令。", "dim");
    if (!restored) {
      restored = true;
      const n = wallHub.restore();
      if (n) print(`已恢复上次的 ${n} 台从机,正在重新连接…`, "dim");
    }
    const { role: r, q } = parseWallHash();
    const add = q.get("add");
    if (add) {
      env.setRole("master");
      void runCommand("/add " + add.replace(/,/g, " "), env);
    }
    if (r === "slave" && q.get("sim") === "1") void runCommand("/share --sim 虚拟从机-新标签页", env);
    if (r === "sim" && q.get("auto") === "1") void runCommand(`/test${q.get("net") === "1" ? " net" : ""}`, env);
    if (add || q.get("sim") || q.get("auto")) {
      try {
        history.replaceState(null, "", `${location.pathname}${location.search}#/wall${r === "master" ? "" : "/" + r}`);
      } catch {
        /* ignore */
      }
    }
  }, [env, print]);

  // a refused / cancelled screen picker is also said in the console (the password it printed is void then)
  useEffect(() => {
    let last = wallSlave.state.get().phase;
    return wallSlave.state.subscribe(() => {
      const st = wallSlave.state.get();
      if (st.phase === "error" && last !== "error") print("✘ " + st.note + "(刚才显示的密码已作废)", "err");
      last = st.phase;
    });
  }, [print]);

  // Ctrl+V anywhere on the master page: a pasted password goes straight onto the wall
  useEffect(() => {
    const onPaste = (e: ClipboardEvent) => {
      if (role !== "master") return;
      const el = e.target as HTMLElement | null;
      if (el && /^(INPUT|TEXTAREA)$/.test(el.tagName)) return;
      const text = e.clipboardData?.getData("text") ?? "";
      if (extractCodes(text).codes.length) {
        e.preventDefault();
        run("/add " + text);
      }
    };
    window.addEventListener("paste", onPaste);
    return () => window.removeEventListener("paste", onPaste);
  }, [role, run]);

  const slaves = useStore(wallHub.slaves);
  const slave = useStore(wallSlave.state);
  const online = slaves.filter((s) => s.phase === "online").length;

  const tabs: { id: Role; label: string; icon: typeof Users }[] = [
    { id: "master", label: "主机 · 屏幕墙", icon: Users },
    { id: "slave", label: "从机 · 共享本屏", icon: MonitorUp },
    { id: "sim", label: "模拟器", icon: FlaskConical },
  ];

  return (
    <div className="h-full flex flex-col bg-slate-950 text-slate-200">
      <header className="h-12 shrink-0 flex items-center gap-3 px-3 border-b border-slate-800 bg-slate-900/70">
        <Button variant="ghost" size="sm" onClick={onExit} title="回到星驿首页(原有的房间 / 协作编程功能都在那里)">
          <ArrowLeft size={14} /> 首页
        </Button>
        <div className="hidden sm:flex items-center gap-2 text-sm font-semibold">
          <span className="h-6 w-6 rounded-lg bg-violet-600 grid place-items-center">
            <MonitorUp size={14} />
          </span>
          屏幕墙
        </div>
        <nav className="flex items-center gap-1 ml-1">
          {tabs.map((t) => (
            <button
              key={t.id}
              onClick={() => setRole(t.id)}
              className={cn("h-8 px-3 rounded-lg text-xs sm:text-sm flex items-center gap-1.5 transition-colors", role === t.id ? "bg-violet-600 text-white" : "text-slate-300 hover:bg-slate-800")}
            >
              <t.icon size={14} />
              {t.label}
            </button>
          ))}
        </nav>
        <div className="ml-auto flex items-center gap-1.5">
          {cuLinked() && <Badge className="bg-emerald-500/15 text-emerald-200 border-emerald-500/30">已链接本机 CU · /cu 可用</Badge>}
          {slaves.length > 0 && (
            <Badge>
              墙上 {online}/{slaves.length} 在线
            </Badge>
          )}
          {slave.phase === "sharing" && <Badge className="bg-rose-500/20 text-rose-200 border-rose-500/30">● 本机正在共享</Badge>}
        </div>
      </header>

      <main className="flex-1 min-h-0 overflow-auto">
        {role === "master" && <MasterView run={run} />}
        {role === "slave" && <SlaveView run={run} />}
        {role === "sim" && <SimView run={run} />}
      </main>

      <Console lines={lines} onRun={run} className={cn("shrink-0", role === "sim" ? "h-72" : "h-44")} />
    </div>
  );
}

/* ================================================================== master */

function gridCols(n: number) {
  if (n <= 1) return "grid-cols-1";
  if (n <= 4) return "grid-cols-1 md:grid-cols-2";
  if (n <= 9) return "grid-cols-1 md:grid-cols-2 xl:grid-cols-3";
  return "grid-cols-2 xl:grid-cols-4";
}

function MasterView({ run }: { run: (t: string) => void }) {
  const slaves = useStore(wallHub.slaves);
  const focus = useStore(wallHub.focus);
  const [text, setText] = useState("");
  const f = extractCodes(text);

  const add = () => {
    if (!text.trim()) return;
    run("/add " + text);
    setText("");
  };

  const focused = slaves.find((s) => s.id === focus);

  return (
    <div className="h-full flex flex-col">
      <div className="shrink-0 p-3 flex flex-wrap items-center gap-2 border-b border-slate-800/70">
        <input
          className={cn(inputCls, "flex-1 min-w-[260px] font-mono")}
          value={text}
          placeholder="在这里粘贴从机的配对密码  XY-XXXX-XXXX-XXXX-XXXX(可一次粘贴多个)"
          onChange={(e) => setText(e.target.value)}
          onPaste={(e) => {
            const t = e.clipboardData.getData("text");
            if (extractCodes(t).codes.length) {
              e.preventDefault();
              run("/add " + t);
              setText("");
            }
          }}
          onKeyDown={(e) => e.key === "Enter" && add()}
          aria-label="从机配对密码"
        />
        <Button variant="primary" onClick={add} disabled={!text.trim()}>
          <Plus size={15} /> 上墙{f.codes.length > 1 ? `(${f.codes.length} 台)` : ""}
        </Button>
        {slaves.length > 0 && (
          <Button onClick={() => run("/remove all")} title="从墙上移除所有从机(不会影响从机电脑)">
            清空
          </Button>
        )}
      </div>

      {slaves.length === 0 ? (
        <div className="flex-1 grid place-items-center p-6">
          <div className="max-w-md text-center space-y-4">
            <div className="mx-auto h-16 w-16 rounded-2xl bg-violet-600/15 border border-violet-500/30 grid place-items-center">
              <Users className="text-violet-300" />
            </div>
            <h2 className="text-lg font-semibold text-slate-100">屏幕墙是空的</h2>
            <ol className="text-sm text-slate-400 text-left space-y-2 list-decimal list-inside">
              <li>
                在<b className="text-slate-200">从机电脑</b>打开本网站 → 「从机」页(或命令行输入 <code className="text-violet-300">/share</code>),会得到一个密码。
              </li>
              <li>
                把密码复制到<b className="text-slate-200">这里</b>(直接 Ctrl+V 也行,一次可以粘贴多台)。
              </li>
              <li>从机的屏幕就会出现在墙上;想看更多台,继续粘贴更多密码。</li>
            </ol>
            <p className="text-xs text-slate-500">没有第二台电脑?去「模拟器」页,一键启动虚拟从机体验整个流程。</p>
          </div>
        </div>
      ) : focused ? (
        <div className="flex-1 min-h-0 flex flex-col gap-2 p-2">
          <div className="flex-1 min-h-0">
            <WallTile entry={focused} index={slaves.indexOf(focused)} focused onFocus={() => wallHub.focus.set(null)} onRemove={() => wallHub.remove(focused.id)} />
          </div>
          <div className="shrink-0 grid grid-flow-col auto-cols-[minmax(160px,1fr)] gap-2 overflow-x-auto">
            {slaves.map((s, i) =>
              s.id === focused.id ? null : <WallTile key={s.id} entry={s} index={i} focused={false} onFocus={() => wallHub.focus.set(s.id)} onRemove={() => wallHub.remove(s.id)} />,
            )}
          </div>
        </div>
      ) : (
        <div className={cn("p-2 grid gap-2 content-start", gridCols(slaves.length))}>
          {slaves.map((s, i) => (
            <WallTile key={s.id} entry={s} index={i} focused={false} onFocus={() => wallHub.focus.set(s.id)} onRemove={() => wallHub.remove(s.id)} />
          ))}
        </div>
      )}
    </div>
  );
}

/* ================================================================== slave */

function Preview({ stream }: { stream: MediaStream }) {
  const ref = useRef<HTMLVideoElement>(null);
  useEffect(() => {
    if (ref.current) {
      ref.current.srcObject = stream;
      ref.current.play().catch(() => undefined);
    }
  }, [stream]);
  return <video ref={ref} muted playsInline autoPlay className="w-full rounded-lg bg-black aspect-video object-contain border border-slate-800" />;
}

function SlaveView({ run }: { run: (t: string) => void }) {
  const s = useStore(wallSlave.state);
  const local = wallSlave.session ? wallSlave.session.client.state.localStream : undefined;
  const [name, setName] = useState("");
  const [copied, setCopied] = useState<"" | "code" | "link">("");
  // re-render when the local stream appears / disappears
  const sess = wallSlave.session;
  useStoreOf(sess?.client.store);

  const copy = (what: "code" | "link") => {
    void copyText(what === "code" ? s.code : `${siteBase()}#/wall?add=${s.code}`);
    setCopied(what);
    setTimeout(() => setCopied(""), 1500);
  };

  if (s.phase === "idle" || s.phase === "error") {
    return (
      <div className="h-full grid place-items-center p-6">
        <div className="w-full max-w-lg space-y-5 text-center">
          <div className="mx-auto h-16 w-16 rounded-2xl bg-violet-600/15 border border-violet-500/30 grid place-items-center">
            <MonitorUp className="text-violet-300" />
          </div>
          <h2 className="text-xl font-semibold text-slate-100">把这台电脑的屏幕共享给主机</h2>
          <p className="text-sm text-slate-400">点下面的按钮(等同于在命令行输入 /share):生成一个配对密码,并让浏览器让你选择要共享的屏幕。</p>
          {s.phase === "error" && s.note && <div className="rounded-lg border border-rose-500/30 bg-rose-500/10 text-rose-200 text-sm px-3 py-2 text-left">{s.note}</div>}
          <div className="flex flex-wrap items-center justify-center gap-2">
            <input className={cn(inputCls, "w-48")} placeholder="本机名字(可选)" value={name} onChange={(e) => setName(e.target.value)} maxLength={24} />
            <Button variant="primary" onClick={() => run("/share " + name)}>
              <MonitorUp size={15} /> 生成密码并开始共享
            </Button>
          </div>
          <p className="text-xs text-slate-500">
            安全:屏幕只会共享给拿到密码的人(密码就是加密密钥的来源),随时可以点「停止」作废。出于浏览器安全规则,选择屏幕那一步必须由你亲手点一下,任何网页都不能绕过。
          </p>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-3xl mx-auto p-4 sm:p-6 space-y-5">
      <div className="rounded-2xl border border-violet-500/30 bg-gradient-to-b from-violet-600/15 to-transparent p-5 text-center">
        <p className="text-xs uppercase tracking-widest text-violet-300/80">配对密码 · 复制到主机的网站</p>
        <div className="mt-2 font-mono text-2xl sm:text-4xl font-bold tracking-wider text-white select-all break-all">{s.code}</div>
        <div className="mt-4 flex flex-wrap justify-center gap-2">
          <Button variant="primary" onClick={() => copy("code")}>
            {copied === "code" ? <Check size={15} /> : <Copy size={15} />} 复制密码
          </Button>
          <Button onClick={() => copy("link")} title="主机点开这个链接就会自动把这台从机上墙">
            {copied === "link" ? <Check size={15} /> : <Link2 size={15} />} 复制快捷链接
          </Button>
        </div>
      </div>

      <ol className="space-y-2 text-sm">
        <Step ok label="密码已生成,从机房间已打开(请保持本页打开;可以最小化)" />
        <Step ok={s.phase === "sharing"} wait={s.phase === "starting"} label={s.phase === "sharing" ? `正在共享屏幕${s.source === "sim" ? "(模拟画面)" : ""}` : s.note || "等待选择屏幕"} />
        <Step ok={s.viewers.length > 0} label={s.viewers.length ? `主机已连接:${s.viewers.map((v) => v.name).join("、")}` : "等待主机粘贴密码…"} />
      </ol>

      {s.phase === "paused" && (
        <Button variant="primary" onClick={() => wallSlave.reshare()}>
          <MonitorUp size={15} /> 继续共享(密码不变)
        </Button>
      )}

      {local && (
        <div className="max-w-sm">
          <p className="text-xs text-slate-500 mb-1">本机正在共享的画面(预览)</p>
          <Preview stream={local} />
        </div>
      )}

      <div className="flex flex-wrap gap-2">
        <Button variant="danger" onClick={() => run("/stop")}>
          <Square size={14} /> 停止共享并作废密码
        </Button>
        <Button onClick={() => run("/new")}>
          <Radio size={14} /> 换新密码
        </Button>
        {s.viewers.length > 0 && <Button onClick={() => run("/kick")}>踢出观看者</Button>}
      </div>
    </div>
  );
}

function Step({ ok, wait, label }: { ok?: boolean; wait?: boolean; label: string }) {
  return (
    <li className="flex items-start gap-2.5">
      <span className={cn("mt-0.5 h-5 w-5 rounded-full grid place-items-center text-[11px] shrink-0", ok ? "bg-emerald-500/20 text-emerald-300" : wait ? "bg-violet-500/20 text-violet-300 animate-pulse" : "bg-slate-800 text-slate-500")}>
        {ok ? <Check size={12} /> : "…"}
      </span>
      <span className={ok ? "text-slate-200" : "text-slate-400"}>{label}</span>
    </li>
  );
}

/** subscribe to a store that may not exist yet */
function useStoreOf<T>(s: Store<T> | undefined) {
  return useSyncExternalStore(
    (cb) => (s ? s.subscribe(cb) : () => undefined),
    () => (s ? s.get() : undefined),
  );
}

/* ================================================================== simulator */

function SimView({ run }: { run: (t: string) => void }) {
  const slaves = useStore(wallHub.slaves);
  const sim = slaves.filter((s) => s.origin === "sim");
  const { codes } = extractCodes(sim.map((s) => s.code).join(" "));
  return (
    <div className="max-w-3xl mx-auto p-4 sm:p-6 space-y-5">
      <div>
        <h2 className="text-lg font-semibold text-slate-100 flex items-center gap-2">
          <FlaskConical size={18} className="text-violet-300" /> 浏览器模拟器
        </h2>
        <p className="mt-1 text-sm text-slate-400">
          不用第二台电脑,也不用共享真实屏幕:在这个页面里同时扮演<b className="text-slate-200">若干台从机</b>(各自生成密码、共享一张会动的虚拟桌面)和<b className="text-slate-200">主机</b>(用这些密码连接)。
          走的是真正的产品代码——房间、加密通道、WebRTC、保底画面、自动重连——而不是假数据。
        </p>
      </div>

      <div className="grid sm:grid-cols-2 gap-3">
        <Card title="① 体验:虚拟从机上墙" desc="启动 3 台虚拟从机并自动接入屏幕墙,然后到「主机」页观看;也可以点其中一台放大。">
          <Button variant="primary" onClick={() => run("/sim 3")}>
            <Wand2 size={15} /> 启动 3 台虚拟从机
          </Button>
          <Button onClick={() => run("/sim stop")} disabled={!fleetSize() && !sim.length}>
            关闭虚拟从机
          </Button>
        </Card>
        <Card title="② 自动自检" desc="自动检查浏览器能力、密码校验,并端到端验证:主机真的收到每台从机的动态画面;还会验证一台从机退出后墙上能感知。">
          <Button variant="primary" onClick={() => run("/test")}>
            <FlaskConical size={15} /> 运行自检
          </Button>
          <Button onClick={() => run("/test net")} title="关掉同浏览器捷径,画面必须走互联网通道(和两台真实电脑之间一样)">
            仅互联网通道自检
          </Button>
        </Card>
        <Card title="③ 模拟“另一台电脑”" desc="在新标签页里打开一台虚拟从机:它会自己显示密码。你把密码复制回本页「主机」,就完整走了一遍真实的两台电脑流程。">
          <Button
            onClick={() => {
              const w = window.open(`${siteBase()}#/wall/slave?sim=1`, "_blank");
              if (!w) run("/help");
            }}
          >
            在新标签页打开虚拟从机
          </Button>
        </Card>
        <Card title="④ 命令行也能做" desc="下面的命令行与「从机 / 主机」页是同一套命令。">
          <Button onClick={() => run("/help")}>显示全部命令</Button>
        </Card>
      </div>

      {codes.length > 0 && (
        <div className="rounded-xl border border-slate-800 bg-slate-900/60 p-3">
          <p className="text-xs text-slate-500 mb-1.5">当前虚拟从机的密码(也可复制到另一个标签页的主机里测试)</p>
          <div className="flex flex-wrap gap-2 font-mono text-xs">
            {codes.map((c) => (
              <button key={c} onClick={() => void copyText(c)} className="rounded-md bg-slate-800 hover:bg-slate-700 px-2 py-1" title="点击复制">
                {c}
              </button>
            ))}
          </div>
        </div>
      )}
      <details className="text-xs text-slate-500">
        <summary className="cursor-pointer">命令速查</summary>
        <pre className="mt-2 whitespace-pre-wrap text-slate-400">{HELP}</pre>
      </details>
    </div>
  );
}

function Card({ title, desc, children }: { title: string; desc: string; children: ReactNode }) {
  return (
    <div className="rounded-xl border border-slate-800 bg-slate-900/50 p-4 space-y-3">
      <h3 className="text-sm font-semibold text-slate-100">{title}</h3>
      <p className="text-xs text-slate-400">{desc}</p>
      <div className="flex flex-wrap gap-2">{children}</div>
    </div>
  );
}

/** leaving the page: virtual slaves must not keep running in the background */
export function stopSimOnExit() {
  stopFleet(wallHub);
}
