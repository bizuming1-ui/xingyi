import { BookOpen, Check, CircleCheck, CircleX, Copy, ExternalLink, Loader2, Rocket, ShieldCheck, Stethoscope, TriangleAlert } from "lucide-react";
import { useMemo, useState, type ReactNode } from "react";
import pagesYaml from "../../../.github/workflows/pages.yml?raw";
import { initialChecks, runPreflight, type Check as CheckItem, type Verdict } from "../lib/preflight";
import { reachability } from "../lib/session";
import { useSettings } from "../lib/settings";
import { cn } from "../utils/cn";
import { Badge, Button, copyText, inputCls, Modal } from "./ui";

const KEY = "xingyi.guide.v1";

interface Saved {
  done: Record<string, boolean>;
  user: string;
  repo: string;
}

function load(): Saved {
  try {
    const v = JSON.parse(localStorage.getItem(KEY) ?? "null");
    if (v && typeof v === "object") return { done: v.done ?? {}, user: String(v.user ?? "bizuming1-ui"), repo: String(v.repo ?? "xingyi") };
  } catch {
    /* storage unavailable */
  }
  return { done: {}, user: "bizuming1-ui", repo: "xingyi" };
}

/** first visit only: the lobby opens the guide once */
export const guideSeen = () => {
  try {
    return localStorage.getItem(KEY + ".seen") === "1";
  } catch {
    return true;
  }
};
export const markGuideSeen = () => {
  try {
    localStorage.setItem(KEY + ".seen", "1");
  } catch {
    /* noop */
  }
};

const K = ({ children }: { children: ReactNode }) => <span className="font-mono text-[12px] px-1 py-0.5 rounded bg-slate-800 text-violet-200 border border-slate-700/70">{children}</span>;

function CodeBlock({ text, label }: { text: string; label: string }) {
  const [ok, setOk] = useState(false);
  return (
    <div className="rounded-lg border border-slate-700 bg-slate-950 overflow-hidden">
      <div className="flex items-center justify-between px-3 py-1.5 border-b border-slate-800 bg-slate-900/80">
        <span className="font-mono text-[11px] text-slate-400">{label}</span>
        <Button
          size="sm"
          onClick={() => {
            void copyText(text);
            setOk(true);
            setTimeout(() => setOk(false), 1600);
          }}
        >
          {ok ? <Check size={12} className="text-emerald-400" /> : <Copy size={12} />} {ok ? "已复制 Copied" : "复制 Copy"}
        </Button>
      </div>
      <pre className="max-h-52 overflow-auto p-3 text-[11px] leading-relaxed font-mono text-slate-300 whitespace-pre">{text}</pre>
    </div>
  );
}

const ICON: Record<CheckItem["state"], ReactNode> = {
  pending: <span className="h-4 w-4 rounded-full border border-slate-600" />,
  run: <Loader2 size={16} className="animate-spin text-sky-400" />,
  ok: <CircleCheck size={16} className="text-emerald-400" />,
  warn: <TriangleAlert size={16} className="text-amber-400" />,
  fail: <CircleX size={16} className="text-rose-400" />,
};

const VERDICT_TONE: Record<Verdict["level"], string> = {
  great: "border-emerald-500/40 bg-emerald-500/10 text-emerald-100",
  good: "border-emerald-500/30 bg-emerald-500/10 text-emerald-100",
  limited: "border-amber-500/40 bg-amber-500/10 text-amber-100",
  bad: "border-rose-500/40 bg-rose-500/10 text-rose-100",
};

function Preflight() {
  const [checks, setChecks] = useState<CheckItem[]>(initialChecks);
  const [verdict, setVerdict] = useState<Verdict | null>(null);
  const [busy, setBusy] = useState(false);
  const [ran, setRan] = useState(false);

  const run = async () => {
    setBusy(true);
    setRan(true);
    setVerdict(null);
    try {
      await runPreflight((c, v) => {
        setChecks(c);
        if (v) setVerdict(v);
      });
    } catch (e) {
      setVerdict({ level: "bad", title: "自检出错", text: String((e as Error).message ?? e) });
    }
    setBusy(false);
  };

  return (
    <div className="rounded-xl border border-slate-800 bg-slate-950/50 p-3.5 space-y-3">
      <div className="flex flex-wrap items-center gap-2">
        <Button variant="primary" onClick={run} disabled={busy}>
          {busy ? <Loader2 size={14} className="animate-spin" /> : <Stethoscope size={14} />} {ran ? "重新自检" : "一键自检 Run check"}
        </Button>
        <span className="text-xs text-slate-500">约 10 秒:检测你的网络能否让别人找到并看到你的屏幕。</span>
      </div>
      {ran && (
        <ul className="space-y-1.5">
          {checks.map((c) => (
            <li key={c.id} className="flex gap-2.5 text-sm">
              <span className="mt-0.5 shrink-0">{ICON[c.state]}</span>
              <div className="min-w-0">
                <div className="text-slate-200">{c.title}</div>
                {c.detail && <div className="text-xs text-slate-400 leading-relaxed break-words">{c.detail}</div>}
              </div>
            </li>
          ))}
        </ul>
      )}
      {verdict && (
        <div className={cn("rounded-lg border p-3 text-sm leading-relaxed", VERDICT_TONE[verdict.level])}>
          <div className="font-semibold flex items-center gap-1.5">
            <ShieldCheck size={15} /> {verdict.title}
          </div>
          <p className="text-xs mt-1 opacity-90">{verdict.text}</p>
        </div>
      )}
    </div>
  );
}

interface Step {
  id: string;
  title: string;
  auto?: boolean;
  body: ReactNode;
}

export function GuideDialog({ onClose }: { onClose: () => void }) {
  const [settings, set] = useSettings();
  const [saved, setSaved] = useState<Saved>(load);
  const persist = (s: Saved) => {
    setSaved(s);
    try {
      localStorage.setItem(KEY, JSON.stringify(s));
    } catch {
      /* noop */
    }
  };
  const toggle = (id: string) => persist({ ...saved, done: { ...saved.done, [id]: !saved.done[id] } });

  const user = saved.user.trim() || "你的用户名";
  const repo = saved.repo.trim() || "仓库名";
  const pagesUrl = `https://${user.toLowerCase()}.github.io/${repo}/`;
  const publicNow = reachability() === "public" || settings.publicUrl.trim().length > 0;

  const parts = useMemo(
    (): { title: string; who: string; steps: Step[] }[] => [
      {
        title: "第一部分 · 把它部署到 GitHub(只做一次,约 5 分钟)",
        who: "你(房主)",
        steps: [
          {
            id: "up",
            title: "把本项目文件上传到仓库根目录",
            body: (
              <ol className="list-decimal pl-5 space-y-1">
                <li>
                  浏览器打开 <K>github.com/{saved.user.trim() || "你的用户名"}/{repo}</K>,点 <K>Add file</K> → <K>Upload files</K>。
                </li>
                <li>
                  把项目里的 <K>src</K> 文件夹、<K>index.html</K>、<K>package.json</K>、<K>package-lock.json</K>、<K>tsconfig.json</K>、<K>vite.config.ts</K>、<K>README.md</K> 拖进去。<b className="text-amber-300">不要</b>上传 <K>node_modules</K> 和 <K>dist</K>。
                </li>
                <li>
                  页面底部点 <K>Commit changes</K>。(现有仓库的代码在 <K>analyze-and-optimize-xingyi/</K> 子文件夹里也没关系,工作流会自动找到;但文件放根目录最省心。)
                </li>
              </ol>
            ),
          },
          {
            id: "wf",
            title: "创建部署工作流文件 .github/workflows/pages.yml",
            body: (
              <div className="space-y-2">
                <p>
                  以「点」开头的文件夹用网页拖拽上传常被浏览器忽略,所以请手动创建:<K>Add file</K> → <K>Create new file</K>,在文件名框输入 <K>.github/workflows/pages.yml</K>(输入 <K>/</K> 会自动变成文件夹),把下面的内容整段粘贴进去,再点 <K>Commit changes</K>。
                </p>
                <p className="text-amber-200/90">必须在仓库的最外层(根目录)的 .github 里,放在子文件夹里不会运行。</p>
                <CodeBlock text={pagesYaml} label=".github/workflows/pages.yml" />
              </div>
            ),
          },
          {
            id: "pages",
            title: "开启 GitHub Pages",
            body: (
              <p>
                仓库页面 → <K>Settings</K> → 左侧 <K>Pages</K> → <K>Build and deployment</K> 下的 <K>Source</K> 选择 <K>GitHub Actions</K>(不是 Deploy from a branch)。选完即自动保存。
              </p>
            ),
          },
          {
            id: "wait",
            title: "等待部署变绿 ✓",
            body: (
              <p>
                点仓库顶部的 <K>Actions</K> 标签,最新一条 <K>Deploy to GitHub Pages</K> 转圈 → 约 1–2 分钟后出现绿色 ✓ 即成功。出现红色 ✗:点进去看哪一步报错(最常见是工作流放错了位置,或没有上传 package.json)。如果没有自动运行,点左侧该工作流 → <K>Run workflow</K>。
              </p>
            ),
          },
          {
            id: "url",
            title: "拿到公开网址,并填进来",
            auto: publicNow,
            body: (
              <div className="space-y-2.5">
                <p>
                  网址格式固定为 <K>https://用户名.github.io/仓库名/</K>。填入你的信息,自动算出:
                </p>
                <div className="grid grid-cols-2 gap-2">
                  <input className={inputCls} value={saved.user} onChange={(e) => persist({ ...saved, user: e.target.value.trim() })} placeholder="GitHub 用户名" spellCheck={false} />
                  <input className={inputCls} value={saved.repo} onChange={(e) => persist({ ...saved, repo: e.target.value.trim() })} placeholder="仓库名" spellCheck={false} />
                </div>
                <div className="flex flex-wrap items-center gap-2">
                  <span className="font-mono text-xs text-sky-300 break-all">{pagesUrl}</span>
                  <Button size="sm" onClick={() => void copyText(pagesUrl)}>
                    <Copy size={12} /> 复制
                  </Button>
                  <Button size="sm" variant="primary" onClick={() => set({ publicUrl: pagesUrl })}>
                    设为公开网址
                  </Button>
                  <a href={pagesUrl} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 text-xs text-sky-400 hover:text-sky-300">
                    <ExternalLink size={12} /> 打开看看
                  </a>
                </div>
                <p className="text-xs text-slate-400">
                  当前状态:{" "}
                  {reachability() === "public" ? (
                    <span className="text-emerald-300">你正在公开网址上,无需设置。</span>
                  ) : settings.publicUrl.trim() ? (
                    <span className="text-emerald-300">邀请链接将使用 {settings.publicUrl}</span>
                  ) : (
                    <span className="text-amber-300">还没有公开网址:现在这个页面(预览/本机)只有你自己能打开。</span>
                  )}
                </p>
              </div>
            ),
          },
          {
            id: "verify",
            title: "验证:换个网络打开",
            body: (
              <p>
                用手机(关闭 Wi-Fi、用流量)或另一台电脑打开上面的网址,能看到本页面就说明别人也能打开。<b>之后的所有操作请在这个公开网址里进行</b>,不要再用预览窗口。
              </p>
            ),
          },
        ],
      },
      {
        title: "第二部分 · 开始共享屏幕",
        who: "你(房主,用电脑)",
        steps: [
          {
            id: "room",
            title: "创建房间",
            body: (
              <p>
                首页左侧 <K>Create a room</K>:保持默认(<K>STUN</K> 模式,<K>Online invites</K> 开启),可选填密码,点 <K>Create room &amp; start</K>。
              </p>
            ),
          },
          {
            id: "share",
            title: "点 Share screen",
            body: (
              <p>
                右上角紫色按钮 <K>Share screen</K> → 浏览器弹窗里选 <K>整个屏幕</K> / <K>窗口</K> / <K>标签页</K> → 点 <K>共享</K>。想同时共享声音:选「标签页」并勾选「同时分享标签页音频」。macOS 若是黑屏:系统设置 → 隐私与安全性 → 屏幕录制,允许你的浏览器后重启浏览器。
              </p>
            ),
          },
          {
            id: "invite",
            title: "邀请对方",
            body: (
              <p>
                点顶栏 <K>Invite</K> → 复制 <K>Invite link</K>,通过微信 / QQ / 邮件发给对方(有密码要另外告诉对方)。窗口里「rendezvous channels online」显示 1 个以上即表示对方能找到你。
              </p>
            ),
          },
          {
            id: "keep",
            title: "保持这个标签页开着",
            body: (
              <p>
                房间运行在你的浏览器标签页里:<b className="text-amber-300">不要关闭它、不要让电脑休眠</b>。共享期间你可以切换到别的窗口工作,程序使用后台心跳保持连接。
              </p>
            ),
          },
        ],
      },
      {
        title: "第三部分 · 对方怎么看",
        who: "对方(观看者,任意网络)",
        steps: [
          {
            id: "open",
            title: "打开你发的链接",
            body: <p>电脑、手机都行。1–3 秒内自动进入房间;若设了密码,输入后点 <K>Join room</K>。</p>,
          },
          {
            id: "see",
            title: "等待画面",
            body: (
              <ul className="list-disc pl-5 space-y-1">
                <li>
                  左侧/上方显示 <K>Connecting to the stream…</K>,通常几秒内出现高清画面。
                </li>
                <li>
                  如果直连建立不了(对方网络很严格),约 <b>9 秒</b>后会自动切换到 <b>保底画面</b>:左上角出现 <Badge className="bg-amber-500/15 text-amber-200 border-amber-500/40">保底画面 · 低帧率</Badge>,约每秒 1 帧,但<b>一定能看到</b>。想立刻看到,点 <K>立即显示保底画面</K>。
                </li>
                <li>在后台持续尝试直连;一旦成功,自动切回高清,无需任何操作。</li>
              </ul>
            ),
          },
        ],
      },
    ],
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [saved, publicNow, settings.publicUrl],
  );

  const all = parts.flatMap((p) => p.steps);
  const doneCount = all.filter((s) => s.auto || saved.done[s.id]).length;

  const faq: [string, string][] = [
    ["对方打开链接显示 “Preview Unavailable” / 打不开", "邀请链接用了预览地址。回到第一部分第 5 步填好公开网址,再重新复制邀请链接。"],
    ["github.io 网址显示 404", "Pages 还没生效:确认第 3 步 Source 选的是 GitHub Actions,第 4 步 Actions 是绿色 ✓;等 1–2 分钟后强制刷新(Ctrl+F5)。"],
    ["对方提示 Room not found", "房主的标签页被关闭或电脑休眠了。房主保持标签页打开(必要时重新创建房间并发新链接)。"],
    ["一直停在 Connecting to rendezvous channels", "对方网络屏蔽了 MQTT 端口。换手机热点试试,或使用 Invite 里的「Offline invite code」手动交换两段文字。"],
    ["只能看到低帧率的保底画面", "这是正常的兜底,说明对方网络无法直连。想要流畅高清:设置 → TURN 添加中继(Cloudflare Realtime TURN、Metered 免费账号均可),双方都填;或把 3 个 VITE_TURN_* 加到仓库 Secrets 后重新部署。"],
    ["点 Share screen 没反应 / 提示 mediaDevices is undefined", "只有 https 页面和电脑端浏览器能共享屏幕。请用公开网址(https),并使用电脑上的 Chrome / Edge。手机只能观看。"],
  ];

  return (
    <Modal
      onClose={onClose}
      wide
      title={
        <>
          <BookOpen size={17} className="text-violet-400" /> 部署 &amp; 使用向导 · Step-by-step guide
        </>
      }
    >
      <div className="space-y-6">
        <div className="rounded-xl border border-violet-500/30 bg-violet-500/10 p-3.5 text-sm text-slate-200 leading-relaxed">
          <div className="font-semibold flex items-center gap-1.5 text-violet-200">
            <Rocket size={15} /> 目标:不同网络的人,一定能看到你的屏幕
          </div>
          <p className="text-xs text-slate-300 mt-1.5">
            <b>三层保障</b>:① 公开网址(GitHub Pages)让对方打得开 → ② 公共 MQTT / ntfy 通道让对方找到你的房间 → ③ 画面优先 WebRTC 高清直连(可配 TURN 中继),直连失败时自动改走加密通道的「保底画面」。前两层缺一不可,第三层自动兜底。
          </p>
        </div>

        <section className="space-y-2">
          <h3 className="text-sm font-semibold text-slate-100">先做一次自检</h3>
          <Preflight />
        </section>

        <div className="flex items-center gap-2 text-xs text-slate-400">
          <div className="flex-1 h-1.5 rounded-full bg-slate-800 overflow-hidden">
            <div className="h-full bg-emerald-500 transition-all" style={{ width: `${(doneCount / all.length) * 100}%` }} />
          </div>
          <span>
            已完成 {doneCount}/{all.length}
          </span>
        </div>

        {parts.map((p) => (
          <section key={p.title} className="space-y-2.5">
            <div className="flex flex-wrap items-center gap-2">
              <h3 className="text-sm font-semibold text-slate-100">{p.title}</h3>
              <Badge>{p.who}</Badge>
            </div>
            <ol className="space-y-2">
              {p.steps.map((s) => {
                const done = s.auto || saved.done[s.id];
                const n = all.indexOf(s) + 1;
                return (
                  <li key={s.id} className={cn("rounded-xl border p-3.5 transition-colors", done ? "border-emerald-500/30 bg-emerald-500/5" : "border-slate-800 bg-slate-950/40")}>
                    <div className="flex items-start gap-3">
                      <button
                        onClick={() => !s.auto && toggle(s.id)}
                        title={s.auto ? "自动检测" : "标记完成"}
                        className={cn("mt-0.5 h-6 w-6 shrink-0 rounded-full grid place-items-center text-xs font-bold border", done ? "bg-emerald-500 border-emerald-400 text-slate-950" : "border-slate-600 text-slate-400 hover:border-violet-400")}
                      >
                        {done ? <Check size={13} /> : n}
                      </button>
                      <div className="min-w-0 flex-1 space-y-1.5">
                        <div className="text-sm font-medium text-slate-100">{s.title}</div>
                        <div className="text-[13px] text-slate-300 leading-relaxed">{s.body}</div>
                      </div>
                    </div>
                  </li>
                );
              })}
            </ol>
          </section>
        ))}

        <section className="space-y-2">
          <h3 className="text-sm font-semibold text-slate-100">第四部分 · 还是不行?对照排查</h3>
          <div className="divide-y divide-slate-800 rounded-xl border border-slate-800 overflow-hidden">
            {faq.map(([q, a]) => (
              <div key={q} className="p-3 bg-slate-950/40">
                <div className="text-sm text-amber-200">{q}</div>
                <div className="text-xs text-slate-300 mt-1 leading-relaxed">{a}</div>
              </div>
            ))}
          </div>
        </section>

        <div className="flex justify-end">
          <Button variant="primary" onClick={onClose}>
            知道了 Got it
          </Button>
        </div>
      </div>
    </Modal>
  );
}
