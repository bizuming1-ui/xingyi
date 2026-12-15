import { FilePlus2, Loader2, Lock, Pencil, Play, Settings2, Trash2, X } from "lucide-react";
import { useEffect, useMemo, useRef, useState } from "react";
import type { RoomClient } from "../lib/client";
import { isRunnable, LANGS, langOf } from "../lib/languages";
import type { RunEntry, RunLine } from "../lib/protocol";
import { runFile } from "../lib/runner";
import { uid } from "../lib/store";
import { useStore } from "../lib/store";
import { useSettings } from "../lib/settings";
import { cn } from "../utils/cn";
import { CodeEditor } from "./CodeEditor";
import { Button, inputCls } from "./ui";

export function LangBadge({ name, className }: { name: string; className?: string }) {
  const l = LANGS[langOf(name)];
  return (
    <span
      className={cn("inline-flex items-center justify-center rounded px-1 h-4 min-w-5 text-[9px] font-bold text-slate-950 shrink-0", className)}
      style={{ background: l.color }}
    >
      {l.badge}
    </span>
  );
}

export function Workspace({ client }: { client: RoomClient }) {
  const st = useStore(client.store);
  const [settings] = useSettings();
  const [activeId, setActiveId] = useState<string | null>(null);
  const [adding, setAdding] = useState(false);
  const [renaming, setRenaming] = useState<string | null>(null);
  const [draft, setDraft] = useState("");
  const [running, setRunning] = useState(false);
  const [showOpts, setShowOpts] = useState(false);
  const [argsBy, setArgsBy] = useState<Record<string, string>>({});
  const [stdin, setStdin] = useState("");
  const inputRef = useRef<HTMLInputElement>(null);

  const files = st.files;
  const canEdit = !!st.me?.canEdit;

  // keep a valid active file
  useEffect(() => {
    if (!files.length) return setActiveId(null);
    if (!activeId || !files.some((f) => f.id === activeId)) setActiveId(files[0].id);
  }, [files, activeId]);

  useEffect(() => {
    if (adding || renaming) inputRef.current?.focus();
  }, [adding, renaming]);

  const active = files.find((f) => f.id === activeId);
  const doc = activeId ? client.docs.get(activeId) : undefined;
  const lang = active ? langOf(active.name) : "text";
  const info = LANGS[lang];
  const args = argsBy[lang] ?? info.args;

  const run = useMemo(
    () => async () => {
      if (!active || !doc || !st.me || running || !isRunnable(active.name)) return;
      setRunning(true);
      const lines: RunLine[] = [];
      const entry: RunEntry = {
        rid: uid(8),
        user: st.me.id,
        userName: st.me.name,
        file: active.name,
        lang: LANGS[langOf(active.name)].label,
        status: "running",
        lines: [],
        ts: Date.now(),
      };
      let pending: ReturnType<typeof setTimeout> | null = null;
      const flush = () => {
        pending = null;
        client.publishRun({ ...entry, lines: lines.slice(-500) });
      };
      client.publishRun(entry);
      const res = await runFile(
        {
          file: { name: active.name, text: doc.text },
          files: client.state.files.map((f) => ({ name: f.name, text: client.docs.get(f.id)?.text ?? "" })),
          args,
          stdin,
        },
        (l) => {
          lines.push({ k: l.k, t: l.t.slice(0, 2000) });
          if (!pending) pending = setTimeout(flush, 150);
        },
      );
      if (pending) clearTimeout(pending);
      client.publishRun({
        ...entry,
        lines: lines.slice(-500),
        status: res.ok ? "done" : "error",
        code: res.code,
        ms: res.ms,
      });
      setRunning(false);
    },
    [active, doc, st.me, running, client, args, stdin],
  );
  const runRef = useRef(run);
  runRef.current = run;

  const submitAdd = () => {
    const n = draft.trim();
    setAdding(false);
    if (n) client.createFile(n, "");
    setDraft("");
  };
  const submitRename = () => {
    const n = draft.trim();
    if (renaming && n) client.renameFile(renaming, n);
    setRenaming(null);
    setDraft("");
  };

  return (
    <div className="flex flex-col h-full min-h-0 bg-[#0b1020]">
      {/* file tabs */}
      <div className="flex items-stretch border-b border-slate-800 bg-slate-950/80 overflow-x-auto shrink-0">
        {files.map((f) => (
          <div
            key={f.id}
            onClick={() => setActiveId(f.id)}
            className={cn(
              "group flex items-center gap-1.5 pl-2.5 pr-1.5 h-9 text-[13px] cursor-pointer border-r border-slate-800/70 shrink-0 whitespace-nowrap",
              f.id === activeId ? "bg-[#0b1020] text-slate-50 shadow-[inset_0_-2px_0_#8b5cf6]" : "text-slate-400 hover:bg-slate-900",
            )}
          >
            <LangBadge name={f.name} />
            {renaming === f.id ? (
              <input
                ref={inputRef}
                value={draft}
                onChange={(e) => setDraft(e.target.value)}
                onBlur={submitRename}
                onKeyDown={(e) => (e.key === "Enter" ? submitRename() : e.key === "Escape" && (setRenaming(null), setDraft("")))}
                className="w-28 bg-slate-800 rounded px-1 text-xs outline-none"
              />
            ) : (
              <span onDoubleClick={() => canEdit && (setRenaming(f.id), setDraft(f.name))}>{f.name}</span>
            )}
            {canEdit && f.id === activeId && renaming !== f.id && (
              <span className="flex opacity-60 hover:opacity-100">
                <button title="Rename" className="p-0.5 hover:text-violet-300" onClick={(e) => (e.stopPropagation(), setRenaming(f.id), setDraft(f.name))}>
                  <Pencil size={11} />
                </button>
                <button
                  title="Delete file"
                  className="p-0.5 hover:text-rose-400"
                  onClick={(e) => {
                    e.stopPropagation();
                    if (confirm(`Delete ${f.name} for everyone in the room?`)) client.deleteFile(f.id);
                  }}
                >
                  <Trash2 size={11} />
                </button>
              </span>
            )}
          </div>
        ))}
        {canEdit &&
          (adding ? (
            <input
              ref={inputRef}
              value={draft}
              placeholder="name.ext"
              onChange={(e) => setDraft(e.target.value)}
              onBlur={submitAdd}
              onKeyDown={(e) => (e.key === "Enter" ? submitAdd() : e.key === "Escape" && (setAdding(false), setDraft("")))}
              className="m-1.5 w-32 bg-slate-800 rounded px-2 text-xs outline-none ring-1 ring-violet-500"
            />
          ) : (
            <button title="New file" onClick={() => setAdding(true)} className="px-2.5 text-slate-500 hover:text-violet-300 shrink-0">
              <FilePlus2 size={15} />
            </button>
          ))}
      </div>

      {/* toolbar */}
      <div className="flex items-center gap-2 px-3 h-10 border-b border-slate-800 bg-slate-950/50 shrink-0">
        {active && (
          <span className="text-xs text-slate-400 flex items-center gap-1.5 min-w-0">
            <span className="font-semibold" style={{ color: info.color }}>
              {info.label}
            </span>
            <span className="hidden sm:inline text-slate-600">
              · {info.runner === "godbolt" ? "remote compiler" : info.runner === "pyodide" ? "Pyodide (WASM)" : info.runner === "browser" ? "browser sandbox" : "no runner"}
            </span>
          </span>
        )}
        {!canEdit && (
          <span className="flex items-center gap-1 text-[11px] text-amber-300 bg-amber-500/10 border border-amber-500/30 rounded px-1.5 py-0.5">
            <Lock size={11} /> read-only
          </span>
        )}
        <div className="flex-1" />
        {active && isRunnable(active.name) && (
          <>
            <Button size="icon" variant="ghost" title="Run options" onClick={() => setShowOpts((v) => !v)} className={showOpts ? "bg-slate-800" : ""}>
              <Settings2 size={15} />
            </Button>
            <Button variant="success" size="sm" onClick={() => runRef.current()} disabled={running} title="Ctrl/⌘ + Enter">
              {running ? <Loader2 size={13} className="animate-spin" /> : <Play size={13} fill="currentColor" />}
              {running ? "Running" : "Run"}
            </Button>
          </>
        )}
      </div>
      {showOpts && active && (
        <div className="px-3 py-2 border-b border-slate-800 bg-slate-950/60 grid gap-2 sm:grid-cols-2 shrink-0">
          {info.runner === "godbolt" && (
            <label className="text-[11px] text-slate-500">
              Compiler flags
              <input className={cn(inputCls, "h-8 mt-0.5 font-mono text-xs")} value={args} onChange={(e) => setArgsBy({ ...argsBy, [lang]: e.target.value })} />
            </label>
          )}
          <label className="text-[11px] text-slate-500">
            stdin
            <input className={cn(inputCls, "h-8 mt-0.5 font-mono text-xs")} value={stdin} onChange={(e) => setStdin(e.target.value)} placeholder="(optional)" />
          </label>
          {info.note && <p className="sm:col-span-2 text-[11px] text-amber-300/80">{info.note}</p>}
        </div>
      )}

      {/* editor */}
      <div className="flex-1 min-h-0 relative">
        {doc && active ? (
          <CodeEditor key={doc.id} doc={doc} client={client} editable={canEdit} fontSize={settings.fontSize} onRun={() => runRef.current()} />
        ) : (
          <div className="h-full flex items-center justify-center text-slate-600 text-sm">
            {files.length ? "Select a file" : "No files yet — create one with +"}
          </div>
        )}
      </div>
    </div>
  );
}

export function CloseX({ onClick }: { onClick: () => void }) {
  return (
    <button onClick={onClick} className="text-slate-500 hover:text-slate-200">
      <X size={14} />
    </button>
  );
}
