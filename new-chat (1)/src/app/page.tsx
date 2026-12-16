export const dynamic = "force-static";

const files = [
  {
    href: "/cu45-3/computer-use.txt",
    name: "computer use",
    note: "完整 PowerShell 7 安装块 CU 45.3(459 KB)。覆盖仓库根目录的 computer use。这是唯一必须更新的文件。",
    must: true,
  },
  { href: "/cu45-3/cluster.ps1", name: "cu45/src/cluster.ps1", note: "PowerShell 层源码(角色、路由、共享窗口、命令、自测)", must: false },
  { href: "/cu45-3/cu45.cs", name: "cu45/src/cu45.cs", note: "C# 内核源码(加密传输、调度器、监督、从机代理、窗口识别)", must: false },
  { href: "/cu45-3/build.py", name: "cu45/build.py", note: "可重现构建脚本", must: false },
  { href: "/cu45-3/cu45.ps1", name: "cu45/dist/cu45.ps1", note: "同一份代码的明文版(1,008,894 字节)", must: false },
  { href: "/cu45-3/README-CU45.md", name: "cu45/README-CU45.md", note: "完整说明:根因、改动、运行步骤、排错", must: false },
];

const causes = [
  ["句子没有“在”字", "“主机…，从机…”规则路由不认识,交给 LLM;LLM 给从机那一步加了硬标签 browser。", "规则路由现在认分句开头的主机/从机,不调用 LLM、不带标签。"],
  ["标签是硬条件", "从机浏览器探测漏判,哪怕你点了名,任务也在 0 秒内永久失败。", "名字决定谁能做,标签只是偏好;浏览器探测加强(注册表、默认处理程序、自带 Edge)。"],
  ["失败原因被合并", "没 key / 掉线 / 名字错 / 缺标签,日志里都是同一句话。", "逐台写明原因;暂时掉线或还没输 key 的从机有 90 秒宽限。"],
  ["没有任何监督", "从机卡在提示符、或认不出任务,主机会永远等下去。", "60 秒必须开始、10 分钟必须有进度;无法接收 20 秒内自报;按来源识别任务。"],
  ["共享窗口从未被最小化", "44.0 只找标题含 [Deck] 的窗口,而从机的共享页没链接到从机 CU,标题只是“房间号 · Xingyi 星驿”。", "从机识别页面自己的名字(浏览器窗口),任务开始最小化、结束一定恢复。"],
];

export default function HomePage() {
  return (
    <main className="mx-auto max-w-4xl px-5 py-10">
      <header className="mb-8">
        <p className="m-0 text-sm font-medium tracking-wide text-emerald-700">CU 45.2 → CU 45.3</p>
        <h1 className="mt-2 text-3xl font-semibold leading-tight text-slate-950 sm:text-4xl">
          从机最小化共享屏幕 · 一定做完任务
        </h1>
        <p className="mt-3 text-base text-slate-700">
          更深入、更优,而不是更大:44.0 部分(13,204 行)只有 2 行头注释不同;只改了 C# 内核和 PowerShell 集群层两个源文件。
          <span className="font-medium"> /test45 共 46 项全部通过。</span>
        </p>
      </header>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="m-0 text-xl font-semibold text-slate-950">完整 PowerShell 7 代码在哪里</h2>
        <p className="mt-2 text-slate-700">
          本项目文件夹 <code className="rounded bg-slate-100 px-1.5 py-0.5">CU45.3-deliverable/</code>,目录结构与你的 GitHub 仓库完全一致,按路径对应覆盖即可。
        </p>
        <ul className="mt-4 divide-y divide-slate-100">
          {files.map((f) => (
            <li key={f.href} className="flex flex-wrap items-start justify-between gap-3 py-3">
              <div className="min-w-0 flex-1">
                <p className="m-0 font-mono text-sm font-medium text-slate-900">
                  {f.name}
                  {f.must ? (
                    <span className="ml-2 rounded-full bg-emerald-100 px-2 py-0.5 font-sans text-xs text-emerald-800">必须更新</span>
                  ) : (
                    <span className="ml-2 rounded-full bg-slate-100 px-2 py-0.5 font-sans text-xs text-slate-600">建议同时更新</span>
                  )}
                </p>
                <p className="mt-1 text-sm text-slate-600">{f.note}</p>
              </div>
              <a
                href={f.href}
                download={f.name.split("/").pop()}
                className="shrink-0 rounded-lg bg-slate-900 px-3 py-1.5 text-sm text-white hover:bg-slate-700"
              >
                下载
              </a>
            </li>
          ))}
        </ul>
        <p className="mt-3 text-sm text-slate-600">
          不用动:src/、package.json、index.html、.github/workflows/pages.yml、new-chat/。网页不用重新部署。
          另有 <code className="rounded bg-slate-100 px-1 py-0.5">cu45/dist/computer use</code>(与根目录同一份,供 build.py 默认模板使用)在交付文件夹里。
        </p>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="m-0 text-xl font-semibold text-slate-950">运行日志里发生了什么,以及怎么修的</h2>
        <p className="mt-2 text-sm text-slate-700">
          日志:<code className="rounded bg-slate-100 px-1.5 py-0.5">no available computer can run it (wanted: MS-VWUAPGISZFRU, needs browser)</code>
          ——从机已连上,任务却在 0 秒内被永久判死。
        </p>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full min-w-[640px] border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-slate-200 text-slate-500">
                <th className="py-2 pr-3 font-medium">根因</th>
                <th className="py-2 pr-3 font-medium">发生了什么</th>
                <th className="py-2 font-medium">45.3 的处理</th>
              </tr>
            </thead>
            <tbody>
              {causes.map(([a, b, c]) => (
                <tr key={a} className="border-b border-slate-100 align-top">
                  <td className="py-2 pr-3 font-medium text-slate-900">{a}</td>
                  <td className="py-2 pr-3 text-slate-700">{b}</td>
                  <td className="py-2 text-slate-700">{c}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="mb-8 rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <h2 className="m-0 text-xl font-semibold text-slate-950">怎么运行(两台电脑各做各的)</h2>
        <ol className="mt-3 list-decimal space-y-2 pl-5 text-sm text-slate-700">
          <li>两台电脑各自在 PowerShell 7 里整块粘贴 <code className="rounded bg-slate-100 px-1 py-0.5">computer use</code> 并回车。</li>
          <li>主机:<code className="rounded bg-slate-100 px-1 py-0.5">/cluster fix</code>(一次)→ <code className="rounded bg-slate-100 px-1 py-0.5">/cluster init</code>,得到整行 /cluster join 码 IP。</li>
          <li>从机(它自己的 PowerShell 窗口,不是网页聊天):输入那整行,看到绿色 CONNECTED 后输入 DeepSeek key。</li>
          <li>
            从机上自检:<code className="rounded bg-slate-100 px-1 py-0.5">/cluster caps</code>;打开共享页后
            <code className="ml-1 rounded bg-slate-100 px-1 py-0.5">/cluster share</code>、
            <code className="ml-1 rounded bg-slate-100 px-1 py-0.5">/cluster share test</code>(最小化 3 秒再恢复);
            <code className="ml-1 rounded bg-slate-100 px-1 py-0.5">/test45</code>。
          </li>
          <li>主机:<code className="rounded bg-slate-100 px-1 py-0.5">/cluster nodes</code> 看到从机 idle,再下任务。</li>
        </ol>
        <p className="mt-3 rounded-lg bg-slate-50 p-3 text-sm text-slate-800">
          主机打开浏览,进入百度,搜索江门职业技术学院,从机打开浏览器,进入百度,搜索江门
        </p>
        <p className="mt-2 text-sm text-slate-600">应看到“按规则直接分派(不调用 LLM)”,两台各自动手,最后汇总。</p>
      </section>

      <footer className="text-sm text-slate-500">
        测试环境为 Linux 上的 PowerShell 7.4.6(真实 TCP/UDP/加密/调度,替身引擎)。真实 Windows 窗口最小化/恢复请用 /cluster share test 在你的电脑上验证。详见 README-CU45.md。
      </footer>
    </main>
  );
}
