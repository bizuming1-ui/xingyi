const files = [
  {
    href: "/cu47/computer-use.ps1",
    name: "computer use(粘贴即安装并运行)",
    note: "497 KB · 完整 PowerShell 7 代码 = 44.0 全部功能 + 45.3 集群 + 46.0 EDA + 47.0 加深。整块复制,粘贴进 PowerShell 7,回车。",
    main: true,
  },
  {
    href: "/cu47/cu47-full.ps1",
    name: "cu47-full.ps1(展开后的完整脚本)",
    note: "1.1 MB · 与上面解出的内容逐字节相同(SHA-256 D746DCD9…)。",
    main: false,
  },
  { href: "/cu47/eda.cs", name: "eda.cs(C# 桥源码)", note: "纯 TCP 的 EasyEDA 桥:握手、监督、自愈、宽限期。", main: false },
  { href: "/cu47/eda.ps1", name: "eda.ps1(PowerShell EDA 层源码)", note: "随 CU 启动、doctor、智能体、自测。", main: false },
];

const causes = [
  ["桥没在跑", "46.0 要等第一次画图请求才启动桥;47.0 随 CU 启动(主机/从机/单机都一样),退出才关。"],
  ["Windows HTTP.sys 问题", "桥改为纯 TCP 套接字(127.0.0.1 + [::1]),不再使用 HttpListener。"],
  ["系统代理(Clash 等)", "所有探测与请求都绕过代理;10 个端口用原始套接字并行探测。"],
  ["监听器悄悄失效", "监督线程每 4 秒自检,连续失败即重新绑定。"],
  ["执行中途断线", "扩展重连后会重发结果;桥给 30 秒宽限接住,不丢、不重复执行。"],
  ["端口被保留/占用", "/eda doctor 读取 Windows 保留端口段和占用进程,给出修复命令。"],
  ["EDA 一侧未开放", "桥统计扩展每次敲门:0 次 = 扩展没来(检查「允许外部交互」等);并给出 5 步清单。"],
];

const steps = [
  "两台电脑都装 PowerShell 7、嘉立创EDA 专业版 和扩展 Run API Gateway,并在 高级 → 扩展管理器 勾选「允许外部交互」。",
  "每台电脑把 computer use 整块粘贴进 PowerShell 7 回车。看到 [eda] bridge ready on 127.0.0.1:49620 后,打开(或保持打开)嘉立创EDA。",
  "EDA 里提示 Bridge connected (port 49620) 即成功;想立刻连:顶部菜单 API Gateway → 重新连接。",
  "输入 /eda status 验证;任何异常输入 /eda doctor。",
  "主机:/cluster fix → /cluster init;从机(它自己的窗口):/cluster join 码 主机IP。",
  "说话即可:「在主机用嘉立创EDA画A板的原理图和PCB,在从机用嘉立创EDA画B板的原理图和PCB」。先用小需求(555 闪烁灯)验证。",
];

export default function HomePage() {
  return (
    <main className="mx-auto w-full max-w-4xl px-6 py-12">
      <header>
        <p className="text-sm font-medium uppercase tracking-widest text-emerald-700">xingyi · CU 47.0</p>
        <h1 className="mt-3 text-4xl font-semibold leading-tight text-slate-950">
          嘉立创EDA 桥接「随 CU 启动、永不丢失」版
        </h1>
        <p className="mt-4 text-lg text-slate-700">
          更深入、更优,而不是更大:44.0 的 13,204 行引擎只有 2 行头注释不同;主机与从机各自在本机启动桥,
          各连各的嘉立创EDA 专业版,不再出现「未找到 Bridge 服务」。
        </p>
      </header>

      <section className="mt-10">
        <h2 className="text-2xl font-semibold text-slate-950">下载(完整 PowerShell 7 代码)</h2>
        <ul className="mt-4 grid gap-3">
          {files.map((f) => (
            <li key={f.href}>
              <a
                href={f.href}
                download
                className={
                  "block rounded-2xl border p-4 transition hover:shadow-md " +
                  (f.main ? "border-emerald-600 bg-emerald-50" : "border-slate-200 bg-white")
                }
              >
                <span className="font-semibold text-slate-950">{f.name}</span>
                <span className="mt-1 block text-sm text-slate-600">{f.note}</span>
                <span className="mt-1 block font-mono text-xs text-slate-500">{f.href}</span>
              </a>
            </li>
          ))}
        </ul>
        <p className="mt-4 rounded-xl bg-white p-4 text-sm text-slate-700 shadow-sm">
          项目内文件夹:<code className="font-mono">cu47/dist/computer use</code>(粘贴即运行)、
          <code className="font-mono">cu47/dist/cu45.ps1</code>(展开版)、
          <code className="font-mono">cu47/src/</code>(源码)、<code className="font-mono">cu47/README-CU47.md</code>。
          安装后位于 <code className="font-mono">%LocalAppData%\cu45\cu.ps1</code>,旧版自动备份为 cu.ps1.prev。
        </p>
      </section>

      <section className="mt-12">
        <h2 className="text-2xl font-semibold text-slate-950">「未找到 Bridge 服务」的 7 个根因与对策</h2>
        <div className="mt-4 overflow-hidden rounded-2xl border border-slate-200 bg-white">
          {causes.map(([t, d], i) => (
            <div key={t} className={"grid gap-1 p-4 sm:grid-cols-[11rem_1fr] " + (i ? "border-t border-slate-100" : "")}>
              <div className="font-semibold text-slate-900">{t}</div>
              <div className="text-sm text-slate-700">{d}</div>
            </div>
          ))}
        </div>
      </section>

      <section className="mt-12">
        <h2 className="text-2xl font-semibold text-slate-950">怎么运行</h2>
        <ol className="mt-4 grid gap-3">
          {steps.map((s, i) => (
            <li key={i} className="flex gap-3 rounded-2xl bg-white p-4 shadow-sm">
              <span className="grid h-7 w-7 shrink-0 place-items-center rounded-full bg-emerald-600 text-sm font-semibold text-white">
                {i + 1}
              </span>
              <span className="text-sm text-slate-800">{s}</span>
            </li>
          ))}
        </ol>
      </section>

      <section className="mt-12 rounded-2xl bg-slate-900 p-6 text-slate-100">
        <h2 className="text-xl font-semibold">验证(本次真实运行,PowerShell 7.4.6)</h2>
        <ul className="mt-3 list-disc space-y-1 pl-5 text-sm text-slate-300">
          <li>/test47:28 项全部通过(桥、握手、断线续传、死代理、自愈、doctor、路由、智能体……)</li>
          <li>/test45:46 项全部通过(集群功能与 45.3 完全一致)</li>
          <li>Node 22 真实 WebSocket 客户端、curl(127.0.0.1 / localhost / [::1])交叉验证</li>
          <li>安装块:大小 + SHA-256 + 语法门;真实 pty 交互运行通过</li>
        </ul>
        <p className="mt-3 text-xs text-slate-400">
          边界:嘉立创EDA 一侧的「扩展是否启用、是否勾选允许外部交互」只能由你在 EDA 内确认;CU 侧永远在线并用 /eda doctor 精确指出缺哪一步。
        </p>
      </section>
    </main>
  );
}
