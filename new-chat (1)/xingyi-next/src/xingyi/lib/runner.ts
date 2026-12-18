import { transform as sucrase } from "sucrase";
import { LANGS, langOf, type Lang } from "./languages";
import type { RunLine } from "./protocol";

export interface WsFile {
  name: string;
  text: string;
}

export interface RunRequest {
  file: WsFile;
  files: WsFile[];
  args: string;
  stdin: string;
}

export interface RunResult {
  ok: boolean;
  code: number | null;
  ms: number;
}

type Emit = (l: RunLine) => void;
const ANSI = /\u001b\[[0-9;]*[A-Za-z]/g;
const strip = (s: string) => s.replace(ANSI, "");

/* ============ JS / TS : sandboxed Web Worker ============ */
const JS_WORKER = `
const fmt = (a) => a.map((x) => {
  if (typeof x === 'string') return x;
  if (typeof x === 'function') return String(x);
  try { return JSON.stringify(x, (k, v) => typeof v === 'bigint' ? v + 'n' : v) ?? String(x); } catch { return String(x); }
}).join(' ');
const post = (k, t) => self.postMessage({ k, t });
console.log = console.info = console.debug = (...a) => post('out', fmt(a));
console.warn = console.error = (...a) => post('err', fmt(a));
self.onmessage = async (e) => {
  try {
    const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
    await new AsyncFunction(e.data.code)();
    self.postMessage({ done: true, code: 0 });
  } catch (err) {
    post('err', err && err.stack ? String(err.stack) : String(err));
    self.postMessage({ done: true, code: 1 });
  }
};`;

function runJs(code: string, emit: Emit, timeout = 10000): Promise<number> {
  return new Promise((resolve) => {
    const url = URL.createObjectURL(new Blob([JS_WORKER], { type: "text/javascript" }));
    const w = new Worker(url);
    const end = (code: number) => {
      clearTimeout(t);
      w.terminate();
      URL.revokeObjectURL(url);
      resolve(code);
    };
    const t = setTimeout(() => {
      emit({ k: "err", t: `Timed out after ${timeout / 1000}s (worker terminated)` });
      end(124);
    }, timeout);
    w.onmessage = (e) => {
      if (e.data.done) end(e.data.code);
      else emit({ k: e.data.k, t: e.data.t });
    };
    w.onerror = (e) => {
      emit({ k: "err", t: e.message });
      end(1);
    };
    w.postMessage({ code });
  });
}

/* ============ Python : Pyodide in a persistent worker ============ */
const PY_WORKER = `
let py = null;
self.onmessage = async (e) => {
  const { code, files, stdin } = e.data;
  try {
    if (!py) {
      self.postMessage({ t: 'info', s: 'Loading Python runtime (Pyodide, first run only)…' });
      // jsDelivr has several hostnames; some are unreachable on some networks, so try them in turn
      let base = '';
      for (const c of ['https://cdn.jsdelivr.net', 'https://fastly.jsdelivr.net', 'https://testingcf.jsdelivr.net']) {
        try { importScripts(c + '/pyodide/v0.27.2/full/pyodide.js'); base = c; break; } catch (_) {}
      }
      if (!base) throw new Error('Pyodide CDN unreachable');
      py = await loadPyodide({ indexURL: base + '/pyodide/v0.27.2/full/' });
    }
    self.postMessage({ t: 'started' });
    py.setStdout({ batched: (s) => self.postMessage({ t: 'out', s }) });
    py.setStderr({ batched: (s) => self.postMessage({ t: 'err', s }) });
    const lines = stdin ? stdin.split('\\n') : []; let i = 0;
    py.setStdin({ stdin: () => (i < lines.length ? lines[i++] : undefined) });
    for (const f of files) py.FS.writeFile('/home/pyodide/' + f.name, f.text);
    py.runPython("import sys, importlib\\nif '/home/pyodide' not in sys.path: sys.path.insert(0, '/home/pyodide')\\nimportlib.invalidate_caches()\\nfor n, m in list(sys.modules.items()):\\n    f = getattr(m, '__file__', None)\\n    if f and f.startswith('/home/pyodide/'): del sys.modules[n]");
    await py.runPythonAsync(code);
    self.postMessage({ t: 'done', code: 0 });
  } catch (err) {
    self.postMessage({ t: 'err', s: String(err && err.message ? err.message : err) });
    self.postMessage({ t: 'done', code: 1 });
  }
};`;

let pyWorker: Worker | null = null;

function runPython(req: RunRequest, emit: Emit): Promise<number> {
  return new Promise((resolve) => {
    if (!pyWorker) pyWorker = new Worker(URL.createObjectURL(new Blob([PY_WORKER], { type: "text/javascript" })));
    const w = pyWorker;
    let timer = setTimeout(() => fail("Python runtime could not be loaded (CDN unreachable?)"), 120000);
    const fail = (msg: string) => {
      emit({ k: "err", t: msg });
      w.terminate();
      if (pyWorker === w) pyWorker = null;
      clearTimeout(timer);
      resolve(124);
    };
    w.onmessage = (e) => {
      const d = e.data;
      if (d.t === "started") {
        clearTimeout(timer);
        timer = setTimeout(() => fail("Timed out after 15s (Python worker restarted)"), 15000);
      } else if (d.t === "done") {
        clearTimeout(timer);
        resolve(d.code);
      } else emit({ k: d.t, t: d.s });
    };
    w.onerror = (e) => fail(e.message || "Python worker error");
    w.postMessage({
      code: req.file.text,
      files: req.files.filter((f) => f.name.endsWith(".py")),
      stdin: req.stdin,
    });
  });
}

/* ============ C / C++ / Rust / CUDA : Compiler Explorer API ============ */
const GB = "https://godbolt.org/api";
const GB_LANG: Partial<Record<Lang, string>> = { c: "c", cpp: "c++", rust: "rust", cuda: "cuda" };
const PREFERRED: Partial<Record<Lang, string[]>> = {
  c: ["cg152", "cg151", "cg144", "cg142"],
  cpp: ["g152", "g151", "g144", "g142"],
  rust: ["r1950", "r1940", "r1930", "r1920"],
  cuda: ["nvcc129u1", "nvcc129", "nvcc128u1"],
};
const FALLBACK_RE: Partial<Record<Lang, RegExp>> = {
  c: /^cg\d+$/,
  cpp: /^g\d+$/,
  rust: /^r\d+$/,
  cuda: /^nvcc\d+(u\d+)?$/,
};
const compilerCache = new Map<Lang, string>();

async function pickCompiler(lang: Lang): Promise<string> {
  const hit = compilerCache.get(lang);
  if (hit) return hit;
  const prefs = PREFERRED[lang]!;
  try {
    const r = await fetch(`${GB}/compilers/${GB_LANG[lang]}?fields=id`, { headers: { Accept: "application/json" } });
    const ids = ((await r.json()) as { id: string }[]).map((x) => x.id);
    const id = prefs.find((p) => ids.includes(p)) ?? ids.filter((i) => FALLBACK_RE[lang]!.test(i)).pop() ?? prefs[0];
    compilerCache.set(lang, id);
    return id;
  } catch {
    return prefs[0];
  }
}

function inlineIncludes(text: string, files: WsFile[], seen = new Set<string>()): string {
  return text.replace(/^[ \t]*#[ \t]*include[ \t]*"([^"]+)"[ \t]*$/gm, (m, name: string) => {
    const f = files.find((x) => x.name === name);
    if (!f) return m;
    if (seen.has(name)) return "";
    seen.add(name);
    return `/* >>> ${name} */\n${inlineIncludes(f.text, files, seen)}\n/* <<< ${name} */`;
  });
}

function inlineRustMods(text: string, files: WsFile[], seen = new Set<string>()): string {
  return text.replace(/^[ \t]*(pub[ \t]+)?mod[ \t]+(\w+)[ \t]*;/gm, (m, pub: string | undefined, name: string) => {
    const f = files.find((x) => x.name === `${name}.rs`);
    if (!f || seen.has(name)) return m;
    seen.add(name);
    return `${pub ?? ""}mod ${name} {\n${inlineRustMods(f.text, files, seen)}\n}`;
  });
}

interface GbText {
  text: string;
}

async function runGodbolt(lang: Lang, req: RunRequest, emit: Emit): Promise<number> {
  const id = await pickCompiler(lang);
  const source =
    lang === "rust" ? inlineRustMods(req.file.text, req.files) : inlineIncludes(req.file.text, req.files);
  const isCuda = lang === "cuda";
  const body = {
    source,
    lang: GB_LANG[lang],
    options: {
      userArguments: req.args,
      executeParameters: { args: [], stdin: req.stdin },
      compilerOptions: isCuda ? {} : { executorRequest: true },
      filters: isCuda
        ? { intel: false, demangle: true, labels: true, directives: true, commentOnly: true, binary: false }
        : { execute: true },
      tools: [],
      libraries: [],
    },
  };
  emit({ k: "info", t: `Compiler Explorer · ${id} · ${req.args || "(no flags)"}` });
  const ctl = new AbortController();
  const timer = setTimeout(() => ctl.abort(), 60000);
  let res: Record<string, any>; // eslint-disable-line @typescript-eslint/no-explicit-any
  try {
    const r = await fetch(`${GB}/compiler/${id}/compile`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Accept: "application/json" },
      body: JSON.stringify(body),
      signal: ctl.signal,
    });
    if (!r.ok) throw new Error(`HTTP ${r.status}`);
    res = await r.json();
  } catch (e) {
    emit({ k: "err", t: `Remote compiler unreachable: ${(e as Error).message}` });
    return 127;
  } finally {
    clearTimeout(timer);
  }
  const push = (k: RunLine["k"], arr?: GbText[]) =>
    (arr ?? []).forEach((l) => emit({ k, t: strip(l.text) }));

  if (isCuda) {
    push("err", res.stderr);
    push("err", res.stdout);
    if (res.code !== 0) return res.code ?? 1;
    emit({ k: "info", t: "nvcc: compilation succeeded. No GPU is attached, showing PTX:" });
    push("out", res.asm);
    return 0;
  }
  const build = res.buildResult ?? {};
  if (build.code !== undefined && build.code !== 0) {
    push("err", build.stdout);
    push("err", build.stderr);
    emit({ k: "info", t: `compilation failed (exit ${build.code})` });
    return build.code;
  }
  push("info", build.stderr);
  push("out", res.stdout);
  push("err", res.stderr);
  if (res.timedOut) emit({ k: "err", t: "Execution timed out on the remote runner" });
  return res.code ?? 0;
}

/* ============ public API ============ */
export async function runFile(req: RunRequest, emit: Emit): Promise<RunResult> {
  const t0 = performance.now();
  const lang = langOf(req.file.name);
  let code: number | null = 0;
  try {
    switch (LANGS[lang].runner) {
      case "browser": {
        let src = req.file.text;
        if (lang === "typescript") {
          try {
            src = sucrase(src, { transforms: ["typescript"] }).code;
          } catch (e) {
            emit({ k: "err", t: "TypeScript: " + (e as Error).message });
            code = 1;
            break;
          }
        }
        code = await runJs(src, emit);
        break;
      }
      case "pyodide":
        code = await runPython(req, emit);
        break;
      case "godbolt":
        code = await runGodbolt(lang, req, emit);
        break;
      default:
        emit({ k: "err", t: "This file type is not runnable" });
        code = 1;
    }
  } catch (e) {
    emit({ k: "err", t: String((e as Error).message ?? e) });
    code = 1;
  }
  return { ok: code === 0, code, ms: Math.round(performance.now() - t0) };
}
