export const dynamic = "force-static";

const files: { path: string; href: string; note: string; must?: boolean }[] = [
  { path: "computer use", href: "/cu46/computer use", note: "GitHub 根目录同名文件 → 覆盖(唯一必须更新的文件)。整块粘贴进 PowerShell 7 即安装运行。", must: true },
  { path: "cu45/dist/cu45.ps1", href: "/cu46/cu45/dist/cu45.ps1", note: "完整展开的 PowerShell 7 脚本(44.0 + 45.3 集群 + 46.0 EDA)" },
  { path: "cu45/dist/computer use", href: "/cu46/cu45/dist/computer use", note: "新增:build.py 的模板" },
  { path: "cu45/src/eda.ps1", href: "/cu46/cu45/src/eda.ps1", note: "新增:EDA 层(PowerShell)" },
  { path: "cu45/src/eda.cs", href: "/cu46/cu45/src/eda.cs", note: "新增:内置 EasyEDA 桥(C#)" },
  { path: "cu45/build.py", href: "/cu46/cu45/build.py", note: "覆盖:可重复构建" },
  { path: "cu45/README-CU46.md", href: "/cu46/README-CU46.md", note: "新增:说明、证据、边界" },
];

export default function HomePage() {
  return (
    <main className="mx-auto min-h-screen max-w-3xl px-6 py-12 text-slate-800">
      <p className="text-sm uppercase tracking-[0.08em] text-slate-500">xingyi / CU 46.0</p>
      <h1 className="mt-3 text-3xl font-semibold text-slate-950">AI 直接操控嘉立创EDA 专业版:新建工程 → 原理图 → PCB</h1>
      <p className="mt-4 text-slate-700">
        46.0 是 45.3 的加深版:44.0 与集群代码一字节未动,只新增 EDA 层(内置 C# 桥 + 官方 API 文档闭环智能体)。
        <code className="mx-1 rounded bg-slate-100 px-1">CU46=off</code>= 精确的 45.3。
      </p>

      <h2 className="mt-8 text-xl font-semibold">下载 / 需要更新到 GitHub 的文件</h2>
      <ul className="mt-3 divide-y divide-slate-200 rounded-xl border border-slate-200 bg-white">
        {files.map((f) => (
          <li key={f.path} className="flex flex-col gap-1 px-4 py-3">
            <a className="font-mono text-blue-700 underline" href={f.href} download>
              {f.path}
              {f.must ? <span className="ml-2 rounded bg-amber-100 px-2 py-0.5 text-xs text-amber-800">必须</span> : null}
            </a>
            <span className="text-sm text-slate-600">{f.note}</span>
          </li>
        ))}
      </ul>
      <p className="mt-3 text-sm text-slate-600">不用动:cu45/src/cluster.ps1、cu45/src/cu45.cs(与 45.3 逐字节相同)、src/、index.html、package.json、workflow。</p>

      <h2 className="mt-8 text-xl font-semibold">运行</h2>
      <ol className="mt-3 list-decimal space-y-1 pl-6 text-slate-700">
        <li>嘉立创EDA 专业版保持打开,扩展 Run API Gateway 已启用。</li>
        <li>把 <code>computer use</code> 整块粘贴进 PowerShell 7 回车。</li>
        <li>
          在 <code>Task &gt;</code> 后说:<code>用嘉立创EDA新建工程,画一个555闪烁LED电路的原理图和PCB</code>,或 <code>/eda …</code>
        </li>
        <li>自检:<code>/test46</code>、<code>/test45</code>;排错:<code>/eda status</code>。</li>
      </ol>
    </main>
  );
}
