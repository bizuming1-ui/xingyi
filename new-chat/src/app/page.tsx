export const dynamic = "force-static";

const files = [
  { href: "/cu45/computer-use.txt", name: "computer use", saveAs: "computer use", tag: "必须", desc: "完整 PowerShell 7 安装块 CU 45.1(含 44.0 全部原功能 + 主从集群)。用它替换 GitHub 仓库根目录同名文件。" },
  { href: "/cu45/cu45.ps1", name: "cu45.ps1", saveAs: "cu45.ps1", tag: "可读明文", desc: "同一份代码的明文版(安装块解压出来的就是它),可直接 pwsh -File 运行或审阅。" },
  { href: "/cu45/README-CU45.md", name: "README-CU45.md", saveAs: "README-CU45.md", tag: "说明", desc: "诊断、修复、使用、排错、测试证据与边界。" },
  { href: "/cu45/README-append.md", name: "README-append.md", saveAs: "README-append.md", tag: "可选", desc: "追加到 GitHub README.md 末尾的说明文字。" },
  { href: "/cu45/cu45.cs", name: "cu45.cs", saveAs: "cu45.cs", tag: "源码", desc: "C# 核心:加密传输、UDP 发现、调度器、从机代理。" },
  { href: "/cu45/cluster.ps1", name: "cluster.ps1", saveAs: "cluster.ps1", tag: "源码", desc: "PowerShell 层:角色判定、角色词路由、调度循环、命令、自测。" },
];

const causes = [
  ["没有配对码 = 单机", "日志里没有任何 [cluster] 行:这台电脑是 SOLO,按设计不分派。现在会明确告诉你原因和该输入的命令。"],
  ["拆分入口不认\u201c主机/从机\u201d", "旧规则只认\u201c分别/同时/并行\u201d等词和英文分号,中文逗号写的\u201c在主机…,在从机…\u201d根本进不了拆分。现在角色词是一等信号。"],
  ["步骤里残留\u201c在从机…\u201d", "从机上的 AI 以为还有别的电脑,就去\u201c联系从机\u201d。现在每个步骤自动去掉角色词,只看到自己要做的事。"],
  ["电脑重名会串任务", "克隆系统的两台电脑同名时,按名字指定的步骤可能分错。现在重名自动改成 名字-2,精确名字优先。"],
];

const github = [
  ["computer use", "仓库根目录(无扩展名)", "必须:全选删除,粘贴新的完整内容,提交"],
  ["cu45/ 下的 cu45.ps1、src/*、build.py", "仓库 cu45/ 文件夹", "可选:让仓库完整、方便以后改"],
  ["README.md", "仓库根目录", "可选:末尾追加 README-append.md 的内容"],
  ["src/、package.json、index.html、pages.yml", "—", "不用动,网页无需重新部署"],
];

const evidence = [
  "44.0 部分与 45.0 逐行对比:13,204 行里只有文件头 2 行注释不同;44.0 自带 /test44 在新旧两版上结果逐项一致",
  "/test45 共 28 项全部通过:加密/篡改/错码、12 种角色判定、UDP 发现、错误配对码被拒、标签与指定电脑调度、依赖传递、掉线改派、计划校验、角色词路由、重名电脑、真实 CU-Run 端到端",
  "两个独立 pwsh 进程经真实 TCP + 加密通道联调:主机步骤在主机、从机步骤在从机,均完成;依赖句正确走规划器,规划器不可用时安全退回本机",
  "安装块:大小 + SHA-256 + 语法门;重复安装幂等;损坏的粘贴被拒绝;安装出的文件与 cu45.ps1 一致;重建结果逐字节相同",
];

const code = "rounded bg-slate-100 px-1";

export default function Home() {
  return (
    <main className="mx-auto max-w-5xl px-5 py-10">
      <header className="mb-8">
        <p className="text-sm font-medium text-indigo-600">bizuming1-ui/xingyi · Computer Use</p>
        <h1 className="mt-1 text-3xl font-bold tracking-tight">CU 45.1 主从集群版(修正版)</h1>
        <p className="mt-3 max-w-3xl text-slate-600">
          同一份 PowerShell 7 代码在每台电脑上运行,自己判断是主机、从机还是单机。你只对主机说话,
          甚至直接点名\u201c<strong>在主机…,在从机…</strong>\u201d,主机就按规则把每一部分发给对应的电脑,
          各做各的,最后汇总。<strong>加深而不是加肥</strong>:44.0 的代码一行未动。
        </p>
      </header>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">1 · 下载(文件夹 <code className={code}>cu45/dist/</code>)</h2>
        <ul className="mt-4 divide-y divide-slate-100">
          {files.map((f) => (
            <li key={f.href} className="flex flex-wrap items-center justify-between gap-3 py-3">
              <div className="min-w-0 flex-1">
                <div className="flex items-center gap-2">
                  <span className="font-mono text-sm font-semibold">{f.name}</span>
                  <span className="rounded-full bg-indigo-50 px-2 py-0.5 text-xs text-indigo-700">{f.tag}</span>
                </div>
                <p className="mt-1 text-sm text-slate-600">{f.desc}</p>
              </div>
              <a href={f.href} download={f.saveAs} className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-500">
                下载
              </a>
            </li>
          ))}
        </ul>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">2 · 需要更新 GitHub 里的哪些文件</h2>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full text-left text-sm">
            <thead className="text-slate-500">
              <tr><th className="py-2 pr-4">文件</th><th className="py-2 pr-4">位置</th><th className="py-2">操作</th></tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {github.map((g) => (
                <tr key={g[0]}><td className="py-2 pr-4 font-mono font-semibold">{g[0]}</td><td className="py-2 pr-4">{g[1]}</td><td className="py-2">{g[2]}</td></tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">3 · 运行(必须配对,否则就是单机)</h2>
        <ol className="mt-4 list-decimal space-y-3 pl-5 text-slate-700">
          <li>每台电脑(主机和所有从机)打开 <strong>PowerShell 7</strong>,整块粘贴 <code className={code}>computer use</code>,回车。</li>
          <li>你打字下任务的那台 = 主机:在 <code className={code}>Task &gt;</code> 输入 <code className={code}>/cluster init</code>,记下配对码。</li>
          <li>另一台 = 从机:输入 <code className={code}>/cluster join K7QM-4XD2-9PTA</code>(换成你的码)。</li>
          <li>在主机输入 <code className={code}>/cluster nodes</code>:看到从机 idle 且没有 <code className={code}>[no API key]</code> 即成功(从机需要自己的 DeepSeek key,或主机 <code className={code}>/cluster key share on</code>)。</li>
          <li>只对主机下需求,例如:<em>在主机新建一个记事本,输入你好吗,命名为bzm,保存在桌面,在从机新建一个记事本,输入中午好,命名为BZM,保存在桌面</em></li>
        </ol>
        <p className="mt-4 text-sm text-slate-600">
          命令:
          <code className={"mx-1 " + code}>/cluster</code>
          <code className={"mx-1 " + code}>/cluster who</code>
          <code className={"mx-1 " + code}>/all</code>
          <code className={"mx-1 " + code}>/on &lt;电脑名&gt;</code>
          <code className={"mx-1 " + code}>/par</code>
          <code className={"mx-1 " + code}>/solo</code>
          <code className={"mx-1 " + code}>/test45</code>
          。跨网段/VPN 时从机设 <code className={code}>CU45_MASTER=&lt;主机IP&gt;</code>。
        </p>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">4 · 为什么 45.0 没让主机和从机一起工作(已修复)</h2>
        <div className="mt-4 grid gap-3 md:grid-cols-2">
          {causes.map((r, i) => (
            <div key={r[0]} className="rounded-xl border border-slate-200 p-4">
              <span className="font-semibold">{i + 1}. {r[0]}</span>
              <p className="mt-2 text-sm text-slate-600">{r[1]}</p>
            </div>
          ))}
        </div>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">5 · 一句话怎么被分派</h2>
        <pre className="mt-4 overflow-x-auto rounded-xl bg-slate-900 p-4 text-xs leading-relaxed text-slate-100">{`你 ──一句话──▶ 主机
   ├ 点名了"在主机…在从机…"且互不依赖 ─▶ 规则直接拆分 (0 次 LLM, 毫秒级)
   ├ 带先后依赖 / 说法模糊 ─▶ DeepSeek 规划 (知道谁是 MASTER/主机, 谁是 SLAVE n/从机n)
   └ 简单任务 ─▶ 本机照旧执行 (= 44.0)
        ▼  每步自动去掉"在从机"字样, 只保留该电脑要做的事
   C# 调度器 (独立线程) ── AES-256 + HMAC 加密, 从机主动连主机
        ▼                          ▼
     主机自己                   从机 (C# Agent → 原 CU 引擎)
        └──── 结果回流 ▶ 依赖步骤拿到上游结果 ▶ 汇总 DONE`}</pre>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">6 · 原功能没被破坏的证据</h2>
        <ul className="mt-4 list-disc space-y-2 pl-5 text-slate-700">
          {evidence.map((e) => (<li key={e}>{e}</li>))}
        </ul>
      </section>

      <section className="rounded-2xl border border-amber-200 bg-amber-50 p-6">
        <h2 className="text-lg font-semibold text-amber-900">诚实的边界</h2>
        <ul className="mt-3 list-disc space-y-2 pl-5 text-sm text-amber-900">
          <li>测试在 Linux 的 PowerShell 7.7.1 上完成(替身引擎代替真实 GUI 自动化)。真实 Windows 记事本操作、真实 DeepSeek 规划质量、防火墙弹窗、路由器是否屏蔽 UDP 广播,需要你在自己的电脑上验证:两台电脑先各运行 <code>/test45</code>。</li>
          <li>日志里的 DAM 弹窗会干扰桌面自动化(44.0 引擎自身行为,未改动),测试前先关掉。</li>
          <li>只传文本结果,不在电脑间搬文件;不做公网 NAT 直连(用 VPN / Tailscale + CU45_MASTER);电脑时钟差超过 5 分钟会被拒绝。</li>
          <li>语言上只增加 PowerShell 7 + 内嵌 C#(CU 原本已有 C/C++/Rust/Python 的 /native 层);再叠加其他语言需要每台电脑装工具链,会破坏\u201c整块粘贴即运行\u201d。</li>
        </ul>
      </section>
    </main>
  );
}
