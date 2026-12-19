import { Link2, Loader2, MonitorUp, Radio, RefreshCw, Server, Unplug, Wifi } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";
import { Lobby, type LobbyInit } from "./components/Lobby";
import { RoomView } from "./components/RoomView";
import { SlaveWall } from "./components/Stage";
import { cluster, cuLink, cuSend, deck, watchCluster, type ClusterState } from "./lib/deck";
import { createSlave, parsePairCodes, type Session } from "./lib/session";
import { useStore } from "./lib/store";
import { cn } from "./utils/cn";

const TITLE = "Xingyi 星驿 — screen sharing & collaborative coding";

/** #/r/<room>?t=relay|local&pw=1  → join link      #/j/<offer code> → offline invite link */
function parseHash(): LobbyInit {
  const h = location.hash.replace(/^#/, "");
  // #/p/<slave password>[,<password>…]  → host wall with those slaves already connecting
  const pm = h.match(/^\/p\/(.*)$/);
  if (pm) {
    let raw = pm[1];
    try {
      raw = decodeURIComponent(raw);
    } catch {
      /* keep the raw text */
    }
    return { pair: parsePairCodes(raw) };
  }
  const j = h.match(/^\/j\/(SGO[01]O\.[A-Za-z0-9_-]+)/);
  if (j) return { offer: j[1] };
  const m = h.match(/^\/r\/([^?]+)(?:\?(.*))?$/);
  if (m) {
    let id = m[1];
    try {
      id = decodeURIComponent(id);
    } catch {
      /* keep the raw text: a hand-typed link must not crash the page */
    }
    const q = new URLSearchParams(m[2] ?? "");
    return { join: { id, t: q.get("t") === "local" ? "local" : "relay", pw: q.get("pw") === "1" } };
  }
  return {};
}

export default function App() {
  const [session, setSession] = useState<Session | null>(null);
  const [init, setInit] = useState<LobbyInit>(parseHash);
  const [epoch, setEpoch] = useState(0);
  // host wall (主机): slaves' screens by pairing password
  const [wall, setWall] = useState<{ codes: string[]; sim: boolean; n: number } | null>(() => (init.pair ? { codes: init.pair, sim: false, n: 0 } : null));
  const inRoom = useRef(false);
  inRoom.current = !!session || !!wall;

  // "[Deck] " marks the window for the PowerShell agent (it minimises exactly this window while it works)
  const linked = !!useStore(deck);
  // A fresh tab always opens the two-card lobby. Keep the CU console available by explicit choice.
  const [go, openConsole] = useState(false);
  const auto = linked && go && !session && !wall && !init.join && !init.offer && !init.pair;
  useEffect(() => {
    document.title = (linked ? "[Deck] " : "") + (session ? `${session.roomId} · Xingyi 星驿` : wall ? "主机屏幕墙 · Xingyi 星驿" : auto ? "主机 / 从机 · Xingyi 星驿" : TITLE);
  }, [session, wall, linked, auto]);

  // a new invite link pasted into this very tab only changes the hash: pick it up without a reload
  useEffect(() => {
    const onHash = () => {
      if (inRoom.current) return;
      const next = parseHash();
      if (next.pair) setWall({ codes: next.pair, sim: false, n: Date.now() });
      setInit(next);
      setEpoch((e) => e + 1);
    };
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, []);

  const enter = (s: Session) => {
    if (s.roomId) history.replaceState(null, "", `#/r/${encodeURIComponent(s.roomId)}?t=${s.role === "owner" && !s.transports.relay ? "local" : "relay"}`);
    setSession(s);
  };

  const leave = () => {
    history.replaceState(null, "", location.pathname + location.search);
    setInit({});
    setEpoch((e) => e + 1);
    setSession(null);
  };

  const leaveWall = () => {
    history.replaceState(null, "", location.pathname + location.search);
    setInit({});
    setEpoch((e) => e + 1);
    setWall(null);
  };

  return (
    <div className="h-dvh w-full bg-slate-950 overflow-hidden">
      {wall && !session ? (
        <SlaveWall key={wall.n} initial={wall.codes} sim={wall.sim} onExit={leaveWall} />
      ) : session ? (
        <RoomView key={session.roomId + session.role} session={session} onLeave={leave} />
      ) : auto ? (
        <AutoLink onLobby={() => openConsole(false)} onSession={enter} />
      ) : (
        <div className="h-full overflow-y-auto">
          {linked && !init.join && !init.offer && !init.pair && (
            <div className="bg-slate-950 text-center py-2" data-build="xy-dual-564">
              <button type="button" className="rounded-lg bg-violet-600 hover:bg-violet-500 text-white px-4 py-2 text-sm" onClick={() => openConsole(true)}>
                打开 CU 自动连接控制台
              </button>
            </div>
          )}
          <Lobby key={epoch} init={init} onSession={enter} onWall={(codes, sim) => setWall({ codes, sim, n: Date.now() })} />
        </div>
      )}
    </div>
  );
}

/* ------------------------------------------------------------------------------------------------
 * CU 55 auto link. The page is already linked to this PC's Computer Use (the script put the bridge address into the
 * link). The only thing left for the user: say which PC is the 主机 and which are 从机. Everything else (pairing, the
 * firewall rule, the screen wall) is done by CU; this component only shows what it reports and sends  /web ...  commands.
 * --------------------------------------------------------------------------------------------- */
function useNow(ms: number) {
  const [n, setN] = useState(() => Date.now());
  useEffect(() => {
    const t = setInterval(() => setN(Date.now()), ms);
    return () => clearInterval(t);
  }, [ms]);
  return n;
}

function Frame({ children, wide }: { children: React.ReactNode; wide?: boolean }) {
  return (
    <div className="h-full overflow-y-auto bg-slate-950 text-slate-100 relative">
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_80%_50%_at_50%_-10%,rgba(124,58,237,0.28),transparent)]" />
      <div className={cn("relative mx-auto px-4 py-10 sm:py-14", wide ? "max-w-4xl" : "max-w-xl")}>{children}</div>
    </div>
  );
}

function LinkBadge({ st }: { st: ClusterState | null }) {
  const link = useStore(cuLink);
  const ok = link === "ok" && !!st;
  return (
    <span className={cn("inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-xs", ok ? "border-emerald-500/40 bg-emerald-500/10 text-emerald-300" : "border-amber-500/40 bg-amber-500/10 text-amber-300")}>
      <span className={cn("h-1.5 w-1.5 rounded-full", ok ? "bg-emerald-400" : "bg-amber-400 animate-pulse")} />
      {ok ? `已自动连接 Computer Use · ${st?.name}` : link === "lost" ? "与 Computer Use 的连接中断,正在重连…" : "正在连接 Computer Use…"}
    </span>
  );
}

function AutoLink({ onLobby, onSession }: { onLobby: () => void; onSession: (s: Session) => void }) {
  const st = useStore(cluster);
  const [pending, setPending] = useState<"" | "master" | "slave">("");
  const [err, setErr] = useState("");
  const [waited, setWaited] = useState(false);

  useEffect(() => watchCluster(), []);
  useEffect(() => {
    const t = setTimeout(() => setWaited(true), 7000);
    return () => clearTimeout(t);
  }, []);

  // the choice has reached CU as soon as the snapshot shows it
  useEffect(() => {
    if (!st || !pending) return;
    if ((pending === "master" && st.role === "master") || (pending === "slave" && (st.role === "slave" || st.seek.on))) setPending("");
  }, [st, pending]);
  useEffect(() => {
    if (!pending) return;
    const t = setTimeout(() => {
      setPending("");
      setErr("Computer Use 没有响应。请看 PowerShell 窗口是否仍停在 Task > 提示符(正在执行任务时要等它结束)。");
    }, 25000);
    return () => clearTimeout(t);
  }, [pending]);

  const send = useCallback(async (text: string) => {
    const e = await cuSend(text);
    setErr(e ?? "");
    return !e;
  }, []);
  const choose = async (r: "master" | "slave") => {
    setErr("");
    setPending(r);
    if (!(await send(`/web role ${r}`))) setPending("");
  };

  if (!st) {
    return (
      <Frame>
        <div className="text-center space-y-4">
          <LinkBadge st={st} />
          {!waited ? (
            <div className="flex items-center justify-center gap-2 text-sm text-slate-300">
              <Loader2 size={16} className="animate-spin text-violet-400" /> 正在读取这台电脑的 Computer Use 状态…
            </div>
          ) : (
            <div className="space-y-3 text-sm text-slate-300">
              <p>没有收到 Computer Use 的角色信息。这台电脑上的脚本版本可能较旧(需要 CU 55.0),或者它正忙/已关闭。</p>
              <p className="text-xs text-slate-500">请在这台电脑的 PowerShell 7 里重新运行最新的 computer use;现在也可以先进入完整大厅使用原有的全部功能。</p>
              <button className="rounded-lg bg-violet-600 hover:bg-violet-500 px-4 py-2 text-sm text-white" onClick={onLobby}>
                进入完整大厅
              </button>
            </div>
          )}
        </div>
      </Frame>
    );
  }

  if (st.role === "master") return <HostConsole st={st} onLobby={onLobby} send={send} err={err} />;
  if (st.role === "slave" || st.seek.on || pending === "slave") return <SlavePanel st={st} send={send} err={err} onLobby={onLobby} onSession={onSession} />;

  const busy = pending !== "" || !!st.busy;
  return (
    <Frame>
      <div className="text-center space-y-2 mb-8">
        <LinkBadge st={st} />
        <h1 className="text-2xl font-semibold pt-3">这台电脑是主机还是从机?</h1>
        <p className="text-sm text-slate-400">只需要选择一次。配对、防火墙、屏幕墙都由 Computer Use 自动完成,不用输入任何配对码。</p>
      </div>
      <div className="grid sm:grid-cols-2 gap-4">
        <button disabled={busy} onClick={() => choose("master")} className="group text-left rounded-2xl border border-slate-800 bg-slate-900/70 hover:border-violet-500/60 hover:bg-slate-900 p-5 transition disabled:opacity-60">
          <div className="h-11 w-11 rounded-xl bg-violet-600/20 border border-violet-500/30 grid place-items-center mb-3">
            {pending === "master" || st.busy ? <Loader2 className="animate-spin text-violet-300" size={20} /> : <Server className="text-violet-300" size={20} />}
          </div>
          <div className="text-lg font-semibold">主机</div>
          <p className="text-sm text-slate-400 mt-1">我在这台电脑上下指令。它显示所有从机的实时屏幕,并把任务分给从机去做。</p>
        </button>
        <button disabled={busy} onClick={() => choose("slave")} className="group text-left rounded-2xl border border-slate-800 bg-slate-900/70 hover:border-fuchsia-500/60 hover:bg-slate-900 p-5 transition disabled:opacity-60">
          <div className="h-11 w-11 rounded-xl bg-fuchsia-600/20 border border-fuchsia-500/30 grid place-items-center mb-3">
            <MonitorUp className="text-fuchsia-300" size={20} />
          </div>
          <div className="text-lg font-semibold">从机</div>
          <p className="text-sm text-slate-400 mt-1">这台电脑听主机的。它会自己在局域网里找到主机、加入,并把屏幕实时发给主机。</p>
        </button>
      </div>
      {st.busy === "fixing" && <p className="mt-4 text-center text-sm text-amber-300">请在弹出的 Windows 管理员窗口里点「是」(防火墙放行,只需一次)。</p>}
      {err && <p className="mt-4 text-center text-sm text-rose-300">{err}</p>}
      {st.err && <p className="mt-4 text-center text-sm text-rose-300">{st.err}</p>}
      <div className="mt-8 text-center">
        <button className="text-xs text-slate-500 hover:text-slate-300 underline underline-offset-2" onClick={onLobby}>
          跳过,进入完整大厅(原有的创建房间 / 加入房间 / 配对密码等功能)
        </button>
      </div>
    </Frame>
  );
}

/** the share-screen console of the master: the original wall + command chat, with this PC's cluster status laid under it */
function HostConsole({ st, onLobby, send, err }: { st: ClusterState; onLobby: () => void; send: (t: string) => Promise<boolean>; err: string }) {
  const now = useNow(1000);
  const [manual, setManual] = useState(false);

  // open the door once per page load (a saved master has none until someone asks for it)
  const asked = useRef(false);
  useEffect(() => {
    if (asked.current) return;
    asked.current = true;
    void send("/web door open");
  }, [send]);

  // the slave-screen wall script is put into the page by CU when the master starts: load the page once more if it came without it
  useEffect(() => {
    try {
      const has = !!document.getElementById("cu50-wall-inject");
      const loop = /^(127\.0\.0\.1|localhost)$/.test(location.hostname);
      if (has) sessionStorage.removeItem("xy.wallreload");
      else if (st.wall && loop && !sessionStorage.getItem("xy.wallreload")) {
        sessionStorage.setItem("xy.wallreload", "1");
        location.reload();
      }
    } catch {
      /* storage unavailable */
    }
  }, [st.wall]);

  const left = st.door.open ? Math.max(0, Math.round((st.door.until - now) / 1000)) : 0;
  const mm = `${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}`;
  const alive = st.slaves.filter((x) => x.alive);
  const noKey = alive.filter((x) => !x.key);
  const last = st.door.last.split("|");

  return (
    <div className="h-full relative">
      <SlaveWall initial={[]} sim={false} onExit={onLobby} />
      {/* an invisible big canvas: the wall script of CU lays the slaves' live screens exactly over "the biggest picture of the page" */}
      <canvas aria-hidden className="pointer-events-none absolute left-0 right-0 md:right-[380px] lg:right-[420px] top-[56px] bottom-[128px] opacity-0" width={640} height={360} />
      <div className="absolute left-0 right-0 md:right-[380px] lg:right-[420px] bottom-0 h-[128px] z-30 border-t border-slate-800 bg-slate-950/95 backdrop-blur px-3 py-2 overflow-y-auto text-xs">
        <div className="flex flex-wrap items-center gap-2">
          <LinkBadge st={st} />
          <span className="inline-flex items-center gap-1.5 rounded-full border border-violet-500/40 bg-violet-500/10 px-2.5 py-1 text-violet-200">
            <Server size={12} /> 主机{st.ip ? ` · ${st.ip}` : ""}
          </span>
          <span className={cn("inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1", st.door.open ? "border-sky-500/40 bg-sky-500/10 text-sky-200" : "border-slate-700 bg-slate-900 text-slate-400")}>
            <Radio size={12} /> {st.door.open ? `等待从机加入 · 剩余 ${mm}` : "配对已关闭"}
          </span>
          {st.door.open ? (
            <button className="text-slate-400 hover:text-slate-200 underline underline-offset-2" onClick={() => void send("/web door close")}>
              关闭配对
            </button>
          ) : (
            <button className="rounded-md bg-sky-600 hover:bg-sky-500 text-white px-2.5 py-1" onClick={() => void send("/web door open")}>
              开启配对 15 分钟
            </button>
          )}
          <label className="inline-flex items-center gap-1.5 text-slate-300 cursor-pointer" title="从机没有自己的 DeepSeek key 时,临时使用主机的(只在从机内存里,加密传输,从不保存)">
            <input type="checkbox" checked={st.shareKey} onChange={(e) => void send(`/web keyshare ${e.target.checked ? "on" : "off"}`)} /> 把我的 DeepSeek key 借给没有 key 的从机
          </label>
          <span className="flex-1" />
          <button className="text-slate-500 hover:text-rose-300 inline-flex items-center gap-1" onClick={() => void send("/web role reset")} title="停止作为主机,回到角色选择">
            <Unplug size={12} /> 重新选择角色
          </button>
        </div>
        <div className="mt-1.5 flex flex-wrap items-center gap-1.5">
          {st.slaves.length === 0 ? (
            <span className="text-slate-400">还没有从机。在另一台电脑上运行同一个 computer use,在它打开的页面里点「从机」即可,什么都不用输入。</span>
          ) : (
            st.slaves.map((x) => (
              <span key={x.name + x.addr} className={cn("inline-flex items-center gap-1.5 rounded-md border px-2 py-0.5", x.alive ? "border-emerald-500/30 bg-emerald-500/10 text-emerald-200" : "border-rose-500/30 bg-rose-500/10 text-rose-200")}>
                <span className={cn("h-1.5 w-1.5 rounded-full", x.alive ? (x.busy ? "bg-amber-400" : "bg-emerald-400") : "bg-rose-400")} />
                {x.name} · {x.alive ? (x.busy ? "工作中" : "空闲") : "离线"}
                {x.alive && !x.key && " · 没有 key"}
              </span>
            ))
          )}
          {last.length >= 3 && last[2] && (
            <span className="text-slate-500">
              刚加入:{last[0]}({last[1]})· 核对码 <b className="text-slate-200">{last[2]}</b>(应与从机页面上的相同)
            </span>
          )}
        </div>
        {noKey.length > 0 && !st.shareKey && (
          <div className="mt-1.5 text-amber-300">
            {noKey.map((x) => x.name).join("、")} 还没有 DeepSeek key,主机暂时不会给它派任务:勾选上面的「借 key」,或在那台电脑的 PowerShell 里输入一次 key。
          </div>
        )}
        {st.fw === "missing" && (
          <div className="mt-1.5 text-amber-300">
            Windows 防火墙还没有放行配对端口,从机可能连不上。
            <button className="ml-2 rounded-md bg-amber-600 hover:bg-amber-500 text-white px-2 py-0.5" onClick={() => void send("/web fix")}>
              放行(会弹出一次管理员确认)
            </button>
          </div>
        )}
        {st.busy === "fixing" && <div className="mt-1.5 text-amber-300">请在弹出的 Windows 管理员窗口里点「是」。</div>}
        {(err || st.err) && <div className="mt-1.5 text-rose-300">{err || st.err}</div>}
        <div className="mt-1.5 text-slate-500">
          <button className="underline underline-offset-2 hover:text-slate-300" onClick={() => setManual((v) => !v)}>
            从机找不到主机?
          </button>
          {manual && <span className="ml-2">在从机页面的「手动输入主机地址」里填 {st.ip || "这台电脑的 IP"}(两台电脑要在同一个 Wi-Fi / 热点下)。</span>}
        </div>
      </div>
    </div>
  );
}

function SlavePanel({ st, send, err, onLobby, onSession }: { st: ClusterState; send: (t: string) => Promise<boolean>; err: string; onLobby: () => void; onSession: (s: Session) => void }) {
  const [ip, setIp] = useState("");
  const [shareErr, setShareErr] = useState("");
  const connected = st.role === "slave" && st.master.connected;
  const searching = st.seek.on && st.seek.state !== "done";
  const sas = st.sas || st.seek.sas;
  const cands = st.seek.cands.filter((c) => c.open);

  const pairWithBrowser = () => {
    setShareErr("");
    try {
      // must run synchronously inside this click: the browser only shows the screen-capture prompt then
      onSession(createSlave({ source: "screen" }));
    } catch (e) {
      setShareErr((e as Error).message || "无法开始共享");
    }
  };

  return (
    <Frame>
      <div className="text-center space-y-2 mb-6">
        <LinkBadge st={st} />
        <h1 className="text-2xl font-semibold pt-3">从机 · {st.name}</h1>
      </div>

      <div className="rounded-2xl border border-slate-800 bg-slate-900/70 p-5 space-y-4">
        {connected ? (
          <>
            <div className="flex items-start gap-3">
              <span className="mt-1 h-2.5 w-2.5 rounded-full bg-emerald-400 shrink-0" />
              <div>
                <div className="font-medium text-emerald-300">已连接主机 {st.master.name}</div>
                <div className="text-sm text-slate-400">{st.master.addr}{sas ? ` · 核对码 ${sas}(应与主机页面上的相同)` : ""}</div>
              </div>
            </div>
            <p className="text-sm text-slate-300">
              这台电脑现在听主机的:主机派来的任务会在这里自动执行。{st.win ? "本机屏幕正在以小画面实时发给主机。" : ""}执行任务时,这个页面窗口会自动最小化、做完后恢复。
            </p>
          </>
        ) : searching ? (
          <>
            <div className="flex items-center gap-3 text-sm text-slate-200">
              <Loader2 size={18} className="animate-spin text-fuchsia-300 shrink-0" />
              {st.seek.state === "pairing" ? "找到主机,正在配对…" : st.seek.state === "choose" ? "找到了多台主机,请选择:" : `正在局域网里寻找主机…(第 ${st.seek.rounds} 轮)`}
            </div>
            {st.seek.state === "choose" && (
              <div className="grid gap-2">
                {cands.map((c) => (
                  <button key={c.k} className="flex items-center justify-between rounded-lg border border-slate-700 bg-slate-800 hover:bg-slate-700 px-3 py-2 text-sm" onClick={() => void send(`/web pick ${c.k}`)}>
                    <span>{c.name || "未命名主机"}</span>
                    <span className="text-slate-400 font-mono text-xs">{c.k}</span>
                  </button>
                ))}
              </div>
            )}
            {st.seek.state === "searching" && (
              <ul className="text-xs text-slate-400 list-disc pl-5 space-y-1">
                <li>主机电脑也要运行 computer use,并在它的页面里点「主机」。</li>
                <li>两台电脑必须在同一个 Wi-Fi / 路由器 / 手机热点下。</li>
                {st.seek.err === "closed" && <li className="text-amber-300">已经找到主机,但它的配对已关闭:请在主机页面点「开启配对 15 分钟」。</li>}
              </ul>
            )}
            <form
              className="flex gap-2 pt-1"
              onSubmit={(e) => {
                e.preventDefault();
                if (ip.trim()) {
                  void send(`/web ip ${ip.trim()}`);
                  setIp("");
                }
              }}
            >
              <input value={ip} onChange={(e) => setIp(e.target.value)} placeholder="找不到?手动输入主机 IP,例如 192.168.1.5" className="flex-1 rounded-lg bg-slate-950 border border-slate-700 px-3 py-2 text-sm font-mono outline-none focus:border-violet-500" />
              <button className="rounded-lg bg-slate-800 hover:bg-slate-700 border border-slate-700 px-3 text-sm" type="submit">
                <Wifi size={14} className="inline mr-1" />
                连接
              </button>
            </form>
          </>
        ) : st.phase === "joining" ? (
          <div className="flex items-center gap-3 text-sm text-slate-200">
            <Loader2 size={18} className="animate-spin text-fuchsia-300" /> 正在加入主机…
          </div>
        ) : (
          <div className="space-y-2">
            <div className="flex items-center gap-3 text-sm text-slate-200">
              <Loader2 size={18} className="animate-spin text-amber-300 shrink-0" /> 正在连接主机 {st.master.addr || ""}…
            </div>
            {st.master.fault && <p className="text-xs text-amber-300 break-words">{st.master.fault}</p>}
            <p className="text-xs text-slate-500">主机还没启动或网络暂时不通时会一直自动重试。也可以点下面的「重新配对」。</p>
          </div>
        )}

        {!st.key && (
          <div className="rounded-lg border border-amber-500/30 bg-amber-500/10 p-3 text-xs text-amber-200 flex items-start gap-2">
            <Link2 size={14} className="mt-0.5 shrink-0" />
            <span>这台从机还没有自己的 DeepSeek key,所以主机暂时不会派任务给它。办法二选一:在主机页面勾选「借 key」;或在本机 PowerShell 窗口输入任意任务,按提示粘贴一次 key(只存在本机)。</span>
          </div>
        )}
        {(err || st.err) && <p className="text-sm text-rose-300 break-words">{err || st.err}</p>}
        {shareErr && <p className="text-sm text-rose-300">{shareErr}</p>}
      </div>

      <div className="mt-5 flex flex-wrap items-center justify-center gap-2 text-sm">
        <button className="rounded-lg bg-slate-800 hover:bg-slate-700 border border-slate-700 px-3 py-2 inline-flex items-center gap-1.5" onClick={() => void send("/web role slave new")}>
          <RefreshCw size={14} /> 重新配对
        </button>
        <button className="rounded-lg bg-slate-800 hover:bg-slate-700 border border-slate-700 px-3 py-2 inline-flex items-center gap-1.5" onClick={() => void send("/web role reset")}>
          <Unplug size={14} /> 重新选择角色
        </button>
        <button className="rounded-lg bg-slate-800 hover:bg-slate-700 border border-slate-700 px-3 py-2 inline-flex items-center gap-1.5" onClick={pairWithBrowser} title="可选:另外用浏览器共享屏幕并生成 px- 配对密码(原有功能)">
          <MonitorUp size={14} /> 同时用浏览器共享屏幕(可选)
        </button>
        <button className="rounded-lg px-3 py-2 text-slate-400 hover:text-slate-200 underline underline-offset-2" onClick={onLobby}>
          进入完整大厅
        </button>
      </div>
    </Frame>
  );
}
