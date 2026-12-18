# =====================================================================================================================================
# 星驿 Link · xl  (PowerShell 7 + 内嵌 C#)   —— 屏幕共享(多从机)  +  Kaggle 克隆语音在任意一台电脑播放
#
#   从机:  xl share                    → 得到一个密码  XL-XXXXX-XXXXX-…
#   主机:  xl view XL-XXXXX-…  [更多密码]  → 浏览器里看到所有从机的屏幕(实时,多台同时)
#   任意电脑:  xl voice [配对码]          → Kaggle 的克隆语音在这台电脑播放(把声音从别的电脑「搬」过来)
#             xl say 你好                 → 让克隆语音说一句
#   其他:  xl status | xl stop | xl fix | xl test | xl install | xl help
#
# 与 Computer Use(computer use / cu45)完全独立: 不改它的任何文件、不占它的端口(本工具自己用: 17390-17399 共享 · 17400-17409 查看器 · 17410-17419 说话接口)。
# 用法(一行,不需要先下载):   & ([scriptblock]::Create((irm 'https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/xingyi-link/xl.ps1'))) share
# =====================================================================================================================================
$ErrorActionPreference = 'Stop'
$XL_VER = '1.0'
$XL_URLS = @('https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/xingyi-link/xl.ps1', 'https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/xingyi-link/xl.ps1')
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host '需要 PowerShell 7(pwsh)。安装:  winget install --id Microsoft.PowerShell -e   然后在 pwsh 里再运行一次。' -ForegroundColor Yellow
    return
}

$script:XLC = @'
<<CS>>
'@

$script:XLH = @'
<<HTML>>
'@

# ------------------------------------------------------------------------------------------------------ small helpers
$XL_HOME = Join-Path $(if ([Environment]::GetFolderPath('LocalApplicationData')) { [Environment]::GetFolderPath('LocalApplicationData') } else { [IO.Path]::GetTempPath() }) 'xingyi-link'
if ($env:XL_HOME) { $XL_HOME = $env:XL_HOME }
[void][IO.Directory]::CreateDirectory($XL_HOME)
if (-not $global:XLS) { $global:XLS = @{} }
$XLS = $global:XLS

function XL-Say([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }
function XL-Json([string]$name) { $p = Join-Path $XL_HOME $name; if (Test-Path -LiteralPath $p) { try { return (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { } }; return $null }
function XL-Save([string]$name, $obj) { try { [IO.File]::WriteAllText((Join-Path $XL_HOME $name), ($obj | ConvertTo-Json -Compress -Depth 5), [Text.UTF8Encoding]::new($false)) } catch { } }
function XL-Args($a) {
    $o = @{ Pos = @() }; $bool = 'new', 'noopen', 'nofw', 'release', 'wait', 'hold', 'quiet', 'forget'
    for ($i = 0; $i -lt $a.Count; $i++) {
        $t = [string]$a[$i]
        if ($t -match '^-{1,2}([A-Za-z][\w]*)$') {
            $k = $matches[1].ToLowerInvariant()
            if ($bool -contains $k) { $o[$k] = $true } elseif ($i + 1 -lt $a.Count) { $o[$k] = [string]$a[$i + 1]; $i++ } else { $o[$k] = $true }
        } else { $o.Pos += $t }
    }
    return $o
}
# the exact one-line command for another PC (downloads this script from GitHub, falls back to a mirror, then runs it with the given arguments)
function XL-OneLiner([string]$cmd) {
    $urls = ($XL_URLS | ForEach-Object { "'" + $_ + "'" }) -join ','
    $body = '; $w=New-Object Net.WebClient; $w.Encoding=[Text.Encoding]::UTF8; $s=$null; foreach($x in $u){ try{ $s=$w.DownloadString($x); break }catch{} }; & ([scriptblock]::Create($s.TrimStart([char]0xFEFF))) '
    return ('$u=' + $urls + $body + $cmd)
}
function XL-IsAdmin { try { return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } catch { return $false } }

# ------------------------------------------------------------------------------------------------------ compile the C# core once (cached)
function XL-Load {
    if ('XL.Pass' -as [type]) { return }
    foreach ($n in 'System.Drawing', 'System.Drawing.Common') { try { Add-Type -AssemblyName $n -ErrorAction Stop; break } catch { } }
    try { [void][System.Net.Http.HttpClient]; [void][System.Text.Json.JsonDocument]; [void][System.Net.Sockets.TcpListener]; [void][System.Security.Cryptography.CryptographicOperations]; [void][System.Security.Cryptography.AesGcm]; [void][System.Net.NetworkInformation.NetworkInterface]; [void][Microsoft.Win32.Registry]; [void][System.Linq.Enumerable]; [void][System.Text.RegularExpressions.Regex]; [void][System.Drawing.Bitmap] } catch { }
    $src = $script:XLC
    $raw = [Text.Encoding]::UTF8.GetBytes($src + '|' + $PSVersionTable.PSVersion + '|' + [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription)
    $key = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($raw)).Substring(0, 16).ToLowerInvariant()
    $dir = Join-Path $XL_HOME 'cache'; $dll = Join-Path $dir ('xl-' + $key + '.dll')
    if (Test-Path -LiteralPath $dll) { try { [void][Reflection.Assembly]::LoadFrom($dll) } catch { }; if ('XL.Pass' -as [type]) { return } }
    $diag = ''
    try {
        [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll')); [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll'))
        $refs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
        foreach ($a in [AppDomain]::CurrentDomain.GetAssemblies()) { if (-not $a.IsDynamic -and $a.Location) { $refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($a.Location)) } }
        $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($src)
        $opt = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release)
        $comp = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('XL_' + $key, [Microsoft.CodeAnalysis.SyntaxTree[]]@($tree), $refs, $opt)
        $ms = [IO.MemoryStream]::new(); $res = $comp.Emit($ms)
        if ($res.Success) {
            $bytes = $ms.ToArray()
            try { [void][IO.Directory]::CreateDirectory($dir); $tmp = $dll + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'; [IO.File]::WriteAllBytes($tmp, $bytes); Move-Item -LiteralPath $tmp -Destination $dll -Force } catch { }
            [void][Reflection.Assembly]::Load($bytes)
            if ('XL.Pass' -as [type]) { return }
        } else { $diag = (($res.Diagnostics | Where-Object { $_.Severity -eq 'Error' } | Select-Object -First 8 | ForEach-Object { $_.ToString() }) -join "`n") }
    } catch { $diag = 'roslyn: ' + $_.Exception.Message }
    try {
        $locs = [AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { -not $_.IsDynamic -and $_.Location } | ForEach-Object { $_.Location }
        Add-Type -TypeDefinition $src -Language CSharp -ReferencedAssemblies $locs -ErrorAction Stop
    } catch { throw ("编译内核失败:`n" + $diag + "`n" + $_.Exception.Message) }
    if (-not ('XL.Pass' -as [type])) { throw ("编译内核失败:`n" + $diag) }
}

# ------------------------------------------------------------------------------------------------------ firewall (slave side, once)
function XL-FwHas { try { return [bool](Get-NetFirewallRule -DisplayName 'XingYi Link' -ErrorAction Stop) } catch { return $false } }
function XL-FwAdd {
    $cmd = "New-NetFirewallRule -DisplayName 'XingYi Link' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 17390-17399 -Profile Any | Out-Null"
    try {
        if (XL-IsAdmin) { Invoke-Expression $cmd } else { Start-Process -FilePath (Join-Path $PSHOME 'pwsh.exe') -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList @('-NoProfile', '-Command', $cmd) }
    } catch { return $false }
    return (XL-FwHas)
}

# ------------------------------------------------------------------------------------------------------ xl share  (slave)
function XL-Share($o) {
    if (-not $IsWindows -and -not $env:XL_TESTJPG) { throw 'xl share 只支持 Windows(抓取本机屏幕)。' }
    XL-Load
    $S = $global:XLS
    if ($S.Sharer -and -not $S.Sharer.Stopped -and -not $o.new) { $sh = $S.Sharer }
    else {
        if ($S.Sharer) { try { $S.Sharer.Stop() } catch { } }
        $cfg = XL-Json 'share.json'
        if ($cfg -and $cfg.key -and -not $o.new) { $key = [Convert]::FromHexString([string]$cfg.key) } else { $key = [Security.Cryptography.RandomNumberGenerator]::GetBytes(12); XL-Save 'share.json' @{ key = [Convert]::ToHexString($key).ToLowerInvariant() } }
        $sh = [XL.Sharer]::new($key)
        if ($o.name) { $sh.Name = [string]$o.name }
        if ($env:XL_TESTJPG) { $sh.TestJpg = [IO.File]::ReadAllBytes($env:XL_TESTJPG) }
        $first = 17390; if ($o.port) { $first = [int]$o.port }
        [void]$sh.Start($first, [Math]::Max(17399, $first))
        $S.Sharer = $sh
    }
    $ips = @([XL.Net]::Addrs())
    if ($o.ip) { $ips = @([string]$o.ip) + @($ips | Where-Object { $_ -ne [string]$o.ip }) }
    if ($ips.Count -eq 0) { XL-Say '⚠ 没有找到可用的 IPv4 地址(网线/WiFi 没连?)。连上网络后再运行 xl share。' Yellow; return }
    $pass = [XL.Pass]::FromKey($sh.Key, $sh.Port, [string[]]@($ips)).Encode()
    if ($IsWindows -and -not $o.nofw -and -not (XL-FwHas)) {
        XL-Say '第一次使用: 需要在 Windows 防火墙放行 TCP 17390-17399(只此一次;会弹出一个管理员确认框,请点「是」)。' Yellow
        if (XL-FwAdd) { XL-Say '  ✓ 防火墙已放行' Green } else { XL-Say '  ⚠ 没有放行。主机连不上时,在「管理员」pwsh 里运行  xl fix' Yellow }
    }
    $w = 0; $h = 0; if ($IsWindows) { [XL.Cap]::Size([ref]$w, [ref]$h) }
    XL-Say ''
    XL-Say '══════════ 星驿 Link · 从机共享中 ══════════' Cyan
    XL-Say ('  本机   {0}   屏幕 {1}×{2}   本机地址 {3}' -f $sh.Name, $w, $h, ($ips -join ' / ')) White
    XL-Say '  密码(整行复制,粘贴到主机):' White
    XL-Say ('  ' + $pass) Green
    XL-Say ''
    XL-Say '  在主机的 pwsh 里运行(把上面的密码接在 view 后面):' DarkGray
    XL-Say ('  ' + (XL-OneLiner ('view ' + $pass))) DarkGray
    XL-Say '  本窗口保持打开即可(最小化没关系);关掉窗口或输入 xl stop 即停止共享。电脑不会因此进入睡眠。' DarkGray
    try { Set-Clipboard -Value $pass; XL-Say '  (密码已复制到本机剪贴板)' DarkGray } catch { }
    XL-Hold $o
}

# ------------------------------------------------------------------------------------------------------ xl view  (host)
function XL-RemoteViewer {
    $hc = [Net.Http.HttpClient]::new(); $hc.Timeout = [TimeSpan]::FromMilliseconds(700)
    try {
        foreach ($p in 17400..17409) {
            try { $r = $hc.GetStringAsync("http://127.0.0.1:$p/api/ping").GetAwaiter().GetResult(); if ($r -match '"xl":"viewer"') { return $p } } catch { }
        }
    } finally { $hc.Dispose() }
    return 0
}
function XL-OpenBrowser([string]$url) {
    try {
        $edge = @("$env:ProgramFiles (x86)\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe") | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
        if ($edge) { Start-Process -FilePath $edge -ArgumentList @("--app=$url", '--window-size=1440,860') | Out-Null; return }
        Start-Process $url | Out-Null
    } catch { XL-Say ('  请手动打开浏览器访问 ' + $url) Yellow }
}
function XL-View($o) {
    XL-Load
    $S = $global:XLS
    $pws = @(); foreach ($t in $o.Pos) { if ($t -match '^(?i)XL-') { $pws += $t } elseif ($t -match '^[A-Za-z2-7-]{20,}$') { $pws += $t } }
    # a password may have been split by the console into several tokens (spaces): join everything that follows "view" if the single tokens are too short
    if ($pws.Count -eq 0 -and $o.Pos.Count -gt 0) { $j = ($o.Pos -join ''); if ($j.Length -ge 20) { $pws = @($j) } }
    if ($o.forget) { Remove-Item -LiteralPath (Join-Path $XL_HOME 'view.json') -ErrorAction SilentlyContinue }
    if ($pws.Count -eq 0) { $saved = XL-Json 'view.json'; if ($saved -and $saved.passwords) { $pws = @($saved.passwords) } }
    $remote = 0; $fresh = $false
    if ([XL.Hub]::Port -gt 0 -and -not [XL.Hub]::Stopped) { $port = [XL.Hub]::Port }
    else {
        $remote = XL-RemoteViewer
        if ($remote) { $port = $remote }
        else { [XL.Hub]::Page = [Text.Encoding]::UTF8.GetBytes($script:XLH); $port = [XL.Hub]::Start(17400, 17409); $fresh = $true }
    }
    $url = "http://127.0.0.1:$port/"
    $ids = @()
    foreach ($p in $pws) {
        if ($remote) {
            try { $r = Invoke-RestMethod -Method Post -Uri ($url + 'api/add') -Headers @{ 'X-XL' = '1' } -Body $p -TimeoutSec 5; $ids += @($r.ids) } catch { XL-Say ('  ✗ 密码无效: ' + $p) Red }
        } else {
            $err = ''; $id = [XL.Hub]::Add($p, [ref]$err)
            if ($id) { $ids += $id } else { XL-Say ('  ✗ ' + $err) Red }
        }
    }
    if (-not $remote) { XL-Save 'view.json' @{ passwords = @([XL.Hub]::Passwords()) } }
    elseif ($ids.Count) { try { $l = Invoke-RestMethod -Uri ($url + 'api/list') -TimeoutSec 5; } catch { } }
    XL-Say ''
    XL-Say ('══════════ 星驿 Link · 主机查看器  ' + $url + ' ══════════') Cyan
    if ($ids.Count -gt 0 -and -not $remote) {
        $deadline = [DateTime]::UtcNow.AddSeconds(8); $pending = @($ids)
        while ($pending.Count -gt 0 -and [DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 250
            foreach ($id in @($pending)) { $l = [XL.Hub]::Get($id); if ($l -and ($l.State -eq 'live' -or $l.State -eq 'locked')) { XL-Say ('  ✓ {0}  已连接  {1}×{2}  {3}' -f $l.Name, $l.SW, $l.SH, $l.Ip) Green; $pending = @($pending | Where-Object { $_ -ne $id }) } }
        }
        foreach ($id in $pending) { $l = [XL.Hub]::Get($id); if ($l) { XL-Say ('  … {0} 还没连上: {1}' -f $id, $l.Err) Yellow } }
    } elseif ($ids.Count -gt 0) { XL-Say ('  已把 ' + $ids.Count + ' 台添加到正在运行的查看器') Green }
    elseif ($pws.Count -eq 0) { XL-Say '  还没有从机。在从机运行 xl share 得到密码,然后:  xl view 密码   (也可以直接粘贴到网页顶部的输入框)' Yellow }
    if (($fresh -or $pws.Count -eq 0) -and -not $o.noopen) { XL-OpenBrowser $url }
    XL-Say '  再加一台从机: 再运行一次 xl view <新密码>,或粘贴到网页顶部输入框。窗口保持打开;xl stop 结束。' DarkGray
    XL-Hold $o
}

# ------------------------------------------------------------------------------------------------------ xl voice / say  (any PC)
function XL-CuPair {
    foreach ($f in @((Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu45\cu.ps1'))) {
        try { if (Test-Path -LiteralPath $f) { $t = [IO.File]::ReadAllText($f); $m = [regex]::Match($t, "Pair = '(QP-[A-Z0-9-]{16,})'"); if ($m.Success) { return $m.Groups[1].Value } } } catch { }
    }
    return ''
}
function XL-PairCode($o) {
    foreach ($c in @($o.pair, $env:XL_PAIR, $env:QTTS_PAIR_CODE)) { if ($c) { return [string]$c } }
    foreach ($t in $o.Pos) { if ($t -match '^(?i)QP-') { return $t } }
    $v = XL-Json 'voice.json'
    if ($v -and $v.pair) {
        $s = [string]$v.pair
        if ($s.StartsWith('dpapi:')) { try { return [Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($s.Substring(6)), $null, 'CurrentUser')) } catch { } }
        elseif ($s.StartsWith('plain:')) { return $s.Substring(6) }
    }
    return (XL-CuPair)
}
function XL-PairStore([string]$code, [string]$url) {
    $s = 'plain:' + $code
    try { $s = 'dpapi:' + [Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($code), $null, 'CurrentUser')) } catch { }
    XL-Save 'voice.json' @{ pair = $s; url = $url }
}
function XL-CuFlag { $d = $env:CU_HOME; if (-not $d) { $d = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu44' }; return (Join-Path $d 'voice-here.flag') }
function XL-Voice($o) {
    XL-Load
    $S = $global:XLS
    $code = XL-PairCode $o
    if (-not $code) { throw '需要配对码(QP-XXXXX-XXXXX-XXXXX-XXXXX,Kaggle 单元里 PAIR_CODE 那一个)。用法:  xl voice QP-XXXXX-…   (只需要输入一次,以后自己记住)' }
    try { [void][XL.Own]::Norm($code) } catch { throw $_.Exception.Message }
    $server = if ($o.server) { [string]$o.server } elseif ($env:QTTS_BEACON_SERVER) { $env:QTTS_BEACON_SERVER } else { 'https://ntfy.sh' }
    if ($o.release) {
        $v = XL-Json 'voice.json'; $url = if ($o.url) { [string]$o.url } elseif ($v -and $v.url) { [string]$v.url } else { '' }
        if (-not $url) { $pf = ''; $er = ''; $url = [XL.Beacon]::Find($code, $server, [ref]$pf, [ref]$er) }
        if ($url) { $st = 0; $r = [XL.Gate]::Owner($url, $code, 'release', 10, [ref]$st); XL-Say ('  Kaggle: ' + $r) DarkGray }
        Remove-Item -LiteralPath (XL-CuFlag) -ErrorAction SilentlyContinue
        try { [XL.Sink]::Clear() } catch { }
        XL-Say '✓ 这台电脑已放弃克隆语音(别的电脑现在可以 xl voice 接手)。' Green; return
    }
    $url = ''
    if ($o.url) { $url = ([string]$o.url).TrimEnd('/') }
    else {
        XL-Say '① 正在从中继查找 Kaggle 单元的当前地址…' Cyan
        for ($i = 1; $i -le 3 -and -not $url; $i++) {
            $pf = ''; $er = ''; $u = [XL.Beacon]::Find($code, $server, [ref]$pf, [ref]$er)
            if ($u) { $url = $u } else { if ($i -eq 3) { XL-Say ('  ✗ ' + $er) Red } else { Start-Sleep -Seconds 2 } }
        }
        if (-not $url) { $v = XL-Json 'voice.json'; if ($v -and $v.url) { $url = [string]$v.url; XL-Say ('  改用上次保存的地址 ' + $url) Yellow } }
    }
    if (-not $url) { throw '找不到 Kaggle 克隆语音的地址。先在 Kaggle 运行 V33 单元并等到「克隆语音已就绪」;或者 xl voice -Url https://….trycloudflare.com' }
    XL-Say ('   地址 ' + $url) DarkGray
    XL-Say '② 检查 Kaggle 服务…' Cyan
    $st = 0
    try { $hj = [XL.Gate]::Get($url, '/api/health', '', 15, [ref]$st) | ConvertFrom-Json } catch { throw ('连不上 Kaggle 服务: ' + $_.Exception.Message + '(隧道失效? Kaggle 会话结束了? 重新运行 Kaggle 单元)') }
    $act = [string]$hj.active_profile
    $ws = @($hj.workers); $hot = @($ws | Where-Object { $_.ready -and $_.healthy }).Count
    XL-Say ('   GPU 就绪 {0}/{1} · 激活的音色 {2}' -f $hot, $ws.Count, $(if ($act) { $act } else { '(无)' })) $(if ($act -and $hot -gt 0) { 'Green' } else { 'Yellow' })
    if (-not $act) { XL-Say '   ⚠ 还没有激活的克隆音色: 打开 Kaggle 网址 → Voice Lab 上传参考音频(只需一次)。' Yellow }
    XL-Say '③ 把克隆语音交给这台电脑…' Cyan
    $own = $null; try { $own = [XL.Gate]::Get($url, '/api/owner', $code, 10, [ref]$st) | ConvertFrom-Json } catch { }
    if ($own -and $own.locked -and -not $own.mine) {
        if (-not $own.takeover) {
            if ($own.bound) { throw 'Kaggle 单元还是 V32(没有「搬声音」功能),而且克隆声已绑定在另一台电脑。换成仓库里新的 kaggle(V33)重新运行,或在原来那台电脑上运行  xl voice -Release' }
            XL-Say '   (Kaggle 是 V32: 这台电脑第一次说话时自动绑定)' DarkGray
        } else {
            $tr = [XL.Gate]::Owner($url, $code, 'takeover', 10, [ref]$st)
            if ($st -eq 200) { $j = $tr | ConvertFrom-Json; XL-Say ('   ✓ 已绑定到这台电脑' + $(if ($j.moved) { '(从另一台电脑搬过来的;它不会再出克隆声)' } else { '' })) Green }
            else { throw ('Kaggle 拒绝了(HTTP ' + $st + '): ' + $tr + '   —— 配对码是否和 Kaggle 单元里的 PAIR_CODE 一致?') }
        }
    } elseif ($own -and $own.locked) { XL-Say '   ✓ 已经绑定在这台电脑' Green }
    else { XL-Say '   (Kaggle 没有开启主人锁,任何电脑都能用)' DarkGray }
    # sound device + local say server
    $sink = $S.Sink
    if (-not $sink) {
        try { $sink = [XL.Player]::new() } catch {
            if ($env:XL_NOAUDIO) { $sink = [XL.NullSink]::new() } else { throw ('这台电脑没有可用的声音输出: ' + $_.Exception.Message + '(远程桌面里要开「远程音频播放」)') }
        }
        $S.Sink = $sink
    }
    [XL.Sink]::Out = $sink; [XL.Sink]::Url = $url; [XL.Sink]::Code = $code; [XL.Sink]::Server = $server; [XL.Sink]::Profile = ''
    $sp = [XL.Sink]::Start(17410, 17419)
    XL-PairStore $code $url
    try { $fd = XL-CuFlag; [void][IO.Directory]::CreateDirectory((Split-Path $fd)); [IO.File]::WriteAllText($fd, ([XL.Own]::Fp() + '|' + [DateTime]::UtcNow.ToString('s')), [Text.UTF8Encoding]::new($false)) } catch { }
    XL-Say '④ 试听…' Cyan
    try {
        $ms = [XL.Gate]::Speak($url, $code, '克隆语音已经在这台电脑上就绪。', '', $sink, [Threading.CancellationToken]::None)
        [void]$sink.WaitIdle(30000)
        XL-Say ('   ✓ 听到了吗? 首声 {0} ms' -f $ms) Green
    } catch { XL-Say ('   ✗ 试听失败: ' + $_.Exception.Message) Red; if ($_.Exception.Message -match 'no voice profile') { XL-Say '     (先去 Kaggle 网址的 Voice Lab 激活克隆音色)' Yellow } }
    XL-Say ''
    XL-Say ('克隆语音现在在这台电脑播放。  说话:  xl say 你好      本机接口: POST http://127.0.0.1:{0}/say' -f $sp) Cyan
    XL-Say '这台电脑上的 Computer Use(CU 54.1 及以上)也会用克隆语音播报;放弃: xl voice -Release' DarkGray
    XL-Hold $o
}
function XL-Say-Cmd($o) {
    $text = ($o.Pos -join ' ').Trim()
    if (-not $text) { throw '用法: xl say 要说的话' }
    if ('XL.Sink' -as [type] -and [XL.Sink]::Running) {
        [XL.Sink]::Say($text)
        if ($o.wait) { while ([XL.Sink]::Pending -gt 0) { Start-Sleep -Milliseconds 100 }; [void]$global:XLS.Sink.WaitIdle(120000) }
        XL-Say ('  → 克隆语音: ' + $text) Green; return
    }
    foreach ($p in 17410..17419) {
        try { $r = Invoke-RestMethod -Method Post -Uri "http://127.0.0.1:$p/say" -Headers @{ 'X-XL' = '1' } -Body ([Text.Encoding]::UTF8.GetBytes($text)) -TimeoutSec 2; if ($r.ok) { XL-Say ('  → 克隆语音(另一个窗口里的 xl voice): ' + $text) Green; return } } catch { }
    }
    throw '这台电脑还没有开启克隆语音。先运行:  xl voice'
}

# ------------------------------------------------------------------------------------------------------ status / stop / fix / install / test / help
function XL-Stop {
    $S = $global:XLS
    if ('XL.Hub' -as [type]) { try { [XL.Hub]::Stop() } catch { } }
    if ($S.Sharer) { try { $S.Sharer.Stop() } catch { }; $S.Remove('Sharer') }
    if ('XL.Sink' -as [type]) { try { [XL.Sink]::Clear(); [XL.Sink]::Stop() } catch { } }
    XL-Say '✓ 已停止本窗口里的共享 / 查看 / 语音。' Green
}
function XL-Status {
    $S = $global:XLS
    XL-Say ('星驿 Link ' + $XL_VER + '  ·  PowerShell ' + $PSVersionTable.PSVersion + '  ·  数据目录 ' + $XL_HOME) Cyan
    if ($S.Sharer -and -not $S.Sharer.Stopped) { XL-Say ('  共享: 运行中 端口 {0}  查看者 {1}  已发 {2} 帧  {3}' -f $S.Sharer.Port, $S.Sharer.Viewers, $S.Sharer.Frames, $S.Sharer.LastError) Green } else { XL-Say '  共享: 未运行(xl share)' DarkGray }
    if ('XL.Hub' -as [type] -and [XL.Hub]::Port -gt 0 -and -not [XL.Hub]::Stopped) { XL-Say ('  查看器: http://127.0.0.1:{0}/  从机 {1} 台' -f [XL.Hub]::Port, [XL.Hub]::Count) Green } else { $r = XL-RemoteViewer; if ($r) { XL-Say ('  查看器: 在另一个窗口运行 http://127.0.0.1:{0}/' -f $r) Green } else { XL-Say '  查看器: 未运行(xl view 密码)' DarkGray } }
    if ('XL.Sink' -as [type] -and [XL.Sink]::Running) { XL-Say ('  克隆语音: 运行中 {0}  已说 {1} 句  {2}' -f [XL.Sink]::Url, [XL.Sink]::Spoken, [XL.Sink]::LastError) Green } else { XL-Say '  克隆语音: 未运行(xl voice)' DarkGray }
    if ($IsWindows) { XL-Say ('  防火墙放行: ' + $(if (XL-FwHas) { '是' } else { '否(xl fix)' })) DarkGray }
}
function XL-Fix {
    if (-not $IsWindows) { XL-Say '只有 Windows 需要。' Yellow; return }
    if (XL-FwHas) { XL-Say '✓ 防火墙规则「XingYi Link」已存在(TCP 17390-17399)。' Green; return }
    if (XL-FwAdd) { XL-Say '✓ 已放行 TCP 17390-17399。' Green } else { XL-Say '✗ 没有成功(需要管理员权限): 用「以管理员身份运行」的 pwsh 再运行 xl fix' Red }
}
function XL-Install {
    $path = Join-Path $XL_HOME 'xl.ps1'
    $full = $script:XL_SELF
    if (-not $full) { throw '无法取得脚本自身内容(请用一行命令方式运行 xl install)。' }
    [IO.File]::WriteAllText($path, $full, [Text.UTF8Encoding]::new($true))
    [IO.File]::WriteAllText((Join-Path $XL_HOME 'xl.cmd'), "@echo off`r`npwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File `"%~dp0xl.ps1`" %*`r`n", [Text.Encoding]::ASCII)
    XL-Say ('✓ 已保存到 ' + $XL_HOME + '  (xl.ps1 + xl.cmd)') Green
    XL-Say ('  以后离线也能用:  pwsh -NoProfile -File "' + $path + '" share') DarkGray
    XL-Say ('  想直接敲 xl: 把 ' + $XL_HOME + ' 加入 PATH(或  $env:Path += ";' + $XL_HOME + '")') DarkGray
}
function XL-Test {
    XL-Load
    $fails = 0
    $chk = { param($n, $ok, $d = '') if ($ok) { XL-Say ('  [PASS] ' + $n + '  ' + $d) Green } else { XL-Say ('  [FAIL] ' + $n + '  ' + $d) Red; $script:xlfail++ } }
    $script:xlfail = 0
    XL-Say '--- 星驿 Link 自检 ---' Cyan
    # 1 password
    $k = [Security.Cryptography.RandomNumberGenerator]::GetBytes(12); $enc = [XL.Pass]::FromKey($k, 17390, [string[]]@('192.168.1.23', '100.64.0.9')).Encode(); $e = ''; $dec = [XL.Pass]::Decode($enc, [ref]$e)
    & $chk '密码编码/解码' ($dec -and $dec.Port -eq 17390 -and $dec.Ips.Count -eq 2 -and $dec.Ips[0] -eq '192.168.1.23' -and [Convert]::ToHexString($dec.Key) -eq [Convert]::ToHexString($k)) $enc
    $bad = $enc.Substring(0, 8) + $(if ($enc[8] -eq 'A') { 'B' } else { 'A' }) + $enc.Substring(9); $e2 = ''
    & $chk '复制错一个字符会被发现' (-not [XL.Pass]::Decode($bad, [ref]$e2)) $e2
    $low = [XL.Pass]::Decode(($enc.ToLowerInvariant() -replace '-', ' '), [ref]$e2)
    & $chk '大小写 / 空格 / 连字符不影响' ($null -ne $low)
    # 2 owner credentials = the Python / Go / CU 54 reference
    $ok = ([Convert]::ToHexString([XL.Own]::OwnerKey('QP-ABCDE-FGHIJ-KLMNO-PQRST')).ToLowerInvariant() -eq 'fb6692c120a57a26f831f6d693b284542a827b0e15e30306bf2deb407714b9e0')
    & $chk '主人密钥 = Kaggle(Python/Go) 参考值' $ok
    $fp = [XL.Own]::Fp(); & $chk '机器指纹稳定(32 位十六进制)' ($fp -match '^[0-9a-f]{32}$' -and $fp -eq [XL.Own]::Fp()) $fp.Substring(0, 8)
    # 3 beacon unseal (vector from beacon_vectors.txt)
    $sealed = 'QB1.ABEiM0RVZneImaq7zN3u_w.0Qle50DgPvLxKrW3DDsYTRuXt_xIp29h1IUW3lVNkz3Al-Fd7TexAfNU6sseS5-c_RzXVei7o70tZ44OpjDDechz2AbAdll6mWd6QQ.GzD960IosGwJMTu1nfEkaA'
    $pl = [XL.Beacon]::Unseal('QP-ABCDE-FGHIJ-KLMNO-PQRST', $sealed)
    & $chk '地址密封 = Kaggle 参考向量(能解开 Kaggle 发布的地址)' ($pl -and [Text.Encoding]::UTF8.GetString($pl).Contains('a-b-c.trycloudflare.com'))
    & $chk '地址密封: 篡改 / 错码被拒绝' (($null -eq [XL.Beacon]::Unseal('QP-ABCDE-FGHIJ-KLMNO-PQRST', $sealed.Replace('GzD960', 'GzD961'))) -and ($null -eq [XL.Beacon]::Unseal('QP-ZZZZZ-FGHIJ-KLMNO-PQRST', $sealed)))
    & $chk '说话 / 搬声音 两种签名与 Kaggle 参考值一致' (([XL.Own]::Tag('QP-ABCDE-FGHIJ-KLMNO-PQRST', 'speak', '0123456789abcdef0123456789abcdef') -eq 'd5c8348da08740443d1731e502c851d58f6605bee135e61a561b02a147affb39') -and ([XL.Own]::Tag('QP-ABCDE-FGHIJ-KLMNO-PQRST', 'claim', '0123456789abcdef0123456789abcdef') -eq '59756b5302e3b2710b621bd1ab21a88ee63ed528ac207b72dff5e15f09458629'))
    # 4 loopback screen path (encrypted, real sockets)
    $jpg = [byte[]](0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6, 7, 8, 0xFF, 0xD9)
    $key = [Security.Cryptography.RandomNumberGenerator]::GetBytes(12); $sh = [XL.Sharer]::new($key); $sh.TestJpg = $jpg; $port = $sh.Start(18400, 18499)
    $startedHub = $false
    try {
        if (-not ([XL.Hub]::Port -gt 0 -and -not [XL.Hub]::Stopped)) { [XL.Hub]::Page = [Text.Encoding]::UTF8.GetBytes($script:XLH); [void][XL.Hub]::Start(17400, 17409); $startedHub = $true }
        $pw = [XL.Pass]::FromKey($key, $port, [string[]]@('127.0.0.1')).Encode(); $err = ''; $id = [XL.Hub]::Add($pw, [ref]$err)
        $t0 = [DateTime]::UtcNow; $l = [XL.Hub]::Get($id); while ($l.Frames -lt 2 -and ([DateTime]::UtcNow - $t0).TotalSeconds -lt 8) { Start-Sleep -Milliseconds 100 }
        & $chk '主机↔从机: 加密连接 + 画面送达' ($l.Frames -ge 1) ('frames ' + $l.Frames + ' ' + $l.Err)
        $hc = [Net.Http.HttpClient]::new(); $snap = $hc.GetByteArrayAsync("http://127.0.0.1:$([XL.Hub]::Port)/snap/$id.jpg").GetAwaiter().GetResult(); $hc.Dispose()
        & $chk '查看器页面取到的画面与发送的逐字节一致' ([Convert]::ToHexString($snap) -eq [Convert]::ToHexString($jpg))
        $wrong = [XL.Pass]::FromKey([Security.Cryptography.RandomNumberGenerator]::GetBytes(12), $port, [string[]]@('127.0.0.1')).Encode(); $id2 = [XL.Hub]::Add($wrong, [ref]$err); Start-Sleep -Milliseconds 1200
        $l2 = [XL.Hub]::Get($id2); & $chk '错误的密码连不上(从机拒绝)' ($l2.Frames -eq 0 -and $l2.Err) $l2.Err
        [void][XL.Hub]::Remove($id2); [void][XL.Hub]::Remove($id)
    } finally { $sh.Stop(); if ($startedHub) { [XL.Hub]::Stop() } }
    # 5 this PC
    if ($IsWindows) {
        $c = [XL.Cap]::new(); try { [ulong]$sg = 0; $g = $c.Grab(1280, [ref]$sg); $j = if ($g) { $c.Jpeg(60) } else { $null } } finally { $c.Dispose() }
        & $chk '本机屏幕抓取 + JPEG' ($g -and $j.Length -gt 2000) $(if ($j) { '' + $c.W + '×' + $c.H + ' ' + $j.Length + ' bytes' } else { '抓取失败(锁屏/远程桌面最小化?)' })
        try { $pl = [XL.Player]::new(); $pl.Dispose(); $okA = $true } catch { $okA = $false }
        & $chk '声音输出设备可用' $okA
        & $chk '防火墙已放行(从机才需要)' (XL-FwHas) '(没有就运行 xl fix)'
    } else { XL-Say '  (非 Windows: 跳过屏幕抓取 / 声卡 / 防火墙检查)' DarkGray }
    $ips = [XL.Net]::Addrs(); XL-Say ('  本机地址: ' + ($ips -join ' / ')) DarkGray
    if ($script:xlfail -eq 0) { XL-Say '全部通过。' Green } else { XL-Say ('有 ' + $script:xlfail + ' 项未通过。') Red }
}
function XL-Hold($o) {
    if ($env:XL_NOHOLD) { return }
    $cl = [Environment]::GetCommandLineArgs() -join ' '
    $auto = ($cl -match '(?i)\s-(file|command|c|f|encodedcommand)\s') -and ($cl -notmatch '(?i)-noexit')
    if (-not ($o.hold -or $auto)) { return }
    XL-Say '(保持运行中,Ctrl+C 退出)' DarkGray
    try { while ($true) { Start-Sleep -Seconds 5 } } finally { }
}
function XL-Help {
    XL-Say '星驿 Link · xl' Cyan
    XL-Say '  从机    xl share                   共享本机屏幕,得到密码 XL-…' White
    XL-Say '  主机    xl view <密码> [<密码>…]     在浏览器里同时看多台从机(再次运行可继续添加)' White
    XL-Say '  语音    xl voice [配对码]           让 Kaggle 克隆语音在【这台】电脑播放(主机或任意从机)' White
    XL-Say '          xl say 你好                 用克隆语音说话      xl voice -Release  放弃' White
    XL-Say '  其他    xl status | xl stop | xl fix(防火墙) | xl test(自检) | xl install' White
    XL-Say '  选项    share: -New 换新密码  -Name 名字  -Ip 指定地址     view: -NoOpen 不打开浏览器  -Forget 忘记已保存的从机' DarkGray
    XL-Say '          voice: -Url 直接给 Kaggle 地址  -Server 中继地址  -Pair 配对码' DarkGray
}

# ------------------------------------------------------------------------------------------------------ main
$script:XL_SELF = $MyInvocation.MyCommand.ScriptBlock.ToString()
$XL_CMD = if ($args.Count -gt 0) { ([string]$args[0]).ToLowerInvariant() } else { 'help' }
$XL_O = XL-Args @($args | Select-Object -Skip 1)
try {
    switch ($XL_CMD) {
        'share'   { XL-Share $XL_O }
        'view'    { XL-View $XL_O }
        'voice'   { XL-Voice $XL_O }
        'say'     { XL-Say-Cmd $XL_O }
        'stop'    { XL-Stop }
        'status'  { XL-Status }
        'fix'     { XL-Fix }
        'install' { XL-Install }
        'test'    { XL-Test }
        default   { XL-Help }
    }
} catch {
    Write-Host ('✗ ' + $_.Exception.Message) -ForegroundColor Red
    if ($env:XL_DEBUG) { Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray }
}
