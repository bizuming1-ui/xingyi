import { createHash } from "node:crypto";
import { readFileSync, statSync } from "node:fs";
import path from "node:path";
import { CopyButton } from "./copy-button";

export const dynamic = "force-static";

const ROOT = path.join(process.cwd(), "public", "cu48");

type Item = { file: string; title: string; note: string };

const ITEMS: Item[] = [
  {
    file: "computer-use.ps1",
    title: "安装块(整块粘贴进 PowerShell 7)",
    note: "= 仓库根目录的 computer use。校验大小 + SHA-256 + 语法门后才写入。",
  },
  {
    file: "cu48-full.ps1",
    title: "展开后的完整脚本",
    note: "44.0 全部功能 + 45.3 集群 + 46/47 EDA 桥 + 48.0 确定性建图。",
  },
  { file: "src/eda.ps1", title: "源码 eda.ps1", note: "48.0 唯一改动的源文件。" },
  { file: "build.py", title: "build.py", note: "python3 build.py 可复现构建。" },
  { file: "README-CU48.md", title: "README-CU48.md", note: "完整说明、证据与边界。" },
  { file: "tests/mock-eda-test.js", title: "模拟 EDA 测试", note: "node 运行 H.build 端到端测试。" },
];

function info(file: string) {
  const p = path.join(ROOT, file);
  const buf = readFileSync(p);
  return {
    size: statSync(p).size,
    sha: createHash("sha256").update(buf).digest("hex"),
  };
}

const fmt = (n: number) => (n > 1024 * 1024 ? (n / 1024 / 1024).toFixed(2) + " MB" : (n / 1024).toFixed(1) + " KB");

export default function HomePage() {
  const rows = ITEMS.map((it) => ({ ...it, ...info(it.file) }));

  return (
    <main className="mx-auto max-w-4xl px-6 py-12">
      <p className="text-sm uppercase tracking-[0.08em] text-slate-500">星驿 Xingyi · Computer Use</p>
      <h1 className="mt-2 text-4xl font-semibold text-slate-950">CU 48.0 — 嘉立创EDA 确定性建图版</h1>
      <p className="mt-3 text-slate-700">
        在 47.0 基础上<strong>加深而不是加肥</strong>:44.0 引擎逐行对比只有 2 行头注释不同。
        修复了“打开浏览器…进入嘉立创EDA…画原理图”被误判成点鼠标的问题;没有 EDA 窗口时自动打开网页版;
        原理图由 <code className="rounded bg-slate-200 px-1">H.build</code> 在 EDA 内确定性生成,并用网表读回校验(缺脚 / 断网 / 短接)。
      </p>

      <section className="mt-8 rounded-2xl bg-white p-6 shadow">
        <h2 className="text-xl font-semibold">三步运行</h2>
        <ol className="mt-3 list-decimal space-y-2 pl-6 text-slate-800">
          <li>
            安装 PowerShell 7:<code className="rounded bg-slate-200 px-1">winget install --id Microsoft.PowerShell -e</code>
          </li>
          <li>嘉立创EDA(桌面版或 pro.lceda.cn/editor)启用扩展 <b>Run API Gateway</b>,勾选 <b>允许外部交互</b>。</li>
          <li>点下面的按钮复制安装脚本,粘贴到 PowerShell 7 回车;然后直接说话或输入 <code className="rounded bg-slate-200 px-1">/eda 画一个555闪烁LED电路</code>。</li>
        </ol>
        <div className="mt-5 flex flex-wrap items-center gap-3">
          <CopyButton href="/cu48/computer-use.ps1" label="复制安装脚本(505 KB)" />
          <a
            href="/cu48/computer-use.ps1"
            download="computer use"
            className="rounded-xl border border-slate-300 px-5 py-3 text-sm font-semibold hover:bg-slate-50"
          >
            下载 computer use
          </a>
        </div>
        <p className="mt-4 text-sm text-slate-600">
          文件位置:项目内 <code className="rounded bg-slate-200 px-1">public/cu48/</code>;安装后在{" "}
          <code className="rounded bg-slate-200 px-1">%LocalAppData%\cu45\cu.ps1</code>(旧版自动备份为 cu.ps1.prev)。
        </p>
      </section>

      <section className="mt-6 rounded-2xl bg-white p-6 shadow">
        <h2 className="text-xl font-semibold">文件与校验</h2>
        <ul className="mt-3 divide-y divide-slate-200">
          {rows.map((r) => (
            <li key={r.file} className="py-3">
              <div className="flex flex-wrap items-baseline justify-between gap-2">
                <a className="font-medium text-emerald-700 hover:underline" href={`/cu48/${r.file}`} download>
                  {r.title}
                </a>
                <span className="text-sm text-slate-500">
                  {r.file} · {fmt(r.size)}
                </span>
              </div>
              <p className="text-sm text-slate-600">{r.note}</p>
              <p className="break-all font-mono text-xs text-slate-400">sha256 {r.sha}</p>
            </li>
          ))}
        </ul>
      </section>

      <section className="mt-6 rounded-2xl bg-amber-50 p-6 text-sm text-amber-900">
        <h2 className="text-base font-semibold">诚实的边界</h2>
        <p className="mt-2">
          验证在 PowerShell 7.4.6(Linux)+ Node 模拟 EDA 中完成:路由、桥、构建、安装、H.build 逻辑与 /test45、/test48 全部通过。
          真实嘉立创EDA 里的库命中与引脚坐标只能在你的电脑上验证,报告会如实列出问题,AI 只修报告里列出的点。第一次请用 555 闪烁灯这类小需求验证。
        </p>
      </section>
    </main>
  );
}
