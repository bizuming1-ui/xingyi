const files = [
  { href: "/cu45/computer-use.txt", name: "computer use", saveAs: "computer use", tag: "必须", desc: "完整 PowerShell 7 安装块 CU 45.0(含 44.0 全部原功能 + 主从集群)。用它替换 GitHub 根目录同名文件。" },
  { href: "/cu45/cu45.ps1", name: "cu45.ps1", saveAs: "cu45.ps1", tag: "可读明文", desc: "同一份代码的明文版(安装块解压出来的就是它),可直接 pwsh -File 运行或审阅。" },
  { href: "/cu45/README-CU45.md", name: "README-CU45.md", saveAs: "README-CU45.md", tag: "说明", desc: "完整的设计、使用、安全、测试证据与边界说明。" },
  { href: "/cu45/README-append.md", name: "README-append.md", saveAs: "README-append.md", tag: "可选", desc: "追加到 GitHub README.md 末尾的说明文字。" },
  { href: "/cu45/cu45.cs", name: "cu45.cs", saveAs: "cu45.cs", tag: "源码", desc: "C# 核心:加密传输、UDP 发现、调度器、从机代理。" },
  { href: "/cu45/cluster.ps1", name: "cluster.ps1", saveAs: "cluster.ps1", tag: "源码", desc: "PowerShell 层:角色判定、任务拆分、调度循环、命令、自测。" },
];

const roleRules = [
  ["1", "你明确指定", "CU45_ROLE=master|slave|solo,或安装目录里的 cu45-master / cu45-slave 启动器", "最高优先"],
  ["2", "证据:同配对码的主机应答", "启动时发 UDP 探测;只有持有同一配对码的主机能返回带密钥指纹的应答 → 本机是从机", "无法冒充"],
  ["3", "保存的角色 / 无人应答", "上次是从机 → 仍是从机(期间当单机用);否则 → 成为主机", "自动"],
  ["4", "没有配对码", "单机 solo = 44.0 原样,不开任何网络端口", "零风险默认"],
];

const github = [
  ["computer use", "仓库根目录(无扩展名)", "必须:全选删除,粘贴新的完整内容,提交"],
  ["README.md", "仓库根目录", "可选:末尾追加 README-append.md 的内容"],
  ["src/、package.json、index.html、pages.yml", "—", "不用动。集群输出走原来的 CU 输出流,网页右侧聊天里自动可见,无需重新部署 Pages"],
];

const evidence = [
  "对 44.0 原脚本删除 0 行(只在头部加 2 行说明、末尾追加集群层),CU45=off 完全等于 44.0",
  "44.0 自带 /test44 的 22 项自测,在原脚本与 45.0 上逐项一致",
  "/test45 共 17 项全部通过:加密/篡改/错码、12 种角色判定、UDP 发现、错误配对码被拒、标签与指定电脑调度、依赖结果传递、掉线改派、计划校验、真实 Orchestrate 端到端",
  "两个独立 pwsh 进程真实联调:一个自动成为主机,另一个凭证据自动成为从机,3 步带依赖任务全部完成,从机进度实时回传",
  "安装块:大小 + SHA-256 + 语法门;重复安装幂等;被损坏的粘贴会被拒绝",
];

export default function Home() {
  return (
    <main className="mx-auto max-w-5xl px-5 py-10">
      <header className="mb-8">
        <p className="text-sm font-medium text-indigo-600">bizuming1-ui/xingyi · Computer Use</p>
        <h1 className="mt-1 text-3xl font-bold tracking-tight">CU 45.0 主从集群版</h1>
        <p className="mt-3 max-w-3xl text-slate-600">
          在 CU 44.0 的基础上<strong>加深而不是加肥</strong>:同一份 PowerShell 7 代码在每台电脑上运行,自己判断是主机、从机还是单机。
          你只对主机下<strong>一个</strong>需求,主机判断值不值得拆分、拆成带依赖的步骤,再分给最合适且空闲的电脑(包括它自己),最后汇总结果。
        </p>
      </header>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">1 · 下载(文件夹 <code className="rounded bg-slate-100 px-1.5 py-0.5 text-sm">cu45/dist/</code>)</h2>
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
        <h2 className="text-xl font-semibold">3 · 运行(3 步)</h2>
        <ol className="mt-4 list-decimal space-y-3 pl-5 text-slate-700">
          <li>每台电脑(主机和所有从机)打开 <strong>PowerShell 7</strong>,整块粘贴 <code className="rounded bg-slate-100 px-1">computer use</code>,回车 —— 与以前完全一样。</li>
          <li>你平时打字下任务的那台 = 主机:在 <code className="rounded bg-slate-100 px-1">Task &gt;</code> 输入 <code className="rounded bg-slate-100 px-1">/cluster init</code>,记下配对码(只显示在该窗口)。</li>
          <li>其它电脑 = 从机:输入 <code className="rounded bg-slate-100 px-1">/cluster join K7QM-4XD2-9PTA</code>。之后每台电脑下次启动自己就知道自己是谁。</li>
        </ol>
        <p className="mt-4 text-sm text-slate-600">
          然后只对主机下一个需求即可。简单任务不会被拆分,与 44.0 一模一样地在本机执行。命令:
          <code className="mx-1 rounded bg-slate-100 px-1">/cluster</code>
          <code className="mx-1 rounded bg-slate-100 px-1">/all</code>
          <code className="mx-1 rounded bg-slate-100 px-1">/on &lt;电脑名&gt;</code>
          <code className="mx-1 rounded bg-slate-100 px-1">/par</code>
          <code className="mx-1 rounded bg-slate-100 px-1">/solo</code>
          <code className="mx-1 rounded bg-slate-100 px-1">/test45</code>
        </p>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">4 · 同一份代码如何分辨主机 / 从机</h2>
        <div className="mt-4 grid gap-3 md:grid-cols-2">
          {roleRules.map((r) => (
            <div key={r[0]} className="rounded-xl border border-slate-200 p-4">
              <div className="flex items-center justify-between">
                <span className="font-semibold">{r[0]}. {r[1]}</span>
                <span className="rounded-full bg-emerald-50 px-2 py-0.5 text-xs text-emerald-700">{r[3]}</span>
              </div>
              <p className="mt-2 text-sm text-slate-600">{r[2]}</p>
            </div>
          ))}
        </div>
        <p className="mt-4 text-sm text-slate-600">随时用 <code className="rounded bg-slate-100 px-1">/cluster who</code> 查看"我是谁、为什么"。跨网段/VPN 时从机设 <code className="rounded bg-slate-100 px-1">CU45_MASTER=&lt;主机IP&gt;</code>。</p>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="text-xl font-semibold">5 · 架构</h2>
        <pre className="mt-4 overflow-x-auto rounded-xl bg-slate-900 p-4 text-xs leading-relaxed text-slate-100">{`你 ──一个需求──▶ 主机 (PowerShell 7)
                  │ 廉价规则:值得拆吗?(不值得 → 本机照旧执行 = 44.0)
                  │ DeepSeek 拆成带依赖的步骤 (校验: 无环 / 步数 / 标签)
                  ▼
        C# 调度器 Hub (独立线程, 主机忙时照样派活)
        打分 = 核数 × 实测速度 × 负载 · 标签 · 指定电脑 · DAG 依赖
          │            │ AES-256+HMAC 加密长轮询 (从机主动连主机)
          ▼            ▼
      主机自己      从机 A / B / C ... (C# Agent 线程 → 与网页同一条输入队列 → 原 CU 引擎执行)
          └──── 结果文本回流 ▶ 依赖步骤自动拿到上游结果 ▶ 汇总 DONE`}</pre>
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
          <li>测试在 Linux 的 PowerShell 7.7.1 上完成(用替身引擎代替真实 GUI 自动化)。真实 Windows 桌面操作、真实 DeepSeek 的拆分质量、防火墙弹窗、路由器是否屏蔽 UDP 广播,需要你在自己的电脑上验证:先在两台电脑上各运行 <code>/test45</code>。</li>
          <li>只传文本结果,不在电脑间搬文件;不做公网 NAT 直连(请用 VPN / Tailscale + CU45_MASTER);电脑时钟差超过 5 分钟会被拒绝。</li>
          <li>网页(React)没有改动,所以集群信息以文字出现在聊天里,没有节点面板。</li>
          <li>语言上只增加 PowerShell 7 + 内嵌 C#(CU 原本已有 C/C++/Rust/Python 的 /native 层);不再叠加 Go 等需要额外工具链的语言,否则会破坏"整块粘贴即运行"。</li>
        </ul>
      </section>
    </main>
  );
}
