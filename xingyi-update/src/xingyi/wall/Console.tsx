import { ChevronRight } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { cn } from "../utils/cn";
import type { Kind } from "./selftest";

export interface Line {
  id: number;
  k: Kind;
  t: string;
}

const color: Record<Kind, string> = {
  ok: "text-emerald-300",
  err: "text-rose-300",
  dim: "text-slate-500",
  out: "text-slate-200",
};

/** The in-page command line. Enter runs the command inside the user's keypress (needed for the screen picker). */
export function Console({ lines, onRun, className }: { lines: Line[]; onRun: (text: string) => void; className?: string }) {
  const [value, setValue] = useState("");
  const hist = useRef<string[]>([]);
  const pos = useRef(-1);
  const end = useRef<HTMLDivElement>(null);

  useEffect(() => {
    end.current?.scrollIntoView({ block: "end" });
  }, [lines.length]);

  const submit = (e: { preventDefault(): void }) => {
    e.preventDefault();
    const v = value.trim();
    if (!v) return;
    hist.current = [v, ...hist.current.filter((x) => x !== v)].slice(0, 50);
    pos.current = -1;
    setValue("");
    onRun(v); // synchronous: still inside the Enter keypress / click
  };

  return (
    <div className={cn("flex flex-col bg-slate-950 border-t border-slate-800 font-mono text-[12.5px]", className)}>
      <div className="flex-1 min-h-0 overflow-auto px-3 py-2 space-y-0.5">
        {lines.map((l) => (
          <div key={l.id} className={cn("whitespace-pre-wrap break-words select-text", color[l.k])}>
            {l.t}
          </div>
        ))}
        <div ref={end} />
      </div>
      <form onSubmit={submit} className="flex items-center gap-2 border-t border-slate-800 px-3 h-10 shrink-0">
        <ChevronRight size={15} className="text-violet-400 shrink-0" />
        <input
          value={value}
          onChange={(e) => setValue(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === "ArrowUp" && hist.current.length) {
              e.preventDefault();
              pos.current = Math.min(hist.current.length - 1, pos.current + 1);
              setValue(hist.current[pos.current]);
            } else if (e.key === "ArrowDown") {
              e.preventDefault();
              pos.current = Math.max(-1, pos.current - 1);
              setValue(pos.current < 0 ? "" : hist.current[pos.current]);
            }
          }}
          spellCheck={false}
          autoCapitalize="off"
          autoCorrect="off"
          placeholder="输入命令:从机输入 /share;主机直接粘贴密码;/help 查看全部"
          aria-label="命令行"
          className="flex-1 bg-transparent outline-none text-slate-100 placeholder:text-slate-600"
        />
        <button type="submit" className="text-xs rounded-md bg-violet-600 hover:bg-violet-500 text-white px-2.5 py-1">
          运行
        </button>
      </form>
    </div>
  );
}
