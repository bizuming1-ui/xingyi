import { ArrowLeft, FlaskConical, Play, Plus, Power, Trash2 } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { runSelfTest, type Check } from "../lib/selftest";
import { SlaveLink } from "../lib/slave";
import { useStore } from "../lib/store";
import { wall } from "../lib/wall";
import { cn } from "../utils/cn";
import { Button } from "./ui";
import { Wall } from "./Wall";

function SimRow({ link, onRemove }: { link: SlaveLink; onRemove: () => void }) {
  const st = useStore(link.state);
  return (
    <div className="flex items-center gap-3 rounded-lg bg-slate-900/70 border border-slate-800 px-3 py-1.5 text-xs">
      <span className={cn("h-2 w-2 rounded-full", st.phase === "live" ? "bg-emerald-400" : st.phase === "error" ? "bg-rose-400" : "bg-amber-400")} />
      <span className="font-medium w-24 truncate">{st.name}</span>
      <span className="font-mono text-slate-400 truncate flex-1">{st.code || "—"}</span>
      <span className="text-slate-500">观看 {st.viewers.length}</span>
      <Button size="sm" variant="ghost" onClick={onRemove} title="关闭这台模拟从机">
        <Power size={12} />
      </Button>
    </div>
  );
}

/**
 * Browser simulator: runs real slaves (animated desktops) and the real host wall in this one tab,
 * over the same-browser transport. It exercises exactly the code path of a real pairing, with no
 * second computer, no permission prompt and no internet.
 */
export function Simulator({ onBack }: { onBack: () => void }) {
  const [sims, setSims] = useState<SlaveLink[]>([]);
  const [checks, setChecks] = useState<Check[]>([]);
  const [testing, setTesting] = useState(false);
  const seq = useRef(0);
  const alive = useRef<SlaveLink[]>([]);
  alive.current = sims;

  const addSim = async () => {
    const link = new SlaveLink({ transport: "local", persist: false, name: `模拟从机-${++seq.current}` });
    setSims((s) => [...s, link]);
    try {
      const code = await link.share("sim");
      wall.addText(code, false);
    } catch {
      /* the row shows the error state */
    }
  };

  const removeSim = (l: SlaveLink) => {
    const c = l.state.get().code;
    l.stop();
    if (c) wall.remove(c.toLowerCase());
    setSims((s) => s.filter((x) => x !== l));
  };

  const clearAll = () => {
    [...alive.current].forEach(removeSim);
  };

  useEffect(
    () => () => {
      // leaving the simulator tears every simulated slave (and its wall tile) down
      alive.current.forEach((l) => {
        const c = l.state.get().code;
        l.stop();
        if (c) wall.remove(c.toLowerCase());
      });
    },
    [],
  );

  const test = async () => {
    setTesting(true);
    setChecks([]);
    try {
      const ok = await runSelfTest((c) => setChecks((l) => [...l, c]));
      setChecks((l) => [...l, { ok, t: ok ? "全部通过 ✔ ALL PASS" : "有检查未通过 ✘ FAILED" }]);
    } catch (e) {
      setChecks((l) => [...l, { ok: false, t: `自检异常:${(e as Error).message}` }]);
    }
    setTesting(false);
  };

  return (
    <div className="h-full flex flex-col bg-slate-950 text-slate-100">
      <div className="shrink-0 border-b border-slate-800 px-3 py-2 space-y-2">
        <div className="flex flex-wrap items-center gap-2">
          <Button variant="ghost" size="icon" onClick={onBack} title="返回">
            <ArrowLeft size={16} />
          </Button>
          <FlaskConical size={18} className="text-amber-300" />
          <div className="mr-2">
            <div className="font-bold text-sm leading-tight">浏览器模拟器</div>
            <div className="text-[11px] text-slate-400">在本页同时模拟多台从机 + 主机屏幕墙,走的是真实配对流程</div>
          </div>
          <Button size="sm" variant="primary" onClick={addSim} data-testid="sim-add">
            <Plus size={13} /> 加一台模拟从机
          </Button>
          <Button size="sm" onClick={() => void [1, 2, 3, 4].reduce((p) => p.then(addSim), Promise.resolve())} data-testid="sim-add4">
            <Plus size={13} /> 加 4 台
          </Button>
          <Button size="sm" variant="success" disabled={testing} onClick={test} data-testid="sim-test">
            <Play size={13} /> {testing ? "自检中…" : "运行全流程自检"}
          </Button>
          {sims.length > 0 && (
            <Button size="sm" variant="ghost" onClick={clearAll}>
              <Trash2 size={13} /> 全部关闭
            </Button>
          )}
        </div>
        {sims.length > 0 && (
          <div className="grid gap-1.5 sm:grid-cols-2 xl:grid-cols-3">
            {sims.map((l) => (
              <SimRow key={l.state.get().name} link={l} onRemove={() => removeSim(l)} />
            ))}
          </div>
        )}
        {checks.length > 0 && (
          <div className="rounded-lg bg-slate-900/80 border border-slate-800 px-3 py-2 font-mono text-xs space-y-0.5" data-testid="sim-report">
            {checks.map((c, i) => (
              <div key={i} className={c.ok === false ? "text-rose-300" : c.ok ? "text-emerald-300" : "text-slate-400"}>
                {c.ok === false ? "✘" : c.ok ? "✔" : "…"} {c.t}
              </div>
            ))}
          </div>
        )}
      </div>
      <div className="flex-1 min-h-0">
        <Wall restore={false} />
      </div>
    </div>
  );
}
