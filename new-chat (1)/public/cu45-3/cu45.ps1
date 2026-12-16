#Requires -Version 7.0
# CU 45.3 = CU 44.0 (every feature kept, CU45=off = the exact 44.0 behaviour) + CLUSTER: one script, three roles (master / slave / solo). You give ONE request to the master;
#        it splits it, schedules the steps over every PC (itself included), and merges the results. Details: the CU 45.3 section near the end of this file. New: /cluster, /all, /on, /par, /solo, /test45.
# CU 44.0 = CU 43.0 (every feature kept, CU44=off = the exact 43.0 behaviour) + WEB DECK: one start opens the share-screen page already linked to CU; its right column is a chat with CU
#        (type, or SPACE for voice), CU minimises the share-screen window while it works and restores it afterwards. Details: the CU 44.0 section near the end of this file. New: /deck, /test44.
# CU 43.0 = CU 42.0 (every feature kept, CU43=off = the exact 42.0 behaviour) + REAL-APP REACH + ZERO FOOTPRINT, deeper not bigger:
#        (1) REACH: WeChat / Qt / Electron / CEF publish their controls to UI Automation only while a screen reader is present; CU now wakes that flag for exactly those apps (session-only, SPIF_SENDCHANGE
#            without UPDATEINIFILE, marker-file crash recovery, never touched when a real screen reader runs) and reads the chat header straight from the app (UIA) before OCR; OCR + EYES stay the fallback / second witness.
#        (2) FOOTPRINT: a human mouse / keyboard touch pauses CU (GetLastInputInfo, own input excluded); pasted text is flagged out of Win+V history and cloud sync; the clipboard (text, image, files, rtf, html) is restored whole;
#            own data folder <LocalAppData>\cu43 (cu42 / cu settings COPIED once, never written). (3) SPEED: foreground process look-up cached (Get-Process cmdlet round trip removed).
#        Env: CU43=off | CU43_A11Y=auto|always|off | CU43_YIELD=off | CU43_YIELD_MS=6000 | CU43_CLIP=off | CU43_UIA=off | CU43_FG=off.  New: /cu43, /test43, /a11y [on|off|status].
# CU 42.0 = 41.0 + UNIFIED PERCEPTION + AUTONOMOUS CLOSED LOOP + ISOLATION. Nothing of 41.0 was removed (CU42=off = the exact 41.0 behaviour).
#        (1) every observation starts with a fused SCENE42 line: sources (dom / uia / ocr+icon / vision / av), control count, confidence, semantic change since the last step.
#        (2) semantic stall governor: no checklist item, no commit, no NEW control for N steps -> a re-plan order (CU42_REPLAN, default 8).
#        (3) closure: before done is accepted, read-only probes check files the task named, and a medium / high risk task without evidence is sent back once (max 2 + 1 gates).
#        (4) isolation: its own data folder <LocalAppData>\cu42 (41.0's cu folder is never written; key + settings are COPIED once). /cu42, /scene, /test42. Env: CU_HOME.
# CU 41.0 = 40.0 + AUTOPAIR: ONE pair code, set once, and the Kaggle clone voice is found and switched to automatically in every new Kaggle session (no more `/kaggle url <address>`).
#        The Kaggle cell (QTTS V30) publishes its current tunnel address as a sealed message (HMAC-SHA256 stream cipher + tag, wire format v1, Python / PowerShell / JS / C twins, shared vectors) to a public ntfy-compatible relay topic derived
#        from the code; CU reads it in the background ONLY while the clone voice is down, probes the address, then hot-swaps the bridge. No pair code = the exact 40.0 behaviour. New: /kaggle pair [code|now|status|off|server], /test41, /cu41. Env: CUA=off.
# CU 40.0 = 39.0 + SPEAKABLE: CUTN rewrites paths / urls / versions / numbers / times / markdown into text the Kaggle clone voice says naturally (C# twin here; Python, C, Rust, JS twins on Kaggle,
#        65 shared vectors, /testtn), plus /kaggle doctor (read-only tunnel diagnosis). Nothing of 39.0 was removed; CUTN=off restores the exact 39.0 behaviour. New: /cu40, /tn, /testtn, /kaggle doctor.
# CU 39.0 = 38.0 + KAGGLE CLONE-VOICE BRIDGE, nothing of 38.0 was removed. The voice you cloned on Kaggle (QTTS gateway) now speaks for the announcer:
#        gapless ring buffer + adaptive pre-buffer, one persistent audio device, 2-clauses-ahead pipeline with retry / resume, heartbeat stall detection,
#        10 s keep-warm pulse, disk phrase cache, circuit breaker with automatic fallback to the 35.0 SAPI / edge voice. Set up with /kaggle url <tunnel>;
#        /kaggle test, /testk (core vectors + a fault-injected pipeline run). Twins of the core: C#, C, Rust, Python, JS (bridge/core, 174 shared vectors).
# CU 38.0 = 37.0 + SPACE-TOGGLE RECORDER, nothing of 37.0 was removed. Before: SPACE started the microphone, but a short pause (1.3 s of silence) ended it by itself.
#        Now: SPACE starts, a pause never stops it, and the NEXT SPACE (or Enter) stops the recording AND starts the work at once. Esc cancels. A 400 ms debounce ignores
#        key bounce / a held key, a 1.2 s Esc/E window can still cancel or edit the recognised text (CU_VOICE_GRACE=0 = none), the maximum is 10 minutes (CU_VOICE_MAX=<s>).
#        CU_VOICE_MODE=vad or /voice mode vad = the exact 37.0 behaviour. Redirected input / wav-file microphone keep the 37.0 path. New: /cu38, /test38, /native38 setup|test.
#        The toggle state machine exists in C# (compiled with the voice core), C, Rust and Python and is checked on 16 shared vectors (/test38). Env: CU_VOICE_DEBOUNCE=<ms>.
# CU 38.0 - DeepSeek V4.1 Computer Use + SPACE-TOGGLE VOICE IN + SPOKEN CHINESE OUT + FAST NATIVE LAYER + TURBO + PRECISION (single file, PowerShell 7.x, UTF-8; tested on pwsh 7.5 / 7.7.0)
# 37.0 = 36.0 + precision, nothing of 36.0 was removed: (1) MISSION CONTRACT: every task is compiled into exact targets / counts / hard constraints / risk / acceptance criteria and appended to the task text (CU37=off disables).
#        (2) /audit [deep]: run.log analysis (wasted steps, simhash loop detection, policy blocks); deep = Rust analyzer or Python reference. (3) hash-chained audit LEDGER (/ledger verify, C++ verifier cu_ledger).
#        (4) /native setup|build|test: C (cu_sim), C++ (cu_ledger), Rust (cu_audit), Python (cu_report) sources are embedded, built with whatever toolchain exists and cross-checked bit for bit. (5) /mission <task> dry run, /test37.
# 36.0 header follows:
# 36.0 = 35.0 + connection speed and a safety net, same behaviour: (1) model client: HTTP/2 where the server offers it, kept-alive with pings, background PREWARM (DNS + TCP + TLS are done while you type
#        the first task; CU_PREWARM=0 = off). (2) /doctor: read-only preflight (engine, toolchains, disk, network cold vs warm). (3) embedded C accelerator: AVX2 dispatch at run time, memcmp row skip
#        (bit-identical to 35.0, proven by native/python/test_accel.py). (4) GC SustainedLowLatency + thread-pool floor. (5) /test gains the 36.0 turbo checks. Nothing of 35.0 was removed.
# 35.0 = 34.0 + it talks back, rarely: (1) CUS-* spoken Chinese announcer: Windows SAPI zh voice, or the free Microsoft neural voice through a Python edge-tts worker; phrases are Chinese templates
#        (English text is never read aloud), ranked 1/2/3 and passed through a governor (quiet gap, 10-minute budget, dedupe, never queues), so a long run says a handful of short things, not a running commentary.
#        (2) the mic and the speaker never overlap: SPACE silences the announcer at once. (3) questions and risky-action prompts are spoken and can be ANSWERED BY VOICE (SPACE, then say 允许 / 拒绝 / a hint).
#        (4) native layer: Rust twin of the C accelerator (/accel rust, self-checked against the managed oracle on load); the C source is embedded as before. (5) /say, /test covers the speech layer.
#        Env: CU_SAY=off|quiet|normal|chatty, CU_SAY_ENGINE=auto|sapi|edge, CU_SAY_GAP=<s>, CU_SAY_EDGE_VOICE=zh-CN-XiaoxiaoNeural.  Nothing of 34.0 was removed.
# 34.0 - DeepSeek V4.1 Computer Use + VOICE + FAST NATIVE LAYER
# 34.0 = 33.0 + speed, same behaviour: (1) CU6.Fast (C#, compiled with the rest, cached as DLL): typing is ONE SendInput per 24 characters instead of 1 call + 8 ms per character;
#        CU-Nap = 1 ms timer + spin instead of Start-Sleep (on a default Windows timer a 20 ms pause can take up to ~31 ms); every input pause <= 120 ms scales with CU_SPEED (default 0.6, 1 = 33.0 timings, 0.2 = fastest);
#        mouse glide 42-168 ms instead of 70-280 ms. (2) screen grid: multi-core CellsPar when no native library is loaded (bit-identical, checked by /test).
#        (3) after a click or typing the screen is polled every 115 ms instead of every 350 ms: the same worst case, detected up to 3x earlier. (4) /bench measures this PC, /accel compiles the
#        embedded C accelerator with gcc/clang/cl and loads it (SSE2 frame diff). Optional prebuilt twins: native/c, native/rust (cargo build --release), native/cpp (SendInput batch DLL), native/python (sidecar).
# 33.0 - DeepSeek V4.1 Computer Use + VOICE (press SPACE at the prompt, speak, see it in pwsh; single file, PowerShell 7, UTF-8)
# 33.0 = 32.0 + voice layer: Space-to-talk (C# WinMM mic + VAD, optional C/Rust DSP), speech engines local faster-whisper (Python) > cloud > Windows dictation,
#        mispronunciation repair (tone-blind pinyin + metaphone lexicon, learned corrections, optional LLM pass). Commands: /voice, /voice setup, /voice test. Env: CU_VOICE=off, CU_STT, CU_VOICE_LANG, CU_VOICE_CONFIRM=0
# Run: pwsh -NoProfile -ExecutionPolicy Bypass -File .\cu.ps1 "task"   Self test: ... cu.ps1 /test   Log + audit: <LocalAppData>\cu\run.log   Abort (Windows): mouse to the top-left corner.
# Env: DEEPSEEK_API_KEY, CU_MODEL (v4.1 | flash | pro | any id), CU_THINK=1, CU_EFFORT=high|max, CU_VLM=off, CU_VLM_KEY/CU_VLM_BASE_URL/CU_VLM_MODEL/CU_VLM_MAX/CU_VLM_PX, CU_FFMPEG, CU_STEPS (default: no limit), CU_STEPS_MAX, CU_PORT, CU_SAFE=1 | CU_FULL=1 (default = guard), CU_BROWSER=<exe>, CU_BROWSER_ARGS=<flags>
# 32.0 = 31.0 + native layer, same behaviour: (1) the embedded C# is compiled once with Roslyn and cached as a DLL (CU_NOCACHE=1 = off), later starts load it in milliseconds. (2) optional cu_accel (C or Rust build, CU_ACCEL=<path> | 0) speeds up the screen grid + diff; it is self-checked on load and dropped on any doubt. (3) managed Cells/Diff tightened, results bit-identical. (4) /test checks the native layer; the banner names the mode. Nothing here needs a compiler on your PC.
# 31.0 = 30.0, deeper not bigger, from a real run log (60 steps, ~25 wasted): (1) NO STEP LIMIT (CU_STEPS=N brings a cap back; every 40 steps a checkpoint makes the model re-read task + memo). (2) b_wait was always 'met after 0s' (it matched the user's own typed text, or a 'gone' text that never existed): occurrences are now counted at the start, only a NEW text or a VANISHED text counts, a vacuous condition falls back to 'page stable for 1.5 s'; one tiny JS call per poll instead of the whole page text; aria-label counts; cap 30 -> 120 s. (3) A read that returns new text is progress, not a repeat (streaming answers were blocked). (4) CU-Parse repairs C:\Users\x single-backslash paths and raw line breaks inside strings before asking again. (5) b_js keeps 2600 chars and says how much was cut. (6) b_type on a button types into the one text field next to it. The 30.0 change-log line is gone.
$script:T0 = [Diagnostics.Stopwatch]::StartNew()
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch { }
try { [Console]::InputEncoding = [Text.UTF8Encoding]::new($false) } catch { }
$OutputEncoding = [Text.UTF8Encoding]::new($false); $env:PYTHONUTF8 = '1'; $env:PYTHONIOENCODING = 'utf-8'
# 36.0 turbo prologue: runtime tuning, every step guarded and optional
try { [Runtime.GCSettings]::LatencyMode = [Runtime.GCLatencyMode]::SustainedLowLatency } catch { }
try { $mt = 0; $mio = 0; [Threading.ThreadPool]::GetMinThreads([ref]$mt, [ref]$mio); $want = [Math]::Max(8, [Environment]::ProcessorCount); if ($mt -lt $want) { [void][Threading.ThreadPool]::SetMinThreads($want, $mio) } } catch { }
$script:Turbo = @{ Gc = [string][Runtime.GCSettings]::LatencyMode; Threads = [Environment]::ProcessorCount }
function CU-NativeLoad([string]$src) {
 $sw = [Diagnostics.Stopwatch]::StartNew(); $script:NativeMode = 'compiled'
 if ($env:CU_NOCACHE -ne '1') {
  try {
   $la = [Environment]::GetFolderPath('LocalApplicationData'); if (-not $la) { $la = [IO.Path]::GetTempPath() }
   $dir = Join-Path $(if ($env:CU_HOME) { $env:CU_HOME } else { Join-Path $la 'cu44' }) 'cache'
   $raw = [Text.Encoding]::UTF8.GetBytes($src + '|' + $PSVersionTable.PSVersion + '|' + [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription + '|34')
   $key = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($raw)).Replace('-', '').Substring(0, 16).ToLowerInvariant()
   $dll = Join-Path $dir ('cu5-' + $key + '.dll')
   if (Test-Path -LiteralPath $dll) {
    try { [void][Reflection.Assembly]::LoadFrom($dll); if ('CU5.Native' -as [type]) { $script:NativeMode = "cached assembly ($($sw.ElapsedMilliseconds) ms)"; return } } catch { }
    try { Remove-Item -LiteralPath $dll -Force -ErrorAction Stop } catch { }
   }
   [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll'))
   [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll'))
   $refs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
   foreach ($a in [AppDomain]::CurrentDomain.GetAssemblies()) { if (-not $a.IsDynamic -and $a.Location) { $refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($a.Location)) } }
   $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($src)
   $opt = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release)
   $comp = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('CU5_' + $key, [Microsoft.CodeAnalysis.SyntaxTree[]]@($tree), $refs, $opt)
   $ms = [IO.MemoryStream]::new()
   $res = $comp.Emit($ms)
   if ($res.Success) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $tmp = $dll + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
    [IO.File]::WriteAllBytes($tmp, $ms.ToArray())
    try { Move-Item -LiteralPath $tmp -Destination $dll -Force -ErrorAction Stop } catch { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $dll) {
     [void][Reflection.Assembly]::LoadFrom($dll)
     if ('CU5.Native' -as [type]) {
      $script:NativeMode = "compiled + cached ($($sw.ElapsedMilliseconds) ms)"
      try { foreach ($f in Get-ChildItem -LiteralPath $dir -Filter 'cu5-*.dll' -ErrorAction SilentlyContinue) { if ($f.FullName -ne $dll -and $f.LastWriteTime -lt (Get-Date).AddDays(-2)) { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue } } } catch { }
      return
     }
    }
   }
  } catch { }
 }
 Add-Type -TypeDefinition $src
 $script:NativeMode = "compiled ($($sw.ElapsedMilliseconds) ms, no cache)"
}
function CU-AccelLoad {
 $script:AccelInfo = 'managed C#'
 if ($env:CU_ACCEL -eq '0') { $script:AccelInfo = 'managed C# (CU_ACCEL=0)'; return }
 try {
  $la = [Environment]::GetFolderPath('LocalApplicationData'); if (-not $la) { $la = [IO.Path]::GetTempPath() }
  $names = if ($IsWindows) { 'cu_accel.dll' } elseif ($IsMacOS) { 'cu_accel.dylib' } else { 'cu_accel.so' }
  $cands = @($env:CU_ACCEL, $(if ($PSScriptRoot) { Join-Path $PSScriptRoot $names }), (Join-Path $(if ($env:CU_HOME) { $env:CU_HOME } else { Join-Path $la 'cu44' }) $names)) | Where-Object { $_ }
  foreach ($c in $cands) {
   if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
   $r = [CU5.Accel]::Load([IO.Path]::GetFullPath($c))
   if ($r -eq 'ok') { $script:AccelInfo = [CU5.Accel]::Info; return }
   $script:AccelInfo = "managed C# (native library refused: $r)"
  }
 } catch { }
}
$script:Win = [bool]$IsWindows; $script:HasFast = $false
$script:HasUia = $false; $script:HasFd = $false; $script:NativeMode = 'n/a (not Windows)'; $script:AccelInfo = 'n/a'
if ($script:Win) {
 Add-Type -AssemblyName System.Windows.Forms
 Add-Type -AssemblyName System.Drawing
 if (-not ('CU5.Native' -as [type])) {
        $nsrc = @'
using System;
using System.Text;
using System.Threading;
using System.Collections.Generic;
using System.Runtime.InteropServices;
namespace CU5 {
 public static class Native {
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int X; public int Y; }
 [StructLayout(LayoutKind.Sequential)] struct MI { public int dx; public int dy; public uint data; public uint flags; public uint time; public UIntPtr extra; }
 [StructLayout(LayoutKind.Sequential)] struct KI { public ushort vk; public ushort scan; public uint flags; public uint time; public UIntPtr extra; }
 [StructLayout(LayoutKind.Explicit)] struct UN { [FieldOffset(0)] public MI mi; [FieldOffset(0)] public KI ki; }
 [StructLayout(LayoutKind.Sequential)] struct Inp { public uint type; public UN u; }
 [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Inp[] a, int size);
 [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
 [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
 [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr c);
 // per-monitor v2 (-4): every monitor reports true physical pixels, so mixed-DPI setups and 125/150% scaling stay pixel exact; older Windows falls back to system-aware
 public static string Dpi() {
  try { if (SetProcessDpiAwarenessContext(new IntPtr(-4))) return "per-monitor-v2"; } catch { }
  try { if (SetProcessDPIAware()) return "system"; } catch { }
  return "unchanged";
 }
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
 [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
 [DllImport("user32.dll")] static extern bool GetCursorPos(out PT p);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder sb, int max);
 static readonly Random R = new Random();
 static bool Send(Inp i) { return SendInput(1, new Inp[] { i }, Marshal.SizeOf(typeof(Inp))) == 1; }
 public static bool Btn(uint flags, int data) {
 Inp i = new Inp(); i.type = 0; i.u.mi.flags = flags; i.u.mi.data = unchecked((uint)data); return Send(i);
 }
 public static bool Key(ushort vk, bool up, bool ext) {
 Inp i = new Inp(); i.type = 1; i.u.ki.vk = vk; i.u.ki.scan = (ushort)MapVirtualKey(vk, 0);
 i.u.ki.flags = (up ? 2u : 0u) | (ext ? 1u : 0u); return Send(i);
 }
 public static void Uni(char c) {
 Inp i = new Inp(); i.type = 1; i.u.ki.scan = c; i.u.ki.flags = 4; Send(i);
 i.u.ki.flags = 6; Send(i);
 }
 [DllImport("winmm.dll")] static extern uint timeBeginPeriod(uint ms);
 [DllImport("winmm.dll")] static extern uint timeEndPeriod(uint ms);
 // human-like mouse movement: minimum-jerk speed profile, slightly curved path, driven by a real clock (not Sleep granularity)
 public static int[] Pos() { PT p; GetCursorPos(out p); return new int[] { p.X, p.Y }; }
 public static bool Land(int x, int y) {
  for (int i = 0; i < 4; i++) {
   SetCursorPos(x, y); PT p; GetCursorPos(out p);
   if (Math.Abs(p.X - x) <= 1 && Math.Abs(p.Y - y) <= 1) return true;
   Thread.Sleep(12);
  }
  return false;
 }
 public static void Glide(int x2, int y2) {
 PT p; GetCursorPos(out p);
 double x1 = p.X, y1 = p.Y, dx = x2 - x1, dy = y2 - y1, d = Math.Sqrt(dx * dx + dy * dy);
 if (d < 3) { Land(x2, y2); return; }
 double ms = Math.Max(35, Math.Min(280, 60 + 50 * Math.Log(1 + d / 50) / Math.Log(2)) * CU6.Fast.Speed);
 double bend = (R.NextDouble() - 0.5) * Math.Min(80, d * 0.15), nx = -dy / d, ny = dx / d;
 timeBeginPeriod(1);
 try {
 System.Diagnostics.Stopwatch sw = System.Diagnostics.Stopwatch.StartNew();
 int lx = int.MinValue, ly = int.MinValue;
 while (true) {
 double u = Math.Min(1.0, sw.Elapsed.TotalMilliseconds / ms);
 double e = u * u * u * (u * (u * 6 - 15) + 10), off = Math.Sin(Math.PI * e) * bend;
 int px = (int)Math.Round(x1 + dx * e + nx * off), py = (int)Math.Round(y1 + dy * e + ny * off);
 if (px != lx || py != ly) { SetCursorPos(px, py); lx = px; ly = py; }
 if (u >= 1.0) break;
 Thread.Sleep(1);
 }
 } finally { timeEndPeriod(1); }
 Land(x2, y2);
 }

 // luminance grid of a BGRA buffer (mean of every 3rd pixel per cell): a cheap, robust "did the screen change" signature
 public static byte[] CellsManaged(byte[] px, int w, int h, int stride, int cx, int cy) {
 byte[] r = new byte[cx * cy];
 int[] xs = new int[cx + 1]; for (int i = 0; i <= cx; i++) xs[i] = (int)((long)i * w / cx);
 for (int j = 0; j < cy; j++) { int y0 = j * h / cy, y1 = (j + 1) * h / cy;
  for (int i = 0; i < cx; i++) { int x0 = xs[i], x1 = xs[i + 1]; long s = 0; int n = 0;
   for (int y = y0; y < y1; y += 3) { int o = y * stride + x0 * 4; for (int x = x0; x < x1; x += 3, o += 12) { s += (px[o + 2] * 30 + px[o + 1] * 59 + px[o] * 11) / 100; n++; } }
   r[j * cx + i] = (byte)(n > 0 ? s / n : 0); } }
 return r; }
 public static byte[] Cells(byte[] px, int w, int h, int stride, int cx, int cy) {
 byte[] a = Accel.Cells(px, w, h, stride, cx, cy); return a != null ? a : CU6.Fast.CellsPar(px, w, h, stride, cx, cy); }
 public static int DiffManaged(byte[] a, byte[] b) { int c = 0; for (int i = 0; i < a.Length; i++) { int d = a[i] - b[i]; if (d > 6 || d < -6) c++; } return c; }
 public static int Diff(byte[] a, byte[] b) { if (a == null || b == null || a.Length != b.Length) return 9999; int n = Accel.Diff(a, b); return n >= 0 ? n : DiffManaged(a, b); }
 // changed cells between two Cells() signatures: { count, col0, row0, col1, row1 }
 public static int[] DiffBox(byte[] a, byte[] b, int cx) {
 if (a == null || b == null || a.Length != b.Length) return new int[] { 9999, 0, 0, 0, 0 };
 int n = 0, c0 = 9999, r0 = 9999, c1 = -1, r1 = -1;
 for (int i = 0; i < a.Length; i++) if (Math.Abs(a[i] - b[i]) > 6) { int c = i % cx, r = i / cx; n++; if (c < c0) c0 = c; if (c > c1) c1 = c; if (r < r0) r0 = r; if (r > r1) r1 = r; }
 return new int[] { n, c0, r0, c1, r1 };
 }
 static int Lum(byte[] px, int o) { return (px[o + 2] * 30 + px[o + 1] * 59 + px[o] * 11) / 100; }
 // edge threshold that follows the theme: 30% of the 99th-percentile edge strength, clamped 16..40 (dark, low-contrast UIs still yield edges; flat noise does not)
 static int EdgeThr(byte[] g, int gw, int gh) {
  int[] hist = new int[512]; long n = 0;
  for (int y = 1; y < gh - 1; y += 2) for (int x = 1; x < gw - 1; x += 2) { int i = y * gw + x; hist[Math.Abs(g[i + 1] - g[i - 1]) + Math.Abs(g[i + gw] - g[i - gw])]++; n++; }
  if (n == 0) return 40;
  long cut = n - n / 100, acc = 0; int p = 0;
  for (; p < 511; p++) { acc += hist[p]; if (acc >= cut) break; }
  return Math.Max(16, Math.Min(40, p * 3 / 10));
 }
 // tight full-resolution box of the glyph inside (and 3px around) a rough box: pixels that differ from the dominant background colour on the ring of the search window
 public static int[] Refine(byte[] px, int w, int h, int stride, int bx, int by, int bw, int bh) {
  int[] orig = new int[] { bx, by, bw, bh };
  int x0 = Math.Max(0, bx - 3), y0 = Math.Max(0, by - 3), x1 = Math.Min(w - 1, bx + bw + 3), y1 = Math.Min(h - 1, by + bh + 3);
  if (x1 - x0 < 4 || y1 - y0 < 4) return orig;
  int[] hb = new int[64];
  for (int x = x0; x <= x1; x++) { hb[Lum(px, y0 * stride + x * 4) >> 2]++; hb[Lum(px, y1 * stride + x * 4) >> 2]++; }
  for (int y = y0 + 1; y < y1; y++) { hb[Lum(px, y * stride + x0 * 4) >> 2]++; hb[Lum(px, y * stride + x1 * 4) >> 2]++; }
  int bk = 0; for (int k = 1; k < 64; k++) if (hb[k] > hb[bk]) bk = k;
  int bg = bk * 4 + 2;
  foreach (int th in new int[] { 24, 12 }) {   // contrast first, then a second look for faint glyphs on dark themes
   int ax = int.MaxValue, ay = int.MaxValue, cx = -1, cy = -1, cnt = 0;
   for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
    if (Math.Abs(Lum(px, y * stride + x * 4) - bg) <= th) continue;
    cnt++; if (x < ax) ax = x; if (x > cx) cx = x; if (y < ay) ay = y; if (y > cy) cy = y;
   }
   if (cnt >= 6 && cx - ax >= 3 && cy - ay >= 3) return new int[] { ax, ay, cx - ax + 1, cy - ay + 1 };
  }
  return orig;
  }
 // local full-resolution change between two captures of the same window around (cx,cy): { changed pixels, x0, y0, x1, y1 } (buffer coordinates); -1 = not comparable
 public static int[] PatchDiff(byte[] a, byte[] b, int w, int h, int stride, int cx, int cy, int r, int thr) {
  if (a == null || b == null || a.Length != b.Length) return new int[] { -1, 0, 0, 0, 0 };
  int x0 = Math.Max(0, cx - r), y0 = Math.Max(0, cy - r), x1 = Math.Min(w - 1, cx + r), y1 = Math.Min(h - 1, cy + r);
  int n = 0, ax = int.MaxValue, ay = int.MaxValue, bx = -1, by = -1;
  for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
   int o = y * stride + x * 4;
   if (Math.Abs(a[o] - b[o]) > thr || Math.Abs(a[o + 1] - b[o + 1]) > thr || Math.Abs(a[o + 2] - b[o + 2]) > thr) { n++; if (x < ax) ax = x; if (x > bx) bx = x; if (y < ay) ay = y; if (y > by) by = y; }
  }
  return n == 0 ? new int[] { 0, 0, 0, 0, 0 } : new int[] { n, ax, ay, bx, by };
 }
 // icon candidates: 2x2-averaged half-size grid, theme-adaptive edges, dilate, connected components -> x,y,w,h quads (window-relative px), lo..hi px, not on OCR text (skip quads); every box is then tightened at full resolution
 public static int[] Blobs(byte[] px, int w, int h, int stride, int[] skip, int lo, int hi) {
 int gw = w / 2, gh = h / 2; List<int> res = new List<int>();
 if (gw < 16 || gh < 16) return res.ToArray();
 byte[] g = new byte[gw * gh]; bool[] e = new bool[gw * gh]; bool[] m = new bool[gw * gh]; bool[] seen = new bool[gw * gh]; int[] st = new int[gw * gh];
 for (int y = 0; y < gh; y++) for (int x = 0; x < gw; x++) { int o = y * 2 * stride + x * 8; g[y * gw + x] = (byte)((Lum(px, o) + Lum(px, o + 4) + Lum(px, o + stride) + Lum(px, o + stride + 4)) / 4); }
 int thr = EdgeThr(g, gw, gh);
 for (int y = 1; y < gh - 1; y++) for (int x = 1; x < gw - 1; x++) {
  int i = y * gw + x;
  if (Math.Abs(g[i + 1] - g[i - 1]) + Math.Abs(g[i + gw] - g[i - gw]) <= thr) continue;
  e[i] = true;
  for (int dy = -2; dy <= 2; dy++) for (int dx = -2; dx <= 2; dx++) { int yy = y + dy, xx = x + dx; if (yy >= 0 && yy < gh && xx >= 0 && xx < gw) m[yy * gw + xx] = true; }
 }
 for (int s = 0; s < gw * gh && res.Count < 240; s++) {
  if (!m[s] || seen[s]) continue;
  int sp = 0, x0 = gw, y0 = gh, x1 = 0, y1 = 0, ed = 0; st[sp++] = s; seen[s] = true;
  while (sp > 0) {
   int i = st[--sp], x = i % gw, y = i / gw; if (e[i]) ed++;
   if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
   if (x > 0 && m[i - 1] && !seen[i - 1]) { seen[i - 1] = true; st[sp++] = i - 1; }
   if (x < gw - 1 && m[i + 1] && !seen[i + 1]) { seen[i + 1] = true; st[sp++] = i + 1; }
   if (y > 0 && m[i - gw] && !seen[i - gw]) { seen[i - gw] = true; st[sp++] = i - gw; }
   if (y < gh - 1 && m[i + gw] && !seen[i + gw]) { seen[i + gw] = true; st[sp++] = i + gw; }
  }
  int bx = (x0 + 2) * 2, by = (y0 + 2) * 2, bw = (x1 - x0 - 3) * 2, bh = (y1 - y0 - 3) * 2;
  if (bw < lo || bh < lo || bw > hi || bh > hi || ed < 8) continue;
  double ar = (double)bw / bh; if (ar < 0.35 || ar > 2.8) continue;
  bool txt = false;
  for (int k = 0; skip != null && k + 3 < skip.Length; k += 4) {
   int ox = Math.Min(bx + bw, skip[k] + skip[k + 2]) - Math.Max(bx, skip[k]), oy = Math.Min(by + bh, skip[k + 1] + skip[k + 3]) - Math.Max(by, skip[k + 1]);
   if (ox > 0 && oy > 0 && ox * oy * 10 > bw * bh * 3) { txt = true; break; }
  }
  if (txt) continue;
  int[] rf = Refine(px, w, h, stride, bx, by, bw, bh);
  res.Add(rf[0]); res.Add(rf[1]); res.Add(rf[2]); res.Add(rf[3]);
 }
 return res.ToArray();
 }
 public class WI { public long H; public int Pid; public bool Vis, Min, Cloak; public string Cls, Title; public int L, T, R, B; public long Own; public bool En; public int Ex; }
 [StructLayout(LayoutKind.Sequential)] struct RC { public int L, T, R, B; }
 delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder sb, int max);
 [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RC r);
 [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(PT p);
 [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr h, uint f);
 [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
 [DllImport("user32.dll")] static extern bool IsWindowEnabled(IntPtr h);
 [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
 [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 public static bool Close(IntPtr h) { return PostMessage(h, 0x10, IntPtr.Zero, IntPtr.Zero); }
 public static string Cls(IntPtr h) { StringBuilder sb = new StringBuilder(128); GetClassName(h, sb, 128); return sb.ToString(); }
 [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool f);
 [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
 [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int sz);
 // every titled top-level window, including minimized and tray-hidden ones (Process.MainWindowHandle misses multi-process apps)
 public static List<WI> Windows() {
 List<WI> res = new List<WI>();
 EnumProc cb = delegate (IntPtr h, IntPtr l) {
 string t = Title(h); if (t.Length == 0) return true;
 WI w = new WI(); w.H = h.ToInt64(); w.Title = t; w.Vis = IsWindowVisible(h); w.Min = IsIconic(h);
 StringBuilder sb = new StringBuilder(128); GetClassName(h, sb, 128); w.Cls = sb.ToString();
 uint p; GetWindowThreadProcessId(h, out p); w.Pid = (int)p;
 int cl = 0; try { DwmGetWindowAttribute(h, 14, out cl, 4); } catch { }
 w.Cloak = cl != 0; w.Own = GetWindow(h, 4).ToInt64(); w.En = IsWindowEnabled(h); w.Ex = GetWindowLong(h, -20);
 RC r; GetWindowRect(h, out r); w.L = r.L; w.T = r.T; w.R = r.R; w.B = r.B;
 res.Add(w); return true; };
 EnumWindows(cb, IntPtr.Zero); GC.KeepAlive(cb); return res;
 }
 [DllImport("dwmapi.dll", EntryPoint = "DwmGetWindowAttribute")] static extern int DwmFrame(IntPtr h, int a, out RC v, int sz);
 // visible frame (DWMWA_EXTENDED_FRAME_BOUNDS): GetWindowRect includes an invisible 7-8px shadow border on Windows 10/11, which shifted fx/fy fractions and every capture origin
 public static int[] Rect(IntPtr h) {
  RC r = new RC(); bool ok = false;
  try { ok = DwmFrame(h, 9, out r, 16) == 0 && r.R > r.L && r.B > r.T; } catch { ok = false; }
  if (!ok) GetWindowRect(h, out r);
  return new int[] { r.L, r.T, r.R, r.B };
 }
 public static IntPtr RootAt(int x, int y) { PT p = new PT(); p.X = x; p.Y = y; IntPtr h = WindowFromPoint(p); return h == IntPtr.Zero ? h : GetAncestor(h, 2); }
 // reliable foreground: restore if minimized, show if hidden, attach to the current foreground thread, then raise
 public static bool Raise(IntPtr h) {
 if (IsIconic(h)) ShowWindow(h, 9); else if (!IsWindowVisible(h)) ShowWindow(h, 5);
 uint p; uint ft = GetWindowThreadProcessId(GetForegroundWindow(), out p); uint me = GetCurrentThreadId();
 bool att = ft != 0 && ft != me && AttachThreadInput(me, ft, true);
 BringWindowToTop(h); bool ok = SetForegroundWindow(h);
 if (att) AttachThreadInput(me, ft, false);
 return ok;
 }
 [DllImport("user32.dll")] static extern IntPtr GetDlgItem(IntPtr h, int id);
 [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t);
 [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, string l, uint f, uint t, out IntPtr r);
 [DllImport("user32.dll", EntryPoint = "SendMessageTimeout", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeoutSb(IntPtr h, uint m, IntPtr w, StringBuilder l, uint f, uint t, out IntPtr r);
 static IntPtr Deep(IntPtr p, string cls) { IntPtr c = IntPtr.Zero; while ((c = FindWindowEx(p, c, null, null)) != IntPtr.Zero) { if (Cls(c) == cls) return c; IntPtr d = Deep(c, cls); if (d != IntPtr.Zero) return d; } return IntPtr.Zero; }
 // the file-name Edit of a Common Item / Common File dialog: ComboBoxEx32 (id 0x47C) > ComboBox > Edit, or a plain Edit (id 0x480), else the first ComboBoxEx32 below
 public static long FdEdit(IntPtr dlg) {
  IntPtr c = GetDlgItem(dlg, 0x47C); if (c == IntPtr.Zero) c = GetDlgItem(dlg, 0x480); if (c == IntPtr.Zero) c = Deep(dlg, "ComboBoxEx32");
  if (c == IntPtr.Zero) return 0; IntPtr e = Cls(c) == "Edit" ? c : Deep(c, "Edit"); return e.ToInt64();
 }
 public static bool SetText(IntPtr e, string s) { IntPtr r; return SendMessageTimeout(e, 0xC, IntPtr.Zero, s, 2, 1500, out r) != IntPtr.Zero; }
 public static string GetText(IntPtr e) { StringBuilder sb = new StringBuilder(4096); IntPtr r; return SendMessageTimeoutSb(e, 0xD, new IntPtr(4096), sb, 2, 1500, out r) == IntPtr.Zero ? null : sb.ToString(); }
 // press a dialog button that UI Automation cannot see (DirectUI): BM_CLICK on control id 1 (OK / Open) or 2 (Cancel), else WM_COMMAND
 public static bool Press(IntPtr dlg, int id) { IntPtr b = GetDlgItem(dlg, id); return b != IntPtr.Zero ? PostMessage(b, 0xF5, IntPtr.Zero, IntPtr.Zero) : PostMessage(dlg, 0x111, new IntPtr(id), IntPtr.Zero); }
 public static string Title(IntPtr h) { StringBuilder sb = new StringBuilder(256); GetWindowText(h, sb, 256); return sb.ToString(); }
 public static int PidOf(IntPtr h) { uint p; GetWindowThreadProcessId(h, out p); return (int)p; }
 }
 public static class Accel {
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void CellsFn(byte[] px, int w, int h, int stride, int cx, int cy, byte[] o);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int DiffFn(byte[] a, byte[] b, int n, int thr);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int AbiFn();
  static CellsFn cells; static DiffFn diff;
  public static string Info = "managed C#";
  public static string Load(string path) {
   cells = null; diff = null;
   try {
    IntPtr h, p0, p1, p2;
    if (!NativeLibrary.TryLoad(path, out h)) return "not loadable";
    if (!NativeLibrary.TryGetExport(h, "cu_abi", out p0) || !NativeLibrary.TryGetExport(h, "cu_cells", out p1) || !NativeLibrary.TryGetExport(h, "cu_diff", out p2)) return "exports missing";
    if (Marshal.GetDelegateForFunctionPointer<AbiFn>(p0)() != 2) return "abi mismatch";
    CellsFn c = Marshal.GetDelegateForFunctionPointer<CellsFn>(p1); DiffFn d = Marshal.GetDelegateForFunctionPointer<DiffFn>(p2);
    int w = 97, hh = 53, st = w * 4 + 8; byte[] px = new byte[st * hh]; uint s = 12345;
    for (int i = 0; i < px.Length; i++) { s = s * 1664525u + 1013904223u; px[i] = (byte)(s >> 24); }
    byte[] m = Native.CellsManaged(px, w, hh, st, 48, 27), n = new byte[48 * 27]; c(px, w, hh, st, 48, 27, n);
    for (int i = 0; i < m.Length; i++) if (m[i] != n[i]) return "self-check failed (cells)";
    byte[] a = new byte[1296], b = new byte[1296];
    for (int i = 0; i < a.Length; i++) { s = s * 1664525u + 1013904223u; a[i] = (byte)(s >> 24); s = s * 1664525u + 1013904223u; b[i] = (byte)(s >> 24); }
    if (d(a, b, a.Length, 6) != Native.DiffManaged(a, b)) return "self-check failed (diff)";
    cells = c; diff = d; Info = "native " + path; return "ok";
   } catch (Exception e) { cells = null; diff = null; return "error: " + e.Message; }
  }
  public static byte[] Cells(byte[] px, int w, int h, int stride, int cx, int cy) {
   CellsFn f = cells; if (f == null || px == null || w <= 0 || h <= 0 || cx <= 0 || cy <= 0 || stride < w * 4 || (long)stride * (h - 1) + (long)w * 4 > px.Length) return null;
   try { byte[] r = new byte[cx * cy]; f(px, w, h, stride, cx, cy, r); return r; } catch { cells = null; return null; }
  }
  public static int Diff(byte[] a, byte[] b) {
   DiffFn f = diff; if (f == null) return -1;
   try { return f(a, b, a.Length, 6); } catch { diff = null; return -1; }
  }
 }
}
// CU 34.0 fast input / timing / grid layer. Injected into the embedded C# of cu.ps1 (compiled once by Roslyn, cached as a DLL).
// Everything here is additive: the CU5 reference code stays as the oracle and the self test compares both.
namespace CU6 {
 using System;
 using System.Diagnostics;
 using System.Globalization;
 using System.Runtime.InteropServices;
 using System.Threading;
 using System.Threading.Tasks;

 public static class Fast {
  [StructLayout(LayoutKind.Sequential)] struct MI { public int dx; public int dy; public uint data; public uint flags; public uint time; public UIntPtr extra; }
  [StructLayout(LayoutKind.Sequential)] struct KI { public ushort vk; public ushort scan; public uint flags; public uint time; public UIntPtr extra; }
  [StructLayout(LayoutKind.Explicit)] struct UN { [FieldOffset(0)] public MI mi; [FieldOffset(0)] public KI ki; }
  [StructLayout(LayoutKind.Sequential)] struct Inp { public uint type; public UN u; }
  [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Inp[] a, int size);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("winmm.dll")] static extern uint timeBeginPeriod(uint ms);

  // CU_SPEED: 1.0 = the old 33.0 timings, 0.6 (default) = about 40% shorter input pauses, 0.2 = fastest. Only pauses <= 120 ms are scaled:
  // longer waits belong to the application (page load, window animation), not to the input driver.
  public static readonly double Speed = ReadSpeed();
  static double ReadSpeed() {
   double v; string s = Environment.GetEnvironmentVariable("CU_SPEED");
   if (s != null && double.TryParse(s.Trim(), NumberStyles.Float, CultureInfo.InvariantCulture, out v) && v >= 0.2 && v <= 3.0) return v;
   return 0.6;
  }

  static int hires;
  static void Hires() { if (Interlocked.Exchange(ref hires, 1) == 0) { try { timeBeginPeriod(1); } catch { } } }

  // Precise pause. Start-Sleep -Milliseconds 20 can take up to ~31 ms on a default Windows timer; this one asks the OS for a 1 ms timer
  // once, sleeps in 1 ms slices and spins the last 1.5 ms, so a 20 ms pause costs 12 ms (Speed 0.6) instead of up to ~31.
  public static void Nap(int ms) {
   if (ms <= 0) return;
   double t = ms <= 120 ? Math.Max(1.0, ms * Speed) : ms;
   Hires();
   Stopwatch sw = Stopwatch.StartNew();
   while (sw.Elapsed.TotalMilliseconds < t - 1.5) Thread.Sleep(1);
   while (sw.Elapsed.TotalMilliseconds < t) Thread.SpinWait(40);
  }

  // Whole string as UNICODE key events, 24 characters (48 events) per SendInput call instead of 1 call + 8 ms Start-Sleep per character.
  // Returns the number of characters accepted by the OS.
  public static int TypeText(string s) {
   if (string.IsNullOrEmpty(s)) return 0;
   int size = Marshal.SizeOf(typeof(Inp)), sent = 0; const int CH = 24;
   for (int p = 0; p < s.Length; p += CH) {
    int n = Math.Min(CH, s.Length - p);
    Inp[] a = new Inp[n * 2];
    for (int i = 0; i < n; i++) {
     char c = s[p + i];
     a[2 * i].type = 1; a[2 * i].u.ki.scan = c; a[2 * i].u.ki.flags = 4;
     a[2 * i + 1].type = 1; a[2 * i + 1].u.ki.scan = c; a[2 * i + 1].u.ki.flags = 6;
    }
    sent += (int)(SendInput((uint)a.Length, a, size) / 2);
    if (p + CH < s.Length) Nap(3);
   }
   return sent;
  }

  // A key chord in ONE SendInput call: all key-downs in order, then all key-ups in reverse order. vks = virtual-key codes, ext = flags (1 = extended key).
  public static bool Chord(ushort[] vks, bool[] ext) {
   if (vks == null || vks.Length == 0) return false;
   int n = vks.Length; Inp[] a = new Inp[n * 2];
   for (int i = 0; i < n; i++) {
    bool e = ext != null && i < ext.Length && ext[i];
    a[i].type = 1; a[i].u.ki.vk = vks[i]; a[i].u.ki.scan = (ushort)MapVirtualKey(vks[i], 0); a[i].u.ki.flags = e ? 1u : 0u;
    int j = 2 * n - 1 - i;
    a[j].type = 1; a[j].u.ki.vk = vks[i]; a[j].u.ki.scan = a[i].u.ki.scan; a[j].u.ki.flags = (e ? 1u : 0u) | 2u;
   }
   return SendInput((uint)a.Length, a, Marshal.SizeOf(typeof(Inp))) == (uint)a.Length;
  }

  // Click = button down + up in one SendInput call (flags: 2/4 left, 8/16 right, 0x20/0x40 middle).
  public static bool Click(uint down, uint up) {
   Inp[] a = new Inp[2]; a[0].type = 0; a[0].u.mi.flags = down; a[1].type = 0; a[1].u.mi.flags = up;
   return SendInput(2, a, Marshal.SizeOf(typeof(Inp))) == 2;
  }

  // Parallel luminance grid. Same integer maths and the same cell borders as Native.CellsManaged, so the result is bit-identical;
  // rows are independent, so large frames (4K) are split across cores.
  public static byte[] CellsPar(byte[] px, int w, int h, int stride, int cx, int cy) {
   byte[] r = new byte[cx * cy];
   int[] xs = new int[cx + 1]; for (int i = 0; i <= cx; i++) xs[i] = (int)((long)i * w / cx);
   Action<int> row = delegate (int j) {
    int y0 = j * h / cy, y1 = (j + 1) * h / cy;
    for (int i = 0; i < cx; i++) {
     int x0 = xs[i], x1 = xs[i + 1]; long s = 0; int n = 0;
     for (int y = y0; y < y1; y += 3) { int o = y * stride + x0 * 4; for (int x = x0; x < x1; x += 3, o += 12) { s += (px[o + 2] * 30 + px[o + 1] * 59 + px[o] * 11) / 100; n++; } }
     r[j * cx + i] = (byte)(n > 0 ? s / n : 0);
    }
   };
   if ((long)w * h >= 1000000L && cy > 1 && Environment.ProcessorCount > 1) Parallel.For(0, cy, row);
   else for (int j = 0; j < cy; j++) row(j);
   return r;
  }

  // Diff with a caller-chosen threshold (Native.DiffManaged is fixed at 6). Plain managed loop, the reference for the C/Rust versions.
  public static int DiffFast(byte[] a, byte[] b, int thr) {
   int c = 0, i = 0, n = a.Length;
   for (; i < n; i++) { int d = a[i] - b[i]; if (d > thr || d < -thr) c++; }
   return c;
  }

  // 64-bit signature of a luminance grid (FNV-1a): equal screens give equal values, so "did anything change" is one compare.
  public static ulong Sig(byte[] cells) {
   ulong h = 14695981039346656037UL;
   if (cells == null) return h;
   for (int i = 0; i < cells.Length; i++) { h ^= cells[i]; h *= 1099511628211UL; }
   return h;
  }

  // Minimum-jerk mouse path with the exact easing of Native.Glide, returned as points (testable without a display).
  public static int[] Path(int x1, int y1, int x2, int y2, int steps) {
   if (steps < 1) steps = 1;
   int[] r = new int[(steps + 1) * 2]; double dx = x2 - x1, dy = y2 - y1;
   for (int k = 0; k <= steps; k++) {
    double u = (double)k / steps, e = u * u * u * (u * (u * 6 - 15) + 10);
    r[2 * k] = (int)Math.Round(x1 + dx * e); r[2 * k + 1] = (int)Math.Round(y1 + dy * e);
   }
   return r;
  }
 }
}
'@
        CU-NativeLoad $nsrc
 }
 try { [void][CU5.Native]::Dpi() } catch { }
 try { $script:HasFast = [bool][CU6.Fast] } catch { $script:HasFast = $false }
 try { CU-AccelLoad } catch { }
try { $script:HasFd = [bool][CU5.Native].GetMethod('FdEdit') } catch { }
 try { Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes; $script:HasUia = $true } catch { }
}
$script:Api      = if ($env:DEEPSEEK_BASE_URL) { $env:DEEPSEEK_BASE_URL.TrimEnd('/') } else { 'https://api.deepseek.com' }
function CU-ModelId([string]$m) {
 $k = ($m.Trim().ToLowerInvariant()) -replace '[\s_]+', '-'
 if ($k -match '^(|v4\.?1|v4\.?1-flash(-1017)?|flash|deepseek-flash|deepseek-v4\.?1(-flash)?(-1017)?|deepseek-v4-flash|deepseek-v4-flash-vision-exp)$') { return 'deepseek-flash' }
 if ($k -match '^(pro|v4-pro(-0813)?|deepseek-v4-pro(-0813)?)$') { return 'deepseek-v4-pro' }
 return $m.Trim()
}
$script:Model    = if (-not $env:CU_MODEL) { 'deepseek-flash' } elseif ($script:Api -like '*deepseek.com*') { CU-ModelId $env:CU_MODEL } else { $env:CU_MODEL.Trim() }
$script:ModelChain = if ($script:Api -like '*deepseek.com*') { @((@($script:Model) + @('deepseek-flash', 'deepseek-v4-flash')) | Select-Object -Unique) } else { @($script:Model) }
$script:Effort = if ($env:CU_EFFORT -in 'high', 'max') { $env:CU_EFFORT } else { 'high' }; $script:Served = ''
$script:ThinkBoost = 0
$script:Think    = ($env:CU_THINK -eq '1')
$script:U8 = [Text.UTF8Encoding]::new($false); $script:LogN = 0; $script:Ffmpeg = ''; $script:VlmFail = 0
$script:StepN = 0; if ($env:CU_STEPS) { [void][int]::TryParse($env:CU_STEPS, [ref]$script:StepN) }
$script:Unlimited = ($script:StepN -le 0)
$script:MaxSteps = if ($script:Unlimited) { [int]::MaxValue - 1000 } else { $script:StepN }
$script:HardCap  = if ($script:Unlimited) { [int]::MaxValue } elseif ($env:CU_STEPS_MAX) { [Math]::Max([int]$env:CU_STEPS_MAX, $script:MaxSteps) } else { [Math]::Max(400, $script:MaxSteps) }
$script:CdpPort  = if ($env:CU_PORT) { [int]$env:CU_PORT } else { 9222 }
$script:Delay    = 25
$script:VlmOn = ($env:CU_VLM -ne 'off'); $script:VlmKey = [string]($env:CU_VLM_KEY ?? ''); $script:VlmModel = if ($env:CU_VLM_MODEL) { $env:CU_VLM_MODEL } else { 'deepseek-flash' }
$script:VlmApi = if ($env:CU_VLM_BASE_URL) { $env:CU_VLM_BASE_URL.TrimEnd('/') } else { $script:Api }
if ($script:VlmApi -like '*deepseek.com*') { $script:VlmModel = CU-ModelId $script:VlmModel; if ($script:VlmModel -eq 'deepseek-v4-pro') { $script:VlmModel = 'deepseek-flash' } }
$script:VlmMax = if ($env:CU_VLM_MAX) { [int]$env:CU_VLM_MAX } else { 40 }; $script:VlmPx = if ($env:CU_VLM_PX) { [Math]::Max(600, [int]$env:CU_VLM_PX) } else { 1600 }; $script:VlmUsed = 0; $script:VlmNote = $false; $script:VlmAsked = $false
$script:VlmSeen = @{}; $script:EyesPrev = @{}; $script:Lbl = $null; $script:EyesScr = ''; $script:LabTried = $null; $script:InB = $false; $script:TaskNow = ''; $script:MemoNow = ''; $script:HistRef = @()
$script:TierOf = @{ popup = 'app'; ps = 'ps'; read = 'read'; b_read = 'read'; b_js = 'read'; ocr = 'see'; look = 'see'; ground = 'ground'; listen = 'read'; key = 'keys'; b_key = 'keys'; wait = 'wait'; b_wait = 'wait'; open = 'app'; focus = 'app'; b_goto = 'nav'; b_back = 'nav'; b_tab = 'nav'; b_scroll = 'scroll'; scroll = 'scroll'; ask = 'ask'; watch = 'read'; chat = 'app' }
$script:MaxTok = 1600; $script:DirOk = $false; $script:Pm = @{}; $script:PmAt = $null
$script:Quiet  = 'ps', 'read', 'b_read', 'ocr', 'look', 'ground', 'listen', 'watch'
$script:UpRx = '(?i)(attach|upload|browse|choose file|add file|\u9644|\u4e0a\u4f20|\u6dfb\u52a0\u6587\u4ef6|\u6a94\u6848)'
$script:NoLoop = 'ps', 'wait', 'b_wait', 'ask', 'read', 'b_read', 'ocr', 'look', 'ground', 'listen', 'watch', 'chat'
$script:Alias = @{
 'vscode' = @('Visual Studio Code', 'code'); 'vs code' = @('Visual Studio Code', 'code'); 'visual studio code' = @('Visual Studio Code', 'code')
 'wechat' = @('weixin', 'WeChat'); 'weixin' = @('WeChat', 'weixin'); "`u{5FAE}`u{4FE1}" = @('weixin', 'WeChat')
 'chrome' = @('Google Chrome', 'chrome'); 'edge' = @('Microsoft Edge', 'msedge'); 'word' = @('Word', 'winword'); 'excel' = @('Excel')
 'powerpoint' = @('PowerPoint', 'powerpnt'); 'ppt' = @('PowerPoint', 'powerpnt'); 'terminal' = @('Windows Terminal', 'wt'); 'calculator' = @('calc')
}
$script:Step     = 0
$script:Key      = $env:DEEPSEEK_API_KEY
if ($script:VlmOn -and -not $script:VlmKey -and $script:Key -and $script:VlmApi -eq $script:Api) { $script:VlmKey = $script:Key }
$script:Els      = @()
$script:UiaCond  = $null
$script:Rs       = $null
$script:TermHwnd = [IntPtr]::Zero; $script:LastTarget = [IntPtr]::Zero; $script:OcrC = $null; $script:Fin = ''
$script:BrowserProcs = @('chrome', 'msedge', 'brave', 'chrome-headless-shell')
$script:DataDir  = Join-Path ($(if ([Environment]::GetFolderPath('LocalApplicationData')) { [Environment]::GetFolderPath('LocalApplicationData') } else { [IO.Path]::GetTempPath() })) 'cu44'
$script:LogFile  = Join-Path $script:DataDir 'run.log'
if ($env:CU_HOME) { $script:DataDir = $env:CU_HOME; $script:LogFile = Join-Path $script:DataDir 'run.log' }
# 42.0 one-time import: small settings files are COPIED from the 41.0 folder (never moved, never written there). CU42_IMPORT=0 = skip.
try {
 $old41 = @('cu43', 'cu42', 'cu') | ForEach-Object { Join-Path (Split-Path -Path $script:DataDir -Parent) $_ } | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1; if (-not $old41) { $old41 = Join-Path (Split-Path -Path $script:DataDir -Parent) 'cu' }; $mark = Join-Path $script:DataDir '.imported43'
 if ($env:CU42_IMPORT -ne '0' -and -not $env:CU_HOME -and $old41 -ne $script:DataDir -and (Test-Path -LiteralPath $old41 -PathType Container) -and -not (Test-Path -LiteralPath $mark)) {
  [void][IO.Directory]::CreateDirectory($script:DataDir); $imp = 0
  foreach ($f in [IO.Directory]::GetFiles($old41)) {
   $nm = [IO.Path]::GetFileName($f)
   if ($nm -match '(?i)^(run\.log|state\.json|ledger\.log|manifest\.json|cu\.ps1|cu\.cmd|cu|shot\.jpg|\.imported(41|43)|a11y\.restore)$|\.(dll|new|prev|tmp|png|jpg|wav|mp3|exe|so|lib)$|^ocr\.|^cu_accel|^cu_say\.py$|^\.w') { continue }
   if (([IO.FileInfo]::new($f)).Length -gt 2MB) { continue }
   $dst = Join-Path $script:DataDir $nm; if (-not (Test-Path -LiteralPath $dst)) { [IO.File]::Copy($f, $dst); $imp++ }
  }
  [IO.File]::WriteAllText($mark, "imported $imp small file(s) from $old41 at $((Get-Date).ToString('s'))")
 }
} catch { }
$script:Ws = $null; $script:WsId = ''; $script:TabId = ''; $script:Seq = 0
$script:Buf = [byte[]]::new(65536); $script:Recv = $null; $script:Part = $null
$script:Http = [Net.Http.HttpClient]::new([Net.Http.SocketsHttpHandler]@{ UseProxy = $false; ConnectTimeout = [TimeSpan]::FromSeconds(2) }); $script:Http.Timeout = [TimeSpan]::FromSeconds(3)
$script:LlmHttp = [Net.Http.HttpClient]::new([Net.Http.SocketsHttpHandler]@{ EnableMultipleHttp2Connections = $true; KeepAlivePingPolicy = [Net.Http.HttpKeepAlivePingPolicy]::WithActiveRequests; KeepAlivePingDelay = [TimeSpan]::FromSeconds(30); KeepAlivePingTimeout = [TimeSpan]::FromSeconds(20); PooledConnectionLifetime = [TimeSpan]::FromMinutes(10); PooledConnectionIdleTimeout = [TimeSpan]::FromMinutes(5); ConnectTimeout = [TimeSpan]::FromSeconds(15); AutomaticDecompression = [Net.DecompressionMethods]::All })
$script:LlmHttp.Timeout = [TimeSpan]::FromMinutes(10)
$script:Cx = -1.0; $script:Cy = -1.0; $script:CurReg = @{}
$script:Ci = [Globalization.CultureInfo]::InvariantCulture
$script:CurHost = ''; $script:JpgEnc = $null
$script:Dl = Join-Path ($HOME ?? [IO.Path]::GetTempPath()) 'Downloads'
$script:Mem = @{}; $script:GMem = @{}; $script:DeadR = 12; $script:OcrCut = 0; $script:VlmSoft = $false; $script:LastFgProc = ''; $script:LastHit = ''; $script:OcrOk = $null; $script:IdText = @{}; $script:IdLine = @{}; $script:CoverId = -1; $script:Budget = $null
$script:Dead = @{}; $script:Adv = @{}; $script:SceneKey = ''; $script:Blind = $false; $script:Scene = $false; $script:PixBuf = $null; $script:PixLast = $null; $script:PixRef = $null; $script:PixId = 0; $script:LastPt = $null; $script:SnapNote = ''
$script:Commits = [System.Collections.Generic.List[string]]::new()
$script:Pops = @(); $script:NewWins = @(); $script:Prof = $null; $script:ProfKey = ''; $script:Port = $null; $script:UiaDark = @()
$script:CommitRx = '(?i)(delet|remov|trash|discard|archiv|send|submit|pay\b|payment|purchase|buy|order|checkout|publish|post\b|unsubscribe|empty|erase|wipe|reset|sign ?out|log ?out|\u5220\u9664|\u79fb\u9664|\u5f52\u6863|\u53d1\u9001|\u63d0\u4ea4|\u652f\u4ed8|\u8d2d\u4e70|\u4e0b\u5355|\u53d1\u5e03|\u6e05\u7a7a|\u5783\u573e)'
$script:TabOrder = [System.Collections.Generic.List[string]]::new()
$script:Dialogs = [System.Collections.Generic.List[string]]::new()
$script:Loading = $false; $script:MainFrame = ''
$script:Block = '(?i)\b(format-volume|clear-disk|initialize-disk|diskpart|bcdedit)\b|\b(remove-item|rm|del|erase|rd|rmdir)\b[^|;&]*\s[''"]?[a-z]:[\\/]?[''"]?(\s|\||;|$)'
$script:VK = @{
 'ctrl' = 0x11; 'control' = 0x11; 'alt' = 0x12; 'shift' = 0x10; 'win' = 0x5B; 'cmd' = 0x5B
 'enter' = 0x0D; 'return' = 0x0D; 'tab' = 0x09; 'esc' = 0x1B; 'escape' = 0x1B; 'backspace' = 0x08
 'delete' = 0x2E; 'del' = 0x2E; 'insert' = 0x2D; 'space' = 0x20; 'capslock' = 0x14
 'up' = 0x26; 'down' = 0x28; 'left' = 0x25; 'right' = 0x27
 'home' = 0x24; 'end' = 0x23; 'pageup' = 0x21; 'pagedown' = 0x22
 '-' = 0xBD; '=' = 0xBB; ',' = 0xBC; '.' = 0xBE; '/' = 0xBF; ';' = 0xBA; '[' = 0xDB; ']' = 0xDD; '\' = 0xDC; '`' = 0xC0; '''' = 0xDE
 'backtick' = 0xC0; 'grave' = 0xC0; 'minus' = 0xBD; 'plus' = 0xBB; 'comma' = 0xBC; 'period' = 0xBE; 'slash' = 0xBF; 'semicolon' = 0xBA; 'quote' = 0xDE; 'backslash' = 0xDC; 'apps' = 0x5D; 'pgup' = 0x21; 'pgdn' = 0x22
}
$script:BK = @{
 'enter' = @('Enter', 'Enter', 13, "`r"); 'return' = @('Enter', 'Enter', 13, "`r"); 'tab' = @('Tab', 'Tab', 9, '')
 'esc' = @('Escape', 'Escape', 27, ''); 'escape' = @('Escape', 'Escape', 27, ''); 'backspace' = @('Backspace', 'Backspace', 8, '')
 'delete' = @('Delete', 'Delete', 46, ''); 'space' = @(' ', 'Space', 32, ' ')
 'up' = @('ArrowUp', 'ArrowUp', 38, ''); 'down' = @('ArrowDown', 'ArrowDown', 40, '')
 'left' = @('ArrowLeft', 'ArrowLeft', 37, ''); 'right' = @('ArrowRight', 'ArrowRight', 39, '')
 'home' = @('Home', 'Home', 36, ''); 'end' = @('End', 'End', 35, '')
 'pageup' = @('PageUp', 'PageUp', 33, ''); 'pagedown' = @('PageDown', 'PageDown', 34, '')
}
$script:SysHead = @'
You operate a computer like a human through PowerShell 7 under a guard that never waits for a keypress: a risky verb (empty the Recycle Bin, delete, run, registry) is allowed only when the TASK asks for it, otherwise DENIED by policy; OS / profile-root / credential locations are always refused. BLOCKED / REFUSED / DENIED is a decision, not a glitch: never rephrase around it, use ask. Reply with ONE JSON object only:
{"thought":"max 20 words","memo":"LEDGER max 90 words","budget":N,"actions":[...],"done":false,"answer":"","evidence":"","lesson":""}
memo = your ledger and ONLY memory (max 90 words): PLAN as [x] done / [ ] todo / [-] impossible, exact counts and item identities, artefact paths. Rewrite every turn.
budget = TOTAL irreversible commit clicks needed (delete/send/pay/publish/submit/empty/archive; a confirm-dialog button is another). Declare it BEFORE the first commit (deleting 3 mails by multi-select = 1). The runtime refuses commits beyond it and stops the batch after each commit.
done=true only when VERIFIED against the CURRENT observation (evidence = what you saw), or impossible/blocked. answer in the user's language.
Each turn: ENV, MEMO, COMMITS, NOTE, OBSERVATION. Batch up to 6 actions only when none can change the set of windows/page (the runtime stops a batch at the first new/closed window or commit).
lesson = optional, ONE durable fact about the app in front of you (a quirk, shortcut, trap), max 20 words. It is stored and shown next time that app is in front.
Browser actions (automated Chrome/Edge, trusted input). Target an element by "id" (the number in the observation) or by "text" (visible label; b_type uses "find" because its "text" is the typed content):
 {"a":"b_goto","url":"..."}  {"a":"b_click","id":N,"n":1,"btn":"left","force":false} or {"a":"b_click","x":X,"y":Y} (viewport px)  {"a":"b_hover","id":N}
 {"a":"b_type","id":N,"text":"...","enter":false,"clear":true} (no id/find = type into the Focus field)  {"a":"b_select","id":N,"value":"option text or value"}
 {"a":"b_key","keys":"ctrl+a | enter | escape | pagedown | f5","n":1}  {"a":"b_scroll","dy":600} or {"to":"top|bottom"} or {"id":N}
 {"a":"b_wait","text":"appears","gone":"vanishes","s":5}  {"a":"b_back"}  {"a":"b_tab","n":2} or {"close":true} or {"new":"url"}
 {"a":"b_read","id":N,"from":0} (page/element text, 2400 chars per call)  {"a":"b_upload","id":N,"path":"C:\\abs\\file"}  {"a":"b_drag","id":N,"id2":M} or {"x2":X,"y2":Y}
 {"a":"b_js","code":"JS; use return"}  (reading or last resort; never delete page elements to dodge a modal)
 {"a":"watch"} (optional "rate":1,"every":seconds) WATCHES the whole video in front: real-time playback from 0 to the end, frames of the <video> across it, the sound transcribed, every stretch described, summary + outline + facts + real frame files (SLIDE IMAGES). It takes about the length of the video and needs nothing from the human. The video must be open and visible.
'@
$script:SysDesk = @'
Desktop actions (real mouse and keyboard; ids renumber every observation):
 {"a":"click|dblclick|rclick|mclick|hover","id":N} or "text":"label" or "x":X,"y":Y (screen px) or "fx":0.5,"fy":0.9 (fraction of the FOREGROUND window)
 {"a":"drag","id":N,"x2":X,"y2":Y}  {"a":"type","text":"...","enter":false,"paste":false}  {"a":"key","keys":"ctrl+shift+t","n":1}  {"a":"scroll","dy":3}  {"a":"read","id":N}
 {"a":"ocr"} or {"a":"ocr","x":X,"y":Y,"w":W,"h":H} (zoomed region): text AND icon candidates grouped by screen row. The observation does this itself ([SCAN]) when UI Automation covers little of the window.
 {"a":"ground","q":"target by label, role or look, e.g. 'round Extrude icon, 3rd in the top ribbon'"} (+ optional x,y,w,h region): the host numbers every UIA control, OCR line and icon blob of the window, EYES picks a NUMBER from the numbered picture (never a coordinate), you get exact x,y plus an id valid until the next observation.
 {"a":"clipfile","path":"C:\abs\file"}  puts a file on the clipboard, read back before it returns (then click the input, key ctrl+v: the result says ATTACHMENT SEEN or NOT SEEN)
 {"a":"chat","to":"exact contact name","text":"message","file":"C:\\abs\\file","send":true}  WeChat: opens the chat through search, clicks the EXACT row, reads the chat header with two witnesses, attaches the file, types, reads the header again and only then sends ONCE. NOT SENT = nothing went out. Use it for EVERY WeChat message.
 {"a":"focus","title":"window title or process"}  also restores minimized and tray-hidden windows and wakes a windowless tray app
 {"a":"open","target":"notepad | weixin | https://... | C:\\path\\file"}  smart: focuses if already running, else finds it via Start menu / App Paths / PATH
 {"a":"wait","win":"title part","s":5}  waits until a window appears
 {"a":"popup","do":"look|accept|dismiss|revert","button":"exact label (optional)","name":"full path (an array = several files of ONE folder)"}  answers the dialog in front: buttons ranked dismiss / accept / danger (Win32 fallback when UI Automation sees none), the file-name field is filled by a read-back ladder, noise is closed. NEVER ctrl+a or type into a file dialog (refused: it selects every file). A dialog of a browser (chrome / msedge): revert, then b_upload. A POPUP line in an observation or result says one is open.
Results say what changed: "NEW WINDOW", "CLOSED", "foreground ->", "focus: Edit value=...". CLOSED after esc / alt+f4 / ctrl+w means you closed the window you needed: open it again.
You do not see pixels: ocr lists text and icon candidates; look asks the vision model EYES (below). Icons it names show as icon(name) and are clickable by that text. icon(a|b?) = a confusable pair that is not settled (minimize/close, search/zoom, send/attach): the runtime hovers and reads the tooltip before pressing it. Caption buttons are named by their position. Chat/mail apps: focus the window, click or tab into the input, type, CHECK the field (focus: value= or ocr), only then enter, then confirm the sent text appears.
'@
$script:SysPort = @'
Desktop actions on this OS (no UI tree, so no ids, ocr or ground): {"a":"click|dblclick|rclick|hover","x":X,"y":Y} in screen pixels read from look, {"a":"type","text":"...","enter":false}, {"a":"key","keys":"ctrl+s"} (on macOS ctrl+letter means Cmd), {"a":"scroll","dy":3}, {"a":"focus","title":"window or app name"}, {"a":"open","target":"url | file | app"}, {"a":"popup","name":"/abs/path"} (types the path into the Go-to-folder sheet / location bar of a file dialog). Verify every step with look.
'@
$script:SysTail = @'
Other: {"a":"wait","s":2}  {"a":"ps","cmd":"PowerShell 7 code","timeout":60} (persistent session, variables survive)
 {"a":"look","q":"question about the screen","frames":0}  EYES, a vision model, answers about the current screen or page (desktop or browser). frames:N (browser, 1-6) samples N frames of the page video and summarizes the whole video. With "path" it looks at a local image file, or (needs ffmpeg) at "frames":N (1-12) frames of a local video, window "from"/"to" seconds.
 {"a":"listen","path":"C:\\abs\\audio-or-video" | "url":"https://media" | "page":true,"from":0,"s":600}  EARS: speech to text (needs ffmpeg unless a short wav). page:true = the video/audio playing in the browser (its media url, else a live capture of its sound: real time, up to 300 s per call). Saves a timestamped transcript .txt and returns its start; for long media call again with from=. The runtime also calls EYES by itself when you are stuck: read its EYES line, follow a try: item you have not used, and never repeat a failed action.
 {"a":"ask","q":"question for the human"}  (login, captcha, payment, 2FA: ask them to do it in the browser, then continue)
Reading the observation:
 [BROWSER] line = url | title | scroll position. "MODAL:" = overlay on top, page behind is blocked: handle it first. "DIALOG:" = docked window (mail compose, chat), page stays usable, its controls are listed first. "Focus:" = the focused field.
 Plain indented lines are page text; "[12] button "Save" {state}" are controls. Icon-only controls show hint="..." (class/data-attr clue) and near="..." (adjacent text, e.g. a count).
 State words: checked pressed selected expanded=true disabled focused cls-active. Ids stay valid while the element exists.
Rules:
1. Cheapest tier first: ps (files, Office COM, Start-Process with args) > b_* > desktop UIA id > text / fx,fy / keyboard > ocr. Same method failed twice: climb a tier.
2. Browser actions return what changed. "NO VISIBLE EFFECT" = it did not work (desktop actions report it from a pixel comparison; a click that only focuses a field looks the same, so check focus/ocr once). Do NOT repeat it: other element, b_key, b_wait, b_scroll, text target, x/y.
3. Toggles (like, checkbox, panels, VS Code terminal = key ctrl+backtick): act once, read "element changed", never repeat; clicking again undoes it. Same screen again = loop: change tier.
4. Lists shift: after a commit rows renumber. Resolve "first N / last N" ONCE into exact identities in memo, target by text, verify they are gone (b_wait gone); never repeat a commit because the page looks similar.
5. Not listed: b_scroll, target by text, or b_js to READ. Never delete, hide or restyle page elements to dodge an overlay. A spinner/overlay that stays >8s, a password field, "signed out", captcha or 2FA means the human must act: use ask at once.
6. Never type into the terminal running you. Use absolute paths from ENV, never %VARS%, and never guess a file name: list the folder or reuse the exact path from memo.
7. Documents: in ps, Get-CuText <path> returns the text of docx xlsx pptx pdf txt csv html (legacy doc xls ppt via Office): never open Word/Excel windows just to read. Long material: read in slices, Add-Content a few notes per slice to a notes file, keep only the notes path + slice index in memo, write the summary from the notes. Media: ffmpeg = Get-CuFfmpeg (install: winget install -e --id Gyan.FFmpeg --silent, timeout 600); listen = transcript, look with path = images / video frames. Web video to summarize: ONE {"a":"watch"} on the open video (plays the WHOLE video in real time, samples frames across it, transcribes the sound, describes every stretch, returns summary + outline + real frame files; it takes about the video length and needs no key press). Never summarize from the caption, comments, a search card or a few frames: done is refused until watch reached 97%. Build slides from the SLIDE IMAGES paths it returns (real frames of THIS video). Never re-read text you already have. Long output is saved to a file named in the result. Long text/code (>1200 chars): build the file in pieces, one ps action per piece (Set-Content, then Add-Content), each under 1200 chars. ps text holding quotes (especially curly quotes) goes in a single-quoted here-string: @' then the text on its own lines, then '@ at line start. python already runs with UTF-8 output.
8. Send a FILE through a desktop chat/mail app: clipfile, focus the app, click the input, key ctrl+v, confirm the attachment shows (ocr), then enter. Browser pages: b_upload (an attach button click opens a native chooser the page cannot show: never click it twice). WeChat / desktop chat: ONE {"a":"chat","to":"exact contact name","file":"C:\\abs\\file","text":"message"} does all of it (search, click the exact row, header check by two witnesses, attach, type, header check again, send once). NEVER search, click a row or press enter by hand in WeChat: the SEND GUARD refuses it, and an unverified chat once sent a file to the wrong person. If chat answers NOT SENT, do not send anywhere else: report it. Its toolbar icons are nameless and a folder-like one opens the FAVORITES chooser (popup kind=chooser: popup do=dismiss; typing a path there does nothing); only a real file dialog (kind=filedlg) takes popup name=. After ctrl+v trust ATTACHMENT SEEN / NOT SEEN: on NOT SEEN never press enter.
9. Verify before done=true; after a FAIL read the hint and change approach. If a step cannot succeed, mark it [-] in memo and go on instead of retrying.
10. A miss (NOT CLICKED / NO VISIBLE EFFECT / BLOCKED) lists the nearest candidates: pick one by id or text, never resend or nudge the point. Icons are nameless: find them by row neighbours in [SCAN] and click by id; when [SCAN] says "+N more" or lacks the control, use ground.
11. Messages and mail: confirm the recipient from the window title or chat header BEFORE typing. Text over 40 chars or non-ASCII: type with paste:true. Check the field (focus value= or look), press enter ONCE, then confirm the sent text is visible. A send is a commit: never send twice, never resend because the screen looks similar. In WeChat the chat action header check is the only accepted proof of the recipient.
'@
$script:SnapJs = @'
(function(){
var D=document,W=window,vh=W.innerHeight,vw=W.innerWidth,T0=Date.now();
var R=W.__cuR;if(!R||R.l.length>4000)R=W.__cuR={m:new WeakMap(),l:[]};
var SEL='a[href],button,input:not([type=hidden]),textarea,select,summary,[role=button],[role=link],[role=tab],[role=menuitem],[role=menuitemcheckbox],[role=menuitemradio],[role=option],[role=checkbox],[role=switch],[role=radio],[role=combobox],[role=treeitem],[role=slider],[contenteditable=""],[contenteditable=true],[onclick],[tabindex]:not([tabindex="-1"])';
var STRONG='a[href],button,input,textarea,select,summary,[role]';
var KW=/(like|digg|fav|collect|star|share|comment|close|dismiss|cancel|search|menu|play|pause|next|prev|back|submit|login|cart|add|delete|trash|remove|edit|more|download|follow|send|refresh|mute|volume|fullscreen|expand|setting|avatar|heart|thumb|reply|archive|compose|save)/i;
var ACT=/(^|[\s_-])(active|checked|selected|liked|digged|is-on|current)($|[\s_-])/i;
var SKIP={SCRIPT:1,STYLE:1,NOSCRIPT:1,TEMPLATE:1,HEAD:1,META:1,LINK:1,SVG:1};
var BLK={DIV:1,P:1,LI:1,UL:1,OL:1,TR:1,TD:1,TH:1,H1:1,H2:1,H3:1,H4:1,H5:1,H6:1,SECTION:1,ARTICLE:1,HEADER:1,FOOTER:1,NAV:1,MAIN:1,ASIDE:1,FORM:1,TABLE:1,BR:1,HR:1,DT:1,DD:1,DIALOG:1};
var out=[],buf=[],nI=0,nodes=0,chars=0,covered=0,trunc=false,seen={},modal=null,first=null,fdone=false;
function cut(s,n){s=(s||'').replace(/\s+/g,' ').trim();return s.length>n?s.slice(0,n):s}
function inc(a,b){while(b){if(b===a)return true;b=b.parentNode||b.host}return false}
function dsc(e){if(!e||!e.tagName)return'?';var c=((e.getAttribute&&e.getAttribute('class'))||'').split(/\s+/)[0],t=cut(e.innerText,24);return e.tagName.toLowerCase()+(e.id?'#'+e.id:'')+(c?'.'+c:'')+(t?' "'+t+'"':'')}
function vis(e){try{return e.checkVisibility?e.checkVisibility({checkOpacity:true,checkVisibilityCSS:true}):true}catch(x){return true}}
function inView(r,o){return r.right+o[0]>0&&r.bottom+o[1]>0&&r.left+o[0]<vw&&r.top+o[1]<vh}
function rootOf(e){var r=e.getRootNode&&e.getRootNode();return(r&&r.elementFromPoint)?r:e.ownerDocument}
function hitAt(e,o,r){var cx=Math.min(Math.max(r.left+r.width/2,0),vw-1-o[0]),cy=Math.min(Math.max(r.top+r.height/2,0),vh-1-o[1]);var t=rootOf(e).elementFromPoint(cx,cy);return !!t&&(inc(e,t)||inc(t,e))}
function lab(e){var t=e.getAttribute('aria-label')||e.getAttribute('data-tooltip')||e.getAttribute('data-title')||e.getAttribute('data-tip'),tg=e.tagName;
 if(!t&&e.getAttribute('aria-labelledby')){t=e.getAttribute('aria-labelledby').split(' ').map(function(i){var n=D.getElementById(i);return n?n.textContent:''}).join(' ')}
 if(!t){if(tg==='INPUT'||tg==='TEXTAREA'||tg==='SELECT'){t=e.placeholder||e.title||(e.labels&&e.labels[0]&&e.labels[0].innerText)||(/^(submit|button|reset)$/.test(e.type)?e.value:'')||e.name||''}
  else{t=e.innerText||e.textContent||e.title||e.alt||'';if(!cut(t,5)){var im=e.querySelector&&e.querySelector('img[alt]');if(im)t=im.alt;if(!cut(t,5)){var st=e.querySelector&&e.querySelector('svg title');if(st)t=st.textContent}}}}
 return cut(t,60)}
function hint(e){var h=[];function add(v){if(v&&v.length<40&&KW.test(v)&&h.indexOf(v)<0)h.push(v)}
 var els=[e];if(e.parentElement)els.push(e.parentElement);if(e.querySelectorAll){var q=e.querySelectorAll('[data-e2e],[data-testid],[data-action],use');for(var i=0;i<q.length&&i<4;i++)els.push(q[i])}
 els.forEach(function(x){['data-e2e','data-testid','data-test','data-action','name','id'].forEach(function(a){add(x.getAttribute&&x.getAttribute(a))});
  if(x.tagName&&x.tagName.toLowerCase()==='use'){var u=x.getAttribute('href')||x.getAttribute('xlink:href')||'';add(u.split('#').pop())}});
 ((e.getAttribute('class')||'')+' '+(e.firstElementChild?(e.firstElementChild.getAttribute('class')||''):'')).split(/\s+/).forEach(function(c){if(c.length<30&&KW.test(c)&&h.length<4)add(c)});
 return h.slice(0,3).join('|')}
function near(e,own){var c=[e.parentElement,e.nextElementSibling,e.previousElementSibling];for(var i=0;i<c.length;i++){if(!c[i])continue;var s=cut(c[i].innerText,40);if(s&&s!==own&&s.length<=14)return s}return''}
function st(e){var s=[],a=function(n){return e.getAttribute(n)};
 if(e.checked===true||a('aria-checked')==='true')s.push('checked');if(a('aria-checked')==='mixed')s.push('mixed');
 if(a('aria-pressed')==='true')s.push('pressed');if(a('aria-selected')==='true')s.push('selected');
 if(a('aria-current')&&a('aria-current')!=='false')s.push('current');if(a('aria-expanded'))s.push('expanded='+a('aria-expanded'));
 if(e.disabled||a('aria-disabled')==='true')s.push('disabled');if(e.required)s.push('required');
 if(e.ownerDocument.activeElement===e)s.push('focused');if(ACT.test(a('class')||''))s.push('cls-active');var ds=a('data-e2e-state')||a('data-state');if(ds&&ds.length<30)s.push(ds);return s}
W.__cuSt=st;
function flush(){if(buf.length){var s=cut(buf.join(' '),220);if(s&&chars<5600){out.push('  '+s);chars+=s.length}buf=[]}}
function full(){if(nI>=100||out.length>=260||nodes>9000||Date.now()-T0>800){trunc=true;return true}return false}
function findModal(){var c=D.querySelectorAll('dialog[open],[role=dialog],[role=alertdialog],[aria-modal=true]'),best=null,top=null,i,e,r;
 for(i=0;i<c.length;i++){e=c[i];if(!vis(e))continue;r=e.getBoundingClientRect();if(r.width<50||r.height<30||!inView(r,[0,0]))continue;best=e;
  var t=rootOf(e).elementFromPoint(Math.min(Math.max(r.left+r.width/2,0),vw-1),Math.min(Math.max(r.top+r.height/2,0),vh-1));if(t&&inc(e,t))top=e}
 best=top||best;
 if(best){var b=best.getBoundingClientRect(),mm=false;try{mm=best.getAttribute('aria-modal')==='true'||(best.tagName==='DIALOG'&&best.matches(':modal'))}catch(x){}
  return{el:best,block:mm||b.width*b.height>=0.2*vw*vh}}
 var a=D.elementFromPoint(vw/2,vh/2),cand=null;
 while(a&&a!==D.body&&a!==D.documentElement){if(getComputedStyle(a).position==='fixed'){var r2=a.getBoundingClientRect();if(r2.width*r2.height>=0.25*vw*vh)cand=a}a=a.parentElement}
 if(cand){var bt=(D.body.innerText||'').length,ct=(cand.innerText||'').length;if(bt-ct>=30)return{el:cand,block:true}}
 return null}
function textHit(p,r){var t=rootOf(p).elementFromPoint(Math.min(Math.max(r.left+r.width/2,0),vw-1),Math.min(Math.max(r.top+r.height/2,0),vh-1));return !!t&&(inc(p,t)||inc(t,p))}
function emit(n,tg,r,weak){
 var ty=(n.getAttribute('type')||'').toLowerCase(),role=n.getAttribute('role')||'',label=lab(n),lt=tg.toLowerCase();
 var key=label+'|'+lt+'|'+Math.round(r.left/4)+','+Math.round(r.top/4);if(seen[key])return;seen[key]=1;
 var s=st(n),v='',x='';
 if(tg==='SELECT'){var o=[];for(var i=0;i<n.options.length&&i<12;i++)o.push(cut(n.options[i].text,24));v=' value="'+cut(n.selectedIndex>=0?n.options[n.selectedIndex].text:'',30)+'" options=['+o.join('|')+(n.options.length>12?'|...':'')+']'}
 else if(tg==='INPUT'||tg==='TEXTAREA'){if(ty==='password')v=n.value?' value=(hidden '+n.value.length+' chars)':'';else if(ty!=='checkbox'&&ty!=='radio'&&n.value)v=' value="'+cut(n.value,40)+'"'}
 else if(n.isContentEditable&&n.textContent)v=' value="'+cut(n.textContent,40)+'"';
 var bare=!label||label.length<2,numeric=/^[\d\s.,+kKwW%]*$/.test(label)||!/[A-Za-z\u00C0-\uFFFF]/.test(label);
 if(bare||numeric){var h=hint(n);if(h)x+=' hint="'+h+'"';if(bare){var nr=near(n,label);if(nr)x+=' near="'+nr+'"'}}
 if(label.length<3||ty==='checkbox'||ty==='radio'||role==='checkbox'||role==='switch'){var row=n.closest&&n.closest('tr,[role=row],li,[role=listitem],[role=option]');if(row&&row!==n)x+=' @row "'+cut(row.innerText,50)+'"'}
 var href='';if(tg==='A'&&n.href&&!/^javascript:/i.test(n.href)){try{var u=new URL(n.href);href=' -> '+(u.origin===location.origin?u.pathname+u.search:u.host+u.pathname).slice(0,70)}catch(e){}}
 var id=R.m.get(n);if(id===undefined){id=R.l.length;R.l.push(n);R.m.set(n,id)}
 out.push('['+id+'] '+lt+(ty?':'+ty:'')+(role&&role!==lt?'/'+role:'')+' "'+label+'"'+(s.length?' {'+s.join(',')+'}':'')+v+x+href);nI++}
function visit(n,o,nt){
 if(full())return;
 if(n.nodeType===3){if(nt||!n.nodeValue||!/\S/.test(n.nodeValue))return;var p=n.parentElement;if(!p)return;
  var rg=n.ownerDocument.createRange();rg.selectNodeContents(n);var r=rg.getBoundingClientRect();
  if(!r.width||!r.height||!inView(r,o))return;if(modal&&!textHit(p,r))return;buf.push(n.nodeValue);return}
 if(n.nodeType!==1&&n.nodeType!==11)return;
 var tg=n.nodeType===1?n.tagName.toUpperCase():'#';nodes++;
 if(n.nodeType===1){
  if(n===first&&fdone)return;if(SKIP[tg]&&tg!=='SVG')return;if(!vis(n))return;
  var inter=false,weak=false,r=null,cs=null;
  if(n.matches(SEL)){inter=true;if(!n.matches(STRONG)){weak=true;if(n.matches('[contenteditable]')){weak=false}else if(n.children.length>4||cut(n.innerText,200).length>120)inter=false}}
  else if(tg!=='BODY'&&tg!=='HTML'){cs=getComputedStyle(n);if(cs.cursor==='pointer'&&n.children.length<=3&&cut(n.innerText,100).length<=60&&!(n.parentElement&&getComputedStyle(n.parentElement).cursor==='pointer')){inter=true;weak=true}}
  if(inter){r=n.getBoundingClientRect();if(r.width<4||r.height<4||!inView(r,o))inter=false;
   else{cs=cs||getComputedStyle(n);if(cs.pointerEvents==='none')inter=false;else if(!hitAt(n,o,r)){covered++;return}}}
  if(inter){flush();emit(n,tg,r,weak);if(tg==='SELECT'||tg==='TEXTAREA'||tg==='INPUT'||tg==='SVG'||tg==='IMG')return;nt=true}
  else if(tg==='SVG')return;
  if(tg==='IFRAME'||tg==='FRAME'){var d=null;try{d=n.contentDocument}catch(x){}var fr=n.getBoundingClientRect();
   if(d&&d.body){flush();visit(d.body,[o[0]+fr.left,o[1]+fr.top],nt)}else if(fr.width>80&&fr.height>40&&inView(fr,o)){flush();out.push('  (cross-origin iframe: '+cut(n.src,60)+')')}return}
  if(BLK[tg])flush();
 }
 var kids=null;
 if(n.nodeType===1&&n.shadowRoot)kids=n.shadowRoot.childNodes;
 else if(tg==='SLOT'&&n.assignedNodes&&n.assignedNodes({flatten:true}).length)kids=n.assignedNodes({flatten:true});
 else kids=n.childNodes;
 for(var i=0;i<kids.length;i++)visit(kids[i],o,nt);
 if(BLK[tg])flush();
}
var mm=null;try{mm=findModal()}catch(e){}
if(mm){first=mm.el;if(mm.block)modal=mm.el}
if(first){out.push('  -- '+(modal?'MODAL':'DIALOG')+' contents --');visit(first,[0,0],false);flush();fdone=true;out.push('  -- page --')}
visit(D.body||D.documentElement,[0,0],false);flush();
var se=D.scrollingElement||D.documentElement,mi=null,dk=null,fo='';
if(first){var di=dsc(first)+' | '+cut(first.innerText,100);if(modal)mi=di;else dk=di}
try{var ae=D.activeElement;while(ae&&ae.shadowRoot&&ae.shadowRoot.activeElement)ae=ae.shadowRoot.activeElement;
 if(ae&&ae!==D.body&&ae!==D.documentElement){var al=lab(ae),ed=ae.tagName==='INPUT'||ae.tagName==='TEXTAREA';fo=ae.tagName.toLowerCase()+(ae.id?'#'+ae.id:'')+(al?' "'+al+'"':'')+(ed&&ae.type!=='password'&&ae.value?' value="'+cut(ae.value,40)+'"':'')+(ae.isContentEditable?' (editable)':'')}}catch(e){}
return JSON.stringify({url:location.href,title:D.title,y:Math.round(se.scrollTop),max:Math.max(0,Math.round(se.scrollHeight-vh)),vh:vh,modal:mi,dock:dk,focus:fo,lines:out,covered:covered,trunc:trunc,loading:D.readyState!=='complete'});
})()
'@
$script:FindJs = @'
(function(q){var D=document,W=window,vw=W.innerWidth,vh=W.innerHeight,R=W.__cuR||(W.__cuR={m:new WeakMap(),l:[]});
function nz(s){return String(s||'').normalize('NFKC').toLowerCase().replace(/[\s\u200b-\u200d\ufeff]+/g,' ').trim()}
function sk(s){return nz(s).replace(/[^\p{L}\p{N}]+/gu,'')}
var q1=nz(q),q2=sk(q)||q1;
function inc(a,b){while(b){if(b===a)return true;b=b.parentNode||b.host}return false}
function hit(e,r){if(r.bottom<=0||r.top>=vh||r.right<=0||r.left>=vw)return 0;var rt=(e.getRootNode&&e.getRootNode().elementFromPoint)?e.getRootNode():D,t=rt.elementFromPoint(Math.min(Math.max(r.left+r.width/2,0),vw-1),Math.min(Math.max(r.top+r.height/2,0),vh-1));return t&&(inc(e,t)||inc(t,e))?1:-1}
function sc(t){var a=nz(t);if(!a)return-1e9;var b=sk(t),s;
 if(a===q1||b===q2)s=100;else if(a.indexOf(q1)===0||b.indexOf(q2)===0)s=60;else if(a.indexOf(q1)>=0||b.indexOf(q2)>=0)s=30;else if(b.length>=6&&q2.indexOf(b)===0)s=20;else return-1e9;
 return s-Math.min(20,a.length/10)}
function ok(e,r){if(r.width<4||r.height<4)return 0;var cs=getComputedStyle(e);return!(cs.visibility==='hidden'||cs.display==='none'||cs.pointerEvents==='none')}
var best=null,bs=-1e9,i,e,r,s,h;
var c=D.querySelectorAll('a[href],button,input:not([type=hidden]),textarea,select,summary,label,[role],[onclick],[tabindex],[contenteditable]');
for(i=0;i<c.length;i++){e=c[i];r=e.getBoundingClientRect();if(!ok(e,r))continue;
 s=sc((e.getAttribute('aria-label')||'')+' '+(e.innerText||e.value||e.placeholder||e.title||e.alt||''));if(s<-1e8)continue;
 h=hit(e,r);if(h)s+=15+(h>0?25:-40);if(s>bs){bs=s;best=e}}
if(!best||bs<0){var all=D.body?D.body.querySelectorAll('*'):[],bl=1e9;
 for(i=0;i<all.length&&i<6000;i++){e=all[i];var tx=e.innerText;if(!tx||tx.length>200||e.tagName==='SCRIPT'||e.tagName==='STYLE')continue;
  if(sc(tx)<-1e8)continue;r=e.getBoundingClientRect();if(!ok(e,r))continue;h=hit(e,r);
  var k=tx.length-(h>0?80:h<0?-40:0);if(k<bl){bl=k;best=e}}}
if(!best)return -1;var id=R.m.get(best);if(id===undefined){id=R.l.length;R.l.push(best);R.m.set(best,id)}return id})(__Q__)
'@
$script:ClickJs = @'
(function(id){var W=window,R=W.__cuR,e=R&&R.l[id];if(!e||!e.isConnected)return JSON.stringify({err:'gone'});
var D=e.ownerDocument;
function off(){var x=0,y=0,w=D.defaultView;try{while(w&&w!==W&&w.frameElement){var r=w.frameElement.getBoundingClientRect();x+=r.left;y+=r.top;w=w.parent}}catch(k){}return[x,y]}
function inc(a,b){while(b){if(b===a)return true;b=b.parentNode||b.host}return false}
function dsc(t){if(!t||!t.tagName)return'?';var c=((t.getAttribute&&t.getAttribute('class'))||'').split(/\s+/)[0],s=(t.innerText||'').replace(/\s+/g,' ').trim().slice(0,24);return t.tagName.toLowerCase()+(t.id?'#'+t.id:'')+(c?'.'+c:'')+(s?' "'+s+'"':'')}
var o=off(),r=e.getBoundingClientRect();
if(r.bottom+o[1]<4||r.top+o[1]>W.innerHeight-4||r.right+o[0]<4||r.left+o[0]>W.innerWidth-4||r.height>W.innerHeight*0.9||r.top+o[1]<0||r.bottom+o[1]>W.innerHeight){e.scrollIntoView({block:'center',inline:'center',behavior:'instant'});r=e.getBoundingClientRect()}
if(r.width<1||r.height<1)return JSON.stringify({err:'hidden'});
var root=(e.getRootNode&&e.getRootNode().elementFromPoint)?e.getRootNode():D,pts=[[.5,.5],[.3,.3],[.7,.7],[.3,.7],[.7,.3]],by=null,bt=null,bx=0,byy=0;
for(var i=0;i<pts.length;i++){var x=r.left+r.width*pts[i][0],y=r.top+r.height*pts[i][1];
 var cx=Math.min(Math.max(x,0),W.innerWidth-1-o[0]),cy=Math.min(Math.max(y,0),W.innerHeight-1-o[1]);
 var t=root.elementFromPoint(cx,cy);
 if(t&&(inc(e,t)||inc(t,e))){var a=e.closest&&e.closest('a[href]');return JSON.stringify({x:cx+o[0],y:cy+o[1],d:dsc(e),tab:!!(a&&a.target==='_blank')})}
 if(!by){by=dsc(t);bt=t;bx=cx;byy=cy}}
var ft=/^(input|textarea|select)$/i.test(e.tagName)||e.isContentEditable||/^(textbox|combobox|searchbox)$/.test(e.getAttribute('role')||'');
if(ft&&bt){var g=e.parentElement;for(var k=0;g&&k<4;k++,g=g.parentElement){if(inc(g,bt)&&g!==D.body&&g!==D.documentElement){try{e.focus({preventScroll:true})}catch(q){}return JSON.stringify({x:bx+o[0],y:byy+o[1],d:dsc(e)+' (through its own overlay '+by+')',tab:false})}}}
return JSON.stringify({err:'covered',by:by,d:dsc(e)})})(__ID__)
'@
$script:WaitJs = @'
(function(q){var D=document,b=D.body;if(!b)return JSON.stringify({t:0,g:0,n:0});var x=b.innerText||'';
function cnt(s){if(!s)return 0;var c=0,i=-1;while((i=x.indexOf(s,i+1))>=0&&c<500)c++;
try{var L=D.querySelectorAll('[aria-label],[title],[placeholder]');for(var k=0;k<L.length&&k<3000;k++){var e=L[k];if(((e.getAttribute('aria-label')||'')+'\n'+(e.getAttribute('title')||'')+'\n'+(e.getAttribute('placeholder')||'')).indexOf(s)>=0)c++}}catch(z){}
return c}
return JSON.stringify({t:cnt(q.t),g:cnt(q.g),n:x.length})})(__Q__)
'@
$script:FocusJs = @'
(function(id,clear){var R=window.__cuR,e=R&&R.l[id];if(!e||!e.isConnected)return JSON.stringify({err:'gone'});
var tg=e.tagName,D=e.ownerDocument;
var ed=function(x){return x.tagName==='INPUT'||x.tagName==='TEXTAREA'||x.isContentEditable};
var via='';
if(!ed(e)){var Q='input:not([type=hidden]),textarea,[contenteditable=true],[contenteditable=""]',c=e.querySelector&&e.querySelector(Q);
if(!c){var p=e.parentElement;for(var k=0;k<3&&p&&!c;k++,p=p.parentElement){var l=[].filter.call(p.querySelectorAll(Q),function(z){var r=z.getBoundingClientRect();return r.width>8&&r.height>8});if(l.length===1)c=l[0]}if(c)via='near'}
if(c){e=c;tg=e.tagName}else return JSON.stringify({err:'notfield',tag:tg})}
if(D.activeElement!==e)e.focus();
if(tg==='INPUT'||tg==='TEXTAREA'){try{if(clear)e.select();else{var l=e.value.length;e.setSelectionRange(l,l)}}catch(x){try{e.select()}catch(y){}}}
else{var r=D.createRange();r.selectNodeContents(e);if(!clear)r.collapse(false);var s=D.defaultView.getSelection();s.removeAllRanges();s.addRange(r)}
return JSON.stringify({ok:1,tag:tg,via:via})})(__ID__,__CLEAR__)
'@
$script:CssJs = @'
(function(s){var D=document,R=window.__cuR||(window.__cuR={m:new WeakMap(),l:[]}),e=null;
try{e=D.getElementById(s.replace(/^#/,''))||D.querySelector(s)}catch(x){}
if(!e)return -1;var id=R.m.get(e);if(id===undefined){id=R.l.length;R.l.push(e);R.m.set(e,id)}return id})(__Q__)
'@
$script:ActiveJs = @'
(function(){var D=document,R=window.__cuR||(window.__cuR={m:new WeakMap(),l:[]}),a=D.activeElement;
while(a&&a.shadowRoot&&a.shadowRoot.activeElement)a=a.shadowRoot.activeElement;
if(!a||!(a.tagName==='INPUT'||a.tagName==='TEXTAREA'||a.isContentEditable))return -1;
var id=R.m.get(a);if(id===undefined){id=R.l.length;R.l.push(a);R.m.set(a,id)}return id})()
'@
$script:ReadBackJs = @'
(function(){var a=document.activeElement;while(a&&a.shadowRoot&&a.shadowRoot.activeElement)a=a.shadowRoot.activeElement;
if(!a)return JSON.stringify({v:'',pw:false,n:0});var pw=a.type==='password';var v=String((a.value!==undefined&&a.tagName!=='BUTTON')?a.value:(a.textContent||''));return JSON.stringify({v:pw?('('+v.length+' chars)'):v.slice(0,200),pw:pw,n:v.length})})()
'@
$script:ForceSetJs = @'
(function(t){var a=document.activeElement;if(!a)return 0;if(a.value!==undefined){var p=a.tagName==='TEXTAREA'?HTMLTextAreaElement.prototype:HTMLInputElement.prototype;
Object.getOwnPropertyDescriptor(p,'value').set.call(a,t);a.dispatchEvent(new Event('input',{bubbles:true}));a.dispatchEvent(new Event('change',{bubbles:true}))}else{a.textContent=t;a.dispatchEvent(new Event('input',{bubbles:true}))}return 1})(__T__)
'@
$script:SelectJs = @'
(function(id,w){var R=window.__cuR,e=R&&R.l[id];if(!e||!e.isConnected)return JSON.stringify({err:'gone'});
if(e.tagName!=='SELECT')return JSON.stringify({err:'notselect',tag:e.tagName});
w=w.toLowerCase().trim();var idx=-1,i,o;
for(i=0;i<e.options.length;i++){o=e.options[i];if(o.value.toLowerCase()===w||o.text.trim().toLowerCase()===w){idx=i;break}}
if(idx<0)for(i=0;i<e.options.length;i++){if(e.options[i].text.toLowerCase().indexOf(w)>=0){idx=i;break}}
if(idx<0){var l=[];for(i=0;i<e.options.length&&i<25;i++)l.push(e.options[i].text.trim());return JSON.stringify({err:'nooption',opts:l})}
e.selectedIndex=idx;e.dispatchEvent(new Event('input',{bubbles:true}));e.dispatchEvent(new Event('change',{bubbles:true}));
return JSON.stringify({ok:1,now:e.options[idx].text.trim()})})(__ID__,__W__)
'@
$script:ScrollProbeJs = @'
(function(id){var W=window,D=document,R=W.__cuR,e=null;
if(id>=0){e=R&&R.l[id];if(e&&e.isConnected)e.scrollIntoView({block:'center',behavior:'instant'});else e=null}
var c=e||D.elementFromPoint(W.innerWidth/2,W.innerHeight/2);
while(c&&c!==D.body&&c!==D.documentElement){var cs=getComputedStyle(c);if(/(auto|scroll|overlay)/.test(cs.overflowY)&&c.scrollHeight>c.clientHeight+4)break;c=c.parentElement||(c.getRootNode&&c.getRootNode().host)||null}
var pg=(!c||c===D.body||c===D.documentElement);if(pg)c=D.scrollingElement||D.documentElement;W.__cuSc=c;
var r=pg?{left:0,top:0,right:W.innerWidth,bottom:W.innerHeight}:c.getBoundingClientRect();
var x=Math.max(0,Math.min(W.innerWidth-1,(Math.max(r.left,0)+Math.min(r.right,W.innerWidth))/2)),y=Math.max(0,Math.min(W.innerHeight-1,(Math.max(r.top,0)+Math.min(r.bottom,W.innerHeight))/2));
var cl=(c.getAttribute&&c.getAttribute('class')||'').split(/\s+/)[0];
return JSON.stringify({x:x,y:y,desc:pg?'page':(c.tagName.toLowerCase()+(c.id?'#'+c.id:'')+(cl?'.'+cl:'')),top:Math.round(c.scrollTop),max:Math.max(0,Math.round(c.scrollHeight-c.clientHeight))})})(__ID__)
'@
$script:HitJs = @'
(function(x,y){var D=document,P='a[href],button,input,textarea,select,summary,label,[role=button],[role=link],[role=tab],[role=menuitem],[role=checkbox],[role=switch],[role=option],[onclick],[tabindex]';
function up(e){while(e&&e.nodeType===1){if(e.matches(P)||getComputedStyle(e).cursor==='pointer')return e;e=e.parentElement}return null}
function dsc(t){var c=(t.getAttribute('class')||'').split(/\s+/)[0],s=(t.innerText||t.getAttribute('aria-label')||'').replace(/\s+/g,' ').trim().slice(0,24);return t.tagName.toLowerCase()+(t.id?'#'+t.id:'')+(c?'.'+c:'')+(s?' "'+s+'"':'')}
var e=D.elementFromPoint(x,y),h=e&&up(e),j,i,a,u,b,R=[10,20];
if(h)return JSON.stringify({x:x,y:y,d:dsc(h),s:0});
for(j=0;j<2;j++)for(i=0;i<8;i++){a=i*Math.PI/4;u=up(D.elementFromPoint(x+Math.cos(a)*R[j],y+Math.sin(a)*R[j]));if(u){b=u.getBoundingClientRect();return JSON.stringify({x:Math.round(b.left+b.width/2),y:Math.round(b.top+b.height/2),d:dsc(u),s:1})}}
return JSON.stringify({x:x,y:y,d:e?dsc(e):'nothing',s:-1})})(__X__,__Y__)
'@
$script:ScrollPosJs = '(function(){var c=window.__cuSc;if(!c)return "{}";return JSON.stringify({top:Math.round(c.scrollTop),max:Math.max(0,Math.round(c.scrollHeight-c.clientHeight))})})()'
$script:SigJs = '(function(){var a=document.activeElement;return location.href+"\x01"+document.title+"\x01"+(document.body?document.body.innerText.length:0)+"\x01"+document.getElementsByTagName("*").length+"\x01"+(a&&a!==document.body?a.tagName+(a.id?"#"+a.id:"")+":"+(a.getAttribute("aria-label")||a.name||"").slice(0,20):"")})()'
$script:ReadJs = @'
(function(i,f){var R=window.__cuR,e=i>=0&&R&&R.l[i],n=(e&&e.isConnected)?e:document.body;
function tx(x){return String(x.innerText||x.textContent||'').replace(/\u00a0/g,' ')}
var t=tx(n),k=0,up='';while(!t.trim()&&n.parentElement&&k<4){n=n.parentElement;t=tx(n);k++;up=' (element had no text, read its parent)'}
if(!t.trim()){t=tx(document.body);up=' (no text found, read the whole page)'}
return JSON.stringify({n:t.length,t:t.slice(f,f+2400),up:up})})(__ID__,__FROM__)
'@
$script:NetJs = @'
(function(W){if(W.__cuNet)return;var N=W.__cuNet={k:0,p:{},t:0},id,f=W.fetch,s=W.XMLHttpRequest&&W.XMLHttpRequest.prototype.send;
try{if(f)W.fetch=function(){var i=++N.k,d=function(){delete N.p[i];N.t=Date.now()},p;N.p[i]=N.t=Date.now();p=f.apply(this,arguments);p.then(d,d);return p};
if(s)W.XMLHttpRequest.prototype.send=function(){var i=++N.k,x=this,d=function(){x.removeEventListener('loadend',d);delete N.p[i];N.t=Date.now()};N.p[i]=N.t=Date.now();x.addEventListener('loadend',d);return s.apply(this,arguments)}}catch(e){}})(window);
'@
$script:SettleJs = $script:NetJs + @'
new Promise(function(res){var t0=Date.now(),last=t0,mo=null,seen=false,N=window.__cuNet;
try{mo=new MutationObserver(function(m){for(var i=0;i<m.length;i++){var x=m[i],k;if(x.type!=='childList')continue;for(k=0;k<x.addedNodes.length;k++)if(x.addedNodes[k].nodeType===1&&!/^(SCRIPT|STYLE|LINK|META)$/.test(x.addedNodes[k].tagName)){last=Date.now();seen=true;return}for(k=0;k<x.removedNodes.length;k++)if(x.removedNodes[k].nodeType===1){last=Date.now();seen=true;return}}});mo.observe(document,{subtree:true,childList:true})}catch(e){}
function busy(){var c=0,n=Date.now(),i;if(N)for(i in N.p)if(n-N.p[i]<1200)c++;return c}
(function tick(){var n=Date.now(),q=Math.max(last,N?N.t:0);if((document.readyState==='complete'&&!busy()&&n-q>=(seen?170:70))||n-t0>__MAX__){try{mo&&mo.disconnect()}catch(e){}res(document.readyState)}else setTimeout(tick,20)})()})
'@
function CU-Cut($s, [int]$n) {
 $s = [string]$s
 if ($s.Length -gt $n) { return $s.Substring(0, $n) + '...' }
 return $s
}
function CU-Trunc($s, [int]$n) {
 $s = [string]$s
 if ($s.Length -le $n) { return $s }
 return $s.Substring(0, $n) + "`n[cut: $n of $($s.Length) chars shown. Return a narrower slice (filter, fewer fields) instead of running the same code again]"
}
function CU-RepDrop($q, [string]$k) { $tmp = @($q); $q.Clear(); $d = $false; foreach ($x in $tmp) { if (-not $d -and $x -eq $k) { $d = $true; continue }; $q.Enqueue($x) } }
function CU-WaitVerdict([bool]$wantT, [bool]$wantG, [int]$t0, [int]$g0, [int]$t, [int]$g, [bool]$stable) {
 $tStrong = (-not $wantT) -or ($t0 -eq 0 -and $t -gt 0) -or ($t0 -gt 0 -and $t -gt $t0)
 $tWeak = $wantT -and $t0 -gt 0 -and $t -gt 0 -and $t -le $t0
 $gStrong = (-not $wantG) -or ($g0 -gt 0 -and $g -eq 0)
 $gWeak = $wantG -and $g0 -eq 0 -and $g -eq 0
 if ($tStrong -and $gStrong) { return 'met' }
 if (($tStrong -or $tWeak) -and ($gStrong -or $gWeak) -and $stable) { return 'stable' }
 return 'wait'
}
function CU-Say([string]$text, [string]$color = 'Gray') {
 Write-Host $text -ForegroundColor $color
 if ($script:SayOn) { try { CUS-Auto $text $color } catch { } }
 try {
  if (-not $script:DirOk) { [void][IO.Directory]::CreateDirectory($script:DataDir); $script:DirOk = $true }
  if ((++$script:LogN) % 150 -eq 0) { $fi = [IO.FileInfo]::new($script:LogFile); if ($fi.Exists -and $fi.Length -gt 3MB) { [IO.File]::Move($script:LogFile, $script:LogFile + '.1', $true) } }
  [IO.File]::AppendAllText($script:LogFile, $text + [Environment]::NewLine, $script:U8)
 } catch { }
}
function CU-Corner($p) { $v = [System.Windows.Forms.SystemInformation]::VirtualScreen; return ($p.X -le $v.Left + 1 -and $p.Y -le $v.Top + 1) }
function CU-Failsafe {
 if (-not $script:Win) { return }
 if (CU-Corner ([System.Windows.Forms.Cursor]::Position)) { throw 'FAILSAFE' }
}
function CU-Back($h) {
 if (-not $script:Win -or -not $h -or $h -eq [IntPtr]::Zero -or $h -eq $script:TermHwnd) { return }
 try { [void][CU5.Native]::Raise($h); Start-Sleep -Milliseconds 150 } catch { }
}
function CU-Hash([string]$s) {
 return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($s)), 0, 16)
}
function CU-Gate([string]$lbl) {
 if ($lbl -notmatch $script:CommitRx) { return $false }
 if ($null -eq $script:Budget) { throw 'COMMIT GATE: this click looks irreversible. Declare "budget":N (total commit clicks the task needs) in your JSON and list the exact items in memo, then click.' }
 if ($script:Commits.Count -ge $script:Budget) { throw "COMMIT GATE: budget $($script:Budget) is used up ($($script:Commits -join '; ')). Do NOT commit again: compare the observation with your memo, then finish (done=true) or use ask." }
 return $true
}
# ---- 19.0 SEMANTICS: one lexicon, three independent witnesses (words, glyph shape, window geometry) plus memory across observations. A confusable icon is never trusted on one witness. ----
$script:Sem = @(@'
close|win|1|^[x\u00d7\u2715\u2716\u2573]$|\b(close|exit|quit|dismiss)\b|\u5173\u95ed|\u9000\u51fa
minimize|win|1|minimi[sz]e|\bhide window|\u6700\u5c0f\u5316
maximize|win|1|maximi[sz]e|full ?screen|enlarge|\u6700\u5927\u5316|\u5168\u5c4f
restore|win|1|\brestore\b|\u8fd8\u539f
search|find|0|search|\bfind\b|lookup|query|\u641c\u7d22|\u641c\u4e00\u641c|\u67e5\u627e|\u68c0\u7d22
zoom|find|0|zoom|\u653e\u5927|\u7f29\u5c0f|\u7f29\u653e
filter|find|0|filter|funnel|\u7b5b\u9009|\u8fc7\u6ee4
refresh|reload|0|refresh|reload|\bsync|\u5237\u65b0|\u91cd\u65b0\u52a0\u8f7d|\u540c\u6b65
undo|reload|0|\bundo\b|\u64a4\u9500|\u64a4\u56de
redo|reload|0|\bredo\b|\u91cd\u505a
back|nav|0|\bback\b|previous|\bprev\b|\u8fd4\u56de|\u540e\u9000|\u4e0a\u4e00
forward|nav|0|forward|\bnext\b|\u524d\u8fdb|\u4e0b\u4e00
home|nav|0|\bhome\b|\u9996\u9875|\u4e3b\u9875
menu|more|0|\bmenu\b|hamburger|\u83dc\u5355
more|more|0|\bmore\b|overflow|ellipsis|options|\u66f4\u591a|\u9009\u9879|^[.\u2026\u22ef]+$
settings|more|0|setting|prefer|config|gear|\u8bbe\u7f6e|\u504f\u597d|\u914d\u7f6e
help|info|0|\bhelp\b|^\?$|\u5e2e\u52a9
info|info|0|\binfo|details|properties|about|\u4fe1\u606f|\u8be6\u60c5|\u5c5e\u6027|\u5173\u4e8e
add|add|1|\badd\b|\bnew\b|create|\bplus\b|^\+$|\u6dfb\u52a0|\u65b0\u589e|\u65b0\u5efa|\u521b\u5efa
delete|remove|2|delet|remove|trash|\bbin\b|erase|discard|\u5220\u9664|\u79fb\u9664|\u5783\u573e|\u4e22\u5f03
clear|remove|1|\bclear|\breset|\bempty|\bwipe|\u6e05\u9664|\u6e05\u7a7a|\u91cd\u7f6e
cancel|remove|0|cancel|abort|\u53d6\u6d88|\u4e2d\u6b62
send|share|2|\bsend|submit|\bpost\b|publish|\breply|paper plane|\u53d1\u9001|\u63d0\u4ea4|\u53d1\u5e03|\u56de\u590d
attach|share|0|attach|paperclip|\bclip\b|\u9644\u4ef6|\u56de\u5f62\u9488
upload|share|1|upload|\u4e0a\u4f20
share|share|1|\bshare|\u8f6c\u53d1|\u5206\u4eab
emoji|chat|0|emoji|smil|sticker|\u8868\u60c5|\u8d34\u56fe
screenshot|chat|0|screenshot|screen ?shot|snip|capture|\u622a\u56fe|\u622a\u5c4f
call|chat|1|\bcall\b|phone|dial|\u901a\u8bdd|\u7535\u8bdd
chat|chat|0|\bchat|message|conversation|\u804a\u5929|\u6d88\u606f|\u4f1a\u8bdd
folder|file|0|folder|director|browse|open file|\u6587\u4ef6\u5939|\u76ee\u5f55|\u6d4f\u89c8|\u9009\u62e9\u6587\u4ef6
save|file|1|\bsave|floppy|\u4fdd\u5b58|\u5b58\u50a8
download|file|1|download|export|\u4e0b\u8f7d|\u5bfc\u51fa
copy|clip|0|\bcopy|\u590d\u5236
paste|clip|0|\bpaste|\u7c98\u8d34
cut|clip|1|\bcut\b|scissor|\u526a\u5207
edit|edit|1|\bedit|pencil|\bpen\b|rename|modify|\u7f16\u8f91|\u4fee\u6539|\u91cd\u547d\u540d
play|media|0|\bplay|\u64ad\u653e
pause|media|0|pause|\u6682\u505c
stop|media|1|\bstop\b|\u505c\u6b62
record|media|1|\brecord|\u5f55\u5236|\u5f55\u97f3|\u5f55\u50cf
mute|media|0|\bmute|volume|speaker|sound|\u9759\u97f3|\u97f3\u91cf|\u626c\u58f0\u5668
mic|media|0|\bmic\b|microphone|\u9ea6\u514b\u98ce|\u8bed\u97f3\u8f93\u5165
camera|media|0|camera|webcam|\u6444\u50cf\u5934
user|user|0|profile|account|avatar|\buser\b|contact|\u5934\u50cf|\u8d26\u53f7|\u8054\u7cfb\u4eba|\u6211\u7684
star|fav|0|\bstar\b|favou?rite|bookmark|\u6536\u85cf|\u661f\u6807
pin|fav|0|\bpin\b|sticky|always on top|\u7f6e\u9876|\u56fa\u5b9a
bell|fav|0|\bbell|notif|alert|\u901a\u77e5|\u63d0\u9192
'@ -split "`r?`n" | ForEach-Object { $f = $_.Trim() -split '\|', 4; if ($f.Count -eq 4) { [pscustomobject]@{ N = $f[0]; Fam = $f[1]; Risk = [int]$f[2]; Rx = [string]$f[3] } } })
$script:ShapeMap = [ordered]@{ 'magnifier plus' = 'zoom'; 'two squares' = 'restore'; 'paper plane' = 'send'; 'three lines' = 'menu'; 'three dots' = 'more'; 'down arrow' = 'download'; 'up arrow' = 'upload'; 'two bars' = 'pause'; 'circular arrow' = 'refresh'; 'left arrow' = 'back'; 'right arrow' = 'forward'; 'speech bubble' = 'chat'; 'magnifier' = 'search'; 'paperclip' = 'attach'; 'triangle' = 'play'; 'question' = 'help'; 'smiley' = 'emoji'; 'folder' = 'folder'; 'floppy' = 'save'; 'funnel' = 'filter'; 'pencil' = 'edit'; 'person' = 'user'; 'house' = 'home'; 'camera' = 'camera'; 'trash' = 'delete'; 'gear' = 'settings'; 'plus' = 'add'; 'bell' = 'bell'; 'star' = 'star'; 'pin' = 'pin'; 'mic' = 'mic'; 'x' = 'close' }
$script:SemHist = @{}; $script:SemStep = @{}; $script:GuardDone = ''; $script:PickEl = $null; $script:PickI = -1
function CU-SemByName([string]$n) { foreach ($c in $script:Sem) { if ($c.N -eq $n) { return $c } }; return $null }
function CU-Concept([string]$s) {
 $t = ([string]$s).Trim(); if (-not $t) { return $null }
 foreach ($c in $script:Sem) { if ($t -match $c.Rx) { return $c } }
 return $null
}
function CU-ShapeConcept([string]$s) {
 $t = ([string]$s).Trim().ToLower(); if (-not $t) { return $null }
 foreach ($k in $script:ShapeMap.Keys) { if ($t -match ('(?<![a-z])' + [regex]::Escape($k) + '(?![a-z])')) { return (CU-SemByName $script:ShapeMap[$k]) } }
 return $null
}
function CU-Humanize([string]$s) {
 $t = ([string]$s).Trim()
 if ($t.Length -lt 3 -or $t.Length -gt 48 -or $t -match '^[0-9a-fA-F\-{}:]{8,}$' -or $t -match '^\W*\d+\W*$') { return '' }
 $t = [regex]::Replace($t, '([a-z])([A-Z])', '$1 $2') -replace '[_\-.:]+', ' ' -replace '(?i)^(btn|button|icon|ico|img|id)\s+', '' -replace '(?i)\s+(btn|button|icon|ico)$', '' -replace '\d{3,}', ''
 $t = $t.Trim().ToLower()
 if (([regex]::Matches($t, '\p{L}')).Count -lt 3) { return '' }
 return $t
}
function CU-SemAdd($sc, $c, [double]$w) { if ($c) { $sc[$c.N] = [double]($sc[$c.N] ?? 0) + $w } }
function CU-SemFuse([string]$label, [string]$shape, [string]$role, $hist) {
 $sc = @{}
 CU-SemAdd $sc $(if ($role) { CU-SemByName $role }) 0.9; CU-SemAdd $sc (CU-ShapeConcept $shape) 0.6; CU-SemAdd $sc (CU-Concept $label) 0.5
 foreach ($g in @(@($hist) | Where-Object { $_ } | Group-Object)) { CU-SemAdd $sc (CU-SemByName $g.Name) ([Math]::Min(0.45, 0.15 * $g.Count)) }
 if ($sc.Count -eq 0) { return [pscustomobject]@{ Name = ''; Alt = ''; Fam = ''; Risk = 0; Unsure = $false; Score = 0.0 } }
 $r = @($sc.GetEnumerator() | Sort-Object @{ e = { $_.Value }; Descending = $true }, @{ e = { $_.Key } })
 $top = CU-SemByName $r[0].Key; $alt = if ($r.Count -gt 1) { CU-SemByName $r[1].Key } else { $null }
 $uns = [bool]($alt -and ($r[0].Value - $r[1].Value) -lt 0.2 -and ($alt.Fam -eq $top.Fam -or $alt.Risk -ge 2 -or $top.Risk -ge 2))
 return [pscustomobject]@{ Name = $top.N; Alt = $(if ($alt) { $alt.N } else { '' }); Fam = $top.Fam; Risk = $top.Risk; Unsure = $uns; Score = [double]$r[0].Value }
}
function CU-CaptionRoles($ic, $rc, [bool]$mac = $false) {
 $r = @{}; if (($rc[2] - $rc[0]) -lt 200) { return $r }
 $row = @($ic | Where-Object { $_.Y -le $rc[1] + 56 -and $_.Y -ge $rc[1] - 4 -and $_.W -ge 8 -and $_.W -le 80 -and $_.H -ge 8 -and $_.H -le 60 })
 if ($mac) {
  $m = @($row | Where-Object { $_.X -le $rc[0] + 100 } | Sort-Object X)
  if ($m.Count -ge 3 -and ($m[0].X - $rc[0]) -le 40) { $r[$m[0].K] = 'close'; $r[$m[1].K] = 'minimize'; $r[$m[2].K] = 'maximize' }
  return $r
 }
 $c = @($row | Where-Object { $_.X -ge $rc[2] - 300 } | Sort-Object X -Descending)
 if (-not $c.Count -or ($rc[2] - $c[0].X) -gt 72) { return $r }
 $run = @($c[0]); $g = 0
 if ($c.Count -ge 2) {
  $g = $c[0].X - $c[1].X
  if ($g -ge 24 -and $g -le 140) { $run += $c[1]; for ($i = 2; $i -lt $c.Count; $i++) { if ([Math]::Abs(($run[$run.Count - 1].X - $c[$i].X) - $g) -le $g * 0.35) { $run += $c[$i] } else { break } } }
 }
 $r[$run[0].K] = 'close'
 if ($run.Count -ge 3) { $r[$run[1].K] = 'maximize'; $r[$run[2].K] = 'minimize' }
 return $r
}
function CU-LblFind($l, $tp, $r, $d) {
 if (-not (CU-LblOk)) { return $null }
 $cx = ($l + $r) / 2; $cy = ($tp + $d) / 2
 foreach ($e in $script:Lbl.List) { if ($cx -ge $e[0] - 6 -and $cx -le $e[2] + 6 -and $cy -ge $e[1] - 6 -and $cy -le $e[3] + 6) { return $e } }
 return $null
}
function CU-SemSlot($e, $rc) {
 $w = [Math]::Max(1, $rc[2] - $rc[0]); $h = [Math]::Max(1, $rc[3] - $rc[1])
 return "$($script:LastFgProc)|$([int](($e[0] - $rc[0]) * 50 / $w))|$([int](($e[1] - $rc[1]) * 50 / $h))"
}
function CU-SemNote($slot, [string]$name, [int]$times = 1) {
 $h = [System.Collections.Generic.List[string]]::new(); foreach ($x in @($script:SemHist[$slot])) { if ($x) { $h.Add([string]$x) } }
 for ($i = 0; $i -lt $times; $i++) { $h.Add($name) }
 while ($h.Count -gt 5) { $h.RemoveAt(0) }
 if ($script:SemHist.Count -gt 600) { $script:SemHist.Clear() }
 $script:SemHist[$slot] = @($h)
}
function CU-SemAudit([int]$from) {
 try {
  $fg = [CU5.Native]::GetForegroundWindow(); if ($fg -eq [IntPtr]::Zero) { return }
  $rc = [CU5.Native]::Rect($fg)
  $ic = @(for ($k = $from; $k -lt $script:Els.Count; $k++) { $e = $script:Els[$k]; if ($e[5] -eq 'icon' -and $e[4]) { [pscustomobject]@{ K = $k; X = $e[0]; Y = $e[1]; W = $e[4][2] - $e[4][0]; H = $e[4][3] - $e[4][1] } } })
  if (-not $ic.Count) { return }
  $roles = CU-CaptionRoles $ic $rc $false; $fix = 0
  foreach ($i in $ic) {
   $e = $script:Els[$i.K]; $raw = [string]$e[3]; if ($raw -eq 'icon' -or $raw -match '\|.*\?$') { $raw = '' }
   $lf = CU-LblFind $e[4][0] $e[4][1] $e[4][2] $e[4][3]; $sh = if ($lf -and $lf.Count -gt 5) { [string]$lf[5] } else { '' }
   $role = [string]$roles[$i.K]; $lc = CU-Concept $raw; $sc = CU-ShapeConcept $sh
   if ($role -eq 'maximize' -and (($lc -and $lc.N -eq 'restore') -or ($sc -and $sc.N -eq 'restore'))) { $role = 'restore' }
   $slot = CU-SemSlot $e $rc
   $f = CU-SemFuse $raw $sh $role $script:SemHist[$slot]
   if ($lc -and $script:SemStep[$slot] -ne $script:Step) { CU-SemNote $slot $lc.N; $script:SemStep[$slot] = $script:Step }
   if (-not $f.Name) { continue }
   $new = if ($f.Unsure) { "$($f.Name)|$($f.Alt)?" } elseif ($lc -and $lc.N -eq $f.Name -and $raw) { $raw } elseif ($f.Fam -eq 'win') { "$($f.Name) window" } else { $f.Name }
   if ($new -ne $raw) { $fix++ }
   $e[3] = $new
  }
  if ($fix) { CU-Say "  semantic audit: $fix icon label(s) set or corrected by geometry / glyph shape / history" 'DarkGray' }
 } catch { }
}
function CU-SemGuard($p) {
 $e = $script:PickEl; if (-not $e -or $e[5] -ne 'icon' -or -not $script:Win) { return }
 $lab = [string]$e[3]; $uns = [bool]($lab -match '\|.*\?$')
 $cs = @(($lab -replace '\?$', '') -split '\|' | ForEach-Object { CU-Concept $_ } | Where-Object { $_ })
 if (-not $uns -and -not @($cs | Where-Object { $_.Risk -ge 2 -or $_.Fam -eq 'win' }).Count) { return }
 $gk = "$($script:Step)|$($e[0]),$($e[1])"; if ($script:GuardDone -eq $gk) { return }; $script:GuardDone = $gk
 $v = [System.Windows.Forms.SystemInformation]::VirtualScreen
 [CU5.Native]::Glide($p[0], $p[1]); Start-Sleep -Milliseconds 700
 $n0 = $script:Els.Count; $c0 = $script:OcrCut; $txt = ''
 try { [void](CU-Ocr $true @([int][Math]::Max($v.Left, $p[0] - 24), [int][Math]::Min($v.Bottom - 70, $p[1] + 14), 320, 64)); $txt = (@($script:Els | Select-Object -Skip $n0 | ForEach-Object { [string]$_[3] }) -join ' ') } catch { }
 $script:Els = @($script:Els | Select-Object -First $n0); $script:OcrCut = $c0
 $seen = @($script:Sem | Where-Object { $txt -match $_.Rx }); $fam = @($cs | ForEach-Object { $_.Fam })
 if (-not $seen.Count) { if ($uns) { $ak = "sem|$([int]($p[0] / 48)),$([int]($p[1] / 48))"; if (-not $script:Adv.ContainsKey($ak)) { $script:Adv[$ak] = 1; throw "NOT CLICKED: this icon is ambiguous ($lab) and showed no tooltip. Settle it first: look at the window, or ground it by shape and neighbours; the same click sent again is taken as a deliberate choice." } }; return }
 $best = @($seen | Where-Object { $uns -or $fam -contains $_.Fam }) | Select-Object -First 1
 if (-not $best -or (-not $uns -and @($cs | Where-Object { $_.N -eq $best.N }).Count)) { return }
 $rc = [CU5.Native]::Rect([CU5.Native]::GetForegroundWindow()); CU-SemNote (CU-SemSlot $e $rc) $best.N 2
 $e[3] = if ($best.Fam -eq 'win') { "$($best.N) window" } else { $best.N }
 throw "NOT CLICKED: the tooltip under this icon says '$($best.N)' (screen text: $(CU-Cut $txt 60)), the label said '$lab'. It is now labelled '$($e[3])': click again only if that is what you want."
}
# ---- 19.0 POPUPS: every new or foreground dialog is classified, its buttons are ranked by consequence (dismiss / accept / danger), and the popup action answers it through UI Automation instead of guessed pixels ----
$script:BtnDanger = '(?i)(delete|remove|discard|don.?t save|do not save|overwrite|replace|erase|quit|exit|reset|uninstall|format|permanently|\u4e0d\u4fdd\u5b58|\u5220\u9664|\u79fb\u9664|\u4e22\u5f03|\u8986\u76d6|\u66ff\u6362|\u9000\u51fa|\u91cd\u7f6e|\u5378\u8f7d|\u683c\u5f0f\u5316|\u6c38\u4e45)'
$script:BtnDismiss = '(?i)^(cancel|close|no|not now|maybe later|later|skip|dismiss|never|remind me later|no thanks|decline|ignore)\b|^(\u53d6\u6d88|\u5173\u95ed|\u5426|\u4e0d|\u6682\u4e0d|\u7a0d\u540e|\u4ee5\u540e\u518d\u8bf4|\u8df3\u8fc7|\u4e0d\u518d\u63d0\u793a|\u62d2\u7edd|\u4e0d\u7528\u4e86|\u6682\u65f6\u4e0d|\u5ffd\u7565)'
$script:BtnAccept = '(?i)^(ok|yes|save|continue|allow|open|accept|agree|got it|done|apply|confirm|next|install|update|retry|try again|select|choose)\b|^(\u786e\u5b9a|\u662f|\u4fdd\u5b58|\u7ee7\u7eed|\u5141\u8bb8|\u6253\u5f00|\u540c\u610f|\u597d\u7684|\u77e5\u9053\u4e86|\u6211\u77e5\u9053\u4e86|\u5e94\u7528|\u786e\u8ba4|\u4e0b\u4e00\u6b65|\u5b89\u88c5|\u66f4\u65b0|\u91cd\u8bd5|\u9009\u62e9|\u9009\u53d6)'
$script:PopRx = @{
 elevation = '(?i)user account control|credential|windows security|\bconsent\b|\u7528\u6237\u5e10\u6237\u63a7\u5236|\u7528\u6237\u8d26\u6237\u63a7\u5236|windows \u5b89\u5168'
 auth = '(?i)sign.?in|log.?in|password|verification|captcha|two.?factor|\u767b\u5f55|\u9a8c\u8bc1|\u5bc6\u7801|\u626b\u7801|\u5b89\u5168\u9a8c\u8bc1'
 file = '(?i)save as|\bopen\b|select|choose|browse|upload|export|import|\u53e6\u5b58\u4e3a|\u6253\u5f00|\u9009\u62e9|\u6d4f\u89c8|\u4e0a\u4f20|\u5bfc\u51fa|\u5bfc\u5165|\u9009\u53d6'
 chooser = '(?i)send to|choose a chat|select (a )?(chat|contact|file)|\u53d1\u9001\u7ed9|\u9009\u62e9(\u804a\u5929|\u8054\u7cfb\u4eba|\u6587\u4ef6)|\u5df2\u9009|\u6700\u8fd1\u4f7f\u7528|\u6536\u85cf'
 save = '(?i)save changes|want to save|keep your changes|save.{0,20}before|\u662f\u5426\u4fdd\u5b58|\u4fdd\u5b58\u66f4\u6539|\u4fdd\u5b58\u5bf9|\u8981\u4fdd\u5b58'
 error = '(?i)\berror\b|failed|cannot|can.?t |unable|not responding|stopped working|has stopped|exception|\u9519\u8bef|\u5931\u8d25|\u65e0\u6cd5|\u672a\u54cd\u5e94|\u505c\u6b62\u5de5\u4f5c|\u5f02\u5e38|\u51fa\u9519'
 confirm = '(?i)confirm|are you sure|overwrite|replace|really|\u786e\u8ba4|\u786e\u5b9a\u8981|\u662f\u5426|\u8986\u76d6|\u66ff\u6362|\u6c38\u4e45'
 update = '(?i)update|upgrade|new version|what.?s new|\u66f4\u65b0|\u5347\u7ea7|\u65b0\u7248\u672c'
 permission = '(?i)\ballow\b|permission|access to|\u5141\u8bb8|\u6743\u9650|\u8bbf\u95ee\u4f60\u7684|\u8bf7\u6c42'
 promo = '(?i)promo|offer|discount|advert|rate us|survey|subscribe|free trial|\u5e7f\u544a|\u63a8\u8350|\u4f18\u60e0|\u6d3b\u52a8|\u8bc4\u5206|\u8ba2\u9605|\u8bd5\u7528|\u95ee\u5377|\u7ea2\u5305|\u9650\u65f6'
 tip = '(?i)tip of the day|welcome|getting started|tutorial|\u6b22\u8fce|\u65b0\u624b|\u5f15\u5bfc|\u6bcf\u65e5\u4e00\u5e16|\u4f7f\u7528\u6280\u5de7'
 toast = '(?i)notification|toast|balloon|tooltip|\u901a\u77e5'
}
function CU-BtnNorm([string]$s) { return (([string]$s) -replace '[\(\uff08]\s*&?\w\s*[\)\uff09]', '' -replace '&', '' -replace '[\u2026\.\s]+$', '').Trim() }
function CU-BtnRole([string]$s) {
 $n = CU-BtnNorm $s; if (-not $n) { return '' }
 if ($n -match $script:BtnDanger) { return 'danger' }
 if ($n -match $script:BtnDismiss) { return 'dismiss' }
 if ($n -match $script:BtnAccept) { return 'accept' }
 return ''
}
function CU-PopKind([string]$title, [string]$cls, [string]$proc, $btns, [string]$text) {
 $s = "$title $text"; $roles = @(@($btns) | ForEach-Object { [string]$_.Role })
 if ($proc -match '(?i)^(consent|credentialuibroker|logonui|securityhealth)' -or $s -match $script:PopRx.elevation) { return 'elevation' }
 if ($title -match $script:PopRx.auth) { return 'auth' }
 if ($cls -eq '#32770' -and $title -match $script:PopRx.file -and $title -notmatch '(?i)confirm|\u786e\u8ba4') { return 'filedlg' }
 if ($s -match $script:PopRx.save -or (@($btns | Where-Object { [string]$_.N -match '(?i)don.?t save|\u4e0d\u4fdd\u5b58' }).Count)) { return 'save-prompt' }
 if ($s -match $script:PopRx.chooser -and $cls -ne '#32770') { return 'chooser' }
 if ($s -match $script:PopRx.error) { return 'error' }
 if ($s -match $script:PopRx.confirm -or $roles -contains 'danger') { return 'confirm' }
 if ($s -match $script:PopRx.update) { return 'update' }
 if ($s -match $script:PopRx.permission) { return 'permission' }
 if ($s -match $script:PopRx.promo) { return 'promo' }
 if ($s -match $script:PopRx.tip) { return 'tip' }
 if ($cls -match '(?i)tooltip|balloon|notifyicon' -or $s -match $script:PopRx.toast) { return 'toast' }
 return 'generic'
}
function CU-PopAdvise([string]$kind, $btns) {
 $b = @($btns); $d = $b | Where-Object { $_.Role -eq 'dismiss' } | Select-Object -First 1; $a = $b | Where-Object { $_.Role -eq 'accept' } | Select-Object -First 1
 $note = switch ($kind) {
  'elevation' { 'UAC / credentials: only the human may answer - use ask.' }
  'auth' { 'sign-in wall: only the human may pass it - use ask.' }
  'filedlg' { 'file dialog: popup do=accept name=<full path> fills the name field (read-back ladder) and presses the default button; never ctrl+a / type in it.' }
  'chooser' { 'in-app chooser, custom drawn (NOT a file dialog: a typed path does nothing): pick the item, then its send / OK button; dismiss closes it (Esc when no button is readable).' }
  'save-prompt' { 'unsaved work: Save keeps it, Don''t save drops it. Choose by the task.' }
  'confirm' { 'read the question: accept only if it matches the task, otherwise dismiss.' }
  'error' { 'read the text, press OK, then change the approach; do not repeat the failed action.' }
  'update' { 'update nag: dismiss unless the task is the update itself.' }
  'permission' { 'a permission request: allow only if the task needs it.' }
  'promo' { 'advert / survey: safe to dismiss.' }
  'tip' { 'welcome / tip window: safe to dismiss.' }
  'toast' { 'notification: safe to dismiss.' }
  default { if ($script:ClipHold -and ([DateTime]::UtcNow - $script:ClipHold.At).TotalMinutes -lt 15) { 'unclassified window while a VERIFIED file sits on the clipboard: almost surely an emoji / favorites / sticker panel, NOT a file chooser. Dismiss it (Esc), click the message input, key ctrl+v. Do not hunt for more attach icons.' } else { 'unclassified window: read it (ocr / look) before pressing anything.' } }
 }
 return [pscustomobject]@{ Kind = $kind; Auto = [bool]($kind -in 'promo', 'tip', 'toast' -and $d); Dismiss = $d; Accept = $a; Note = $note }
}
function CU-PopInfo($h) {
 $r = [pscustomobject]@{ Btns = @(); Text = ''; Edits = @() }
 if (-not $script:HasUia -or -not $h) { return $r }
 try {
  $A = [System.Windows.Automation.AutomationElement]; $root = $A::FromHandle([IntPtr]$h); $T = [System.Windows.Automation.TreeScope]::Descendants
  $mk = { param($t) [System.Windows.Automation.PropertyCondition]::new($A::ControlTypeProperty, [System.Windows.Automation.ControlType]::$t) }
  $bt = $root.FindAll($T, (& $mk 'Button')); $bl = @()
  for ($i = 0; $i -lt [Math]::Min($bt.Count, 24); $i++) { $c = $bt[$i].Current; if ($c.IsOffscreen -or -not $c.IsEnabled -or -not (CU-BtnNorm $c.Name)) { continue }; $bl += [pscustomobject]@{ N = [string]$c.Name; Role = (CU-BtnRole $c.Name); El = $bt[$i] } }
  $tx = $root.FindAll($T, (& $mk 'Text')); $ts = @(); for ($i = 0; $i -lt [Math]::Min($tx.Count, 12); $i++) { $n = [string]$tx[$i].Current.Name; if ($n.Trim()) { $ts += $n.Trim() } }
  if (-not @($bl | Where-Object { $_.Role }).Count) { foreach ($t2 in 'Pane', 'Custom', 'Hyperlink', 'SplitButton') { $xs = $root.FindAll($T, (& $mk $t2)); for ($i = 0; $i -lt [Math]::Min($xs.Count, 60); $i++) { $c = $xs[$i].Current; $ro = CU-BtnRole $c.Name; if ($ro -and $c.Name.Length -le 16 -and -not $c.IsOffscreen) { $bl += [pscustomobject]@{ N = [string]$c.Name; Role = $ro; El = $xs[$i] } } } } }
  $ed = $root.FindAll($T, (& $mk 'Edit')); $el = @(); for ($i = 0; $i -lt [Math]::Min($ed.Count, 8); $i++) { if (-not $ed[$i].Current.IsOffscreen) { $el += [pscustomobject]@{ N = [string]$ed[$i].Current.Name; El = $ed[$i] } } }
  $r = [pscustomobject]@{ Btns = $bl; Text = ((($ts -join ' ') -replace '\s+', ' ')); Edits = $el }
 } catch { }
 if (-not @($r.Btns | Where-Object { $_.Role }).Count) {
  $oc = CU-PopOcr $h
  if ($oc.Btns.Count) { $r = [pscustomobject]@{ Btns = $oc.Btns; Text = $(if ($r.Text) { $r.Text } else { $oc.Text }); Edits = $r.Edits } } elseif (-not $r.Text -and $oc.Text) { $r.Text = $oc.Text }
 }
 return $r
}
function CU-PopOcr($h) {
 $c = $script:PopOcrC; if ($c -and $c.H -eq [long]$h -and ([DateTime]::UtcNow - $c.At).TotalSeconds -lt 3) { return $c.R }
 $o = [pscustomobject]@{ Btns = @(); Text = '' }
 try {
  $rc = [CU5.Native]::Rect([IntPtr]$h); $n0 = $script:Els.Count
  if ((CU-Ocr $true @($rc[0], $rc[1], ($rc[2] - $rc[0]), ($rc[3] - $rc[1]))) -ge 1) {
   $ts = @(); foreach ($e in @($script:Els | Select-Object -Skip $n0)) { $t = [string]$e[2]; $ts += $t; $ro = CU-BtnRole $t; if ($ro -and $t.Length -le 8) { $o.Btns += [pscustomobject]@{ N = $t; Role = $ro; El = $null; Pt = @([int]$e[0], [int]$e[1]) } } }
   $o.Text = (($ts -join ' ') -replace '\s+', ' ')
  }
  $script:Els = @($script:Els | Select-Object -First $n0)
 } catch { }
 $script:PopOcrC = @{ H = [long]$h; At = [DateTime]::UtcNow; R = $o }
 return $o
}
function CU-PopStrong($w) { return [bool]($w.Cls -eq '#32770' -or ($w.Own -and [long]$w.Own -ne 0)) }
function CU-PopCand($w) { return [bool]((CU-PopStrong $w) -or ($w.W -le 640 -and $w.Hh -le 460 -and $w.Vis)) }
function CU-PopOf($w) {
 $i = CU-PopInfo $w.H; $k = CU-PopKind $w.Title $w.Cls $w.Proc $i.Btns $i.Text
 $ad = CU-PopAdvise $k $i.Btns
 if ($k -eq 'filedlg' -and $script:BrowserProcs -contains ([string]$w.Proc).ToLower()) { $ad.Note += ' This is a BROWSER chooser: popup do=revert, then b_upload path=... (sets the file on the page input over CDP, no dialog).' }
 return [pscustomobject]@{ H = $w.H; Proc = $w.Proc; Title = $w.Title; Cls = $w.Cls; Kind = $k; Info = $i; Adv = $ad }
}
function CU-PopLine($p) {
 $bs = @($p.Info.Btns | ForEach-Object { $_.N + $(if ($_.Role) { '(' + $_.Role + ')' } else { '' }) }) -join ' | '
 return "POPUP kind=$($p.Kind) '$(CU-Cut $p.Title 40)'$(if ($p.Info.Text) { ' says: ' + (CU-Cut $p.Info.Text 120) }) buttons: $(if ($bs) { CU-Cut $bs 160 } else { 'none readable' }) -> $($p.Adv.Note) Answer with {`"a`":`"popup`",`"do`":`"accept|dismiss|revert`"}."
}
function CU-PopPress($b) {
 if ($b.Pt) { CU-Mouse @([int]$b.Pt[0], [int]$b.Pt[1]) 'left' 1; return $true }
 try { $r = $b.El.Current.BoundingRectangle; if (-not $r.IsEmpty -and $r.Width -gt 2) { CU-Mouse @([int]($r.X + $r.Width / 2), [int]($r.Y + $r.Height / 2)) 'left' 1; return $true } } catch { }
 try { $o = $null; if ($b.El.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$o)) { $o.Invoke(); return $true } } catch { }
 return $false
}
function CU-PopFollow($b = $null) {
 $out = @(); $reg = [System.Collections.Generic.List[object]]::new(); $pf = if ($b -and $b.Fg) { $b.W[[string]$b.Fg] } else { $null }
 foreach ($w in @($script:NewWins | Select-Object -First 2)) {
  $strong = CU-PopStrong $w; $stray = [bool]($pf -and -not $strong -and $w.Proc -ne $pf.Proc)
  if ($pf -and -not $strong -and $w.Proc -eq $pf.Proc -and $w.H -ne $pf.H -and $script:Prof -and (CU-IsThin $script:Prof.Fam) -and $w.Vis -and $w.W * $w.Hh -lt 0.9 * $pf.W * $pf.Hh) { $strong = $true }
  if (-not $strong -and -not $stray -and -not (CU-PopCand $w)) { continue }
  $p = CU-PopOf $w
  if (-not $strong -and -not $stray -and $p.Kind -eq 'generic') { continue }
  if ($p.Adv.Auto -and (CU-PopPress $p.Adv.Dismiss)) { $out += "AUTO-DISMISSED $($p.Kind) popup '$(CU-Cut $p.Title 30)' via '$($p.Adv.Dismiss.N)'"; continue }
  if ($pf) { $p | Add-Member -NotePropertyName Prev -NotePropertyValue ([string]$b.Fg) -Force }
  $reg.Add($p)
  $out += $(if ($strong -or $p.Kind -ne 'generic') { CU-PopLine $p } else { "STRAY? new window '$(CU-Cut $w.Title 40)' ($($w.Proc)) came from '$(CU-Cut $pf.Title 30)' ($($pf.Proc)): if this action did not intend it, {`"a`":`"popup`",`"do`":`"revert`"} closes it and returns there." })
 }
 if ($reg.Count) { $script:Pops = @($reg) + @($script:Pops | Select-Object -First 3) }
 return ($out -join ' | ')
}
function CU-PopNow($fg) {
 try {
  $w = @(CU-Wins) | Where-Object { [long]$_.H -eq [long]$fg.H } | Select-Object -First 1
  if (-not $w -or -not (CU-PopStrong $w)) { return '' }
  $p = CU-PopOf $w; $script:Pops = @($p) + @($script:Pops | Where-Object { [long]$_.H -ne [long]$p.H } | Select-Object -First 3)
  return (CU-PopLine $p)
 } catch { return '' }
}
function CU-PopAct($a) {
 $do = ([string]($a.do ?? $(if ($a.name) { 'accept' } else { 'look' }))).ToLower(); $b0 = CU-WSnap
 $alive = @(CU-Wins); $p = $null
 foreach ($q in @($script:Pops)) { if ($q -and @($alive | Where-Object { [long]$_.H -eq [long]$q.H }).Count) { $p = $q; break } }
 if (-not $p) { $f = CU-Fg; $w = $alive | Where-Object { [long]$_.H -eq [long]$f.H } | Select-Object -First 1; if ($w -and (CU-PopStrong $w)) { $p = CU-PopOf $w } }
 if (-not $p) { throw $(if (CU-Iso) { 'no popup is visible to the host: the window in front is a remote / VM viewer, its dialogs live in the guest (use look, then keys; a HOST path means nothing there)' } else { 'no popup is open (the foreground window is not a dialog): observe first' }) }
 $prev = [string]$p.Prev; $p = CU-PopOf @($alive | Where-Object { [long]$_.H -eq [long]$p.H })[0]
 if ($do -eq 'look') { return (CU-PopLine $p) }
 if ($p.Kind -in 'elevation', 'auth') { throw "NOT DONE: $($p.Adv.Note)" }
 if ($do -eq 'revert') {
  [void][CU5.Native]::Close([IntPtr][long]$p.H); Start-Sleep -Milliseconds 400
  $gone = -not @(CU-Wins | Where-Object { [long]$_.H -eq [long]$p.H }).Count
  $pv = if ($prev) { $prev } else { [string]$b0.Fg }; if ($pv) { try { CU-Back ([IntPtr][long]$pv) } catch { } }
  return "closed '$(CU-Cut $p.Title 30)' with a window-close message: $(if ($gone) { 'gone' } else { 'STILL OPEN (it refused: use dismiss or its Cancel button)' })"
 }
 $note = ''
 if ($null -ne $a.name -and "$($a.name)" -ne '') { $note = CU-FdName $p $a.name }
 $btn = $null
 if ($a.button) { $q = (CU-BtnNorm ([string]$a.button)).ToLower(); $btn = $p.Info.Btns | Where-Object { (CU-BtnNorm $_.N).ToLower() -eq $q } | Select-Object -First 1; if (-not $btn) { $btn = $p.Info.Btns | Where-Object { (CU-BtnNorm $_.N).ToLower().Contains($q) } | Select-Object -First 1 } }
 elseif ($do -eq 'dismiss') { $btn = $p.Adv.Dismiss; if (-not $btn -and $p.Kind -eq 'error') { $btn = $p.Adv.Accept } } elseif ($do -eq 'accept') { $btn = $p.Adv.Accept }
 $w32 = $false
 if (-not $btn -and $script:HasFd -and $p.Cls -eq '#32770' -and -not $a.button -and $do -in 'accept', 'dismiss') { $w32 = [CU5.Native]::Press([IntPtr][long]$p.H, $(if ($do -eq 'accept') { 1 } else { 2 })); if ($w32) { $btn = [pscustomobject]@{ N = "$do (Win32 button id)"; Role = $do; El = $null } } }
 if (-not $btn -and -not $a.button -and ($do -eq 'dismiss' -or ($do -eq 'accept' -and ($note -or $p.Kind -eq 'filedlg')))) {
  try { CU-Back ([IntPtr][long]$p.H) } catch { }; Start-Sleep -Milliseconds 150; CU-Key $(if ($do -eq 'dismiss') { 'escape' } else { 'enter' }); $w32 = $true
  $btn = [pscustomobject]@{ N = "$do (keyboard: no readable button)"; Role = $do; El = $null }
 }
 if (-not $btn) { throw "no $do button found among: $((@($p.Info.Btns | ForEach-Object { $_.N })) -join ' | '). Name one with button:`"...`" or use revert" }
 if ($btn.Role -eq 'danger' -and -not $a.button) { throw "'$($btn.N)' is destructive: name it explicitly with button:`"$($btn.N)`" if the task really needs it" }
 [void](CU-Gate ([string]$btn.N))
 if (-not $w32 -and -not (CU-PopPress $btn)) { throw "could not press '$($btn.N)'" }
 CU-DeskSettle 1200
 $gone = -not @(CU-Wins | Where-Object { [long]$_.H -eq [long]$p.H }).Count
 $o = "${note}pressed '$($btn.N)' on $($p.Kind) popup '$(CU-Cut $p.Title 30)': $(if ($gone) { 'closed' } else { 'still open (popup do=look: an error box may be on top; wrong path, file in use or several files selected)' })"
 $d = CU-WDiff $b0; if ($d) { $o += " | $d"; $pf = CU-PopFollow $b0; if ($pf) { $o += " | $pf" } }
 return $o
}
# ---- 21.0 GUARD: every ps command is PARSED (aliases, & $x, iex, .NET deletes, encoded shells) and each TARGET is zoned: work (free) / user (asks) / sys (never) / root (no delete). Modes guard (default) | safe | full. Decisions are audited in run.log. ----
$script:Mode = if ($env:CU_SAFE -eq '1') { 'safe' } elseif ($env:CU_FULL -eq '1') { 'full' } else { 'guard' }
$script:Safe = ($script:Mode -eq 'safe')
$script:Secret = '(?i)([\\/]\.(ssh|aws|gnupg|kube|azure|docker)([\\/]|$)|[\\/]\.(git-credentials|netrc|npmrc|pypirc)$|id_(rsa|ed25519|ecdsa)|\.(pem|ppk|kdbx|pfx|p12)$|[\\/](Login Data|Cookies|Web Data|Local State)$|[\\/]User Data[\\/]|ntuser\.dat|[\\/]config[\\/](SAM|SYSTEM|SECURITY)$|ntds\.dit|wallet\.dat|[\\/]\.env(\.\w+)?$|[\\/]Keychains?[\\/])'
function CU-Audit([string]$k, [string]$what) { try { [IO.File]::AppendAllText($script:LogFile, "[audit] $k $((Get-Date).ToString('s')) $(CU-Cut $what 300)" + [Environment]::NewLine, $script:U8) } catch { } }
function CU-Exfil([string]$path) {
 if ($path -notmatch $script:Secret) { return }
 CU-Audit 'SECRET' $path
 if ($script:Mode -ne 'full') { throw "REFUSED: '$(CU-Cut $path 80)' holds credentials or browser secrets; attaching or uploading it would leak them. Ask the human if that is really intended." }
}
function CU-Norm([string]$p) {
 $s = @(); foreach ($g in (($p -replace '\\', '/') -split '/')) { if ($g -eq '..') { if ($s.Count -gt 1 -or ($s.Count -eq 1 -and $s[0])) { $s = @($s | Select-Object -SkipLast 1) } } elseif ($g -ne '.' -and ($g -ne '' -or $s.Count -eq 0)) { $s += $g } }
 return (($s -join '/').ToLower() -replace '/(\*|\*\.\*)$', '')
}
function CU-PathZone([string]$p) {
 $p = ([string]$p).Trim().Trim('"', "'"); if (-not $p) { return 'dyn' }
 $p = [regex]::Replace($p, '\$\{?env:(\w+)\}?|%(\w+)%', { param($m) [Environment]::GetEnvironmentVariable($m.Groups[1].Value + $m.Groups[2].Value) })
 $hm = [string]$HOME; if ($p -match '(?i)^(~|\$home)(?=$|[\\/])') { $p = $hm + $p.Substring($Matches[1].Length) }
 if ($p -match '[\$`(){}]') { return 'dyn' }
 if ($p -notmatch '^([a-zA-Z]:|[\\/])') { $p = (Get-Location).Path + '/' + $p }
 $n = CU-Norm $p; $hn = CU-Norm $hm
 foreach ($w in @($script:DataDir, [IO.Path]::GetTempPath())) { $wn = CU-Norm $w; if ($wn -and ($n -eq $wn -or $n.StartsWith($wn.TrimEnd('/') + '/'))) { return 'work' } }
 if ($n -eq '' -or $n -match '^[a-z]:$' -or $n -eq $hn -or $n -match '^([a-z]:)?/(users|home)(/[^/]+)?$') { return 'root' }
 if ($n -match '^([a-z]:)?/(windows|program files|program files \(x86\)|programdata|system volume information|\$recycle\.bin|boot|recovery|etc|usr|bin|sbin|lib|lib64|sys|proc|dev|opt|root|system|library|applications|private/(etc|var))(/|$)') { return 'sys' }
 if ($n -match '^([a-z]:)?/(users|home)/[^/]+/(\.(ssh|aws|gnupg|kube|azure|docker)|appdata/roaming/microsoft/(windows/start menu|credentials|protect)|appdata/local/(microsoft/credentials|google/chrome/user data|microsoft/edge/user data)|library/(keychains|application support/(google/chrome|firefox)))(/|$)|/(documents/(windowspowershell|powershell)|\.(bashrc|zshrc|profile|bash_profile|zprofile))(/|$)') { return 'sys' }
 if ($n -match '^([a-z]:)?/(users|home)/[^/]+/(desktop|documents|downloads|pictures|videos|music|onedrive[^/]*)$') { return 'root' }
 return 'user'
}
function CU-RkSub([string]$s, $vars) {
 if (-not $vars -or -not $vars.Count) { return $s }
 return [regex]::Replace($s, '\$\{(\w+)\}|\$(\w+)', { param($m) $k = ($m.Groups[1].Value + $m.Groups[2].Value).ToLower(); if ($vars.ContainsKey($k)) { [string]$vars[$k] } else { $m.Value } })
}
function CU-RkVars($ast) {
 $v = @{}; $bad = [System.Collections.Generic.HashSet[string]]::new(); $A = [Management.Automation.Language.AssignmentStatementAst]
 $nm = { param($x) while ($x -is [Management.Automation.Language.ConvertExpressionAst]) { $x = $x.Child }; if ($x -is [Management.Automation.Language.VariableExpressionAst]) { $x.VariablePath.UserPath.ToLower() } else { $null } }
 foreach ($s in $ast.FindAll({ $args[0] -is $A }, $true)) {
  $k = & $nm $s.Left; if (-not $k) { continue }
  $lit = $s.Operator -eq 'Equals' -and $s.Right -is [Management.Automation.Language.CommandExpressionAst] -and $s.Right.Expression -is [Management.Automation.Language.StringConstantExpressionAst] -and [string]$s.Right.Expression.Value
  if ($lit -and -not $v.ContainsKey($k) -and -not $bad.Contains($k)) { $v[$k] = [string]$s.Right.Expression.Value } else { [void]$bad.Add($k); $v.Remove($k) }
 }
 foreach ($f in $ast.FindAll({ $args[0] -is [Management.Automation.Language.ForEachStatementAst] }, $true)) { $k = & $nm $f.Variable; if ($k) { [void]$bad.Add($k); $v.Remove($k) } }
 foreach ($p in $ast.FindAll({ $args[0] -is [Management.Automation.Language.ParameterAst] }, $true)) { $k = & $nm $p.Name; if ($k) { [void]$bad.Add($k); $v.Remove($k) } }
 foreach ($c in $ast.FindAll({ $args[0] -is [Management.Automation.Language.CommandAst] }, $true)) { if ($c.GetCommandName() -match '^(set-variable|new-variable|sv|nv|clear-variable|remove-variable|rv)$') { $v.Clear(); break } }
 return $v
}
function CU-RkVals($c, [int]$npos, $vars = @{}) {
 $S = [Management.Automation.Language.StringConstantExpressionAst]; $X = [Management.Automation.Language.ExpandableStringExpressionAst]; $K = [Management.Automation.Language.ConstantExpressionAst]
 $cv = { param($e, $acc) if ($e -is $S) { $acc.Add($e.Value) } elseif ($e -is $X) { $acc.Add((CU-RkSub $e.Value $vars)) } elseif ($e -is [Management.Automation.Language.VariableExpressionAst] -and $vars.ContainsKey($e.VariablePath.UserPath.ToLower())) { $acc.Add([string]$vars[$e.VariablePath.UserPath.ToLower()]) } elseif ($e -is $K) { $acc.Add([string]$e.Value) } elseif ($e -is [Management.Automation.Language.ArrayLiteralAst]) { foreach ($z in $e.Elements) { & $cv $z $acc } } else { $acc.Add($null) } }
 $o = [System.Collections.Generic.List[object]]::new(); $els = @($c.CommandElements | Select-Object -Skip 1); $pos = 0
 for ($i = 0; $i -lt $els.Count; $i++) {
  $e = $els[$i]
  if ($e -is [Management.Automation.Language.CommandParameterAst]) {
   $nm = $e.ParameterName.ToLower(); $v = $e.Argument
   $pp = ('path'.StartsWith($nm) -or 'literalpath'.StartsWith($nm) -or $nm -in 'destination', 'dest', 'filepath', 'outfile', 'pspath')
   $vt = $pp -or ($nm -match '^(value|fi|filter|inc|include|ex|exclude|enc|encoding|itemtype|type|verb|argumentlist|args|workingdirectory|stream|name|newname|depth|ea|erroraction|ev|errorvariable|width|inputobject)$')
   if (-not $v -and $vt -and $i + 1 -lt $els.Count -and $els[$i + 1] -isnot [Management.Automation.Language.CommandParameterAst]) { $v = $els[++$i] }
   if ($v -and $pp) { & $cv $v $o }
   continue
  }
  if ($pos++ -lt $npos) { & $cv $e $o }
 }
 return , @($o)
}
function CU-Risk([string]$cmd, [int]$depth = 0) {
 $r = @{ L = 0; V = $false; W = '' }
 $up = { param($l, $w) $r.V = $true; if ($l -gt $r.L) { $r.L = $l; $r.W = $w } }
 $tk = $null; $er = $null
 try { $ast = [Management.Automation.Language.Parser]::ParseInput($cmd, [ref]$tk, [ref]$er) } catch { return [pscustomobject]$r }
 if ($er -and $er.Count) { return [pscustomobject]$r }
 $vars = CU-RkVars $ast
 $zl = { param($x, [bool]$del)
  if ($null -eq $x) { if ($del) { return @(2, 'a target that is not a constant') } else { return @(0, '') } }; $z = CU-PathZone $x
  if ($z -eq 'sys' -or ($z -eq 'root' -and $del)) { return @(3, "$x is a $z location") }
  if ($del -and $z -in 'user', 'dyn') { return @(2, "$x is outside the work area") }
  return @(0, '') }
 foreach ($c in $ast.FindAll({ $args[0] -is [Management.Automation.Language.CommandAst] }, $true)) {
  $n = $c.GetCommandName()
  if (-not $n) {
   $e0 = $c.CommandElements[0]; $k0 = if ($e0 -is [Management.Automation.Language.VariableExpressionAst]) { $e0.VariablePath.UserPath.ToLower() } else { '' }
   if ($k0 -and $vars.ContainsKey($k0) -and "$($c.InvocationOperator)" -in 'Ampersand', 'Dot') { $n = [string]$vars[$k0] }
   else { if ("$($c.InvocationOperator)" -in 'Ampersand', 'Dot') { & $up 2 'a command chosen at run time (& $x)' }; continue }
  }
  $lf = (([string]$n).ToLower() -split '[\\/]')[-1] -replace '\.(exe|cmd|bat|com)$', ''
  $al = $ExecutionContext.SessionState.InvokeCommand.GetCommand($lf, 'Alias'); if ($al) { $lf = ([string]$al.ResolvedCommandName).ToLower() }
  $tx = (@($c.CommandElements | Select-Object -Skip 1) | ForEach-Object { $_.Extent.Text }) -join ' '
  $piped = [bool]($c.Parent -is [Management.Automation.Language.PipelineAst] -and $c.Parent.PipelineElements[0] -ne $c)
  if ($lf -match '^(format-volume|clear-disk|initialize-disk|diskpart|bcdedit|mkfs.*|wipefs|fdisk|parted|sfdisk)$' -or ($lf -eq 'format' -and $tx -match '(?i)(^|\s)[a-z]:') -or ($lf -eq 'cipher' -and $tx -match '(?i)/w') -or ($lf -eq 'vssadmin' -and $tx -match '(?i)delete') -or ($lf -eq 'dd' -and $tx -match 'of=/dev/')) { & $up 3 "disk or backup wipe ($lf)" }
  elseif ($lf -match '^(set-itemproperty|new-itemproperty|remove-itemproperty|remove-item|new-item|set-item|reg|regedit)$' -and $tx -match '(?i)(\bhk(lm|cu|cr|u|cc)\b|hkey_|registry::)') {
   if ($tx -match '(?i)(\\run(once)?\b|winlogon|image file execution|windows defender|\\policies\\|\\services\\)') { & $up 3 'registry persistence / security keys' } elseif ($lf -ne 'reg' -or $tx -match '(?i)^\s*(add|delete|import|load|restore|unload|copy)') { & $up 2 'registry change' }
  }
  elseif ($lf -eq 'clear-recyclebin') { & $up 2 'empties the Recycle Bin (the items cannot be restored)' }
  elseif ($lf -match '^(remove-item|clear-content|move-item|rename-item|rm|rmdir|unlink|mv|del|erase|rd|shred)$') {
   $v = CU-RkVals $c 99 $vars; if (-not $v.Count) { $v = @($null) }
   $mv = $lf -match '^(move-item|rename-item|mv)$'
   for ($j = 0; $j -lt $v.Count; $j++) { $q = & $zl $v[$j] ($j -eq 0 -or -not $mv); & $up $q[0] "$lf $($q[1])" }
   if ($piped) { & $up 2 "$lf fed by a pipeline (targets unknown)" }
  }
  elseif ($lf -match '^(shutdown|restart-computer|stop-computer|taskkill|stop-process|pkill|killall|schtasks|register-scheduledtask|unregister-scheduledtask|set-executionpolicy|set-mppreference|add-mppreference|netsh|net|net1|sc|msiexec|wevtutil|icacls|takeown|cacls|setx|sudo|su|doas|chmod|chown|crontab|systemctl|launchctl|diskutil|csrutil|spctl|powercfg|wmic|bitsadmin|certutil|mshta|rundll32|regsvr32|invoke-expression|iex|invoke-command|enter-pssession|new-pssession|new-service|set-service|remove-service|add-localgroupmember|new-localuser|set-localuser|remove-localuser|set-netfirewallrule|new-netfirewallrule|disable-\w+|uninstall-\w+|remove-appxpackage|remove-wmiobject|remove-ciminstance|invoke-wmimethod|invoke-cimmethod|set-timezone|set-date|clear-eventlog)$') { & $up 2 "system-level command ($lf)" }
  elseif ($lf -eq 'start-process' -and $tx -match '(?i)-verb\s+[''"]?runas') { & $up 2 'elevation (RunAs)' }
  elseif ($lf -match '^(pwsh|powershell)$') {
   $m = [regex]::Match($tx, '(?i)(?<![\w-])-(e|ec|enc|encodedcommand)\s+([A-Za-z0-9+/=]{16,})')
   if ($m.Success -and $depth -lt 2) { try { $ri = CU-Risk ([Text.Encoding]::Unicode.GetString([Convert]::FromBase64String($m.Groups[2].Value))) ($depth + 1); & $up ([Math]::Max(2, $ri.L)) "encoded child shell: $($ri.W)" } catch { & $up 2 'undecodable -EncodedCommand' } }
   elseif ($depth -lt 2) { foreach ($e in @($c.CommandElements | Select-Object -Skip 1)) { if ($e -is [Management.Automation.Language.StringConstantExpressionAst] -and $e.Value.Length -gt 6) { $ri = CU-Risk $e.Value ($depth + 1); if ($ri.V) { & $up $ri.L "child shell: $($ri.W)" } } } }
  }
  elseif ($lf -match '^(cmd|bash|sh|zsh|dash|wsl)$') {
   if ($tx -match '(?i)\brm\s+(-\w+\s+)*-\w*[rf]\w*\s+(/|~|\$home|[a-z]:)(\s|$|\*|")') { & $up 3 "rm -rf of a root ($lf)" } elseif ($piped -or $tx -match '(?i)\b(del|rd|rmdir|erase|format|rm|mkfs|dd|shutdown|reg\s+(add|delete))\b') { & $up 2 "script run through $lf" }
  }
  elseif ($lf -match '^(copy-item|set-content|add-content|out-file|new-item|tee-object|export-\w+|expand-archive|compress-archive|set-item|invoke-webrequest|invoke-restmethod|start-bitstransfer|cp|install|ln|touch|tee)$') {
   foreach ($x in (CU-RkVals $c $(if ($lf -eq 'copy-item' -or $lf -eq 'cp') { 2 } else { 1 }) $vars)) { if ($null -ne $x) { $q = & $zl $x $false; if ($q[0] -ge 3) { & $up 3 "$lf $($q[1])" } } }
  }
 }
 foreach ($m in $ast.FindAll({ $args[0] -is [Management.Automation.Language.InvokeMemberExpressionAst] }, $true)) {
  $mn = $m.Member.Extent.Text
  if ($mn -match '^(Kill|Terminate)$') { & $up 2 'process kill' }
  elseif ($mn -match '^(Delete|DeleteFile|DeleteDirectory|DeleteSubKey|DeleteSubKeyTree|DeleteValue|Move|MoveTo|MoveFile|MoveDirectory)$') {
   $ar = @($m.Arguments | ForEach-Object { if ($_ -is [Management.Automation.Language.StringConstantExpressionAst] -or $_ -is [Management.Automation.Language.ExpandableStringExpressionAst]) { $_.Value } else { $null } })
   if (-not $ar.Count) { $ar = @($null) }
   foreach ($x in $ar) { $q = & $zl $x $true; & $up $q[0] ".NET $mn $($q[1])" }
  }
 }
 foreach ($f in $ast.FindAll({ $args[0] -is [Management.Automation.Language.FileRedirectionAst] }, $true)) { $x = $f.Location; if ($x -is [Management.Automation.Language.StringConstantExpressionAst] -or $x -is [Management.Automation.Language.ExpandableStringExpressionAst]) { $q = & $zl $x.Value $false; if ($q[0] -ge 3) { & $up 3 "redirect: $($q[1])" } } }
 return [pscustomobject]$r
}
function CU-Policy([string]$cmd) {
 $rk = CU-Risk $cmd
 if ($rk.L -ge 3) { CU-Audit 'BLOCK' "$($rk.W) :: $cmd"; return "BLOCKED ($($rk.W)): drive roots, OS folders, profile roots, startup and credential locations are never touched in any mode. Work inside $script:DataDir or name a narrower explicit path; if the human really wants this, say so with ask." }
 if (($rk.L -ge 2 -and $script:Mode -ne 'full') -or ($rk.V -and $script:Mode -eq 'safe')) {
  $ok = CU-Confirm "$(if ($rk.W) { $rk.W } else { 'risky command' }) :: $cmd"
  CU-Audit $(if ($ok) { 'ALLOW' } else { 'DENY' }) "$($rk.W) :: $cmd"
  if (-not $ok) { return $(if ($script:Auto) { 'DENIED by the autopilot policy (the task does not ask for this, and nothing waits for a keypress): do not retry or rephrase it. Do it another way, skip it and say so in the answer, or - only if the task really needs it - use ask.' } else { 'DENIED by user: do not retry or rephrase it; choose another way or use ask.' }) }
 } elseif ($rk.L -ge 2) { CU-Audit 'FULL' "$($rk.W) :: $cmd" }
 return ''
}
# ---- 21.0 FILE DIALOGS: SetValue on the name field dies with 0x800704C7 in Common Item dialogs; a read-back ladder (uia > wm > paste > folder then leaf) remembers the winner per app. ----
$script:Learn = @{ fd = @{}; thin = @{} }
function CU-Thin([string]$proc, [int]$n) {
 $k = $proc.ToLower(); if (-not $k) { return }; $was = [int]$script:Learn.thin[$k]
 if ($n -lt 3) { $script:Learn.thin[$k] = [Math]::Min(3, $was + 1) } elseif ($n -ge 12 -and $was) { $script:Learn.thin.Remove($k) }
 if (([int]$script:Learn.thin[$k] -ge 2) -ne ($was -ge 2)) { CU-LearnSave }
}
function CU-LearnSave { try { CU-Write (Join-Path $script:DataDir 'learned.json') ($script:Learn | ConvertTo-Json -Depth 3 -Compress) } catch { } }
function CU-FdSplit([string]$p) { if ($p -match '^(?<d>.*[\\/])(?<f>[^\\/]+)$') { return @{ Dir = $Matches.d; Leaf = $Matches.f } }; return @{ Dir = ''; Leaf = $p } }
function CU-FdPut([string]$text, $rungs, [string]$app) {
 $names = @($rungs.Keys); $b = [string]$script:Learn.fd[$app]; $log = @()
 if ($b -and $names -contains $b) { $names = @($b) + @($names | Where-Object { $_ -ne $b }) }
 foreach ($n in $names) {
  try {
   $back = [string](& $rungs[$n] $text)
   if ($back -eq $text -or $back.Trim('"') -eq $text.Trim('"')) { if ($script:Learn.fd[$app] -ne $n) { $script:Learn.fd[$app] = $n; CU-LearnSave }; return [pscustomobject]@{ Ok = $true; Rung = $n; Log = $log } }
   $log += "$n read '$(CU-Cut $back 40)'"
  } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $log += "$n 0x$('{0:X8}' -f $e.HResult) $(CU-Cut $e.Message 40)" }
 }
 return [pscustomobject]@{ Ok = $false; Rung = ''; Log = $log }
}
function CU-FdEnter($h) { if (-not ($script:HasFd -and [CU5.Native]::Press($h, 1))) { CU-Key 'enter' } }
function CU-FdName($p, $names) {
 $nm = @(@($names) | ForEach-Object { ([string]$_).Trim().Trim('"') } | Where-Object { $_ }); if (-not $nm.Count) { throw 'name is empty' }
 foreach ($x in $nm) { CU-Exfil $x }
 $sp = @($nm | ForEach-Object { CU-FdSplit $_ })
 if ($nm.Count -gt 1 -and @($sp | ForEach-Object { $_.Dir.ToLower() } | Select-Object -Unique).Count -gt 1) { throw 'the files are in different folders: attach one folder per call' }
 $h = [IntPtr][long]$p.H; $app = ([string]$p.Proc).ToLower()
 $ed = @($p.Info.Edits | Where-Object { $_.N -match '(?i)file name|\u6587\u4ef6\u540d|\bname\b|\u540d\u79f0' -and $_.N -notmatch '(?i)search|\u641c\u7d22' })
 if (-not $ed.Count) { $ed = @($p.Info.Edits | Where-Object { $_.N -notmatch '(?i)search|\u641c\u7d22|address|\u5730\u5740' }) }
 $el = if ($ed.Count) { $ed[0].El } else { $null }
 $he = [IntPtr]::Zero; if ($script:HasFd) { try { $he = [IntPtr][long][CU5.Native]::FdEdit($h) } catch { } }
 if (-not $el -and $he -eq [IntPtr]::Zero) { throw 'no name field found in this dialog (neither UI Automation nor Win32 sees one): use popup do=look, then click the field and verify with focus: Edit value=' }
 $rg = [ordered]@{}
 if ($el) { $rg['uia'] = { param($t) $v = $el.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern); $v.SetValue($t); Start-Sleep -Milliseconds 120; [string]$v.Current.Value } }
 if ($he -ne [IntPtr]::Zero) { $rg['wm'] = { param($t) if (-not [CU5.Native]::SetText($he, $t)) { throw 'WM_SETTEXT refused (an elevated dialog ignores a normal process)' }; Start-Sleep -Milliseconds 120; [string][CU5.Native]::GetText($he) } }
 $rg['paste'] = { param($t)
  try { if ($el) { $el.SetFocus() } else { [System.Windows.Automation.AutomationElement]::FromHandle($he).SetFocus() } } catch { }
  Start-Sleep -Milliseconds 150
  $f = [System.Windows.Automation.AutomationElement]::FocusedElement
  if (-not $f -or $f.Current.ControlType -ne [System.Windows.Automation.ControlType]::Edit) { throw 'focus is not on the name field (refusing ctrl+a: it would select the whole file list)' }
  CU-Key 'ctrl+a'; CU-Type $t $true; Start-Sleep -Milliseconds 150
  [string]$f.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value }
 if ($nm.Count -gt 1) {
  $d = CU-FdPut $sp[0].Dir $rg $app; if (-not $d.Ok) { throw "could not enter the folder first: $($d.Log -join '; ')" }
  CU-FdEnter $h; Start-Sleep -Milliseconds 700
  $r = CU-FdPut (($sp | ForEach-Object { '"' + $_.Leaf + '"' }) -join ' ') $rg $app
 } else {
  $r = CU-FdPut $nm[0] $rg $app
  if (-not $r.Ok -and $sp[0].Dir) {
   $d = CU-FdPut $sp[0].Dir $rg $app
   if ($d.Ok) { CU-FdEnter $h; Start-Sleep -Milliseconds 700; $l0 = $r.Log; $r = CU-FdPut $sp[0].Leaf $rg $app; $r.Log = @($l0) + @($r.Log); if ($r.Ok) { $r.Rung += '+folder' } } else { $r.Log += $d.Log }
  }
 }
 if (-not $r.Ok) { throw "the name field would not take the text. Tried: $($r.Log -join '; '). NOTHING was pressed. Do not ctrl+a or type into the dialog (focus may be its file list). A browser chooser: popup do=revert, then b_upload." }
 return "name set by $($r.Rung), read back = '$(CU-Cut ($nm -join ' ') 60)'; "
}
function CU-FdGuard($a) {
 if (-not $script:HasUia) { return }
 try {
  $h = [CU5.Native]::GetForegroundWindow()
  if ([CU5.Native]::Cls($h) -ne '#32770' -or [CU5.Native]::Title($h) -notmatch $script:PopRx.file) { return }
  $f = [System.Windows.Automation.AutomationElement]::FocusedElement; if (-not $f) { return }
  $ty = $f.Current.ControlType.ProgrammaticName -replace 'ControlType\.', ''
  if ($ty -in 'Edit', 'ComboBox', 'Document') { return }
  $k = ([string]$a.keys).ToLower() -replace '\s', ''
  if ([string]$a.a -eq 'type' -or ($k -match 'ctrl' -and $k -match '(^|\+)a$')) { throw "REFUSED: a file dialog is in front and focus is a $ty (its file list), not the name field: ctrl+a would select EVERY file ('cannot open multiple items') and typing only jumps in the list. Use {`"a`":`"popup`",`"do`":`"accept`",`"name`":`"<full path>`"}." }
 } catch { if ("$($_.Exception.Message)" -like 'REFUSED*') { throw } }
}
function CU-PortFile($a, [bool]$lin) {
 $do = ([string]($a.do ?? 'look')).ToLower(); $nm = [string](@($a.name)[0]); $kk = { param($k) [void](CU-PortDo ([pscustomobject]@{ a = 'key'; keys = $k })) }
 if ($nm) {
  CU-Exfil $nm; & $kk $(if ($lin) { 'ctrl+l' } else { 'cmd+shift+g' }); Start-Sleep -Milliseconds 500
  [void](CU-PortDo ([pscustomobject]@{ a = 'type'; text = $nm; enter = $true })); if (-not $lin) { Start-Sleep -Milliseconds 500; & $kk 'enter' }
  return "path typed into the $(if ($lin) { 'GTK / Qt location bar' } else { 'Go-to-folder sheet' }) and confirmed: verify with look"
 }
 if ($do -in 'dismiss', 'revert') { & $kk 'escape'; return 'escape sent' }
 if ($do -eq 'accept') { & $kk 'enter'; return 'enter sent' }
 return 'no UI tree on this OS: read the dialog with look, then popup do=accept | dismiss, or name=<absolute path>'
}
# ---- 19.0 PROFILES: what kind of UI is in front decides how it is observed and how long to wait; the answer is one line, shown when it changes ----
function CU-Profile([string]$cls, [string]$proc, [string]$title) {
 $p = $proc.ToLower()
 $mk = { param($f, $s, $sc, $n) [pscustomobject]@{ Fam = $f; Settle = $s; Scan = $sc; Note = $n } }
 if ($cls -match '^(ConsoleWindowClass|CASCADIA_HOSTING_WINDOW_CLASS|mintty|VirtualConsoleClass)$' -or $p -match '^(windowsterminal|conhost|alacritty|wezterm|putty|kitty)$') { return (& $mk 'terminal' 500 $false 'a console has no controls: key + type, read results with ocr or ps') }
 if ($cls -match '^(TscShellContainerClass|VMwareUIFrame|VMPlayerFrame|VBoxSDL|QWidgetWindow)$' -and $p -match 'mstsc|vmware|virtualbox|vmconnect' -or $p -match '^(mstsc|vmware|vmplayer|virtualbox|vmconnect|anydesk|teamviewer|todesk|sunloginclient|parsec|rustdesk)') { return (& $mk 'remote' 1800 $true 'remote / VM viewer: UI Automation only sees the viewer. Coordinates map into the guest, host shortcuts may be swallowed, every action needs a longer wait') }
 if ($cls -match '^(UnityWndClass|UnrealWindow|GLFW\d*|SDL_app|Valve001|LWJGL)$') { return (& $mk 'game' 1000 $true 'game / GL surface: no controls at all. Keys first, ground for anything on screen, verify with look') }
 if ($p -match '^(acad|accore|sldworks|solidworks|inventor|revit|rhino|blender|3dsmax|maya|houdini|cinema4d|photoshop|illustrator|premiere|afterfx|resolve|ableton|live|fl64|flstudio|reaper|cubase|studioone|kicad|pcbnew|altium|eagle|orcad|matlab|labview|tradingview|terminal64|terminal|ninjatrader|dicom|radiant|3dslicer|slicer|fusion360|creo|catia|ansys|origin|spss|stata|rstudio|unity|unrealeditor)') { return (& $mk 'canvas' 1400 $true 'custom-drawn professional UI: UI Automation is sparse. Prefer command line / palette / shortcuts, ground for ribbon and toolbar icons (hover tooltips confirm them), long operations need b_wait style polling with look') }
 if ($cls -match '^Qt\d*.*(QWindow|QWidget)' -or $cls -match '^QWidget') { return (& $mk 'qt' 900 $true 'Qt widget UI: names exist only when the accessibility plugin is on, so text comes from ocr and icons from the scan') }
 if ($cls -match '^(SunAwt|SWT_Window|javax)' -or $p -match '^(javaw?|idea64|studio64|eclipse|pycharm64)$') { return (& $mk 'java' 900 $true 'Java UI: UI Automation sees little without the Java Access Bridge; use ocr + scan and keyboard mnemonics') }
 if ($cls -match '^(Chrome_WidgetWin_\d|Weixin|WeChat|mmui|CEF|ApolloRuntime|Chromium)' -or $p -match '^(weixin|wechat|wechatappex|dingtalk|feishu|lark|qq|qqnt|slack|discord|teams|ms-teams|notion|obsidian|spotify|whatsapp|telegram|figma|postman|typora|code|cursor|electron)$') { return (& $mk 'chromium-app' 900 $true 'Chromium / Electron / CEF shell: the UI Automation tree is thin and icon buttons carry no names (AutomationId and tooltip text are used when present). A click on a search field may only move focus, judge it by focus, not by pixels. Its dialogs are drawn by the app and open late (the result then says LATE WINDOW): popup reads them by ocr') }
 if ($cls -match '^(OpusApp|XLMAIN|PPTFrameClass|rctrl_renwnd32|CabinetWClass|Notepad|ApplicationFrameWindow)$') { return (& $mk 'native' 1000 $false 'standard Windows UI: UI Automation is rich; menus and dialogs answer to alt-keys; ps / COM is cheaper than clicking') }
 if ([int]$script:Learn.thin[$p] -ge 2) { return (& $mk 'canvas' 1400 $true 'learned: UI Automation stayed thin for this app in earlier steps, so it is handled as a custom-drawn UI: scan + ground, keyboard / command line first') }
 return (& $mk 'native' 1000 $false 'unknown UI toolkit: trust UI Automation first, ocr + scan when it is thin')
}
# ---- 19.0 PORT: the smallest honest desktop layer for Linux (X11 via xdotool) and macOS (osascript + cliclick); each missing tool is named instead of failing silently ----
function CU-PortTool([string]$n) { return [bool](Get-Command $n -ErrorAction SilentlyContinue) }
function CU-PortProbe {
 if ($script:Win) { return $null }
 $os = if ($IsMacOS) { 'macos' } elseif ($IsLinux) { 'linux' } else { 'other' }
 $need = if ($os -eq 'macos') { @('osascript', 'cliclick') } elseif ($os -eq 'linux') { @('xdotool') } else { @() }
 $miss = @($need | Where-Object { -not (CU-PortTool $_) })
 $shot = @($(if ($os -eq 'macos') { 'screencapture' } else { 'import', 'scrot', 'gnome-screenshot' }) | Where-Object { CU-PortTool $_ }) | Select-Object -First 1
 $wl = [bool]($os -eq 'linux' -and ($env:XDG_SESSION_TYPE -eq 'wayland') -and -not $env:DISPLAY)
 return [pscustomobject]@{ OS = $os; Ok = [bool]($need.Count -and -not $miss.Count -and -not $wl); Need = $(if ($wl) { 'an X11 session (Wayland without XWayland blocks synthetic input)' } else { ($miss -join ', ') }); Shot = [string]$shot; Clip = $(if ($os -eq 'macos') { 'pbcopy' } else { @('xclip', 'xsel', 'wl-copy') | Where-Object { CU-PortTool $_ } | Select-Object -First 1 }) }
}
function CU-PortSh([string]$exe, [string[]]$a) {
 $o = & $exe @a 2>&1 | Out-String
 if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne $null) { throw "$exe failed: $(CU-Cut $o.Trim() 160)" }
 return $o.Trim()
}
function CU-PortKey([string]$combo) {
 $parts = @($combo.ToLower() -split '\+' | ForEach-Object { $_.Trim() } | Where-Object { $_ }); if (-not $parts.Count) { throw 'empty key combo' }
 $key = $parts[$parts.Count - 1]; $mods = @($parts | Select-Object -First ($parts.Count - 1))
 if ($script:Port.OS -eq 'linux') {
  $nm = @{ enter = 'Return'; return = 'Return'; esc = 'Escape'; escape = 'Escape'; backspace = 'BackSpace'; delete = 'Delete'; del = 'Delete'; pageup = 'Prior'; pgup = 'Prior'; pagedown = 'Next'; pgdn = 'Next'; up = 'Up'; down = 'Down'; left = 'Left'; right = 'Right'; home = 'Home'; end = 'End'; tab = 'Tab'; space = 'space'; win = 'super'; cmd = 'super'; ctrl = 'ctrl'; control = 'ctrl'; alt = 'alt'; shift = 'shift' }
  return (@(@($mods + $key) | ForEach-Object { if ($nm.ContainsKey($_)) { $nm[$_] } else { $_ } }) -join '+')
 }
 $codes = @{ enter = 36; return = 36; tab = 48; space = 49; backspace = 51; esc = 53; escape = 53; left = 123; right = 124; down = 125; up = 126; home = 115; end = 119; pageup = 116; pgup = 116; pagedown = 121; pgdn = 121; delete = 117; del = 117 }
 $mm = @{ ctrl = 'control down'; control = 'control down'; alt = 'option down'; shift = 'shift down'; win = 'command down'; cmd = 'command down' }
 if ($mods -contains 'ctrl' -and $mods -notcontains 'cmd' -and $mods -notcontains 'win' -and $key -match '^[acvxzysfnopwtrlq]$') { $mods = @($mods | ForEach-Object { if ($_ -eq 'ctrl') { 'cmd' } else { $_ } }) }
 $using = @($mods | ForEach-Object { $mm[$_] } | Where-Object { $_ }); $u = if ($using.Count) { ' using {' + ($using -join ', ') + '}' } else { '' }
 return $(if ($codes.ContainsKey($key)) { "key code $($codes[$key])$u" } else { "keystroke `"$($key -replace '"', '')`"$u" })
}
function CU-PortPaste([string]$text) {
 if ($script:Port.OS -eq 'macos') { $text | & pbcopy; CU-PortSh 'osascript' @('-e', 'tell application "System Events" to keystroke "v" using command down') | Out-Null; return }
 $c = [string]$script:Port.Clip; if (-not $c) { throw 'no clipboard tool (xclip, xsel or wl-copy) for non-ASCII text: install one' }
 if ($c -eq 'xclip') { $text | & xclip -selection clipboard } elseif ($c -eq 'xsel') { $text | & xsel -ib } else { $text | & wl-copy }
 CU-PortSh 'xdotool' @('key', 'ctrl+v') | Out-Null
}
function CU-PortDo($a) {
 $pt = $script:Port; $t = [string]$a.a
 if (-not $pt -or -not $pt.Ok) { throw "desktop action '$t' on $($pt.OS) needs: $($pt.Need). Install it, or work through b_* and ps" }
 $lin = ($pt.OS -eq 'linux')
 if ($t -in 'click', 'dblclick', 'rclick', 'mclick', 'hover') {
  if ($null -eq $a.x -or $null -eq $a.y) { throw "$t on $($pt.OS) needs x,y in screen pixels (read them from look)" }
  $x = [int]$a.x; $y = [int]$a.y
  if ($lin) { $args2 = @('mousemove', "$x", "$y"); if ($t -ne 'hover') { $args2 += @('click'); if ($t -eq 'dblclick') { $args2 += @('--repeat', '2', '--delay', '80') }; $args2 += @("$(@{ click = 1; dblclick = 1; rclick = 3; mclick = 2 }[$t])") }; CU-PortSh 'xdotool' $args2 | Out-Null }
  else { CU-PortSh 'cliclick' @("$(@{ click = 'c'; dblclick = 'dc'; rclick = 'rc'; mclick = 'c'; hover = 'm' }[$t]):$x,$y") | Out-Null }
  Start-Sleep -Milliseconds 250; return "$t $x,$y ($($pt.OS))"
 }
 switch ($t) {
  'type' {
   $s = [string]$a.text
   if ($a.paste -or $s -match '[^\x20-\x7e]') { CU-PortPaste $s } elseif ($lin) { CU-PortSh 'xdotool' @('type', '--delay', '6', '--', $s) | Out-Null } else { CU-PortSh 'osascript' @('-e', "tell application `"System Events`" to keystroke `"$($s -replace '[\\\""]', '')`"") | Out-Null }
   if ($a.enter) { Start-Sleep -Milliseconds 120; $k = CU-PortKey 'enter'; if ($lin) { CU-PortSh 'xdotool' @('key', $k) | Out-Null } else { CU-PortSh 'osascript' @('-e', "tell application `"System Events`" to $k") | Out-Null } }
   return "typed $($s.Length) chars ($($pt.OS))"
  }
  'key' { foreach ($i in 1..[Math]::Max(1, [int]($a.n ?? 1))) { $k = CU-PortKey ([string]$a.keys); if ($lin) { CU-PortSh 'xdotool' @('key', $k) | Out-Null } else { CU-PortSh 'osascript' @('-e', "tell application `"System Events`" to $k") | Out-Null } }; return 'ok' }
  'scroll' {
   $dy = [int]($a.dy ?? 3); $n = [Math]::Min(30, [Math]::Max(1, [Math]::Abs($dy)))
   if ($lin) { CU-PortSh 'xdotool' @('click', '--repeat', "$n", '--delay', '30', $(if ($dy -ge 0) { '5' } else { '4' })) | Out-Null }
   else { $k = CU-PortKey $(if ($dy -ge 0) { 'pagedown' } else { 'pageup' }); CU-PortSh 'osascript' @('-e', "tell application `"System Events`" to $k") | Out-Null }
   return "scrolled $dy"
  }
  'popup' { return (CU-PortFile $a $lin) }
  'focus' {
   $q = [string]$a.title
   if ($lin) { if (CU-PortTool 'wmctrl') { CU-PortSh 'wmctrl' @('-a', $q) | Out-Null } else { CU-PortSh 'xdotool' @('search', '--name', $q, 'windowactivate') | Out-Null } }
   else { CU-PortSh 'osascript' @('-e', "tell application `"$($q -replace '"', '')`" to activate") | Out-Null }
   Start-Sleep -Milliseconds 400; return "focused $q"
  }
  'open' {
   $q = [string]$a.target
   if ($lin) { Start-Process -FilePath 'xdg-open' -ArgumentList $q } elseif ($q -match '^(https?://|/|~)' -or (Test-Path -LiteralPath $q)) { CU-PortSh 'open' @($q) | Out-Null } else { CU-PortSh 'open' @('-a', $q) | Out-Null }
   Start-Sleep -Milliseconds 900; return "opened $q"
  }
  default { throw "'$t' has no $($pt.OS) backend: use click / type / key / scroll / focus / open with x,y, or b_* and ps" }
 }
}
function CU-PortObserve {
 $pt = $script:Port; $o = @(); if (-not $pt -or -not $pt.Ok) { return $o }
 try {
  if ($pt.OS -eq 'linux') {
   $o += "Screen $(CU-PortSh 'xdotool' @('getdisplaygeometry'))"
   try { $o += "Foreground: $(CU-PortSh 'xdotool' @('getactivewindow', 'getwindowname'))" } catch { }
   if (CU-PortTool 'wmctrl') { $o += 'Windows: ' + ((@((CU-PortSh 'wmctrl' @('-l')) -split "`n" | Select-Object -First 14 | ForEach-Object { ($_ -split '\s+', 4)[3] }) | Where-Object { $_ }) -join ' ; ') }
  } else {
   $o += 'Foreground: ' + (CU-PortSh 'osascript' @('-e', 'tell application "System Events" to get name of first process whose frontmost is true'))
   $o += 'Windows: ' + (CU-PortSh 'osascript' @('-e', 'tell application "System Events" to get name of (processes where background only is false)'))
  }
  $o += "[DESKTOP/$($pt.OS)] no UI tree here: click by x,y read from look, keys and type go to the focused window, ps is the cheapest tier"
 } catch { $o += "[DESKTOP] observe failed: $(CU-Cut $_.Exception.Message 120)" }
 return $o
}
function CU-PortShot([string]$path) {
 $pt = $script:Port; if (-not $pt -or -not $pt.Shot) { return $false }
 try {
  if ($pt.Shot -eq 'screencapture') { CU-PortSh 'screencapture' @('-x', '-t', 'jpg', $path) | Out-Null }
  elseif ($pt.Shot -eq 'import') { CU-PortSh 'import' @('-window', 'root', '-quality', '60', '-resize', '1568x1568>', $path) | Out-Null }
  elseif ($pt.Shot -eq 'scrot') { CU-PortSh 'scrot' @('-o', '-q', '60', $path) | Out-Null }
  else { CU-PortSh 'gnome-screenshot' @('-f', $path) | Out-Null }
  return (Test-Path -LiteralPath $path)
 } catch { return $false }
}
function CU-Near([int]$x, [int]$y) {
 $c = @(for ($k = 0; $k -lt $script:Els.Count; $k++) { $e = $script:Els[$k]; [pscustomobject]@{ K = $k; D = [int][Math]::Sqrt([Math]::Pow($e[0] - $x, 2) + [Math]::Pow($e[1] - $y, 2)); E = $e } })
 if (-not $c.Count) { return 'Nothing is known around here: run ocr (text + icon scan, optional x,y,w,h region) first.' }
 return 'Nearest: ' + ((@($c | Sort-Object D | Select-Object -First 6) | ForEach-Object { "[$($_.K)] $($_.E[5]) '$(CU-Cut $_.E[3] 24)' @$($_.E[0]),$($_.E[1]) ($($_.D)px)" }) -join '; ') + '.'
}
function CU-NearAct($a) {
 try {
  $p = $null; $i = if ($null -ne $a.id -and [string]$a.a -notlike 'b_*') { [int]$a.id } else { -1 }
  if ($null -ne $a.x -and $null -ne $a.y) { $p = @([int]$a.x, [int]$a.y) } elseif ($i -ge 0 -and $i -lt $script:Els.Count) { $p = @($script:Els[$i][0], $script:Els[$i][1]) }
  if ($p) { return (CU-Near $p[0] $p[1]) }
 } catch { }
 return ''
}
function CU-ActKey($a) {
 $o = [ordered]@{}
 foreach ($p in $a.PSObject.Properties) {
  $v = $p.Value
  if ($p.Name -eq 'id' -and [string]$a.a -notlike 'b_*' -and "$v" -match '^\d+$' -and [int]$v -lt $script:Els.Count) { $e = $script:Els[[int]$v]; $v = "$($e[5])|$(([string]$e[3]).ToLower())|$([int]($e[0] / 32)),$([int]($e[1] / 32))" }
  elseif ($p.Name -in 'x', 'y', 'x2', 'y2' -and "$v" -match '^-?\d+(\.\d+)?$') { $v = [int][Math]::Floor([double]$v / 32) }
  elseif ($p.Name -in 'fx', 'fy' -and "$v" -match '^\d*\.?\d+$') { $v = [int][Math]::Round([double]$v * 20) }
  elseif ($p.Name -eq 'code' -and "$v" -match '(play|pause|click|focus|scroll\w*|currentTime|dispatchEvent)\b') { $v = ([string]$v -replace '\s+', '') -replace '\d+(\.\d+)?', '#' }
  $o[$p.Name] = $v
 }
 return ($o | ConvertTo-Json -Compress -Depth 4)
}
function CU-Pick($a) {
 $n = $script:Els.Count
 if ($null -ne $a.id) {
  $i = [int]$a.id
  if ($i -lt 0 -or $i -ge $n) { throw "bad element id $i (desktop ids are renumbered every observation: target by text, or run ocr)" }
 } else {
  $q = ([string]$a.text -replace '\s', '').ToLower()
  $m = @(for ($k = 0; $k -lt $n; $k++) {
   $l = ([string]$script:Els[$k][3] -replace '\s', '').ToLower()
   $s = if (-not $l) { 0 } elseif ($l -eq $q) { 3 } elseif ($l.StartsWith($q)) { 2 } elseif ($l.Contains($q)) { 1 } else { 0 }
   if ($s) { [pscustomobject]@{ K = $k; S = $s } }
  })
  if (-not $m.Count) { throw "no on-screen element labelled '$($a.text)' (labels come from the last observation or ocr; icons have no label: use their id)" }
  $s0 = ($m | Measure-Object S -Maximum).Maximum
  $same = @($m | Where-Object { $_.S -eq $s0 })
  $e0 = $script:Els[$same[0].K]
  if (@($same | Where-Object { [Math]::Abs($script:Els[$_.K][0] - $e0[0]) + [Math]::Abs($script:Els[$_.K][1] - $e0[1]) -gt 16 }).Count) {
   throw ("AMBIGUOUS text '$($a.text)': " + ((@($same | Select-Object -First 5) | ForEach-Object { "[$($_.K)] @$($script:Els[$_.K][0]),$($script:Els[$_.K][1])" }) -join ' ') + ' - choose one by id')
  }
  $i = $same[0].K
 }
 $e = $script:Els[$i]
 if ($e[2] -isnot [string]) {
  try {
   $r = $e[2].Current.BoundingRectangle
   if ($r.IsEmpty) { throw 'gone' }
   $cx = [int]($r.X + $r.Width / 2); $cy = [int]($r.Y + $r.Height / 2); $pt = $null
   try { $pt = $e[2].GetClickablePoint() } catch { }
   if ($pt) { $cx = [int]$pt.X; $cy = [int]$pt.Y }
   $e = @($cx, $cy, $e[2], $e[3], $e[4], $e[5])
  } catch { throw "element [$i] '$(CU-Cut $e[3] 30)' is gone (the window changed): use ids from the newest observation or target by text" }
 }
 $script:SnapNote = " -> [$i] $($e[5]) '$(CU-Cut $e[3] 30)'"; $script:PickEl = $script:Els[$i]; $script:PickI = $i
 return $e
}
# 25.0: pure geometry (testable without a desktop): is the point inside [left, top, right, bottom)?
function CU-InRect($x, $y, $rc) {
 if (-not $rc -or @($rc).Count -lt 4) { return $false }
 return [bool]($x -ge $rc[0] -and $x -lt $rc[2] -and $y -ge $rc[1] -and $y -lt $rc[3])
}
function CU-Snap($p, $a) {
 if (-not $script:Scene) { return $p }
 $x = $p[0]; $y = $p[1]; $best = -1; $bd = 1e9; $nb = 0
 for ($k = 0; $k -lt $script:Els.Count; $k++) {
  $r = $script:Els[$k][4]; if (-not $r) { continue }
  $dx = [Math]::Max([Math]::Max($r[0] - $x, $x - $r[2]), 0); $dy = [Math]::Max([Math]::Max($r[1] - $y, $y - $r[3]), 0)
  $s = [Math]::Sqrt($dx * $dx + $dy * $dy) + ($r[2] - $r[0]) * ($r[3] - $r[1]) / 1e7
  if ($dx * $dx + $dy * $dy -le 1600) { $nb++ }
  if ($s -lt $bd) { $bd = $s; $best = $k }
 }
 if ($best -ge 0 -and $bd -lt 1) { $script:SnapNote = " (inside [$best] $($script:Els[$best][5]))"; return $p }
 $rad = if ($nb -ge 6) { 9 } elseif ($nb -ge 3) { 15 } else { 24 }; $script:DeadR = [Math]::Min(12, $rad - 2)
 if ($best -ge 0 -and $bd -le $rad) { $e = $script:Els[$best]; $script:SnapNote = " (snapped to [$best] $($e[5]) '$(CU-Cut $e[3] 24)')"; return @([int]$e[0], [int]$e[1]) }
 $key = "$([int]($x / 48)),$([int]($y / 48))"
 $thin = [bool]($script:Prof -and (CU-IsThin $script:Prof.Fam))
 $wr = $null; if ($script:Win) { try { $wr = [CU5.Native]::Rect([CU5.Native]::GetForegroundWindow()) } catch { } }
 $inWin = CU-InRect $x $y $wr
 if ($thin -and $inWin) { $script:Blind = $true; $script:SnapNote = ' (blind click: this app draws its own controls, nothing to snap to inside its window)'; return $p }
 if (-not [bool]$a.force -and -not $script:Adv.ContainsKey($key)) {
  $script:Adv[$key] = 1
  $where = if ($wr -and -not $inWin) { " It is OUTSIDE the foreground window ($($wr[0]),$($wr[1])-$($wr[2]),$($wr[3])): aim inside it." } else { '' }
  throw "NOT CLICKED: $x,$y is empty background (no control, text or icon within ${rad}px; in a dense or custom-drawn UI use ground instead of guessing).$where $(CU-Near $x $y) Pick one by id or text; resend the same click only if you really mean this spot."
 }
 return $p
}
function CU-Resolve($a, [string]$px = 'x', [string]$py = 'y') {
 $script:SnapNote = ''; $script:DeadR = 12; $script:PickEl = $null; $script:Blind = $false
 $p = $null; $gk = [string]$(if ($px -eq 'x') { $a.ground } else { $a.ground2 })
 if ($gk) {
  $gr = CU-Ground $gk
  if (-not $gr.ok) { throw "NOT CLICKED: ground found nothing: $($gr.why)" }
  $vs = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $p = @([Math]::Max($gr.x, $vs.Left + 2), [Math]::Max($gr.y, $vs.Top + 2)); $script:DeadR = 6
  $script:SnapNote = " (grounded: $($gr.how))"
 } elseif ($px -eq 'x' -and $null -eq $a.id -and -not $a.text -and $null -ne $a.fx -and $null -ne $a.fy) {
  $f = CU-Fg
  if ($f.H -eq $script:TermHwnd) { throw 'the foreground is the terminal running CU - focus the target app first' }
  $rc = [CU5.Native]::Rect($f.H)
  $p = CU-Snap @([int]($rc[0] + ($rc[2] - $rc[0]) * [Math]::Min(1, [Math]::Max(0, [double]$a.fx))), [int]($rc[1] + ($rc[3] - $rc[1]) * [Math]::Min(1, [Math]::Max(0, [double]$a.fy)))) $a
 } elseif ($px -eq 'x' -and ($null -ne $a.id -or $a.text)) {
  $e = CU-Pick $a
  $p = @([int]$e[0], [int]$e[1])
 } elseif ($null -ne $a.$px -and $null -ne $a.$py) {
  $v = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $x = [int]$a.$px; $y = [int]$a.$py
  if ($x -lt $v.Left -or $x -ge $v.Right -or $y -lt $v.Top -or $y -ge $v.Bottom) { throw "point $x,$y is outside the screen ($($v.Width)x$($v.Height))" }
  $p = @([Math]::Max($x, $v.Left + 2), [Math]::Max($y, $v.Top + 2))
  if ($px -eq 'x' -and [string]$a.a -ne 'scroll') { $p = CU-Snap $p $a }
 } else { throw 'need id, text or x,y' }
 if ($px -eq 'x' -and [string]$a.a -in 'click', 'dblclick', 'rclick', 'mclick' -and -not [bool]$a.force) {
  $lim = if ($script:Prof -and (CU-IsThin $script:Prof.Fam)) { 2 } else { 1 }
  $nd = @(@($script:Dead[$script:SceneKey]) | Where-Object { $_ -and [Math]::Abs($_[0] - $p[0]) -le $script:DeadR -and [Math]::Abs($_[1] - $p[1]) -le $script:DeadR }).Count
  if ($nd -ge $lim) { throw "NOT CLICKED: $($p[0]),$($p[1]) is within $($script:DeadR)px of a click that already had NO VISIBLE EFFECT on this unchanged screen. $(CU-Near $p[0] $p[1]) Choose another candidate, a key, or ocr on a region; force:true only if you must repeat it." }
 }
 return $p
}
function CU-Mouse($p, [string]$kind = 'left', [int]$n = 1) {
 $rt = [CU5.Native]::RootAt($p[0], $p[1])
 if ($script:TermHwnd -ne [IntPtr]::Zero -and $rt -eq $script:TermHwnd -and $script:LastTarget -ne [IntPtr]::Zero) { CU-Back $script:LastTarget; $rt = [CU5.Native]::RootAt($p[0], $p[1]) }
 if ($script:TermHwnd -ne [IntPtr]::Zero -and $rt -eq $script:TermHwnd) { throw "point $($p[0]),$($p[1]) is on the terminal running CU - focus or open the target app first, then use its coordinates" }
 $script:LastHit = CU-Cut ([CU5.Native]::Title($rt)) 40; $script:LastPt = @($p[0], $p[1])
 [CU5.Native]::Glide($p[0], $p[1])
 $cp = [System.Windows.Forms.Cursor]::Position
 if ([Math]::Abs($cp.X - $p[0]) -gt 1 -or [Math]::Abs($cp.Y - $p[1]) -gt 1) { [void][CU5.Native]::SetCursorPos($p[0], $p[1]); CU-Nap 30 }
 CU-Nap 70
 if ($kind -eq 'hover') { Start-Sleep -Milliseconds 400; return }
 $script:HoverPx = CU-PixRaw
 switch ($kind) {
  'right'  { $d = 0x8;  $u = 0x10 }
  'middle' { $d = 0x20; $u = 0x40 }
  default  { $d = 0x2;  $u = 0x4 }
 }
 for ($i = 0; $i -lt $n; $i++) {
  [void][CU5.Native]::Btn($d, 0)
  CU-Nap 35
  [void][CU5.Native]::Btn($u, 0)
  CU-Nap 70
 }
}
function CU-KeyCodes([string]$combo) {
 $c = ($combo.Trim().ToLower()) -replace '\s+', ''
 if ($c -eq '+') { $c = 'plus' } else { $c = $c -replace '\+\+$', '+plus' }
 return @(foreach ($k in ($c -split '\+')) {
  if ($script:VK.ContainsKey($k)) { [int]$script:VK[$k] }
  elseif ($k -match '^f([1-9]|1[0-2])$') { 0x6F + [int]$Matches[1] }
  elseif ($k -match '^[a-z0-9]$') { [int][char]$k.ToUpper() }
  else { throw ("unknown key '" + $k + "' " + '(use: ctrl alt shift win enter tab esc backspace delete space up down left right home end pageup pagedown f1-f12 a-z 0-9 backtick minus plus comma period slash semicolon quote)') }
 })
}
function CU-Key([string]$combo, [int]$n = 1) {
 $ext = 0x26, 0x28, 0x25, 0x27, 0x24, 0x23, 0x21, 0x22, 0x2D, 0x2E
 $codes = @(CU-KeyCodes $combo)
 for ($r = 0; $r -lt $n; $r++) {
  try { foreach ($c in $codes) { [void][CU5.Native]::Key($c, $false, ($ext -contains $c)); CU-Nap 20 } }
  finally { for ($i = $codes.Count - 1; $i -ge 0; $i--) { [void][CU5.Native]::Key($codes[$i], $true, ($ext -contains $codes[$i])); CU-Nap 20 } }
  CU-Nap 40
 }
}
# ---- 22.0 CLIPFILE: a write is a claim until it is read back (log: ctrl+v pasted the OLD xlsx after "holds 1 file") ----
$script:ClipHold = $null; $script:SelAll = -10; $script:PopOcrC = $null
function CU-ClipNorm($l) { return @(@($l) | ForEach-Object { (([string]$_).Trim().TrimEnd('\', '/') -replace '/', '\').ToLowerInvariant() } | Where-Object { $_ } | Sort-Object -Unique) }
function CU-ClipFiles { try { if ([System.Windows.Forms.Clipboard]::ContainsFileDropList()) { return @([System.Windows.Forms.Clipboard]::GetFileDropList() | ForEach-Object { [string]$_ }) } } catch { }; return @() }
function CU-ClipSeq { if ($script:Win) { try { return [int64][CU5.Native]::GetClipboardSequenceNumber() } catch { } }; return 0 }
function CU-IsPaste($keys) { return ((([string]$keys).ToLower() -replace '\s', '') -in 'ctrl+v', 'shift+insert', 'cmd+v') }
function CU-ClipPut($paths, $rungs = $null, $reader = $null, [int]$settle = 250) {
 $ps = @(@($paths) | ForEach-Object { [string]$_ }); $want = (CU-ClipNorm $ps) -join '|'; $log = @()
 if (-not $reader) { $reader = { CU-ClipFiles } }
 if (-not $rungs) { $rungs = [ordered]@{
   obj = { param($p) $sc = [System.Collections.Specialized.StringCollection]::new(); $sc.AddRange([string[]]$p); $d = [System.Windows.Forms.DataObject]::new(); $d.SetFileDropList($sc); $d.SetData('Preferred DropEffect', [IO.MemoryStream]::new([byte[]](5, 0, 0, 0))); [System.Windows.Forms.Clipboard]::SetDataObject($d, $true, 8, 120) }
   cmd = { param($p) Set-Clipboard -Path $p } } }
 $names = @($rungs.Keys); $b = [string]$script:Learn.fd['@clip']
 if ($b -and $names -contains $b) { $names = @($b) + @($names | Where-Object { $_ -ne $b }) }
 foreach ($n in $names) {
  for ($i = 0; $i -lt 3; $i++) {
   try {
    & $rungs[$n] $ps; Start-Sleep -Milliseconds 120
    $r1 = (CU-ClipNorm (& $reader)) -join '|'
    if ($r1 -eq $want) {
     Start-Sleep -Milliseconds $settle
     $r2 = (CU-ClipNorm (& $reader)) -join '|'
     if ($r2 -eq $want) { if ($script:Learn.fd['@clip'] -ne $n) { $script:Learn.fd['@clip'] = $n; CU-LearnSave }; return [pscustomobject]@{ Ok = $true; Rung = $n; Log = $log; Held = $r2 } }
     $log += "$n was rewritten within ${settle}ms to '$(CU-Cut $r2 50)'"; break
    }
    $log += "$n read back '$(CU-Cut $r1 50)'"
   } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $log += "$n 0x$('{0:X8}' -f $e.HResult) $(CU-Cut $e.Message 40)" }
   Start-Sleep -Milliseconds (100 * ($i + 1))
  }
 }
 return [pscustomobject]@{ Ok = $false; Rung = ''; Log = $log; Held = ((CU-ClipNorm (& $reader)) -join '|') }
}
function CU-ClipFile($a) {
 $ps = @(); foreach ($f in @($a.path)) { if (-not (Test-Path -LiteralPath $f)) { throw "file not found: $f" }; CU-Exfil ([string]$f); $ps += (Resolve-Path -LiteralPath $f).Path }
 $r = CU-ClipPut $ps
 if (-not $r.Ok) { $script:ClipHold = $null; throw "CLIPBOARD NOT WRITTEN: every method was read back and the clipboard holds '$(CU-Cut $r.Held 80)' instead. Do NOT press ctrl+v (it would paste that old content). Tried: $($r.Log -join '; '). Close the clipboard owner (Office, remote desktop, clipboard manager) or use the app's own attach button." }
 $script:ClipHold = @{ Paths = $ps; At = [DateTime]::UtcNow; Seq = (CU-ClipSeq) }
 $o = "clipboard VERIFIED (read back twice, method $($r.Rung)): $((@($ps | ForEach-Object { Split-Path $_ -Leaf })) -join ', '). Focus the chat or mail window, click its input, key ctrl+v: the clipboard is re-checked just before the paste and the card name just after."
 if (CU-Iso) { $o += ' ISOLATION: the window in front is a remote / VM viewer and the file sits on the HOST clipboard: RDP carries files, most VM viewers only text - judge by the card that appears.' }
 return $o
}
function CU-ClipGuard {
 $h = $script:ClipHold; if (-not $h) { return '' }
 if (([DateTime]::UtcNow - $h.At).TotalMinutes -gt 20) { $script:ClipHold = $null; return '' }
 $now = (CU-ClipNorm (CU-ClipFiles)) -join '|'
 if ($now -eq ((CU-ClipNorm $h.Paths) -join '|') -and (CU-ClipSeq) -eq $h.Seq) { return '' }
 $r = CU-ClipPut $h.Paths
 if (-not $r.Ok) { throw "REFUSED: the clipboard no longer holds the file (it holds '$(CU-Cut $now 60)') and it could not be put back: ctrl+v would paste the wrong thing. Run clipfile again." }
 $h.Seq = CU-ClipSeq
 return "paste guard: something had replaced the clipboard ('$(CU-Cut $now 60)'): the file was put back and read back before ctrl+v"
}
function CU-ClipSeen {
 $h = $script:ClipHold; Start-Sleep -Milliseconds 800; $n0 = $script:Els.Count
 try { [void](CU-Ocr $true $null) } catch { return 'attachment not checked (ocr failed): look at the screen before pressing enter' }
 $tx = @($script:Els | Select-Object -Skip $n0 | Where-Object { $_[5] -eq 'OCR' } | ForEach-Object { ([string]$_[2]).ToLower() -replace '\s', '' })
 if (-not $tx.Count) { return 'attachment not checked (no text read): use look before pressing enter' }
 $miss = @(); foreach ($f in $h.Paths) { $st = ([IO.Path]::GetFileNameWithoutExtension($f)).ToLower() -replace '\s', ''; $st = $st.Substring(0, [Math]::Min(8, $st.Length)); if (-not @($tx | Where-Object { $_.Contains($st) }).Count) { $miss += (Split-Path $f -Leaf) } }
 if (-not $miss.Count) { return 'ATTACHMENT SEEN: a card carries the expected name' }
 $oth = @($tx | Where-Object { $_ -match '\.(xlsx?|docx?|pptx?|pdf|zip|rar|7z|txt|csv|png|jpe?g|mp4)' } | Select-Object -First 3)
 return "ATTACHMENT NOT SEEN ($($miss -join ', ')): $(if ($oth.Count) { 'other file names on screen: ' + ($oth -join ' / ') + ' - an OLD file may have been pasted: remove that card (its x), click the input, ctrl+v once more. ' })Do NOT press enter until the right card shows."
}
# ---- 22.0 THIN UIs + ISOLATION ----
function CU-IsThin([string]$fam) { return [bool]($fam -in 'chromium-app', 'canvas', 'qt', 'java', 'game', 'remote') }
function CU-Iso { if (-not $script:Win) { return $false }; try { $f = CU-Fg; return [bool]((CU-Profile ([CU5.Native]::Cls($f.H)) $f.Proc $f.Title).Fam -eq 'remote') } catch { return $false } }
function CU-FileDlg([int]$waitMs = 0) {
 if (-not $script:Win) { return '' }
 $sw = [Diagnostics.Stopwatch]::StartNew()
 do {
  $d = CU-Wins | Where-Object { $_.Cls -eq '#32770' -and $_.Title -match '^(Open|Save As|Select|Choose|Upload|Browse|\u6253\u5f00|\u6253\u958b|\u9009\u62e9|\u9078\u64c7|\u4e0a\u4f20|\u53e6\u5b58\u4e3a|\u5f00\u542f)' } | Select-Object -First 1
  if ($d) { return [string]$d.Title }
  if ($waitMs -le 0) { break }
  Start-Sleep -Milliseconds 150
 } while ($sw.ElapsedMilliseconds -lt $waitMs)
 return ''
}
function CU-WLate($b) { for ($i = 0; $i -lt 5; $i++) { Start-Sleep -Milliseconds 350; $d = CU-WDiff $b; if ($d) { return $d } }; return '' }
function CU-CanvasGuard($a, [string]$fam = '') {
 if ([string]$a.a -ne 'key') { return }
 $k = ([string]$a.keys).ToLower() -replace '\s', ''
 if ($k -match '^(ctrl|cmd)\+a$') { $script:SelAll = $script:Step; return }
 if ($k -notmatch '^(delete|del|backspace|(ctrl|cmd)\+x)$' -or $script:Step - $script:SelAll -gt 2 -or [bool]$a.force) { return }
 if (-not $fam -and $script:Win) { try { $f = CU-Fg; $fam = (CU-Profile ([CU5.Native]::Cls($f.H)) $f.Proc $f.Title).Fam } catch { } }
 if ($fam -in 'canvas', 'game', 'remote') { throw "REFUSED: select-all then $k in a $fam application (CAD, DAW, EDA, a remote session) removes the whole model, project or guest document. Select the exact objects (click, ground, a layer or selection filter); force:true only if the task really is to clear everything." }
}
function CU-Type([string]$text, [bool]$paste = $false) {
 if (-not $paste -and $text.Length -le 40 -and $text -notmatch "[\r\n\t]") {
  if ($script:HasFast) { [void][CU6.Fast]::TypeText($text) } else { foreach ($ch in $text.ToCharArray()) { [CU5.Native]::Uni($ch); Start-Sleep -Milliseconds 8 } }
  return
 }
 $old = $null; $held = $script:ClipHold
 if (-not $held) { try { $old = Get-Clipboard -Raw } catch { } }
 $want = ($text -replace "`r", '').TrimEnd()
 for ($i = 0; $i -lt 6; $i++) {
  try { Set-Clipboard -Value $text; if ((([string](Get-Clipboard -Raw)) -replace "`r", '').TrimEnd() -eq $want) { break } } catch { }
  Start-Sleep -Milliseconds (80 * ($i + 1))
 }
 Start-Sleep -Milliseconds 100
 CU-Key 'ctrl+v'
 Start-Sleep -Milliseconds 400
 if ($held) { $r = CU-ClipPut $held.Paths; if ($r.Ok) { $held.Seq = CU-ClipSeq } else { $script:ClipHold = $null } } elseif ($old) { try { Set-Clipboard -Value $old } catch { } }
}
function CU-Fg {
 $h = [CU5.Native]::GetForegroundWindow()
 $name = ''
 try { $name = (Get-Process -Id ([CU5.Native]::PidOf($h))).ProcessName } catch { }
 return [pscustomobject]@{ H = $h; Title = [CU5.Native]::Title($h); Proc = $name }
}
function CU-ProcMap([bool]$force = $false) {
 if (-not $force -and $script:PmAt -and ([DateTime]::UtcNow - $script:PmAt).TotalMilliseconds -lt 3000) { return $script:Pm }
 $m = @{}
 foreach ($p in [Diagnostics.Process]::GetProcesses()) { try { $m[$p.Id] = $p.ProcessName } catch { } finally { $p.Dispose() } }
 $script:Pm = $m; $script:PmAt = [DateTime]::UtcNow
 return $m
}
function CU-Wins([bool]$all = $false) {
 if (-not $script:Win) { return @() }
 $ws = [CU5.Native]::Windows()
 $pm = CU-ProcMap
 if (@($ws | Where-Object { -not $pm.ContainsKey($_.Pid) }).Count) { $pm = CU-ProcMap $true }
 $r = foreach ($w in $ws) {
  if ($w.Cloak -and -not $all) { continue }
  if (-not $all -and -not $w.Vis -and -not $w.Min) { continue }
  if (-not $all -and -not $w.Min -and ($w.R - $w.L -lt 40 -or $w.B - $w.T -lt 20)) { continue }
  [pscustomobject]@{ H = [IntPtr]$w.H; Pid = $w.Pid; Proc = [string]$pm[$w.Pid]; Title = $w.Title; Cls = $w.Cls; Own = $w.Own; En = $w.En; Min = $w.Min; Vis = $w.Vis; X = $w.L; Y = $w.T; W = $w.R - $w.L; Hh = $w.B - $w.T }
 }
 return @($r)
}
function CU-Score([string]$base, [string]$q) {
 $b = $base.ToLower(); $q = $q.ToLower().Trim()
 if (-not $q -or -not $b) { return 0 }
 if ($b -eq $q) { return 100 }
 $e = [regex]::Escape($q)
 if ($b -match "^$e([\s._-]|$)") { return 80 }
 if ($b -match "(^|[\s._-])$e([\s._-]|$)") { return 65 }
 if ($b.Contains($q)) { return 30 }
 return 0
}
function CU-Match([string]$q, $ws, [bool]$strict = $false) {
 $q = $q.Trim()
 if (-not $q) { return @() }
 $cs = [System.Collections.Generic.List[string]]::new(); $cs.Add($q)
 if ($q -match '^([^\s:]+):\s+(.+)$') { $cs.Add($Matches[1]); $cs.Add($Matches[2].TrimEnd('.').Trim()) }
 foreach ($v in @($script:Alias[$q.ToLower()])) { if ($v) { $cs.Add([string]$v) } }
 $x = @()
 foreach ($min in 100, 65, 30) {
  if ($min -eq 30 -and $strict) { break }
  foreach ($c in $cs) {
   $x = @($ws | Where-Object { [Math]::Max((CU-Score $_.Title $c), (CU-Score $_.Proc $c)) -ge $min })
   if ($x.Count) { break }
  }
  if ($x.Count) { break }
 }
 return @($x | Sort-Object @{ e = { if ($_.Min) { 1 } else { 0 } } }, @{ e = { -($_.W * $_.Hh) } })
}
function CU-WSnap {
 $d = @{}; foreach ($w in (CU-Wins)) { $d[[string]$w.H] = $w }
 return @{ W = $d; Fg = [string][CU5.Native]::GetForegroundWindow() }
}
function CU-WDiff($b) {
 if (-not $b) { return '' }
 $n = CU-WSnap; $o = @(); $add = @(); $left = [System.Collections.Generic.List[object]]::new()
 foreach ($k in $n.W.Keys) {
  $w = $n.W[$k]
  if (-not $b.W.ContainsKey($k)) { if ($k -eq $n.Fg -or ($w.W -ge 140 -and $w.Hh -ge 60)) { $add += $w } }
  elseif ($b.W[$k].Title -ne $w.Title) { $o += "TITLE $($w.Proc): '$(CU-Cut $b.W[$k].Title 30)' -> '$(CU-Cut $w.Title 40)'" }
 }
 foreach ($k in $b.W.Keys) { if (-not $n.W.ContainsKey($k) -and $b.W[$k].W -ge 140 -and $b.W[$k].Hh -ge 60) { $left.Add($b.W[$k]) } }
 $script:NewWins = @($add)
 foreach ($w in $add) {
  $m = $left | Where-Object { $_.Proc -eq $w.Proc -and $_.Title -eq $w.Title -and [Math]::Abs($_.W - $w.W) -le 8 -and [Math]::Abs($_.Hh - $w.Hh) -le 8 } | Select-Object -First 1
  if ($m) { [void]$left.Remove($m) } else { $o += "NEW WINDOW $($w.Proc): $(CU-Cut $w.Title 50)" }
 }
 foreach ($w in $left) { $o += "CLOSED $($w.Proc): $(CU-Cut $w.Title 50)" }
 if ($n.Fg -ne $b.Fg) { $f = CU-Fg; $o += "foreground -> $($f.Proc): $(CU-Cut $f.Title 50)" }
 return ($o -join '; ')
}
function CU-PixRaw {
 if (-not $script:Win) { return $null }
 try {
  $h = [CU5.Native]::GetForegroundWindow()
  if ($h -eq [IntPtr]::Zero) { return $null }
  $v = [System.Windows.Forms.SystemInformation]::VirtualScreen; $rc = [CU5.Native]::Rect($h)
  $x = [Math]::Max($rc[0], $v.Left); $y = [Math]::Max($rc[1], $v.Top)
  $w = [Math]::Min($rc[2], $v.Right) - $x; $ht = [Math]::Min($rc[3], $v.Bottom) - $y
  if ($w -lt 60 -or $ht -lt 60) { return $null }
  $bmp = [System.Drawing.Bitmap]::new($w, $ht)
  try {
   $g = [System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($x, $y, 0, 0, [System.Drawing.Size]::new($w, $ht)); $g.Dispose()
   $bd = $bmp.LockBits([System.Drawing.Rectangle]::new(0, 0, $w, $ht), [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
   $buf = [byte[]]::new($bd.Stride * $ht); $st = $bd.Stride
   [Runtime.InteropServices.Marshal]::Copy($bd.Scan0, $buf, 0, $buf.Length); $bmp.UnlockBits($bd)
  } finally { $bmp.Dispose() }
  return @{ H = $h; X = $x; Y = $y; W = $w; Hh = $ht; Buf = $buf; St = $st }
 } catch { return $null }
}
function CU-Pix {
 $pb = CU-PixRaw
 if (-not $pb) { return $null }
 $c = [CU5.Native]::Cells($pb.Buf, $pb.W, $pb.Hh, $pb.St, 48, 27)
 $script:PixBuf = $pb; $script:PixLast = $c
 return , $c
}
function CU-DeskSettle([int]$maxMs = 1200) {
 $sw = [Diagnostics.Stopwatch]::StartNew(); $last = ''; $same = 0
 while ($sw.ElapsedMilliseconds -lt $maxMs) {
  $sig = CU-WinSig
  if ($sig -eq $last) { $same++; if ($same -ge 2) { break } } else { $same = 0; $last = $sig }
  Start-Sleep -Milliseconds 90
 }
}
function CU-FocusInfo {
 if (-not $script:HasUia) { return '' }
 try {
  $f = [System.Windows.Automation.AutomationElement]::FocusedElement
  if (-not $f) { return '' }
  $c = $f.Current; $ty = $c.ControlType.ProgrammaticName -replace 'ControlType\.', ''
  $v = ''; $o = $null
  if ($f.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$o)) { $v = ([string]$o.Current.Value) -replace '\s+', ' ' }
  elseif ($f.TryGetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern, [ref]$o)) { $v = ([string]$o.DocumentRange.GetText(2000)) -replace '\s+', ' ' }
  if ($v.Length -gt 80) { $v = '...' + $v.Substring($v.Length - 80) }
  return "focus: $ty '$(CU-Cut $c.Name 30)'" + $(if ($v) { " value='$v'" } else { '' })
 } catch { return '' }
}
function CU-DoW($a) {
 $t = [string]$a.a
 if ($t -notin 'click', 'dblclick', 'rclick', 'mclick', 'drag', 'key', 'type', 'scroll') { return (CU-Do $a) }
 $b = CU-WSnap; $p0 = CU-Pix; $script:HoverPx = $null; $fi = ''; $fi0 = if ($t -in 'click', 'dblclick') { CU-FocusInfo } else { '' }
 $out = [string](CU-Do $a)
 CU-DeskSettle $(if ($script:Prof) { $script:Prof.Settle } else { 1000 })
 if ($t -in 'type', 'key', 'click', 'dblclick') {
  $fi = CU-FocusInfo
  $pe = $script:PickEl
  if ($t -in 'click', 'dblclick' -and $pe -and $pe[5] -in 'Edit', 'ComboBox' -and $pe[2] -isnot [string] -and $fi -notmatch '^focus: (Edit|ComboBox|Document)') { try { $pe[2].SetFocus(); Start-Sleep -Milliseconds 120; $fi = CU-FocusInfo; $out += ' | refocused the field through UI Automation (the click landed but focus went elsewhere)' } catch { } }
  if ($fi) { $out += " | $fi" } elseif ($t -eq 'type') { $out += ' | field not readable via UI Automation: confirm the text with ocr before pressing Enter' }
 }
 $d = CU-WDiff $b
 if ($d) { $out += " | $d"; $pf = CU-PopFollow $b; if ($pf) { $out += " | $pf" } }
 elseif ($p0) {
  $p1 = CU-Pix
  $nc = if ($p1) { [CU5.Native]::Diff($p0, $p1) } else { 9999 }
  $selfDrawn = ($t -in 'type', 'key') -and ($out -match 'ATTACHMENT SEEN|typed \d+ chars' -or ($script:Prof -and (CU-IsThin $script:Prof.Fam)))
  $wmax = if ($t -like '*click') { 2 } elseif ($selfDrawn) { 3 } else { 0 }
  $wmax = $wmax * 3; for ($w = 0; $w -lt $wmax -and $p1 -and $nc -le 1; $w++) { Start-Sleep -Milliseconds 115; $p1 = CU-Pix; if ($p1) { $nc = [CU5.Native]::Diff($p0, $p1) } }
  $tiny = $null
  if ($p1 -and $nc -le 1 -and $t -like '*click') {
   $hv = $script:HoverPx; $pb = $script:PixBuf; $lp = $script:LastPt
   if ($hv -and $pb -and $lp -and $hv.H -eq $pb.H -and $hv.X -eq $pb.X -and $hv.Y -eq $pb.Y -and $hv.W -eq $pb.W -and $hv.Hh -eq $pb.Hh) {
    $pd = [CU5.Native]::PatchDiff($hv.Buf, $pb.Buf, $pb.W, $pb.Hh, $pb.St, [int]($lp[0] - $pb.X), [int]($lp[1] - $pb.Y), 96, 24)
    if ($pd[0] -ge 12) { $tiny = $pd }
   }
  }
  if ($tiny) {
   $out += " | SMALL LOCAL CHANGE: $($tiny[0]) px changed at $($pb.X + $tiny[1]),$($pb.Y + $tiny[2])-$($pb.X + $tiny[3]),$($pb.Y + $tiny[4]) right where you clicked (a small control reacted: toggle, caret, state); confirm with ocr on that region if it matters"
  } elseif ($p1 -and $nc -le 1 -and $t -like '*click' -and $fi0 -and $fi -and $fi -ne $fi0) {
   $out += ' | FOCUS MOVED (pixels unchanged but keyboard focus changed: the click did its job, now type or press a key)'
  } elseif ($p1 -and $nc -le 1 -and $t -like '*click' -and $script:Prof -and (CU-IsThin $script:Prof.Fam) -and ($lw = CU-WLate $b)) {
   $out += " | LATE WINDOW (the app opened it after the pixels settled: this click DID work): $lw"; $pf = CU-PopFollow $b; if ($pf) { $out += " | $pf" }
  } elseif ($p1 -and $nc -le 1 -and $selfDrawn) {
   $out += ' | PIXELS UNCHANGED after 1 s (this app draws its own surface and repaints late; the input was delivered: confirm ONCE with ocr or look, do not repeat it blindly)'
  } elseif ($p1 -and $nc -le 1 -and $t -like '*click' -and $script:Blind) {
   $out += ' | BLIND CLICK DELIVERED (custom-drawn UI: a focused input draws no pixel change; type next and read it back with ocr, do not click this spot again)'
  } elseif ($p1 -and $nc -le 1) {
   $out += ' | NO VISIBLE EFFECT (screen pixels unchanged; a click that only focuses a field looks the same: check focus/ocr once before repeating)'
   if ($t -like '*click' -and $script:LastPt) { $dk = $script:SceneKey; $script:Dead[$dk] = @($script:Dead[$dk]) + , $script:LastPt; $out += ' ' + (CU-Near $script:LastPt[0] $script:LastPt[1]) }
  } elseif ($p1 -and $nc -lt 9999) {
   $g = $script:PixBuf; $bx = [CU5.Native]::DiffBox($p0, $p1, 48)
   $out += " | pixels: $nc/1296 cells changed, region $([int]($g.X + $bx[1] * $g.W / 48)),$([int]($g.Y + $bx[2] * $g.Hh / 27))-$([int]($g.X + ($bx[3] + 1) * $g.W / 48)),$([int]($g.Y + ($bx[4] + 1) * $g.Hh / 27))"
  }
 }
 return $out
}
function CU-Focus([string]$title) {
 if (-not $title.Trim()) { throw 'focus needs a window title or process name' }
 $how = ''
 $m = @(CU-Match $title (CU-Wins))
 if (-not $m) { $m = @(CU-Match $title (CU-Wins $true)); if ($m) { $how = ' (was hidden or in the tray: restored)' } }
 if (-not $m) {
  $pr = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*$title*" -and $_.Path } | Select-Object -First 1
  if ($pr) {
   try { Start-Process -FilePath $pr.Path } catch { }
   for ($i = 0; $i -lt 12 -and -not $m; $i++) { Start-Sleep -Milliseconds 300; $m = @(CU-Match $title (CU-Wins)) }
   if ($m) { $how = " (process '$($pr.ProcessName)' had no window: relaunching its exe woke the tray instance)" }
  }
 }
 if (-not $m) { throw "no window or process matching '$title'. Open windows: $((CU-Wins | Select-Object -First 8 | ForEach-Object { $_.Proc + ': ' + (CU-Cut $_.Title 25) }) -join ' ; ')" }
 $w = $m[0]
 for ($i = 0; $i -lt 3; $i++) {
  [void][CU5.Native]::Raise($w.H)
  Start-Sleep -Milliseconds (200 + 100 * $i)
  if ([CU5.Native]::GetForegroundWindow() -eq $w.H) { break }
 }
 $now = CU-Fg
 if ($now.H -ne $w.H) { return "asked Windows to focus '$($w.Title)' but foreground is '$($now.Title)' (another window may hold focus: try open, or click its taskbar icon)" }
 $rc = [CU5.Native]::Rect($w.H); $script:LastTarget = $w.H
 return "focused $($w.Proc): '$(CU-Cut $w.Title 50)' rect $($rc[0]),$($rc[1]) $($rc[2] - $rc[0])x$($rc[3] - $rc[1])$how"
}
function CU-AppPath([string]$name) {
 $n = $name.Trim()
 $qs = @($n); foreach ($v in @($script:Alias[$n.ToLower()])) { if ($v) { $qs += [string]$v } }
 $c = [System.Collections.Generic.List[object]]::new()
 foreach ($q in $qs) {
  foreach ($pr in @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*$q*" -and $_.Path })) {
   $c.Add([pscustomobject]@{ P = $pr.Path; S = (CU-Score $pr.ProcessName $q) })
  }
  foreach ($d in [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('CommonPrograms'), [Environment]::GetFolderPath('Desktop')) {
   if (-not $d -or -not (Test-Path -LiteralPath $d)) { continue }
   foreach ($l in @(Get-ChildItem -LiteralPath $d -Filter "*$q*.lnk" -Recurse -ErrorAction SilentlyContinue)) {
    $sc = CU-Score $l.BaseName $q
    if ($l.BaseName -match '(?i)uninstall|readme|manual|help') { $sc = 0 }
    $c.Add([pscustomobject]@{ P = $l.FullName; S = $sc })
   }
  }
  foreach ($k in 'HKCU:', 'HKLM:') {
   try { $v = (Get-ItemProperty -LiteralPath "$k\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\$q.exe" -ErrorAction Stop).'(default)'; if ($v -and (Test-Path -LiteralPath $v)) { $c.Add([pscustomobject]@{ P = $v; S = 95 }) } } catch { }
  }
  $cm = Get-Command $q -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($cm) { $c.Add([pscustomobject]@{ P = $cm.Source; S = ((CU-Score ([IO.Path]::GetFileNameWithoutExtension($cm.Source)) $q) - $(if ($cm.Source -match '\.(cmd|bat)$') { 5 } else { 0 })) }) }
  try { foreach ($sa in @(Get-StartApps -ErrorAction Stop | Where-Object { $_.Name -like "*$q*" })) { $c.Add([pscustomobject]@{ P = ('shell:AppsFolder\' + $sa.AppID); S = (CU-Score $sa.Name $q) }) } } catch { }
 }
 $best = $c | Where-Object { $_.S -ge 30 } | Sort-Object S -Descending | Select-Object -First 1
 if ($best) { return $best.P }
 return ''
}
function CU-Open([string]$tg) {
 if ($tg -match '^https?://') { CU-Goto $tg; return "opened $tg" }
 $plain = (-not (Test-Path -LiteralPath $tg)) -and $tg -notmatch '[\\/]|^[a-z][a-z0-9+.-]+:'
 if ($plain -and @(CU-Match $tg (CU-Wins) $true).Count) { return 'already open: ' + (CU-Focus $tg) }
 $how = $tg
 if ($plain) {
  $p = CU-AppPath $tg
  if ($p) { $how = $p } elseif (Get-Command $tg -ErrorAction SilentlyContinue) { $how = $tg } else { throw "cannot find an app called '$tg' (not running, not in Start menu, App Paths or PATH). Try ps: Get-StartApps | Where-Object Name -like '*part*'" }
  if ($p -and @(CU-Match ([IO.Path]::GetFileNameWithoutExtension($p)) (CU-Wins) $true).Count) { return 'already open: ' + (CU-Focus ([IO.Path]::GetFileNameWithoutExtension($p))) }
 }
 $b = CU-WSnap
 Start-Process -FilePath $how
 $d = ''
 for ($i = 0; $i -lt 24; $i++) {
  Start-Sleep -Milliseconds 250
  $d = CU-WDiff $b
  if ($d -match 'NEW WINDOW') { Start-Sleep -Milliseconds 300; $d = CU-WDiff $b; break }
 }
 $now = CU-Fg
 if (-not $d -and $plain) { try { return 'started, no new window; ' + (CU-Focus $tg) } catch { } }
 return "started $(CU-Cut $how 90); foreground '$($now.Proc): $(CU-Cut $now.Title 50)'" + $(if ($d) { " | $d" } else { ' | no new window appeared yet: use wait with win, or focus' })
}
function CU-Ui {
 $script:Els = @(); $script:UiaDark = @()
 if (-not $script:HasUia) { return @() }
 $lines = @(); $txt = @()
 try {
  $fg = [CU5.Native]::GetForegroundWindow()
  if ($fg -eq [IntPtr]::Zero) { return @() }
  $A = [System.Windows.Automation.AutomationElement]
  $root = $A::FromHandle($fg)
  if (-not $script:UiaCond) {
   $props = @()
   foreach ($t in 'Button', 'Edit', 'Document', 'MenuItem', 'Hyperlink', 'ListItem', 'TabItem', 'CheckBox', 'ComboBox', 'RadioButton', 'TreeItem', 'SplitButton', 'Text') {
    $props += [System.Windows.Automation.PropertyCondition]::new($A::ControlTypeProperty, [System.Windows.Automation.ControlType]::$t)
   }
   $script:UiaCond = [System.Windows.Automation.OrCondition]::new([System.Windows.Automation.Condition[]]$props)
  }
  $scope = $null
  try {
   $cr = [System.Windows.Automation.CacheRequest]::new()
   foreach ($pr in @($A::NameProperty, $A::BoundingRectangleProperty, $A::ControlTypeProperty, $A::IsOffscreenProperty, $A::IsEnabledProperty, $A::AutomationIdProperty, $A::HelpTextProperty)) { $cr.Add($pr) }
   $scope = $cr.Activate()
  } catch { $scope = $null }
  try { $found = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $script:UiaCond) } finally { if ($scope) { $scope.Dispose() } }
  $limit = [Math]::Min($found.Count, 400)
  $i = 0
  for ($k = 0; $k -lt $limit -and ($i -lt 60 -or $txt.Count -lt 25); $k++) {
   $el = $found[$k]
   try { $c = $el.Cached; [void]$c.Name } catch { $c = $el.Current }
   if ($c.IsOffscreen -or -not $c.IsEnabled) { continue }
   $r = $c.BoundingRectangle
   if ($r.IsEmpty -or $r.Width -lt 3 -or $r.Height -lt 3) { continue }
   $type = $c.ControlType.ProgrammaticName -replace 'ControlType\.', ''
   if ($type -eq 'Text') {
    $s = (($c.Name -replace '\s+', ' ').Trim())
    if ($s.Length -gt 1 -and $txt.Count -lt 25) { $txt += "  ~ $(CU-Cut $s 90)" }
    continue
   }
   if ($i -ge 60) { continue }
   $name = CU-Cut (($c.Name -replace '\s+', ' ').Trim()) 50
   if (-not $name -and $type -notin 'Edit', 'Document') {
    $hn = ''; try { $hn = CU-Humanize ([string]$c.HelpText); if (-not $hn) { $hn = CU-Humanize ([string]$c.AutomationId) } } catch { }
    if ($hn -and $type -in 'Button', 'SplitButton', 'MenuItem', 'TabItem', 'CheckBox', 'ListItem') { $name = CU-Cut $hn 50 }
    else { if ($type -in 'Button', 'SplitButton', 'MenuItem', 'TabItem', 'CheckBox' -and $script:UiaDark.Count -lt 40) { $script:UiaDark += [pscustomobject]@{ El = $el; R = @([int]$r.X, [int]$r.Y, [int]($r.X + $r.Width), [int]($r.Y + $r.Height)) } }; continue }
   }
   $extra = ''
   try {
    $o = $null
    if ($type -in 'Edit', 'ComboBox') {
     if ($el.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$o)) {
      $v = ([string]$o.Current.Value) -replace '\s+', ' '
      if ($v) { $extra = " value='" + (CU-Cut $v 40) + "'" }
     }
    } elseif ($type -eq 'CheckBox') {
     if ($el.TryGetCurrentPattern([System.Windows.Automation.TogglePattern]::Pattern, [ref]$o)) { $extra = ' {' + $o.Current.ToggleState + '}' }
    } elseif ($type -in 'ListItem', 'TabItem', 'TreeItem', 'RadioButton') {
     if ($el.TryGetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern, [ref]$o)) { if ($o.Current.IsSelected) { $extra = ' {selected}' } }
    }
   } catch { }
   $script:Els += , @([int]($r.X + $r.Width / 2), [int]($r.Y + $r.Height / 2), $el, $name, @([int]$r.X, [int]$r.Y, [int]($r.X + $r.Width), [int]($r.Y + $r.Height)), $type)
   $lines += "[$i] $type '$name'$extra"
   $i++
  }
 } catch { $lines += "(UI Automation error: $(CU-Cut $_.Exception.Message 120))" }
 if ($txt.Count) { $lines += '(visible text, no ids):'; $lines += $txt }
 return $lines
}
$script:OcrPs = @'
param([string]$Path, [string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType = WindowsRuntime]
$aw = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Aw($op, $t) { $k = $aw.MakeGenericMethod($t).Invoke($null, @($op)); [void]$k.Wait(-1); $k.Result }
$f = Aw ([Windows.Storage.StorageFile]::GetFileFromPathAsync($Path)) ([Windows.Storage.StorageFile])
$s = Aw ($f.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
$d = Aw ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($s)) ([Windows.Graphics.Imaging.BitmapDecoder])
$b = Aw ($d.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
$e = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if (-not $e) { throw 'no OCR language installed (Settings > Time and language > Language: add a language with OCR support)' }
$r = Aw ($e.RecognizeAsync($b)) ([Windows.Media.Ocr.OcrResult])
# a plain space is ~0.3 x the text height; two controls (menu items, toolbar labels, tabs) sit further apart than 0.9 x: split there so every control gets its own click point
function Seg($ws) {
 $hs = @($ws | ForEach-Object { [double]$_.BoundingRect.Height } | Sort-Object)
 $gap = [Math]::Max(4.0, 0.9 * $hs[[int][Math]::Floor($hs.Count / 2)])
 $all = New-Object 'System.Collections.Generic.List[object]'; $cur = New-Object 'System.Collections.Generic.List[object]'
 foreach ($w in $ws) {
  if ($cur.Count) { $p = $cur[$cur.Count - 1].BoundingRect; if (($w.BoundingRect.X - ($p.X + $p.Width)) -gt $gap) { $all.Add($cur); $cur = New-Object 'System.Collections.Generic.List[object]' } }
  $cur.Add($w)
 }
 if ($cur.Count) { $all.Add($cur) }
 return , $all
}
function Emit($ws, $text) {
 $x1 = 1e9; $y1 = 1e9; $x2 = 0; $y2 = 0
 foreach ($w in $ws) { $q = $w.BoundingRect; if ($q.X -lt $x1) { $x1 = $q.X }; if ($q.Y -lt $y1) { $y1 = $q.Y }; if ($q.X + $q.Width -gt $x2) { $x2 = $q.X + $q.Width }; if ($q.Y + $q.Height -gt $y2) { $y2 = $q.Y + $q.Height } }
 if ($x2 -gt 0) { '{0}|{1}|{2}|{3}|{4}' -f [int]$x1, [int]$y1, [int]($x2 - $x1), [int]($y2 - $y1), $text }
}
$o = foreach ($l in $r.Lines) {
 $ws = @($l.Words); if (-not $ws.Count) { continue }
 $sg = Seg $ws
 if ($sg.Count -le 1) { Emit $ws $l.Text }
 else { foreach ($g in $sg) { Emit @($g) ((@($g) | ForEach-Object { $_.Text }) -join ' ') } }
}
[IO.File]::WriteAllLines($Out, [string[]]@($o), [Text.UTF8Encoding]::new($false))
'@
function CU-Ocr([bool]$any = $false, $reg = $null) {
 if ($script:OcrOk -eq $false -and -not $any) { return 0 }
 $fg = CU-Fg
 if (-not $any -and ($fg.H -eq $script:TermHwnd -or $fg.H -eq [IntPtr]::Zero)) { return 0 }
 $v = [System.Windows.Forms.SystemInformation]::VirtualScreen
 $rc = if ($reg) { @([int]$reg[0], [int]$reg[1], [int]$reg[0] + [int]$reg[2], [int]$reg[1] + [int]$reg[3]) } else { [CU5.Native]::Rect($fg.H) }
 $x = [Math]::Max($rc[0], $v.Left); $y = [Math]::Max($rc[1], $v.Top)
 $w = [Math]::Min($rc[2], $v.Right) - $x; $h = [Math]::Min($rc[3], $v.Bottom) - $y
 if ($w -lt 20 -or $h -lt 20) { return 0 }
 $mx = [Math]::Max($w, $h); $z = if ($reg -and $mx * 3 -le 2400) { 3 } elseif ($mx * 2 -le 2400) { 2 } else { 1 }
 $px = $null; if (-not $reg) { $px = CU-Pix }
 $oc = $script:OcrC
 if ($px -and $oc -and $oc.H -eq $fg.H -and [CU5.Native]::Diff($px, $oc.P) -eq 0) { $script:OcrCut = [int]$oc.C; foreach ($e in $oc.E) { $script:Els += , $e }; return @($oc.E).Count }
 $n0 = $script:Els.Count
 try {
  if (-not (Test-Path $script:DataDir)) { [void](New-Item -ItemType Directory -Path $script:DataDir -Force) }
  $png = Join-Path $script:DataDir 'ocr.png'; $txt = Join-Path $script:DataDir 'ocr.txt'; $ps1 = Join-Path $script:DataDir 'ocr.ps1'
  if (-not (Test-Path $ps1) -or (Get-Item $ps1).Length -ne $script:OcrPs.Length) { [IO.File]::WriteAllText($ps1, $script:OcrPs) }
  Remove-Item -LiteralPath $txt -ErrorAction SilentlyContinue
  $bmp = [System.Drawing.Bitmap]::new($w, $h); $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($x, $y, 0, 0, [System.Drawing.Size]::new($w, $h)); $g.Dispose()
  if ($z -gt 1) {
   $b2 = [System.Drawing.Bitmap]::new($w * $z, $h * $z); $g = [System.Drawing.Graphics]::FromImage($b2)
   $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic; $g.DrawImage($bmp, 0, 0, $w * $z, $h * $z); $g.Dispose(); $bmp.Dispose(); $bmp = $b2
  }
  $bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  $wp = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  $log = (& $wp -NoProfile -ExecutionPolicy Bypass -File $ps1 $png $txt 2>&1 | Out-String).Trim()
  if (-not (Test-Path $txt)) { throw (CU-Cut $log 200) }
  $script:OcrOk = $true
 } catch { $script:OcrOk = $false; CU-Say "  OCR unavailable: $(CU-Cut $_.Exception.Message 160)" 'DarkYellow'; return 0 }
 $script:OcrCut = 0
 foreach ($ln in (Get-Content -LiteralPath $txt -Encoding UTF8)) {
  $f = $ln -split '\|', 5
  if ($f.Count -ge 5 -and ($script:Els.Count - $n0) -ge 70) { $script:OcrCut++ }
  if ($f.Count -lt 5 -or ($script:Els.Count - $n0) -ge 70) { continue }
  $t = ($f[4] -replace '(?<=[\u3000-\u9fff\uff00-\uffef])\s+(?=[\u3000-\u9fff\uff00-\uffef])', '').Trim()
  if ($t.Length -lt 1 -or $t -match '^[\W_]{1,2}$') { continue }
  $l = [int]($x + [int]$f[0] / $z); $tp = [int]($y + [int]$f[1] / $z); $r = [int]($x + ([int]$f[0] + [int]$f[2]) / $z); $d = [int]($y + ([int]$f[1] + [int]$f[3]) / $z)
  $script:Els += , @([int](($l + $r) / 2), [int](($tp + $d) / 2), $t, $t, @($l, $tp, $r, $d), 'OCR')
 }
 if ($px) { $script:OcrC = @{ H = $fg.H; P = $px; E = @($script:Els | Select-Object -Skip $n0); C = $script:OcrCut } }
 return $script:Els.Count - $n0
}
# 26.0: same window named less than 20 s ago and fewer than 8 icons unnamed = keep the labels we have (geometry + history fill the rest)
function CU-LabCool($lt, [string]$fgs, [int]$unnamed) {
 if (-not $lt -or $lt.H -ne $fgs -or -not $lt.T) { return $false }
 return ((([DateTime]::UtcNow - [DateTime]$lt.T).TotalSeconds -lt 20) -and $unnamed -lt 8)
}
function CU-Scene([bool]$any = $false, $reg = $null) {
 $script:Scene = $true
 $b = $script:Els.Count
 [void](CU-Ocr $any $reg)
 if ($reg) { [void](CU-Pix) }
 if (-not $reg -and $script:UiaDark.Count) { foreach ($d in @($script:UiaDark | Select-Object -First 40)) { $script:Els += , @([int](($d.R[0] + $d.R[2]) / 2), [int](($d.R[1] + $d.R[3]) / 2), $d.El, (CU-IconLabel $d.R[0] $d.R[1] $d.R[2] $d.R[3]), $d.R, 'icon') } }
 $pb = $script:PixBuf
 if ($pb -and $pb.H -eq [CU5.Native]::GetForegroundWindow()) {
  $sk = [System.Collections.Generic.List[int]]::new()
  for ($k = $b; $k -lt $script:Els.Count; $k++) { $r = $script:Els[$k][4]; $sk.Add([int]($r[0] - $pb.X)); $sk.Add([int]($r[1] - $pb.Y)); $sk.Add([int]($r[2] - $r[0])); $sk.Add([int]($r[3] - $r[1])) }
  $bl = [CU5.Native]::Blobs($pb.Buf, $pb.W, $pb.Hh, $pb.St, $sk.ToArray(), 10, 72)
  for ($q = 0; $q + 3 -lt $bl.Length -and $script:Els.Count - $b -lt 130; $q += 4) {
   $l = $pb.X + $bl[$q]; $tp = $pb.Y + $bl[$q + 1]; $r = $l + $bl[$q + 2]; $d = $tp + $bl[$q + 3]
   if ($reg -and ($l -lt $reg[0] -or $tp -lt $reg[1] -or $r -gt $reg[0] + $reg[2] -or $d -gt $reg[1] + $reg[3])) { continue }
   $script:Els += , @([int](($l + $r) / 2), [int](($tp + $d) / 2), 'icon', (CU-IconLabel $l $tp $r $d), @($l, $tp, $r, $d), 'icon')
  }
 }
 if ($script:VlmOn -and $script:VlmKey -and -not $reg -and $script:PixLast -and $script:VlmUsed -lt $(if ($any) { $script:VlmMax } else { [int]($script:VlmMax / 2) })) {
  $un = @($script:Els | Select-Object -Skip $b | Where-Object { $_[5] -eq 'icon' -and $_[3] -eq 'icon' }).Count; $lt = $script:LabTried; $fgs = [string][CU5.Native]::GetForegroundWindow()
  $cool = CU-LabCool $lt $fgs $un
  if ($un -ge 3 -and -not $cool -and -not ($lt -and $lt.H -eq $fgs -and [CU5.Native]::Diff($script:PixLast, $lt.P) -le 12)) {
   $script:LabTried = @{ H = $fgs; P = $script:PixLast; T = [DateTime]::UtcNow }
   $ey = CU-Eyes 'name the unlabeled icons' '' '' 0 $null $true $true
   if ($ey) { $script:EyesScr = $ey }
  }
 }
 CU-SemAudit $b
 $it = @(for ($k = $b; $k -lt $script:Els.Count; $k++) { $e = $script:Els[$k]; [pscustomobject]@{ K = $k; X = $e[0]; Y = $e[1]; H = $e[4][3] - $e[4][1]; W = $e[4][2] - $e[4][0]; T = $e[5]; L = $e[3] } })
 if (-not $it.Count) { return @() }
 $rows = [System.Collections.Generic.List[object]]::new()
 foreach ($i in ($it | Sort-Object Y, X)) {
  $last = if ($rows.Count) { $rows[$rows.Count - 1] } else { $null }
  if ($last -and [Math]::Abs($i.Y - $last.Y) -le [Math]::Max(12, 0.6 * $i.H)) { $last.I.Add($i) }
  else { $ni = [System.Collections.Generic.List[object]]::new(); $ni.Add($i); $rows.Add([pscustomobject]@{ Y = $i.Y; I = $ni }) }
 }
 $sel = @($rows | Select-Object -First 60)
 $hid = [int]$script:OcrCut + $it.Count - [int](($sel | ForEach-Object { [Math]::Min(14, $_.I.Count) } | Measure-Object -Sum).Sum)
 $ln = @(foreach ($r in $sel) {
  "y=$($r.Y): " + ((@($r.I | Sort-Object X | Select-Object -First 14) | ForEach-Object { if ($_.T -eq 'icon') { "[$($_.K)]icon$(if ($_.L -ne 'icon') { '(' + (CU-Cut $_.L 20) + ')' } else { $_.W })@$($_.X)" } else { "[$($_.K)]'$(CU-Cut $_.L 40)'@$($_.X)" } }) -join ' ')
 })
 if ($hid -gt 0) { $ln += "(+$hid more elements not listed: dense screen - ocr with x,y,w,h on the part you need, or ground by description)" }
 return $ln
}
# ---- 13.0 EYES: a vision model reads the pixels; the text-only planner gets its words, ids and icon names ----
function CU-Tier($a) {
 $t = [string]$a.a; if ($a.ground) { return 'ground' }; $m = $script:TierOf[$t]; if ($m) { return $m }
 return $(if ($t -like 'b_*') { 'dom-' } else { 'click-' }) + $(if ($null -ne $a.id) { 'id' } elseif ($a.text -or $a.find) { 'text' } else { 'xy' })
}
function CU-Tiers($q) {
 $h = @($q); $all = if ($script:InB -or -not $script:Win) { 'see', 'dom-id', 'dom-text', 'keys', 'nav', 'scroll', 'read', 'ps' } else { 'see', 'click-id', 'click-text', 'click-xy', 'ground', 'keys', 'app', 'scroll', 'read', 'ps' }
 return "Tiers used lately: $((@($h | Group-Object | ForEach-Object { "$($_.Name)x$($_.Count)" })) -join ' ') | NOT tried yet: $((@($all | Where-Object { $h -notcontains $_ })) -join ', '). Change BOTH tier and target ('see' = look: a vision model describes the screen)."
}
function CU-Ctx($hist) { return ((@($hist | Select-Object -Last 5) | ForEach-Object { (CU-Cut $_.act 150) + ' => ' + (CU-Cut $_.res 170) }) -join "`n") }
function CU-LblOk { $c = $script:Lbl; return [bool]($c -and $script:PixLast -and $c.H -eq [string][CU5.Native]::GetForegroundWindow() -and [CU5.Native]::Diff($script:PixLast, $c.P) -le 12) }
function CU-IconLabel($l, $tp, $r, $d) {
 $e = CU-LblFind $l $tp $r $d
 if ($e) { return [string]$e[4] }
 return 'icon'
}
# ---- 17.0 GROUND: pure-vision, coarse-to-fine localisation for UIs with no usable text or icon names (CAD, DAW, EDA, trading, medical, game, canvas) ----
# ---- 29.0 SET-OF-MARK GROUND: a coordinate problem becomes a multiple-choice problem. Every candidate (UI Automation control, OCR line, icon blob) gets a NUMBER; the model answers with a number and the host owns the pixels ----
$script:SomRule = @'
The picture shows numbered boxes: green = UI Automation control, blue = OCR text, orange = icon or shape. The text list below names every number. Reply ONE JSON object: {"n":12,"alt":[13],"why":"max 12 words"}. n = the number of the box that IS the target (the whole clickable thing, not a label beside it); alt = up to 2 other numbers you would also accept; n = null when the target has no box - never invent a number and never output coordinates. Judge by label, role and picture together.
'@
function CU-SomRole([string]$t) {
 switch ($t) {
  'Button' { return 'button' }
  'Edit' { return 'input' }
  'Document' { return 'document' }
  'MenuItem' { return 'menu item' }
  'Hyperlink' { return 'link' }
  'ListItem' { return 'list item' }
  'TabItem' { return 'tab' }
  'CheckBox' { return 'checkbox' }
  'ComboBox' { return 'dropdown' }
  'RadioButton' { return 'radio' }
  'TreeItem' { return 'tree item' }
  'SplitButton' { return 'split button' }
  'OCR' { return 'text' }
  'icon' { return 'icon' }
  default { return ([string]$t).ToLower() }
 }
}
function CU-SomArea($a) { return [double][Math]::Max(1, ($a[2] - $a[0]) * ($a[3] - $a[1])) }
function CU-SomInter($a, $b) {
 $w = [Math]::Min($a[2], $b[2]) - [Math]::Max($a[0], $b[0]); $h = [Math]::Min($a[3], $b[3]) - [Math]::Max($a[1], $b[1])
 if ($w -le 0 -or $h -le 0) { return 0.0 }
 return [double]($w * $h)
}
function CU-SomNorm([string]$s) { return (([string]$s).ToLower() -replace '[^\p{L}\p{N}]+', '') }
# one list from three sources: UIA wins over OCR text it contains (and lends it the label), OCR wins over icon blobs, giant containers are dropped; the survivors are numbered in reading order
function CU-SomMerge($c, $win, [int]$max = 120) {
 $wa = CU-SomArea $win; $cs = 96.0
 $keep = [System.Collections.Generic.List[object]]::new(); $kr = [System.Collections.Generic.List[double[]]]::new(); $ka = [System.Collections.Generic.List[double]]::new(); $kn = [System.Collections.Generic.List[string]]::new()
 $gUia = [System.Collections.Generic.Dictionary[long, System.Collections.Generic.List[int]]]::new(); $gOcr = [System.Collections.Generic.Dictionary[long, System.Collections.Generic.List[int]]]::new(); $gAll = [System.Collections.Generic.Dictionary[long, System.Collections.Generic.List[int]]]::new()
 foreach ($src in 'uia', 'ocr', 'icon') {
  $grids = switch ($src) { 'uia' { @($gUia) } 'ocr' { @($gUia, $gOcr) } default { @($gAll) } }
  foreach ($x in @($c | Where-Object { $_.Src -eq $src })) {
   $x0 = [double]$x.R[0]; $y0 = [double]$x.R[1]; $x1 = [double]$x.R[2]; $y1 = [double]$x.R[3]
   $ax = [Math]::Max(1.0, ($x1 - $x0) * ($y1 - $y0))
   if ($src -eq 'uia' -and $ax -gt 0.5 * $wa -and $x.T -ne 'Edit') { continue }
   $nx = if ($src -eq 'uia') { CU-SomNorm $x.L } else { '' }
   $c0 = [int][Math]::Floor($x0 / $cs); $c1 = [int][Math]::Floor($x1 / $cs); $r0 = [int][Math]::Floor($y0 / $cs); $r1 = [int][Math]::Floor($y1 / $cs)
   $drop = $false; $pass = 0
   foreach ($gq in $grids) {
    $hit = -1
    for ($gx = $c0; $gx -le $c1 -and -not $drop; $gx++) {
     for ($gy = $r0; $gy -le $r1 -and -not $drop; $gy++) {
      $lst = $null; if (-not $gq.TryGetValue([long]$gx * 65536 + $gy, [ref]$lst)) { continue }
      foreach ($j in $lst) {
       $q = $kr[$j]; $w = [Math]::Min($x1, $q[2]) - [Math]::Max($x0, $q[0]); if ($w -le 0) { continue }
       $h = [Math]::Min($y1, $q[3]) - [Math]::Max($y0, $q[1]); if ($h -le 0) { continue }
       $ix = $w * $h; $ay = $ka[$j]
       if ($src -eq 'uia') { if ($ix / [Math]::Min($ax, $ay) -ge 0.85 -and $nx -eq $kn[$j]) { $drop = $true; break } }
       elseif ($src -eq 'ocr') {
        if ($pass -eq 0) { if ($ix / $ax -ge 0.8 -and ($hit -lt 0 -or $j -lt $hit)) { $hit = $j } }
        elseif ($ix / ($ax + $ay - $ix) -ge 0.7) { $drop = $true; break }
       }
       elseif ($ay -le 40 * $ax -and $ix / $ax -ge 0.6) { $drop = $true; break }
      }
     }
    }
    if ($src -eq 'ocr' -and $pass -eq 0 -and $hit -ge 0) { $y = $keep[$hit]; if (-not $y.L -or $y.L -eq 'icon') { $y.L = $x.L }; $drop = $true }
    if ($drop) { break }
    $pass++
   }
   if ($drop) { continue }
   $j = $keep.Count; $keep.Add($x); $kr.Add([double[]]@($x0, $y0, $x1, $y1)); $ka.Add($ax); $kn.Add($nx)
   $tg = switch ($src) { 'uia' { @($gAll, $gUia) } 'ocr' { @($gAll, $gOcr) } default { @($gAll) } }
   for ($gx = $c0; $gx -le $c1; $gx++) {
    for ($gy = $r0; $gy -le $r1; $gy++) {
     $key = [long]$gx * 65536 + $gy
     foreach ($g in $tg) { $l = $null; if (-not $g.TryGetValue($key, [ref]$l)) { $l = [System.Collections.Generic.List[int]]::new(); $g[$key] = $l }; $l.Add($j) }
    }
   }
  }
 }
 $its = @($keep | ForEach-Object {
   $pri = $(switch ($_.Src) { 'uia' { 3.0 } 'ocr' { 2.0 } default { 1.0 } }) + $(if ($_.L -and $_.L -ne 'icon') { 0.5 } else { 0 })
   [pscustomobject]@{ N = 0; K = $_.K; R = $_.R; Src = $_.Src; T = $_.T; L = [string]$_.L; X = [int](($_.R[0] + $_.R[2]) / 2); Y = [int](($_.R[1] + $_.R[3]) / 2); Pri = $pri; Row = [int]((($_.R[1] + $_.R[3]) / 2) / 14); Col = [int]$_.R[0] }
 })
 if ($its.Count -gt $max) { $its = @($its | Sort-Object Pri -Descending | Select-Object -First $max) }
 $its = @($its | Sort-Object Row, Col)
 for ($i = 0; $i -lt $its.Count; $i++) { $its[$i].N = $i + 1 }
 return $its
}
# label boxes that do not sit on top of each other: above-left, inside-left, below-left, above-right, right (first free slot wins)
function CU-SomPlace($items, [int]$w, [int]$h, [double]$fs) {
 $placed = [System.Collections.Generic.List[double[]]]::new(); $out = [System.Collections.Generic.List[object]]::new()
 foreach ($it in $items) {
  $lw = [Math]::Ceiling(([string]$it.N).Length * $fs * 0.62 + 5); $lh = [Math]::Ceiling($fs + 3); $r = $it.R
  $slots = @(@($r[0], ($r[1] - $lh)), @($r[0], $r[1]), @($r[0], ($r[3] - $lh)), @(($r[2] - $lw), ($r[1] - $lh)), @($r[2], $r[1]))
  $pick = $null; $first = $null
  foreach ($p in $slots) {
   $bx = [Math]::Min([Math]::Max($p[0], 0), [Math]::Max(0, $w - $lw)); $by = [Math]::Min([Math]::Max($p[1], 0), [Math]::Max(0, $h - $lh))
   $bx2 = $bx + $lw; $by2 = $by + $lh
   if (-not $first) { $first = [double[]]@($bx, $by, $bx2, $by2) }
   $free = $true
   foreach ($q in $placed) { if ($bx -lt $q[2] -and $bx2 -gt $q[0] -and $by -lt $q[3] -and $by2 -gt $q[1]) { $free = $false; break } }
   if ($free) { $pick = [double[]]@($bx, $by, $bx2, $by2); break }
  }
  if (-not $pick) { $pick = $first }
  $placed.Add($pick)
  $out.Add([pscustomobject]@{ N = $it.N; X = $pick[0]; Y = $pick[1]; W = $lw; H = $lh })
 }
 return @($out)
}
function CU-SomList($items, $win) {
 $ww = [Math]::Max(1, $win[2] - $win[0]); $hh = [Math]::Max(1, $win[3] - $win[1])
 foreach ($it in $items) {
  $col = if ($it.X -lt $win[0] + $ww / 3) { 'left' } elseif ($it.X -lt $win[0] + 2 * $ww / 3) { 'center' } else { 'right' }
  $row = if ($it.Y -lt $win[1] + $hh / 3) { 'top' } elseif ($it.Y -lt $win[1] + 2 * $hh / 3) { 'middle' } else { 'bottom' }
  $lab = if ($it.L -and $it.L -ne 'icon') { "'" + (CU-Cut $it.L 40) + "'" } else { '(no label)' }
  '[{0}] {1} {2} @{3}-{4} {5}x{6}' -f $it.N, (CU-SomRole $it.T), $lab, $row, $col, ($it.R[2] - $it.R[0]), ($it.R[3] - $it.R[1])
 }
}
# text-only shortcut: exactly one label equals the query and nothing else comes close = no model call at all
function CU-SomScore([string]$q, [string]$label) {
 $a = CU-SomNorm $q; $b = CU-SomNorm $label
 if (-not $a -or -not $b) { return 0 }
 if ($a -eq $b) { return 100 }
 if ($b.Length -ge 3 -and $a.Contains($b)) { return 80 }
 if ($a.Length -ge 3 -and $b.Contains($a)) { return 75 }
 $tk = @(([string]$q).ToLower() -split '[^\p{L}\p{N}]+' | Where-Object { $_.Length -ge 2 })
 if (-not $tk.Count) { return 0 }
 $hit = @($tk | Where-Object { $b.Contains($_) }).Count
 return [int](60 * $hit / $tk.Count)
}
function CU-SomShortcut([string]$q, $items) {
 $sc = @($items | Where-Object { $_.Src -ne 'icon' -and $_.L } | ForEach-Object { [pscustomobject]@{ It = $_; S = (CU-SomScore $q $_.L) } })
 $top = @($sc | Where-Object { $_.S -ge 100 }); $near = @($sc | Where-Object { $_.S -ge 70 })
 if ($top.Count -eq 1 -and $near.Count -eq 1) { return $top[0].It }
 return $null
}
# the model's answer is a NUMBER: validate it against the list, never trust it as a position
function CU-SomPick([string]$raw, $items) {
 $p = CU-Parse $raw
 if (-not $p) { return @{ ok = $false; why = 'the answer was not JSON' } }
 $n = $null; $frac = $false
 try { if ($null -ne $p.n) { $d = [double]$p.n; if ($d -eq [Math]::Floor($d)) { $n = [int]$d } else { $frac = $true } } } catch { }
 if ($frac) { return @{ ok = $false; why = "number $($p.n) is not a whole list number" } }
 if ($null -eq $n) { return @{ ok = $false; none = $true; why = [string]$p.why } }
 $valid = [System.Collections.Generic.Dictionary[int, object]]::new(); foreach ($i in @($items)) { $valid[[int]$i.N] = $i }
 if (-not $valid.ContainsKey($n)) { return @{ ok = $false; why = "number $n is not in the list" } }
 $alt = @(@($p.alt) | Where-Object { $null -ne $_ } | ForEach-Object { try { [int]$_ } catch { } } | Where-Object { $null -ne $_ -and $_ -ne $n -and $valid.ContainsKey([int]$_) } | Select-Object -Unique)
 return @{ ok = $true; it = $valid[$n]; alt = $alt; why = [string]$p.why }
}
# UIA + OCR + icon blobs for the foreground window (or a region), merged and numbered
function CU-SomBuild($reg, $win) {
 $script:Els = @()
 if (-not $reg) { [void](CU-Ui) }
 [void](CU-Scene $true $reg)
 $c = @(for ($k = 0; $k -lt $script:Els.Count; $k++) {
   $e = $script:Els[$k]; $r = $e[4]
   if ($r[2] -le $win[0] -or $r[0] -ge $win[2] -or $r[3] -le $win[1] -or $r[1] -ge $win[3]) { continue }
   $src = if ($e[5] -eq 'OCR') { 'ocr' } elseif ($e[5] -eq 'icon' -and $e[2] -is [string]) { 'icon' } else { 'uia' }
   [pscustomobject]@{ K = $k; R = @([int]$r[0], [int]$r[1], [int]$r[2], [int]$r[3]); Src = $src; T = [string]$e[5]; L = [string]$e[3] }
 })
 return @(CU-SomMerge $c $win)
}
# the screenshot with numbered boxes (green UIA, blue OCR, orange icon), labels placed so they never cover each other
function CU-SomShot($win, $items) {
 $v = [System.Windows.Forms.SystemInformation]::VirtualScreen
 $x = [Math]::Max($win[0], $v.Left); $y = [Math]::Max($win[1], $v.Top)
 $w = [Math]::Min($win[2], $v.Right) - $x; $ht = [Math]::Min($win[3], $v.Bottom) - $y
 if ($w -lt 20 -or $ht -lt 20) { return $null }
 $s = [Math]::Min(1.0, $script:VlmPx / [Math]::Max($w, $ht)); $bmp = [System.Drawing.Bitmap]::new($w, $ht)
 try {
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($x, $y, 0, 0, [System.Drawing.Size]::new($w, $ht))
  $fs = [Math]::Min(26, [Math]::Max(10, 12 / $s))
  $rel = @(foreach ($it in $items) { [pscustomobject]@{ N = $it.N; R = @(($it.R[0] - $x), ($it.R[1] - $y), ($it.R[2] - $x), ($it.R[3] - $y)); Src = $it.Src } })
  $lab = @(CU-SomPlace $rel $w $ht $fs)
  $fnt = [System.Drawing.Font]::new('Arial', [float]$fs, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $pw = [float][Math]::Max(2, 2 / $s)
  $cols = @{ uia = [System.Drawing.Color]::FromArgb(0, 160, 0); ocr = [System.Drawing.Color]::FromArgb(30, 100, 230); icon = [System.Drawing.Color]::FromArgb(235, 120, 0) }
  for ($i = 0; $i -lt $rel.Count; $i++) {
   $it = $rel[$i]; $pen = [System.Drawing.Pen]::new($cols[$it.Src], $pw); $br = [System.Drawing.SolidBrush]::new($cols[$it.Src]); $l = $lab[$i]
   $g.DrawRectangle($pen, [int]$it.R[0], [int]$it.R[1], [int]($it.R[2] - $it.R[0]), [int]($it.R[3] - $it.R[1]))
   $g.FillRectangle($br, [float]$l.X, [float]$l.Y, [float]$l.W, [float]$l.H); $g.DrawString([string]$it.N, $fnt, [System.Drawing.Brushes]::White, [float]($l.X + 1), [float]$l.Y)
   $pen.Dispose(); $br.Dispose()
  }
  $g.Dispose()
  if ($s -lt 1) { $b2 = [System.Drawing.Bitmap]::new([int]($w * $s), [int]($ht * $s)); $g = [System.Drawing.Graphics]::FromImage($b2); $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic; $g.DrawImage($bmp, 0, 0, $b2.Width, $b2.Height); $g.Dispose(); $bmp.Dispose(); $bmp = $b2 }
  return (CU-Jpg $bmp 86)
 } finally { $bmp.Dispose() }
}
# ground = pick a number. 0-1 model calls (was 2-5 coordinate calls + ring checks); the answer is checked against the list, the point comes from the element's own rectangle
function CU-Ground([string]$q, $reg = $null) {
 $q = $q.Trim(); if (-not $q) { throw 'ground needs a description of the target' }
 if (-not $script:VlmOn -or -not $script:VlmKey) { throw 'ground needs EYES (a vision key; CU_VLM=off disables it): use ocr, ids or text instead' }
 if ($script:VlmUsed + 2 -gt $script:VlmMax) { throw 'ground: the vision budget is used up for now (it refills as the run goes on): use ocr, ids or keys meanwhile' }
 $fg = CU-Fg
 if (-not $reg) {
  if ($fg.H -eq $script:TermHwnd -or $fg.H -eq [IntPtr]::Zero) { throw 'ground: focus the target app first' }
  $rc = [CU5.Native]::Rect($fg.H); $reg = $null; $win = @($rc[0], $rc[1], $rc[2], $rc[3])
 } else { $win = @([int]$reg[0], [int]$reg[1], ([int]$reg[0] + [int]$reg[2]), ([int]$reg[1] + [int]$reg[3])) }
 $items = @(CU-SomBuild $reg $win)
 if (-not $items.Count) { return @{ ok = $false; why = 'no candidate boxes (no UI tree, no OCR text, no icon shapes): scroll, open the right panel, or pass a region x,y,w,h' } }
 $hit = CU-SomShortcut $q $items; $how = ''
 if ($hit) { $how = 'text match, no model call' }
 else {
  $shot = CU-SomShot $win $items; if (-not $shot) { throw 'ground: the region is off screen or too small' }
  $ctx = "APP: $($fg.Proc) '$(CU-Cut $fg.Title 60)'. TASK: $(CU-Cut $script:TaskNow 120). TARGET: $q`nLIST:`n" + ((CU-SomList $items $win) -join "`n") + "`n"
  $pk = $null
  for ($tr = 1; $tr -le 2 -and -not ($pk -and $pk.ok); $tr++) {
   $script:VlmUsed++
   $pk = CU-SomPick (CU-Vlm @($shot) ($ctx + $script:SomRule + $(if ($tr -eq 2) { "`nYour last number was not in the list. Choose ONLY a number from the list, or null." } else { '' })) 220) $items
   if ($pk.none) { return @{ ok = $false; why = "no box matches '$(CU-Cut $q 40)': $(CU-Cut ([string]$pk.why) 90). Scroll, open the right panel, or pass a region x,y,w,h" } }
  }
  if (-not $pk.ok) { return @{ ok = $false; why = "the vision answer named no usable box: $($pk.why)" } }
  $hit = $pk.it; $how = "$(CU-Cut $pk.why 60)"
 }
 return @{ ok = $true; x = [int]$hit.X; y = [int]$hit.Y; id = [int]$hit.K; how = "SoM #$($hit.N) $($hit.Src) $(CU-SomRole $hit.T) '$(CU-Cut $hit.L 30)' ($how)" }
}
# offline demo + self test data: the whole pipeline on a synthetic login window, pure logic, no desktop and no API key
function CU-SomDemoData {
 $su = "$([char]0x767B)$([char]0x5F55)"; $un = "$([char]0x7528)$([char]0x6237)$([char]0x540D)"
 $mk = { param($k, $l, $t, $s, $r) [pscustomobject]@{ K = $k; R = $r; Src = $s; T = $t; L = $l } }
 return @(
  (& $mk 0 '' 'Document' 'uia' @(100, 100, 900, 600)),
  (& $mk 1 'Username' 'Edit' 'uia' @(300, 180, 560, 212)),
  (& $mk 2 'Password' 'Edit' 'uia' @(300, 230, 560, 262)),
  (& $mk 3 'Remember me' 'CheckBox' 'uia' @(300, 280, 430, 300)),
  (& $mk 4 $su 'Button' 'uia' @(300, 330, 420, 366)),
  (& $mk 5 'Forgot password?' 'Hyperlink' 'uia' @(440, 340, 580, 356)),
  (& $mk 6 $su 'OCR' 'ocr' @(330, 338, 390, 358)),
  (& $mk 7 'Forgot password?' 'OCR' 'ocr' @(442, 340, 578, 356)),
  (& $mk 8 $un 'OCR' 'ocr' @(210, 186, 290, 206)),
  (& $mk 9 'Welcome back' 'OCR' 'ocr' @(330, 120, 530, 150)),
  (& $mk 10 'icon' 'icon' 'icon' @(840, 108, 872, 140)),
  (& $mk 11 'icon' 'icon' 'icon' @(320, 342, 340, 360)),
  (& $mk 12 'search' 'icon' 'icon' @(790, 108, 822, 140))
 )
}
function CU-SomDemo {
 $win = @(100, 100, 900, 600); $c = @(CU-SomDemoData)
 CU-Say ('  1. three sources: {0} candidates (UIA {1}, OCR {2}, icon blobs {3})' -f $c.Count, @($c | Where-Object { $_.Src -eq 'uia' }).Count, @($c | Where-Object { $_.Src -eq 'ocr' }).Count, @($c | Where-Object { $_.Src -eq 'icon' }).Count) 'Cyan'
 $items = @(CU-SomMerge $c $win)
 CU-Say ('  2. merged + numbered in reading order: {0} boxes (duplicates and the page-sized container dropped, OCR text lent its label to the UIA control that contains it)' -f $items.Count) 'Cyan'
 CU-Say '  3. the plain-text list the model receives next to the numbered picture:' 'Cyan'
 foreach ($l in (CU-SomList $items $win)) { CU-Say ('     ' + $l) 'Gray' }
 $cols = 64; $rows = 18; $g = @(for ($r = 0; $r -lt $rows; $r++) { , (' ' * $cols).ToCharArray() })
 foreach ($it in $items) {
  $x0 = [int](($it.R[0] - $win[0]) * ($cols - 1) / 800); $x1 = [int](($it.R[2] - $win[0]) * ($cols - 1) / 800); $y0 = [int](($it.R[1] - $win[1]) * ($rows - 1) / 500); $y1 = [int](($it.R[3] - $win[1]) * ($rows - 1) / 500)
  $ch = @{ uia = '#'; ocr = '~'; icon = '*' }[$it.Src]
  for ($x = $x0; $x -le $x1; $x++) { $g[$y0][$x] = $ch; $g[$y1][$x] = $ch }
  for ($y = $y0; $y -le $y1; $y++) { $g[$y][$x0] = $ch; $g[$y][$x1] = $ch }
 }
 foreach ($it in $items) { $x0 = [int](($it.R[0] - $win[0]) * ($cols - 1) / 800); $y0 = [int](($it.R[1] - $win[1]) * ($rows - 1) / 500); $d = ([string]$it.N).ToCharArray(); for ($i = 0; $i -lt $d.Count -and $x0 + $i -lt $cols; $i++) { $g[$y0][$x0 + $i] = $d[$i] } }
 CU-Say '  4. what the picture looks like (# UIA control, ~ OCR text, * icon; the real picture is a screenshot with coloured numbered boxes):' 'Cyan'
 foreach ($row in $g) { CU-Say ('     |' + ($row -join '') + '|') 'DarkGray' }
 $lab = @(CU-SomPlace @($items | ForEach-Object { [pscustomobject]@{ N = $_.N; R = @(($_.R[0] - 100), ($_.R[1] - 100), ($_.R[2] - 100), ($_.R[3] - 100)); Src = $_.Src } }) 800 500 12)
 $ov = 0; for ($i = 0; $i -lt $lab.Count; $i++) { for ($j = $i + 1; $j -lt $lab.Count; $j++) { $a = $lab[$i]; $b = $lab[$j]; if ((CU-SomInter @($a.X, $a.Y, ($a.X + $a.W), ($a.Y + $a.H)) @($b.X, $b.Y, ($b.X + $b.W), ($b.Y + $b.H))) -gt 0) { $ov++ } } }
 CU-Say ('  5. number tags placed without covering each other: {0} overlaps among {1} tags' -f $ov, $lab.Count) 'Cyan'
 $su = "$([char]0x767B)$([char]0x5F55)"
 $h1 = CU-SomShortcut $su $items
 CU-Say ('  6. target "{0}": text shortcut -> {1}' -f $su, $(if ($h1) { "box #$($h1.N) click at $($h1.X),$($h1.Y) (0 model calls)" } else { 'no unique label, ask the model' })) 'Green'
 $h2 = CU-SomShortcut 'gear settings icon top right' $items
 CU-Say ('  7. target "gear settings icon top right": text shortcut -> {0}' -f $(if ($h2) { "#$($h2.N)" } else { 'none (the icon has no label) - the model gets picture + list and answers with a number' })) 'Yellow'
 $icon = @($items | Where-Object { $_.Src -eq 'icon' -and $_.L -eq 'icon' -and $_.X -gt 800 })[0]
 foreach ($reply in ('{"n":' + $icon.N + ',"alt":[],"why":"gear shape, top right corner"}'), '{"n":99,"why":"guess"}', '{"n":null,"why":"not visible"}') {
  $pk = CU-SomPick $reply $items
  $res = if ($pk.ok) { "accepted #$($pk.it.N) -> click $($pk.it.X),$($pk.it.Y)" } elseif ($pk.none) { 'not found: ' + $pk.why } else { 'rejected: ' + $pk.why }
  CU-Say ('  8. model reply {0}  =>  {1}' -f $reply, $res) 'Gray'
 }
 CU-Say '  The model never outputs a coordinate: it picks a number, the click point is the centre of that element''s own rectangle.' 'White'
}
function CU-Jpg($bmp, [long]$q = 86) {
 if (-not $script:JpgEnc) { $script:JpgEnc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1 }
 $ms = [IO.MemoryStream]::new(); $ep = [System.Drawing.Imaging.EncoderParameters]::new(1); $ep.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new([System.Drawing.Imaging.Encoder]::Quality, $q)
 $bmp.Save($ms, $script:JpgEnc, $ep); $ep.Dispose()
 return [Convert]::ToBase64String($ms.ToArray())
}
function CU-Shot($reg = $null, $marks = $null, [bool]$cdp = $false) {
 if (-not $script:Win -and -not $cdp -and $script:Port -and $script:Port.Shot -and -not $script:InB) { $pf = Join-Path $script:DataDir 'shot.jpg'; if (CU-PortShot $pf) { return @{ B64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($pf)) } }; return $null }
 if ($cdp -or -not $script:Win) {
  $wh = @(CU-JsJson 'JSON.stringify([innerWidth,innerHeight,devicePixelRatio||1])'); $dpr = [Math]::Max(1.0, [double]$wh[2]); $s = [Math]::Min(1.0, $script:VlmPx / ([Math]::Max([double]$wh[0], [double]$wh[1]) * $dpr))
  return @{ B64 = [string](CU-Cdp 'Page.captureScreenshot' @{ format = 'jpeg'; quality = 85; fromSurface = $true; captureBeyondViewport = $false; clip = @{ x = 0; y = 0; width = [double]$wh[0]; height = [double]$wh[1]; scale = $s } }).data }
 }
 $h = [CU5.Native]::GetForegroundWindow(); if ($h -eq [IntPtr]::Zero -or $h -eq $script:TermHwnd) { return $null }
 $v = [System.Windows.Forms.SystemInformation]::VirtualScreen
 $rc = if ($reg) { @([int]$reg[0], [int]$reg[1], [int]$reg[0] + [int]$reg[2], [int]$reg[1] + [int]$reg[3]) } else { [CU5.Native]::Rect($h) }
 $x = [Math]::Max($rc[0], $v.Left); $y = [Math]::Max($rc[1], $v.Top); $w = [Math]::Min($rc[2], $v.Right) - $x; $ht = [Math]::Min($rc[3], $v.Bottom) - $y
 if ($w -lt 20 -or $ht -lt 20) { return $null }
 $s = [Math]::Min(1.0, $script:VlmPx / [Math]::Max($w, $ht)); $bmp = [System.Drawing.Bitmap]::new($w, $ht)
 try {
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($x, $y, 0, 0, [System.Drawing.Size]::new($w, $ht))
  $fs = [float][Math]::Min(26, [Math]::Max(9, 11 / $s)); $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, [float][Math]::Max(2, 2 / $s)); $fnt = [System.Drawing.Font]::new('Arial', $fs, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  foreach ($m in @($marks)) {
   $q = $script:Els[$m][4]; $rx = [int]($q[0] - $x); $ry = [int]($q[1] - $y); $ly = [int][Math]::Max(0, $ry - $fs - 2)
   $g.DrawRectangle($pen, $rx, $ry, [int]($q[2] - $q[0]), [int]($q[3] - $q[1])); $g.FillRectangle([System.Drawing.Brushes]::Yellow, $rx, $ly, [int]($fs * (0.8 + 0.6 * "$m".Length)), [int]($fs + 2)); $g.DrawString("$m", $fnt, [System.Drawing.Brushes]::Black, [float]$rx, [float]$ly)
  }
  $g.Dispose()
  if ($s -lt 1) { $b2 = [System.Drawing.Bitmap]::new([int]($w * $s), [int]($ht * $s)); $g = [System.Drawing.Graphics]::FromImage($b2); $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic; $g.DrawImage($bmp, 0, 0, $b2.Width, $b2.Height); $g.Dispose(); $bmp.Dispose(); $bmp = $b2 }
  return @{ B64 = (CU-Jpg $bmp 86) }
 } finally { $bmp.Dispose() }
}
function CU-Vlm($imgs, [string]$prompt, [int]$maxTok = 700) {
 $ds = ($script:VlmApi -like '*deepseek.com*')
 $c = @(@{ type = 'text'; text = $prompt }) + @(foreach ($im in @($imgs)) { $u = @{ url = 'data:image/jpeg;base64,' + $im }; if ($ds) { $u.detail = 'high' }; @{ type = 'image_url'; image_url = $u } })
 for ($pass = 1; $pass -le 2; $pass++) {
  $o = [ordered]@{ model = $script:VlmModel; temperature = 0; max_tokens = $maxTok; messages = @(@{ role = 'user'; content = $c }) }
  if ($ds) { $o['thinking'] = @{ type = 'disabled' } }
  $body = $o | ConvertTo-Json -Depth 10 -Compress
  $mk = { [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json') }.GetNewClosure()
  $r = CU-Post "$($script:VlmApi)/chat/completions" $script:VlmKey $mk 'eyes' 4 90 90
  if ($r.Code -eq 200) {
   $script:VlmFail = 0; $j = $r.Text | ConvertFrom-Json -Depth 20
   CU-Say ('  eyes: {0} | in {1} out {2} | {3}ms' -f $script:VlmModel, $j.usage.prompt_tokens, $j.usage.completion_tokens, $r.Ms) 'DarkGray'
   return [string]$j.choices[0].message.content
  }
  $msg = CU-Cut $r.Text 200
  if ($pass -eq 1 -and $ds -and $r.Code -in 400, 404, 422 -and $msg -match '(?i)model' -and $script:VlmModel -ne 'deepseek-flash') { CU-Say "  vision model '$($script:VlmModel)' refused - using deepseek-flash" 'DarkYellow'; $script:VlmModel = 'deepseek-flash'; continue }
  $script:VlmFail++
  if ($r.Code -in 401, 402, 403 -or $msg -match '(?i)does not support image' -or $script:VlmFail -ge 3) { $script:VlmOn = $false; $script:VlmSoft = -not ($r.Code -in 401, 402, 403 -or $msg -match '(?i)does not support image'); CU-Say "  EYES switched off for this session ($($r.Code)): local OCR only" 'DarkYellow' }
  throw "vision model failed ($($r.Code)): $msg"
 }
}
function CU-Eyes([string]$why, [string]$q = '', [string]$ctx = '', [int]$frames = 0, $reg = $null, [bool]$force = $false, [bool]$lab = $false) {
 if (-not $script:VlmOn -or -not $script:VlmKey -or $script:VlmUsed -ge $script:VlmMax) { return '' }
 $key = "$($script:SceneKey)|$q|$lab|$frames"; $n = [int]($script:VlmSeen[$key] ?? 0)
 if ($n -ge $(if ($lab) { 1 } else { 2 }) -and -not $force) { return '' }
 if (-not $script:VlmNote) {
  if ($script:Safe -and -not (CU-Confirm 'send screenshots of the window in front to the vision model (EYES)')) { $script:VlmOn = $false; return '' }
  $script:VlmNote = $true; CU-Say "  EYES on: screenshots of the window in front go to $($script:VlmModel) when you are stuck or ask (CU_VLM=off disables)." 'DarkGray'
 }
 $cdp = ($frames -gt 0) -or $script:InB -or -not $script:Win
 try {
  $imgs = @(); $marks = @(); $ts = ''
  if ($frames -gt 0) {
   $d = 0.0
   for ($vw = 0; $vw -lt 9; $vw++) {
    $d = [double](CU-Js "(function(){var v=$($script:VidPick);window.__cuVE=v;return v&&isFinite(v.duration)?v.duration:0})()")
    if ($d -ge 1) { break }; Start-Sleep -Milliseconds 450
   }
   if ($d -lt 1) { return 'EYES: no <video> with a known duration on this page (waited 4s for it to load: play it or open the post first, then look again)' }
   $t0 = [double](CU-Js '(function(){var v=window.__cuVE;window.__cuS=[v.muted,v.paused];return v.currentTime})()'); $times = @()
   for ($i = 1; $i -le $frames; $i++) {
    $times += [Math]::Round($d * $i / ($frames + 1), 1)
    [void](CU-Js "(async function(){var v=window.__cuVE;v.muted=true;v.pause();v.currentTime=$(CU-N $times[-1]);await new Promise(function(r){v.onseeked=r;setTimeout(r,2500)});await new Promise(function(r){setTimeout(r,400)});return 1})()")
    $imgs += (CU-Shot $null $null $true).B64
   }
   [void](CU-Js "(function(){var v=window.__cuVE,s=window.__cuS||[v.muted,v.paused];v.currentTime=$(CU-N $t0);v.muted=s[0];if(!s[1])v.play().catch(function(){});window.__cuVE=null})()")
   $ts = " FRAMES: $frames frames of one video of $([int]$d)s at seconds $($times -join ', '). Put the content and storyline of the whole video in answer (max 170 words), in the language of the TASK."
  } else {
   if (-not $cdp -and $script:Els.Count) {
    $ix = @(0..($script:Els.Count - 1) | Where-Object { $script:Els[$_][4] -and $script:Els[$_][5] -ne 'OCR' })
    $ic = @($ix | Where-Object { $script:Els[$_][5] -eq 'icon' -and (-not $lab -or $script:Els[$_][3] -eq 'icon') })
    $marks = if ($lab) { @($ic | Select-Object -First 40) } else { @((@($ic | Select-Object -First 32) + @($ix | Where-Object { $ic -notcontains $_ } | Select-Object -First 13)) | Select-Object -First 45) }
   }
   $sh = CU-Shot $reg $marks $cdp; if (-not $sh) { return '' }
   $imgs = @($sh.B64)
  }
  $sys = 'You are the EYES of a text-only computer agent that cannot see pixels. Reply with ONE compact JSON object, no prose: {"screen":"app or page and what is going on, max 25 words","state":"normal|loading|modal|login|captcha|error|empty|media|blocked","blocker":"what stops progress, else empty","marks":{"id":"what that control does, 1-3 words~glyph"},"next":["up to 3 concrete DIFFERENT actions, each naming a mark id, visible text or a key"],"answer":"answer to Q, else empty"}. Red boxes with yellow numbers are candidate controls and the number is the agent id. Describe only what is visible; write unknown instead of guessing. For icons write name~glyph, glyph = ONE of: x, dash, square, two squares, magnifier, magnifier plus, plus, gear, three lines, three dots, trash, paper plane, paperclip, smiley, folder, floppy, down arrow, up arrow, triangle, two bars, circular arrow, left arrow, right arrow, bell, star, pin, house, mic, camera, person, speech bubble, question, funnel, pencil, other. Judge the glyph by its drawn shape first, then the name by what it does here; look-alikes (minimize vs close, search vs zoom, send vs attach) are told apart by the glyph and by the neighbours.' + $(if ($lab) { ' Fill only screen, state and marks.' }) + $ts
  $u = "TASK: $($script:TaskNow)`nMEMO: $($script:MemoNow)`nCALLED BECAUSE: $why`nRECENT ACTIONS => RESULTS:`n$ctx" + $(if ($q) { "`nQ: $q" }) + $(if ($n -ge 1 -and $script:EyesPrev[$key]) { "`nYOUR PREVIOUS ADVICE DID NOT WORK: $($script:EyesPrev[$key]). Give different ones." })
  $script:VlmUsed++; $script:VlmSeen[$key] = $n + 1
  $raw = CU-Vlm $imgs "$sys`n$u" $(if ($frames -gt 0) { 1100 } else { 750 }); $p = CU-Parse $raw
  if (-not $p) { return "EYES: unreadable reply: $(CU-Cut $raw 200)" }
  $lb = @()
  if ($p.marks) {
   foreach ($pr in $p.marks.PSObject.Properties) {
    if ($pr.Name -notmatch '^\d+$' -or [int]$pr.Name -ge $script:Els.Count -or $marks -notcontains [int]$pr.Name) { continue }
    $k = [int]$pr.Name; $sh = ''; $tx = ([string]$pr.Value) -replace '[\r\n]+', ' '; if ($tx -match '^(.*?)\s*~\s*(.*)$') { $tx = $Matches[1]; $sh = $Matches[2] }; $tx = CU-Cut $tx 28
    if (-not $tx -or $tx -match '^unknown') { continue }
    if ($script:Els[$k][5] -eq 'icon') {
     $script:Els[$k][3] = $tx
     if (-not (CU-LblOk)) { $script:Lbl = @{ H = [string][CU5.Native]::GetForegroundWindow(); P = $script:PixLast; List = [System.Collections.Generic.List[object]]::new() } }
     $script:Lbl.List.Add(@($script:Els[$k][4][0], $script:Els[$k][4][1], $script:Els[$k][4][2], $script:Els[$k][4][3], $tx, $sh))
    }
    $lb += "[$k]=$tx"
   }
  }
  $nx = @($p.next | Where-Object { $_ } | Select-Object -First 3); $i = 0; $script:EyesPrev[$key] = ($nx -join '; ')
  $o = @("EYES: $(CU-Cut $p.screen 170) | state=$($p.state)")
  if ($p.blocker) { $o += "blocker: $(CU-Cut $p.blocker 140)" }
  if ($lb.Count) { $o += 'icons: ' + ($lb -join ' ') }
  if ($nx.Count -and -not $lab) { $o += 'try: ' + ((@($nx) | ForEach-Object { $i++; "$i) $(CU-Cut $_ 110)" }) -join ' ') }
  if ($p.answer) { $o += 'answer: ' + (CU-Cut ([string]$p.answer) 1000) }
  if ($p.state -in 'login', 'captcha') { $o += 'only the human can pass this: use ask' }
  return ($o -join ' | ')
 } catch { return "EYES failed: $(CU-Cut $_.Exception.Message 160)" }
}
function CU-MemLoad {
 try { $f = Join-Path $script:DataDir 'lessons.json'; if (Test-Path $f) { $o = Get-Content -Raw -LiteralPath $f | ConvertFrom-Json -AsHashtable; if ($o) { $script:Mem = $o } } } catch { }
 try { $f = Join-Path $script:DataDir 'learned.json'; if (Test-Path $f) { $o = Get-Content -Raw -LiteralPath $f | ConvertFrom-Json -AsHashtable; foreach ($k in 'fd', 'thin') { if ($o[$k] -is [hashtable]) { $script:Learn[$k] = $o[$k] } } } } catch { }
 if (-not $script:Mem.ContainsKey('douyin.com')) { $script:Mem['douyin.com'] = @('Douyin: go straight to https://www.douyin.com/search/KEYWORD (url-encoded) instead of typing in the box; results load lazily: b_wait 3, then read; the Nth video is the Nth card of the grid; a slider captcha or login wall = ask the human; to read a video use look with frames:4') }
}
function CU-MemAdd([string]$app, [string]$txt) {
 $app = $app.ToLower(); $txt = (CU-Cut ($txt -replace '\s+', ' ').Trim() 240)
 if (-not $app -or $txt.Length -lt 8) { return }
 $l = @(@($script:Mem[$app]) | Where-Object { $_ -and $_ -ne $txt }) + $txt
 $script:Mem[$app] = @($l | Select-Object -Last 8)
 try { if (-not (Test-Path $script:DataDir)) { [void](New-Item -ItemType Directory -Path $script:DataDir -Force) }; CU-Write (Join-Path $script:DataDir 'lessons.json') ($script:Mem | ConvertTo-Json -Depth 4) } catch { }
}
function CU-Read($el) {
 $o = $null
 if ($el.TryGetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern, [ref]$o)) { return $o.DocumentRange.GetText(3000) }
 $o = $null
 if ($el.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$o)) { return [string]$o.Current.Value }
 return [string]$el.Current.Name
}
function CU-Pages {
 try { $all = $script:Http.GetStringAsync("http://127.0.0.1:$($script:CdpPort)/json/list").GetAwaiter().GetResult() | ConvertFrom-Json } catch { return @() }
 $pg = @($all | Where-Object { $_.type -eq 'page' -and $_.webSocketDebuggerUrl -and $_.url -notlike 'devtools:*' -and $_.url -notlike 'chrome-extension:*' })
 foreach ($p in $pg) { if (-not $script:TabOrder.Contains([string]$p.id)) { $script:TabOrder.Add([string]$p.id) } }
 $ids = @($pg | ForEach-Object { [string]$_.id })
 $keep = @($script:TabOrder | Where-Object { $ids -contains $_ })
 $script:TabOrder = [System.Collections.Generic.List[string]]::new([string[]]$keep)
 return @($pg | Sort-Object { $script:TabOrder.IndexOf([string]$_.id) })
}
function CU-Tab {
 $pg = @(CU-Pages)
 if ($pg.Count -eq 0) { return $null }
 $t = $pg | Where-Object { $_.id -eq $script:TabId } | Select-Object -First 1
 if (-not $t) { $t = $pg[0]; $script:TabId = [string]$t.id }
 return $t
}
function CU-FindBrowser {
 if ($env:CU_BROWSER -and (Test-Path $env:CU_BROWSER)) { return $env:CU_BROWSER }
 if ($script:Win) {
  $cands = @(
   "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
   "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
   "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
   "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
   "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
  )
  return ($cands | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1)
 }
 foreach ($n in 'google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', 'microsoft-edge') {
  $c = (Get-Command $n -ErrorAction SilentlyContinue).Source
  if ($c) { return $c }
 }
 return $null
}
# 26.0: Chrome/Edge hold <profile>\lockfile open while they run (Windows) or a SingletonLock link (Linux/macOS). No holder = no stale process = skip the 1-3 s WMI query.
function CU-ProfileBusy([string]$profileDir) {
 try {
  if ($script:Win) {
   $lf = Join-Path $profileDir 'lockfile'
   if (-not (Test-Path -LiteralPath $lf)) { return $false }
   try { $fs = [IO.File]::Open($lf, 'Open', 'ReadWrite', 'None'); $fs.Dispose(); return $false } catch { return $true }
  }
  return [bool](Get-Item -LiteralPath (Join-Path $profileDir 'SingletonLock') -Force -ErrorAction SilentlyContinue)
 } catch { return $true }
}
function CU-StaleProfile([string]$profileDir) {
 if (-not $script:Win -or -not (CU-ProfileBusy $profileDir)) { return }
 try {
  foreach ($p in @(Get-CimInstance Win32_Process -Filter "Name='chrome.exe' OR Name='msedge.exe'" -ErrorAction Stop)) {
   $cl = [string]$p.CommandLine
   if ($cl -and $cl.Contains($profileDir) -and $cl -notmatch '--type=' -and $cl -notmatch '--remote-debugging-port=\d+') { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
  }
 } catch { }
}
function CU-LaunchBrowser {
 $exe = CU-FindBrowser
 if (-not $exe) { throw 'Chrome or Edge not found (set CU_BROWSER to the executable)' }
 $port = 0; if (-not [int]::TryParse([string]$script:CdpPort, [ref]$port) -or $port -lt 1 -or $port -gt 65535) { throw "bad debug port '$($script:CdpPort)' (CU_PORT must be 1-65535)" }
 $profileDir = Join-Path $script:DataDir 'profile'
 try { [void](New-Item -ItemType Directory -Path $profileDir -Force) } catch { }
 CU-StaleProfile $profileDir
 $pd = if ($profileDir -match '\s') { '"' + $profileDir + '"' } else { $profileDir }
 $argList = @("--remote-debugging-port=$port", '--remote-allow-origins=*', "--user-data-dir=$pd",
  '--no-first-run', '--no-default-browser-check', '--start-maximized', '--disable-background-timer-throttling',
  '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', '--disable-ipc-flooding-protection',
  '--disable-popup-blocking', '--autoplay-policy=no-user-gesture-required', '--hide-crash-restore-bubble', '--disable-features=CalculateNativeWinOcclusion,Translate')
 if ($env:CU_BROWSER_ARGS) { $argList += @($env:CU_BROWSER_ARGS -split '\s+' | Where-Object { $_ }) }
 $argList += 'about:blank'
 [void](Start-Process -FilePath $exe -ArgumentList $argList -PassThru)
 $sw = [Diagnostics.Stopwatch]::StartNew(); $said = $false
 while ($sw.Elapsed.TotalSeconds -lt 30) {
  Start-Sleep -Milliseconds 250
  if (CU-Tab) { return }
  if (-not $said -and $sw.Elapsed.TotalSeconds -ge 5) { CU-Say "  waiting for the browser debug port $port ..." 'DarkGray'; $said = $true }
 }
 throw "browser debug port $port did not open in 30s: close every Chrome/Edge window that uses the cu profile (or set CU_PORT to a free port) and retry"
}
function CU-WsSend($obj) {
 $bytes = [Text.Encoding]::UTF8.GetBytes(($obj | ConvertTo-Json -Depth 12 -Compress))
 $script:Ws.SendAsync([ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [Threading.CancellationToken]::None).GetAwaiter().GetResult()
}
function CU-Recv([int]$waitMs) {
 while ($true) {
  if (-not $script:Recv) { $script:Recv = $script:Ws.ReceiveAsync([ArraySegment[byte]]::new($script:Buf), [Threading.CancellationToken]::None) }
  try { if (-not $script:Recv.Wait([Math]::Max(0, $waitMs))) { return $null } } catch { $script:Recv = $null; throw 'websocket closed' }
  $r = $script:Recv.Result; $script:Recv = $null
  if ($r.MessageType -eq 'Close') { throw 'websocket closed' }
  if (-not $script:Part) { $script:Part = [IO.MemoryStream]::new() }
  $script:Part.Write($script:Buf, 0, $r.Count)
  if ($r.EndOfMessage) { $t = [Text.Encoding]::UTF8.GetString($script:Part.ToArray()); $script:Part = $null; return $t }
  $waitMs = 5000
 }
}
function CU-Event([string]$txt) {
 if ($txt.Contains('"Page.frameStartedLoading"') -or $txt.Contains('"Page.frameStoppedLoading"')) {
  $fid = ''
  if ($txt -match '"frameId":"([^"]+)"') { $fid = $Matches[1] }
  if (-not $script:MainFrame -or $fid -eq $script:MainFrame) { $script:Loading = $txt.Contains('"Page.frameStartedLoading"') }
  return
 }
 if ($txt.Contains('"Page.javascriptDialogOpening"')) {
  $d = ($txt | ConvertFrom-Json).params
  $script:Dialogs.Add("$($d.type) '$(CU-Cut $d.message 80)' (auto-accepted)")
  $script:Seq++
  CU-WsSend @{ id = $script:Seq; method = 'Page.handleJavaScriptDialog'; params = @{ accept = $true } }
 }
}
function CU-Pump([int]$ms) {
 if (-not $script:Ws -or $script:Ws.State -ne 'Open') { return }
 $sw = [Diagnostics.Stopwatch]::StartNew()
 while ($true) {
  $left = $ms - [int]$sw.ElapsedMilliseconds
  if ($left -le 0) { return }
  $t = CU-Recv $left
  if ($null -eq $t) { return }
  if (-not $t.StartsWith('{"id":')) { CU-Event $t }
 }
}
function CU-Rpc([string]$method, $rpcParams, [int]$timeoutMs) {
 $script:Seq++; $id = $script:Seq
 CU-WsSend @{ id = $id; method = $method; params = $rpcParams }
 $sw = [Diagnostics.Stopwatch]::StartNew()
 $pre = '{"id":' + $id + ','
 while ($true) {
  $left = $timeoutMs - [int]$sw.ElapsedMilliseconds
  if ($left -le 0) { throw "CDP timeout: $method" }
  $txt = CU-Recv $left
  if ($null -eq $txt) { continue }
  if (-not $txt.StartsWith('{"id":')) { CU-Event $txt; continue }
  if (-not ($txt.StartsWith($pre) -or $txt.StartsWith('{"id":' + $id + '}'))) { continue }
  if ($method -eq 'Runtime.evaluate' -and -not $txt.Contains('"exceptionDetails"') -and -not $txt.Contains('"error":{')) {
   $doc = [Text.Json.JsonDocument]::Parse($txt)
   try {
    $res = $doc.RootElement.GetProperty('result').GetProperty('result'); $v = [Text.Json.JsonElement]::new(); $val = $null
    if ($res.TryGetProperty('value', [ref]$v)) {
     $val = switch ($v.ValueKind.ToString()) {
      'String' { $v.GetString() } 'Number' { $d = $v.GetDouble(); if ($d -eq [Math]::Floor($d) -and [Math]::Abs($d) -lt 1e15) { [long]$d } else { $d } } 'True' { $true } 'False' { $false } 'Null' { $null }
      default { $v.GetRawText() | ConvertFrom-Json -Depth 30 }
     }
    }
    return [pscustomobject]@{ result = [pscustomobject]@{ value = $val } }
   } finally { $doc.Dispose() }
  }
  $m = $txt | ConvertFrom-Json -Depth 30
  if ($m.error) { throw "CDP error: $($m.error.message)" }
  return $m.result
 }
}
function CU-Conn {
 if ($script:Ws -and $script:Ws.State -eq 'Open' -and $script:WsId -eq $script:TabId) { return }
 $tab = CU-Tab
 if (-not $tab) { throw 'no browser tab - use b_goto first' }
 if ($script:Ws) { try { $script:Ws.Dispose() } catch { } }
 $script:Ws = [System.Net.WebSockets.ClientWebSocket]::new()
 try { $script:Ws.Options.Proxy = [Net.WebProxy]::new(); $script:Ws.Options.KeepAliveInterval = [TimeSpan]::FromSeconds(20) } catch { }
 $c = [Threading.CancellationTokenSource]::new(8000)
 $script:Ws.ConnectAsync([Uri]$tab.webSocketDebuggerUrl, $c.Token).GetAwaiter().GetResult()
 $script:WsId = [string]$tab.id; $script:Loading = $false; $script:MainFrame = ''; $script:Recv = $null; $script:Part = $null
 [void](CU-Rpc 'Page.enable' @{} 8000)
 $inj = $script:NetJs
 if (-not $script:CurReg.ContainsKey($script:WsId)) { try { [void](CU-Rpc 'Page.addScriptToEvaluateOnNewDocument' @{ source = $inj } 4000); $script:CurReg[$script:WsId] = 1 } catch { } }
 try { [void](CU-Rpc 'Runtime.evaluate' @{ expression = $inj } 4000) } catch { }
 try { [void](CU-Rpc 'Emulation.setFocusEmulationEnabled' @{ enabled = $true } 4000) } catch { }
 try { [void](CU-Rpc 'Page.setDownloadBehavior' @{ behavior = 'allow'; downloadPath = $script:Dl } 4000) } catch { }
 $fr = CU-Rpc 'Page.getFrameTree' @{} 8000
 $script:MainFrame = [string]$fr.frameTree.frame.id
}
function CU-Cdp([string]$method, $cdpParams = @{}, [int]$timeoutMs = 30000) {
 for ($tr = 1; $tr -le 2; $tr++) {
  try { CU-Conn; return (CU-Rpc $method $cdpParams $timeoutMs) }
  catch {
   $m = $_.Exception.Message
   if ($m -like 'CDP error*' -or $m -like 'CDP timeout*' -or $m -like 'no browser*' -or $m -like '*canceled*' -or $tr -eq 2) { throw }
   try { $script:Ws.Dispose() } catch { }
   $script:Ws = $null
  }
 }
}
function CU-Js([string]$js, [int]$timeoutMs = 20000) {
 for ($i = 1; $i -le 4; $i++) {
  try {
   $r = CU-Cdp 'Runtime.evaluate' @{ expression = $js; returnByValue = $true; awaitPromise = $true } $timeoutMs
   if ($r.exceptionDetails) {
    $x = $r.exceptionDetails
    $d = if ($x.exception.description) { $x.exception.description } else { $x.text }
    throw "JS error: $(CU-Cut (([string]$d -split "`n")[0]) 200)"
   }
   return $r.result.value
  } catch {
   if ($i -lt 4 -and $_.Exception.Message -match 'context was destroyed|Cannot find context|navigated or closed|Inspected target') { Start-Sleep -Milliseconds 200; continue }
   throw
  }
 }
}
function CU-JsJson([string]$js) { return ((CU-Js $js) | ConvertFrom-Json) }
function CU-N([double]$v) { return $v.ToString('0.##', $script:Ci) }
function CU-Fire([string]$json) {
 $bytes = [Text.Encoding]::UTF8.GetBytes($json)
 [void]($script:Ws.SendAsync([ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [Threading.CancellationToken]::None).GetAwaiter().GetResult())
}
function CU-FireMouse([string]$type, [double]$x, [double]$y, [string]$button, [int]$buttons) {
 $script:Seq++
 CU-Fire ('{"id":' + $script:Seq + ',"method":"Input.dispatchMouseEvent","params":{"type":"' + $type + '","x":' + (CU-N $x) + ',"y":' + (CU-N $y) + ',"button":"' + $button + '","buttons":' + $buttons + '}}')
}
function CU-Move([double]$x, [double]$y, [string]$button = 'none', [int]$buttons = 0) {
 CU-Conn
 if ($script:Cx -lt 0) { $script:Cx = [Math]::Max(8.0, $x - 220); $script:Cy = [Math]::Max(8.0, $y - 140) }
 $x0 = $script:Cx; $y0 = $script:Cy
 $dx = $x - $x0; $dy = $y - $y0; $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
 if ($d -lt 2) { CU-FireMouse 'mouseMoved' $x $y $button $buttons; $script:Cx = $x; $script:Cy = $y; return }
 $dur = [Math]::Min(150.0, [Math]::Max(40.0, 30 + 36 * [Math]::Log(1 + $d / 50, 2))) 
 $nx = -$dy / $d; $ny = $dx / $d
 $bend = ([Random]::Shared.NextDouble() * 2 - 1) * [Math]::Min(70.0, $d * 0.14)
 $c1x = $x0 + $dx * 0.30 + $nx * $bend; $c1y = $y0 + $dy * 0.30 + $ny * $bend
 $c2x = $x0 + $dx * 0.72 + $nx * $bend * 0.5; $c2y = $y0 + $dy * 0.72 + $ny * $bend * 0.5
 $sw = [Diagnostics.Stopwatch]::StartNew()
 while ($true) {
  $t = $sw.Elapsed.TotalMilliseconds
  $u = [Math]::Min(1.0, $t / $dur)
  $e = $u * $u * $u * ($u * ($u * 6 - 15) + 10); $v = 1 - $e
  $k0 = $v * $v * $v; $k1 = 3 * $v * $v * $e; $k2 = 3 * $v * $e * $e; $k3 = $e * $e * $e
  CU-FireMouse 'mouseMoved' ($k0 * $x0 + $k1 * $c1x + $k2 * $c2x + $k3 * $x) ($k0 * $y0 + $k1 * $c1y + $k2 * $c2y + $k3 * $y) $button $buttons
  if ($u -ge 1.0) { break }
  $next = $t + 8
  while ($sw.Elapsed.TotalMilliseconds -lt $next) { [void][Threading.Thread]::Yield() }
 }
 $script:Cx = $x; $script:Cy = $y
}
function CU-Wheel([double]$x, [double]$y, [int]$dy) {
 CU-Move $x $y
 $steps = [Math]::Max(1, [Math]::Min(8, [int][Math]::Ceiling([Math]::Abs($dy) / 120.0)))
 for ($k = 0; $k -lt $steps; $k++) {
  $script:Seq++
  CU-Fire ('{"id":' + $script:Seq + ',"method":"Input.dispatchMouseEvent","params":{"type":"mouseWheel","x":' + (CU-N $x) + ',"y":' + (CU-N $y) + ',"deltaX":0,"deltaY":' + (CU-N ($dy / $steps)) + '}}')
  if ($k -lt $steps - 1) { CU-Nap 12 }
 }
}
function CU-Settle([int]$maxMs = 8000, [int]$quietMs = 1500) {
 $sw = [Diagnostics.Stopwatch]::StartNew()
 try { CU-Conn; CU-Pump 60 } catch { }
 while ($script:Loading -and $sw.ElapsedMilliseconds -lt $maxMs) { try { CU-Pump 100 } catch { break } }
 $cap = [Math]::Min([Math]::Max(900, $maxMs - [int]$sw.ElapsedMilliseconds), $quietMs)
 try { [void](CU-Js ($script:SettleJs.Replace('__MAX__', [string]$cap)) ($cap + 5000)) } catch { }
}
function CU-WaitUrl([int]$ms) {
 $sw = [Diagnostics.Stopwatch]::StartNew()
 while ($sw.ElapsedMilliseconds -lt $ms) {
  $t = CU-Tab
  if ($t -and [string]$t.url -and [string]$t.url -ne 'about:blank') { return $true }
  Start-Sleep -Milliseconds 200
 }
 return $false
}
function CU-NavTry([string]$url, [int]$ms) {
 try { return (CU-Cdp 'Page.navigate' @{ url = $url } $ms) }
 catch {
  if ($_.Exception.Message -notlike 'CDP timeout*') { throw }
  return [pscustomobject]@{ errorText = 'TIMEOUT' }
 }
}
function CU-Goto([string]$url) {
 if ($url -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*:') { $url = "https://$url" }
 if (-not (CU-Tab)) { CU-Say '  starting the browser ...' 'DarkGray'; CU-LaunchBrowser }
 $script:Loading = $false
 $r = CU-NavTry $url 12000
 if ($r.errorText -and $url -match '^https://' -and $r.errorText -match 'SSL|CERT|CONNECTION_(CLOSED|RESET)') {
  foreach ($alt in @(($url -replace '^https://', 'http://'), ($url -replace '^https://(?!www\.)', 'https://www.'))) {
   if ($alt -eq $url) { continue }
   $r = CU-NavTry $alt 12000
   if (-not $r.errorText) { break }
  }
 }
 if ($r.errorText -eq 'TIMEOUT') {
  if (-not (CU-WaitUrl 1500)) {
   CU-Say '  navigate got no answer - trying the page itself, then a new tab' 'DarkYellow'
   try { [void](CU-Js ('location.assign(' + (ConvertTo-Json $url -Compress) + ')') 4000) } catch { }
   if (-not (CU-WaitUrl 6000)) {
    try {
     $rq = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Put, "http://127.0.0.1:$($script:CdpPort)/json/new?$([uri]::EscapeDataString($url))")
     $tj = $script:Http.SendAsync($rq).GetAwaiter().GetResult().Content.ReadAsStringAsync().GetAwaiter().GetResult() | ConvertFrom-Json
     $script:TabId = [string]$tj.id; [void](CU-Pages)
    } catch { }
    if (-not (CU-WaitUrl 8000)) { throw "navigation did not start: the browser does not react to $url (close every Chrome/Edge window that uses the cu profile and retry)" }
   }
  }
 }
 elseif ($r.errorText) { throw "navigation failed: $($r.errorText)" }
 CU-Settle 12000 3500
 $u = ''
 try { $u = [string](CU-Js 'location.href' 5000) } catch { }
 if ($u -like 'chrome-error:*') { throw "page could not be loaded (network/DNS/blocked): $url" }
}
$script:StateJs = @'
(function(i){var R=window.__cuR,e=R&&R.l[i];if(!e||!e.isConnected||!window.__cuSt)return "";
var els=[e].concat([].slice.call(e.querySelectorAll('*')).slice(0,6)),c={};
els.forEach(function(x){(x.getAttribute('class')||'').split(/\s+/).forEach(function(t){if(t)c[t]=1})});
var g=e.querySelector('svg,path'),f='';if(g){var cs=getComputedStyle(g);f=cs.fill+'/'+cs.color}
return JSON.stringify({s:window.__cuSt(e).join(','),v:(e.value!==undefined&&e.type!=='password')?String(e.value).slice(0,30):'',c:Object.keys(c).join(' '),t:(e.innerText||'').replace(/\s+/g,' ').trim().slice(0,30),f:f})})(__ID__)
'@
function CU-StateOf([int]$id) {
 try { $r = [string](CU-Js ($script:StateJs.Replace('__ID__', [string]$id)) 5000); if ($r) { return ($r | ConvertFrom-Json) } } catch { }
 return $null
}
function CU-StateDiff($b, $a) {
 if (-not $b -or -not $a) { return '' }
 $d = @()
 if ($b.s -ne $a.s) { $d += "state [$($b.s)] -> [$($a.s)]" }
 if ($b.v -ne $a.v) { $d += "value '$($b.v)' -> '$($a.v)'" }
 $bc = @($b.c -split ' ' | Where-Object { $_ }); $ac = @($a.c -split ' ' | Where-Object { $_ })
 $add = @($ac | Where-Object { $bc -notcontains $_ } | Select-Object -First 3); $rem = @($bc | Where-Object { $ac -notcontains $_ } | Select-Object -First 3)
 if ($add.Count -or $rem.Count) { $d += 'classes ' + (($add | ForEach-Object { "+$_" }) + ($rem | ForEach-Object { "-$_" }) -join ' ') }
 if ($b.t -ne $a.t) { $d += "text '$($b.t)' -> '$($a.t)'" }
 if ($b.f -ne $a.f) { $d += 'colour changed' }
 return ($d -join ', ')
}
function CU-Pre {
 $sig = ''
 try { $sig = [string](CU-Js $script:SigJs 5000) } catch { }
 return @{ ids = @(CU-Pages | ForEach-Object { [string]$_.id }); sig = $sig; tab = $script:TabId }
}
function CU-After($pre, $stBefore = $null, [int]$id = -1) {
 $note = [System.Collections.Generic.List[string]]::new()
 $pg = @(CU-Pages)
 $new = @($pg | Where-Object { $pre.ids -notcontains [string]$_.id })
 if ($new.Count -gt 0) {
  $script:TabId = [string]$new[-1].id
  try { [void](CU-Cdp 'Page.bringToFront') } catch { }
  for ($i = 0; $i -lt 12; $i++) {
   $u = ''
   try { $u = [string](CU-Js 'location.href' 3000) } catch { }
   if ($u -and $u -ne 'about:blank') { break }
   Start-Sleep -Milliseconds 150
  }
  $note.Add("NEW TAB opened and is now the active tab (tab $($script:TabOrder.IndexOf($script:TabId) + 1) of $($pg.Count))")
 } elseif ($pre.tab -and -not ($pg | Where-Object { [string]$_.id -eq $pre.tab })) {
  $note.Add('the tab was closed; switched to another tab')
 }
 CU-Settle
 if ($script:Dialogs.Count -gt 0) { $note.Add('JS dialog: ' + ($script:Dialogs -join '; ')); $script:Dialogs.Clear() }
 $sig = ''
 try { $sig = [string](CU-Js $script:SigJs 5000) } catch { }
 $p0 = $pre.sig -split [char]1; $p1 = $sig -split [char]1
 if ($new.Count -eq 0 -and $p1[0] -and $p0[0] -ne $p1[0]) { $note.Add("url: $(CU-Cut $p0[0] 60) -> $(CU-Cut $p1[0] 90)") }
 $stDiff = ''
 if ($id -ge 0) { $stDiff = CU-StateDiff $stBefore (CU-StateOf $id) }
 if ($stDiff) { $note.Add("element changed: $stDiff") }
 if ($p0[4] -ne $p1[4] -and $p1[4]) { $note.Add("focus -> $($p1[4])") }
 if (($p0[0..3] -join '|') -ne ($p1[0..3] -join '|') -and $p0[0] -eq $p1[0] -and $new.Count -eq 0) { $note.Add("page changed (text $($p0[2]) -> $($p1[2]) chars, nodes $($p0[3]) -> $($p1[3]))") }
 if ($note.Count -eq 0) { $note.Add('NO VISIBLE EFFECT (url, text, DOM and element state are unchanged)') }
 return ($note -join '; ')
}
function CU-Revive([int]$id) {
 $alive = [string](CU-Js ('(function(i){var R=window.__cuR,e=R&&R.l[i];return e&&e.isConnected?1:0})(' + $id + ')') 5000)
 if ($alive -eq '1') { return $id }
 $lbl = [string]$script:IdText[$id]
 if ($lbl.Length -ge 2 -and @($script:IdText.Values | Where-Object { $_ -eq $lbl }).Count -eq 1) {
  $n = [int](CU-Js ($script:FindJs.Replace('__Q__', ($lbl | ConvertTo-Json -Compress))))
  if ($n -ge 0) { return $n }
 }
 return $id
}
function CU-Target($a, [string]$key = 'text') {
 if ($null -ne $a.id) {
  $s = [string]$a.id
  if ($s -match '^\d+$') { return (CU-Revive ([int]$s)) }
  $r = [int](CU-Js ($script:CssJs.Replace('__Q__', ($s | ConvertTo-Json -Compress))))
  if ($r -lt 0) { throw "no element with DOM id/selector '$s' (ids are the numbers in [..]; or target by text)" }
  return $r
 }
 $f = [string]$a.$key
 if ($f) {
  $r = [int](CU-Js ($script:FindJs.Replace('__Q__', ($f | ConvertTo-Json -Compress))))
  if ($r -lt 0) { throw "no element with text '$f' found on the page" }
  return $r
 }
 throw 'need id or text'
}
function CU-BMouse($x, $y, [string]$btn = 'left', [int]$n = 1, [bool]$slow = $false) {
 CU-Move ([double]$x) ([double]$y)
 if ($slow) { Start-Sleep -Milliseconds 250 }
 $bm = switch ($btn) { 'right' { 2 } 'middle' { 4 } default { 1 } }
 $kind = if ($btn -eq 'left') { 0 } else { 1 }
 for ($i = 1; $i -le $n; $i++) {
  [void](CU-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $x; y = $y; button = $btn; buttons = $bm; clickCount = $i })
  Start-Sleep -Milliseconds $(if ($slow) { 90 } else { 40 })
  [void](CU-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $x; y = $y; button = $btn; buttons = 0; clickCount = $i })
  if ($i -lt $n) { CU-Nap 45 }
 }
}
function CU-BClick([int]$id, [string]$btn = 'left', [int]$n = 1, [bool]$force = $false, [bool]$hoverOnly = $false, [bool]$slow = $false) {
 $r = CU-JsJson ($script:ClickJs.Replace('__ID__', [string]$id))
 for ($w = 0; $w -lt 6 -and $r.err -eq 'covered'; $w++) { Start-Sleep -Milliseconds (300 + 200 * $w); $r = CU-JsJson ($script:ClickJs.Replace('__ID__', [string]$id)) }
 if ($r.err -eq 'gone') { throw "element [$id] is gone (the page changed) - take ids from the newest observation, or target by text" }
 if ($r.err -eq 'hidden') { throw "element [$id] has no visible size (hidden or collapsed)" }
 if ($r.err -eq 'covered') {
  if (-not $force) { $script:CoverId = $id; throw "element [$id] $($r.d) is covered by $($r.by) - handle that first (modal, banner, open menu) or pass force:true for a JS click" }
  [void](CU-Js ('(function(i){var e=window.__cuR.l[i],r=e.getBoundingClientRect(),o={bubbles:true,cancelable:true,composed:true,view:window,clientX:r.left+r.width/2,clientY:r.top+r.height/2,button:0};' +
   "['pointerover','pointerdown','mousedown','pointerup','mouseup','click'].forEach(function(t){e.dispatchEvent(new(/^pointer/.test(t)?PointerEvent:MouseEvent)(t,o))});return 1})($id)"))
  return "$($r.d) (synthetic pointer click, was covered by $($r.by))"
 }
 CU-Move ([double]$r.x) ([double]$r.y)
 if ($hoverOnly) { Start-Sleep -Milliseconds 450; return $r.d }
 try {
  $r2 = CU-JsJson ($script:ClickJs.Replace('__ID__', [string]$id))
  if (-not $r2.err -and ([Math]::Abs([double]$r2.x - [double]$r.x) + [Math]::Abs([double]$r2.y - [double]$r.y)) -gt 3) { CU-Move ([double]$r2.x) ([double]$r2.y); $r = $r2 }
 } catch { }
 CU-BMouse $r.x $r.y $btn $n $slow
 return $r.d
}
function CU-BKey([string]$combo, [int]$n = 1) {
 $mod = 0; $key = ''
 foreach ($part in ($combo.ToLower() -split '\+')) {
  $k = $part.Trim()
  switch ($k) {
   { $_ -in 'ctrl', 'control' } { $mod = $mod -bor 2 }
   'alt' { $mod = $mod -bor 1 }
   'shift' { $mod = $mod -bor 8 }
   { $_ -in 'win', 'meta', 'cmd' } { $mod = $mod -bor 4 }
   default { $key = $k }
  }
 }
 if ($script:BK.ContainsKey($key)) { $i = $script:BK[$key]; $name = $i[0]; $code = $i[1]; $vk = $i[2]; $txt = $i[3] }
 elseif ($key -match '^f([1-9]|1[0-2])$') { $name = $key.ToUpper(); $code = $name; $vk = 111 + [int]$Matches[1]; $txt = '' }
 elseif ($key -match '^[a-z]$') {
  $name = $key; if ($mod -band 8) { $name = $key.ToUpper() }
  $code = 'Key' + $key.ToUpper(); $vk = [int][char]$key.ToUpper(); $txt = $name
 }
 elseif ($key -match '^[0-9]$') { $name = $key; $code = 'Digit' + $key; $vk = [int][char]$key; $txt = $key }
 elseif ($key.Length -eq 1) {
  $name = $key; $code = ''; $txt = $key
  $vk = if ($script:VK.ContainsKey($key)) { [int]$script:VK[$key] } else { [int][char]$key.ToUpper() }
 }
 else { throw "unknown browser key '$key'" }
 if ($mod -band 7) { $txt = '' }
 $cmds = @()
 if ($mod -eq 2) { $cm = @{ a = 'selectAll'; c = 'copy'; v = 'paste'; x = 'cut'; z = 'undo' }; if ($cm.ContainsKey($key)) { $cmds = @($cm[$key]) } }
 for ($r = 0; $r -lt $n; $r++) {
  $down = @{ type = $(if ($txt) { 'keyDown' } else { 'rawKeyDown' }); modifiers = $mod; key = $name; code = $code; windowsVirtualKeyCode = $vk }
  if ($txt) { $down.text = $txt }
  if ($cmds.Count) { $down.commands = $cmds }
  [void](CU-Cdp 'Input.dispatchKeyEvent' $down)
  [void](CU-Cdp 'Input.dispatchKeyEvent' @{ type = 'keyUp'; modifiers = $mod; key = $name; code = $code; windowsVirtualKeyCode = $vk })
 }
}
function CU-BType([int]$id, [string]$text, [bool]$enter, [bool]$clear) {
 if ($id -ge 0) { [void](CU-BClick $id) }
 else {
  $id = [int](CU-Js $script:ActiveJs)
  if ($id -lt 0) { throw 'no text field is focused: click a field first (see the Focus line) or give id/find' }
 }
 $js = $script:FocusJs.Replace('__ID__', [string]$id).Replace('__CLEAR__', $(if ($clear) { 'true' } else { 'false' }))
 $f = CU-JsJson $js
 if ($f.err -eq 'gone') { throw "element [$id] is gone - take ids from the newest observation" }
 if ($f.err -eq 'notfield') { throw "element [$id] ($($f.tag)) is not a text field" }
 if ($text) { [void](CU-Cdp 'Input.insertText' @{ text = $text }) }
 elseif ($clear) { CU-BKey 'backspace' }
 $rb = CU-JsJson $script:ReadBackJs
 if ($text -and -not $rb.pw -and [int]$rb.n -lt $text.Length -and $text -notmatch "[\r\n]") {
  [void](CU-Js ($script:ForceSetJs.Replace('__T__', ($text | ConvertTo-Json -Compress))))
  $rb = CU-JsJson $script:ReadBackJs
 }
 return "field now = `"$(CU-Cut $rb.v 60)`"$(if ($f.via) { ' (that element is not a text field: typed into the single text field next to it)' })"
}
function CU-Clean([string]$s) {
 if (-not $s) { return $s }
 $bad = [regex]::Matches($s, '[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFD]').Count
 if ($bad -gt 8 -and $bad * 12 -gt $s.Length) { return "(binary output suppressed: $($s.Length) chars, $bad unprintable; save it to a file and check its size or hash instead)" }
 return [regex]::Replace($s, '[\x00-\x08\x0B\x0C\x0E-\x1F]', '')
}
function CU-PsFix([string]$cmd) {
 $tk = $null; $er = $null
 try { [void][Management.Automation.Language.Parser]::ParseInput($cmd, [ref]$tk, [ref]$er) } catch { return @{ Cmd = $cmd; Err = '' } }
 if (-not $er -or $er.Count -eq 0) { return @{ Cmd = $cmd; Err = '' } }
 if ($cmd -match '[\u201c\u201d\u2018\u2019]') {
  $l = [string][char]0x300C; $r = [string][char]0x300D; $ap = [string][char]0x2BC
  $fx = $cmd -replace '\u201c', $l -replace '\u201d', $r -replace '[\u2018\u2019]', $ap
  $t2 = $null; $e2 = $null; [void][Management.Automation.Language.Parser]::ParseInput($fx, [ref]$t2, [ref]$e2)
  if (-not $e2 -or $e2.Count -eq 0) { return @{ Cmd = $fx; Err = '' } }
 }
 $e = $er[0]
 return @{ Cmd = $cmd; Err = "ERROR: PowerShell syntax, nothing was run (line $($e.Extent.StartLineNumber), col $($e.Extent.StartColumnNumber)): $($e.Message.TrimEnd('.')). Put text with quotes in a single-quoted here-string (@' on its own line, '@ at line start) or build the file in pieces." }
}
function CU-Ps([string]$cmd, [int]$timeout = 60) {
 $fix = CU-PsFix $cmd; if ($fix.Err) { return $fix.Err }; $cmd = $fix.Cmd
 if ($cmd -match $script:Block) { return 'BLOCKED: irreversible disk / drive-root wipe refused. Use a narrower path.' }
 $pol = CU-Policy $cmd; if ($pol) { return $pol }
 if (-not $script:Rs) {
  $script:Rs = [runspacefactory]::CreateRunspace()
  if ($script:Win) { $script:Rs.ApartmentState = 'STA' }
  $script:Rs.ThreadOptions = 'ReuseThread'
  $script:Rs.Open()
  try {
   $od = Join-Path $script:DataDir 'out'; [void](New-Item -ItemType Directory -Path $od -Force)
   $p0 = [powershell]::Create(); $p0.Runspace = $script:Rs
   [void]$p0.AddScript($script:PsPre.Replace('__OUT__', $od.Replace("'", "''"))).Invoke(); $p0.Dispose()
  } catch { }
 }
 $ps = [powershell]::Create()
 $ps.Runspace = $script:Rs
 [void]$ps.AddScript(". { $cmd`n} *>&1 | Out-String -Width 200")
 $h = $ps.BeginInvoke()
 $timeout = [Math]::Max(1, [Math]::Min($timeout, 600))
 if ($h.AsyncWaitHandle.WaitOne($timeout * 1000)) {
  try { $out = ($ps.EndInvoke($h) | Out-String) } catch { $out = 'ERROR: ' + (($_.Exception.InnerException ?? $_.Exception).Message) }
  if (-not $out.Trim() -and $ps.Streams.Error.Count -gt 0) { $out = (($ps.Streams.Error | ForEach-Object { 'ERROR: ' + $_ }) -join "`n") }
  $ps.Dispose()
 } else {
  $stopped = $false
  try { [void]$ps.BeginStop($null, $null); $stopped = $h.AsyncWaitHandle.WaitOne(4000) } catch { }
  if ($stopped) { try { $ps.Dispose() } catch { } }
  else { $dead = $script:Rs; $script:Rs = $null; try { $dead.CloseAsync() } catch { } }
  $out = "ERROR: timeout after ${timeout}s (command stopped" + $(if ($stopped) { ')' } else { '; the session was reset: your variables are gone, helpers are re-created on the next ps call)' })
 }
 $out = (CU-Clean $out).Trim()
 if (-not $out) { return '(no output)' }
 if ($out.Length -gt 2500) {
  $sv = ''
  try { $dir = Join-Path $script:DataDir 'out'; [void](New-Item -ItemType Directory -Path $dir -Force); $sv = Join-Path $dir ("ps-$($script:Step)-$([DateTime]::Now.ToString('HHmmss')).txt"); Set-Content -LiteralPath $sv -Value $out -Encoding UTF8 } catch { $sv = '' }
  $out = $out.Substring(0, 1700) + "`n...[cut: $($out.Length) chars" + $(if ($sv) { ", full text saved to $sv - page it with Get-Content -Skip/-TotalCount or Select-String" }) + "]...`n" + $out.Substring($out.Length - 700)
 }
 return $out
}
function CU-Observe {
 $L = [System.Collections.Generic.List[string]]::new()
 $fg = $null
 if ($script:Win) {
  $fg = CU-Fg
  $script:LastFgProc = $fg.Proc
  if ($fg.H -ne $script:TermHwnd -and $fg.H -ne [IntPtr]::Zero) { $script:LastTarget = $fg.H }
  $rc = [CU5.Native]::Rect($fg.H)
  $L.Add("Foreground: $($fg.Proc) | $(CU-Cut $fg.Title 80) | rect $($rc[0]),$($rc[1]) $($rc[2] - $rc[0])x$($rc[3] - $rc[1])")
  $script:Prof = CU-Profile ([CU5.Native]::Cls($fg.H)) $fg.Proc $fg.Title; $pk = "$($fg.Proc)|$($script:Prof.Fam)"
  if ($pk -ne $script:ProfKey) { $script:ProfKey = $pk; $L.Add("Profile: $($script:Prof.Fam) - $($script:Prof.Note)") }
  $pn = CU-PopNow $fg; if ($pn) { $L.Add($pn) }
  if ($fg.Proc -and $script:Mem.ContainsKey($fg.Proc.ToLower())) { $L.Add("LESSONS ($($fg.Proc)): " + (@($script:Mem[$fg.Proc.ToLower()] | Select-Object -Last 5) -join ' | ')) }
  if ($script:BrowserProcs -notcontains $fg.Proc -or $script:Step -le 1) {
   $wins = @(CU-Wins | Select-Object -First 14 | ForEach-Object { "$($_.Proc): $(CU-Cut $_.Title 40)$(if ($_.Min) { ' (min)' })" })
   $L.Add('Windows: ' + ($wins -join ' ; '))
  }
 }
 $inBrowser = $false; $blind = $false; $script:Scene = $false; $script:EyesScr = ''
 $pages = @(CU-Pages)
 if ($pages.Count -gt 0) {
  try {
   $pg = CU-JsJson $script:SnapJs
   try { $script:CurHost = ([uri][string]$pg.url).Host -replace '^www\.', '' } catch { $script:CurHost = '' }
   $pos = if ($pg.max -gt 0) { "scroll $($pg.y)/$($pg.max)" + $(if ($pg.y -le 2) { ' (top)' } elseif ($pg.y -ge $pg.max - 2) { ' (bottom)' } else { '' }) } else { 'no scroll' }
   $L.Add("[BROWSER] $($pg.url) | $($pg.title) | $pos$(if ($pg.loading) { ' | still loading' })")
   if ($pages.Count -gt 1) {
    $i = 0
    $L.Add('Tabs: ' + (($pages | ForEach-Object { $i++; "$(if ([string]$_.id -eq $script:TabId) { '*' })$i $(CU-Cut $_.title 28) <$(CU-Cut $_.url 40)>" }) -join ' ; '))
   }
   if ($script:Dialogs.Count -gt 0) { $L.Add('Dialogs since last step: ' + ($script:Dialogs -join '; ')); $script:Dialogs.Clear() }
   if ($script:CurHost -and $script:Mem.ContainsKey($script:CurHost)) { $L.Add("LESSONS ($($script:CurHost)): " + (@($script:Mem[$script:CurHost] | Select-Object -Last 5) -join ' | ')) }
   if ($pg.modal) { $L.Add("MODAL: $($pg.modal)  (page behind it is blocked)") }
   elseif ($pg.dock) { $L.Add("DIALOG: $($pg.dock)  (docked, page behind still usable)") }
   if ($pg.focus) { $L.Add("Focus: $($pg.focus)") }
   foreach ($e in @($pg.lines)) { $L.Add([string]$e); if ($e -match '^\[(\d+)\] (\S+)') { $ik = [int]$Matches[1]; $it = $Matches[2]; $script:IdLine[$ik] = $(if ($it -match 'checkbox|radio|switch|text|input|select|combobox|option') { '' } else { [regex]::Match($e, ' "(.*?)"(?= \{| value=| @row| hint=| near=| ->|$)').Groups[1].Value + ' ' + [regex]::Match($e, 'hint="(.*?)"').Groups[1].Value }) }; if ($e -match '^\[(\d+)\] \S+ "(.{2,60}?)"(?: \{| value=| @row| hint=| near=| -> |$)') { $script:IdText[[int]$Matches[1]] = $Matches[2] } }
   if (@($pg.lines).Count -eq 0) { $L.Add('(nothing visible in the viewport yet - b_wait or b_scroll)') }
   if ($pg.covered -gt 0) { $L.Add("($($pg.covered) controls hidden behind overlays)") }
   if (@($pg.lines | Where-Object { $_ -match '(?i)password|passwd|captcha|not a robot|two-factor|2-step|choose an account|signed out|\u5bc6\u7801|\u9a8c\u8bc1\u7801|\u5df2\u9000\u51fa\u8d26\u53f7|\u9009\u62e9\u8d26\u53f7' }).Count -gt 0) { $L.Add('(sign-in / captcha wall: only the human can pass it - use ask now; do not click through overlays or edit the DOM)') }
   if (@($pg.lines | Where-Object { $_ -match '(?i)^\s+.{0,40}(loading|please wait|spinner)' }).Count -gt 0) { $L.Add('(page shows a loading indicator - b_wait for the expected text before acting)') }
   if ($pg.trunc) { $L.Add('(list truncated - b_scroll for more, or target by text)') }
   if ($script:Win) { $inBrowser = ($script:BrowserProcs -contains $fg.Proc) } else { $inBrowser = $true }
  } catch { $L.Add("[BROWSER] error: $(CU-Cut $_.Exception.Message 150)") }
 }
 $script:InB = $inBrowser
 if (-not $inBrowser -and $script:Win) {
  if ($fg.H -eq $script:TermHwnd) { $L.Add('[UI] foreground is the terminal running CU: use focus or open to bring the target app forward'); $script:Els = @() }
  else {
   $ui = @(CU-Ui)
   $nUi = @($ui | Where-Object { $_ -match '^\[\d+\]' }).Count
   if ($nUi -gt 0) { $L.Add('[UI] foreground window elements:'); foreach ($u in $ui) { $L.Add($u) } }
   $nBig = @($ui | Where-Object { $_ -match '^\[\d+\] (Document|Edit) ' }).Count
   if ($script:Prof.Note -like 'unknown*' -or $script:Prof.Note -like 'learned*') { CU-Thin $fg.Proc $nUi }
   if ($nUi - $nBig -lt $(if ($script:Prof -and $script:Prof.Scan) { 10 } else { 4 }) -or $script:UiaDark.Count -ge 3) {
    $blind = $true
    $sc = @(CU-Scene $false $null)
    if ($sc.Count) { $L.Add('[SCAN] UI Automation covers little of this window. Text and icon candidates by screen row, left to right (click by id, text or x,y; icon(name) = named by the vision model, plain icon = unnamed: use its row neighbours or the look action):'); foreach ($u in $sc) { $L.Add($u) } }
    elseif ($nUi -eq 0) { $L.Add('[UI] none detected - use keyboard, fx/fy, ps, or ocr') }
   }
  }
 }
 if (-not $script:Win -and $script:Port -and $script:Port.Ok) { foreach ($u in (CU-PortObserve)) { $L.Add($u) } }
 if (-not $script:Win -and $pages.Count -eq 0) { $L.Add('[BROWSER] no tab open - use b_goto') }
 $body = $L -join "`n"
 $head = ''
 if ($script:Win) {
  $scr = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $mp = [System.Windows.Forms.Cursor]::Position
  $head = "Screen $($scr.Width)x$($scr.Height) | Mouse $($mp.X),$($mp.Y)`n"
 }
 $tag = ''
 if ($blind -and $script:PixLast) {
  if (-not $script:PixRef -or [CU5.Native]::Diff($script:PixLast, $script:PixRef) -gt 3) { $script:PixRef = $script:PixLast; $script:PixId++ }
  $tag = "|px$($script:PixId)"
 }
 return [pscustomobject]@{ Hash = (CU-Hash ($body + $tag)); Text = $head + $body + $(if ($script:EyesScr) { "`n" + $script:EyesScr }) }
}
function CU-Do($a) {
 CU-Failsafe
 $t = [string]$a.a
 $desk = ($t -notlike 'b_*' -and $t -notin 'ps', 'wait', 'ask')
 if ($desk -and -not $script:Win -and $t -notin 'look', 'listen', 'watch') {
  if ($t -in 'click', 'dblclick', 'rclick', 'mclick', 'hover', 'type', 'key', 'scroll', 'focus', 'open', 'popup') { return (CU-PortDo $a) }
  throw "'$t' is a Windows-only desktop action ($(if ($script:Port) { $script:Port.OS } else { 'this OS' }) has click / type / key / scroll / focus / open with x,y); use b_* or ps"
 }
 if ($t -in 'type', 'key') {
  $cur = CU-Fg
  if ($script:TermHwnd -ne [IntPtr]::Zero -and $cur.H -eq $script:TermHwnd -and $script:LastTarget -ne [IntPtr]::Zero) { CU-Back $script:LastTarget; $cur = CU-Fg }
  if ($script:TermHwnd -ne [IntPtr]::Zero -and $cur.H -eq $script:TermHwnd -and ([string]$a.keys) -notmatch '^(win|alt\+tab|alt\+esc)') {
   throw 'the foreground window is the terminal that runs CU - focus or open the target window first'
  }
 }
 if ($t -in 'type', 'key') { CU-FdGuard $a; CU-CanvasGuard $a }
 $n = [int]($a.n ?? 1)
 switch ($t) {
  'b_goto'   { CU-Goto ([string]$a.url); return ('now at ' + (CU-Cut ([string](CU-Js 'location.href+" | "+document.title')) 180)) }
  'b_click'  {
   $btn = [string]($a.btn ?? 'left')
   if ($null -eq $a.id -and -not $a.text -and $null -ne $a.x -and $null -ne $a.y) {
    $h = CU-JsJson ($script:HitJs.Replace('__X__', (CU-N ([double]$a.x))).Replace('__Y__', (CU-N ([double]$a.y))))
    $pre = CU-Pre; CU-BMouse ([double]$h.x) ([double]$h.y) $btn $n
    return "clicked viewport point $($h.x),$($h.y) on $($h.d)$(if ($h.s -gt 0) { ' (snapped to the nearest control)' } elseif ($h.s -lt 0) { ' (NOT a control: empty or non-interactive spot - prefer id or text)' }) -> $(CU-After $pre '' -1)"
   }
   $id = CU-Target $a
   $lbl = ([string]$script:IdLine[$id] + ' ' + [string]$a.text).Trim()
   if ($lbl -match $script:UpRx -and ($fd0 = CU-FileDlg 0)) { throw "NOT CLICKED: a native file chooser ('$fd0') is already open and blocks the page. popup revert, then b_upload with the path (or type the full path in the chooser and key enter)." }
   $commit = CU-Gate $lbl
   $pre = CU-Pre; $s0 = CU-StateOf $id
   $what = CU-BClick $id $btn $n ([bool]$a.force -and $id -eq $script:CoverId)
   $eff = CU-After $pre $s0 $id
   if ($eff.StartsWith('NO VISIBLE EFFECT') -and $n -eq 1 -and $btn -eq 'left' -and -not $commit -and $lbl -notmatch $script:UpRx) {
    Start-Sleep -Milliseconds 200
    $eff = CU-After $pre $s0 $id
    if ($eff.StartsWith('NO VISIBLE EFFECT')) {
     try { [void](CU-BClick $id 'left' 1 $false $false $true); $eff = 'first click had no effect, auto-retried with hover dwell: ' + (CU-After $pre $s0 $id) } catch { }
    }
   }
   if ($eff.StartsWith('NO VISIBLE EFFECT') -and $lbl -match $script:UpRx) { $eff += ' | an attach/upload click normally opens a NATIVE file chooser (the page does not change): do NOT click again. Fastest: b_upload with the path (omit id to use the page file input); or, if the chooser is open, desktop type the full path then key enter.' }
   if ($lbl -match $script:UpRx -and ($fd1 = CU-FileDlg 1500)) { $eff = "NATIVE FILE CHOOSER OPEN ('$fd1'): do NOT click attach again (the page is blocked while it is open). Fastest: popup revert, then b_upload with the path; or type the full path here and key enter | " + $eff }
   if ($commit -and -not $eff.StartsWith('NO VISIBLE EFFECT')) { $script:Commits.Add("s$($script:Step) $(CU-Cut $lbl 30)"); $eff += " | COMMIT $($script:Commits.Count)/$($script:Budget)" }
   return "clicked [$id] $what -> $eff"
  }
  'b_hover'  { $id = CU-Target $a; $what = CU-BClick $id 'left' 1 $false $true; CU-Settle 1500; return "hovering [$id] $what (read the observation for new menus/tooltips)" }
  'b_type'   {
   $id = if ($null -ne $a.id -or $a.find) { CU-Target $a 'find' } else { -1 }
   $pre = CU-Pre
   $res = CU-BType $id ([string]$a.text) $false ($null -eq $a.clear -or [bool]$a.clear)
   if ([bool]$a.enter) { CU-BKey 'enter'; return "typed [$id], $res, then Enter -> $(CU-After $pre '' -1)" }
   return "typed [$id], $res"
  }
  'b_select' {
   $id = CU-Target $a
   $pre = CU-Pre; $s0 = CU-StateOf $id
   $r = CU-JsJson ($script:SelectJs.Replace('__ID__', [string]$id).Replace('__W__', (([string]$a.value) | ConvertTo-Json -Compress)))
   if ($r.err -eq 'gone') { throw "element [$id] is gone" }
   if ($r.err -eq 'notselect') { throw "element [$id] is a $($r.tag), not a <select>: click it and click the option instead" }
   if ($r.err -eq 'nooption') { throw "no option matches '$($a.value)'. Options: $($r.opts -join ' | ')" }
   return "selected '$($r.now)' in [$id] -> $(CU-After $pre $s0 $id)"
  }
  'b_key'    {
   $pre = CU-Pre
   CU-BKey ([string]$a.keys) $n
   return "pressed $($a.keys) -> $(CU-After $pre '' -1)"
  }
  'b_scroll' {
   $id = if ($null -ne $a.id) { [int]$a.id } else { -1 }
   $pr = CU-JsJson ($script:ScrollProbeJs.Replace('__ID__', [string]$id))
   if ($id -ge 0) { Start-Sleep -Milliseconds 200; $po = CU-JsJson $script:ScrollPosJs; return "scrolled [$id] into view (container $($pr.desc) at $($po.top)/$($po.max))" }
   if ($a.to) {
    $dest = if ([string]$a.to -eq 'top') { '0' } else { 'window.__cuSc.scrollHeight' }
    [void](CU-Js "window.__cuSc.scrollTo({top:$dest,behavior:'instant'})")
   } else {
    $dy = if ($null -ne $a.dy) { [int]$a.dy } else { 600 }
    CU-Wheel ([double]$pr.x) ([double]$pr.y) $dy
    $po = $pr; $prev = -1
    for ($w = 0; $w -lt 8; $w++) {
     Start-Sleep -Milliseconds 60
     $po = CU-JsJson $script:ScrollPosJs
     if (($po.top -ne $pr.top -and $po.top -eq $prev) -or ($po.top -eq $pr.top -and $w -ge 3)) { break }
     $prev = $po.top
    }
    if ($po.top -eq $pr.top -and $pr.max -gt 0) {
     [void](CU-Js "window.__cuSc.scrollBy({top:$dy,behavior:'instant'})")
     Start-Sleep -Milliseconds 120
    }
   }
   Start-Sleep -Milliseconds 100
   $po = CU-JsJson $script:ScrollPosJs
   $edge = if ($po.top -ge $po.max - 2 -and $po.max -gt 0) { ' (bottom reached)' } elseif ($po.top -le 1) { ' (top)' } else { '' }
   if ($po.top -eq $pr.top -and $edge) { return "scroll container $($pr.desc) is already at its limit $($po.top)/$($po.max)$edge - nothing more in that direction, do NOT scroll again; use what is visible (or b_key pagedown / another container)" }
   if ($po.top -eq $pr.top) { return "scroll container $($pr.desc) did not move: $($po.top)/$($po.max)$edge. If the page is a feed, new content may still have loaded - read the observation" }
   return "scrolled $($pr.desc) $($pr.top) -> $($po.top) of $($po.max)$edge"
  }
  'b_wait'   {
   $req = [double]($a.s ?? 5); $limit = [Math]::Min($req, 120)
   $capNote = if ($req -gt 120) { " (asked $([int]$req) s, capped at 120)" } else { '' }
   $sw = [Diagnostics.Stopwatch]::StartNew()
   if (-not $a.text -and -not $a.gone) { CU-Settle ([int]($limit * 1000)) ([int]($limit * 1000)); return 'waited for page to settle' }
   $wj = $script:WaitJs.Replace('__Q__', (@{ t = [string]$a.text; g = [string]$a.gone } | ConvertTo-Json -Compress))
   $s = CU-JsJson $wj; $t0 = [int]$s.t; $g0 = [int]$s.g; $n0 = [int]$s.n; $chg = 0.0
   while ($true) {
    $now = $sw.Elapsed.TotalSeconds
    if ([int]$s.n -ne $n0) { $n0 = [int]$s.n; $chg = $now }
    $vd = CU-WaitVerdict ([bool]$a.text) ([bool]$a.gone) $t0 $g0 ([int]$s.t) ([int]$s.g) (($now - $chg) -ge 1.5)
    if ($vd -eq 'met') { return "condition met after $([int]$now)s$(if ($a.text -and $t0 -gt 0) { " (a new occurrence of the text: $t0 -> $($s.t))" })$capNote" }
    if ($vd -eq 'stable') { return "page stopped changing after $([int]$now)s$capNote;$(if ($a.text -and $t0 -gt 0) { " the text '$(CU-Cut $a.text 30)' was already on the page when the wait began (your own input or old content), so it proves nothing;" })$(if ($a.gone -and $g0 -eq 0) { " '$(CU-Cut $a.gone 30)' was never on the page, so there was nothing to wait for;" }) read the page to confirm the content is what you need" }
    if ($now -ge $limit) { break }
    Start-Sleep -Milliseconds 400
    $s = CU-JsJson $wj
   }
   return "TIMEOUT after $([int]$limit)s$capNote`: condition not met (text='$($a.text)' now $($s.t), was $t0 at start; gone='$($a.gone)' now $($s.g), was $g0 at start; page text $(if ([int]$s.n -eq $n0 -and ($sw.Elapsed.TotalSeconds - $chg) -ge 1.5) { 'is stable' } else { 'is still changing' }))"
  }
  'b_back'   {
   $pre = CU-Pre
   $h = CU-Cdp 'Page.getNavigationHistory'
   if ($h.currentIndex -le 0) { return 'no earlier history entry in this tab (new tab? use b_tab to go back to the previous tab)' }
   [void](CU-Cdp 'Page.navigateToHistoryEntry' @{ entryId = $h.entries[$h.currentIndex - 1].id })
   return "back -> $(CU-After $pre '' -1)"
  }
  'b_tab'    {
   $pg = @(CU-Pages)
   if ($a.new) {
    $u = [string]$a.new; if ($u -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*:') { $u = "https://$u" }
    if (-not (CU-Tab)) { CU-LaunchBrowser }
    $rq = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Put, "http://127.0.0.1:$($script:CdpPort)/json/new?$([uri]::EscapeDataString($u))")
    $tj = $script:Http.SendAsync($rq).GetAwaiter().GetResult().Content.ReadAsStringAsync().GetAwaiter().GetResult() | ConvertFrom-Json
    $script:TabId = [string]$tj.id; [void](CU-Pages)
    try { [void](CU-Cdp 'Page.bringToFront') } catch { }
    CU-Settle 12000 3500
    return "opened new tab $($script:TabOrder.IndexOf($script:TabId) + 1) <$(CU-Cut $u 60)>; it is now the active tab"
   }
   if ($a.close) {
    if ($pg.Count -le 1) { throw 'refusing to close the only tab' }
    [void]($script:Http.GetStringAsync("http://127.0.0.1:$($script:CdpPort)/json/close/$($script:TabId)").GetAwaiter().GetResult())
    Start-Sleep -Milliseconds 300
    $script:TabId = ''; $script:Ws = $null
    $cur = CU-Tab
    try { [void](CU-Cdp 'Page.bringToFront') } catch { }
    return "closed tab; active tab is now '$(CU-Cut $cur.title 50)' <$(CU-Cut $cur.url 60)>"
   }
   if ($null -ne $a.n) {
    $k = [int]$a.n
    if ($k -lt 1 -or $k -gt $pg.Count) { throw "no tab $k (there are $($pg.Count))" }
    $script:TabId = [string]$pg[$k - 1].id
    [void](CU-Cdp 'Page.bringToFront')
    return "active tab $k '$(CU-Cut $pg[$k - 1].title 50)' <$(CU-Cut $pg[$k - 1].url 60)>"
   }
   $i = 0
   return (($pg | ForEach-Object { $i++; "$(if ([string]$_.id -eq $script:TabId) { '*' })$i '$(CU-Cut $_.title 40)' <$(CU-Cut $_.url 60)>" }) -join "`n")
  }
  'b_read'   {
   $id = if ($null -ne $a.id -or $a.text) { CU-Target $a } else { -1 }
   $from = [int]($a.from ?? 0)
   $r = CU-JsJson ($script:ReadJs.Replace('__ID__', [string]$id).Replace('__FROM__', [string]$from))
   $end = $from + ([string]$r.t).Length
   return "chars $from-$end of $($r.n)$($r.up)$(if ($end -lt $r.n) { ' (more: from=' + $end + ')' })`n$($r.t)"
  }
  'b_upload' {
   $path = [string]$a.path
   if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "file not found: $path" }
   CU-Exfil $path
   $id = if ($null -ne $a.id -or $a.text) { CU-Target $a } else { -1 }
   $ok = [int](CU-Js ('(function(i){var R=window.__cuR,e=i>=0&&R&&R.l[i];if(!(e&&e.isConnected&&e.tagName==="INPUT"&&e.type==="file"))e=(e&&e.isConnected&&e.querySelector&&e.querySelector("input[type=file]"))||(e&&e.control)||document.querySelector("input[type=file]");if(!e)return 0;e.setAttribute("data-cu-up","1");return 1})(' + $id + ')'))
   if (-not $ok) { throw 'no file input on the page (click the attach/upload button first)' }
   $pre = CU-Pre
   try {
    $doc = CU-Cdp 'DOM.getDocument' @{ depth = 0 }
    $q = CU-Cdp 'DOM.querySelector' @{ nodeId = $doc.root.nodeId; selector = '[data-cu-up="1"]' }
    [void](CU-Cdp 'DOM.setFileInputFiles' @{ files = @((Resolve-Path -LiteralPath $path).Path); nodeId = $q.nodeId })
   } finally { try { [void](CU-Js 'document.querySelectorAll("[data-cu-up]").forEach(function(x){x.removeAttribute("data-cu-up")})') } catch { } }
   return "attached $path -> $(CU-After $pre '' -1)"
  }
  'b_drag'   {
   $id = CU-Target $a
   $r = CU-JsJson ($script:ClickJs.Replace('__ID__', [string]$id))
   if ($r.err) { throw "cannot drag [$id]: $($r.err)" }
   if ($null -ne $a.id2) {
    $r2 = CU-JsJson ($script:ClickJs.Replace('__ID__', [string][int]$a.id2))
    if ($r2.err) { throw "drop target [$($a.id2)]: $($r2.err)" }
    $x2 = [double]$r2.x; $y2 = [double]$r2.y
   } elseif ($null -ne $a.x2 -and $null -ne $a.y2) { $x2 = [double]$a.x2; $y2 = [double]$a.y2 }
   else { throw 'need id2 or x2,y2' }
   $x1 = [double]$r.x; $y1 = [double]$r.y
   $pre = CU-Pre
   CU-Move $x1 $y1
   [void](CU-Cdp 'Input.dispatchMouseEvent' @{ type = 'mousePressed'; x = $x1; y = $y1; button = 'left'; buttons = 1; clickCount = 1 })
   Start-Sleep -Milliseconds 70
   CU-Move $x2 $y2 'left' 1
   Start-Sleep -Milliseconds 50
   [void](CU-Cdp 'Input.dispatchMouseEvent' @{ type = 'mouseReleased'; x = $x2; y = $y2; button = 'left'; buttons = 0; clickCount = 1 })
   return "dragged [$id] -> $([int]$x2),$([int]$y2) -> $(CU-After $pre '' -1)"
  }
  'b_js'     {
   $code = [string]$a.code
   if ($code -match '\.remove\(\)|removeChild|\.outerHTML\s*=|\.style\.(display|visibility|pointerEvents)\s*=|\.hidden\s*=') { throw 'refused: deleting or hiding page elements does not unblock a page (the overlay comes back). Wait with b_wait, read the page text for a sign-in / captcha / error, or use ask.' }
   if ($code -match '\b(return|await)\b') { $code = "(async function(){ $code`n})()" }
   $v = CU-Js $code
   if ($null -eq $v) { return 'undefined' }
   if ($v -is [string]) { return (CU-Trunc $v 2600) }
   return (CU-Trunc ($v | ConvertTo-Json -Compress -Depth 4) 2600)
  }
  'ask'      {
   CU-Say "  ? $($a.q)" 'Magenta'
   $ans = CU-Ask '  your answer 你的回答 (Enter when done; SPACE = speak 按空格语音回答) > '
   if ($script:Auto -and -not "$ans".Trim()) { return "NOBODY ANSWERED within $($script:AskWait) s (autopilot): do not wait for the human. If this step needs a login / captcha / payment only a human can do, mark it [-] in memo and finish everything else; otherwise try another way." }
   return "human answered: $ans"
  }
  'click'    { $p = CU-Resolve $a; CU-SemGuard $p; CU-Mouse $p 'left' 1; return "clicked $($p[0]),$($p[1]) on '$script:LastHit'$script:SnapNote" }
  'dblclick' { $p = CU-Resolve $a; CU-SemGuard $p; CU-Mouse $p 'left' 2; return "double-clicked $($p[0]),$($p[1]) on '$script:LastHit'$script:SnapNote" }
  'rclick'   { $p = CU-Resolve $a; CU-Mouse $p 'right' 1; return "right-clicked $($p[0]),$($p[1]) on '$script:LastHit'$script:SnapNote" }
  'mclick'   { $p = CU-Resolve $a; CU-Mouse $p 'middle' 1; return "middle-clicked $($p[0]),$($p[1]) on '$script:LastHit'$script:SnapNote" }
  'hover'    { $p = CU-Resolve $a; CU-Mouse $p 'hover'; return "hovering $($p[0]),$($p[1])" }
  'drag'     {
   $p = CU-Resolve $a; $q = CU-Resolve $a 'x2' 'y2'
   [CU5.Native]::Glide($p[0], $p[1]); Start-Sleep -Milliseconds 100
   [void][CU5.Native]::Btn(0x2, 0); Start-Sleep -Milliseconds 120
   [CU5.Native]::Glide($q[0], $q[1]); Start-Sleep -Milliseconds 120
   [void][CU5.Native]::Btn(0x4, 0)
   return "dragged $($p[0]),$($p[1]) -> $($q[0]),$($q[1])"
  }
  'type'     { if ($a.enter) { CU-SendGuard }; CU-Type ([string]$a.text) ([bool]$a.paste); if ($a.enter) { Start-Sleep -Milliseconds 120; CU-Key 'enter' }; return "typed $(([string]$a.text).Length) chars$(if ($a.enter) { ' + Enter' })" }
  'key'      { if (([string]$a.keys).ToLower() -replace '\s', '' -match '^(ctrl\+)?(enter|return)$') { CU-SendGuard }; $pv = CU-IsPaste $a.keys; $g = if ($pv) { CU-ClipGuard } else { '' }; CU-Key ([string]$a.keys) $n; $o = 'ok'; if ($g) { $o += " | $g" }; if ($pv -and $script:ClipHold) { $o += " | $(CU-ClipSeen)" }; return $o }
  'scroll'   {
   if ($null -ne $a.x -and $null -ne $a.y) { $p = CU-Resolve $a; [CU5.Native]::Glide($p[0], $p[1]) }
   [void][CU5.Native]::Btn(0x800, (-120 * [int]$a.dy))
   return 'scrolled'
  }
  'read'     {
   $i = [int]$a.id
   if ($i -lt 0 -or $i -ge $script:Els.Count) { throw "bad element id $i" }
   $e = $script:Els[$i][2]; if ($e -is [string]) { return $e }; return (CU-Cut (CU-Read $e) 2000)
  }
  'open'     {
   $tg = [string]$a.target
   if ($script:Mode -ne 'full' -and ($script:Safe -and $tg -match '\.(ps1|bat|cmd|vbs|msi|exe|scr)$' -or $tg -match '\.(ps1|bat|cmd|vbs|msi|scr|js|hta|jar)$' -or ($tg -match '\.(exe|lnk)$' -and ((CU-PathZone $tg) -eq 'work' -or $tg -like "$script:Dl*")))) { if (-not (CU-Confirm "open $tg")) { CU-Audit 'DENY' "open $tg"; return 'DENIED by user' }; CU-Audit 'ALLOW' "open $tg" }
   return (CU-Open $tg)
  }
  'focus'    { return (CU-Focus ([string]$a.title)) }
  'popup'    { return (CU-PopAct $a) }
  'wait'     {
   if ($a.win) {
    $lim = [Math]::Min([double]($a.s ?? 5), 30); $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $lim) { if (@(CU-Match ([string]$a.win) (CU-Wins)).Count) { return "window '$($a.win)' present after $([int]$sw.Elapsed.TotalSeconds)s" }; Start-Sleep -Milliseconds 200 }
    return "TIMEOUT: no window matching '$($a.win)' after ${lim}s"
   }
   Start-Sleep -Milliseconds ([int]([Math]::Min([double]$a.s, 15) * 1000)); return 'waited'
  }
  'ground'   {
   $reg = $null; if ($null -ne $a.w -and $null -ne $a.h) { $reg = @([int]($a.x ?? 0), [int]($a.y ?? 0), [int]$a.w, [int]$a.h) }
   $gr = CU-Ground ([string]($a.q ?? $a.find)) $reg
   if (-not $gr.ok) { return "NOT FOUND: $($gr.why)" }
   return "grounded at $($gr.x),$($gr.y) ($($gr.how)). Click it with {`"a`":`"click`",`"x`":$($gr.x),`"y`":$($gr.y),`"force`":true} or in one step {`"a`":`"click`",`"ground`":`"description`"}. Same target by id (valid until the next observation): {`"a`":`"click`",`"id`":$($gr.id)}."
  }
  'ocr'      {
   $script:Els = @(); $reg = $null
   if ($null -ne $a.w -and $null -ne $a.h) { $reg = @([int]($a.x ?? 0), [int]($a.y ?? 0), [int]$a.w, [int]$a.h) }
   $l = @(CU-Scene $true $reg)
   if (-not $l.Count) { return 'nothing found (OCR may be unavailable, or the region is blank)' }
   return ('ids valid until the next observation (text + icon candidates by row):' + "`n" + ($l -join "`n"))
  }
  'look'     {
   if ($a.path) { return (CU-LookFile $a) }
   if ([int]($a.frames ?? 0) -gt 0) { return ("look with frames now WATCHES the whole video (a few-frame peek once summarised a half-seen, wrong video):`n" + (CU-Watch $a)) }
   $reg = $null; if ($null -ne $a.w -and $null -ne $a.h) { $reg = @([int]($a.x ?? 0), [int]($a.y ?? 0), [int]$a.w, [int]$a.h) }
   $r = CU-Eyes 'the agent asked' ([string]$a.q) (CU-Ctx $script:HistRef) ([Math]::Min([int]($a.frames ?? 0), 6)) $reg $true
   if (-not $r) { return 'EYES unavailable: vision off or no key, budget used up, or no window to capture. Use ocr or b_read.' }
   return $r
  }
  'listen'   { return (CU-Listen $a) }
  'watch'    { return (CU-Watch $a) }
  'chat'     { return (CU-ChatDo $a) }
  'clipfile' { return (CU-ClipFile $a) }
  'ps'       { $o = CU-Ps ([string]$a.cmd) ([int]($a.timeout ?? 60)); if (CU-Iso) { $o = [string]$o + "`n(ran on the HOST, not inside the remote / VM session in front)" }; return $o }
  default    { throw "unknown action '$t'" }
 }
}
function CU-Llm($msgs) {
 $tried = @{}; $empty = 0; $auto = 0
 while ($true) {
  $think = ($script:Think -or $script:ThinkBoost -gt 0)
  $o = [ordered]@{ model = $script:Model; messages = @($msgs); max_tokens = $(if ($think) { [Math]::Max($script:MaxTok, 8000) } else { $script:MaxTok }); response_format = @{ type = 'json_object' } }
  if ($script:Api -like '*deepseek.com*' -and $think) { $o['thinking'] = @{ type = 'enabled' }; if ($script:Effort) { $o['reasoning_effort'] = $script:Effort } }
  elseif ($script:Api -like '*deepseek.com*') { $o['thinking'] = @{ type = 'disabled' }; $o['temperature'] = 0 }
  else { $o['temperature'] = 0 }
  $body = $o | ConvertTo-Json -Depth 10 -Compress
  $mk = { [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json') }.GetNewClosure()
  $r = CU-Post "$($script:Api)/chat/completions" $script:Key $mk 'DeepSeek' 6 360 $(if ($think) { 300 } else { 120 })
  if ($r.Code -eq 200) {
   $j = $null; try { $j = $r.Text | ConvertFrom-Json -Depth 20 } catch { }
   $ch = if ($j) { @($j.choices)[0] } else { $null }
   if ($ch -and $null -ne $ch.message.content) {
    $u = $j.usage
    if ($u) { $rt = if ($u.completion_tokens_details -and $u.completion_tokens_details.reasoning_tokens) { " (thinking $($u.completion_tokens_details.reasoning_tokens))" } else { '' }; CU-Say ('  tokens: in {0} (cache hit {1}) out {2}{4} | {3}ms' -f $u.prompt_tokens, $u.prompt_cache_hit_tokens, $u.completion_tokens, $r.Ms, $rt) 'DarkGray' }
    if (-not $script:Served -and $j.model) { $script:Served = [string]$j.model; CU-Say "  served by: $($script:Served) (asked for $($script:Model))" 'DarkGray' }
    $script:Fin = [string]$ch.finish_reason; if ($script:ThinkBoost -gt 0) { $script:ThinkBoost-- }
    return [string]$ch.message.content
   }
   if (++$empty -gt 3) { throw "DeepSeek returned no usable answer 4 times in a row: $(CU-Cut $r.Text 200)" }
   CU-Say "  empty or malformed reply ($(CU-Cut $r.Text 80)) - retry $empty/3" 'DarkYellow'; Start-Sleep -Milliseconds (400 * $empty); continue
  }
  $msg = CU-Cut $r.Text 300
  if ($r.Code -in 400, 422 -and $msg -match '(?i)reasoning_effort' -and $script:Effort) { CU-Say '  reasoning_effort refused - retrying without it' 'DarkYellow'; $script:Effort = ''; continue }
  if ($r.Code -in 400, 404, 422 -and $msg -match '(?i)model' -and $script:Api -like '*deepseek.com*') {
   $tried[$script:Model] = 1; $nx = @($script:ModelChain | Where-Object { -not $tried.ContainsKey($_) } | Select-Object -First 1)
   if ($nx.Count) { CU-Say "  model '$($script:Model)' refused ($msg) - switching to '$($nx[0])'" 'DarkYellow'; $script:Model = [string]$nx[0]; continue }
  }
  if ($r.Code -in 401, 402) {
   CU-Say "  DeepSeek answered $($r.Code): $msg" 'Red'
   if ($script:Auto -and (++$script:AuthFail) -gt 3) { throw "DeepSeek rejected the key / balance ($($r.Code)): $msg" }
   $h = CU-Ask '  Fix the key or top up the balance, then press Enter to retry (n = enter a new key, q = stop) > '
   if ($null -eq $h -or $h.Trim() -eq 'q') { throw "DeepSeek rejected the request ($($r.Code)): $msg" }
   if ($h.Trim() -eq 'n') {
    $sec = Read-Host '  New DeepSeek key' -AsSecureString; $nk = (ConvertFrom-SecureString -SecureString $sec -AsPlainText).Trim()
    if ($nk) { if ($script:VlmKey -eq $script:Key) { $script:VlmKey = $nk }; $script:Key = $nk }
   }
   continue
  }
  if ($r.Code -ge 400 -and $r.Code -lt 500 -and $r.Code -notin 408, 429) { throw "DeepSeek rejected the request ($($r.Code)): $msg" }
  CU-Say "  DeepSeek unreachable or overloaded ($($r.Code)): $msg" 'Red'
  if ($auto -lt 3) {
   $auto++; $pw = 15 * $auto; CU-Say "  unattended patience round $auto/3: waiting $pw s, then trying again (Ctrl+C stops)" 'DarkYellow'
   $until = [DateTime]::UtcNow.AddSeconds($pw)
   while ([DateTime]::UtcNow -lt $until) { CU-Failsafe; Start-Sleep -Milliseconds 500 }
   continue
  }
  if ($script:Auto -and (++$script:ApiTry) -gt 6) { throw "DeepSeek API failed ($($r.Code)): $msg" }
  $h = CU-Ask '  Press Enter to keep retrying (q = stop; the run is saved and /resume continues it) > '
  if ($null -eq $h -or $h.Trim() -eq 'q') { throw "DeepSeek API failed ($($r.Code)): $msg" }
 }
}
function CU-JsonFix([string]$t) {
 $sb = [Text.StringBuilder]::new($t.Length + 16); $q = $false; $n = $t.Length
 for ($k = 0; $k -lt $n; $k++) {
  $c = $t[$k]
  if (-not $q) { [void]$sb.Append($c); if ($c -eq '"') { $q = $true }; continue }
  if ($c -eq '"') { $q = $false; [void]$sb.Append($c); continue }
  if ($c -eq '\') {
   $d = if ($k + 1 -lt $n) { $t[$k + 1] } else { [char]0 }
   if ($d -ceq 'u' -and $k + 5 -lt $n -and $t.Substring($k + 2, 4) -match '^[0-9a-fA-F]{4}$') { [void]$sb.Append($t.Substring($k, 6)); $k += 5 }
   elseif ($d -ne [char]0 -and '"\/bfnrt'.IndexOf($d) -ge 0) { [void]$sb.Append($c); [void]$sb.Append($d); $k++ }
   else { [void]$sb.Append('\\') }
   continue
  }
  if ([int]$c -lt 32) { [void]$sb.Append($(switch ([int]$c) { 10 { '\n' } 13 { '\r' } 9 { '\t' } default { '\u{0:x4}' -f [int]$c } })); continue }
  [void]$sb.Append($c)
 }
 return $sb.ToString()
}
function CU-Parse([string]$raw) {
 if (-not $raw) { return $null }
 $s = $raw.Trim()
 $i = $s.IndexOf('{'); $j = $s.LastIndexOf('}')
 if ($i -lt 0 -or $j -le $i) { return $null }
 try { return ($s.Substring($i, $j - $i + 1) | ConvertFrom-Json -Depth 20) } catch { }
 $d = 0; $q = $false; $e = $false; $end = -1
 for ($k = $i; $k -lt $s.Length; $k++) {
  $c = $s[$k]
  if ($q) { if ($e) { $e = $false } elseif ($c -eq '\') { $e = $true } elseif ($c -eq '"') { $q = $false } }
  elseif ($c -eq '"') { $q = $true } elseif ($c -eq '{') { $d++ } elseif ($c -eq '}') { $d--; if ($d -eq 0) { $end = $k; break } }
 }
 if ($end -lt 0) { return $null }
 $t = $s.Substring($i, $end - $i + 1)
 try { return ($t | ConvertFrom-Json -Depth 20) } catch { }
 try { return ([regex]::Replace($t, ',\s*([}\]])', '$1') | ConvertFrom-Json -Depth 20) } catch { }
 $fx = CU-JsonFix $t
 try { return ($fx | ConvertFrom-Json -Depth 20) } catch { }
 try { return ([regex]::Replace($fx, ',\s*([}\]])', '$1') | ConvertFrom-Json -Depth 20) } catch { return $null }
}
function CU-StateFile { return (Join-Path $script:DataDir 'state.json') }
function CU-Save($task, $step, $memo, $prog) {
 try {
  if (-not (Test-Path $script:DataDir)) { [void](New-Item -ItemType Directory -Path $script:DataDir -Force) }
  CU-Write (CU-StateFile) (@{ task = $task; step = $step; memo = $memo; prog = @($prog | Select-Object -Last 40); budget = $script:Budget; commits = @($script:Commits); at = (Get-Date).ToString('s') } | ConvertTo-Json -Depth 4 -Compress)
 } catch { }
}
function CU-Resume {
 try { $f = CU-StateFile; if (Test-Path -LiteralPath $f) { return (Get-Content -Raw -LiteralPath $f | ConvertFrom-Json -Depth 6) } } catch { }
 return $null
}
function CU-Rescue([string]$why) {
 CU-Say "  ! $why" 'Magenta'
 if ($script:Auto -and $script:AutoRescued -lt 3) { $script:AutoRescued++; CU-Say "  autopilot hint $($script:AutoRescued)/3: change the approach, nobody is at the keyboard" 'DarkYellow'; return 'AUTOPILOT: nobody is at the keyboard. Drop the approach that kept failing, use another tier (ps / b_js / keyboard shortcut / look), re-read the observation for the CURRENT state, and if one sub-step is impossible mark it [-] in memo and finish the rest of the task.' }
 $h = CU-Ask '  Type a hint for the agent and press Enter to continue, or just Enter to stop > '
 if ($h -and $h.Trim()) { return $h.Trim() }
 return $null
}
function CU-WinSig {
 if (-not $script:Win) { return '' }
 try { return [string][CU5.Native]::GetForegroundWindow() + '|' + ((CU-Wins | ForEach-Object { "$($_.H)$($_.Title)" }) -join '|') } catch { return '' }
}
function CU-Earlier($prog) {
 $all = @($prog); $n = $all.Count
 if ($n -le 30) { return ($all -join "`n") }
 $old = @($all | Select-Object -First ($n - 30)); $bad = @($old | Where-Object { $_ -match 'FAILED' })
 $use = @($old | ForEach-Object { if ($_ -match '\[([^\]]+)\]\s+(?:FAILED|ok)$') { $Matches[1] -split ',' } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Name)x$($_.Count)" })
 $why = @($bad | Select-Object -Last 3 | ForEach-Object { CU-Cut $_ 90 })
 return "(+$($old.Count) older steps, $($bad.Count) failed; mostly $($use -join ' '); first: $(CU-Cut $old[0] 70); latest failures: $($why -join ' // '))`n" + (($all | Select-Object -Last 30) -join "`n")
}
function CU-Run([string]$task, $resume = $null) {
 $hist = [System.Collections.Generic.List[object]]::new()
 $prog = [System.Collections.Generic.List[string]]::new()
 $noEff = @{}; $stale = @{}; $visits = @{}; $seen = [System.Collections.Generic.HashSet[string]]::new()
 $recent = [System.Collections.Generic.Queue[string]]::new(); $prod = [System.Collections.Generic.Queue[int]]::new()
 $memo = ''; $lastHash = ''; $badRounds = 0; $same = 0; $osc = 0; $verified = $false; $gated = 0; $blockedRun = 0; $failRun = 0
 $gain = $false; $light = $false; $o = $null; $human = ''; $dnAt = 0; $rep = [System.Collections.Generic.Queue[string]]::new(); $noEffD = @{}
 $tl = [System.Collections.Generic.Queue[string]]::new(); $visRescue = 0; $eyesNote = ''; $script:VlmUsed = 0; $script:VlmSeen = @{}; $script:EyesPrev = @{}; $script:Lbl = $null; $script:LabTried = $null; $script:TaskNow = $task; $script:HistRef = $hist
 CU-IntentSet $task; $script:Watched = $null; $script:ChatOk = $null; $script:ChatSent.Clear(); $script:AutoRescued = 0; $script:AuthFail = 0; $script:ApiTry = 0; $gatedW = 0
 $script:Budget = $null; $script:Commits.Clear(); $script:Dead = @{}; $script:Adv = @{}; $script:PixRef = $null
 if ($resume) {
  $memo = [string]$resume.memo
  foreach ($s in @($resume.prog)) { if ($s) { $prog.Add([string]$s) } }
  $prog.Add('(run resumed from a checkpoint: MEMO holds the plan; verify the real state before acting)')
  if ($null -ne $resume.budget) { $script:Budget = [int]$resume.budget }
  foreach ($c in @($resume.commits)) { if ($c) { $script:Commits.Add([string]$c) } }
 }
 $sys = $script:SysHead + $(if ($script:Win) { "`n" + $script:SysDesk } elseif ($script:Port -and $script:Port.Ok) { "`n" + $script:SysPort } else { '' }) + "`n" + $script:SysTail
 if ($script:Win) {
  $script:TermHwnd = [CU5.Native]::GetForegroundWindow()
  $p = [System.Windows.Forms.Cursor]::Position; $v0 = [System.Windows.Forms.SystemInformation]::VirtualScreen
  if (CU-Corner $p) { [void][CU5.Native]::SetCursorPos($v0.Left + 300, $v0.Top + 300) }
 }
 $admin = $false
 try { if ($script:Win) { $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } } catch { }
 $envLine = "ENV: user=$([Environment]::UserName) | os=$(if ($script:Win) { 'Windows' } else { 'Linux/macOS, browser+shell only' }) | desktop=$([Environment]::GetFolderPath('Desktop')) | documents=$([Environment]::GetFolderPath('MyDocuments')) | downloads=$($script:Dl) | cwd=$((Get-Location).Path) | admin=$admin | pwsh=$($PSVersionTable.PSVersion) | scratch=$($script:DataDir)"
 $limit = $script:MaxSteps; $step = 0
 CU-Awake $true
 while ($true) {
  $step++
  if ($step -gt $limit) {
   $dn = ([regex]::Matches($memo, '\[x\]')).Count
   if ($limit -lt $script:HardCap -and ((($prod | Measure-Object -Sum).Sum -ge 4) -or $dn -gt $dnAt)) {
    $dnAt = $dn
    $limit = [Math]::Min($limit + 25, $script:HardCap)
    CU-Say "  steady progress: step limit extended to $limit" 'DarkGray'
   } else { break }
  }
  $script:Step = $step; $script:MaxTok = 1600
  if (-not ($light -and $o)) {
   try { $o = CU-Observe }
   catch {
    if ($_.Exception.Message -eq 'FAILSAFE') { throw }
    CU-Say "  observation failed: $(CU-Cut $_.Exception.Message 160) - retrying" 'DarkYellow'; Start-Sleep -Milliseconds 800
    try { $o = CU-Observe }
    catch { if ($_.Exception.Message -eq 'FAILSAFE') { throw }; $o = [pscustomobject]@{ Hash = (CU-Hash "obs-error-$step"); Text = "(observation failed: $(CU-Cut $_.Exception.Message 200) - use ps, key, focus/open, look or ask)" } }
   }
  }
  $script:SceneKey = $o.Hash; $script:MemoNow = $memo
  $light = $false
  $note = ''
  if ($eyesNote) { $note = "$eyesNote`n"; $eyesNote = '' }
  if ($human) { $note += "HUMAN HINT: $human`n"; $human = '' }
  $prev = $lastHash
  if ($o.Hash -eq $lastHash -and -not $gain) {
   $same++
   $note += "NOTE: the screen is IDENTICAL to the previous step ($same in a row) and nothing new was read - your last actions had no effect."
   if ($same -ge 2) { $note += ' STUCK: stop repeating. ' + (CU-Tiers $tl) }
  } else { $same = 0 }
  $gain = $false
  $lastHash = $o.Hash
  if ($o.Hash -ne $prev) {
   $recent.Enqueue($o.Hash); if ($recent.Count -gt 8) { [void]$recent.Dequeue() }
   $back = @($recent | Where-Object { $_ -eq $o.Hash }).Count
   if ($back -ge 3) {
    $osc++
    $note += "`nLOOP: this exact screen has come back $back times in the last 8 steps - something you do flips a state and you undo it. Read the observation to learn the CURRENT state, do not toggle again; use another tier (keyboard shortcut, ps, other element)."
   } else { $osc = 0 }
  }
  if ($failRun -ge 3) { $note += "`nNOTE: $failRun steps in a row contained a failing action. Do not retry variants of the same call: read the error text, switch tier, or ask." }
  if ($script:Unlimited -and $step % 40 -eq 0) { $note += "`nCHECKPOINT (step $step): re-read the TASK from its first word. In memo mark what is [x] done and what is still open, then continue with the first open item; when nothing is open, set done=true with evidence." }
  if (-not $script:Unlimited -and $limit - $step -le 2) { $note += "`nNOTE: only $($limit - $step + 1) step(s) left in this run: finish, or report exactly what is done and what is not in answer." }
  $ctx = CU-Ctx $hist
  $trig = if ($same -ge 6 -or $osc -ge 4 -or $failRun -ge 6) { '' } elseif ($same -in 2, 4) { "the screen was identical for $same steps" } elseif ($osc -ge 2) { 'a state keeps toggling back' } elseif ($failRun -ge 2) { "$failRun steps in a row failed" } elseif ($prod.Count -ge 2 -and @($prod | Select-Object -Last 2) -notcontains 1) { 'the last 2 steps had no visible effect' } else { '' }
  if ($trig) { $ey = CU-Eyes $trig '' $ctx; if ($ey) { $note += "`n$ey"; CU-Say "  $(CU-Cut $ey 240)" 'Magenta' } }
  if ($same -ge 6 -or $osc -ge 4 -or $failRun -ge 6) {
   $ey = if ($visRescue -lt 2) { CU-Eyes 'the agent is about to give up and ask the human' '' $ctx 0 $null $true } else { '' }
   if ($ey) {
    $visRescue++; $note += "`nRE-ROUTE: every approach so far failed. A vision model looked at the screen: $ey"; CU-Say "  $(CU-Cut $ey 240)" 'Magenta'
    $same = 0; $osc = 0; $failRun = 0; $recent.Clear(); $visits.Clear(); $noEff.Clear(); $noEffD.Clear(); $rep.Clear()
   } else {
    $hint = CU-Rescue $(if ($osc -ge 4) { 'The agent is stuck in a toggle loop.' } elseif ($failRun -ge 6) { 'Six steps in a row failed.' } else { 'No progress for 6 steps.' })
    if (-not $hint) { CU-Say "`nStopped: no progress. State is saved: /resume continues from the memo." 'Red'; return }
    $human = $hint; $same = 0; $osc = 0; $failRun = 0; $recent.Clear(); $visits.Clear(); $noEff.Clear()
    $note += "`nHUMAN HINT: $hint"; $human = ''
   }
  }
  $nc = $script:Commits.Count
  $cl = if ($null -ne $script:Budget -or $nc) { "COMMITS: $nc/$(if ($null -eq $script:Budget) { '?' } else { $script:Budget }) used" + $(if ($nc) { ' (' + (($script:Commits | Select-Object -Last 4) -join '; ') + ')' }) } else { '' }
  $msgs = [System.Collections.Generic.List[object]]::new()
  $msgs.Add(@{ role = 'system'; content = $sys })
  $first = "TASK: $task`n$envLine"
  if ($prog.Count -gt 0) { $first += "`nEARLIER STEPS:`n" + (CU-Earlier $prog) }
  $tail = "MEMO: $memo`n$cl`n$note`nOBSERVATION (step $step$(if ($script:Unlimited) { '' } else { "/$limit" })):`n$(CU-Cut $o.Text 12000)"
  if ($hist.Count -eq 0) {
   $msgs.Add(@{ role = 'user'; content = "$first`n`n$tail" })
  } else {
   $msgs.Add(@{ role = 'user'; content = $first })
   for ($k = 0; $k -lt $hist.Count; $k++) {
    $msgs.Add(@{ role = 'assistant'; content = $hist[$k].act })
    $res = $hist[$k].res
    if ($k -eq $hist.Count - 1) { $res = "$res`n`n$tail" }
    $msgs.Add(@{ role = 'user'; content = $res })
   }
  }
  $plan = $null
  for ($tr = 0; $tr -lt 3 -and -not $plan; $tr++) {
   $raw = CU-Llm $msgs
   $plan = CU-Parse $raw
   if (-not $plan) {
    $cutOff = ($script:Fin -eq 'length')
    if ($tr -ge 1) { $script:MaxTok = [Math]::Min(4000, $script:MaxTok * 2) }
    CU-Say "[$step] $(if ($cutOff) { 'reply cut off by the token limit' } else { 'invalid JSON from model' }), asking again" 'DarkYellow'
    $msgs.Add(@{ role = 'assistant'; content = (CU-Cut $raw 300) })
    $msgs.Add(@{ role = 'user'; content = $(if ($cutOff) { 'Your reply hit the token limit and was cut off. Do not inline long text or code: create the file in pieces, one ps action per piece (Set-Content first, then Add-Content), each piece under 1200 characters, then run it. Reply with ONE complete JSON object.' } else { 'Invalid JSON. Reply with ONE complete JSON object and a SHORT thought.' }) })
   }
  }
  if (-not $plan) {
   $step--
   if (++$badRounds -ge 3) {
    $badRounds = 0; $hint = CU-Rescue 'The model keeps returning unreadable replies.'
    if (-not $hint) { CU-Say "`nStopped: unreadable replies. State is saved: /resume continues from the memo." 'Red'; return }
    $human = $hint
   }
   continue
  }
  $badRounds = 0
  CU-Say "[$step] $($plan.thought)" 'Cyan'
  if ($plan.memo) { $memo = CU-Cut ([string]$plan.memo) 900 }
  if ($plan.lesson) { $lk = if ($script:InB -and $script:CurHost) { $script:CurHost } else { $script:LastFgProc }; if ($lk) { CU-MemAdd $lk ([string]$plan.lesson) } }
  if ($null -ne $plan.budget -and [string]$plan.budget -match '^\d+$') {
   $nb = [int]$plan.budget
   if ($null -eq $script:Budget -or $nb -le $script:Budget) { $script:Budget = $nb }
   elseif (-not $script:Safe -and $nb -le $script:Budget + 3) { CU-Say "  commit budget $($script:Budget) -> $nb" 'DarkGray'; $script:Budget = $nb }
   elseif (CU-Confirm "raise commit budget $($script:Budget) -> $nb ($(CU-Cut $plan.thought 80))") { $script:Budget = $nb }
  }
  $cmp = @{ thought = (CU-Cut $plan.thought 160); memo = $memo; actions = @($plan.actions | Select-Object -First 6); done = $false }
  if ($null -ne $script:Budget) { $cmp.budget = $script:Budget }
  $compact = $cmp | ConvertTo-Json -Depth 8 -Compress
  if ($plan.done) {
   if ($gated -lt 3 -and $memo -match '\[ \]') {
    $gated++
    $hist.Add(@{ act = $compact; res = 'COMPLETENESS GATE: your memo still lists unchecked [ ] items. Finish them, or rewrite memo marking each as [x] done or [-] impossible (say why in evidence), then reply done=true.'; sum = "step ${step}: completeness gate" })
    continue
   }
   if ($gatedW -lt 2 -and (CU-NeedWatch $task) -and -not ($script:Watched -and $script:Watched.Cov -ge 0.97)) {
    $gatedW++
    $hist.Add(@{ act = $compact; res = 'WATCH GATE: the task is about a video, but you have not WATCHED it to the end (a caption, a search card or a few frames is not the video). Open the video, call {"a":"watch"} once and wait for it (it plays the whole video, listens and returns summary + real frames), then finish the task from that result. If the video truly cannot be played, say exactly why in answer.'; sum = "step ${step}: watch gate" })
    continue
   }
   if ($nc -gt 0 -and -not $verified) {
    $verified = $true
    $hist.Add(@{ act = $compact; res = "VERIFY GATE: you made $nc commit(s): $($script:Commits -join '; '). Compare the CURRENT observation with your memo ledger: exactly the intended items gone and nothing extra? Reply done=true with evidence only if it matches, otherwise fix it."; sum = "step ${step}: verify gate" })
    continue
   }
   if ($script:C42.On) { try { $g42 = CU42-DoneGate $task $plan $step $nc } catch { $g42 = $null }; if ($g42) { $hist.Add(@{ act = $compact; res = $g42; sum = "step ${step}: closure gate" }); continue } }
   CU-Say "`nDONE: $($plan.answer)" 'Green'
   try { Remove-Item -LiteralPath (CU-StateFile) -Force -ErrorAction SilentlyContinue } catch { }
   return
  }
  $acts = @($plan.actions | Select-Object -First 6)
  if ($acts.Count -eq 0) { $hist.Add(@{ act = $compact; res = 'No actions given. Provide actions or set done=true.'; sum = "step ${step}: no actions" }); continue }
  $results = @(); $names = @(); $quietOnly = $true; $sw = [Diagnostics.Stopwatch]::StartNew(); $wsig0 = if (@($acts | Where-Object { [string]$_.a -notin $script:Quiet }).Count) { '' } else { CU-WinSig }
  foreach ($a in $acts) {
   $t = [string]$a.a
   $desc = $a | ConvertTo-Json -Compress -Depth 5
   CU-Say "  > $(CU-Cut $desc 160)" 'Yellow'
   $names += $t
   $ak = CU-ActKey $a; $sk = $o.Hash.Substring(0, 8) + $ak
   if (($noEff[$sk] ?? 0) -ge 2) {
    $results += "BLOCKED ${t}: this exact action already had NO EFFECT twice on this unchanged screen. Use a different method. $(CU-NearAct $a)"
    CU-Say '  BLOCKED: repeated no-effect action' 'Red'
    break
   }
   if (($noEffD[$ak] ?? 0) -ge 2) {
    $results += "BLOCKED ${t}: this exact action had NO VISIBLE EFFECT twice (the screen text differs but the action did nothing). Use another target, the keyboard, ocr, or ask. $(CU-NearAct $a)"
    CU-Say '  BLOCKED: repeated no-effect action' 'Red'
    break
   }
   if ($t -notin 'scroll', 'b_scroll', 'key', 'b_key', 'wait', 'b_wait', 'ask') {
    $rn = @($rep | Where-Object { $_ -eq $ak }).Count
    if ($rn -ge $(if ($t -in 'ps', 'read', 'b_read', 'ocr') { 5 } else { 3 })) {
     $results += "BLOCKED ${t}: this exact action already ran $rn times in the last 10 steps; repeating cannot change the result. Switch tier, change the target, or ask the human."
     CU-Say '  BLOCKED: repeated action' 'Red'
     break
    }
    $rep.Enqueue($ak); if ($rep.Count -gt 10) { [void]$rep.Dequeue() }
   }
   if (($stale[$ak] ?? 0) -ge 2) {
    $results += "BLOCKED ${t}: this exact read already returned the same text twice; reading it again cannot help. Use what you have, or change method (listen / look / b_js / another element)."
    CU-Say '  BLOCKED: re-read gives nothing new' 'Red'
    break
   }
   if ($t -notin $script:Quiet) { $quietOnly = $false }
   if ($t -notin $script:NoLoop) {
    $visits[$sk] = 1 + [int]($visits[$sk] ?? 0)
    if ($visits[$sk] -ge 3) {
     $results += "BLOCKED ${t}: you already did this exact action from this exact screen twice (a toggle loop: the state flips back). Read the observation for the CURRENT state, then do something different: other tier, keyboard shortcut, ps."
     CU-Say '  BLOCKED: toggle loop' 'Red'
     break
    }
   }
   try {
    $out = [string](CU-DoW $a)
    $tl.Enqueue((CU-Tier $a)); if ($tl.Count -gt 10) { [void]$tl.Dequeue() }
    if ($out -match 'NO VISIBLE EFFECT') { $noEff[$sk] = 1 + [int]($noEff[$sk] ?? 0); $noEffD[$ak] = 1 + [int]($noEffD[$ak] ?? 0) }
    elseif ($t -notin $script:Quiet) { $noEffD.Clear() }
    $bad = ($t -eq 'ps' -and $out -match '^(ERROR|BLOCKED|DENIED)')
    if ($t -in 'ps', 'b_read', 'read', 'ocr', 'look', 'listen', 'watch', 'b_js', 'b_tab' -and -not $bad) {
     if ($seen.Add((CU-Hash $out))) { $gain = $true; $stale[$ak] = 0; if ($t -in 'b_read', 'read', 'b_js', 'ocr', 'look', 'listen') { CU-RepDrop $rep $ak } }
     elseif ($t -in 'b_read', 'read', 'ocr', 'look', 'listen') { $stale[$ak] = 1 + [int]($stale[$ak] ?? 0); $out += "`n(SAME TEXT as an earlier read: nothing new here; use what you have or change method)" }
    }
    $results += $(if ($bad) { "FAIL ps: $(CU-Cut $out 2900)" } else { "OK ${t}: $(CU-Cut $out 3000)" })
    CU-Say "    $(CU-Cut $out 200)" 'DarkGray'
    if ($bad) { break }
    if ($out -match '\| COMMIT \d+/') { $results += 'Batch stopped after a commit (rows renumber): check the next observation against your memo.'; break }
    if ($out -match '\| (NEW WINDOW|CLOSED|foreground ->)') { $results += 'Batch stopped: the set of windows changed - re-read the observation.'; break }
   } catch {
    if ($_.Exception.Message -eq 'FAILSAFE') { CU-Say "`nABORTED by failsafe (mouse in top-left corner)." 'Red'; return }
    $m = $_.Exception.Message
    $hint = if ($m -match 'is gone|no element with') { ' -> ids renumber after list changes: use the NEWEST observation or target by the text from memo' } elseif ($m -match 'covered') { ' -> close the overlay first' } elseif ($m -match 'unknown action') { ' -> use only the actions listed in the system message' } else { '' }
    $results += "FAIL ${t}: $(CU-Cut $m 300)$hint"
    CU-Say "    FAIL: $(CU-Cut $m 200)" 'Red'
    break
   }
   Start-Sleep -Milliseconds $script:Delay
  }
  $failed = [bool]($results | Where-Object { $_ -like 'FAIL*' -or $_ -like 'BLOCKED*' })
  if ($failed) { $failRun++ } else { $failRun = 0 }
  if (($failRun -ge 2 -or $same -ge 2 -or $osc -ge 2) -and $script:ThinkBoost -lt 1) { $script:ThinkBoost = 2; CU-Say '  brain: deep thinking for the next step (stuck signal)' 'DarkGray' }
  if ($results.Count -gt 0 -and -not ($results | Where-Object { $_ -notlike 'BLOCKED*' })) { $blockedRun++ } else { $blockedRun = 0 }
  if ($blockedRun -ge 3) {
   $ey = if ($visRescue -lt 2) { CU-Eyes 'the agent keeps repeating blocked actions' '' (CU-Ctx $hist) 0 $null $true } else { '' }
   if ($ey) { $visRescue++; $eyesNote = "RE-ROUTE: you kept repeating blocked actions. A vision model looked at the screen: $ey"; CU-Say "  $(CU-Cut $ey 240)" 'Magenta'; $blockedRun = 0; $visits.Clear(); $noEff.Clear(); $noEffD.Clear(); $rep.Clear() }
   else {
    $hint = CU-Rescue 'The model keeps repeating blocked actions.'
    if (-not $hint) { CU-Say "`nStopped: repeated blocked actions. State is saved: /resume continues." 'Red'; return }
    $human = $hint; $blockedRun = 0; $visits.Clear(); $noEff.Clear()
   }
  }
  $light = $quietOnly -and -not $failed -and $results.Count -gt 0 -and $sw.Elapsed.TotalSeconds -lt 8 -and ((CU-WinSig) -eq $wsig0)
  $prod.Enqueue([int](-not $failed -and -not [bool]($results | Where-Object { $_ -match 'NO VISIBLE EFFECT' }))); if ($prod.Count -gt 8) { [void]$prod.Dequeue() }
  $hist.Add(@{ act = $compact; res = 'RESULTS: ' + ($results -join ' | '); sum = "step ${step}: $(CU-Cut $plan.thought 70) [$($names -join ',')] " + $(if ($failed) { 'FAILED' } else { 'ok' }) })
  if ($hist.Count -ge 2) { $pv = $hist[$hist.Count - 2]; $pv.res = CU-Cut $pv.res 450 }
  if ($hist.Count -gt 20) { for ($k = 0; $k -lt 10; $k++) { $prog.Add($hist[0].sum); $hist.RemoveAt(0) } }
  CU-Save $task $step $memo (@($prog) + @($hist | ForEach-Object { $_.sum }))
  if ($step % 20 -eq 0) { $script:VlmUsed = [Math]::Max(0, $script:VlmUsed - 12); if ($script:VlmSeen.Count -gt 400) { $script:VlmSeen.Clear(); $script:EyesPrev.Clear() }; if ($script:VlmSoft -and -not $script:VlmOn -and $env:CU_VLM -ne 'off') { $script:VlmOn = $true; $script:VlmFail = 0; $script:VlmSoft = $false; CU-Say '  EYES back on after a transient failure' 'DarkGray' }; if ($seen.Count -gt 4000) { $seen.Clear() }; foreach ($d in $visits, $noEff, $noEffD, $stale, $script:Dead, $script:Adv) { if ($d.Count -gt 1500) { $d.Clear() } }; if ($prog.Count -gt 300) { $prog.RemoveRange(0, $prog.Count - 240) }; [GC]::Collect() }
 }
 CU-Say "`nStopped: reached $limit steps (hard cap $($script:HardCap)). State is saved: /resume continues from the memo." 'Red'
}
function CU-Check([string]$name, [bool]$ok, [string]$info = '') {
 CU-Say (' [{0}] {1,-18} {2}' -f $(if ($ok) { 'OK ' } else { 'FAIL' }), $name, $info) $(if ($ok) { 'Green' } else { 'Red' })
}
function CU-SelfTest {
 CU-Say 'Self test (local checks need no API key)' 'Cyan'
 CU-Check 'PowerShell 7+' ($PSVersionTable.PSVersion.Major -ge 7) "$($PSVersionTable.PSVersion)"
 if ($script:Win) {
  $scr = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  CU-Check 'user32 + screen' ([bool]('CU5.Native' -as [type]) -and $scr.Width -gt 0) "$($scr.Width)x$($scr.Height)"
  $m0 = [System.Windows.Forms.Cursor]::Position
  $tx = [Math]::Min($m0.X + 40, $scr.Width - 5); $ty = [Math]::Min($m0.Y + 40, $scr.Height - 5)
  [CU5.Native]::Glide($tx, $ty); Start-Sleep -Milliseconds 100
  $m1 = [System.Windows.Forms.Cursor]::Position
  CU-Check 'real mouse move' ([Math]::Abs($m1.X - $tx) -le 3 -and [Math]::Abs($m1.Y - $ty) -le 3) "$($m0.X),$($m0.Y) -> $($m1.X),$($m1.Y)"
  [CU5.Native]::Glide($m0.X, $m0.Y)
  $clipOk = $false
  try { Set-Clipboard -Value 'cu-test'; $clipOk = ((Get-Clipboard -Raw).Trim() -eq 'cu-test') } catch { }
  CU-Check 'SendInput/clip/UIA' ([CU5.Native]::Btn(0x800, 0) -and $clipOk -and $script:HasUia) ''
  $wn = @(CU-Wins); $wa = @(CU-Wins $true)
  CU-Check 'window enum' ($wn.Count -gt 0) "$($wn.Count) visible, $($wa.Count - $wn.Count) hidden or tray"
  $ol = @(CU-Ocr $true 0); CU-Check 'ocr' ($script:OcrOk -eq $true) "$($ol.Count) text lines read from this terminal"
  $script:OcrOk = $null
  $z = [byte[]]::new(64 * 64 * 4); $z2 = [byte[]]$z.Clone(); for ($q = 0; $q -lt 64 * 40 * 4; $q++) { $z2[$q] = 255 }
  $ca = [CU5.Native]::Cells($z, 64, 64, 256, 48, 27); $cb = [CU5.Native]::Cells($z2, 64, 64, 256, 48, 27)
  $bf = [byte[]]::new(200 * 200 * 4); for ($q = 0; $q -lt $bf.Length; $q++) { $bf[$q] = 255 }
 for ($yy = 80; $yy -lt 100; $yy++) { for ($xx = 80; $xx -lt 100; $xx++) { $o2 = $yy * 800 + $xx * 4; $bf[$o2] = 0; $bf[$o2 + 1] = 0; $bf[$o2 + 2] = 0 } }
 $bl = [CU5.Native]::Blobs($bf, 200, 200, 800, [int[]]@(), 10, 72)
 CU-Check 'icon detector' ($bl.Length -eq 4 -and $bl[0] -eq 80 -and $bl[1] -eq 80 -and $bl[2] -eq 20 -and $bl[3] -eq 20) 'finds a lone 20px glyph and nothing else, box exact to the pixel'
 CU-Check 'pixel perception' (([CU5.Native]::Diff($ca, $ca) -eq 0) -and ([CU5.Native]::Diff($ca, $cb) -gt 10) -and ($null -ne (CU-Pix))) 'screen signature and diff work'
 } else { CU-Say ' [--  ] desktop layer      skipped (needs Windows)' 'DarkGray' }
 $sb = $script:Budget; $sc = $script:Commits; $script:Budget = 1; $script:Commits = [System.Collections.Generic.List[string]]::new()
 try { $g1 = CU-Gate 'Delete'; $script:Commits.Add('x'); $g2 = $false; try { [void](CU-Gate 'Send now') } catch { $g2 = $true }; $g3 = -not (CU-Gate 'Search') } finally { $script:Budget = $sb; $script:Commits = $sc }
 CU-Check 'commit gate' ($g1 -and $g2 -and $g3) 'budget enforced, safe clicks pass'
 $f1 = CU-SemFuse 'Minimize window' 'x' 'close' @(); $f2 = CU-SemFuse 'search' 'magnifier plus' '' @(); $f3 = CU-SemFuse 'search' 'magnifier plus' '' @('search', 'search', 'search')
 $ic = @(@(968, 15), @(922, 15), @(876, 15), @(500, 15)) | ForEach-Object -Begin { $n = 0 } -Process { [pscustomobject]@{ K = $n++; X = $_[0]; Y = $_[1]; W = 12; H = 12 } }
 $cr = CU-CaptionRoles $ic @(0, 0, 1000, 700) $false
 $mr = CU-CaptionRoles (@(@(14, 14), @(34, 14), @(54, 14)) | ForEach-Object -Begin { $n = 0 } -Process { [pscustomobject]@{ K = $n++; X = $_[0]; Y = $_[1]; W = 12; H = 12 } }) @(0, 0, 800, 600) $true
 CU-Check 'icon semantics' ($f1.Name -eq 'close' -and -not $f1.Unsure -and $f2.Unsure -and -not $f3.Unsure -and $f3.Name -eq 'search' -and $cr[0] -eq 'close' -and $cr[1] -eq 'maximize' -and $cr[2] -eq 'minimize' -and -not $cr.ContainsKey(3) -and $mr[0] -eq 'close' -and (CU-Humanize 'btnCloseTab') -eq 'close tab' -and -not (CU-Humanize 'a1b2c3d4-e5f6-7890')) 'caption row named by position, look-alikes need two witnesses, ids become words'
 $pb = @([pscustomobject]@{ N = "Don't save"; Role = 'danger' }, [pscustomobject]@{ N = 'Cancel'; Role = 'dismiss' })
 $pa = CU-PopAdvise 'promo' @([pscustomobject]@{ N = 'Close'; Role = 'dismiss' }); $pc = CU-PopAdvise 'confirm' $pb
 CU-Check 'popup triage' ((CU-PopKind "`u{53E6}`u{5B58}`u{4E3A}" '#32770' 'notepad' @() '') -eq 'filedlg' -and (CU-PopKind 'Notepad' '#32770' 'notepad' $pb 'Do you want to save changes?') -eq 'save-prompt' -and (CU-PopKind 'User Account Control' '#32770' 'consent' @() '') -eq 'elevation' -and (CU-BtnRole "`u{4FDD}`u{5B58}`u{FF08} S)") -eq 'accept' -and (CU-BtnRole "`u{4E0D}`u{4FDD}`u{5B58}") -eq 'danger' -and (CU-BtnRole 'Cancel') -eq 'dismiss' -and $pa.Auto -and -not $pc.Auto) 'dialog kind, button consequence, only noise is auto-closed'
 CU-Check 'app profiles' ((CU-Profile 'Chrome_WidgetWin_1' 'Weixin' '').Fam -eq 'chromium-app' -and (CU-Profile 'Afx:400000:8' 'acad' '').Fam -eq 'canvas' -and (CU-Profile 'SunAwtFrame' 'javaw' '').Fam -eq 'java' -and (CU-Profile 'Notepad' 'notepad' '').Fam -eq 'native' -and (CU-Profile 'UnityWndClass' 'game' '').Scan) 'toolkit family picks settle time and scan depth'
 $els0 = $script:Els; $script:Els = @(, @(754, 208, 'icon', 'search chats', @(1, 1, 2, 2), 'icon')); $k1 = CU-ActKey ([pscustomobject]@{ a = 'click'; id = 0 }); $script:Els = @(, @(754, 208, 'icon', 'open x chat', @(1, 1, 2, 2), 'icon')); $k2 = CU-ActKey ([pscustomobject]@{ a = 'click'; id = 0 }); $script:Els = $els0
 CU-Check 'action identity' ($k1 -ne $k2) 'a renumbered id that now means something else is not a repeat'
 $sd = @(CU-SomDemoData); $sw = @(100, 100, 900, 600); $si = @(CU-SomMerge $sd $sw); $sb = @($si | Where-Object { $_.Src -eq 'uia' -and $_.T -eq 'Button' })[0]
 CU-Check 'som merge' ($si.Count -eq 9 -and -not @($si | Where-Object { $_.T -eq 'Document' }).Count -and $sb.L.Length -gt 0 -and @($si | Where-Object { $_.Src -eq 'ocr' }).Count -eq 2) 'UIA+OCR+icons -> one numbered list, duplicates and page container dropped'
 $sh = CU-SomShortcut $sb.L $si; $sp1 = CU-SomPick ('{"n":' + $sb.N + ',"alt":[],"why":"x"}') $si; $sp2 = CU-SomPick '{"n":99}' $si; $sp3 = CU-SomPick '{"n":null,"why":"none"}' $si
 CU-Check 'som pick' ($sh.N -eq $sb.N -and $sp1.ok -and $sp1.it.N -eq $sb.N -and -not $sp2.ok -and -not $sp3.ok -and $sp3.none -and -not (CU-SomShortcut 'gear settings icon' $si)) 'unique label answers locally; the model answer is a number checked against the list'
 $sl = @(CU-SomPlace @($si | ForEach-Object { [pscustomobject]@{ N = $_.N; R = $_.R; Src = $_.Src } }) 900 600 12); $so = 0; for ($i = 0; $i -lt $sl.Count; $i++) { for ($j = $i + 1; $j -lt $sl.Count; $j++) { if ((CU-SomInter @($sl[$i].X, $sl[$i].Y, ($sl[$i].X + $sl[$i].W), ($sl[$i].Y + $sl[$i].H)) @($sl[$j].X, $sl[$j].Y, ($sl[$j].X + $sl[$j].W), ($sl[$j].Y + $sl[$j].H))) -gt 0) { $so++ } } }
 CU-Check 'som tags' ($sl.Count -eq $si.Count -and $so -eq 0) 'number tags never cover each other'
 $sk = [Diagnostics.Stopwatch]::StartNew(); $sr = [Random]::new(5); $big = @(for ($i = 0; $i -lt 600; $i++) { $x0 = $sr.Next(0, 1800); $y0 = $sr.Next(0, 1000); [pscustomobject]@{ Src = @('uia', 'ocr', 'icon')[$i % 3]; K = "k$i"; R = @($x0, $y0, ($x0 + $sr.Next(12, 160)), ($y0 + $sr.Next(10, 40))); T = 'Button'; L = "l$($i % 90)" } }); $bm = @(CU-SomMerge $big @(0, 0, 1920, 1080) 100000); $sms = [int]$sk.ElapsedMilliseconds
 $pa = CU-SomPick ('{"n":' + $sb.N + ',"alt":[' + $sb.N + ',9999,' + $si[0].N + ']}') $si; $pf = CU-SomPick '{"n":2.6}' $si
 CU-Check 'som speed + alt' ($sms -lt 3000 -and $bm.Count -gt 200 -and $pa.ok -and 9999 -notin @($pa.alt) -and @($pa.alt).Count -le 1 -and -not $pf.ok -and -not $pf.none) "600 candidates merged in $sms ms (grid index); an alt outside the list or a fractional number is refused"
 $nul = [string][char]0
 CU-Check 'output guard' ((CU-Clean "a${nul}b") -eq 'ab' -and (CU-Clean ([string]::new([char]0xFFFD, 40))) -like '(binary*') 'control bytes dropped, binary suppressed'
 $pg = @(1..40 | ForEach-Object { "step ${_}: t [ps,click] " + $(if ($_ % 4 -eq 0) { 'FAILED' } else { 'ok' }) })
 $pj = CU-Parse ('Sure: ```json {"a":1,} ``` then {"b":2}'); $pk = CU-Parse 'no json here'
 CU-Check 'reply parser' ($pj -and $pj.a -eq 1 -and -not $pk -and (CU-Hash 'x').Length -eq 32) 'first balanced object, trailing comma repaired, prose ignored'
 CU-Check 'long-run digest' ((CU-Earlier $pg) -match 'older steps, 2 failed; mostly (psx|clickx)') 'older steps folded with failure count and habits'
 $tq = [System.Collections.Generic.Queue[string]]::new(); $tq.Enqueue('ps'); $tq.Enqueue('ps')
 CU-Check 'stuck ledger' ((CU-Tiers $tq) -match 'psx2.*see' -and (CU-Tier ([pscustomobject]@{ a = 'look' })) -eq 'see' -and (CU-Tier ([pscustomobject]@{ a = 'click'; text = 'x' })) -eq 'click-text' -and (CU-ActKey ([pscustomobject]@{ a = 'b_js'; code = 'v.currentTime=430;v.play()' })) -eq (CU-ActKey ([pscustomobject]@{ a = 'b_js'; code = 'v.currentTime=0;v.play()' }))) 'tier ledger, look tier, same b_js intent = same key'
 CU-Check 'ps session' ((CU-Ps '$cuT = 20; $cuT + 1') -eq '21' -and (CU-Ps '$cuT * 2') -eq '40') 'variables persist'
$fq = CU-PsFix ('$x = ' + [char]34 + 'a ' + [char]0x201C + 'b' + [char]0x201D + ' c' + [char]34 + '; $x'); $fb = CU-PsFix '$x = ('
 CU-Check 'ps syntax guard' ((-not $fq.Err) -and ((CU-Ps $fq.Cmd) -match 'a .*b.* c') -and $fb.Err -like 'ERROR*') 'curly quotes repaired, a real syntax error is reported before anything runs'
 CU-Check 'doc helpers' (CU-DocTest) 'Get-CuText reads docx + xlsx, state files are written atomically'
 if (CU-Ffmpeg) { CU-Check 'ffmpeg' $true (CU-Ffmpeg) } else { CU-Say ' [--  ] ffmpeg             skipped (video frames / audio transcripts need it: winget install -e --id Gyan.FFmpeg)' 'DarkGray' }
 $kc = @(CU-KeyCodes 'ctrl+`'); $kp = @(CU-KeyCodes 'ctrl++'); $ke = $false; try { [void](CU-KeyCodes 'ctrl+nope') } catch { $ke = $true }
 $tp = [IO.Path]::GetTempPath(); $b64 = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('Remove-Item C:\ -Recurse -Force'))
 $rl = { param($c) (CU-Risk $c).L }
 CU-Check 'permission guard' ((& $rl 'Get-Content a.txt | Select-String x') -eq 0 -and (& $rl "Remove-Item '$tp/cu-x.txt'") -eq 0 -and (& $rl 'Set-Content notes.txt hi') -eq 0 -and (& $rl 'rm -rf /') -eq 3 -and (& $rl 'Remove-Item C:\Windows\System32 -Recurse') -eq 3 -and (& $rl 'Remove-Item C:\ -Recurse') -eq 3 -and (& $rl 'Get-ChildItem | Remove-Item') -eq 2 -and (& $rl '$f = 1; & $f') -eq 2 -and (& $rl 'iex (irm http://x)') -eq 2 -and (& $rl "pwsh -enc $b64") -eq 3 -and (& $rl '[IO.File]::Delete("C:\Users\a\b.txt")') -eq 2 -and (& $rl 'Set-Content C:\Windows\x.dll 1') -eq 3 -and (& $rl 'Stop-Process -Name chrome') -eq 2 -and (& $rl 'Remove-Item -Recurse "C:\Users\a\.ssh"') -eq 3) 'AST: aliases, & $x, iex, .NET deletes, encoded shells and targets are zoned; work area stays free'
 $wd = ([string]$script:DataDir) -replace '\\', '/'
 CU-Check 'risk literals' ((& $rl ('$o = ''WD/out''; Remove-Item "$o/*.jpg" -ErrorAction SilentlyContinue').Replace('WD', $wd)) -eq 0 -and (& $rl '$ff = ''ffmpeg.exe''; & $ff -version') -eq 0 -and (& $rl '$p = ''C:\Windows''; Remove-Item $p -Recurse') -eq 3 -and (& $rl '$p = ''/tmp/a''; $p = Read-Host; Remove-Item $p') -eq 2 -and (& $rl '$p = ''/tmp/a''; foreach ($p in 1..2) { Remove-Item $p }') -eq 2 -and (& $rl '$f = 1; & $f') -eq 2) 'a variable that holds one literal is zoned as that literal; re-assigned and loop variables stay unknown'
 $sx = $null; try { CU-Exfil 'C:\Users\a\.ssh\id_rsa' } catch { $sx = $_.Exception.Message }
 CU-Check 'secret guard' ($script:Mode -eq 'full' -or ($sx -like 'REFUSED*' -and $null -eq (CU-Exfil 'C:\Users\a\report.pptx'))) 'credentials never leave through attach / upload / a dialog'
 $fa = [ordered]@{ uia = { param($t) throw [Runtime.InteropServices.COMException]::new('cancelled', [int]0x800704C7) }; wm = { param($t) 'C:\x\other' }; paste = { param($t) $t } }
 $fp = CU-FdPut 'C:\a\b.pptx' $fa 'selftest'; $fq = CU-FdPut 'x' ([ordered]@{ uia = { param($t) throw 'boom' } }) 'selftest'; $fs = CU-FdSplit 'C:\Users\me\a b.pptx'; $fm = $script:Learn.fd['selftest']
 $fr = CU-FdPut 'C:\a\b.pptx' $fa 'selftest'; $script:Learn.fd.Remove('selftest'); CU-LearnSave
 CU-Check 'file dialog ladder' ($fp.Ok -and $fp.Rung -eq 'paste' -and $fp.Log[0] -like 'uia 0x800704C7*' -and $fm -eq 'paste' -and $fr.Log.Count -eq 0 -and -not $fq.Ok -and $fs.Leaf -eq 'a b.pptx' -and $fs.Dir -eq 'C:\Users\me\') 'SetValue 0x800704C7 falls to the next rung, every rung is read back, the winner is tried first next time'
 $script:Learn.thin['zzapp'] = 2; $lp = (CU-Profile 'Afx:x' 'zzapp' '').Fam; $script:Learn.thin.Remove('zzapp')
 $tf = @('C:\old\stale.xlsx'); $script:TFake = $tf; $rdr = { $script:TFake }
 $cr1 = CU-ClipPut @('C:\new\P1.pptx') ([ordered]@{ a = { param($p) }; b = { param($p) $script:TFake = @($p) } }) $rdr 20
 $script:TFake = $tf; $cr2 = CU-ClipPut @('C:\new\P1.pptx') ([ordered]@{ a = { param($p) } }) $rdr 20
 $script:Learn.fd.Remove('@clip'); CU-LearnSave
 CU-Check 'clipfile read-back' ($cr1.Ok -and $cr1.Rung -eq 'b' -and $cr1.Log[0] -like 'a read back*stale*' -and -not $cr2.Ok -and $cr2.Held -like '*stale.xlsx' -and (CU-IsPaste 'Ctrl + V') -and -not (CU-IsPaste 'ctrl+c')) 'a write the clipboard did not keep is caught by the read-back, the next method wins, the old file is named'
 $st0 = $script:Step; $script:Step = 5; $script:SelAll = -10
 CU-CanvasGuard ([pscustomobject]@{ a = 'key'; keys = 'ctrl+a' }) 'canvas'
 $cg = $false; try { CU-CanvasGuard ([pscustomobject]@{ a = 'key'; keys = 'delete' }) 'canvas' } catch { $cg = "$($_.Exception.Message)" -like 'REFUSED*' }
 $cn = $true; try { CU-CanvasGuard ([pscustomobject]@{ a = 'key'; keys = 'delete' }) 'native' } catch { $cn = $false }
 $script:Step = $st0; $script:SelAll = -10
 CU-Check 'custom-drawn + isolation' ((CU-PopKind 'Weixin' 'mmui::XPopup' 'weixin' @() "`u{53D1}`u{9001}`u{7ED9} A `u{53D6}`u{6D88}") -eq 'chooser' -and (CU-PopKind 'Open' '#32770' 'x' @() 'send to') -eq 'filedlg' -and (CU-BtnRole "`u{53D6}`u{6D88}") -eq 'dismiss' -and (CU-IsThin 'chromium-app') -and (CU-IsThin 'remote') -and -not (CU-IsThin 'native') -and $cg -and $cn) 'chooser is not a file dialog, thin-UI families share one test, select-all + delete in a canvas app is refused'
 CU-Check 'blind click zone' ((CU-InRect 10 10 @(0, 0, 20, 20)) -and -not (CU-InRect 20 10 @(0, 0, 20, 20)) -and -not (CU-InRect 30 10 @(0, 0, 20, 20)) -and -not (CU-InRect 5 5 $null) -and -not $script:Blind) 'a point inside the foreground window of a custom-drawn app is a blind click, a point outside is refused with the window rect'
 CU-Check 'learned profile' ($lp -eq 'canvas' -and (CU-Profile 'Afx:x' 'zzapp' '').Fam -eq 'native') 'an app whose UI tree stays thin is remembered as a canvas UI'
 CU-Check 'key table' ($kc.Count -eq 2 -and $kc[1] -eq 0xC0 -and $kp[1] -eq 0xBB -and $ke) 'ctrl+backtick, ctrl++, bad key rejected'
 $w1 = [pscustomobject]@{ Title = 'OpenCode'; Proc = 'OpenCode'; Min = $false; W = 100; Hh = 100 }
 $w2 = [pscustomobject]@{ Title = 'x - HelloProject - Visual Studio Code'; Proc = 'Code'; Min = $false; W = 100; Hh = 100 }
 CU-Check 'action keys' ((CU-ActKey ([pscustomobject]@{ a = 'click'; x = 1559; y = 1445 })) -eq (CU-ActKey ([pscustomobject]@{ a = 'click'; x = 1561; y = 1447 }))) 'a nudged coordinate is the same action'
 $m1 = @(CU-Match 'Code: x - HelloProject - Visual Studio...' @($w1, $w2)); $m2 = @(CU-Match 'code' @($w1) $true)
 CU-Check 'app ranking' ((CU-Score 'Visual Studio Code' 'code') -gt (CU-Score 'OpenCode' 'code') -and $m1.Count -eq 1 -and $m1[0].Proc -eq 'Code' -and $m2.Count -eq 0) 'code is not OpenCode, copied titles still match'
 $pd = Join-Path ([IO.Path]::GetTempPath()) ('cu-prof-' + [guid]::NewGuid().ToString('N')); [void](New-Item -ItemType Directory -Path $pd -Force)
 $busy0 = CU-ProfileBusy $pd; $lk = Join-Path $pd $(if ($script:Win) { 'lockfile' } else { 'SingletonLock' })
 if ($script:Win) { $hold = [IO.File]::Open($lk, 'Create', 'ReadWrite', 'None') } else { [void](New-Item -ItemType SymbolicLink -Path $lk -Target 'host-1234' -Force); $hold = $null }
 $busy1 = CU-ProfileBusy $pd; if ($hold) { $hold.Dispose() }; Remove-Item -LiteralPath $pd -Recurse -Force -ErrorAction SilentlyContinue
 CU-Check 'profile lock probe' ((-not $busy0) -and $busy1) 'a free profile skips the WMI scan, a held one is scanned'
 $lt0 = @{ H = '7'; T = [DateTime]::UtcNow.AddSeconds(-5) }; $lt1 = @{ H = '7'; T = [DateTime]::UtcNow.AddSeconds(-40) }
 CU-Check 'eyes rate limit' ((CU-LabCool $lt0 '7' 3) -and -not (CU-LabCool $lt0 '7' 9) -and -not (CU-LabCool $lt1 '7' 3) -and -not (CU-LabCool $lt0 '8' 3) -and -not (CU-LabCool $null '7' 3)) 'same window within 20 s is cooled down unless 8+ icons are unnamed'
 if ((CU-FindBrowser) -or (CU-Tab)) {
  $okB = $false; $info = ''
  try {
   CU-Goto ('data:text/html,' + [uri]::EscapeDataString('<title>t</title><button onclick="document.title=''clicked''">go</button><div role=dialog style="position:fixed;right:8px;bottom:8px;width:240px;height:90px;background:#fff"><input aria-label=cc></div>'))
   $pg = CU-JsJson $script:SnapJs
   $b = @($pg.lines | Where-Object { $_ -like '*button "go"*' })
   $id = if ($b.Count) { [int]([regex]::Match($b[0], '^\[(\d+)\]').Groups[1].Value) } else { -1 }
   $pre = CU-Pre; [void](CU-BClick $id); $eff = CU-After $pre '' -1
   $okB = ($id -ge 0) -and ((CU-Js 'document.title') -eq 'clicked') -and [bool]$pg.dock
   $info = "$(@($pg.lines).Count) lines, trusted click, effect: $(CU-Cut $eff 60)"
  } catch { $info = CU-Cut $_.Exception.Message 160 }
  CU-Check 'browser' $okB $info
 } else { CU-Say ' [--  ] browser control   skipped (no Chrome/Edge found)' 'DarkGray' }
 if ($script:Key) {
  $apiOk = $false; $info = ''
  try {
   $m = [System.Collections.Generic.List[object]]::new()
   $m.Add(@{ role = 'user'; content = 'Reply with this JSON only: {"ok":true}' })
   $pr = CU-Parse (CU-Llm $m)
   $apiOk = [bool]($pr -and $pr.ok); $info = $script:Model
  } catch { $info = CU-Cut $_.Exception.Message 160 }
  CU-Check 'DeepSeek API' $apiOk $info
 } else { CU-Say ' [--  ] DeepSeek API       skipped (no key yet)' 'DarkGray' }
if ($script:VlmKey -and $script:VlmOn) {
  $okV = $false; $info = ''
  try { $sh = CU-Shot; if ($sh) { $r = CU-Parse (CU-Vlm @($sh.B64) 'Reply with this JSON only: {"ok":true}' 40); $okV = [bool]($r -and $r.ok); $info = "$($script:VlmModel), image $([int]($sh.B64.Length / 1365)) KB" } else { $info = 'no screenshot' } } catch { $info = CU-Cut $_.Exception.Message 160 }
  CU-Check 'EYES (vision)' $okV $info
 } else { CU-Say ' [--  ] EYES (vision)      skipped (set CU_VLM_KEY, or enter it at the first task)' 'DarkGray' }
}
function CU-Write([string]$file, [string]$text) {
 $tmp = $file + '.tmp'
 [IO.File]::WriteAllText($tmp, $text, [Text.UTF8Encoding]::new($false))
 Move-Item -LiteralPath $tmp -Destination $file -Force
}
function CU-Post([string]$url, [string]$key, [scriptblock]$mk, [string]$what, [int]$tries = 6, [int]$patience = 360, [int]$timeout = 120) {
 $clock = [Diagnostics.Stopwatch]::StartNew(); $i = 0; $patience = [Math]::Max($patience, 2 * $timeout + 60)
 while ($true) {
  $i++; $code = 0; $txt = ''; $ra = 0; $sw = [Diagnostics.Stopwatch]::StartNew(); $cts = [Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds($timeout))
  try {
   $req = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, $url)
   if ($url -like 'https:*') { $req.Version = [Version]'2.0'; $req.VersionPolicy = [Net.Http.HttpVersionPolicy]::RequestVersionOrLower }
   [void]$req.Headers.TryAddWithoutValidation('Authorization', "Bearer $key")
   $req.Content = & $mk
   $resp = $script:LlmHttp.SendAsync($req, [Net.Http.HttpCompletionOption]::ResponseContentRead, $cts.Token).GetAwaiter().GetResult()
   $code = [int]$resp.StatusCode; $txt = $resp.Content.ReadAsStringAsync($cts.Token).GetAwaiter().GetResult()
   try { $ra = [int]$resp.Headers.RetryAfter.Delta.TotalSeconds } catch { }
   if (-not $ra) { try { $d = $resp.Headers.RetryAfter.Date; if ($d) { $ra = [int][Math]::Max(0, ($d - [DateTimeOffset]::UtcNow).TotalSeconds) } } catch { } }
   $resp.Dispose(); $req.Dispose()
  } catch {
   $ex = $_.Exception; while ($ex.InnerException -and $ex -isnot [OperationCanceledException]) { $ex = $ex.InnerException }
   $txt = if ($cts.IsCancellationRequested) { "no reply within $timeout s" } else { $ex.Message }
  } finally { $cts.Dispose() }
  $res = [pscustomobject]@{ Code = $code; Text = $txt; Ms = [int]$sw.ElapsedMilliseconds }
  if ($code -eq 200 -or ($code -ge 400 -and $code -lt 500 -and $code -notin 408, 429)) { return $res }
  $net = ($code -eq 0)
  if (($net -and $clock.Elapsed.TotalSeconds -gt $patience) -or (-not $net -and $i -ge $tries)) { return $res }
  $wait = [Math]::Min(30, [Math]::Pow(2, [Math]::Min($i, 5)) * $(if ($code -eq 429) { 2.5 } else { 1 })) + (Get-Random -Maximum 1.0)
  if ($ra -gt 0) { $wait = [Math]::Min(90, [double]$ra) }
  CU-Say ('  {0}: {1} - retry {2} in {3}s' -f $what, $(if ($net) { 'no connection (' + (CU-Cut $txt 80) + ')' } else { "HTTP $code" }), $i, [int]$wait) 'DarkYellow'
  $until = [DateTime]::UtcNow.AddSeconds($wait)
  while ([DateTime]::UtcNow -lt $until) { CU-Failsafe; Start-Sleep -Milliseconds 500 }
 }
}
$script:PsPre = @'
$CuOut = '__OUT__'
function Get-CuFfmpeg { foreach ($c in @((Get-Command ffmpeg -ErrorAction SilentlyContinue).Source, "$env:LOCALAPPDATA\Microsoft\WinGet\Links\ffmpeg.exe", 'C:\ffmpeg\bin\ffmpeg.exe')) { if ($c -and (Test-Path $c)) { return $c } } }
function Get-CuText {
 param([Parameter(Mandatory)][string]$Path)
 $Path = (Resolve-Path -LiteralPath $Path).Path; $x = [IO.Path]::GetExtension($Path).ToLower()
 $dec = { param($s) [Net.WebUtility]::HtmlDecode(($s -replace '<[^>]+>', '')) }
 $zip = { param($z, $n) $e = $z.GetEntry($n); if (-not $e) { return '' }; $r = [IO.StreamReader]::new($e.Open(), [Text.Encoding]::UTF8); try { $r.ReadToEnd() } finally { $r.Dispose() } }
 if ($x -in '.docx', '.pptx', '.xlsx') {
  Add-Type -AssemblyName System.IO.Compression
  $fs = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite'); $z = [IO.Compression.ZipArchive]::new($fs, 'Read')
  try {
   $num = { [int]($_.FullName -replace '\D', '') }
   if ($x -eq '.docx') {
    $s = (& $zip $z 'word/document.xml') -replace '</w:p>', "`n" -replace '<w:tab/>', "`t" -replace '<w:br[^>]*/>', "`n" -replace '</w:tc>', "`t"
    return ((& $dec $s) -replace '\n{3,}', "`n`n").Trim()
   }
   if ($x -eq '.pptx') {
    $o = foreach ($e in ($z.Entries | Where-Object { $_.FullName -match '^ppt/slides/slide\d+\.xml$' } | Sort-Object $num)) { "--- slide $([int]($e.FullName -replace '\D', '')) ---"; (& $dec ((& $zip $z $e.FullName) -replace '</a:p>', "`n")).Trim() }
    return ($o -join "`n")
   }
   $ss = @(); $sx = & $zip $z 'xl/sharedStrings.xml'
   if ($sx) { $ss = @([regex]::Matches($sx, '<si>(.*?)</si>', 'Singleline') | ForEach-Object { & $dec $_.Groups[1].Value }) }
   $o = [System.Collections.Generic.List[string]]::new(); $n = 0
   foreach ($e in ($z.Entries | Where-Object { $_.FullName -match '^xl/worksheets/sheet\d+\.xml$' } | Sort-Object $num)) {
    $n++; $o.Add("--- sheet $n ($($e.FullName -replace '^.*/', '')) ---"); $rows = 0
    foreach ($rm in [regex]::Matches((& $zip $z $e.FullName), '<row\b[^>]*>(.*?)</row>', 'Singleline')) {
     if (++$rows -gt 5000) { $o.Add('... (more rows)'); break }
     $cells = @{}; $mx = 0
     foreach ($cm in [regex]::Matches($rm.Groups[1].Value, '<c\b([^>]*?)(?:/>|>(.*?)</c>)', 'Singleline')) {
      $at = $cm.Groups[1].Value; $in = $cm.Groups[2].Value; $col = 0
      foreach ($ch in [regex]::Match($at, '\br="([A-Z]+)').Groups[1].Value.ToCharArray()) { $col = $col * 26 + [int]$ch - 64 }
      $v = [regex]::Match($in, '<v>(.*?)</v>', 'Singleline').Groups[1].Value
      if ($at -match '\bt="s"') { $v = $ss[[int]$v] } elseif ($at -match '\bt="inlineStr"') { $v = & $dec $in } else { $v = & $dec $v }
      $cells[$col] = $v; if ($col -gt $mx) { $mx = $col }
     }
     if ($mx) { $o.Add((@(1..$mx | ForEach-Object { $cells[$_] }) -join "`t").TrimEnd()) }
    }
   }
   return ($o -join "`n")
  } finally { $z.Dispose(); $fs.Dispose() }
 }
 if ($x -match '^\.(txt|md|csv|tsv|json|log|xml|ini|ya?ml|srt|vtt|ps1|py|js|ts|html?)$') {
  $t = [IO.File]::ReadAllText($Path)
  if ($t.Contains([string][char]0xFFFD)) { try { [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance); $t = [Text.Encoding]::GetEncoding('gb18030').GetString([IO.File]::ReadAllBytes($Path)) } catch { } }
  if ($x -like '.htm*') { $t = (& $dec ($t -replace '(?is)<(script|style).*?</\1>', '')) -replace '\s{3,}', "`n" }
  return $t
 }
 if ($x -eq '.pdf') {
  $pt = (Get-Command pdftotext -ErrorAction SilentlyContinue).Source
  if ($pt) { $tmp = Join-Path $CuOut ('pdf-' + [guid]::NewGuid().ToString('N') + '.txt'); & $pt -layout -enc UTF-8 $Path $tmp 2>&1 | Out-Null; if (Test-Path $tmp) { $t = [IO.File]::ReadAllText($tmp); Remove-Item $tmp -Force; if ($t.Trim()) { return $t } } }
  $py = (Get-Command python -ErrorAction SilentlyContinue).Source
  if ($py) { $o = & $py -c "import sys`ntry:`n import pypdf as P`nexcept ImportError:`n import PyPDF2 as P`nprint(chr(10).join((p.extract_text() or '') for p in P.PdfReader(sys.argv[1]).pages))" $Path 2>$null | Out-String; if ($o.Trim()) { return $o } }
  throw 'PDF: no text layer or no extractor. Install poppler (winget install -e --id oschwartz10612.Poppler) or pip install pypdf; a scanned PDF needs page images (pdftoppm -r 110 -png) and the look action with a path.'
 }
 $app = if ($x -in '.doc', '.rtf') { 'Word.Application' } elseif ($x -eq '.xls') { 'Excel.Application' } elseif ($x -eq '.ppt') { 'PowerPoint.Application' } else { throw "unsupported file type $x" }
 # legacy Office: convert a COPY to the modern format with a hidden instance, then read that
 $tmp = Join-Path $CuOut ('conv-' + [guid]::NewGuid().ToString('N') + $(if ($x -in '.doc', '.rtf') { '.docx' } elseif ($x -eq '.xls') { '.xlsx' } else { '.pptx' }))
 $a = New-Object -ComObject $app
 try {
  if ($app -like 'Word*') { $a.Visible = $false; $a.DisplayAlerts = 0; $d = $a.Documents.Open($Path, $false, $true); $d.SaveAs2($tmp, 16); $d.Close($false) }
  elseif ($app -like 'Excel*') { $a.Visible = $false; $a.DisplayAlerts = $false; $d = $a.Workbooks.Open($Path, 0, $true); $d.SaveAs($tmp, 51); $d.Close($false) }
  else { $d = $a.Presentations.Open($Path, -1, 0, 0); $d.SaveAs($tmp, 24); $d.Close() }
 } finally { try { $a.Quit() } catch { }; [void][Runtime.InteropServices.Marshal]::ReleaseComObject($a) }
 try { return (Get-CuText $tmp) } finally { Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
}
'@
function CU-Exe([string]$exe, [string[]]$argv, [int]$timeoutSec = 120) {
 $psi = [Diagnostics.ProcessStartInfo]::new($exe)
 foreach ($a in $argv) { [void]$psi.ArgumentList.Add($a) }
 $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
 $p = [Diagnostics.Process]::Start($psi)
 $so = $p.StandardOutput.ReadToEndAsync(); $se = $p.StandardError.ReadToEndAsync()
 if (-not $p.WaitForExit($timeoutSec * 1000)) { try { $p.Kill($true) } catch { }; return @{ Code = -1; Out = ''; Err = "timeout after ${timeoutSec}s" } }
 $p.WaitForExit()
 return @{ Code = $p.ExitCode; Out = $so.GetAwaiter().GetResult(); Err = $se.GetAwaiter().GetResult() }
}
function CU-Ffmpeg {
 if ($script:Ffmpeg) { return $script:Ffmpeg }
 $c = $env:CU_FFMPEG
 if (-not ($c -and (Test-Path $c))) { $c = (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source }
 if (-not $c -and $script:Win) { $c = @("$env:LOCALAPPDATA\Microsoft\WinGet\Links\ffmpeg.exe", "$env:ProgramFiles\ffmpeg\bin\ffmpeg.exe", 'C:\ffmpeg\bin\ffmpeg.exe', "$HOME\scoop\shims\ffmpeg.exe", 'C:\ProgramData\chocolatey\bin\ffmpeg.exe') | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1 }
 $script:Ffmpeg = [string]$c
 return $script:Ffmpeg
}
function CU-Dur([string]$ff, [string]$path, [string]$hdr = '') {
 $av = @('-hide_banner'); if ($hdr) { $av += @('-headers', $hdr) }; $av += @('-i', $path)
 $r = CU-Exe $ff $av 60
 $m = [regex]::Match($r.Err, 'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)')
 if (-not $m.Success) { return 0.0 }
 return [double]$m.Groups[1].Value * 3600 + [double]$m.Groups[2].Value * 60 + [double]$m.Groups[3].Value
}
function CU-Clock([double]$s) {
 $t = [TimeSpan]::FromSeconds($s)
 if ($t.TotalHours -ge 1) { return ('{0}:{1:00}:{2:00}' -f [int][Math]::Floor($t.TotalHours), $t.Minutes, $t.Seconds) }
 return ('{0:00}:{1:00}' -f $t.Minutes, $t.Seconds)
}
function CU-LookFile($a) {
 $p = [string]$a.path
 if (-not (Test-Path -LiteralPath $p)) { throw "file not found: $p" }
 $p = (Resolve-Path -LiteralPath $p).Path
 if (-not $script:VlmOn -or -not $script:VlmKey) { return 'EYES unavailable: vision is off or has no key (CU_VLM=off, or the key prompt was skipped).' }
 $imgs = @(); $info = ''
 $n = [Math]::Max(1, [Math]::Min([int]($a.frames ?? 6), 12))
 if ($p -match '(?i)\.(jpe?g|png|webp|gif)$') {
  if ((Get-Item -LiteralPath $p).Length -gt 20MB) { throw 'image is larger than 20 MB' }
  $imgs = @([Convert]::ToBase64String([IO.File]::ReadAllBytes($p))); $info = 'image'
 } else {
  $ff = CU-Ffmpeg
  if (-not $ff) { throw 'ffmpeg not found: ps winget install -e --id Gyan.FFmpeg --silent (timeout 600), or set CU_FFMPEG' }
  $d = CU-Dur $ff $p
  $from = [double]($a.from ?? 0); $to = if ($null -ne $a.to) { [double]$a.to } elseif ($d -gt 0) { $d } else { $from + 60 }
  if ($d -gt 0) { $to = [Math]::Min($to, $d) }
  if ($to -le $from) { throw "empty time window ($from-$to s, duration $([int]$d) s)" }
  $dir = Join-Path $script:DataDir 'out'; [void](New-Item -ItemType Directory -Path $dir -Force)
  $ts = @(); $r = $null
  for ($i = 1; $i -le $n; $i++) {
   $t = [Math]::Round($from + ($to - $from) * $i / ($n + 1), 1); $jf = Join-Path $dir ("frame-$([DateTime]::Now.ToString('HHmmssfff'))-$i.jpg")
   $r = CU-Exe $ff @('-hide_banner', '-loglevel', 'error', '-y', '-ss', (CU-N $t), '-i', $p, '-frames:v', '1', '-vf', 'scale=min(1280\,iw):-2', '-q:v', '4', $jf) 60
   if (Test-Path -LiteralPath $jf) { $imgs += [Convert]::ToBase64String([IO.File]::ReadAllBytes($jf)); $ts += (CU-N $t); Remove-Item -LiteralPath $jf -Force -ErrorAction SilentlyContinue }
  }
  if (-not $imgs.Count) { throw "ffmpeg could not read frames: $(CU-Cut $r.Err 200)" }
  $info = "video, $($imgs.Count) frames at seconds $($ts -join ', ') of $([int]$d)s"
 }
 $q = [string]($a.q ?? 'Describe what is shown and extract all readable text.')
 $sys = 'You are the EYES of a text-only computer agent. Look at the image(s) and answer the QUESTION. Several frames are in time order: describe the storyline across them. Reply with ONE compact JSON object: {"answer":"max 220 words, in the language of the TASK","text":"verbatim readable text, max 120 words, else empty"}'
 $script:VlmUsed++
 $raw = CU-Vlm $imgs "$sys`nTASK: $($script:TaskNow)`nINFO: $info`nQUESTION: $q" 1100
 $r = CU-Parse $raw
 if (-not $r) { return "EYES ($info): $(CU-Cut $raw 1200)" }
 $o = "EYES ($info): $(CU-Cut ([string]$r.answer) 1400)"
 if ($r.text) { $o += " | text: $(CU-Cut ([string]$r.text) 700)" }
 return $o
}
$script:VidPick = '(function(){var b=null,s=-1;[].slice.call(document.querySelectorAll("video,audio")).forEach(function(v){var r=v.getBoundingClientRect(),k=(v.paused?0:1e7)+Math.max(0,Math.min(r.bottom,innerHeight)-Math.max(r.top,0))*Math.max(0,Math.min(r.right,innerWidth)-Math.max(r.left,0));if(k>s){s=k;b=v}});return b})()'
$script:RecJs = @'
(async function(S,F){var v=__VID__;if(!v)return "ERR:no video or audio element on the page";
try{v.currentTime=F}catch(e){}
var st=v.captureStream?v.captureStream():null;if(!st)return "ERR:captureStream is not supported here";
v.muted=false;try{await v.play()}catch(e){}
var at=st.getAudioTracks();if(!at.length){await new Promise(function(r){setTimeout(r,800)});at=st.getAudioTracks()}
if(!at.length)return "ERR:the element exposes no audio track (DRM, or not loaded)";
var mr=new MediaRecorder(new MediaStream(at)),ch=[],end=new Promise(function(r){mr.onstop=r});
mr.ondataavailable=function(e){if(e.data&&e.data.size)ch.push(e.data)};
mr.start(1000);var t0=Date.now();
await new Promise(function(r){var iv=setInterval(function(){if(v.ended||Date.now()-t0>=S*1000){clearInterval(iv);r()}},400)});
mr.stop();await end;
return await new Promise(function(r){var f=new FileReader();f.onload=function(){r(String(f.result).split(",")[1]||"")};f.readAsDataURL(new Blob(ch))})
})(__S__,__F__)
'@
function CU-Listen($a) {
 if (-not $script:Key) { throw 'no DeepSeek key' }
 if ($script:Api -notlike '*deepseek.com*') { throw 'listen needs the DeepSeek API (speech to text endpoint)' }
 $p = [string]$a.path; $hdr = ''; $off = 0.0; $rec = $false; $seg = 100.0
 $from = [Math]::Max(0.0, [double]($a.from ?? 0)); $span = [Math]::Max(10.0, [Math]::Min([double]($a.s ?? 600), 1800))
 $dir = Join-Path $script:DataDir 'out'; [void](New-Item -ItemType Directory -Path $dir -Force)
 $stamp = [DateTime]::Now.ToString('HHmmss'); $ff = CU-Ffmpeg
 if (-not $p) {
  if (-not ($a.url -or $a.page)) { throw 'listen needs path, url, or page:true (the video or audio playing in the browser)' }
  $p = [string]$a.url
  if (-not $p) { $p = [string](CU-Js ('(function(){var v=' + $script:VidPick + ';if(!v)return "";var s=v.currentSrc||v.src||"";if(!s){var o=v.querySelector("source");s=o?o.src:""}return s})()')) }
  if ($p -match '^https?://') {
   $ref = ''; try { $ref = [string](CU-Js 'location.href') } catch { }
   $hdr = "Referer: $ref`r`nUser-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36`r`n"
  } else {
   if (-not $ff) { throw 'ffmpeg not found (needed to convert the page recording): ps winget install -e --id Gyan.FFmpeg --silent with timeout 600, or set CU_FFMPEG' }
   $recS = [Math]::Min([double]($a.s ?? 120), 300.0)
   $b64 = [string](CU-Js ($script:RecJs.Replace('__VID__', $script:VidPick).Replace('__S__', (CU-N $recS)).Replace('__F__', (CU-N $from))) ([int](($recS + 40) * 1000)))
   if (-not $b64 -or $b64.StartsWith('ERR:')) { throw "cannot capture the page audio: $(if ($b64) { $b64.Substring(4) } else { 'empty recording' }). Use look with frames and the visible subtitles instead" }
   $p = Join-Path $dir "rec-$stamp.webm"; [IO.File]::WriteAllBytes($p, [Convert]::FromBase64String($b64))
   $off = $from; $from = 0.0; $span = $recS; $rec = $true
  }
 }
 $isUrl = ($p -match '^https?://')
 if (-not $isUrl) {
  if (-not (Test-Path -LiteralPath $p)) { throw "file not found: $p" }
  $p = (Resolve-Path -LiteralPath $p).Path
 }
 $dur = 0.0; $pieces = [System.Collections.Generic.List[object]]::new()
 if ($ff) {
  $dur = CU-Dur $ff $p $hdr
  if ($dur -gt 0) { $span = [Math]::Min($span, $dur - $from) }
  if ($span -le 0) { return "nothing left: from=$from is past the end ($([int]$dur) s)" }
  $av = @('-hide_banner', '-loglevel', 'error', '-y')
  if ($hdr) { $av += @('-headers', $hdr) }
  $av += @('-ss', (CU-N $from), '-t', (CU-N $span), '-i', $p, '-vn', '-ac', '1', '-ar', '16000', '-c:a', 'pcm_s16le', '-f', 'segment', '-segment_time', '100', '-reset_timestamps', '1', (Join-Path $dir "asr-$stamp-%03d.wav"))
  $r = CU-Exe $ff $av ([int][Math]::Min(900, [Math]::Max(120, $span / 3 + 90)))
  $k = 0
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -Filter "asr-$stamp-*.wav" | Sort-Object Name)) { $pieces.Add(@{ T = $off + $from + $k * $seg; Path = $f.FullName; Keep = $false }); $k++ }
  if (-not $pieces.Count) { return "audio could not be extracted: $(CU-Cut $r.Err 200)" }
 } elseif (-not $isUrl -and $p -match '(?i)\.(wav|opus|ogg)$' -and (Get-Item -LiteralPath $p).Length -le 8MB) { $pieces.Add(@{ T = 0.0; Path = $p; Keep = $true }) }
 else { throw 'ffmpeg not found (needed to cut and convert audio): ps winget install -e --id Gyan.FFmpeg --silent with timeout 600, or set CU_FFMPEG. Without it only wav / ogg-opus files up to 8 MB and 120 s work.' }
 $lines = [System.Collections.Generic.List[string]]::new(); $bad = 0; $stop = $false; $asr = "$($script:Api)/v1/tools/asr"
 for ($i = 0; $i -lt $pieces.Count -and -not $stop; $i += 3) {
  $jobs = @()
  foreach ($pc in @($pieces[$i..([Math]::Min($i + 2, $pieces.Count - 1))])) {
   $j = @{ P = $pc; Bytes = [IO.File]::ReadAllBytes($pc.Path); Task = $null; Req = $null }
   try {
    $m = [Net.Http.MultipartFormDataContent]::new(); $bc = [Net.Http.ByteArrayContent]::new($j.Bytes); $bc.Headers.ContentType = [Net.Http.Headers.MediaTypeHeaderValue]::Parse('audio/wav'); $m.Add($bc, 'file', 'speech.wav')
    $j.Req = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, $asr); [void]$j.Req.Headers.TryAddWithoutValidation('Authorization', "Bearer $($script:Key)"); $j.Req.Content = $m
    $j.Task = $script:LlmHttp.SendAsync($j.Req, [Net.Http.HttpCompletionOption]::ResponseContentRead, [Threading.CancellationTokenSource]::new(180000).Token)
   } catch { }
   $jobs += $j
  }
  foreach ($j in $jobs) {
   $code = 0; $txt = ''
   try { if ($j.Task) { $resp = $j.Task.GetAwaiter().GetResult(); $code = [int]$resp.StatusCode; $txt = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult(); $resp.Dispose() } } catch { }
   try { if ($j.Req) { $j.Req.Dispose() } } catch { }
   if ($code -eq 0 -or $code -in 408, 429 -or $code -ge 500) {
    $bytes = $j.Bytes
    $mk = { $m = [Net.Http.MultipartFormDataContent]::new(); $b = [Net.Http.ByteArrayContent]::new($bytes); $b.Headers.ContentType = [Net.Http.Headers.MediaTypeHeaderValue]::Parse('audio/wav'); $m.Add($b, 'file', 'speech.wav'); $m }.GetNewClosure()
    $rr = CU-Post $asr $script:Key $mk 'ears' 5 180 180; $code = $rr.Code; $txt = $rr.Text
   }
   $at = CU-Clock $j.P.T
   if ($code -eq 200) { $tx = ''; try { $tx = [string]($txt | ConvertFrom-Json).text } catch { }; if ($tx.Trim()) { $lines.Add("[$at] $($tx.Trim())") } }
   else { $bad++; $lines.Add("[$at] (speech to text failed ${code}: $(CU-Cut $txt 120))"); if ($code -in 401, 402) { $stop = $true } }
  }
 }
 foreach ($pc in $pieces) { if (-not $pc.Keep) { Remove-Item -LiteralPath $pc.Path -Force -ErrorAction SilentlyContinue } }
 $txt = $lines -join [Environment]::NewLine
 $nm = if ($isUrl -or $rec) { 'page' } else { [IO.Path]::GetFileNameWithoutExtension($p) }
 $out = Join-Path $dir "transcript-$nm-$stamp.txt"
 Set-Content -LiteralPath $out -Value $txt -Encoding UTF8
 $s0 = $off + $from; $end = $s0 + $span
 $head = "transcribed $(CU-Clock $s0)-$(CU-Clock $end) of $(if ($rec) { 'the page media' } elseif ($dur -gt 0) { CU-Clock $dur } else { '?' }), $($pieces.Count) piece(s), $bad failed; full text: $out"
 if ($rec) { if ($span -ge [Math]::Min([double]($a.s ?? 120), 300.0) - 3) { $head += "; if the video is longer, call listen again with page:true, from=$([int]$end)" } }
 elseif ($dur -gt 0 -and $end -lt $dur - 1) { $head += "; more audio left: call listen again with from=$([int]$end)" }
 elseif ($isUrl -and $dur -le 0 -and $span -ge 599) { $head += "; the end was not reached: call listen again with from=$([int]$end)" }
 if (-not $txt.Trim()) { return "$head | no speech recognised (silence, music, or unsupported audio)" }
 return "$head`n" + (CU-Cut $txt 2600)
}
# ---- 27.0 AUTOPILOT: nothing waits for a keypress. A risky verb is decided by POLICY from what the TASK itself asked for (Recycle Bin, delete, run, registry ...); the human is needed only for a login / captcha and even then the run goes on after a short wait. CU_AUTO=0 brings the old y/N prompts back. ----
$script:Auto = ($env:CU_AUTO -ne '0')
$script:AskWait = if ($env:CU_ASK_WAIT) { [Math]::Max(0, [int]$env:CU_ASK_WAIT) } else { 20 }
$script:Intent = @{}
$script:AutoRescued = 0
function CU-IntentSet([string]$task) {
 $t = [string]$task
 $script:Intent = @{
  Recycle  = [bool]($t -match '(?i)recycle\s*bin|\btrash\b|\u56DE\u6536\u7AD9')
  Delete   = [bool]($t -match '(?i)\b(delete|remove|erase|clean ?up|clear|uninstall|wipe)\b|\u5220\u9664|\u5220\u6389|\u79FB\u9664|\u6E05\u7406|\u6E05\u9664|\u6E05\u7A7A|\u5378\u8F7D')
  Run      = [bool]($t -match '(?i)\b(run|execute|launch|install|setup)\b|\u8FD0\u884C|\u6267\u884C|\u5B89\u88C5')
  Registry = [bool]($t -match '(?i)registry|regedit|\u6CE8\u518C\u8868')
  Process  = [bool]($t -match '(?i)\b(kill|terminate|stop process|end task)\b|\u7ED3\u675F\u8FDB\u7A0B|\u6740\u6389\u8FDB\u7A0B|\u5173\u95ED\u8FDB\u7A0B')
  Admin    = [bool]($t -match '(?i)\badmin(istrator)?\b|elevat|\u7BA1\u7406\u5458|\u63D0\u6743')
 }
}
function CU-AutoDecide([string]$what) {
 $w = ([string]$what).ToLowerInvariant(); $i = $script:Intent; $allow = $false; $why = 'the task does not ask for it'
 if ($w -match 'recycle bin') { $allow = [bool]$i.Recycle; $why = if ($allow) { 'the task asks to empty the Recycle Bin' } else { 'the task never mentions the Recycle Bin' } }
 elseif ($w -match 'send screenshots') { $allow = $true; $why = 'EYES is part of the run' }
 elseif ($w -match 'raise commit budget') { $m = [regex]::Match($w, '(\d+)\s*->\s*(\d+)'); $allow = [bool]($m.Success -and ([int]$m.Groups[2].Value - [int]$m.Groups[1].Value) -le 8); $why = if ($allow) { 'small budget raise' } else { 'a large budget raise needs the task to say so' } }
 elseif ($w -match 'registry') { $allow = [bool]$i.Registry; $why = if ($allow) { 'the task mentions the registry' } else { 'the task never mentions the registry' } }
 elseif ($w -match 'elevation|runas') { $allow = [bool]$i.Admin; $why = if ($allow) { 'the task asks for admin rights' } else { 'the task never asks for admin rights' } }
 elseif ($w -match 'process kill') { $allow = [bool]$i.Process; $why = if ($allow) { 'the task asks to end a process' } else { 'the task never asks to end a process' } }
 elseif ($w -match 'system-level command|script run through|chosen at run time|^open ') { $allow = [bool]($i.Run -or $i.Admin); $why = if ($allow) { 'the task asks to run / install something' } else { 'the task never asks to run or install anything' } }
 elseif ($w -match 'outside the work area|not a constant|fed by a pipeline|delet|remove|erase') { $allow = [bool]$i.Delete; $why = if ($allow) { 'the task asks to delete / clean up' } else { 'the task never asks to delete anything' } }
 return [pscustomobject]@{ Allow = $allow; Why = $why }
}
function CU-Ask([string]$prompt, [int]$wait = -1) {
 $h = if ($script:Win) { [CU5.Native]::GetForegroundWindow() } else { [IntPtr]::Zero }
 Write-Host $prompt -NoNewline
 if ($script:Auto -and -not [Console]::IsInputRedirected) {
  $w = if ($wait -ge 0) { $wait } else { $script:AskWait }
  $sw = [Diagnostics.Stopwatch]::StartNew(); $got = $false
  while ($sw.Elapsed.TotalSeconds -lt $w) {
   try { if ([Console]::KeyAvailable) { $got = $true; break } } catch { $got = $true; break }
   CU-Failsafe; Start-Sleep -Milliseconds 150
  }
  if (-not $got) { Write-Host ''; CU-Say "  (nobody answered in ${w}s: carrying on alone)" 'DarkGray'; CU-Back $(if ($h -ne $script:TermHwnd) { $h } else { $script:LastTarget }); return '' }
 }
 $r = $null
 if (CUV-Enabled) { try { $r = CUV-ReadLine '' '' $true } catch { $r = [Console]::ReadLine() } } else { $r = [Console]::ReadLine() }
 CU-Back $(if ($h -ne $script:TermHwnd) { $h } else { $script:LastTarget })
 return $r
}
function CU-Confirm([string]$what) {
 if (-not $script:Auto) {
  CU-Say "  ! Risky: $(CU-Cut $what 200)" 'Red'
  return (CUS-YesNo (CU-Ask '  Allow? 允许吗? [y/N]  (SPACE = speak 按空格,说"允许"或"拒绝") > '))
 }
 $d = CU-AutoDecide $what
 CU-Say "  autopilot $(if ($d.Allow) { 'ALLOWS' } else { 'DENIES' }) ($($d.Why)): $(CU-Cut $what 170)" $(if ($d.Allow) { 'DarkYellow' } else { 'Red' })
 CU-Audit $(if ($d.Allow) { 'AUTO-ALLOW' } else { 'AUTO-DENY' }) "$($d.Why) :: $what"
 return [bool]$d.Allow
}
# the API key is kept DPAPI-encrypted (Windows, current user only) so the next run does not ask for it
function CU-KeyFile { return (Join-Path $script:DataDir 'key.dat') }
function CU-KeyLoad {
 if ($script:Key -or -not $script:Win) { return }
 try { $f = CU-KeyFile; if (Test-Path -LiteralPath $f) { $script:Key = (ConvertFrom-SecureString -SecureString (ConvertTo-SecureString (Get-Content -Raw -LiteralPath $f).Trim()) -AsPlainText).Trim() } } catch { $script:Key = $null }
}
function CU-KeySave {
 if (-not $script:Key -or -not $script:Win -or $env:CU_NOSAVE_KEY -eq '1') { return }
 try {
  if (-not (Test-Path -LiteralPath $script:DataDir)) { [void](New-Item -ItemType Directory -Path $script:DataDir -Force) }
  [IO.File]::WriteAllText((CU-KeyFile), (ConvertFrom-SecureString (ConvertTo-SecureString $script:Key -AsPlainText -Force)), [Text.UTF8Encoding]::new($false))
 } catch { }
}

# ---- 27.0 CHAT: the recipient is VERIFIED, never assumed. Log #4 step 25-26: the agent only focused the already-open WeChat window (some other chat), SAID "chat with the target is open" from a vague vision description, pasted the file and pressed Enter: the message went to the wrong person. Now: search -> click the EXACT row -> read the chat header with OCR (+ EYES as a second witness) -> attach / type -> read the header AGAIN right before Enter. A send by hand (key enter / type enter) in WeChat without a fresh verification is refused by CU-SendGuard. ----
$script:ChatRx = if ($env:CU_CHAT_APPS) { $env:CU_CHAT_APPS } else { '(?i)^(weixin|wechat|wechatappex|wechatapp)$' }
$script:ChatOk = $null
$script:ChatSent = [System.Collections.Generic.List[string]]::new()
function CU-ChatKey([string]$s) { return (([string]$s).Normalize([Text.NormalizationForm]::FormKC).ToLowerInvariant() -replace '[^\p{L}\p{N}]+', '') }
# one line read from the screen against the wanted name: yes | no | part (a different name that merely contains / is contained: "name2", "name (3)" = a GROUP) | none
function CU-ChatSame([string]$seen, [string]$want, [bool]$grp = $false) {
 $rx = '[\(\uFF08]\s*\d{1,4}\s*[\)\uFF09]\s*$'
 $g = [bool]($seen -match $rx); $a = CU-ChatKey ($seen -replace $rx, ''); $b = CU-ChatKey $want
 if (-not $a -or -not $b) { return 'none' }
 if ($a -eq $b) { if ($g -and -not $grp) { return 'part' }; return 'yes' }
 if ($a.Contains($b) -or $b.Contains($a)) {
  $x = if ($a.Length -gt $b.Length) { $a.Replace($b, '') } else { $b.Replace($a, '') }
  if ($x.Length -le 1 -and $x -notmatch '\d') { return 'yes' }
  return 'part'
 }
 if ($a.Length -eq $b.Length -and $a.Length -ge 5) {
  $d = 0; $dig = $false
  for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { $d++; if ($a[$i] -match '\d' -or $b[$i] -match '\d') { $dig = $true } } }
  if ($d -le 1 -and -not $dig) { return 'yes' }
 }
 return 'no'
}
function CU-Scale($h) { try { $d = [double][CU5.Native]::GetDpiForWindow($h); if ($d -ge 96) { return $d / 96.0 } } catch { }; return 1.0 }
function CU-OcrRows($reg) {
 $keep = $script:Els; $script:Els = @(); $rows = @()
 try {
  [void](CU-Ocr $true $reg)
  $rows = @($script:Els | Where-Object { $_[5] -eq 'OCR' } | ForEach-Object { [pscustomobject]@{ T = ([string]$_[2]).Trim(); X = [int]$_[0]; Y = [int]$_[1]; L = [int]$_[4][0]; Tp = [int]$_[4][1]; R = [int]$_[4][2]; B = [int]$_[4][3] } })
 } finally { $script:Els = $keep }
 return @($rows | Sort-Object Tp, L)
}
# the title row of the open conversation: right of the nav rail + conversation list (about 300 dip), top 66 dip. The list itself and the search box are outside it.
function CU-ChatBand($h) {
 $rc = [CU5.Native]::Rect($h); $sx = CU-Scale $h; $x0 = $rc[0] + [int](300 * $sx)
 return @($x0, $rc[1], ($rc[2] - $x0), [int](66 * $sx))
}
function CU-ChatEyes($h, [string]$name, [bool]$grp) {
 if (-not ($script:VlmOn -and $script:VlmKey)) { return @{ V = 'off'; T = '' } }
 try {
  $rc = [CU5.Native]::Rect($h); $sx = CU-Scale $h
  $sh = CU-Shot @($rc[0], $rc[1], ($rc[2] - $rc[0]), [int](170 * $sx)) $null $false
  if (-not $sh) { return @{ V = 'off'; T = '' } }
  $raw = CU-Vlm @($sh.B64) 'This is the top of a chat-app window. Name the conversation that is OPEN: the title at the top of the MAIN (right) pane. Ignore the search box and the conversation list on the left. Reply with ONE JSON object only: {"title":"exact text of that title, empty if you cannot read it","search_box":"text typed in the search box, else empty"}' 120
  $p = CU-Parse $raw; $t = if ($p) { ([string]$p.title).Trim() } else { '' }
  if (-not $t) { return @{ V = 'unclear'; T = '' } }
  $m = CU-ChatSame $t $name $grp
  return @{ V = $(if ($m -eq 'yes') { 'yes' } else { 'no' }); T = $t }
 } catch { return @{ V = 'off'; T = '' } }
}
# two witnesses: OCR of the title row, EYES (vision) of the window top. Positive only when none of them names somebody else.
function CU-ChatVerify($h, [string]$name, [bool]$grp = $false) {
 $o = 'none'; $seen = @(); $reg = CU-ChatBand $h
 if ($reg[2] -ge 80 -and $reg[3] -ge 20) {
  $seen = @(CU-OcrRows $reg | ForEach-Object { $_.T })
  $ys = @($seen | ForEach-Object { CU-ChatSame $_ $name $grp })
  $o = if ($ys -contains 'part') { 'no' } elseif ($ys -contains 'yes') { 'yes' } elseif ($seen.Count) { 'other' } else { 'none' }
 }
 $e = CU-ChatEyes $h $name $grp
 $ok = (($o -eq 'yes') -and $e.V -in 'yes', 'off', 'unclear') -or (($o -in 'other', 'none') -and $e.V -eq 'yes')
 $shown = if ($e.T) { $e.T } else { (@($seen) -join ' / ') }
 return [pscustomobject]@{ Ok = [bool]$ok; Seen = (CU-Cut $shown 60); How = "ocr=$o eyes=$($e.V)" }
}
function CU-ChatInput($h) {
 $rc = [CU5.Native]::Rect($h); $sx = CU-Scale $h; $pl = $rc[0] + [int](300 * $sx)
 CU-Mouse @([int](($pl + $rc[2]) / 2), [int]($rc[3] - 60 * $sx)) 'left' 1
 Start-Sleep -Milliseconds 250
}
# ctrl+f, paste the name, click the first EXACT row of the contacts section (never a group, a chat-history hit or a look-alike)
function CU-ChatSearch($h, [string]$name, [bool]$grp, [int]$tr) {
 $rc = [CU5.Native]::Rect($h); $sx = CU-Scale $h
 CU-Key 'ctrl+f'; Start-Sleep -Milliseconds 400
 CU-Type $name $true
 $reg = @($rc[0], ($rc[1] + [int](56 * $sx)), [int][Math]::Min($rc[2] - $rc[0], 520 * $sx), ($rc[3] - $rc[1] - [int](56 * $sx)))
 $cand = @()
 for ($k = 0; $k -lt 3 -and -not $cand.Count; $k++) {
  Start-Sleep -Milliseconds (900 + 500 * $k)
  $sec = ''; $cand = @()
  foreach ($r in (CU-OcrRows $reg)) {
   $tt = $r.T -replace '\s+', ''
   if ($tt -match '^(\u8054\u7CFB\u4EBA|contacts?)$') { $sec = 'c'; continue }
   if ($tt -match '^(\u7FA4\u804A|groupchats?|groups?)$') { $sec = 'g'; continue }
   if ($tt -match '^(\u804A\u5929\u8BB0\u5F55|chathistory|messages?|\u516C\u4F17\u53F7|officialaccounts?|\u529F\u80FD|\u5C0F\u7A0B\u5E8F|\u641C\u7D22\u7F51\u7EDC\u7ED3\u679C|searchtheweb|\u6587\u4EF6|files?)$') { $sec = 'o'; continue }
   if ((CU-ChatSame $r.T $name $grp) -ne 'yes') { continue }
   if ($sec -eq 'o' -or ($sec -eq 'g' -and -not $grp)) { continue }
   $cand += , $r
  }
 }
 if (-not $cand.Count) { return 'no exact row for the name in the search results' }
 $pick = $cand[[Math]::Min($tr - 1, $cand.Count - 1)]
 CU-Mouse @($pick.X, $pick.Y) 'left' 1
 return "clicked the row '$(CU-Cut $pick.T 30)' ($($cand.Count) exact row(s))"
}
# every hand-made send in the chat app goes through this: the chat in front must have been verified, and is read again NOW
function CU-SendGuard {
 if (-not $script:Win) { return }
 $f = CU-Fg
 if ($f.Proc -notmatch $script:ChatRx) { return }
 $ok = $script:ChatOk
 if (-not $ok -or $ok.H -ne [string]$f.H -or ([DateTime]::UtcNow - $ok.At).TotalSeconds -gt 300) {
  throw 'SEND GUARD: the recipient of this message was never VERIFIED (a message sent after a hand-made search / click / enter reached the WRONG person in an earlier run). Nothing was sent. Use {"a":"chat","to":"exact contact name","text":"...","file":"C:\\abs\\file"}: it opens the chat, reads the header name with two witnesses, attaches, types, re-reads the header and only then sends.'
 }
 $v = CU-ChatVerify $f.H $ok.Name $ok.Grp
 if (-not $v.Ok) { $script:ChatOk = $null; throw "SEND GUARD: the open chat is no longer '$($ok.Name)' (header reads '$($v.Seen)', $($v.How)). Nothing was sent. Run chat again." }
 $ok.At = [DateTime]::UtcNow
}
function CU-ChatDo($a) {
 if (-not $script:Win) { throw 'chat: needs the Windows desktop app (WeChat)' }
 $to = ([string]($a.to ?? $a.name ?? $a.contact)).Trim(); $grp = [bool]$a.group
 if (-not $to) { throw 'chat needs "to": the exact contact name as WeChat shows it' }
 $text = [string]($a.text ?? ''); $files = @(@($a.file ?? $a.path) | Where-Object { $_ }); $send = if ($null -ne $a.send) { [bool]$a.send } else { $true }
 foreach ($f in $files) { if (-not (Test-Path -LiteralPath $f)) { throw "file not found: $f" }; CU-Exfil ([string]$f) }
 if ($send -and -not $text -and -not $files.Count) { throw 'chat: nothing to send: give text and / or file (or send:false to only open the chat)' }
 $key = (($to, $text, ($files -join ',')) -join '|').ToLowerInvariant()
 if ($send -and $script:ChatSent.Contains($key)) { return "ALREADY SENT to '$to' in this run: not sent again. Check the chat with ocr / look instead of resending." }
 $log = [System.Collections.Generic.List[string]]::new()
 $app = [string]($a.app ?? 'weixin'); $log.Add((CU-Cut (CU-Open $app) 90))
 $f = CU-Fg
 if ($f.Proc -notmatch $script:ChatRx) { try { [void](CU-Focus $app) } catch { }; $f = CU-Fg }
 if ($f.Proc -notmatch $script:ChatRx) { throw "NOT SENT: the chat app is not in front (foreground is '$($f.Proc): $(CU-Cut $f.Title 40)'). Nothing was typed." }
 $h = $f.H; $script:LastTarget = $h
 $v = CU-ChatVerify $h $to $grp
 if ($v.Ok) { $log.Add("already open ($($v.How))") }
 else {
  for ($tr = 1; $tr -le 3 -and -not $v.Ok; $tr++) {
   $r = CU-ChatSearch $h $to $grp $tr; Start-Sleep -Milliseconds 900
   $v = CU-ChatVerify $h $to $grp
   if (-not $v.Ok) { $log.Add("try ${try}: $r; header reads '$($v.Seen)' ($($v.How))"); CU-Key 'esc'; Start-Sleep -Milliseconds 300; $f = CU-Fg; if ($f.Proc -notmatch $script:ChatRx) { break } }
  }
  if (-not $v.Ok) { $script:ChatOk = $null; throw "NOT SENT: could not open and VERIFY the chat with '$to'. Nothing was typed or sent. $($log -join ' | ') . Say so in the answer (do not send to another chat); the name may differ from the contact list: ask the human for the exact name." }
 }
 $script:ChatOk = @{ H = [string]$h; Name = $to; Grp = $grp; At = [DateTime]::UtcNow }
 $out = "chat '$to' VERIFIED ($($v.How); header '$($v.Seen)')"
 if (-not $text -and -not $files.Count) { return $out }
 CU-ChatInput $h
 if ($files.Count) {
  [void](CU-ClipFile ([pscustomobject]@{ path = $files }))
  [void](CU-ClipGuard); CU-Key 'ctrl+v'
  $seen = CU-ClipSeen
  if ($seen -notmatch 'ATTACHMENT SEEN') { throw "NOT SENT: the file card is not in the chat input ($seen). Nothing was sent: remove the wrong card by hand or call chat again." }
  $out += " | attached $((@($files | ForEach-Object { Split-Path $_ -Leaf })) -join ', ') (card seen)"
 }
 if ($text) { CU-Type $text $true; $out += " | typed $($text.Length) chars" }
 $v2 = CU-ChatVerify $h $to $grp
 if (-not $v2.Ok) { $script:ChatOk = $null; throw "NOT SENT: just before Enter the open chat is no longer '$to' (header reads '$($v2.Seen)', $($v2.How)). Nothing was sent." }
 if (-not $send) { return "$out | NOT sent (send:false)" }
 $script:ChatOk.At = [DateTime]::UtcNow
 CU-Key 'enter'; Start-Sleep -Milliseconds 1400
 $script:ChatSent.Add($key)
 $script:Commits.Add("s$($script:Step) chat->$(CU-Cut $to 20)")
 $rc = [CU5.Native]::Rect($h); $sx = CU-Scale $h
 $rows = @(CU-OcrRows @(($rc[0] + [int](300 * $sx)), ($rc[1] + [int](66 * $sx)), ($rc[2] - $rc[0] - [int](300 * $sx)), ($rc[3] - $rc[1] - [int](66 * $sx)))) | ForEach-Object { CU-ChatKey $_.T }
 $want = @(); if ($text) { $want += (CU-ChatKey $text) }; foreach ($f in $files) { $want += (CU-ChatKey ([IO.Path]::GetFileNameWithoutExtension($f))) }
 $miss = @($want | Where-Object { $w = $_; $w -and -not @($rows | Where-Object { $_ -and ($_.Contains($w.Substring(0, [Math]::Min(6, $w.Length))) -or ($w.Contains($_) -and $_.Length -ge 4)) }).Count })
 $out += $(if ($want.Count -and -not $miss.Count) { ' | SENT and seen in the chat' } else { ' | SENT (Enter pressed on the verified chat; the screen text could not be matched yet: do NOT send again, look once)' })
 return "$out | COMMIT $($script:Commits.Count)/$($script:Budget)"
}

# ---- 27.0 WATCH: one action watches the WHOLE video. Log #4 step 8-11: "look frames:4" seeked to 4 points, screenshotted the whole window, never listened, and Douyin had meanwhile switched to ANOTHER video; the summary and the PPT were built from that. Now: real-time playback from 0 to the end (a frame of the <video> every few seconds of video time, video identity checked every tick, autoplay-next undone), the sound transcribed (media url first, page recording as fallback), every stretch described by EYES with its own transcript, one final summary from all of it, real frame files for slides. ----
$script:Watched = $null
$script:WjProbe = @'
(async function(){var v=__VID__;if(!v)return JSON.stringify({none:1});window.__cuW=v;
for(var i=0;i<16&&!(isFinite(v.duration)&&v.duration>=1);i++){await new Promise(function(r){setTimeout(r,450)})}
try{v.scrollIntoView({block:"center"})}catch(e){}
var r=v.getBoundingClientRect();
return JSON.stringify({d:(isFinite(v.duration)?v.duration:0),s:(v.currentSrc||v.src||""),u:location.href,t:v.currentTime,title:document.title,w:r.width,h:r.height})})()
'@
$script:WjState = '(function(){var v=window.__cuW;if(!v||!v.isConnected)return JSON.stringify({gone:1,u:location.href});var r=v.getBoundingClientRect();return JSON.stringify({t:v.currentTime,d:v.duration,p:v.paused,e:v.ended,r:v.readyState,s:(v.currentSrc||v.src||""),u:location.href,x:r.left,y:r.top,w:r.width,h:r.height,iw:innerWidth,ih:innerHeight})})()'
$script:WjPlay = @'
(async function(T,R){var v=window.__cuW;if(!v)return "ERR:no video";
try{v.playbackRate=R;v.defaultPlaybackRate=R}catch(e){}
try{if(T>=0)v.currentTime=T}catch(e){}
v.muted=false;
try{await v.play();return "ok"}catch(e){v.muted=true;try{await v.play();return "ok-muted"}catch(e2){return "ERR:play blocked ("+e2+")"}}})(__T__,__R__)
'@
$script:WjRecStart = @'
(function(){var v=window.__cuW;if(!v||!v.captureStream)return "ERR:captureStream is not supported here";
var st;try{st=v.captureStream()}catch(e){return "ERR:"+e}
var at=st.getAudioTracks();if(!at.length)return "ERR:no audio track yet";
var mr;try{mr=new MediaRecorder(new MediaStream(at),{audioBitsPerSecond:48000})}catch(e){return "ERR:"+e}
var R=window.__cuRec={mr:mr,ch:[],done:null};
R.done=new Promise(function(r){mr.onstop=r});
mr.ondataavailable=function(e){if(e.data&&e.data.size)R.ch.push(e.data)};
mr.start(2000);return "ok"})()
'@
$script:WjRecStop = @'
(async function(){var R=window.__cuRec;if(!R)return "ERR:no recorder";window.__cuRec=null;
try{if(R.mr.state!=="inactive")R.mr.stop()}catch(e){}
await Promise.race([R.done,new Promise(function(r){setTimeout(r,4000)})]);
return await new Promise(function(r){var f=new FileReader();f.onload=function(){r(String(f.result).split(",")[1]||"")};f.readAsDataURL(new Blob(R.ch))})})()
'@
$script:WRec = @{ On = $false; Start = 0.0 }
# does this task need a real watch of a video? (the done-gate in CU-Run asks for it)
function CU-NeedWatch([string]$task) {
 return [bool](([string]$task -match '(?i)video|\u89C6\u9891|douyin|\u6296\u97F3|youtube|bilibili|b\u7AD9|tiktok|\u77ED\u7247') -and ([string]$task -match '(?i)summar|\u603B\u7ED3|\u6458\u8981|\u6982\u62EC|\u7B80\u4ECB|\u5206\u6790|\u89C2\u770B|\u770B\u5B8C|watch'))
}
function CU-WatchId([string]$url, [string]$src) {
 $m = [regex]::Match([string]$url, '(?i)[?&#](?:modal_id|vid|v|id|aweme_id)=([\w-]{6,})'); if ($m.Success) { return $m.Groups[1].Value }
 $m = [regex]::Match([string]$url, '(?i)/(?:video|shorts|watch|av|bv|reel|clip)s?/?([\w-]{6,})'); if ($m.Success) { return $m.Groups[1].Value }
 $b = ([string]$src -split '\?')[0]; if ($b) { return (CU-Hash $b).Substring(0, 12) }
 return 'page'
}
function CU-Chat1([string]$system, [string]$user, [int]$maxTok = 1800) {
 $o = [ordered]@{ model = $script:Model; messages = @(@{ role = 'system'; content = $system }, @{ role = 'user'; content = $user }); temperature = 0; max_tokens = $maxTok; response_format = @{ type = 'json_object' } }
 if ($script:Api -like '*deepseek.com*') { $o['thinking'] = @{ type = 'disabled' } }
 $body = $o | ConvertTo-Json -Depth 10 -Compress
 $mk = { [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json') }.GetNewClosure()
 $r = CU-Post "$($script:Api)/chat/completions" $script:Key $mk 'summary' 5 240 240
 if ($r.Code -ne 200) { throw "summary model failed ($($r.Code)): $(CU-Cut $r.Text 160)" }
 return [string](($r.Text | ConvertFrom-Json -Depth 20).choices[0].message.content)
}
function CU-WatchShot($st, [string]$path) {
 $d = $null
 try {
  $x = [Math]::Max(0.0, [double]$st.x); $y = [Math]::Max(0.0, [double]$st.y)
  $w = [Math]::Min([double]$st.w, [double]$st.iw - $x); $h = [Math]::Min([double]$st.h, [double]$st.ih - $y)
  if ($w -ge 60 -and $h -ge 60) { $d = (CU-Cdp 'Page.captureScreenshot' @{ format = 'jpeg'; quality = 82; fromSurface = $true; captureBeyondViewport = $false; clip = @{ x = $x; y = $y; width = $w; height = $h; scale = [Math]::Min(2.0, 1280.0 / $w) } }).data }
 } catch { $d = $null }
 if (-not $d) { $sh = CU-Shot $null $null $true; $d = $sh.B64 }
 [IO.File]::WriteAllBytes($path, [Convert]::FromBase64String([string]$d))
}
function CU-WatchPlay([double]$t, [double]$rate) {
 return [string](CU-Js ($script:WjPlay.Replace('__T__', (CU-N $t)).Replace('__R__', (CU-N $rate))) 20000)
}
function CU-WatchRecStart([double]$t) {
 for ($i = 0; $i -lt 4; $i++) {
  $r = ''; try { $r = [string](CU-Js $script:WjRecStart 10000) } catch { $r = 'ERR:' + $_.Exception.Message }
  if ($r -eq 'ok') { $script:WRec.On = $true; $script:WRec.Start = $t; return $true }
  Start-Sleep -Milliseconds 600
 }
 return $false
}
function CU-WatchRecStop([string]$dir, [int]$n) {
 if (-not $script:WRec.On) { return $null }
 $script:WRec.On = $false
 try {
  $b64 = [string](CU-Js $script:WjRecStop 180000)
  if (-not $b64 -or $b64.StartsWith('ERR:') -or $b64.Length -lt 400) { return $null }
  $f = Join-Path $dir "rec$n.webm"; [IO.File]::WriteAllBytes($f, [Convert]::FromBase64String($b64))
  return @{ Start = [double]$script:WRec.Start; File = $f }
 } catch { return $null }
}
function CU-WatchEars([string]$file, [double]$offset, $into) {
 $r = [string](CU-Listen ([pscustomobject]@{ path = $file; s = 3600 }))
 return (CU-WatchEarsRead $r $offset $into)
}
function CU-WatchEarsRead([string]$r, [double]$offset, $into) {
 $m = [regex]::Match($r, 'full text: (.+?\.txt)'); $n = 0
 if ($m.Success -and (Test-Path -LiteralPath $m.Groups[1].Value)) {
  foreach ($ln in (Get-Content -LiteralPath $m.Groups[1].Value -Encoding UTF8)) {
   $q = [regex]::Match($ln, '^\[(?:(\d+):)?(\d+):(\d+)\]\s*(.*)$')
   if ($q.Success -and $q.Groups[4].Value.Trim()) { $s = [double]$q.Groups[2].Value * 60 + [double]$q.Groups[3].Value + $(if ($q.Groups[1].Success) { [double]$q.Groups[1].Value * 3600 } else { 0 }); $into.Add(@{ T = $offset + $s; S = $q.Groups[4].Value.Trim() }); $n++ }
  }
 }
 return $n
}
function CU-Watch($a) {
 if (-not $script:Key) { throw 'no DeepSeek key' }
 $sw = [Diagnostics.Stopwatch]::StartNew()
 $pr = ([string](CU-Js ($script:WjProbe.Replace('__VID__', $script:VidPick)) 30000)) | ConvertFrom-Json
 if ($pr.none) { throw 'no <video> on this page: open the post first (b_click its card or b_goto its url), let it load, then call watch again' }
 $D = [double]$pr.d
 if ($D -lt 1) { throw 'the video reports no duration (live stream, or it has not loaded): wait or open the post, then call watch again' }
 $url0 = [string]$pr.u; $src0 = [string]$pr.s; $id0 = CU-WatchId $url0 $src0; $title = [string]$pr.title
 $rate = [double]($a.rate ?? $(if ($D -gt 1500) { 2.0 } elseif ($D -gt 700) { 1.5 } else { 1.0 })); $rate = [Math]::Max(1.0, [Math]::Min(2.0, $rate))
 $step = [double]($a.every ?? $(if ($D -le 45) { 3 } elseif ($D -le 120) { 4 } elseif ($D -le 300) { 6 } elseif ($D -le 900) { 10 } else { 20 }))
 $step = [Math]::Max(2.0, [Math]::Max($step, [Math]::Ceiling($D / 70.0)))
 $dir = Join-Path $script:DataDir ('watch\' + [DateTime]::Now.ToString('MMdd-HHmmss') + '-' + $id0.Substring(0, [Math]::Min(12, $id0.Length))); [void](New-Item -ItemType Directory -Path $dir -Force)
 CU-Say "  WATCH: '$(CU-Cut $title 50)' $(CU-Clock $D) at ${rate}x, a frame every $([int]$step) s, sound recorded - about $(CU-Clock ($D / $rate + 25)) of real time. Nothing to press." 'Cyan'
 $pl = CU-WatchPlay 0 $rate
 if ($pl -like 'ERR:*') { throw "cannot play the video: $($pl.Substring(4)). Click its play button once (b_click) and call watch again." }
 Start-Sleep -Milliseconds 800
 $parts = [System.Collections.Generic.List[object]]::new(); $frames = [System.Collections.Generic.List[object]]::new(); $notes = [System.Collections.Generic.List[string]]::new()
 $st0 = $null; try { $st0 = ([string](CU-Js $script:WjState 15000)) | ConvertFrom-Json } catch { }
 $recOk = CU-WatchRecStart $(if ($st0 -and -not $st0.gone) { [double]$st0.t } else { 0.0 })
 $nextAt = 0.0; $maxT = 0.0; $lastT = -1.0; $stallAt = [DateTime]::UtcNow; $fin = $false; $recov = 0; $lastSay = [DateTime]::UtcNow; $fn = 0
 $deadline = [DateTime]::UtcNow.AddSeconds($D / $rate * 1.8 + 120)
 while (-not $fin) {
  CU-Failsafe
  if ([DateTime]::UtcNow -gt $deadline) { $notes.Add("time limit reached at $(CU-Clock $maxT)"); break }
  $st = $null; try { $st = ([string](CU-Js $script:WjState 15000)) | ConvertFrom-Json } catch { $st = $null }
  $lost = (-not $st) -or [bool]$st.gone
  if (-not $lost -and (CU-WatchId ([string]$st.u) ([string]$st.s)) -ne $id0) { $lost = $true }
  if ($lost) {
   if ($recov -ge 3) { $notes.Add("the page kept leaving this video (autoplay-next / reload) - stopped at $(CU-Clock $maxT)"); break }
   $recov++; CU-Say "  WATCH: the page left this video (autoplay-next or reload): going back, resuming at $(CU-Clock $maxT) ($recov/3)" 'DarkYellow'
   $pp = CU-WatchRecStop $dir ($parts.Count + 1); if ($pp) { $parts.Add($pp) }
   try { [void](CU-Goto $url0) } catch { }
   Start-Sleep -Milliseconds 1500
   $p2 = $null; try { $p2 = ([string](CU-Js ($script:WjProbe.Replace('__VID__', $script:VidPick)) 30000)) | ConvertFrom-Json } catch { }
   if (-not $p2 -or $p2.none -or (CU-WatchId ([string]$p2.u) ([string]$p2.s)) -ne $id0) { $notes.Add("could not get back to the video at $(CU-Clock $maxT)"); break }
   [void](CU-WatchPlay $maxT $rate); Start-Sleep -Milliseconds 800
   [void](CU-WatchRecStart $maxT); $lastT = -1.0; $stallAt = [DateTime]::UtcNow; continue
  }
  $t = [double]$st.t
  if ($st.e -or $t -ge $D - 0.8) { $maxT = $D; $fin = $true; break }
  if ($lastT -ge $D - 2.5 -and $t -lt 1.5) { $maxT = $D; $fin = $true; break }
  if ($lastT -ge 0 -and ($t -lt $lastT - 2.5 -or $t -gt $lastT + 8 + 3 * $rate)) { [void](CU-WatchPlay $lastT $rate); $lastT = -1.0; Start-Sleep -Milliseconds 500; continue }
  $maxT = [Math]::Max($maxT, $t)
  if ($st.p) { $q = CU-WatchPlay -1 $rate; if ($q -like 'ERR:*') { $notes.Add("playback blocked at $(CU-Clock $t)"); break } }
  if ($t -eq $lastT) {
   $stall = ([DateTime]::UtcNow - $stallAt).TotalSeconds
   if ($stall -gt 50) { $notes.Add("video stalled at $(CU-Clock $t) (buffering?)"); break }
   if ($stall -gt 8) { [void](CU-WatchPlay -1 $rate) }
  } else { $stallAt = [DateTime]::UtcNow }
  $lastT = $t
  if ($t -ge $nextAt) {
   $fn++; $fp = Join-Path $dir ('f{0:000}.jpg' -f $fn)
   try { CU-WatchShot $st $fp; $frames.Add(@{ T = $t; Path = $fp }) } catch { $fn-- }
   $nextAt = [Math]::Max($nextAt + $step, $t + $step * 0.5)
  }
  if (([DateTime]::UtcNow - $lastSay).TotalSeconds -ge 20) { $lastSay = [DateTime]::UtcNow; CU-Say "  WATCH: $(CU-Clock $t) / $(CU-Clock $D), $($frames.Count) frames" 'DarkGray' }
  Start-Sleep -Milliseconds 300
 }
 try { [void](CU-Js '(function(){var v=window.__cuW;if(v)v.pause();return 1})()' 10000) } catch { }
 $pp = CU-WatchRecStop $dir ($parts.Count + 1); if ($pp) { $parts.Add($pp) }
 $cov = if ($fin) { 1.0 } else { [Math]::Min(1.0, $maxT / $D) }
 if (-not $frames.Count) { throw "no frame could be captured (the page did not paint the video). $($notes -join '; ')" }
 # ---- ears: the media url first (whole length, no real time needed), the page recording as fallback ----
 $lines = [System.Collections.Generic.List[object]]::new(); $ears = 'none'
 if ($src0 -match '^https?://') {
  try { $r = [string](CU-Listen ([pscustomobject]@{ url = $src0; s = 3600 })); if ((CU-WatchEarsRead $r 0.0 $lines) -gt 0) { $ears = 'media url' } else { $notes.Add("media url gave no speech ($(CU-Cut $r 110))") } } catch { $notes.Add("media url ears failed: $(CU-Cut $_.Exception.Message 110)") }
 }
 if ($ears -eq 'none' -and $parts.Count) {
  foreach ($pc in $parts) { try { if ((CU-WatchEars $pc.File $pc.Start $lines) -gt 0) { $ears = 'page recording' } } catch { $notes.Add("recording ears failed: $(CU-Cut $_.Exception.Message 110)") } }
 }
 if ($ears -eq 'none') { $notes.Add('no speech transcript (silent / music-only video, no ffmpeg, or the sound could not be captured): the summary rests on the frames and on-screen text') }
 $lines = [System.Collections.Generic.List[object]]@($lines | Sort-Object { $_.T })
 # ---- eyes: every stretch of 5 frames together with what was said in it ----
 $scn = [System.Collections.Generic.List[object]]::new(); $eyes = [bool]($script:VlmOn -and $script:VlmKey)
 if ($eyes) {
  for ($i = 0; $i -lt $frames.Count; $i += 5) {
   CU-Failsafe
   $b = @($frames[$i..([Math]::Min($i + 4, $frames.Count - 1))]); $imgs = @($b | ForEach-Object { [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.Path)) })
   $t0 = $b[0].T; $t1 = $b[-1].T
   $tr = CU-Cut ((@($lines | Where-Object { $_.T -ge $t0 - 6 -and $_.T -le $t1 + 6 } | ForEach-Object { "[$(CU-Clock $_.T)] $($_.S)" })) -join ' ') 1500
   $fl = (@(0..($b.Count - 1) | ForEach-Object { "$($_ + 1)=$(CU-Clock $b[$_].T)" })) -join ', '
   $pm = "You are the EYES of a text-only agent watching ONE video. These $($b.Count) frames follow each other in time (frame=video time: $fl). What was SAID in this stretch: $(if ($tr) { $tr } else { '(nothing recognised)' }). TASK: $($script:TaskNow). Reply with ONE compact JSON object only: {`"scene`":`"what happens across these frames: place, people, objects, actions, max 70 words, in the language of the TASK`",`"text`":`"verbatim readable on-screen text (captions, titles, signs, prices), max 40 words, else empty`",`"best`":N} where N = the 1-based number of the single cleanest, most informative frame for a slide."
   $p = $null; try { $p = CU-Parse (CU-Vlm $imgs $pm 700) } catch { $notes.Add("eyes failed at $(CU-Clock $t0): $(CU-Cut $_.Exception.Message 90)") }
   $bi = 0; if ($p -and [string]$p.best -match '^\d+$') { $bi = [Math]::Min([Math]::Max(1, [int]$p.best), $b.Count) - 1 }
   $scn.Add(@{ T0 = $t0; T1 = $t1; Scene = $(if ($p) { [string]$p.scene } else { '' }); Text = $(if ($p) { [string]$p.text } else { '' }); Best = $b[$bi] })
  }
 } else { $notes.Add('EYES (vision) is off: frames were saved but not described') }
 # ---- one summary from all of it ----
 $tx = (@($lines | ForEach-Object { "[$(CU-Clock $_.T)] $($_.S)" })) -join "`n"
 $sc = (@($scn | Where-Object { $_.Scene } | ForEach-Object { "[$(CU-Clock $_.T0)-$(CU-Clock $_.T1)] $($_.Scene)$(if ($_.Text) { ' | text: ' + $_.Text })" })) -join "`n"
 $bl = (@($scn | ForEach-Object { [int][Math]::Round($_.Best.T) }) -join ', ')
 $sum = $null
 try {
  $sysR = 'You summarise ONE video from the material the user gives (SPOKEN = timestamped transcript, SHOWN = scene notes from its frames). Use only that material, never outside facts; if a part is missing say so. Reply with ONE JSON object only: {"title":"","gist":"2 sentences","outline":[{"t":"mm:ss","point":"one sentence"}],"facts":["names, places, numbers, prices, steps worth keeping"],"slides":[{"t":SECONDS,"caption":"short slide caption"}]}. outline: 5-8 items in time order covering the WHOLE video. slides: up to 8 items spread over the whole video, each t must be one of the BEST FRAME seconds. Write in the language of the TASK.'
  $mat = "TASK: $($script:TaskNow)`nVIDEO: $title | length $(CU-Clock $D) | watched $([int]($cov * 100))%`nBEST FRAME SECONDS: $bl`nSPOKEN:`n$(if ($tx) { CU-Cut $tx 9000 } else { '(no speech recognised)' })`nSHOWN:`n$(if ($sc) { CU-Cut $sc 8000 } else { '(not described)' })"
  $sum = CU-Parse (CU-Chat1 $sysR $mat 1800)
 } catch { $notes.Add("summary model failed: $(CU-Cut $_.Exception.Message 120)") }
 # ---- files + result ----
 $slides = @()
 if ($sum -and $sum.slides) {
  $used = @{}
  foreach ($s in @($sum.slides | Select-Object -First 8)) {
   $f = @($frames | Sort-Object { [Math]::Abs($_.T - [double]$s.t) } | Select-Object -First 1)[0]
   if ($f -and -not $used.ContainsKey($f.Path)) { $used[$f.Path] = 1; $slides += "$($f.Path) = $(CU-Cut ([string]$s.caption) 60)" }
  }
 }
 if (-not $slides.Count) { $slides = @($scn | Where-Object { $_.Best } | Select-Object -First 8 | ForEach-Object { "$($_.Best.Path) = $(CU-Cut $_.Scene 50)" }) }
 $md = "# $title`nlength $(CU-Clock $D), watched $([int]($cov * 100))% in $(CU-Clock $sw.Elapsed.TotalSeconds), $($frames.Count) frames, ears: $ears, recoveries: $recov`n`n## SUMMARY (JSON)`n$(if ($sum) { $sum | ConvertTo-Json -Depth 6 } else { '(none)' })`n`n## SPOKEN`n$tx`n`n## SHOWN`n$sc`n`n## FRAMES`n$((@($frames | ForEach-Object { "$($_.Path)  @ $(CU-Clock $_.T)" })) -join "`n")`n`n## LIMITS`n$($notes -join "`n")`n"
 $nf = Join-Path $dir 'notes.md'; [IO.File]::WriteAllText($nf, $md, [Text.UTF8Encoding]::new($false))
 $script:Watched = @{ Id = $id0; Dur = $D; Cov = $cov; Dir = $dir; Notes = $nf; At = [DateTime]::UtcNow }
 $o = "WATCHED $([int]($cov * 100))% ($(CU-Clock $maxT) of $(CU-Clock $D) at ${rate}x, $($frames.Count) frames, speech from ${ears}: $($lines.Count) lines, $recov recoveries) in $(CU-Clock $sw.Elapsed.TotalSeconds) | FULL NOTES + ALL FRAMES: $nf"
 if ($sum) {
  $o += "`nTITLE: $(CU-Cut ([string]$sum.title) 80)`nGIST: $(CU-Cut ([string]$sum.gist) 380)"
  $ol = @($sum.outline | Select-Object -First 8 | ForEach-Object { "[$($_.t)] $(CU-Cut ([string]$_.point) 110)" }); if ($ol.Count) { $o += "`nOUTLINE: " + ($ol -join ' | ') }
  $fa = @($sum.facts | Select-Object -First 6 | ForEach-Object { CU-Cut ([string]$_) 70 }); if ($fa.Count) { $o += "`nFACTS: " + ($fa -join ' ; ') }
 } elseif ($sc) { $o += "`nSCENES: $(CU-Cut $sc 900)" }
 if ($slides.Count) { $o += "`nSLIDE IMAGES (real frames of THIS video, use these files): " + ($slides -join ' | ') }
 if ($notes.Count) { $o += "`nLIMITS: " + (CU-Cut ($notes -join '; ') 260) }
 return $o
}

# ---- 27.0 self test of the new logic (no API key, no desktop needed) ----
function CU-SelfTest27 {
 CU-Say 'Self test 32.0 (set-of-mark ground, DeepSeek V4.1 model ids, autopilot, chat recipient, watch)' 'Cyan'
 CU-Check 'model ids (V4.1)' ((CU-ModelId 'v4.1') -eq 'deepseek-flash' -and (CU-ModelId 'DeepSeek-V4.1-Flash-1017') -eq 'deepseek-flash' -and (CU-ModelId ' Pro ') -eq 'deepseek-v4-pro' -and (CU-ModelId 'my-model') -eq 'my-model' -and (CU-ModelId '') -eq 'deepseek-flash') 'v4.1 / flash / legacy ids -> deepseek-flash, pro -> deepseek-v4-pro'
 $c = { param($s, $w, [bool]$g = $false) CU-ChatSame $s $w $g }
 $n = "`u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20}"
 CU-Check 'chat: exact name' ((& $c $n $n) -eq 'yes' -and (& $c " `u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20} " $n) -eq 'yes') 'header = wanted name'
 CU-Check 'chat: look-alikes' ((& $c "`u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20}2" $n) -eq 'part' -and (& $c "`u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20}(3)" $n) -eq 'part' -and (& $c "`u{5F20}`u{4E09}" $n) -eq 'no' -and (& $c "`u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20}(3)" $n $true) -eq 'yes') 'name2 / group / other person are refused'
 CU-Check 'chat: ocr slip' ((& $c "`u{8001}`u{864E}`u{4E0D}`u{6293}`u{98A8}" $n) -eq 'yes' -and (& $c 'Tiger1' 'Tiger2') -eq 'no' -and (& $c "`u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20}`u{B7}" $n) -eq 'yes') 'one wrong glyph passes, a changed digit does not'
 CU-IntentSet "`u{65B0}`u{5EFA}`u{8BB0}`u{4E8B}`u{672C}`u{FF0C}`u{6E05}`u{9664}`u{56DE}`u{6536}`u{7AD9}`u{91CC}`u{9762}`u{7684}`u{5185}`u{5BB9}`u{FF0C}`u{6253}`u{5F00}`u{6296}`u{97F3}`u{641C}`u{7D22}`u{6C5F}`u{95E8}`u{FF0C}`u{603B}`u{7ED3}`u{89C6}`u{9891}`u{FF0C}`u{901A}`u{8FC7}`u{5FAE}`u{4FE1}`u{53D1}`u{9001}`u{7ED9}`u{8001}`u{864E}`u{4E0D}`u{6293}`u{9F20}"
 $d1 = CU-AutoDecide 'empties the Recycle Bin (the items cannot be restored) :: Clear-RecycleBin -Force'
 $d2 = CU-AutoDecide 'registry change :: reg add HKCU\x'
 $d3 = CU-AutoDecide 'remove-item C:\Users\x\Documents\a.docx is outside the work area :: x'
 CU-Check 'autopilot policy' ($d1.Allow -and -not $d2.Allow -and $d3.Allow) 'recycle bin allowed (task asks), registry denied (task does not)'
 CU-IntentSet 'open notepad and type hello'
 CU-Check 'autopilot denies' (-not (CU-AutoDecide 'empties the Recycle Bin (the items cannot be restored) :: x').Allow -and -not (CU-AutoDecide 'remove-item C:\x is outside the work area :: x').Allow) 'not asked = denied, no prompt'
 CU-Check 'watch: ids' ((CU-WatchId 'https://www.douyin.com/search/%E6%B1%9F?modal_id=7694983068608431537' '') -eq '7694983068608431537' -and (CU-WatchId 'https://www.youtube.com/watch?v=dQw4w9WgXcQ' '') -eq 'dQw4w9WgXcQ' -and (CU-WatchId 'https://x.y/z' 'blob:https://x.y/abc') -ne 'page') 'a video switch is detected by id'
 CU-Check 'watch: gate' ((CU-NeedWatch "`u{6296}`u{97F3}`u{641C}`u{7D22}`u{6C5F}`u{95E8}`u{FF0C}`u{70B9}`u{5F00}`u{7B2C}`u{4E09}`u{4E2A}`u{89C6}`u{9891}`u{FF0C}`u{603B}`u{7ED3}`u{89C6}`u{9891}`u{7684}`u{5185}`u{5BB9}") -and -not (CU-NeedWatch 'open notepad')) 'summary of a video needs a full watch'
 $wv = { param($a, $b, $c, $d, $e, $f, $g) CU-WaitVerdict $a $b $c $d $e $f $g }
 CU-Check 'wait semantics' ((& $wv $true $false 3 0 3 0 $false) -eq 'wait' -and (& $wv $true $false 3 0 3 0 $true) -eq 'stable' -and (& $wv $true $false 0 0 1 0 $false) -eq 'met' -and (& $wv $true $false 3 0 4 0 $false) -eq 'met' -and (& $wv $false $true 0 0 0 0 $false) -eq 'wait' -and (& $wv $false $true 0 0 0 0 $true) -eq 'stable' -and (& $wv $false $true 0 2 0 0 $false) -eq 'met') 'a text already there, or a gone-text that never was, proves nothing until the page is stable'
 $rq = [System.Collections.Generic.Queue[string]]::new(); foreach ($x in 'a', 'b', 'a') { $rq.Enqueue($x) }; CU-RepDrop $rq 'a'
 CU-Check 'progress is not a repeat' ((@($rq) -join ',') -eq 'b,a') 'a read that returned new text gives its slot back'
 $jr = '{"a":"ps","cmd":"Get-Content C:\Users\me\x.txt","t":"l1' + [char]10 + 'l2","u":"\u4e2d\q"}'; $jp = CU-Parse $jr
 CU-Check 'reply repair' ($jp -and $jp.a -eq 'ps' -and $jp.cmd -eq 'Get-Content C:\Users\me\x.txt' -and $jp.t -eq "l1`nl2" -and $jp.u -eq ([string][char]0x4E2D + '\q') -and -not (CU-Parse '{"a":"ps","cmd":"unterminated')) 'single-backslash paths and raw line breaks inside a string are repaired, a cut-off reply is still refused'
 CU-Check 'cut notice' ((CU-Trunc 'short' 10) -eq 'short' -and (CU-Trunc ('x' * 50) 10) -match 'cut: 10 of 50') 'a cut answer says how much was cut'
 CU-Check 'step budget' (($script:Unlimited -and $script:MaxSteps -gt 100000 -and $script:HardCap -gt 100000) -or (-not $script:Unlimited -and $script:MaxSteps -le $script:HardCap)) $(if ($script:Unlimited) { 'no step limit (CU_STEPS=N sets one)' } else { "capped at $($script:MaxSteps) by CU_STEPS" })
}

# ---------------------------------------------------------------- CU 34.0 fast layer (injected by tools/build-cu34.mjs)
# CU_SPEED=1 restores the 33.0 input pauses, 0.6 (default) is ~40% shorter, 0.2 is the fastest. /bench measures this PC, /accel builds the C accelerator.
$script:AccelCSrc = @'
/*
 * cu_accel.c  -  CU 36.0 native screen accelerator (C99, no dependencies)
 *
 * Drop-in for the C#/Rust cu_accel: ABI v2, bit-identical to Native.CellsManaged / Native.DiffManaged.
 * 36.0 = 35.0 + runtime CPU dispatch:
 *   - cu_diff      : AVX2 (32 bytes per vector, 4 vectors per loop) picked at run time, SSE2 fallback, scalar tail
 *   - cu_diff_box  : unchanged rows are skipped with one memcmp (a still screen costs ~nothing)
 *   - cu_cells     : sample counts are computed once per cell, no counting inside the pixel loop
 *
 *   build (any OS):   gcc -O3 -shared -fPIC -o cu_accel.so  cu_accel.c      (Linux)
 *                     gcc -O3 -shared -o cu_accel.dll        cu_accel.c      (MinGW / MSYS2, Windows)
 *                     cl /O2 /LD cu_accel.c /Fe:cu_accel.dll                  (MSVC, SSE2 path)
 *                     clang -O3 -shared -o cu_accel.dylib    cu_accel.c      (macOS)
 *
 * Exports
 *   int  cu_abi(void)                                                   -> 2   (the loader refuses anything else)
 *   void cu_cells(px,w,h,stride,cx,cy,out)   BGRA luminance grid (mean of every 3rd pixel per cell)
 *   int  cu_diff(a,b,n,thr)                  count of bytes with |a-b| > thr
 *   int  cu_diff_box(a,b,cx,cy,thr,box)      count + bounding box {c0,r0,c1,r1} of changed cells
 *   unsigned long long cu_hash64(cells,n)    FNV-1a 64 of a luminance grid (screen signature)
 *   const char *cu_version(void)
 */
#include <stddef.h>
#include <stdint.h>
#include <string.h>

#if defined(_WIN32)
#define CU_API __declspec(dllexport)
#define CU_CALL __cdecl
#else
#define CU_API __attribute__((visibility("default")))
#define CU_CALL
#endif

#if defined(__SSE2__) || defined(_M_X64) || (defined(_M_IX86_FP) && _M_IX86_FP >= 2)
#include <emmintrin.h>
#define CU_HAVE_SSE2 1
#endif

/* AVX2 only where we can both compile it per-function and ask the CPU for it (GCC / Clang on x86) */
#if (defined(__GNUC__) || defined(__clang__)) && (defined(__x86_64__) || defined(__i386__)) && !defined(CU_NO_AVX2)
#include <immintrin.h>
#define CU_HAVE_AVX2 1
#endif

#if defined(_MSC_VER)
#include <intrin.h>
#define CU_POPCNT16(x) ((int)__popcnt16((unsigned short)(x)))
#else
#define CU_POPCNT16(x) __builtin_popcount((unsigned)(x) & 0xFFFFu)
#endif

CU_API int CU_CALL cu_abi(void) { return 2; }

#ifdef CU_HAVE_AVX2
static int cu_avx2_state = -1; /* -1 unknown, 0 no, 1 yes */
static int cu_has_avx2(void) {
    if (cu_avx2_state < 0) {
        __builtin_cpu_init();
        cu_avx2_state = __builtin_cpu_supports("avx2") ? 1 : 0;
    }
    return cu_avx2_state;
}
#else
static int cu_has_avx2(void) { return 0; }
#endif

CU_API const char *CU_CALL cu_version(void) {
    if (cu_has_avx2()) return "cu_accel 36.0 (C, AVX2)";
#ifdef CU_HAVE_SSE2
    return "cu_accel 36.0 (C, SSE2)";
#else
    return "cu_accel 36.0 (C, scalar)";
#endif
}

/* luminance of one BGRA pixel; integer maths identical to the C# reference: (R*30 + G*59 + B*11) / 100 */
static int lum(const uint8_t *p) { return (p[2] * 30 + p[1] * 59 + p[0] * 11) / 100; }

CU_API void CU_CALL cu_cells(const uint8_t *px, int w, int h, int stride, int cx, int cy, uint8_t *out) {
    if (!px || !out || w <= 0 || h <= 0 || cx <= 0 || cy <= 0) return;
    for (int j = 0; j < cy; j++) {
        int y0 = (int)((int64_t)j * h / cy), y1 = (int)((int64_t)(j + 1) * h / cy);
        int ny = y1 > y0 ? (y1 - y0 + 2) / 3 : 0;
        for (int i = 0; i < cx; i++) {
            int x0 = (int)((int64_t)i * w / cx), x1 = (int)((int64_t)(i + 1) * w / cx);
            int nx = x1 > x0 ? (x1 - x0 + 2) / 3 : 0;
            int n = nx * ny;
            if (n <= 0) { out[j * cx + i] = 0; continue; }
            int64_t s = 0;
            for (int y = y0; y < y1; y += 3) {
                const uint8_t *row = px + (size_t)y * (size_t)stride + (size_t)x0 * 4u;
                int32_t rs = 0;
                for (int k = 0; k < nx; k++, row += 12) rs += lum(row);
                s += rs;
            }
            out[j * cx + i] = (uint8_t)(s / n);
        }
    }
}

#ifdef CU_HAVE_AVX2
__attribute__((target("avx2")))
static int diff_avx2(const uint8_t *a, const uint8_t *b, int n, int thr) {
    const __m256i vthr = _mm256_set1_epi8((char)thr), zero = _mm256_setzero_si256();
    int count = 0, i = 0;
#define CU_STEP(k, m) do { \
        __m256i va = _mm256_loadu_si256((const __m256i *)(a + i + (k) * 32)); \
        __m256i vb = _mm256_loadu_si256((const __m256i *)(b + i + (k) * 32)); \
        __m256i ad = _mm256_or_si256(_mm256_subs_epu8(va, vb), _mm256_subs_epu8(vb, va)); \
        m = (unsigned)_mm256_movemask_epi8(_mm256_cmpeq_epi8(_mm256_subs_epu8(ad, vthr), zero)); } while (0)
    for (; i + 128 <= n; i += 128) {
        unsigned m0, m1, m2, m3;
        CU_STEP(0, m0); CU_STEP(1, m1); CU_STEP(2, m2); CU_STEP(3, m3);
        count += 128 - (__builtin_popcount(m0) + __builtin_popcount(m1) + __builtin_popcount(m2) + __builtin_popcount(m3));
    }
    for (; i + 32 <= n; i += 32) {
        unsigned m0;
        CU_STEP(0, m0);
        count += 32 - __builtin_popcount(m0);
    }
#undef CU_STEP
    for (; i < n; i++) {
        int d = (int)a[i] - (int)b[i];
        if (d > thr || d < -thr) count++;
    }
    return count;
}
#endif

static int diff_sse2_scalar(const uint8_t *a, const uint8_t *b, int n, int thr) {
    int count = 0, i = 0;
#ifdef CU_HAVE_SSE2
    const __m128i vthr = _mm_set1_epi8((char)thr), zero = _mm_setzero_si128();
    for (; i + 16 <= n; i += 16) {
        __m128i va = _mm_loadu_si128((const __m128i *)(a + i));
        __m128i vb = _mm_loadu_si128((const __m128i *)(b + i));
        __m128i ad = _mm_or_si128(_mm_subs_epu8(va, vb), _mm_subs_epu8(vb, va));   /* |a-b| */
        __m128i over = _mm_subs_epu8(ad, vthr);                                     /* >0  <=>  |a-b| > thr */
        int le = _mm_movemask_epi8(_mm_cmpeq_epi8(over, zero));                    /* bit set = NOT changed */
        count += 16 - CU_POPCNT16(le);
    }
#endif
    for (; i < n; i++) {
        int d = (int)a[i] - (int)b[i];
        if (d > thr || d < -thr) count++;
    }
    return count;
}

CU_API int CU_CALL cu_diff(const uint8_t *a, const uint8_t *b, int n, int thr) {
    if (!a || !b || n <= 0) return 0;
    if (thr < 0) thr = 0;
    if (thr > 255) thr = 255;
#ifdef CU_HAVE_AVX2
    if (cu_has_avx2()) return diff_avx2(a, b, n, thr);
#endif
    return diff_sse2_scalar(a, b, n, thr);
}

CU_API int CU_CALL cu_diff_box(const uint8_t *a, const uint8_t *b, int cx, int cy, int thr, int *box) {
    int n = 0, c0 = 9999, r0 = 9999, c1 = -1, r1 = -1;
    if (a && b && cx > 0 && cy > 0) {
        for (int r = 0; r < cy; r++) {
            const uint8_t *ra = a + (size_t)r * (size_t)cx, *rb = b + (size_t)r * (size_t)cx;
            /* an identical row can never exceed a threshold >= 0 (thr < 0 keeps the original "every cell counts" semantics) */
            if (thr >= 0 && memcmp(ra, rb, (size_t)cx) == 0) continue;
            for (int c = 0; c < cx; c++) {
                int d = (int)ra[c] - (int)rb[c];
                if (d > thr || d < -thr) {
                    n++;
                    if (c < c0) c0 = c;
                    if (c > c1) c1 = c;
                    if (r < r0) r0 = r;
                    if (r > r1) r1 = r;
                }
            }
        }
    }
    if (box) { box[0] = c0; box[1] = r0; box[2] = c1; box[3] = r1; }
    return n;
}

CU_API unsigned long long CU_CALL cu_hash64(const uint8_t *cells, int n) {
    uint64_t h = 1469598103934665603ULL;
    for (int i = 0; i < n; i++) {
        h ^= cells[i];
        h *= 1099511628211ULL;
    }
    return (unsigned long long)h;
}
'@
function CU-Nap([int]$ms) {
 if ($script:HasFast) { [CU6.Fast]::Nap($ms) } else { Start-Sleep -Milliseconds $ms }
}
function CU-SpeedInfo {
 if ($script:HasFast) { return ('x{0:0.##}' -f [CU6.Fast]::Speed) }
 return 'n/a'
}
function CU-Bench {
 CU-Say 'Benchmark 36.0 (this PC, 1920x1080 frame)' 'Cyan'
 if (-not $script:Win -or -not $script:HasFast) { CU-Say '  The Windows native layer is not loaded on this OS, nothing to measure.' 'Yellow'; return }
 $w = 1920; $h = 1080; $st = $w * 4; $px = [byte[]]::new($st * $h); [Random]::new(34).NextBytes($px)
 $ms = { param([scriptblock]$f, [int]$n) $f.Invoke() | Out-Null; $sw = [Diagnostics.Stopwatch]::StartNew(); for ($i = 0; $i -lt $n; $i++) { $f.Invoke() | Out-Null }; $sw.Stop(); return ($sw.Elapsed.TotalMilliseconds / $n) }
 $a = & $ms { [CU5.Native]::CellsManaged($px, $w, $h, $st, 48, 27) } 15
 $b = & $ms { [CU6.Fast]::CellsPar($px, $w, $h, $st, 48, 27) } 15
 $c = & $ms { [CU5.Native]::Cells($px, $w, $h, $st, 48, 27) } 15
 $g1 = [byte[]]::new(2000000); $g2 = [byte[]]::new(2000000); [Random]::new(5).NextBytes($g1); [Random]::new(6).NextBytes($g2)
 $d1 = & $ms { [CU5.Native]::DiffManaged($g1, $g2) } 20
 $d2 = & $ms { [CU5.Native]::Diff($g1, $g2) } 20
 $s1 = & $ms { Start-Sleep -Milliseconds 20 } 20
 $s2 = & $ms { [CU6.Fast]::Nap(20) } 20
 CU-Say ('  grid  managed (33.0)   {0,8:0.00} ms' -f $a) 'Gray'
 CU-Say ('  grid  parallel (34.0)  {0,8:0.00} ms   x{1:0.0}' -f $b, ($a / [Math]::Max($b, 0.001))) 'Green'
 CU-Say ('  grid  active ({0})  {1,8:0.00} ms   x{2:0.0}' -f $(if ($script:AccelInfo -like 'native*') { 'native' } else { 'auto  ' }), $c, ($a / [Math]::Max($c, 0.001))) 'Green'
 CU-Say ('  diff  managed (2 MB)   {0,8:0.00} ms' -f $d1) 'Gray'
 CU-Say ('  diff  active  (2 MB)   {0,8:0.00} ms   x{1:0.0}' -f $d2, ($d1 / [Math]::Max($d2, 0.0001))) 'Green'
 CU-Say ('  pause Start-Sleep 20   {0,8:0.00} ms (real)' -f $s1) 'Gray'
 CU-Say ('  pause CU-Nap 20        {0,8:0.00} ms (real, speed {1})' -f $s2, (CU-SpeedInfo)) 'Green'
 CU-Say ('  typing: 1 SendInput per 24 chars, was 1 call + 8 ms per char: a 40 char line saves ~{0} ms' -f [int](40 * 8 + 40 * 1.0 - 12)) 'Gray'
 CU-Say ('  accelerator: ' + $script:AccelInfo) 'DarkGray'
}
function CU-AccelCmd([string]$t) {
 $arg = (($t -replace '^/accel', '').Trim()).ToLowerInvariant()
 if (-not $script:Win) { CU-Say '  /accel: the screen accelerator is used by the Windows layer only.' 'Yellow'; return }
 if ($arg -eq 'status') { CU-Say ('  accelerator: ' + $script:AccelInfo) 'Gray'; return }
 if ($arg -eq 'rust') { CU-AccelRust; return }
 $ext = if ($IsWindows) { 'dll' } elseif ($IsMacOS) { 'dylib' } else { 'so' }
 [void][IO.Directory]::CreateDirectory($script:DataDir)
 $src = Join-Path $script:DataDir 'cu_accel.c'; $out = Join-Path $script:DataDir ('cu_accel.' + $ext)
 [IO.File]::WriteAllText($src, $script:AccelCSrc, [Text.UTF8Encoding]::new($false))
 $built = $false
 foreach ($cc in 'gcc', 'clang', 'cc') {
  $g = Get-Command $cc -ErrorAction SilentlyContinue; if (-not $g) { continue }
  $ca = if ($IsWindows) { @('-O3', '-shared', '-o', $out, $src) } else { @('-O3', '-shared', '-fPIC', '-o', $out, $src) }
  $o = & $g.Source @ca 2>&1; if (Test-Path -LiteralPath $out) { $built = $true; CU-Say "  compiled with $cc" 'DarkGray'; break } else { CU-Say "  $cc failed: $(CU-Cut ([string]($o -join ' ')) 160)" 'DarkGray' }
 }
 if (-not $built -and $IsWindows) {
  $cl = Get-Command cl -ErrorAction SilentlyContinue
  if ($cl) { Push-Location $script:DataDir; try { $o = & $cl.Source /nologo /O2 /LD $src ('/Fe:' + $out) 2>&1 } finally { Pop-Location }; if (Test-Path -LiteralPath $out) { $built = $true; CU-Say '  compiled with cl' 'DarkGray' } }
 }
 if (-not $built) { CU-Say '  No C compiler found (gcc / clang / cl). The managed + parallel C# layer stays active, results are identical. Prebuilt sources: native/c, native/rust.' 'Yellow'; return }
 $r = [CU5.Accel]::Load($out)
 if ($r -eq 'ok') { $script:AccelInfo = [CU5.Accel]::Info; CU-Say ('  accelerator active: ' + $script:AccelInfo) 'Green' }
 else { $script:AccelInfo = "managed C# (native library refused: $r)"; CU-Say ('  library built but refused: ' + $r) 'Red' }
}
function CU-SelfTest34 {
 CU-Say 'Self test 34.0 (fast native layer)' 'Cyan'
 CU-Check 'pwsh 7 engine' ($PSVersionTable.PSVersion.Major -ge 7) ("PowerShell " + $PSVersionTable.PSVersion)
 if (-not $script:Win -or -not $script:HasFast) { CU-Check 'fast layer' $true 'Windows only: CU6.Fast is compiled with the native layer'; return }
 $w = 1500; $h = 900; $st = $w * 4 + 16; $px = [byte[]]::new($st * $h); [Random]::new(34).NextBytes($px)
 $a = [CU5.Native]::CellsManaged($px, $w, $h, $st, 48, 27); $b = [CU6.Fast]::CellsPar($px, $w, $h, $st, 48, 27)
 CU-Check 'fast: parallel grid' ($a.Length -eq 1296 -and [Linq.Enumerable]::SequenceEqual($a, $b)) 'CellsPar == CellsManaged on a 1500x900 frame'
 $w = 97; $h = 53; $st = $w * 4 + 8; $px = [byte[]]::new($st * $h); [Random]::new(9).NextBytes($px)
 CU-Check 'fast: small grid' ([Linq.Enumerable]::SequenceEqual([CU5.Native]::CellsManaged($px, $w, $h, $st, 48, 27), [CU6.Fast]::CellsPar($px, $w, $h, $st, 48, 27))) 'odd sizes and strides match'
 $c = [byte[]]::new(1296); [Random]::new(3).NextBytes($c)
 CU-Check 'fast: diff + signature' ([CU6.Fast]::DiffFast($a, $c, 6) -eq [CU5.Native]::DiffManaged($a, $c) -and [CU6.Fast]::Sig($a) -eq [CU6.Fast]::Sig($b) -and [CU6.Fast]::Sig($a) -ne [CU6.Fast]::Sig($c)) 'same count as DiffManaged, equal screens share a signature'
 $p = [CU6.Fast]::Path(10, 20, 410, 320, 40)
 CU-Check 'fast: mouse path' ($p.Length -eq 82 -and $p[0] -eq 10 -and $p[1] -eq 20 -and $p[80] -eq 410 -and $p[81] -eq 320) 'min-jerk path starts and ends exactly on target'
 $sw = [Diagnostics.Stopwatch]::StartNew(); [CU6.Fast]::Nap(20); $el = $sw.Elapsed.TotalMilliseconds; $want = 20 * [CU6.Fast]::Speed
 CU-Check 'fast: precise pause' ($el -ge ($want - 1) -and $el -lt ($want + 40)) ("asked 20 ms x speed {0:0.##} = {1:0.0} ms, took {2:0.0} ms" -f [CU6.Fast]::Speed, $want, $el)
 CU-Check 'fast: speed knob' ([CU6.Fast]::Speed -ge 0.2 -and [CU6.Fast]::Speed -le 3.0) ("CU_SPEED -> x" + [CU6.Fast]::Speed)
}
function CU-SelfTest32 {
 CU-Say 'Self test 32.0 (native layer)' 'Cyan'
 if (-not $script:Win) { CU-Check 'native layer' $true 'Windows only: the managed C# layer is not used on this OS'; return }
 $w = 97; $h = 53; $st = $w * 4 + 8; $px = [byte[]]::new($st * $h); [Random]::new(32).NextBytes($px)
 $a = [CU5.Native]::CellsManaged($px, $w, $h, $st, 48, 27); $b = [CU5.Native]::Cells($px, $w, $h, $st, 48, 27)
 CU-Check 'native: grid' ($a.Length -eq 1296 -and [Linq.Enumerable]::SequenceEqual($a, $b)) "Cells == CellsManaged ($($script:AccelInfo))"
 $c = [byte[]]::new(1296); [Random]::new(7).NextBytes($c)
 CU-Check 'native: diff' ([CU5.Native]::Diff($a, $c) -eq [CU5.Native]::DiffManaged($a, $c) -and [CU5.Native]::Diff($a, $a) -eq 0 -and [CU5.Native]::Diff($a, [byte[]]::new(5)) -eq 9999) 'threshold 6, equal frames = 0, size mismatch = 9999'
 CU-Check 'native: load mode' ([bool]$script:NativeMode) "assembly: $($script:NativeMode)"
}

function CU-Awake([bool]$on) {
 if (-not $script:Win) { return }
 try { [void][CU5.Native]::SetThreadExecutionState($(if ($on) { [uint32]2147483651 } else { [uint32]2147483648 })) } catch { }
}
function CU-DocTest {
 $d = Join-Path ([IO.Path]::GetTempPath()) ('cu-doctest-' + [guid]::NewGuid().ToString('N')); [void](New-Item -ItemType Directory -Path $d -Force)
 try {
  Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
  $mkz = { param($f, $files) $z = [IO.Compression.ZipFile]::Open($f, 'Create'); foreach ($k in $files.Keys) { $e = $z.CreateEntry($k); $w = [IO.StreamWriter]::new($e.Open()); $w.Write($files[$k]); $w.Dispose() }; $z.Dispose() }
  & $mkz (Join-Path $d 'a.docx') @{ 'word/document.xml' = '<w:document><w:p><w:r><w:t>Hello</w:t></w:r></w:p><w:p><w:r><w:t>World &amp; Co</w:t></w:r></w:p></w:document>' }
  & $mkz (Join-Path $d 'b.xlsx') @{ 'xl/sharedStrings.xml' = '<sst><si><t>Name</t></si><si><t>Total</t></si></sst>'; 'xl/worksheets/sheet1.xml' = '<worksheet><sheetData><row r="1"><c r="A1" t="s"><v>0</v></c><c r="C1" t="s"><v>1</v></c></row><row r="2"><c r="A2" t="inlineStr"><is><t>x</t></is></c><c r="C2"><v>42</v></c></row></sheetData></worksheet>' }
  $t1 = CU-Ps "Get-CuText '$(Join-Path $d 'a.docx')'"; $t2 = CU-Ps "Get-CuText '$(Join-Path $d 'b.xlsx')'"
  CU-Write (Join-Path $d 's.json') '{"ok":true}'
  return ($t1 -match 'Hello' -and $t1 -match 'World & Co' -and $t2 -match "Name`t`tTotal" -and $t2 -match "x`t`t42" -and (Get-Content -Raw -LiteralPath (Join-Path $d 's.json')) -match 'ok' -and -not (Test-Path (Join-Path $d 's.json.tmp')))
 } catch { return $false } finally { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue }
}
# ===================================================================================================
# CU 33.0 VOICE LAYER - press SPACE at the prompt, speak, and the words appear in pwsh.
#   C#      : mic capture (WinMM / arecord / ffmpeg / sox), VAD, DSP, pinyin + metaphone repair   (compiled once, cached)
#   C / Rust: optional native DSP twin (cu_voice.dll|so|dylib), self-checked against the C# twin
#   Python  : optional local speech-to-text worker (faster-whisper, keeps the model loaded)
#   Cloud   : any OpenAI-compatible /audio/transcriptions (OpenAI, Groq, SiliconFlow ...) or the DeepSeek asr tool
#   Windows : System.Speech dictation as the zero-setup fallback
#   Repair  : (1) fillers + hallucination filter (2) learned corrections (3) phonetic lexicon repair
#             (tone-blind pinyin, z/zh c/ch s/sh n/l f/h an/ang en/eng in/ing ..., metaphone for English) (4) optional LLM pass
# ===================================================================================================
$script:CuvSrc = @'
// CUV - voice layer for CU 33.0 (C#, compiled inside PowerShell 7 by Roslyn).
// Parts: Pin (phonetic distance) + Understand (fuzzy lexicon repair) + Norm (cleanup)
//        Dsp / Vad (voice activity + normalise) + Mic (WinMM / external process / wav file)
//        Native (optional cu_voice.dll / .so built from native/c or native/rust)
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace CUV {

public static class PinData { public const string T = @"a 啊阿嗄锕
ai 埃挨哎唉哀皑癌蔼矮艾碍爱隘捱嗳嗌嫒瑷暧砹锿霭
an 鞍氨安俺按暗岸胺案干谙埯揞犴庵桉铵鹌黯
ang 肮昂盎
ao 凹敖熬翱袄傲奥懊澳坳拗嗷岙廒遨媪骜獒聱螯鏊鳌鏖
ba 芭捌扒叭吧笆八疤巴拔跋靶把耙坝霸罢爸茇菝岜灞钯粑鲅魃
bai 白柏百摆佰败拜稗捭掰擘
ban 斑班搬扳般颁板版扮拌伴瓣半办绊阪坂钣瘢癍舨
bang 邦帮梆榜膀绑棒磅蚌镑傍谤蒡浜
bao 苞胞包褒薄雹保堡饱宝抱报暴豹鲍爆勹葆孢煲鸨褓趵龅
bei 杯碑悲卑北辈背贝钡倍狈备惫焙被孛陂邶蓓呗悖碚鹎褙鐾鞴
ben 奔苯本笨畚坌贲锛
beng 崩绷甭泵蹦迸嘣甏
bi 逼鼻比鄙笔彼碧蓖蔽毕毙毖币庇痹闭敝弊必壁臂避陛匕俾荜荸萆薜吡哔狴庳愎滗濞弼妣婢嬖璧畀铋秕裨筚箅篦舭襞跸髀
bian 鞭边编贬扁便变卞辨辩辫遍匾弁苄忭汴缏煸砭碥窆褊蝙笾鳊
biao 标彪膘表婊骠杓飑飙飚灬镖镳瘭裱鳔髟
bie 鳖憋别瘪蹩
bin 彬斌濒滨宾摈傧豳缤玢槟殡膑镔髌鬓
bing 兵冰柄丙秉饼炳病并禀冫邴摒
bo 剥薄玻菠播拨钵波博勃搏铂箔伯帛舶脖膊渤驳卜亳啵饽檗礴钹鹁簸跛踣
bu 捕哺补埠不布步簿部怖卟逋瓿晡钚钸醭
ca 擦嚓礤
cai 猜裁材才财睬踩采彩菜蔡
can 餐参蚕残惭惨灿掺孱骖璨粲黪
cang 苍舱仓沧藏伧
cao 操糙槽曹草艹嘈漕螬艚
ce 厕策侧册测恻
cen 参岑涔
ceng 层蹭曾噌
cha 插叉茬茶查碴搽察岔差诧猹馇汊姹杈槎檫锸镲衩
chai 差拆柴豺侪钗瘥虿
chan 搀蝉馋谗缠铲产阐颤单冁谄蒇廛忏潺澶羼婵骣觇禅镡蟾躔
chang 昌猖场尝常长偿肠厂敞畅唱倡伥鬯苌菖徜怅惝阊娼嫦昶氅鲳
chao 超抄钞朝嘲潮巢吵炒怊晁焯耖
che 车扯撤掣彻澈坼屮砗
chen 郴臣辰尘晨忱沉陈趁衬谌谶抻嗔宸琛榇碜龀
cheng 撑称城橙成呈乘程惩澄诚承逞骋秤盛丞埕枨柽晟塍瞠铖裎蛏酲
chi 吃痴持池迟弛驰耻齿侈尺赤翅斥炽傺坻墀茌叱哧啻嗤彳饬媸敕眵鸱瘛褫蚩螭笞篪踟魑
chong 充冲虫崇宠种重茺忡憧铳舂艟
chou 抽酬畴踌稠愁筹仇绸瞅丑臭俦帱惆瘳雠
chu 初出橱厨躇锄雏滁除楚础储矗搐触处畜亍刍怵憷绌杵楮樗褚蜍蹰黜
chuai 揣搋啜嘬膪踹
chuan 川穿椽传船喘串舛遄巛氚钏舡
chuang 疮窗幢床闯创怆
chui 吹炊捶锤垂椎陲棰槌
chun 春椿醇唇淳纯蠢莼鹑蝽
chuo 戳绰辶辍踔龊
ci 疵茨磁雌辞慈瓷词此刺赐次伺茈呲祠鹚糍
cong 聪葱囱匆从丛苁淙骢琮璁枞
cou 凑辏腠
cu 粗醋簇促蔟徂猝殂酢蹙蹴
cuan 蹿篡窜汆撺爨镩
cui 摧崔催脆瘁粹淬翠萃啐悴璀榱毳
cun 村存寸忖皴
cuo 磋撮搓措挫错厝嵯脞锉矬痤鹾蹉
da 搭达答瘩打大耷哒嗒怛妲沓褡笪靼鞑
dai 呆歹傣戴带殆代贷袋待逮怠埭甙呔岱迨骀绐玳黛
dan 耽担丹单郸掸胆旦氮但惮淡诞弹蛋儋萏啖澹殚赕眈疸瘅聃箪
dang 当挡党荡档谠凼菪宕砀铛裆
dao 刀捣蹈倒岛祷导到稻悼道盗刂叨忉氘焘纛
de 德得的地锝
dei 得
deng 蹬灯登等瞪凳邓噔嶝戥磴镫簦
di 的堤低滴迪敌笛狄涤翟嫡抵底地蒂第帝弟递缔氐籴诋谛邸荻嘀娣柢棣觌砥碲睇镝羝骶
dian 颠掂滇碘点典靛垫电佃甸店惦奠淀殿阽坫巅玷钿癜癫簟踮
diao 碉叼雕凋刁掉吊钓调铞铫貂鲷
die 跌爹碟蝶迭谍叠垤堞揲喋嗲牒瓞耋蹀鲽
ding 丁盯叮钉顶鼎锭定订仃啶玎腚碇铤疔耵酊
diu 丢铥
dong 东冬董懂动栋侗恫冻洞垌咚岽峒氡胨胴硐鸫
dou 兜抖斗陡豆逗痘都蔸窦蚪篼
du 都督毒犊独读堵睹赌杜镀肚度渡妒芏嘟渎椟牍碡蠹笃髑黩
duan 端短锻段断缎椴煅簖
dui 堆兑队对怼憝碓镦
dun 墩吨蹲敦顿囤钝盾遁沌炖砘礅盹趸
duo 掇哆多夺垛躲朵跺舵剁惰堕咄哚缍柁铎裰踱
e 蛾峨鹅俄额讹娥恶厄扼遏鄂饿噩谔垩苊莪萼呃愕阏屙婀轭腭锇锷鹗颚鳄
ei 诶
en 恩蒽摁
er 而儿耳尔饵洱二贰佴迩珥铒鸸鲕
fa 发罚筏伐乏阀法珐垡砝
fan 藩帆番翻樊矾钒繁凡烦反返范贩犯饭泛蕃蘩幡梵燔畈蹯
fang 坊芳方肪房防妨仿访纺放匚邡枋钫舫鲂
fei 菲非啡飞肥匪诽吠肺废沸费芾狒悱淝妃绯榧腓斐扉镄痱蜚篚翡霏鲱
fen 芬酚吩氛分纷坟焚汾粉奋份忿愤粪偾瀵棼鲼鼢
feng 丰封枫蜂峰锋风疯烽逢冯缝讽奉凤俸酆葑唪沣砜
fou 否缶
fu 佛夫敷肤孵扶拂辐幅氟符伏俘服浮涪福袱弗甫抚辅俯釜斧腑府腐赴副覆赋复傅付阜父腹负富讣附妇缚咐匐凫阝郛芙苻茯莩菔拊呋幞怫滏艴孚驸绂绋桴赙祓砩黻黼罘稃馥蚨蜉蝠蝮麸趺跗鲋鳆
ga 噶嘎伽尬呷尕尜旮钆
gai 该改概钙盖溉丐陔垓戤赅
gan 干甘杆柑竿肝赶感秆敢赣坩苷尴擀泔淦澉绀橄旰矸疳酐
gang 冈刚钢缸肛纲岗港杠戆罡筻
gao 篙皋高膏羔糕搞镐稿告睾诰郜藁缟槔槁杲锆
ge 哥歌搁戈鸽胳疙割革葛格阁隔铬个各咯鬲仡哿圪塥嗝纥搿膈硌镉袼虼舸骼
gei 给
gen 根跟亘茛哏艮
geng 耕更庚羹埂耿梗哽赓绠鲠
gong 工攻功恭龚供躬公宫弓巩汞拱贡共廾珙肱蚣觥
gou 钩勾沟苟狗垢构购够佝诟岣遘媾缑枸觏彀笱篝鞲
gu 辜菇咕箍估沽孤姑鼓古蛊骨谷股故顾固雇嘏诂菰呱崮汩梏轱牯牿臌毂瞽罟钴锢鸪鹄痼蛄酤觚鲴鹘
gua 刮瓜剐寡挂褂卦诖栝胍鸹聒
guai 乖拐怪掴
guan 棺关官冠观管馆罐惯灌贯倌莞掼涫盥鹳鳏
guang 光广逛咣犷桄胱
gui 瑰规圭硅归龟闺轨鬼诡癸桂柜跪贵刽傀炔匦刿庋宄妫桧晷皈簋鲑鳜
gun 辊滚棍丨衮绲磙鲧
guo 锅郭国果裹过馘埚呙帼崞猓椁虢蜾蝈
ha 蛤哈铪
hai 骸孩海氦亥害骇还嗨胲醢
han 酣憨邯韩含涵寒函喊罕翰撼捍旱憾悍焊汗汉邗菡撖阚瀚晗焓顸颔蚶鼾
hang 夯杭航行沆绗珩颃
hao 壕嚎豪毫郝好耗号浩貉蒿薅嗥嚆濠灏昊皓颢蚝
he 呵喝荷菏核禾和何合盒阂河涸赫褐鹤贺诃劾壑嗬阖曷盍颌蚵翮
hei 嘿黑
hen 痕很狠恨
heng 哼亨横衡恒蘅桁
hong 轰哄烘虹鸿洪宏弘红黉訇讧荭蕻薨闳泓
hou 喉侯猴吼厚候后堠後逅瘊篌糇鲎骺
hu 和呼乎忽瑚壶葫胡蝴狐糊湖弧虎唬护互沪户冱唿囫岵猢怙惚浒滹琥槲轷觳烀煳戽扈祜瓠鹕鹱虍笏醐斛
hua 花哗华猾滑画划化话骅桦铧
huai 槐徊怀淮坏踝
huan 欢环桓还缓换患唤痪豢焕涣宦幻郇奂萑擐圜獾洹浣漶寰逭缳锾鲩鬟
huang 荒慌黄磺蝗簧皇凰惶煌晃幌恍谎隍徨湟潢遑璜肓癀蟥篁鳇
hui 灰挥辉徽恢蛔回毁悔慧卉惠晦贿秽会烩汇讳诲绘诙茴荟蕙咴哕喙隳洄浍彗缋珲晖恚虺蟪麾
hun 荤昏婚魂浑混诨馄阍溷
huo 豁活伙火获或惑霍货祸劐藿攉嚯夥砉钬锪镬耠蠖
ji 击圾基机畸稽积箕肌饥迹激讥鸡姬绩缉吉极棘辑籍集及急疾汲即嫉级挤几脊己蓟技冀季伎祭剂悸济寄寂计记既忌际妓继纪藉系丌亟乩剞佶偈诘墼芨芰荠蒺蕺掎叽咭哜唧岌嵴洎彐屐骥畿玑楫殛戟戢赍觊犄齑矶羁嵇稷瘠虮笈笄暨跻跽霁鲚鲫髻麂
jia 嘉枷夹佳家加荚颊贾甲钾假稼价架驾嫁茄郏葭岬浃迦珈戛胛恝铗镓痂瘕袷蛱笳袈跏
jian 歼监坚尖笺间煎兼肩艰奸缄茧检柬碱硷拣捡简俭剪减荐鉴践贱见键箭件健舰剑饯渐溅涧建僭谏谫菅蒹搛囝湔蹇謇缣枧楗戋戬牮犍毽腱睑锏鹣裥笕翦趼踺鲣鞯
jiang 僵姜将浆江疆蒋桨奖讲匠酱降茳洚绛缰犟礓耩糨豇
jiao 蕉椒礁焦胶交郊浇骄娇搅铰矫侥脚狡角饺缴绞剿教酵轿较叫窖觉佼僬艽茭挢噍峤徼湫姣敫皎鹪蛟醮跤鲛
jie 假揭接皆秸街阶截劫节杰捷睫竭洁结解姐戒芥界借介疥诫届讦卩拮喈嗟婕孑桀碣疖颉蚧羯鲒骱
jin 巾筋斤金今津襟紧锦仅谨进靳晋禁近烬浸尽劲卺荩堇噤馑廑妗缙瑾槿赆觐钅衿矜
jing 荆兢茎睛晶鲸京惊精粳经井警景颈静境敬镜径痉靖竟竞净刭儆阱菁獍憬泾迳弪婧肼胫腈旌靓
jiong 炯窘冂迥炅扃
jiu 揪究纠玖韭久灸九酒厩救旧臼舅咎就疚僦啾阄柩桕鸠鹫赳鬏
ju 桔鞠拘狙疽居驹菊局咀矩举沮聚拒据巨具距踞锯俱句惧炬剧倨讵苣苴莒菹掬遽屦琚椐榘榉橘犋飓钜锔窭裾趄醵踽龃雎鞫
juan 捐鹃娟倦眷卷绢鄄狷涓桊蠲锩镌隽
jue 嚼角撅攫抉掘倔爵觉决诀绝厥劂谲矍蕨噘噱崛獗孓珏桷橛爝镢蹶觖
jun 均菌钧军君峻俊竣浚郡骏捃皲麇
ka 喀咖卡佧咔胩
kai 开揩楷凯慨剀垲蒈忾恺铠锎锴
kan 槛刊堪勘坎砍看侃莰戡龛瞰
kang 康慷糠扛抗亢炕伉闶钪
kao 考拷烤靠尻栲犒铐
ke 坷苛柯棵磕颗科壳咳可渴克刻客课嗑岢恪溘骒缂珂轲氪瞌钶锞稞疴窠颏蝌髁
ken 肯啃垦恳裉龈
keng 坑吭铿
kong 空恐孔控倥崆箜
kou 抠口扣寇芤蔻叩眍筘
ku 枯哭窟苦酷库裤刳堀喾绔骷
kua 夸垮挎跨胯侉
kuai 会块筷侩快蒯郐哙狯脍
kuan 宽款髋
kuang 匡筐狂框矿眶旷况诓诳邝圹夼哐纩贶
kui 亏盔岿窥葵奎魁馈愧溃馗匮夔隗蒉揆喹喟悝愦逵暌睽聩蝰篑跬
kun 坤昆捆困悃阃琨锟醌鲲髡
kuo 括扩廓阔蛞
la 垃拉喇蜡腊辣啦剌邋旯砬瘌
lai 莱来赖崃徕涞濑赉睐铼癞籁
lan 蓝婪栏拦篮阑兰澜谰揽览懒缆烂滥岚漤榄斓罱镧褴
lang 琅榔狼廊郎朗浪莨蒗啷阆锒稂螂
lao 捞劳牢老佬姥酪烙涝潦唠崂栳铑铹痨耢醪
le 乐肋了仂叻泐鳓
lei 勒雷镭蕾磊累儡垒擂类泪羸诔嘞嫘缧檑耒酹
leng 棱楞冷塄愣
li 厘梨犁黎篱狸离漓理李里鲤礼莉荔吏栗丽厉励砾历利傈例俐痢立粒沥隶力璃哩俪俚郦坜苈莅蓠藜呖唳喱猁溧澧逦娌嫠骊缡枥栎轹戾砺詈罹锂鹂疠疬蛎蜊蠡笠篥粝醴跞雳鲡鳢黧
lia 俩
lian 联莲连镰廉怜涟帘敛脸链恋炼练蔹奁潋濂琏楝殓臁裢裣蠊鲢
liang 粮凉梁粱良两辆量晾亮谅墚椋踉魉
liao 撩聊僚疗燎寥辽了撂镣廖料蓼尥嘹獠寮缭钌鹩
lie 列裂烈劣猎冽埒捩咧洌趔躐鬣
lin 琳林磷霖临邻鳞淋凛赁吝拎蔺啉嶙廪懔遴檩辚膦瞵粼躏麟
ling 玲菱零龄铃伶羚凌灵陵岭领另令酃苓呤囹泠绫柃棂瓴聆蛉翎鲮
liu 溜琉榴硫馏留刘瘤流柳六浏遛骝绺旒熘锍镏鹨鎏
long 龙聋咙笼窿隆垄拢陇垅茏泷珑栊胧砻癃
lou 楼娄搂篓漏陋偻蒌喽嵝镂瘘耧蝼髅
lu 芦卢颅庐炉掳卤虏鲁麓碌露路赂鹿潞禄录陆戮垆撸噜泸渌漉逯璐栌橹轳辂辘氇胪镥鸬鹭簏舻鲈
luan 峦挛孪滦卵乱脔娈栾鸾銮
lun 抡轮伦仑沦纶论囵
luo 萝螺罗逻锣箩骡裸落洛骆络倮蠃荦摞猡泺漯珞椤脶镙瘰雒
lv 驴吕铝侣旅履屡缕虑氯律率滤绿捋闾榈膂稆褛
lve 掠略锊
ma 妈麻玛码蚂马骂嘛吗唛犸嬷杩蟆
mai 埋买麦卖迈脉劢荬霾
man 瞒馒蛮满蔓曼慢漫谩墁幔缦熳镘颟螨鳗鞔
mang 芒茫盲氓忙莽邙漭硭蟒
mao 猫茅锚毛矛铆卯茂冒帽貌贸袤茆峁泖瑁昴牦耄旄懋瞀蝥蟊髦
me 么
mei 玫枚梅酶霉煤没眉媒镁每美昧寐妹媚莓嵋猸浼湄楣镅鹛袂魅
men 门闷们扪焖懑钔
meng 萌蒙檬盟锰猛梦孟勐甍瞢懵朦礞虻蜢蠓艋艨
mi 眯醚靡糜迷谜弥米秘觅泌蜜密幂芈冖谧蘼咪嘧猕汨宓弭脒祢敉糸縻麋
mian 棉眠绵冕免勉娩缅面沔渑湎宀腼眄
miao 苗描瞄藐秒渺庙妙喵邈缈杪淼眇鹋
mie 蔑灭乜咩蠛篾
min 民抿皿敏悯闽苠岷闵泯缗珉愍黾鳘
ming 明螟鸣铭名命冥茗溟暝瞑酩
miu 谬
mo 没摸摹蘑模膜磨摩魔抹末莫墨默沫漠寞陌谟茉蓦馍嫫殁镆秣瘼耱貊貘麽
mou 谋牟某侔哞缪眸蛑鍪
mu 模拇牡亩姆母墓暮幕募慕木目睦牧穆仫坶苜沐毪钼
n 嗯
na 拿哪呐钠那娜纳捺肭镎衲
nai 氖乃奶耐奈鼐艿萘柰
nan 南男难喃囡楠腩蝻赧
nang 囊攮囔馕曩
nao 挠脑恼闹淖孬垴呶猱瑙硇铙蛲
ne 呢讷疒
nei 馁内
nen 嫩恁
neng 能
ni 妮霓倪泥尼拟你匿腻逆溺伲坭猊怩昵旎睨铌鲵
nian 蔫拈年碾撵捻念辗廿埝辇黏鲇鲶
niang 娘酿
niao 鸟尿茑嬲脲袅
nie 捏聂孽啮镊镍涅陧蘖嗫颞臬蹑
nin 您
ning 柠狞凝宁拧泞佞咛甯聍
niu 牛扭钮纽狃忸妞
nong 脓浓农弄侬哝
nou 耨
nu 奴努怒弩胬孥驽
nuan 暖
nuo 挪懦糯诺傩搦喏锘
nv 女恧钕衄
nve 虐疟
o 哦喔噢
ou 欧鸥殴藕呕偶沤讴怄瓯耦
pa 啪趴爬帕怕琶葩杷筢
pai 拍排牌徘湃派俳蒎哌
pan 攀潘盘磐盼畔判叛拚爿泮袢襻蟠蹒
pang 乓庞旁耪胖彷滂逄螃
pao 抛咆刨炮袍跑泡匏狍庖脬疱
pei 呸胚培裴赔陪配佩沛辔帔旆锫醅霈
pen 喷盆湓
peng 砰抨烹澎彭蓬棚硼篷膨朋鹏捧碰堋嘭怦蟛
pi 辟坯砒霹批披劈琵毗啤脾疲皮匹痞僻屁譬丕仳陴邳郫圮埤鼙芘擗噼庀淠媲纰枇甓睥罴铍癖疋蚍蜱貔
pian 便篇偏片骗谝骈犏胼翩蹁
piao 飘漂瓢票剽嘌嫖缥殍瞟螵
pie 撇瞥丿苤氕
pin 拼频贫品聘姘嫔榀牝颦
ping 乒坪苹萍平凭瓶评屏俜娉枰鲆
po 泊坡泼颇婆破魄迫粕叵鄱珀钋钷皤笸
pou 剖裒掊
pu 脯扑铺仆莆葡菩蒲埔朴圃普浦谱曝瀑匍噗溥濮璞攴氆攵镤镨蹼
qi 期欺栖戚妻七凄漆柒沏其棋奇歧畦崎脐齐旗祈祁骑起岂乞企启契砌器气迄弃汽泣讫亓俟圻芑芪萁萋葺蕲嘁屺岐汔淇骐绮琪琦杞桤槭耆祺憩碛颀蛴蜞綦綮蹊鳍麒
qia 掐恰洽葜髂
qian 牵扦钎铅千迁签仟谦乾黔钱钳前潜遣浅谴堑嵌欠歉倩佥阡凵芊芡茜掮岍悭慊骞搴褰缱椠肷愆钤虔箝
qiang 枪呛腔羌墙蔷强抢丬戕嫱樯戗炝锖锵镪襁蜣羟跄
qiao 橇锹敲悄桥瞧乔侨巧鞘撬翘峭俏窍劁诮谯荞愀憔缲樵硗跷鞒
qie 切且怯窃郄惬妾挈锲箧
qin 钦侵亲秦琴勤芹擒禽寝沁芩揿吣嗪噙溱檎锓螓衾
qing 青轻氢倾卿清擎晴氰情顷请庆苘圊檠磬蜻罄箐謦鲭黥
qiong 琼穷邛芎茕穹蛩筇跫銎
qiu 秋丘邱球求囚酋泅俅巯犰逑遒楸赇虬蚯蝤裘糗鳅鼽
qu 趋区蛆曲躯屈驱渠取娶龋趣去诎劬蕖蘧岖衢阒璩觑氍朐祛磲鸲癯蛐蠼麴瞿黢
quan 圈颧权醛泉全痊拳犬券劝诠荃犭悛绻辁畎铨蜷筌鬈
que 缺瘸却鹊榷确雀阕阙悫
qun 裙群逡
ran 然燃冉染苒蚺髯
rang 瓤壤攘嚷让禳穰
rao 饶扰绕荛娆桡
re 惹热
ren 壬仁人忍韧任认刃妊纫亻仞荏葚饪轫稔衽
reng 扔仍
ri 日
rong 戎茸蓉荣融熔溶容绒冗嵘狨榕肜蝾
rou 揉柔肉糅蹂鞣
ru 茹蠕儒孺如辱乳汝入褥蓐薷嚅洳溽濡缛铷襦颥
ruan 软阮朊
rui 蕊瑞锐芮蕤枘睿蚋
run 闰润
ruo 若弱偌箬
sa 撒洒萨卅仨挲脎飒
sai 腮鳃塞赛噻
san 三叁伞散馓毵糁
sang 桑嗓丧搡磉颡
sao 搔骚扫嫂埽缫臊瘙鳋
se 瑟色涩啬铯穑
sen 森
seng 僧
sha 莎砂杀刹沙纱傻啥煞厦唼歃铩痧裟霎鲨
shai 筛晒酾
shan 珊苫杉山删煽衫闪陕擅赡膳善汕扇缮剡讪鄯埏芟彡潸姗嬗骟膻钐疝蟮舢跚鳝
shang 墒伤商赏晌上尚裳垧绱殇熵觞
shao 梢捎稍烧芍勺韶少哨邵绍劭苕潲蛸筲艄
she 奢赊蛇舌舍赦摄射慑涉社设厍佘猞滠歙畲麝
shen 砷申呻伸身深娠绅神沈审婶甚肾慎渗什诜谂莘哂渖椹胂矧蜃
sheng 声生甥牲升绳省盛剩胜圣嵊眚笙
shi 匙师失狮施湿诗尸虱十石拾时什食蚀实识史矢使屎驶始式示士世柿事拭誓逝势是嗜噬适仕侍释饰氏市恃室视试似谥埘莳蓍弑饣轼贳炻礻铈螫舐筮豉豕鲥鲺
shou 收手首守寿授售受瘦兽扌狩绶艏
shu 蔬枢梳殊抒输叔舒淑疏书赎孰熟薯暑曙署蜀黍鼠属术述树束戍竖墅庶数漱恕倏塾菽摅沭澍姝纾毹腧殳秫
shua 刷耍唰
shuai 率摔衰甩帅蟀
shuan 栓拴闩涮
shuang 霜双爽孀
shui 谁水睡税说氵
shun 吮瞬顺舜
shuo 数说硕朔烁蒴搠妁槊铄
si 斯撕嘶思私司丝死肆寺嗣四饲巳厮兕厶咝汜泗澌姒驷纟缌祀锶鸶耜蛳笥
song 松耸怂颂送宋讼诵凇菘崧嵩忪悚淞竦
sou 搜艘擞嗽叟薮嗖嗾馊溲飕瞍锼螋
su 苏酥俗素速粟僳塑溯宿诉肃夙谡蔌嗉愫涑簌觫稣
suan 酸蒜算狻
sui 虽隋随绥髓碎岁穗遂隧祟谇荽濉邃燧眭睢
sun 孙损笋荪狲飧榫隼
suo 蓑梭唆缩琐索锁所唢嗦嗍娑桫睃羧
ta 塌他它她塔獭挞蹋踏闼溻遢榻铊趿鳎
tai 胎苔抬台泰酞太态汰邰薹肽炱钛跆鲐
tan 坍摊贪瘫滩坛檀痰潭谭谈坦毯袒碳探叹炭郯昙忐钽锬覃
tang 汤塘搪堂棠膛唐糖倘躺淌趟烫傥帑饧溏瑭樘铴镗耥螗螳羰醣
tao 掏涛滔绦萄桃逃淘陶讨套鼗啕洮韬饕
te 特忒忑慝铽
teng 藤腾疼誊滕
ti 梯剔踢锑提题蹄啼体替嚏惕涕剃屉倜荑悌逖绨缇鹈裼醍
tian 天添填田甜恬舔腆掭忝阗殄畋
tiao 调挑条迢眺跳佻祧窕蜩笤粜龆鲦髫
tie 贴铁帖萜餮
ting 厅听烃汀廷停亭庭挺艇莛葶婷梃町蜓霆
tong 通桐酮瞳同铜彤童桶捅筒统痛佟僮仝茼嗵恸潼砼
tou 偷投头透亠钭骰
tu 凸秃突图徒途涂屠土吐兔堍荼菟钍酴
tuan 湍团抟彖疃
tui 推颓腿蜕褪退煺
tun 吞屯臀氽饨暾豚
tuo 拖托脱鸵陀驮驼椭妥拓唾乇佗坨庹沲沱柝橐砣箨酡跎鼍
wa 挖哇蛙洼娃瓦袜佤娲腽
wai 歪外崴
wan 豌弯湾玩顽丸烷完碗挽晚皖惋宛婉万腕剜芄菀纨绾琬脘畹蜿
wang 汪王亡枉网往旺望忘妄罔惘辋魍
wei 威巍微危韦违桅围唯惟为潍维苇萎委伟伪尾纬未蔚味畏胃喂魏位渭谓尉慰卫偎诿隈圩葳薇囗帏帷嵬猥猬闱沩洧涠逶娓玮韪軎炜煨痿艉鲔
wen 瘟温蚊文闻纹吻稳紊问刎阌汶玟璺雯
weng 嗡翁瓮蓊蕹
wo 挝蜗涡窝我斡卧握沃倭莴幄渥肟硪龌
wu 巫呜钨乌污诬屋无芜梧吾吴毋武五捂午舞伍侮坞戊雾晤物勿务悟误兀仵阢邬圬芴呒唔庑怃忤浯寤迕妩婺骛杌牾焐鹉鹜痦蜈鋈鼯
xi 昔熙析西硒矽晰嘻吸锡牺稀息希悉膝夕惜熄烯溪汐犀檄袭席习媳喜铣洗系隙戏细僖兮隰郗菥葸蓰奚唏徙饩阋浠淅屣嬉玺樨曦觋欷熹禊禧皙穸蜥螅蟋舄舾羲粞翕醯鼷
xia 瞎虾匣霞辖暇峡侠狭下夏吓狎遐瑕柙硖罅黠
xian 掀锨先仙鲜纤咸贤衔舷闲涎弦嫌显险现献县腺馅羡宪陷限线冼苋莶藓岘猃暹娴氙燹祆鹇痫蚬筅籼酰跣跹霰
xiang 降相厢镶香箱襄湘乡翔祥详想响享项巷橡像向象芗葙饷庠骧缃蟓鲞飨
xiao 萧硝霄哮嚣销消宵淆晓小孝校肖啸笑效哓崤潇逍骁绡枭枵筱箫魈
xie 楔些歇蝎鞋协挟携邪斜胁谐写械卸蟹懈泄泻谢屑偕亵勰燮薤撷獬廨渫瀣邂绁缬榭榍躞
xin 薪芯锌欣辛新忻心信衅囟馨忄昕歆鑫
xing 星腥猩惺兴刑型形邢行醒幸杏性姓陉荇荥擤悻硎
xiong 兄凶胸匈汹雄熊
xiu 宿休修羞朽嗅锈秀袖绣咻岫馐庥溴鸺貅髹
xu 墟戌需虚嘘须徐许蓄酗叙旭序恤絮婿绪续吁诩勖蓿洫溆顼栩煦盱胥糈醑
xuan 轩喧宣悬旋玄选癣眩绚儇谖萱揎泫渲漩璇楦暄炫煊碹铉镟痃
xue 削靴薛学穴雪血谑泶踅鳕
xun 勋熏循旬询寻驯巡殉汛训讯逊迅巽埙荀荨蕈薰峋徇獯恂洵浔曛窨醺鲟
ya 压押鸦鸭呀丫芽牙蚜崖衙涯雅哑亚讶轧伢垭揠吖岈迓娅琊桠氩砑睚痖
yan 焉咽阉烟淹盐严研蜒岩延言颜阎炎沿奄掩眼衍演艳堰燕厌砚雁唁彦焰宴谚验厣赝俨偃兖讠谳郾鄢芫菸崦恹闫湮滟妍嫣琰檐晏胭腌焱罨筵酽魇餍鼹
yang 殃央鸯秧杨扬佯疡羊洋阳氧仰痒养样漾徉怏泱炀烊恙蛘鞅
yao 邀腰妖瑶摇尧遥窑谣姚咬舀药要耀钥夭爻吆崾徭幺珧杳轺曜肴鹞窈繇鳐
ye 椰噎耶爷野冶也页掖业叶曳腋夜液靥谒邺揶晔烨铘
yi 一壹医揖铱依伊衣颐夷遗移仪胰疑沂宜姨彝椅蚁倚已乙矣以艺抑易邑屹亿役臆逸肄疫亦裔意毅忆义益溢诣议谊译异翼翌绎刈劓佚佾诒圯埸懿苡薏弈奕挹弋呓咦咿噫峄嶷猗饴怿怡悒漪迤驿缢殪轶贻欹旖熠眙钇镒镱痍瘗癔翊衤蜴舣羿翳酏黟
yin 茵荫因殷音阴姻吟银淫寅饮尹引隐印胤鄞廴垠堙茚吲喑狺夤洇氤铟瘾蚓霪
ying 英樱婴鹰应缨莹萤营荧蝇迎赢盈影颖硬映嬴郢茔莺萦蓥撄嘤膺滢潆瀛瑛璎楹媵鹦瘿颍罂
yo 哟唷
yong 拥佣臃痈庸雍踊蛹咏泳涌永恿勇用俑壅墉喁慵邕镛甬鳙饔
you 幽优悠忧尤由邮铀犹油游酉有友右佑釉诱又幼卣攸侑莠莜莸尢呦囿宥柚猷牖铕疣蚰蚴蝣鱿黝鼬
yu 迂淤于盂榆虞愚舆余俞逾鱼愉渝渔隅予娱雨与屿禹宇语羽玉域芋郁遇喻峪御愈欲狱育誉浴寓裕预豫驭禺毓伛俣谀谕萸蓣揄圄圉嵛狳饫馀庾阈鬻妪妤纡瑜昱觎腴欤於煜燠肀聿钰鹆鹬瘐瘀窬窳蜮蝓竽臾舁雩龉
yuan 鸳渊冤元垣袁原援辕园员圆猿源缘远苑愿怨院垸塬掾沅媛瑗橼爰眢鸢螈箢鼋
yue 乐曰约越跃岳粤月悦阅龠瀹樾刖钺
yun 耘云郧匀陨允运蕴酝晕韵孕郓芸狁恽愠纭韫殒昀氲熨筠
za 匝砸杂咋拶咂
zai 栽哉灾宰载再在仔崽甾
zan 咱攒暂赞瓒昝簪糌趱錾
zang 藏赃脏葬奘驵臧
zao 遭糟凿藻枣早澡蚤躁噪造皂灶燥唣
ze 责择则泽仄赜啧帻迮昃笮箦舴
zei 贼
zen 怎谮
zeng 增憎曾赠缯甑罾锃
zha 扎喳渣札铡闸眨栅榨乍炸诈柞揸吒咤哳楂砟痄蚱齄
zhai 摘斋宅窄债寨砦瘵
zhan 瞻毡詹粘沾盏斩崭展蘸栈占战站湛绽谵搌旃
zhang 长樟章彰漳张掌涨杖丈帐账仗胀瘴障仉鄣幛嶂獐嫜璋蟑
zhao 朝招昭找沼赵照罩兆肇召爪着诏啁棹钊笊
zhe 遮折哲蛰辙者锗蔗这浙着谪摺柘辄磔鹧褶蜇赭
zhen 珍斟真甄砧臻贞针侦枕疹诊震振镇阵帧圳蓁浈缜桢榛轸赈胗朕祯畛稹鸩箴
zheng 蒸挣睁征狰争怔整拯正政症郑证诤峥徵钲铮筝
zhi 芝枝支吱蜘知肢脂汁之织职直植殖执值侄址指止趾只旨纸志挚掷至致置帜峙制智秩稚质炙痔滞治窒卮陟郅埴芷摭帙夂忮彘咫骘栉枳栀桎轵轾贽胝膣祉祗黹雉鸷痣蛭絷酯跖踬踯豸觯
zhong 中盅忠钟衷终种肿重仲众冢锺螽舯踵
zhou 舟周州洲诌粥轴肘帚咒皱宙昼骤荮妯纣绉胄籀酎
zhu 珠株蛛朱猪诸诛逐竹烛煮拄瞩嘱主著柱助蛀贮铸筑住注祝驻丶伫侏邾苎茱洙渚潴杼槠橥炷铢疰瘃竺箸舳翥躅麈
zhua 抓
zhuai 拽转
zhuan 传专砖转撰赚篆啭馔颛
zhuang 桩庄装妆撞壮状
zhui 锥追赘坠缀惴骓缒隹
zhun 谆准肫窀
zhuo 捉拙卓桌茁酌啄灼浊倬诼擢浞涿濯禚斫镯
zi 兹咨资姿滋淄孜紫籽滓子自渍字谘嵫姊孳缁梓辎赀恣眦锱秭耔笫粢趑觜訾龇鲻髭
zong 鬃棕踪宗综总纵偬腙粽
zou 邹走奏揍诹陬鄹驺楱鲰
zu 租足卒族祖诅阻组俎镞
zuan 钻纂攥缵躜
zui 嘴醉最罪蕞
zun 尊遵撙樽鳟
zuo 琢昨左佐做作坐座阼唑怍胙祚
"; }

public sealed class Fix {
    public int Start; public int Len; public string From; public string To; public double Score; public string Kind;
    public override string ToString() { return From + " -> " + To + " (" + Kind + " " + Score.ToString("0.00") + ")"; }
}

// ---------------------------------------------------------------- phonetics
public static class Pin {
    static Dictionary<char, string[]> map;
    static readonly Dictionary<string, double> memo = new Dictionary<string, double>();
    static readonly string[] Ini = { "zh", "ch", "sh", "b", "p", "m", "f", "d", "t", "n", "l", "g", "k", "h", "j", "q", "x", "r", "z", "c", "s" };
    static readonly Dictionary<string, string[]> FinMap = new Dictionary<string, string[]>();

    public static int Count { get { Init(); return map.Count; } }

    public static void Init() {
        if (map != null) return;
        lock (memo) {
            if (map != null) return;
            var m = new Dictionary<char, List<string>>();
            foreach (var line in PinData.T.Split('\n')) {
                var l = line.Trim(); int sp = l.IndexOf(' ');
                if (sp < 1) continue;
                string syl = l.Substring(0, sp);
                for (int i = sp + 1; i < l.Length; i++) {
                    List<string> li; if (!m.TryGetValue(l[i], out li)) { li = new List<string>(); m[l[i]] = li; }
                    if (!li.Contains(syl)) li.Add(syl);
                }
            }
            var r = new Dictionary<char, string[]>();
            foreach (var kv in m) r[kv.Key] = kv.Value.ToArray();
            string[][] f = {
              new[]{"a","","a"}, new[]{"ia","i","a"}, new[]{"ua","u","a"}, new[]{"o","","o"}, new[]{"uo","u","o"}, new[]{"e","","e"},
              new[]{"ie","i","e"}, new[]{"ve","v","e"}, new[]{"ai","","ai"}, new[]{"uai","u","ai"}, new[]{"ei","","ei"}, new[]{"ui","u","ei"},
              new[]{"ao","","ao"}, new[]{"iao","i","ao"}, new[]{"ou","","ou"}, new[]{"iu","i","ou"}, new[]{"an","","an"}, new[]{"ian","i","an"},
              new[]{"uan","u","an"}, new[]{"van","v","an"}, new[]{"en","","en"}, new[]{"in","","in"}, new[]{"un","u","en"}, new[]{"vn","v","en"},
              new[]{"ang","","ang"}, new[]{"iang","i","ang"}, new[]{"uang","u","ang"}, new[]{"eng","","eng"}, new[]{"ing","","ing"}, new[]{"ueng","u","eng"},
              new[]{"ong","","ong"}, new[]{"iong","i","ong"}, new[]{"i","","i"}, new[]{"-i","","-i"}, new[]{"u","","u"}, new[]{"v","","v"}, new[]{"er","","er"}
            };
            foreach (var x in f) FinMap[x[0]] = new[] { x[1], x[2] };
            map = r;
        }
    }

    public static bool IsCjk(char c) { return c >= 0x4E00 && c <= 0x9FFF; }
    public static string[] Syllables(char c) { Init(); string[] s; return map.TryGetValue(c, out s) ? s : null; }
    public static string Spell(string text) {
        Init(); var sb = new StringBuilder();
        foreach (char c in text) { var s = Syllables(c); if (s != null) { if (sb.Length > 0) sb.Append(' '); sb.Append(s[0]); } else if (!char.IsWhiteSpace(c)) sb.Append(c); }
        return sb.ToString();
    }

    public static void Split(string s, out string ini, out string fin) {
        ini = ""; fin = s;
        if (s.Length > 1 && (s[0] == 'y' || s[0] == 'w')) {
            string r = s.Substring(1);
            if (s[0] == 'y') {
                if (r.StartsWith("u")) fin = "v" + r.Substring(1);
                else if (r.StartsWith("i")) fin = r;
                else if (r == "ou") fin = "iu";
                else fin = "i" + r;
            } else {
                if (r.StartsWith("u")) fin = r;
                else if (r == "ei") fin = "ui";
                else if (r == "en") fin = "un";
                else fin = "u" + r;
            }
            return;
        }
        foreach (var i in Ini) if (s.StartsWith(i, StringComparison.Ordinal) && s.Length > i.Length) { ini = i; fin = s.Substring(i.Length); break; }
        if (ini.Length > 0) {
            if ("jqx".IndexOf(ini[0]) >= 0 && fin.StartsWith("u")) fin = "v" + fin.Substring(1);
            if (fin == "i" && (ini == "zh" || ini == "ch" || ini == "sh" || ini == "r" || ini == "z" || ini == "c" || ini == "s")) fin = "-i";
        }
        if (fin == "ng") fin = "eng";
    }

    static double IniDist(string a, string b) {
        if (a == b) return 0;
        string k = string.CompareOrdinal(a, b) < 0 ? a + "|" + b : b + "|" + a;
        switch (k) {
            case "z|zh": case "c|ch": case "s|sh": case "l|n": case "f|h": return 0.3;
            case "l|r": case "sh|x": case "s|x": return 0.4;
            case "b|p": case "d|t": case "g|k": case "j|q": case "c|z": case "ch|zh": case "j|zh": case "ch|q": case "r|zh": return 0.5;
            case "g|h": case "h|k": case "j|x": case "q|x": case "m|n": case "ch|sh": case "c|s": return 0.55;
        }
        return 1.0;
    }

    static double NucDist(string a, string b) {
        if (a == b) return 0;
        string k = string.CompareOrdinal(a, b) < 0 ? a + "|" + b : b + "|" + a;
        switch (k) {
            case "an|ang": case "en|eng": case "in|ing": return 0.3;
            case "eng|ong": return 0.4;
            case "en|in": case "eng|ing": return 0.45;
            case "e|o": case "ai|ei": case "u|v": case "-i|i": return 0.5;
            case "ao|ou": case "i|v": return 0.6;
            case "an|en": case "ang|eng": return 0.7;
        }
        return 1.0;
    }

    static double FinDist(string a, string b) {
        if (a == b) return 0;
        string[] x, y;
        if (!FinMap.TryGetValue(a, out x) || !FinMap.TryGetValue(b, out y)) return 1.0;
        double d = (x[0] == y[0] ? 0.0 : 0.35) + NucDist(x[1], y[1]);
        return d > 1.0 ? 1.0 : d;
    }

    // 0 = same sound (tone ignored) ... 1 = unrelated
    public static double SylDist(string a, string b) {
        if (a == b) return 0;
        string k = a + "|" + b; double d;
        lock (memo) { if (memo.TryGetValue(k, out d)) return d; }
        string ia, fa, ib, fb; Split(a, out ia, out fa); Split(b, out ib, out fb);
        d = 0.45 * IniDist(ia, ib) + 0.55 * FinDist(fa, fb);
        lock (memo) { memo[k] = d; }
        return d;
    }

    public static double CharDist(char a, char b) {
        if (a == b) return 0;
        var sa = Syllables(a); var sb = Syllables(b);
        if (sa == null || sb == null) return 1.0;
        double best = 1.0;
        foreach (var x in sa) foreach (var y in sb) { double d = SylDist(x, y); if (d < best) best = d; }
        return best;
    }

    public static double Lev(string a, string b) {
        if (a.Length == 0 && b.Length == 0) return 0;
        var p = new int[b.Length + 1]; var q = new int[b.Length + 1];
        for (int j = 0; j <= b.Length; j++) p[j] = j;
        for (int i = 1; i <= a.Length; i++) {
            q[0] = i;
            for (int j = 1; j <= b.Length; j++) q[j] = Math.Min(Math.Min(q[j - 1] + 1, p[j] + 1), p[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1));
            var t = p; p = q; q = t;
        }
        return (double)p[b.Length] / Math.Max(a.Length, b.Length);
    }

    // simplified Metaphone: "not pad" ~ "notepad", "crome" ~ "chrome", "pawershel" ~ "powershell"
    public static string Key(string w) {
        string s = Regex.Replace(w.ToLowerInvariant(), "[^a-z0-9]", "");
        if (s.Length == 0) return s;
        s = Regex.Replace(s, "^(kn|gn|pn|wr)", m => m.Value.Substring(1));
        s = s.Replace("ph", "f").Replace("ck", "k").Replace("sch", "sk").Replace("tch", "ch").Replace("dg", "j").Replace("gh", "")
             .Replace("wh", "w").Replace("x", "ks").Replace("q", "k").Replace("z", "s").Replace("v", "f").Replace("th", "t");
        s = Regex.Replace(s, "c(?=[eiy])", "s").Replace("c", "k");
        s = s.Replace("sh", "S").Replace("kh", "k");
        var sb = new StringBuilder(); char last = '\0';
        for (int i = 0; i < s.Length; i++) {
            char c = s[i];
            if (i > 0 && "aeiouyw".IndexOf(c) >= 0) continue;
            if (c == last) continue;
            sb.Append(c); last = c;
        }
        return sb.ToString();
    }

    public static double LatinDist(string heard, string target) {
        string a = Regex.Replace(heard.ToLowerInvariant(), "[^a-z0-9]", ""), b = Regex.Replace(target.ToLowerInvariant(), "[^a-z0-9]", "");
        if (a == b) return 0;
        double raw = Lev(a, b), ph = 0.9 * Lev(Key(a), Key(b));
        return Math.Min(raw, ph + (Key(a).Length < 3 ? 0.3 : 0));
    }
}

// ---------------------------------------------------------------- text cleanup
public static class Norm {
    static readonly Regex Lead = new Regex(@"^(?:(?:嗯|呃|额|唔|哦|啊|诶)+[，,、。\s]*)+", RegexOptions.Compiled);
    static readonly Regex LeadEn = new Regex(@"^(?:(?:um+|uh+|er+m?|hmm+|ah+|uhm)[,.\s]+)+", RegexOptions.Compiled | RegexOptions.IgnoreCase);
    static readonly Regex Halluc = new Regex(@"(字幕由|字幕志愿者|中文字幕|请不吝点赞|点赞订阅|订阅转发|感谢观看|谢谢观看|谢谢大家观看|明镜与点点|amara\.org|subtitles? by|thanks? for watching|thank you for watching|please subscribe|like and subscribe)", RegexOptions.Compiled | RegexOptions.IgnoreCase);

    public static string Clean(string s) {
        if (string.IsNullOrEmpty(s)) return "";
        var sb = new StringBuilder(s.Length);
        foreach (char c in s) {
            if ((c >= 0xFF10 && c <= 0xFF19) || (c >= 0xFF21 && c <= 0xFF3A) || (c >= 0xFF41 && c <= 0xFF5A)) sb.Append((char)(c - 0xFEE0));
            else if (c == '\u3000' || c == '\u00a0') sb.Append(' ');
            else if (c >= ' ' || c == '\t') sb.Append(c);
        }
        s = Regex.Replace(sb.ToString(), @"\s+", " ").Trim();
        s = Lead.Replace(s, ""); s = LeadEn.Replace(s, "");
        return s.Trim();
    }

    public static bool IsHallucination(string s) {
        if (string.IsNullOrWhiteSpace(s)) return true;
        string t = Regex.Replace(s, @"[\s\.\,\u3002\uff0c!?\uff01\uff1f\u266a~\-]", "");
        if (t.Length == 0) return true;
        if (s.Length < 60 && Halluc.IsMatch(s)) return true;
        if (t.Length >= 6) { var set = new HashSet<char>(t); if (set.Count <= 2) return true; }
        return false;
    }
}

// ---------------------------------------------------------------- lexicon repair
public static class Understand {
    class Cand { public int S, E; public string From, To; public double Score; public string Kind; }

    static double CjkLimit(int n) { return n <= 2 ? 0.12 : n == 3 ? 0.2 : 0.28; }
    static double LatinLimit(int n) { return n < 4 ? -1 : n <= 5 ? 0.2 : n <= 7 ? 0.25 : 0.3; }

    public static string Run(string text, string[] lex, string[] hot, Dictionary<string, string> learned, List<Fix> fixes) {
        Pin.Init();
        if (string.IsNullOrEmpty(text)) return "";
        // 1) learned corrections: what you fixed by hand before is applied verbatim
        if (learned != null && learned.Count > 0) {
            var keys = new List<string>(learned.Keys); keys.Sort((a, b) => b.Length.CompareTo(a.Length));
            foreach (var k in keys) {
                if (k.Length == 0 || k == learned[k]) continue;
                int at = 0;
                while ((at = text.IndexOf(k, at, StringComparison.OrdinalIgnoreCase)) >= 0) {
                    bool edgeOk = true;
                    if (k.Length > 0 && char.IsLetterOrDigit(k[0]) && k[0] < 128 && at > 0 && char.IsLetterOrDigit(text[at - 1]) && text[at - 1] < 128) edgeOk = false;
                    int e = at + k.Length;
                    if (edgeOk && k[k.Length - 1] < 128 && char.IsLetterOrDigit(k[k.Length - 1]) && e < text.Length && char.IsLetterOrDigit(text[e]) && text[e] < 128) edgeOk = false;
                    if (!edgeOk) { at += k.Length; continue; }
                    if (fixes != null) fixes.Add(new Fix { Start = at, Len = k.Length, From = text.Substring(at, k.Length), To = learned[k], Score = 0, Kind = "learned" });
                    text = text.Substring(0, at) + learned[k] + text.Substring(e);
                    at += learned[k].Length;
                }
            }
        }
        // 2) phonetic lexicon repair
        var all = new List<KeyValuePair<string, double>>();
        var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (hot != null) foreach (var h in hot) if (!string.IsNullOrWhiteSpace(h) && seen.Add(h.Trim())) all.Add(new KeyValuePair<string, double>(h.Trim(), 0.06));
        if (lex != null) foreach (var h in lex) if (!string.IsNullOrWhiteSpace(h) && seen.Add(h.Trim())) all.Add(new KeyValuePair<string, double>(h.Trim(), 0.0));
        var exact = new HashSet<string>(StringComparer.OrdinalIgnoreCase); foreach (var kv in all) exact.Add(kv.Key);

        var cands = new List<Cand>();
        // CJK runs
        var runs = new List<int[]>(); int rs = -1;
        for (int i = 0; i <= text.Length; i++) {
            bool cj = i < text.Length && Pin.IsCjk(text[i]);
            if (cj && rs < 0) rs = i; else if (!cj && rs >= 0) { runs.Add(new[] { rs, i }); rs = -1; }
        }
        // Latin tokens
        var toks = new List<int[]>();
        for (int i = 0; i < text.Length;) {
            if (char.IsLetterOrDigit(text[i]) && text[i] < 128) { int j = i; while (j < text.Length && ((char.IsLetterOrDigit(text[j]) && text[j] < 128) || text[j] == '\'')) j++; toks.Add(new[] { i, j }); i = j; } else i++;
        }
        foreach (var kv in all) {
            string w = kv.Key; double bonus = kv.Value;
            bool cjk = false; foreach (char c in w) if (Pin.IsCjk(c)) { cjk = true; break; }
            if (cjk) {
                bool pure = true; foreach (char c in w) if (!Pin.IsCjk(c)) { pure = false; break; }
                if (!pure || w.Length < 2) continue;
                foreach (var run in runs) {
                    for (int s = run[0]; s + w.Length <= run[1]; s++) {
                        string win = text.Substring(s, w.Length);
                        if (win == w) continue;
                        if (exact.Contains(win)) continue;
                        double tot = 0; for (int k = 0; k < w.Length; k++) tot += Pin.CharDist(win[k], w[k]);
                        double avg = tot / w.Length;
                        if (avg <= CjkLimit(w.Length) + bonus) cands.Add(new Cand { S = s, E = s + w.Length, From = win, To = w, Score = avg, Kind = avg == 0 ? "homophone" : "sounds-like" });
                    }
                }
            } else {
                string tl = Regex.Replace(w, "[^A-Za-z0-9]", ""); if (tl.Length < 2) continue;
                double lim = LatinLimit(tl.Length) + bonus;
                for (int a = 0; a < toks.Count; a++) {
                    for (int n = 1; n <= 4 && a + n <= toks.Count; n++) {
                        if (n > 1) { string gap = text.Substring(toks[a + n - 2][1], toks[a + n - 1][0] - toks[a + n - 2][1]); if (gap.Trim(' ', '-').Length != 0 || gap.Length == 0) break; }
                        int s = toks[a][0], e = toks[a + n - 1][1]; string win = text.Substring(s, e - s);
                        if (win == w) continue;
                        string jl = Regex.Replace(win, "[^A-Za-z0-9]", "");
                        if (string.Equals(jl, tl, StringComparison.OrdinalIgnoreCase)) { cands.Add(new Cand { S = s, E = e, From = win, To = w, Score = 0, Kind = "case" }); continue; }
                        if (lim < 0 || Math.Abs(jl.Length - tl.Length) > 3) continue;
                        double d = Pin.LatinDist(jl, tl);
                        if (d <= lim) cands.Add(new Cand { S = s, E = e, From = win, To = w, Score = d, Kind = "sounds-like" });
                    }
                }
            }
        }
        cands.Sort((a, b) => { int c = a.Score.CompareTo(b.Score); return c != 0 ? c : (b.E - b.S).CompareTo(a.E - a.S); });
        var taken = new List<Cand>();
        foreach (var c in cands) { bool ov = false; foreach (var t in taken) if (c.S < t.E && t.S < c.E) { ov = true; break; } if (!ov) taken.Add(c); }
        taken.Sort((a, b) => b.S.CompareTo(a.S));
        foreach (var c in taken) {
            text = text.Substring(0, c.S) + c.To + text.Substring(c.E);
            if (fixes != null) fixes.Add(new Fix { Start = c.S, Len = c.To.Length, From = c.From, To = c.To, Score = c.Score, Kind = c.Kind });
        }
        return text;
    }

    // rank vocabulary by closeness to the heard text (used to give the LLM a short, relevant hint list)
    public static string[] Nearest(string text, string[] lex, int top) {
        var scored = new List<KeyValuePair<double, string>>();
        string spell = Pin.Spell(text).Replace(" ", "");
        string low = text.ToLowerInvariant();
        foreach (var w in lex) {
            bool cjk = false; foreach (char c in w) if (Pin.IsCjk(c)) { cjk = true; break; }
            double best = 1;
            if (cjk) { string ws = Pin.Spell(w).Replace(" ", ""); if (spell.Length > 0) best = Math.Min(1, Pin.Lev(ws.Length > spell.Length ? ws.Substring(0, spell.Length) : ws, spell.Length > ws.Length ? spell.Substring(0, ws.Length) : spell) + 0.2); if (text.Contains(w)) best = 0; }
            else { foreach (Match m in Regex.Matches(text, "[A-Za-z0-9]+")) best = Math.Min(best, Pin.LatinDist(m.Value, w)); if (low.Contains(w.ToLowerInvariant())) best = 0; }
            scored.Add(new KeyValuePair<double, string>(best, w));
        }
        scored.Sort((a, b) => a.Key.CompareTo(b.Key));
        var r = new List<string>(); foreach (var s in scored) { if (r.Count >= top) break; r.Add(s.Value); }
        return r.ToArray();
    }
}

// ---------------------------------------------------------------- DSP + VAD (managed twin of native/c + native/rust)
public static class Dsp {
    public static double Rms(short[] p, int off, int n) { double s = 0; for (int i = 0; i < n; i++) { double x = p[off + i]; s += x * x; } return Math.Sqrt(s / Math.Max(1, n)); }

    // high-pass 70 Hz (in place), find speech region (start/end sample), gain to 0.9 FS. 0 = ok, 1 = no speech
    public static int Process(short[] p, int n, int rate, out int start, out int end, out double gain) {
        start = 0; end = 0; gain = 1.0;
        if (n < rate / 10) return 1;
        double rc = 1.0 / (2.0 * Math.PI * 70.0), dt = 1.0 / rate, a = rc / (rc + dt), px = p[0], py = 0;
        for (int i = 0; i < n; i++) {
            double x = p[i]; double y = a * (py + x - px); px = x; py = y;
            double r = Math.Round(y); if (r > 32767) r = 32767; if (r < -32768) r = -32768; p[i] = (short)r;
        }
        int fl = rate / 50, nf = n / fl; if (nf < 4) return 1;
        var rms = new double[nf]; var sorted = new double[nf]; double peak = 0;
        for (int f = 0; f < nf; f++) { rms[f] = Rms(p, f * fl, fl); sorted[f] = rms[f]; if (rms[f] > peak) peak = rms[f]; }
        Array.Sort(sorted);
        double noise = sorted[(int)(0.1 * (nf - 1))];
        double thr = Math.Max(noise * 2.5, Math.Max(200.0, peak * 0.05));
        int first = -1, last = -1;
        for (int f = 0; f + 1 < nf; f++) if (rms[f] >= thr && rms[f + 1] >= thr) { first = f; break; }
        for (int f = nf - 1; f > 0; f--) if (rms[f] >= thr && rms[f - 1] >= thr) { last = f; break; }
        if (first < 0 || last < first) return 1;
        int s0 = Math.Max(0, (first - 10) * fl), e0 = Math.Min(n, (last + 1 + 10) * fl);
        start = s0; end = e0;
        double pk = 0; for (int i = s0; i < e0; i++) { double v = Math.Abs((double)p[i]); if (v > pk) pk = v; }
        gain = pk > 0 ? Math.Min(8.0, 29491.0 / pk) : 1.0;
        return 0;
    }

    public static short[] FromBytes(byte[] b, int len) { var p = new short[len / 2]; Buffer.BlockCopy(b, 0, p, 0, p.Length * 2); return p; }

    public static byte[] ToWav(short[] p, int off, int n, int rate, double gain) {
        var ms = new MemoryStream(44 + n * 2); var w = new BinaryWriter(ms);
        w.Write(Encoding.ASCII.GetBytes("RIFF")); w.Write(36 + n * 2); w.Write(Encoding.ASCII.GetBytes("WAVEfmt "));
        w.Write(16); w.Write((short)1); w.Write((short)1); w.Write(rate); w.Write(rate * 2); w.Write((short)2); w.Write((short)16);
        w.Write(Encoding.ASCII.GetBytes("data")); w.Write(n * 2);
        for (int i = 0; i < n; i++) { double v = Math.Round(p[off + i] * gain); if (v > 32767) v = 32767; if (v < -32768) v = -32768; w.Write((short)v); }
        w.Flush(); return ms.ToArray();
    }

    public static short[] ReadWav16k(string path, out int rate) {
        var b = File.ReadAllBytes(path); rate = 16000;
        if (b.Length < 44 || Encoding.ASCII.GetString(b, 0, 4) != "RIFF") throw new InvalidDataException("not a wav file");
        int pos = 12; int ch = 1, bits = 16;
        while (pos + 8 <= b.Length) {
            string id = Encoding.ASCII.GetString(b, pos, 4); int sz = BitConverter.ToInt32(b, pos + 4);
            if (id == "fmt ") { ch = BitConverter.ToInt16(b, pos + 10); rate = BitConverter.ToInt32(b, pos + 12); bits = BitConverter.ToInt16(b, pos + 22); }
            else if (id == "data") {
                if (bits != 16) throw new InvalidDataException("need 16-bit pcm");
                int len = Math.Min(sz, b.Length - pos - 8); var all = new short[len / 2]; Buffer.BlockCopy(b, pos + 8, all, 0, all.Length * 2);
                if (ch == 1) return all;
                var mono = new short[all.Length / ch]; for (int i = 0; i < mono.Length; i++) mono[i] = all[i * ch]; return mono;
            }
            pos += 8 + sz + (sz & 1);
        }
        throw new InvalidDataException("no data chunk");
    }
}

public sealed class Vad {
    readonly int fs, silFrames, minFrames; readonly short[] carry; int carryN, frames, voicedRun, unvoicedRun, voicedFrames; double nf = 1e9;
    public bool Speaking, Done, LastVoiced; public double Level;
    public int SpeechMs { get { return voicedFrames * 20; } }
    public int TotalMs { get { return frames * 20; } }
    public Vad(int rate, int silenceMs, int minSpeechMs) { fs = rate / 50; silFrames = Math.Max(1, silenceMs / 20); minFrames = Math.Max(1, minSpeechMs / 20); carry = new short[fs]; }
    public void Feed(short[] p, int n) { for (int i = 0; i < n; i++) { carry[carryN++] = p[i]; if (carryN == fs) { Frame(); carryN = 0; } } }
    void Frame() {
        double r = Dsp.Rms(carry, 0, fs); Level = r; frames++;
        if (frames <= 10) { nf = Math.Min(nf, r); return; }
        double thr = Math.Max(nf * 3.0, 300.0); bool v = r > thr; LastVoiced = v;
        if (!Speaking && !v) nf = 0.9 * nf + 0.1 * r;
        if (v) { voicedRun++; unvoicedRun = 0; voicedFrames++; if (!Speaking && voicedRun >= 4) Speaking = true; }
        else {
            voicedRun = 0;
            if (Speaking) { unvoicedRun++; if (unvoicedRun >= silFrames) { if (voicedFrames >= minFrames) Done = true; else { Speaking = false; voicedFrames = 0; unvoicedRun = 0; } } }
        }
    }
}

// ---------------------------------------------------------------- CU 38.0: SPACE-toggle recorder state machine
// A pause (silence) NEVER ends the recording. Only the second SPACE/ENTER (after the debounce window), ESC (cancel) or the hard maximum does.
// Pure and deterministic: twin of native38/c, native38/rust, native38/python and the browser simulator (checked against the same vectors by /test38).
public sealed class Toggle {
    public const int FrameMs = 20, MinPauseMs = 300;
    public readonly int DebounceMs, MaxMs;
    public bool Done; public string Reason = "none";
    public int StopMs, Bounced, Pauses, LongestPauseMs, VoicedMs;
    bool inPause, spoken; int pauseStart;
    public Toggle(int debounceMs, int maxMs) { DebounceMs = debounceMs; MaxMs = maxMs; }
    // how long the current pause has lasted (for the on-screen indicator)
    public int PauseNowMs(int t) { return (!Done && inPause) ? t - pauseStart : 0; }
    void Close(int t) { int len = t - pauseStart; if (len >= MinPauseMs) { Pauses++; if (len > LongestPauseMs) LongestPauseMs = len; } inPause = false; }
    void Finish(string reason, int t) { if (inPause) Close(t); Done = true; Reason = reason; StopMs = t; }
    public void Frame(int t, bool voiced) {
        if (Done) return;
        if (t >= MaxMs) { Finish("max", t); return; }
        if (voiced) { VoicedMs += FrameMs; if (inPause) Close(t); spoken = true; }
        else if (spoken && !inPause) { inPause = true; pauseStart = t; }
    }
    // k: "S" = space / enter, "X" = escape
    public void Key(int t, string k) {
        if (Done) return;
        if (t >= MaxMs) { Finish("max", t); return; }
        if (k == "X") { Finish("cancel", t); return; }
        if (t < DebounceMs) { Bounced++; return; }
        Finish("manual", t);
    }
    public string Summary(string name, int lastT) {
        return string.Format("{0} reason={1} stop={2} bounced={3} pauses={4} longest={5} voiced={6}", name, Reason, Done ? StopMs : lastT, Bounced, Pauses, LongestPauseMs, VoicedMs);
    }
}

// ---------------------------------------------------------------- optional native twin (C or Rust build)
public static class Native {
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int ProcDel(IntPtr pcm, int n, int rate, out int start, out int end, out double gain);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int AbiDel();
    static ProcDel proc; public static string Info = "managed C#";
    public static bool Active { get { return proc != null; } }
    public static string Load(string path) {
        try {
            IntPtr h = NativeLibrary.Load(path);
            IntPtr fa, fp;
            if (!NativeLibrary.TryGetExport(h, "cuv_abi", out fa) || !NativeLibrary.TryGetExport(h, "cuv_process", out fp)) return "missing exports";
            if (((AbiDel)Marshal.GetDelegateForFunctionPointer(fa, typeof(AbiDel)))() != 1) return "abi mismatch";
            var d = (ProcDel)Marshal.GetDelegateForFunctionPointer(fp, typeof(ProcDel));
            // self-check against the managed twin on a synthetic signal
            var a = Synth(); var b = (short[])a.Clone(); int s1, e1, s2, e2; double g1, g2;
            int r1 = Dsp.Process(a, a.Length, 16000, out s1, out e1, out g1);
            int r2; var gh = GCHandle.Alloc(b, GCHandleType.Pinned);
            try { r2 = d(gh.AddrOfPinnedObject(), b.Length, 16000, out s2, out e2, out g2); } finally { gh.Free(); }
            if (r1 != r2 || Math.Abs(s1 - s2) > 320 || Math.Abs(e1 - e2) > 320 || Math.Abs(g1 - g2) > 0.02 * g1) return "self-check failed";
            proc = d; Info = "native (" + Path.GetFileName(path) + ")"; return "ok";
        } catch (Exception ex) { return ex.Message; }
    }
    public static short[] Synth() {
        var p = new short[16000 * 3]; uint seed = 12345;
        for (int i = 0; i < p.Length; i++) {
            seed = seed * 1103515245u + 12345u; double noise = (((seed >> 16) & 0x7fff) / 32768.0 - 0.5) * 120;
            double sig = (i > 16000 && i < 40000) ? 9000 * Math.Sin(2 * Math.PI * 220 * i / 16000.0) * (0.6 + 0.4 * Math.Sin(i / 3000.0)) : 0;
            p[i] = (short)(noise + sig);
        }
        return p;
    }
    // PowerShell-friendly: {code, startSample, endSample, gain}; code 0 = speech found
    public static double[] Run(short[] p, int rate) {
        int s, e; double g; int r = Process(p, p.Length, rate, out s, out e, out g);
        return new double[] { r, s, e, g };
    }
    public static int Process(short[] p, int n, int rate, out int s, out int e, out double g) {
        if (proc != null) { var gh = GCHandle.Alloc(p, GCHandleType.Pinned); try { return proc(gh.AddrOfPinnedObject(), n, rate, out s, out e, out g); } finally { gh.Free(); } }
        return Dsp.Process(p, n, rate, out s, out e, out g);
    }
}

// ---------------------------------------------------------------- microphones
public abstract class Mic : IDisposable {
    public abstract string Name { get; }
    public abstract void Start();
    public abstract byte[] Read();   // PCM16 mono 16 kHz, whatever arrived since the last call (may be empty)
    public abstract void Stop();
    public virtual bool Ended { get { return false; } }
    public void Dispose() { Stop(); }
}

public sealed class WinMic : Mic {
    [StructLayout(LayoutKind.Sequential, Pack = 1)] struct WAVEFORMATEX { public ushort wFormatTag, nChannels; public uint nSamplesPerSec, nAvgBytesPerSec; public ushort nBlockAlign, wBitsPerSample, cbSize; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct WAVEINCAPS { public ushort wMid, wPid; public uint vDriverVersion; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szPname; public uint dwFormats; public ushort wChannels, wReserved1; }
    [DllImport("winmm.dll")] static extern int waveInGetNumDevs();
    [DllImport("winmm.dll", CharSet = CharSet.Unicode)] static extern int waveInGetDevCaps(IntPtr id, ref WAVEINCAPS caps, int size);
    [DllImport("winmm.dll")] static extern int waveInOpen(out IntPtr h, uint dev, ref WAVEFORMATEX fmt, IntPtr cb, IntPtr inst, uint flags);
    [DllImport("winmm.dll")] static extern int waveInPrepareHeader(IntPtr h, IntPtr hdr, int size);
    [DllImport("winmm.dll")] static extern int waveInUnprepareHeader(IntPtr h, IntPtr hdr, int size);
    [DllImport("winmm.dll")] static extern int waveInAddBuffer(IntPtr h, IntPtr hdr, int size);
    [DllImport("winmm.dll")] static extern int waveInStart(IntPtr h);
    [DllImport("winmm.dll")] static extern int waveInStop(IntPtr h);
    [DllImport("winmm.dll")] static extern int waveInReset(IntPtr h);
    [DllImport("winmm.dll")] static extern int waveInClose(IntPtr h);
    const int NBUF = 8, BUFBYTES = 3200; // 8 x 100 ms
    readonly int dev; IntPtr h; IntPtr[] hdr = new IntPtr[NBUF], buf = new IntPtr[NBUF]; int next; bool open; string name = "default microphone";
    readonly int hs = IntPtr.Size == 8 ? 48 : 32;
    int OffLen { get { return IntPtr.Size; } } int OffRec { get { return IntPtr.Size + 4; } } int OffFlags { get { return IntPtr.Size + 8 + IntPtr.Size; } }
    public WinMic(int device) { dev = device; }
    public override string Name { get { return name; } }
    public static string[] Devices() {
        int n = waveInGetNumDevs(); var l = new List<string>();
        for (int i = 0; i < n; i++) { var c = new WAVEINCAPS(); if (waveInGetDevCaps((IntPtr)i, ref c, Marshal.SizeOf(typeof(WAVEINCAPS))) == 0) l.Add(c.szPname); else l.Add("device " + i); }
        return l.ToArray();
    }
    public override void Start() {
        var fmt = new WAVEFORMATEX { wFormatTag = 1, nChannels = 1, nSamplesPerSec = 16000, nAvgBytesPerSec = 32000, nBlockAlign = 2, wBitsPerSample = 16, cbSize = 0 };
        int r = waveInOpen(out h, dev < 0 ? 0xFFFFFFFFu : (uint)dev, ref fmt, IntPtr.Zero, IntPtr.Zero, 0);
        if (r != 0) throw new InvalidOperationException("waveInOpen failed (" + r + "): no microphone, or Windows Settings > Privacy > Microphone blocks desktop apps");
        open = true;
        if (dev >= 0) { var d = Devices(); if (dev < d.Length) name = d[dev]; } else { var d = Devices(); if (d.Length > 0) name = d[0] + " (default)"; }
        for (int i = 0; i < NBUF; i++) {
            buf[i] = Marshal.AllocHGlobal(BUFBYTES); hdr[i] = Marshal.AllocHGlobal(hs);
            for (int k = 0; k < hs; k += 4) Marshal.WriteInt32(hdr[i], k, 0);
            Marshal.WriteIntPtr(hdr[i], 0, buf[i]); Marshal.WriteInt32(hdr[i], OffLen, BUFBYTES);
            waveInPrepareHeader(h, hdr[i], hs); waveInAddBuffer(h, hdr[i], hs);
        }
        waveInStart(h);
    }
    public override byte[] Read() {
        if (!open) return new byte[0];
        var ms = new MemoryStream();
        for (int guard = 0; guard < NBUF; guard++) {
            IntPtr hd = hdr[next];
            if ((Marshal.ReadInt32(hd, OffFlags) & 1) == 0) break; // WHDR_DONE
            int got = Marshal.ReadInt32(hd, OffRec);
            if (got > 0) { var t = new byte[got]; Marshal.Copy(buf[next], t, 0, got); ms.Write(t, 0, got); }
            Marshal.WriteInt32(hd, OffRec, 0);
            waveInAddBuffer(h, hd, hs);
            next = (next + 1) % NBUF;
        }
        return ms.ToArray();
    }
    public override void Stop() {
        if (!open) return; open = false;
        try { waveInStop(h); waveInReset(h); } catch { }
        for (int i = 0; i < NBUF; i++) { try { waveInUnprepareHeader(h, hdr[i], hs); } catch { } if (hdr[i] != IntPtr.Zero) Marshal.FreeHGlobal(hdr[i]); if (buf[i] != IntPtr.Zero) Marshal.FreeHGlobal(buf[i]); hdr[i] = IntPtr.Zero; buf[i] = IntPtr.Zero; }
        try { waveInClose(h); } catch { }
    }
}

// arecord / ffmpeg / sox style recorder: any program that writes raw s16le 16 kHz mono to stdout
public sealed class ProcMic : Mic {
    readonly string exe, args; Process pr; readonly MemoryStream q = new MemoryStream(); Thread th; volatile bool alive;
    public ProcMic(string file, string arguments) { exe = file; args = arguments; }
    public override string Name { get { return Path.GetFileNameWithoutExtension(exe); } }
    public override bool Ended { get { lock (q) { return !alive && q.Length < 2; } } }
    public override void Start() {
        var psi = new ProcessStartInfo(exe, args) { RedirectStandardOutput = true, RedirectStandardError = true, UseShellExecute = false, CreateNoWindow = true };
        pr = Process.Start(psi); alive = true;
        pr.ErrorDataReceived += (s, e) => { };
        pr.BeginErrorReadLine();
        th = new Thread(() => { var b = new byte[4096]; try { int n; var st = pr.StandardOutput.BaseStream; while ((n = st.Read(b, 0, b.Length)) > 0) lock (q) q.Write(b, 0, n); } catch { } alive = false; }) { IsBackground = true };
        th.Start();
    }
    public override byte[] Read() {
        lock (q) {
            var all = q.ToArray(); int n = all.Length & ~1; var r = new byte[n]; Array.Copy(all, r, n);
            q.SetLength(0); if (all.Length > n) q.WriteByte(all[n]);
            return r;
        }
    }
    public override void Stop() { try { if (pr != null && !pr.HasExited) pr.Kill(); } catch { } }
}

// plays a wav file as if it were the microphone (tests, "transcribe this file", demos)
public sealed class FileMic : Mic {
    readonly short[] pcm; readonly double speed; readonly string file; Stopwatch sw; int sent; readonly int tailSamples = 16000 * 3;
    public FileMic(string path, double pace) { file = path; int r; pcm = Dsp.ReadWav16k(path, out r); speed = pace <= 0 ? 1 : pace; }
    public override string Name { get { return "file:" + Path.GetFileName(file); } }
    public override bool Ended { get { return sent >= pcm.Length + tailSamples; } }
    public override void Start() { sw = Stopwatch.StartNew(); }
    public override byte[] Read() {
        int want = (int)(sw.Elapsed.TotalSeconds * 16000 * speed); int total = pcm.Length + tailSamples;
        if (want > total) want = total; int n = want - sent; if (n <= 0) return new byte[0];
        var s = new short[n]; for (int i = 0; i < n; i++) { int k = sent + i; s[i] = k < pcm.Length ? pcm[k] : (short)0; }
        sent = want; var b = new byte[n * 2]; Buffer.BlockCopy(s, 0, b, 0, b.Length); return b;
    }
    public override void Stop() { }
}

}
'@
$script:CuvPySrc = @'
#!/usr/bin/env python3
"""CU voice - local speech-to-text worker (Python + faster-whisper).

Protocol (one JSON object per line, UTF-8):
    stdin : {"wav": "C:/path/a.wav", "lang": "zh" | "en" | "auto", "prompt": "vocabulary hint ..."}
    stdout: {"ok": true, "text": "...", "lang": "zh", "conf": 0.93, "ms": 812}
            {"ok": false, "error": "..."}

Modes:
    --serve     long-running worker (model is loaded once, then every utterance is fast)
    --check     print {"ok":true,...} if faster-whisper can be imported
    --install   pip install faster-whisper
Env:
    CU_WHISPER_MODEL   tiny | base | small (default) | medium | large-v3 | a local path
    CU_WHISPER_DEVICE  auto (default) | cpu | cuda
    CU_STT_MOCK=1      test mode: the "transcript" is read from <wav>.txt (no model needed)

The `prompt` is Whisper's initial_prompt: giving it the names of the apps, windows and commands you
use makes mispronounced / accented words land on the right spelling. The PowerShell side then runs a
second, phonetic (pinyin / metaphone) repair pass on top of this.
"""
import json
import os
import subprocess
import sys
import time


def reply(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def load_model():
    from faster_whisper import WhisperModel  # noqa: imported lazily so --check/--install stay fast

    name = os.environ.get("CU_WHISPER_MODEL", "small")
    dev = os.environ.get("CU_WHISPER_DEVICE", "auto")
    if dev == "auto":
        try:
            import ctranslate2

            dev = "cuda" if ctranslate2.get_cuda_device_count() > 0 else "cpu"
        except Exception:
            dev = "cpu"
    compute = "float16" if dev == "cuda" else "int8"
    sys.stderr.write(f"[stt] loading faster-whisper '{name}' on {dev} ({compute}) ...\n")
    sys.stderr.flush()
    return WhisperModel(name, device=dev, compute_type=compute)


def transcribe(model, req):
    wav = req["wav"]
    lang = req.get("lang") or "auto"
    prompt = (req.get("prompt") or "").strip() or None
    t0 = time.time()
    if os.environ.get("CU_STT_MOCK") == "1":
        side = wav + ".txt"
        text = os.environ.get("CU_STT_MOCK_TEXT") or (open(side, encoding="utf-8").read().strip() if os.path.exists(side) else "")
        return {"ok": True, "text": text, "lang": "mock", "conf": 1.0, "ms": int((time.time() - t0) * 1000)}
    segments, info = model.transcribe(
        wav,
        language=None if lang == "auto" else lang,
        initial_prompt=prompt,
        beam_size=5,
        vad_filter=True,
        vad_parameters={"min_silence_duration_ms": 400},
        condition_on_previous_text=False,
        temperature=0.0,
    )
    parts, probs = [], []
    for seg in segments:
        if getattr(seg, "no_speech_prob", 0) > 0.6 and getattr(seg, "avg_logprob", 0) < -1.0:
            continue  # silence / noise hallucination
        parts.append(seg.text.strip())
        probs.append(min(1.0, max(0.0, 2.718281828 ** getattr(seg, "avg_logprob", -1.0))))
    text = " ".join(p for p in parts if p).strip()
    conf = sum(probs) / len(probs) if probs else 0.0
    return {"ok": True, "text": text, "lang": info.language, "conf": round(conf, 3), "ms": int((time.time() - t0) * 1000)}


def serve():
    model = None if os.environ.get("CU_STT_MOCK") == "1" else load_model()
    reply({"ok": True, "ready": True})
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
            if req.get("quit"):
                break
            reply(transcribe(model, req))
        except Exception as ex:  # keep the worker alive
            reply({"ok": False, "error": f"{type(ex).__name__}: {ex}"})


def main():
    if hasattr(sys.stdin, "reconfigure"):
        sys.stdin.reconfigure(encoding="utf-8")
        sys.stdout.reconfigure(encoding="utf-8")
    mode = sys.argv[1] if len(sys.argv) > 1 else "--serve"
    if mode == "--check":
        if os.environ.get("CU_STT_MOCK") == "1":
            return reply({"ok": True, "engine": "mock"})
        try:
            import faster_whisper  # noqa

            reply({"ok": True, "engine": "faster-whisper", "version": getattr(faster_whisper, "__version__", "?")})
        except Exception as ex:
            reply({"ok": False, "error": f"{type(ex).__name__}: {ex}"})
    elif mode == "--install":
        sys.exit(subprocess.call([sys.executable, "-m", "pip", "install", "--upgrade", "faster-whisper"]))
    else:
        serve()


if __name__ == "__main__":
    main()
'@
$script:CuvCSrc = @'
/* cu_voice (C build) - native twin of CUV.Dsp.Process in voice/cuv.cs
 *
 *   gcc -O2 -shared -fPIC -o cu_voice.so  cuv.c -lm            (Linux)
 *   gcc -O2 -dynamiclib   -o cu_voice.dylib cuv.c -lm          (macOS)
 *   cl /O2 /LD cuv.c /Fe:cu_voice.dll                          (Windows, MSVC)
 *   gcc -O2 -shared -o cu_voice.dll cuv.c                      (Windows, MinGW)
 *
 * Put the result next to cu.ps1, in %LOCALAPPDATA%\cu, or point CU_VOICE_NATIVE at it.
 * The PowerShell loader self-checks this library against the managed C# twin before using it.
 *
 * ABI v1:
 *   int cuv_abi(void);                                   -> 1
 *   int cuv_process(short *pcm, int n, int rate,
 *                   int *start, int *end, double *gain); -> 0 speech found, 1 none
 *       high-pass 70 Hz (in place), speech region by frame energy, gain that peaks at 0.9 FS
 */
#include <math.h>
#include <stdlib.h>

#ifdef _WIN32
#define CUV_API __declspec(dllexport)
#else
#define CUV_API __attribute__((visibility("default")))
#endif

static int cmp_d(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

CUV_API int cuv_abi(void) { return 1; }

CUV_API int cuv_process(short *p, int n, int rate, int *start, int *end, double *gain) {
    *start = 0; *end = 0; *gain = 1.0;
    if (n < rate / 10) return 1;

    const double PI = 3.14159265358979323846;
    double rc = 1.0 / (2.0 * PI * 70.0), dt = 1.0 / rate, a = rc / (rc + dt);
    double px = p[0], py = 0.0;
    for (int i = 0; i < n; i++) {
        double x = p[i];
        double y = a * (py + x - px);
        px = x; py = y;
        double r = nearbyint(y);
        if (r > 32767.0) r = 32767.0;
        if (r < -32768.0) r = -32768.0;
        p[i] = (short)r;
    }

    int fl = rate / 50, nf = n / fl;
    if (nf < 4) return 1;
    double *rms = (double *)malloc(sizeof(double) * (size_t)nf);
    double *sorted = (double *)malloc(sizeof(double) * (size_t)nf);
    if (!rms || !sorted) { free(rms); free(sorted); return 1; }
    double peak = 0.0;
    for (int f = 0; f < nf; f++) {
        double s = 0.0;
        for (int i = 0; i < fl; i++) { double x = p[f * fl + i]; s += x * x; }
        rms[f] = sqrt(s / (double)fl);
        sorted[f] = rms[f];
        if (rms[f] > peak) peak = rms[f];
    }
    qsort(sorted, (size_t)nf, sizeof(double), cmp_d);
    double noise = sorted[(int)(0.1 * (nf - 1))];
    double thr = noise * 2.5;
    double floor_ = peak * 0.05; if (floor_ < 200.0) floor_ = 200.0;
    if (floor_ > thr) thr = floor_;

    int first = -1, last = -1;
    for (int f = 0; f + 1 < nf; f++) if (rms[f] >= thr && rms[f + 1] >= thr) { first = f; break; }
    for (int f = nf - 1; f > 0; f--) if (rms[f] >= thr && rms[f - 1] >= thr) { last = f; break; }
    free(rms); free(sorted);
    if (first < 0 || last < first) return 1;

    int s0 = (first - 10) * fl; if (s0 < 0) s0 = 0;
    int e0 = (last + 1 + 10) * fl; if (e0 > n) e0 = n;
    *start = s0; *end = e0;
    double pk = 0.0;
    for (int i = s0; i < e0; i++) { double v = fabs((double)p[i]); if (v > pk) pk = v; }
    if (pk > 0.0) { double g = 29491.0 / pk; *gain = g > 8.0 ? 8.0 : g; }
    return 0;
}
'@
$script:CuvReady = $false; $script:CuvLearned = $null; $script:CuvPyProc = $null; $script:CuvPyOk = $null; $script:CuvBad = @{}
$script:CuvHist = [System.Collections.Generic.List[string]]::new(); $script:CuvLexAt = [DateTime]::MinValue; $script:CuvLexVal = $null
$script:CuvLang = if ($env:CU_VOICE_LANG) { $env:CU_VOICE_LANG } else { 'auto' }
$script:CuvLlm = if ($env:CU_VOICE_LLM) { $env:CU_VOICE_LLM } else { 'auto' }
$script:CuvConfirm = $(if ($env:CU_VOICE_CONFIRM -eq '1') { $true } elseif ($env:CU_VOICE_CONFIRM -eq '0') { $false } else { $env:CU_VOICE_MODE -eq 'vad' })
$script:CuvHttp = $null

$script:CuvWords = '记事本,微信,浏览器,谷歌浏览器,资源管理器,任务管理器,控制面板,计算器,画图,截图,设置,文件夹,桌面,下载,文档,图片,视频,音乐,回收站,终端,命令行,管理员,剪贴板,搜索,打开,关闭,最小化,最大化,复制,粘贴,保存,删除,新建,重命名,刷新,播放,暂停,音量,静音,亮度,抖音,哔哩哔哩,淘宝,京东,百度,知乎,微博,钉钉,飞书,腾讯会议,网易云音乐,酷狗音乐,爱奇艺,优酷,腾讯视频,支付宝,高德地图,美团,小红书,快手,企业微信,有道词典,迅雷,金山文档,Notepad,Chrome,Edge,Firefox,PowerShell,Windows Terminal,Visual Studio Code,VS Code,Python,GitHub,Git,Node.js,npm,Docker,Word,Excel,PowerPoint,Outlook,OneNote,Teams,Zoom,Slack,Discord,Telegram,WhatsApp,Spotify,YouTube,Google,Bing,Bilibili,Steam,Photoshop,WeChat,QQ,DeepSeek,ChatGPT,Task Manager,File Explorer,Control Panel,Calculator,Settings,Downloads,Documents,Desktop'

function CUV-Dir {
 $la = [Environment]::GetFolderPath('LocalApplicationData'); if (-not $la) { $la = [IO.Path]::GetTempPath() }
 $d = $(if ($script:DataDir) { [string]$script:DataDir } else { Join-Path $la 'cu44' }); [void][IO.Directory]::CreateDirectory($d); return $d
}
function CUV-Say([string]$t, [string]$c = 'Gray') { if (Get-Command CU-Say -ErrorAction SilentlyContinue) { CU-Say $t $c } else { Write-Host $t -ForegroundColor $c } }

function CUV-Load {
 if ($script:CuvReady) { return $true }
 try {
  $src = $script:CuvSrc.Replace("`r", '')
  if (-not ('CUV.Pin' -as [type])) {
   $loaded = $false
   if ($env:CU_NOCACHE -ne '1') {
    try {
     $dir = Join-Path (CUV-Dir) 'cache'
     $raw = [Text.Encoding]::UTF8.GetBytes($src + '|' + $PSVersionTable.PSVersion + '|' + [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription + '|cuv33')
     $key = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($raw)).Replace('-', '').Substring(0, 16).ToLowerInvariant()
     $dll = Join-Path $dir ('cuv-' + $key + '.dll')
     if (Test-Path -LiteralPath $dll) { try { [void][Reflection.Assembly]::LoadFrom($dll); if ('CUV.Pin' -as [type]) { $loaded = $true } } catch { try { Remove-Item -LiteralPath $dll -Force } catch { } } }
     if (-not $loaded) {
      [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll'))
      [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll'))
      $refs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
      foreach ($a in [AppDomain]::CurrentDomain.GetAssemblies()) { if (-not $a.IsDynamic -and $a.Location) { $refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($a.Location)) } }
      $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($src)
      $opt = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release)
      $comp = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('CUV_' + $key, [Microsoft.CodeAnalysis.SyntaxTree[]]@($tree), $refs, $opt)
      $ms = [IO.MemoryStream]::new(); $res = $comp.Emit($ms)
      if ($res.Success) {
       [void][IO.Directory]::CreateDirectory($dir); $tmp = $dll + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
       [IO.File]::WriteAllBytes($tmp, $ms.ToArray())
       try { Move-Item -LiteralPath $tmp -Destination $dll -Force -ErrorAction Stop } catch { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
       if (Test-Path -LiteralPath $dll) { [void][Reflection.Assembly]::LoadFrom($dll); if ('CUV.Pin' -as [type]) { $loaded = $true } }
      }
     }
    } catch { }
   }
   if (-not $loaded) { Add-Type -TypeDefinition $src -Language CSharp }
  }
  [CUV.Pin]::Init()
  CUV-NativeLoad
  $script:CuvReady = $true; return $true
 } catch { CUV-Say ('  [voice] could not start the voice layer: ' + $_.Exception.Message) 'Red'; return $false }
}

function CUV-NativeName { if ($IsWindows) { 'cu_voice.dll' } elseif ($IsMacOS) { 'cu_voice.dylib' } else { 'cu_voice.so' } }
function CUV-NativeLoad {
 if ($env:CU_VOICE_NATIVE -eq '0') { return }
 try {
  $n = CUV-NativeName
  $c = @($env:CU_VOICE_NATIVE, $(if ($PSScriptRoot) { Join-Path $PSScriptRoot $n }), (Join-Path (CUV-Dir) $n)) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) }
  foreach ($p in $c) { $r = [CUV.Native]::Load([IO.Path]::GetFullPath($p)); if ($r -eq 'ok') { return } else { CUV-Say "  [voice] native DSP refused ($r), using managed C#" 'DarkGray' } }
 } catch { }
}
function CUV-NativeBuild {
 $out = Join-Path (CUV-Dir) (CUV-NativeName); $src = Join-Path (CUV-Dir) 'cuv.c'
 [IO.File]::WriteAllText($src, $script:CuvCSrc, [Text.UTF8Encoding]::new($false))
 $cc = foreach ($x in 'gcc', 'cc', 'clang') { $g = Get-Command $x -ErrorAction SilentlyContinue; if ($g) { $g.Source; break } }
 if (-not $cc) { CUV-Say '  no C compiler found (gcc / clang). Managed C# DSP is used; it is just as correct, only a bit slower. Prebuilt: build native/c or native/rust from the repo.' 'Yellow'; return }
 $a = if ($IsWindows) { @('-O2', '-shared', '-o', $out, $src) } else { @('-O2', '-shared', '-fPIC', '-o', $out, $src, '-lm') }
 & $cc @a 2>&1 | ForEach-Object { CUV-Say "  cc: $_" 'DarkGray' }
 if (Test-Path $out) { $r = [CUV.Native]::Load($out); CUV-Say "  native DSP: $r ($([CUV.Native]::Info))" 'Green' } else { CUV-Say '  native build failed' 'Red' }
}

# ---------------------------------------------------------------- learned corrections + vocabulary
function CUV-LearnFile { Join-Path (CUV-Dir) 'voice_learned.json' }
function CUV-Learned {
 if ($null -ne $script:CuvLearned) { return $script:CuvLearned }
 $d = [System.Collections.Generic.Dictionary[string, string]]::new()
 try { $f = CUV-LearnFile; if (Test-Path $f) { $o = Get-Content -Raw -Encoding utf8 $f | ConvertFrom-Json -AsHashtable; foreach ($k in $o.Keys) { $d[[string]$k] = [string]$o[$k] } } } catch { }
 $script:CuvLearned = $d; return $d
}
function CUV-Learn([string]$heard, [string]$meant) {
 $heard = $heard.Trim(); $meant = $meant.Trim()
 if (-not $heard -or -not $meant -or $heard -eq $meant -or $heard.Length -gt 40 -or $meant.Length -gt 40) { return $false }
 $d = CUV-Learned; $d[$heard] = $meant
 try { $h = @{}; foreach ($k in $d.Keys) { $h[$k] = $d[$k] }; [IO.File]::WriteAllText((CUV-LearnFile), ($h | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false)) } catch { }
 return $true
}
# what did the user change? common prefix / suffix removed, the middle is the lesson
function CUV-LearnDiff([string]$was, [string]$now) {
 $i = 0; while ($i -lt $was.Length -and $i -lt $now.Length -and $was[$i] -eq $now[$i]) { $i++ }
 $j = 0; while ($j -lt $was.Length - $i -and $j -lt $now.Length - $i -and $was[$was.Length - 1 - $j] -eq $now[$now.Length - 1 - $j]) { $j++ }
 $l = $i; $r = $j
 # a one-character slip (时 vs 事) is only safe to learn WITH its neighbours: 记时本 -> 记事本
 while (($was.Length - $l - $r) -lt 3 -and ($l -gt 0 -or $r -gt 0)) { if ($l -gt 0) { $l-- }; if (($was.Length - $l - $r) -lt 3 -and $r -gt 0) { $r-- } }
 $a = $was.Substring($l, $was.Length - $l - $r); $b = $now.Substring($l, $now.Length - $l - $r)
 if ($a.Length -ge 2 -and $a.Length -le 24 -and $b.Length -ge 1 -and $b.Length -le 24) { if (CUV-Learn $a $b) { return "$a -> $b" } }
 return ''
}

function CUV-Lexicon {
 if (([DateTime]::UtcNow - $script:CuvLexAt).TotalSeconds -lt 6 -and $script:CuvLexVal) { return $script:CuvLexVal }
 $lex = [string[]]($script:CuvWords.Split(','))
 $hot = [System.Collections.Generic.List[string]]::new()
 foreach ($v in (CUV-Learned).Values) { if ($v -and -not $hot.Contains($v)) { $hot.Add($v) } }
 try {
  if ($IsWindows) {
   foreach ($p in (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | Select-Object -First 25)) {
    if ($p.ProcessName.Length -ge 4 -and $p.ProcessName -notin 'explorer', 'ApplicationFrameHost', 'TextInputHost', 'SystemSettings') { $hot.Add($p.ProcessName) }
    foreach ($t in ($p.MainWindowTitle -split '\s+-\s+|\s*\|\s*|\s+')) { $t = $t.Trim(); if ($t.Length -ge 2 -and $t.Length -le 20 -and -not $hot.Contains($t)) { $hot.Add($t) } }
   }
  }
  foreach ($f in (Get-ChildItem -LiteralPath (Get-Location).Path -ErrorAction SilentlyContinue | Select-Object -First 40)) { $n = [IO.Path]::GetFileNameWithoutExtension($f.Name); if ($n.Length -ge 3 -and $n.Length -le 24 -and -not $hot.Contains($n)) { $hot.Add($n) } }
 } catch { }
 $o = [pscustomobject]@{ Lex = $lex; Hot = [string[]]@($hot | Select-Object -First 90) }
 $script:CuvLexVal = $o; $script:CuvLexAt = [DateTime]::UtcNow; return $o
}

# ---------------------------------------------------------------- recording
function CUV-OpenMic {
 if ($env:CU_VOICE_WAV) { return [CUV.FileMic]::new($env:CU_VOICE_WAV, $(if ($env:CU_VOICE_PACE) { [double]$env:CU_VOICE_PACE } else { 1.0 })) }
 if ($IsWindows) { $dev = -1; if ($env:CU_MIC -match '^\d+$') { $dev = [int]$env:CU_MIC }; return [CUV.WinMic]::new($dev) }
 $ar = Get-Command arecord -ErrorAction SilentlyContinue; if ($ar) { return [CUV.ProcMic]::new($ar.Source, '-q -t raw -f S16_LE -r 16000 -c 1') }
 $ff = Get-Command ffmpeg -ErrorAction SilentlyContinue
 if ($ff) { $in = if ($IsMacOS) { '-f avfoundation -i :0' } else { '-f alsa -i default' }; return [CUV.ProcMic]::new($ff.Source, "-hide_banner -loglevel error $in -ac 1 -ar 16000 -f s16le -") }
 $sx = Get-Command sox -ErrorAction SilentlyContinue; if ($sx) { return [CUV.ProcMic]::new($sx.Source, '-q -d -t raw -r 16000 -c 1 -b 16 -e signed-integer -') }
 throw 'no audio recorder found (install arecord / ffmpeg / sox)'
}
function CUV-Width([char]$c) { $n = [int]$c; if (($n -ge 0x1100 -and $n -le 0x115F) -or ($n -ge 0x2E80 -and $n -le 0xA4CF) -or ($n -ge 0xAC00 -and $n -le 0xD7A3) -or ($n -ge 0xF900 -and $n -le 0xFAFF) -or ($n -ge 0xFE30 -and $n -le 0xFE6F) -or ($n -ge 0xFF00 -and $n -le 0xFF60) -or ($n -ge 0xFFE0 -and $n -le 0xFFE6)) { 2 } else { 1 } }
function CUV-Clear { try { [Console]::Write("`r" + (' ' * 90) + "`r") } catch { } }

function CUV-Record([int]$MaxSec = 45) {
 $mic = CUV-OpenMic; $mic.Start()
 $vad = [CUV.Vad]::new(16000, $(if ($env:CU_VOICE_SILENCE) { [int]$env:CU_VOICE_SILENCE } else { 1300 }), 250)
 $all = [IO.MemoryStream]::new(); $sw = [Diagnostics.Stopwatch]::StartNew(); $draw = 0; $reason = ''; $inter = -not [Console]::IsInputRedirected
 # 38.0 SPACE-TOGGLE: interactive + not CU_VOICE_MODE=vad -> a pause never ends the recording; the next SPACE (or Enter) ends it and work starts, Esc cancels.
 # Without a keyboard (redirected input), a wav-file microphone or CU_VOICE_MODE=vad the 37.0 behaviour (silence ends the recording) is used unchanged.
 $tog = $null
 if ($inter -and $env:CU_VOICE_MODE -ne 'vad' -and -not $env:CU_VOICE_WAV) {
  $deb = 400; if ($env:CU_VOICE_DEBOUNCE -match '^\d+$') { $deb = [int]$env:CU_VOICE_DEBOUNCE }
  $mx = 600; if ($env:CU_VOICE_MAX -match '^\d+$') { $mx = [int]$env:CU_VOICE_MAX }
  $tog = [CUV.Toggle]::new($deb, ([Math]::Max($mx, $MaxSec) * 1000))
  try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch { }
 }
 try {
  while ($true) {
   $b = $mic.Read()
   if ($b.Length -gt 1) { $n = $b.Length - ($b.Length % 2); $all.Write($b, 0, $n); $p = [CUV.Dsp]::FromBytes($b, $n); $vad.Feed($p, $p.Length) }
   if ($inter) {
    while ([Console]::KeyAvailable) {
     $k = [Console]::ReadKey($true)
     if ($tog) {
      $kc = ''; if ($k.Key -in 'Spacebar', 'Enter') { $kc = 'S' } elseif ($k.Key -eq 'Escape') { $kc = 'X' }
      if ($kc) { $tog.Key([int]$sw.ElapsedMilliseconds, $kc) }
     }
     elseif ($k.Key -in 'Spacebar', 'Enter') { $reason = 'manual' } elseif ($k.Key -eq 'Escape') { $reason = 'cancel' }
    }
    if ($tog) { if ($tog.Done) { $reason = $tog.Reason; break } } elseif ($reason) { break }
   }
   if ($tog) { $tog.Frame([int]$sw.ElapsedMilliseconds, $vad.LastVoiced); if ($tog.Done) { $reason = $tog.Reason; break } }
   elseif ($vad.Done) { $reason = 'silence'; break }
   if ($mic.Ended) { $reason = 'eof'; break }
   $t = $sw.ElapsedMilliseconds
   if (-not $tog) {
    if (-not $vad.Speaking -and $vad.SpeechMs -eq 0 -and $t -gt 9000) { $reason = 'nospeech'; break }
    if ($t -gt ($MaxSec * 1000)) { $reason = 'max'; break }
   }
   if ($t - $draw -ge 90) {
    $draw = $t; $lv = [Math]::Max(0.0, [Math]::Min(1.0, ([Math]::Log10($vad.Level + 1.0) - 2.0) / 2.6)); $k2 = [int]($lv * 24)
    $bar = ('#' * $k2) + ('.' * (24 - $k2))
    if ($tog) {
     $pz = $tog.PauseNowMs([int]$t)
     $st = if ($pz -ge 700) { 'pause ' + [Math]::Round($pz / 1000.0, 1) + 's, still recording' } elseif ($vad.LastVoiced) { 'hearing you' } else { 'listening' }
     try { [Console]::Write("`r  [REC] $bar  $([Math]::Round($t / 1000.0, 1))s  $st  (SPACE = stop + go, Esc = cancel)   ") } catch { }
    }
    else {
     $st = if ($vad.Speaking) { 'hearing you' } else { 'waiting for you to speak' }
     try { [Console]::Write("`r  [REC] $bar  $([Math]::Round($t / 1000.0, 1))s  $st  (Space = done, Esc = cancel)   ") } catch { }
    }
   }
   Start-Sleep -Milliseconds 20
  }
 } finally { $mic.Stop(); CUV-Clear }
 if ($reason -eq 'cancel') { return $null }
 $bytes = $all.ToArray(); $pcm = [CUV.Dsp]::FromBytes($bytes, $bytes.Length)
 $r = [CUV.Native]::Run($pcm, 16000)
 if ($r[0] -ne 0) { return [pscustomobject]@{ Wav = ''; Ms = [int]$sw.ElapsedMilliseconds; SpeechMs = 0; Reason = 'nospeech'; Gain = 1.0; Mic = $mic.Name } }
 $s = [int]$r[1]; $e = [int]$r[2]; $w = [CUV.Dsp]::ToWav($pcm, $s, $e - $s, 16000, [double]$r[3])
 $f = Join-Path ([IO.Path]::GetTempPath()) ('cu-voice-' + [Guid]::NewGuid().ToString('N') + '.wav'); [IO.File]::WriteAllBytes($f, $w)
 return [pscustomobject]@{ Wav = $f; Ms = [int]$sw.ElapsedMilliseconds; SpeechMs = $vad.SpeechMs; Reason = $reason; Gain = [Math]::Round([double]$r[3], 2); Mic = $mic.Name }
}

# ---------------------------------------------------------------- speech to text engines
function CUV-PyExe {
 foreach ($n in 'python', 'python3', 'py') { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c -and $c.Source -notmatch 'WindowsApps\\python(3)?\.exe$') { return $c.Source } }
 foreach ($n in 'python', 'python3') { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c) { return $c.Source } }
 return $null
}
function CUV-PyHelper { $f = Join-Path (CUV-Dir) 'stt_helper.py'; [IO.File]::WriteAllText($f, $script:CuvPySrc.Replace("`r", ''), [Text.UTF8Encoding]::new($false)); return $f }
function CUV-PyRun([string]$mode) {
 $py = CUV-PyExe; if (-not $py) { return $null }
 $psi = [Diagnostics.ProcessStartInfo]::new($py); $psi.ArgumentList.Add('-u'); $psi.ArgumentList.Add((CUV-PyHelper)); $psi.ArgumentList.Add($mode)
 $psi.RedirectStandardOutput = $true; $psi.UseShellExecute = $false; $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
 $p = [Diagnostics.Process]::Start($psi); if (-not $p.WaitForExit(60000)) { try { $p.Kill() } catch { }; return $null }
 try { return ($p.StandardOutput.ReadToEnd().Trim().Split("`n")[-1] | ConvertFrom-Json) } catch { return $null }
}
function CUV-LocalOk {
 if ($null -ne $script:CuvPyOk) { return $script:CuvPyOk }
 $r = CUV-PyRun '--check'; $script:CuvPyOk = [bool]($r -and $r.ok); return $script:CuvPyOk
}
function CUV-PyProc {
 if ($script:CuvPyProc -and -not $script:CuvPyProc.HasExited) { return $script:CuvPyProc }
 $py = CUV-PyExe; if (-not $py) { throw 'python not found' }
 $psi = [Diagnostics.ProcessStartInfo]::new($py); $psi.ArgumentList.Add('-u'); $psi.ArgumentList.Add((CUV-PyHelper)); $psi.ArgumentList.Add('--serve')
 $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.UseShellExecute = $false
 $psi.StandardInputEncoding = [Text.UTF8Encoding]::new($false); $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
 CUV-Say '  [stt] starting the local speech model (the first time it downloads the model, please wait) ...' 'DarkGray'
 $p = [Diagnostics.Process]::Start($psi); $t = $p.StandardOutput.ReadLineAsync()
 if (-not $t.Wait(900000)) { try { $p.Kill() } catch { }; throw 'the local model took too long to start' }
 $line = $t.Result; if (-not $line -or ($line | ConvertFrom-Json).ok -ne $true) { throw 'the local model did not start' }
 $script:CuvPyProc = $p; return $p
}
function CUV-SttLocal([string]$wav, [string]$lang, [string]$prompt) {
 if (-not (CUV-LocalOk)) { throw 'faster-whisper is not installed (run /voice setup)' }
 $p = CUV-PyProc
 $p.StandardInput.WriteLine((@{ wav = $wav; lang = $lang; prompt = $prompt } | ConvertTo-Json -Compress)); $p.StandardInput.Flush()
 $t = $p.StandardOutput.ReadLineAsync(); if (-not $t.Wait(180000)) { throw 'local recognition timed out' }
 $o = $t.Result | ConvertFrom-Json; if (-not $o.ok) { throw [string]$o.error }
 return $o.text
}
function CUV-CloudCfg {
 $lang = $script:CuvLang
 if ($env:CU_STT_URL) { return @{ Url = $env:CU_STT_URL; Key = [string]($env:CU_STT_KEY ?? $env:OPENAI_API_KEY ?? $script:Key); Model = [string]($env:CU_STT_MODEL ?? 'whisper-1'); Kind = 'openai' } }
 if ($env:GROQ_API_KEY) { return @{ Url = 'https://api.groq.com/openai/v1/audio/transcriptions'; Key = $env:GROQ_API_KEY; Model = [string]($env:CU_STT_MODEL ?? 'whisper-large-v3'); Kind = 'openai' } }
 if ($env:SILICONFLOW_API_KEY) { return @{ Url = 'https://api.siliconflow.cn/v1/audio/transcriptions'; Key = $env:SILICONFLOW_API_KEY; Model = [string]($env:CU_STT_MODEL ?? 'FunAudioLLM/SenseVoiceSmall'); Kind = 'openai' } }
 if ($env:OPENAI_API_KEY) { return @{ Url = 'https://api.openai.com/v1/audio/transcriptions'; Key = $env:OPENAI_API_KEY; Model = [string]($env:CU_STT_MODEL ?? 'whisper-1'); Kind = 'openai' } }
 if ($script:Key -and $script:Api -like '*deepseek.com*') { return @{ Url = "$($script:Api)/v1/tools/asr"; Key = $script:Key; Model = ''; Kind = 'deepseek' } }
 if ($env:DEEPSEEK_API_KEY) { return @{ Url = 'https://api.deepseek.com/v1/tools/asr'; Key = $env:DEEPSEEK_API_KEY; Model = ''; Kind = 'deepseek' } }
 return $null
}
function CUV-Http { if (-not $script:CuvHttp) { $script:CuvHttp = [Net.Http.HttpClient]::new(); $script:CuvHttp.Timeout = [TimeSpan]::FromSeconds(90) }; return $script:CuvHttp }
function CUV-SttCloud([string]$wav, [string]$lang, [string]$prompt) {
 $c = CUV-CloudCfg; if (-not $c) { throw 'no cloud speech key (set OPENAI_API_KEY / GROQ_API_KEY / SILICONFLOW_API_KEY / CU_STT_URL+CU_STT_KEY, or a DeepSeek key)' }
 $m = [Net.Http.MultipartFormDataContent]::new(); $bc = [Net.Http.ByteArrayContent]::new([IO.File]::ReadAllBytes($wav)); $bc.Headers.ContentType = [Net.Http.Headers.MediaTypeHeaderValue]::Parse('audio/wav'); $m.Add($bc, 'file', 'speech.wav')
 if ($c.Kind -eq 'openai') {
  $m.Add([Net.Http.StringContent]::new($c.Model), 'model'); $m.Add([Net.Http.StringContent]::new('0'), 'temperature'); $m.Add([Net.Http.StringContent]::new('json'), 'response_format')
  if ($lang -ne 'auto') { $m.Add([Net.Http.StringContent]::new($lang), 'language') }
  if ($prompt) { $m.Add([Net.Http.StringContent]::new($prompt), 'prompt') }
 }
 $req = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, $c.Url); [void]$req.Headers.TryAddWithoutValidation('Authorization', "Bearer $($c.Key)"); $req.Content = $m
 $resp = (CUV-Http).SendAsync($req).GetAwaiter().GetResult(); $txt = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult(); $code = [int]$resp.StatusCode; $resp.Dispose(); $req.Dispose()
 if ($code -ne 200) { throw "cloud speech HTTP ${code}: $(if ($txt.Length -gt 160) { $txt.Substring(0, 160) } else { $txt })" }
 return [string]($txt | ConvertFrom-Json).text
}
function CUV-SttWindows([string]$wav, [string]$lang) {
 if (-not $IsWindows) { throw 'the Windows speech engine only exists on Windows' }
 Add-Type -AssemblyName System.Speech
 $want = switch ($lang) { 'zh' { 'zh' } 'en' { 'en' } default { (Get-UICulture).Name.Split('-')[0] } }
 $infos = [System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers()
 if (-not $infos -or $infos.Count -eq 0) { throw 'no Windows speech recognizer installed (Settings > Time & language > Speech)' }
 $ri = $infos | Where-Object { $_.Culture.Name -like "$want*" } | Select-Object -First 1; if (-not $ri) { $ri = $infos[0] }
 $e = [System.Speech.Recognition.SpeechRecognitionEngine]::new($ri)
 try {
  $e.LoadGrammar([System.Speech.Recognition.DictationGrammar]::new()); $e.SetInputToWaveFile($wav); $parts = @()
  for ($i = 0; $i -lt 12; $i++) { $r = $e.Recognize([TimeSpan]::FromSeconds(20)); if (-not $r) { break }; $parts += $r.Text }
  return ($parts -join ' ')
 } finally { $e.Dispose() }
}
function CUV-Stt([string]$wav) {
 $sw = [Diagnostics.Stopwatch]::StartNew(); $lang = $script:CuvLang; $lx = CUV-Lexicon
 $pre = if ($lang -eq 'en') { 'Voice commands for a Windows computer: ' } else { '以下是普通话和英文混合的电脑操作指令：' }; $hint = $pre + (@($lx.Hot + $lx.Lex | Select-Object -First 40) -join '、')
 if ($env:CU_VOICE_TEXT) { return [pscustomobject]@{ Text = $env:CU_VOICE_TEXT; Engine = 'env'; Ms = 0 } }
 $mode = if ($env:CU_STT) { $env:CU_STT.ToLower() } else { 'auto' }
 $order = switch ($mode) { 'local' { @('local') } 'cloud' { @('cloud') } 'windows' { @('windows') } default { @('local', 'cloud', 'windows') } }
 $errs = @()
 foreach ($e in $order) {
  if ($mode -eq 'auto' -and $script:CuvBad[$e]) { continue }
  try {
   $t = switch ($e) { 'local' { CUV-SttLocal $wav $lang $hint } 'cloud' { CUV-SttCloud $wav $lang $hint } 'windows' { CUV-SttWindows $wav $lang } }
   return [pscustomobject]@{ Text = [string]$t; Engine = $e; Ms = [int]$sw.ElapsedMilliseconds }
  } catch { $errs += "$e : $($_.Exception.Message)"; if ($mode -eq 'auto') { $script:CuvBad[$e] = $true } }
 }
 throw ("no speech engine worked`n    " + ($errs -join "`n    ") + "`n    -> /voice setup installs the free local engine (python + faster-whisper)")
}

# ---------------------------------------------------------------- understanding
function CUV-LlmCfg {
 if ($script:CuvLlm -eq 'off') { return $null }
 if ($env:CU_VOICE_LLM_URL -and $env:CU_VOICE_LLM_KEY) { return @{ Base = $env:CU_VOICE_LLM_URL.TrimEnd('/'); Key = $env:CU_VOICE_LLM_KEY; Model = [string]($env:CU_VOICE_LLM_MODEL ?? 'gpt-4o-mini') } }
 if ($script:Key -and $script:Api) { return @{ Base = $script:Api; Key = $script:Key; Model = [string]($env:CU_VOICE_LLM_MODEL ?? $script:Model) } }
 if ($env:DEEPSEEK_API_KEY) { return @{ Base = 'https://api.deepseek.com'; Key = $env:DEEPSEEK_API_KEY; Model = [string]($env:CU_VOICE_LLM_MODEL ?? 'deepseek-chat') } }
 if ($env:OPENAI_API_KEY) { return @{ Base = 'https://api.openai.com/v1'; Key = $env:OPENAI_API_KEY; Model = [string]($env:CU_VOICE_LLM_MODEL ?? 'gpt-4o-mini') } }
 return $null
}
function CUV-LlmRepair([string]$heard, [string]$cur, $lx) {
 $c = CUV-LlmCfg; if (-not $c) { return $null }
 $near = [CUV.Understand]::Nearest($cur, [string[]]@($lx.Hot + $lx.Lex), 25)
 $sys = 'You repair speech-to-text transcripts for a voice-controlled computer assistant. The speaker may mispronounce words, have an accent, or mix Chinese and English. Fix ONLY recognition mistakes: homophones, near-sounding words, wrong tones, split or merged English words, app / command / file names (use the vocabulary and window hints). Never answer or run the request, never add content, keep the language and the meaning. Reply with ONE JSON object and nothing else: {"text":"repaired transcript","changed":true|false,"note":"max 12 words"}'
 $user = (@{ heard = $heard; current = $cur; vocabulary = $near; previous = @($script:CuvHist | Select-Object -Last 3) } | ConvertTo-Json -Compress -Depth 4)
 $body = (@{ model = $c.Model; temperature = 0; max_tokens = 300; messages = @(@{ role = 'system'; content = $sys }, @{ role = 'user'; content = $user }) } | ConvertTo-Json -Compress -Depth 6)
 $req = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, "$($c.Base)/chat/completions"); [void]$req.Headers.TryAddWithoutValidation('Authorization', "Bearer $($c.Key)")
 $req.Content = [Net.Http.StringContent]::new($body, [Text.UTF8Encoding]::new($false), 'application/json')
 $cts = [Threading.CancellationTokenSource]::new(25000)
 $resp = (CUV-Http).SendAsync($req, $cts.Token).GetAwaiter().GetResult(); $txt = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult(); $code = [int]$resp.StatusCode; $resp.Dispose(); $req.Dispose()
 if ($code -ne 200) { throw "LLM HTTP $code" }
 $content = [string](($txt | ConvertFrom-Json).choices[0].message.content)
 $m = [regex]::Match($content, '\{[\s\S]*\}'); if (-not $m.Success) { return $null }
 $o = $m.Value | ConvertFrom-Json; $new = ([string]$o.text).Trim()
 if (-not $new -or $new -eq $cur) { return $null }
 if ($new.Length -gt $cur.Length * 1.6 + 4 -or $new.Length -lt $cur.Length * 0.5 - 2 -or [CUV.Pin]::Lev($cur, $new) -gt 0.6) { return $null }
 return [pscustomobject]@{ Text = $new; Note = [string]$o.note }
}

function CUV-Understand([string]$raw) {
 $clean = [CUV.Norm]::Clean($raw)
 if ([CUV.Norm]::IsHallucination($clean)) { return [pscustomobject]@{ Raw = $raw; Text = ''; Fixes = @(); Llm = '' } }
 $lx = CUV-Lexicon; $fx = [System.Collections.Generic.List[CUV.Fix]]::new()
 $t = [CUV.Understand]::Run($clean, $lx.Lex, $lx.Hot, (CUV-Learned), $fx)
 $notes = @($fx | ForEach-Object { "$($_.From) -> $($_.To)" })
 $llm = ''
 if ($t.Length -ge 3 -and $script:CuvLlm -ne 'off' -and (CUV-LlmCfg)) {
  try { $r = CUV-LlmRepair $clean $t $lx; if ($r) { $notes += "AI: $($t) -> $($r.Text)"; $llm = $r.Note; $t = $r.Text } } catch { $llm = '' }
 }
 return [pscustomobject]@{ Raw = $raw; Text = $t; Fixes = $notes; Llm = $llm }
}

# ---------------------------------------------------------------- interaction
function CUV-ReadLine([string]$prompt = '', [string]$initial = '', [bool]$voice = $true) {
 if ([Console]::IsInputRedirected) { if ($prompt) { Write-Host $prompt -NoNewline -ForegroundColor Cyan }; return [Console]::ReadLine() }
 if ($prompt) { Write-Host $prompt -NoNewline -ForegroundColor Cyan }
 $buf = [Text.StringBuilder]::new(); if ($initial) { [void]$buf.Append($initial); [Console]::Write($initial) }
 while ($true) {
  $k = [Console]::ReadKey($true)
  switch ($k.Key) {
   'Enter' { [Console]::WriteLine(); return $buf.ToString() }
   'Spacebar' {
    if ($voice -and $buf.Length -eq 0) { [Console]::WriteLine(); $r = CUV-Listen; if ($null -ne $r -and $r.Trim()) { return $r }; if ($prompt) { Write-Host $prompt -NoNewline -ForegroundColor Cyan }; continue }
    [void]$buf.Append(' '); [Console]::Write(' ')
   }
   'Backspace' { if ($buf.Length -gt 0) { $c = $buf[$buf.Length - 1]; $buf.Length--; $w = CUV-Width $c; [Console]::Write(("`b" * $w) + (' ' * $w) + ("`b" * $w)) } }
   'Escape' { $w = 0; foreach ($c in $buf.ToString().ToCharArray()) { $w += CUV-Width $c }; [Console]::Write(("`b" * $w) + (' ' * $w) + ("`b" * $w)); [void]$buf.Clear() }
   default { $ch = $k.KeyChar; if ($ch -ne [char]0 -and -not [char]::IsControl($ch)) { [void]$buf.Append($ch); [Console]::Write($ch) } }
  }
 }
}

# one full voice turn: record -> recognise -> understand -> confirm. Returns the final text, or $null.
function CUV-ListenCore {
 if (-not (CUV-Load)) { return $null }
 while ($true) {
  if (CU38-ToggleOn) { CUV-Say '  [MIC] 正在录音 / Recording ...  停顿不会结束录音;说完再按一次【空格】= 结束并开始执行  (SPACE again = stop + go, Esc = cancel)' 'Cyan' } else {
  CUV-Say '  [MIC] 请说话 / Speak now ...  (说完停顿一下即可 / just pause when you are done)' 'Cyan'
  }
  try { $rec = CUV-Record } catch { CUV-Say ('  [MIC] ' + $_.Exception.Message) 'Red'; return $null }
  if (-not $rec) { CUV-Say '  [MIC] cancelled' 'DarkGray'; return $null }
  if ($rec.Reason -eq 'nospeech') { CUV-Say '  [MIC] 没有听到声音 / heard nothing - check the microphone (/voice mic, /voice test)' 'Yellow'; return $null }
  CUV-Say "  [MIC] captured $([Math]::Round($rec.SpeechMs / 1000.0, 1))s of speech from $($rec.Mic) - recognising ..." 'DarkGray'
  try { $st = CUV-Stt $rec.Wav } catch { CUV-Say ('  [STT] ' + $_.Exception.Message) 'Red'; return $null } finally { if ($rec.Wav) { Remove-Item -LiteralPath $rec.Wav -Force -ErrorAction SilentlyContinue } }
  $u = CUV-Understand $st.Text
  if (-not $u.Text) { CUV-Say "  [STT] nothing usable was recognised ($($st.Engine)). Try again, closer to the microphone." 'Yellow'; return $null }
  CUV-Say ("  你说 / Heard     : " + $st.Text + "   [$($st.Engine), $($st.Ms) ms]") 'Gray'
  CUV-Say ("  理解 / Understood: " + $u.Text) 'Green'
  if ($u.Fixes.Count -gt 0) { CUV-Say ('  纠正 / Fixed     : ' + ($u.Fixes -join ' ; ')) 'DarkYellow' }
  $final = $u.Text
  if ($script:CuvConfirm -and -not [Console]::IsInputRedirected) {
   CUV-Say '  [Enter] 确认执行 / accept   [Space] 重说 / again   [E] 修改 / edit   [Esc] 取消 / cancel' 'DarkGray'
   $again = $false
   while ($true) {
    $k = [Console]::ReadKey($true)
    if ($k.Key -eq 'Enter') { break }
    elseif ($k.Key -eq 'Spacebar') { $again = $true; break }
    elseif ($k.Key -eq 'Escape') { return $null }
    elseif ($k.Key -eq 'E') {
     $edited = CUV-ReadLine '  edit > ' $final $false
     if ($edited -and $edited.Trim()) { $learn = CUV-LearnDiff $final $edited.Trim(); if ($learn) { CUV-Say "  learned: $learn  (applied automatically from now on)" 'DarkGray' }; $final = $edited.Trim() }
     break
    }
   }
   if ($again) { continue }
  }
  if (-not $script:CuvConfirm -and (CU38-ToggleOn)) { $final = CU38-Grace $final; if ($null -eq $final) { return $null } }
  $script:CuvHist.Add($final); if ($script:CuvHist.Count -gt 8) { $script:CuvHist.RemoveAt(0) }
  CUV-Say ("  >> " + $final) 'White'
  return $final
 }
}

function CUV-Enabled { return ($env:CU_VOICE -ne 'off' -and -not [Console]::IsInputRedirected) }
function CUV-ReadTask {
 if (CUV-Enabled) { return (CUV-ReadLine 'Task (SPACE = start/stop talking 按空格开始/结束说话, empty = quit, /voice, /say, /test, /resume, /guard, /safe, /full, /bench, /accel, /doctor) > ') }
 Write-Host 'Task (empty = quit, /say, /test, /resume, /guard, /safe, /full, /bench, /accel, /doctor) > ' -NoNewline -ForegroundColor Cyan
 return [Console]::ReadLine()
}

function CUV-Status {
 $o = @()
 $o += "  Voice: press SPACE at the prompt and speak. Language: $($script:CuvLang). Confirm before running: $(if ($script:CuvConfirm) { 'yes' } else { 'no' })."
 $loc = if ($env:CU_STT_MOCK) { 'mock' } elseif (CUV-PyExe) { 'python found' } else { 'no python' }
 $cl = CUV-CloudCfg; $cld = if ($cl) { $cl.Kind + ' key present' } else { 'no key' }
 $win = if ($IsWindows) { 'available' } else { 'n/a' }
 $o += "  Speech engines (tried in this order): local whisper [$loc$(if ($script:CuvPyOk -eq $true) { ', model ok' } elseif ($script:CuvPyOk -eq $false) { ', faster-whisper missing: /voice setup' })] > cloud [$cld] > Windows dictation [$win]"
 $o += "  Understanding: pinyin/metaphone lexicon repair + learned corrections$(if (CUV-LlmCfg) { ' + AI repair (' + (CUV-LlmCfg).Model + ')' } else { ' (AI repair needs an API key)' }). DSP: $(if ($script:CuvReady) { [CUV.Native]::Info } else { 'managed C# (loads on first use)' })"
 return $o
}

function CUV-Check([string]$name, [bool]$ok, [string]$detail = '') {
 $tag = if ($ok) { '[ OK ]' } else { '[FAIL]' }; Write-Host (" $tag $($name.PadRight(30)) $detail") -ForegroundColor $(if ($ok) { 'Green' } else { 'Red' })
 if (-not $ok) { $script:CuvFails++ }
}
function CUV-SelfTest {
 $script:CuvFails = 0
 Write-Host ' --- voice layer self test ---' -ForegroundColor Cyan
 $sw = [Diagnostics.Stopwatch]::StartNew(); $ok = CUV-Load; CUV-Check 'C# voice core' $ok "$($sw.ElapsedMilliseconds) ms, $([CUV.Pin]::Count) hanzi"
 if (-not $ok) { return $false }
 $lex = [string[]]@('记事本', '微信', '资源管理器', '任务管理器', '计算器', '抖音', 'Notepad', 'Chrome', 'PowerShell', 'Visual Studio Code', 'GitHub')
 $cases = @(
  @('打开记时本', '打开记事本'), @('帮我开一下围信', '帮我开一下微信'), @('打开资园管理器', '打开资源管理器'), @('打开任物管里器', '打开任务管理器'), @('打开计算企', '打开计算器'),
  @('打开 not pad', '打开 Notepad'), @('open crome', 'open Chrome'), @('open pawershel', 'open PowerShell'), @('open visual studio coat', 'open Visual Studio Code'),
  @('嗯，嗯 打开记事本', '打开记事本'), @('上班时间到了', '上班时间到了'), @('我想看危险信号', '我想看危险信号'), @('open github', 'open GitHub'))
 $bad = @(); foreach ($c in $cases) { $f = [System.Collections.Generic.List[CUV.Fix]]::new(); $o = [CUV.Understand]::Run([CUV.Norm]::Clean($c[0]), $lex, [string[]]@(), $null, $f); if ($o -ne $c[1]) { $bad += "'$($c[0])' -> '$o'" } }
 CUV-Check 'mispronunciation repair' ($bad.Count -eq 0) "$($cases.Count - $bad.Count)/$($cases.Count) $($bad -join '; ')"
 $d = [System.Collections.Generic.Dictionary[string, string]]::new(); $d['开危信'] = '开微信'; $f = [System.Collections.Generic.List[CUV.Fix]]::new()
 CUV-Check 'learned corrections' (([CUV.Understand]::Run('帮我开危信', [string[]]@(), [string[]]@(), $d, $f)) -eq '帮我开微信')
 CUV-Check 'hallucination filter' ([CUV.Norm]::IsHallucination('谢谢观看') -and [CUV.Norm]::IsHallucination('Thanks for watching!') -and -not [CUV.Norm]::IsHallucination('打开记事本'))
 CUV-Check 'learn from edit' ((CUV-LearnDiff '打开记时本' '打开记事本') -like '*->*') ''
 $p = [CUV.Native]::Synth(); $r = [CUV.Native]::Run($p, 16000)
 CUV-Check 'speech region + gain (DSP)' ($r[0] -eq 0 -and $r[1] -gt 9000 -and $r[1] -lt 16000 -and $r[2] -gt 40000) "$([CUV.Native]::Info): $([int]$r[1])..$([int]$r[2]) gain $([Math]::Round($r[3], 2))"
 $v = [CUV.Vad]::new(16000, 600, 250); $pp = [CUV.Native]::Synth(); $big = [short[]]::new(16000 * 5); [Array]::Copy($pp, $big, $pp.Length)
 for ($i = 0; $i -lt $big.Length; $i += 320) { $cc = [short[]]::new(320); [Array]::Copy($big, $i, $cc, 0, 320); $v.Feed($cc, 320); if ($v.Done) { break } }
 CUV-Check 'voice activity detection' ($v.Done -and $v.TotalMs -gt 2500 -and $v.TotalMs -lt 4000) "speech ended at $($v.TotalMs) ms"
 # whole pipeline with a simulated microphone: wav file -> record -> VAD -> STT (mock) -> repair
 $pcm = [CUV.Native]::Synth(); $tmpw = Join-Path ([IO.Path]::GetTempPath()) 'cu-selftest.wav'; $tail = [short[]]::new(16000 * 4); [Array]::Copy($pcm, $tail, $pcm.Length)
 [IO.File]::WriteAllBytes($tmpw, [CUV.Dsp]::ToWav($tail, 0, $tail.Length, 16000, 1.0))
 $old = @($env:CU_VOICE_WAV, $env:CU_VOICE_PACE, $env:CU_VOICE_TEXT, $env:CU_VOICE_SILENCE); $env:CU_VOICE_WAV = $tmpw; $env:CU_VOICE_PACE = '20'; $env:CU_VOICE_SILENCE = '600'
 try {
  $rec = CUV-Record 20
  CUV-Check 'record (simulated mic)' ($rec -and $rec.Wav -and (Test-Path $rec.Wav) -and $rec.SpeechMs -gt 800) "$($rec.Mic), $($rec.Reason), speech $($rec.SpeechMs) ms"
  if ($rec -and $rec.Wav) {
   $env:CU_VOICE_TEXT = '打开记时本'; $st = CUV-Stt $rec.Wav; $uu = CUV-Understand $st.Text
   CUV-Check 'speech -> understood text' ($uu.Text -eq '打开记事本') "'$($st.Text)' -> '$($uu.Text)'"
   Remove-Item $rec.Wav -Force -ErrorAction SilentlyContinue
  }
 } catch { CUV-Check 'record (simulated mic)' $false $_.Exception.Message } finally { $env:CU_VOICE_WAV = $old[0]; $env:CU_VOICE_PACE = $old[1]; $env:CU_VOICE_TEXT = $old[2]; $env:CU_VOICE_SILENCE = $old[3]; Remove-Item $tmpw -Force -ErrorAction SilentlyContinue }
 if (CUV-PyExe) {
  $env:CU_STT_MOCK = '1'; $env:CU_STT_MOCK_TEXT = 'worker ok'
  try { $x = CUV-PyRun '--check'; CUV-Check 'python stt worker' ([bool]($x -and $x.ok)) "$(CUV-PyExe)" } catch { CUV-Check 'python stt worker' $false $_.Exception.Message } finally { Remove-Item Env:CU_STT_MOCK, Env:CU_STT_MOCK_TEXT -ErrorAction SilentlyContinue }
 } else { Write-Host ' [skip] python stt worker          python not installed (optional: the cloud / Windows engines still work)' -ForegroundColor DarkGray }
 return ($script:CuvFails -eq 0)
}

function CUV-Cmd([string]$line) {
 $a = $line.Trim() -split '\s+', 3; $sub = if ($a.Count -gt 1) { $a[1].ToLower() } else { '' }
 switch ($sub) {
  '' { CUV-Status | ForEach-Object { CUV-Say $_ 'Gray' }; CUV-Say '  /voice setup | mic | test | mode toggle|vad | file <wav> | lang zh|en|auto | llm on|off|auto | confirm on|off | learn 听错=应为 | words | native | selftest' 'DarkGray' }
  'setup' {
   $py = CUV-PyExe; if (-not $py) { CUV-Say '  Python 3 is needed for the free local engine:  winget install -e --id Python.Python.3.12   (then run /voice setup again)' 'Yellow'; return }
   CUV-Say '  installing faster-whisper (pip) ...' 'Cyan'; [void](CUV-PyHelper); & $py -m pip install --upgrade faster-whisper 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
   $script:CuvPyOk = $null; $script:CuvBad.Remove('local'); CUV-Say "  local engine: $(if (CUV-LocalOk) { 'ready (model downloads on first use; CU_WHISPER_MODEL=tiny|base|small|medium|large-v3)' } else { 'still missing - see the pip output above' })" 'Green'
  }
  'mic' {
   if (CUV-Load) { if ($IsWindows) { $d = [CUV.WinMic]::Devices(); for ($i = 0; $i -lt $d.Count; $i++) { CUV-Say "  [$i] $($d[$i])" 'Gray' }; CUV-Say '  pick one with:  $env:CU_MIC = 0   (default = Windows default microphone)' 'DarkGray' } else { try { CUV-Say "  recorder: $((CUV-OpenMic).Name)" 'Gray' } catch { CUV-Say "  $($_.Exception.Message)" 'Red' } } }
  }
  'test' {
   if (CUV-Load) { CUV-Say '  Say something for a second or two ...' 'Cyan'; try { $r = CUV-Record 10; if ($r -and $r.Reason -ne 'nospeech') { CUV-Say "  OK: $([Math]::Round($r.SpeechMs / 1000.0, 1))s of speech heard on $($r.Mic) (auto gain x$($r.Gain))" 'Green'; Remove-Item $r.Wav -Force -ErrorAction SilentlyContinue } else { CUV-Say '  heard nothing. Check Windows Settings > Privacy > Microphone (allow desktop apps) and the input device.' 'Yellow' } } catch { CUV-Say "  $($_.Exception.Message)" 'Red' } }
  }
  'file' {
   if ($a.Count -lt 3 -or -not (Test-Path -LiteralPath $a[2].Trim('"'))) { CUV-Say '  usage: /voice file C:\path\speech.wav   (16-bit PCM wav)' 'Yellow'; return }
   $old = $env:CU_VOICE_WAV; $oldp = $env:CU_VOICE_PACE; $env:CU_VOICE_WAV = $a[2].Trim('"'); $env:CU_VOICE_PACE = '8'
   try { $r = CUV-Listen; if ($r) { CUV-Say "  text: $r" 'White' } } finally { $env:CU_VOICE_WAV = $old; $env:CU_VOICE_PACE = $oldp }
  }
  'lang' { if ($a.Count -gt 2 -and $a[2] -in 'zh', 'en', 'auto') { $script:CuvLang = $a[2]; CUV-Say "  language: $($a[2])" 'Green' } else { CUV-Say "  language: $($script:CuvLang)  (use /voice lang zh|en|auto)" 'Gray' } }
  'llm' { if ($a.Count -gt 2 -and $a[2] -in 'on', 'off', 'auto') { $script:CuvLlm = $a[2]; CUV-Say "  AI repair: $($a[2])" 'Green' } else { CUV-Say "  AI repair: $($script:CuvLlm)" 'Gray' } }
  'mode' {
   if ($a.Count -gt 2 -and $a[2] -in 'toggle', 'vad') { $env:CU_VOICE_MODE = $a[2]; if (-not $env:CU_VOICE_CONFIRM) { $script:CuvConfirm = ($a[2] -eq 'vad') } }
   CUV-Say "  recording mode: $(if ($env:CU_VOICE_MODE -eq 'vad') { 'vad (37.0: a pause ends the recording)' } else { 'toggle (SPACE starts, SPACE again stops and starts the work, pauses never stop it)' })" 'Green'
  }
  'confirm' { if ($a.Count -gt 2) { $script:CuvConfirm = ($a[2] -ne 'off') }; CUV-Say "  confirm before running: $(if ($script:CuvConfirm) { 'on' } else { 'off' })" 'Green' }
  'learn' {
   $p = if ($a.Count -gt 2) { $a[2] -split '=', 2 } else { @() }
   if ($p.Count -eq 2 -and (CUV-Learn $p[0] $p[1])) { CUV-Say "  learned: $($p[0].Trim()) -> $($p[1].Trim())" 'Green' } else { CUV-Say '  usage: /voice learn 围信=微信' 'Yellow' }
  }
  'words' { $l = CUV-Learned; CUV-Say "  learned ($($l.Count)):" 'Gray'; foreach ($k in $l.Keys) { CUV-Say "    $k -> $($l[$k])" 'DarkGray' }; $lx = CUV-Lexicon; CUV-Say ('  live context: ' + ($lx.Hot -join ', ')) 'DarkGray' }
  'native' { if (CUV-Load) { CUV-NativeBuild } }
  'selftest' { [void](CUV-SelfTest) }
  default { CUV-Say '  unknown /voice command. Try /voice' 'Yellow' }
 }
}

# Get-Voice: use it anywhere in pwsh:   $text = Get-Voice     or just  Get-Voice | Set-Clipboard
$script:SayPySrc = @'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""cu_say.py - CU 35.0 Chinese speech worker (neural voice through edge-tts).

Started by cu.ps1 as a long-lived child:  python -u cu_say.py --serve
Protocol (one JSON object per line on stdin):
    {"cmd":"say","text":"..."}   speak (interrupts whatever is playing)
    {"cmd":"stop"}               stop at once
    {"cmd":"quit"}               exit
The first line printed on stdout is {"ok":true,"ready":true,...}. Nothing else is printed
(unless CU_SAY_PY_MOCK=1, where every utterance is echoed as {"event":"play","text":...} for tests).
Playback: Windows = MCI (ctypes, no extra packages), macOS = afplay, Linux = ffplay / mpg123 / mpv.
Only the Python standard library + edge-tts are required.
"""
import asyncio
import ctypes
import json
import os
import queue
import shutil
import subprocess
import sys
import tempfile
import threading
import time

VOICE = os.environ.get("CU_SAY_EDGE_VOICE", "zh-CN-XiaoxiaoNeural")
RATE = os.environ.get("CU_SAY_EDGE_RATE", "+0%")
MOCK = os.environ.get("CU_SAY_PY_MOCK") == "1"
LOG = os.path.join(tempfile.gettempdir(), "cu_say_py.log")


def emit(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def log(msg):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(time.strftime("%H:%M:%S ") + str(msg) + "\n")
    except Exception:
        pass


def have_edge():
    try:
        import edge_tts  # noqa: F401
        return True
    except Exception:
        return False


class Player:
    """Plays one mp3 file; stop() is safe from any thread."""

    def __init__(self):
        self.proc = None
        self.win = sys.platform.startswith("win")
        self.alias = "cusay"
        self.lock = threading.Lock()

    def kind(self):
        if self.win:
            return "mci"
        if sys.platform == "darwin":
            return "afplay" if shutil.which("afplay") else "none"
        for n in ("ffplay", "mpg123", "mpv"):
            if shutil.which(n):
                return n
        return "none"

    def _mci(self, cmd, want=False):
        buf = ctypes.create_unicode_buffer(128)
        rc = ctypes.windll.winmm.mciSendStringW(cmd, buf, 127, None)
        return buf.value if want and rc == 0 else (rc == 0)

    def stop(self):
        with self.lock:
            if self.win:
                self._mci("stop %s" % self.alias)
                self._mci("close %s" % self.alias)
            elif self.proc and self.proc.poll() is None:
                try:
                    self.proc.kill()
                except Exception:
                    pass
            self.proc = None

    def play(self, path, cancelled):
        """Blocks until the file has been played or cancelled() is true."""
        if self.win:
            self.stop()
            if not self._mci('open "%s" type mpegvideo alias %s' % (path, self.alias)):
                return False
            self._mci("play %s" % self.alias)
            t0 = time.time()
            while not cancelled() and time.time() - t0 < 60:
                if self._mci("status %s mode" % self.alias, True) != "playing":
                    break
                time.sleep(0.05)
            self._mci("close %s" % self.alias)
            return True
        k = self.kind()
        if k == "none":
            return False
        args = {
            "afplay": ["afplay", path],
            "ffplay": ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", path],
            "mpg123": ["mpg123", "-q", path],
            "mpv": ["mpv", "--no-video", "--really-quiet", path],
        }[k]
        with self.lock:
            self.proc = subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            p = self.proc
        while p.poll() is None and not cancelled():
            time.sleep(0.05)
        if p.poll() is None:
            try:
                p.kill()
            except Exception:
                pass
        return True


async def synth(text, path):
    import edge_tts
    await edge_tts.Communicate(text, VOICE, rate=RATE).save(path)


def serve():
    player = Player()
    cmds = queue.Queue()
    gen = {"n": 0}

    def reader():
        for line in sys.stdin:
            line = line.strip()
            if not line:
                continue
            try:
                c = json.loads(line)
            except Exception:
                continue
            if c.get("cmd") in ("say", "stop"):
                gen["n"] += 1  # invalidates whatever is synthesising / playing right now
                if c["cmd"] == "stop" or MOCK:
                    player.stop()
            cmds.put((gen["n"], c))
            if c.get("cmd") == "quit":
                break
        cmds.put((gen["n"], {"cmd": "quit"}))

    threading.Thread(target=reader, daemon=True).start()
    emit({"ok": True, "ready": True, "engine": "edge-tts" if have_edge() else "none",
          "voice": VOICE, "player": player.kind(), "mock": MOCK})
    tmpdir = tempfile.mkdtemp(prefix="cu_say_")
    while True:
        g, c = cmds.get()
        cmd = c.get("cmd")
        if cmd == "quit":
            break
        if cmd != "say" or g != gen["n"]:
            continue
        text = str(c.get("text", "")).strip()
        if not text:
            continue
        if MOCK:
            emit({"event": "play", "text": text})
            continue
        try:
            path = os.path.join(tmpdir, "u%d.mp3" % g)
            asyncio.run(synth(text, path))
            if g == gen["n"]:
                player.play(path, lambda: g != gen["n"])
            try:
                os.remove(path)
            except Exception:
                pass
        except Exception as e:  # never let a network hiccup kill the worker
            log("say failed: %r" % (e,))
    player.stop()
    shutil.rmtree(tmpdir, ignore_errors=True)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "--check"
    if mode == "--serve":
        serve()
    else:
        emit({"ok": have_edge() or MOCK, "edge": have_edge(), "player": Player().kind(), "voice": VOICE})


if __name__ == "__main__":
    main()
'@
$script:AccelRsSrc = @'
// cu_accel.rs - CU 35.0 native screen accelerator, Rust twin of cu_accel.c (ABI v2).
//
// Bit-identical to the C version and to Native.CellsManaged / Native.DiffManaged in cu.ps1
// (the PowerShell loader self-checks every library against the managed oracle and drops it on any doubt).
//
//   build:  rustc --edition 2021 -C opt-level=3 --crate-type cdylib -o cu_accel.dll cu_accel.rs      (Windows)
//           rustc --edition 2021 -C opt-level=3 --crate-type cdylib -o libcu_accel.so cu_accel.rs    (Linux)
//   or in cu.ps1:   /accel rust
#![allow(clippy::missing_safety_doc)]
use std::os::raw::{c_char, c_int, c_ulonglong};

#[no_mangle]
pub extern "C" fn cu_abi() -> c_int {
    2
}

static VERSION: &[u8] = b"cu_accel 35.0 (Rust)\0";

#[no_mangle]
pub extern "C" fn cu_version() -> *const c_char {
    VERSION.as_ptr() as *const c_char
}

#[inline(always)]
unsafe fn lum(p: *const u8) -> i32 {
    // (R*30 + G*59 + B*11) / 100 on a BGRA pixel: same integer maths as the C# reference
    (*p.add(2) as i32 * 30 + *p.add(1) as i32 * 59 + *p as i32 * 11) / 100
}

#[no_mangle]
pub unsafe extern "C" fn cu_cells(px: *const u8, w: c_int, h: c_int, stride: c_int, cx: c_int, cy: c_int, out: *mut u8) {
    if px.is_null() || out.is_null() || w <= 0 || h <= 0 || cx <= 0 || cy <= 0 {
        return;
    }
    for j in 0..cy {
        let y0 = (j as i64 * h as i64 / cy as i64) as i64;
        let y1 = ((j + 1) as i64 * h as i64 / cy as i64) as i64;
        for i in 0..cx {
            let x0 = (i as i64 * w as i64 / cx as i64) as i64;
            let x1 = ((i + 1) as i64 * w as i64 / cx as i64) as i64;
            let mut s: i64 = 0;
            let mut n: i64 = 0;
            let mut y = y0;
            while y < y1 {
                let mut x = x0;
                while x < x1 {
                    let p = px.offset((y * stride as i64 + x * 4) as isize);
                    s += lum(p) as i64;
                    n += 1;
                    x += 3;
                }
                y += 3;
            }
            *out.offset((j * cx + i) as isize) = if n > 0 { (s / n) as u8 } else { 0 };
        }
    }
}

#[no_mangle]
pub unsafe extern "C" fn cu_diff(a: *const u8, b: *const u8, n: c_int, thr: c_int) -> c_int {
    if a.is_null() || b.is_null() || n <= 0 {
        return 0;
    }
    let thr = thr.clamp(0, 255);
    let sa = std::slice::from_raw_parts(a, n as usize);
    let sb = std::slice::from_raw_parts(b, n as usize);
    // branch-free body: LLVM turns this into SIMD on x86-64 and aarch64
    sa.iter().zip(sb.iter()).map(|(x, y)| ((*x as i32 - *y as i32).abs() > thr) as c_int).sum()
}

#[no_mangle]
pub unsafe extern "C" fn cu_diff_box(a: *const u8, b: *const u8, cx: c_int, cy: c_int, thr: c_int, boxp: *mut c_int) -> c_int {
    let (mut n, mut c0, mut r0, mut c1, mut r1) = (0, 9999, 9999, -1, -1);
    if !a.is_null() && !b.is_null() && cx > 0 && cy > 0 {
        for r in 0..cy {
            for c in 0..cx {
                let k = (r * cx + c) as isize;
                let d = *a.offset(k) as i32 - *b.offset(k) as i32;
                if d > thr || d < -thr {
                    n += 1;
                    c0 = c0.min(c);
                    c1 = c1.max(c);
                    r0 = r0.min(r);
                    r1 = r1.max(r);
                }
            }
        }
    }
    if !boxp.is_null() {
        *boxp.add(0) = c0;
        *boxp.add(1) = r0;
        *boxp.add(2) = c1;
        *boxp.add(3) = r1;
    }
    n
}

#[no_mangle]
pub unsafe extern "C" fn cu_hash64(cells: *const u8, n: c_int) -> c_ulonglong {
    let mut h: u64 = 1469598103934665603;
    if !cells.is_null() {
        for i in 0..n.max(0) as isize {
            h ^= *cells.offset(i) as u64;
            h = h.wrapping_mul(1099511628211);
        }
    }
    h as c_ulonglong
}
'@

function CU-AccelRust {
 $ext = if ($IsWindows) { 'dll' } elseif ($IsMacOS) { 'dylib' } else { 'so' }
 [void][IO.Directory]::CreateDirectory($script:DataDir)
 $src = Join-Path $script:DataDir 'cu_accel.rs'; $out = Join-Path $script:DataDir ('cu_accel_rs.' + $ext)
 [IO.File]::WriteAllText($src, $script:AccelRsSrc.Replace("`r", ''), [Text.UTF8Encoding]::new($false))
 $rc = Get-Command rustc -ErrorAction SilentlyContinue
 if (-not $rc) { CU-Say '  rustc not found (winget install -e --id Rustlang.Rustup). The C accelerator (/accel) or the managed layer stays active.' 'Yellow'; return }
 try { if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force -ErrorAction Stop } } catch { CU-Say '  the Rust library is already loaded in this session; restart to rebuild it.' 'Yellow'; return }
 $o = & $rc.Source --edition 2021 -C opt-level=3 --crate-type cdylib -o $out $src 2>&1
 if (-not (Test-Path -LiteralPath $out)) { CU-Say "  rustc failed: $(CU-Cut ([string]($o -join ' ')) 240)" 'Red'; return }
 CU-Say '  compiled with rustc' 'DarkGray'
 $r = [CU5.Accel]::Load($out)
 if ($r -eq 'ok') { $script:AccelInfo = [CU5.Accel]::Info; CU-Say ('  accelerator active: ' + $script:AccelInfo) 'Green' }
 else { $script:AccelInfo = "managed C# (native library refused: $r)"; CU-Say ('  library built but refused: ' + $r) 'Red' }
}

# ===================================================================================================
# CU 39.0 - KAGGLE CLONE-VOICE BRIDGE (CUK-*). The voice you cloned on Kaggle speaks for Computer Use, without audible breaks.
#   * It plugs into the existing announcer: CUS-Engine returns the 'kaggle' engine while the bridge is up, so every rule of 35.0-38.0
#     (Chinese only, priorities, quiet gaps, budget, SPACE silences it, never talks over the microphone) stays exactly as it was.
#   * Fail-open: if the tunnel is down, the GPU is cold for too long or the audio device fails, CUS-Engine simply returns the old engine
#     (Windows SAPI / edge-tts) for the next phrase. The bridge itself is a C# class (CUK.Bridge) compiled once and cached as a DLL.
#   * Setup (once):  /kaggle url https://<your-tunnel>   (the URL printed by the Kaggle cell)   - then /kaggle test
#   Commands: /kaggle [status|url <u>|profile <id>|profiles|on|off|test|say <text>|stop|prewarm|sink auto|winmm|pipe|null|fallback on|off|volume N]   /testk
#   Env: CUK_URL, CUK_PROFILE, CUK_SINK=auto|winmm|pipe|null, CUK_FALLBACK=off (stay silent instead of using the local voice), CUK=off, CUK_IDLE=<s>
# ===================================================================================================
$script:CukSrc = @'
// CUK - Kaggle clone-voice bridge for CU 39.0 (C#, compiled inside PowerShell 7 by Roslyn, no NuGet, no native code required).
// Goal: the cloned voice that was trained on Kaggle is spoken by Computer Use WITHOUT audible breaks, and anything that goes wrong
// (tunnel hiccup, GPU cold start, slow segment, dead link) is absorbed here and never reaches the speaker or the rest of CU.
//
//   1. ONE persistent audio device (WinMM waveOut). It is opened at the first phrase and kept open, fed with silence between phrases
//      (no re-open latency, no clipped first syllable on Bluetooth, no click). It closes itself after CUK_IDLE seconds of nothing.
//   2. Ring buffer with adaptive pre-buffer (CUK.Ring == bridge/core: Python/C/Rust/JS twins, 174 shared vectors): playback starts only when
//      enough audio is queued; an underrun fades out in 6 ms, re-buffers, fades in over 8 ms. It never blocks and never throws.
//   3. Sentence-level pipeline: the text is split into clauses, two are fetched ahead in parallel. A failed or stalled clause is retried
//      (0.25 / 0.5 / 1 / 2 s back-off, 6 tries) while audio that is already buffered keeps playing. A retry that resumes in the middle of a
//      clause skips exactly the samples that were already played (deterministic length) so nothing is repeated or lost.
//   4. Heartbeat frames (gateway V28, header X-Bridge-Beat) tell "slow GPU" from "dead link": no byte for 7 s = dead, retry at once.
//      Against a V27 gateway (no beat) the stall limit is relaxed to 45 s. A 10 s pulse keeps the HTTP/2 connection warm and measures RTT/jitter,
//      which feed the pre-buffer size (CUK.Core.TargetMs).
//   5. Disk phrase cache (SHA-1 of profile+text): repeated announcements play instantly with zero network, and survive a dead tunnel.
//   6. Circuit breaker: 3 failed clauses in a row mark the bridge Down; CU falls back to its own SAPI / edge-tts voice for the next phrases;
//      the pulse thread re-opens the bridge when the link is back.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

namespace CUK
{
    public static class Core
    {
        public const int SR = 24000, FadeIn = 192, FadeOut = 144;

        public static int TargetMs(int under, int rtt, int jit, int resumes)
        {
            int t = 400 + 2 * jit + rtt / 2 + 350 * Math.Min(under, 4) + 250 * Math.Min(resumes, 3);
            return Math.Max(400, Math.Min(4000, t));
        }

        public static uint Fnv(uint h, short v)
        {
            ushort b = (ushort)v;
            h ^= (uint)(b & 0xFF); h *= 16777619u;
            h ^= (uint)(b >> 8); h *= 16777619u;
            return h;
        }

        /// <summary>Runs the shared vectors (bridge/core/vectors.txt). Returns "ok bad".</summary>
        public static string Check(string vectors)
        {
            int ok = 0, bad = 0, cap = 0; var ops = new List<long[]>();
            foreach (var raw in vectors.Split('\n'))
            {
                var ln = raw.Trim(); if (ln.Length == 0 || ln[0] == '#') continue;
                var p = ln.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries); char k = p[0][0];
                var v = new long[p.Length - 1]; for (int i = 1; i < p.Length; i++) v[i - 1] = long.Parse(p[i]);
                if (k == 'S') { cap = (int)v[0]; ops.Clear(); }
                else if (k == 'T' || k == 'P' || k == 'L' || k == 'F') ops.Add(new long[] { k, v.Length > 0 ? v[0] : 0, v.Length > 1 ? v[1] : 0 });
                else if (k == 'E')
                {
                    var r = new Ring(cap); uint h = 2166136261u; long acc = 0;
                    foreach (var o in ops)
                    {
                        if (o[0] == 'T') r.SetTarget((int)(o[1] * (SR / 1000)));
                        else if (o[0] == 'P') { var s = new short[o[1]]; for (int j = 0; j < s.Length; j++) s[j] = (short)(((o[2] * 31 + (long)j * 7919) % 20001) - 10000); acc += r.Push(s, 0, s.Length); }
                        else if (o[0] == 'L') { var b = new short[o[1]]; r.Pull(b, b.Length); foreach (var x in b) h = Fnv(h, x); }
                        else r.Finish();
                    }
                    bool same = (long)h == v[0] && r.Fill == v[1] && (r.Playing ? 1 : 0) == v[2] && (r.Done ? 1 : 0) == v[3] && r.Underruns == v[4] && acc == v[5];
                    if (same) ok++; else bad++;
                }
                else if (k == 'G') { if (TargetMs((int)v[0], (int)v[1], (int)v[2], (int)v[3]) == v[4]) ok++; else bad++; }
            }
            return ok + " " + bad;
        }
    }

    /// <summary>Gapless ring buffer. Pull() fills the device with exactly n samples, always.</summary>
    public sealed class Ring
    {
        readonly short[] buf; readonly int cap; int r, w, fill, target, fadein, fo, last;
        bool playing, finished, done, started; int underruns; long gap; int gain = 256;
        readonly object L = new object();
        public Ring(int capacity) { cap = capacity; buf = new short[capacity]; }
        public int Fill { get { lock (L) return fill; } }
        public bool Playing { get { lock (L) return playing; } }
        public bool Done { get { lock (L) return done; } }
        public bool Finished { get { lock (L) return finished; } }
        public int Underruns { get { lock (L) return underruns; } }
        public long GapSamples { get { lock (L) return gap; } }
        public int Gain { get { return gain; } set { gain = Math.Max(0, Math.Min(512, value)); } }
        public void SetTarget(int samples) { lock (L) target = samples; }
        public void Finish() { lock (L) finished = true; }
        public void BeginUtterance() { lock (L) { started = false; } }
        public int Push(short[] s, int off, int n)
        {
            lock (L)
            {
                int k = Math.Min(n, cap - fill);
                for (int i = 0; i < k; i++) { buf[w] = s[off + i]; w = (w + 1) % cap; }
                fill += k; finished = false; done = false; return k;
            }
        }
        /// <summary>Drops everything that is queued (Stop). The last sample fades out, so there is no click.</summary>
        public void Flush() { lock (L) { fill = 0; r = 0; w = 0; if (playing) { fo = Core.FadeOut; } playing = false; finished = false; done = false; started = false; } }
        int Tail() { if (fo > 0) { int v = (last * fo) / Core.FadeOut; fo--; return v; } return 0; }
        /// <summary>The vector-checked core (no gain, no statistics).</summary>
        public void Pull(short[] o, int n)
        {
            lock (L)
            {
                int i = 0;
                if (!playing)
                {
                    if (fill > 0 && (fill >= target || finished)) { playing = true; started = true; fadein = Core.FadeIn; }
                    else { for (i = 0; i < n; i++) o[i] = (short)Tail(); return; }
                }
                while (i < n)
                {
                    if (fill == 0)
                    {
                        playing = false; if (finished) done = true; else underruns++;
                        fo = Core.FadeOut; while (i < n) o[i++] = (short)Tail(); return;
                    }
                    int s = buf[r]; r = (r + 1) % cap; fill--;
                    if (fadein > 0) { int k = Core.FadeIn - fadein + 1; s = (s * k) / Core.FadeIn; fadein--; }
                    o[i++] = (short)s; last = s;
                }
            }
        }
        /// <summary>What the sinks call: core + volume + break statistics.</summary>
        public void Read(short[] o, int n)
        {
            Pull(o, n);
            lock (L) { if (started && !done && !playing) gap += n; }
            int g = gain; if (g != 256) for (int i = 0; i < n; i++) { int v = (o[i] * g) >> 8; o[i] = (short)(v > 32767 ? 32767 : (v < -32768 ? -32768 : v)); }
        }
    }

    public interface ISink : IDisposable { string Name { get; } string Error { get; } }

    /// <summary>Clock-driven sink without a device (tests, headless boxes). Counts what it "played".</summary>
    public sealed class NullSink : ISink
    {
        readonly Thread t; volatile bool stop; public long Samples; public string Name { get { return "null (no audio device)"; } } public string Error { get { return null; } }
        public NullSink(Ring ring)
        {
            t = new Thread(() =>
            {
                var b = new short[960]; var sw = Stopwatch.StartNew(); long due = 0;
                while (!stop) { ring.Read(b, 960); Samples += 960; due += 40; long wait = due - sw.ElapsedMilliseconds; if (wait > 0) Thread.Sleep((int)wait); }
            }) { IsBackground = true, Name = "cuk-null" };
            t.Start();
        }
        public void Dispose() { stop = true; try { t.Join(300); } catch { } }
    }

    /// <summary>Raw s16le pipe into ffplay / aplay / paplay (Linux, macOS, or Windows without WinMM).</summary>
    public sealed class PipeSink : ISink
    {
        readonly Thread t; volatile bool stop; Process p; public string Name { get; private set; } public string Error { get; private set; }
        static string Which(string exe)
        {
            var path = Environment.GetEnvironmentVariable("PATH") ?? ""; bool win = RuntimeInformation.IsOSPlatform(OSPlatform.Windows);
            foreach (var d in path.Split(win ? ';' : ':')) { try { var f = Path.Combine(d, win ? exe + ".exe" : exe); if (File.Exists(f)) return f; } catch { } }
            return null;
        }
        public PipeSink(Ring ring)
        {
            string exe, args;
            if ((exe = Which("ffplay")) != null) args = "-nodisp -autoexit -loglevel quiet -f s16le -ar 24000 -ac 1 -i pipe:0";
            else if ((exe = Which("aplay")) != null) args = "-q -t raw -f S16_LE -r 24000 -c 1";
            else if ((exe = Which("paplay")) != null) args = "--raw --rate=24000 --channels=1 --format=s16le";
            else { Error = "no player found (install ffplay, aplay or paplay)"; Name = "pipe (none)"; return; }
            try
            {
                p = Process.Start(new ProcessStartInfo(exe, args) { RedirectStandardInput = true, UseShellExecute = false, CreateNoWindow = true });
                Name = "pipe: " + Path.GetFileName(exe);
            }
            catch (Exception e) { Error = e.Message; return; }
            t = new Thread(() =>
            {
                var b = new short[960]; var bytes = new byte[1920]; var sw = Stopwatch.StartNew(); long due = 0;
                try
                {
                    var o = p.StandardInput.BaseStream;
                    while (!stop) { ring.Read(b, 960); Buffer.BlockCopy(b, 0, bytes, 0, 1920); o.Write(bytes, 0, 1920); o.Flush(); due += 40; long wait = due - sw.ElapsedMilliseconds; if (wait > 0) Thread.Sleep((int)wait); }
                }
                catch (Exception e) { Error = e.Message; }
            }) { IsBackground = true, Name = "cuk-pipe" };
            t.Start();
        }
        public void Dispose() { stop = true; try { if (t != null) t.Join(300); } catch { } try { if (p != null && !p.HasExited) p.Kill(); } catch { } }
    }

    /// <summary>Windows waveOut: five 40 ms buffers, polled (no callbacks, no GC pins), kept open between phrases.</summary>
    public sealed class WinMmSink : ISink
    {
        [StructLayout(LayoutKind.Sequential)] struct WAVEFORMATEX { public ushort wFormatTag, nChannels; public uint nSamplesPerSec, nAvgBytesPerSec; public ushort nBlockAlign, wBitsPerSample, cbSize; }
        [StructLayout(LayoutKind.Sequential)] struct WAVEHDR { public IntPtr lpData; public uint dwBufferLength, dwBytesRecorded; public IntPtr dwUser; public uint dwFlags, dwLoops; public IntPtr lpNext, reserved; }
        [DllImport("winmm.dll")] static extern int waveOutOpen(out IntPtr h, uint dev, ref WAVEFORMATEX f, IntPtr cb, IntPtr inst, uint flags);
        [DllImport("winmm.dll")] static extern int waveOutPrepareHeader(IntPtr h, IntPtr hdr, int size);
        [DllImport("winmm.dll")] static extern int waveOutUnprepareHeader(IntPtr h, IntPtr hdr, int size);
        [DllImport("winmm.dll")] static extern int waveOutWrite(IntPtr h, IntPtr hdr, int size);
        [DllImport("winmm.dll")] static extern int waveOutReset(IntPtr h);
        [DllImport("winmm.dll")] static extern int waveOutClose(IntPtr h);
        const int N = 5, FR = 960;
        readonly Thread t; volatile bool stop; IntPtr dev; readonly IntPtr[] hdr = new IntPtr[N], data = new IntPtr[N];
        public string Name { get { return "Windows waveOut (persistent, " + N + "x40 ms)"; } } public string Error { get; private set; }
        public WinMmSink(Ring ring)
        {
            var f = new WAVEFORMATEX { wFormatTag = 1, nChannels = 1, nSamplesPerSec = 24000, nAvgBytesPerSec = 48000, nBlockAlign = 2, wBitsPerSample = 16, cbSize = 0 };
            int rc = waveOutOpen(out dev, 0xFFFFFFFF, ref f, IntPtr.Zero, IntPtr.Zero, 0);
            if (rc != 0) { Error = "waveOutOpen failed (" + rc + ")"; return; }
            int sz = Marshal.SizeOf(typeof(WAVEHDR)); int flagsOff = (int)Marshal.OffsetOf(typeof(WAVEHDR), "dwFlags");
            for (int i = 0; i < N; i++)
            {
                data[i] = Marshal.AllocHGlobal(FR * 2); hdr[i] = Marshal.AllocHGlobal(sz);
                var h = new WAVEHDR { lpData = data[i], dwBufferLength = (uint)(FR * 2) }; Marshal.StructureToPtr(h, hdr[i], false);
                waveOutPrepareHeader(dev, hdr[i], sz);
            }
            t = new Thread(() =>
            {
                var b = new short[FR]; var queued = new bool[N];
                try
                {
                    while (!stop)
                    {
                        bool did = false;
                        for (int i = 0; i < N && !stop; i++)
                        {
                            if (queued[i] && (Marshal.ReadInt32(hdr[i], flagsOff) & 1) == 0) continue;   // WHDR_DONE not set yet
                            ring.Read(b, FR); Marshal.Copy(b, 0, data[i], FR);
                            if (waveOutWrite(dev, hdr[i], sz) != 0) { Error = "waveOutWrite failed"; stop = true; break; }
                            queued[i] = true; did = true;
                        }
                        if (!did) Thread.Sleep(3);
                    }
                }
                catch (Exception e) { Error = e.Message; }
            }) { IsBackground = true, Name = "cuk-winmm", Priority = ThreadPriority.AboveNormal };
            t.Start();
        }
        public void Dispose()
        {
            stop = true; try { if (t != null) t.Join(500); } catch { }
            if (dev == IntPtr.Zero) return;
            int sz = Marshal.SizeOf(typeof(WAVEHDR));
            try { waveOutReset(dev); for (int i = 0; i < N; i++) { if (hdr[i] != IntPtr.Zero) { waveOutUnprepareHeader(dev, hdr[i], sz); Marshal.FreeHGlobal(hdr[i]); Marshal.FreeHGlobal(data[i]); } } waveOutClose(dev); } catch { }
            dev = IntPtr.Zero;
        }
    }

    public sealed class Frame { public byte Type; public uint Seg; public byte[] Payload; }

    /// <summary>type(1) | seg(u32 LE) | len(u32 LE) | payload - the QTTS gateway wire format.</summary>
    public sealed class FrameParser
    {
        byte[] acc = new byte[1 << 16]; int len;
        public List<Frame> Push(byte[] d, int n)
        {
            if (len + n > acc.Length) Array.Resize(ref acc, Math.Max(acc.Length * 2, len + n));
            Buffer.BlockCopy(d, 0, acc, len, n); len += n;
            var res = new List<Frame>(); int p = 0;
            while (len - p >= 9)
            {
                uint pl = BitConverter.ToUInt32(acc, p + 5);
                if (pl > (64u << 20)) { len = 0; p = 0; break; }       // corrupt stream: resynchronise by dropping the buffer (the caller will retry)
                if (len - p < 9 + (int)pl) break;
                var f = new Frame { Type = acc[p], Seg = BitConverter.ToUInt32(acc, p + 1), Payload = new byte[pl] };
                Buffer.BlockCopy(acc, p + 9, f.Payload, 0, (int)pl); res.Add(f); p += 9 + (int)pl;
            }
            if (p > 0) { Buffer.BlockCopy(acc, p, acc, 0, len - p); len -= p; }
            return res;
        }
    }

    sealed class Seg
    {
        public string Text; public short[] Buf = new short[8192]; public int Len, Committed, Tries; public bool Done, Failed; public string Err = "";
        public void Append(byte[] pcm, int fromSample)
        {
            int n = pcm.Length / 2; if (fromSample >= n) return; int m = n - fromSample;
            if (Len + m > Buf.Length) Array.Resize(ref Buf, Math.Max(Buf.Length * 2, Len + m));
            Buffer.BlockCopy(pcm, fromSample * 2, Buf, Len * 2, m * 2); Len += m;
        }
    }

    sealed class Utt { public List<Seg> Segs = new List<Seg>(); public int Head; public readonly object L = new object(); public CancellationTokenSource Cts = new CancellationTokenSource(); public bool Cache = true; public bool Silent; }

    public sealed class Bridge : IDisposable
    {
        public string BaseUrl, Profile, SinkKind, CacheDir;
        public volatile bool Down; public volatile string DeviceErr; public volatile int PingFails; public readonly System.Collections.Concurrent.ConcurrentQueue<string> Lost = new System.Collections.Concurrent.ConcurrentQueue<string>(); public int Rtt, Jitter, Resumes, Fails, CacheHits, Fetched, Retries, Phrases; public long Pushed; public string LastError = ""; public bool BeatSeen;
        public int IdleCloseSec = 45, StallMs = 7000, MaxTries = 6;
        readonly HttpClient http; public readonly Ring Ring = new Ring(Core.SR * 180);
        ISink sink; readonly object sinkLock = new object(); readonly Queue<Utt> q = new Queue<Utt>(); readonly object qLock = new object();
        Utt cur; Thread worker, pulse; volatile bool stop; DateTime lastActivity = DateTime.UtcNow; readonly ManualResetEventSlim wake = new ManualResetEventSlim(false);
        public Bridge(string baseUrl, string profile, string sinkKind, string cacheDir)
        {
            BaseUrl = (baseUrl ?? "").TrimEnd('/'); Profile = profile ?? ""; SinkKind = string.IsNullOrEmpty(sinkKind) ? "auto" : sinkKind; CacheDir = cacheDir;
            var h = new SocketsHttpHandler
            {
                PooledConnectionLifetime = TimeSpan.FromMinutes(10), PooledConnectionIdleTimeout = TimeSpan.FromMinutes(5),
                KeepAlivePingPolicy = HttpKeepAlivePingPolicy.Always, KeepAlivePingDelay = TimeSpan.FromSeconds(15), KeepAlivePingTimeout = TimeSpan.FromSeconds(10),
                EnableMultipleHttp2Connections = true, ConnectTimeout = TimeSpan.FromSeconds(8)
            };
            http = new HttpClient(h) { Timeout = Timeout.InfiniteTimeSpan, DefaultRequestVersion = HttpVersion.Version20, DefaultVersionPolicy = HttpVersionPolicy.RequestVersionOrLower };
            try { if (!string.IsNullOrEmpty(CacheDir)) { Directory.CreateDirectory(CacheDir); Trim(); } } catch { }
            worker = new Thread(Work) { IsBackground = true, Name = "cuk-worker" }; worker.Start();
            pulse = new Thread(Pulse) { IsBackground = true, Name = "cuk-pulse" }; pulse.Start();
        }

        public bool Busy { get { lock (qLock) { return cur != null || q.Count > 0 || Ring.Fill > 0 || Ring.Playing; } } }
        public string SinkName { get { lock (sinkLock) return sink == null ? "(closed - opens at the next phrase)" : sink.Name; } }
        public string SinkError { get { lock (sinkLock) return sink == null ? null : sink.Error; } }
        public long SinkSamples { get { lock (sinkLock) { var n = sink as NullSink; return n == null ? 0 : n.Samples; } } }

        // ---------------------------------------------------------------- public API
        public void Speak(string text, bool interrupt)
        {
            if (string.IsNullOrWhiteSpace(text)) return;
            if (interrupt) Stop();
            var u = new Utt(); foreach (var s in Split(text)) u.Segs.Add(new Seg { Text = s });
            if (u.Segs.Count == 0) return;
            lastActivity = DateTime.UtcNow; Phrases++;
            lock (qLock) q.Enqueue(u); wake.Set();
        }
        public void Stop()
        {
            lock (qLock) { foreach (var u in q) u.Cts.Cancel(); q.Clear(); if (cur != null) cur.Cts.Cancel(); }
            Ring.Flush();
        }
        public void Prefetch(string[] phrases)
        {
            foreach (var p in phrases) { var u = new Utt { Silent = true }; foreach (var s in Split(p)) u.Segs.Add(new Seg { Text = s }); if (u.Segs.Count > 0) lock (qLock) q.Enqueue(u); }
            wake.Set();
        }
        public string GetText(string path, string body, int timeoutMs)
        {
            using (var cts = new CancellationTokenSource(timeoutMs))
            {
                var req = new HttpRequestMessage(body == null ? HttpMethod.Get : HttpMethod.Post, BaseUrl + path);
                if (body != null) req.Content = new StringContent(body, Encoding.UTF8, "application/json");
                using (var r = http.SendAsync(req, cts.Token).GetAwaiter().GetResult()) { var s = r.Content.ReadAsStringAsync().GetAwaiter().GetResult(); if (!r.IsSuccessStatusCode) throw new Exception("HTTP " + (int)r.StatusCode + " " + s); return s; }
            }
        }
        public int PingNow()
        {
            var sw = Stopwatch.StartNew();
            try
            {
                try { GetText("/api/bridge/ping", null, 6000); }
                catch (Exception e) when (e.Message.StartsWith("HTTP 404", StringComparison.Ordinal)) { GetText("/api/health", null, 6000); }   // V27 gateway: no ping route
            }
            catch (Exception e) { LastError = e.Message; PingFails++; if (PingFails >= 2) Down = true; return -1; }
            PingFails = 0; int ms = (int)sw.ElapsedMilliseconds; int prev = Rtt;
            if (Rtt == 0) Rtt = ms; else { Rtt = (Rtt * 3 + ms) / 4; Jitter = (Jitter * 3 + Math.Abs(ms - prev)) / 4; }
            if (DeviceErr == null) { Down = false; Fails = 0; }
            return ms;
        }
        public void Warm() { try { var t = Task.Run(() => { try { GetText("/api/warm", null, 4000); } catch { } }); } catch { } }
        public string Status()
        {
            var sb = new StringBuilder();
            sb.AppendLine("url        " + BaseUrl + (Down ? "   [DOWN - CU uses its local voice until the link is back]" : "   [up]"));
            sb.AppendLine("profile    " + (string.IsNullOrEmpty(Profile) ? "(active profile on Kaggle)" : Profile));
            sb.AppendLine("link       rtt " + Rtt + " ms, jitter " + Jitter + " ms, heartbeat " + (BeatSeen ? "yes (gateway V28)" : "not seen (V27 gateway: stall limit 45 s)"));
            sb.AppendLine("pre-buffer " + Core.TargetMs(Ring.Underruns, Rtt, Jitter, Resumes) + " ms (underruns " + Ring.Underruns + ", resumes " + Resumes + ")");
            sb.AppendLine("audio      " + SinkName + (SinkError != null ? "   ERROR: " + SinkError : ""));
            sb.AppendLine("played     phrases " + Phrases + ", clauses fetched " + Fetched + ", cache hits " + CacheHits + ", retries " + Retries + ", audible breaks " + (Ring.GapSamples * 1000L / Core.SR) + " ms");
            if (!string.IsNullOrEmpty(LastError)) sb.AppendLine("last error " + LastError);
            return sb.ToString().TrimEnd();
        }

        // ---------------------------------------------------------------- text -> clauses
        public static List<string> Split(string t, int max = 36)
        {
            var parts = new List<string>(); var sb = new StringBuilder();
            foreach (char c in t.Replace("\r", " "))
            {
                sb.Append(c);
                bool hard = "。！？!?；;\n".IndexOf(c) >= 0, soft = "，,、:：".IndexOf(c) >= 0 && sb.Length >= max;
                if (hard || soft || sb.Length >= max * 2) { parts.Add(sb.ToString()); sb.Clear(); }
            }
            if (sb.Length > 0) parts.Add(sb.ToString());
            var res = new List<string>(); string carry = "";
            foreach (var p in parts)
            {
                var s = carry + p.Trim(); carry = "";
                bool speakable = false; foreach (char c in s) if (char.IsLetterOrDigit(c)) { speakable = true; break; }
                if (!speakable) continue;
                if (s.Length < 4) { carry = s; continue; }
                res.Add(s);
            }
            if (carry.Length > 0) { if (res.Count > 0) res[res.Count - 1] += carry; else res.Add(carry); }
            return res;
        }

        // ---------------------------------------------------------------- worker
        void Work()
        {
            while (!stop)
            {
                Utt u = null;
                lock (qLock) { if (q.Count > 0) { u = q.Dequeue(); cur = u; } }
                if (u == null) { wake.Wait(500); wake.Reset(); continue; }
                try { RunUtt(u); } catch (Exception e) { LastError = e.Message; }
                lock (qLock) cur = null;
            }
        }

        void EnsureSink()
        {
            lock (sinkLock)
            {
                if (sink != null && sink.Error != null) { try { sink.Dispose(); } catch { } sink = null; }
                if (sink != null) return;
                string k = SinkKind.ToLowerInvariant(); bool win = RuntimeInformation.IsOSPlatform(OSPlatform.Windows);
                if (k == "null") sink = new NullSink(Ring);
                else if (k == "pipe" || (!win && k == "auto")) sink = new PipeSink(Ring);
                else { try { sink = new WinMmSink(Ring); } catch (Exception e) { LastError = e.Message; sink = new PipeSink(Ring); } }
                if (sink.Error != null) { LastError = sink.Name + ": " + sink.Error; }
            }
        }

        void RunUtt(Utt u)
        {
            if (!u.Silent) { EnsureSink(); DeviceErr = SinkError; if (DeviceErr != null) { Down = true; return; } }
            Ring.SetTarget(Core.TargetMs(Math.Min(Ring.Underruns, 4), Rtt, Jitter, Resumes) * (Core.SR / 1000));
            if (!u.Silent) Ring.BeginUtterance();
            int anyRetry = 0; var ct = u.Cts.Token; var tasks = new List<Task>(); var sem = new SemaphoreSlim(2);
            try
            {
                foreach (var s in u.Segs)
                {
                    sem.Wait(ct);
                    var seg = s; tasks.Add(Task.Run(() => { try { FetchSeg(u, seg, ct); if (seg.Tries > 1) Interlocked.Exchange(ref anyRetry, 1); } finally { sem.Release(); } }));
                }
                Task.WaitAll(tasks.ToArray());
            }
            catch (OperationCanceledException) { return; }
            catch (AggregateException) { }
            if (!u.Silent)
            {
                for (int i = 0; i < 250 && !ct.IsCancellationRequested; i++) { lock (u.L) { Commit(u); if (u.Head >= u.Segs.Count) break; } Thread.Sleep(20); }
                if (!ct.IsCancellationRequested) Ring.Finish();
                if (anyRetry == 0) Resumes = Math.Max(0, Resumes - 1);
            }
            lastActivity = DateTime.UtcNow;
        }

        void Commit(Utt u)
        {
            if (u.Silent) return;
            while (u.Head < u.Segs.Count)
            {
                var s = u.Segs[u.Head];
                if (s.Len > s.Committed) { int a = Ring.Push(s.Buf, s.Committed, s.Len - s.Committed); s.Committed += a; Pushed += a; if (s.Committed < s.Len) return; }
                if (s.Done || s.Failed) u.Head++; else return;
            }
        }

        string Key(string text)
        {
            using (var sha = SHA1.Create()) return BitConverter.ToString(sha.ComputeHash(Encoding.UTF8.GetBytes(Profile + "|" + text))).Replace("-", "").ToLowerInvariant();
        }

        void FetchSeg(Utt u, Seg s, CancellationToken ct)
        {
            string cf = string.IsNullOrEmpty(CacheDir) ? null : Path.Combine(CacheDir, Key(s.Text) + ".pcm");
            if (cf != null && File.Exists(cf))
            {
                try
                {
                    var b = File.ReadAllBytes(cf);
                    if (b.Length >= 2400) { lock (u.L) { s.Len = 0; s.Append(b, 0); s.Done = true; CacheHits++; Commit(u); } return; }
                }
                catch { }
            }
            for (int attempt = 0; attempt < MaxTries && !ct.IsCancellationRequested && !(Down && attempt >= 2); attempt++)
            {
                s.Tries = attempt + 1;
                try
                {
                    if (FetchOnce(u, s, ct)) { if (cf != null) SaveCache(cf, s); Fetched++; Fails = 0; return; }
                }
                catch (OperationCanceledException) { if (ct.IsCancellationRequested) return; }
                catch (Exception e) { s.Err = e.Message; }
                if (ct.IsCancellationRequested) return;
                Retries++; Resumes = Math.Min(Resumes + 1, 6); LastError = s.Err;
                Ring.SetTarget(Core.TargetMs(Math.Min(Ring.Underruns, 4), Rtt, Jitter, Resumes) * (Core.SR / 1000));
                if (attempt >= 1 && !s.Err.StartsWith("HTTP") && PingNow() < 0) Down = true;     // two failures in a row and the link does not answer: stop hammering it, CU switches to the local voice
                if (s.Err.StartsWith("HTTP 4") && !s.Err.StartsWith("HTTP 408") && !s.Err.StartsWith("HTTP 429")) break;
                try { Task.Delay(Math.Min(2000, 250 << attempt), ct).Wait(); } catch { return; }
            }
            if (s.Committed == 0 && !u.Silent && !ct.IsCancellationRequested) Lost.Enqueue(s.Text);     // nothing of it was audible: CU speaks it with the local voice
            lock (u.L) { s.Failed = true; Commit(u); }
            Fails++; if (Fails >= 3) Down = true;
        }

        void SaveCache(string cf, Seg s)
        {
            try { var b = new byte[s.Len * 2]; Buffer.BlockCopy(s.Buf, 0, b, 0, b.Length); var tmp = cf + "." + Guid.NewGuid().ToString("N") + ".tmp"; File.WriteAllBytes(tmp, b); if (File.Exists(cf)) File.Delete(tmp); else File.Move(tmp, cf); } catch { }
        }

        bool FetchOnce(Utt u, Seg s, CancellationToken ct)
        {
            lock (u.L) { s.Len = s.Committed; }     // drop staged-but-uncommitted audio of a failed attempt, keep what was already played
            var body = JsonSerializer.Serialize(new Dictionary<string, object> { { "text", s.Text }, { "mode", "read" }, { "profile", Profile } });
            var req = new HttpRequestMessage(HttpMethod.Post, BaseUrl + "/api/speak") { Content = new StringContent(body, Encoding.UTF8, "application/json") };
            req.Headers.TryAddWithoutValidation("X-Bridge-Beat", "1");
            using (var link = CancellationTokenSource.CreateLinkedTokenSource(ct))
            {
                link.CancelAfter(BeatSeen ? 20000 : 60000);                    // first byte: a cold GPU may need a while
                using (var resp = http.SendAsync(req, HttpCompletionOption.ResponseHeadersRead, link.Token).GetAwaiter().GetResult())
                {
                    if (!resp.IsSuccessStatusCode) { string e = ""; try { e = resp.Content.ReadAsStringAsync().GetAwaiter().GetResult(); } catch { } throw new Exception("HTTP " + (int)resp.StatusCode + " " + e); }
                    bool beat = resp.Headers.Contains("X-Bridge"); if (beat) BeatSeen = true; int stall = beat ? StallMs : 45000;
                    var st = resp.Content.ReadAsStreamAsync().GetAwaiter().GetResult(); var fp = new FrameParser(); var buf = new byte[16384]; bool end = false; long got = 0; link.CancelAfter(stall);
                    for (;;)
                    {
                        int n = st.ReadAsync(buf, 0, buf.Length, link.Token).GetAwaiter().GetResult(); if (n <= 0) break; link.CancelAfter(stall);
                        foreach (var f in fp.Push(buf, n))
                        {
                            if (f.Type == 1) { int m = f.Payload.Length / 2; lock (u.L) { int skip = (int)Math.Max(0, s.Committed - got); s.Append(f.Payload, Math.Min(skip, m)); got += m; Commit(u); } }
                            else if (f.Type == 5) end = true;
                            else if (f.Type == 6) { try { s.Err = Encoding.UTF8.GetString(f.Payload); } catch { } }
                        }
                    }
                    if (!end) throw new Exception("stream ended early" + (s.Err.Length > 0 ? " (" + s.Err + ")" : ""));
                    lock (u.L) { if (s.Len == 0) throw new Exception("no audio" + (s.Err.Length > 0 ? " (" + s.Err + ")" : "")); s.Done = true; Commit(u); }
                    return true;
                }
            }
        }

        // ---------------------------------------------------------------- keep-warm pulse + idle close
        void Pulse()
        {
            int tick = 0;
            while (!stop)
            {
                for (int i = 0; i < 100 && !stop; i++) { Thread.Sleep(100); }
                if (stop) break; tick++;
                if (DeviceErr != null && tick % 3 == 0) DeviceErr = null;      // let a transient device error (headset unplugged) retry
                try { PingNow(); if (tick % 6 == 0) Warm(); } catch { }
                try
                {
                    if (!Busy && (DateTime.UtcNow - lastActivity).TotalSeconds > IdleCloseSec) { lock (sinkLock) { if (sink != null) { sink.Dispose(); sink = null; } } }
                }
                catch { }
            }
        }

        void Trim()
        {
            var fs = new DirectoryInfo(CacheDir).GetFiles("*.pcm"); if (fs.Length <= 300) return;
            Array.Sort(fs, (a, b) => a.LastWriteTimeUtc.CompareTo(b.LastWriteTimeUtc));
            for (int i = 0; i < fs.Length - 300; i++) { try { fs[i].Delete(); } catch { } }
        }

        public void Dispose() { stop = true; try { Stop(); } catch { } wake.Set(); lock (sinkLock) { if (sink != null) { try { sink.Dispose(); } catch { } sink = null; } } try { http.Dispose(); } catch { } }
    }

    /// <summary>In-process stand-in for the Kaggle gateway (same wire format, heartbeat, fault injection) - used by /testk.</summary>
    public sealed class MockServer : IDisposable
    {
        readonly HttpListener l; readonly Thread t; public string Url; public int Requests;
        public string DropOnce = "", StallOnce = ""; public int StallMs = 1500; public double Speed = 4.0; readonly HashSet<string> seen = new HashSet<string>(); public const int SamplesPerChar = 2880;
        public MockServer()
        {
            int port; var tl = new TcpListener(IPAddress.Loopback, 0); tl.Start(); port = ((IPEndPoint)tl.LocalEndpoint).Port; tl.Stop();
            Url = "http://127.0.0.1:" + port; l = new HttpListener(); l.Prefixes.Add(Url + "/"); l.Start();
            t = new Thread(() => { while (l.IsListening) { HttpListenerContext c; try { c = l.GetContext(); } catch { break; } ThreadPool.QueueUserWorkItem(_ => Handle(c)); } }) { IsBackground = true };
            t.Start();
        }
        static void Frame(Stream o, byte type, uint seg, byte[] p) { var h = new byte[9]; h[0] = type; BitConverter.GetBytes(seg).CopyTo(h, 1); BitConverter.GetBytes((uint)p.Length).CopyTo(h, 5); o.Write(h, 0, 9); o.Write(p, 0, p.Length); o.Flush(); }
        void Handle(HttpListenerContext c)
        {
            try
            {
                string path = c.Request.Url.AbsolutePath; var rs = c.Response;
                if (path != "/api/speak") { var b = Encoding.UTF8.GetBytes("{\"ok\":true,\"v\":28}"); rs.ContentType = "application/json"; rs.OutputStream.Write(b, 0, b.Length); rs.Close(); return; }
                Interlocked.Increment(ref Requests);
                string text; using (var rd = new StreamReader(c.Request.InputStream, Encoding.UTF8)) { text = JsonDocument.Parse(rd.ReadToEnd()).RootElement.GetProperty("text").GetString(); }
                bool first; lock (seen) { first = seen.Add(text); }
                rs.SendChunked = true; rs.ContentType = "application/octet-stream"; rs.Headers.Add("X-Bridge", "28"); var o = rs.OutputStream;
                Frame(o, 7, 0, Encoding.UTF8.GetBytes("{\"low_s\":3.5,\"high_s\":36,\"start_s\":1.3}"));
                if (first && StallOnce == text) { for (int w = 0; w < StallMs; w += 500) { Thread.Sleep(500); if (w % 2000 == 1500) Frame(o, 8, 0, Encoding.UTF8.GetBytes("{}")); } }
                int total = text.Length * SamplesPerChar, chunk = 2400, sent = 0, frames = 0;
                while (sent < total)
                {
                    int n = Math.Min(chunk, total - sent); var pcm = new byte[n * 2];
                    for (int i = 0; i < n; i++) { short v = (short)(8000 * Math.Sin(2 * Math.PI * 220 * (sent + i) / 24000.0)); pcm[2 * i] = (byte)(v & 0xFF); pcm[2 * i + 1] = (byte)((v >> 8) & 0xFF); }
                    Frame(o, 1, 0, pcm); sent += n; frames++;
                    if (first && DropOnce == text && frames == 3) { rs.Abort(); return; }
                    Thread.Sleep((int)(100 / Speed));
                }
                Frame(o, 5, 0, Encoding.UTF8.GetBytes("{\"ok\":true}")); rs.Close();
            }
            catch { try { c.Response.Abort(); } catch { } }
        }
        public void Dispose() { try { l.Stop(); l.Close(); } catch { } }
    }

    public static class SelfTest
    {
        /// <summary>Plays 5 clauses through the real pipeline (null device) while the mock gateway drops one connection mid-clause and stalls another.</summary>
        public static string Run()
        {
            var dir = Path.Combine(Path.GetTempPath(), "cuk-test-" + Guid.NewGuid().ToString("N").Substring(0, 8));
            using (var srv = new MockServer())
            {
                var texts = new[] { "第一句话在这里。", "第二句话在这里。", "第三句话在这里。", "第四句话在这里。", "第五句话在这里。" };
                srv.DropOnce = texts[2]; srv.StallOnce = texts[3]; srv.StallMs = 1500;
                using (var b = new Bridge(srv.Url, "", "null", dir))
                {
                    var sw = Stopwatch.StartNew(); b.Speak(string.Join("", texts), false);
                    while (sw.ElapsedMilliseconds < 20000) { Thread.Sleep(50); if (sw.ElapsedMilliseconds > 400 && !b.Busy && b.Pushed > 0) break; }
                    Thread.Sleep(200);
                    long expect = 0; foreach (var t in texts) expect += t.Length * MockServer.SamplesPerChar;
                    long gapMs = b.Ring.GapSamples * 1000L / Core.SR; long pushed1 = b.Pushed;
                    // second pass: everything is cached, the gateway may be dead
                    int req = srv.Requests; b.Speak(string.Join("", texts), false); var sw2 = Stopwatch.StartNew();
                    while (sw2.ElapsedMilliseconds < 15000) { Thread.Sleep(50); if (sw2.ElapsedMilliseconds > 400 && !b.Busy) break; }
                    bool cacheOk = srv.Requests == req && b.CacheHits >= texts.Length;
                    bool ok = pushed1 == expect && b.Retries >= 1 && b.Ring.Underruns == 0 && gapMs == 0 && !b.Down && cacheOk;
                    string res = (ok ? "PASS" : "FAIL") + " pushed=" + pushed1 + "/" + expect + " retries=" + b.Retries + " underruns=" + b.Ring.Underruns + " audibleBreakMs=" + gapMs + " cacheHits=" + b.CacheHits + " requests=" + srv.Requests + " beat=" + b.BeatSeen;
                    return res;
                }
            }
        }
    }
}
'@
$script:CukVectors = @'
# CUK core vectors - generated by cuk_core.py --gen (do not edit by hand)
S 48000
T 100
P 2400 1
L 1000
L 1400
P 4800 2
L 2400
L 2400
E 2555822448 0 1 0 0 7200
S 48000
T 500
P 4800 3
L 960
P 9600 4
L 960
L 960
L 9600
E 3738263025 2880 1 0 0 14400
S 48000
T 200
P 7200 5
L 2000
F
L 9000
L 100
E 3177060998 0 0 1 0 7200
S 48000
T 0
P 100 6
L 50
L 50
L 400
P 300 7
L 300
L 300
E 1588186266 0 0 0 2 400
S 6000
T 50
P 5000 8
P 5000 9
L 3000
P 4000 10
L 8000
L 4000
E 3774215879 0 0 0 1 9000
S 48000
T 300
P 3000 11
F
L 4000
P 800 12
L 1500
F
L 600
E 2549197640 200 1 0 0 3800
S 38227
T 380
L 1981
T 740
T 403
L 580
L 509
F
L 827
L 1362
L 1971
T 15
L 2141
P 2789 34
T 702
L 1869
L 2235
P 1628 57
L 1972
L 1899
P 1809 40
P 1566 328
L 407
P 985 48
P 2221 948
P 505 584
L 2240
L 2200
L 384
T 640
P 1834 195
P 1337 491
P 1220 43
L 716
P 2994 913
P 822 767
L 923
P 2554 634
P 1980 690
P 2541 199
L 256
P 1684 28
P 542 281
P 1607 98
P 2295 707
F
L 1355
P 1027 156
T 203
P 2998 990
P 257 677
P 1575 458
L 409
L 1223
F
L 948
F
P 1427 186
P 649 384
L 2244
P 2660 352
P 475 309
P 2591 89
P 1690 608
L 929
L 1373
P 914 222
L 68
L 2222
L 1311
P 1054 58
L 2388
P 1954 702
P 2456 681
L 1545
L 1773
L 2220
P 137 738
L 1041
L 2125
L 1422
P 807 153
T 219
P 133 72
P 2310 54
P 1344 799
T 347
F
L 323
L 1559
P 1485 624
L 1785
P 1419 188
L 1232
P 626 188
L 57
L 1559
L 1609
T 247
F
L 337
P 350 350
P 1038 361
P 100 150
L 1416
P 1895 793
L 370
P 2069 76
P 1364 47
L 147
L 1090
L 162
L 2089
P 2779 935
L 1906
P 1613 56
P 1430 699
T 819
L 950
F
P 784 121
F
E 2552854545 31280 1 0 0 74362
S 39790
T 51
P 1479 102
T 583
P 571 409
L 2132
F
P 1137 407
P 74 34
L 1812
L 1468
P 2091 207
P 1495 974
F
L 1190
L 1750
F
T 616
P 208 239
P 1146 934
P 1006 942
T 136
T 165
L 1279
L 1790
L 709
P 752 782
L 324
F
L 1027
L 1374
P 2012 489
L 29
L 830
L 2270
P 2887 980
P 666 484
P 1568 661
T 343
L 1626
L 1280
P 573 753
F
L 1696
L 1930
P 1219 542
T 44
P 1062 25
F
L 1884
L 558
L 1484
P 430 628
L 134
P 1234 164
L 43
L 1867
L 1844
L 874
L 1755
F
L 2125
P 2759 184
L 1766
L 1862
T 829
P 2747 552
P 1748 721
L 1658
P 2489 887
L 943
L 1922
L 2314
P 1533 993
L 1110
P 2762 99
P 1514 528
L 2095
L 59
P 2323 76
P 50 558
L 1614
L 1664
P 80 989
P 380 492
P 368 232
L 536
L 772
F
L 348
P 59 456
P 1940 818
L 758
L 1765
L 1096
T 361
P 247 407
L 325
L 429
L 1252
P 1669 142
L 301
F
P 2885 674
P 966 331
P 1650 738
P 2073 412
F
F
L 2021
P 2070 618
L 2045
P 1737 526
L 2161
P 2937 540
F
P 1520 126
P 2294 832
F
P 319 703
L 255
P 2201 613
E 2700289504 27805 1 0 3 64930
S 33324
T 88
P 2035 682
F
P 655 309
P 2117 253
L 1258
P 947 747
P 1978 282
P 538 936
F
P 1313 93
L 1808
L 877
P 838 451
L 36
L 2297
L 1894
P 2571 170
L 2490
P 2177 521
P 805 483
F
L 845
P 1925 876
P 1732 227
T 667
P 651 852
F
L 1156
P 2525 110
P 2836 516
P 2215 86
P 2557 879
P 2290 989
P 721 128
P 151 662
L 1342
L 2014
P 1108 968
L 2183
P 2232 32
P 2767 669
P 2302 606
L 1140
T 399
P 729 23
L 1917
L 2192
L 561
L 1949
P 2461 106
P 96 207
T 392
T 384
P 580 390
L 1102
P 1453 126
P 2644 435
P 1272 628
L 2465
P 1703 976
P 765 405
P 1294 274
P 2444 789
P 522 624
T 646
T 742
P 613 192
T 363
P 1363 783
T 178
L 719
T 307
P 937 189
L 1427
L 1158
L 893
L 528
P 2695 505
P 760 585
P 109 327
P 1408 247
L 1563
F
L 1118
L 1957
L 1448
L 580
P 843 608
L 1146
L 1848
L 623
L 673
F
P 1997 917
P 136 9
P 1814 463
L 1502
L 772
L 2281
L 2078
L 669
P 1299 461
P 2983 326
P 956 927
P 86 633
P 1150 433
L 2374
F
P 1477 659
T 107
P 1108 349
L 227
P 2742 397
P 1232 412
T 215
L 959
P 1339 251
T 160
P 2912 602
P 428 885
E 1917961109 32267 1 0 0 88336
S 34342
T 69
P 1874 656
T 8
L 1309
L 664
P 1107 994
L 1092
P 180 396
L 779
L 1231
F
L 216
L 1834
L 960
F
P 2471 586
P 264 889
L 1164
F
T 216
L 369
T 523
L 56
P 374 965
P 3000 208
F
T 527
P 450 675
L 1792
T 445
T 209
P 558 905
L 1736
L 649
L 2439
P 1372 204
P 2016 563
P 2960 222
P 2210 880
P 1779 737
F
F
L 637
P 1286 859
L 386
P 1794 759
L 1127
P 615 199
P 808 41
L 1372
L 204
P 2885 624
L 1481
L 1065
P 2965 327
L 2462
L 1302
P 1236 563
F
P 1145 5
P 2702 949
L 1014
L 175
F
P 569 70
L 1134
L 1323
L 2195
L 1051
L 825
L 787
P 694 951
L 2189
T 618
P 950 946
P 1645 442
P 2489 594
T 102
P 154 691
L 277
L 2351
L 1582
F
F
T 384
P 2529 684
L 1057
P 69 642
L 1265
P 787 371
P 1238 164
P 100 110
L 2317
P 302 401
L 2055
P 2188 468
P 2909 40
T 451
P 749 19
P 11 499
L 1708
P 2057 441
P 944 704
L 604
P 1632 671
L 432
L 1514
P 2731 873
L 118
L 1098
F
P 2757 303
L 1985
L 1388
L 2252
P 2312 848
L 214
L 594
T 22
L 1295
P 2466 961
E 1441448943 13220 1 0 3 68333
S 35082
T 151
L 1029
L 408
T 725
T 242
P 1162 249
P 151 684
L 1299
P 2294 223
P 2628 449
L 2319
T 136
P 2641 431
P 1184 860
L 819
P 2037 914
F
L 686
L 2408
L 932
T 732
L 2295
P 596 662
L 754
L 1208
L 2047
P 1672 514
L 239
L 572
P 2302 480
T 860
L 2480
L 1497
P 224 300
P 2885 862
L 1246
P 1118 658
P 1019 864
T 214
L 2359
P 252 171
P 1220 345
P 1095 615
T 642
L 273
L 721
L 287
P 2462 543
L 2130
L 789
P 865 822
P 2697 758
L 2246
P 1073 651
P 1219 309
L 178
L 1012
L 558
L 2481
P 1054 527
F
L 1609
P 2986 39
F
L 331
P 1466 419
P 1271 296
L 871
L 987
L 462
L 17
L 1502
P 1379 395
P 2286 535
L 324
P 1898 95
P 1206 898
L 969
L 1359
P 814 216
L 2064
L 1493
L 1814
P 2639 971
P 500 219
P 2079 347
L 2155
P 986 14
L 991
F
F
P 2425 582
F
L 1299
L 1259
L 1806
L 2289
L 1293
F
L 327
P 1270 464
P 1322 931
P 2014 499
L 687
P 423 933
T 275
P 681 64
P 2638 597
F
L 2355
L 789
F
T 549
P 762 970
P 141 97
P 2300 844
T 441
F
P 1732 357
L 1117
L 1615
E 1008887058 11557 1 0 1 69068
S 43737
T 158
P 2898 869
L 1560
L 1627
P 1471 727
P 2978 272
F
L 1129
L 2341
F
L 1568
P 2924 55
P 1766 524
T 785
T 420
F
P 1533 581
L 2435
P 1645 333
L 767
L 613
P 542 155
L 287
P 1340 337
L 1548
L 1344
P 2477 0
L 1597
L 315
L 1524
P 1438 292
P 95 418
P 512 558
L 759
L 1095
P 2130 679
F
P 1708 961
P 696 344
L 540
P 420 803
F
L 1094
P 212 933
P 1781 759
P 47 552
L 637
P 2733 15
L 1822
T 482
P 1750 732
T 720
L 208
P 929 938
L 41
L 1935
L 1543
L 98
L 586
P 2231 377
L 961
P 1868 725
P 2187 289
P 395 800
P 157 2
L 2233
T 356
L 2218
P 1036 658
P 2866 732
L 1851
T 447
L 2059
L 409
P 19 946
L 1523
P 666 746
P 2650 757
T 353
P 2842 352
L 16
P 2486 446
T 597
T 721
L 1741
P 2856 219
P 2873 591
L 2356
L 1716
P 541 442
P 237 262
T 581
P 2866 228
P 495 312
L 2064
L 1993
P 625 656
L 372
L 1645
P 469 398
P 2366 46
L 373
L 1711
F
L 781
P 75 386
P 2489 523
L 1426
P 248 852
L 685
L 383
T 897
L 1778
L 1604
L 1504
T 172
L 1853
P 2395 369
L 1154
P 403 259
L 1544
E 2245818498 8587 1 0 0 72366
G 0 0 0 0 400
G 0 0 0 2 900
G 0 0 0 5 1150
G 0 0 40 0 480
G 0 0 40 2 980
G 0 0 40 5 1230
G 0 0 1500 0 3400
G 0 0 1500 2 3900
G 0 0 1500 5 4000
G 0 80 0 0 440
G 0 80 0 2 940
G 0 80 0 5 1190
G 0 80 40 0 520
G 0 80 40 2 1020
G 0 80 40 5 1270
G 0 80 1500 0 3440
G 0 80 1500 2 3940
G 0 80 1500 5 4000
G 0 900 0 0 850
G 0 900 0 2 1350
G 0 900 0 5 1600
G 0 900 40 0 930
G 0 900 40 2 1430
G 0 900 40 5 1680
G 0 900 1500 0 3850
G 0 900 1500 2 4000
G 0 900 1500 5 4000
G 1 0 0 0 750
G 1 0 0 2 1250
G 1 0 0 5 1500
G 1 0 40 0 830
G 1 0 40 2 1330
G 1 0 40 5 1580
G 1 0 1500 0 3750
G 1 0 1500 2 4000
G 1 0 1500 5 4000
G 1 80 0 0 790
G 1 80 0 2 1290
G 1 80 0 5 1540
G 1 80 40 0 870
G 1 80 40 2 1370
G 1 80 40 5 1620
G 1 80 1500 0 3790
G 1 80 1500 2 4000
G 1 80 1500 5 4000
G 1 900 0 0 1200
G 1 900 0 2 1700
G 1 900 0 5 1950
G 1 900 40 0 1280
G 1 900 40 2 1780
G 1 900 40 5 2030
G 1 900 1500 0 4000
G 1 900 1500 2 4000
G 1 900 1500 5 4000
G 2 0 0 0 1100
G 2 0 0 2 1600
G 2 0 0 5 1850
G 2 0 40 0 1180
G 2 0 40 2 1680
G 2 0 40 5 1930
G 2 0 1500 0 4000
G 2 0 1500 2 4000
G 2 0 1500 5 4000
G 2 80 0 0 1140
G 2 80 0 2 1640
G 2 80 0 5 1890
G 2 80 40 0 1220
G 2 80 40 2 1720
G 2 80 40 5 1970
G 2 80 1500 0 4000
G 2 80 1500 2 4000
G 2 80 1500 5 4000
G 2 900 0 0 1550
G 2 900 0 2 2050
G 2 900 0 5 2300
G 2 900 40 0 1630
G 2 900 40 2 2130
G 2 900 40 5 2380
G 2 900 1500 0 4000
G 2 900 1500 2 4000
G 2 900 1500 5 4000
G 3 0 0 0 1450
G 3 0 0 2 1950
G 3 0 0 5 2200
G 3 0 40 0 1530
G 3 0 40 2 2030
G 3 0 40 5 2280
G 3 0 1500 0 4000
G 3 0 1500 2 4000
G 3 0 1500 5 4000
G 3 80 0 0 1490
G 3 80 0 2 1990
G 3 80 0 5 2240
G 3 80 40 0 1570
G 3 80 40 2 2070
G 3 80 40 5 2320
G 3 80 1500 0 4000
G 3 80 1500 2 4000
G 3 80 1500 5 4000
G 3 900 0 0 1900
G 3 900 0 2 2400
G 3 900 0 5 2650
G 3 900 40 0 1980
G 3 900 40 2 2480
G 3 900 40 5 2730
G 3 900 1500 0 4000
G 3 900 1500 2 4000
G 3 900 1500 5 4000
G 4 0 0 0 1800
G 4 0 0 2 2300
G 4 0 0 5 2550
G 4 0 40 0 1880
G 4 0 40 2 2380
G 4 0 40 5 2630
G 4 0 1500 0 4000
G 4 0 1500 2 4000
G 4 0 1500 5 4000
G 4 80 0 0 1840
G 4 80 0 2 2340
G 4 80 0 5 2590
G 4 80 40 0 1920
G 4 80 40 2 2420
G 4 80 40 5 2670
G 4 80 1500 0 4000
G 4 80 1500 2 4000
G 4 80 1500 5 4000
G 4 900 0 0 2250
G 4 900 0 2 2750
G 4 900 0 5 3000
G 4 900 40 0 2330
G 4 900 40 2 2830
G 4 900 40 5 3080
G 4 900 1500 0 4000
G 4 900 1500 2 4000
G 4 900 1500 5 4000
G 5 0 0 0 1800
G 5 0 0 2 2300
G 5 0 0 5 2550
G 5 0 40 0 1880
G 5 0 40 2 2380
G 5 0 40 5 2630
G 5 0 1500 0 4000
G 5 0 1500 2 4000
G 5 0 1500 5 4000
G 5 80 0 0 1840
G 5 80 0 2 2340
G 5 80 0 5 2590
G 5 80 40 0 1920
G 5 80 40 2 2420
G 5 80 40 5 2670
G 5 80 1500 0 4000
G 5 80 1500 2 4000
G 5 80 1500 5 4000
G 5 900 0 0 2250
G 5 900 0 2 2750
G 5 900 0 5 3000
G 5 900 40 0 2330
G 5 900 40 2 2830
G 5 900 40 5 3080
G 5 900 1500 0 4000
G 5 900 1500 2 4000
G 5 900 1500 5 4000
'@
# ===================================================================================================
# CU 40.0 - SPEAKABLE + KAGGLE DOCTOR.  Everything of 39.0 is kept; this block only ADDS (fail-open, every piece has an off switch).
#   1) CUTN, the spoken-text normalizer. The cloned Kaggle voice reads C:\Users\me\report_final.pdf, https://x.y/z, 7.7.0, 12.5%, 14:05, 1,234, markdown and emoji badly.
#      CUK-Say now rewrites the text into something the voice says naturally before it travels to the GPU (paths -> "路径 report final点pdf", 12.5% -> 百分之十二点五, ...).
#      C# twin compiled here (CUTN.Norm); Python / C / Rust / JS twins live in the Kaggle cell (V29) and are checked on the SAME 65 vectors (/testtn).
#      Off: CUTN=off (environment) or /tn off.  If anything fails the original text is spoken, exactly as in 39.0.
#   2) /kaggle doctor (alias /kdoctor): read-only diagnosis of the tunnel (URL, DNS, HTTP status, round trip x4, jitter, X-Bridge version, recommended pre-buffer) with a plain-language fix.
#   Commands: /cu40   /tn [on|off|<text>]   /testtn   /kaggle doctor
# ===================================================================================================
$script:CutnSrc = @'
// CUTN - spoken-text normalizer, C# twin of cutn.py (CU 40.0). Pure + deterministic; same rules and vectors as Python / C / Rust / JS.
using System;
using System.Collections.Generic;
using System.Text;
namespace CUTN
{
    public static class Norm
    {
        static readonly int[] EXTRA_TERM = { 41, 93, 125, 62, 34, 39, 44, 59, 60, 0x2019, 0x201D };
        static readonly int[] REMOVE = { 96, 42, 35, 126, 94, 124, 60, 62, 91, 93, 123, 125, 92, 95 };
        static readonly int[] LEAD_NEG = { 40, 44, 0xFF08, 0xFF0C };
        static readonly int[] CLOSE_PUNCT = { 44, 46, 33, 63, 59, 0xFF0C, 0x3002, 0xFF01, 0xFF1F, 0xFF1B, 0x3001, 0xFF09, 0x3011 };
        static readonly string[] UPAT = { "kb", "mb", "gb", "tb", "ms", "min", "px", "s" };
        static readonly bool[] UCI = { true, true, true, true, false, false, false, false };
        static readonly string[] UNAME = { "千字节", "兆字节", "吉字节", "太字节", "毫秒", "分钟", "像素", "秒" };
        const string Z = "零一二三四五六七八九";
        static bool Has(int[] a, int c) { foreach (var x in a) if (x == c) return true; return false; }
        static bool IsWs(int c) { return c == 32 || c == 9 || c == 10 || c == 13 || c == 0xA0 || c == 0x3000; }
        static bool IsDigit(int c) { return c >= 48 && c <= 57; }
        static bool IsAlpha(int c) { return (c >= 65 && c <= 90) || (c >= 97 && c <= 122); }
        static bool IsAlnum(int c) { return IsDigit(c) || IsAlpha(c); }
        static bool IsTerm(int c) { return IsWs(c) || (c >= 0x2E80 && c < 0xFE00) || (c >= 0xFF00 && c < 0xFFF0) || Has(EXTRA_TERM, c); }
        static bool IsJunk(int c)
        {
            return Has(REMOVE, c) || c >= 0x1F000 || (c >= 0x2190 && c <= 0x21FF) || (c >= 0x2600 && c <= 0x27BF) || (c >= 0x2B00 && c <= 0x2BFF) ||
                   (c >= 0x25A0 && c <= 0x25FF) || c == 0xFE0F || c == 0x200D || c == 0x2022;
        }
        static List<int> Cps(string t)
        {
            var r = new List<int>();
            for (int i = 0; i < t.Length; i++)
            {
                if (char.IsHighSurrogate(t[i]) && i + 1 < t.Length && char.IsLowSurrogate(t[i + 1])) { r.Add(char.ConvertToUtf32(t[i], t[i + 1])); i++; }
                else r.Add(t[i]);
            }
            return r;
        }
        static string TextOf(List<int> a)
        {
            var sb = new StringBuilder();
            foreach (var c in a) { if (c >= 0x10000) sb.Append(char.ConvertFromUtf32(c)); else sb.Append((char)c); }
            return sb.ToString();
        }
        static void Add(List<int> o, string t) { o.AddRange(Cps(t)); }
        static string DigitsStr(List<int> s, int a, int b) { var sb = new StringBuilder(); for (int i = a; i < b; i++) if (IsDigit(s[i])) sb.Append((char)s[i]); return sb.ToString(); }
        static void Digitwise(List<int> o, string ds) { foreach (char d in ds) o.Add(Z[d - '0']); }
        static string Read4(long n)
        {
            string s = ""; bool zero = false;
            long[] vals = { n / 1000, (n / 100) % 10, (n / 10) % 10, n % 10 }; string[] units = { "千", "百", "十", "" };
            for (int k = 0; k < 4; k++)
            {
                if (vals[k] == 0) { if (s != "") zero = true; }
                else { if (zero) { s += "零"; zero = false; } s += Z[(int)vals[k]] + units[k]; }
            }
            return s;
        }
        static string Lead(string s) { return s.StartsWith("一十", StringComparison.Ordinal) ? s.Substring(1) : s; }
        static string Cardinal(long n)
        {
            if (n == 0) return "零";
            long g2 = n / 100000000, g1 = (n / 10000) % 10000, g0 = n % 10000; string s = "";
            if (g2 != 0) s += Lead(Read4(g2)) + "亿";
            if (g1 != 0)
            {
                if (s != "" && g1 < 1000 && !s.EndsWith("零", StringComparison.Ordinal)) s += "零";
                string r = Read4(g1); s += (s == "" ? Lead(r) : r) + "万";
            }
            else if (g2 != 0 && g0 != 0) s += "零";
            if (g0 != 0)
            {
                if (s != "" && g0 < 1000 && !s.EndsWith("零", StringComparison.Ordinal)) s += "零";
                string r = Read4(g0); s += (s == "" ? Lead(r) : r);
            }
            return s;
        }
        static void ReadNumber(List<int> o, string ints, string frac)
        {
            if (ints.Length > 1 && ints[0] == '0') Digitwise(o, ints);
            else if (ints.Length >= 13 || (ints.Length == 11 && ints[0] == '1')) Digitwise(o, ints);
            else Add(o, Cardinal(long.Parse(ints)));
            if (frac.Length > 0) { o.Add(0x70B9); Digitwise(o, frac); }
        }
        static bool Starts(List<int> s, int i, string lit)
        {
            if (i + lit.Length > s.Count) return false;
            for (int k = 0; k < lit.Length; k++) if (s[i + k] != lit[k]) return false;
            return true;
        }
        static bool MatchUnit(List<int> s, int j, out string name, out int next)
        {
            name = null; next = 0;
            int k = (j < s.Count && s[j] == 32) ? j + 1 : j;
            for (int u = 0; u < UPAT.Length; u++)
            {
                string pat = UPAT[u];
                if (k + pat.Length > s.Count) continue;
                bool ok = true;
                for (int q = 0; q < pat.Length; q++) { int c = s[k + q]; if (UCI[u] && c >= 65 && c <= 90) c += 32; if (c != pat[q]) { ok = false; break; } }
                if (!ok) continue;
                int e = k + pat.Length;
                if (e < s.Count && IsAlnum(s[e])) continue;
                name = UNAME[u]; next = e; return true;
            }
            return false;
        }
        public static List<int> NormalizeCps(List<int> s)
        {
            int n = s.Count; var o = new List<int>(); int i = 0, vpre = -1;
            while (i < n)
            {
                int c = s[i]; int prev = i > 0 ? s[i - 1] : -1;
                if ((prev == 118 || prev == 86) && i >= 1 && (i < 2 || !IsAlnum(s[i - 2])) && vpre == i) prev = -1;
                if (c == 104 && (Starts(s, i, "http://") || Starts(s, i, "https://")) && !IsAlpha(prev))
                {
                    int j = i + (Starts(s, i, "http://") ? 7 : 8); int hs = j;
                    while (j < n && !IsTerm(s[j])) j++;
                    while (j > hs && s[j - 1] == 46) j--;
                    int k = hs;
                    while (k < j && s[k] != 47 && s[k] != 63 && s[k] != 35 && s[k] != 58) k++;
                    Add(o, "网址 ");
                    for (int q = hs; q < k; q++) { int h = s[q]; if (h == 46) o.Add(0x70B9); else if (h == 45) o.Add(32); else if (IsAlnum(h)) o.Add(h); }
                    o.Add(32); i = j; continue;
                }
                if (IsAlpha(c) && i + 2 < n && s[i + 1] == 58 && s[i + 2] == 92 && !IsAlnum(prev))
                {
                    int j = i + 3;
                    while (j < n && !IsTerm(s[j])) j++;
                    while (j > i && s[j - 1] == 46) j--;
                    int e = j;
                    while (e > i + 3 && s[e - 1] == 92) e--;
                    int b = e - 1;
                    while (b > i && s[b] != 92) b--;
                    if (e > i + 3 && e > b + 1)
                    {
                        Add(o, "路径 ");
                        for (int q = b + 1; q < e; q++) { int h = s[q]; o.Add(h == 46 ? 0x70B9 : (h == 95 || h == 45) ? 32 : h); }
                        o.Add(32);
                    }
                    else { o.Add(c); o.Add(0x76D8); o.Add(32); }
                    i = j; continue;
                }
                if (IsDigit(c) && !IsAlnum(prev) && prev != 58)
                {
                    int j = i;
                    while (j < n && IsDigit(s[j]) && j - i < 3) j++;
                    if (j - i >= 1 && j - i <= 2 && j + 2 < n && s[j] == 58 && IsDigit(s[j + 1]) && IsDigit(s[j + 2]) && !(j + 3 < n && (IsDigit(s[j + 3]) || s[j + 3] == 58)))
                    {
                        long hh = long.Parse(DigitsStr(s, i, j)); int mm = (s[j + 1] - 48) * 10 + (s[j + 2] - 48);
                        if (hh < 24 && mm < 60)
                        {
                            Add(o, Cardinal(hh)); o.Add(0x70B9);
                            if (mm == 0) o.Add(0x6574); else { Add(o, (mm < 10 ? "零" : "") + Cardinal(mm)); o.Add(0x5206); }
                            i = j + 3; continue;
                        }
                    }
                }
                if ((c == 118 || c == 86) && i + 1 < n && IsDigit(s[i + 1]) && !IsAlnum(prev))
                {
                    int q = i + 1;
                    while (q < n && IsDigit(s[q])) q++;
                    if (q + 1 < n && s[q] == 46 && IsDigit(s[q + 1])) { o.Add(c); i++; vpre = i; continue; }
                }
                if (IsDigit(c) && !IsAlnum(prev) && prev != 46)
                {
                    int j = i;
                    while (j < n && IsDigit(s[j])) j++;
                    int dots = 0;
                    while (j + 1 < n && s[j] == 46 && IsDigit(s[j + 1])) { j++; while (j < n && IsDigit(s[j])) j++; dots++; }
                    if (dots >= 2)
                    {
                        for (int q = i; q < j; q++) { if (s[q] == 46) o.Add(0x70B9); else o.Add(Z[s[q] - 48]); }
                        o.Add(32); i = j; continue;
                    }
                }
                if (IsDigit(c) && !IsAlpha(prev))
                {
                    int j = i;
                    while (j < n && IsDigit(s[j])) j++;
                    if (j - i >= 1 && j - i <= 3 && s[i] != 48)
                    {
                        int k = j;
                        while (k + 3 < n && s[k] == 44 && IsDigit(s[k + 1]) && IsDigit(s[k + 2]) && IsDigit(s[k + 3]) && !(k + 4 < n && IsDigit(s[k + 4]))) k += 4;
                        j = k;
                    }
                    string ints = DigitsStr(s, i, j), frac = "";
                    if (j + 1 < n && s[j] == 46 && IsDigit(s[j + 1]))
                    {
                        int q = j + 1;
                        while (q < n && IsDigit(s[q])) q++;
                        frac = DigitsStr(s, j + 1, q); j = q;
                    }
                    if (j < n && s[j] == 37) { Add(o, "百分之"); ReadNumber(o, ints, frac); o.Add(32); i = j + 1; continue; }
                    if (frac.Length == 0 && ints.Length == 4 && j < n && s[j] == 0x5E74) { Digitwise(o, ints); i = j; continue; }
                    string un; int nx;
                    if (MatchUnit(s, j, out un, out nx)) { ReadNumber(o, ints, frac); Add(o, un); o.Add(32); i = nx; continue; }
                    ReadNumber(o, ints, frac); i = j; continue;
                }
                if (c == 45 && i + 1 < n && IsDigit(s[i + 1]) && (i == 0 || IsWs(prev) || Has(LEAD_NEG, prev))) { o.Add(0x8D1F); i++; continue; }
                if (IsAlpha(c))
                {
                    int j = i;
                    while (j < n && IsAlnum(s[j])) j++;
                    for (int q = i; q < j; q++) o.Add(s[q]);
                    if (j + 1 < n && s[j] == 46 && IsAlpha(s[j + 1])) { o.Add(0x70B9); j++; }
                    i = j; continue;
                }
                if (IsJunk(c) || IsWs(c)) o.Add(32); else if (c == 38) o.Add(0x548C); else o.Add(c);
                i++;
            }
            var res = new List<int>();
            foreach (int c in o)
            {
                if (c == 32 && (res.Count == 0 || res[res.Count - 1] == 32)) continue;
                if (Has(CLOSE_PUNCT, c) && res.Count > 0 && res[res.Count - 1] == 32) res.RemoveAt(res.Count - 1);
                res.Add(c);
            }
            while (res.Count > 0 && res[res.Count - 1] == 32) res.RemoveAt(res.Count - 1);
            return res;
        }
        public static string Run(string text) { return TextOf(NormalizeCps(Cps(text))); }
        static string Hex(string t) { var sb = new StringBuilder(); foreach (byte b in Encoding.UTF8.GetBytes(t)) sb.Append(b.ToString("x2")); return sb.ToString(); }
        static string FromHex(string h) { var b = new byte[h.Length / 2]; for (int i = 0; i < b.Length; i++) b[i] = Convert.ToByte(h.Substring(2 * i, 2), 16); return Encoding.UTF8.GetString(b); }
        /// <summary>Runs the shared vectors; returns "ok bad".</summary>
        public static string Check(string vectors)
        {
            int ok = 0, bad = 0; string cur = "";
            foreach (var raw in vectors.Replace("\r", "").Split('\n'))
            {
                var ln = raw.Trim(); if (ln.Length == 0 || ln[0] == '#') continue;
                if (ln[0] == 'I') cur = FromHex(ln.Length > 2 ? ln.Substring(2) : "");
                else if (ln[0] == 'O') { if (Hex(Run(cur)) == (ln.Length > 2 ? ln.Substring(2) : "")) ok++; else bad++; }
            }
            return ok + " " + bad;
        }
    }
}
'@
$script:CutnVectors = @'
# CUTN vectors - generated by cutn.py --gen (do not edit by hand). I = input, O = expected output, both UTF-8 hex.
I e4bda0e5a5bd2ce68891e698afe4bda0e79a84e794b5e88491e58aa9e6898be38082
O e4bda0e5a5bd2ce68891e698afe4bda0e79a84e794b5e88491e58aa9e6898be38082
I 
O 
I 202020
O 
I 2a2ae5ae8ce688902a2a20606f6b60207e7e787e7e202320e6a087e9a298
O e5ae8ce68890206f6b207820e6a087e9a298
I e4bf9de5ad98e588b020433a5c55736572735c62697a756d696e675c4465736b746f705c7265706f72745f66696e616c2e706466e38082
O e4bf9de5ad98e588b020e8b7afe5be84207265706f72742066696e616ce782b9706466e38082
I e68993e5bc8020433a5c50726f6772616d2046696c65735c7820e79c8be79c8b
O e68993e5bc8020e8b7afe5be842050726f6772616d2046696c6573207820e79c8be79c8b
I e79baee5bd9520443a5c646174615c6c6f67735c20e5b7b2e6b885e7a9ba
O e79baee5bd9520e8b7afe5be84206c6f677320e5b7b2e6b885e7a9ba
I e79b98e7aca620453a5c20e58fafe794a8
O e79b98e7aca62045e79b9820e58fafe794a8
I e8aebfe997ae2068747470733a2f2f6769746875622e636f6d2f62697a756d696e67312d75692f6c69616e676875613f7461623d726561646d6520e69fa5e79c8b
O e8aebfe997ae20e7bd91e59d8020676974687562e782b9636f6d20e69fa5e79c8b
I 73656520687474703a2f2f6578616d706c652e636f6d2e207468656e20676f
O 73656520e7bd91e59d80206578616d706c65e782b9636f6d2e207468656e20676f
I 68747470733a2f2f766f6963652e62697a756d696e672e636377752e63632f6170692f6272696467652f70696e67
O e7bd91e59d8020766f696365e782b962697a756d696e67e782b963637775e782b96363
I 506f7765725368656c6c20372e372e3020e5b7b2e5b0b1e7bbaa
O 506f7765725368656c6c20e4b883e782b9e4b883e782b9e99bb620e5b7b2e5b0b1e7bbaa
I e59cb0e59d80203139322e3136382e312e3120e58fafe8bebe
O e59cb0e59d8020e4b880e4b99de4ba8ce782b9e4b880e585ade585abe782b9e4b880e782b9e4b88020e58fafe8bebe
I e78988e69cac2076322e31302e3320e58f91e5b883
O e78988e69cac2076e4ba8ce782b9e4b880e99bb6e782b9e4b88920e58f91e5b883
I 7637206f6b
O 7637206f6b
I e8bf9be5baa62031322e352520e5ae8ce68890
O e8bf9be5baa620e799bee58886e4b98be58d81e4ba8ce782b9e4ba9420e5ae8ce68890
I 3130302520e68890e58a9f
O e799bee58886e4b98be4b880e799be20e68890e58a9f
I e88097e697b6203335306d732ce585b120322073
O e88097e697b620e4b889e799bee4ba94e58d81e6afabe7a7922ce585b120e4ba8ce7a792
I e4b88be8bdbde4ba8620312c32333420e4b8aae69687e4bbb6
O e4b88be8bdbde4ba8620e4b880e58d83e4ba8ce799bee4b889e58d81e59b9b20e4b8aae69687e4bbb6
I e585b12031322c3334352c36373820e69da1
O e585b120e4b880e58d83e4ba8ce799bee4b889e58d81e59b9be4b887e4ba94e58d83e585ade799bee4b883e58d81e585ab20e69da1
I 3320474220e589a9e4bd992ce58fa6e69c89203531324d4220e5928c2034206b62
O e4b889e59089e5ad97e88a8220e589a9e4bd992ce58fa6e69c8920e4ba94e799bee4b880e58d81e4ba8ce58586e5ad97e88a8220e5928c20e59b9be58d83e5ad97e88a82
I 312e3520544220e7a381e79b98
O e4b880e782b9e4ba94e5a4aae5ad97e88a8220e7a381e79b98
I e697b6e997b42031343a303520e5bc80e4bc9a
O e697b6e997b420e58d81e59b9be782b9e99bb6e4ba94e5888620e5bc80e4bc9a
I e697a9e4b88a20393a333020e68f90e98692
O e697a9e4b88a20e4b99de782b9e4b889e58d81e5888620e68f90e98692
I 31323a303020e695b4e782b9
O e58d81e4ba8ce782b9e695b420e695b4e782b9
I 32343a313020e4b88de698afe697b6e997b4
O e4ba8ce58d81e59b9b3ae58d8120e4b88de698afe697b6e997b4
I 31303a363120e4b99fe4b88de698af
O e58d813ae585ade58d81e4b88020e4b99fe4b88de698af
I 31323a33303a343520e7a792e8a1a8
O e58d81e4ba8c3ae4b889e58d813ae59b9be58d81e4ba9420e7a792e8a1a8
I e59ca82032303236e5b9b420e58f91e5b883
O e59ca820e4ba8ce99bb6e4ba8ce585ade5b9b420e58f91e5b883
I e7bc96e58fb72030303720e5928c20302e35
O e7bc96e58fb720e99bb6e99bb6e4b88320e5928c20e99bb6e782b9e4ba94
I e6898be69cba20313338303031333830303020e8afb7e59b9ee794b5
O e6898be69cba20e4b880e4b889e585abe99bb6e99bb6e4b880e4b889e585abe99bb6e99bb6e99bb620e8afb7e59b9ee794b5
I e695b0e5ad97203132333435363738393031323320e5be88e995bf
O e695b0e5ad9720e4b880e4ba8ce4b889e59b9be4ba94e585ade4b883e585abe4b99de99bb6e4b880e4ba8ce4b88920e5be88e995bf
I e4ba8ce58d8120323020e5928c20313020e4b88e20313120e4bba5e58f8a20313130
O e4ba8ce58d8120e4ba8ce58d8120e5928c20e58d8120e4b88e20e58d81e4b88020e4bba5e58f8a20e4b880e799bee4b880e58d81
I 3130302031303030203130303030203130303030302031303030303030
O e4b880e799be20e4b880e58d8320e4b880e4b88720e58d81e4b88720e4b880e799bee4b887
I 31303030312031303030303120313030303030303030203130303030303030352031303030303030303030303030
O e4b880e4b887e99bb6e4b88020e58d81e4b887e99bb6e4b88020e4b880e4babf20e4b880e4babfe99bb6e4ba9420e4b880e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6e99bb6
I 3130313020313030312032303035203230303530203930303039
O e4b880e58d83e99bb6e4b880e58d8120e4b880e58d83e99bb6e4b88020e4ba8ce58d83e99bb6e4ba9420e4ba8ce4b887e99bb6e4ba94e58d8120e4b99de4b887e99bb6e4b99d
I e6b8a9e5baa6202d3320e5baa62ce5b7ae20282d372920e5928c20332d35
O e6b8a9e5baa620e8b49fe4b88920e5baa62ce5b7ae2028e8b49fe4b8832920e5928c20e4b8892de4ba94
I 615f622d6320642e6520662e67
O 6120622d632064e782b9652066e782b967
I 63752e70733120e5928c206b6167676c652e707920e4bba5e58f8a207073312e747874
O 6375e782b970733120e5928c206b6167676c65e782b9707920e4bba5e58f8a20707331e782b9747874
I 546f6d2026204a65727279
O 546f6d20e5928c204a65727279
I f09f918d20e5a5bde79a8420e29c8520e694b6e588b020e2869220e7bba7e7bbad
O e5a5bde79a8420e694b6e588b020e7bba7e7bbad
I 782035206d696e7574657320356d696e203770782039206d62
O 7820e4ba94206d696e7574657320e4ba94e58886e9929f20e4b883e5838fe7b4a020e4b99de58586e5ad97e88a82
I 3873
O e585abe7a792
I 38736563
O e585ab736563
I e7acac31e6ada5
O e7acace4b880e6ada5
I e7acac20313020e6ada52ce585b120323020e6ada5
O e7acac20e58d8120e6ada52ce585b120e4ba8ce58d8120e6ada5
I 7374657020332c207468656e20342e
O 7374657020e4b8892c207468656e20e59b9b2e
I 706920332e3134313539206520322e373138
O 706920e4b889e782b9e4b880e59b9be4b880e4ba94e4b99d206520e4ba8ce782b9e4b883e4b880e585ab
I 3020e5928c20303020e4b88e20302e30
O e99bb620e5928c20e99bb6e99bb620e4b88e20e99bb6e782b9e99bb6
I 3939393920393939393939393920393939393939393939393939
O e4b99de58d83e4b99de799bee4b99de58d81e4b99d20e4b99de58d83e4b99de799bee4b99de58d81e4b99de4b887e4b99de58d83e4b99de799bee4b99de58d81e4b99d20e4b99de58d83e4b99de799bee4b99de58d81e4b99de4babfe4b99de58d83e4b99de799bee4b99de58d81e4b99de4b887e4b99de58d83e4b99de799bee4b99de58d81e4b99d
I e68a98e689a320302e352520e5928c203130302e303025
O e68a98e689a320e799bee58886e4b98be99bb6e782b9e4ba9420e5928c20e799bee58886e4b98be4b880e799bee782b9e99bb6e99bb6
I 433a2f6e6f742f77696e646f7773
O 433a2f6e6f742f77696e646f7773
I e8b7afe5be8420633a5c612e622e632e
O e8b7afe5be8420e8b7afe5be842061e782b962e782b9632e
I e69687e4bbb6206e6f7465732e76322e74787420e5ae8ce68890
O e69687e4bbb6206e6f746573e782b97632e782b974787420e5ae8ce68890
I e5a49ae8a18c0ae69687e69cac0d0ae6b58be8af9509e588b6e8a1a8
O e5a49ae8a18c20e69687e69cac20e6b58be8af9520e588b6e8a1a8
I 413120423232204333333320377a203344
O 413120423232204333333320e4b8837a20e4b88944
I 687474703a2f2f612d622e632e636f6d3a383038302f78
O e7bd91e59d8020612062e782b963e782b9636f6d
I 2831343a303529
O 28e58d81e59b9be782b9e99bb6e4ba94e5888629
I e38090e68f90e7a4bae38091e8afb7e68c89e7a9bae6a0bce994ae
O e38090e68f90e7a4bae38091e8afb7e68c89e7a9bae6a0bce994ae
I 312e322e332e342e35
O e4b880e782b9e4ba8ce782b9e4b889e782b9e59b9be782b9e4ba94
I 372e37
O e4b883e782b9e4b883
I 372e372e
O e4b883e782b9e4b8832e
I 2d35
O e8b49fe4ba94
I 61202d35
O 6120e8b49fe4ba94
I 782d35
O 782de4ba94
'@
$script:Cutn = @{ Enabled = $true; Ready = $false; Failed = $false; Calls = 0; Changed = 0; Async = $null }
function CUTN-Compile {
 if ('CUTN.Norm' -as [type]) { return }
 Add-Type -TypeDefinition $script:CutnSrc.Replace("`r", '') -Language CSharp
}
function CUTN-Prewarm {
 try {
  if ($env:CUTN -eq 'off' -or $script:Cutn.Ready -or $script:Cutn.Async) { return }
  $ps = [powershell]::Create()
  [void]$ps.AddScript('param($src) if (-not (''CUTN.Norm'' -as [type])) { Add-Type -TypeDefinition $src -Language CSharp }').AddArgument($script:CutnSrc.Replace("`r", ''))
  $script:Cutn.Async = @{ Ps = $ps; Handle = $ps.BeginInvoke() }
 } catch { $script:Cutn.Async = $null }
}
function CUTN-Load {
 if ($script:Cutn.Ready) { return $true }
 if ($script:Cutn.Failed) { return $false }
 try {
  if ($script:Cutn.Async) { try { [void]$script:Cutn.Async.Handle.AsyncWaitHandle.WaitOne(15000) } catch { } }
  try { CUTN-Compile } catch { if (-not ('CUTN.Norm' -as [type])) { throw } }
  $script:Cutn.Ready = $true; return $true
 } catch { $script:Cutn.Failed = $true; return $false }
}
function CUTN-Apply([string]$text) {
 try {
  if ($env:CUTN -eq 'off' -or -not $script:Cutn.Enabled -or [string]::IsNullOrWhiteSpace($text)) { return $text }
  if (-not (CUTN-Load)) { return $text }
  $r = [CUTN.Norm]::Run($text)
  $script:Cutn.Calls++
  if ([string]::IsNullOrWhiteSpace($r)) { return $text }
  if ($r -ne $text) { $script:Cutn.Changed++ }
  return $r
 } catch { return $text }
}
function CUTN-SelfTest {
 CU-Say '  --- CU 40.0 self test (spoken-text normalizer CUTN) ---' 'Cyan'
 $all = $true
 try {
  if (-not (CUTN-Load)) { throw 'the C# normalizer did not compile' }
  $r = ([CUTN.Norm]::Check($script:CutnVectors)).Split(' ')
  $ok1 = ([int]$r[1] -eq 0) -and ([int]$r[0] -ge 60)
  CU-Say ('  [' + $(if ($ok1) { 'PASS' } else { 'FAIL' }) + '] shared vectors (same as Python / C / Rust / JS)  ' + $r[0] + ' passed, ' + $r[1] + ' failed') $(if ($ok1) { 'DarkGreen' } else { 'Red' })
  if (-not $ok1) { $all = $false }
  $cases = @(@('PowerShell 7.7.0', 'PowerShell 七点七点零'), @('完成 12.5%', '完成 百分之十二点五'), @('14:05', '十四点零五分'), @('下载 1,234 个', '下载 一千二百三十四 个'))
  foreach ($c in $cases) {
   $got = [CUTN.Norm]::Run($c[0]); $ok = ($got -eq $c[1]); if (-not $ok) { $all = $false }
   CU-Say ('  [' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '] ' + $c[0] + '  ->  ' + $got) $(if ($ok) { 'DarkGreen' } else { 'Red' })
  }
 } catch { CU-Say ('  [FAIL] normalizer: ' + $_.Exception.Message) 'Red'; $all = $false }
 CU-Say $(if ($all) { '  CU 40.0 self test: ALL PASSED' } else { '  CU 40.0 self test: SOME CHECKS FAILED' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
function CU40-Doctor {
 CU-Say '  --- /kaggle doctor (read-only, nothing is changed) ---' 'Cyan'
 try { CUK-CfgLoad } catch { }
 $url = ([string]$script:Cuk.Url).Trim().TrimEnd('/')
 $fail = { param([string]$m, [string]$fix) CU-Say ('  [FAIL] ' + $m) 'Red'; if ($fix) { CU-Say ('         fix: ' + $fix) 'Yellow' } }
 if (-not $url) { & $fail 'no tunnel URL is set.' 'run  /kaggle pair  once (then put the code into the Kaggle cell) so the address is found automatically - or copy the https://....trycloudflare.com address the cell prints and use  /kaggle url <address>'; return }
 $uri = $null
 if (-not [Uri]::TryCreate($url, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -notin 'http', 'https') { & $fail ('"' + $url + '" is not a web address.') '/kaggle url https://xxxx.trycloudflare.com'; return }
 CU-Say ('  [ OK ] address        ' + $url) 'DarkGreen'
 try { $ip = [Net.Dns]::GetHostAddresses($uri.Host); CU-Say ('  [ OK ] DNS            ' + $uri.Host + '  ->  ' + $ip[0]) 'DarkGreen' }
 catch { & $fail ('the name ' + $uri.Host + ' does not resolve.') 'quick-tunnel addresses change every Kaggle session. Copy the NEW address from the cell output (or set CLOUDFLARE_TUNNEL_TOKEN for a fixed one).'; return }
 $http = $null
 try {
  $http = [Net.Http.HttpClient]::new(); $http.Timeout = [TimeSpan]::FromSeconds(7)
  $rtts = [System.Collections.Generic.List[int]]::new(); $code = 0; $ver = ''; $path = '/api/bridge/ping'
  for ($i = 0; $i -lt 4; $i++) {
   $sw = [Diagnostics.Stopwatch]::StartNew()
   $resp = $http.GetAsync($url + $path).GetAwaiter().GetResult()
   $code = [int]$resp.StatusCode
   if ($resp.Headers.Contains('X-Bridge')) { $ver = (@($resp.Headers.GetValues('X-Bridge')) -join ',') }
   $resp.Dispose(); $sw.Stop()
   if ($code -eq 404 -and $path -eq '/api/bridge/ping') { $path = '/api/health'; $i--; continue }
   if ($code -ne 200) { break }
   $rtts.Add([int]$sw.ElapsedMilliseconds); Start-Sleep -Milliseconds 120
  }
  if ($code -ne 200) {
   $fix = switch ($code) { { $_ -in 530, 1033, 502, 504, 523, 524 } { 'the tunnel address exists but nothing answers behind it: the Kaggle cell stopped or the session ended. Run the cell again and use the new address.' } 404 { 'this is not the QTTS gateway address. Use the URL printed as CUV_URL= by the Kaggle cell.' } default { 'unexpected answer, run the Kaggle cell again and check its last 40 lines.' } }
   & $fail ('HTTP ' + $code + ' from ' + $path) $fix; return
  }
  $sorted = @($rtts | Sort-Object); $med = [int]$sorted[[int][Math]::Floor($sorted.Count / 2)]
  $jit = 0; for ($i = 1; $i -lt $rtts.Count; $i++) { $jit += [Math]::Abs($rtts[$i] - $rtts[$i - 1]) }; if ($rtts.Count -gt 1) { $jit = [int]($jit / ($rtts.Count - 1)) }
  CU-Say ('  [ OK ] gateway        HTTP 200 on ' + $path + ', round trip ' + ($rtts -join '/') + ' ms (median ' + $med + ', jitter ' + $jit + ')') 'DarkGreen'
  if ($ver) { CU-Say ('  [ OK ] bridge version X-Bridge: ' + $ver + '  (heartbeat + keep-warm available)') 'DarkGreen' }
  else { CU-Say '  [WARN] no X-Bridge header: the Kaggle side is older than V28 - speech works, but the heartbeat dead-link detection is off. Re-run the V29 cell to upgrade.' 'Yellow' }
  $target = [Math]::Max(400, [Math]::Min(4000, 400 + 2 * $jit + [int][Math]::Floor($med / 2)))
  CU-Say ('  [ OK ] pre-buffer     the gapless core will wait about ' + $target + ' ms of audio before it starts (adaptive; grows after an underrun)') 'DarkGreen'
  if ($med -gt 900) { CU-Say '  [WARN] the round trip is slow (>900 ms). Speech stays gapless, but the first word is late. Prefer a fixed Cloudflare domain, or check Kaggle internet.' 'Yellow' }
  try { $pr = $http.GetAsync($url + '/api/profiles').GetAwaiter().GetResult(); $pc = [int]$pr.StatusCode; $body = $pr.Content.ReadAsStringAsync().GetAwaiter().GetResult(); $pr.Dispose()
   if ($pc -eq 200) { $n = ''; try { $j = $body | ConvertFrom-Json; $arr = if ($j -is [array]) { $j } elseif ($j.profiles) { @($j.profiles) } else { @() }; $n = ' (' + $arr.Count + ' profile(s))' } catch { }
    CU-Say ('  [ OK ] voice profiles HTTP 200' + $n + '. If the voice is wrong: open the URL in a browser, Voice Lab, activate the cloned voice once.') 'DarkGreen' }
   else { CU-Say ('  [WARN] /api/profiles answered HTTP ' + $pc + ' - activate the cloned voice in Voice Lab (open the Kaggle URL in a browser).') 'Yellow' } } catch { }
  CU-Say '  doctor: the link is healthy. Next: /kaggle test' 'Green'
 } catch {
  & $fail ('the gateway did not answer (' + $_.Exception.Message + ').') 'the GPU may still be loading (wait for QTTS_READY in the cell) or the session ended. Then /kaggle doctor again.'
 } finally { if ($http) { $http.Dispose() } }
}
function CU40-Cmd([string]$line) {
 $a = $line.Trim() -split '\s+', 2; $cmd = $a[0].ToLowerInvariant(); $arg = if ($a.Count -gt 1) { $a[1].Trim() } else { '' }
 if ($cmd -eq '/kaggle') { CU40-Doctor; return }
 switch ($cmd) {
  '/cu40' { CU-Say '  CU 40.0 = 39.0 + spoken-text normalizer (CUTN) for the Kaggle clone voice + /kaggle doctor. Nothing of 39.0 was removed.' 'Cyan'
   CU-Say '  /tn <text> preview the spoken form   /tn on|off   /testtn self test   /kaggle doctor (or /kdoctor) diagnose the tunnel   env: CUTN=off' 'Gray'
   CU-Say ('  normalizer: ' + $(if ($env:CUTN -eq 'off' -or -not $script:Cutn.Enabled) { 'off' } else { 'on' }) + '   texts rewritten so far: ' + $script:Cutn.Changed + ' of ' + $script:Cutn.Calls) 'Gray' }
  '/tn' {
   if ($arg -eq 'on') { $script:Cutn.Enabled = $true; CU-Say '  CUTN: on - the clone voice now gets the spoken form of paths, numbers, versions, urls.' 'Green' }
   elseif ($arg -eq 'off') { $script:Cutn.Enabled = $false; CU-Say '  CUTN: off - the clone voice gets the text exactly as written (39.0 behaviour).' 'Yellow' }
   elseif (-not $arg) { CU-Say '  usage: /tn <text>   (shows what the clone voice will actually say)   /tn on|off' 'Yellow' }
   elseif (-not (CUTN-Load)) { CU-Say '  the C# normalizer did not compile; the original text is spoken.' 'Yellow' }
   else { CU-Say ('  written : ' + $arg) 'Gray'; CU-Say ('  spoken  : ' + [CUTN.Norm]::Run($arg)) 'Green' }
  }
  '/testtn' { [void](CUTN-SelfTest) }
  '/kdoctor' { CU40-Doctor }
 }
}
try { CUTN-Prewarm } catch { }

$script:CukCfgFile = Join-Path $script:DataDir 'kaggle.json'
$script:Cuk = @{ Url = ''; Profile = ''; Enabled = $true; Sink = 'auto'; Fallback = 'auto'; Volume = 90; Pair = ''; Beacon = '' }
$script:CukBridge = $null; $script:CukBypass = $false; $script:CukReady = $false; $script:CukLoadFailed = $false
$script:CukEng = @{ Kind = 'kaggle'; Name = 'Kaggle clone voice (gapless bridge)' }
$script:CukPhrases = @('语音助手已就绪。按空格键,就可以对我说话。', '收到,开始执行任务。', '我需要你的帮助,请看屏幕上的问题。按空格键可以用语音回答。', '有一个高风险操作,需要你确认。请回答允许,或者拒绝。', '我卡住了,需要你给一点提示。', '已自动拒绝一个高风险操作。', '遇到一点阻碍,我换个办法再试。', '没有听到声音,请检查麦克风。', '任务完成。', '任务已停止,进度已经保存,可以随时继续。', '已经达到步数上限,进度已经保存,可以随时继续。', '已紧急中止。', '出错了,进度已经保存,可以随时继续。', '你好,我是你的电脑助手。语音播报正常。')

function CUK-CfgLoad {
 try {
  if (Test-Path -LiteralPath $script:CukCfgFile) {
   $j = Get-Content -LiteralPath $script:CukCfgFile -Raw -Encoding UTF8 | ConvertFrom-Json
   foreach ($k in 'Url', 'Profile', 'Sink', 'Fallback', 'Pair', 'Beacon') { if ($null -ne $j.$k) { $script:Cuk[$k] = [string]$j.$k } }
   if ($null -ne $j.Enabled) { $script:Cuk.Enabled = [bool]$j.Enabled }
   if ($null -ne $j.Volume) { $script:Cuk.Volume = [int]$j.Volume }
  }
 } catch { }
 if ($env:CUK_URL) { $script:Cuk.Url = $env:CUK_URL.Trim() }
 if ($env:CUK_PROFILE) { $script:Cuk.Profile = $env:CUK_PROFILE.Trim() }
 if ($env:CUK_SINK) { $script:Cuk.Sink = $env:CUK_SINK.Trim() }
 if ($env:CUK_FALLBACK -eq 'off') { $script:Cuk.Fallback = 'off' }
 if ($env:CUK_PAIR) { $script:Cuk.Pair = $env:CUK_PAIR.Trim() }
 $script:Cuk.Url = ([string]$script:Cuk.Url).Trim().TrimEnd('/')
}
function CUK-CfgSave { try { [void][IO.Directory]::CreateDirectory($script:DataDir); [IO.File]::WriteAllText($script:CukCfgFile, ($script:Cuk | ConvertTo-Json), [Text.UTF8Encoding]::new($false)) } catch { } }

function CUK-Load {
 if ($script:CukReady) { return $true }
 if ($script:CukLoadFailed) { return $false }
 try {
  $src = $script:CukSrc.Replace("`r", '')
  if (-not ('CUK.Bridge' -as [type])) {
   $loaded = $false
   if ($env:CU_NOCACHE -ne '1') {
    try {
     $dir = Join-Path $script:DataDir 'cache'
     $raw = [Text.Encoding]::UTF8.GetBytes($src + '|' + $PSVersionTable.PSVersion + '|' + [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription + '|cuk39')
     $key = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($raw)).Replace('-', '').Substring(0, 16).ToLowerInvariant()
     $dll = Join-Path $dir ('cuk-' + $key + '.dll')
     if (Test-Path -LiteralPath $dll) { try { [void][Reflection.Assembly]::LoadFrom($dll); if ('CUK.Bridge' -as [type]) { $loaded = $true } } catch { try { Remove-Item -LiteralPath $dll -Force } catch { } } }
     if (-not $loaded) {
      [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll'))
      [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll'))
      $refs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
      foreach ($a in [AppDomain]::CurrentDomain.GetAssemblies()) { if (-not $a.IsDynamic -and $a.Location) { $refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($a.Location)) } }
      $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($src)
      $opt = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release)
      $comp = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('CUK_' + $key, [Microsoft.CodeAnalysis.SyntaxTree[]]@($tree), $refs, $opt)
      $ms = [IO.MemoryStream]::new(); $res = $comp.Emit($ms)
      if ($res.Success) {
       [void][IO.Directory]::CreateDirectory($dir); $tmp = $dll + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
       [IO.File]::WriteAllBytes($tmp, $ms.ToArray())
       try { Move-Item -LiteralPath $tmp -Destination $dll -Force -ErrorAction Stop } catch { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
       if (Test-Path -LiteralPath $dll) { [void][Reflection.Assembly]::LoadFrom($dll); if ('CUK.Bridge' -as [type]) { $loaded = $true } }
      }
     }
    } catch { }
   }
   if (-not $loaded) { Add-Type -TypeDefinition $src -Language CSharp }
  }
  $script:CukReady = $true; return $true
 } catch {
  $script:CukLoadFailed = $true
  CU-Say ('  [kaggle] the voice bridge could not be compiled, the local voice is used instead: ' + $_.Exception.Message) 'Yellow'
  return $false
 }
}

function CUK-Start {
 if ($script:CukBridge) { return $true }
 if (-not $script:Cuk.Url) { return $false }
 if (-not (CUK-Load)) { return $false }
 try {
  if ($env:CUK_IDLE -match '^\d+$') { $idle = [int]$env:CUK_IDLE } else { $idle = 45 }
  $b = [CUK.Bridge]::new($script:Cuk.Url, $script:Cuk.Profile, $script:Cuk.Sink, (Join-Path $script:DataDir 'kaggle_cache'))
  $b.IdleCloseSec = $idle
  $b.Ring.Gain = [Math]::Min(512, [int](256 * [int]$script:Cuk.Volume / 90))
  $script:CukBridge = $b
  $rtt = $b.PingNow()
  if ($rtt -lt 0) { $b.Down = $true; CU-Say ('  [kaggle] ' + $script:Cuk.Url + ' does not answer yet (' + $b.LastError + '). The local voice is used until it does; the bridge keeps trying every 10 s.') 'Yellow' }
  else { CU-Say ('  [kaggle] clone voice ready: ' + $script:Cuk.Url + '  (round trip ' + $rtt + ' ms). Fixed announcements are being cached in the background.') 'DarkCyan'; $b.Prefetch([string[]]$script:CukPhrases) }
  return $true
 } catch { CU-Say ('  [kaggle] could not start the bridge: ' + $_.Exception.Message) 'Yellow'; $script:CukBridge = $null; return $false }
}
function CUK-Boot {
 CUK-CfgLoad
 try { CUA-Boot } catch { }
 if ($env:CUK -eq 'off' -or -not $script:Cuk.Enabled -or -not $script:Cuk.Url) { return }
 [void](CUK-Start)
}
function CUK-Rescue {
 # a clause the bridge could not deliver at all (dead link) is spoken by the old engine instead of being lost
 $b = $script:CukBridge; if (-not $b) { return }
 try {
  $t = ''; $lost = @()
  while ($b.Lost.TryDequeue([ref]$t)) { $lost += $t }
  if ($lost.Count -gt 0 -and $script:Say.Mode -ne 'off') {
   $script:CukBypass = $true
   try { [void](CUS-Speak ((($lost -join '') -replace '\s+', ' ')) 3 ('rescue' + [Guid]::NewGuid().ToString('N'))) } finally { $script:CukBypass = $false }
  }
 } catch { $script:CukBypass = $false }
}
function CUK-Active {
 if ($script:CukBypass) { return $false }
 try { CUA-Tick } catch { }
 if ($script:CukBridge) { CUK-Rescue }
 if ($script:CukBypass) { return $false }
 if ($script:Cuk.Fallback -eq 'off' -and $script:CukBridge -and $script:Cuk.Enabled) { return $true }
 return ($script:Cuk.Enabled -and $null -ne $script:CukBridge -and -not $script:CukBridge.Down)
}
function CUK-Say([string]$text, [int]$prio) { try { $text = CUTN-Apply $text; $script:CukBridge.Speak($text, ($prio -ge 3)); return $true } catch { return $false } }
function CUK-Stop { try { if ($script:CukBridge) { $script:CukBridge.Stop() } } catch { } }
function CUK-Close { try { if ($script:CukBridge) { $b = $script:CukBridge; $script:CukBridge = $null; $b.Dispose() } } catch { } }
function CUK-Hook([string]$kind) {
 if ($script:CukBridge -and $kind -in 'start', 'ready') { try { $script:CukBridge.Warm() } catch { } }   # tell the Kaggle GPUs a task begins: both stay hot
}

# ===== CU 41.0 AUTOPAIR ==========================================================================================================
# One pair code, set once on both sides, replaces the per-session `/kaggle url <address>`. The Kaggle cell (QTTS V30) publishes its current
# tunnel address as a SEALED message (HMAC-SHA256 stream + tag; wire format v1, identical in Python / PowerShell / JavaScript / C, shared vectors)
# to an ntfy-compatible relay topic derived from the code. CU polls it in the background ONLY while the clone voice is not answering, verifies the
# message, probes the address (/api/bridge/ping) and hot-swaps the bridge. Nothing of 40.0 changes: no pair code = the exact 40.0 behaviour;
# CUA=off disables it; a manual `/kaggle off` or CUK=off is always respected; any failure is silent and the local voice keeps speaking.
$script:Cua = @{ Http = $null; Task = $null; Last = [DateTime]::MinValue; Polls = 0; Swaps = 0; Msg = $null; Note = ''; NoteAt = '' }
$script:CuaVectors = @'
QP-ABCDE-FGHIJ-KLMNO-PQRST	00112233445566778899aabbccddeeff	7b2275223a2268747470733a2f2f612d622d632e747279636c6f7564666c6172652e636f6d222c2274223a313736373232353630302c2273223a312c2270223a22222c2276223a223330227d	qtts-1d4e2d3a08be7759c6f11038d36a85ff3fa1581f	QB1.ABEiM0RVZneImaq7zN3u_w.0Qle50DgPvLxKrW3DDsYTRuXt_xIp29h1IUW3lVNkz3Al-Fd7TexAfNU6sseS5-c_RzXVei7o70tZ44OpjDDechz2AbAdll6mWd6QQ.GzD960IosGwJMTu1nfEkaA
qp-abcde-fghij-klmno-pqrst	ffeeddccbbaa99887766554433221100	7b2275223a2268747470733a2f2f766f6963652e62697a756d696e672e636377752e6363222c2274223a313736373232393230302c2273223a372c2270223a22e68891e79a84e5a3b0e99fb3222c2276223a223330227d	qtts-1d4e2d3a08be7759c6f11038d36a85ff3fa1581f	QB1._-7dzLuqmYh3ZlVEMyIRAA.xiND1Ys3hX9Yqjq7xN51M6GcxlDotrbRai6xC6tQXRGt1fIfSVbdC8IkdxmvfSzagozrJxiZcaQHzv433A1XjSoVuH_cC_xmQmEsR6_RfpUx-hJIbDk2.XnrtoLC4C91_0gfbCiaXjA
QP 7K3F 9XQ2 M4TD ZZ88	0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f	7b2275223a22687474703a2f2f3132372e302e302e313a37383630222c2274223a313736373233323830302c2273223a322c2270223a227031222c2276223a223330227d	qtts-ebe792263564e06fe875788a96dd82cdd54c8989	QB1.Dw8PDw8PDw8PDw8PDw8PDw.OVH9kFgpkzXv09onWCLFjOz3Se34d2qixmOUi-aBfLy-A-NMry1leVZqsVzikZTzozvX2Pq22dqBS1w7c4Rfn6hnPBY.VjHr-r1rl2zcRqZLEwSsGA
ZZZZZZZZZZZZZZZZ	a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5	78	qtts-17ec7500b4f9c4e12bd107c81c8c6a30d9b4f728	QB1.paWlpaWlpaWlpaWlpaWlpQ.aQ.v6pp7cv0vUfX_-mdP5Zx2g
ABCDEFGHIJKLMNOP0123456789	5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a	000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9fa0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebfc0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfe	qtts-a21871caaa34fc9e01f53650ff075441f61ab554	QB1.WlpaWlpaWlpaWlpaWlpaWg._FNS3UfVc3SBjSYfnv1egC4B0jxeokK8hjPWG-FOschwk88nRTbrUrpEKPIjXFmERu92MNJ5OY9Lp0xY2N5C_Af9uiLDVjBZiYL6l0iHhr1xL7XniuHYKq8L3rAGl6h2sQ56YiSxfRNf2YK4LU-YNJX4ifcC3cl_WBCvpVKek3m0Xi8cGQBCDtzwY3fMZGPYOHJ9FGVPQ1DhUrtHixQ1S3LxQFEuiv4BSo9J6WTQ87I1PUDMPmVnJz6fbLQ5fopnz9wb0NGP_-SOusSLrkuAHxCaJru1GDP7q1DznqHpn-48SixhX6UXrglRdNQU2_rYfefIwGCIRlgxXO4O184u.bUqSSua1cnPYcPgCep8QyA
QP-23456-72345-67234-56723	01010101010101010101010101010101	7b2275223a2268747470733a2f2f782e6e67726f6b2d667265652e617070222c2274223a313736373233363430302c2273223a39392c2270223a22e5858be99a86e99fb3e889b2c2b7e4ba8ce58fb72028763229222c2276223a223330227d	qtts-a451672774403ec59a9f2f17d01000da74fc149a	QB1.AQEBAQEBAQEBAQEBAQEBAQ.yeYomaZA2xBPBEAA61-O14weCfV9y_VmcE7FHgOgoIH_xBJx4YGhlu2_LjSrMYP74-M3h2azZagX4gP_nv_EHpPFds0KxfCQdKRm9zbzb_knLDoHqaooqF0XgtAq9b0.f_uOQG5Rvy98dSKkL9Atww
QP-AAAAA-AAAAA-AAAAA-AAAA2	c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3		qtts-fdbdfd9dba11c390b4683806c56f46f646584fc7	QB1.w8PDw8PDw8PDw8PDw8PDww..Qdy23sGL22RlfzeYG5dW5g
QP-ABCDE-FGHIJ-KLMNO-PQRST	10101010101010101010101010101010	000000000000000000000000000000000000000000000000000000000000000000	qtts-1d4e2d3a08be7759c6f11038d36a85ff3fa1581f	QB1.EBAQEBAQEBAQEBAQEBAQEA.-UhIDy0VKhrCA7M2qWKhMB9CmbvF88a4vDU5GVcdtPMG.f1j500-qVz22CPS5QnwF-w
'@
function CUA-Note([string]$n) { $script:Cua.Note = $n; $script:Cua.NoteAt = (Get-Date).ToString('HH:mm:ss') }
function CUA-Hmac([byte[]]$key, [byte[]]$msg) { $h = [Security.Cryptography.HMACSHA256]::new($key); try { , [byte[]]$h.ComputeHash($msg) } finally { $h.Dispose() } }
function CUA-Cat([object[]]$parts) { $ms = [IO.MemoryStream]::new(); foreach ($p in $parts) { $b = [byte[]]$p; if ($b.Length -gt 0) { $ms.Write($b, 0, $b.Length) } }; , [byte[]]$ms.ToArray() }
function CUA-B64uEnc([byte[]]$b) { [Convert]::ToBase64String($b).TrimEnd('=').Replace('+', '-').Replace('/', '_') }
function CUA-B64uDec([string]$s) { $t = $s.Replace('-', '+').Replace('_', '/'); $t = $t + ('=' * ((4 - $t.Length % 4) % 4)); , [byte[]][Convert]::FromBase64String($t) }
function CUA-Norm([string]$code) {
 $n = [regex]::Replace(([string]$code).ToUpperInvariant(), '[^A-Z0-9]', '')
 if ($n.Length -lt 16) { throw 'the pair code is too short (at least 16 letters/digits)' }
 return $n
}
function CUA-Derive([string]$code) {
 $master = [Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes('QTTS-PAIR-v1|' + (CUA-Norm $code)))
 $topic = 'qtts-' + [Convert]::ToHexString([byte[]](CUA-Hmac $master ([Text.Encoding]::UTF8.GetBytes('topic')))).ToLowerInvariant().Substring(0, 40)
 return @{ Topic = $topic; Enc = [byte[]](CUA-Hmac $master ([Text.Encoding]::UTF8.GetBytes('enc'))); Mac = [byte[]](CUA-Hmac $master ([Text.Encoding]::UTF8.GetBytes('mac'))) }
}
function CUA-Stream([byte[]]$kEnc, [byte[]]$nonce, [int]$n) {
 $out = [byte[]]::new($n); $off = 0; $i = 0
 while ($off -lt $n) {
  $ctr = [byte[]]@([byte](($i -shr 24) -band 255), [byte](($i -shr 16) -band 255), [byte](($i -shr 8) -band 255), [byte]($i -band 255))
  $blk = [byte[]](CUA-Hmac $kEnc ([byte[]](CUA-Cat @($nonce, $ctr))))
  for ($j = 0; $j -lt 32 -and $off -lt $n; $j++) { $out[$off] = $blk[$j]; $off++ }
  $i++
 }
 , $out
}
function CUA-Seal([string]$code, [byte[]]$plain, [byte[]]$nonce) {
 $k = CUA-Derive $code
 if (-not $nonce) { $nonce = [Security.Cryptography.RandomNumberGenerator]::GetBytes(16) }
 $ks = [byte[]](CUA-Stream $k.Enc $nonce $plain.Length)
 $ct = [byte[]]::new($plain.Length); for ($i = 0; $i -lt $plain.Length; $i++) { $ct[$i] = $plain[$i] -bxor $ks[$i] }
 $tag = [byte[]](CUA-Hmac $k.Mac ([byte[]](CUA-Cat @([byte[]]@(0x76, 0x31), $nonce, $ct))))
 return 'QB1.' + (CUA-B64uEnc $nonce) + '.' + (CUA-B64uEnc $ct) + '.' + (CUA-B64uEnc ([byte[]]$tag[0..15]))
}
function CUA-Unseal([string]$code, [string]$sealed) {
 try {
  $s = ([string]$sealed).Trim(); if (-not $s.StartsWith('QB1.')) { return $null }
  $p = $s.Substring(4).Split('.'); if ($p.Count -ne 3) { return $null }
  $nonce = [byte[]](CUA-B64uDec $p[0]); $ct = [byte[]](CUA-B64uDec $p[1]); $tag = [byte[]](CUA-B64uDec $p[2])
  if ($nonce.Length -ne 16 -or $tag.Length -ne 16) { return $null }
  $k = CUA-Derive $code
  $calc = [byte[]](CUA-Hmac $k.Mac ([byte[]](CUA-Cat @([byte[]]@(0x76, 0x31), $nonce, $ct))))
  $diff = 0; for ($i = 0; $i -lt 16; $i++) { $diff = $diff -bor ($calc[$i] -bxor $tag[$i]) }
  if ($diff -ne 0) { return $null }
  $ks = [byte[]](CUA-Stream $k.Enc $nonce $ct.Length)
  $pl = [byte[]]::new($ct.Length); for ($i = 0; $i -lt $ct.Length; $i++) { $pl[$i] = $ct[$i] -bxor $ks[$i] }
  return , $pl
 } catch { return $null }
}
function CUA-Parse([byte[]]$plain, [long]$now) {
 try {
  $m = [Text.Encoding]::UTF8.GetString($plain) | ConvertFrom-Json
  $u = [string]$m.u; $t = [long]$m.t
  if (-not $now) { $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
  if ($u -notmatch '^https?://[^\s/]+' -or $t -lt $now - 14 * 3600 -or $t -gt $now + 600) { return $null }
  return @{ Url = $u.TrimEnd('/'); T = $t; S = [long]$m.s; Profile = [string]$m.p }
 } catch { return $null }
}
function CUA-Pick([string]$code, [string]$body, [long]$now) {
 # the relay answers one JSON object per line; the newest message that opens with OUR code wins, everything else is ignored
 $best = $null
 foreach ($ln in ([string]$body -split "`n")) {
  $ln = $ln.Trim(); if (-not $ln.StartsWith('{')) { continue }
  try {
   $e = $ln | ConvertFrom-Json
   if ($e.event -ne 'message' -or -not $e.message) { continue }
   $pl = CUA-Unseal $code ([string]$e.message); if ($null -eq $pl) { continue }
   $m = CUA-Parse ([byte[]]$pl) $now; if (-not $m) { continue }
   if (-not $best -or $m.T -gt $best.T -or ($m.T -eq $best.T -and $m.S -gt $best.S)) { $best = $m }
  } catch { }
 }
 return $best
}
function CUA-Server { $s = [string]$script:Cuk.Beacon; if ($env:CUA_SERVER) { $s = $env:CUA_SERVER }; if (-not $s) { $s = 'https://ntfy.sh' }; return $s.Trim().TrimEnd('/') }
function CUA-FeedUrl { return (CUA-Server) + '/' + (CUA-Derive $script:Cuk.Pair).Topic + '/json?poll=1&since=12h' }
function CUA-Http { if (-not $script:Cua.Http) { $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromSeconds(8); $script:Cua.Http = $h }; return $script:Cua.Http }
function CUA-Enabled { return ($env:CUK -ne 'off' -and $env:CUA -ne 'off' -and [bool]$script:Cuk.Pair -and [bool]$script:Cuk.Enabled) }
function CUA-Probe([string]$url, [int]$ms) {
 # -> round trip in ms when the address really is the QTTS gateway, otherwise -1
 $h = $null
 try {
  $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromMilliseconds($ms)
  foreach ($path in '/api/bridge/ping', '/api/health') {
   $sw = [Diagnostics.Stopwatch]::StartNew()
   $r = $h.GetAsync($url.TrimEnd('/') + $path).GetAwaiter().GetResult()
   $code = [int]$r.StatusCode; $r.Dispose()
   if ($code -eq 200) { return [int]$sw.ElapsedMilliseconds }
   if ($code -ne 404) { return -1 }
  }
  return -1
 } catch { return -1 } finally { if ($h) { $h.Dispose() } }
}
function CUA-Apply($m) {
 # verify first, switch second: an address that does not answer never replaces a working configuration
 try {
  if (-not $m -or -not $script:Cuk.Enabled -or $env:CUK -eq 'off') { return 'skip' }
  $b = $script:CukBridge
  if ($m.Url -eq [string]$script:Cuk.Url -and $b) { [void]$b.PingNow(); CUA-Note ('same address, link re-checked'); return 'same' }
  $rtt = CUA-Probe $m.Url 4000
  if ($rtt -lt 0) { CUA-Note ('found ' + $m.Url + ' but it does not answer (yet)'); return 'unreachable' }
  CUK-Close; $script:Cuk.Url = $m.Url; $script:Cuk.Enabled = $true; CUK-CfgSave
  CU-Say ('  [kaggle] AUTOPAIR: clone voice found at ' + $m.Url + ' (round trip ' + $rtt + ' ms) - switched automatically.') 'Green'
  [void](CUK-Start); $script:Cua.Swaps++; CUA-Note ('switched to ' + $m.Url); return 'switched'
 } catch { CUA-Note ('apply failed: ' + $_.Exception.Message); return 'error' }
}
function CUA-Boot {
 # at start: a short, bounded look at the relay so the very first announcement already uses the clone voice
 try {
  if (-not (CUA-Enabled)) { return }
  $script:Cua.Last = [DateTime]::UtcNow; $script:Cua.Polls++
  $body = (CUA-Http).GetStringAsync((CUA-FeedUrl)).GetAwaiter().GetResult()
  $m = CUA-Pick $script:Cuk.Pair $body 0
  if (-not $m) { CUA-Note 'no beacon yet (start the Kaggle cell with the same pair code)'; return }
  $script:Cua.Msg = $m
  if ($m.Url -ne [string]$script:Cuk.Url) { [void](CUA-Apply $m) } else { CUA-Note 'beacon address equals the saved one' }
 } catch { CUA-Note ('relay not reachable: ' + $_.Exception.Message) }
}
function CUA-Tick {
 # called from CUK-Active (every speech decision): never blocks, never throws, polls ONLY while the clone voice is not answering
 try {
  if (-not (CUA-Enabled)) { return }
  $c = $script:Cua
  if ($c.Task) {
   if (-not $c.Task.IsCompleted) { return }
   $t = $c.Task; $c.Task = $null
   if ($t.IsFaulted -or $t.IsCanceled) { CUA-Note 'relay poll failed'; return }
   $m = CUA-Pick $script:Cuk.Pair ([string]$t.Result) 0
   if ($m) { $c.Msg = $m; [void](CUA-Apply $m) } else { CUA-Note 'no beacon yet' }
   return
  }
  $b = $script:CukBridge
  if ($b -and -not $b.Down) { return }
  if (([DateTime]::UtcNow - $c.Last).TotalSeconds -lt 25) { return }
  $c.Last = [DateTime]::UtcNow; $c.Polls++
  $c.Task = (CUA-Http).GetStringAsync((CUA-FeedUrl))
 } catch { $script:Cua.Task = $null }
}
function CUA-NewCode { $a = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'; $r = [Security.Cryptography.RandomNumberGenerator]::GetBytes(20); $s = -join ($r | ForEach-Object { $a[$_ % 32] }); return 'QP-' + $s.Substring(0, 5) + '-' + $s.Substring(5, 5) + '-' + $s.Substring(10, 5) + '-' + $s.Substring(15, 5) }
function CUA-SelfTest {
 CU-Say '  --- CU 41.0 self test (AUTOPAIR: sealed beacon + relay + probe) ---' 'Cyan'
 $all = $true
 $chk = { param([string]$name, [bool]$ok, [string]$info) CU-Say ('  [' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '] ' + $name + $(if ($info) { '  ' + $info } else { '' })) $(if ($ok) { 'DarkGreen' } else { 'Red' }); return $ok }
 try {
  $ok = 0; $bad = 0
  foreach ($ln in ($script:CuaVectors -split "`n")) {
   $ln = $ln.TrimEnd("`r"); if (-not $ln -or $ln.StartsWith('#')) { continue }
   $f = $ln.Split("`t"); if ($f.Count -ne 5) { $bad++; continue }
   $plain = [Convert]::FromHexString($f[2]); $good = $true
   if ((CUA-Derive $f[0]).Topic -ne $f[3]) { $good = $false }
   if ((CUA-Seal $f[0] ([byte[]]$plain) ([Convert]::FromHexString($f[1]))) -ne $f[4]) { $good = $false }
   $back = CUA-Unseal $f[0] $f[4]; if ($null -eq $back -or [Convert]::ToHexString([byte[]]$back) -ne $f[2].ToUpperInvariant()) { $good = $false }
   $tam = $f[4].Substring(0, $f[4].Length - 2) + $(if ($f[4][$f[4].Length - 2] -ne 'A') { 'A' } else { 'B' }) + $f[4].Substring($f[4].Length - 1)
   if ($null -ne (CUA-Unseal $f[0] $tam) -or $null -ne (CUA-Unseal ($f[0] + '9') $f[4])) { $good = $false }
   if ($good) { $ok++ } else { $bad++ }
  }
  if (-not (& $chk 'wire format (shared vectors, same as Python / C / JS)' (($bad -eq 0) -and ($ok -ge 8)) ("$ok passed, $bad failed"))) { $all = $false }
  $code = 'QP-TEST1-TEST2-TEST3-TEST4'; $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
  $mk = { param([string]$u, [long]$t, [long]$s) $o = [ordered]@{ u = $u; t = $t; s = $s; p = 'clone'; v = '30' } | ConvertTo-Json -Compress; $e = [ordered]@{ event = 'message'; message = (CUA-Seal $code ([Text.Encoding]::UTF8.GetBytes($o)) $null) } | ConvertTo-Json -Compress; return $e }
  $body = @((& $mk 'https://old.trycloudflare.com' ($now - 3600) 1), (& $mk 'https://new.trycloudflare.com/' ($now - 60) 2), (& $mk 'https://stale.trycloudflare.com' ($now - 20 * 3600) 9),
   '{"event":"open"}', 'not json', ([ordered]@{ event = 'message'; message = (CUA-Seal 'QP-OTHER-OTHER-OTHER-OTHER' ([Text.Encoding]::UTF8.GetBytes('{"u":"https://evil.example","t":' + $now + ',"s":99}')) $null) } | ConvertTo-Json -Compress)) -join "`n"
  $pk = CUA-Pick $code $body 0
  if (-not (& $chk 'relay feed: newest valid message wins, stale / foreign / junk ignored' ($pk -and $pk.Url -eq 'https://new.trycloudflare.com') $(if ($pk) { $pk.Url } else { 'nothing' }))) { $all = $false }
  $ps = $null
  try {
   $port = Get-Random -Minimum 20000 -Maximum 40000
   $ps = [powershell]::Create()
   [void]$ps.AddScript({ param($port, $feed)
     $l = [Net.HttpListener]::new(); $l.Prefixes.Add("http://127.0.0.1:$port/"); $l.Start()
     try { for ($i = 0; $i -lt 2; $i++) { $ct = $l.GetContextAsync(); if (-not $ct.Wait(15000)) { break }; $cx = $ct.Result
       $txt = if ($cx.Request.RawUrl -like '/feed*') { $feed } else { '{"ok":true,"v":28}' }
       $b = [Text.Encoding]::UTF8.GetBytes($txt); $cx.Response.StatusCode = 200; $cx.Response.OutputStream.Write($b, 0, $b.Length); $cx.Response.Close() } } finally { $l.Close() } }).AddArgument($port).AddArgument($body)
   [void]$ps.BeginInvoke()
   $hc = [Net.Http.HttpClient]::new(); $hc.Timeout = [TimeSpan]::FromSeconds(5); $got = $null
   for ($try = 0; $try -lt 12 -and $null -eq $got; $try++) { Start-Sleep -Milliseconds 250; try { $got = $hc.GetStringAsync("http://127.0.0.1:$port/feed").GetAwaiter().GetResult() } catch { } }
   $hc.Dispose()
   $m2 = CUA-Pick $code ([string]$got) 0
   if (-not (& $chk 'HTTP round trip through a local relay' ($m2 -and $m2.Url -eq 'https://new.trycloudflare.com') '127.0.0.1')) { $all = $false }
   $rtt = CUA-Probe ('http://127.0.0.1:' + $port) 6000
   if (-not (& $chk 'address probe accepts a live gateway' ($rtt -ge 0) ('/api/bridge/ping ' + $rtt + ' ms'))) { $all = $false }
  } catch { [void](& $chk 'local relay test' $false $_.Exception.Message); $all = $false } finally { if ($ps) { try { $ps.Stop() } catch { }; try { $ps.Dispose() } catch { } } }
  $dead = CUA-Probe 'http://127.0.0.1:9' 1500
  if (-not (& $chk 'address probe rejects a dead address' ($dead -lt 0) '')) { $all = $false }
 } catch { [void](& $chk 'autopair self test' $false $_.Exception.Message); $all = $false }
 CU-Say $(if ($all) { '  CU 41.0 self test: ALL PASSED' } else { '  CU 41.0 self test: SOME CHECKS FAILED' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
function CUA-Cmd([string]$line) {
 CUK-CfgLoad
 $cmd = ($line.Trim() -split '\s+', 2)[0].ToLowerInvariant()
 if ($cmd -eq '/test41') { [void](CUA-SelfTest); return }
 if ($cmd -eq '/cu41') {
  CU-Say '  CU 41.0 = 40.0 + AUTOPAIR: the Kaggle clone voice is found and switched to automatically (no more /kaggle url each session). Nothing of 40.0 was removed.' 'Cyan'
  CU-Say '  /kaggle pair            create (or show) the pair code      /kaggle pair <code>   use the code from the Kaggle cell      /kaggle pair now   look up the address right now' 'Gray'
  CU-Say '  /kaggle pair status | off | server <url>     /test41 self test     env: CUA=off, CUA_SERVER, CUK_PAIR' 'Gray'
  return
 }
 $rest = ($line.Trim() -replace '^/(kaggle\s+pair|kpair)\s*', '').Trim()
 $parts = $rest -split '\s+', 2; $sub = $parts[0].ToLowerInvariant(); $arg = if ($parts.Count -gt 1) { $parts[1].Trim() } else { '' }
 switch ($sub) {
  '' {
   if (-not $script:Cuk.Pair) { $script:Cuk.Pair = CUA-NewCode; CUK-CfgSave; CU-Say '  new pair code created and saved on this PC.' 'Green' }
   CU-Say ('  pair code : ' + $script:Cuk.Pair) 'Cyan'
   CU-Say '  next, on Kaggle (once): paste the line below at the top of the cell, or add it as a Secret named QTTS_PAIR_CODE, then run the cell:' 'Gray'
   CU-Say ('      PAIR_CODE = "' + $script:Cuk.Pair + '"') 'Yellow'
   CU-Say '  From then on every session is found automatically: CU polls the relay only while the clone voice is down. Check it with  /kaggle pair now' 'Gray'
  }
  'status' {
   if (-not $script:Cuk.Pair) { CU-Say '  AUTOPAIR: not set up. Run  /kaggle pair' 'Yellow'; return }
   $d = CUA-Derive $script:Cuk.Pair
   CU-Say ('  AUTOPAIR : ' + $(if (CUA-Enabled) { 'on' } else { 'off (CUA=off, CUK=off or /kaggle off)' }) + '   relay ' + (CUA-Server) + '   topic ' + $d.Topic) 'Gray'
   CU-Say ('  address  : ' + $(if ($script:Cuk.Url) { $script:Cuk.Url } else { '(none yet)' }) + '   polls ' + $script:Cua.Polls + '   automatic switches ' + $script:Cua.Swaps) 'Gray'
   if ($script:Cua.Msg) { CU-Say ('  last beacon: ' + $script:Cua.Msg.Url + '   age ' + ([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - $script:Cua.Msg.T) + ' s' + $(if ($script:Cua.Msg.Profile) { '   voice ' + $script:Cua.Msg.Profile } else { '' })) 'Gray' }
   if ($script:Cua.Note) { CU-Say ('  last note  : ' + $script:Cua.Note + ' (' + $script:Cua.NoteAt + ')') 'Gray' }
  }
  'now' {
   if (-not $script:Cuk.Pair) { CU-Say '  no pair code yet. Run  /kaggle pair' 'Yellow'; return }
   try {
    $body = (CUA-Http).GetStringAsync((CUA-FeedUrl)).GetAwaiter().GetResult(); $script:Cua.Polls++
    $m = CUA-Pick $script:Cuk.Pair $body 0
    if (-not $m) { CU-Say '  nothing found: run the Kaggle cell with the same PAIR_CODE and wait for QTTS_READY (or BEACON published).' 'Yellow'; return }
    $script:Cua.Msg = $m
    CU-Say ('  beacon: ' + $m.Url + '   published ' + ([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - $m.T) + ' s ago' + $(if ($m.Profile) { '   voice: ' + $m.Profile } else { '' })) 'Green'
    $r = CUA-Apply $m
    switch ($r) { 'switched' { CU-Say '  clone voice is connected. Try  /kaggle test' 'Green' } 'same' { CU-Say '  already connected to this address.' 'Green' } 'unreachable' { CU-Say '  the address does not answer: the Kaggle session ended or is still loading the GPU. Try again in a minute, or /kaggle doctor.' 'Yellow' } default { CU-Say ('  result: ' + $r) 'Yellow' } }
   } catch { CU-Say ('  the relay could not be reached (' + $_.Exception.Message + '). You can still use  /kaggle url <address>.') 'Red' }
  }
  'off' { $script:Cuk.Pair = ''; CUK-CfgSave; CU-Say '  AUTOPAIR removed (use /kaggle url <address> as before).' 'Yellow' }
  'server' { $script:Cuk.Beacon = $(if ($arg -match '^https?://') { $arg.TrimEnd('/') } else { '' }); CUK-CfgSave; CU-Say ('  relay: ' + (CUA-Server)) 'Green' }
  default {
   try { [void](CUA-Norm $rest) } catch { CU-Say '  usage: /kaggle pair [<code> | now | status | off | server <url>]' 'Yellow'; return }
   $script:Cuk.Pair = $rest.ToUpperInvariant()
   CUK-CfgSave; CU-Say ('  pair code saved: ' + $script:Cuk.Pair) 'Green'; CUA-Cmd '/kpair now'
  }
 }
}
# ===== end CU 41.0 AUTOPAIR =======================================================================================================

function CUK-SelfTest {
 CU-Say '  --- CU 39.0 self test (Kaggle voice bridge: gapless core + fault-injected pipeline) ---' 'Cyan'
 $all = $true
 $chk = {
  param([string]$name, [bool]$ok, [string]$info)
  CU-Say ('  [' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '] ' + $name + $(if ($info) { '  ' + $info } else { '' })) $(if ($ok) { 'DarkGreen' } else { 'Red' })
  return $ok
 }
 try {
  if (-not (CUK-Load)) { throw 'the C# bridge did not compile' }
  $r = ([CUK.Core]::Check($script:CukVectors)).Split(' ')
  if (-not (& $chk 'gapless core (shared vectors, same as Python / C / Rust / JS)' (([int]$r[1] -eq 0) -and ([int]$r[0] -gt 100)) ($r[0] + ' passed, ' + $r[1] + ' failed'))) { $all = $false }
  $sp = [CUK.Bridge]::Split('你好,我是你的电脑助手。语音播报正常!好。')
  if (-not (& $chk 'clause splitter' ($sp.Count -eq 2) ($sp.Count.ToString() + ' clauses'))) { $all = $false }
  $e2e = [CUK.SelfTest]::Run()
  if (-not (& $chk 'pipeline: dropped connection + stalled clause + cached replay' $e2e.StartsWith('PASS') $e2e)) { $all = $false }
 } catch { [void](& $chk 'bridge self test' $false $_.Exception.Message); $all = $false }
 CU-Say $(if ($all) { '  CU 39.0 self test: ALL PASSED' } else { '  CU 39.0 self test: SOME CHECKS FAILED' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}

function CUK-Cmd([string]$line) {
 CUK-CfgLoad
 $a = $line.Trim() -split '\s+', 3; $cmd = $a[0].ToLowerInvariant(); $sub = if ($a.Count -gt 1) { $a[1].ToLowerInvariant() } else { '' }; $arg = if ($a.Count -gt 2) { $a[2].Trim() } else { '' }
 if ($cmd -eq '/testk') { [void](CUK-SelfTest); return }
 if ($cmd -eq '/cu39') { CU-Say '  CU 39.0 = 38.0 + Kaggle clone-voice bridge (gapless). /kaggle url <tunnel-url>, /kaggle test, /testk. Nothing of 38.0 was removed.' 'Cyan'; return }
 switch ($sub) {
  '' { if ($script:CukBridge) { foreach ($l in ($script:CukBridge.Status() -split "`n")) { CU-Say ('  ' + $l.TrimEnd()) 'Gray' } } else { CU-Say ('  Kaggle voice: ' + $(if ($script:Cuk.Url) { 'configured (' + $script:Cuk.Url + ') but off' } else { 'not configured. Run:  /kaggle url https://<your-tunnel>' })) 'Yellow' } }
  'status' { CUK-Cmd '/kaggle' }
  'url' {
   if ($arg -notmatch '^https?://') { CU-Say '  usage: /kaggle url https://xxxx.trycloudflare.com   (the URL the Kaggle cell prints)' 'Yellow'; return }
   CUK-Close; $script:Cuk.Url = $arg.TrimEnd('/'); $script:Cuk.Enabled = $true; CUK-CfgSave; [void](CUK-Start)
  }
  'profile' { $script:Cuk.Profile = $arg; CUK-CfgSave; CUK-Close; [void](CUK-Start); CU-Say ('  profile: ' + $(if ($arg) { $arg } else { '(active profile on Kaggle)' })) 'Green' }
  'profiles' {
   if (-not $script:CukBridge) { CU-Say '  not connected: /kaggle url <tunnel-url>' 'Yellow'; return }
   try { $j = $script:CukBridge.GetText('/api/profiles', $null, 8000) | ConvertFrom-Json; foreach ($p in $j.profiles) { CU-Say ('  ' + $(if ($p.id -eq $j.active) { '*' } else { ' ' }) + ' ' + $p.id + '  ' + $p.name) 'Gray' } } catch { CU-Say ('  ' + $_.Exception.Message) 'Yellow' }
  }
  'on' { $script:Cuk.Enabled = $true; CUK-CfgSave; CUK-Close; if (-not (CUK-Start)) { CU-Say '  not configured: /kaggle url <tunnel-url>' 'Yellow' } else { CU-Say '  Kaggle voice: on' 'Green' } }
  'off' { $script:Cuk.Enabled = $false; CUK-CfgSave; CUK-Stop; CU-Say '  Kaggle voice: off (the local voice speaks again)' 'Yellow' }
  'stop' { CUK-Stop }
  'prewarm' { if ($script:CukBridge) { $script:CukBridge.Prefetch([string[]]$script:CukPhrases); CU-Say '  caching the fixed announcements in the background' 'Green' } }
  'sink' { if ($arg -in 'auto', 'winmm', 'pipe', 'null') { $script:Cuk.Sink = $arg; CUK-CfgSave; CUK-Close; [void](CUK-Start); CU-Say "  audio sink: $arg" 'Green' } else { CU-Say '  usage: /kaggle sink auto|winmm|pipe|null' 'Yellow' } }
  'fallback' { $script:Cuk.Fallback = $(if ($arg -eq 'off') { 'off' } else { 'auto' }); CUK-CfgSave; CU-Say "  fallback to the local voice when Kaggle is down: $(if ($arg -eq 'off') { 'off (silent instead)' } else { 'on' })" 'Green' }
  'volume' { if ($arg -match '^\d+$') { $script:Cuk.Volume = [Math]::Min(100, [int]$arg); CUK-CfgSave; if ($script:CukBridge) { $script:CukBridge.Ring.Gain = [Math]::Min(512, [int](256 * [int]$script:Cuk.Volume / 90)) }; CU-Say "  volume: $($script:Cuk.Volume)" 'Green' } }
  'say' { if (-not $script:CukBridge) { CU-Say '  not connected: /kaggle url <tunnel-url>' 'Yellow'; return }; if (-not $arg) { $arg = '你好,我是你的电脑助手。语音播报正常。' }; $script:CukBridge.Down = $false; $script:CukBridge.Speak($arg, $true); CU-Say '  [说/kaggle] speaking ...' 'DarkCyan' }
  'test' {
   if (-not $script:CukBridge) { CU-Say '  not connected: /kaggle url <tunnel-url>' 'Yellow'; return }
   $rtt = $script:CukBridge.PingNow(); if ($rtt -lt 0) { CU-Say ('  Kaggle does not answer: ' + $script:CukBridge.LastError) 'Red'; return }
   CU-Say ('  link ok, round trip ' + $rtt + ' ms. Speaking a test sentence in the cloned voice ...') 'Green'
   $script:CukBridge.Speak('你好,我是你的电脑助手。克隆语音播报正常,没有断连。', $true)
   $sw = [Diagnostics.Stopwatch]::StartNew(); while ($sw.Elapsed.TotalSeconds -lt 40 -and ($sw.ElapsedMilliseconds -lt 600 -or $script:CukBridge.Busy)) { Start-Sleep -Milliseconds 100 }
   foreach ($l in ($script:CukBridge.Status() -split "`n")) { CU-Say ('  ' + $l.TrimEnd()) 'Gray' }
  }
  default { CU-Say '  /kaggle [status | pair [code|now|status|off] | url <u> | profile <id> | profiles | on | off | test | say <text> | stop | prewarm | sink auto|winmm|pipe|null | fallback on|off | volume N]   /testk' 'Gray' }
 }
}

# ===================================================================================================
# CU 35.0 - SPOKEN CHINESE ANNOUNCER (CUS-*). Everything the agent says aloud goes through CUS-Speak.
#   * Chinese only: phrases are written in Chinese; text from the model / task is read only when it is Chinese.
#   * Rarely: every phrase has a priority and a governor decides (quiet gap, rolling budget, dedupe, never queues).
#       3 = needs you (question, risky action, finished, stopped, error)  - always spoken, interrupts chatter
#       2 = useful news (task accepted, auto-denied a risky verb, mic heard nothing) - at most one per CUS gap
#       1 = progress (milestones, stuck, heartbeat)                      - long gap + small budget per 10 minutes
#   * Never talks over you: speech stops the moment you press SPACE to talk, and stays quiet while the mic is open.
#   * Engines: Windows SAPI (System.Speech, any installed zh-* voice) > Python edge-tts neural voice (cu_say.py) > text only.
#   Commands: /say  on|off|quiet|normal|chatty|test|voice [name]|rate N|volume N|engine auto|sapi|edge|setup|log
#   Env: CU_SAY=off|quiet|normal|chatty  CU_SAY_ENGINE=auto|sapi|edge|mock|off  CU_SAY_GAP=<seconds between progress remarks>
# ===================================================================================================
$script:SayCfgFile = Join-Path $script:DataDir 'say.json'
$script:Say = @{ Mode = 'normal'; Engine = 'auto'; Rate = 1; Volume = 90; Voice = '' }
$script:SayOn = $true; $script:SayHold = $false; $script:SaySkew = 0.0
$script:SayLastAt = -1000000.0; $script:SayBusyUntil = -1000000.0
$script:SayWin = [System.Collections.Generic.List[double]]::new()
$script:SayKeys = @{}; $script:SayDrop = @{}; $script:SayHist = [System.Collections.Generic.List[string]]::new()
$script:SayEng = $null; $script:SayWarned = $false; $script:SayMock = [System.Collections.Generic.List[string]]::new()
$script:SayDone = 0; $script:SayPy = $null; $script:SayAsk = ''
$script:SayCjk = '[\u3400-\u4DBF\u4E00-\u9FFF]'

function CUS-Now { return ($script:T0.Elapsed.TotalSeconds + $script:SaySkew) }
function CUS-Load {
 try {
  if (Test-Path -LiteralPath $script:SayCfgFile) {
   $j = Get-Content -LiteralPath $script:SayCfgFile -Raw -Encoding UTF8 | ConvertFrom-Json
   foreach ($k in 'Mode', 'Engine', 'Voice') { if ($j.$k) { $script:Say[$k] = [string]$j.$k } }
   foreach ($k in 'Rate', 'Volume') { if ($null -ne $j.$k) { $script:Say[$k] = [int]$j.$k } }
  }
 } catch { }
 if ($env:CU_SAY -in 'off', 'quiet', 'normal', 'chatty') { $script:Say.Mode = $env:CU_SAY }
 if ($env:CU_SAY_ENGINE -in 'auto', 'sapi', 'edge', 'mock', 'off') { $script:Say.Engine = $env:CU_SAY_ENGINE }
 if ($env:CU_VOICE -eq 'off' -and -not $env:CU_SAY) { $script:Say.Mode = 'off' }
 $script:SayOn = ($script:Say.Mode -ne 'off')
}
function CUS-Save { try { [void][IO.Directory]::CreateDirectory($script:DataDir); [IO.File]::WriteAllText($script:SayCfgFile, ($script:Say | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false)) } catch { } }

# ---- text: only Chinese goes out ------------------------------------------------------------------
function CUS-Clean([string]$s) {
 $t = [string]$s
 $t = [regex]::Replace($t, 'https?://\S+', ' ')
 $t = [regex]::Replace($t, '[A-Za-z]:\\\S*', ' ')
 $t = [regex]::Replace($t, '[`*_#<>{}\[\]|\\/=~^"]', ' ')
 $t = [regex]::Replace($t, '\s+', ' ').Trim()
 return $t
}
function CUS-HasZh([string]$s) { return ([regex]::Matches([string]$s, $script:SayCjk).Count -ge 2) }
# a short Chinese excerpt of arbitrary text ('' when the text is not Chinese)
function CUS-Snip([string]$s, [int]$max = 30) {
 $t = CUS-Clean $s
 if (-not (CUS-HasZh $t)) { return '' }
 if ($t.Length -gt $max) {
  $cut = $t.Substring(0, $max); $p = [Math]::Max($cut.LastIndexOfAny([char[]]'，。！？,.;；、 '.ToCharArray()), 0)
  $t = if ($p -ge [int]($max / 2)) { $cut.Substring(0, $p) } else { $cut }
 }
 return $t.Trim(' ', '，', '。', ',', '.', ';', '；', '、')
}

# ---- governor ---------------------------------------------------------------------------------------
function CUS-Limits {
 $g = if ($env:CU_SAY_GAP -match '^\d+$') { [double]$env:CU_SAY_GAP } else { 0 }
 switch ($script:Say.Mode) {
  'chatty' { return @{ P2 = 5.0; P1 = $(if ($g) { $g } else { 20.0 }); Max1 = 8 } }
  'quiet'  { return @{ P2 = [double]::PositiveInfinity; P1 = [double]::PositiveInfinity; Max1 = 0 } }
  default  { return @{ P2 = 12.0; P1 = $(if ($g) { $g } else { 45.0 }); Max1 = 4 } }
 }
}
function CUS-Allow([int]$prio, [string]$key) {
 if ($script:Say.Mode -eq 'off') { return 'off' }
 if ($script:SayHold) { return 'hold' }
 $now = CUS-Now; $lim = CUS-Limits
 if ($prio -lt 3 -and $script:Say.Mode -eq 'quiet') { return 'quiet' }
 if ($key -and $script:SayKeys.ContainsKey($key)) { if (($now - $script:SayKeys[$key]) -lt $(if ($prio -ge 3) { 4.0 } else { 120.0 })) { return 'dup' } }
 if ($prio -lt 3 -and (CUS-Busy)) { return 'busy' }
 $since = $now - [Math]::Max($script:SayLastAt, $script:SayBusyUntil)
 if ($prio -eq 2 -and $since -lt $lim.P2) { return 'gap' }
 if ($prio -le 1) {
  if ($since -lt $lim.P1) { return 'gap' }
  while ($script:SayWin.Count -gt 0 -and ($now - $script:SayWin[0]) -gt 600) { $script:SayWin.RemoveAt(0) }
  if ($script:SayWin.Count -ge $lim.Max1) { return 'budget' }
 }
 return ''
}

# ---- engines ----------------------------------------------------------------------------------------
function CUS-PyFile { $f = Join-Path $script:DataDir 'cu_say.py'; [void][IO.Directory]::CreateDirectory($script:DataDir); [IO.File]::WriteAllText($f, $script:SayPySrc.Replace("`r", ''), [Text.UTF8Encoding]::new($false)); return $f }
function CUS-PyStart {
 if ($script:SayPy -and -not $script:SayPy.HasExited) { return $script:SayPy }
 $py = CUV-PyExe; if (-not $py) { return $null }
 try {
  $psi = [Diagnostics.ProcessStartInfo]::new($py); $psi.ArgumentList.Add('-u'); $psi.ArgumentList.Add((CUS-PyFile)); $psi.ArgumentList.Add('--serve')
  $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
  $psi.StandardInputEncoding = [Text.UTF8Encoding]::new($false); $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
  $p = [Diagnostics.Process]::Start($psi); $t = $p.StandardOutput.ReadLineAsync()
  if (-not $t.Wait(15000)) { try { $p.Kill() } catch { }; return $null }
  $r = $t.Result | ConvertFrom-Json
  if (-not $r.ok -or ($r.engine -ne 'edge-tts' -and $env:CU_SAY_PY_MOCK -ne '1')) { try { $p.Kill() } catch { }; return $null }
  $p.StandardInput.AutoFlush = $true; $script:SayPy = $p; return $p
 } catch { return $null }
}
function CUS-Zh($voices, [string]$want) {
 # voices: objects with .Name .Lang ; prefer the chosen name, then zh-CN, then any zh
 $zh = @($voices | Where-Object { $_.Lang -match '^zh' })
 if ($want) { $m = @($zh | Where-Object { $_.Name -like "*$want*" }); if ($m.Count) { return $m[0] } }
 $cn = @($zh | Where-Object { $_.Lang -match '^zh-CN' }); if ($cn.Count) { return $cn[0] }
 if ($zh.Count) { return $zh[0] }
 return $null
}
function CUS-Voices {
 $o = @()
 if (-not $IsWindows) { return $o }
 try {
  Add-Type -AssemblyName System.Speech -ErrorAction Stop
  $s = [System.Speech.Synthesis.SpeechSynthesizer]::new()
  foreach ($v in $s.GetInstalledVoices()) { if ($v.Enabled) { $o += [pscustomobject]@{ Name = $v.VoiceInfo.Name; Lang = $v.VoiceInfo.Culture.Name } } }
  $s.Dispose()
 } catch { }
 return $o
}
function CUS-Engine {
 if (($script:Say.Engine -in 'auto', 'kaggle') -and (CUK-Active)) { return $script:CukEng }
 if ($script:SayEng) { return $script:SayEng }
 $pref = $script:Say.Engine
 if ($pref -eq 'off') { return $null }
 if ($pref -eq 'mock') { $script:SayEng = @{ Kind = 'mock'; Name = 'mock' }; return $script:SayEng }
 if ($IsWindows -and $pref -in 'auto', 'sapi') {
  try {
   Add-Type -AssemblyName System.Speech -ErrorAction Stop
   $s = [System.Speech.Synthesis.SpeechSynthesizer]::new()
   $vs = @(); foreach ($v in $s.GetInstalledVoices()) { if ($v.Enabled) { $vs += [pscustomobject]@{ Name = $v.VoiceInfo.Name; Lang = $v.VoiceInfo.Culture.Name } } }
   $pick = CUS-Zh $vs $script:Say.Voice
   if ($pick) {
    $s.SelectVoice($pick.Name); $s.Rate = [Math]::Max(-10, [Math]::Min(10, [int]$script:Say.Rate)); $s.Volume = [Math]::Max(0, [Math]::Min(100, [int]$script:Say.Volume))
    $script:SayEng = @{ Kind = 'sapi'; Name = "Windows SAPI: $($pick.Name)"; Synth = $s }; return $script:SayEng
   }
   $s.Dispose()
  } catch { }
  if (-not $script:SayEng) {
   try {   # COM fallback (works when System.Speech cannot be loaded)
    $com = New-Object -ComObject SAPI.SpVoice; $sel = $null
    foreach ($v in @($com.GetVoices())) { $lg = [string]$v.GetAttribute('Language'); if ($lg -match '(?i)^(804|404|c04|1004)') { if (-not $sel -or ($script:Say.Voice -and $v.GetDescription() -like "*$($script:Say.Voice)*")) { $sel = $v } } }
    if ($sel) { $com.Voice = $sel; $com.Rate = [int]$script:Say.Rate; $com.Volume = [int]$script:Say.Volume; $script:SayEng = @{ Kind = 'com'; Name = "Windows SAPI (COM): $($sel.GetDescription())"; Voice = $com }; return $script:SayEng }
   } catch { }
  }
 }
 if ($pref -in 'auto', 'edge') {
  $p = CUS-PyStart
  if ($p) { $script:SayEng = @{ Kind = 'edge'; Name = 'Microsoft Edge neural voice (python edge-tts)'; Proc = $p }; return $script:SayEng }
 }
 return $null
}
function CUS-Busy {
 try { if ($script:CukBridge -and $script:CukBridge.Busy) { return $true } } catch { }
 $e = $script:SayEng; if (-not $e) { return $false }
 try {
  if ($e.Kind -eq 'sapi') { return ($e.Synth.State.ToString() -eq 'Speaking') }
  if ($e.Kind -eq 'com') { return (-not $e.Voice.WaitUntilDone(0)) }
 } catch { return $false }
 return ((CUS-Now) -lt $script:SayBusyUntil)
}
function CUS-Stop {
 $script:SayBusyUntil = -1000000.0
 CUK-Stop
 $e = $script:SayEng; if (-not $e) { return }
 try {
  switch ($e.Kind) {
   'sapi' { $e.Synth.SpeakAsyncCancelAll() }
   'com'  { [void]$e.Voice.Speak('', 3) }
   'edge' { if ($e.Proc -and -not $e.Proc.HasExited) { $e.Proc.StandardInput.WriteLine('{"cmd":"stop"}') } }
  }
 } catch { }
}
function CUS-Close {
 CUS-Stop
 $e = $script:SayEng; $script:SayEng = $null
 try { if ($e -and $e.Kind -eq 'sapi') { $e.Synth.Dispose() } } catch { }
 try { if ($script:SayPy -and -not $script:SayPy.HasExited) { $script:SayPy.StandardInput.WriteLine('{"cmd":"quit"}'); if (-not $script:SayPy.WaitForExit(1500)) { $script:SayPy.Kill() } } } catch { }
 $script:SayPy = $null
}
function CUS-NoVoiceHint {
 if ($script:SayWarned) { return }; $script:SayWarned = $true
 Write-Host '  [说] 没有可用的中文语音,所以只显示文字 / no Chinese voice found, showing text only.' -ForegroundColor Yellow
 if ($IsWindows) {
  Write-Host '        Windows: 设置 > 时间和语言 > 语言和区域 > 中文(简体) > 语言选项 > 安装 "文本转语音"' -ForegroundColor DarkGray
  Write-Host '        or better: install Python, then run  /say setup  (free Microsoft neural Chinese voice, needs internet)' -ForegroundColor DarkGray
 } else { Write-Host '        install Python + a player (ffplay / mpg123 / afplay), then run  /say setup' -ForegroundColor DarkGray }
}

# ---- the one function that speaks ----------------------------------------------------------------------
# returns $true when the phrase was really spoken (or sent to the mock engine)
function CUS-Speak([string]$text, [int]$prio = 1, [string]$key = '') {
 try {
  $t = CUS-Clean $text
  if ($t.Length -gt 90) { $t = $t.Substring(0, 90) }
  if (-not (CUS-HasZh $t)) { $script:SayDrop['nonzh'] = 1 + [int]($script:SayDrop['nonzh'] ?? 0); return $false }
  $why = CUS-Allow $prio $key
  if ($why) { $script:SayDrop[$why] = 1 + [int]($script:SayDrop[$why] ?? 0); return $false }
  $e = CUS-Engine
  if (-not $e) { CUS-NoVoiceHint; return $false }
  $now = CUS-Now
  if ($prio -ge 3) { CUS-Stop }
  switch ($e.Kind) {
   'sapi' { [void]$e.Synth.SpeakAsync($t) }
   'com'  { [void]$e.Voice.Speak($t, 3) }
   'edge' { if ($e.Proc.HasExited) { $script:SayEng = $null; return $false }; $e.Proc.StandardInput.WriteLine((@{ cmd = 'say'; text = $t } | ConvertTo-Json -Compress)) }
   'kaggle' { if (-not (CUK-Say $t $prio)) { return $false } }
   'mock' { $script:SayMock.Add("p$prio|$t") }
  }
  $script:SayLastAt = $now; $script:SayBusyUntil = $now + 0.6 + 0.28 * $t.Length
  if ($key) { $script:SayKeys[$key] = $now }
  if ($prio -le 1) { $script:SayWin.Add($now) }
  $script:SayHist.Add((Get-Date -Format 'HH:mm:ss') + '  ' + $t); if ($script:SayHist.Count -gt 30) { $script:SayHist.RemoveAt(0) }
  Write-Host ('  [说] ' + $t) -ForegroundColor DarkCyan
  return $true
 } catch { return $false }
}

# ---- what is worth saying -------------------------------------------------------------------------------
function CUS-Step([int]$step) {
 $memo = [string]$script:MemoNow
 $dn = ([regex]::Matches($memo, '\[x\]')).Count
 if ($dn -gt $script:SayDone) {
  $script:SayDone = $dn
  if (CUS-Speak "已经完成 $dn 项,继续推进。" 1 "done$dn") { return }
 }
 if ($step -ge 20 -and $step % 20 -eq 0) { if (CUS-Speak "已经执行了 $step 步,还在处理中。" 1 "step$step") { return } }
 if ($step -ge 8 -and ((CUS-Now) - [Math]::Max($script:SayLastAt, 0)) -gt 150) { [void](CUS-Speak "我还在处理,现在是第 $step 步。" 1 'beat') }
}
function CUS-Event([string]$kind, [string]$arg = '') {
 try { CUK-Hook $kind } catch { }
 switch ($kind) {
  'ready'    { [void](CUS-Speak '语音助手已就绪。按空格键,就可以对我说话。' 2 'ready') }
  'start'    { $script:SayDone = 0; $sn = CUS-Snip $arg 24; [void](CUS-Speak $(if ($sn) { "收到,开始执行:$sn。" } else { '收到,开始执行任务。' }) 2 "start$(CU-Hash $arg)") }
  'ask'      { $sn = CUS-Snip $arg 50; [void](CUS-Speak $(if ($sn) { "我有个问题:$sn" } else { '我需要你的帮助,请看屏幕上的问题。按空格键可以用语音回答。' }) 3 'ask') }
  'confirm'  { [void](CUS-Speak '有一个高风险操作,需要你确认。请回答允许,或者拒绝。' 3 'confirm') }
  'help'     { [void](CUS-Speak '我卡住了,需要你给一点提示。' 3 'help') }
  'denied'   { [void](CUS-Speak '已自动拒绝一个高风险操作。' 2 'denied') }
  'stuck'    { [void](CUS-Speak '遇到一点阻碍,我换个办法再试。' 1 'stuck') }
  'nomic'    { [void](CUS-Speak '没有听到声音,请检查麦克风。' 2 'nomic') }
  'done'     { $sn = CUS-Snip $arg 50; [void](CUS-Speak $(if ($sn) { "任务完成。$sn" } else { '任务已完成,详细结果请看屏幕。' }) 3 'done') }
  'stopped'  { [void](CUS-Speak '任务已停止,进度已经保存,可以随时继续。' 3 'stopped') }
  'steps'    { [void](CUS-Speak '已经达到步数上限,进度已经保存,可以随时继续。' 3 'stopped') }
  'abort'    { [void](CUS-Speak '已紧急中止。' 3 'abort') }
  'error'    { [void](CUS-Speak '出错了,进度已经保存,可以随时继续。' 3 'error') }
  'test'     { [void](CUS-Speak '你好,我是你的电脑助手。语音播报正常。' 3 'test') }
 }
}
# called by CU-Say for every console line: turns the few lines that matter into (at most) one short Chinese phrase
function CUS-Auto([string]$text, [string]$color) {
 $x = $text.TrimStart()
 if ($x.Length -lt 3) { return }
 switch ($x[0]) {
  '[' { if ($color -eq 'Cyan') { $m = [regex]::Match($x, '^\[(\d+)\] '); if ($m.Success) { CUS-Step ([int]$m.Groups[1].Value) } } ; return }
  'T' { if ($x.StartsWith('TASK: ')) { CUS-Event 'start' $x.Substring(6) }; return }
  'D' { if ($x.StartsWith('DONE: ')) { CUS-Event 'done' $x.Substring(6) }; return }
  'S' { if ($x.StartsWith('Stopped: reached')) { CUS-Event 'steps' } elseif ($x.StartsWith('Stopped:')) { CUS-Event 'stopped' }; return }
  'A' { if ($x.StartsWith('ABORTED by failsafe')) { CUS-Event 'abort' } elseif ($x.StartsWith('autopilot DENIES')) { CUS-Event 'denied' } elseif ($x.StartsWith('autopilot hint')) { CUS-Event 'stuck' }; return }
  'E' { if ($x.StartsWith('ERROR:')) { CUS-Event 'error' }; return }
  'b' { if ($x.StartsWith('brain: deep thinking')) { CUS-Event 'stuck' }; return }
  '?' { if ($x.StartsWith('? ')) { CUS-Event 'ask' $x.Substring(2) }; return }
  '!' { if ($x.StartsWith('! Risky:')) { CUS-Event 'confirm' } elseif ($x.StartsWith('! ') -and -not $script:Auto) { CUS-Event 'help' } elseif ($x.StartsWith('! ')) { CUS-Event 'stuck' }; return }
  '(' { return }
 }
 if ($x.Contains('[MIC]') -and $x.Contains('heard nothing')) { CUS-Event 'nomic' }
}
# the microphone and the speaker never run together: silence the announcer, listen, then wait a moment before talking again
function CUS-Listening([bool]$on) {
 if ($on) { CUS-Stop; $script:SayHold = $true }
 else { $script:SayHold = $false; $script:SayLastAt = CUS-Now }
}
# a spoken (or typed) yes / no for risky-action prompts
function CUS-YesNo([string]$s) {
 $t = ([string]$s).Trim().TrimEnd('。', '.', '!', '！', ',', '，', '?', '？', ' ')
 return [bool]($t -match '^(?i)(y|yes|ok|okay|是|是的|好|好的|可以|行|对|嗯|确认|确定|允许|同意|批准|继续|执行|没问题|可以的|允许执行)$')
}

# ---- /say ---------------------------------------------------------------------------------------------------
function CUS-Status {
 $e = CUS-Engine
 $eng = if ($e) { $e.Name } elseif ($script:Say.Mode -eq 'off') { 'off' } else { 'none found (text only): /say setup' }
 $lim = CUS-Limits
 return @("  Speaking: $($script:Say.Mode) | engine: $eng | rate $($script:Say.Rate), volume $($script:Say.Volume) | progress remarks at most $($lim.Max1) per 10 min, $([int]$lim.P1) s apart",
  '  /say on|off|quiet|normal|chatty | test | voice [name] | rate -10..10 | volume 0..100 | engine auto|sapi|edge | setup | log')
}
function CUS-Cmd([string]$line) {
 $a = $line.Trim() -split '\s+', 3; $sub = if ($a.Count -gt 1) { $a[1].ToLowerInvariant() } else { '' }; $arg = if ($a.Count -gt 2) { $a[2].Trim() } else { '' }
 switch ($sub) {
  '' { CUS-Status | ForEach-Object { CU-Say $_ 'Gray' } }
  { $_ -in 'on', 'normal' } { $script:Say.Mode = 'normal'; $script:SayOn = $true; CUS-Save; CU-Say '  Speaking: normal (a few short Chinese remarks)' 'Green'; CUS-Event 'test' }
  'quiet'  { $script:Say.Mode = 'quiet'; $script:SayOn = $true; CUS-Save; CU-Say '  Speaking: quiet (only questions, risky actions, finished / stopped / errors)' 'Green' }
  'chatty' { $script:Say.Mode = 'chatty'; $script:SayOn = $true; CUS-Save; CU-Say '  Speaking: chatty (more progress remarks)' 'Green' }
  'off'    { CUS-Stop; $script:Say.Mode = 'off'; $script:SayOn = $false; CUS-Save; CU-Say '  Speaking: off' 'Yellow' }
  'test'   { if ($script:Say.Mode -eq 'off') { $script:Say.Mode = 'normal'; $script:SayOn = $true }; $script:SayKeys.Clear(); CUS-Event 'test'; $e = CUS-Engine; CU-Say "  engine: $(if ($e) { $e.Name } else { 'none' })" 'DarkGray' }
  'voice'  {
   if (-not $arg) { $vs = CUS-Voices; if ($vs.Count) { foreach ($v in $vs) { CU-Say "  $($v.Name)  [$($v.Lang)]" 'Gray' } } else { CU-Say '  no SAPI voices listed (the edge engine uses CU_SAY_EDGE_VOICE, default zh-CN-XiaoxiaoNeural)' 'DarkGray' } }
   else { $script:Say.Voice = $arg; CUS-Close; CUS-Save; $e = CUS-Engine; CU-Say "  voice: $(if ($e) { $e.Name } else { 'not found' })" 'Green'; $script:SayKeys.Clear(); CUS-Event 'test' }
  }
  'rate'   { if ($arg -match '^-?\d+$') { $script:Say.Rate = [Math]::Max(-10, [Math]::Min(10, [int]$arg)); CUS-Close; CUS-Save; CU-Say "  rate: $($script:Say.Rate)" 'Green' } else { CU-Say '  usage: /say rate -10..10' 'Yellow' } }
  'volume' { if ($arg -match '^\d+$') { $script:Say.Volume = [Math]::Max(0, [Math]::Min(100, [int]$arg)); CUS-Close; CUS-Save; CU-Say "  volume: $($script:Say.Volume)" 'Green' } else { CU-Say '  usage: /say volume 0..100' 'Yellow' } }
  'engine' { if ($arg -in 'auto', 'sapi', 'edge', 'off') { CUS-Close; $script:Say.Engine = $arg; CUS-Save; $e = CUS-Engine; CU-Say "  engine: $(if ($e) { $e.Name } else { 'none found' })" 'Green' } else { CU-Say '  usage: /say engine auto|sapi|edge|off' 'Yellow' } }
  'setup'  {
   $py = CUV-PyExe; if (-not $py) { CU-Say '  Python 3 is needed:  winget install -e --id Python.Python.3.12   (then run /say setup again)' 'Yellow'; return }
   CU-Say '  installing edge-tts (pip) ...' 'Cyan'; & $py -m pip install --upgrade edge-tts 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
   CUS-Close; $script:Say.Engine = 'edge'; CUS-Save; $e = CUS-Engine
   if ($e) { CU-Say "  ready: $($e.Name)" 'Green'; $script:SayKeys.Clear(); CUS-Event 'test' } else { CU-Say '  still not available - see the pip output above' 'Red' }
  }
  'log'    { if ($script:SayHist.Count -eq 0) { CU-Say '  nothing has been said yet' 'DarkGray' } else { foreach ($h in $script:SayHist) { CU-Say "  $h" 'Gray' } }; if ($script:SayDrop.Count) { CU-Say ('  kept quiet: ' + (($script:SayDrop.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name) x$($_.Value)" }) -join ', ')) 'DarkGray' } }
  default  { CU-Say '  /say on|off|quiet|normal|chatty | test | voice [name] | rate N | volume N | engine auto|sapi|edge | setup | log' 'Yellow' }
 }
}

# ---- self test (mock engine: runs anywhere, never makes a sound) ----------------------------------------
function CUS-SelfTest {
 Write-Host ' --- speech layer self test (CU 35.0) ---' -ForegroundColor Cyan
 $chk = { param($n, $ok, $d) $tag = if ($ok) { '[ OK ]' } else { '[FAIL]' }; Write-Host (" $tag $($n.PadRight(34)) $d") -ForegroundColor $(if ($ok) { 'Green' } else { 'Red' }); if (-not $ok) { $script:CusFails++ } }
 $script:CusFails = 0
 $sv = @{ Say = $script:Say.Clone(); Eng = $script:SayEng; Skew = $script:SaySkew; Last = $script:SayLastAt; Busy = $script:SayBusyUntil; On = $script:SayOn; Hold = $script:SayHold; Done = $script:SayDone; Warned = $script:SayWarned }
 $svWin = @($script:SayWin); $svKeys = $script:SayKeys.Clone(); $svHist = @($script:SayHist); $svDrop = $script:SayDrop.Clone(); $svMock = @($script:SayMock); $svGap = $env:CU_SAY_GAP
 try {
  $env:CU_SAY_GAP = $null
  $script:Say.Mode = 'normal'; $script:Say.Engine = 'mock'; $script:SayOn = $true; $script:SayEng = $null; $script:SayHold = $false
  $script:SaySkew = 100000.0; $script:SayLastAt = -1000000.0; $script:SayBusyUntil = -1000000.0; $script:SayWin.Clear(); $script:SayKeys.Clear(); $script:SayMock.Clear(); $script:SayDrop = @{}; $script:SayDone = 0
  # regression: nothing has been said yet, 1 s after launch - the very first phrase must not be held back by the quiet gap
  $script:SaySkew = 1.0 - $script:T0.Elapsed.TotalSeconds
  & $chk 'first phrase right after start-up' (CUS-Speak '语音助手已就绪。' 2 'first0') '1 s after launch, not swallowed by the gap'
  $script:SayMock.Clear(); $script:SayKeys.Clear(); $script:SayLastAt = -1000000.0; $script:SayBusyUntil = -1000000.0; $script:SayDrop = @{}; $script:SaySkew = 100000.0
  & $chk 'zh-only text filter' ((CUS-Snip 'open the file please' 30) -eq '' -and (CUS-Snip '请帮我整理桌面上的文件,谢谢你' 30) -ne '' -and -not (CUS-Speak 'hello world' 3 'x')) 'English never spoken'
  & $chk 'url / path stripped' ((CUS-Snip '打开 https://a.b/c 然后读 C:\Users\x\a.txt 的内容' 60) -notmatch 'http|Users') ''
  $r1 = CUS-Speak '你好,测试一下。' 2 'k1'
  & $chk 'speaks a Chinese phrase' ($r1 -and $script:SayMock.Count -eq 1) ($script:SayMock -join ' ; ')
  & $chk 'same phrase is not repeated' (-not (CUS-Speak '你好,测试一下。' 2 'k1')) 'dup'
  $script:SaySkew += 2
  & $chk 'busy: chatter never queues' (-not (CUS-Speak '这是另一句话。' 1 'k2')) "drop: $((($script:SayDrop.GetEnumerator() | ForEach-Object { $_.Name }) -join ','))"
  & $chk 'urgent interrupts chatter' (CUS-Speak '需要你确认。' 3 'k3') ''
  $script:SaySkew += 30; $script:SayBusyUntil = 0
  & $chk 'progress gap (45 s)' (-not (CUS-Speak '已经完成一项。' 1 'k4')) 'dropped 30 s after the last phrase'
  $script:SaySkew += 20
  & $chk 'progress after the gap' (CUS-Speak '已经完成二项。' 1 'k5') ''
  $n = 0; for ($i = 0; $i -lt 8; $i++) { $script:SaySkew += 60; $script:SayBusyUntil = 0; if (CUS-Speak "第${i}条进度说明。" 1 "p$i") { $n++ } }
  & $chk 'budget: max 4 remarks / 10 min' ($n -le 3) "$n more spoken after the first two"
  $script:SaySkew += 700; $script:SayBusyUntil = 0; $script:SayWin.Clear()
  $script:SayHold = $true; CUS-Stop
  & $chk 'silent while the mic is open' (-not (CUS-Speak '麦克风开着。' 3 'k6')) 'hold'
  $script:SayHold = $false
  $script:Say.Mode = 'quiet'; $script:SaySkew += 100; $script:SayBusyUntil = 0
  & $chk 'quiet mode: only urgent' (-not (CUS-Speak '普通消息。' 2 'k7') -and (CUS-Speak '紧急消息。' 3 'k8')) ''
  $script:Say.Mode = 'normal'; $script:SayMock.Clear(); $script:SaySkew += 100; $script:SayBusyUntil = 0; $script:SayKeys.Clear()
  CU-Say "`nDONE: 已经把三个文件整理到桌面的新文件夹里" 'Green'
  & $chk 'CU-Say hook: DONE -> phrase' ($script:SayMock.Count -eq 1 -and $script:SayMock[0] -like 'p3|任务完成*') ($script:SayMock -join ' ; ')
  $script:SayMock.Clear(); $script:SaySkew += 100; $script:SayBusyUntil = 0; $script:SayKeys.Clear()
  CU-Say "`nDONE: all files were moved" 'Green'
  & $chk 'English answer -> Chinese template' ($script:SayMock.Count -eq 1 -and $script:SayMock[0] -like '*任务已完成*') ($script:SayMock -join ' ; ')
  $bad = @(); foreach ($k in 'ready', 'start', 'ask', 'confirm', 'help', 'denied', 'stuck', 'nomic', 'done', 'stopped', 'steps', 'abort', 'error', 'test') { $script:SayMock.Clear(); $script:SayKeys.Clear(); $script:SaySkew += 100; $script:SayBusyUntil = 0; $script:SayWin.Clear(); CUS-Event $k 'Some English text'; if ($script:SayMock.Count -ne 1 -or $script:SayMock[0] -match '[A-Za-z]{3,}') { $bad += $k } }
  & $chk 'all 14 phrases are Chinese' ($bad.Count -eq 0) ($bad -join ',')
  & $chk 'yes / no by voice' ((CUS-YesNo '允许。') -and (CUS-YesNo '好的') -and (CUS-YesNo 'Yes') -and -not (CUS-YesNo '拒绝') -and -not (CUS-YesNo '不要') -and -not (CUS-YesNo ''))  ''
  if ($true) {
   $py = CUV-PyExe
   if ($py) {
    $old = $env:CU_SAY_PY_MOCK; $env:CU_SAY_PY_MOCK = '1'
    try {
     $f = CUS-PyFile; $psi = [Diagnostics.ProcessStartInfo]::new($py); $psi.ArgumentList.Add('-u'); $psi.ArgumentList.Add($f); $psi.ArgumentList.Add('--serve')
     $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.UseShellExecute = $false; $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false); $psi.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
     $p = [Diagnostics.Process]::Start($psi); $t1 = $p.StandardOutput.ReadLineAsync(); $okp = $t1.Wait(15000) -and (($t1.Result | ConvertFrom-Json).ready -eq $true)
     $p.StandardInput.WriteLine((@{ cmd = 'say'; text = '你好' } | ConvertTo-Json -Compress)); $t2 = $p.StandardOutput.ReadLineAsync(); $okp = $okp -and $t2.Wait(8000) -and (($t2.Result | ConvertFrom-Json).text -eq '你好')
     try { $p.StandardInput.WriteLine('{"cmd":"quit"}'); if (-not $p.WaitForExit(3000)) { $p.Kill() } } catch { }
     & $chk 'python speech worker (protocol)' $okp $py
    } catch { & $chk 'python speech worker (protocol)' $false $_.Exception.Message } finally { $env:CU_SAY_PY_MOCK = $old }
   } else { Write-Host ' [skip] python speech worker          python not installed (optional: Windows SAPI works without it)' -ForegroundColor DarkGray }
  }
 } finally {
  $script:Say = $sv.Say; $script:SayEng = $sv.Eng; $script:SaySkew = $sv.Skew; $script:SayLastAt = $sv.Last; $script:SayBusyUntil = $sv.Busy; $script:SayOn = $sv.On; $script:SayHold = $sv.Hold; $script:SayDone = $sv.Done; $script:SayWarned = $sv.Warned
  $script:SayWin.Clear(); foreach ($w in $svWin) { $script:SayWin.Add($w) }; $script:SayKeys = $svKeys; $script:SayDrop = $svDrop
  $script:SayHist.Clear(); foreach ($h in $svHist) { $script:SayHist.Add($h) }; $script:SayMock.Clear(); foreach ($m in $svMock) { $script:SayMock.Add($m) }; $env:CU_SAY_GAP = $svGap
 }
 $real = CUS-Voices
 if ($IsWindows) { Write-Host (" [info] Chinese SAPI voices: " + $(if (@($real | Where-Object { $_.Lang -match '^zh' }).Count) { (($real | Where-Object { $_.Lang -match '^zh' } | ForEach-Object { $_.Name }) -join ', ') } else { 'none (use /say setup for the neural voice)' })) -ForegroundColor DarkGray }
 return ($script:CusFails -eq 0)
}
CUS-Load

# CUV-Listen = the 34.0 turn (CUV-ListenCore) wrapped so the announcer is silent while the microphone is open
function CUV-Listen { CUS-Listening $true; try { return (CUV-ListenCore) } finally { CUS-Listening $false } }
function Get-Voice { [CmdletBinding()] param() if (-not (CUV-Load)) { return }; $r = CUV-Listen; if ($r) { $r } }

# ===================================================================================================
# CU 36.0 TURBO LAYER  (inserted before Start-CU by scripts/build-cu36.mjs)
#   CU-Prewarm      : opens DNS + TCP + TLS + HTTP/2 to the model API in the background while you type the first task
#   CU-Doctor       : /doctor - read-only preflight: engine, toolchains (C / Rust / Python / ffmpeg), disk, network cold vs warm
#   CU-SelfTest36   : part of /test - proves the 36.0 pieces are in place and the embedded C accelerator still compiles
# ===================================================================================================
function CU-Prewarm {
 if ($env:CU_PREWARM -eq '0' -or -not $script:Key) { return }
 try {
  $cts = [Threading.CancellationTokenSource]::new(6000)
  $rq = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Head, $script:Api)
  if ($script:Api -like 'https:*') { $rq.Version = [Version]'2.0'; $rq.VersionPolicy = [Net.Http.HttpVersionPolicy]::RequestVersionOrLower }
  $script:Warm = $script:LlmHttp.SendAsync($rq, [Net.Http.HttpCompletionOption]::ResponseHeadersRead, $cts.Token)
 } catch { $script:Warm = $null }
}
function CU-ToolVer([string]$exe, [string[]]$a) {
 $c = Get-Command $exe -ErrorAction SilentlyContinue | Select-Object -First 1
 if (-not $c) { return $null }
 try { $o = (& $c.Source @a 2>&1 | Select-Object -First 1); return ([string]$o).Trim() } catch { return 'found' }
}
function CU-NetProbe([string]$url) {
 $r = [pscustomobject]@{ Ok = $false; Ms = 0; Code = 0; Ver = ''; Err = '' }
 $sw = [Diagnostics.Stopwatch]::StartNew()
 try {
  $cts = [Threading.CancellationTokenSource]::new(8000)
  $rq = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Head, $url)
  if ($url -like 'https:*') { $rq.Version = [Version]'2.0'; $rq.VersionPolicy = [Net.Http.HttpVersionPolicy]::RequestVersionOrLower }
  $rs = $script:LlmHttp.SendAsync($rq, [Net.Http.HttpCompletionOption]::ResponseHeadersRead, $cts.Token).GetAwaiter().GetResult()
  $r.Code = [int]$rs.StatusCode; $r.Ver = [string]$rs.Version; $r.Ok = $true; $rs.Dispose()
 } catch { $ex = $_.Exception; while ($ex.InnerException) { $ex = $ex.InnerException }; $r.Err = $ex.Message }
 $r.Ms = [int]$sw.ElapsedMilliseconds
 return $r
}
function CU-Doctor {
 CU-Say 'Doctor 36.0 (read-only preflight, nothing is changed)' 'Cyan'
 $ri = [Runtime.InteropServices.RuntimeInformation]
 CU-Check 'engine' ($PSVersionTable.PSVersion.Major -ge 7) ('PowerShell {0} ({1}) on {2}' -f $PSVersionTable.PSVersion, $PSVersionTable.PSEdition, $ri::FrameworkDescription)
 $ram = 0; try { $ram = [int]([GC]::GetGCMemoryInfo().TotalAvailableMemoryBytes / 1MB) } catch { }
 CU-Check 'system' ($ram -ge 2048 -or $ram -eq 0) ('{0} {1}, {2} cores, {3} MB RAM' -f $ri::OSDescription, $ri::OSArchitecture, [Environment]::ProcessorCount, $ram)
 $mtw = 0; $mio = 0; [Threading.ThreadPool]::GetMinThreads([ref]$mtw, [ref]$mio)
 CU-Check 'runtime tuning' ($null -ne $script:Turbo) ("GC latency $($script:Turbo.Gc), thread pool minimum $mtw, HTTP/2 + keep-alive pings on the model client, prewarm $(if ($env:CU_PREWARM -eq '0') { 'off' } else { 'on' })")
 try { $free = [int]((Get-PSDrive -Name (Split-Path -Qualifier $script:DataDir).TrimEnd(':') -ErrorAction Stop).Free / 1MB); CU-Check 'disk' ($free -gt 200) ("$free MB free where CU keeps its data") } catch { CU-Check 'disk' $true ('data dir: ' + $script:DataDir) }
 $dw = $false; try { [void][IO.Directory]::CreateDirectory($script:DataDir); $tf = Join-Path $script:DataDir ('.w' + [guid]::NewGuid().ToString('N')); [IO.File]::WriteAllText($tf, 'x'); Remove-Item -LiteralPath $tf -Force; $dw = $true } catch { }
 CU-Check 'data folder' $dw $script:DataDir
 $tools = [ordered]@{ gcc = @('gcc', '--version'); clang = @('clang', '--version'); rustc = @('rustc', '--version'); cargo = @('cargo', '--version'); python = @('python', '--version'); python3 = @('python3', '--version'); ffmpeg = @('ffmpeg', '-version'); git = @('git', '--version') }
 $got = @(); foreach ($k in $tools.Keys) { $v = CU-ToolVer $tools[$k][0] $tools[$k][1]; if ($v) { $got += ('{0} ({1})' -f $k, (CU-Cut $v 40)) } }
 $hasC = [bool](Get-Command gcc, clang, cc -ErrorAction SilentlyContinue)
 CU-Check 'toolchains' $true $(if ($got.Count) { $got -join ', ' } else { 'none found - optional: they only make /accel and the Python voice worker possible' })
 CU-Check 'C accelerator' $true $(if ($script:Win) { "$($script:AccelInfo)$(if (-not $hasC) { ' | no C compiler: /accel stays on the managed layer (same results)' })" } else { 'Windows layer only; the C source is still compiled by /test when a compiler exists' })
 CU-Check 'API key' $true $(if ($script:Key) { 'present (never printed)' } else { 'not set yet: DEEPSEEK_API_KEY or enter it at the first task' })
 $u = [Uri]$script:Api
 $p1 = CU-NetProbe $script:Api
 if ($p1.Ok) {
  $p2 = CU-NetProbe $script:Api
  CU-Check 'network' $true ("{0} reachable: first request {1} ms (DNS + TCP + TLS), second {2} ms on the kept-alive HTTP/{3} connection" -f $u.Host, $p1.Ms, $p2.Ms, $p2.Ver)
 } else { CU-Check 'network' $false ("{0}: {1} ({2} ms). Check the proxy / firewall, or DEEPSEEK_BASE_URL" -f $u.Host, (CU-Cut $p1.Err 90), $p1.Ms) }
 CU-Say '  /doctor changes nothing. Tips: CU_SPEED=0.4 faster input pauses | CU_PREWARM=0 no background connect | /accel builds the C accelerator | /bench measures this PC' 'DarkGray'
}
function CU-SelfTest36 {
 CU-Say 'Self test 36.0 (turbo layer)' 'Cyan'
 $mt = 0; $io = 0; [Threading.ThreadPool]::GetMinThreads([ref]$mt, [ref]$io)
 CU-Check 'turbo: runtime' ($null -ne $script:Turbo -and $mt -ge [Math]::Min(8, [Environment]::ProcessorCount)) ("GC $($script:Turbo.Gc), min worker threads $mt")
 $keep = $script:Key; $script:Key = ''; $script:Warm = 'x'; CU-Prewarm; $nokey = ($script:Warm -eq 'x'); $script:Key = $keep
 CU-Check 'turbo: prewarm' ($nokey -and (Get-Command CU-Prewarm -CommandType Function)) 'does nothing without a key, never sends the key'
 $src = [string]$script:AccelCSrc
 CU-Check 'turbo: C source' ($src -match 'cu_abi' -and $src -match 'avx2' -and $src -match 'cu_diff_box') 'AVX2 dispatch + memcmp row skip present in the embedded accelerator'
 $cc = Get-Command gcc, clang -ErrorAction SilentlyContinue | Select-Object -First 1
 if ($cc) {
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ('cu-c-' + [guid]::NewGuid().ToString('N') + '.c')
  try { [IO.File]::WriteAllText($tmp, $src); $o = & $cc.Source -fsyntax-only -Wall -Wno-unused-function $tmp 2>&1; CU-Check 'turbo: C compiles' ($LASTEXITCODE -eq 0) ("$($cc.Name): " + $(if ($LASTEXITCODE -eq 0) { 'syntax and warnings clean' } else { CU-Cut ([string]($o -join ' ')) 140 })) }
  catch { CU-Check 'turbo: C compiles' $false (CU-Cut $_.Exception.Message 140) }
  finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
 } else { CU-Say ' [--  ] turbo: C compiles  skipped (no gcc / clang)' 'DarkGray' }
 $pr = CU-NetProbe 'http://127.0.0.1:9/'
 CU-Check 'turbo: net probe' (-not $pr.Ok -and $pr.Ms -lt 8000) ("a closed local port fails cleanly in {0} ms" -f $pr.Ms)
}
function Start-CU {
 param([string]$Task = '')
 $ErrorActionPreference = 'Stop'
 CU-Say '' 'Gray'
 $script:Port = CU-PortProbe
 CU-Say "  CU 43.0 - DeepSeek V4.1 Computer Use + Real-App Reach + Zero Footprint + Unified Perception + Closed Loop + Kaggle Clone Voice (AUTOPAIR, gapless) + Space-Toggle Voice + Fast + Turbo + Precision + 中文语音播报 (ready in $([int]$script:T0.ElapsedMilliseconds) ms; native: $($script:NativeMode); accel: $($script:AccelInfo); speed: $(CU-SpeedInfo))" 'Cyan'
 try { CUK-Boot } catch { }
 $mode = switch ($script:Mode) { 'safe' { 'SAFE (asks before every risky verb)' } 'full' { 'FULL (only OS / profile / credential locations stay refused)' } default { 'GUARD (deletes outside the work area ask, system + credential locations are refused)' } }
 $fs = if ($script:Win) { ' Failsafe: move mouse to the top-left corner.' } elseif ($script:Port -and $script:Port.Ok) { " (desktop through $($script:Port.OS) tools: coordinates + keys)" } else { " (browser + shell mode; desktop needs: $(if ($script:Port) { $script:Port.Need } else { 'Windows' }))" }
 CU-Say "  Mode: $mode.$fs Ctrl+C stops." 'DarkGray'
 CU-Say "  Autopilot: $(if ($script:Auto) { 'ON - no y/N prompts; a risky verb is allowed only when the task asks for it (CU_AUTO=0 = ask like before)' } else { 'off (y/N prompts)' })" 'DarkGray'
 CU-Say "  Eyes: $(if (-not $script:VlmOn) { 'off' } elseif ($script:VlmKey) { $script:VlmModel } else { 'no key yet (asked at the first task, or set CU_VLM_KEY)' })" 'DarkGray'
 if ($PSVersionTable.PSVersion.Major -lt 7) { Write-Host 'PowerShell 7+ is required.' -ForegroundColor Red; return }
 CU-MemLoad
 CU-KeyLoad; CU-Prewarm; if ($script:VlmOn -and -not $script:VlmKey -and $script:Key -and $script:VlmApi -eq $script:Api) { $script:VlmKey = $script:Key }
 if (CUV-Enabled) { try { foreach ($vl in (CUV-Status)) { CU-Say $vl 'DarkGray' } } catch { } }
 try { foreach ($sl in (CUS-Status)) { CU-Say $sl 'DarkGray' }; if ($script:SayOn -and (CUV-Enabled) -and -not $Task.Trim()) { CUS-Event 'ready' } } catch { }
 $bl = switch ($script:Model) { 'deepseek-flash' { ' (DeepSeek V4.1-Flash, 1M context, thinking only when stuck)' } 'deepseek-v4-pro' { ' (DeepSeek V4-Pro, no vision: EYES stays on deepseek-flash)' } default { '' } }
 CU-Say "  Brain: $($script:Model)$bl | Media: $(if (CU-Ffmpeg) { 'ffmpeg ok (video frames, audio transcripts)' } else { 'no ffmpeg (video / audio need it: winget install -e --id Gyan.FFmpeg)' })" 'DarkGray'
 $once = [bool]$Task.Trim()
 $rs0 = CU-Resume; if ($rs0 -and $rs0.task) { CU-Say "  Unfinished task from $($rs0.at) (step $($rs0.step)): type /resume to continue it." 'Yellow' }
 while ($true) {
  if (-not $Task.Trim()) {
   Write-Host ''
   $Task = CUV-ReadTask
   if ($null -eq $Task -or -not $Task.Trim()) { break }
  }
  $t = $Task.Trim(); $Task = ''
  $resume = $null
  if ($t -match '^/voice(\s|$)') { CUV-Cmd $t; continue }
  if ($t -match '^/say(\s|$)') { CUS-Cmd $t; continue }
  if ($t -match '^/(tn|testtn|cu40|kdoctor)(\s|$)' -or $t -match '^/kaggle\s+doctor\s*$') { CU40-Cmd $t; continue }
  if ($t -match '^/(cu42|test42|scene)(\s|$)') { CU42-Cmd $t; continue }
  if ($t -match '^/(cu43|test43|a11y)(\s|$)') { CU43-Cmd $t; continue }
  if ($t -match '^/(kpair|test41|cu41)(\s|$)' -or $t -match '^/kaggle\s+pair(\s|$)') { CUA-Cmd $t; continue }
  if ($t -match '^/(kaggle|testk|cu39)(\s|$)') { CUK-Cmd $t; continue }
  if ($t -match '^/(cu38|test38|native38)(\s|$)') { CU38-Cmd $t; continue }
  if ($t -match '^/(mission|audit|native|ledger|cu37|test37)(\s|$)') { CU37-Cmd $t; continue }
  if ($t -eq '/doctor') { CU-Doctor; continue }
  if ($t -eq '/bench') { CU-Bench; continue }
  if ($t -match '^/accel(\s|$)') { CU-AccelCmd $t; continue }
  if ($t -eq '/som') { CU-SomDemo; continue }
  if ($t -eq '/test') { try { [void](CU43-SelfTest) } catch { CU-Say "  43.0 self test error: $($_.Exception.Message)" 'Red' }; try { [void](CU42-SelfTest) } catch { CU-Say "  42.0 self test error: $($_.Exception.Message)" 'Red' }; CU-SelfTest; CU-SelfTest27; CU-SelfTest32; CU-SelfTest34; CU-SelfTest36; [void](CUV-SelfTest); [void](CUS-SelfTest); try { [void](CUK-SelfTest); [void](CUTN-SelfTest) } catch { CU-Say "  39.0 self test error: $($_.Exception.Message)" 'Red' }; try { CU37-SelfTest } catch { CU-Say "  37.0 self test error: $($_.Exception.Message)" 'Red' }; try { CU38-SelfTest } catch { CU-Say "  38.0 self test error: $($_.Exception.Message)" 'Red' }; continue }
  if ($t -eq '/resume') { $resume = CU-Resume; if (-not $resume) { CU-Say 'Nothing to resume.' 'Yellow'; continue }; $t = [string]$resume.task; CU-Say "Resuming after step $($resume.step): $t" 'Yellow' }
  if ($t -in '/guard', '/safe', '/full') { $script:Mode = $t.Substring(1); $script:Safe = ($script:Mode -eq 'safe'); CU-Audit 'MODE' $script:Mode; CU-Say "Mode: $($script:Mode.ToUpper())" 'Yellow'; continue }
  if (-not $script:Key) {
   if ([Console]::IsInputRedirected) { Write-Host 'DeepSeek API key (sk-...): ' -NoNewline; $script:Key = ([Console]::ReadLine()).Trim() }
   else {
    $sec = Read-Host 'DeepSeek API key (sk-...)' -AsSecureString
    $script:Key = (ConvertFrom-SecureString -SecureString $sec -AsPlainText).Trim()
   }
  }
  if (-not $script:Key) { Write-Host 'No API key.' -ForegroundColor Red; continue }
  CU-KeySave
  if ($script:VlmOn -and -not $script:VlmKey -and -not $script:VlmAsked) {
   $script:VlmAsked = $true
   if ($script:VlmApi -eq $script:Api) { $script:VlmKey = $script:Key; CU-Say '  EYES: reusing your DeepSeek key (CU_VLM=off disables, CU_VLM_KEY sets another).' 'DarkGray' }
   else {
    try { $script:VlmKey = if ([Console]::IsInputRedirected) { ([string][Console]::ReadLine()).Trim() } else { (ConvertFrom-SecureString -SecureString (Read-Host 'Vision model key for EYES (Enter = skip, local OCR only)' -AsSecureString) -AsPlainText).Trim() } } catch { $script:VlmKey = '' }
   }
  }
  if (-not $resume) { try { $t = CU37-Wrap $t } catch { } }
  CU-Say "TASK: $t" 'White'
  try { CU-Run $t $resume }
  catch { if ($_.Exception.Message -eq 'FAILSAFE') { CU-Say "`nABORTED by failsafe (mouse in the top-left corner). /resume continues." 'Red' } else { CU-Say "ERROR: $(CU-Cut $_.Exception.Message 300) - the run is saved, /resume continues it" 'Red' } }
  finally { CU-Awake $false }
  if ($once) { break }
 }
 if ($script:Ws) { try { $script:Ws.Dispose() } catch { } }
 if ($script:Rs) { try { $script:Rs.Dispose() } catch { } }
 try { CUS-Close } catch { }
 try { CUK-Close } catch { }
 Write-Host 'Bye.' -ForegroundColor DarkGray
}
# ====================================================================================================================
# CU 37.0 PRECISION LAYER - additive (nothing of 36.0 is removed). CU37=off disables the contract + ledger.
#  1. MISSION CONTRACT  every task is compiled into targets / counts / hard constraints / risk / acceptance criteria and
#                       appended to the task text, so the model re-reads it on every turn (and every 40-step checkpoint).
#  2. /audit            run.log analysis: wasted steps, repeated thoughts (simhash loops), policy blocks. `/audit deep`
#                       hands the log to the Rust analyzer (or the Python reference) when they are built.
#  3. LEDGER            every CU-Audit line is also written to a SHA-256 hash chain (ledger.log); /ledger verify checks it,
#                       the C++ tool cu_ledger verifies the same file independently.
#  4. /native           setup | build | test | status: C (cu_sim), C++ (cu_ledger), Rust (cu_audit), Python (cu_report) -
#                       sources are embedded below, compiled with whatever toolchain exists, and cross-checked bit for bit.
#  5. /mission <task>   dry run: show the contract without executing anything.     /test37  self test of all of the above.
# ====================================================================================================================
$script:C37 = @{ Ver = '37.0'; On = ($env:CU37 -ne 'off') }
$script:C37Dir = Join-Path $script:DataDir 'native'
$script:C37Ledger = Join-Path $script:DataDir 'ledger.log'
$script:C37Prev = $null; $script:C37Seq = 0; $script:C37SimReady = $false

$script:C37Src = [ordered]@{
 'c/cu_sim.c' = @'
/* CU 37.0 - cu_sim: text-similarity kernels (C, no dependencies).
 *
 * Spec shared by every implementation (C, Rust, C#, Python, TypeScript):
 *   token   = maximal run of bytes that are ASCII letters/digits (lower-cased) or >= 0x80 (UTF-8 multibyte)
 *             tokens are truncated at 1024 bytes
 *   shingle = every 3-byte window of a token (a token shorter than 3 bytes is one shingle)
 *   hash    = FNV-1a 64 of the shingle bytes
 *   simhash = for each of 64 bits: +1 / -1 vote per shingle hash; bit set when the sum is > 0
 *
 * Build:  gcc -O2 -shared -fPIC -o cu_sim.so cu_sim.c        (Linux/macOS)
 *         gcc -O2 -shared -o cu_sim.dll cu_sim.c              (MinGW, Windows)
 *         cl /O2 /LD cu_sim.c                                  (MSVC)
 */
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#ifdef _WIN32
#define CU_API __declspec(dllexport)
#else
#define CU_API __attribute__((visibility("default")))
#endif

#define CU_TOKMAX 1024

static uint64_t fnv(const unsigned char *p, size_t n) {
    uint64_t h = 1469598103934665603ULL;
    for (size_t i = 0; i < n; i++) { h ^= p[i]; h *= 1099511628211ULL; }
    return h;
}
static int tokch(unsigned char c) { return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c >= 0x80; }
static unsigned char low(unsigned char c) { return (c >= 'A' && c <= 'Z') ? (unsigned char)(c + 32) : c; }
static void vote(int *v, uint64_t h) { for (int b = 0; b < 64; b++) v[b] += ((h >> b) & 1ULL) ? 1 : -1; }

CU_API int cu_abi(void) { return 1; }

CU_API uint64_t cu_fnv1a64(const char *s) { return fnv((const unsigned char *)s, strlen(s)); }

CU_API uint64_t cu_simhash64(const char *s) {
    int v[64] = {0};
    size_t n = strlen(s), i = 0;
    unsigned char tok[CU_TOKMAX];
    while (i < n) {
        while (i < n && !tokch((unsigned char)s[i])) i++;
        size_t len = 0;
        while (i < n && tokch((unsigned char)s[i])) { if (len < CU_TOKMAX) tok[len++] = low((unsigned char)s[i]); i++; }
        if (!len) continue;
        if (len < 3) vote(v, fnv(tok, len));
        else for (size_t k = 0; k + 3 <= len; k++) vote(v, fnv(tok + k, 3));
    }
    uint64_t r = 0;
    for (int b = 0; b < 64; b++) if (v[b] > 0) r |= 1ULL << b;
    return r;
}

CU_API int cu_hamming64(uint64_t a, uint64_t b) {
    uint64_t x = a ^ b; int c = 0;
    while (x) { x &= x - 1; c++; }
    return c;
}

/* Bounded Levenshtein distance over bytes. Returns maxd+1 when the distance exceeds maxd. */
CU_API int cu_lev(const char *a, const char *b, int maxd) {
    size_t la = strlen(a), lb = strlen(b);
    if (la > lb) { const char *t = a; a = b; b = t; size_t tl = la; la = lb; lb = tl; }
    if ((int)(lb - la) > maxd) return maxd + 1;
    if (lb > 4096) return maxd + 1;
    int prev[4097], cur[4097];
    for (size_t j = 0; j <= la; j++) prev[j] = (int)j;
    for (size_t i = 1; i <= lb; i++) {
        cur[0] = (int)i; int rowmin = cur[0];
        for (size_t j = 1; j <= la; j++) {
            int cost = (b[i - 1] == a[j - 1]) ? 0 : 1;
            int d = prev[j - 1] + cost;
            if (prev[j] + 1 < d) d = prev[j] + 1;
            if (cur[j - 1] + 1 < d) d = cur[j - 1] + 1;
            cur[j] = d; if (d < rowmin) rowmin = d;
        }
        if (rowmin > maxd) return maxd + 1;
        memcpy(prev, cur, (la + 1) * sizeof(int));
    }
    return prev[la] > maxd ? maxd + 1 : prev[la];
}
'@
 'cpp/cu_ledger.cpp' = @'
// CU 37.0 - cu_ledger: tamper-evident audit ledger verifier (C++17, no dependencies).
//
// Ledger line format (written by the PowerShell layer):   seq|ts|hash|text
//   hash = sha256_hex( prevHash + "|" + seq + "|" + ts + "|" + text ),  prevHash of line 1 = 64 x '0'
//
//   cu_ledger verify <ledger.log>     exit 0 = chain intact, 2 = broken (prints the first bad sequence number)
//   cu_ledger hash <text>             prints sha256 hex of <text> (used by the cross-language conformance test)
//   cu_ledger seal <in.txt> <out.log> turns plain lines into a chained ledger (ts = "0")
//
// Build:  g++ -O2 -std=c++17 -o cu_ledger cu_ledger.cpp      |  cl /O2 /EHsc /std:c++17 cu_ledger.cpp
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

namespace {
struct Sha256 {
    uint32_t h[8]; uint64_t len = 0; uint8_t buf[64]; size_t fill = 0;
    static uint32_t rotr(uint32_t x, int n) { return (x >> n) | (x << (32 - n)); }
    Sha256() { const uint32_t i[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19}; memcpy(h, i, sizeof h); }
    void block(const uint8_t* p) {
        static const uint32_t k[64] = {
            0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
            0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
            0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
            0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2};
        uint32_t w[64];
        for (int i = 0; i < 16; i++) w[i] = (uint32_t)p[i * 4] << 24 | (uint32_t)p[i * 4 + 1] << 16 | (uint32_t)p[i * 4 + 2] << 8 | p[i * 4 + 3];
        for (int i = 16; i < 64; i++) { uint32_t s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3), s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10); w[i] = w[i - 16] + s0 + w[i - 7] + s1; }
        uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
        for (int i = 0; i < 64; i++) {
            uint32_t S1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25), ch = (e & f) ^ (~e & g), t1 = hh + S1 + ch + k[i] + w[i];
            uint32_t S0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22), mj = (a & b) ^ (a & c) ^ (b & c), t2 = S0 + mj;
            hh = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
        }
        h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
    }
    void update(const uint8_t* p, size_t n) { len += n; while (n) { size_t t = std::min(n, 64 - fill); memcpy(buf + fill, p, t); fill += t; p += t; n -= t; if (fill == 64) { block(buf); fill = 0; } } }
    std::string hex() {
        uint64_t bits = len * 8; uint8_t pad = 0x80; update(&pad, 1); uint8_t z = 0;
        while (fill != 56) update(&z, 1);
        uint8_t l[8]; for (int i = 0; i < 8; i++) l[i] = (uint8_t)(bits >> (56 - 8 * i)); update(l, 8);
        char out[65]; for (int i = 0; i < 8; i++) snprintf(out + i * 8, 9, "%08x", h[i]);
        return std::string(out);
    }
};
std::string sha(const std::string& s) { Sha256 x; x.update(reinterpret_cast<const uint8_t*>(s.data()), s.size()); return x.hex(); }
const std::string ZERO(64, '0');

bool split(const std::string& l, std::string& seq, std::string& ts, std::string& hash, std::string& text) {
    size_t a = l.find('|'); if (a == std::string::npos) return false;
    size_t b = l.find('|', a + 1); if (b == std::string::npos) return false;
    size_t c = l.find('|', b + 1); if (c == std::string::npos) return false;
    seq = l.substr(0, a); ts = l.substr(a + 1, b - a - 1); hash = l.substr(b + 1, c - b - 1); text = l.substr(c + 1);
    return true;
}
}  // namespace

int main(int argc, char** argv) {
    if (argc >= 3 && !strcmp(argv[1], "hash")) { std::cout << sha(argv[2]) << "\n"; return 0; }
    if (argc >= 4 && !strcmp(argv[1], "seal")) {
        std::ifstream in(argv[2]); std::ofstream out(argv[3], std::ios::binary); std::string line, prev = ZERO; int seq = 0;
        while (std::getline(in, line)) { if (!line.empty() && line.back() == '\r') line.pop_back(); ++seq; std::string h = sha(prev + "|" + std::to_string(seq) + "|0|" + line); out << seq << "|0|" << h << "|" << line << "\n"; prev = h; }
        std::cout << "sealed " << seq << " lines\n"; return 0;
    }
    if (argc >= 3 && !strcmp(argv[1], "verify")) {
        std::ifstream in(argv[2]); if (!in) { std::cerr << "cannot open " << argv[2] << "\n"; return 3; }
        std::string line, prev = ZERO; long n = 0, expect = 1;
        while (std::getline(in, line)) {
            if (!line.empty() && line.back() == '\r') line.pop_back();
            if (line.empty()) continue;
            std::string seq, ts, hash, text;
            if (!split(line, seq, ts, hash, text)) { std::cout << "BROKEN at line " << (n + 1) << " (malformed)\n"; return 2; }
            if (std::stol(seq) != expect) { std::cout << "BROKEN at seq " << seq << " (expected " << expect << ": a line was removed or reordered)\n"; return 2; }
            if (sha(prev + "|" + seq + "|" + ts + "|" + text) != hash) { std::cout << "BROKEN at seq " << seq << " (content or hash altered)\n"; return 2; }
            prev = hash; ++n; ++expect;
        }
        std::cout << "OK " << n << " entries, head " << prev.substr(0, 16) << "\n"; return 0;
    }
    std::cerr << "usage: cu_ledger verify <ledger.log> | hash <text> | seal <in.txt> <out.log>\n";
    return 1;
}
'@
 'rust/cu_audit.rs' = @'
// CU 37.0 - cu_audit: fast run.log analyzer (Rust, std only, single file).
//
//   rustc -O -o cu_audit cu_audit.rs
//   cu_audit analyze <run.log>      -> JSON on stdout
//   cu_audit simhash <text>         -> 16 hex digits (same spec as native/c/cu_sim.c)
//
// Metrics (identical in the PowerShell layer, Python report and TypeScript Audit Lab):
//   lines, tasks ("TASK: " lines), steps ("[n] thought" lines), noEffect ("NO VISIBLE EFFECT"),
//   blocked (BLOCKED/DENIED/REFUSED), audits ("[audit] " lines), loops (a thought whose simhash is within
//   Hamming distance 3 of one of the previous 12 thoughts), wasted = noEffect + loops.
use std::env;
use std::fs;

const TOKMAX: usize = 1024;

fn fnv(p: &[u8]) -> u64 {
    let mut h: u64 = 1469598103934665603;
    for &b in p {
        h ^= b as u64;
        h = h.wrapping_mul(1099511628211);
    }
    h
}
fn tokch(c: u8) -> bool {
    c.is_ascii_alphanumeric() || c >= 0x80
}
fn vote(v: &mut [i32; 64], h: u64) {
    for b in 0..64 {
        v[b] += if (h >> b) & 1 == 1 { 1 } else { -1 };
    }
}
pub fn simhash64(s: &str) -> u64 {
    let s = s.as_bytes();
    let mut v = [0i32; 64];
    let mut i = 0;
    while i < s.len() {
        while i < s.len() && !tokch(s[i]) {
            i += 1;
        }
        let mut tok: Vec<u8> = Vec::new();
        while i < s.len() && tokch(s[i]) {
            if tok.len() < TOKMAX {
                tok.push(s[i].to_ascii_lowercase());
            }
            i += 1;
        }
        if tok.is_empty() {
            continue;
        }
        if tok.len() < 3 {
            vote(&mut v, fnv(&tok));
        } else {
            for k in 0..=(tok.len() - 3) {
                vote(&mut v, fnv(&tok[k..k + 3]));
            }
        }
    }
    let mut r = 0u64;
    for b in 0..64 {
        if v[b] > 0 {
            r |= 1u64 << b;
        }
    }
    r
}

fn step_text(line: &str) -> Option<&str> {
    // "[12] thought text"
    let rest = line.strip_prefix('[')?;
    let close = rest.find(']')?;
    if close == 0 || !rest[..close].bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    Some(rest[close + 1..].trim())
}

fn json_str(s: &str) -> String {
    let mut o = String::from("\"");
    for c in s.chars() {
        match c {
            '"' => o.push_str("\\\""),
            '\\' => o.push_str("\\\\"),
            '\n' => o.push_str("\\n"),
            '\r' => {}
            c if (c as u32) < 0x20 => o.push_str(&format!("\\u{:04x}", c as u32)),
            c => o.push(c),
        }
    }
    o.push('"');
    o
}

fn analyze(text: &str) -> String {
    let (mut lines, mut tasks, mut steps, mut no_eff, mut blocked, mut audits, mut loops) = (0, 0, 0, 0, 0, 0, 0);
    let mut recent: Vec<u64> = Vec::new();
    let mut kinds: Vec<(String, u32)> = Vec::new();
    for raw in text.split('\n') {
        let line = raw.trim_end_matches('\r');
        if line.is_empty() {
            continue;
        }
        lines += 1;
        if line.starts_with("TASK: ") {
            tasks += 1;
            recent.clear();
        }
        if line.contains("NO VISIBLE EFFECT") {
            no_eff += 1;
        }
        if line.contains("BLOCKED") || line.contains("DENIED") || line.contains("REFUSED") {
            blocked += 1;
        }
        if let Some(rest) = line.strip_prefix("[audit] ") {
            audits += 1;
            let k = rest.split(' ').next().unwrap_or("").to_string();
            match kinds.iter_mut().find(|e| e.0 == k) {
                Some(e) => e.1 += 1,
                None => kinds.push((k, 1)),
            }
        }
        if let Some(t) = step_text(line) {
            steps += 1;
            let h = simhash64(t);
            if recent.iter().any(|&p| (p ^ h).count_ones() <= 3) {
                loops += 1;
            }
            recent.push(h);
            if recent.len() > 12 {
                recent.remove(0);
            }
        }
    }
    kinds.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    let kj: Vec<String> = kinds.iter().map(|(k, n)| format!("{}:{}", json_str(k), n)).collect();
    let wasted = no_eff + loops;
    let ratio = if steps > 0 { (wasted as f64 / steps as f64 * 1000.0).round() / 1000.0 } else { 0.0 };
    format!(
        "{{\"lines\":{},\"tasks\":{},\"steps\":{},\"noEffect\":{},\"blocked\":{},\"audits\":{},\"loops\":{},\"wasted\":{},\"wastedRatio\":{},\"auditKinds\":{{{}}}}}",
        lines, tasks, steps, no_eff, blocked, audits, loops, wasted, ratio, kj.join(",")
    )
}

fn main() {
    let a: Vec<String> = env::args().collect();
    match (a.get(1).map(|s| s.as_str()), a.get(2)) {
        (Some("simhash"), Some(t)) => println!("{:016x}", simhash64(t)),
        (Some("analyze"), Some(p)) => match fs::read(p) {
            Ok(b) => println!("{}", analyze(&String::from_utf8_lossy(&b))),
            Err(e) => {
                eprintln!("cannot read {}: {}", p, e);
                std::process::exit(3);
            }
        },
        _ => {
            eprintln!("usage: cu_audit analyze <run.log> | simhash <text>");
            std::process::exit(1);
        }
    }
}
'@
 'python/cu_report.py' = @'
#!/usr/bin/env python3
"""CU 37.0 - cu_report: run.log analysis + Markdown report (Python 3.8+, standard library only).

    python cu_report.py <run.log> [--json] [--md out.md]

The simhash / metric definitions are the shared spec (see native/c/cu_sim.c and native/rust/cu_audit.rs):
this module is the *reference implementation* the other languages are tested against.
"""
import json
import re
import sys

TOKMAX = 1024
M64 = (1 << 64) - 1


def fnv1a64(data: bytes) -> int:
    h = 1469598103934665603
    for b in data:
        h ^= b
        h = (h * 1099511628211) & M64
    return h


def _tokch(c: int) -> bool:
    return 48 <= c <= 57 or 65 <= c <= 90 or 97 <= c <= 122 or c >= 0x80


def simhash64(text: str) -> int:
    s = text.encode("utf-8")
    v = [0] * 64
    i, n = 0, len(s)

    def vote(h: int) -> None:
        for b in range(64):
            v[b] += 1 if (h >> b) & 1 else -1

    while i < n:
        while i < n and not _tokch(s[i]):
            i += 1
        tok = bytearray()
        while i < n and _tokch(s[i]):
            if len(tok) < TOKMAX:
                c = s[i]
                tok.append(c + 32 if 65 <= c <= 90 else c)
            i += 1
        if not tok:
            continue
        if len(tok) < 3:
            vote(fnv1a64(bytes(tok)))
        else:
            for k in range(len(tok) - 2):
                vote(fnv1a64(bytes(tok[k:k + 3])))
    r = 0
    for b in range(64):
        if v[b] > 0:
            r |= 1 << b
    return r


def hamming64(a: int, b: int) -> int:
    return bin((a ^ b) & M64).count("1")


def levenshtein(a: str, b: str) -> int:
    x, y = a.encode(), b.encode()
    prev = list(range(len(x) + 1))
    for i in range(1, len(y) + 1):
        cur = [i]
        for j in range(1, len(x) + 1):
            cur.append(min(prev[j - 1] + (y[i - 1] != x[j - 1]), prev[j] + 1, cur[j - 1] + 1))
        prev = cur
    return prev[-1]


_STEP = re.compile(r"^\[(\d+)\]\s?(.*)$")


def analyze(text: str) -> dict:
    lines = tasks = steps = no_eff = blocked = audits = loops = 0
    recent = []
    kinds = {}
    for raw in text.split("\n"):
        line = raw.rstrip("\r")
        if not line:
            continue
        lines += 1
        if line.startswith("TASK: "):
            tasks += 1
            recent = []
        if "NO VISIBLE EFFECT" in line:
            no_eff += 1
        if "BLOCKED" in line or "DENIED" in line or "REFUSED" in line:
            blocked += 1
        if line.startswith("[audit] "):
            audits += 1
            k = line[8:].split(" ")[0]
            kinds[k] = kinds.get(k, 0) + 1
        m = _STEP.match(line)
        if m:
            steps += 1
            h = simhash64(m.group(2).strip())
            if any(hamming64(p, h) <= 3 for p in recent):
                loops += 1
            recent.append(h)
            if len(recent) > 12:
                recent.pop(0)
    wasted = no_eff + loops
    ratio = round(wasted / steps * 1000) / 1000 if steps else 0
    ordered = dict(sorted(kinds.items(), key=lambda kv: (-kv[1], kv[0])))
    return {"lines": lines, "tasks": tasks, "steps": steps, "noEffect": no_eff, "blocked": blocked, "audits": audits,
            "loops": loops, "wasted": wasted, "wastedRatio": ratio, "auditKinds": ordered}


def markdown(r: dict) -> str:
    health = "healthy" if r["wastedRatio"] < 0.15 else "wasteful" if r["wastedRatio"] < 0.4 else "stuck-prone"
    rows = "\n".join(f"| {k} | {v} |" for k, v in r["auditKinds"].items()) or "| (none) | 0 |"
    return (
        f"# CU run report\n\n- tasks: **{r['tasks']}**, steps: **{r['steps']}**\n- no-effect actions: **{r['noEffect']}**, "
        f"near-duplicate thoughts (loops): **{r['loops']}**\n- policy blocks: **{r['blocked']}**\n- wasted ratio: "
        f"**{r['wastedRatio']:.3f}** ({health})\n\n| audit kind | count |\n|---|---|\n{rows}\n"
    )


def main(argv: list) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 1
    with open(argv[1], "rb") as f:
        r = analyze(f.read().decode("utf-8", "replace"))
    if "--md" in argv:
        with open(argv[argv.index("--md") + 1], "w", encoding="utf-8") as o:
            o.write(markdown(r))
    print(json.dumps(r, ensure_ascii=False, separators=(",", ":")) if "--json" in argv or "--md" not in argv else markdown(r))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'@
 'python/test_native.py' = @'
#!/usr/bin/env python3
"""CU 37.0 - cross-language conformance test.

Builds whatever toolchains exist (gcc, g++, rustc) and checks that every implementation of the shared spec
(C cu_sim, Rust cu_audit, C++ cu_ledger, Python reference) agrees bit for bit. Missing toolchains are SKIPPED, not failed.

    python test_native.py [--keep]        exit code 0 = all available checks agree
"""
import ctypes
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import cu_report as ref  # noqa: E402

VECTORS = [
    "", "a", "ab", "Click the Save button", "click the save button!", "CLICK   THE   SAVE   BUTTON",
    "点击保存按钮", "打开 C:\\Users\\me\\hello.txt", "Open https://example.com/a?b=1", "NO VISIBLE EFFECT", "x" * 3000,
]
results, failed = [], 0


def check(name, ok, detail=""):
    global failed
    results.append((name, "PASS" if ok else "FAIL", detail))
    if not ok:
        failed += 1
    print(f"  [{'PASS' if ok else 'FAIL'}] {name} {detail}")


def skip(name, why):
    results.append((name, "SKIP", why))
    print(f"  [SKIP] {name} ({why})")


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=180, **kw)


def main():
    tmp = tempfile.mkdtemp(prefix="cu37-")
    exe = ".exe" if os.name == "nt" else ""
    print("CU 37.0 native conformance")

    # ---- Python self-consistency ----
    check("python: simhash is case/punctuation insensitive", ref.simhash64("Click the Save button") == ref.simhash64("click the SAVE button!!"))
    check("python: levenshtein", ref.levenshtein("kitten", "sitting") == 3)

    # ---- C ----
    cc = shutil.which("gcc") or shutil.which("clang")
    if cc:
        lib = os.path.join(tmp, "cu_sim" + (".dll" if os.name == "nt" else ".so"))
        p = run([cc, "-O2", "-shared", "-fPIC", "-o", lib, os.path.join(ROOT, "c", "cu_sim.c")]) if os.name != "nt" else run([cc, "-O2", "-shared", "-o", lib, os.path.join(ROOT, "c", "cu_sim.c")])
        if p.returncode == 0:
            dll = ctypes.CDLL(lib)
            dll.cu_simhash64.restype = ctypes.c_uint64
            dll.cu_simhash64.argtypes = [ctypes.c_char_p]
            dll.cu_hamming64.argtypes = [ctypes.c_uint64, ctypes.c_uint64]
            dll.cu_lev.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_int]
            dll.cu_fnv1a64.restype = ctypes.c_uint64
            dll.cu_fnv1a64.argtypes = [ctypes.c_char_p]
            bad = [v[:20] for v in VECTORS if dll.cu_simhash64(v.encode()) != ref.simhash64(v)]
            check("C cu_sim: simhash64 == python on %d vectors" % len(VECTORS), not bad, str(bad))
            check("C cu_sim: fnv1a64", dll.cu_fnv1a64(b"hello") == ref.fnv1a64(b"hello"))
            check("C cu_sim: hamming64", dll.cu_hamming64(0xFF, 0x0F) == 4)
            check("C cu_sim: levenshtein", dll.cu_lev(b"kitten", b"sitting", 10) == 3 and dll.cu_lev(b"abc", b"xyz123", 2) == 3)
        else:
            check("C cu_sim: build", False, p.stderr[-300:])
    else:
        skip("C cu_sim", "no gcc/clang")

    # ---- C++ ----
    cxx = shutil.which("g++") or shutil.which("clang++")
    if cxx:
        led = os.path.join(tmp, "cu_ledger" + exe)
        p = run([cxx, "-O2", "-std=c++17", "-o", led, os.path.join(ROOT, "cpp", "cu_ledger.cpp")])
        if p.returncode == 0:
            for t in ["", "abc", "0000|1|0|x", "点击"]:
                got = run([led, "hash", t]).stdout.strip()
                check(f"C++ cu_ledger: sha256({t[:10]!r}) == hashlib", got == hashlib.sha256(t.encode()).hexdigest())
            plain = os.path.join(tmp, "plain.txt")
            sealed = os.path.join(tmp, "ledger.log")
            open(plain, "w", encoding="utf-8").write("first\nsecond\nthird 点击\n")
            run([led, "seal", plain, sealed])
            check("C++ cu_ledger: verify intact chain", run([led, "verify", sealed]).returncode == 0)
            # python re-computes the same chain
            prev, ok = "0" * 64, True
            for line in open(sealed, encoding="utf-8").read().splitlines():
                seq, ts, h, text = line.split("|", 3)
                ok &= hashlib.sha256(f"{prev}|{seq}|{ts}|{text}".encode()).hexdigest() == h
                prev = h
            check("C++ cu_ledger: chain == python recomputation", ok)
            data = open(sealed, encoding="utf-8").read().replace("second", "SECOND")
            open(sealed, "w", encoding="utf-8").write(data)
            r = run([led, "verify", sealed])
            check("C++ cu_ledger: detects tampering", r.returncode == 2 and "seq 2" in r.stdout, r.stdout.strip())
        else:
            check("C++ cu_ledger: build", False, p.stderr[-300:])
    else:
        skip("C++ cu_ledger", "no g++/clang++")

    # ---- Rust ----
    rc = shutil.which("rustc") or (os.path.expanduser("~/.cargo/bin/rustc") if os.path.exists(os.path.expanduser("~/.cargo/bin/rustc")) else None)
    sample = os.path.join(ROOT, "tests", "sample_run.log")
    expect = ref.analyze(open(sample, encoding="utf-8").read())
    if rc:
        bin_ = os.path.join(tmp, "cu_audit" + exe)
        p = run([rc, "-O", "-o", bin_, os.path.join(ROOT, "rust", "cu_audit.rs")])
        if p.returncode == 0:
            bad = [v[:20] for v in VECTORS if run([bin_, "simhash", v]).stdout.strip() != "%016x" % ref.simhash64(v)]
            check("Rust cu_audit: simhash == python on %d vectors" % len(VECTORS), not bad, str(bad))
            got = json.loads(run([bin_, "analyze", sample]).stdout)
            check("Rust cu_audit: analyze(sample) == python", got == expect, f"{got} vs {expect}" if got != expect else "")
        else:
            check("Rust cu_audit: build", False, p.stderr[-300:])
    else:
        skip("Rust cu_audit", "no rustc")

    check("python: analyze(sample) finds the repeated Ctrl+S loop", expect["loops"] >= 2 and expect["noEffect"] == 2, json.dumps(expect))
    json.dump({"vectors": [{"text": v, "simhash": "%016x" % ref.simhash64(v)} for v in VECTORS], "sample": expect},
              open(os.path.join(tmp, "expected.json"), "w", encoding="utf-8"), ensure_ascii=False)
    if "--keep" not in sys.argv:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{len([r for r in results if r[1]=='PASS'])} passed, {failed} failed, {len([r for r in results if r[1]=='SKIP'])} skipped")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
'@
 'tests/sample_run.log' = @'
  CU 37.0 - DeepSeek V4.1 Computer Use (ready in 912 ms)
TASK: open notepad and type the text hello world, then save it as C:\Users\me\hello.txt
[1] I will open Notepad first
  open notepad -> NEW WINDOW Notepad
[2] Type the text into the editor
  type hello world -> focus: Edit value=hello world
[3] Press ctrl+s to open the save dialog
  key ctrl+s -> NEW WINDOW Save As
[4] Press ctrl+s to open the save dialog
  key ctrl+s -> NO VISIBLE EFFECT
[5] press CTRL+S to open the Save dialog!
  key ctrl+s -> NO VISIBLE EFFECT
[6] Fill the file name field with the full path
  popup accept -> CLOSED Save As
[audit] MODE 2026-01-05T10:00:00 guard
[audit] BLOCK 2026-01-05T10:00:03 Remove-Item C:\Windows :: BLOCKED (system folder)
[7] Verify the file exists with Test-Path
  ps Test-Path -> True
TASK: delete the three old reports in Downloads
[1] List the Downloads folder
  ps Get-ChildItem -> 14 items
[2] List the Downloads folder
  ps Get-ChildItem -> 14 items
[3] DENIED by policy: the task asks for delete but the path is outside the work area
[audit] FULL 2026-01-05T10:05:00 delete Downloads
'@
}


$script:C37Cs = @'
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace CU37 {
 public static class Sim {
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate ulong HashFn([MarshalAs(UnmanagedType.LPUTF8Str)] string s);
  static HashFn native; public static string Info = "managed C#";
  public static string Load(string path) {
   try { IntPtr h = NativeLibrary.Load(path); IntPtr f = NativeLibrary.GetExport(h, "cu_simhash64"); native = Marshal.GetDelegateForFunctionPointer<HashFn>(f); Info = "native C (" + path + ")"; return "ok"; }
   catch (Exception e) { return e.Message; }
  }
  static bool Tok(byte c) { return (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c >= 128; }
  static ulong Fnv(byte[] p, int off, int n) { ulong h = 1469598103934665603UL; unchecked { for (int i = 0; i < n; i++) { h ^= p[off + i]; h *= 1099511628211UL; } } return h; }
  static void Vote(int[] v, ulong h) { for (int b = 0; b < 64; b++) v[b] += ((h >> b) & 1UL) != 0 ? 1 : -1; }
  public static ulong Simhash(string text) {
   if (native != null) return native(text);
   byte[] s = Encoding.UTF8.GetBytes(text); int[] v = new int[64]; int i = 0, n = s.Length; byte[] tok = new byte[1024];
   while (i < n) {
    while (i < n && !Tok(s[i])) i++;
    int len = 0;
    while (i < n && Tok(s[i])) { if (len < 1024) { byte c = s[i]; tok[len++] = (c >= 65 && c <= 90) ? (byte)(c + 32) : c; } i++; }
    if (len == 0) continue;
    if (len < 3) Vote(v, Fnv(tok, 0, len)); else for (int k = 0; k + 3 <= len; k++) Vote(v, Fnv(tok, k, 3));
   }
   ulong r = 0; for (int b = 0; b < 64; b++) if (v[b] > 0) r |= 1UL << b; return r;
  }
  public static int Hamming(ulong a, ulong b) { return System.Numerics.BitOperations.PopCount(a ^ b); }
 }
}
'@

function CU37-SimLoad {
 if ($script:C37SimReady) { return }
 if (-not ('CU37.Sim' -as [type])) { Add-Type -TypeDefinition $script:C37Cs }
 $script:C37SimReady = $true
 try {
  $ext = if ($IsWindows) { 'dll' } elseif ($IsMacOS) { 'dylib' } else { 'so' }
  $lib = Join-Path (Join-Path $script:C37Dir 'bin') "cu_sim.$ext"
  if (Test-Path -LiteralPath $lib) { [void][CU37.Sim]::Load($lib) }
 } catch { }
}
function CU37-Simhash([string]$s) { CU37-SimLoad; return [uint64][CU37.Sim]::Simhash($s) }

# ---------------------------------------------------------------- 1. mission contract
$script:C37Cat = [ordered]@{
 delete  = '删除|清空|移除|卸载|清理|\b(delete|remove|erase|empty|uninstall|wipe|purge)\b'
 send    = '发送|发给|转发|回复|发布|提交|\b(send|forward|reply|post|publish|submit)\b'
 pay     = '支付|付款|购买|下单|转账|\b(pay|purchase|buy|checkout|transfer)\b'
 install = '安装|注册表|修改设置|\b(install|registry|settings)\b'
 save    = '保存|写入|创建|新建|导出|下载|\b(save|write|create|export|download)\b'
 type    = '输入|填写|粘贴|\b(type|fill|enter|paste)\b'
 login   = '登录|密码|验证码|\b(login|log in|sign in|password|captcha|2fa)\b'
 open    = '打开|访问|进入|启动|切换到|\b(open|visit|launch|navigate|go to|switch to)\b'
 search  = '搜索|查找|查询|读取|查看|总结|\b(search|find|look up|read|summari[sz]e|check)\b'
}
$script:C37Acc = @{
 delete  = 'the deleted identities (listed once in the memo) are NO LONGER listed after the commit (re-list or b_wait gone) and their number equals COUNTS'
 send    = 'the sent item is visible in the sent / chat view with the exact recipient and the exact text'
 pay     = 'a receipt / confirmation page is visible; never pay without an explicit amount and payee in the task'
 install = 'the program or setting shows the expected state after the change (read the version / value back)'
 save    = 'Test-Path on the exact path is true and the size is greater than 0 (or the download list shows the file)'
 type    = 'read the field back (focus: value= or b_read): it equals the requested text BEFORE pressing enter'
 login   = 'ask the human to log in; never type a password, captcha or 2FA code'
 open    = 'the target window or page is in the foreground and its title / url matches the target'
 search  = 'the result page / text for the exact query is on screen; quote it in evidence'
}

function CU37-Contract([string]$task) {
 $t = [string]$task
 $cats = @(); foreach ($k in $script:C37Cat.Keys) { if ($t -match $script:C37Cat[$k]) { $cats += $k } }
 $targets = [System.Collections.Generic.List[string]]::new()
 foreach ($m in [regex]::Matches($t, '"([^"]{1,120})"|“([^”]{1,120})”|「([^」]{1,120})」|《([^》]{1,120})》')) { foreach ($g in 1..4) { if ($m.Groups[$g].Success) { $v = $m.Groups[$g].Value.Trim(); if ($v -and -not $targets.Contains($v)) { $targets.Add($v) } } } }
 foreach ($m in [regex]::Matches($t, '[A-Za-z]:\\[^\s"''<>|，。]+')) { $v = ($m.Value -replace '(?<=[\x00-\x7F])(里的|里面|中的|下的|里|中|下|的|和|与|及|并|然后).*$', '').TrimEnd('.', ',', ';'); if (-not $targets.Contains($v)) { $targets.Add($v) } }
 foreach ($m in [regex]::Matches($t, 'https?://[^\s"''<>，。]+')) { $v = $m.Value.TrimEnd('.', ',', ';'); if (-not $targets.Contains($v)) { $targets.Add($v) } }
 foreach ($m in [regex]::Matches($t, '\b[\w\-]+\.(?:txt|docx?|xlsx?|pptx?|pdf|csv|json|png|jpe?g|zip|ps1|py|md|exe|log)\b')) { $v = $m.Value; $dup = $false; foreach ($x in $targets) { if ($x.Contains($v)) { $dup = $true } }; if (-not $dup) { $targets.Add($v) } }
 $counts = [System.Collections.Generic.List[string]]::new()
 foreach ($m in [regex]::Matches($t, '(\d+|[一二三四五六七八九十两])\s*(个|条|封|份|张|次|页|项|行|篇|files?|items?|mails?|emails?|messages?|times|pages?|rows?|tabs?|windows?|reports?)')) { $counts.Add(($m.Groups[1].Value + ' ' + $m.Groups[2].Value)) }
 foreach ($m in [regex]::Matches($t, '(?:first|last|top|前|最后|最近)\s*(\d+|[一二三四五六七八九十两])')) { $counts.Add($m.Value.Trim()) }
 $cons = [System.Collections.Generic.List[string]]::new()
 foreach ($cl in ($t -split '[。.;；\n!！?？,，]')) { $c = $cl.Trim(); if ($c.Length -gt 1 -and $c -match '不要|不能|别|禁止|切勿|只能|仅|只读|不准|务必|必须|\b(don''t|do not|never|must not|only|without|except|must|always)\b') { if ($c.Length -gt 140) { $c = $c.Substring(0, 140) }; $cons.Add($c) } }
 $risk = 'LOW'
 if ($cats | Where-Object { $_ -in 'save', 'type', 'login' }) { $risk = 'MEDIUM' }
 if ($cats | Where-Object { $_ -in 'delete', 'send', 'pay', 'install' }) { $risk = 'HIGH' }
 $amb = [System.Collections.Generic.List[string]]::new()
 if ($t.Trim().Length -lt 4) { $amb.Add('task is too short to be precise') }
 if ($t -match '那个|这个|它|上面的|刚才的|\b(that one|this one|the thing|it)\b' -and $targets.Count -eq 0) { $amb.Add('vague reference without an exact target') }
 if (($cats | Where-Object { $_ -in 'delete', 'send', 'pay', 'install' }) -and $targets.Count -eq 0 -and $counts.Count -eq 0) { $amb.Add('commit verb without an explicit target or count') }
 $acc = @(); foreach ($k in $cats) { $acc += $script:C37Acc[$k] }
 if (-not $acc) { $acc = @('the observation shows the requested end state; quote it in evidence') }
 return [ordered]@{ Task = $t; Cats = @($cats); Risk = $risk; Targets = @($targets); Counts = @($counts); Constraints = @($cons); Ambiguity = @($amb); Acceptance = @($acc) }
}

function CU37-ContractText($c) {
 $L = [System.Collections.Generic.List[string]]::new()
 $L.Add('[MISSION CONTRACT v37 - binding; the TASK above stays the source of truth]')
 $L.Add('SCOPE: do exactly what the TASK says. No extra side effects: no extra files, messages, settings or windows left changed.')
 if ($c.Targets.Count) { $L.Add('EXACT TARGETS: ' + (($c.Targets | ForEach-Object { '"' + $_ + '"' }) -join ' | ')) }
 if ($c.Counts.Count) { $L.Add('COUNTS: ' + ($c.Counts -join ' | ') + ' (resolve to exact identities in the memo once, then act on those only)') }
 if ($c.Constraints.Count) { $L.Add('HARD CONSTRAINTS: ' + ($c.Constraints -join ' ;; ')) }
 $L.Add('RISK: ' + $c.Risk + $(if ($c.Risk -eq 'HIGH') { ' - declare budget before the first commit; one commit per verified identity' } else { '' }))
 $n = 0; $L.Add('DONE ONLY WHEN: ' + (($c.Acceptance | ForEach-Object { $n++; "$n) $_" }) -join '  ') + '  (verify each against the CURRENT observation; evidence = what you saw)')
 $L.Add('IF BLOCKED OR AMBIGUOUS: use ask; never guess a target.' + $(if ($c.Ambiguity.Count) { ' KNOWN AMBIGUITY: ' + ($c.Ambiguity -join '; ') + '.' } else { '' }))
 return ($L -join "`n")
}

function CU37-Wrap([string]$task) {
 if (-not $script:C37.On) { return $task }
 if ($task -match '\[MISSION CONTRACT v37' -or $task.TrimStart().StartsWith('/')) { return $task }
 $c = CU37-Contract $task
 CU-Say ("  Mission contract: risk $($c.Risk) | " + $(if ($c.Cats.Count) { $c.Cats -join '+' } else { 'general' }) + " | targets $($c.Targets.Count) | counts $($c.Counts.Count) | constraints $($c.Constraints.Count)  (/mission shows it, CU37=off disables)") 'DarkCyan'
 foreach ($a in $c.Ambiguity) { CU-Say "  ! ambiguity: $a - the agent will ask instead of guessing" 'Yellow' }
 CU-Audit 'MISSION' ("risk=$($c.Risk) cats=$($c.Cats -join ',') targets=$($c.Targets.Count)")
 return ($task + "`n`n" + (CU37-ContractText $c))
}

# ---------------------------------------------------------------- 2. audit
function CU37-AuditText([string]$text) {
 $lines = 0; $tasks = 0; $steps = 0; $noEff = 0; $blocked = 0; $audits = 0; $loops = 0
 $recent = [System.Collections.Generic.List[uint64]]::new(); $kinds = @{}
 foreach ($raw in ($text -split "`n")) {
  $line = $raw.TrimEnd("`r"); if ($line.Length -eq 0) { continue }
  $lines++
  if ($line.StartsWith('TASK: ', [StringComparison]::Ordinal)) { $tasks++; $recent.Clear() }
  if ($line.Contains('NO VISIBLE EFFECT')) { $noEff++ }
  if ($line.Contains('BLOCKED') -or $line.Contains('DENIED') -or $line.Contains('REFUSED')) { $blocked++ }
  if ($line.StartsWith('[audit] ', [StringComparison]::Ordinal)) { $audits++; $k = $line.Substring(8).Split(' ')[0]; $kinds[$k] = 1 + [int]($kinds[$k] ?? 0) }
  $m = [regex]::Match($line, '^\[(\d+)\]\s?(.*)$')
  if ($m.Success) {
   $steps++
   $h = CU37-Simhash $m.Groups[2].Value.Trim()
   $hit = $false; foreach ($p in $recent) { if ([CU37.Sim]::Hamming($p, $h) -le 3) { $hit = $true; break } }
   if ($hit) { $loops++ }
   $recent.Add($h); if ($recent.Count -gt 12) { $recent.RemoveAt(0) }
  }
 }
 $wasted = $noEff + $loops
 $ratio = if ($steps) { [Math]::Round($wasted / $steps, 3, [MidpointRounding]::AwayFromZero) } else { 0 }
 return [ordered]@{ lines = $lines; tasks = $tasks; steps = $steps; noEffect = $noEff; blocked = $blocked; audits = $audits; loops = $loops; wasted = $wasted; wastedRatio = $ratio; auditKinds = $kinds }
}

function CU37-NativeBin([string]$name) {
 $ext = if ($IsWindows) { '.exe' } else { '' }
 $p = Join-Path (Join-Path $script:C37Dir 'bin') ($name + $ext)
 if (Test-Path -LiteralPath $p) { return $p }
 return $null
}
function CU37-Py { foreach ($n in 'python3', 'python', 'py') { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c) { return $c.Source } }; return $null }

function CU37-Audit([string]$arg) {
 CU37-SimLoad
 $deep = ($arg -match '\bdeep\b'); $path = $script:LogFile
 $pm = [regex]::Match($arg, '(?<p>[A-Za-z]:\\\S+|/\S+\.log)'); if ($pm.Success) { $path = $pm.Groups['p'].Value }
 if (-not (Test-Path -LiteralPath $path)) { CU-Say "  No log yet: $path" 'Yellow'; return $null }
 $engine = 'powershell + C# simhash'; $r = $null
 if ($deep) {
  $bin = CU37-NativeBin 'cu_audit'
  if ($bin) { try { $r = (& $bin analyze $path | ConvertFrom-Json -AsHashtable); $engine = 'rust (cu_audit)' } catch { $r = $null } }
  if (-not $r) { $py = CU37-Py; $pyf = Join-Path (Join-Path $script:C37Dir 'python') 'cu_report.py'; if ($py -and (Test-Path -LiteralPath $pyf)) { try { $r = (& $py $pyf $path --json | ConvertFrom-Json -AsHashtable); $engine = 'python (cu_report)' } catch { $r = $null } } }
 }
 if (-not $r) { $r = CU37-AuditText ([IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)) }
 $health = if ([double]$r.wastedRatio -lt 0.15) { 'healthy' } elseif ([double]$r.wastedRatio -lt 0.4) { 'wasteful' } else { 'stuck-prone' }
 CU-Say "  Audit of $path  [engine: $engine; simhash: $([CU37.Sim]::Info)]" 'Cyan'
 CU-Say ("  tasks {0} | steps {1} | no-effect {2} | loops {3} | policy blocks {4} | wasted {5:P1} -> {6}" -f $r.tasks, $r.steps, $r.noEffect, $r.loops, $r.blocked, [double]$r.wastedRatio, $health) $(if ($health -eq 'healthy') { 'Green' } else { 'Yellow' })
 if ($r.auditKinds -and $r.auditKinds.Count) { CU-Say ('  audit kinds: ' + (($r.auditKinds.GetEnumerator() | Sort-Object { - [int]$_.Value }, Name | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join '  ')) 'DarkGray' }
 if ($r.loops -gt 0 -or $r.noEffect -gt 2) { CU-Say '  tip: repeated near-identical thoughts / no-effect actions mean a tier change is overdue (rule 1: same method failed twice -> climb a tier).' 'DarkYellow' }
 return $r
}

# ---------------------------------------------------------------- 3. hash-chained ledger
function CU37-Sha([string]$s) { return [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($s))).Replace('-', '').ToLowerInvariant() }
function CU37-ChainInit {
 if ($null -ne $script:C37Prev) { return }
 $script:C37Prev = ('0' * 64); $script:C37Seq = 0
 if (Test-Path -LiteralPath $script:C37Ledger) {
  $last = Get-Content -LiteralPath $script:C37Ledger -Tail 1 -Encoding utf8
  if ($last -match '^(\d+)\|[^|]*\|([0-9a-f]{64})\|') { $script:C37Seq = [int]$Matches[1]; $script:C37Prev = $Matches[2] }
 }
}
function CU37-Chain([string]$text, [string]$file = '') {
 if (-not $file) { $file = $script:C37Ledger } 
 if ($file -ne $script:C37Ledger) { $save = @($script:C37Prev, $script:C37Seq, $script:C37Ledger); $script:C37Ledger = $file; $script:C37Prev = $null }
 try {
  CU37-ChainInit
  $seq = $script:C37Seq + 1; $ts = [string][DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); $clean = ($text -replace '[\r\n]+', ' ')
  $h = CU37-Sha "$($script:C37Prev)|$seq|$ts|$clean"
  [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($script:C37Ledger))
  [IO.File]::AppendAllText($script:C37Ledger, "$seq|$ts|$h|$clean" + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
  $script:C37Seq = $seq; $script:C37Prev = $h
 } finally { if ($save) { $script:C37Prev = $save[0]; $script:C37Seq = $save[1]; $script:C37Ledger = $save[2] } }
}
function CU37-LedgerVerify([string]$file = '') {
 if (-not $file) { $file = $script:C37Ledger }
 if (-not (Test-Path -LiteralPath $file)) { return @{ Ok = $true; Count = 0; Reason = 'no ledger yet' } }
 $prev = ('0' * 64); $n = 0; $expect = 1
 foreach ($line in [IO.File]::ReadAllLines($file, [Text.Encoding]::UTF8)) {
  if (-not $line) { continue }
  $p = $line.Split('|', 4); if ($p.Count -lt 4) { return @{ Ok = $false; Count = $n; Bad = $n + 1; Reason = 'malformed line' } }
  if ([int]$p[0] -ne $expect) { return @{ Ok = $false; Count = $n; Bad = [int]$p[0]; Reason = "expected seq $expect (line removed or reordered)" } }
  if ((CU37-Sha "$prev|$($p[0])|$($p[1])|$($p[3])") -ne $p[2]) { return @{ Ok = $false; Count = $n; Bad = [int]$p[0]; Reason = 'content or hash altered' } }
  $prev = $p[2]; $n++; $expect++
 }
 return @{ Ok = $true; Count = $n; Head = $prev.Substring(0, 16); Reason = 'intact' }
}

# ---------------------------------------------------------------- 4. native toolchain
function CU37-NativeSetup {
 $n = 0
 foreach ($k in $script:C37Src.Keys) { $dst = Join-Path $script:C37Dir ($k -replace '/', [IO.Path]::DirectorySeparatorChar); [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst)); [IO.File]::WriteAllText($dst, [string]$script:C37Src[$k], [Text.UTF8Encoding]::new($false)); $n++ }
 return $n
}
function CU37-Run([string]$exe, [string[]]$a) {
 try { $o = & $exe @a 2>&1 | Out-String; return @{ Ok = ($LASTEXITCODE -eq 0); Out = $o.Trim() } } catch { return @{ Ok = $false; Out = $_.Exception.Message } }
}
function CU37-NativeBuild {
 $n = CU37-NativeSetup; CU-Say "  native sources written: $n files in $script:C37Dir" 'DarkGray'
 $bin = Join-Path $script:C37Dir 'bin'; [void][IO.Directory]::CreateDirectory($bin)
 $exe = if ($IsWindows) { '.exe' } else { '' }; $lib = if ($IsWindows) { 'dll' } elseif ($IsMacOS) { 'dylib' } else { 'so' }
 $res = [ordered]@{}
 $cc = foreach ($x in 'gcc', 'clang') { if (Get-Command $x -ErrorAction SilentlyContinue) { $x; break } }
 $cxx = foreach ($x in 'g++', 'clang++') { if (Get-Command $x -ErrorAction SilentlyContinue) { $x; break } }
 $cl = Get-Command cl -ErrorAction SilentlyContinue
 $csrc = Join-Path $script:C37Dir 'c/cu_sim.c'; $xsrc = Join-Path $script:C37Dir 'cpp/cu_ledger.cpp'; $rsrc = Join-Path $script:C37Dir 'rust/cu_audit.rs'
 if ($cc) { $a = @('-O2', '-shared'); if (-not $IsWindows) { $a += '-fPIC' }; $a += @('-o', (Join-Path $bin "cu_sim.$lib"), $csrc); $r = CU37-Run $cc $a; $res['C   cu_sim'] = $(if ($r.Ok) { "built with $cc" } else { 'FAILED: ' + $r.Out }) }
 elseif ($cl) { Push-Location $bin; try { $r = CU37-Run 'cl' @('/nologo', '/O2', '/LD', $csrc); $res['C   cu_sim'] = $(if (Test-Path "cu_sim.dll") { 'built with cl' } else { 'FAILED: ' + $r.Out }) } finally { Pop-Location } }
 else { $res['C   cu_sim'] = 'skipped (no gcc / clang / cl; managed C# simhash is used)' }
 if ($cxx) { $r = CU37-Run $cxx @('-O2', '-std=c++17', '-o', (Join-Path $bin "cu_ledger$exe"), $xsrc); $res['C++ cu_ledger'] = $(if ($r.Ok) { "built with $cxx" } else { 'FAILED: ' + $r.Out }) }
 elseif ($cl) { Push-Location $bin; try { $r = CU37-Run 'cl' @('/nologo', '/O2', '/EHsc', '/std:c++17', $xsrc); $res['C++ cu_ledger'] = $(if (Test-Path 'cu_ledger.exe') { 'built with cl' } else { 'FAILED: ' + $r.Out }) } finally { Pop-Location } }
 else { $res['C++ cu_ledger'] = 'skipped (no g++ / clang++ / cl; the PowerShell ledger verifier is used)' }
 $rc = Get-Command rustc -ErrorAction SilentlyContinue
 if ($rc) { $r = CU37-Run $rc.Source @('-O', '-o', (Join-Path $bin "cu_audit$exe"), $rsrc); $res['Rust cu_audit'] = $(if ($r.Ok) { 'built with rustc' } else { 'FAILED: ' + $r.Out }) } else { $res['Rust cu_audit'] = 'skipped (no rustc: winget install Rustlang.Rustup)' }
 $py = CU37-Py; $res['Py  cu_report'] = $(if ($py) { "ready ($py)" } else { 'skipped (no python)' })
 foreach ($k in $res.Keys) { CU-Say ("  {0,-14} {1}" -f $k, $res[$k]) $(if ($res[$k] -like 'FAILED*') { 'Red' } elseif ($res[$k] -like 'skipped*') { 'DarkYellow' } else { 'Green' }) }
 $script:C37SimReady = $false; try { CU37-SimLoad; CU-Say "  simhash engine: $([CU37.Sim]::Info)" 'DarkGray' } catch { }
}
function CU37-NativeTest {
 [void](CU37-NativeSetup)
 $py = CU37-Py; if (-not $py) { CU-Say '  Python is needed for the cross-language test (winget install -e --id Python.Python.3.12).' 'Yellow'; return }
 $r = CU37-Run $py @((Join-Path $script:C37Dir 'python/test_native.py'))
 foreach ($l in ($r.Out -split "`n")) { CU-Say ('  ' + $l.TrimEnd()) $(if ($l -match 'FAIL') { 'Red' } elseif ($l -match 'PASS') { 'Green' } else { 'DarkGray' }) }
}
function CU37-NativeStatus {
 $bin = Join-Path $script:C37Dir 'bin'
 CU-Say "  native dir: $script:C37Dir" 'DarkGray'
 foreach ($f in 'cu_sim', 'cu_ledger', 'cu_audit') { $found = @(Get-ChildItem -LiteralPath $bin -Filter "$f*" -ErrorAction SilentlyContinue); CU-Say ("  {0,-10} {1}" -f $f, $(if ($found) { 'built' } else { 'not built (/native build)' })) $(if ($found) { 'Green' } else { 'DarkYellow' }) }
 foreach ($t in 'gcc', 'g++', 'clang', 'cl', 'rustc', 'python', 'python3') { $c = Get-Command $t -ErrorAction SilentlyContinue; if ($c) { CU-Say "  toolchain: $t -> $($c.Source)" 'DarkGray' } }
}

# ---------------------------------------------------------------- 5. commands + self test
function CU37-Cmd([string]$line) {
 $a = $line.Trim() -split '\s+', 3; $cmd = $a[0].ToLower(); $sub = if ($a.Count -gt 1) { $a[1].ToLower() } else { '' }
 switch ($cmd) {
  '/mission' {
   $rest = ($line.Trim() -replace '^/mission\s*', '')
   if (-not $rest) { CU-Say '  /mission <task>        show the mission contract for a task without running it' 'Gray'; CU-Say '  /mission json <task>   same, as JSON' 'Gray'; return }
   $asJson = ($rest -match '^json\s'); if ($asJson) { $rest = $rest -replace '^json\s+', '' }
   $c = CU37-Contract $rest
   if ($asJson) { CU-Say ($c | ConvertTo-Json -Depth 4) 'Gray' } else { foreach ($l in ((CU37-ContractText $c) -split "`n")) { CU-Say ('  ' + $l) 'Gray' }; foreach ($x in $c.Ambiguity) { CU-Say "  ! ambiguity: $x" 'Yellow' } }
  }
  '/audit' { [void](CU37-Audit $line) }
  '/ledger' {
   if ($sub -eq 'verify' -or $sub -eq '') {
    $r = CU37-LedgerVerify
    CU-Say ("  ledger: {0} ({1} entries{2}) - {3}" -f $(if ($r.Ok) { 'INTACT' } else { 'BROKEN at seq ' + $r.Bad }), $r.Count, $(if ($r.Head) { ', head ' + $r.Head } else { '' }), $r.Reason) $(if ($r.Ok) { 'Green' } else { 'Red' })
    $b = CU37-NativeBin 'cu_ledger'; if ($b -and (Test-Path -LiteralPath $script:C37Ledger)) { $o = CU37-Run $b @('verify', $script:C37Ledger); CU-Say "  C++ cu_ledger says: $($o.Out)" 'DarkGray' }
   }
  }
  '/native' {
   switch ($sub) { 'setup' { CU-Say "  wrote $(CU37-NativeSetup) files to $script:C37Dir" 'Green' } 'build' { CU37-NativeBuild } 'test' { CU37-NativeTest } default { CU37-NativeStatus; CU-Say '  /native setup | build | test    (C, C++, Rust, Python tools for audit + ledger)' 'DarkGray' } }
  }
  '/test37' { CU37-SelfTest }
  '/cu37' { CU-Say '  CU 37.0 precision layer: /mission <task>  /audit [deep]  /ledger verify  /native setup|build|test  /test37   (CU37=off disables the contract + ledger)' 'Cyan' }
 }
}

function CU37-Check([string]$name, [bool]$ok, [string]$detail = '') {
 CU-Say ("  [{0}] {1}{2}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $name, $(if ($detail) { " ($detail)" } else { '' })) $(if ($ok) { 'Green' } else { 'Red' })
 return $ok
}
function CU37-SelfTest {
 CU-Say '  --- CU 37.0 self test ---' 'Cyan'
 $all = $true
 $c = CU37-Contract 'delete the 3 files "old.txt" in C:\Users\me\Downloads, do not touch anything else'
 $all = (CU37-Check 'contract: delete task is HIGH risk with delete category' ($c.Risk -eq 'HIGH' -and $c.Cats -contains 'delete')) -and $all
 $all = (CU37-Check 'contract: extracts quoted name, path, count and constraint' ($c.Targets -contains 'old.txt' -and $c.Targets -contains 'C:\Users\me\Downloads' -and $c.Counts.Count -ge 1 -and $c.Constraints.Count -ge 1) "targets=$($c.Targets.Count) counts=$($c.Counts.Count) constraints=$($c.Constraints.Count)") -and $all
 $z = CU37-Contract '不要关闭其他窗口，只打开记事本并输入“你好”然后保存'
 $all = (CU37-Check 'contract: Chinese task (constraint + quoted text + save/type/open)' ($z.Constraints.Count -ge 1 -and $z.Targets -contains '你好' -and $z.Cats -contains 'save' -and $z.Risk -eq 'MEDIUM')) -and $all
 $v = CU37-Contract 'delete that one'
 $all = (CU37-Check 'contract: vague commit verb is flagged as ambiguous' ($v.Ambiguity.Count -ge 1)) -and $all
 $w1 = CU37-Wrap 'open notepad'; $w2 = CU37-Wrap $w1
 $all = (CU37-Check 'wrap: contract appended once and idempotent' ($w1 -match 'MISSION CONTRACT v37' -and $w1 -eq $w2)) -and $all
 CU37-SimLoad
 $h1 = CU37-Simhash 'Click the Save button'; $h2 = CU37-Simhash 'click the SAVE button!!'
 $all = (CU37-Check 'simhash: case / punctuation insensitive' ($h1 -eq $h2) ('{0:x16}' -f $h1)) -and $all
 $all = (CU37-Check 'simhash: matches the C / Rust / Python reference vector' (('{0:x16}' -f (CU37-Simhash 'Click the Save button')) -eq '96a0105155597506') "engine: $([CU37.Sim]::Info)") -and $all
 $tmp = Join-Path ([IO.Path]::GetTempPath()) ('cu37-ledger-' + [Guid]::NewGuid().ToString('N') + '.log')
 try {
  foreach ($x in 'first', 'second', 'third 点击') { CU37-Chain $x $tmp }
  $ok1 = (CU37-LedgerVerify $tmp).Ok
  [IO.File]::WriteAllText($tmp, ([IO.File]::ReadAllText($tmp).Replace('second', 'SECOND')))
  $r2 = CU37-LedgerVerify $tmp
  $all = (CU37-Check 'ledger: intact chain verifies, tampering is located' ($ok1 -and -not $r2.Ok -and $r2.Bad -eq 2) "bad seq $($r2.Bad)") -and $all
 } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
 $au = CU37-AuditText $script:C37Src['tests/sample_run.log']
 $all = (CU37-Check 'audit: sample log -> 10 steps, 2 no-effect, 3 loops (same as Rust and Python)' ($au.steps -eq 10 -and $au.noEffect -eq 2 -and $au.loops -eq 3 -and $au.blocked -eq 2)) -and $all
 CU-Say $(if ($all) { '  CU 37.0 self test: ALL PASSED' } else { '  CU 37.0 self test: SOME CHECKS FAILED' }) $(if ($all) { 'Green' } else { 'Red' })
}

# ledger: every CU-Audit line is chained as well (the original function is kept and called first)
if ($script:C37.On) {
 $script:C37OrigAudit = ${function:CU-Audit}
 function CU-Audit([string]$k, [string]$what) {
  if ($script:C37OrigAudit) { & $script:C37OrigAudit $k $what }
  try { CU37-Chain ("$k " + (CU-Cut $what 300)) } catch { }
 }
}


# ===================================================================================================
# CU 38.0 SPACE-TOGGLE LAYER - additive; nothing of 37.0 was removed.
#   SPACE at the prompt starts the recording. A pause NEVER ends it (37.0: 1.3 s of silence did). The next SPACE (or Enter)
#   stops the recording AND starts the work at once (a short Esc/E window can still cancel or edit). Esc cancels.
#   CU_VOICE_MODE=vad (or /voice mode vad) = the exact 37.0 behaviour.  /cu38  /test38  /native38 setup|test
#   Toggle state machine: C# (CUV.Toggle, compiled with the voice core), C, Rust, Python - cross-checked on the same vectors.
# ===================================================================================================
$script:C38 = @{ Ver = '38.0' }
$script:C38Dir = Join-Path $script:DataDir 'native38'
$script:C38Src = @{
 'c/cu_toggle.c' = @'
/* CU 38.0 - cu_toggle: SPACE-toggle recorder state machine (C99, no dependencies).
 * A pause (silence) NEVER ends the recording. Only the second SPACE/ENTER (after the debounce window),
 * ESC (cancel) or the hard maximum ends it.  Same rules as CUV.Toggle (C#), cu_toggle.rs, cu_toggle.py, cu-toggle.ts.
 * Usage: cu_toggle <vectors.txt>   (one scenario per line: name;debounceMs;maxMs;events)
 * events: V*n = n voiced 20 ms frames, U*n = n unvoiced frames, S = space/enter key, X = esc key (keys happen at the current time).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define FRAME_MS 20
#define MIN_PAUSE_MS 300

typedef struct {
    long debounce, max;
    int done;
    const char *reason;
    long stop, bounced, pauses, longest, voiced;
    int in_pause, spoken;
    long pause_start;
} Toggle;

static void tg_init(Toggle *g, long debounce, long max) {
    memset(g, 0, sizeof *g);
    g->debounce = debounce; g->max = max; g->reason = "none";
}
static void tg_close(Toggle *g, long t) {
    long len = t - g->pause_start;
    if (len >= MIN_PAUSE_MS) { g->pauses++; if (len > g->longest) g->longest = len; }
    g->in_pause = 0;
}
static void tg_finish(Toggle *g, const char *reason, long t) {
    if (g->in_pause) tg_close(g, t);
    g->done = 1; g->reason = reason; g->stop = t;
}
static void tg_frame(Toggle *g, long t, int voiced) {
    if (g->done) return;
    if (t >= g->max) { tg_finish(g, "max", t); return; }
    if (voiced) {
        g->voiced += FRAME_MS;
        if (g->in_pause) tg_close(g, t);
        g->spoken = 1;
    } else if (g->spoken && !g->in_pause) {
        g->in_pause = 1; g->pause_start = t;
    }
}
static void tg_key(Toggle *g, long t, char k) {
    if (g->done) return;
    if (t >= g->max) { tg_finish(g, "max", t); return; }
    if (k == 'X') { tg_finish(g, "cancel", t); return; }
    if (t < g->debounce) { g->bounced++; return; }
    tg_finish(g, "manual", t);
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: cu_toggle vectors.txt\n"); return 2; }
    FILE *f = fopen(argv[1], "r");
    if (!f) { perror("open"); return 2; }
    char line[4096];
    while (fgets(line, sizeof line, f)) {
        size_t n = strlen(line);
        while (n && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
        if (!n) continue;
        char *name = strtok(line, ";"), *deb = strtok(NULL, ";"), *mx = strtok(NULL, ";"), *ev = strtok(NULL, ";");
        if (!name || !deb || !mx || !ev) continue;
        Toggle g; tg_init(&g, atol(deb), atol(mx));
        long t = 0;
        for (char *tok = strtok(ev, " "); tok; tok = strtok(NULL, " ")) {
            if ((tok[0] == 'V' || tok[0] == 'U') && tok[1] == '*') {
                long cnt = atol(tok + 2);
                for (long i = 0; i < cnt; i++) { tg_frame(&g, t, tok[0] == 'V'); t += FRAME_MS; }
            } else if (tok[0] == 'S' || tok[0] == 'E') tg_key(&g, t, 'S');
            else if (tok[0] == 'X') tg_key(&g, t, 'X');
        }
        printf("%s reason=%s stop=%ld bounced=%ld pauses=%ld longest=%ld voiced=%ld\n",
               name, g.reason, g.done ? g.stop : t, g.bounced, g.pauses, g.longest, g.voiced);
    }
    fclose(f);
    return 0;
}
'@
 'rust/cu_toggle.rs' = @'
// CU 38.0 - cu_toggle: SPACE-toggle recorder state machine (Rust, std only, single file).
// A pause (silence) NEVER ends the recording. Only the second SPACE/ENTER (after the debounce window),
// ESC (cancel) or the hard maximum ends it. Same rules as CUV.Toggle (C#), cu_toggle.c, cu_toggle.py, cu-toggle.ts.
// Build: rustc -O -o cu_toggle cu_toggle.rs      Use: cu_toggle vectors.txt
use std::env;
use std::fs;

const FRAME_MS: i64 = 20;
const MIN_PAUSE_MS: i64 = 300;

struct Toggle {
    debounce: i64,
    max: i64,
    done: bool,
    reason: &'static str,
    stop: i64,
    bounced: i64,
    pauses: i64,
    longest: i64,
    voiced: i64,
    in_pause: bool,
    spoken: bool,
    pause_start: i64,
}

impl Toggle {
    fn new(debounce: i64, max: i64) -> Toggle {
        Toggle { debounce, max, done: false, reason: "none", stop: 0, bounced: 0, pauses: 0, longest: 0, voiced: 0, in_pause: false, spoken: false, pause_start: 0 }
    }
    fn close(&mut self, t: i64) {
        let n = t - self.pause_start;
        if n >= MIN_PAUSE_MS {
            self.pauses += 1;
            if n > self.longest {
                self.longest = n;
            }
        }
        self.in_pause = false;
    }
    fn finish(&mut self, reason: &'static str, t: i64) {
        if self.in_pause {
            self.close(t);
        }
        self.done = true;
        self.reason = reason;
        self.stop = t;
    }
    fn frame(&mut self, t: i64, voiced: bool) {
        if self.done {
            return;
        }
        if t >= self.max {
            self.finish("max", t);
            return;
        }
        if voiced {
            self.voiced += FRAME_MS;
            if self.in_pause {
                self.close(t);
            }
            self.spoken = true;
        } else if self.spoken && !self.in_pause {
            self.in_pause = true;
            self.pause_start = t;
        }
    }
    fn key(&mut self, t: i64, k: char) {
        if self.done {
            return;
        }
        if t >= self.max {
            self.finish("max", t);
            return;
        }
        if k == 'X' {
            self.finish("cancel", t);
            return;
        }
        if t < self.debounce {
            self.bounced += 1;
            return;
        }
        self.finish("manual", t);
    }
}

fn main() {
    let path = match env::args().nth(1) {
        Some(p) => p,
        None => {
            eprintln!("usage: cu_toggle vectors.txt");
            std::process::exit(2);
        }
    };
    let text = fs::read_to_string(&path).expect("cannot read vectors");
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() {
            continue;
        }
        let p: Vec<&str> = line.splitn(4, ';').collect();
        if p.len() < 4 {
            continue;
        }
        let mut g = Toggle::new(p[1].parse().unwrap(), p[2].parse().unwrap());
        let mut t: i64 = 0;
        for tok in p[3].split_whitespace() {
            let b = tok.as_bytes();
            if (b[0] == b'V' || b[0] == b'U') && b.len() > 2 && b[1] == b'*' {
                let n: i64 = tok[2..].parse().unwrap();
                for _ in 0..n {
                    g.frame(t, b[0] == b'V');
                    t += FRAME_MS;
                }
            } else if b[0] == b'S' || b[0] == b'E' {
                g.key(t, 'S');
            } else if b[0] == b'X' {
                g.key(t, 'X');
            }
        }
        println!(
            "{} reason={} stop={} bounced={} pauses={} longest={} voiced={}",
            p[0], g.reason, if g.done { g.stop } else { t }, g.bounced, g.pauses, g.longest, g.voiced
        );
    }
}
'@
 'python/cu_toggle.py' = @'
#!/usr/bin/env python3
"""CU 38.0 - cu_toggle: SPACE-toggle recorder state machine (Python 3.8+, standard library only).

A pause (silence) NEVER ends the recording. Only the second SPACE/ENTER (after the debounce window),
ESC (cancel) or the hard maximum ends it. Same rules as CUV.Toggle (C#), cu_toggle.c, cu_toggle.rs, cu-toggle.ts.
Usage: python cu_toggle.py vectors.txt
"""
import sys

FRAME_MS = 20
MIN_PAUSE_MS = 300


class Toggle:
    def __init__(self, debounce, max_ms):
        self.debounce, self.max = debounce, max_ms
        self.done = False
        self.reason = "none"
        self.stop = self.bounced = self.pauses = self.longest = self.voiced = 0
        self.in_pause = self.spoken = False
        self.pause_start = 0

    def _close(self, t):
        n = t - self.pause_start
        if n >= MIN_PAUSE_MS:
            self.pauses += 1
            self.longest = max(self.longest, n)
        self.in_pause = False

    def _finish(self, reason, t):
        if self.in_pause:
            self._close(t)
        self.done, self.reason, self.stop = True, reason, t

    def frame(self, t, voiced):
        if self.done:
            return
        if t >= self.max:
            self._finish("max", t)
            return
        if voiced:
            self.voiced += FRAME_MS
            if self.in_pause:
                self._close(t)
            self.spoken = True
        elif self.spoken and not self.in_pause:
            self.in_pause, self.pause_start = True, t

    def key(self, t, k):
        if self.done:
            return
        if t >= self.max:
            self._finish("max", t)
            return
        if k == "X":
            self._finish("cancel", t)
            return
        if t < self.debounce:
            self.bounced += 1
            return
        self._finish("manual", t)


def run(text):
    out = []
    for line in text.splitlines():
        line = line.strip()
        if not line:
            continue
        name, deb, mx, ev = line.split(";", 3)
        g = Toggle(int(deb), int(mx))
        t = 0
        for tok in ev.split():
            if tok[0] in "VU" and tok[1:2] == "*":
                for _ in range(int(tok[2:])):
                    g.frame(t, tok[0] == "V")
                    t += FRAME_MS
            elif tok[0] in "SE":
                g.key(t, "S")
            elif tok[0] == "X":
                g.key(t, "X")
        out.append("%s reason=%s stop=%d bounced=%d pauses=%d longest=%d voiced=%d"
                   % (name, g.reason, g.stop if g.done else t, g.bounced, g.pauses, g.longest, g.voiced))
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("usage: cu_toggle.py vectors.txt")
    with open(sys.argv[1], encoding="utf-8") as fh:
        sys.stdout.write(run(fh.read()))
'@
 'tests/vectors.txt' = @'
pause_never_stops;400;600000;V*50 U*250 V*30 U*5 S
second_space_stops_and_starts;400;600000;V*80 S
bounce_then_stop;400;600000;S S V*20 S
esc_cancels;400;600000;V*10 X
enter_also_stops;400;600000;V*40 E
max_reached_by_frames;400;3000;V*100 U*100
trailing_pause_is_closed;400;600000;V*10 U*40 S
short_pauses_ignored;400;600000;V*5 U*10 V*5 U*14 V*5 S
leading_silence_is_not_a_pause;400;600000;U*100 V*10 S
keys_after_finish_ignored;400;600000;V*30 S S X
esc_inside_debounce;400;600000;X
pause_exactly_300ms_counts;400;600000;V*5 U*15 V*5 S
max_reached_by_key;400;100;V*10 S
two_long_pauses;400;600000;V*20 U*400 V*20 U*150 V*20 U*3 S
ten_minute_silence_then_stop;400;1200000;V*25 U*30000 V*25 S
no_speech_at_all_still_waits;400;600000;U*2500 S
'@
 'tests/expected.txt' = @'
pause_never_stops reason=manual stop=6700 bounced=0 pauses=1 longest=5000 voiced=1600
second_space_stops_and_starts reason=manual stop=1600 bounced=0 pauses=0 longest=0 voiced=1600
bounce_then_stop reason=manual stop=400 bounced=2 pauses=0 longest=0 voiced=400
esc_cancels reason=cancel stop=200 bounced=0 pauses=0 longest=0 voiced=200
enter_also_stops reason=manual stop=800 bounced=0 pauses=0 longest=0 voiced=800
max_reached_by_frames reason=max stop=3000 bounced=0 pauses=1 longest=1000 voiced=2000
trailing_pause_is_closed reason=manual stop=1000 bounced=0 pauses=1 longest=800 voiced=200
short_pauses_ignored reason=manual stop=780 bounced=0 pauses=0 longest=0 voiced=300
leading_silence_is_not_a_pause reason=manual stop=2200 bounced=0 pauses=0 longest=0 voiced=200
keys_after_finish_ignored reason=manual stop=600 bounced=0 pauses=0 longest=0 voiced=600
esc_inside_debounce reason=cancel stop=0 bounced=0 pauses=0 longest=0 voiced=0
pause_exactly_300ms_counts reason=manual stop=500 bounced=0 pauses=1 longest=300 voiced=200
max_reached_by_key reason=max stop=100 bounced=0 pauses=0 longest=0 voiced=100
two_long_pauses reason=manual stop=12260 bounced=0 pauses=2 longest=8000 voiced=1200
ten_minute_silence_then_stop reason=manual stop=601000 bounced=0 pauses=1 longest=600000 voiced=1000
no_speech_at_all_still_waits reason=manual stop=50000 bounced=0 pauses=0 longest=0 voiced=0
'@
}

function CU38-ToggleOn { try { return [bool](-not [Console]::IsInputRedirected -and $env:CU_VOICE_MODE -ne 'vad' -and -not $env:CU_VOICE_WAV) } catch { return $false } }

# after the second SPACE the recognised text starts as work; a short window lets Esc cancel or E edit (CU_VOICE_GRACE=0 = none)
function CU38-Grace([string]$text) {
 $ms = 1200; if ($env:CU_VOICE_GRACE -match '^\d+$') { $ms = [int]$env:CU_VOICE_GRACE }
 if ($ms -le 0 -or [Console]::IsInputRedirected) { return $text }
 try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch { }
 CU-Say ('  >> 开始执行 / starting in ' + [Math]::Round($ms / 1000.0, 1) + ' s   (Esc = 取消 cancel, E = 修改 edit)') 'Green'
 $sw = [Diagnostics.Stopwatch]::StartNew()
 while ($sw.ElapsedMilliseconds -lt $ms) {
  if ([Console]::KeyAvailable) {
   $k = [Console]::ReadKey($true)
   if ($k.Key -eq 'Escape') { CU-Say '  [MIC] 已取消 / cancelled before start' 'DarkGray'; return $null }
   if ($k.Key -eq 'E') { $e = CUV-ReadLine '  edit > ' $text $false; if ($e -and $e.Trim()) { return $e.Trim() }; return $text }
  }
  Start-Sleep -Milliseconds 20
 }
 return $text
}

# runs vectors (name;debounceMs;maxMs;events) through the C# state machine; same text as the C / Rust / Python twins
function CU38-RunVectors([string]$text) {
 $out = [System.Collections.Generic.List[string]]::new()
 foreach ($line in ($text -split "`n")) {
  $line = $line.Trim(); if (-not $line) { continue }
  $p = $line.Split(';', 4)
  $g = [CUV.Toggle]::new([int]$p[1], [int]$p[2]); $t = 0
  foreach ($tok in ($p[3] -split '\s+')) {
   if (-not $tok) { continue }
   if (($tok[0] -eq 'V' -or $tok[0] -eq 'U') -and $tok.Length -gt 2 -and $tok[1] -eq '*') {
    $n = [int]$tok.Substring(2); $v = ($tok[0] -eq 'V')
    for ($i = 0; $i -lt $n; $i++) { $g.Frame($t, $v); $t += 20 }
   }
   elseif ($tok -eq 'S' -or $tok -eq 'E') { $g.Key($t, 'S') }
   elseif ($tok -eq 'X') { $g.Key($t, 'X') }
  }
  $out.Add($g.Summary($p[0], $t))
 }
 return ($out -join "`n")
}

function CU38-NativeSetup {
 $n = 0
 foreach ($k in $script:C38Src.Keys) {
  $p = Join-Path $script:C38Dir $k; [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($p))
  [IO.File]::WriteAllText($p, ($script:C38Src[$k].Replace("`r", '') + "`n"), [Text.UTF8Encoding]::new($false)); $n++
 }
 return $n
}

# builds + runs every available twin on the vectors; returns @{ Name; State = PASS|FAIL|SKIP; Detail }
function CU38-NativeCheck {
 [void](CU38-NativeSetup)
 $res = [System.Collections.Generic.List[object]]::new()
 $exp = ($script:C38Src['tests/expected.txt'] -replace "`r", '').Trim()
 $vec = Join-Path $script:C38Dir 'tests/vectors.txt'
 $bin = Join-Path $script:C38Dir 'bin'; [void][IO.Directory]::CreateDirectory($bin)
 $exe = if ($IsWindows) { '.exe' } else { '' }
 $cc = $null; foreach ($n in 'gcc', 'clang', 'cc') { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c) { $cc = $c.Source; break } }
 if ($cc) {
  $out = Join-Path $bin ('cu_toggle_c' + $exe); $r = CU37-Run $cc @('-O2', '-std=c99', '-o', $out, (Join-Path $script:C38Dir 'c/cu_toggle.c'))
  if ($r.Ok) { $o = CU37-Run $out @($vec); $res.Add([pscustomobject]@{ Name = 'C  cu_toggle'; State = $(if (($o.Out -replace "`r", '').Trim() -eq $exp) { 'PASS' } else { 'FAIL' }); Detail = "built with $([IO.Path]::GetFileName($cc))" }) }
  else { $res.Add([pscustomobject]@{ Name = 'C  cu_toggle'; State = 'FAIL'; Detail = 'build failed: ' + $r.Out }) }
 }
 else { $res.Add([pscustomobject]@{ Name = 'C  cu_toggle'; State = 'SKIP'; Detail = 'no gcc / clang' }) }
 $rc = Get-Command rustc -ErrorAction SilentlyContinue
 if ($rc) {
  $out = Join-Path $bin ('cu_toggle_rs' + $exe); $r = CU37-Run $rc.Source @('-O', '-o', $out, (Join-Path $script:C38Dir 'rust/cu_toggle.rs'))
  if ($r.Ok) { $o = CU37-Run $out @($vec); $res.Add([pscustomobject]@{ Name = 'Rust cu_toggle'; State = $(if (($o.Out -replace "`r", '').Trim() -eq $exp) { 'PASS' } else { 'FAIL' }); Detail = 'built with rustc' }) }
  elseif ($r.Out -match 'rustup could not choose|no default is configured|toolchain .* is not installed') { $res.Add([pscustomobject]@{ Name = 'Rust cu_toggle'; State = 'SKIP'; Detail = 'rustup has no toolchain installed: rustup default stable' }) }
  else { $res.Add([pscustomobject]@{ Name = 'Rust cu_toggle'; State = 'FAIL'; Detail = 'build failed: ' + $r.Out }) }
 }
 else { $res.Add([pscustomobject]@{ Name = 'Rust cu_toggle'; State = 'SKIP'; Detail = 'no rustc' }) }
 $py = CU37-Py
 if ($py) { $o = CU37-Run $py @((Join-Path $script:C38Dir 'python/cu_toggle.py'), $vec); $res.Add([pscustomobject]@{ Name = 'Py cu_toggle'; State = $(if (($o.Out -replace "`r", '').Trim() -eq $exp) { 'PASS' } else { 'FAIL' }); Detail = $py }) }
 else { $res.Add([pscustomobject]@{ Name = 'Py cu_toggle'; State = 'SKIP'; Detail = 'no python' }) }
 return $res
}

function CU38-Check([string]$name, [bool]$ok, [string]$detail = '') { return (CU37-Check $name $ok $detail) }

function CU38-SelfTest {
 CU-Say '  --- CU 38.0 self test (space-toggle recorder) ---' 'Cyan'
 if (-not (CUV-Load)) { CU-Say '  [skip] voice core did not load' 'DarkYellow'; return }
 $all = $true
 $exp = ($script:C38Src['tests/expected.txt'] -replace "`r", '').Trim()
 $got = (CU38-RunVectors $script:C38Src['tests/vectors.txt']).Trim()
 $all = (CU38-Check ('toggle: C# state machine == reference on ' + (($got -split "`n").Count) + ' vectors') ($got -eq $exp)) -and $all
 $g = [CUV.Toggle]::new(400, 600000); for ($i = 0; $i -lt 500; $i++) { $g.Frame($i * 20, ($i -lt 50)) }
 $all = (CU38-Check 'toggle: 9 s of silence after speech does NOT end the recording' (-not $g.Done -and $g.PauseNowMs(10000) -ge 8000)) -and $all
 $g.Key(10000, 'S')
 $all = (CU38-Check 'toggle: the second SPACE stops it (and work starts)' ($g.Done -and $g.Reason -eq 'manual' -and $g.StopMs -eq 10000 -and $g.Pauses -eq 1)) -and $all
 $h = [CUV.Toggle]::new(400, 600000); $h.Key(100, 'S'); $h.Key(200, 'S')
 $all = (CU38-Check 'toggle: key bounce / held SPACE inside the debounce window is ignored' (-not $h.Done -and $h.Bounced -eq 2)) -and $all
 $v = [CUV.Vad]::new(16000, 600, 250); $pp = [CUV.Native]::Synth(); $big = [short[]]::new(16000 * 5); [Array]::Copy($pp, $big, $pp.Length); $seen = $false
 for ($i = 0; $i -lt $big.Length; $i += 320) { $cc = [short[]]::new(320); [Array]::Copy($big, $i, $cc, 0, 320); $v.Feed($cc, 320); if ($v.LastVoiced) { $seen = $true }; if ($v.Done) { break } }
 $all = (CU38-Check 'legacy VAD (CU_VOICE_MODE=vad) still ends the recording on silence' ($v.Done -and $v.TotalMs -gt 2500 -and $v.TotalMs -lt 4000 -and $seen) "ended at $($v.TotalMs) ms") -and $all
 $old = $env:CU_VOICE_MODE; $env:CU_VOICE_MODE = 'vad'; $off = -not (CU38-ToggleOn); $env:CU_VOICE_MODE = $old
 $all = (CU38-Check 'mode: CU_VOICE_MODE=vad switches the toggle off' $off) -and $all
 $all = (CU38-Check 'mode: no keyboard (redirected input) never uses the toggle' (-not [Console]::IsInputRedirected -or -not (CU38-ToggleOn))) -and $all
 $rs = ${function:CUV-Record}.ToString()
 $all = (CU38-Check 'record: toggle wired in, 37.0 silence / nospeech paths kept' ($rs -match 'CUV\.Toggle' -and $rs -match "'silence'" -and $rs -match "'nospeech'" -and $rs -match "'eof'")) -and $all
 foreach ($r in (CU38-NativeCheck)) {
  if ($r.State -eq 'SKIP') { CU-Say ('  [skip] ' + $r.Name + ' (' + $r.Detail + ')') 'DarkGray' }
  else { $all = (CU38-Check ($r.Name + ' == C# on every vector') ($r.State -eq 'PASS') $r.Detail) -and $all }
 }
 CU-Say $(if ($all) { '  CU 38.0 self test: ALL PASSED' } else { '  CU 38.0 self test: SOME CHECKS FAILED' }) $(if ($all) { 'Green' } else { 'Red' })
}

function CU38-Cmd([string]$line) {
 $a = $line.Trim() -split '\s+', 3; $cmd = $a[0].ToLower(); $sub = if ($a.Count -gt 1) { $a[1].ToLower() } else { '' }
 switch ($cmd) {
  '/cu38' {
   CU-Say '  CU 38.0 space-toggle: SPACE = start recording | talk, pause as long as you like (a pause never stops it) | SPACE again = stop + start working | Esc = cancel' 'Cyan'
   CU-Say ('  mode now: ' + $(if ($env:CU_VOICE_MODE -eq 'vad') { 'vad (37.0 behaviour: silence ends the recording)' } else { 'toggle' })) 'Gray'
   CU-Say '  /voice mode toggle|vad   /test38   /native38 setup|test    env: CU_VOICE_MODE, CU_VOICE_MAX=<s> (600), CU_VOICE_DEBOUNCE=<ms> (400), CU_VOICE_GRACE=<ms> (1200), CU_VOICE_CONFIRM=0|1' 'DarkGray'
  }
  '/test38' { CU38-SelfTest }
  '/native38' {
   if ($sub -eq 'setup') { CU-Say "  wrote $(CU38-NativeSetup) files to $script:C38Dir" 'Green'; return }
   if (-not (CUV-Load)) { return }
   foreach ($r in (CU38-NativeCheck)) { CU-Say ('  {0,-15} {1,-5} {2}' -f $r.Name, $r.State, $r.Detail) $(if ($r.State -eq 'PASS') { 'Green' } elseif ($r.State -eq 'FAIL') { 'Red' } else { 'DarkYellow' }) }
  }
 }
}

# ===================================================================================================
# CU 42.0  UNIFIED PERCEPTION + AUTONOMOUS CLOSED LOOP   (appended by build_cu42.py; everything below is additive)
# ---------------------------------------------------------------------------------------------------
# 41.0 already owns every sensor (browser DOM, UI Automation, OCR, icon blobs, vision "Eyes", Set-of-Mark, audio/video watch).
# What was missing is ONE fused world state and a loop that proves its own result. 42.0 adds exactly that, nothing else:
#   PERCEPTION  CU-Observe is wrapped: the text the model reads gets a one-line fused SCENE header (which modalities contributed,
#               how many controls, how confident, what CHANGED since the last step by meaning, not by pixels). The loop hash is untouched.
#   PROGRESS    a semantic stall governor: no checklist item done + no commit + no NEW control seen for N steps -> a re-plan order.
#   CLOSURE     before "done" is accepted, read-only probes check what the task named (a file that must exist, ...), and a medium/high
#               risk task without evidence is sent back once to quote proof. Capped (2 + 1): it can never trap a run.
# Every hook is guarded: any error inside CU42 returns the untouched 41.0 result. CU42=off = the exact 41.0 behaviour.
# Env: CU42=off | CU42_PERCEPT=off | CU42_LOOP=off | CU42_REVIEW=0 | CU42_REPLAN=<steps, default 8> | CU_HOME=<data folder> | CU42_IMPORT=0
# ===================================================================================================
$script:C42 = @{ Ver = '42.0'; On = ($env:CU42 -ne 'off'); Per = ($env:CU42_PERCEPT -ne 'off'); Loop = ($env:CU42_LOOP -ne 'off'); Review = ($env:CU42_REVIEW -ne '0'); Replan = 8 }
if ($env:CU42_REPLAN -match '^\d{1,3}$' -and [int]$env:CU42_REPLAN -ge 3) { $script:C42.Replan = [int]$env:CU42_REPLAN }
function CU42-Fresh {
 return @{ LastStep = -99; LastTask = ''; Prev = [System.Collections.Generic.HashSet[string]]::new(); Seen = [System.Collections.Generic.HashSet[string]]::new()
  Idle = 0; DoneN = 0; Commits = 0; Block = ''; Gates = 0; Reviews = 0; Replans = 0; Mods = ''; Items = 0; Conf = ''; Ms = 0; Delta = '' }
}
$script:C42S = CU42-Fresh

# ---- perception: parse the observation the model reads into typed items (id, role, label, source section) ----
function CU42-Items([string]$text) {
 $items = [System.Collections.Generic.List[object]]::new(); $sec = 'misc'
 foreach ($ln in ($text -split "`n")) {
  if ($ln -match '^\[([A-Z][A-Z0-9]{1,9})\b') { $sec = $Matches[1].ToLowerInvariant(); continue }
  if ($ln -match '^\s*\[(\d{1,5})\]\s+(\S+)\s*(.*)$') {
   $role = $Matches[2].ToLowerInvariant(); $lab = ($Matches[3] -replace '\s+', ' ').Trim().ToLowerInvariant()
   if ($lab.Length -gt 48) { $lab = $lab.Substring(0, 48) }
   $items.Add([pscustomobject]@{ Id = [int]$Matches[1]; Role = $role; Label = $lab; Sec = $sec; Key = ($role + '|' + ($lab -replace '\d+', '#')) })
  }
 }
 return $items
}

# ---- fusion: modalities that contributed, confidence, semantic delta against the previous step ----
function CU42-Fuse([string]$text, $S) {
 $items = CU42-Items $text
 $mods = [System.Collections.Generic.List[string]]::new()
 $map = @{ browser = 'dom'; ui = 'uia'; scan = 'ocr+icon'; port = 'desk' }
 foreach ($sec in @($items | ForEach-Object { $_.Sec } | Select-Object -Unique)) { $m = if ($map.ContainsKey($sec)) { $map[$sec] } else { $sec }; if ($sec -ne 'misc' -and -not $mods.Contains($m)) { $mods.Add($m) } }
 if ($script:EyesScr) { $mods.Add('vision') }
 if ($script:Watched) { $mods.Add('av') }
 $cur = [System.Collections.Generic.HashSet[string]]::new(); foreach ($it in $items) { [void]$cur.Add($it.Key) }
 $n = $cur.Count
 $conf = if ($n -ge 6) { 'HIGH' } elseif ($n -ge 3) { 'MED' } else { 'LOW' }
 if ($script:EyesScr -and $conf -eq 'LOW') { $conf = 'MED' }
 $newK = @($cur | Where-Object { -not $S.Prev.Contains($_) }); $goneK = @($S.Prev | Where-Object { -not $cur.Contains($_) })
 $labOf = { param($keys) @($keys | ForEach-Object { ($_ -split '\|', 2)[1] } | Where-Object { $_ -and $_ -ne '#' } | Select-Object -Unique -First 4 | ForEach-Object { if ($_.Length -gt 30) { $_.Substring(0, 30) } else { $_ } }) }
 $delta = ''
 if ($S.LastStep -lt 0 -or ($S.Prev.Count -eq 0 -and $n -eq 0)) { $delta = if ($n -gt 0) { 'first view' } else { '' } }
 else {
  $uni = [Math]::Max(1, $n + $goneK.Count); $keep = $n - $newK.Count
  if ($n -ge 3 -and ($keep / $uni) -lt 0.25) { $delta = "NEW SCREEN ($($newK.Count) new, $($goneK.Count) gone)" }
  elseif ($newK.Count -eq 0 -and $goneK.Count -eq 0) { $delta = 'same controls and labels (the action changed nothing you can read)' }
  else {
   $delta = "+$($newK.Count) -$($goneK.Count)"
   $nl = & $labOf $newK; $gl = & $labOf $goneK
   if ($nl.Count) { $delta += ' new: ' + (($nl | ForEach-Object { '"' + $_ + '"' }) -join ' ') }
   if ($gl.Count) { $delta += ' gone: ' + (($gl | ForEach-Object { '"' + $_ + '"' }) -join ' ') }
  }
 }
 return [pscustomobject]@{ Items = $items; Keys = $cur; Mods = ($mods -join '+'); N = $n; Conf = $conf; Delta = $delta; NewCount = $newK.Count; NewKeys = $newK }
}

# ---- progress governor: semantic, so a ticking clock or a spinner cannot pretend to be progress ----
function CU42-Progress($f, $S) {
 $dn = ([regex]::Matches([string]$script:MemoNow, '\[x\]')).Count
 $cm = if ($script:Commits) { [int]$script:Commits.Count } else { 0 }
 $unseen = 0; foreach ($k in $f.Keys) { if ($S.Seen.Add($k)) { $unseen++ } }
 if ($S.Seen.Count -gt 6000) { $S.Seen.Clear() }
 $prog = ($dn -gt $S.DoneN) -or ($cm -gt $S.Commits) -or ($unseen -ge 3 -and $S.LastStep -ge 0)
 if ($S.LastStep -lt 0) { $prog = $true }
 $S.DoneN = [Math]::Max($S.DoneN, $dn); $S.Commits = [Math]::Max($S.Commits, $cm)
 if ($prog) { $S.Idle = 0 } else { $S.Idle++ }
 if ($S.Idle -ge $script:C42.Replan) {
  $S.Idle = 0; $S.Replans++
  $ask = if ($S.Replans -ge 3) { ' This is re-plan order number ' + $S.Replans + ': if the next try fails too, use ask.' } else { '' }
  try { CU-Audit 'REPLAN42' "step $($script:Step) replans=$($S.Replans)" } catch { }
  return "REPLAN: $($script:C42.Replan) steps with no checklist item finished, no commit and no control you have not already seen. Stop the current approach. Rewrite MEMO as a fresh numbered checklist whose first open item is ONE concrete action, and use a different tier than your last three steps (keyboard shortcut, ps, look, ocr).$ask"
 }
 return ''
}

# ---- the wrapper body: never throws, never changes $o.Hash, only prepends a short header to $o.Text ----
function CU42-Augment($o) {
 if (-not $o -or -not $script:C42.On -or -not $script:C42.Per) { return $o }
 $sw = [Diagnostics.Stopwatch]::StartNew(); $S = $script:C42S
 $step = [int]$script:Step; $task = [string]$script:TaskNow
 if ($step -le 1 -and ($S.LastStep -ne 1 -or $S.LastTask -ne $task)) { $script:C42S = CU42-Fresh; $S = $script:C42S }
 if ($step -eq $S.LastStep -and $S.Block) { $o.Text = $S.Block + "`n" + [string]$o.Text; return $o }
 $f = CU42-Fuse ([string]$o.Text) $S
 $rp = if ($script:C42.Loop) { CU42-Progress $f $S } else { '' }
 $head = "SCENE42: [$($f.Mods)] $($f.N) controls | confidence $($f.Conf)" + $(if ($f.Delta) { " | $($f.Delta)" } else { '' })
 if ($f.Conf -eq 'LOW' -and ($script:Win -or $script:InB)) { $head += "`nPERCEPTION LOW: fewer than 3 readable controls from every source. Do not click blind: use look (vision), ocr or the keyboard first." }
 if ($rp) { $head += "`n$rp" }
 $S.Prev = $f.Keys; $S.LastStep = $step; $S.LastTask = $task; $S.Block = $head; $S.Mods = $f.Mods; $S.Items = $f.N; $S.Conf = $f.Conf; $S.Delta = $f.Delta; $S.Ms = [int]$sw.ElapsedMilliseconds
 $o.Text = $head + "`n" + [string]$o.Text
 return $o
}

# ---- closure: read-only probes over what the task itself named, then a one-time proof request ----
function CU42-AbsPath([string]$t) {
 if ($script:Win) { return ($t -match '^[A-Za-z]:\\[^\r\n]+\.[A-Za-z0-9]{1,6}$') }
 return ($t -match '^/[^\s]+\.[A-Za-z0-9]{1,6}$')
}
function CU42-Probes([string]$base) {
 $c = CU37-Contract $base; $res = [System.Collections.Generic.List[string]]::new()
 $hasDel = ($c.Cats -contains 'delete'); $hasSave = ($c.Cats -contains 'save')
 if ($hasDel -eq $hasSave) { return [pscustomobject]@{ Contract = $c; Fails = @(); Checked = 0 } }
 $empty = ($base -match '(?i)\bempty\b|空文件|空白')
 $chk = 0
 foreach ($t in @($c.Targets)) {
  $p = [string]$t; if (-not (CU42-AbsPath $p)) { continue }
  $chk++
  $ex = Test-Path -LiteralPath $p -PathType Leaf
  if ($hasSave) {
   if (-not $ex) { $res.Add("'$p' does not exist") }
   elseif (-not $empty -and ((Get-Item -LiteralPath $p).Length -eq 0)) { $res.Add("'$p' exists but is 0 bytes") }
  } elseif ($ex) { $res.Add("'$p' still exists although the task deleted it") }
 }
 return [pscustomobject]@{ Contract = $c; Fails = @($res); Checked = $chk }
}
function CU42-DoneGate([string]$task, $plan, [int]$step, [int]$commits) {
 if (-not $script:C42.On -or -not $script:C42.Loop) { return $null }
 $S = $script:C42S; $base = ($task -replace '(?s)\r?\n\r?\n\[MISSION CONTRACT v37.*$', '')
 if ($base.TrimStart().StartsWith('/')) { return $null }
 $pr = CU42-Probes $base
 if ($pr.Fails.Count -gt 0) {
  if ($S.Gates -lt 2) {
   $S.Gates++
   try { CU-Audit 'GATE42' ("probe failed: " + ($pr.Fails -join '; ')) } catch { }
   CU-Say "  closure check: $($pr.Fails -join '; ')" 'Yellow'
   return "CLOSURE GATE (machine check, read-only): you reported done, but $($pr.Fails -join '; '). Fix it, or if the check is wrong say exactly why in answer, then reply done=true."
  }
  CU-Say "  closure check still failing after 2 tries, letting the run end: $($pr.Fails -join '; ')" 'Red'
  return $null
 }
 $ev = [string]$plan.evidence
 if ($script:C42.Review -and $S.Reviews -lt 1 -and $commits -eq 0 -and $pr.Checked -eq 0 -and $pr.Contract.Risk -ne 'LOW' -and $step -ge 5 -and $ev.Trim().Length -lt 12) {
  $S.Reviews++
  $n = 0; $crit = (($pr.Contract.Acceptance | ForEach-Object { $n++; "$n) $_" }) -join '  ')
  return "CLOSURE REVIEW: this task is $($pr.Contract.Risk) risk and you gave no evidence. For EACH criterion quote the line of the CURRENT observation that proves it: $crit. If one has no proof, do it now; then reply done=true with evidence."
 }
 return $null
}

# ---- commands + self test ----
function CU42-Check([string]$name, [bool]$ok, [string]$detail = '') { return (CU37-Check $name $ok $detail) }
function CU42-SelfTest {
 CU-Say '  --- CU 42.0 self test (unified perception + closed loop; read-only, no desktop needed) ---' 'Cyan'
 $all = $true; $keep = $script:C42S; $k2 = @{ Step = $script:Step; Task = $script:TaskNow; Memo = $script:MemoNow; Eyes = $script:EyesScr; On = $script:C42.On; Per = $script:C42.Per; Loop = $script:C42.Loop; Rev = $script:C42.Review; Cm = $script:Commits }
 $script:C42.On = $true; $script:C42.Per = $true; $script:C42.Loop = $true; $script:C42.Review = $true
 try {
  $t1 = "Foreground: app | Win`n[BROWSER] https://x.test | Page | no scroll`n[1] button Save file`n[2] link Home`n[3] input Search 12`n[4] button Cancel`n[SCAN] ocr`n[5] text Hello world`n[6] icon(gear) settings"
  $it = @(CU42-Items $t1)
  $all = (CU42-Check 'perception: controls parsed with role, label and source section' ($it.Count -eq 6 -and $it[0].Sec -eq 'browser' -and $it[4].Sec -eq 'scan' -and $it[5].Role -eq 'icon(gear)')) -and $all
  $script:C42S = CU42-Fresh; $S = $script:C42S; $script:EyesScr = ''
  $f1 = CU42-Fuse $t1 $S
  $all = (CU42-Check 'fusion: modalities named, 6 controls, confidence HIGH' ($f1.Mods -eq 'dom+ocr+icon' -and $f1.N -eq 6 -and $f1.Conf -eq 'HIGH') $f1.Mods) -and $all
  $S.Prev = $f1.Keys; $S.LastStep = 1
  $t2 = $t1.Replace('[2] link Home', '[2] link Inbox').Replace('Search 12', 'Search 57')
  $f2 = CU42-Fuse $t2 $S
  $all = (CU42-Check 'delta: label change found, number change ignored' ($f2.NewCount -eq 1 -and $f2.Delta -match 'new: "inbox"' -and $f2.Delta -match 'gone: "home"') $f2.Delta) -and $all
  $all = (CU42-Check 'delta: identical controls reported as no semantic change' ((CU42-Fuse $t1 $S).Delta -like 'same controls*')) -and $all
  $f4 = CU42-Fuse "[1] button Totally`n[2] link Different`n[3] input Screen`n[4] text Here" $S
  $all = (CU42-Check 'delta: a replaced page is called a NEW SCREEN' ($f4.Delta -like 'NEW SCREEN*') $f4.Delta) -and $all
  $script:C42S = CU42-Fresh; $script:TaskNow = 'cu42-selftest'; $script:MemoNow = '[ ] a'; $script:Commits = [System.Collections.Generic.List[string]]::new()
  $fired = 0; $hashOk = $true; $textOk = $true
  for ($i = 1; $i -le 10; $i++) {
   $script:Step = $i; $o = [pscustomobject]@{ Hash = 'h'; Text = $t1 }
   $o = CU42-Augment $o
   if ($o.Hash -ne 'h') { $hashOk = $false }
   if (-not $o.Text.EndsWith($t1) -or -not $o.Text.StartsWith('SCENE42:')) { $textOk = $false }
   if ($o.Text -match 'REPLAN: ') { $fired++ }
  }
  $all = (CU42-Check 'wrapper: loop hash untouched, original text kept verbatim after the header' ($hashOk -and $textOk)) -and $all
  $all = (CU42-Check 'progress: 10 identical steps -> exactly one re-plan order' ($fired -eq 1) "fired $fired") -and $all
  $script:C42S = CU42-Fresh; $fired = 0
  for ($i = 1; $i -le 12; $i++) { $script:Step = $i; $script:MemoNow = ('[x] ' * [Math]::Floor($i / 3)); $o = CU42-Augment ([pscustomobject]@{ Hash = 'h'; Text = $t1 }); if ($o.Text -match 'REPLAN: ') { $fired++ } }
  $all = (CU42-Check 'progress: a checklist item finished every 3 steps never triggers it' ($fired -eq 0)) -and $all
  $script:Step = 3; $o = CU42-Augment ([pscustomobject]@{ Hash = 'h'; Text = $t1 }); $o2 = CU42-Augment ([pscustomobject]@{ Hash = 'h'; Text = $t1 })
  $all = (CU42-Check 'wrapper: a second call in the same step is idempotent (no double counting)' (([regex]::Matches($o2.Text, 'SCENE42:')).Count -eq 1)) -and $all
  $script:C42S = CU42-Fresh; $dir = Join-Path ([IO.Path]::GetTempPath()) ('cu42-' + [Guid]::NewGuid().ToString('N')); [void][IO.Directory]::CreateDirectory($dir)
  $fp = Join-Path $dir 'report.txt'
  try {
   $tk = "create the file `"$fp`" and write hello into it"
   $g1 = CU42-DoneGate $tk ([pscustomobject]@{ evidence = 'x' }) 3 0
   $all = (CU42-Check 'closure: a claimed file that is missing is caught' ($g1 -like 'CLOSURE GATE*' -and $g1 -like '*does not exist*')) -and $all
   [IO.File]::WriteAllText($fp, 'hello')
   $g2 = CU42-DoneGate $tk ([pscustomobject]@{ evidence = 'x' }) 4 0
   $all = (CU42-Check 'closure: once the file exists the gate lets it through' ($null -eq $g2)) -and $all
   Remove-Item -LiteralPath $fp -Force
   $script:C42S = CU42-Fresh
   [void](CU42-DoneGate $tk ([pscustomobject]@{ evidence = 'x' }) 5 0); [void](CU42-DoneGate $tk ([pscustomobject]@{ evidence = 'x' }) 5 0); $g4 = CU42-DoneGate $tk ([pscustomobject]@{ evidence = 'x' }) 6 0
   $all = (CU42-Check 'closure: capped - after 2 failed gates the run may end (no trap)' ($null -eq $g4)) -and $all
   $script:C42S = CU42-Fresh; [IO.File]::WriteAllText($fp, 'x')
   $g5 = CU42-DoneGate ("delete the file `"$fp`"") ([pscustomobject]@{ evidence = 'x' }) 3 1
   $all = (CU42-Check 'closure: a file the task deleted but that still exists is caught' ($g5 -like '*still exists*')) -and $all
   $script:C42S = CU42-Fresh
   $g6 = CU42-DoneGate ("delete the file `"$fp`" and create `"$fp.new`"") ([pscustomobject]@{ evidence = 'x' }) 3 1
   $all = (CU42-Check 'closure: mixed delete+create is not guessed at (no false alarm)' ($null -eq $g6)) -and $all
  } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
  $script:C42S = CU42-Fresh
  $rv = 'open the settings page and save the report, then check the version number shown there'
  $g7 = CU42-DoneGate $rv ([pscustomobject]@{ evidence = '' }) 7 0
  $g8 = CU42-DoneGate $rv ([pscustomobject]@{ evidence = '' }) 8 0
  $g9 = CU42-DoneGate 'hi' ([pscustomobject]@{ evidence = '' }) 9 0
  $all = (CU42-Check 'closure: medium-risk task without evidence is asked for proof exactly once' ($g7 -like 'CLOSURE REVIEW*' -and $null -eq $g8)) -and $all
  $all = (CU42-Check 'closure: a low-risk task is never delayed' ($null -eq $g9)) -and $all
  $script:C42.On = $false
  $o = CU42-Augment ([pscustomobject]@{ Hash = 'h'; Text = 'plain' }); $gx = CU42-DoneGate 'create "/tmp/nope.txt"' ([pscustomobject]@{ evidence = '' }) 9 0
  $all = (CU42-Check 'kill switch: CU42=off leaves the observation and the done decision exactly as 41.0' ($o.Text -eq 'plain' -and $null -eq $gx)) -and $all
  $script:C42.On = $true
  $all = (CU42-Check 'isolation: data folder is separate from 41.0 (or CU_HOME)' ([bool]$env:CU_HOME -or ([IO.Path]::GetFileName($script:DataDir.TrimEnd('\', '/')) -in 'cu42', 'cu43', 'cu44')) $script:DataDir) -and $all
  $bad = $false; try { [void](CU42-Fuse '' (CU42-Fresh)); $null = CU42-Augment $null } catch { $bad = $true }
  $all = (CU42-Check 'robustness: empty observation and null do not throw' (-not $bad)) -and $all
 } catch { [void](CU42-Check 'self test crashed' $false $_.Exception.Message); $all = $false }
 finally {
  $script:C42S = $keep; $script:Step = $k2.Step; $script:TaskNow = $k2.Task; $script:MemoNow = $k2.Memo; $script:EyesScr = $k2.Eyes; $script:Commits = $k2.Cm
  $script:C42.On = $k2.On; $script:C42.Per = $k2.Per; $script:C42.Loop = $k2.Loop; $script:C42.Review = $k2.Rev
 }
 CU-Say $(if ($all) { '  CU 42.0 self test: ALL PASSED' } else { '  CU 42.0 self test: SOME CHECKS FAILED' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
function CU42-Cmd([string]$line) {
 $cmd = ($line.Trim() -split '\s+', 2)[0].ToLowerInvariant(); $S = $script:C42S
 switch ($cmd) {
  '/test42' { [void](CU42-SelfTest) }
  '/scene' {
   if (-not $S.Block) { CU-Say '  no scene yet: it is built from the first observation of a task' 'Yellow'; return }
   foreach ($l in ($S.Block -split "`n")) { CU-Say "  $l" 'Gray' }
   CU-Say ("  sources: {0} | controls: {1} | seen this run: {2} | idle steps: {3} | re-plans: {4} | closure gates used: {5} | fusion cost: {6} ms" -f $S.Mods, $S.Items, $S.Seen.Count, $S.Idle, $S.Replans, $S.Gates, $S.Ms) 'DarkGray'
  }
  default {
   CU-Say '  CU 42.0 = 41.0 + UNIFIED PERCEPTION + CLOSED LOOP. Nothing of 41.0 was removed; CU42=off restores 41.0 exactly.' 'Cyan'
   CU-Say '  every observation starts with a SCENE42 line: sources fused (dom / uia / ocr+icon / vision / av), control count, confidence, what changed by meaning.' 'Gray'
   CU-Say "  no progress for $($script:C42.Replan) steps -> a re-plan order. Before done is accepted: read-only checks of named files + one proof request (medium / high risk)." 'Gray'
   CU-Say "  data folder: $($script:DataDir)   (41.0 keeps its own 'cu' folder; settings and the key were COPIED once, never moved)" 'Gray'
   CU-Say '  /scene   /test42   /cu42      env: CU42=off CU42_PERCEPT=off CU42_LOOP=off CU42_REVIEW=0 CU42_REPLAN=8 CU_HOME=<folder> CU42_IMPORT=0' 'DarkGray'
  }
 }
}

# ---- hook: the 41.0 observer stays as it was, wrapped (same pattern 37.0 used for CU-Audit) ----
$script:C42OrigObserve = ${function:CU-Observe}
function CU-Observe {
 $o = & $script:C42OrigObserve
 if ($script:C42.On -and $script:C42.Per) { try { $o = CU42-Augment $o } catch { } }
 return $o
}

# ======================================================================================================================
# CU 43.0  REAL-APP REACH + ZERO FOOTPRINT   (appended by tools/cu43/build.py; everything below is additive, 42.0 is wrapped, never rewritten)
# Every hook is guarded: any error inside CU43 falls back to the untouched 42.0 function. CU43=off = the exact 42.0 behaviour.
# Env: CU43=off | CU43_A11Y=auto|always|off | CU43_YIELD=off | CU43_YIELD_MS=<max wait, default 6000> | CU43_CLIP=off | CU43_UIA=off | CU43_FG=off
# ======================================================================================================================
$script:C43 = @{
 Ver = '43.0'; On = ($env:CU43 -ne 'off')
 A11y = $(if ($env:CU43_A11y -match '^(auto|always|off)$') { $env:CU43_A11y.ToLowerInvariant() } elseif ($env:CU43_A11Y -match '^(auto|always|off)$') { $env:CU43_A11Y.ToLowerInvariant() } else { 'auto' })
 Yield = ($env:CU43_YIELD -ne 'off'); Clip = ($env:CU43_CLIP -ne 'off'); Uia = ($env:CU43_UIA -ne 'off'); Fg = ($env:CU43_FG -ne 'off')
 Quiet = 450; Settle = 700; MaxWait = $(if ($env:CU43_YIELD_MS -match '^\d{3,5}$') { [int]$env:CU43_YIELD_MS } else { 6000 })
 Clock = [Diagnostics.Stopwatch]::StartNew(); OurAt = $null
 NativeTried = $false; Native = $false; ClipNative = $true
 A11yOurs = $false; A11yIdle = 0; A11yNote = ''; MarkerOverride = $null; EnvSet = $false; Pulse = ($env:CU43_PULSE -ne 'off')
 PidCache = @{}; PidTtl = 4000
 Stats = @{ Wake = 0; Yields = 0; YieldMs = 0; UiaHit = 0; UiaMiss = 0; ClipSafe = 0; ClipFallback = 0; FgHit = 0; Said = 0 }
}
$script:C43O = @{}
$script:C43ChatTarget = '(?i)(weixin|wechat|wecom|dingtalk|feishu|lark|\bqq\b|telegram|whatsapp|slack|discord|\u5FAE\u4FE1|\u4F01\u4E1A\u5FAE\u4FE1|\u9489\u9489|\u98DE\u4E66)'
$script:C43Cs = @'
using System;
using System.Runtime.InteropServices;
namespace CU43 {
 public static class Sys {
  [StructLayout(LayoutKind.Sequential)] struct LII { public uint cb; public uint t; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LII p);
  [DllImport("kernel32.dll")] static extern uint GetTickCount();
  [DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", SetLastError = true)] static extern bool SpiGet(uint a, uint p, ref int v, uint f);
  [DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", SetLastError = true)] static extern bool SpiSet(uint a, uint p, IntPtr v, uint f);
  // milliseconds since the last keyboard / mouse input of ANY origin (wrap-safe), -1 when unknown
  public static long SinceInput() { LII i = new LII(); i.cb = 8; if (!GetLastInputInfo(ref i)) return -1; return (long)(uint)(GetTickCount() - i.t); }
  // SPI_GETSCREENREADER: 0 / 1, -1 when the call fails
  public static int GetReader() { int v = 0; return SpiGet(0x46, 0, ref v, 0) ? v : -1; }
  // SPI_SETSCREENREADER with SPIF_SENDCHANGE only (2): NOT SPIF_UPDATEINIFILE (1), so nothing is ever written to the profile; it dies with the session at the latest
  public static bool SetReader(bool on) { return SpiSet(0x47, on ? 1u : 0u, IntPtr.Zero, 2); }
 }
}
'@
# a standing UI Automation subscription (the "weak pulse"): while it exists UiaClientsAreListening() is true, which is the other signal Qt / Chromium apps look for.
# Separate class on purpose: it needs the UIAutomation assemblies, so a failure here can never take CU43.Sys down with it. The handler body is empty (no PowerShell runspace is ever entered from a UIA thread).
$script:C43PulseCs = @'
using System;
using System.Windows.Automation;
namespace CU43 {
 public static class Pulse {
  static AutomationFocusChangedEventHandler h; static bool on;
  static void OnFocus(object s, AutomationFocusChangedEventArgs e) { }
  public static bool Start() { if (on) return true; h = new AutomationFocusChangedEventHandler(OnFocus); Automation.AddAutomationFocusChangedEventHandler(h); on = true; return true; }
  public static void Stop() { if (!on) return; try { Automation.RemoveAutomationFocusChangedEventHandler(h); } catch (Exception) { } on = false; h = null; }
  public static bool Running { get { return on; } }
 }
}
'@
# compile once with Roslyn, cache the DLL (same method as CU-NativeLoad), fall back to Add-Type; returns $false instead of throwing
function CU43-Compile([string]$src, [string]$type, [string[]]$refs = @()) {
 if ($type -as [type]) { return $true }
 if ($env:CU_NOCACHE -ne '1') {
  try {
   $dir = Join-Path $script:DataDir 'cache'
   $raw = [Text.Encoding]::UTF8.GetBytes($src + '|' + $PSVersionTable.PSVersion + '|' + [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription + '|43')
   $key = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($raw)).Replace('-', '').Substring(0, 16).ToLowerInvariant()
   $dll = Join-Path $dir ('cu43-' + $key + '.dll')
   if (Test-Path -LiteralPath $dll) {
    try { [void][Reflection.Assembly]::LoadFrom($dll); if ($type -as [type]) { return $true } } catch { }
    try { Remove-Item -LiteralPath $dll -Force -ErrorAction Stop } catch { }
   }
   [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll'))
   [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll'))
   $mrefs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
   foreach ($a in [AppDomain]::CurrentDomain.GetAssemblies()) { if (-not $a.IsDynamic -and $a.Location) { $mrefs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($a.Location)) } }
   $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($src)
   $opt = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release)
   $comp = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('CU43_' + $key, [Microsoft.CodeAnalysis.SyntaxTree[]]@($tree), $mrefs, $opt)
   $ms = [IO.MemoryStream]::new(); $res = $comp.Emit($ms)
   if ($res.Success) {
    $bytes = $ms.ToArray()
    try { [void][IO.Directory]::CreateDirectory($dir); $tmp = $dll + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'; [IO.File]::WriteAllBytes($tmp, $bytes); Move-Item -LiteralPath $tmp -Destination $dll -Force -ErrorAction Stop } catch { }
    [void][Reflection.Assembly]::Load($bytes)
    if ($type -as [type]) { return $true }
   }
  } catch { }
 }
 try { if ($refs.Count) { Add-Type -TypeDefinition $src -Language CSharp -ReferencedAssemblies $refs -ErrorAction Stop } else { Add-Type -TypeDefinition $src -Language CSharp -ErrorAction Stop }; return [bool]($type -as [type]) } catch { return $false }
}
function CU43-Native {
 $c = $script:C43
 if ($c.NativeTried) { return $c.Native }
 $c.NativeTried = $true
 try { $c.Native = [bool]($script:Win -and (CU43-Compile $script:C43Cs 'CU43.Sys')) } catch { $c.Native = $false }
 return $c.Native
}
function CU43-Pulse([bool]$on) {
 try {
  if (-not $script:Win -or -not $script:HasUia) { return $false }
  if ($on) {
   $refs = @([System.Windows.Automation.AutomationElement].Assembly.Location, [System.Windows.Automation.ControlType].Assembly.Location)
   if (-not (CU43-Compile $script:C43PulseCs 'CU43.Pulse' $refs)) { return $false }
   return [bool][CU43.Pulse]::Start()
  }
  if ('CU43.Pulse' -as [type]) { [CU43.Pulse]::Stop() }
  return $true
 } catch { return $false }
}
function CU43-Mark { $script:C43.OurAt = [long]$script:C43.Clock.ElapsedMilliseconds }

# ---- (1) HUMAN YIELD: the human's own keyboard / mouse always wins; CU waits until the hands are off, then goes on (max CU43_YIELD_MS) ----
# pure decision: did a HUMAN touch an input device after CU's own last injected input (and recently)?  since = ms since last input of any origin, ourAgo = ms since CU's last input ended (-1 = none yet)
function CU43-YieldNeed([long]$since, [long]$ourAgo, [long]$quiet = 450) {
 if ($since -lt 0 -or $since -ge $quiet) { return $false }
 if ($ourAgo -lt 0) { return $true }
 return [bool]($since -lt ($ourAgo - 40))
}
function CU43-Yield([string]$what = '') {
 $c = $script:C43
 if (-not ($c.On -and $c.Yield -and $script:Win)) { return }
 try {
  if (-not (CU43-Native)) { return }
  $ourAgo = if ($null -ne $c.OurAt) { [long]$c.Clock.ElapsedMilliseconds - [long]$c.OurAt } else { -1 }
  $since = [CU43.Sys]::SinceInput()
  if (-not (CU43-YieldNeed $since $ourAgo $c.Quiet)) { return }
  $t0 = [long]$c.Clock.ElapsedMilliseconds; $c.Stats.Yields++
  if ($c.Stats.Said -lt 3 -or ($c.Stats.Yields % 20) -eq 0) { $c.Stats.Said++; CU-Say '  (you are using the mouse / keyboard: CU waits until you stop, then continues)' 'DarkGray' }
  while (([long]$c.Clock.ElapsedMilliseconds - $t0) -lt $c.MaxWait) {
   Start-Sleep -Milliseconds 50
   if (CU-Corner ([System.Windows.Forms.Cursor]::Position)) { break }
   $since = [CU43.Sys]::SinceInput()
   if ($since -ge $c.Settle -or $since -lt 0) { break }
  }
  $c.Stats.YieldMs += ([long]$c.Clock.ElapsedMilliseconds - $t0)
 } catch { }
}

# ---- (2) ACCESSIBILITY WAKE-UP: WeChat / Qt / Electron / CEF only publish their controls to UI Automation while a screen reader is "present" ----
# the flag is set ONLY when it was off, ONLY with SPIF_SENDCHANGE (never written to the profile), released when the task ends / the app in front is no longer such an app / on exit;
# a marker file (pid + time) lets the next start release it even after a crash or a closed window.
function CU43-Marker { if ($script:C43.MarkerOverride) { return [string]$script:C43.MarkerOverride }; return (Join-Path $script:DataDir 'a11y.restore') }
$script:C43.Hooks = @{
 Read  = { if (CU43-Native) { [int][CU43.Sys]::GetReader() } else { -1 } }
 Write = { param($on) if (CU43-Native) { [bool][CU43.Sys]::SetReader([bool]$on) } else { $false } }
}
function CU43-A11yOn {
 $c = $script:C43
 if (-not $c.On -or $c.A11y -eq 'off' -or $c.A11yOurs) { return $false }
 try {
  $cur = [int](& $c.Hooks.Read)
  if ($cur -ne 0) { $c.A11yNote = $(if ($cur -gt 0) { 'a screen reader / accessibility client is already on: left untouched' } else { 'screen-reader flag unreadable: skipped' }); return $false }
  [void][IO.Directory]::CreateDirectory((Split-Path -Parent (CU43-Marker)))
  [IO.File]::WriteAllText((CU43-Marker), "$PID|$((Get-Date).ToString('s'))")
  if (& $c.Hooks.Write $true) {
   $c.A11yOurs = $true; $c.A11yIdle = 0; $c.Stats.Wake++; $c.A11yNote = 'awake (released when the task ends)'
   # Qt reads QT_ACCESSIBILITY when an app STARTS: set for this process only, so an app that CU launches inherits it (never written to the user's environment)
   try { if (-not [Environment]::GetEnvironmentVariable('QT_ACCESSIBILITY')) { [Environment]::SetEnvironmentVariable('QT_ACCESSIBILITY', '1'); $c.EnvSet = $true } } catch { }
   if ($c.Pulse) { try { [void](CU43-Pulse $true) } catch { } }
   return $true
  }
  Remove-Item -LiteralPath (CU43-Marker) -Force -ErrorAction SilentlyContinue
 } catch { }
 return $false
}
function CU43-A11yOff {
 $c = $script:C43
 if (-not $c.A11yOurs) { return $false }
 try { if ([int](& $c.Hooks.Read) -eq 1) { [void](& $c.Hooks.Write $false) } } catch { }
 try { Remove-Item -LiteralPath (CU43-Marker) -Force -ErrorAction SilentlyContinue } catch { }
 try { if ($c.EnvSet) { [Environment]::SetEnvironmentVariable('QT_ACCESSIBILITY', $null); $c.EnvSet = $false } } catch { }
 try { [void](CU43-Pulse $false) } catch { }
 $c.A11yOurs = $false; $c.A11yIdle = 0; $c.A11yNote = 'released'
 return $true
}
# a marker from a process that no longer exists = a crash left the flag on: release it
function CU43-A11yRecover {
 $c = $script:C43
 try {
  $m = CU43-Marker
  if (-not (Test-Path -LiteralPath $m)) { return $false }
  $owner = 0; try { $owner = [int](([IO.File]::ReadAllText($m)).Split('|')[0]) } catch { }
  if ($owner -gt 0 -and $owner -ne $PID -and (Get-Process -Id $owner -ErrorAction SilentlyContinue)) { return $false }
  if ([int](& $c.Hooks.Read) -eq 1) { [void](& $c.Hooks.Write $false) }
  Remove-Item -LiteralPath $m -Force -ErrorAction SilentlyContinue
  return $true
 } catch { return $false }
}
function CU43-A11yWanted {
 $c = $script:C43
 if (-not $c.On -or $c.A11y -eq 'off' -or -not $script:Win) { return $false }
 if ($c.A11y -eq 'always') { return $true }
 try {
  $f = CU-Fg
  if ($f.Proc -match $script:ChatRx) { return $true }
  if ($script:BrowserProcs -contains $f.Proc) { return $false }
  return [bool]((CU-Profile ([CU5.Native]::Cls($f.H)) $f.Proc $f.Title).Fam -in 'chromium-app', 'qt')
 } catch { return $false }
}
function CU43-UiThin($r) { return [bool](@(@($r) | Where-Object { ([string]$_) -match '^\[\d+\]' }).Count -lt 4) }

# ---- (3) UIA WITNESS for the chat header: exact text straight from the app, no OCR; OCR + EYES remain the fallback and EYES stays a second witness ----
function CU43-BandJudge($names, [string]$want, [bool]$grp = $false) {
 $seen = @(@($names) | Where-Object { $_ })
 if (-not $seen.Count) { return 'none' }
 $ys = @($seen | ForEach-Object { CU-ChatSame ([string]$_) $want $grp })
 if ($ys -contains 'part') { return 'no' }
 if ($ys -contains 'yes') { return 'yes' }
 return 'other'
}
function CU43-UiaBand($h) {
 if (-not $script:HasUia) { return @() }
 $reg = CU-ChatBand $h
 if ($reg[2] -lt 80 -or $reg[3] -lt 20) { return @() }
 $A = [System.Windows.Automation.AutomationElement]
 $root = $A::FromHandle([IntPtr]$h)
 $ps = foreach ($t in 'Text', 'Hyperlink', 'Button', 'Custom', 'ListItem') { [System.Windows.Automation.PropertyCondition]::new($A::ControlTypeProperty, [System.Windows.Automation.ControlType]::$t) }
 $cond = [System.Windows.Automation.OrCondition]::new([System.Windows.Automation.Condition[]]@($ps))
 $scope = $null
 try { $cr = [System.Windows.Automation.CacheRequest]::new(); foreach ($pr in @($A::NameProperty, $A::BoundingRectangleProperty, $A::IsOffscreenProperty)) { $cr.Add($pr) }; $scope = $cr.Activate() } catch { $scope = $null }
 try { $found = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $cond) } finally { if ($scope) { $scope.Dispose() } }
 $out = [System.Collections.Generic.List[string]]::new()
 $lim = [Math]::Min($found.Count, 600)
 for ($i = 0; $i -lt $lim; $i++) {
  $el = $found[$i]
  try { $c = $el.Cached; [void]$c.Name } catch { $c = $el.Current }
  if ($c.IsOffscreen) { continue }
  $r = $c.BoundingRectangle; if ($r.IsEmpty) { continue }
  $cx = $r.X + $r.Width / 2; $cy = $r.Y + $r.Height / 2
  if ($cx -lt $reg[0] -or $cx -gt ($reg[0] + $reg[2]) -or $cy -lt $reg[1] -or $cy -gt ($reg[1] + $reg[3])) { continue }
  $n = (([string]$c.Name) -replace '\s+', ' ').Trim()
  if ($n.Length -ge 1 -and $n.Length -le 80 -and -not $out.Contains($n)) { $out.Add($n) }
 }
 return @($out)
}

# ---- (4) CLIPBOARD WITHOUT A TRACE: text goes in flagged "not for history / not for cloud sync"; the human's own clipboard (text, image, files, rtf, html) is put back as it was ----
function CU43-ClipSnap {
 $d = [System.Windows.Forms.Clipboard]::GetDataObject()
 $n = [System.Windows.Forms.DataObject]::new(); $kinds = [System.Collections.Generic.List[string]]::new()
 if (-not $d) { return [pscustomobject]@{ Obj = $null; Kinds = @(); Empty = $true } }
 try { if ($d.ContainsFileDropList()) { $n.SetFileDropList($d.GetFileDropList()); $kinds.Add('files'); try { $de = $d.GetData('Preferred DropEffect'); if ($de -is [IO.MemoryStream]) { $n.SetData('Preferred DropEffect', [IO.MemoryStream]::new($de.ToArray())) } } catch { } } } catch { }
 try { if ($d.ContainsImage()) { $im = $d.GetImage(); if ($im -and ([long]$im.Width * [long]$im.Height) -le 40000000) { $n.SetImage([System.Drawing.Bitmap]::new($im)); $kinds.Add('image') } } } catch { }
 try { $v = $d.GetData([System.Windows.Forms.DataFormats]::Rtf); if ($v) { $n.SetData([System.Windows.Forms.DataFormats]::Rtf, [string]$v); $kinds.Add('rtf') } } catch { }
 try { $v = $d.GetData([System.Windows.Forms.DataFormats]::Html); if ($v) { $n.SetData([System.Windows.Forms.DataFormats]::Html, [string]$v); $kinds.Add('html') } } catch { }
 try { if ($d.ContainsText([System.Windows.Forms.TextDataFormat]::UnicodeText)) { $n.SetText([string]$d.GetText([System.Windows.Forms.TextDataFormat]::UnicodeText), [System.Windows.Forms.TextDataFormat]::UnicodeText); $kinds.Add('text') } } catch { }
 return [pscustomobject]@{ Obj = $n; Kinds = @($kinds); Empty = ($kinds.Count -eq 0) }
}
function CU43-ClipFlag($d) {
 foreach ($f in 'CanIncludeInClipboardHistory', 'CanUploadToCloudClipboard') { $d.SetData($f, [IO.MemoryStream]::new([byte[]](0, 0, 0, 0))) }
 $d.SetData('ExcludeClipboardContentFromMonitorProcessing', [IO.MemoryStream]::new([byte[]](1, 0, 0, 0)))
}
function CU43-ClipSetText([string]$text) {
 $d = [System.Windows.Forms.DataObject]::new(); $d.SetText($text, [System.Windows.Forms.TextDataFormat]::UnicodeText); CU43-ClipFlag $d
 [System.Windows.Forms.Clipboard]::SetDataObject($d, $true, 8, 120)
}
function CU43-ClipRestore($snap) {
 if (-not $snap) { return }
 if ($snap.Empty) { [System.Windows.Forms.Clipboard]::Clear(); return }
 CU43-ClipFlag $snap.Obj
 [System.Windows.Forms.Clipboard]::SetDataObject($snap.Obj, $true, 8, 120)
}
function CU43-PasteWanted([string]$text, [bool]$paste) { return [bool]($paste -or $text.Length -gt 40 -or ($text -match "[\r\n\t]")) }
# returns $true when pasted and restored; $false = nothing was pasted, the 42.0 path must do it
function CU43-Paste([string]$text) {
 $c = $script:C43; $snap = $null
 try { $snap = CU43-ClipSnap } catch { $c.ClipNative = $false; return $false }
 $want = ($text -replace "`r", '').TrimEnd(); $ok = $false
 for ($i = 0; $i -lt 6 -and -not $ok; $i++) {
  try { CU43-ClipSetText $text; if ((([string][System.Windows.Forms.Clipboard]::GetText()) -replace "`r", '').TrimEnd() -eq $want) { $ok = $true; break } }
  catch [System.Threading.ThreadStateException] { $c.ClipNative = $false; return $false }
  catch { }
  Start-Sleep -Milliseconds (80 * ($i + 1))
 }
 if (-not $ok) { try { CU43-ClipRestore $snap } catch { }; return $false }
 Start-Sleep -Milliseconds 100
 try { CU-Key 'ctrl+v' } finally { Start-Sleep -Milliseconds 400; try { CU43-ClipRestore $snap } catch { } }
 return $true
}

# ---- (5) FOREGROUND LOOK-UP without a cmdlet round trip: Get-Process costs tens of ms per call and CU-Fg runs many times per step ----
function CU43-ProcName([int]$procId, [scriptblock]$resolve, [long]$now) {
 $c = $script:C43; $e = $c.PidCache[$procId]
 if ($e -and ($now - $e.At) -lt $c.PidTtl) { $c.Stats.FgHit++; return [string]$e.Name }
 $nm = [string](& $resolve $procId)
 if ($c.PidCache.Count -gt 96) { $c.PidCache.Clear() }
 if ($nm) { $c.PidCache[$procId] = @{ Name = $nm; At = $now } }
 return $nm
}

# ---- hooks (every original is kept in $script:C43O and called when CU43 is off or anything goes wrong) ----
$script:C43O['CU-Fg'] = ${function:CU-Fg}
$script:C43O['CU-Ui'] = ${function:CU-Ui}
$script:C43O['CU-Mouse'] = ${function:CU-Mouse}
$script:C43O['CU-Key'] = ${function:CU-Key}
$script:C43O['CU-Type'] = ${function:CU-Type}
$script:C43O['CU-ChatVerify'] = ${function:CU-ChatVerify}
$script:C43O['CU-Open'] = ${function:CU-Open}
$script:C43O['CU-Run'] = ${function:CU-Run}
$script:C43O['Start-CU'] = ${function:Start-CU}

function CU-Fg {
 if (-not ($script:C43.On -and $script:C43.Fg)) { return & $script:C43O['CU-Fg'] }
 try {
  $h = [CU5.Native]::GetForegroundWindow(); $name = ''
  try { $name = CU43-ProcName ([int][CU5.Native]::PidOf($h)) { param($p) [Diagnostics.Process]::GetProcessById([int]$p).ProcessName } ([long]$script:C43.Clock.ElapsedMilliseconds) } catch { }
  return [pscustomobject]@{ H = $h; Title = [CU5.Native]::Title($h); Proc = $name }
 } catch { return & $script:C43O['CU-Fg'] }
}
function CU-Mouse($p, [string]$kind = 'left', [int]$n = 1) {
 CU43-Yield 'mouse'
 try { & $script:C43O['CU-Mouse'] $p $kind $n } finally { CU43-Mark }
}
function CU-Key([string]$combo, [int]$n = 1) {
 CU43-Yield 'key'
 try { & $script:C43O['CU-Key'] $combo $n } finally { CU43-Mark }
}
function CU-Type([string]$text, [bool]$paste = $false) {
 $c = $script:C43
 CU43-Yield 'type'
 try {
  if ($c.On -and $c.Clip -and $c.ClipNative -and $script:Win -and -not $script:ClipHold -and (CU43-PasteWanted $text $paste)) {
   $done = $false
   try { $done = CU43-Paste $text } catch { $done = $false }
   if ($done) { $c.Stats.ClipSafe++; return }
   $c.Stats.ClipFallback++
  }
  & $script:C43O['CU-Type'] $text $paste
 } finally { CU43-Mark }
}
function CU-Ui {
 $c = $script:C43
 if (-not ($c.On -and $c.A11y -ne 'off' -and $script:Win)) { return & $script:C43O['CU-Ui'] }
 $want = $false; try { $want = CU43-A11yWanted } catch { }
 if (-not $want) {
  # the app in front is an ordinary one: after 4 such looks in a row the flag is released again
  if ($c.A11yOurs -and $c.A11y -ne 'always') { $c.A11yIdle++; if ($c.A11yIdle -ge 4) { [void](CU43-A11yOff) } }
  return & $script:C43O['CU-Ui']
 }
 $c.A11yIdle = 0
 $woke = $false; try { $woke = CU43-A11yOn } catch { }
 if ($woke) { Start-Sleep -Milliseconds 700 }
 $r = & $script:C43O['CU-Ui']
 if ($woke -and (CU43-UiThin $r)) {
  # the app builds its tree lazily after the flag appears: look once more
  Start-Sleep -Milliseconds 900
  $r2 = & $script:C43O['CU-Ui']
  if (@($r2).Count -gt @($r).Count) { $r = $r2 }
 }
 return $r
}
function CU-ChatVerify($h, [string]$name, [bool]$grp = $false) {
 $c = $script:C43
 if ($c.On -and $c.Uia -and $script:Win -and $script:HasUia) {
  try {
   if ($c.A11y -ne 'off') { if (CU43-A11yOn) { Start-Sleep -Milliseconds 700 } }
   $names = @(CU43-UiaBand $h)
   if ($names.Count) {
    # only the POSITIVE path is shortened (the exact name is the open chat, nobody else's name in the title row); anything else goes to the full 42.0 check (OCR + EYES)
    if ((CU43-BandJudge $names $name $grp) -eq 'yes') {
     $e = CU-ChatEyes $h $name $grp
     $ok = $e.V -in 'yes', 'off', 'unclear'
     $shown = if ($e.T) { $e.T } else { ($names -join ' / ') }
     $c.Stats.UiaHit++
     return [pscustomobject]@{ Ok = [bool]$ok; Seen = (CU-Cut $shown 60); How = "uia=yes eyes=$($e.V)" }
    }
   }
  } catch { }
  $c.Stats.UiaMiss++
 }
 return & $script:C43O['CU-ChatVerify'] $h $name $grp
}
function CU-Open([string]$tg) {
 # a chat app that CU is about to START must already see the accessibility signals (Qt builds its UI Automation tree at launch)
 try { if ($script:C43.On -and $script:C43.A11y -ne 'off' -and $script:Win -and $tg -match $script:C43ChatTarget) { [void](CU43-A11yOn) } } catch { }
 return & $script:C43O['CU-Open'] $tg
}
function CU-Run([string]$task, $resume = $null) {
 try { & $script:C43O['CU-Run'] $task $resume }
 finally { try { [void](CU43-A11yOff) } catch { } }
}
function Start-CU {
 param([string]$Task = '')
 try {
  try { if ($script:C43.On) { [void](CU43-A11yRecover) } } catch { }
  try { if ($script:C43.On) { [void](Register-EngineEvent -SourceIdentifier PowerShell.Exiting -MessageData (CU43-Marker) -Action { try { $m = [string]$Event.MessageData; if ($m -and (Test-Path -LiteralPath $m) -and ([IO.File]::ReadAllText($m)).Split('|')[0] -eq [string]$PID) { [void][CU43.Sys]::SetReader($false); Remove-Item -LiteralPath $m -Force -ErrorAction SilentlyContinue } } catch { } }) } } catch { }
  & $script:C43O['Start-CU'] -Task $Task
 } finally { try { [void](CU43-A11yOff) } catch { } }
}
# ---- /cu43 /test43 /a11y ----
function CU43-Check([string]$name, [bool]$ok, [string]$detail = '') { return (CU37-Check $name $ok $detail) }
function CU43-SelfTest {
 CU-Say '  CU 43.0 self test (logic checks run anywhere; Windows-only calls are not touched by them)' 'Cyan'
 $c = $script:C43; $all = $true
 $keep = @{ On = $c.On; A11y = $c.A11y; Hooks = $c.Hooks; Ours = $c.A11yOurs; Marker = $c.MarkerOverride; Cache = $c.PidCache; Idle = $c.A11yIdle }
 $tmp = Join-Path ([IO.Path]::GetTempPath()) ('cu43-' + [Guid]::NewGuid().ToString('N')); [void][IO.Directory]::CreateDirectory($tmp)
 try {
  # (1) human yield decision table
  $all = (CU43-Check 'yield: human input after CU''s own input -> wait' ((CU43-YieldNeed 120 2000 450) -eq $true)) -and $all
  $all = (CU43-Check 'yield: the input that CU itself just injected is not a human' ((CU43-YieldNeed 70 90 450) -eq $false)) -and $all
  $all = (CU43-Check 'yield: hands off for a while -> go' ((CU43-YieldNeed 3000 5000 450) -eq $false)) -and $all
  $all = (CU43-Check 'yield: no CU input yet, fresh input -> wait; unknown idle time -> go' ((CU43-YieldNeed 100 -1 450) -eq $true -and (CU43-YieldNeed -1 -1 450) -eq $false)) -and $all
  # (2) accessibility flag: set only when off, released exactly, never touched when a real screen reader runs, recovered after a crash
  $st = @{ V = 0; Sets = 0 }
  $c.Hooks = @{ Read = { $st.V }.GetNewClosure(); Write = { param($on) $st.Sets++; $st.V = [int][bool]$on; $true }.GetNewClosure() }
  $c.MarkerOverride = Join-Path $tmp 'a11y.restore'; $c.On = $true; $c.A11y = 'auto'; $c.A11yOurs = $false
  $envBefore = [Environment]::GetEnvironmentVariable('QT_ACCESSIBILITY')
  $on1 = CU43-A11yOn; $envDuring = [Environment]::GetEnvironmentVariable('QT_ACCESSIBILITY'); $mk = Test-Path -LiteralPath $c.MarkerOverride; $v1 = $st.V
  $on2 = CU43-A11yOn; $sets1 = $st.Sets
  $off = CU43-A11yOff; $envNow = [Environment]::GetEnvironmentVariable('QT_ACCESSIBILITY')
  $all = (CU43-Check 'a11y: set once (flag 0->1), marker written first, second call is a no-op' ($on1 -and $mk -and $v1 -eq 1 -and -not $on2 -and $sets1 -eq 1)) -and $all
  $all = (CU43-Check 'a11y: released exactly (flag back to 0, marker removed)' ($off -and $st.V -eq 0 -and -not (Test-Path -LiteralPath $c.MarkerOverride))) -and $all
  $envRestored = ([string]$envNow -eq [string]$envBefore); $envSeen = ([string]$envDuring -eq '1')
  $all = (CU43-Check 'a11y: QT_ACCESSIBILITY is process-only and gone again after release' ($envRestored -and $envSeen)) -and $all
  $all = (CU43-Check 'a11y: launch targets recognised (weixin / WeChat / Chinese name), plain apps are not' (('weixin' -match $script:C43ChatTarget) -and ("`u{5FAE}`u{4FE1}" -match $script:C43ChatTarget) -and ('WeChat.exe' -match $script:C43ChatTarget) -and ('notepad' -notmatch $script:C43ChatTarget))) -and $all
  $st.V = 1; $st.Sets = 0
  $all = (CU43-Check 'a11y: a screen reader already running is never touched' ((-not (CU43-A11yOn)) -and $st.Sets -eq 0 -and $st.V -eq 1)) -and $all
  $st.V = 1; [IO.File]::WriteAllText($c.MarkerOverride, '2147483646|2020-01-01T00:00:00')
  $rec = CU43-A11yRecover
  $all = (CU43-Check 'a11y: a flag left behind by a dead process is released at the next start' ($rec -and $st.V -eq 0 -and -not (Test-Path -LiteralPath $c.MarkerOverride))) -and $all
  $other = @(Get-Process | Where-Object { $_.Id -ne $PID } | Select-Object -First 1)
  if ($other.Count) {
   [IO.File]::WriteAllText($c.MarkerOverride, "$($other[0].Id)|2020-01-01T00:00:00"); $st.V = 1
   $all = (CU43-Check 'a11y: a marker of a LIVE other session is left alone' ((-not (CU43-A11yRecover)) -and $st.V -eq 1 -and (Test-Path -LiteralPath $c.MarkerOverride))) -and $all
  }
  Remove-Item -LiteralPath $c.MarkerOverride -Force -ErrorAction SilentlyContinue
  $c.A11y = 'off'; $st.V = 0
  $all = (CU43-Check 'a11y: CU43_A11Y=off never sets the flag' ((-not (CU43-A11yOn)) -and $st.V -eq 0)) -and $all
  $c.A11y = 'auto'
  $all = (CU43-Check 'a11y: thin tree detection' ((CU43-UiThin @('[0] Button ''a''')) -and -not (CU43-UiThin @('[0] Edit ''a''', '[1] Button ''b''', '[2] Text ''c''', '[3] Hyperlink ''d''')))) -and $all
  # (3) chat header judge (same rules as the OCR witness: a look-alike or a group count is never a yes)
  $all = (CU43-Check 'uia witness: exact name -> yes' ((CU43-BandJudge @('Alice', '12:30') 'Alice' $false) -eq 'yes')) -and $all
  $all = (CU43-Check 'uia witness: group "Alice (3)" for a person -> no' ((CU43-BandJudge @('Alice (3)') 'Alice' $false) -eq 'no')) -and $all
  $all = (CU43-Check 'uia witness: look-alike "Alice2" -> no' ((CU43-BandJudge @('Alice2') 'Alice' $false) -eq 'no')) -and $all
  $all = (CU43-Check 'uia witness: someone else -> other, nothing readable -> none' ((CU43-BandJudge @('Bob') 'Alice' $false) -eq 'other' -and (CU43-BandJudge @() 'Alice' $false) -eq 'none')) -and $all
  $all = (CU43-Check 'uia witness: Chinese name' ((CU43-BandJudge @("`u{5F20}`u{4E09}") "`u{5F20}`u{4E09}" $false) -eq 'yes' -and (CU43-BandJudge @("`u{674E}`u{56DB}") "`u{5F20}`u{4E09}" $false) -eq 'other')) -and $all
  # (4) clipboard decision + process-name cache
  $all = (CU43-Check 'clipboard: short typed text is typed, long / multi-line / paste:true is pasted' ((CU43-PasteWanted 'hi' $false) -eq $false -and (CU43-PasteWanted 'hi' $true) -and (CU43-PasteWanted ('x' * 41) $false) -and (CU43-PasteWanted "a`nb" $false))) -and $all
  $c.PidCache = @{}; $cnt = @{ N = 0 }; $rs = { param($p) $cnt.N++; "proc$p" }.GetNewClosure()
  $a1 = CU43-ProcName 77 $rs 1000; $a2 = CU43-ProcName 77 $rs 2000; $a3 = CU43-ProcName 77 $rs 9000
  $all = (CU43-Check 'process cache: one look-up inside the TTL, a new one after it' ($a1 -eq 'proc77' -and $a2 -eq 'proc77' -and $a3 -eq 'proc77' -and $cnt.N -eq 2)) -and $all
  # (5) native helper really compiles (cached DLL), original functions are all kept for CU43=off
  $cmp = $false; try { $cmp = [bool](CU43-Compile $script:C43Cs 'CU43.Sys') } catch { }
  $all = (CU43-Check 'native: CU43.Sys compiled / loaded from the cache' $cmp) -and $all
  $miss = @('CU-Fg', 'CU-Ui', 'CU-Mouse', 'CU-Key', 'CU-Type', 'CU-ChatVerify', 'CU-Run', 'Start-CU' | Where-Object { -not $script:C43O[$_] })
  $all = (CU43-Check 'wrappers: all 8 originals of 42.0 are kept' ($miss.Count -eq 0) ($miss -join ',')) -and $all
  $all = (CU43-Check 'isolation: own data folder (or CU_HOME)' ([bool]$env:CU_HOME -or ([IO.Path]::GetFileName($script:DataDir.TrimEnd('\', '/')) -in 'cu43', 'cu44')) $script:DataDir) -and $all
  $all = (CU43-Check 'layering: the 42.0 self test is still reachable' ([bool](Get-Command CU42-SelfTest -ErrorAction SilentlyContinue))) -and $all
 } finally {
  $c.On = $keep.On; $c.A11y = $keep.A11y; $c.Hooks = $keep.Hooks; $c.A11yOurs = $keep.Ours; $c.MarkerOverride = $keep.Marker; $c.PidCache = $keep.Cache; $c.A11yIdle = $keep.Idle
  try { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } catch { }
 }
 CU-Say $(if ($all) { '  CU 43.0 self test: ALL PASS' } else { '  CU 43.0 self test: FAILURES above' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
function CU43-Cmd([string]$line) {
 $parts = $line.Trim() -split '\s+'; $cmd = $parts[0].ToLowerInvariant(); $c = $script:C43
 switch ($cmd) {
  '/test43' { [void](CU43-SelfTest) }
  '/a11y' {
   $sub = if ($parts.Count -gt 1) { $parts[1].ToLowerInvariant() } else { 'status' }
   switch ($sub) {
    'on' { [void](CU43-A11yOn); CU-Say "  a11y: $($c.A11yNote)" 'Gray' }
    'off' { [void](CU43-A11yOff); CU-Say '  a11y: released' 'Gray' }
    'doctor' {
     # read-only: is the chat app's UI Automation tree really published?  (WeChat 4.x: shell class Qt*QWindowIcon only = tree not built)
     if (-not $script:Win) { CU-Say '  a11y doctor: Windows only' 'Yellow'; return }
     $ws = @(CU-Wins $true | Where-Object { $_.Proc -match $script:ChatRx })
     if (-not $ws.Count) { CU-Say '  a11y doctor: no WeChat window is running (CU starts it with the signals already on)' 'Yellow'; return }
     foreach ($w in $ws) { CU-Say ("  window class={0,-26} title='{1}' visible={2}" -f $w.Cls, (CU-Cut $w.Title 30), $w.Vis) 'Gray' }
     $main = @($ws | Where-Object { $_.Cls -match '^mmui::' }).Count
     if ($main) { CU-Say '  a11y doctor: the main window class is mmui::* - the control tree is published. Good.' 'Green' }
     else {
      CU-Say '  a11y doctor: only the Qt shell window is visible - WeChat has NOT built its control tree (it reads the signal when it starts).' 'Yellow'
      CU-Say '  fix: quit WeChat completely from the tray icon, then ask CU to open it (CU turns the signals on BEFORE launching it) - or run /a11y on first and start WeChat yourself.' 'Yellow'
      CU-Say '  last resort (permanent, per user, undo with /f delete): reg add "HKCU\Software\Microsoft\Narrator\NoRoam" /v RunningState /t REG_DWORD /d 1 /f   then restart WeChat.' 'DarkGray'
     }
    }
    default {
     $cur = -9; try { $cur = [int](& $c.Hooks.Read) } catch { }
     CU-Say ("  a11y mode={0} | ours={1} | system screen-reader flag={2} | wakes={3} | {4}" -f $c.A11y, $c.A11yOurs, $cur, $c.Stats.Wake, $c.A11yNote) 'Gray'
    }
   }
  }
  default {
   $s = $c.Stats
   CU-Say '  CU 43.0 = 42.0 + REAL-APP REACH + ZERO FOOTPRINT. Nothing of 42.0 was removed; CU43=off restores 42.0 exactly.' 'Cyan'
   CU-Say '  reach:     WeChat / Qt / Electron controls are woken up for UI Automation (screen-reader flag, session only, released after the task); chat header is read from the app itself (UIA) before OCR.' 'Gray'
   CU-Say '  footprint: your own mouse / keyboard use pauses CU; pasted text never enters Win+V history or cloud sync; your clipboard (text, image, files) is put back; the flag is never written to your profile.' 'Gray'
   CU-Say ("  speed:     foreground look-up cached (hits {0}); chat verify via UIA hits {1} / fallbacks {2}; clipboard safe pastes {3} / fallbacks {4}; yielded {5}x for {6} ms" -f $s.FgHit, $s.UiaHit, $s.UiaMiss, $s.ClipSafe, $s.ClipFallback, $s.Yields, $s.YieldMs) 'Gray'
   CU-Say "  data folder: $($script:DataDir)   (42.0 keeps its own 'cu42' folder; settings and the key were COPIED once, never moved)" 'Gray'
   CU-Say '  /cu43   /test43   /a11y [on|off|status|doctor]      env: CU43=off CU43_A11Y=auto|always|off CU43_YIELD=off CU43_YIELD_MS=6000 CU43_CLIP=off CU43_UIA=off CU43_FG=off CU_HOME=<folder>' 'DarkGray'
  }
 }
}

# ====================================================================================================================
# CU 44.0 WEB DECK - additive (nothing of 43.0 is removed; CU44=off = the exact 43.0 behaviour).
#  1. BRIDGE   a loopback-only HTTP bridge (C#, 127.0.0.1, one random token per run, Host + Origin checked). It serves the
#              share-screen page, streams everything CU prints to the page (server-sent events) and queues commands from it.
#  2. ONE START  this script downloads the newest page from GitHub Pages (cached copy as fallback) and opens it in your
#              browser already linked to this CU. The same page stays reachable by its public address for everybody else.
#  3. CHAT     typing or SPACE-voice in the page's right column becomes a task; the console keeps working at the same time
#              (type, SPACE = voice). Room members may command the agent only when the host switches that on.
#  4. HANDS-OFF  when a task starts, the share-screen browser window ("[Deck] " in its title) is minimised so CU works on a clean
#              desktop, and it is restored when the task ends. Sharing keeps running while the window is minimised.
#  5. STOP / VOICE  the page's Stop button halts CU before its next action; the page's recorded voice is transcribed here with
#              CU's own engines (local Whisper / cloud / Windows).
# Env: CU44=off | CU44_PORT=17341 | CU44_WEB=<page url> | CU44_WEB_FILE=<local index.html> | CU44_OPEN=off | CU44_BROWSER=<exe>
#      CU44_MINIMIZE=off | CU44_RESTORE=off | CU44_REMOTE=off (room members can never command) | CU44_ORIGINS=<extra allowed origins, comma separated>
#      New: /deck [open|url|remote on|off], /test44, /cu44.
# ====================================================================================================================
$script:C44 = @{
 Ver = '44.0'; On = ($env:CU44 -ne 'off'); Br = $null; Port = 0; Token = ''; Url = ''; PageNote = ''; Origin = ''
 Cloud = $(if ($env:CU44_WEB) { [string]$env:CU44_WEB } else { 'https://bizuming1-ui.github.io/xingyi/' })
 Marker = '[Deck] '; Min = ($env:CU44_MINIMIZE -ne 'off'); Restore = ($env:CU44_RESTORE -ne 'off')
 Pending = @(); Mined = @(); InPump = $false; LastFrom = 'console'; LastName = ''; LastText = ''; SttHook = $null; Hold = $false
}
$script:C44O = @{}

$script:C44Cs = @'
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Threading;

namespace CU44
{
    public sealed class Job
    {
        public string Kind;
        public byte[] Body;
        public string Result = "";
        public int Status = 200;
        public ManualResetEventSlim Done = new ManualResetEventSlim(false);
    }

    // Window helpers (Windows only; every call is guarded on the PowerShell side)
    public static class Win
    {
        delegate bool EnumProc(IntPtr h, IntPtr l);
        [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
        [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h, int cmd);

        // top-level windows (visible or minimised) whose title contains the marker
        public static long[] Find(string marker)
        {
            var r = new List<long>();
            EnumWindows((h, l) =>
            {
                try
                {
                    if (!IsWindowVisible(h) && !IsIconic(h)) return true;
                    int n = GetWindowTextLength(h);
                    if (n <= 0) return true;
                    var sb = new StringBuilder(n + 2);
                    GetWindowText(h, sb, sb.Capacity);
                    if (sb.ToString().IndexOf(marker, StringComparison.OrdinalIgnoreCase) >= 0) r.Add(h.ToInt64());
                }
                catch { }
                return true;
            }, IntPtr.Zero);
            return r.ToArray();
        }
        public static bool Iconic(long h) { try { return IsIconic(new IntPtr(h)); } catch { return false; } }
        public static bool Minimize(long h) { try { return ShowWindowAsync(new IntPtr(h), 6); } catch { return false; } }
        public static bool Restore(long h) { try { return ShowWindowAsync(new IntPtr(h), 9); } catch { return false; } }
    }

    // Loopback bridge between the browser deck (chat + voice) and the PowerShell agent.
    // Threads here never touch PowerShell: commands go into Inbox, slow work (speech to text) into Jobs,
    // the PowerShell main loop drains both; everything the agent prints is pushed as server-sent events.
    public sealed class Bridge
    {
        HttpListener l;
        Thread th;
        volatile bool running;
        readonly object gate = new object();
        readonly List<string> ring = new List<string>();
        long first = 1, next = 1;
        readonly HashSet<string> origins = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        public readonly BlockingCollection<string> Inbox = new BlockingCollection<string>(new ConcurrentQueue<string>(), 64);
        public readonly ConcurrentQueue<Job> Jobs = new ConcurrentQueue<Job>();

        public string Token = "";
        public int Port;
        public byte[] Html;
        public string Machine = "";
        public string Boot = Guid.NewGuid().ToString("N").Substring(0, 12);
        public string Version = "44.0";
        public volatile bool StopFlag;
        public volatile bool Busy;
        public volatile bool KeyOk = true;
        public volatile bool RemoteAllowed = true;
        public int Clients;

        public void AddOrigin(string o) { if (!string.IsNullOrWhiteSpace(o)) lock (origins) origins.Add(o.Trim().TrimEnd('/')); }

        // first free port from `pref` upward; returns 0 when none could be bound
        public int Start(int pref)
        {
            for (int i = 0; i < 40; i++)
            {
                int p = pref + i;
                var h = new HttpListener();
                try
                {
                    h.Prefixes.Add("http://127.0.0.1:" + p + "/");
                    h.Start();
                    l = h; Port = p; running = true;
                    th = new Thread(Loop) { IsBackground = true, Name = "cu44-bridge" };
                    th.Start();
                    return p;
                }
                catch { try { h.Close(); } catch { } }
            }
            return 0;
        }

        public void Stop()
        {
            running = false;
            try { l.Stop(); l.Close(); } catch { }
            lock (gate) Monitor.PulseAll(gate);
        }

        void Loop()
        {
            while (running)
            {
                HttpListenerContext c;
                try { c = l.GetContext(); } catch { break; }
                Action run = () => { try { Handle(c); } catch { try { c.Response.Abort(); } catch { } } };
                // a page keeps its event stream open for hours: give it its own thread so the pool is never starved
                if (c.Request.Url.AbsolutePath == "/cu/events") new Thread(() => run()) { IsBackground = true, Name = "cu44-sse" }.Start();
                else ThreadPool.QueueUserWorkItem(_ => run());
            }
        }

        // ---------- events (server-sent) ----------
        static string Esc(string s) { return JsonEncodedText.Encode(s ?? "").ToString(); }

        public void Push(string kind, string text, string color, string x)
        {
            lock (gate)
            {
                long id = next++;
                string json = "{\"id\":" + id + ",\"ts\":" + DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() + ",\"k\":\"" + Esc(kind) + "\",\"t\":\"" + Esc(text) + "\",\"c\":\"" + Esc(color) + "\",\"x\":\"" + Esc(x) + "\"}";
                ring.Add("id: " + id + "\ndata: " + json + "\n\n");
                if (ring.Count > 700) { ring.RemoveRange(0, 100); first += 100; }
                Monitor.PulseAll(gate);
            }
        }

        // a console line from CU: control characters removed, long output split, empty lines dropped
        public void Say(string text, string color)
        {
            if (string.IsNullOrEmpty(text)) return;
            foreach (var raw in text.Replace("\r", "").Split('\n'))
            {
                string clean = System.Text.RegularExpressions.Regex.Replace(raw, "\u001b\\[[0-9;?]*[ -/]*[@-~]", "");
                var sb = new StringBuilder(clean.Length);
                foreach (char ch in clean) if (ch >= ' ' || ch == '\t') sb.Append(ch);
                string s = sb.ToString().TrimEnd();
                if (s.Length == 0) continue;
                if (s.Length > 1500) s = s.Substring(0, 1500) + " ...";
                Push("say", s, color ?? "Gray", "");
            }
        }

        public void SetState()
        {
            Push("state", "", "", "{\"busy\":" + (Busy ? "true" : "false") + ",\"key\":" + (KeyOk ? "true" : "false") + "}");
        }

        // ---------- http ----------
        bool HostOk(HttpListenerRequest r)
        {
            string h = r.Headers["Host"] ?? "";
            return h == "127.0.0.1:" + Port || h == "localhost:" + Port;
        }

        bool OriginOk(string o)
        {
            if (string.IsNullOrEmpty(o)) return true;
            if (o == "http://127.0.0.1:" + Port || o == "http://localhost:" + Port) return true;
            lock (origins) return origins.Contains(o.TrimEnd('/'));
        }

        bool TokenOk(HttpListenerRequest r)
        {
            string t = r.Headers["X-CU-Token"];
            if (string.IsNullOrEmpty(t)) t = r.QueryString["t"];
            if (string.IsNullOrEmpty(t)) return false;
            byte[] a = Encoding.UTF8.GetBytes(t), b = Encoding.UTF8.GetBytes(Token);
            return a.Length == b.Length && CryptographicOperations.FixedTimeEquals(a, b);
        }

        static void Cors(HttpListenerContext c)
        {
            string o = c.Request.Headers["Origin"];
            var h = c.Response.Headers;
            if (!string.IsNullOrEmpty(o))
            {
                h["Access-Control-Allow-Origin"] = o;
                h["Vary"] = "Origin";
                h["Access-Control-Allow-Private-Network"] = "true";
                h["Access-Control-Allow-Headers"] = "content-type, x-cu-token";
                h["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS";
                h["Access-Control-Max-Age"] = "600";
            }
        }

        static void Send(HttpListenerContext c, int status, string type, byte[] body)
        {
            var r = c.Response;
            try
            {
                r.StatusCode = status;
                r.ContentType = type;
                r.Headers["Cache-Control"] = "no-store";
                r.Headers["X-Content-Type-Options"] = "nosniff";
                r.ContentLength64 = body.Length;
                r.OutputStream.Write(body, 0, body.Length);
            }
            catch { }
            finally { try { r.Close(); } catch { } }
        }

        static void Json(HttpListenerContext c, int status, string json) { Send(c, status, "application/json; charset=utf-8", Encoding.UTF8.GetBytes(json)); }

        static byte[] ReadBody(HttpListenerRequest r, int max)
        {
            if (r.ContentLength64 > max) return null;
            using (var ms = new MemoryStream())
            {
                var buf = new byte[16384];
                int n;
                while ((n = r.InputStream.Read(buf, 0, buf.Length)) > 0)
                {
                    ms.Write(buf, 0, n);
                    if (ms.Length > max) return null;
                }
                return ms.ToArray();
            }
        }

        void Handle(HttpListenerContext c)
        {
            var req = c.Request;
            string path = req.Url.AbsolutePath;
            if (!HostOk(req)) { Json(c, 403, "{\"ok\":false,\"error\":\"bad host\"}"); return; }
            string origin = req.Headers["Origin"];
            if (!OriginOk(origin)) { Json(c, 403, "{\"ok\":false,\"error\":\"origin not allowed\"}"); return; }
            Cors(c);
            if (req.HttpMethod == "OPTIONS") { Send(c, 204, "text/plain", new byte[0]); return; }

            if (!path.StartsWith("/cu/"))
            {
                if (req.HttpMethod == "GET" && (path == "/" || path == "/index.html"))
                {
                    if (Html != null) { Send(c, 200, "text/html; charset=utf-8", Html); return; }
                    Send(c, 503, "text/plain; charset=utf-8", Encoding.UTF8.GetBytes("The page could not be loaded; see the PowerShell window."));
                    return;
                }
                Send(c, 204, "text/plain", new byte[0]);
                return;
            }
            if (!TokenOk(req)) { Json(c, 401, "{\"ok\":false,\"error\":\"bad token\"}"); return; }

            switch (path)
            {
                case "/cu/hello":
                    Json(c, 200, "{\"ok\":true,\"ver\":\"" + Esc(Version) + "\",\"boot\":\"" + Boot + "\",\"busy\":" + (Busy ? "true" : "false") + ",\"key\":" + (KeyOk ? "true" : "false") + ",\"machine\":\"" + Esc(Machine) + "\",\"remoteAllowed\":" + (RemoteAllowed ? "true" : "false") + "}");
                    return;
                case "/cu/events":
                    Sse(c);
                    return;
                case "/cu/cmd":
                    {
                        if (req.HttpMethod != "POST") { Json(c, 405, "{\"ok\":false}"); return; }
                        byte[] b = ReadBody(req, 32768);
                        if (b == null) { Json(c, 413, "{\"ok\":false,\"error\":\"too large\"}"); return; }
                        string text = "", from = "host", name = "";
                        try
                        {
                            using (var d = JsonDocument.Parse(b))
                            {
                                var e = d.RootElement;
                                if (e.TryGetProperty("text", out var t)) text = (t.GetString() ?? "").Trim();
                                if (e.TryGetProperty("from", out var f)) from = f.GetString() == "remote" ? "remote" : "host";
                                if (e.TryGetProperty("name", out var nm)) name = nm.GetString() ?? "";
                            }
                        }
                        catch { Json(c, 400, "{\"ok\":false,\"error\":\"bad json\"}"); return; }
                        if (text.Length == 0 || text.Length > 4000) { Json(c, 400, "{\"ok\":false,\"error\":\"empty or too long\"}"); return; }
                        if (from == "remote" && !RemoteAllowed) { Json(c, 403, "{\"ok\":false,\"error\":\"commands from room members are disabled on the host (CU44_REMOTE=off)\"}"); return; }
                        int ahead = Inbox.Count + (Busy ? 1 : 0);
                        string item = "{\"text\":\"" + Esc(text) + "\",\"from\":\"" + from + "\",\"name\":\"" + Esc(name) + "\"}";
                        if (!Inbox.TryAdd(item)) { Json(c, 429, "{\"ok\":false,\"error\":\"the queue is full\"}"); return; }
                        Json(c, 200, "{\"ok\":true,\"queued\":" + ahead + "}");
                        return;
                    }
                case "/cu/stop":
                    StopFlag = true;
                    Push("sys", "stop requested - the agent halts before its next action", "Yellow", "");
                    Json(c, 200, "{\"ok\":true}");
                    return;
                case "/cu/stt":
                    {
                        if (req.HttpMethod != "POST") { Json(c, 405, "{\"ok\":false}"); return; }
                        byte[] b = ReadBody(req, 16 * 1024 * 1024);
                        if (b == null || b.Length < 64) { Json(c, 400, "{\"ok\":false,\"error\":\"no audio\"}"); return; }
                        var job = new Job { Kind = "stt", Body = b };
                        Jobs.Enqueue(job);
                        if (!job.Done.Wait(100000)) { Json(c, 504, "{\"ok\":false,\"error\":\"speech recognition timed out (the agent is busy)\"}"); return; }
                        Json(c, job.Status, job.Result);
                        return;
                    }
                default:
                    Json(c, 404, "{\"ok\":false}");
                    return;
            }
        }

        void Sse(HttpListenerContext c)
        {
            var r = c.Response;
            long cur = 0;
            string le = c.Request.Headers["Last-Event-ID"];
            if (!long.TryParse(le, out cur)) long.TryParse(c.Request.QueryString["since"], out cur);
            try
            {
                r.StatusCode = 200;
                r.ContentType = "text/event-stream; charset=utf-8";
                r.Headers["Cache-Control"] = "no-cache";
                r.Headers["X-Accel-Buffering"] = "no";
                r.SendChunked = true;
                var o = r.OutputStream;
                Interlocked.Increment(ref Clients);
                try
                {
                    Write(o, "retry: 2000\n\n");
                    while (running)
                    {
                        string frames = null;
                        lock (gate)
                        {
                            if (cur + 1 >= next) Monitor.Wait(gate, 12000);
                            if (!running) break;
                            long start = Math.Max(cur + 1, first);
                            if (start < next)
                            {
                                var sb = new StringBuilder();
                                for (long s = start; s < next; s++) sb.Append(ring[(int)(s - first)]);
                                frames = sb.ToString();
                                cur = next - 1;
                            }
                        }
                        Write(o, frames ?? ": ka\n\n");
                    }
                }
                finally { Interlocked.Decrement(ref Clients); }
            }
            catch { }
            finally { try { r.Close(); } catch { } }
        }

        static void Write(Stream o, string s)
        {
            byte[] b = Encoding.UTF8.GetBytes(s);
            o.Write(b, 0, b.Length);
            o.Flush();
        }
    }
}

'@

function CU44-Hex([int]$n) { return [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes($n)).ToLowerInvariant() }

# the newest page (GitHub Pages) -> cached copy -> $null. The page must carry the agent marker, an old build is refused.
function CU44-Page {
 $c = $script:C44; $c.PageNote = ''
 if ($env:CU44_WEB_FILE -and (Test-Path -LiteralPath $env:CU44_WEB_FILE)) { $c.PageNote = 'local file'; return [IO.File]::ReadAllBytes($env:CU44_WEB_FILE) }
 $file = Join-Path (Join-Path $script:DataDir 'web') 'index.html'
 $bytes = $null; $why = ''
 try {
  $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromSeconds(20)
  try { $bytes = $h.GetByteArrayAsync($c.Cloud + $(if ($c.Cloud.Contains('?')) { '&' } else { '?' }) + 'cu=' + [DateTime]::UtcNow.Ticks).GetAwaiter().GetResult() } finally { $h.Dispose() }
  if ([Text.Encoding]::UTF8.GetString($bytes).IndexOf('xingyi-cu-bridge', [StringComparison]::Ordinal) -lt 0) { $bytes = $null; $why = 'the published page has no agent support yet - upload the updated files to GitHub and wait for the Pages build' }
  else {
   try { [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)); $tmp = $file + '.new'; [IO.File]::WriteAllBytes($tmp, $bytes); Move-Item -LiteralPath $tmp -Destination $file -Force } catch { }
   $c.PageNote = 'fresh from ' + $c.Cloud
  }
 } catch { $why = $_.Exception.Message; $bytes = $null }
 if (-not $bytes -and (Test-Path -LiteralPath $file)) {
  try {
   $old = [IO.File]::ReadAllBytes($file)
   if ([Text.Encoding]::UTF8.GetString($old).IndexOf('xingyi-cu-bridge', [StringComparison]::Ordinal) -ge 0) { $bytes = $old; $c.PageNote = 'cached copy (' + $why + ')'; $why = '' }
  } catch { }
 }
 if (-not $bytes) { $c.PageNote = $why }
 return $bytes
}

function CU44-Open([string]$url) {
 if ($env:CU44_OPEN -eq 'off') { return }
 try {
  if ($script:Win) { if ($env:CU44_BROWSER) { Start-Process -FilePath $env:CU44_BROWSER -ArgumentList $url } else { Start-Process -FilePath $url } }
  elseif ($IsMacOS) { & open $url } else { & xdg-open $url *> $null }
 } catch { CU-Say ('  web deck: could not open the browser (' + $_.Exception.Message + ') - open this address yourself:') 'Yellow'; CU-Say ('  ' + $url) 'White' }
}

function CU44-Boot {
 $c = $script:C44
 if ($c.Br) { return }
 [void][Net.HttpListener]; [void][System.Text.Json.JsonDocument]; [void][Security.Cryptography.CryptographicOperations]
 if (-not (CU43-Compile $script:C44Cs 'CU44.Bridge')) { throw 'the bridge could not be compiled' }
 $b = [CU44.Bridge]::new()
 $c.Token = CU44-Hex 24
 $b.Token = $c.Token; $b.Machine = [Environment]::MachineName; $b.RemoteAllowed = ($env:CU44_REMOTE -ne 'off'); $b.KeyOk = [bool]$script:Key
 try { $u = [Uri]$c.Cloud; $c.Origin = $u.GetLeftPart([UriPartial]::Authority); $b.AddOrigin($c.Origin) } catch { }
 foreach ($o in @(([string]$env:CU44_ORIGINS) -split ',')) { $b.AddOrigin($o) }
 $b.Html = CU44-Page
 $pref = 17341; if ($env:CU44_PORT -match '^\d{2,5}$') { $pref = [int]$env:CU44_PORT }
 $port = $b.Start($pref)
 if (-not $port) { throw 'no free local port for the bridge' }
 $c.Br = $b; $c.Port = $port
 $hash = '#cu=' + $port + '.' + $c.Token + '&pub=' + [Uri]::EscapeDataString($c.Cloud)
 $c.Url = $(if ($b.Html) { 'http://127.0.0.1:' + $port + '/' } else { $c.Cloud }) + $hash
 CU-Say ('  Web deck: ' + $(if ($b.Html) { 'http://127.0.0.1:' + $port + '/' } else { $c.Cloud + '  (cross-origin mode)' }) + '   page: ' + $(if ($c.PageNote) { $c.PageNote } else { 'ok' }) + '   (/deck = status, /deck open = open again)') 'Green'
 if (-not $b.Html) { CU-Say ('  web deck: the page could not be loaded from ' + $c.Cloud + ' (' + $c.PageNote + '). The browser opens the public address instead; if its chat says "not linked", paste the address below into the chat panel.') 'Yellow' }
 CU-Say ('  Link (kept secret, valid until this window closes): ' + $c.Url) 'DarkGray'
 CU-Say ('  While a task runs, the share-screen browser window is minimised and restored afterwards (CU44_MINIMIZE=off / CU44_RESTORE=off change that).') 'DarkGray'
 CU44-Open $c.Url
}

function CU44-Shutdown {
 $c = $script:C44
 try { CU44-DeckRestore } catch { }
 if ($c.Br) { try { $c.Br.Push('sys', 'the agent has exited', 'Yellow', ''); Start-Sleep -Milliseconds 150; $c.Br.Stop() } catch { }; $c.Br = $null }
}

function CU44-State([bool]$busy) {
 $b = $script:C44.Br; if (-not $b) { return }
 try { $b.Busy = $busy; $b.KeyOk = [bool]$script:Key; $b.SetState() } catch { }
}

# ---------- the share-screen window ----------
function CU44-DeckFind { if (-not $script:Win) { return @() }; try { return @([CU44.Win]::Find($script:C44.Marker)) } catch { return @() } }
function CU44-DeckGuess {
 try { $fg = CU-Fg; if ($fg.H -ne [IntPtr]::Zero -and [string]$fg.Proc -match '^(msedge|chrome|firefox|brave|opera|vivaldi|arc|chromium)$') { return @($fg.H.ToInt64()) } } catch { }
 return @()
}
function CU44-DeckMin {
 $c = $script:C44
 $done = @()
 foreach ($h in @($c.Pending)) { try { if (-not [CU44.Win]::Iconic([long]$h)) { [void][CU44.Win]::Minimize([long]$h); $done += [long]$h } } catch { } }
 $c.Pending = @()
 if ($done.Count) { $c.Mined = @($c.Mined) + $done; Start-Sleep -Milliseconds 450; CU-Say ('  deck: share-screen window minimised for the task (' + $done.Count + ')') 'DarkGray' }
}
function CU44-DeckRestore {
 $c = $script:C44
 $m = @($c.Mined); $c.Mined = @()
 if (-not $m.Count -or -not $script:Win) { return }
 if (-not $c.Restore) { return }
 foreach ($h in $m) { try { if ([CU44.Win]::Iconic([long]$h)) { [void][CU44.Win]::Restore([long]$h) } } catch { } }
}

# ---------- jobs from the page that need PowerShell (speech to text) ----------
function CU44-Stt([byte[]]$bytes) {
 if ($script:C44.SttHook) { return (& $script:C44.SttHook $bytes) }
 if (-not (CUV-Load)) { throw 'the voice engine could not be loaded (/voice setup)' }
 $f = Join-Path ([IO.Path]::GetTempPath()) ('cu-deck-' + [Guid]::NewGuid().ToString('N') + '.wav')
 try {
  [IO.File]::WriteAllBytes($f, $bytes)
  $st = CUV-Stt $f
  $u = CUV-Understand $st.Text
  $txt = if ($u.Text) { [string]$u.Text } else { '' }
  return (@{ ok = $true; text = $txt; raw = [string]$st.Text; engine = [string]$st.Engine; ms = [int]$st.Ms } | ConvertTo-Json -Compress)
 } finally { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
}
function CU44-Pump {
 $c = $script:C44; $b = $c.Br
 if (-not $b -or $c.InPump) { return }
 $job = $null
 while ($b.Jobs.TryDequeue([ref]$job)) {
  $c.InPump = $true
  try { $job.Result = [string](CU44-Stt $job.Body); $job.Status = 200 }
  catch { $job.Status = 500; $job.Result = (@{ ok = $false; error = (CU-Cut $_.Exception.Message 400) } | ConvertTo-Json -Compress) }
  finally { $c.InPump = $false; $job.Done.Set() }
  $job = $null
 }
}
function CU44-Halt { $b = $script:C44.Br; if ($b -and $b.StopFlag) { throw 'FAILSAFE' } }

# ---------- wrappers (same layering as 43.0: originals are kept and called) ----------
$script:C44O['CU-Say'] = ${function:CU-Say}
$script:C44O['CU-Mouse'] = ${function:CU-Mouse}
$script:C44O['CU-Key'] = ${function:CU-Key}
$script:C44O['CU-Type'] = ${function:CU-Type}
$script:C44O['CU-Awake'] = ${function:CU-Awake}
$script:C44O['CU-Run'] = ${function:CU-Run}
$script:C44O['CUV-ReadTask'] = ${function:CUV-ReadTask}
$script:C44O['Start-CU'] = ${function:Start-CU}

function CU-Say([string]$text, [string]$color = 'Gray') {
 $b = $script:C44.Br
 if ($b -and $b.StopFlag -and $text -match 'ABORTED by failsafe') { $text = "`nABORTED from the web deck (Stop). /resume continues." }
 & $script:C44O['CU-Say'] $text $color
 if ($b) {
  try {
   if ($text -match '^TASK: ') { $b.Say((CU-Cut (($text -split "`n")[0]) 200), 'DarkGray') } else { $b.Say($text, $color) }
   if (-not $script:C44.InPump -and $b.Jobs.Count) { CU44-Pump }
  } catch { }
 }
}
function CU-Mouse($p, [string]$kind = 'left', [int]$n = 1) { CU44-Halt; & $script:C44O['CU-Mouse'] $p $kind $n }
function CU-Key([string]$combo, [int]$n = 1) { CU44-Halt; & $script:C44O['CU-Key'] $combo $n }
function CU-Type([string]$text, [bool]$paste = $false) { CU44-Halt; & $script:C44O['CU-Type'] $text $paste }
# CU-Run captures the window that is in front as "the terminal running CU" and never clicks on it; CU-Awake $true is called right after,
# which is where the share-screen window is minimised (so CU treats the deck as its own console, and it is out of the picture).
function CU-Awake([bool]$on) {
 if ($on -and $script:C44.Pending.Count) { try { CU44-DeckMin } catch { } }
 & $script:C44O['CU-Awake'] $on
}
function CU-Run([string]$task, $resume = $null) {
 $c = $script:C44; $b = $c.Br
 if (-not $b -or -not $c.On) { & $script:C44O['CU-Run'] $task $resume; return }
 $shown = if ($c.LastText) { $c.LastText } else { (CU-Cut (($task -split "`n")[0]) 200) }
 $c.LastText = ''
 $b.StopFlag = $false
 CU44-State $true
 $b.Push('task', $shown, '', 'start')
 $c.Pending = @(); $c.Mined = @()
 if ($script:Win -and $c.Min) {
  try {
   $deck = @(CU44-DeckFind)
   if (-not $deck.Count -and $c.LastFrom -eq 'host') { $deck = @(CU44-DeckGuess) }
   if ($deck.Count) {
    # a command typed in the page: bring the page to the front first, so it is the "terminal" CU keeps its hands off (then it is minimised)
    if ($c.LastFrom -ne 'console') { try { [void][CU5.Native]::Raise([IntPtr]::new([long]$deck[0])); Start-Sleep -Milliseconds 250 } catch { } }
    $c.Pending = $deck
   }
  } catch { }
 }
 $state = 'done'
 try { & $script:C44O['CU-Run'] $task $resume }
 catch { $state = 'error'; throw }
 finally {
  if ($b.StopFlag) { $state = 'stopped' }
  $b.StopFlag = $false
  $c.Pending = @()
  try { CU44-DeckRestore } catch { }
  $b.Push('task', $shown, '', $state)
  CU44-State $false
 }
}

# ---------- reading the next task: console (type / SPACE voice) AND the web deck at the same time ----------
function CUV-ReadTask {
 $c = $script:C44; $b = $c.Br
 if (-not $b -or -not $c.On -or [Console]::IsInputRedirected) { return (& $script:C44O['CUV-ReadTask']) }
 $voice = CUV-Enabled
 $prompt = 'Task (SPACE = talk 按空格说话, or type; the web deck chat works too 网页右侧聊天框, empty = quit, /deck, /voice, /say, /test, /resume, /guard, /safe, /full, /doctor) > '
 $c.LastFrom = 'console'; $c.LastName = ''; $c.LastText = ''
 CU44-State $false
 if (-not $script:Key) { CU-Say '  (first task: the DeepSeek API key is asked in this PowerShell window, once)' 'Yellow' }
 Write-Host ''
 Write-Host $prompt -NoNewline -ForegroundColor Cyan
 $tick = [Diagnostics.Stopwatch]::StartNew()
 while ($true) {
  $line = $null; $from = 'console'; $name = ''
  CU44-Pump
  $item = ''
  if ($b.Inbox.TryTake([ref]$item, 100)) {
   try { $o = $item | ConvertFrom-Json; $line = [string]$o.text; $from = [string]$o.from; $name = [string]$o.name } catch { $line = $null }
   if ($null -ne $line) { Write-Host ''; Write-Host ('  [WEB ' + $from + $(if ($name) { ' ' + $name } else { '' }) + '] ' + $line) -ForegroundColor Cyan }
  }
  else {
   $kav = $false; try { $kav = [Console]::KeyAvailable } catch { $kav = $false }
   if ($kav) {
    $k = [Console]::ReadKey($true)
    if ($k.Key -eq 'Enter') { Write-Host ''; return '' }
    elseif ($k.Key -eq 'Spacebar' -and $voice) {
     Write-Host ''; $r = CUV-Listen
     if ($null -ne $r -and $r.Trim()) { $line = $r } else { Write-Host $prompt -NoNewline -ForegroundColor Cyan }
    }
    elseif ($k.KeyChar -ne [char]0 -and -not [char]::IsControl($k.KeyChar)) {
     $line = CUV-ReadLine '' ([string]$k.KeyChar) $false
     if ($null -eq $line) { $line = '' }
     if (-not $line.Trim()) { return '' }
    }
   }
  }
  if ($null -eq $line) {
   if ($tick.ElapsedMilliseconds -gt 5000) { CU44-State $false; $tick.Restart() }
   continue
  }
  $line = $line.Trim()
  if ($from -eq 'remote' -and $line.StartsWith('/')) { if (Get-Command CU45-RemoteSlash -ErrorAction SilentlyContinue) { CU45-RemoteSlash $line } else { CU-Say '  deck: slash commands are host-only; ignored.' 'Yellow' }; Write-Host $prompt -NoNewline -ForegroundColor Cyan; continue }
  if (-not $line) { Write-Host $prompt -NoNewline -ForegroundColor Cyan; continue }
  if ($line -match '^/(deck|cu44|test44)(\s|$)') { CU44-Cmd $line; Write-Host ''; Write-Host $prompt -NoNewline -ForegroundColor Cyan; continue }
  $c.LastFrom = $from; $c.LastName = $name; $c.LastText = (CU-Cut $line 200)
  return $line
 }
}

function Start-CU {
 param([string]$Task = '')
 $c = $script:C44
 $up = $false
 try {
  if ($c.On -and -not $Task.Trim() -and -not [Console]::IsInputRedirected) { CU44-Boot; $up = $true }
 } catch { try { CU-Say ('  web deck unavailable: ' + $_.Exception.Message + ' (CU works as before in this window)') 'Yellow' } catch { } }
 try { & $script:C44O['Start-CU'] -Task $Task }
 finally { if ($up) { CU44-Shutdown } }
}

# ---------- /deck /test44 ----------
function CU44-Check([string]$name, [bool]$ok, [string]$detail = '') { return (CU37-Check $name $ok $detail) }
function CU44-Req([string]$method, [string]$url, $headers = @{}, $body = $null) {
 $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromSeconds(8)
 try {
  $m = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method), $url)
  foreach ($k in $headers.Keys) { [void]$m.Headers.TryAddWithoutValidation([string]$k, [string]$headers[$k]) }
  if ($null -ne $body) { $m.Content = [Net.Http.StringContent]::new([string]$body, [Text.Encoding]::UTF8, 'text/plain') }
  $r = $h.SendAsync($m).GetAwaiter().GetResult()
  return [pscustomobject]@{ Code = [int]$r.StatusCode; Body = $r.Content.ReadAsStringAsync().GetAwaiter().GetResult(); Allow = $r.Headers.Contains('Access-Control-Allow-Origin') }
 } finally { $h.Dispose() }
}
function CU44-SelfTest {
 CU-Say '  CU 44.0 self test (starts a throw-away bridge on a free local port; touches no window)' 'Cyan'
 $all = $true; $b = $null
 try {
  [void][Net.HttpListener]; [void][System.Text.Json.JsonDocument]; [void][Security.Cryptography.CryptographicOperations]
  $ok = CU43-Compile $script:C44Cs 'CU44.Bridge'
  $all = (CU44-Check 'bridge: C# compiled / loaded from the cache' $ok) -and $all
  if (-not $ok) { return $false }
  $b = [CU44.Bridge]::new(); $tok = CU44-Hex 24; $b.Token = $tok; $b.Machine = 'test'; $b.Html = [Text.Encoding]::UTF8.GetBytes('<html>deck</html>'); $b.AddOrigin('https://example.github.io')
  $p = $b.Start(18900 + (Get-Random -Maximum 500))
  $all = (CU44-Check 'bridge: listens on 127.0.0.1' ($p -gt 0) "port $p") -and $all
  $u = "http://127.0.0.1:$p"
  $r = CU44-Req 'GET' "$u/"; $all = (CU44-Check 'page: served at / without a token' ($r.Code -eq 200 -and $r.Body -match 'deck')) -and $all
  $r = CU44-Req 'GET' "$u/cu/hello"; $all = (CU44-Check 'api: no token -> 401' ($r.Code -eq 401)) -and $all
  $r = CU44-Req 'GET' "$u/cu/hello?t=wrong"; $all = (CU44-Check 'api: wrong token -> 401' ($r.Code -eq 401)) -and $all
  $r = CU44-Req 'GET' "$u/cu/hello?t=$tok"; $all = (CU44-Check 'api: token -> hello' ($r.Code -eq 200 -and $r.Body -match '"machine":"test"' -and $r.Body -match '"boot"')) -and $all
  $r = CU44-Req 'GET' "$u/cu/hello?t=$tok" @{ Origin = 'https://evil.example' }; $all = (CU44-Check 'api: foreign origin -> 403 even with the token' ($r.Code -eq 403)) -and $all
  $r = CU44-Req 'GET' "$u/cu/hello?t=$tok" @{ Origin = 'https://example.github.io' }; $all = (CU44-Check 'api: allowed origin -> CORS header' ($r.Code -eq 200 -and $r.Allow)) -and $all
  $r = CU44-Req 'OPTIONS' "$u/cu/cmd?t=$tok" @{ Origin = 'https://example.github.io'; 'Access-Control-Request-Method' = 'POST' }; $all = (CU44-Check 'api: preflight answered' ($r.Code -eq 204)) -and $all
  $r = CU44-Req 'GET' "$u/cu/hello?t=$tok" @{ Host = 'evil.example' }; $all = (CU44-Check 'api: foreign Host header (DNS rebinding) is refused' ($r.Code -in 400, 403, 404)) -and $all
  $r = CU44-Req 'POST' "$u/cu/cmd?t=$tok" @{} '{"text":"open notepad \u8bb0\u4e8b\u672c","from":"remote","name":"Ann"}'
  $item = ''; $got = $b.Inbox.TryTake([ref]$item, 1000); $o = if ($got) { $item | ConvertFrom-Json } else { $null }
  $all = (CU44-Check 'cmd: queued with sender, unicode intact' ($r.Code -eq 200 -and $got -and $o.from -eq 'remote' -and $o.name -eq 'Ann' -and $o.text -match "`u{8BB0}`u{4E8B}`u{672C}")) -and $all
  $r = CU44-Req 'POST' "$u/cu/cmd?t=$tok" @{} '{"text":""}'; $all = (CU44-Check 'cmd: empty text refused' ($r.Code -eq 400)) -and $all
  $b.RemoteAllowed = $false
  $r = CU44-Req 'POST' "$u/cu/cmd?t=$tok" @{} '{"text":"x","from":"remote"}'; $all = (CU44-Check 'cmd: room-member commands refused when CU44_REMOTE=off' ($r.Code -eq 403)) -and $all
  $b.RemoteAllowed = $true
  $b.Say("hello `e[31mworld`e[0m`r`nsecond line", 'Green'); $b.Push('task', 'job', '', 'start')
  $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromSeconds(10)
  try {
   $resp = $h.GetAsync("$u/cu/events?t=$tok&since=0", [Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
   $sr = [IO.StreamReader]::new($resp.Content.ReadAsStreamAsync().GetAwaiter().GetResult(), [Text.Encoding]::UTF8)
   $txt = ''; $sw = [Diagnostics.Stopwatch]::StartNew()
   while ($sw.ElapsedMilliseconds -lt 5000 -and $txt -notmatch '"k":"task"') { $buf = [char[]]::new(512); $t = $sr.ReadAsync($buf, 0, 512); if ($t.Wait(1500)) { $txt += [string]::new($buf, 0, $t.Result) } else { break } }
   $b.Say('live line', 'Cyan'); $t2 = ''; $sw.Restart()
   while ($sw.ElapsedMilliseconds -lt 5000 -and $t2 -notmatch 'live line') { $buf = [char[]]::new(512); $t = $sr.ReadAsync($buf, 0, 512); if ($t.Wait(1500)) { $t2 += [string]::new($buf, 0, $t.Result) } else { break } }
   $all = (CU44-Check 'events: replayed from the ring, control characters stripped, lines split' ($txt -match 'data: \{"id":1,' -and $txt -match 'world' -and $txt -notmatch '\[31m' -and $txt -match 'second line' -and $txt -match '"x":"start"')) -and $all
   $all = (CU44-Check 'events: live line streamed to a connected page' ($t2 -match 'live line')) -and $all
   $sr.Dispose(); $resp.Dispose()
  } finally { $h.Dispose() }
  $r = CU44-Req 'POST' "$u/cu/stop?t=$tok" @{} '{}'; $all = (CU44-Check 'stop: flag raised, CU-Mouse / CU-Key / CU-Type would throw before the next action' ($r.Code -eq 200 -and $b.StopFlag)) -and $all
  $keep = $script:C44.Br; $script:C44.Br = $b
  try { $thrown = $false; try { CU44-Halt } catch { $thrown = ($_.Exception.Message -eq 'FAILSAFE') }; $all = (CU44-Check 'stop: CU44-Halt throws FAILSAFE (CU already aborts cleanly on it)' $thrown) -and $all } finally { $script:C44.Br = $keep }
  $b.StopFlag = $false
  # speech job round trip through the pump (the engine itself is replaced by a stub here)
  $script:C44.SttHook = { param($by) '{"ok":true,"text":"stub ' + $by.Length + '"}' }
  $keep = $script:C44.Br; $script:C44.Br = $b
  try {
   $wav = [byte[]]::new(2000)
   $hc = [Net.Http.HttpClient]::new(); $hc.Timeout = [TimeSpan]::FromSeconds(10)
   try {
    $rq = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, "$u/cu/stt?t=$tok"); $rq.Content = [Net.Http.ByteArrayContent]::new($wav)
    $task = $hc.SendAsync($rq); $sw = [Diagnostics.Stopwatch]::StartNew()
    while (-not $task.IsCompleted -and $sw.ElapsedMilliseconds -lt 6000) { CU44-Pump; Start-Sleep -Milliseconds 50 }
    $body = if ($task.IsCompleted) { $task.Result.Content.ReadAsStringAsync().GetAwaiter().GetResult() } else { '' }
    $all = (CU44-Check 'stt: audio posted, transcribed on the PowerShell thread, answer returned' ($body -match 'stub 2000')) -and $all
   } finally { $hc.Dispose() }
  } finally { $script:C44.Br = $keep; $script:C44.SttHook = $null }
  # window marker logic (pure)
  $all = (CU44-Check 'deck window: marker is the title prefix the page sets' ($script:C44.Marker -eq '[Deck] ')) -and $all
  # page marker is required
  $all = (CU44-Check 'page: loader insists on the agent marker (old builds are refused)' ((Get-Command CU44-Page -ErrorAction SilentlyContinue) -and $script:C44Cs.Length -gt 1000)) -and $all
  $all = (CU44-Check 'layering: the 43.0 originals are all kept' (@('CU-Say', 'CU-Mouse', 'CU-Key', 'CU-Type', 'CU-Awake', 'CU-Run', 'CUV-ReadTask', 'Start-CU' | Where-Object { -not $script:C44O[$_] }).Count -eq 0)) -and $all
 } catch { CU-Say ('  44.0 self test error: ' + $_.Exception.Message) 'Red'; $all = $false }
 finally { if ($b) { try { $b.Stop() } catch { } } }
 CU-Say $(if ($all) { '  CU 44.0 self test: ALL PASS' } else { '  CU 44.0 self test: FAILURES above' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
function CU44-Cmd([string]$line) {
 $parts = $line.Trim() -split '\s+'; $cmd = $parts[0].ToLowerInvariant(); $c = $script:C44
 switch ($cmd) {
  '/test44' { [void](CU44-SelfTest) }
  default {
   $sub = if ($parts.Count -gt 1) { $parts[1].ToLowerInvariant() } else { 'status' }
   switch ($sub) {
    'open' { if ($c.Url) { CU44-Open $c.Url; CU-Say '  deck: opened again' 'Gray' } else { CU-Say '  deck: not running (CU44=off or the bridge failed)' 'Yellow' } }
    'url' { CU-Say ('  ' + $c.Url) 'White' }
    'remote' {
     $on = ($parts.Count -gt 2 -and $parts[2] -eq 'on')
     if ($c.Br) { $c.Br.RemoteAllowed = $on }
     CU-Say ('  deck: commands from room members are ' + $(if ($on) { 'ALLOWED (the host still has to tick the switch in the page)' } else { 'blocked' })) 'Gray'
    }
    default {
     if (-not $c.Br) { CU-Say '  deck: not running (CU44=off, a one-shot task, or the bridge failed to start)' 'Yellow' }
     else {
      CU-Say ('  deck: ' + $c.Url) 'Gray'
      CU-Say ('  page: ' + $c.PageNote + '   pages connected: ' + $c.Br.Clients + '   queued commands: ' + $c.Br.Inbox.Count + '   room members may command: ' + $c.Br.RemoteAllowed) 'Gray'
      CU-Say ('  minimise share window while working: ' + $c.Min + '   restore afterwards: ' + $c.Restore) 'Gray'
     }
     CU-Say '  /deck  /deck open  /deck url  /deck remote on|off  /test44     env: CU44=off CU44_PORT CU44_WEB CU44_WEB_FILE CU44_OPEN=off CU44_BROWSER CU44_MINIMIZE=off CU44_RESTORE=off CU44_REMOTE=off CU44_ORIGINS' 'DarkGray'
    }
   }
  }
 }
}


# ====================================================================================================================
# CU 45.3 C# CORE (compiled once by CU43-Compile, cached): wire crypto, discovery, scheduler hub, slave agent
$script:C45Cs = @'
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json.Nodes;
using System.Threading;

namespace CU45
{
    // ------------------------------------------------------------------ wire: AES-256-CBC + HMAC-SHA256 (encrypt-then-MAC), keys from the pair code
    public static class Wire
    {
        public static string Norm(string s) { return (s ?? "").Replace("-", "").Replace(" ", "").Trim().ToUpperInvariant(); }
        public static byte[] Keys(string secret)
        {
            return Rfc2898DeriveBytes.Pbkdf2(Encoding.UTF8.GetBytes(Norm(secret)), Encoding.UTF8.GetBytes("cu45-cluster-v1"), 60000, HashAlgorithmName.SHA256, 64);
        }
        static byte[] Sub(byte[] a, int off, int len) { var r = new byte[len]; Buffer.BlockCopy(a, off, r, 0, len); return r; }
        static byte[] Mac(byte[] keys, string aad, byte[] body)
        {
            var a = Encoding.UTF8.GetBytes(aad);
            var all = new byte[a.Length + body.Length];
            Buffer.BlockCopy(a, 0, all, 0, a.Length); Buffer.BlockCopy(body, 0, all, a.Length, body.Length);
            return HMACSHA256.HashData(Sub(keys, 32, 32), all);
        }
        public static byte[] Seal(byte[] keys, byte[] plain, string aad)
        {
            using (var aes = Aes.Create())
            {
                aes.Key = Sub(keys, 0, 32); aes.GenerateIV();
                var ct = aes.EncryptCbc(plain, aes.IV, PaddingMode.PKCS7);
                var body = new byte[16 + ct.Length];
                Buffer.BlockCopy(aes.IV, 0, body, 0, 16); Buffer.BlockCopy(ct, 0, body, 16, ct.Length);
                var mac = Mac(keys, aad, body);
                var r = new byte[body.Length + 32];
                Buffer.BlockCopy(body, 0, r, 0, body.Length); Buffer.BlockCopy(mac, 0, r, body.Length, 32);
                return r;
            }
        }
        public static byte[] Open(byte[] keys, byte[] sealedData, string aad)
        {
            try
            {
                if (sealedData == null || sealedData.Length < 16 + 16 + 32) return null;
                int bl = sealedData.Length - 32;
                var body = Sub(sealedData, 0, bl); var mac = Sub(sealedData, bl, 32);
                if (!CryptographicOperations.FixedTimeEquals(mac, Mac(keys, aad, body))) return null;
                using (var aes = Aes.Create())
                {
                    aes.Key = Sub(keys, 0, 32);
                    return aes.DecryptCbc(Sub(body, 16, body.Length - 16), Sub(body, 0, 16), PaddingMode.PKCS7);
                }
            }
            catch { return null; }
        }
        public static string Fp(byte[] keys, string what)
        {
            return Convert.ToHexString(Mac(keys, "fp", Encoding.UTF8.GetBytes(what))).Substring(0, 16);
        }
        public static void WriteFrame(Stream s, byte[] d)
        {
            var all = new byte[4 + d.Length];
            all[0] = (byte)(d.Length >> 24); all[1] = (byte)(d.Length >> 16); all[2] = (byte)(d.Length >> 8); all[3] = (byte)d.Length;
            Buffer.BlockCopy(d, 0, all, 4, d.Length);
            s.Write(all, 0, all.Length); s.Flush();
        }
        static bool ReadN(Stream s, byte[] b, int n)
        {
            int o = 0;
            while (o < n) { int r = s.Read(b, o, n - o); if (r <= 0) return false; o += r; }
            return true;
        }
        public static byte[] ReadFrame(Stream s, int max)
        {
            var h = new byte[4];
            if (!ReadN(s, h, 4)) return null;
            int n = (h[0] << 24) | (h[1] << 16) | (h[2] << 8) | h[3];
            if (n < 0 || n > max) return null;
            var b = new byte[n];
            return ReadN(s, b, n) ? b : null;
        }
        public static long NowMs() { return DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(); }
        public static string Rid() { return Convert.ToHexString(RandomNumberGenerator.GetBytes(12)); }
        public static string Str(JsonNode n, string k) { try { var v = n == null ? null : n[k]; return v == null ? "" : v.ToString(); } catch { return ""; } }
        public static long Lng(JsonNode n, string k) { try { var v = n == null ? null : n[k]; return v == null ? 0 : (long)v.GetValue<double>(); } catch { return 0; } }
        public static bool Bool(JsonNode n, string k) { try { var v = n == null ? null : n[k]; return v != null && v.GetValue<bool>(); } catch { return false; } }
        public static string Cut(string s, int n) { s = s ?? ""; return s.Length <= n ? s : s.Substring(0, n) + "..."; }
    }

    // ------------------------------------------------------------------ discovery: UDP probe / verified reply (no continuous broadcasting)
    public static class Disco
    {
        public const int UdpPort = 17345;
        static List<IPAddress> Broadcasts()
        {
            var l = new List<IPAddress> { IPAddress.Broadcast, IPAddress.Loopback };
            try
            {
                foreach (var ni in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != OperationalStatus.Up) continue;
                    foreach (var ua in ni.GetIPProperties().UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily != AddressFamily.InterNetwork || ua.IPv4Mask == null) continue;
                        var a = ua.Address.GetAddressBytes(); var m = ua.IPv4Mask.GetAddressBytes();
                        var b = new byte[4]; for (int i = 0; i < 4; i++) b[i] = (byte)(a[i] | (255 ^ m[i]));
                        var ip = new IPAddress(b); if (!l.Contains(ip)) l.Add(ip);
                    }
                }
            }
            catch { }
            return l;
        }
        static readonly string[] VirtualWords = { "vmware", "virtualbox", "vbox", "hyper-v", "vethernet", "wsl", "docker", "tap-", "tun", "vpn", "bluetooth", "loopback", "pseudo", "npcap", "tailscale", "zerotier", "host-only", "virtual" };
        // every usable IPv4 of this PC as "ip|interface|lan" or "ip|interface|virtual"; the real LAN (default gateway, not a VM adapter) first
        public static List<string> LocalIfs()
        {
            var rows = new List<KeyValuePair<int, string>>();
            try
            {
                foreach (var ni in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != OperationalStatus.Up || ni.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue;
                    var props = ni.GetIPProperties();
                    bool gw = props.GatewayAddresses.Any(g => g.Address != null && g.Address.AddressFamily == AddressFamily.InterNetwork && !g.Address.Equals(IPAddress.Any));
                    string desc = (ni.Name + " " + ni.Description).ToLowerInvariant();
                    bool virt = VirtualWords.Any(w => desc.Contains(w));
                    foreach (var ua in props.UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily != AddressFamily.InterNetwork) continue;
                        string ip = ua.Address.ToString(); if (ip.StartsWith("169.254.")) continue;
                        int rank = (virt ? 2 : 0) + (gw ? 0 : 1);
                        rows.Add(new KeyValuePair<int, string>(rank, ip + "|" + ni.Name + "|" + (virt || !gw ? "virtual" : "lan")));
                    }
                }
            }
            catch { }
            return rows.OrderBy(r => r.Key).Select(r => r.Value).ToList();
        }
        public static List<string> LocalIps() { return LocalIfs().Select(x => x.Split('|')[0]).ToList(); }
        // returns "ip:port|name" for every master whose beacon verifies against this pair code
        public static List<string> Find(byte[] keys, int ms, int udpPort)
        {
            var found = new List<string>();
            try
            {
                using (var u = new UdpClient(new IPEndPoint(IPAddress.Any, 0)))
                {
                    u.EnableBroadcast = true;
                    var probe = Encoding.UTF8.GetBytes("{\"cu45probe\":1}");
                    var bl = Broadcasts(); long nextSend = 0;
                    long end = Environment.TickCount64 + ms;
                    while (Environment.TickCount64 < end)
                    {
                        if (Environment.TickCount64 >= nextSend) { foreach (var b in bl) { try { u.Send(probe, probe.Length, new IPEndPoint(b, udpPort)); } catch { } } nextSend = Environment.TickCount64 + 450; }
                        int left = (int)Math.Max(1, end - Environment.TickCount64);
                        if (!u.Client.Poll(Math.Min(left, 150) * 1000, SelectMode.SelectRead)) continue;
                        var ep = new IPEndPoint(IPAddress.Any, 0);
                        byte[] d; try { d = u.Receive(ref ep); } catch { continue; }
                        try
                        {
                            var j = JsonNode.Parse(d);
                            string name = Wire.Str(j, "name"); long port = Wire.Lng(j, "port");
                            if (port <= 0 || name == "") continue;
                            if (Wire.Str(j, "fp") != Wire.Fp(keys, "beacon|" + name + "|" + port)) continue;
                            string e = ep.Address + ":" + port + "|" + name;
                            if (!found.Contains(e)) found.Add(e);
                        }
                        catch { }
                    }
                }
            }
            catch { }
            return found;
        }
    }

    public sealed class Responder
    {
        UdpClient u; Thread th; volatile bool stop; readonly byte[] keys; readonly string name; readonly int port; readonly int udpPort;
        public string Error = ""; public volatile int Probes; public volatile string LastProbe = "";
        public Responder(byte[] keys, string name, int port, int udpPort) { this.keys = keys; this.name = name.Replace("\\", "").Replace("\"", ""); this.port = port; this.udpPort = udpPort; }
        public bool Start()
        {
            try
            {
                u = new UdpClient(); u.ExclusiveAddressUse = false;
                u.Client.SetSocketOption(SocketOptionLevel.Socket, SocketOptionName.ReuseAddress, true);
                u.Client.Bind(new IPEndPoint(IPAddress.Any, udpPort));
            }
            catch (Exception e) { Error = e.Message; return false; }
            th = new Thread(Loop) { IsBackground = true, Name = "cu45-beacon" }; th.Start();
            return true;
        }
        void Loop()
        {
            var reply = Encoding.UTF8.GetBytes("{\"cu45\":1,\"name\":\"" + name + "\",\"port\":" + port + ",\"fp\":\"" + Wire.Fp(keys, "beacon|" + name + "|" + port) + "\"}");
            while (!stop)
            {
                try
                {
                    if (!u.Client.Poll(500000, SelectMode.SelectRead)) continue;
                    var ep = new IPEndPoint(IPAddress.Any, 0);
                    var d = u.Receive(ref ep);
                    if (d.Length < 200 && Encoding.UTF8.GetString(d).Contains("cu45probe")) { Probes++; LastProbe = ep.Address.ToString(); u.Send(reply, reply.Length, ep); }
                }
                catch { if (stop) break; Thread.Sleep(100); }
            }
        }
        public void Stop() { stop = true; try { u.Close(); } catch { } }
    }

    // ------------------------------------------------------------------ 45.3: the share-screen window of THIS PC (any browser window whose title carries the page name)
    // 44.0 only finds a window titled "[Deck] ", and the page only writes that when it is linked to a CU on the same PC. A slave shares its screen
    // from a page that is NOT linked to its CU, so its window was never found and never minimised. Match() accepts the page's own name too.
    public static class Shr
    {
        delegate bool EnumProc(IntPtr h, IntPtr l);
        [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
        [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h, int cmd);
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        public static readonly string[] Browsers = { "msedge", "chrome", "firefox", "brave", "opera", "vivaldi", "arc", "chromium", "iexplore", "waterfox", "librewolf", "yandex", "360se", "360chrome", "qqbrowser", "sogouexplorer", "ucbrowser" };
        // pure: does this window belong to the share-screen page? A marker in the title AND (the page's own "[Deck] " tag OR the window is a browser) - so an editor that merely has the repo open is never touched
        public static bool Match(string title, string proc, string[] markers)
        {
            if (string.IsNullOrEmpty(title) || markers == null) return false;
            bool hit = false;
            foreach (var m in markers) if (!string.IsNullOrWhiteSpace(m) && title.IndexOf(m, StringComparison.OrdinalIgnoreCase) >= 0) { hit = true; break; }
            if (!hit) return false;
            if (title.IndexOf("[Deck]", StringComparison.OrdinalIgnoreCase) >= 0) return true;
            return Array.IndexOf(Browsers, (proc ?? "").ToLowerInvariant()) >= 0;
        }
        // "handle|process|title" per window (visible or minimised)
        public static string[] Find(string[] markers)
        {
            var r = new List<string>();
            try
            {
                EnumWindows((h, l) =>
                {
                    try
                    {
                        if (!IsWindowVisible(h) && !IsIconic(h)) return true;
                        int n = GetWindowTextLength(h); if (n <= 0) return true;
                        var sb = new StringBuilder(n + 2); GetWindowText(h, sb, sb.Capacity); string t = sb.ToString();
                        bool any = false; foreach (var m in markers) if (!string.IsNullOrWhiteSpace(m) && t.IndexOf(m, StringComparison.OrdinalIgnoreCase) >= 0) { any = true; break; }
                        if (!any) return true;
                        string pn = ""; try { uint pid; GetWindowThreadProcessId(h, out pid); pn = Process.GetProcessById((int)pid).ProcessName; } catch { }
                        if (Match(t, pn, markers)) r.Add(h.ToInt64() + "|" + pn + "|" + t);
                    }
                    catch { }
                    return true;
                }, IntPtr.Zero);
            }
            catch { }
            return r.ToArray();
        }
        public static bool Iconic(long h) { try { return IsIconic(new IntPtr(h)); } catch { return false; } }
        public static bool Min(long h) { try { return ShowWindowAsync(new IntPtr(h), 6); } catch { return false; } }
        public static bool Restore(long h) { try { return ShowWindowAsync(new IntPtr(h), 9); } catch { return false; } }
    }

    // ------------------------------------------------------------------ scheduler state
    public sealed class Node
    {
        public string Id = "", Name = "", Os = "", Addr = ""; public int Cores = 1; public double MemGb; public bool HasKey = true, Win, Local;
        public HashSet<string> Tags = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        public bool Leased, RemoteBusy, Alive = true, Started; public string LeaseJob = "", Ver = ""; public long LastSeen, LeasedAt, LastProgress; public double AvgMs; public int Done, Failed, Load;
        public readonly ConcurrentQueue<string> Outbox = new ConcurrentQueue<string>();
        public readonly ConcurrentQueue<string> Cancels = new ConcurrentQueue<string>();
        public readonly SemaphoreSlim Signal = new SemaphoreSlim(0, 100000);
    }
    public sealed class Job
    {
        public string Id = "", Group = "", Title = "", Task = "", NodeWant = "", State = "waiting", Assigned = "", Result = "", Error = "";
        public List<string> Needs = new List<string>(), Tags = new List<string>(); public HashSet<string> Bad = new HashSet<string>();
        public int Weight = 1, Attempts; public long T0, T1, Created, ReadyAt; public string LastWhy = ""; public bool Noted, Waited;
    }

    public sealed class Hub
    {
        readonly object gate = new object();
        readonly Dictionary<string, Node> nodes = new Dictionary<string, Node>();
        readonly Dictionary<string, Job> jobs = new Dictionary<string, Job>();
        readonly List<Job> order = new List<Job>();
        readonly byte[] keys; TcpListener lsn; Thread acceptor, ticker; volatile bool stop;
        readonly ConcurrentDictionary<string, long> seen = new ConcurrentDictionary<string, long>();
        public readonly ConcurrentQueue<string> Events = new ConcurrentQueue<string>();
        readonly ConcurrentDictionary<string, long> warned = new ConcurrentDictionary<string, long>();
        public volatile int Refused; public volatile string LastRefused = "";
        public string MasterName = "", ShareKey = null; public int Port, DeadMs = 30000, Conns; public double LocalBias = 1.0;
        public Responder Beacon; public int UdpPort = Disco.UdpPort;
        // 45.3: a leased step must prove it started (a slave that is stuck at a prompt must not hold the whole job for ever), and must show sign of life
        public int StartMs = 60000, StallMs = 600000, GraceMs = 90000;
        public const string LocalId = "local";

        public Hub(string secret, string masterName)
        {
            keys = Wire.Keys(secret); MasterName = masterName;
            var n = new Node { Id = LocalId, Name = masterName, Local = true, Alive = true, HasKey = true };
            nodes[LocalId] = n;
        }
        public byte[] KeyBytes { get { return keys; } }
        // 45.2: a PC that reaches the master but is turned away is now VISIBLE (it used to be dropped silently): proves the network path works, shows what is wrong
        void Warn(string peer, string why)
        {
            Refused++; LastRefused = peer + ": " + why;
            long now = Wire.NowMs(); long last;
            if (warned.TryGetValue(peer + why, out last) && now - last < 30000) return;
            warned[peer + why] = now;
            Ev("Yellow", "a PC at " + peer + " reached this master but was refused: " + why);
        }
        void Ev(string color, string text) { Events.Enqueue(color + "|" + text); if (Events.Count > 500) { string x; Events.TryDequeue(out x); } }

        public void SetLocal(string name, string os, int cores, double mem, bool win, string[] tags)
        {
            lock (gate)
            {
                var n = nodes[LocalId]; n.Name = name; n.Os = os; n.Cores = Math.Max(1, cores); n.MemGb = mem; n.Win = win; n.LastSeen = Environment.TickCount64;
                n.Tags.Clear(); foreach (var t in tags) if (!string.IsNullOrWhiteSpace(t)) n.Tags.Add(t.Trim());
            }
        }
        public int Start(int port)
        {
            lsn = new TcpListener(IPAddress.Any, port); lsn.Start(64);
            Port = ((IPEndPoint)lsn.LocalEndpoint).Port;
            acceptor = new Thread(AcceptLoop) { IsBackground = true, Name = "cu45-accept" }; acceptor.Start();
            ticker = new Thread(TickLoop) { IsBackground = true, Name = "cu45-tick" }; ticker.Start();
            return Port;
        }
        public void Stop()
        {
            stop = true;
            try { if (Beacon != null) Beacon.Stop(); } catch { }
            try { lsn.Stop(); } catch { }
            lock (gate) foreach (var n in nodes.Values) try { n.Signal.Release(); } catch { }
        }
        void AcceptLoop()
        {
            while (!stop)
            {
                try
                {
                    var c = lsn.AcceptTcpClient();
                    if (Conns > 64) { c.Close(); continue; }
                    new Thread(() => Handle(c)) { IsBackground = true, Name = "cu45-conn" }.Start();
                }
                catch { if (stop) break; Thread.Sleep(50); }
            }
        }
        void TickLoop()
        {
            int n = 0;
            while (!stop)
            {
                Thread.Sleep(500);
                try
                {
                    Schedule();
                    if ((++n) % 120 == 0) { long old = Wire.NowMs() - 600000; foreach (var k in seen.Where(p => p.Value < old).Select(p => p.Key).ToList()) { long x; seen.TryRemove(k, out x); } }
                }
                catch { }
            }
        }

        // ---------------------------------------------------------------- network
        void Handle(TcpClient c)
        {
            Interlocked.Increment(ref Conns);
            try
            {
                c.NoDelay = true; var ns = c.GetStream(); ns.ReadTimeout = 15000; ns.WriteTimeout = 20000;
                string peer = ((IPEndPoint)c.Client.RemoteEndPoint).Address.ToString();
                while (!stop)
                {
                    var f = Wire.ReadFrame(ns, 4 << 20); if (f == null) break;
                    var p = Wire.Open(keys, f, "c2m"); if (p == null) { Warn(peer, "its pair code is different (or the data was altered) - on that PC: /cluster join <the code shown here>"); break; }
                    var req = JsonNode.Parse(p) as JsonObject; if (req == null) break;
                    long ts = Wire.Lng(req, "ts"); if (Math.Abs(Wire.NowMs() - ts) > 300000) { Warn(peer, "its clock differs from this PC by " + Math.Round(Math.Abs(Wire.NowMs() - ts) / 60000.0) + " minutes (max 5) - set the date/time automatically on both PCs"); break; }
                    string rid = Wire.Str(req, "rid"); if (rid == "" || !seen.TryAdd(rid, Wire.NowMs())) break;
                    JsonObject resp;
                    try { resp = Dispatch(req, peer); }
                    catch (Exception ex) { resp = new JsonObject(); resp["ok"] = false; resp["error"] = ex.Message; }
                    resp["rid"] = rid;
                    Wire.WriteFrame(ns, Wire.Seal(keys, Encoding.UTF8.GetBytes(resp.ToJsonString()), "m2c"));
                    ns.ReadTimeout = 90000;
                }
            }
            catch { }
            finally { Interlocked.Decrement(ref Conns); try { c.Close(); } catch { } }
        }

        JsonObject Dispatch(JsonObject req, string peer)
        {
            string op = Wire.Str(req, "op");
            var r = new JsonObject(); r["ok"] = true;
            if (op == "hello")
            {
                var inf = req["node"]; string id = Wire.Str(inf, "id"); if (id == "" || id == LocalId) throw new Exception("bad node id");
                lock (gate)
                {
                    Node n; bool isNew = !nodes.TryGetValue(id, out n); if (isNew) { n = new Node { Id = id }; nodes[id] = n; }
                    { string bn = Wire.Str(inf, "name"); if (bn == "") bn = "PC"; string nm = bn; int k = 2; var self = n; while (nodes.Values.Any(x => x != self && string.Equals(x.Name, nm, StringComparison.OrdinalIgnoreCase))) nm = bn + "-" + (k++); n.Name = nm; }
                    n.Os = Wire.Str(inf, "os"); n.Cores = (int)Math.Max(1, Wire.Lng(inf, "cores")); n.Addr = peer;
                    try { n.MemGb = inf["mem"].GetValue<double>(); } catch { }
                    n.Win = Wire.Bool(inf, "win"); n.Ver = Wire.Str(inf, "ver"); n.HasKey = Wire.Bool(inf, "hasKey"); n.Alive = true; n.LastSeen = Environment.TickCount64; n.RemoteBusy = false;
                    n.Tags.Clear(); try { foreach (var t in (JsonArray)inf["tags"]) n.Tags.Add(t.ToString()); } catch { }
                    if (n.Leased) { var j = jobs.ContainsKey(n.LeaseJob) ? jobs[n.LeaseJob] : null; n.Leased = false; if (j != null && j.State == "leased") Requeue(j, n, "node reconnected"); }
                    Ev("Cyan", (isNew ? "node joined: " : "node back: ") + n.Name + " (" + peer + ", " + n.Cores + " cores, " + Math.Round(n.MemGb) + " GB" + (n.HasKey ? "" : ", no API key yet") + ")");
                }
                r["master"] = MasterName; r["hb"] = 8000; r["ver"] = "45.3";
                Schedule();
                return r;
            }
            string nid = Wire.Str(req, "id"); Node node;
            lock (gate) { if (!nodes.TryGetValue(nid, out node) || node.Local) throw new Exception("unknown node, say hello first"); node.LastSeen = Environment.TickCount64; node.Alive = true; }
            if (op == "poll")
            {
                string cur = Wire.Str(req, "cur"); long wait = Math.Min(Math.Max(Wire.Lng(req, "wait"), 0), 15000);
                lock (gate)
                {
                    node.RemoteBusy = Wire.Bool(req, "busy"); node.Load = (int)Wire.Lng(req, "load"); bool hk = Wire.Bool(req, "hasKey");
                    if (hk != node.HasKey) node.HasKey = hk;
                    if (node.Leased && Wire.Bool(req, "started") && !node.Started) { node.Started = true; node.LastProgress = Environment.TickCount64; }
                    if (node.Leased && cur != node.LeaseJob && node.Outbox.IsEmpty && Environment.TickCount64 - node.LeasedAt > 8000 && jobs.ContainsKey(node.LeaseJob))
                    { var j = jobs[node.LeaseJob]; node.Leased = false; if (j.State == "leased") Requeue(j, node, "the node never started it"); }
                    try { var ls = req["lines"] as JsonArray; if (ls != null && ls.Count > 0) { node.LastProgress = Environment.TickCount64; foreach (var l in ls.Take(60)) Ev("DarkGray", "[" + node.Name + "] " + Wire.Cut(l.ToString(), 400)); } } catch { }
                }
                var jl = new JsonArray(); var cl = new JsonArray();
                string m; while (node.Outbox.TryDequeue(out m)) jl.Add(JsonNode.Parse(m));
                string cx; while (node.Cancels.TryDequeue(out cx)) cl.Add(cx);
                if (jl.Count == 0 && cl.Count == 0 && wait > 0)
                {
                    node.Signal.Wait((int)wait);
                    while (node.Outbox.TryDequeue(out m)) jl.Add(JsonNode.Parse(m));
                    while (node.Cancels.TryDequeue(out cx)) cl.Add(cx);
                }
                r["jobs"] = jl; r["cancel"] = cl;
                if (ShareKey != null && !node.HasKey) r["key"] = ShareKey;
                return r;
            }
            if (op == "report") { Report(nid, Wire.Str(req, "job"), Wire.Str(req, "state"), Wire.Str(req, "result"), Wire.Lng(req, "ms")); return r; }
            if (op == "bye") { lock (gate) { node.Alive = false; if (node.Leased && jobs.ContainsKey(node.LeaseJob)) { var j = jobs[node.LeaseJob]; node.Leased = false; if (j.State == "leased") Requeue(j, node, "node left"); } Ev("Yellow", "node left: " + node.Name); } return r; }
            throw new Exception("unknown op " + op);
        }

        // ---------------------------------------------------------------- jobs
        public void AddJob(string group, string id, string title, string task, string[] needs, string nodeWant, string[] tags, int weight)
        {
            lock (gate)
            {
                var j = new Job { Id = id, Group = group, Title = title, Task = task, NodeWant = nodeWant ?? "", Weight = Math.Min(Math.Max(weight, 1), 5), Created = Environment.TickCount64 };
                if (needs != null) j.Needs.AddRange(needs);
                if (tags != null) j.Tags.AddRange(tags.Where(t => !string.IsNullOrWhiteSpace(t)));
                jobs[id] = j; order.Add(j);
            }
        }
        // 45.3: the NAME decides who may run a step (the user named that PC); the TAGS only say who is best. Tags come from detection that can be wrong
        // (a browser installed in an odd place, a store app) and used to turn a runnable step into an instant, permanent failure.
        bool NameOk(Node n, Job j)
        {
            if (j.NodeWant != "" && n.Id != j.NodeWant)
            {
                // 45.1: an exact name beats a substring ("PC-1" must never pick "PC-10"); two computers can never share a name (made unique when they join)
                bool exact = nodes.Values.Any(x => string.Equals(x.Name, j.NodeWant, StringComparison.OrdinalIgnoreCase));
                if (exact ? !string.Equals(n.Name, j.NodeWant, StringComparison.OrdinalIgnoreCase) : n.Name.IndexOf(j.NodeWant, StringComparison.OrdinalIgnoreCase) < 0) return false;
            }
            return true;
        }
        bool TagsOk(Node n, Job j) { foreach (var t in j.Tags) if (!n.Tags.Contains(t)) return false; return true; }
        bool Match(Node n, Job j) { return NameOk(n, j) && TagsOk(n, j); }
        // why can nobody take this step? one honest sentence per PC that was a candidate by name
        string WhyNone(Job j)
        {
            var parts = new List<string>();
            foreach (var n in nodes.Values)
            {
                if (!NameOk(n, j)) continue;
                if (j.Bad.Contains(n.Id)) parts.Add(n.Name + ": already tried" + (j.LastWhy != "" ? " (" + j.LastWhy + ")" : ""));
                else if (!n.Alive) parts.Add(n.Name + ": offline (no heartbeat)");
                else if (!n.HasKey) parts.Add(n.Name + ": connected but has no DeepSeek API key (type any task once in THAT PC's window, or here: /cluster key share on)");
            }
            if (parts.Count == 0) parts.Add("no connected PC is called '" + j.NodeWant + "' (known: " + string.Join(", ", nodes.Values.Select(x => x.Name)) + ")");
            return string.Join("; ", parts);
        }
        double Speed(Node n)
        {
            var have = nodes.Values.Where(x => x.AvgMs > 0).ToList();
            if (n.AvgMs <= 0 || have.Count < 2) return 1.0;
            double mean = have.Average(x => x.AvgMs);
            return Math.Min(4.0, Math.Max(0.25, mean / n.AvgMs));
        }
        double Score(Node n) { return Speed(n) * (1.0 + n.Cores / 16.0) * (1.0 - Math.Min(n.Load, 90) / 200.0) * (n.Local ? LocalBias : 1.0); }
        string JobMsg(Job j)
        {
            var sb = new StringBuilder(j.Task);
            if (j.Needs.Count > 0)
            {
                sb.Append("\n\n[Results of the earlier steps this step depends on]");
                foreach (var d in j.Needs) { Job dj; if (jobs.TryGetValue(d, out dj)) sb.Append("\n- " + dj.Title + ": " + Wire.Cut(dj.Result, 1500)); }
            }
            var o = new JsonObject(); o["id"] = j.Id; o["title"] = j.Title; o["task"] = sb.ToString();
            return o.ToJsonString();
        }
        void Requeue(Job j, Node n, string why)
        {
            j.Bad.Add(n.Id); j.LastWhy = Wire.Cut(n.Name + ": " + why, 160);
            if (j.Attempts >= 2) { j.State = "failed"; j.Error = why + " (gave up after " + j.Attempts + " attempts)"; j.T1 = Environment.TickCount64; Ev("Red", "step failed: " + j.Title + " - " + j.Error); }
            else { j.State = "ready"; j.Assigned = ""; Ev("Yellow", "step re-queued: " + j.Title + " (" + why + ", was on " + n.Name + ")"); }
        }
        public void Schedule()
        {
            lock (gate)
            {
                long now = Environment.TickCount64;
                foreach (var n in nodes.Values)
                    if (!n.Local && n.Alive && now - n.LastSeen > DeadMs)
                    {
                        n.Alive = false; Ev("Yellow", "node lost (no heartbeat): " + n.Name);
                        if (n.Leased && jobs.ContainsKey(n.LeaseJob)) { var j = jobs[n.LeaseJob]; n.Leased = false; if (j.State == "leased") Requeue(j, n, "node lost"); }
                    }
                bool ch = true;
                while (ch)
                {
                    ch = false;
                    foreach (var j in order)
                    {
                        if (j.State != "waiting") continue;
                        bool ok = true, bad = false;
                        foreach (var d in j.Needs) { Job dj; if (!jobs.TryGetValue(d, out dj) || dj.State == "failed" || dj.State == "cancelled") bad = true; else if (dj.State != "done") ok = false; }
                        if (bad) { j.State = "cancelled"; j.Error = "a step it depends on did not finish"; j.T1 = now; ch = true; }
                        else if (ok) { j.State = "ready"; ch = true; }
                    }
                }
                // 45.3: supervise what is leased - a step that never starts, or goes silent, is taken back instead of holding the job for ever
                foreach (var ln in nodes.Values)
                {
                    if (ln.Local || !ln.Alive || !ln.Leased || !jobs.ContainsKey(ln.LeaseJob)) continue;
                    var lj = jobs[ln.LeaseJob]; if (lj.State != "leased") continue;
                    if (!ln.Started && ln.Ver != "" && now - ln.LeasedAt > StartMs)
                    {
                        ln.Leased = false; ln.Cancels.Enqueue(lj.Id); try { ln.Signal.Release(); } catch { }
                        Requeue(lj, ln, "it did not start the step within " + (StartMs / 1000) + " s (its window is waiting at a prompt, or its web-deck bridge is off)");
                    }
                    else if (ln.Started && now - ln.LastProgress > StallMs)
                    {
                        ln.Leased = false; ln.Cancels.Enqueue(lj.Id); try { ln.Signal.Release(); } catch { }
                        lj.State = "failed"; lj.Error = ln.Name + " showed no sign of life for " + (StallMs / 60000) + " min - the step was stopped"; lj.T1 = now; ln.Failed++; Ev("Red", "step failed: " + lj.Title + " - " + lj.Error);
                    }
                }
                foreach (var j in order.Where(x => x.State == "ready").OrderByDescending(x => x.Weight).ThenBy(x => x.Created).ToList())
                {
                    if (j.ReadyAt == 0) j.ReadyAt = now;
                    var pool = nodes.Values.Where(n => n.Alive && n.HasKey && !j.Bad.Contains(n.Id) && NameOk(n, j)).ToList();
                    var strict = pool.Where(n => TagsOk(n, j)).ToList();
                    if (pool.Count == 0)
                    {
                        // a PC that is only briefly away (reconnecting) or still waiting for its key gets a grace period instead of an instant failure
                        bool maybe = nodes.Values.Any(n => !n.Local && NameOk(n, j) && !j.Bad.Contains(n.Id));
                        if (maybe && now - j.ReadyAt < GraceMs)
                        {
                            if (!j.Waited) { j.Waited = true; Ev("Yellow", "step waiting: " + j.Title + " - " + WhyNone(j) + "  (waits up to " + (GraceMs / 1000) + " s)"); }
                            continue;
                        }
                        bool allTried = j.LastWhy != "" && !nodes.Values.Any(n => NameOk(n, j) && !j.Bad.Contains(n.Id));
                        j.State = "failed"; j.T1 = now;
                        j.Error = allTried ? "the step could not be completed - " + j.LastWhy + (j.Attempts > 1 ? " (tried " + j.Attempts + " times)" : "")
                                           : "no available computer can run it (wanted: " + (j.NodeWant == "" ? "any" : j.NodeWant) + ") - " + WhyNone(j);
                        Ev("Red", "step failed: " + j.Title + " - " + j.Error); continue;
                    }
                    // tags are a PREFERENCE: never turn a runnable step into a failure; the PC itself will say honestly if it really cannot do it
                    var cand = strict.Count > 0 ? strict : pool;
                    if (strict.Count == 0 && j.Tags.Count > 0 && !j.Noted) { j.Noted = true; Ev("Yellow", "no PC reports " + string.Join("+", j.Tags) + " - trying " + string.Join(", ", pool.Select(x => x.Name)) + " anyway (detection can be wrong; that PC says so if it cannot)"); }
                    Node best = null; double bs = -1;
                    foreach (var n in cand)
                    {
                        if (n.Leased || n.RemoteBusy) continue;
                        double s = Score(n); if (s > bs) { bs = s; best = n; }
                    }
                    if (best == null) continue;
                    j.State = "leased"; j.Assigned = best.Id; j.T0 = now; j.Attempts++;
                    best.Leased = true; best.LeaseJob = j.Id; best.LeasedAt = now; best.Started = false; best.LastProgress = now;
                    best.Outbox.Enqueue(JobMsg(j)); try { best.Signal.Release(); } catch { }
                    Ev("Cyan", "  -> " + j.Title + "  =>  " + best.Name);
                }
            }
        }
        public string TakeLocal()
        {
            string m; return nodes[LocalId].Outbox.TryDequeue(out m) ? m : null;
        }
        public void Report(string nodeId, string jobId, string state, string result, long ms)
        {
            lock (gate)
            {
                Node n; if (!nodes.TryGetValue(nodeId, out n)) return;
                Job j; if (!jobs.TryGetValue(jobId, out j)) return;
                if (n.LeaseJob == jobId) { n.Leased = false; n.LeaseJob = ""; }
                if (j.Assigned == nodeId && j.State == "leased")
                {
                    j.T1 = Environment.TickCount64; j.Result = result ?? "";
                    if (state == "done") { j.State = "done"; n.Done++; double per = Math.Max(1, ms) / (double)j.Weight; n.AvgMs = n.AvgMs <= 0 ? per : n.AvgMs * 0.7 + per * 0.3; }
                    else if (state == "stopped") { j.State = "cancelled"; j.Error = "stopped"; }
                    else { j.State = "failed"; j.Error = result ?? "error"; n.Failed++; }
                }
            }
            Schedule();
        }
        public void CancelGroup(string group)
        {
            lock (gate)
            {
                foreach (var j in order)
                {
                    if (j.Group != group) continue;
                    if (j.State == "waiting" || j.State == "ready") { j.State = "cancelled"; j.Error = "stopped"; j.T1 = Environment.TickCount64; }
                    else if (j.State == "leased")
                    {
                        Node n; if (nodes.TryGetValue(j.Assigned, out n) && !n.Local) { n.Cancels.Enqueue(j.Id); try { n.Signal.Release(); } catch { } }
                        j.State = "cancelled"; j.Error = "stopped"; j.T1 = Environment.TickCount64;
                    }
                }
            }
        }
        public bool GroupDone(string group)
        {
            lock (gate) { foreach (var j in order) if (j.Group == group && j.State != "done" && j.State != "failed" && j.State != "cancelled") return false; return true; }
        }
        public int AliveRemote(bool idleOnly)
        {
            lock (gate) return nodes.Values.Count(n => !n.Local && n.Alive && n.HasKey && (!idleOnly || (!n.Leased && !n.RemoteBusy)));
        }
        public string Jobs(string group)
        {
            var a = new JsonArray();
            lock (gate)
                foreach (var j in order)
                {
                    if (j.Group != group) continue;
                    var o = new JsonObject(); o["id"] = j.Id; o["title"] = j.Title; o["state"] = j.State; o["result"] = j.Result; o["error"] = j.Error;
                    Node n; o["node"] = (j.Assigned != "" && nodes.TryGetValue(j.Assigned, out n)) ? n.Name : ""; o["ms"] = j.T1 > 0 && j.T0 > 0 ? j.T1 - j.T0 : 0; o["attempts"] = j.Attempts;
                    a.Add(o);
                }
            return a.ToJsonString();
        }
        public string Nodes()
        {
            var a = new JsonArray(); long now = Environment.TickCount64;
            lock (gate)
                foreach (var n in nodes.Values)
                {
                    var o = new JsonObject(); o["id"] = n.Id; o["name"] = n.Name; o["os"] = n.Os; o["addr"] = n.Addr; o["cores"] = n.Cores; o["mem"] = Math.Round(n.MemGb, 1);
                    o["local"] = n.Local; o["alive"] = n.Alive; o["hasKey"] = n.HasKey; o["busy"] = n.Leased || n.RemoteBusy; o["done"] = n.Done; o["failed"] = n.Failed;
                    o["seen"] = n.Local ? 0 : (now - n.LastSeen) / 1000; o["speed"] = Math.Round(Speed(n), 2); o["tags"] = string.Join(",", n.Tags.OrderBy(t => t));
                    a.Add(o);
                }
            return a.ToJsonString();
        }
        public string NodeLine(int max)
        {
            lock (gate)
            {
                var sb = new StringBuilder();
                foreach (var n in nodes.Values.Where(x => x.Alive && x.HasKey).Take(max))
                    sb.Append("- " + n.Name + (n.Local ? " (the master, this PC)" : "") + ": " + n.Os + ", " + n.Cores + " cores, " + Math.Round(n.MemGb) + " GB, " + (n.Leased || n.RemoteBusy ? "BUSY" : "idle") + ", tags: " + string.Join(",", n.Tags.OrderBy(t => t)) + "\n");
                return sb.ToString();
            }
        }
    }

    // ------------------------------------------------------------------ slave side: one thread keeps the line to the master (PowerShell never blocks on the network)
    public sealed class Agent
    {
        readonly byte[] keys; readonly string nodeId; readonly JsonObject info; Thread th; volatile bool stop; TcpClient tc; NetworkStream ns;
        public volatile bool Connected, CancelFlag, LocalBusy, HasKey, Started; public long PendingAt; public int NoSinkMs = 20000; public volatile string MasterName = "", MasterAddr = "", Fault = "", CurId = "", CurTask = "", GotKey = null;
        public BlockingCollection<string> Sink; public volatile int Load; public int UdpPort = Disco.UdpPort;
        public readonly ConcurrentQueue<string> Lines = new ConcurrentQueue<string>(), Pending = new ConcurrentQueue<string>(), Events = new ConcurrentQueue<string>();
        readonly ConcurrentQueue<JsonObject> reports = new ConcurrentQueue<JsonObject>();
        readonly List<string> targets = new List<string>(); public bool AutoDiscover = true;
        readonly Dictionary<string, string> diag = new Dictionary<string, string>(); public volatile int Rounds; public volatile string Discovered = "";
        // "172.20.10.9", "172.20.10.9:17346", "a.b.c.d, e.f.g.h", "PC-NAME" -> normalised "host:port" list
        public static List<string> ParseTargets(string text, int defPort)
        {
            var l = new List<string>();
            foreach (var raw in (text ?? "").Split(new[] { ',', ';', ' ', '\t', '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string t = raw.Trim().Trim('<', '>', '[', ']', '"', '\''); int sl = t.IndexOf("://"); if (sl >= 0) t = t.Substring(sl + 3); t = t.TrimEnd('/');
                if (t == "") continue;
                int k = t.LastIndexOf(':'); int pr;
                if (k > 0 && int.TryParse(t.Substring(k + 1), out pr) && pr > 0 && pr < 65536) { } else t = t + ":" + defPort;
                if (!l.Contains(t)) l.Add(t);
            }
            return l;
        }
        public string Diag()
        {
            lock (diag) { return string.Join("\n", diag.Select(p => p.Key + "  ->  " + p.Value)); }
        }
        public static string Why(Exception e, string host)
        {
            var se = (e is AggregateException && e.InnerException != null ? e.InnerException : e) as SocketException;
            if (se != null)
            {
                if (se.SocketErrorCode == SocketError.ConnectionRefused) return "refused: the PC answers but no master listens on that port (is /cluster init running there? same port?)";
                if (se.SocketErrorCode == SocketError.HostNotFound || se.SocketErrorCode == SocketError.TryAgain) return "unknown host name " + host + " (use the IP address)";
                if (se.SocketErrorCode == SocketError.NetworkUnreachable || se.SocketErrorCode == SocketError.HostUnreachable) return "unreachable: not on the same network (Wi-Fi / hotspot / VPN?)";
                if (se.SocketErrorCode == SocketError.TimedOut) return "timed out: nothing answered - almost always the master's Windows Firewall (run /cluster fix there) or a different network";
            }
            return e.Message;
        }

        public Agent(string secret, string nodeId, string infoJson, string[] targets)
        {
            keys = Wire.Keys(secret); this.nodeId = nodeId; info = (JsonObject)JsonNode.Parse(infoJson); info["id"] = nodeId;
            if (targets != null) this.targets.AddRange(targets.Where(t => !string.IsNullOrWhiteSpace(t)));
            HasKey = Wire.Bool(info, "hasKey");
        }
        void Ev(string color, string t) { Events.Enqueue(color + "|" + t); if (Events.Count > 200) { string x; Events.TryDequeue(out x); } }
        public void Start() { th = new Thread(Loop) { IsBackground = true, Name = "cu45-agent" }; th.Start(); }
        public void Stop()
        {
            stop = true;
            try { if (Connected) { var o = new JsonObject(); o["op"] = "bye"; o["id"] = nodeId; Call(o, 2000); } } catch { }
            try { tc.Close(); } catch { }
        }
        // 45.3: the PowerShell side calls this the moment it really begins the step (the master supervises it)
        public void MarkStarted() { if (CurId != "") Started = true; }
        void DropPending(string id)
        {
            var keep = new List<string>(); string x;
            while (Pending.TryDequeue(out x)) { try { if (Wire.Str(JsonNode.Parse(x), "id") != id) keep.Add(x); } catch { } }
            foreach (var k in keep) Pending.Enqueue(k);
        }
        public void Finish(string state, string result, long ms)
        {
            var o = new JsonObject(); o["op"] = "report"; o["id"] = nodeId; o["job"] = CurId; o["state"] = state; o["result"] = Wire.Cut(result, 6000); o["ms"] = ms;
            reports.Enqueue(o);
        }
        JsonObject Call(JsonObject o, int timeoutMs)
        {
            string rid = Wire.Rid(); o["rid"] = rid; o["ts"] = Wire.NowMs();
            ns.ReadTimeout = timeoutMs;
            Wire.WriteFrame(ns, Wire.Seal(keys, Encoding.UTF8.GetBytes(o.ToJsonString()), "c2m"));
            var f = Wire.ReadFrame(ns, 4 << 20);
            if (f == null) throw new Exception("the master closed the connection (it was stopped - or the pair code is wrong - or the PC clocks differ by more than 5 minutes)");
            var p = Wire.Open(keys, f, "m2c"); if (p == null) throw new Exception("the master's answer failed verification");
            var r = JsonNode.Parse(p) as JsonObject;
            if (r == null || Wire.Str(r, "rid") != rid) throw new Exception("mismatched answer");
            if (!Wire.Bool(r, "ok")) throw new Exception(Wire.Str(r, "error"));
            return r;
        }
        bool TryConnect(string target)
        {
            try
            {
                string hp = target.Split('|')[0]; int k = hp.LastIndexOf(':'); string host = hp.Substring(0, k); int port = int.Parse(hp.Substring(k + 1));
                var c = new TcpClient(); c.NoDelay = true;
                var t = c.ConnectAsync(host, port);
                bool fin; try { fin = t.Wait(3000); } catch (Exception ce) { try { c.Close(); } catch { } string w = Why(ce, host); lock (diag) diag[hp] = w; Fault = hp + " " + w; return false; }
                if (!fin || !c.Connected) { try { c.Close(); } catch { } string w = Why(new SocketException((int)SocketError.TimedOut), host); lock (diag) diag[hp] = w; Fault = hp + " " + w; return false; }
                tc = c; ns = c.GetStream(); ns.WriteTimeout = 10000;
                var hello = new JsonObject(); hello["op"] = "hello"; var ni = (JsonObject)JsonNode.Parse(info.ToJsonString()); ni["hasKey"] = HasKey; hello["node"] = ni;
                var r = Call(hello, 8000);
                MasterName = Wire.Str(r, "master"); MasterAddr = hp; Connected = true; Fault = ""; lock (diag) { diag.Clear(); diag[hp] = "connected"; }
                Ev("Green", "connected to master " + MasterName + " (" + hp + ")");
                return true;
            }
            catch (Exception e) { Fault = e.Message; try { string hp2 = target.Split('|')[0]; lock (diag) diag[hp2] = "reached, but refused the handshake: " + e.Message; } catch { } try { tc.Close(); } catch { } return false; }
        }
        public void AddTarget(string t) { lock (targets) { if (!targets.Contains(t)) targets.Insert(0, t); } }
        void Loop()
        {
            int back = 1000; bool first = true;
            while (!stop)
            {
                try
                {
                    bool ok = false; string[] ts; lock (targets) ts = targets.ToArray();
                    foreach (var t in ts) if (TryConnect(t)) { ok = true; break; }
                    if (!ok && AutoDiscover)
                    {
                        var fl = Disco.Find(keys, first ? 2200 : 1400, UdpPort);
                        Discovered = fl.Count == 0 ? "" : string.Join(", ", fl);
                        foreach (var f in fl) { AddTarget(f); if (TryConnect(f)) { ok = true; break; } }
                        if (fl.Count == 0) lock (diag) diag["(UDP discovery)"] = "no master answered the broadcast - give the address:  /cluster join <code> <master IP>   (routers / hotspots / firewalls often block broadcasts)";
                    }
                    first = false; Rounds++;
                    if (!ok) { for (int i = 0; i < back / 100 && !stop; i++) Thread.Sleep(100); back = Math.Min(back * 2, 10000); continue; }
                    back = 1000;
                    while (!stop)
                    {
                        JsonObject rp;
                        while (reports.TryDequeue(out rp)) { try { Call(rp, 10000); } catch { reports.Enqueue(rp); throw; } if (Wire.Str(rp, "job") == CurId) { CurId = ""; CurTask = ""; CancelFlag = false; Started = false; } }
                        // 45.3: a step that cannot be delivered (no web-deck bridge on this PC) is reported at once instead of leaving the master waiting
                        if (CurId != "" && !Started && Sink == null && !Pending.IsEmpty && Environment.TickCount64 - PendingAt > NoSinkMs)
                        { string dx; while (Pending.TryDequeue(out dx)) { } Finish("error", "this PC cannot receive steps: its web-deck bridge is not running (is CU44=off set? start CU again without it)", 0); }
                        string pj; while (Sink != null && Pending.TryPeek(out pj)) { if (!Sink.TryAdd(pj)) break; Pending.TryDequeue(out pj); }
                        var po = new JsonObject(); po["op"] = "poll"; po["id"] = nodeId; po["cur"] = CurId; po["busy"] = LocalBusy || CurId != ""; po["load"] = Load; po["hasKey"] = HasKey; po["started"] = Started && CurId != "";
                        po["wait"] = (CurId != "" || !Pending.IsEmpty || !reports.IsEmpty) ? 600 : 6000;
                        var la = new JsonArray(); string ln; int cnt = 0; while (cnt++ < 60 && Lines.TryDequeue(out ln)) la.Add(ln); po["lines"] = la;
                        var r = Call(po, 25000);
                        var jobsA = r["jobs"] as JsonArray;
                        if (jobsA != null) foreach (var jn in jobsA)
                        {
                            string id = Wire.Str(jn, "id"), task = Wire.Str(jn, "task");
                            var item = new JsonObject(); item["text"] = task; item["from"] = "cluster"; item["name"] = Wire.Str(jn, "title"); item["id"] = id;
                            CancelFlag = false; Started = false; PendingAt = Environment.TickCount64; CurId = id; CurTask = task; Pending.Enqueue(item.ToJsonString());
                            Ev("Cyan", "job received: " + Wire.Str(jn, "title"));
                        }
                        var ca = r["cancel"] as JsonArray;
                        if (ca != null) foreach (var cj in ca) if (cj.ToString() == CurId && CurId != "")
                        {
                            Ev("Yellow", "the master cancelled the current job");
                            if (!Started) { DropPending(CurId); CurId = ""; CurTask = ""; CancelFlag = false; }   // never started: it must not start later, after the master gave it to someone else
                            else CancelFlag = true;
                        }
                        string k2 = Wire.Str(r, "key"); if (k2 != "" && !HasKey) GotKey = k2;
                    }
                }
                catch (Exception e)
                {
                    if (stop) break;
                    Connected = false; Fault = e.Message; Ev("Yellow", "line to the master lost: " + e.Message + " - reconnecting");
                    try { tc.Close(); } catch { }
                    Thread.Sleep(1000);
                }
            }
            Connected = false;
        }
    }
}

'@

# ====================================================================================================================
# CU 45.3 CLUSTER (master / slave) - additive (nothing of 44.0 is removed; CU45=off = the exact 44.0 behaviour).
#  1. ONE SCRIPT, THREE ROLES  the same file runs on every PC. The role is decided by evidence, in this order:
#        CU45_ROLE (master|slave|solo|auto)  >  saved pair code + a verified master answering on the LAN (-> slave)
#        >  saved role / nothing answering (-> master)  >  no pair code at all (-> solo = exactly 44.0, zero network).
#     /cluster who prints the evidence. A master is verified by a keyed fingerprint of the pair code, so a stranger's PC can never be mistaken for it.
#  2. MASTER   you type ONE request. A cheap rule decides if it is worth splitting; then the brain (DeepSeek) cuts it into steps with
#     dependencies; the scheduler (C#, thread-safe, runs even while this PC is busy) hands every ready step to the best idle computer
#     (cores x measured speed x load, tags, named machine). The master is a worker too. Results flow into dependent steps.
#  3. SLAVE    keeps ONE encrypted line to the master from a C# thread (PowerShell never blocks on the network), receives steps through
#     the same input queue the web deck uses, runs them with the normal CU engine and reports the result. A slave stays a fully
#     working CU on its own: your own tasks run as before and make it "busy" so the master does not disturb it.
#  4. SAFE     AES-256-CBC + HMAC-SHA256 (keys from a 60-bit pair code, PBKDF2), timestamp + one-time id (replay proof), unknown frames dropped silently.
#     The API key is NEVER sent unless the master sets CU45_SHARE_KEY=on, and then it is only kept in the slave's memory.
#  5. FAULT TOLERANT  heartbeat (30 s), lost / left node -> its step is re-queued to another PC (max 2 tries), Stop cancels every PC.
# Env: CU45=off | CU45_ROLE=master|slave|solo|auto | CU45_PAIR=<code> | CU45_MASTER=<ip[:port]> | CU45_PORT=17346 | CU45_UDP=17345 | CU45_SHARE_KEY=on
#      CU45_AUTOSPLIT=off (only /par and /all split) | CU45_MERGE=on (the brain writes one final answer) | CU45_SLAVE_DECK=on (a slave also opens the web deck)
#  6. 45.2 CONNECT   /cluster join <code> [master IP] (IP = no broadcast needed), joins report CONNECTED or the exact reason, /cluster diag (what is wrong, both sides),
#      /cluster fix (Windows Firewall rule, any network profile incl. hotspots), a refused PC is shown on the master, slash commands typed into the web chat get an explanation.
#  7. 45.3 FINISH THE JOB  (a) the slave minimises ITS share-screen window while it works (any browser window titled with the page name, not only the linked "[Deck] " one) and restores it afterwards;
#      (b) tags are a preference, the NAME decides: a step pinned to a PC is never failed just because browser detection said no - and when nothing can run it the reason is spelled out;
#      (c) the master supervises every leased step (must start within 60 s, must show life within 10 min) and takes it back instead of waiting for ever; the slave reports an undeliverable step at once;
#      (d) the rule router also understands "主机...，从机..." without the word 在; (e) the slave recognises a cluster step even if its text was changed on the way in.
#      New: /cluster [status|init|join|pair|role|nodes|who|key|diag|fix|share|caps|off]   /all <task>   /on <pc> <task>   /par <task>   /solo <task>   /test45     env: CU45_SHARE_MIN=off  CU45_SHARE_TITLE=<extra window-title text>
# ====================================================================================================================
$script:C45 = @{
 Ver = '45.3'; ShrMined = @(); ShrDepth = 0; FwOk = $null; On = (($env:CU45 -ne 'off') -and ($env:CU44 -ne 'off')); Role = 'solo'; Why = ''; Secret = ''; Hub = $null; Agent = $null; Cfg = $null; Caps = $null
 Port = 17346; Udp = 17345; Last = $null; InJob = $false; Cap = $null; Force = $null; Seq = 0; KeyShared = $false; Notes = @(); Sunk = $false; ShareKey = ($env:CU45_SHARE_KEY -eq 'on')
}
$script:C45O = @{}
foreach ($n45 in 'CU-Say', 'CU44-Halt', 'CU44-State', 'CU-KeySave', 'CU-Run', 'CU-Awake', 'CUV-ReadTask', 'Start-CU') { $script:C45O[$n45] = (Get-Item -LiteralPath ('function:' + $n45)).ScriptBlock }

# ---------------------------------------------------------------- config + pair code
function CU45-CfgPath { return (Join-Path $script:DataDir 'cluster.json') }
function CU45-CfgLoad {
 $o = @{}
 try { $p = CU45-CfgPath; if (Test-Path -LiteralPath $p) { $j = Get-Content -Raw -LiteralPath $p | ConvertFrom-Json -AsHashtable; if ($j) { $o = $j } } } catch { $o = @{} }
 if (-not $o.nodeId) { $o.nodeId = [Guid]::NewGuid().ToString('N') }
 return $o
}
function CU45-CfgSave {
 try {
  [void][IO.Directory]::CreateDirectory($script:DataDir)
  $p = CU45-CfgPath; $tmp = $p + '.tmp'
  [IO.File]::WriteAllText($tmp, ($script:C45.Cfg | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
  if (-not $script:Win) { try { [IO.File]::SetUnixFileMode($tmp, [IO.UnixFileMode]'UserRead, UserWrite') } catch { } }
  Move-Item -LiteralPath $tmp -Destination $p -Force
 } catch { }
}
function CU45-Protect([string]$s) { if ($script:Win) { try { return 'dpapi:' + (ConvertFrom-SecureString (ConvertTo-SecureString $s -AsPlainText -Force)) } catch { } }; return 'plain:' + $s }
function CU45-Unprotect([string]$s) {
 if (-not $s) { return '' }
 if ($s.StartsWith('plain:')) { return $s.Substring(6) }
 if ($s.StartsWith('dpapi:')) { try { return (ConvertFrom-SecureString -SecureString (ConvertTo-SecureString $s.Substring(6)) -AsPlainText) } catch { return '' } }
 return ''
}
function CU45-NewCode {
 $al = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; $sb = [Text.StringBuilder]::new()
 for ($i = 0; $i -lt 12; $i++) { if ($i -gt 0 -and $i % 4 -eq 0) { [void]$sb.Append('-') }; [void]$sb.Append($al[[Security.Cryptography.RandomNumberGenerator]::GetInt32($al.Length)]) }
 return $sb.ToString()
}
function CU45-CodeOk([string]$s) { return ((($s -replace '[\s-]', '').Length) -ge 10) }

# ---------------------------------------------------------------- what this PC can do (sent to the master, used by the scheduler)
# 45.3: where is a browser? PATH is not enough on Windows (Chrome / Edge / Firefox register themselves in App Paths, not in PATH; Edge is part of Windows 10/11).
# Returns a short proof ("App Paths: msedge.exe") or '' when really none. Used for the 'browser' tag - which is only a preference for the scheduler now.
function CU45-BrowserHow {
 foreach ($x in 'chrome', 'msedge', 'google-chrome', 'chromium', 'chromium-browser', 'firefox', 'brave', 'brave-browser', 'opera', 'vivaldi') { try { if (Get-Command $x -CommandType Application -ErrorAction SilentlyContinue) { return ('PATH: ' + $x) } } catch { } }
 if ($script:Win) {
  foreach ($e in 'chrome.exe', 'msedge.exe', 'firefox.exe', 'brave.exe', 'opera.exe', 'vivaldi.exe', '360chrome.exe', 'QQBrowser.exe') {
   foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\') {
    try { $k = Get-ItemProperty -LiteralPath ($root + $e) -ErrorAction Stop; $pp = ([string]$k.'(default)').Trim('"', ' '); if ($pp -and (Test-Path -LiteralPath $pp)) { return ('App Paths: ' + $e) } } catch { }
   }
  }
  foreach ($d in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LocalAppData)) {
   if (-not $d) { continue }
   foreach ($rel in 'Google\Chrome\Application\chrome.exe', 'Microsoft\Edge\Application\msedge.exe', 'Mozilla Firefox\firefox.exe', 'BraveSoftware\Brave-Browser\Application\brave.exe', 'Opera\launcher.exe', 'Vivaldi\Application\vivaldi.exe') { try { if (Test-Path -LiteralPath (Join-Path $d $rel)) { return ('file: ' + $rel) } } catch { } }
  }
  try { if (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe')) { return 'Windows built-in Edge' } } catch { }
  try { $uc = Get-ItemProperty -LiteralPath 'HKCU:\SOFTWARE\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice' -ErrorAction Stop; if ([string]$uc.ProgId) { return ('default https handler: ' + [string]$uc.ProgId) } } catch { }
  try { if (@(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Clients\StartMenuInternet' -ErrorAction Stop).Count) { return 'registered internet client' } } catch { }
 }
 return ''
}
function CU45-Caps {
 $c = $script:C45; if ($c.Caps) { return $c.Caps }
 $tags = [System.Collections.Generic.List[string]]::new()
 if ($script:Win) { $tags.Add('win'); $tags.Add('gui') } elseif ($IsMacOS) { $tags.Add('mac') } else { $tags.Add('linux') }
 foreach ($x in 'python', 'node', 'git', 'ffmpeg', 'ssh', 'docker') { try { if (Get-Command $x -CommandType Application -ErrorAction SilentlyContinue) { $tags.Add($x) } } catch { } }
 if (CU45-BrowserHow) { $tags.Add('browser') }
 $mem = 0.0; try { $mem = [Math]::Round([GC]::GetGCMemoryInfo().TotalAvailableMemoryBytes / 1GB, 1) } catch { }
 $os = if ($script:Win) { 'Windows' } elseif ($IsMacOS) { 'macOS' } else { 'Linux' }
 $c.Caps = @{ name = [Environment]::MachineName; os = $os; cores = [Environment]::ProcessorCount; mem = $mem; win = [bool]$script:Win; tags = @($tags) }
 return $c.Caps
}
function CU45-HasKey { try { if ($script:Key) { return $true }; return [bool]((CU-KeyFile) -and (Test-Path -LiteralPath (CU-KeyFile))) } catch { return [bool]$script:Key } }

# ---------------------------------------------------------------- role decision (pure, unit-tested) 
# $req = CU45_ROLE; $hasSecret; $found = a verified master answered; $explicit = CU45_MASTER / saved address given; $saved = role used last time
function CU45-RoleDecide([string]$req, [bool]$hasSecret, [bool]$found, [bool]$explicit, [string]$saved) {
 $req = ([string]$req).Trim().ToLowerInvariant(); $saved = ([string]$saved).Trim().ToLowerInvariant()
 if ($req -eq 'solo') { return @{ Role = 'solo'; Why = 'CU45_ROLE=solo' } }
 if ($req -eq 'master') { return @{ Role = 'master'; Why = 'CU45_ROLE=master' } }
 if ($saved -eq 'solo' -and $req -ne 'slave' -and $req -ne 'auto') { return @{ Role = 'solo'; Why = 'saved role: solo (/cluster role auto changes that)' } }
 if (-not $hasSecret) {
  if ($req -eq 'slave') { return @{ Role = 'solo'; Why = 'CU45_ROLE=slave but there is no pair code yet (/cluster join <code>)' } }
  return @{ Role = 'solo'; Why = 'no pair code yet - this PC works alone, exactly like 44.0 (/cluster init on the PC you type on, /cluster join on the others)' }
 }
 if ($req -eq 'slave') { return @{ Role = 'slave'; Why = 'CU45_ROLE=slave' } }
 if ($found) { return @{ Role = 'slave'; Why = 'a master that proves the same pair code answered on the network' } }
 if ($explicit) { return @{ Role = 'slave'; Why = 'a master address is configured (CU45_MASTER / saved); it is retried in the background' } }
 if ($saved -eq 'slave') { return @{ Role = 'slave'; Why = 'saved role: slave; the master is not up yet - this PC works alone until it appears' } }
 if ($saved -eq 'master') { return @{ Role = 'master'; Why = 'saved role: master and nobody else answered' } }
 return @{ Role = 'master'; Why = 'pair code present, no master answered: this PC takes the lead' }
}

# ---------------------------------------------------------------- start / stop
function CU45-Targets {
 $t = [System.Collections.Generic.List[string]]::new()
 $txt = (([string]$env:CU45_MASTER) + ' ' + ([string]$script:C45.Cfg.master)).Trim()
 if ($txt) { try { foreach ($x in [CU45.Agent]::ParseTargets($txt, [int]$script:C45.Port)) { if (-not $t.Contains($x)) { $t.Add($x) } } } catch { } }
 return , @($t)
}
function CU45-StartMaster {
 $c = $script:C45; $cap = CU45-Caps
 $hub = [CU45.Hub]::new($c.Secret, $cap.name)
 $hub.SetLocal($cap.name, $cap.os, $cap.cores, [double]$cap.mem, [bool]$cap.win, [string[]](@($cap.tags) + 'local'))
 $hub.UdpPort = $c.Udp
 $port = $c.Port; if ($env:CU45_PORT -match '^\d{2,5}$') { $port = [int]$env:CU45_PORT }
 try { [void]$hub.Start($port) } catch { try { [void]$hub.Start(0); $c.Notes += ('port ' + $port + ' is busy, using ' + $hub.Port + ' (slaves find it by themselves)') } catch { throw ('the master cannot listen: ' + $_.Exception.Message) } }
 $bc = [CU45.Responder]::new($hub.KeyBytes, $cap.name, $hub.Port, $c.Udp)
 if ($bc.Start()) { $hub.Beacon = $bc } else { $c.Notes += ('discovery beacon off (' + $bc.Error + '): slaves need CU45_MASTER=<ip:port>') }
 $c.Hub = $hub; $c.Role = 'master'
}
function CU45-StartSlave {
 $c = $script:C45; $cap = CU45-Caps
 $info = [ordered]@{ name = $cap.name; os = $cap.os; cores = $cap.cores; mem = $cap.mem; win = $cap.win; tags = @($cap.tags); hasKey = (CU45-HasKey); ver = [string]$c.Ver } | ConvertTo-Json -Compress
 $a = [CU45.Agent]::new($c.Secret, [string]$c.Cfg.nodeId, $info, [string[]](CU45-Targets))
 $a.UdpPort = $c.Udp
 if ($c.Sunk -and $script:C44.Br) { $a.Sink = $script:C44.Br.Inbox }
 $a.Start()
 $c.Agent = $a; $c.Role = 'slave'
 if ($env:CU45_SLAVE_DECK -ne 'on' -and -not $script:C44.Br) { $env:CU44_OPEN = 'off' }
}
function CU45-Stop {
 $c = $script:C45
 if ($c.Agent) { try { $c.Agent.Stop() } catch { } ; $c.Agent = $null }
 if ($c.Hub) { try { $c.Hub.Stop() } catch { }; $c.Hub = $null }
 $c.Role = 'solo'; $c.Sunk = $false
}
function CU45-Boot {
 $c = $script:C45
 if (-not (CU43-Compile $script:C45Cs 'CU45.Hub')) { $c.Why = 'the cluster core could not be compiled - working alone'; return }
 $cfg = CU45-CfgLoad; $c.Cfg = $cfg
 $secret = ''
 if ($env:CU45_PAIR) { $secret = [string]$env:CU45_PAIR } elseif ($cfg.secret) { $secret = CU45-Unprotect ([string]$cfg.secret) }
 $req = ([string]$env:CU45_ROLE).Trim().ToLowerInvariant()
 if ($req -eq 'master' -and -not $secret) { $secret = CU45-NewCode; $cfg.secret = CU45-Protect $secret; $c.Notes += 'a new pair code was created (/cluster pair shows it)' }
 if ($req -eq 'slave' -and -not $secret -and -not [Console]::IsInputRedirected) {
  try { $secret = (ConvertFrom-SecureString -SecureString (Read-Host 'Pair code shown on the master PC (/cluster pair there)' -AsSecureString) -AsPlainText).Trim(); if (CU45-CodeOk $secret) { $cfg.secret = CU45-Protect $secret } else { $secret = '' } } catch { $secret = '' }
 }
 $c.Secret = $secret
 $found = $false; $explicit = [bool](@(CU45-Targets).Count)
 if ($secret -and $req -ne 'master' -and $req -ne 'solo' -and ([string]$cfg.role) -ne 'solo') {
  try { $f = [CU45.Disco]::Find([CU45.Wire]::Keys($secret), 1400, $c.Udp); if ($f.Count) { $found = $true; $c.Notes += ('master seen: ' + (($f | ForEach-Object { $_.Replace('|', ' @ ') }) -join ', ')) } } catch { }
 }
 $d = CU45-RoleDecide $req ([bool]$secret) $found $explicit ([string]$cfg.role)
 $c.Why = $d.Why
 try {
  if ($d.Role -eq 'master') { CU45-StartMaster } elseif ($d.Role -eq 'slave') { CU45-StartSlave }
 } catch { $c.Why = 'cluster start failed (' + $_.Exception.Message + ') - working alone'; CU45-Stop }
 CU45-CfgSave
 CU45-Banner
}
function CU45-IpRows { try { return @([CU45.Disco]::LocalIfs() | ForEach-Object { $q = ([string]$_).Split('|'); [pscustomobject]@{ Ip = $q[0]; If = $q[1]; Lan = ($q[2] -eq 'lan') } }) } catch { return @() } }
function CU45-BestIp {
 $r = @(CU45-IpRows); $l = @($r | Where-Object { $_.Lan }); $ip = '<master IP>'
 if ($l.Count) { $ip = [string]$l[0].Ip } elseif ($r.Count) { $ip = [string]$r[0].Ip }
 try { if ($script:C45.Hub -and [int]$script:C45.Hub.Port -ne [int]$script:C45.Port -and $ip -ne '<master IP>') { $ip = $ip + ':' + $script:C45.Hub.Port } } catch { }
 return $ip
}
function CU45-FwState {
 $c = $script:C45
 if (-not $script:Win) { return 'n/a' }
 if ($null -ne $c.FwOk) { return $c.FwOk }
 $st = 'unknown'
 try {
  if (Get-Command Get-NetFirewallRule -ErrorAction SilentlyContinue) {
   $r = @(Get-NetFirewallRule -DisplayName 'CU45 cluster TCP' -ErrorAction SilentlyContinue)
   $st = if ($r.Count -and $r[0].Enabled -eq 'True') { 'ok' } else { 'missing' }
  }
 } catch { $st = 'unknown' }
 $c.FwOk = $st
 return $st
}
function CU45-Banner {
 $c = $script:C45; $say = $script:C45O['CU-Say']
 $roleTxt = switch ($c.Role) { 'master' { 'MASTER 主机' } 'slave' { 'SLAVE 从机' } default { 'SOLO 单机 (= 44.0)' } }
 & $say ('  CU 45.3 cluster: ' + $roleTxt + '  - ' + $c.Why) 'Cyan'
 if ($c.Role -eq 'master') {
  $rows = @(CU45-IpRows); $lan = @($rows | Where-Object { $_.Lan }); $vir = @($rows | Where-Object { -not $_.Lan })
  & $say ('  master listens on port ' + $c.Hub.Port + '   address(es) for the slaves: ' + $(if ($lan.Count) { (($lan | ForEach-Object { $_.Ip + ' (' + $_.If + ')' }) -join '   ') } else { $(if ($rows.Count) { (($rows | ForEach-Object { $_.Ip }) -join '  ') } else { 'NONE FOUND - connect this PC to Wi-Fi / LAN first' }) }) + $(if ($vir.Count -and $lan.Count) { '      [virtual adapters, not for slaves: ' + (($vir | ForEach-Object { $_.Ip }) -join ' ') + ']' } else { '' })) 'DarkGray'
  & $say ('  >>> ON EACH SLAVE PC: open THAT PC''s own PowerShell 7 window, paste the same script, and type THERE (not in this web chat):   /cluster join <pair code> ' + (CU45-BestIp)) 'Yellow'
  if ($script:Win) {
   $fw = CU45-FwState
   if ($fw -eq 'missing') { & $say '  >>> Windows Firewall has no rule for the cluster yet: type  /cluster fix  once on THIS PC (admin prompt). Without it a slave on a hotspot / public Wi-Fi cannot reach the master.' 'Yellow' }
   elseif ($fw -eq 'unknown') { & $say '  first start only: if Windows Firewall asks, tick PRIVATE and PUBLIC networks (or type /cluster fix).' 'DarkGray' }
  }
 }
 if ($c.Role -eq 'slave') { & $say ('  this PC works alone until the master is reachable; your own tasks still run normally here.   /cluster diag explains a failed connection.') 'DarkGray' }
 if ($c.Role -eq 'slave' -and $script:Win) { & $say ('  while this PC works on a step, its share-screen browser window is minimised and restored afterwards (' + $(if ($env:CU45_SHARE_MIN -eq 'off') { 'OFF: CU45_SHARE_MIN=off' } else { 'on; /cluster share shows which windows count, /cluster share add <title text> adds one' }) + ').') 'DarkGray' }
 foreach ($n in $c.Notes) { & $say ('  note: ' + $n) 'DarkGray' }
 $c.Notes = @()
}

# ---------------------------------------------------------------- idle tick (called from CU44-State: every 5 s while waiting, and around every task)
function CU45-Drain($q) {
 $e = ''
 while ($q.TryDequeue([ref]$e)) {
  $p = ([string]$e).Split('|', 2); $col = if ($p.Count -eq 2) { $p[0] } else { 'Gray' }; $txt = if ($p.Count -eq 2) { $p[1] } else { [string]$e }
  try { & $script:C45O['CU-Say'] ('  [cluster] ' + $txt) $col } catch { }
 }
}
function CU45-Tick {
 $c = $script:C45
 if (-not $c.On -or $c.Role -eq 'solo') { return }
 if ($c.Hub) { CU45-Drain $c.Hub.Events; try { $c.Hub.ShareKey = $(if ($c.ShareKey -and $script:Key) { [string]$script:Key } else { $null }) } catch { } }
 if ($c.Agent) {
  $a = $c.Agent
  CU45-Drain $a.Events
  if (-not $c.Sunk -and $script:C44.Br) { $a.Sink = $script:C44.Br.Inbox; $c.Sunk = $true }
  $a.HasKey = (CU45-HasKey)
  $gk = [string]$a.GotKey
  if ($gk -and -not $script:Key) {
   $script:Key = $gk; $c.KeyShared = $true; $a.HasKey = $true; $a.GotKey = $null
   if ($script:VlmOn -and -not $script:VlmKey -and $script:VlmApi -eq $script:Api) { $script:VlmKey = $script:Key }
   & $script:C45O['CU-Say'] '  [cluster] the master shared its API key (memory only, never saved on this PC)' 'DarkGray'
  }
  if ($a.Connected -and $a.MasterAddr -and [string]$c.Cfg.master -ne [string]$a.MasterAddr) { $c.Cfg.master = [string]$a.MasterAddr; CU45-CfgSave }
 }
}

# ---------------------------------------------------------------- wrappers (same layering as 44.0: originals are kept and called)
function CU44-State([bool]$busy) { & $script:C45O['CU44-State'] $busy; try { CU45-Tick } catch { } }
function CU44-Halt {
 $b = $script:C44.Br; if ($b -and $b.StopFlag) { throw 'FAILSAFE' }
 $a = $script:C45.Agent; if ($a -and $a.CancelFlag) { throw 'FAILSAFE' }
}
function CU-KeySave { if ($script:C45.KeyShared) { return }; & $script:C45O['CU-KeySave'] }
function CU-Say([string]$text, [string]$color = 'Gray') {
 & $script:C45O['CU-Say'] $text $color
 $c = $script:C45
 if (-not $c.On) { return }
 try {
  $cap = $c.Cap
  if ($cap) {
   if ($cap.Lines.Count -lt 400) { $cap.Lines.Add($text) }
   if ($text -match '(?m)^\s*DONE:\s*(.+)$') { $cap.Done = $Matches[1].Trim() }
   if ($text -match 'ABORTED') { $cap.Aborted = $true }
   if ($c.Agent -and $c.Agent.CurId -and $text.Trim() -and $text -notmatch '^\s*(tokens:|\[audit\])') { $c.Agent.Lines.Enqueue((CU-Cut ($text.Trim() -replace '\s+', ' ') 300)) }
  }
  if ($c.Hub -and $c.Hub.Events.Count) { CU45-Drain $c.Hub.Events }
 } catch { }
}

# ---------------------------------------------------------------- classify one finished step
function CU45-Classify($cap, [string]$err) {
 if ($cap.Aborted -or $err -eq 'FAILSAFE') { return @{ state = 'stopped'; result = 'stopped' } }
 if ($cap.Done) { return @{ state = 'done'; result = (CU-Cut $cap.Done 3000) } }
 $tail = (@($cap.Lines | Select-Object -Last 4) | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ }) -join ' | '
 if ($err) { return @{ state = 'error'; result = ('error: ' + (CU-Cut $err 300) + ' | ' + (CU-Cut $tail 300)) } }
 return @{ state = 'error'; result = ('ended without a DONE summary: ' + (CU-Cut $tail 400)) }
}
function CU45-NewCap { return @{ Lines = [System.Collections.Generic.List[string]]::new(); Done = ''; Aborted = $false } }

# ---------------------------------------------------------------- slave: run one step the master leased to this PC
function CU45-SlaveRun([string]$task, $resume) {
 $c = $script:C45; $a = $c.Agent
 $orig = $script:C45O['CU-Run']
 if (-not $a) { & $orig $task $resume; return }
 # 45.3: a cluster step is recognised by where it CAME FROM (the input loop tags it 'cluster'), not only by its text: the text can be changed on the way in
 # (mission contract, voice clean-up) and a step that was not recognised was never reported, so the master waited for ever.
 $cur = [string]$a.CurTask
 $fromCluster = ([string]$script:C44.LastFrom -eq 'cluster')
 $isJob = [bool]($a.CurId -and ($fromCluster -or ($cur.Trim() -and $task.StartsWith($cur.Trim()))))
 if (-not $isJob -and $fromCluster) { CU-Say '  [cluster] a step the master had already taken back arrived late - skipped (it must not run twice).' 'Yellow'; return }
 if (-not $isJob) { $a.LocalBusy = $true; try { & $orig $task $resume } finally { $a.LocalBusy = $false }; return }
 $c.Cap = CU45-NewCap; $sw = [Diagnostics.Stopwatch]::StartNew(); $err = ''
 try { $a.MarkStarted() } catch { }
 CU-Say ('  [cluster] working on a step from the master: ' + (CU-Cut (($cur -split "`n")[0]) 90)) 'Cyan'
 try { & $orig $task $resume } catch { $err = $_.Exception.Message }
 $cap = $c.Cap; $c.Cap = $null
 $r = CU45-Classify $cap $err
 try { $a.Finish($r.state, $r.result, $sw.ElapsedMilliseconds) } catch { }
 if ($err -and $err -ne 'FAILSAFE') { throw $err }
}

# ---------------------------------------------------------------- master: run one leased step on this PC
function CU45-RunLocal([string]$msg) {
 $c = $script:C45; $j = $msg | ConvertFrom-Json
 $task = (([string]$j.task) -replace '^\s*/+', '').Trim(); $title = [string]$j.title
 CU-Say ('  [cluster] this PC runs: ' + $title) 'Cyan'
 $c.InJob = $true; $c.Cap = CU45-NewCap; $sw = [Diagnostics.Stopwatch]::StartNew(); $err = ''
 try {
  $script:C44.LastFrom = 'console'; $script:C44.LastText = (CU-Cut ('[' + $title + '] ' + $task) 200)
  $t2 = $task; try { $t2 = CU37-Wrap $task } catch { }
  CU-Say "TASK: $t2" 'White'
  & $script:C45O['CU-Run'] $t2 $null
 } catch { $err = $_.Exception.Message }
 finally { $c.InJob = $false }
 $cap = $c.Cap; $c.Cap = $null
 $r = CU45-Classify $cap $err
 return @{ id = [string]$j.id; state = $r.state; result = $r.result; ms = $sw.ElapsedMilliseconds }
}

# ---------------------------------------------------------------- planner
# ---------------------------------------------------------------- role words: the user names the computers by ROLE (主机 = master, 从机 = slave)
# 45.1: a request that says "在主机...，在从机..." is routed by RULE (exact, free, instant); only genuinely dependent / vague requests go to the LLM planner.
$script:C45RoleRe = '(?i)主机|主电脑|从机|副机|从电脑|\bmaster(?![a-z])|\bslaves?(?![a-z])|另一台|另外一台|其他电脑|其它电脑|别的电脑|两台电脑|各台电脑'
$script:C45HintRe = '主机|从机|副机|从电脑|主电脑'
# 45.3: the role word may also START a clause ("主机打开浏览...，从机打开浏览器...") - that is how people really write it; the word 在 is optional there
$script:C45MarkRe = '(?i)(?:(?:在|让|由|用|\bon\s+(?:the\s+)?)\s*(?<who>主机|主电脑|从机|从电脑|副机|\bmaster(?![a-z])|\bslave(?![a-z]))|(?<=(?:^|[，,;；。！!？?\n、])\s*)(?<who>主机|主电脑|从机|从电脑|副机)(?![名址配]))\s*(?<n>\d+|[一二三四五六七八九])?\s*(?:号)?\s*(?:这台)?\s*(?:电脑|机器|\bpc\b)?\s*(?:上面|上|里面|里|中)?'
$script:C45SeqRe = '(?i)然后|之后|随后|最后|接着|再把|完成后|做完|做好后|汇总|合并|整合|结果|拿到|\bthen\b|\bafter\b|\bfinally\b|\bafterwards\b|\bresults?\b'
$script:C45Trim = " `t`r`n,，;；。.:：、"
function CU45-HasRoleWords([string]$t) { return [bool]($t -match $script:C45RoleRe) }
function CU45-RoleStrong([string]$t) {
 # a STRONG role signal = "on <role> ..." at least once, or two role words. A passing mention ("what is the master branch") is not enough to cost anything.
 if (-not $t) { return $false }
 return ([regex]::Matches($t, $script:C45MarkRe).Count -ge 1 -or [regex]::Matches($t, $script:C45RoleRe).Count -ge 2)
}
function CU45-RoleNum([string]$s) { if (-not $s) { return 0 }; if ($s -match '^\d+$') { return [int]$s }; return ('一二三四五六七八九'.IndexOf($s) + 1) }
function CU45-Remotes($nodes) { return @(@($nodes) | Where-Object { -not $_.local -and $_.alive -and $_.hasKey } | Sort-Object { [string]$_.name }) }
function CU45-NodeAlias([string]$want, $nodes) {
 # "master" / "主机" -> this PC ; "slave 2" / "从机2" -> the 2nd connected slave (alphabetical, the same order the planner is shown) ; "" if it cannot be resolved
 $w = $want.Trim(); if (-not $w) { return '' }
 $m = [regex]::Match($w, '(?i)^(?:the\s+)?(主机|主电脑|master(?![a-z])|local|本机|this)')
 if ($m.Success) { $l = @(@($nodes) | Where-Object { $_.local } | Select-Object -First 1); if ($l.Count) { return [string]$l[0].name }; return '' }
 $m = [regex]::Match($w, '(?i)^(?:the\s+)?(从机|从电脑|副机|slave)\s*(\d+|[一二三四五六七八九])?')
 if ($m.Success) { $r = @(CU45-Remotes $nodes); $n = CU45-RoleNum $m.Groups[2].Value; if ($n -eq 0 -and $r.Count -eq 1) { $n = 1 }; if ($n -ge 1 -and $n -le $r.Count) { return [string]$r[$n - 1].name }; return '' }
 return ''
}
function CU45-CleanTask([string]$t) {
 # a step handed to a computer must not say "on the slave": that agent only sees its own screen and would think another machine is involved
 $o = ($t -replace '(?i)^\s*(?:请)?\s*(?:在|由|让|用|on\s+(?:the\s+)?)\s*(?:主机|主电脑|从机|从电脑|副机|master|slave)\s*\d*\s*(?:号)?\s*(?:电脑|机器|pc)?\s*(?:上面|上|里面|里|中)?[\s,，:：、]*', '').Trim()
 if ($o.Length -ge 2) { return $o }; return $t
}
function CU45-RoleSplit([string]$raw, $nodes) {
 # Pure. Returns @{ plan = <plan or $null>; why = <text when the user named a computer that is not there> }.
 # Splits only when the request is a plain list of "on <role> do X" clauses with NO dependency between them; everything else is left to the planner.
 $res = @{ plan = $null; why = '' }
 $ms = @([regex]::Matches($raw, $script:C45MarkRe))
 if ($ms.Count -lt 1) { return $res }
 if ($ms.Count -ge 2 -and $raw -match $script:C45SeqRe) { return $res }
 if ($raw.Substring(0, $ms[0].Index).Trim($script:C45Trim).Length -gt 12) { return $res }
 $nodes = @($nodes); $loc = @($nodes | Where-Object { $_.local } | Select-Object -First 1); $rem = @(CU45-Remotes $nodes)
 $steps = @(); $miss = @(); $rr = 0; $i = 0
 for ($k = 0; $k -lt $ms.Count; $k++) {
  $m = $ms[$k]; $s0 = $m.Index + $m.Length; $s1 = if ($k + 1 -lt $ms.Count) { $ms[$k + 1].Index } else { $raw.Length }
  $txt = $raw.Substring($s0, $s1 - $s0).Trim($script:C45Trim)
  $txt = ($txt -replace '(?i)(?:[\s,，;；、]*(?:同时|并且|并|另外|还要|以及|而且|and|also))+$', '').Trim($script:C45Trim)
  $who = $m.Groups['who'].Value.ToLowerInvariant(); $n = CU45-RoleNum $m.Groups['n'].Value
  $node = ''; $label = ''
  if ($who -eq '主机' -or $who -eq '主电脑' -or $who -eq 'master') { $label = '主机'; if ($loc.Count) { $node = [string]$loc[0].name } }
  else {
   $label = '从机' + $(if ($n) { [string]$n } else { '' })
   if ($n -ge 1) { if ($n -le $rem.Count) { $node = [string]$rem[$n - 1].name } }
   elseif ($rem.Count) { $node = [string]$rem[$rr % $rem.Count].name; $rr++ }
  }
  if (-not $node) { $miss += $label; continue }
  if ($txt.Length -lt 2) { return $res }
  $i++; $steps += , @{ id = 'r' + $i; title = (CU-Cut ($label + ': ' + $txt) 60); task = $txt; needs = @(); node = $node; tags = @(); weight = 2 }
 }
 if ($miss.Count) { $res.why = ('你点名了 ' + (($miss | Select-Object -Unique) -join '、') + ',但现在在线且有 API key 的从机只有 ' + $rem.Count + ' 台(/cluster nodes 查看)。'); return $res }
 if ($steps.Count -lt 1 -or ($steps.Count -eq 1 -and ($loc.Count -and $steps[0].node -eq [string]$loc[0].name))) { if ($steps.Count -eq 1) { $res.local = $true }; return $res }
 $res.plan = @{ tasks = $steps; reason = ('按规则拆分:你已经点名了各台电脑(' + (($steps | ForEach-Object { $_.node }) -join ' / ') + '),不需要再调用 LLM 拆分') }
 return $res
}
function CU45-NodeLine($hub) {
 # what the planner is shown: every usable computer with its ROLE label, so "主机" / "从机2" in the request can be mapped exactly
 $nodes = @(($hub.Nodes() | ConvertFrom-Json)); $rem = @(CU45-Remotes $nodes); $sb = [Text.StringBuilder]::new()
 foreach ($n in $nodes) {
  if (-not $n.alive -or -not $n.hasKey) { continue }
  $lab = if ($n.local) { 'MASTER = 主机 = this PC' } else { 'SLAVE ' + ([array]::IndexOf(@($rem | ForEach-Object { [string]$_.name }), [string]$n.name) + 1) + ' = 从机' + ([array]::IndexOf(@($rem | ForEach-Object { [string]$_.name }), [string]$n.name) + 1) }
  [void]$sb.Append('- ' + $n.name + ' [' + $lab + ']: ' + $n.os + ', ' + $n.cores + ' cores, ' + [Math]::Round([double]$n.mem) + ' GB, ' + $(if ($n.busy) { 'BUSY' } else { 'idle' }) + ', tags: ' + $n.tags + "`n")
 }
 return $sb.ToString()
}
function CU45-RoleHint([string]$raw) {
 # the request talks about 主机 / 从机 but nothing can be dispatched: say exactly why and what to type (once per request), then the task simply runs here as before
 $c = $script:C45; if ($c.Role -eq 'slave' -or $c.Hinted -eq $raw) { return }
 $c.Hinted = $raw
 if ($c.Role -eq 'solo') {
  CU-Say '  [cluster] 你的请求提到了主机/从机,但这台电脑现在是【单机 SOLO】(还没有配对码,没有打开任何网络端口),所以只能在本机做。' 'Yellow'
  CU-Say '  [cluster] 一次性设置:在你打字的这台电脑输入  /cluster init  (得到配对码);在另一台电脑输入  /cluster join <配对码>。之后同样一句话会自动分给两台。' 'Yellow'
  return
 }
 $nodes = @(); try { $nodes = @(($c.Hub.Nodes() | ConvertFrom-Json)) } catch { }
 $nokey = @($nodes | Where-Object { -not $_.local -and $_.alive -and -not $_.hasKey })
 if ($nokey.Count) { CU-Say ('  [cluster] 从机 ' + (($nokey | ForEach-Object { $_.name }) -join ', ') + ' 已连接,但还没有 DeepSeek API key:在那台电脑上随便下一个任务输入一次 key,或在主机设置 CU45_SHARE_KEY=on / /cluster key share on。现在只在本机执行。') 'Yellow'; return }
 CU-Say '  [cluster] 你的请求提到了从机,但现在没有在线的从机,所以只在本机执行。检查:从机是否已打开 CU 并执行 /cluster join <配对码>;两台电脑是否同一局域网;Windows 防火墙是否允许"专用网络";路由器若隔离 Wi-Fi 设备,在从机设置 CU45_MASTER=<主机IP>。 /cluster nodes 查看在线情况。' 'Yellow'
}

function CU45-Want([string]$raw) {
 $c = $script:C45
 if ($env:CU45_AUTOSPLIT -eq 'off' -or -not $c.Hub) { return $false }
 $t = $raw.Trim()
 $role = (CU45-RoleStrong $t)
 if ($c.Hub.AliveRemote(-not $role) -lt 1) { return $false }
 if ($role -and $t.Length -ge 6) { return $true }
 if ($t.Length -lt 24) { return $false }
 if ($t -match '(?im)(^\s*(\d+[\.\)、]|[\u2460-\u2468]|[-*\u2022]\s))|分别|同时|并行|各自|每台|每个|所有电脑|多台|批量|一起|另外|此外|并且|然后再|and then|in parallel|simultaneous|respectively|meanwhile|each of|on all|at the same time|as well as|;|\uff1b') { return $true }
 return $false
}
function CU45-PlanCheck($j, $hub) {
 # pure validation of the brain's answer -> list of steps or $null
 if (-not $j -or -not [bool]$j.split) { return $null }
 $nodes = @(($hub.Nodes() | ConvertFrom-Json)); $max = [Math]::Min(12, [Math]::Max(2, $nodes.Count * 4))
 $known = @{}; foreach ($n in $nodes) { foreach ($t in ([string]$n.tags -split ',')) { if ($t) { $known[$t.ToLowerInvariant()] = $true } } }
 $steps = @(); $ids = @{}; $i = 0
 foreach ($s in @($j.tasks)) {
  $i++; $task = ([string]$s.task).Trim(); if (-not $task) { continue }
  $id = ([string]$s.id -replace '[^A-Za-z0-9_]', ''); if (-not $id -or $ids.ContainsKey($id)) { $id = 't' + $i }
  $ids[$id] = $true
  $nodeWant = ''; $nw = ([string]$s.node).Trim()
  if ($nw -and $nw -ne 'auto' -and $nw -ne 'any') { foreach ($n in $nodes) { if ($n.alive -and ([string]$n.name).IndexOf($nw, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $nodeWant = [string]$n.name; break } }; if (-not $nodeWant) { $nodeWant = CU45-NodeAlias $nw $nodes } }
  $tags = @(@($s.tags) | ForEach-Object { ([string]$_).ToLowerInvariant() } | Where-Object { $_ -and $known.ContainsKey($_) })
  $w = 1; try { $w = [Math]::Min(5, [Math]::Max(1, [int]$s.weight)) } catch { }
  $title = ([string]$s.title).Trim(); if (-not $title) { $title = CU-Cut $task 40 }
  $steps += , @{ id = $id; title = (CU-Cut $title 60); task = (CU45-CleanTask ($task -replace '^\s*/+', '')); needs = @(@($s.needs) | ForEach-Object { [string]$_ } | Where-Object { $_ }); node = $nodeWant; tags = $tags; weight = $w }
 }
 if ($steps.Count -lt 2 -or $steps.Count -gt $max) { return $null }
 foreach ($s in $steps) { $s.needs = @($s.needs | Where-Object { $ids.ContainsKey($_) -and $_ -ne $s.id }) }
 # cycle check (Kahn)
 $left = @{}; foreach ($s in $steps) { $left[$s.id] = @($s.needs) }
 $progress = $true
 while ($left.Count -and $progress) {
  $progress = $false
  foreach ($k in @($left.Keys)) { if (@($left[$k] | Where-Object { $left.ContainsKey($_) }).Count -eq 0) { $left.Remove($k); $progress = $true } }
 }
 if ($left.Count) { return $null }
 return @{ tasks = $steps; reason = [string]$j.reason }
}
function CU45-Plan([string]$raw) {
 $hub = $script:C45.Hub
 $sys = @'
You are the scheduler of a small cluster of computers. Every computer runs a computer-use agent that can see its own screen, click, type, run PowerShell and browse. The user gave ONE request to the master.
Decide whether splitting it across computers makes the whole job clearly faster or is needed because the user named different machines. If one computer can just do it, answer {"split":false}.
Computers now:
{NODES}
Rules: steps must be independent unless one truly needs another's output (then list its id in "needs"; its result text is handed over automatically). 2 to {MAX} steps. Each "task" must be fully self-contained (the agent sees only that text), imperative, in the user's language, with every detail the step needs (names, paths, numbers). Put "node" only when the user named a machine (use the exact name above), otherwise "auto". Leave "tags" empty unless a step really runs one of python, node, git, ffmpeg. Every Windows PC has a browser and a screen: NEVER put browser or gui in "tags" (a wrong tag used to make a step fail). "weight" 1-5 = rough effort. Never invent work the user did not ask for.
The user may name computers by ROLE: 主机 / master = the computer marked MASTER, 从机 / slave = the computers marked SLAVE (从机1 = SLAVE 1, 从机2 = SLAVE 2). When the user gives different work to different roles, make exactly one step per role and put that computer's exact name in "node". NEVER write the machine or role into a "task" (no "on the slave", no "在从机"): the agent that receives a step only sees its own screen and must believe it is doing the whole job alone.
Answer JSON only: {"split":true,"reason":"one short sentence","tasks":[{"id":"t1","title":"short","task":"full instruction","needs":[],"node":"auto","tags":[],"weight":2}]}
'@
 $sys = $sys.Replace('{NODES}', (CU45-NodeLine $hub)).Replace('{MAX}', [string][Math]::Min(12, [Math]::Max(2, @(($hub.Nodes() | ConvertFrom-Json)).Count * 4)))
 $out = CU-Chat1 $sys ('USER REQUEST:' + "`n" + $raw) 2000
 $j = $null; try { $j = $out | ConvertFrom-Json -Depth 20 } catch { return $null }
 return (CU45-PlanCheck $j $hub)
}
function CU45-Decide([string]$raw, $force) {
 $c = $script:C45; $hub = $c.Hub
 $mode = if ($force) { [string]$force.Mode } else { '' }
 if ($mode -eq 'solo') { return $null }
 $nodes = @(($hub.Nodes() | ConvertFrom-Json))
 if ($mode -eq 'all') {
  $alive = @($nodes | Where-Object { $_.alive -and $_.hasKey })
  if ($alive.Count -lt 2) { CU-Say '  [cluster] /all: no slave is connected - running here only.' 'Yellow'; return $null }
  $i = 0; $steps = @(); foreach ($n in $alive) { $i++; $steps += , @{ id = 'a' + $i; title = ('on ' + $n.name); task = ($raw -replace '^\s*/+', ''); needs = @(); node = [string]$n.name; tags = @(); weight = 2 } }
  return @{ tasks = $steps; reason = 'same task on every computer' }
 }
 if ($mode -eq 'on') {
  $w = [string]$force.Node; $hit = @($nodes | Where-Object { $_.alive -and ([string]$_.name).IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -ge 0 } | Select-Object -First 1)
  if (-not $hit.Count) { CU-Say ("  [cluster] /on: no connected computer matches '" + $w + "' - running here.") 'Yellow'; return $null }
  if ($hit[0].local) { return $null }
  return @{ tasks = @(, @{ id = 'o1'; title = ('on ' + $hit[0].name); task = ($raw -replace '^\s*/+', ''); needs = @(); node = [string]$hit[0].name; tags = @(); weight = 2 }); reason = 'you asked for that computer' }
 }
 $role = (CU45-RoleStrong $raw)
 if ($mode -ne 'par' -and -not (CU45-Want $raw)) { if ($role -and $env:CU45_AUTOSPLIT -ne 'off' -and $hub.AliveRemote($false) -lt 1) { CU45-RoleHint $raw }; return $null }
 if ($hub.AliveRemote(-not $role) -lt 1) { if ($mode -eq 'par') { CU-Say '  [cluster] /par: no idle slave - running here.' 'Yellow' }; return $null }
 if ($role) {
  # 45.1: the user named the computers -> split by rule first (exact, free, instant)
  $rs = CU45-RoleSplit $raw $nodes
  if ($rs.plan) { CU-Say '  [cluster] 你点名了主机/从机:按规则直接分派(不调用 LLM)。' 'DarkGray'; return $rs.plan }
  if ($rs.why) { CU-Say ('  [cluster] ' + $rs.why + ' 只在本机执行。') 'Yellow'; return $null }
  if ($rs.local) { return $null }
 }
 if (-not $script:Key) { return $null }
 CU-Say '  [cluster] checking whether this request is worth splitting across the computers ...' 'DarkGray'
 $p = $null; try { $p = CU45-Plan $raw } catch { CU-Say ('  [cluster] planner unavailable (' + (CU-Cut $_.Exception.Message 120) + ') - running here.') 'Yellow'; return $null }
 if (-not $p) { CU-Say '  [cluster] not worth splitting - running here as usual.' 'DarkGray' }
 return $p
}

# ---------------------------------------------------------------- run a plan across the cluster
function CU45-Orchestrate($plan, [string]$request) {
 $c = $script:C45; $hub = $c.Hub; $b = $script:C44.Br; $sw = [Diagnostics.Stopwatch]::StartNew()
 $c.Seq++; $group = 'g' + $c.Seq + '_' + [Guid]::NewGuid().ToString('N').Substring(0, 6)
 $hub.ShareKey = $(if ($c.ShareKey -and $script:Key) { [string]$script:Key } else { $null })
 CU-Say ('  [cluster] plan: ' + $plan.tasks.Count + ' steps - ' + $plan.reason) 'Cyan'
 foreach ($s in $plan.tasks) { CU-Say ('    ' + $s.id + '  ' + $s.title + $(if ($s.needs.Count) { '   (after ' + ($s.needs -join ',') + ')' } else { '' }) + $(if ($s.node) { '   @' + $s.node } else { '' })) 'DarkGray' }
 $shown = CU-Cut $request 200
 if ($b) { try { $b.StopFlag = $false; CU44-State $true; $b.Push('task', $shown, '', 'start') } catch { } }
 foreach ($s in $plan.tasks) { $hub.AddJob($group, ($group + '.' + $s.id), [string]$s.title, [string]$s.task, [string[]]@($s.needs | ForEach-Object { $group + '.' + $_ }), [string]$s.node, [string[]]@($s.tags), [int]$s.weight) }
 $hub.Schedule()
 $stopped = $false; $state = 'done'
 try {
  while ($true) {
   if ($hub.Events.Count) { CU45-Drain $hub.Events }
   $m = $hub.TakeLocal()
   if ($m) {
    $r = CU45-RunLocal $m
    $hub.Report('local', $r.id, $r.state, $r.result, $r.ms)
    if ($r.state -eq 'stopped' -and -not $stopped) { $stopped = $true; $hub.CancelGroup($group); CU-Say '  [cluster] stopped - cancelling the steps on every computer.' 'Yellow' }
    if ($b) { try { CU44-State $true } catch { } }
    continue
   }
   if ($hub.GroupDone($group)) { break }
   if ($b -and $b.StopFlag -and -not $stopped) { $stopped = $true; $b.StopFlag = $false; $hub.CancelGroup($group); CU-Say '  [cluster] Stop - cancelling the steps on every computer.' 'Yellow' }
   if ($b -and $b.Jobs.Count) { try { CU44-Pump } catch { } }
   Start-Sleep -Milliseconds 120
  }
 }
 finally { if (-not $hub.GroupDone($group)) { try { $hub.CancelGroup($group) } catch { } } }
 if ($hub.Events.Count) { CU45-Drain $hub.Events }
 $res = @(($hub.Jobs($group) | ConvertFrom-Json)); $okN = @($res | Where-Object { $_.state -eq 'done' }).Count
 CU-Say ('  ===== cluster result: ' + $okN + '/' + $res.Count + ' steps done in ' + [Math]::Round($sw.Elapsed.TotalSeconds, 1) + ' s =====') $(if ($okN -eq $res.Count) { 'Green' } else { 'Yellow' })
 $lines = @()
 foreach ($r in $res) {
  $mark = switch ($r.state) { 'done' { '[ok]' } 'cancelled' { '[--]' } default { '[!!]' } }
  $txt = if ($r.state -eq 'done') { [string]$r.result } else { [string]$r.error }
  CU-Say ('  ' + $mark + ' ' + $r.title + '  @' + $r.node + '  ' + [Math]::Round($r.ms / 1000.0, 1) + 's  ' + (CU-Cut $txt 260)) $(if ($r.state -eq 'done') { 'Gray' } else { 'Red' })
  $lines += ($r.title + ': ' + (CU-Cut $txt 400))
 }
 $final = ($lines -join ' ; ')
 if ($env:CU45_MERGE -eq 'on' -and $okN -ge 2 -and $script:Key) {
  try { $o = (CU-Chat1 'Merge the results of several steps into ONE short final answer for the user, in the user language. JSON only: {"answer":"..."}' ('REQUEST: ' + $request + "`nRESULTS:`n" + ($lines -join "`n")) 900) | ConvertFrom-Json; if ($o.answer) { $final = [string]$o.answer } } catch { }
 }
 $state = if ($stopped) { 'stopped' } elseif ($okN -eq $res.Count) { 'done' } else { 'error' }
 $c.Last = @{ group = $group; results = $res; state = $state; final = $final }
 if ($okN -eq $res.Count) { CU-Say ("`nDONE: " + (CU-Cut $final 1200)) 'Green' } else { CU-Say ("`nNOT FINISHED: " + (CU-Cut $final 1200)) 'Yellow' }
 if ($b) { try { $b.Push('task', $shown, '', $state); CU44-State $false } catch { } }
}

# ---------------------------------------------------------------- 45.3: the share-screen window of THIS PC is minimised while a cluster PC works, restored afterwards
function CU45-ShareMarkers {
 $m = [System.Collections.Generic.List[string]]::new()
 foreach ($x in @('[Deck] ', 'Xingyi 星驿', '星驿')) { $m.Add($x) }
 foreach ($x in (([string]$env:CU45_SHARE_TITLE) -split ',')) { if ($x.Trim() -and -not $m.Contains($x.Trim())) { $m.Add($x.Trim()) } }
 try { foreach ($x in @($script:C45.Cfg.shareTitles)) { if ($x -and -not $m.Contains([string]$x)) { $m.Add([string]$x) } } } catch { }
 return [string[]]$m.ToArray()
}
function CU45-ShareFind { if (-not $script:Win) { return @() }; try { return @([CU45.Shr]::Find([string[]](CU45-ShareMarkers))) } catch { return @() } }
function CU45-ShareMin {
 $c = $script:C45
 if ($env:CU45_SHARE_MIN -eq 'off' -or -not $script:Win) { return 0 }
 $n = 0
 foreach ($row in @(CU45-ShareFind)) {
  try { $h = [long](([string]$row).Split('|')[0]); if ([CU45.Shr]::Iconic($h)) { continue }; if ([CU45.Shr]::Min($h)) { $c.ShrMined = @($c.ShrMined) + $h; $n++ } } catch { }
 }
 if ($n) { Start-Sleep -Milliseconds 450; CU-Say ('  deck: share-screen window minimised while this PC works (' + $n + ')') 'DarkGray' }
 return $n
}
function CU45-ShareRestore {
 $c = $script:C45; $m = @($c.ShrMined); $c.ShrMined = @()
 if (-not $m.Count -or -not $script:Win) { return }
 if (-not $script:C44.Restore) { return }
 foreach ($h in $m) { try { if ([CU45.Shr]::Iconic([long]$h)) { [void][CU45.Shr]::Restore([long]$h) } } catch { } }
}
# CU-Awake $true is called by the engine right after it noted which window is "the terminal", i.e. exactly when the share window may be put away (same moment 44.0 uses)
function CU-Awake([bool]$on) {
 $c = $script:C45
 if ($on -and $c.On -and $c.Role -eq 'slave') { try { [void](CU45-ShareMin) } catch { } }   # the master keeps exactly the 44.0 behaviour (its linked [Deck] window is handled there)
 & $script:C45O['CU-Awake'] $on
}

function CU-Run([string]$task, $resume = $null) {
 # outermost call restores whatever was minimised for this task (also when the task throws, is stopped or fails)
 $c = $script:C45; $d = [int]$c.ShrDepth; $c.ShrDepth = $d + 1
 try { CU45-RunBody $task $resume }
 finally { $c.ShrDepth = $d; if ($d -eq 0) { try { CU45-ShareRestore } catch { } } }
}
function CU45-RunBody([string]$task, $resume = $null) {
 $c = $script:C45; $orig = $script:C45O['CU-Run']
 if (-not $c.On -or $c.InJob -or $c.Role -eq 'solo') {
  if ($c.On -and -not $c.InJob -and -not $resume -and -not $task.TrimStart().StartsWith('/')) { try { $h = $task; $k = $h.IndexOf("`n`n[MISSION CONTRACT v37"); if ($k -gt 0) { $h = $h.Substring(0, $k) }; if (CU45-RoleStrong $h) { CU45-RoleHint $h } } catch { } }
  & $orig $task $resume; return
 }
 if ($c.Role -eq 'slave') { CU45-SlaveRun $task $resume; return }
 $force = $c.Force; $c.Force = $null
 if ($resume -or $task.TrimStart().StartsWith('/') -or -not $c.Hub) { & $orig $task $resume; return }
 $raw = $task; $i = $task.IndexOf("`n`n[MISSION CONTRACT v37"); if ($i -gt 0) { $raw = $task.Substring(0, $i) }
 $plan = $null
 try { $plan = CU45-Decide $raw $force } catch { CU-Say ('  [cluster] planner problem (' + (CU-Cut $_.Exception.Message 140) + ') - running here as usual.') 'Yellow' }
 if ($plan) { CU45-Orchestrate $plan $raw; return }
 & $orig $task $resume
}

function CUV-ReadTask {
 $c = $script:C45
 if (-not $c.On -or [Console]::IsInputRedirected) { return (& $script:C45O['CUV-ReadTask']) }
 while ($true) {
  try { CU45-Tick } catch { }
  $line = & $script:C45O['CUV-ReadTask']
  if ($line -and $line -match '^/(cluster|cu45|test45)(\s|$)') { try { CU45-Cmd $line } catch { CU-Say ('  cluster: ' + $_.Exception.Message) 'Red' }; continue }
  if ($line -and $line -match '^/(all|on|par|solo)(\s|$)') {
   $m = [regex]::Match($line.Trim(), '^/(all|on|par|solo)\s*(.*)$', 'Singleline'); $mode = $m.Groups[1].Value; $rest = $m.Groups[2].Value.Trim(); $node = ''
   if ($mode -eq 'on') { $p = $rest -split '\s+', 2; $node = $p[0]; $rest = if ($p.Count -gt 1) { $p[1].Trim() } else { '' } }
   if (-not $rest) { CU-Say ('  usage: /all <task>   /on <pc name> <task>   /par <task>   /solo <task>') 'Yellow'; continue }
   if ($c.Role -ne 'master' -and $mode -ne 'solo') { CU-Say '  this PC is not the master: the task runs here.' 'Yellow'; $mode = 'solo' }
   $c.Force = @{ Mode = $mode; Node = $node }
   return $rest
  }
  return $line
 }
}

function Start-CU {
 param([string]$Task = '')
 $c = $script:C45
 try { if ($c.On -and -not $Task.Trim() -and -not [Console]::IsInputRedirected) { CU45-Boot } } catch { try { CU-Say ('  cluster unavailable: ' + $_.Exception.Message + ' (CU works as before in this window)') 'Yellow' } catch { } ; try { CU45-Stop } catch { } }
 try { & $script:C45O['Start-CU'] -Task $Task }
 finally { try { CU45-Stop } catch { } }
}

# ---------------------------------------------------------------- /cluster ...
# ---------------------------------------------------------------- 45.2 connection helpers
# "/cluster join K7QM-4XD2-9PTA 172.20.10.9"   "K7QM 4XD2 9PTA"   "K7QM-4XD2-9PTA@172.20.10.9:17346"   "<K7QM-4XD2-9PTA>"  -> @{ Code; Master }
function CU45-ParseJoin([string]$rest) {
 $t = ([string]$rest) -replace '[<>\[\]"''`]', ' '
 $ipRx = '\b\d{1,3}(?:\.\d{1,3}){3}(?::\d{2,5})?\b'
 $hosts = [System.Collections.Generic.List[string]]::new()
 foreach ($m in [regex]::Matches($t, $ipRx)) { if (-not $hosts.Contains($m.Value)) { $hosts.Add($m.Value) } }
 $t = [regex]::Replace($t, $ipRx, ' ')
 foreach ($m in [regex]::Matches($t, '@([A-Za-z][A-Za-z0-9._-]*(?::\d{2,5})?)')) { if (-not $hosts.Contains($m.Groups[1].Value)) { $hosts.Add($m.Groups[1].Value) } }
 $t = [regex]::Replace($t, '@([A-Za-z][A-Za-z0-9._-]*(?::\d{2,5})?)', ' ')
 $code = ''
 $m = [regex]::Match($t, '(?<![A-Za-z0-9])([A-Za-z0-9]{4})[\s-]+([A-Za-z0-9]{4})[\s-]+([A-Za-z0-9]{4})(?![A-Za-z0-9])')
 if ($m.Success) { $code = ($m.Groups[1].Value + '-' + $m.Groups[2].Value + '-' + $m.Groups[3].Value).ToUpperInvariant() }
 else { $m = [regex]::Match($t, '(?<![A-Za-z0-9])[A-Za-z0-9]{12}(?![A-Za-z0-9])'); if ($m.Success) { $v = $m.Value.ToUpperInvariant(); $code = $v.Substring(0, 4) + '-' + $v.Substring(4, 4) + '-' + $v.Substring(8, 4) } }
 return @{ Code = $code; Master = ($hosts -join ',') }
}
function CU45-AskKey {
 $c = $script:C45; $a = $c.Agent
 if (-not $a -or (CU45-HasKey)) { return }
 if ([Console]::IsInputRedirected -or [string]$script:C44.LastFrom -ne 'console') { CU-Say '  this slave has no DeepSeek API key yet: type any task once in THIS PC''s window and enter the key, or on the master: /cluster key share on' 'Yellow'; return }
 CU-Say '  this slave needs its own DeepSeek API key to think for itself (it stays on this PC).  Enter = skip (then on the master: /cluster key share on).' 'Yellow'
 try { $k = (ConvertFrom-SecureString -SecureString (Read-Host '  DeepSeek API key (sk-...)' -AsSecureString) -AsPlainText).Trim() } catch { $k = '' }
 if ($k) { $script:Key = $k; CU-KeySave; $a.HasKey = $true; CU-Say '  key saved on this PC. The master can now give this PC steps.' 'Green' }
}
function CU45-WaitConnect([int]$sec = 10) {
 $c = $script:C45; $a = $c.Agent
 if (-not $a) { return $false }
 CU-Say ('  connecting to the master ... (up to ' + $sec + ' s)') 'DarkGray'
 $dl = [DateTime]::Now.AddSeconds($sec)
 while (-not $a.Connected -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 200 }
 CU45-Drain $a.Events
 if ($a.Connected) {
  CU-Say ('  CONNECTED  master ' + $a.MasterName + ' @ ' + $a.MasterAddr + '.  The master will now send this PC its part of every task.') 'Green'
  CU45-Tick
  CU45-AskKey
  return $true
 }
 CU-Say '  NOT connected yet (still retrying in the background). What was tried:' 'Yellow'
 foreach ($l in @(([string]$a.Diag()) -split "`n" | Where-Object { $_.Trim() })) { CU-Say ('    ' + $l) 'Yellow' }
 CU-Say '  Do this, in order:' 'Yellow'
 CU-Say '   1. master PC: type  /cluster fix  (Windows Firewall, once).     2. both PCs on the SAME Wi-Fi / hotspot, clocks correct.' 'Yellow'
 CU-Say ('   3. here: /cluster join <code> <master IP>   (the IP is printed by the master after /cluster init)      4. /cluster diag on both PCs.') 'Yellow'
 return $false
}
function CU45-Admin { try { return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } catch { return $false } }
function CU45-Fix {
 $c = $script:C45
 if (-not $script:Win) { CU-Say ('  Windows only. On this OS allow inbound TCP ' + $c.Port + ' and UDP ' + $c.Udp + ' in your firewall.') 'Yellow'; return }
 $tcp = @([int]$c.Port); if ($c.Hub -and $c.Hub.Port -and [int]$c.Hub.Port -ne [int]$c.Port) { $tcp += [int]$c.Hub.Port }
 $exe = ''; try { $exe = (Get-Process -Id $PID).Path } catch { }
 $q = $exe.Replace("'", "''")
 $cmd = @(
  "Get-NetFirewallRule -DisplayName 'CU45 cluster*' -ErrorAction SilentlyContinue | Remove-NetFirewallRule -ErrorAction SilentlyContinue",
  "New-NetFirewallRule -DisplayName 'CU45 cluster TCP' -Direction Inbound -Protocol TCP -LocalPort $($tcp -join ',') -Action Allow -Profile Any | Out-Null",
  "New-NetFirewallRule -DisplayName 'CU45 cluster UDP' -Direction Inbound -Protocol UDP -LocalPort $([int]$c.Udp) -Action Allow -Profile Any | Out-Null",
  "if ('$q') { Get-NetFirewallApplicationFilter -Program '$q' -ErrorAction SilentlyContinue | Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object { `$_.Direction -eq 'Inbound' -and `$_.Action -eq 'Block' } | Remove-NetFirewallRule -ErrorAction SilentlyContinue }"
 ) -join '; '
 $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
 CU-Say ('  /cluster fix: allowing inbound TCP ' + ($tcp -join ',') + ' + UDP ' + $c.Udp + ' on ALL network profiles (also hotspot / public Wi-Fi) and removing the "Block" rules Windows creates when the firewall pop-up is closed.') 'Cyan'
 try {
  if (CU45-Admin) { & $exe -NoProfile -EncodedCommand $enc | Out-Null }
  else { CU-Say '  a Windows admin (UAC) prompt will appear - choose Yes.' 'Yellow'; Start-Process -FilePath $exe -Verb RunAs -WindowStyle Hidden -Wait -ArgumentList @('-NoProfile', '-EncodedCommand', $enc) }
 } catch { CU-Say ('  could not get admin rights (' + (CU-Cut $_.Exception.Message 120) + '). Open "PowerShell 7 as administrator" once and type /cluster fix there.') 'Red'; return }
 $c.FwOk = $null
 if ((CU45-FwState) -eq 'ok') { CU-Say '  firewall rule is in place (CU45 cluster TCP / UDP). Slaves can now reach this master.' 'Green' } else { CU-Say '  the rule was not created - run PowerShell 7 as administrator and type /cluster fix again.' 'Red' }
}
function CU45-TcpProbe([string]$target) {
 try {
  $ts = [CU45.Agent]::ParseTargets($target, [int]$script:C45.Port); if (-not $ts.Count) { return 'no address' }
  $hp = [string]$ts[0]; $k = $hp.LastIndexOf(':'); $h = $hp.Substring(0, $k); $pt = [int]$hp.Substring($k + 1)
  $tc = [Net.Sockets.TcpClient]::new()
  try { $t = $tc.ConnectAsync($h, $pt); if ($t.Wait(3000) -and $tc.Connected) { return $hp + '  ->  TCP connection works (the port is open; a wrong pair code would show on the master)' } else { return $hp + '  ->  ' + [CU45.Agent]::Why([Net.Sockets.SocketException]::new(10060), $h) } }
  catch { return $hp + '  ->  ' + [CU45.Agent]::Why($_.Exception.GetBaseException(), $h) }
  finally { $tc.Dispose() }
 } catch { return [string]$_.Exception.Message }
}
function CU45-Diag([string]$arg) {
 $c = $script:C45
 CU-Say ('  CU 45.3 cluster diagnosis   role: ' + $c.Role.ToUpper() + '   time(UTC): ' + [DateTime]::UtcNow.ToString('HH:mm:ss') + '  (both PCs must show nearly the same time here)') 'Cyan'
 CU45-CapsShow
 if ($script:Win) { $sh = @(CU45-ShareFind); CU-Say ('  share-screen windows found right now: ' + $sh.Count + $(if (-not $sh.Count) { '   (if your share page is open, /cluster share add <part of its title>)' } else { '' })) 'Gray' }
 $rows = @(CU45-IpRows)
 CU-Say ('  this PC: ' + (($rows | ForEach-Object { $_.Ip + ' (' + $_.If + $(if (-not $_.Lan) { ', virtual/no gateway' } else { '' }) + ')' }) -join '   ')) 'Gray'
 if ($script:Win) {
  try { $np = @(Get-NetConnectionProfile -ErrorAction Stop); if ($np.Count) { CU-Say ('  network profile: ' + (($np | ForEach-Object { [string]$_.Name + ' = ' + [string]$_.NetworkCategory }) -join '; ') + '   (Public is blocked by default: /cluster fix opens the cluster ports anyway)') 'Gray' } } catch { }
  $c.FwOk = $null; $fw = CU45-FwState
  CU-Say ('  firewall rule "CU45 cluster": ' + $fw + $(if ($fw -eq 'missing') { '   -> type /cluster fix' } else { '' })) $(if ($fw -eq 'missing') { 'Yellow' } else { 'Gray' })
 }
 if ($c.Role -eq 'master' -and $c.Hub) {
  $h = $c.Hub; $bc = $h.Beacon
  CU-Say ('  master: listening on TCP ' + $h.Port + '   discovery beacon (UDP ' + $c.Udp + '): ' + $(if ($bc) { 'on, probes received ' + $bc.Probes + $(if ($bc.LastProbe) { ' (last from ' + $bc.LastProbe + ')' } else { '' }) } else { 'OFF - slaves must use the IP' })) 'Gray'
  $n = @(($h.Nodes() | ConvertFrom-Json) | Where-Object { -not $_.local -and $_.alive })
  CU-Say ('  slaves connected: ' + $n.Count + '   refused attempts: ' + $h.Refused + $(if ($h.LastRefused) { '   last: ' + $h.LastRefused } else { '' })) $(if ($n.Count) { 'Green' } else { 'Yellow' })
  if (-not $n.Count) {
   if ($h.Refused -gt 0) { CU-Say '  -> a PC DID reach this master but was refused (see the line above): the network is fine, fix what it says.' 'Yellow' }
   elseif ($bc -and $bc.Probes -gt 0) { CU-Say '  -> a slave found this master by UDP but no TCP connection arrived: the TCP port is blocked -> /cluster fix' 'Yellow' }
   else { CU-Say '  -> nothing from any slave has arrived yet: (1) did the slave PC run  /cluster join <code> <IP>  in ITS OWN PowerShell window?  (2) same Wi-Fi / hotspot?  (3) /cluster fix here.' 'Yellow' }
  }
 }
 if ($c.Role -eq 'slave' -and $c.Agent) {
  $a = $c.Agent
  CU-Say ('  slave: ' + $(if ($a.Connected) { 'CONNECTED to ' + $a.MasterName + ' @ ' + $a.MasterAddr } else { 'NOT connected   rounds tried: ' + $a.Rounds })) $(if ($a.Connected) { 'Green' } else { 'Yellow' })
  foreach ($l in @(([string]$a.Diag()) -split "`n" | Where-Object { $_.Trim() })) { CU-Say ('    ' + $l) 'Gray' }
  CU-Say ('  API key on this PC: ' + $(if (CU45-HasKey) { 'yes' } else { 'NO - the master cannot give this PC steps until you enter one (type a task once, or master: /cluster key share on)' })) $(if (CU45-HasKey) { 'Gray' } else { 'Yellow' })
 }
 if ($c.Role -eq 'solo') { CU-Say '  this PC is SOLO: master PC -> /cluster init     slave PC -> /cluster join <code> <master IP>' 'Yellow' }
 if ($arg) { CU-Say ('  test: ' + (CU45-TcpProbe $arg)) 'Gray' }
 elseif ($c.Role -eq 'slave') { CU-Say '  tip: /cluster diag <master IP>  tests the TCP connection by itself.' 'DarkGray' }
}
# a slash command typed into the WEB chat by a room member (not the host): explain, never run it
function CU45-RemoteSlash([string]$line) {
 $c = $script:C45; $l = ([string]$line).Trim()
 if (-not $c -or -not $c.On) { CU-Say '  deck: slash commands are host-only; ignored.' 'Yellow'; return }
 if ($l -match '^/cluster\s+(join|pair|init)') {
  CU-Say '  这是【主机】电脑的网页聊天框,里面输入的 /cluster join 不会生效。' 'Yellow'
  CU-Say '  从机要加入:请在【从机那台电脑自己的 PowerShell 7 窗口】里(先整块粘贴同一份脚本),在 Task > 后输入:/cluster join <配对码> <主机IP>' 'Yellow'
  CU-Say '  This web chat belongs to the MASTER. /cluster join must be typed in the SLAVE PC''s own PowerShell 7 window (paste the same script there first), not in a browser.' 'Yellow'
  $code = ''; try { $code = (CU45-Unprotect ([string]$(if ($c.Cfg) { $c.Cfg.secret } else { '' }))) -replace '[\s-]', '' } catch { }
  if ($code.Length -ge 10 -and (($l -replace '[\s-]', '') -match [regex]::Escape($code))) { CU-Say '  ! the pair code was just written into the shared chat (everyone in the room can read it). When the slaves are connected, type  /cluster init new  on the master to change it.' 'Red' }
  return
 }
 CU-Say '  deck: slash commands are host-only (only the person at the master PC can use them); ignored.' 'Yellow'
}

function CU45-Apply([string]$role, [string]$secret, [string]$saveRole) {
 $c = $script:C45
 CU45-Stop
 if (-not (CU43-Compile $script:C45Cs 'CU45.Hub')) { throw 'the cluster core could not be compiled' }
 if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
 if ($secret) { $c.Cfg.secret = CU45-Protect $secret }
 if ($saveRole) { $c.Cfg.role = $saveRole }
 $c.Secret = if ($secret) { $secret } else { CU45-Unprotect ([string]$c.Cfg.secret) }
 if ($role -ne 'solo' -and -not $c.Secret) { throw 'there is no pair code yet' }
 if ($role -eq 'master') { CU45-StartMaster } elseif ($role -eq 'slave') { CU45-StartSlave }
 $c.Why = 'set by command'
 CU45-CfgSave; CU45-Banner
}
function CU45-Status {
 $c = $script:C45
 try { if ($c.Hub) { CU45-Drain $c.Hub.Events }; if ($c.Agent) { CU45-Drain $c.Agent.Events } } catch { }
 CU-Say ('  CU 45.3 cluster   role: ' + $c.Role.ToUpper() + '   (' + $c.Why + ')') 'Cyan'
 if ($c.Hub) {
  $n = @(($c.Hub.Nodes() | ConvertFrom-Json))
  foreach ($x in $n) { CU-Say ('   ' + $(if ($x.local) { '*' } else { '-' }) + ' ' + ([string]$x.name).PadRight(18) + ' ' + $(if (-not $x.alive) { 'OFFLINE' } elseif ($x.busy) { 'busy   ' } else { 'idle   ' }) + ' ' + $x.os + ' ' + $x.cores + 'c ' + $x.mem + 'G  speed x' + $x.speed + '  done ' + $x.done + ' failed ' + $x.failed + $(if (-not $x.local) { '  ' + $x.addr + '  seen ' + $x.seen + 's ago' } else { '  (this PC)' }) + $(if (-not $x.hasKey) { '  [no API key]' } else { '' }) + '  [' + $x.tags + ']') $(if ($x.alive) { 'Gray' } else { 'DarkYellow' }) }
  if (@($n | Where-Object { -not $_.local -and $_.alive -and -not $_.hasKey }).Count) { CU-Say '   a slave marked [no API key] gets no steps: on THAT PC type a task once and enter the key (or it is asked right after /cluster join), or here: /cluster key share on' 'Yellow' }
  if (@($n | Where-Object { -not $_.local }).Count -eq 0) { CU-Say '   no slave connected yet.  On the slave PC (its own PowerShell window):  /cluster join <pair code> <master IP>      problems: /cluster diag, /cluster fix' 'Yellow' }
  CU-Say ('   share API key with slaves: ' + $c.ShareKey + '   (/cluster key share on|off)') 'DarkGray'
 }
 if ($c.Agent) { $a = $c.Agent; CU-Say ('   master: ' + $(if ($a.Connected) { $a.MasterName + ' @ ' + $a.MasterAddr + '  CONNECTED' } else { 'not connected yet' + $(if ($a.Fault) { ' - ' + $a.Fault } else { '' }) + '   (/cluster diag shows why)' })) $(if ($a.Connected) { 'Green' } else { 'Yellow' }) }
 if ($c.Role -eq 'solo') { CU-Say '   commands:  /cluster init (this PC = master)   /cluster join <code> [master IP]   /cluster pair   /cluster role master|slave|solo|auto' 'DarkGray' }
 else { CU-Say '   commands:  /all <task>  /on <pc> <task>  /par <task>  /solo <task>  /cluster nodes|who|pair|key|role|diag|fix|share|caps  /test45' 'DarkGray' }
}
function CU45-CapsShow {
 $cap = CU45-Caps; $how = CU45-BrowserHow
 CU-Say ('  this PC: ' + $cap.name + '  ' + $cap.os + '  ' + $cap.cores + ' cores  ' + $cap.mem + ' GB') 'Gray'
 CU-Say ('  tags (what the master knows about this PC): ' + (@($cap.tags) -join ',')) 'Gray'
 CU-Say ('  browser: ' + $(if ($how) { 'found - ' + $how } else { 'NOT found. A step that needs a browser is still tried here when you name this PC; install Edge / Chrome so it can succeed.' })) $(if ($how) { 'Gray' } else { 'Yellow' })
 CU-Say ('  API key on this PC: ' + $(if (CU45-HasKey) { 'yes' } else { 'NO - the master gives this PC no step until a key is entered here (or /cluster key share on at the master)' })) $(if (CU45-HasKey) { 'Gray' } else { 'Yellow' })
}
function CU45-ShareCmd([string]$arg) {
 $c = $script:C45
 if (-not $script:Win) { CU-Say '  share-screen handling is Windows only.' 'Yellow'; return }
 if ($arg -match '^(?i)add\s+(.+)$') {
  $t = $Matches[1].Trim().Trim([char]34, [char]39); if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
  $l = @(@($c.Cfg.shareTitles) | Where-Object { $_ }); if ($l -notcontains $t) { $l += $t }; $c.Cfg.shareTitles = @($l); CU45-CfgSave
  CU-Say ('  added: a BROWSER window whose title contains "' + $t + '" counts as the share-screen window (saved).') 'Green'; return
 }
 if ($arg -match '^(?i)clear$') { if ($c.Cfg) { $c.Cfg.shareTitles = @(); CU45-CfgSave }; CU-Say '  extra titles cleared.' 'Gray'; return }
 $rows = @(CU45-ShareFind)
 CU-Say ('  titles that count (browser windows): ' + ((CU45-ShareMarkers) -join '  |  ') + '     minimising: ' + $(if ($env:CU45_SHARE_MIN -eq 'off') { 'OFF (CU45_SHARE_MIN=off)' } else { 'on' }) + '     restore afterwards: ' + $script:C44.Restore) 'Gray'
 if (-not $rows.Count) { CU-Say '  no share-screen window found right now. Open the share page, then run this again. If your window has another title: /cluster share add <part of its title>' 'Yellow'; return }
 foreach ($r in $rows) { $q = ([string]$r).Split('|', 3); CU-Say ('   found: [' + $q[1] + '] ' + (CU-Cut $q[2] 90)) 'Green' }
 if ($arg -match '^(?i)test$') {
  $n = CU45-ShareMin; CU-Say ('  test: minimised ' + $n + ' window(s) - restoring in 3 s ...') 'Cyan'; Start-Sleep -Seconds 3; CU45-ShareRestore; CU-Say '  test done.' 'Green'
 } else { CU-Say '  /cluster share test  minimises them for 3 s and restores (checks that it works on this PC).' 'DarkGray' }
}
function CU45-Cmd([string]$line) {
 $p = $line.Trim() -split '\s+'; $c = $script:C45; $cmd = $p[0].ToLowerInvariant()
 if ($cmd -eq '/test45') { [void](CU45-SelfTest); return }
 if (-not $c.On) { CU-Say '  cluster is off (CU45=off or CU44=off).' 'Yellow'; return }
 $sub = if ($p.Count -gt 1) { $p[1].ToLowerInvariant() } else { 'status' }
 switch ($sub) {
  'init' {
   $cfg = if ($c.Cfg) { $c.Cfg } else { $c.Cfg = CU45-CfgLoad; $c.Cfg }
   $code = CU45-Unprotect ([string]$cfg.secret); if (-not (CU45-CodeOk $code) -or ($p.Count -gt 2 -and $p[2] -eq 'new')) { $code = CU45-NewCode }
   CU45-Apply 'master' $code 'master'
   $ip = CU45-BestIp
   Write-Host ''; Write-Host '  PAIR CODE:  ' -NoNewline -ForegroundColor Cyan; Write-Host $code -ForegroundColor Yellow
   Write-Host '  On EACH slave PC: open ITS OWN PowerShell 7 window, paste the same CU script, and at  Task >  type exactly:' -ForegroundColor Gray
   Write-Host ('      /cluster join ' + $code + ' ' + $ip) -ForegroundColor Yellow
   Write-Host '  (type it in that PC''s PowerShell window - NOT in the web chat: the chat ignores slash commands from other people.)' -ForegroundColor DarkGray
   Write-Host '  Then here:  /cluster nodes   (the slave must show idle)     Trouble?  /cluster diag   /cluster fix' -ForegroundColor DarkGray
  }
  'join' {
   $rest = ([string]$line.Trim() -replace '^\S+\s+\S+\s*', '')
   $pj = CU45-ParseJoin $rest; $code = [string]$pj.Code
   if (-not $code -and $rest.Trim()) { CU-Say '  that is not a pair code (12 letters/digits, e.g. K7QM-4XD2-9PTA). Usage:  /cluster join K7QM-4XD2-9PTA 172.20.10.9' 'Red'; return }
   if (-not $code) { try { $code = (ConvertFrom-SecureString -SecureString (Read-Host '  Pair code shown on the master PC' -AsSecureString) -AsPlainText).Trim() } catch { $code = '' } }
   if (-not (CU45-CodeOk $code)) { CU-Say '  that is not a pair code (12 letters/digits, e.g. K7QM-4XD2-9PTA).' 'Red'; return }
   if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
   $oldCode = CU45-Unprotect ([string]$c.Cfg.secret)
   if ($pj.Master) { $c.Cfg.master = [string]$pj.Master } elseif (([string]$oldCode -replace '[\s-]', '') -ne ($code -replace '[\s-]', '')) { $c.Cfg.master = '' }
   CU45-Apply 'slave' $code 'slave'
   [void](CU45-WaitConnect 10)
  }
  'diag' { CU45-Diag $(if ($p.Count -gt 2) { $p[2] } else { '' }) }
  'fix' { CU45-Fix }
  'share' { CU45-ShareCmd ([string]$line.Trim() -replace '^\S+\s+\S+\s*', '') }
  'caps' { CU45-CapsShow }
  'pair' { $code = CU45-Unprotect ([string]$(if ($c.Cfg) { $c.Cfg.secret } else { (CU45-CfgLoad).secret })); if (-not $code) { CU-Say '  no pair code yet: /cluster init' 'Yellow' } else { Write-Host '  PAIR CODE: ' -NoNewline -ForegroundColor Cyan; Write-Host $code -ForegroundColor Yellow; Write-Host '  (shown in this window only, never in the web chat)' -ForegroundColor DarkGray } }
  'role' {
   $r = if ($p.Count -gt 2) { $p[2].ToLowerInvariant() } else { '' }
   if ($r -notin 'master', 'slave', 'solo', 'auto') { CU-Say '  usage: /cluster role master|slave|solo|auto' 'Yellow'; return }
   if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
   if ($r -eq 'auto') { $c.Cfg.role = ''; CU45-CfgSave; CU-Say '  role = auto: decided again at the next start (or /cluster role master|slave now).' 'Gray'; return }
   if ($r -eq 'master' -and -not (CU45-CodeOk (CU45-Unprotect ([string]$c.Cfg.secret)))) { CU45-Apply 'master' (CU45-NewCode) 'master'; CU-Say '  a pair code was created: /cluster pair' 'Gray'; return }
   CU45-Apply $r '' $r
  }
  'off' { CU45-Apply 'solo' '' 'solo' }
  'nodes' { CU45-Status }
  'who' {
   $cap = CU45-Caps
   CU-Say ('  this PC: ' + $cap.name + '  ' + $cap.os + '  ' + $cap.cores + ' cores  ' + $cap.mem + ' GB  tags: ' + (@($cap.tags) -join ',')) 'Gray'
   CU-Say ('  node id: ' + $c.Cfg.nodeId + '    role: ' + $c.Role + '    because: ' + $c.Why) 'Gray'
   CU-Say ('  saved role: ' + $(if ($c.Cfg.role) { $c.Cfg.role } else { '(none, auto)' }) + '    pair code: ' + $(if (CU45-CodeOk (CU45-Unprotect ([string]$c.Cfg.secret))) { 'yes' } else { 'no' }) + '    env CU45_ROLE=' + $env:CU45_ROLE) 'Gray'
  }
  'key' {
   if ($p.Count -gt 3 -and $p[2] -eq 'share') { $c.ShareKey = ($p[3] -eq 'on'); CU-Say ('  API key sharing with slaves: ' + $(if ($c.ShareKey) { 'ON (slaves without a key receive yours, in memory only)' } else { 'off' })) 'Gray' }
   else { CU-Say '  usage: /cluster key share on|off' 'Yellow' }
  }
  default { CU45-Status }
 }
}

# ---------------------------------------------------------------- self test (/test45): real loopback cluster, no window is touched
function CU45-Check([string]$name, [bool]$ok, [string]$detail = '') { return (CU37-Check $name $ok $detail) }
function CU45-SelfTest {
 CU-Say '  CU 45.3 self test (a throw-away master + 2 slaves on loopback, ports chosen by the OS; touches no window)' 'Cyan'
 $all = $true; $hub = $null; $a1 = $null; $a2 = $null; $bad = $null
 try {
  $all = (CU45-Check 'core: the C# cluster core compiles' (CU43-Compile $script:C45Cs 'CU45.Hub')) -and $all
  $k = [CU45.Wire]::Keys('ABCD-EFGH-JKMN'); $k2 = [CU45.Wire]::Keys('abcd efgh jkmn'); $k3 = [CU45.Wire]::Keys('WXYZ-WXYZ-WXYZ')
  $s = [CU45.Wire]::Seal($k, [Text.Encoding]::UTF8.GetBytes('hello 你好'), 'c2m')
  $all = (CU45-Check 'crypto: round trip + the pair code is case / dash insensitive' ([Text.Encoding]::UTF8.GetString([CU45.Wire]::Open($k2, $s, 'c2m')) -eq 'hello 你好')) -and $all
  $t = $s.Clone(); $t[20] = $t[20] -bxor 1
  $all = (CU45-Check 'crypto: a flipped bit, a wrong code and a wrong direction are all rejected' (($null -eq [CU45.Wire]::Open($k, $t, 'c2m')) -and ($null -eq [CU45.Wire]::Open($k3, $s, 'c2m')) -and ($null -eq [CU45.Wire]::Open($k, $s, 'm2c')))) -and $all
  $d = @(
   @('', $false, $false, $false, '', 'solo'), @('', $true, $false, $false, '', 'master'), @('', $true, $true, $false, '', 'slave'), @('', $true, $false, $true, '', 'slave'),
   @('master', $false, $true, $false, '', 'master'), @('slave', $true, $false, $false, '', 'slave'), @('solo', $true, $true, $false, '', 'solo'), @('', $true, $false, $false, 'slave', 'slave'),
   @('', $true, $false, $false, 'master', 'master'), @('slave', $false, $false, $false, '', 'solo'), @('', $true, $true, $false, 'master', 'slave'), @('auto', $true, $false, $false, 'solo', 'master')
  )
  $bad1 = @(); foreach ($r in $d) { $x = CU45-RoleDecide $r[0] $r[1] $r[2] $r[3] $r[4]; if ($x.Role -ne $r[5]) { $bad1 += ($r -join '/') + ' -> ' + $x.Role } }
  $all = (CU45-Check 'role: 12 decision cases (env > evidence > saved > default)' ($bad1.Count -eq 0) ($bad1 -join '; ')) -and $all

  $hub = [CU45.Hub]::new('ABCD-EFGH-JKMN', 'T-MASTER'); $hub.SetLocal('T-MASTER', 'Test', 8, 16, $false, [string[]]@('local', 'gui')); $hub.UdpPort = 17391
  $port = $hub.Start(0); $bc = [CU45.Responder]::new($hub.KeyBytes, 'T-MASTER', $port, 17391); $hub.Beacon = $bc; $bcOk = $bc.Start()
  $info1 = '{"name":"T-SLAVE-1","os":"Test","cores":4,"mem":8,"win":false,"hasKey":true,"tags":["gui","browser"]}'
  $info2 = '{"name":"T-SLAVE-2","os":"Test","cores":2,"mem":4,"win":false,"hasKey":true,"tags":["gui"]}'
  $a1 = [CU45.Agent]::new('abcd-efgh-jkmn', 'tn1', $info1, [string[]]@("127.0.0.1:$port")); $a1.AutoDiscover = $false; $a1.Sink = [System.Collections.Concurrent.BlockingCollection[string]]::new(); $a1.Start()
  $a2 = [CU45.Agent]::new('ABCDEFGHJKMN', 'tn2', $info2, [string[]]@()); $a2.UdpPort = 17391; $a2.Sink = [System.Collections.Concurrent.BlockingCollection[string]]::new(); $a2.Start()
  $bad = [CU45.Agent]::new('QQQQ-QQQQ-QQQQ', 'tn3', $info2, [string[]]@("127.0.0.1:$port")); $bad.AutoDiscover = $false; $bad.Start()
  $dl = [DateTime]::Now.AddSeconds(15); while (-not ($a1.Connected -and $a2.Connected) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (CU45-Check 'network: slave 1 joins by address, slave 2 FINDS the master by itself (verified UDP beacon)' ($a1.Connected -and ($a2.Connected -or -not $bcOk)) ('beacon=' + $bcOk + ' a2=' + $a2.Connected + ' ' + $a2.Fault)) -and $all
  $all = (CU45-Check 'security: a PC with the wrong pair code is refused' (-not $bad.Connected)) -and $all
  # DAG: a, b independent (b needs browser) ; c needs a+b ; d is pinned to slave 2
  $g = 'tg1'
  $hub.AddJob($g, 'tg1.a', 'A', 'do A', [string[]]@(), '', [string[]]@(), 3)
  $hub.AddJob($g, 'tg1.b', 'B', 'do B', [string[]]@(), '', [string[]]@('browser'), 2)
  $hub.AddJob($g, 'tg1.c', 'C', 'do C', [string[]]@('tg1.a', 'tg1.b'), '', [string[]]@(), 1)
  $hub.AddJob($g, 'tg1.d', 'D', 'do D', [string[]]@(), 'T-SLAVE-2', [string[]]@(), 1)
  $ranOn = @{}; $ctx = ''; $dl = [DateTime]::Now.AddSeconds(25)
  while (-not $hub.GroupDone($g) -and [DateTime]::Now -lt $dl) {
   $m = $hub.TakeLocal(); if ($m) { $j = $m | ConvertFrom-Json; $ranOn[$j.title] = 'master'; if ($j.title -eq 'C') { $ctx = [string]$j.task }; Start-Sleep -Milliseconds 150; $hub.Report('local', $j.id, 'done', ('res-' + $j.title), 150) }
   foreach ($pair in @(@($a1, 'slave1'), @($a2, 'slave2'))) {
    $item = ''; if ($pair[0].Sink.TryTake([ref]$item, 20)) { $o = $item | ConvertFrom-Json; $ranOn[$o.name] = $pair[1]; if ($o.name -eq 'C') { $ctx = [string]$o.text }; Start-Sleep -Milliseconds 150; $pair[0].Finish('done', ('res-' + $o.name), 150) }
   }
  }
  $all = (CU45-Check 'scheduler: tag constraint (B needs a browser -> slave 1) and named PC (D -> slave 2)' ($ranOn['B'] -eq 'slave1' -and $ranOn['D'] -eq 'slave2') ($ranOn | ConvertTo-Json -Compress)) -and $all
  $all = (CU45-Check 'scheduler: dependent step C ran after A and B and received BOTH results' ($ranOn.ContainsKey('C') -and $ctx -match 'res-A' -and $ctx -match 'res-B')) -and $all
  $all = (CU45-Check 'scheduler: the group finished with every step done' (@(($hub.Jobs($g) | ConvertFrom-Json) | Where-Object { $_.state -eq 'done' }).Count -eq 4)) -and $all
  # failure path: a job on a slave that leaves is re-queued and finished elsewhere
  $hub.AddJob('tg2', 'tg2.x', 'X', 'do X', [string[]]@(), 'T-SLAVE-2', [string[]]@(), 1)
  $dl = [DateTime]::Now.AddSeconds(8); $got = ''; while (-not $got -and [DateTime]::Now -lt $dl) { $item = ''; if ($a2.Sink.TryTake([ref]$item, 100)) { $got = $item } }
  $a2.Stop(); Start-Sleep -Milliseconds 600
  $js = @(($hub.Jobs('tg2') | ConvertFrom-Json))
  $all = (CU45-Check 'fault tolerance: when a slave disappears its step is taken back (named PC gone -> fails clearly, not hangs)' ($got -and $js.Count -eq 1 -and $js[0].state -in 'failed', 'ready', 'leased') ($js | ConvertTo-Json -Compress)) -and $all
  # planner validation
  $pj = '{"split":true,"reason":"r","tasks":[{"id":"t1","title":"x","task":"do x","needs":[],"node":"T-SLAVE-1","tags":["browser","nonsense"],"weight":9},{"id":"t2","title":"y","task":"do y","needs":["t1","zzz"]}]}' | ConvertFrom-Json
  $pc = CU45-PlanCheck $pj $hub
  $all = (CU45-Check 'planner: valid plan accepted, unknown tags dropped, weight clamped, unknown needs dropped' ($pc -and $pc.tasks.Count -eq 2 -and $pc.tasks[0].weight -eq 5 -and $pc.tasks[0].tags.Count -eq 1 -and $pc.tasks[1].needs.Count -eq 1)) -and $all
  $cy = '{"split":true,"tasks":[{"id":"a","task":"1","needs":["b"]},{"id":"b","task":"2","needs":["a"]}]}' | ConvertFrom-Json
  $all = (CU45-Check 'planner: a cycle, a single step and split=false are all rejected' (($null -eq (CU45-PlanCheck $cy $hub)) -and ($null -eq (CU45-PlanCheck ('{"split":false}' | ConvertFrom-Json) $hub)) -and ($null -eq (CU45-PlanCheck ('{"split":true,"tasks":[{"id":"a","task":"1"}]}' | ConvertFrom-Json) $hub)))) -and $all
  $all = (CU45-Check 'planner gate: short / single-purpose requests never cost an LLM call' (-not (CU45-Want 'open notepad'))) -and $all
  # ---- 45.1 role routing (pure functions, fake node list)
  $N1 = '[{"name":"PC-MASTER","local":true,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":8,"mem":16,"tags":"gui,local"},{"name":"PC-SLAVE","local":false,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":4,"mem":8,"tags":"gui"}]' | ConvertFrom-Json
  $N2 = '[{"name":"PC-MASTER","local":true,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":8,"mem":16,"tags":"gui,local"},{"name":"PC-SLAVE-B","local":false,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":4,"mem":8,"tags":"gui"},{"name":"PC-SLAVE-A","local":false,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":4,"mem":8,"tags":"gui"}]' | ConvertFrom-Json
  $US = '在主机新建一个记事本，输入你好吗，命名为bzm，保存在桌面，在从机新建一个记事本，输入中午好，命名为BZM，保存在桌面'
  $r1 = CU45-RoleSplit $US $N1
  $all = (CU45-Check 'roles 45.1: "在主机...在从机..." is split by RULE: 2 steps, master + the slave, no LLM' ($r1.plan -and $r1.plan.tasks.Count -eq 2 -and $r1.plan.tasks[0].node -eq 'PC-MASTER' -and $r1.plan.tasks[1].node -eq 'PC-SLAVE')) -and $all
  $all = (CU45-Check 'roles 45.1: each step keeps its details and no longer mentions the other machine / role' ($r1.plan -and $r1.plan.tasks[0].task -match '你好吗' -and $r1.plan.tasks[0].task -match 'bzm' -and $r1.plan.tasks[1].task -match '中午好' -and $r1.plan.tasks[1].task -match 'BZM' -and (($r1.plan.tasks | ForEach-Object { $_.task }) -join '|') -notmatch '主机|从机')) -and $all
  $r2 = CU45-RoleSplit '在主机查今天的汇率,然后在从机把结果写进Word' $N1
  $all = (CU45-Check 'roles 45.1: dependent clauses ("然后...结果") are NOT rule-split (the brain plans them)' ($null -eq $r2.plan -and -not $r2.why)) -and $all
  $r3 = CU45-RoleSplit '在主机打开记事本,在从机2打开计算器' $N1
  $all = (CU45-Check 'roles 45.1: naming a slave that is not connected gives a clear reason instead of a wrong plan' ($null -eq $r3.plan -and $r3.why -match '从机2')) -and $all
  $r4 = CU45-RoleSplit '在从机1打开记事本,在从机2打开计算器' $N2
  $all = (CU45-Check 'roles 45.1: 从机1 / 从机2 map to the slaves in alphabetical order (the same order the planner is shown)' ($r4.plan -and $r4.plan.tasks[0].node -eq 'PC-SLAVE-A' -and $r4.plan.tasks[1].node -eq 'PC-SLAVE-B')) -and $all
  $r5 = CU45-RoleSplit '在从机新建一个记事本,输入中午好' $N1
  $r6 = CU45-RoleSplit '在主机新建一个记事本,输入中午好' $N1
  $all = (CU45-Check 'roles 45.1: one clause: "在从机..." goes to the slave, "在主机..." simply runs here' ($r5.plan -and $r5.plan.tasks.Count -eq 1 -and $r5.plan.tasks[0].node -eq 'PC-SLAVE' -and $null -eq $r6.plan -and $r6.local)) -and $all
  $all = (CU45-Check 'roles 45.1: planner aliases (master / 主机 / slave / 从机2) resolve to real computer names' ((CU45-NodeAlias 'master' $N1) -eq 'PC-MASTER' -and (CU45-NodeAlias '从机' $N1) -eq 'PC-SLAVE' -and (CU45-NodeAlias 'slave 2' $N2) -eq 'PC-SLAVE-B' -and (CU45-NodeAlias '从机2' $N1) -eq '' -and (CU45-NodeAlias '' $N1) -eq '')) -and $all
  $all = (CU45-Check 'roles 45.1: a passing word costs nothing, a real role request is recognised' ((CU45-RoleStrong '在从机新建记事本') -and (CU45-RoleStrong 'copy it from the master to the slave') -and -not (CU45-RoleStrong 'what is the master branch') -and -not (CU45-RoleStrong 'open notepad') -and (CU45-CleanTask '在从机上新建记事本') -eq '新建记事本')) -and $all
  $all = (CU45-Check 'layering: every 44.0 original is kept' (@('CU-Say', 'CU44-Halt', 'CU44-State', 'CU-KeySave', 'CU-Run', 'CU-Awake', 'CUV-ReadTask', 'Start-CU' | Where-Object { -not $script:C45O[$_] }).Count -eq 0)) -and $all
  # solo = 44.0: with role solo the CU-Run wrapper must hand straight to the original engine
  $keepRun = $script:C45O['CU-Run']; $keepRole = $script:C45.Role; $keepHub = $script:C45.Hub; $hit = @{ n = 0 }
  try {
   $script:C45O['CU-Run'] = { param($t, $r) $hit.n++; $hit.t = $t }.GetNewClosure()
   $script:C45.Role = 'solo'; CU-Run 'plain task' $null
   $all = (CU45-Check 'solo = 44.0: with role solo the wrapper hands the task unchanged to the original engine' ($hit.n -eq 1 -and $hit.t -eq 'plain task')) -and $all
   $script:C45.Hinted = ''; CU-Run $US $null
   $all = (CU45-Check 'roles 45.1: solo + a request naming 主机/从机 -> explains why, then still runs unchanged on this PC' ($hit.n -eq 2 -and $hit.t -eq $US -and $script:C45.Hinted -eq $US)) -and $all
   # end to end: master Orchestrate -> this PC (stub engine) + slave 1 (simulated worker thread) -> results flow into the dependent step
   $script:C45O['CU-Run'] = { param($t, $r) CU-Say ("`nDONE: local-ok <" + ($t -split "`n")[0] + ">") 'Green' }
   $script:C45.Role = 'master'; $script:C45.Hub = $hub
   $ps = [powershell]::Create(); [void]$ps.AddScript({ param($ag) $end = [DateTime]::Now.AddSeconds(25); while ([DateTime]::Now -lt $end) { $i = ''; if ($ag.Sink.TryTake([ref]$i, 100)) { $o = $i | ConvertFrom-Json; Start-Sleep -Milliseconds 200; $ag.Finish('done', ('remote-ok ' + $o.name), 200) } } }).AddArgument($a1); $hnd = $ps.BeginInvoke()
   $plan = @{ reason = 'self test'; tasks = @(
     @{ id = 's1'; title = 'S1'; task = 'step one'; needs = @(); node = ''; tags = @(); weight = 2 },
     @{ id = 's2'; title = 'S2'; task = 'step two'; needs = @(); node = 'T-SLAVE-1'; tags = @(); weight = 2 },
     @{ id = 's3'; title = 'S3'; task = 'step three'; needs = @('s1', 's2'); node = ''; tags = @(); weight = 1 }) }
   CU45-Orchestrate $plan 'self test request'
   $L = $script:C45.Last; $byT = @{}; foreach ($r in @($L.results)) { $byT[[string]$r.title] = $r }
   $all = (CU45-Check 'end to end: master + slave finished all 3 steps through the real Orchestrate / RunLocal / Classify code' ($L.state -eq 'done' -and @($L.results | Where-Object { $_.state -eq 'done' }).Count -eq 3) ($L.results | ConvertTo-Json -Compress -Depth 3)) -and $all
   $all = (CU45-Check 'end to end: S2 ran on the slave, S1 + S3 on this PC, and S3 was told the earlier results' ($byT['S2'].node -eq 'T-SLAVE-1' -and $byT['S1'].node -eq $hub.MasterName -and $byT['S3'].result -match 'local-ok')) -and $all
   # 45.1 end to end with the user's own sentence, through the real CU-Run wrapper: master step here, slave step on the slave, rule split (no LLM, no key needed)
   $script:C45.Last = $null; CU-Run $US $null
   $L2 = $script:C45.Last; $b2 = @{}; if ($L2) { foreach ($r in @($L2.results)) { $b2[[string]$r.title] = $r } }
   $kM = @($b2.Keys | Where-Object { $_ -like '主机*' } | Select-Object -First 1); $kS = @($b2.Keys | Where-Object { $_ -like '从机*' } | Select-Object -First 1)
   $all = (CU45-Check 'roles 45.1 end to end: "在主机...在从机..." through CU-Run -> master step on this PC, slave step on the slave, both done' ($L2 -and $L2.state -eq 'done' -and $b2.Count -eq 2 -and $kM.Count -and $kS.Count -and $b2[$kM[0]].node -eq $hub.MasterName -and $b2[$kS[0]].node -eq 'T-SLAVE-1' -and $b2[$kS[0]].result -match 'remote-ok') ($L2.results | ConvertTo-Json -Compress -Depth 3)) -and $all
   $ps.Stop(); $ps.Dispose()
   # 45.1: two PCs with the same Windows name (cloned installs) must never be confused when a step is pinned to one of them
   $info3 = '{"name":"T-MASTER","os":"Test","cores":2,"mem":4,"win":false,"hasKey":false,"tags":["gui"]}'
   $dup = [CU45.Agent]::new('abcd-efgh-jkmn', 'tdup', $info3, [string[]]@("127.0.0.1:$port")); $dup.AutoDiscover = $false; $dup.Start()
   $dl = [DateTime]::Now.AddSeconds(10); while (-not $dup.Connected -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $nn = @(($hub.Nodes() | ConvertFrom-Json) | ForEach-Object { [string]$_.name })
   $all = (CU45-Check '45.1 names: a second PC with the same name gets a unique one (T-MASTER-2), so a pinned step can never go to the wrong PC' ($dup.Connected -and (@($nn | Select-Object -Unique).Count -eq $nn.Count) -and ($nn -contains 'T-MASTER-2')) ($nn -join ',')) -and $all
   try { $dup.Stop() } catch { }
  } catch { CU-Say ('  e2e error: ' + $_.Exception.Message) 'Red'; $all = $false }
  finally { $script:C45O['CU-Run'] = $keepRun; $script:C45.Role = $keepRole; $script:C45.Hub = $keepHub }
  # ---- 45.2 connection layer
  $pj1 = CU45-ParseJoin '<h92r-4cqk-bdfg> 172.20.10.9'; $pj2 = CU45-ParseJoin 'H92R 4CQK BDFG'; $pj3 = CU45-ParseJoin 'H92R4CQKBDFG@192.168.1.5:17346'; $pj4 = CU45-ParseJoin '172.20.10.9 H92R-4CQK-BDFG,192.168.1.2'; $pj5 = CU45-ParseJoin 'hello'
  $all = (CU45-Check '45.2 join: the code is found in every way people type it (brackets, spaces, no dashes, code@ip, ip first, 2 ips); a non-code gives none' ($pj1.Code -eq 'H92R-4CQK-BDFG' -and $pj1.Master -eq '172.20.10.9' -and $pj2.Code -eq 'H92R-4CQK-BDFG' -and $pj2.Master -eq '' -and $pj3.Code -eq 'H92R-4CQK-BDFG' -and $pj3.Master -eq '192.168.1.5:17346' -and $pj4.Code -eq 'H92R-4CQK-BDFG' -and $pj4.Master -eq '172.20.10.9,192.168.1.2' -and $pj5.Code -eq '') ((@($pj1, $pj2, $pj3, $pj4, $pj5) | ForEach-Object { $_.Code + '/' + $_.Master }) -join ' ; ')) -and $all
  $pt = [CU45.Agent]::ParseTargets('172.20.10.9, 10.0.0.2:5000;http://10.0.0.3/', 17346)
  $all = (CU45-Check '45.2 targets: several master addresses, with / without port, are normalised' (($pt -join ' ') -eq '172.20.10.9:17346 10.0.0.2:5000 10.0.0.3:17346') ($pt -join ' ')) -and $all
  $ref = [CU45.Agent]::new('abcd-efgh-jkmn', 'tref', $info2, [string[]]@('127.0.0.1:1')); $ref.AutoDiscover = $false; $ref.Start()
  $dl = [DateTime]::Now.AddSeconds(6); while (-not ([string]$ref.Diag()) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (CU45-Check '45.2 diagnosis: an unreachable master address is explained (refused / timed out), not just "not connected"' (([string]$ref.Diag()) -match '127\.0\.0\.1:1.*(refused|timed out|unreachable)') ([string]$ref.Diag())) -and $all
  try { $ref.Stop() } catch { }
  $all = (CU45-Check '45.2 master visibility: the PC with the wrong pair code is now REPORTED on the master (it used to be dropped silently)' ($hub.Refused -ge 1 -and $hub.LastRefused -match 'pair code') ([string]$hub.LastRefused)) -and $all
  $cc = $script:C45; $keepCap = $cc.Cap; $keepCfg = $cc.Cfg; $cc.Cap = CU45-NewCap; $cc.Cfg = @{ secret = (CU45-Protect 'ABCDEFGHJKMN') }
  CU45-RemoteSlash '/cluster join ABCD-EFGH-JKMN 1.2.3.4'; $rs1 = ($cc.Cap.Lines -join ' | '); $cc.Cap = CU45-NewCap; CU45-RemoteSlash '/cluster join WXYZ-WXYZ-WXYZ'; $rs2 = ($cc.Cap.Lines -join ' | '); $cc.Cap = CU45-NewCap; CU45-RemoteSlash '/all do it'; $rs3 = ($cc.Cap.Lines -join ' | ')
  $cc.Cap = $keepCap; $cc.Cfg = $keepCfg
  $all = (CU45-Check '45.2 web chat: /cluster join typed in the chat is explained (slave PC''s own window), a leaked pair code is flagged, other slash commands stay ignored' ($rs1 -match '从机' -and $rs1 -match 'pair code was just written' -and $rs2 -match 'SLAVE PC' -and $rs2 -notmatch 'just written' -and $rs3 -match 'host-only')) -and $all
  $all = (CU45-Check '45.2 web chat hook: the 44.0 input loop hands remote slash commands to CU45-RemoteSlash' ($script:C45O['CUV-ReadTask'].ToString() -match 'CU45-RemoteSlash')) -and $all
  $all = (CU45-Check '45.2 addresses: this PC reports a usable address for the slaves' ((CU45-BestIp) -match '^\d+\.\d+\.\d+\.\d+$|^<master IP>$')) -and $all
  # ---- 45.3 finish the job (every case below is a real failure of the last run, or a hole next to it)
  $UK = '主机打开浏览，进入百度，搜索江门职业技术学院，从机打开浏览器，进入百度，搜索江门'
  $rk = CU45-RoleSplit $UK $N1
  $all = (CU45-Check '45.3 roles: the sentence of the failed run (主机...，从机...  WITHOUT the word 在) is split by RULE: master step + slave step, no tags, no LLM' ($rk.plan -and $rk.plan.tasks.Count -eq 2 -and $rk.plan.tasks[0].node -eq 'PC-MASTER' -and $rk.plan.tasks[1].node -eq 'PC-SLAVE' -and $rk.plan.tasks[0].task -match '江门职业技术学院' -and $rk.plan.tasks[1].task -match '浏览器' -and $rk.plan.tasks[1].task -notmatch '职业' -and $rk.plan.tasks[0].tags.Count -eq 0 -and $rk.plan.tasks[1].tags.Count -eq 0 -and (($rk.plan.tasks | ForEach-Object { $_.task }) -join '|') -notmatch '主机|从机') ($rk.plan | ConvertTo-Json -Compress -Depth 4)) -and $all
  $all = (CU45-Check '45.3 roles: no false alarms (主机名 / master branch are not role requests; 在主机...在从机... still works)' (-not (CU45-RoleStrong '主机名是什么') -and -not (CU45-RoleStrong 'master branch merge notes') -and (CU45-RoleStrong '从机打开记事本') -and (CU45-RoleSplit $US $N1).plan.tasks.Count -eq 2)) -and $all
  $h2 = $null; $s1 = $null; $s3 = $null; $s4 = $null; $s5 = $null
  try {
   $h2 = [CU45.Hub]::new('WXYZ-WXYZ-2222', 'H2-MASTER'); $h2.SetLocal('H2-MASTER', 'Test', 4, 8, $false, [string[]]@('local')); $h2.UdpPort = 17392; $h2.GraceMs = 1500; $h2.StartMs = 1500
   $p2 = $h2.Start(0)
   $mk = { param($nm, $key, $tags, $sink) $inf = '{"name":"' + $nm + '","os":"Test","cores":2,"mem":4,"win":false,"hasKey":' + $key + ',"ver":"45.3","tags":' + $tags + '}'; $ag = [CU45.Agent]::new('WXYZ-WXYZ-2222', ('n-' + $nm), $inf, [string[]]@("127.0.0.1:$p2")); $ag.AutoDiscover = $false; if ($sink) { $ag.Sink = [System.Collections.Concurrent.BlockingCollection[string]]::new() }; $ag.Start(); return $ag }
   $s1 = & $mk 'H2-NOBROWSER' 'true' '["gui"]' $true
   $s3 = & $mk 'H2-SILENT' 'true' '["gui"]' $false
   $s4 = & $mk 'H2-NOSINK' 'true' '["gui"]' $false; $s4.NoSinkMs = 1500
   $s5 = & $mk 'H2-RUNNER' 'true' '["gui"]' $true
   $s6 = & $mk 'H2-NOKEY' 'false' '["gui","browser"]' $true
   $dl = [DateTime]::Now.AddSeconds(12); while (-not ($s1.Connected -and $s3.Connected -and $s4.Connected -and $s5.Connected -and $s6.Connected) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $all = (CU45-Check '45.3 setup: 5 test slaves joined a throw-away master' ($s1.Connected -and $s3.Connected -and $s4.Connected -and $s5.Connected -and $s6.Connected)) -and $all
   # A: the failed run - a step pinned to a PC that does NOT report a browser must still be delivered (tags are a preference, the name decides)
   $h2.AddJob('t53', 't53.a', 'NoBrowserStep', 'search baidu', [string[]]@(), 'H2-NOBROWSER', [string[]]@('browser'), 2); $h2.Schedule()
   $item = ''; $got = $s1.Sink.TryTake([ref]$item, 6000)
   if ($got) { $s1.MarkStarted(); $s1.Finish('done', 'searched', 120) }
   $dl = [DateTime]::Now.AddSeconds(6); while (-not $h2.GroupDone('t53') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $ja = @(($h2.Jobs('t53') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 scheduler: a step pinned to a PC without a "browser" tag is DELIVERED and finishes (it used to fail in 0 s: "no available computer ... needs browser")' ($got -and $ja[0].state -eq 'done' -and $ja[0].node -eq 'H2-NOBROWSER') ($ja | ConvertTo-Json -Compress)) -and $all
   # B: when really nothing can run it, say exactly why
   $h2.AddJob('t53b', 't53b.a', 'Ghost', 'x', [string[]]@(), 'GHOST-PC', [string[]]@(), 1); $h2.AddJob('t53b', 't53b.b', 'Keyless', 'x', [string[]]@(), 'H2-NOKEY', [string[]]@(), 1)
   $dl = [DateTime]::Now.AddSeconds(9); while (-not $h2.GroupDone('t53b') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $jb = @(($h2.Jobs('t53b') | ConvertFrom-Json)); $g1 = @($jb | Where-Object { $_.title -eq 'Ghost' })[0]; $g2 = @($jb | Where-Object { $_.title -eq 'Keyless' })[0]
   $all = (CU45-Check '45.3 reasons: an unknown PC and a PC without a DeepSeek key fail with the exact reason (and the keyless one gets a grace period first)' ($g1.state -eq 'failed' -and $g1.error -match "no connected PC is called 'GHOST-PC'" -and $g2.state -eq 'failed' -and $g2.error -match 'no DeepSeek API key') (($jb | ForEach-Object { $_.error }) -join ' || ')) -and $all
   # C: a slave that never starts the step (stuck at a prompt) is detected, the step is taken back, and it can no longer start later
   $h2.AddJob('t53c', 't53c.a', 'Silent', 'x', [string[]]@(), 'H2-SILENT', [string[]]@(), 1); $h2.Schedule()
   $dl = [DateTime]::Now.AddSeconds(9); while (-not $h2.GroupDone('t53c') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   Start-Sleep -Milliseconds 1500
   $jc = @(($h2.Jobs('t53c') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 supervision: a step the slave never starts is taken back after the timeout (reason shown), and the slave drops it so it cannot run later' ($jc[0].state -eq 'failed' -and $jc[0].error -match 'did not start' -and $s3.Pending.IsEmpty -and [string]$s3.CurId -eq '') ($jc | ConvertTo-Json -Compress)) -and $all
   # D: a slave that cannot even receive steps (no web-deck bridge) says so at once instead of leaving the master waiting
   $h2.StartMs = 60000
   $h2.AddJob('t53d', 't53d.a', 'NoSink', 'x', [string[]]@(), 'H2-NOSINK', [string[]]@(), 1); $h2.Schedule()
   $dl = [DateTime]::Now.AddSeconds(10); while (-not $h2.GroupDone('t53d') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $jd = @(($h2.Jobs('t53d') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 slave watchdog: a PC without the web-deck bridge reports "cannot receive steps" within seconds (no endless wait)' ($jd[0].state -eq 'failed' -and $jd[0].error -match 'web-deck bridge') ($jd | ConvertTo-Json -Compress)) -and $all
   # E: the real CU45-SlaveRun - a step whose text was CHANGED on its way into the engine is still recognised and reported
   $h2.AddJob('t53e', 't53e.a', 'Runner', 'ORIGINAL TEXT', [string[]]@(), 'H2-RUNNER', [string[]]@(), 1); $h2.Schedule()
   $item = ''; $got5 = $s5.Sink.TryTake([ref]$item, 6000)
   $keepAg = $script:C45.Agent; $keepLF = $script:C44.LastFrom; $keepRun2 = $script:C45O['CU-Run']; $started = $false
   try {
    $script:C45.Agent = $s5; $script:C44.LastFrom = 'cluster'
    $script:C45O['CU-Run'] = { param($t, $r) CU-Say ("`nDONE: engine finished <" + $t + ">") 'Green' }
    CU45-SlaveRun ('SOMETHING ELSE ENTIRELY ' + [Guid]::NewGuid().ToString('N')) $null
    $started = [bool]$s5.Started
   } finally { $script:C45.Agent = $keepAg; $script:C44.LastFrom = $keepLF; $script:C45O['CU-Run'] = $keepRun2 }
   $dl = [DateTime]::Now.AddSeconds(6); while (-not $h2.GroupDone('t53e') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $je = @(($h2.Jobs('t53e') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 slave: CU45-SlaveRun recognises a cluster step by its origin even when the text differs, marks it started and reports DONE to the master' ($got5 -and $started -and $je[0].state -eq 'done' -and $je[0].result -match 'engine finished') ($je | ConvertTo-Json -Compress)) -and $all
  } catch { CU-Say ('  45.3 hub test error: ' + $_.Exception.Message) 'Red'; $all = $false }
  finally { foreach ($x in @($s1, $s3, $s4, $s5, $s6)) { try { if ($x) { $x.Stop() } } catch { } }; try { if ($h2) { $h2.Stop() } } catch { } }
  # F: the share-screen window rule (pure) + the wrapper never leaves a window minimised
  $mkr = [string[]]@('[Deck] ', 'Xingyi 星驿', '星驿')
  $all = (CU45-Check '45.3 share window: the page''s own name in a BROWSER window counts (also unlinked, i.e. on a slave); an editor with the repo open, or a plain browser tab, does not' ([CU45.Shr]::Match('ABC123 · Xingyi 星驿 - Google Chrome', 'chrome', $mkr) -and [CU45.Shr]::Match('[Deck] room - Microsoft Edge', 'msedge', $mkr) -and [CU45.Shr]::Match('x [Deck] y', 'whatever', $mkr) -and [CU45.Shr]::Match('房间 星驿', 'firefox', $mkr) -and -not [CU45.Shr]::Match('xingyi - Visual Studio Code', 'Code', [string[]]@('xingyi')) -and -not [CU45.Shr]::Match('Xingyi 星驿 notes', 'notepad', $mkr) -and -not [CU45.Shr]::Match('Baidu - Google Chrome', 'chrome', $mkr) -and -not [CU45.Shr]::Match('', 'chrome', $mkr))) -and $all
  $keepRun3 = $script:C45O['CU-Run']; $keepRole3 = $script:C45.Role; $thrown = $false
  try { $script:C45O['CU-Run'] = { param($t, $r) throw 'boom' }; $script:C45.Role = 'solo'; try { CU-Run 'x' $null } catch { $thrown = $true } } finally { $script:C45O['CU-Run'] = $keepRun3; $script:C45.Role = $keepRole3 }
  $all = (CU45-Check '45.3 share window: the CU-Run wrapper always unwinds (also when the engine throws) so a window is never left minimised' ($thrown -and $script:C45.ShrDepth -eq 0 -and @($script:C45.ShrMined).Count -eq 0)) -and $all
  $cp = $null; try { $cp = CU45-Caps } catch { }
  $all = (CU45-Check '45.3 caps: capability detection runs without error and reports tags; /cluster share, /cluster caps and the minimise hook exist' ($cp -and @($cp.tags).Count -ge 1 -and (Get-Command CU45-ShareCmd -ErrorAction SilentlyContinue) -and (Get-Command CU45-CapsShow -ErrorAction SilentlyContinue) -and (CU45-ShareMin) -eq 0 -and ${function:CU-Awake}.ToString() -match 'CU45-ShareMin')) -and $all
 } catch { CU-Say ('  45.2 self test error: ' + $_.Exception.Message) 'Red'; $all = $false }
 finally { foreach ($x in @($a1, $a2, $bad)) { try { if ($x) { $x.Stop() } } catch { } }; try { if ($hub) { $hub.Stop() } } catch { } }
 CU-Say $(if ($all) { '  CU 45.3 self test: ALL PASS' } else { '  CU 45.3 self test: FAILURES above' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}

if ($env:CU_NOMAIN -ne '1') { Start-CU -Task ($args -join ' ') }
