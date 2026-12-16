export const dynamic = "force-static";

const files = [
  { href: "/cu45/computer-use.txt", name: "computer use  (完整 PowerShell 7 安装块 CU 45.2)", note: "⭐ 唯一必须更新的文件:全选 → 粘贴到 GitHub 仓库根目录的 “computer use”", size: "447,160 字节" },
  { href: "/cu45/cu45.ps1", name: "cu45.ps1  (同一份代码的明文版)", note: "新增到仓库 cu45/dist/cu45.ps1,可审阅 / diff / pwsh -File 运行", size: "980,090 字节" },
  { href: "/cu45/cluster.ps1", name: "cluster.ps1  (PowerShell 集群层)", note: "替换仓库 cu45/src/cluster.ps1", size: "" },
  { href: "/cu45/cu45.cs", name: "cu45.cs  (C# 网络/加密/调度核心)", note: "替换仓库 cu45/src/cu45.cs", size: "" },
  { href: "/cu45/build.py", name: "build.py  (可重现构建)", note: "替换仓库 cu45/build.py", size: "" },
  { href: "/cu45/README-CU45.md", name: "README-CU45.md  (完整说明)", note: "根因诊断、运行步骤、排错", size: "" },
];

const steps = [
  ["主机", "整块粘贴 computer use → 回车 → 输入 /cluster fix(一次,点“是”)→ 输入 /cluster init,记下它打印的整行 /cluster join 码 IP"],
  ["从机", "打开这台电脑自己的 PowerShell 7 窗口(不是浏览器、不是网页聊天!)→ 整块粘贴同一份 computer use → 在 Task > 后原样输入那一整行"],
  ["确认", "从机出现绿色 CONNECTED;主机输入 /cluster nodes,从机显示 idle 且没有 [no API key]"],
  ["下任务", "对主机说:在主机新建一个记事本,输入你好吗,命名为bzm,保存在桌面,在从机新建一个记事本,输入中午好,命名为BZM,保存在桌面"],
];

const causes = [
  ["join 输错地方", "截图里 /cluster join 是在网页聊天框里输入的,那里只有主机能用 / 命令。必须在从机自己的 PowerShell 窗口输入。"],
  ["防火墙", "手机热点 / 公共 Wi-Fi 是 Public 网络,入站被拦。主机输入 /cluster fix 一次放行 TCP 17346 + UDP 17345。"],
  ["广播被拦", "直接带主机 IP:/cluster join 码 IP,不再依赖 UDP 广播;虚拟网卡 IP 不再被推荐。"],
  ["失败是静默的", "现在从机会报告 CONNECTED 或逐地址原因,主机会显示被拒绝的 PC(配对码不同 / 时钟差),/cluster diag 两侧诊断。"],
  ["从机没有 key", "join 成功后当场询问一次 DeepSeek key,否则主机不会给它分任务。"],
];

export default function HomePage() {
  return (
    <main className="mx-auto max-w-4xl px-5 py-10">
      <p className="text-sm uppercase tracking-widest text-slate-500">星驿 xingyi · CU 45.2</p>
      <h1 className="mt-2 text-3xl font-semibold text-slate-950">主从集群:连得上、看得见、修得好</h1>
      <p className="mt-3 text-slate-700">
        44.0 的全部功能保持不变(44.0 部分仅 3 行差异)。本版只加深“主机 ↔ 从机”的连接与协同:主机下达命令后,主机操控主机电脑,从机操控从机电脑。
      </p>

      <h2 className="mt-8 text-xl font-semibold">下载</h2>
      <ul className="mt-3 space-y-3">
        {files.map((f) => (
          <li key={f.href} className="rounded-2xl bg-white p-4 shadow-sm">
            <a className="font-medium text-indigo-700 underline" href={f.href} download>
              {f.name}
            </a>
            {f.size ? <span className="ml-2 text-xs text-slate-500">{f.size}</span> : null}
            <p className="mt-1 text-sm text-slate-600">{f.note}</p>
          </li>
        ))}
      </ul>

      <h2 className="mt-8 text-xl font-semibold">怎么运行</h2>
      <ol className="mt-3 space-y-2">
        {steps.map(([t, d], i) => (
          <li key={t} className="rounded-2xl bg-white p-4 shadow-sm">
            <span className="mr-2 inline-block rounded-full bg-indigo-600 px-2 text-sm text-white">{i + 1}</span>
            <b>{t}</b>:<span className="text-slate-700">{d}</span>
          </li>
        ))}
      </ol>

      <h2 className="mt-8 text-xl font-semibold">为什么之前连不上</h2>
      <div className="mt-3 grid gap-3 sm:grid-cols-2">
        {causes.map(([t, d]) => (
          <div key={t} className="rounded-2xl bg-white p-4 shadow-sm">
            <b>{t}</b>
            <p className="mt-1 text-sm text-slate-700">{d}</p>
          </div>
        ))}
      </div>
    </main>
  );
}
