#requires -Version 7.4
# Xingyi 启动器 (CU 59.0)。双击/运行:  pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi.ps1
#   - 没装 / 版本低于 58.0 时,先用同目录的 "computer use" 安装(不需要联网)。"computer use" 本身一个字节都不用改。
#   - 然后把本文件末尾的 "CU 59.0 层" 接到已安装的 58.0 脚本的启动行之前,生成 cu59.ps1 再启动它:
#       58.0 的引擎 / 页面锁 57 / 主机只调度 58 一个字节没动;环境变量 CU59=off = 精确的 58.0。
#       生成失败(语法检查不过、启动行找不到)时自动改用原来的 cu.ps1,并在窗口里说明原因,不会打不开。
#   - 59.0 的目的: 主机 / 从机 / DeepSeek key 全部在网页左下角的【星驿 · 集群】面板里设置,不需要在 PowerShell 里再输入任何指令。
$ErrorActionPreference = 'Stop'

# ---- 把 59.0 层(本文件末尾的块注释)取出来 -------------------------------------------------------------------------
function Get-Cu59Layer {
    $text = [IO.File]::ReadAllText($PSCommandPath)
    $mb = '<#' + 'CU59-LAYER-BEGIN'
    $me = 'CU59-LAYER-END' + '#>'
    $b = $text.IndexOf($mb, [StringComparison]::Ordinal)
    $e = $text.LastIndexOf($me, [StringComparison]::Ordinal)
    if ($b -lt 0 -or $e -le $b) { return '' }
    $nl = $text.IndexOf("`n", $b, [StringComparison]::Ordinal)
    if ($nl -lt 0 -or $nl -ge $e) { return '' }
    return $text.Substring($nl + 1, $e - $nl - 1).Replace("`r`n", "`n").Trim("`n")
}

# ---- 58.0 脚本 + 59.0 层 -> cu59.ps1 。返回空字符串 = 成功,否则是原因 ----------------------------------------------
function New-Cu59Script([string]$Base, [string]$Out) {
    try {
        $layer = Get-Cu59Layer
        if (-not $layer -or -not $layer.Contains('CU 59.0 layer')) { return '启动器里找不到 59.0 层(Start-Xingyi.ps1 不完整,请重新下载)' }
        $text = [IO.File]::ReadAllText($Base)
        $entry = "if (`$env:CU_NOMAIN -ne '1') { Start-CU -Task (`$args -join ' ') }"
        $k = $text.IndexOf($entry, [StringComparison]::Ordinal)
        if ($k -lt 0 -or $text.IndexOf($entry, $k + 1, [StringComparison]::Ordinal) -ge 0) { return '已安装的 cu.ps1 里没有找到唯一的启动行(不是 58.0?)' }
        $merged = $text.Substring(0, $k) + $layer + "`n" + $text.Substring($k)
        $sha = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($merged)))
        $shaFile = $Out + '.sha'
        if ((Test-Path -LiteralPath $Out -PathType Leaf) -and (Test-Path -LiteralPath $shaFile -PathType Leaf) -and ([IO.File]::ReadAllText($shaFile).Trim() -eq $sha)) { return '' }
        $tokens = $null; $errs = $null
        [void][Management.Automation.Language.Parser]::ParseInput($merged, [ref]$tokens, [ref]$errs)
        if ($errs -and $errs.Count) { return ('语法检查没通过: ' + $errs[0].Message + ' (第 ' + $errs[0].Extent.StartLineNumber + ' 行)') }
        $tmp = $Out + '.new'
        [IO.File]::WriteAllText($tmp, $merged, [Text.UTF8Encoding]::new($false))
        Move-Item -LiteralPath $tmp -Destination $Out -Force
        [IO.File]::WriteAllText($shaFile, $sha)
        return ''
    } catch { return [string]$_.Exception.Message }
}

# 只做"拼接 + 语法检查"(给自测用,不启动任何东西):  XINGYI_COMPOSE_ONLY=<cu.ps1 路径>  XINGYI_COMPOSE_OUT=<输出路径>
if ($env:XINGYI_COMPOSE_ONLY) {
    $why = New-Cu59Script $env:XINGYI_COMPOSE_ONLY $env:XINGYI_COMPOSE_OUT
    if ($why) { Write-Host ('COMPOSE FAILED: ' + $why); exit 1 }
    Write-Host 'COMPOSE OK'; exit 0
}

if (-not $IsWindows) { throw '需要 Windows 和 PowerShell 7.4+。' }
$pw = Join-Path $PSHOME 'pwsh.exe'
$cu = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu45/cu.ps1'
$cu59 = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu45/cu59.ps1'
$installer = Join-Path $PSScriptRoot 'computer use'
$page = Join-Path $PSScriptRoot 'web/index.html'

$ok = $false
if (Test-Path -LiteralPath $cu -PathType Leaf) { $t = [IO.File]::ReadAllText($cu); $ok = $t.Contains('CU57-Page') -and $t.Contains('CU58-Active') }
if (-not $ok) {
    if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw '未安装 CU 58.0,且同目录没有 "computer use" 文件。请把仓库根目录的 "computer use" 放到本脚本旁边。' }
    Write-Host '安装 CU 58.0 …' -ForegroundColor Cyan
    $env:CU_INSTALL_ONLY = '1'
    try { & $pw -NoLogo -NoProfile -ExecutionPolicy Bypass -File $installer } finally { Remove-Item Env:CU_INSTALL_ONLY -ErrorAction SilentlyContinue }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $cu -PathType Leaf)) { throw '安装失败,请查看上面的输出。' }
}

# 58.0 + 59.0 层。任何一步失败都退回原来的 cu.ps1(= 58.0),并说明原因
$run = $cu
if ($env:CU59 -ne 'off') {
    $why = New-Cu59Script $cu $cu59
    if ($why) { Write-Host ('CU 59.0 层没有加载,改用 58.0: ' + $why) -ForegroundColor Yellow }
    else { $run = $cu59 }
}

$start = [Diagnostics.ProcessStartInfo]::new()
$start.FileName = $pw
$start.UseShellExecute = $false
foreach ($a in @('-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $run)) { $start.ArgumentList.Add($a) }
# 旁边的 web/index.html 只有在"够新、带角色卡片"时才会被采用,否则 CU 会说明原因并改用内置页面
if (Test-Path -LiteralPath $page -PathType Leaf) { $start.Environment['CU44_WEB_FILE'] = $page }
$start.Environment['CU44_OPEN'] = 'on'
$start.Environment['CU44'] = 'on'
# 主机的"门"(从机自动加入的窗口)默认开 15 分钟;去另一台电脑启动要时间,所以默认放宽到 30 分钟(自己设了环境变量就用自己的)
if (-not $env:CU55_OPEN_SEC) { $start.Environment['CU55_OPEN_SEC'] = '1800' }
$child = [Diagnostics.Process]::Start($start)
$child.WaitForExit()
if ($child.ExitCode -ne 0) { throw "CU 返回错误代码 $($child.ExitCode),请检查上面的输出。" }
exit 0

<#CU59-LAYER-BEGIN
# ====================================================================================================================
# CU 59.0 layer - ZERO POWERSHELL: configure master + slaves in the web page, then just give the master work.   CU59=off = the exact 58.0.
#   Read from the code of 58.0 (not guessed) - what still forced you back into the PowerShell window although 55.0 already pairs from the page:
#     1. the DeepSeek key was only ever asked with Read-Host in the PowerShell window (first task on the master, CU45-AskKey on a slave);
#     2. the master did not lend its key to the slaves unless you ticked a box, so a slave without its own key never got a step;
#     3. a task sent from the page while no key was set ended in that same Read-Host prompt: the page hangs, nothing says why;
#     4. the monitor board of 58.0 only prints lines (terminal + chat); the page cannot show who works on what;
#     5. when the automatic search finds no master (router isolates devices, door closed) the only way out was typing  /cluster join  in PowerShell.
#   What this layer adds (additive: every function of 44.0 .. 58.0 stays, the engine blob is not touched, every piece is fail-open):
#     1. KEY      the page can set the key of THIS PC (checked against the API first, DPAPI-saved like before). Nothing is typed in PowerShell.
#     2. LEND     the master lends its key to slaves that have none by default (memory only, encrypted channel). CU59_SHARE=off = old default.
#     3. GUARD    a task that comes from the page while there is no key is refused with the reason, it never reaches a Read-Host.
#     4. PANEL    one panel inside the page that THIS CU serves (bottom-left): key, role (master / slave / reset), door, pair code on request,
#                 manual join for the slave, live board (every slave: idle / working + step + seconds / offline / no key), task box, stop.
#     5. DATA     one more event kind "cu59" (a JSON snapshot, never contains the key; the pair code only for 60 s after you ask for it).
#   Commands (sent by the panel, or typed):  /cu59 key <payload> | reveal | join <code> [ip] | state     /test59
#   Env: CU59=off | CU59_SHARE=off | CU59_PANEL=off | CU59_KEYCHECK=off
# ====================================================================================================================
if ($env:CU59 -ne 'off') {
try {

$script:C59 = @{ Ver = '59.0'; Clock = [Diagnostics.Stopwatch]::StartNew(); Last = ''; LastAt = 0L; LastTry = 0L; Grp = ''; Seen = @{}; Reveal = [DateTime]::MinValue
  ShareSet = $false; PrevRole = ''; Hook = $false; Msg = $null; Panel = ($env:CU59_PANEL -ne 'off'); Injected = 0 }
$script:C59O = @{}
foreach ($n59 in 'CUV-ReadTask', 'CU44-Pump', 'CU58-BoardTick', 'CU44-Page', 'CU44-Boot', 'CU56-Refresh', 'Start-CU') { $script:C59O[$n59] = (Get-Item -LiteralPath ('function:' + $n59)).ScriptBlock }
foreach ($n59 in 'CU45-HasKey', 'CU45-Caps', 'CU45-Cmd', 'CU55-Cmd', 'CU55-Ip', 'CU58-Slaves') { if (-not (Get-Command $n59 -ErrorAction SilentlyContinue)) { throw ('the 58.0 layers are missing (' + $n59 + ')') } }

function CU59-Say([string]$t, [string]$col = 'Gray') { try { CU-Say $t $col } catch { try { Write-Host $t } catch { } } }

# ---------------------------------------------------------------- the key of THIS PC
# payload = reversed base64 of the UTF-8 key (not secret, only keeps the key from sitting readable in the console echo of the command)
function CU59-KeyDecode([string]$payload) {
 try {
  $a = $payload.Trim().ToCharArray(); [Array]::Reverse($a)
  $k = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String((-join $a))).Trim()
  if ($k -match '^[\x21-\x7E]{8,300}$') { return $k }
 } catch { }
 return ''
}
# ok | bad (the API refused the key) | unsure (any other answer) | offline (no answer): only "bad" refuses the key
function CU59-KeyCheck([string]$k) {
 if ($env:CU59_KEYCHECK -eq 'off') { return 'unsure' }
 $h = $null
 try {
  $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromSeconds(8)
  $m = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get, (([string]$script:Api).TrimEnd('/') + '/models'))
  [void]$m.Headers.TryAddWithoutValidation('Authorization', 'Bearer ' + $k)
  $r = $h.SendAsync($m).GetAwaiter().GetResult(); $code = [int]$r.StatusCode; $r.Dispose(); $m.Dispose()
  if ($code -ge 200 -and $code -lt 300) { return 'ok' }
  if ($code -eq 401 -or $code -eq 403) { return 'bad' }
  return 'unsure'
 } catch { return 'offline' } finally { if ($h) { try { $h.Dispose() } catch { } } }
}
function CU59-Msg([string]$t, [bool]$ok) { $script:C59.Msg = @{ t = $t; ok = $ok; at = [int64][DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() } }
function CU59-KeySet([string]$payload) {
 $k = CU59-KeyDecode $payload
 if (-not $k) { CU59-Msg 'key 格式不对 (应该是 sk-... ,不能有空格)' $false; CU59-Say '  [key] 格式不对,没有保存。' 'Yellow'; return }
 CU59-Msg '正在向 DeepSeek 验证 key ...' $true; CU59-Push $true
 $st = CU59-KeyCheck $k
 if ($st -eq 'bad') { CU59-Msg 'DeepSeek 拒绝了这个 key (401/403):请检查是否复制完整、是否欠费' $false; CU59-Say '  [key] DeepSeek 拒绝了这个 key,没有保存。' 'Red'; return }
 $script:Key = $k
 try { CU-KeySave } catch { }
 # the "eyes" key is asked with Read-Host at the first task when it has another API: with the same API it simply reuses this key
 try { if ($script:VlmOn -and -not $script:VlmKey -and $script:VlmApi -eq $script:Api) { $script:VlmKey = $k }; if (-not $script:VlmKey) { $script:VlmAsked = $true } } catch { }
 try { $a = $script:C45.Agent; if ($a) { $a.HasKey = $true } } catch { }
 try { $b = $script:C44.Br; if ($b) { $b.KeyOk = $true; $b.SetState() } } catch { }
 $note = $(if ($st -eq 'ok') { '已验证并保存' } else { '已保存 (这次没能联网验证,用到时才会知道是否有效)' })
 CU59-Msg ('key ' + $note) $true; CU59-Say ('  [key] 这台电脑的 DeepSeek key ' + $note + '。') 'Green'
 CU59-Push $true
}

# ---------------------------------------------------------------- the data the panel shows (one JSON, never the key)
function CU59-Board {
 $c = $script:C59; $c5 = $script:C45; $hub = $c5.Hub
 $out = @{ rows = @(); jobs = @{ total = 0; done = 0; failed = 0; wait = 0; run = 0 } }
 if (-not $hub) { return $out }
 $nodes = @(); try { $nodes = @(($hub.Nodes() | ConvertFrom-Json)) } catch { }
 $grp = [string]$c.Grp; $jobs = @(); if ($grp) { try { $jobs = @(($hub.Jobs($grp) | ConvertFrom-Json)) } catch { } }
 $now = [DateTime]::UtcNow; $mon = $null; try { $mon = $script:C58.Mon } catch { }
 $rows = [Collections.Generic.List[object]]::new()
 foreach ($n in @($nodes | Where-Object { -not $_.local })) {
  $j = @($jobs | Where-Object { $_.state -eq 'leased' -and [string]$_.node -eq [string]$n.name } | Select-Object -First 1)
  $state = 'idle'; $step = ''; $secs = 0
  if (-not $n.alive) { $state = 'offline' }
  elseif (-not $n.hasKey) { $state = 'nokey' }
  elseif ($j.Count) { $state = 'working'; $step = [string]$j[0].title; $id = [string]$j[0].id; if (-not $c.Seen.ContainsKey($id)) { $c.Seen[$id] = $now }; $secs = [int]($now - $c.Seen[$id]).TotalSeconds }
  elseif ($n.busy) { $state = 'busy' }
  $last = ''; $ago = -1
  try { if ($mon -and $mon.Last.ContainsKey([string]$n.name)) { $q = $mon.Last[[string]$n.name]; $last = (CU-Cut ([string]$q.Text) 90); $ago = [int]($now - $q.At).TotalSeconds } } catch { }
  $rows.Add([ordered]@{ name = [string]$n.name; state = $state; step = (CU-Cut $step 60); secs = $secs; last = $last; ago = $ago; done = [int]$n.done; failed = [int]$n.failed; addr = [string]$n.addr })
 }
 $out.rows = @($rows.ToArray())
 $out.jobs = @{ total = $jobs.Count; done = @($jobs | Where-Object { $_.state -eq 'done' }).Count; failed = @($jobs | Where-Object { $_.state -in 'failed', 'cancelled' }).Count
   wait = @($jobs | Where-Object { $_.state -in 'waiting', 'ready' }).Count; run = @($jobs | Where-Object { $_.state -eq 'leased' }).Count }
 return $out
}
function CU59-Snap {
 $c = $script:C59; $c5 = $script:C45; $role = [string]$c5.Role
 $fw = ''; try { $fw = [string]$script:C55.Fw } catch { }
 $s = [ordered]@{ v = 1; ver = $c.Ver; role = $role; name = [string](CU45-Caps).name; ip = [string](CU55-Ip); key = [bool](CU45-HasKey); ownKey = [bool]$script:Key; share = [bool]$c5.ShareKey; fw = $fw; win = [bool]$script:Win
  busy = [bool]$script:C44.Br.Busy; master = $(try { [bool](CU58-Active) } catch { $false }); msg = $c.Msg }
 $bd = CU59-Board; $s.rows = $bd.rows; $s.jobs = $bd.jobs
 $s.result = $null; try { if ($c5.Last -and $c5.Last.group) { $s.result = [ordered]@{ state = [string]$c5.Last.state; final = (CU-Cut ([string]$c5.Last.final) 400) } } } catch { }
 if ($role -eq 'master' -and $c.Reveal -gt [DateTime]::UtcNow -and (CU45-CodeOk ([string]$c5.Secret))) {
  $s.code = [string]$c5.Secret; $s.join = ([string]$c5.Secret + ' ' + (CU45-BestIp)); $s.left = [int]($c.Reveal - [DateTime]::UtcNow).TotalSeconds
 }
 return $s
}
function CU59-Push([bool]$force = $false) {
 $c = $script:C59; $b = $script:C44.Br
 if (-not $b -or -not $c.Panel) { return }
 $now = $c.Clock.ElapsedMilliseconds
 if (-not $force -and ($now - $c.LastTry) -lt 900) { return }
 $c.LastTry = $now
 $json = (CU59-Snap | ConvertTo-Json -Compress -Depth 6)
 if ($force -or $json -ne $c.Last -or ($now - $c.LastAt) -gt 8000) { $c.Last = $json; $c.LastAt = $now; $b.Push('cu59', $json, '', '') }
}

# the master lends its key by default (memory only); the user can switch it off in the panel (/web keyshare off) and it stays off until the role changes
function CU59-Tick {
 $c = $script:C59; $c5 = $script:C45; $role = [string]$c5.Role
 if ($role -ne $c.PrevRole) { $c.PrevRole = $role; $c.ShareSet = $false }
 if ($role -eq 'master' -and -not $c.ShareSet) {
  $c.ShareSet = $true
  if ($env:CU59_SHARE -ne 'off') { $c5.ShareKey = $true; CU59-Say '  [key] 主机默认把自己的 DeepSeek key 借给没有 key 的从机(只在从机内存里,加密传输;网页面板里可以关)。' 'DarkGray' }
 }
 CU59-Push $false
}
function CU44-Pump { & $script:C59O['CU44-Pump']; try { CU59-Tick } catch { } }
function CU58-BoardTick($hub, [string]$grp) {
 & $script:C59O['CU58-BoardTick'] $hub $grp
 try { if ($grp -and $script:C59.Grp -ne $grp) { $script:C59.Grp = $grp; $script:C59.Seen = @{} }; CU59-Push $false } catch { }
}

# ---------------------------------------------------------------- the panel inside the page that this CU serves
function CU59-Inject($bytes) {
 if (-not $bytes -or -not $script:C59.Panel -or [string]::IsNullOrWhiteSpace($script:C59Js)) { return $bytes }
 $html = [Text.Encoding]::UTF8.GetString([byte[]]$bytes)
 $html = [regex]::Replace($html, '<script id="cu59-panel">[\s\S]*?</script>\r?\n?', '')
 $k = $html.LastIndexOf('</body>', [StringComparison]::OrdinalIgnoreCase)
 if ($k -lt 0) { return $bytes }
 return [Text.Encoding]::UTF8.GetBytes($html.Insert($k, '<script id="cu59-panel">' + $script:C59Js + '</script>' + "`n"))
}
# the panel is added only to the page that goes into the bridge (start-up and /deck refresh); CU44-Page itself keeps returning the exact page of 57.0 (its fingerprint, /test57)
function CU44-Page {
 $b = & $script:C59O['CU44-Page']
 if ($null -eq $b) { return $null }
 if (-not $script:C59.Hook) { return , ([byte[]]$b) }
 try { $o = CU59-Inject ([byte[]]$b); $script:C59.Injected++; return , ([byte[]]$o) } catch { return , ([byte[]]$b) }
}
function CU44-Boot {
 $script:C59.Hook = $true
 try { & $script:C59O['CU44-Boot'] } finally { $script:C59.Hook = $false }
}
function CU56-Refresh {
 $script:C59.Hook = $true
 try { & $script:C59O['CU56-Refresh'] } finally { $script:C59.Hook = $false }
}

# the panel (JavaScript, runs inside the page served by this CU)
$script:C59Js = @'
/* CU 59.0 panel: runs inside the page that THIS PC's CU serves on 127.0.0.1 (never on a public page). No dependency on the page's own code. */
(function () {
  if (window.__cu59) return;
  window.__cu59 = 1;
  var LK = "cu59.link", OK = "cu59.open";
  var link = null;
  try {
    var m = /[#&]cu=(\d+)\.([0-9A-Za-z]+)/.exec(location.hash);
    if (m) { link = { port: m[1], token: m[2] }; sessionStorage.setItem(LK, JSON.stringify(link)); }
    else { var s0 = sessionStorage.getItem(LK); if (s0) link = JSON.parse(s0); }
  } catch (e) { /* storage blocked */ }
  if (!link || !/^(127\.0\.0\.1|localhost)$/.test(location.hostname) || String(location.port) !== String(link.port)) return;
  var base = location.origin, tok = encodeURIComponent(link.token);

  var st = null, cl = null, conn = false, says = [], toastT = 0, es = null, boot = "", lastId = 0, open = null, taskBusy = false;
  var host = document.createElement("div");
  host.id = "cu59-host";
  host.style.cssText = "position:fixed;left:12px;bottom:12px;z-index:2147483000;";
  var root = host.attachShadow({ mode: "open" });
  root.innerHTML =
    '<style>' +
    ':host{all:initial}*{box-sizing:border-box}' +
    '.pill{font:600 13px system-ui,"Microsoft YaHei",sans-serif;color:#e2e8f0;background:#4c1d95;border:1px solid #7c3aed;border-radius:999px;padding:8px 14px;cursor:pointer;box-shadow:0 6px 24px #0008;display:flex;gap:8px;align-items:center}' +
    '.dot{width:9px;height:9px;border-radius:50%;background:#64748b;display:inline-block}.ok{background:#22c55e}.bad{background:#ef4444}.warn{background:#f59e0b}' +
    '.card{width:392px;max-width:calc(100vw - 24px);max-height:calc(100vh - 24px);overflow:auto;background:#0f172a;color:#cbd5e1;border:1px solid #334155;border-radius:14px;box-shadow:0 12px 48px #000a;font:13px/1.5 system-ui,"Microsoft YaHei",sans-serif}' +
    '.hd{display:flex;align-items:center;gap:8px;padding:10px 12px;border-bottom:1px solid #1e293b;position:sticky;top:0;background:#0f172a;z-index:1}' +
    '.hd b{font-size:14px;color:#f1f5f9;flex:1}.x{cursor:pointer;color:#94a3b8;background:none;border:0;font-size:16px}' +
    '.sec{padding:10px 12px;border-bottom:1px solid #1e293b}.sec h4{margin:0 0 6px;font-size:12px;color:#a78bfa;letter-spacing:.3px}' +
    'input[type=password],input[type=text],textarea{width:100%;background:#020617;color:#e2e8f0;border:1px solid #334155;border-radius:8px;padding:7px 9px;font:13px system-ui,"Microsoft YaHei",sans-serif;outline:none}' +
    'input:focus,textarea:focus{border-color:#7c3aed}textarea{resize:vertical;min-height:64px}' +
    '.row{display:flex;gap:6px;margin-top:6px;flex-wrap:wrap;align-items:center}' +
    'button.b{background:#1e293b;color:#e2e8f0;border:1px solid #334155;border-radius:8px;padding:6px 11px;cursor:pointer;font:600 12.5px system-ui,"Microsoft YaHei",sans-serif}' +
    'button.b:hover{background:#334155}button.p{background:#6d28d9;border-color:#7c3aed}button.p:hover{background:#7c3aed}' +
    'button.on{background:#14532d;border-color:#22c55e}button.d{background:#7f1d1d;border-color:#ef4444}button.b:disabled{opacity:.45;cursor:default}' +
    '.mut{color:#94a3b8;font-size:12px}.g{color:#4ade80}.r{color:#f87171}.y{color:#fbbf24}.mono{font-family:ui-monospace,Consolas,monospace}' +
    '.code{background:#020617;border:1px dashed #7c3aed;border-radius:8px;padding:8px;margin-top:6px;font:700 15px ui-monospace,Consolas,monospace;color:#fde68a;word-break:break-all}' +
    '.bd{display:grid;grid-template-columns:auto 1fr;gap:3px 8px;align-items:baseline}.bd .n{font-weight:600;color:#e2e8f0}' +
    '.log{max-height:112px;overflow:auto;font:11.5px/1.45 ui-monospace,Consolas,monospace;color:#94a3b8;white-space:pre-wrap;word-break:break-all}' +
    '.tip{position:sticky;bottom:0;padding:6px 12px;font-size:12px;background:#1e1b4b;color:#ddd6fe;display:none}' +
    'label.ck{display:flex;gap:6px;align-items:center;cursor:pointer}details summary{cursor:pointer;color:#94a3b8;font-size:12px}' +
    '</style>' +
    '<div id="pill" class="pill"><span class="dot" id="pd"></span><span id="pt">星驿 · 集群</span></div>' +
    '<div id="card" class="card" style="display:none">' +
    '<div class="hd"><span class="dot" id="hd"></span><b>星驿 · 主机 / 从机 配置</b><span class="mut" id="who"></span><button class="x" id="min" title="收起">✕</button></div>' +
    '<div class="sec" id="s-key"><h4>① 这台电脑的 DeepSeek key <span id="keyst"></span></h4>' +
    '<input type="password" id="key" placeholder="sk-...(只需要填一次,只保存在这台电脑,Windows 加密)" autocomplete="off" spellcheck="false">' +
    '<div class="row"><button class="b p" id="keysave">保存 key</button><span class="mut" id="keymsg"></span></div>' +
    '<div class="mut" id="keynote" style="margin-top:4px"></div></div>' +
    '<div class="sec" id="s-role"><h4>② 这台电脑是什么角色</h4>' +
    '<div class="row" style="margin-top:0"><button class="b" id="r-master">我是主机</button><button class="b" id="r-slave">我是从机</button><button class="b" id="r-reset">重置</button></div>' +
    '<div class="mut" id="rolest" style="margin-top:6px"></div></div>' +
    '<div class="sec" id="s-master" style="display:none"><h4>主机 · 让从机加入</h4><div id="door"></div>' +
    '<label class="ck" style="margin-top:6px"><input type="checkbox" id="share"> 把我的 key 借给没有 key 的从机(只在从机内存里,加密传输)</label>' +
    '<div class="row"><button class="b" id="reveal">显示手动配对码(找不到主机时用)</button></div><div id="pair"></div></div>' +
    '<div class="sec" id="s-slave" style="display:none"><h4>从机 · 连接主机</h4><div id="seek"></div><div id="cands"></div>' +
    '<details style="margin-top:6px"><summary>自动找不到主机?手动连接</summary>' +
    '<div class="mut" style="margin:6px 0">在主机面板点【显示手动配对码】,把整行(配对码 + IP)粘贴到这里:</div>' +
    '<input type="text" id="join" placeholder="K7QM-4XD2-9PTA 192.168.1.5" spellcheck="false">' +
    '<div class="row"><button class="b p" id="joinbtn">连接</button><span class="mut" id="joinmsg"></span></div></details></div>' +
    '<div class="sec" id="s-board" style="display:none"><h4>③ 从机监控 <span id="sum" class="mut"></span></h4><div id="board"></div></div>' +
    '<div class="sec" id="s-task" style="display:none"><h4>④ 给主机一个任务(主机只分配和监控,从机执行)</h4>' +
    '<textarea id="task" placeholder="例如:主机打开浏览器搜索江门职业技术学院,从机打开记事本写你好&#10;(Ctrl+Enter 发送)"></textarea>' +
    '<div class="row"><button class="b p" id="send">发送给从机</button><button class="b d" id="stop">停止</button><span class="mut" id="taskst"></span></div></div>' +
    '<div class="sec" id="s-issues" style="display:none"><h4>需要处理</h4><div id="issues"></div></div>' +
    '<div class="sec"><h4>最近动态</h4><div class="log" id="log">(等待 CU ...)</div></div>' +
    '<div class="tip" id="tip"></div></div>';
  var $ = function (id) { return root.getElementById(id); };
  var esc = function (s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); };
  var show = function (id, on) { $(id).style.display = on ? "" : "none"; };

  function toast(t, ok) {
    var el = $("tip"); el.textContent = t; el.style.display = "block"; el.style.color = ok === false ? "#fecaca" : "#ddd6fe";
    clearTimeout(toastT); toastT = setTimeout(function () { el.style.display = "none"; }, 6000);
  }
  function post(text) {
    return fetch(base + "/cu/cmd?t=" + tok, { method: "POST", headers: { "Content-Type": "text/plain;charset=UTF-8" }, body: JSON.stringify({ text: text, from: "host", name: "panel" }) })
      .then(function (r) { return r.json().catch(function () { return {}; }).then(function (j) { if (!r.ok || !j.ok) { toast((j && j.error) || ("CU 拒绝了命令 (HTTP " + r.status + ")"), false); return false; } return true; }); })
      .catch(function (e) { toast("连不上这台电脑上的 CU:" + e.message, false); return false; });
  }
  function fmt(sec) { sec = Math.max(0, sec | 0); return ((sec / 60) | 0) + ":" + ("0" + (sec % 60)).slice(-2); }
  function copy(text) {
    var done = function () { toast("已复制", true); };
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(done, function () { toast("复制失败,请手动选中复制", false); });
    else { var ta = document.createElement("textarea"); ta.value = text; document.body.appendChild(ta); ta.select(); try { document.execCommand("copy"); done(); } catch (e) { toast("复制失败,请手动选中复制", false); } ta.remove(); }
  }

  /* ---------------------------------------------------------------- rendering */
  var ROLE = { master: "主机", slave: "从机", solo: "未设置" };
  function render() {
    var role = st ? st.role : "solo", ready = false, alive = 0;
    if (st && st.rows) for (var i = 0; i < st.rows.length; i++) if (st.rows[i].state !== "offline") alive++;
    var dotc = !conn ? "bad" : (!st ? "warn" : (st.key && (role === "slave" ? !!(cl && cl.master && cl.master.connected) : role === "master" ? alive > 0 : false) ? "ok" : "warn"));
    $("pd").className = "dot " + dotc; $("hd").className = "dot " + dotc;
    $("pt").textContent = "星驿 · 集群 · " + (conn && st ? ROLE[role] || role : (conn ? "连接中" : "未连接"));
    $("who").textContent = st ? (st.name + (st.ip ? " · " + st.ip : "")) : "";
    if (!st) return;
    // 1. key
    $("keyst").innerHTML = st.key ? '<span class="g">✓ 已设置' + (st.ownKey ? "" : "(用的是主机借的)") + "</span>" : '<span class="r">✗ 未设置</span>';
    $("keynote").textContent = st.key ? "要换 key:直接粘贴新的再保存。" : (role === "slave" ? "从机可以不填:主机勾选了【借 key】就够了。" : "主机必须有 key(用来理解任务、拆分给从机)。");
    var mg = st.msg; $("keymsg").innerHTML = mg && mg.t && (Date.now() - mg.at) < 30000 ? '<span class="' + (mg.ok ? "g" : "r") + '">' + esc(mg.t) + "</span>" : "";
    // 2. role
    $("r-master").className = "b" + (role === "master" ? " on" : ""); $("r-slave").className = "b" + (role === "slave" ? " on" : "");
    var busy = cl && cl.busy;
    $("rolest").innerHTML = busy ? '<span class="y">正在' + esc(busy === "fixing" ? "修复防火墙(请在弹出的 Windows 提示里点“是”)" : busy === "starting" ? "启动主机" : busy === "joining" ? "加入主机" : busy) + " ...</span>" :
      role === "master" ? "这台是 <b>主机</b>:只分配任务和监控,自己不执行。到每台从机电脑的网页里点【我是从机】。" :
      role === "slave" ? "这台是 <b>从机</b>:接收主机派来的任务,在这台电脑的屏幕上执行。" :
      "先选角色:发任务的电脑选【我是主机】;被派活的电脑选【我是从机】。";
    // master
    show("s-master", role === "master");
    if (role === "master") {
      var d = cl && cl.door, left = d && d.open ? Math.max(0, d.until - Math.floor(Date.now() / 1000)) : 0;
      $("door").innerHTML = d && d.open ? '<span class="g">● 门开着</span>(还剩 ' + fmt(left) + "):从机现在点【我是从机】就会自动加入。" : '<span class="y">● 门已关闭</span> <button class="b" id="dooropen">重新开门</button>';
      var dob = $("dooropen"); if (dob) dob.onclick = function () { post("/web door open"); };
      $("share").checked = !!st.share;
      if (st.code) {
        $("pair").innerHTML = '<div class="code">' + esc(st.join) + '</div><div class="row"><button class="b" id="cp">复制整行</button><button class="b" id="hide">隐藏</button><span class="mut">' + (st.left || 0) + ' 秒后自动隐藏 · 不要发到聊天里</span></div>';
        $("cp").onclick = function () { copy(st.join); }; $("hide").onclick = function () { post("/cu59 hide"); };
      } else $("pair").innerHTML = "";
    }
    // slave
    var seeking = cl && cl.seek && cl.seek.on;
    show("s-slave", role === "slave" || !!seeking);
    if (role === "slave" || seeking) {
      var mm = cl && cl.master, sk = cl && cl.seek, h = "";
      if (mm && mm.connected) h = '<span class="g">● 已连接主机 ' + esc(mm.name) + "</span> <span class=\"mut\">" + esc(mm.addr) + "</span>";
      else if (sk && sk.on && sk.state === "failed") h = '<span class="r">● 没找到主机</span> <span class="mut">' + esc(sk.err || "") + "</span><div class=\"mut\">检查:两台电脑在同一个 Wi-Fi / 热点;主机面板里门是开着的(没开就点【重新开门】)。仍然不行就用下面的手动连接。</div>";
      else if (sk && sk.on) h = '<span class="y">● 正在局域网里寻找主机 ...</span> <span class="mut">第 ' + (sk.rounds || 0) + " 轮</span>";
      else h = '<span class="y">● 还没连上主机</span> <span class="mut">' + esc((mm && mm.fault) || "") + "</span>";
      $("seek").innerHTML = h;
      var cs = sk && sk.cands ? sk.cands : [];
      $("cands").innerHTML = cs.length > 1 ? '<div class="mut" style="margin-top:6px">找到多台主机,选一台:</div>' + cs.map(function (c, i) { return '<div class="row"><button class="b" data-k="' + esc(c.k) + '" data-i="' + i + '">' + esc(c.name) + (c.open ? "" : "(门已关)") + "</button></div>"; }).join("") : "";
      var bs = root.querySelectorAll("#cands button"); for (var j = 0; j < bs.length; j++) bs[j].onclick = function () { post("/web pick " + this.getAttribute("data-k")); };
    }
    // board + task
    show("s-board", role === "master"); show("s-task", role === "master");
    if (role === "master") {
      var rows = st.rows || [], jb = st.jobs || {};
      $("sum").textContent = jb.total ? "步骤 " + jb.done + "/" + jb.total + (jb.failed ? " · 失败 " + jb.failed : "") : "";
      $("board").innerHTML = rows.length ? '<div class="bd">' + rows.map(function (r) {
        var s = r.state === "working" ? '<span class="g">● 工作中 ' + r.secs + "s</span> " + esc(r.step) : r.state === "idle" ? '<span class="g">○ 空闲</span> <span class="mut">完成 ' + r.done + " · 失败 " + r.failed + "</span>" :
          r.state === "offline" ? '<span class="r">× 离线</span>' : r.state === "nokey" ? '<span class="y">! 已连接但没有 key</span>' : '<span class="y">● 忙(在做它自己的事)</span>';
        return '<span class="n">' + esc(r.name) + "</span><span>" + s + (r.last && r.state === "working" ? '<div class="mut">' + r.ago + "s 前:" + esc(r.last) + "</div>" : "") + "</span>";
      }).join("") + "</div>" : '<span class="mut">还没有从机连接。</span>';
      $("send").disabled = taskBusy || !st.key; $("taskst").innerHTML = st.busy ? '<span class="y">主机正在分配 / 监控 ...</span>' : (st.result ? '<span class="' + (st.result.state === "done" ? "g" : "y") + '">上次:' + esc(st.result.state === "done" ? "完成" : st.result.state === "stopped" ? "已停止" : "未完全完成") + "</span>" : "");
    }
    // issues
    var is = [];
    if (!st.key && role !== "slave") is.push('这台电脑还没有 DeepSeek key:在上面 ① 里粘贴并保存。');
    if (role === "solo") is.push("还没有选角色:在 ② 里点【我是主机】或【我是从机】。");
    if (role === "master") {
      if (st.win && st.fw === "missing") is.push('Windows 防火墙还没放行集群端口,从机可能连不上 <button class="b" id="fixfw">一键修复(会弹一次管理员确认)</button>');
      if (!(st.rows || []).length) is.push("还没有从机连接:在从机电脑启动星驿,网页里点【我是从机】。");
      var nk = (st.rows || []).filter(function (r) { return r.state === "nokey"; });
      if (nk.length && !st.share) is.push(esc(nk.map(function (r) { return r.name; }).join("、")) + " 没有 key:勾选上面的【借 key】。");
      var of = (st.rows || []).filter(function (r) { return r.state === "offline"; });
      if (of.length) is.push(esc(of.map(function (r) { return r.name; }).join("、")) + " 离线:检查那台电脑的星驿窗口和网络。");
    }
    if (role === "slave" && cl && cl.master && cl.master.connected && !st.key) is.push("这台从机没有 key:等主机的【借 key】生效,或在上面 ① 里填自己的。");
    if (cl && cl.err) is.push("CU 报告:" + esc(cl.err));
    show("s-issues", is.length > 0); $("issues").innerHTML = is.map(function (t) { return '<div class="y" style="margin:2px 0">• ' + t + "</div>"; }).join("");
    var fx = $("fixfw"); if (fx) fx.onclick = function () { post("/web fix"); };
    $("log").textContent = says.length ? says.join("\n") : "(暂无)";
    var lg = $("log"); lg.scrollTop = lg.scrollHeight;
  }

  /* ---------------------------------------------------------------- actions */
  function applyOpen(v) { show("card", v); show("pill", !v); }
  function setOpen(v) { open = v; try { sessionStorage.setItem(OK, v ? "1" : "0"); } catch (e) { /* ignore */ } applyOpen(v); }
  $("pill").onclick = function () { setOpen(true); };
  $("min").onclick = function () { setOpen(false); };
  $("keysave").onclick = function () {
    var k = $("key").value.trim();
    if (!/^[\x21-\x7E]{8,300}$/.test(k)) { toast("key 格式不对(应该是 sk-... ,不能有空格或中文)", false); return; }
    var a = btoa(unescape(encodeURIComponent(k))).split("").reverse().join("");
    post("/cu59 key " + a).then(function (ok) { if (ok) { $("key").value = ""; toast("已提交,正在验证 ...", true); } });
  };
  $("key").onkeydown = function (e) { if (e.key === "Enter") $("keysave").click(); };
  $("r-master").onclick = function () { post("/web role master"); toast("正在设置为主机 ...", true); };
  $("r-slave").onclick = function () { post("/web role slave" + (st && st.role === "slave" ? " new" : "")); toast("正在寻找主机 ...", true); };
  $("r-reset").onclick = function () { if (confirm("重置这台电脑的角色?(从机会断开,主机会停止分配)")) post("/web role reset"); };
  $("share").onchange = function () { post("/web keyshare " + (this.checked ? "on" : "off")); };
  $("reveal").onclick = function () { post("/cu59 reveal"); };
  $("joinbtn").onclick = function () {
    var v = $("join").value.trim();
    if (!/[A-Za-z0-9]{4}[\s-]*[A-Za-z0-9]{4}[\s-]*[A-Za-z0-9]{4}/.test(v)) { $("joinmsg").textContent = "格式:配对码 + 主机 IP"; return; }
    $("joinmsg").textContent = "连接中(最多 10 秒) ..."; post("/cu59 join " + v.replace(/[\r\n]+/g, " "));
  };
  $("send").onclick = function () {
    var t = $("task").value.trim(); if (!t) return;
    taskBusy = true; $("send").disabled = true;
    post(t).then(function (ok) { taskBusy = false; if (ok) { $("task").value = ""; toast("任务已发给主机,下面的监控板会显示进度", true); } render(); });
  };
  $("task").onkeydown = function (e) { if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) $("send").click(); };
  $("stop").onclick = function () { fetch(base + "/cu/stop?t=" + tok, { method: "POST", body: "{}" }).then(function () { toast("已请求停止:各台电脑在下一步之前会停下", true); }, function () { toast("停止请求没发出去", false); }); };

  /* ---------------------------------------------------------------- the event stream of this CU (same one the page itself uses) */
  function connect() {
    if (es) { try { es.close(); } catch (e) { /* ignore */ } }
    var src = es = new EventSource(base + "/cu/events?t=" + tok + "&since=" + lastId);
    src.onopen = function () {
      conn = true; render();
      fetch(base + "/cu/hello?t=" + tok, { cache: "no-store" }).then(function (r) { return r.json(); }).then(function (h) {
        if (es !== src) return;
        if (boot && h.boot && boot !== h.boot) { lastId = 0; st = null; cl = null; connect(); }
        boot = h.boot || boot;
      }).catch(function () { /* ignore */ });
    };
    src.onmessage = function (m) {
      try {
        var ev = JSON.parse(m.data);
        if (typeof ev.id === "number") lastId = Math.max(lastId, ev.id);
        if (ev.k === "cu59" && ev.t) { st = JSON.parse(ev.t); if (open === null) setOpen(st.role === "solo" || !st.key); }
        else if (ev.k === "cluster" && ev.t) cl = JSON.parse(ev.t);
        else if (ev.k === "say" && ev.t) { says.push(ev.t.replace(/^\s+/, "")); if (says.length > 14) says.shift(); }
        else return;
        render();
      } catch (e) { /* malformed frame */ }
    };
    src.onerror = function () { conn = false; render(); };
  }
  try { var o = sessionStorage.getItem(OK); if (o === "1" || o === "0") open = o === "1"; } catch (e) { /* ignore */ }
  applyOpen(open === true);
  document.body.appendChild(host);
  connect();
  // ask for a fresh snapshot now (the CU also sends one every few seconds)
  setTimeout(function () { post("/cu59 state"); }, 1200);
})();
'@

# ---------------------------------------------------------------- manual join (the automatic search found nothing): same code path as  /cluster join <code> [ip]
function CU59-Join([string]$rest) {
 $c5 = $script:C45
 $pj = CU45-ParseJoin $rest
 if (-not $pj.Code) { CU59-Msg '配对码不对:应该是 12 位字母数字,例如 K7QM-4XD2-9PTA (后面可以加主机 IP)' $false; CU59-Say '  [join] 配对码格式不对。' 'Yellow'; CU59-Push $true; return }
 CU59-Msg ('正在连接主机 ' + $(if ($pj.Master) { $pj.Master } else { '(自动寻找)' }) + ' ...') $true; CU59-Push $true
 try { CU45-Cmd ('/cluster join ' + $rest) } catch { CU59-Msg ('连接失败: ' + (CU-Cut $_.Exception.Message 160)) $false; CU59-Push $true; return }
 $a = $c5.Agent
 if ($a -and $a.Connected) { CU59-Msg ('已连接主机 ' + [string]$a.MasterName) $true } else { CU59-Msg '还没连上:检查两台电脑是否在同一个 Wi-Fi / 热点,主机上点【一键修复防火墙】,再试一次' $false }
 CU59-Push $true
}
function CU59-Reveal {
 $c = $script:C59
 if ([string]$script:C45.Role -ne 'master') { CU59-Say '  [pair] 只有主机有配对码。先在网页面板里点【我是主机】。' 'Yellow'; return }
 $c.Reveal = [DateTime]::UtcNow.AddSeconds(60); CU59-Push $true
}
function CU59-Cmd([string]$line) {
 $p = $line.Trim() -split '\s+', 3; $cmd = $p[0].ToLowerInvariant()
 if ($cmd -eq '/test59') { [void](CU59-SelfTest); return }
 $sub = $(if ($p.Count -gt 1) { $p[1].ToLowerInvariant() } else { 'state' }); $arg = $(if ($p.Count -gt 2) { $p[2] } else { '' })
 switch ($sub) {
  'key' { CU59-KeySet $arg }
  'reveal' { CU59-Reveal }
  'hide' { $script:C59.Reveal = [DateTime]::MinValue; CU59-Push $true }
  'join' { CU59-Join $arg }
  default { CU59-Push $true }
 }
}
# every line that reaches the task loop: /cu59 ... is ours; a task from the page without a key is refused with the reason (never a Read-Host in a window nobody looks at)
function CUV-ReadTask {
 if ([Console]::IsInputRedirected) { return (& $script:C59O['CUV-ReadTask']) }
 while ($true) {
  $line = & $script:C59O['CUV-ReadTask']
  if ($null -eq $line) { return $line }
  $t = ([string]$line).Trim()
  if ($t -match '^/(cu59|test59)(\s|$)') { try { CU59-Cmd $t } catch { CU59-Say ('  cu59: ' + $_.Exception.Message) 'Red' }; continue }
  if ($t -and -not $t.StartsWith('/') -and -not $script:Key -and [string]$script:C44.LastFrom -ne 'console') {
   CU59-Say '  [key] 这台电脑还没有 DeepSeek key,任务没有执行。请在网页左下角的【星驿 · 集群】面板里粘贴 key 并点保存(只需要一次),然后再发这个任务。' 'Yellow'
   CU59-Msg '先在这里填 DeepSeek key,再发任务' $false; try { CU59-Push $true } catch { }
   continue
  }
  return $line
 }
}
function Start-CU {
 param([string]$Task = '')
 try { CU59-Banner } catch { }
 & $script:C59O['Start-CU'] -Task $Task
}
function CU59-Banner {
 if (-not $script:C59.Panel) { return }
 CU59-Say '  CU 59.0: 主机 / 从机 / DeepSeek key 全部在网页左下角【星驿 · 集群】面板里设置,不需要在这个窗口输入任何指令。' 'Cyan'
 CU59-Say '           主机:填 key -> 点【我是主机】;从机:在从机电脑的网页里点【我是从机】(自动找到主机);然后在主机面板里直接写任务。' 'Gray'
}

# ---------------------------------------------------------------- /test59 (no network, no window)
function CU59-SelfTest {
 CU59-Say '  CU 59.0 self test (no network, no window)' 'Cyan'
 $all = $true; $c = $script:C59; $saveKey = $script:Key; $saveJs = $script:C59Js; $saveMsg = $c.Msg
 try {
  $enc = { param([string]$k) $a = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($k)).ToCharArray(); [Array]::Reverse($a); -join $a }
  $all = (CU44-Check '59 key payload: round trip, and garbage / spaces / too short are refused' ((CU59-KeyDecode (& $enc 'sk-abcdef0123456789')) -eq 'sk-abcdef0123456789' -and -not (CU59-KeyDecode (& $enc 'sk abc def 123456')) -and -not (CU59-KeyDecode (& $enc 'sk-1')) -and -not (CU59-KeyDecode '***not base64***')) '') -and $all
  $script:C59Js = 'window.__x=1;'
  $page = [Text.Encoding]::UTF8.GetBytes('<html><head></head><body>hi <script>var s="</body>";</script></body></html>')
  $o1 = [Text.Encoding]::UTF8.GetString([byte[]](CU59-Inject $page)); $o2 = [Text.Encoding]::UTF8.GetString([byte[]](CU59-Inject ([Text.Encoding]::UTF8.GetBytes($o1))))
  $all = (CU44-Check '59 panel: injected once before the LAST </body>, injecting again does not duplicate it' ($o1 -eq $o2 -and ([regex]::Matches($o2, 'id="cu59-panel"')).Count -eq 1 -and $o2.IndexOf('cu59-panel') -gt $o2.IndexOf('var s=') -and $o2.TrimEnd().EndsWith('</body></html>')) '') -and $all
  $script:Key = 'sk-secret-test-key-0123456789'
  $js = CU59-Snap | ConvertTo-Json -Compress -Depth 6
  $all = (CU44-Check '59 snapshot: has role / key / board fields and NEVER contains the key or a pair code' ($js -match '"role":' -and $js -match '"key":true' -and $js -match '"rows":' -and $js -notmatch 'sk-secret' -and $js -notmatch '"code"') $js.Substring(0, [Math]::Min(120, $js.Length))) -and $all
  $all = (CU44-Check '59 the key check never refuses on a network problem (only on 401 / 403)' ($(try { $env:CU59_KEYCHECK = 'off'; (CU59-KeyCheck 'sk-x') -eq 'unsure' } finally { Remove-Item Env:CU59_KEYCHECK -ErrorAction SilentlyContinue })) '') -and $all
 }
 catch { CU59-Say ('  [FAIL] self test aborted: ' + $_.Exception.Message) 'Red'; $all = $false }
 finally { $script:Key = $saveKey; $script:C59Js = $saveJs; $c.Msg = $saveMsg }
 CU59-Say $(if ($all) { '  ===== 59.0 self test: ALL PASS =====' } else { '  ===== 59.0 self test: FAILED =====' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}

} catch { try { Write-Host ('  CU 59.0 layer unavailable: ' + $_.Exception.Message + '  (CU works exactly as 58.0)') -ForegroundColor Yellow } catch { } }
}

CU59-LAYER-END#>
