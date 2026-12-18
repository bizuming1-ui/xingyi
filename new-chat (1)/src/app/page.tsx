const NEW_FILES = [
  "src/xingyi/lib/pair.ts",
  "src/xingyi/lib/slave.ts",
  "src/xingyi/lib/wall.ts",
  "src/xingyi/lib/selftest.ts",
  "src/xingyi/components/SlaveConsole.tsx",
  "src/xingyi/components/Wall.tsx",
  "src/xingyi/components/Simulator.tsx",
  "README-LINK.md",
];
const CHANGED = [
  ["src/xingyi/Shell.tsx", "新增 #/s #/w #/sim 三个页面入口(其余逻辑原样)"],
  ["src/xingyi/components/Lobby.tsx", "首页多三张入口卡片(从机 / 主机 / 模拟器)"],
  ["src/xingyi/lib/session.ts", "createRoom 增加可选 ownerName(默认行为不变)"],
];

export default function HomePage() {
  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 px-6 py-12">
      <div className="mx-auto max-w-3xl space-y-8">
        <header>
          <p className="text-sm tracking-widest text-emerald-300">XINGYI LINK · 下一代优化版</p>
          <h1 className="mt-2 text-3xl sm:text-4xl font-bold">从机网页一条指令 → 配对码 → 主机屏幕墙显示多台从机</h1>
          <p className="mt-3 text-slate-400">
            全程在网站里完成,不需要在 PowerShell 7 里运行任何指令。对 GitHub 仓库是纯增量更新:7 个新文件 + 3 个小改动,PowerShell / C# / C / C++ / Rust / Python 部分一个字节都没动。
          </p>
        </header>

        <section className="grid gap-3 sm:grid-cols-3">
          <a href="/xingyi/index.html#/s" className="rounded-2xl border border-emerald-500/30 bg-emerald-500/5 p-4 hover:bg-emerald-500/10">
            <div className="font-semibold">① 从机页面</div>
            <div className="text-xs text-slate-400 mt-1">输入 share → 得到配对码</div>
          </a>
          <a href="/xingyi/index.html#/w" className="rounded-2xl border border-violet-500/30 bg-violet-500/5 p-4 hover:bg-violet-500/10">
            <div className="font-semibold">② 主机屏幕墙</div>
            <div className="text-xs text-slate-400 mt-1">粘贴配对码 → 多台从机同屏</div>
          </a>
          <a href="/xingyi/index.html#/sim" className="rounded-2xl border border-amber-500/30 bg-amber-500/5 p-4 hover:bg-amber-500/10">
            <div className="font-semibold">③ 浏览器模拟器</div>
            <div className="text-xs text-slate-400 mt-1">一页模拟多从机 + 一键自检</div>
          </a>
        </section>

        <section className="rounded-2xl border border-slate-800 bg-slate-900/60 p-5 space-y-3">
          <h2 className="font-semibold">更新 GitHub 的步骤(约 3 分钟)</h2>
          <ol className="list-decimal list-inside space-y-1.5 text-sm text-slate-300">
            <li>
              下载补丁包 <a className="text-emerald-300 underline" href="/downloads/xingyi-link-patch.zip">xingyi-link-patch.zip</a> 并解压。
            </li>
            <li>打开 github.com/bizuming1-ui/xingyi → Add file → Upload files,把解压出的 <code>src</code> 文件夹和 <code>README-LINK.md</code> 整个拖进去(同名文件会被覆盖)→ Commit to main。</li>
            <li>等 Actions 里 “Deploy to GitHub Pages” 变绿(约 1 分钟),刷新你的网站。首页出现三张彩色卡片即更新成功。</li>
            <li>先点「浏览器模拟器」→「运行全流程自检」,应显示 ALL PASS;再用两台电脑实测。</li>
          </ol>
          <p className="text-xs text-slate-500">不需要改 package.json、不需要装新依赖、不需要重新生成 computer use / cu45。</p>
        </section>

        <section className="grid gap-4 sm:grid-cols-2 text-sm">
          <div className="rounded-2xl border border-slate-800 bg-slate-900/60 p-5">
            <h3 className="font-semibold mb-2">新增文件</h3>
            <ul className="font-mono text-xs space-y-1 text-emerald-200">
              {NEW_FILES.map((f) => (
                <li key={f}>+ {f}</li>
              ))}
            </ul>
          </div>
          <div className="rounded-2xl border border-slate-800 bg-slate-900/60 p-5">
            <h3 className="font-semibold mb-2">小改动的文件(覆盖)</h3>
            <ul className="space-y-2">
              {CHANGED.map(([f, d]) => (
                <li key={f}>
                  <div className="font-mono text-xs text-amber-200">~ {f}</div>
                  <div className="text-xs text-slate-400">{d}</div>
                </li>
              ))}
            </ul>
          </div>
        </section>

        <section className="rounded-2xl border border-slate-800 bg-slate-900/60 p-5 text-sm text-slate-300 space-y-2">
          <h3 className="font-semibold">已验证 / 诚实的边界</h3>
          <ul className="list-disc list-inside space-y-1 text-slate-400">
            <li>真实 Chromium 中验证:从机与主机分别在独立浏览器里,经公共中转(MQTT)配对,约 1 秒进入直播;两台从机同时显示;从机 stop / 再 share / 刷新网页后主机自动恢复;错误配对码会提示并自动重试。</li>
            <li>模拟器同页 4 台从机同时 WebRTC 直播,自检 10 项全部通过。</li>
            <li>浏览器安全规定:共享屏幕必须由从机用户在弹窗里亲手选择,网页无法(也不应)静默抓屏。选好后无需再操作。需要 https 地址(GitHub Pages 满足)。</li>
            <li>跨网络的严格 NAT 下会自动切换到原有的“保底画面”;想要高清可在设置里加 TURN。</li>
            <li>没有再叠加 C / Rust / Python:浏览器内这条链路只能用 TS;原有 native 层保持不变,避免“更大而不是更优”。</li>
          </ul>
        </section>
      </div>
    </main>
  );
}
