import { Globe2, TriangleAlert } from "lucide-react";
import { reachability, siteBase } from "../lib/session";
import { useSettings } from "../lib/settings";
import { inputCls } from "./ui";

/** Address guests should open. Needed when this page is served from a preview / dev / file address. */
export function PublicUrlField() {
  const [s, set] = useSettings();
  return (
    <div className="space-y-1">
      <div className="flex items-center gap-2">
        <Globe2 size={14} className="text-sky-400 shrink-0" />
        <input
          className={inputCls}
          placeholder="https://your-name.github.io/xingyi/"
          spellCheck={false}
          value={s.publicUrl}
          onChange={(e) => set({ publicUrl: e.target.value })}
        />
      </div>
      <div className="text-[11px] text-slate-500 break-all">
        邀请链接将使用 / Invite links use: <span className="font-mono text-slate-400">{siteBase()}</span>
      </div>
    </div>
  );
}

const WHY = {
  preview: "当前地址是 arena.ai 的预览地址,只有你自己能在 arena.ai 里打开,别人访问会显示 “Preview Unavailable”。 This is an arena.ai preview address — anyone else sees “Preview Unavailable”.",
  local: "当前是本机 / 局域网地址,外网的人打不开。 This is a local / LAN address — people on the internet cannot open it.",
  file: "当前是本地文件(file://),别人无法打开链接。 You opened a local file — invite links cannot work for others.",
} as const;

/**
 * Shown while the address in the browser bar cannot be opened by other people. The app itself is a
 * single static HTML file: host that file anywhere public, paste its address here, and invites work.
 */
export function ReachNotice({ compact = false, onGuide }: { compact?: boolean; onGuide?: () => void }) {
  const [{ publicUrl }] = useSettings();
  const r = reachability();
  if (r === "public") return null;
  const fixed = publicUrl.trim().length > 0;
  return (
    <div className={fixed ? "rounded-xl border border-emerald-500/30 bg-emerald-500/10 p-3 text-emerald-100 space-y-2" : "rounded-xl border border-amber-500/40 bg-amber-500/10 p-3 text-amber-100 space-y-2"}>
      <div className="flex gap-2 text-sm leading-relaxed">
        <TriangleAlert size={16} className={fixed ? "mt-0.5 shrink-0 text-emerald-300" : "mt-0.5 shrink-0 text-amber-300"} />
        <div>
          <div className="font-medium">{fixed ? "已使用公开网址生成邀请链接 / Invites use your public address" : "别人打不开这个网址 / Others cannot open this address"}</div>
          {!fixed && <p className="text-xs text-amber-100/80 mt-0.5">{WHY[r]}</p>}
        </div>
      </div>
      {!compact && !fixed && (
        <ol className="text-xs text-amber-100/80 list-decimal pl-9 space-y-0.5">
          <li>把构建好的单文件 <span className="font-mono">dist/index.html</span> 部署到任意静态托管(GitHub Pages / Netlify Drop / Vercel / Cloudflare Pages)。</li>
          <li>把得到的公开网址填在下面,之后生成的邀请链接别人就能直接打开。</li>
        </ol>
      )}
      <PublicUrlField />
      {onGuide && !fixed && (
        <button onClick={onGuide} className="text-xs font-medium text-amber-200 underline underline-offset-2 hover:text-white">
          不知道怎么部署?打开分步向导 → Open the step-by-step guide
        </button>
      )}
    </div>
  );
}
