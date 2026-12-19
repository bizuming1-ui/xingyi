#!/usr/bin/env node
/**
 * Rebuilds the one-block installer  "computer use"  (CU 58.0 = CU 56.4 + page lock 57 + master that only dispatches and watches 58).
 *
 *   node cu57/build.mjs [--page web/index.html] [--installer "computer use"] [--out "computer use"] [--script cu.ps1]
 *   (--page default: the newer of dist/index.html and web/index.html;  --script also writes the plain script that the installer installs)
 *
 *  - the 13 MB-of-source engine inside the installer (a Brotli blob) is NOT touched: it is read back and re-verified
 *  - the small head of the installer ($patch = the 56.4 patch) gets the 57.0 layer appended (cu57/layer57.ps1)
 *  - the layer carries the built page (build 57), Brotli packed, with length + SHA-256
 *  - the installer's integrity hash is recomputed by repeating, step by step, what the installer itself does
 *  - the old hash is checked first: if this script can not reproduce the original installer, it stops
 */
import fs from "node:fs";
import zlib from "node:zlib";
import crypto from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const arg = (n, d) => { const i = process.argv.indexOf("--" + n); return i > 0 ? process.argv[i + 1] : d; };
const buildOf = (f) => { try { return +((fs.readFileSync(f).subarray(0, 16000).toString("utf8").match(/name="xingyi-build"\s+content="(\d+)"/) || [])[1]) || 0; } catch { return 0; } };
const defaultPage = [path.join(root, "dist/index.html"), path.join(root, "web/index.html")].filter((f) => fs.existsSync(f)).sort((a, b) => buildOf(b) - buildOf(a))[0] || path.join(root, "web/index.html");
const pagePath = path.resolve(arg("page", defaultPage));
const VERSION = "58.0";
const instPath = path.resolve(arg("installer", path.join(root, "computer use")));
const outPath = path.resolve(arg("out", instPath));
const scriptOut = arg("script", "");
const sha256 = (b) => crypto.createHash("sha256").update(b).digest("hex");
const die = (m) => { console.error("build: " + m); process.exit(1); };

// ---- 1. the installer: find the three parts ------------------------------------------------------------------
const lines = fs.readFileSync(instPath, "utf8").split("\n");
const iPatch = lines.findIndex((l) => l.startsWith("$patch = @'"));
const iPatchEnd = lines.findIndex((l, i) => i > iPatch && l.startsWith("'@"));
const iB64 = lines.findIndex((l, i) => i > iPatchEnd && l.startsWith("$b64 = @'"));
const iB64End = lines.findIndex((l, i) => i > iB64 && l.startsWith("'@"));
if ([iPatch, iPatchEnd, iB64, iB64End].some((i) => i < 0)) die("not a CU installer (patch / blob markers not found)");
const b64 = lines.slice(iB64 + 1, iB64End).join("").replace(/\s/g, "");
const base = zlib.brotliDecompressSync(Buffer.from(b64, "base64")).toString("utf8");
const hashRe = /\$sha -ne '([0-9A-F]{64})'\) \{ throw 'CU [\d.]+ integrity check failed/;
const hashLine = lines.findIndex((l) => hashRe.test(l));
if (hashLine < 0) die("integrity line not found");
const oldHash = lines[hashLine].match(hashRe)[1];

// ---- 2. what the installer does to the engine text (copied from the installer, in the same order) -----------------
function assemble(patch) {
  let t = base;
  const rep = (a, b) => { t = t.split(a).join(b); };
  rep("v.muted=false;try{await v.play()}", "v.muted=true;try{await v.play()}");
  rep("v.muted=false;\ntry{await v.play();return", "v.muted=true;\ntry{await v.play();return");
  rep("  if (-not $e) { CUS-NoVoiceHint; return $false }", "  if (-not $e) { CUS-NoVoiceHint; return $false }\n  if ($e.Kind -notin 'kaggle', 'mock') { return $false }");
  rep("if ($env:CU_STRICT_CLONE -eq '0') { $script:C53.Strict = $false }", "if ($true) { $script:C53.Strict = $true }");
  rep("$script:C53.Strict = $false; $e2 = CUS-Engine", "$script:C53.Strict = $false; $e2 = & $script:C53O['CUS-Engine']");
  rep("52.0 behaviour with clone only OFF:", "Archived 52.0 selector, not the live playback path:");
  const entry = "if ($env:CU_NOMAIN -ne '1') { Start-CU -Task ($args -join ' ') }";
  const k = t.indexOf(entry);
  if (k < 0 || t.indexOf(entry, k + 1) >= 0) die("start line not found exactly once");
  t = t.slice(0, k) + "$script:CU564Earlier = ${function:CU-Earlier}\n" + patch.replace(/\r\n/g, "\n") + "\n" + entry + t.slice(k + entry.length);
  return t;
}
const patch564 = fs.readFileSync(path.join(here, "patch564.ps1"), "utf8");
const curPatch = lines.slice(iPatch + 1, iPatchEnd).join("\n");
if (sha256(Buffer.from(assemble(curPatch), "utf8")).toUpperCase() !== oldHash)
  die("can not reproduce the installer's own integrity hash byte for byte - refusing to build on an unknown base");
console.log("ok: the installer's engine + patch reproduced byte for byte (" + oldHash.slice(0, 12) + "...)");

// ---- 3. the page ------------------------------------------------------------------------------------------------
const page = fs.readFileSync(pagePath);
const head = page.subarray(0, 16000).toString("utf8");
const build = +(head.match(/name="xingyi-build"\s+content="(\d+)"/) || [])[1];
if (!build || !/name="xingyi-cu-bridge"/.test(head) || !/name="xingyi-roles"\s+content="1"/.test(head)) die("the page has no xingyi-cu-bridge / xingyi-build / xingyi-roles meta tags");
if (/\r/.test(page.toString("latin1"))) die("page contains CR characters");
const packed = zlib.brotliCompressSync(page, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 11, [zlib.constants.BROTLI_PARAM_LGWIN]: 24, [zlib.constants.BROTLI_PARAM_SIZE_HINT]: page.length } });
const pb64 = packed.toString("base64");
const wrapped = pb64.match(/.{1,140}/g).join("\n");

let layer = fs.readFileSync(path.join(here, "layer57.ps1"), "utf8").replace(/\r\n/g, "\n");
layer = layer.replace("__C57_BUILD__", String(build)).replace("__C57_LEN__", String(page.length)).replace("__C57_B64LEN__", String(pb64.length))
  .replace("__C57_SHA__", sha256(page)).replace("__C57_B64__", wrapped);
if (/__C57_/.test(layer)) die("unreplaced placeholder");
const newPatch = patch564.replace(/\r\n/g, "\n") + "\n" + layer.replace(/\n+$/, "");
if (newPatch.split("\n").some((l) => l.startsWith("'@"))) die("the patch would end the installer's here-string early");

// ---- 4. rebuild the installer -----------------------------------------------------------------------------------
const finalText = assemble(newPatch);
const newHash = sha256(Buffer.from(finalText, "utf8")).toUpperCase();
const out = lines.slice();
out.splice(iPatch + 1, iPatchEnd - iPatch - 1, ...newPatch.split("\n"));
let txt = out.join("\n");
txt = txt.replace(hashRe, `$sha -ne '${newHash}') { throw 'CU ${VERSION} integrity check failed`)
  .replace(/^# Xingyi · Computer Use [\d.]+/m, `# Xingyi · Computer Use ${VERSION}`)
  .replace(/^# PowerShell 7\.4\+  \|  .*$/m, "# PowerShell 7.4+  |  CU 56.4 + 页面锁 57 + 主机只分配和监控、不执行任务 58 (master dispatches and watches only)")
  .replace(/Verified CU [\d.]+:/, `Verified CU ${VERSION}:`)
  .replace(/'CU [\d.]+ is already installed/, `'CU ${VERSION} is already installed`)
  .replace(/\(CU [\d.]+, sha256 verified/, `(CU ${VERSION}, sha256 verified`)
  .replace(/version = '[\d.]+'; base = '[\d.]+'/, `version = '${VERSION}'; base = '56.4'`);
if (!txt.includes(newHash)) die("hash not written");
fs.writeFileSync(outPath, txt, "utf8");
if (scriptOut) fs.writeFileSync(path.resolve(scriptOut), finalText, "utf8");
console.log(`built ${outPath}\n  installer ${(txt.length / 1024).toFixed(0)} KB | page build ${build}, ${page.length} bytes -> ${packed.length} bytes Brotli | CU sha256 ${newHash.slice(0, 16)}...`);
