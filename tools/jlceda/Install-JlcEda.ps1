#requires -Version 7.0
<#
.SYNOPSIS
  星驿 CU 69.0 · 嘉立创EDA 专业版 CLI / Skill 体检与安装 (只改本文件;星驿启动器、引擎一个字节不动)

.DESCRIPTION
  默认【只读体检】:找客户端 -> 核对版本 -> 问 CLI 的 doctor / mode -> 检查 Skill 是否在位。
  加 -Install 才会写文件;写之前先下载到临时目录、校验结构、原子替换,失败自动还原,绝不留下半截目录。

  它做什么:
    1. 找嘉立创EDA 专业版【桌面版】自带的命令行 lceda-pro (国际版 easyeda-pro),要求 v4.1.70+。
       客户端本身【不会】被下载或安装(官方 Skill 的硬规则);没装时只告诉你官方下载地址。
    2. 安装两个官方 Skill:
         easyeda-api  (官方 API 文档,星驿引擎直接读它的 references/_quick-reference.md,有了它第一次画板不用再等后台下载)
         easyeda-cli  (官方 CLI Skill:探测客户端、渐进式 doc 查询、Source API 写法与等待屏障)
    3. 可选 -Extra:用 npx skills 装第三方硬件设计 Skill (第三方代码,默认不装)。

  用法:
    pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1               # 只读体检
    pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Install      # 安装 / 修复 Skill
    pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Update       # 重新下载,内容有变化才替换
    pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Json         # 机器可读结果

  环境变量:
    XY_EDA_EXE=<lceda-pro.exe 完整路径>   手动指定客户端
    XY_EDA_EDITION=lceda-pro|easyeda-pro  两个版本都装时选哪个 (默认 lceda-pro = 国内版)
    XY_GH_MIRROR=<前缀>                   GitHub 加速前缀 (自己信得过的才填;默认不使用任何第三方代理)
#>
[CmdletBinding()]
param(
    [switch]$Install,
    [switch]$Update,
    [switch]$Force,
    [switch]$Extra,
    [switch]$SetHalfOffline,
    [switch]$Quiet,
    [switch]$Json,
    [switch]$PassThru,      # 把结果对象交还给调用者 (启动器用)
    [string]$Mirror = $env:XY_GH_MIRROR,
    [string]$HomeDir = '',
    [string[]]$Targets = @('claude', 'agents'),
    [int]$TimeoutSec = 20,      # 兼容旧参数 (69.0 起由 BudgetSec 统一控制)
    [int]$BudgetSec = 40        # 所有 Skill 下载的【总】时限 (秒)
)

$ErrorActionPreference = 'Stop'
$script:Ver = '69.0'
$script:MinCli = [version]'4.1.70'
$script:RecCli = [version]'4.1.118'
$script:Win = [bool]$IsWindows
$script:Warn = [Collections.Generic.List[string]]::new()

function Say([string]$t, [string]$color = 'Gray') { if (-not $Quiet -and -not $Json) { Write-Host $t -ForegroundColor $color } }
function Warn([string]$t) { $script:Warn.Add($t); Say ('  [注意] ' + $t) 'Yellow' }

if (-not $HomeDir) { $HomeDir = [Environment]::GetFolderPath('UserProfile'); if (-not $HomeDir) { $HomeDir = $HOME } }

# ------------------------------------------------------------------ 运行客户端命令 (GUI 子系统的 exe 用 PowerShell 的 & 抓不到输出,所以走 .NET 进程 + 文件重定向兜底)
function Invoke-Cli([string]$exe, [string[]]$cliArgs, [int]$sec = 20) {
    $so = ''; $se = ''; $to = $false
    try {
        $psi = [Diagnostics.ProcessStartInfo]::new($exe)
        foreach ($a in $cliArgs) { [void]$psi.ArgumentList.Add($a) }
        $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.CreateNoWindow = $true
        $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
        $p = [Diagnostics.Process]::Start($psi)
        $ot = $p.StandardOutput.ReadToEndAsync(); $et = $p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit($sec * 1000)) { $to = $true; try { $p.Kill($true) } catch { } } else { $p.WaitForExit() }
        try { [void]$ot.Wait(3000); $so = [string]$ot.Result } catch { }
        try { [void]$et.Wait(1000); $se = [string]$et.Result } catch { }
    } catch { return @{ Ok = $false; Out = ''; Err = $_.Exception.Message; Timeout = $false } }
    if (-not $to -and -not (($so + $se).Trim()) -and $script:Win) {
        try {
            $tmp = Join-Path ([IO.Path]::GetTempPath()) ('xy69-' + [guid]::NewGuid().ToString('N')); $fo = $tmp + '.out'; $fe = $tmp + '.err'
            $q = @($cliArgs | ForEach-Object { if ($_ -match '[\s"]' -or $_ -eq '') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ } })
            $sp = Start-Process -FilePath $exe -ArgumentList $q -PassThru -WindowStyle Hidden -RedirectStandardOutput $fo -RedirectStandardError $fe
            if (-not $sp.WaitForExit($sec * 1000)) { $to = $true; try { $sp.Kill($true) } catch { } } else { $sp.WaitForExit() }
            if (Test-Path -LiteralPath $fo) { $so = [IO.File]::ReadAllText($fo) }
            if (Test-Path -LiteralPath $fe) { $se = [IO.File]::ReadAllText($fe) }
            Remove-Item -LiteralPath $fo, $fe -Force -ErrorAction SilentlyContinue
        } catch { }
    }
    return @{ Ok = (-not $to); Out = $so; Err = $se; Timeout = $to }
}

# 每条命令都返回 {"ok":bool,"value":...,"error":{...}}:只认顶层 ok
function Read-Envelope([string]$s) {
    if (-not $s) { return $null }
    $i = $s.IndexOf('{'); $j = $s.LastIndexOf('}')
    if ($i -lt 0 -or $j -le $i) { return $null }
    try { $o = $s.Substring($i, $j - $i + 1) | ConvertFrom-Json -ErrorAction Stop; if ($null -ne $o.PSObject.Properties['ok']) { return $o } } catch { }
    return $null
}

# ------------------------------------------------------------------ 找客户端
function Get-ExeNames { if ($script:Win) { @('lceda-pro.exe', 'easyeda-pro.exe') } else { @('lceda-pro', 'easyeda-pro') } }

function Find-ClientCandidates {
    $c = [Collections.Generic.List[object]]::new()
    $add = { param($p, $src) if ($p -and (Test-Path -LiteralPath $p -PathType Leaf)) { $c.Add([pscustomobject]@{ Exe = (Resolve-Path -LiteralPath $p).Path; Source = $src }) } }
    foreach ($e in @($env:XY_EDA_EXE, $env:CU49_CLI_EXE)) { & $add $e '环境变量' }
    foreach ($n in 'lceda-pro', 'easyeda-pro') {
        try { $g = Get-Command $n -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1; if ($g -and $g.Source) { & $add $g.Source 'PATH' } } catch { }
    }
    $look = {
        param($dir, $src)
        if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { return }
        foreach ($n in (Get-ExeNames)) {
            & $add (Join-Path $dir $n) $src
            try { foreach ($sub in @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue | Select-Object -First 12)) { & $add (Join-Path $sub.FullName $n) $src } } catch { }
        }
    }
    if ($script:Win) {
        foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*') {
            try { foreach ($e in @(Get-ItemProperty -Path $k -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match '(?i)lceda|easyeda|嘉立创EDA|立创EDA' -and $_.InstallLocation })) { & $look ([string]$e.InstallLocation).Trim('"') '注册表' } } catch { }
        }
        $roots = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $(if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Programs' }), $env:LOCALAPPDATA, 'C:\', 'D:\', 'E:\', 'C:\Program Files', 'D:\Program Files', 'E:\Program Files') | Where-Object { $_ } | Select-Object -Unique
        foreach ($r in $roots) {
            if (-not (Test-Path -LiteralPath $r -PathType Container)) { continue }
            try { foreach ($d in @(Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)lceda|easyeda|嘉立创' })) { & $look $d.FullName '常见目录' } } catch { }
        }
    } else {
        foreach ($d in '/opt/lceda-pro', '/opt/easyeda-pro', '/usr/local/bin', (Join-Path $HomeDir '.local/bin')) { & $look $d '常见目录' }
        foreach ($app in Get-ChildItem '/Applications' -Directory -Filter '*.app' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)lceda|easyeda|嘉立创' }) { & $look (Join-Path $app.FullName 'Contents/MacOS') 'Applications' }
    }
    # 去重 (Windows 路径不区分大小写)
    $seen = @{}; $out = [Collections.Generic.List[object]]::new()
    foreach ($x in $c) { $k = $(if ($script:Win) { $x.Exe.ToLowerInvariant() } else { $x.Exe }); if (-not $seen.ContainsKey($k)) { $seen[$k] = 1; $out.Add($x) } }
    return @($out)
}

function Get-ClientInfo($cand) {
    $exe = $cand.Exe
    $leaf = [IO.Path]::GetFileNameWithoutExtension($exe).ToLowerInvariant()
    $edition = $(if ($leaf -eq 'easyeda-pro') { 'international' } else { 'mainland' })
    $info = [ordered]@{ Exe = $exe; Dir = (Split-Path -Parent $exe); Command = $leaf; Edition = $edition; Source = $cand.Source; Version = $null; Build = ''; Cli = $false; OnPath = $false }
    $h = Invoke-Cli $exe @('--help') 20
    $head = (($h.Out + "`n" + $h.Err) -split "`r?`n" | Select-Object -First 8) -join "`n"
    if ($head -match '(?i)(\d+\.\d+\.\d+)(?:\.([0-9a-f]{6,}))?') { try { $info.Version = [version]$Matches[1] } catch { }; if ($Matches[2]) { $info.Build = $Matches[2] } }
    if (-not $info.Version) {
        $vf = Join-Path $info.Dir 'version'
        if (Test-Path -LiteralPath $vf -PathType Leaf) { try { $t = [IO.File]::ReadAllText($vf); if ($t -match '(\d+\.\d+\.\d+)') { $info.Version = [version]$Matches[1] } } catch { } }
    }
    $info.Cli = [bool]($h.Ok -and ($head -match '(?i)usage|command|invoke|session|doctor|EasyEDA|JLCEDA|嘉立创'))
    try { $g = Get-Command $leaf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1; if ($g -and $g.Source) { $info.OnPath = ((Resolve-Path -LiteralPath $g.Source).Path -eq $exe) } } catch { }
    return [pscustomobject]$info
}

# ------------------------------------------------------------------ Skill 规格 (下载地址按“国内最快 -> 官方 GitHub”排序)
$script:Skills = @(
    @{ Name = 'easyeda-api'; Required = 'references/_quick-reference.md'; Role = '官方 API 文档 (星驿引擎离线读取)'
       Urls = @('https://image.lceda.cn/files/easyeda-api.zip', 'https://codeload.github.com/easyeda/easyeda-api-skill/zip/refs/heads/main'); Gh = @('https://codeload.github.com/easyeda/easyeda-api-skill/zip/refs/heads/main') },
    @{ Name = 'easyeda-cli'; Required = 'SKILL.md'; Role = '官方 CLI Skill (探测客户端 / doc 渐进查询 / Source API)'
       Urls = @('https://codeload.github.com/easyeda/easyeda-cli-skill/zip/refs/heads/main'); Gh = @('https://codeload.github.com/easyeda/easyeda-cli-skill/zip/refs/heads/main') }
)

function Get-TargetRoots {
    $r = [Collections.Generic.List[object]]::new()
    foreach ($t in $Targets) {
        switch ($t.ToLowerInvariant()) {
            'claude' { $r.Add(@{ Id = 'claude'; Root = (Join-Path $(if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HomeDir '.claude' }) 'skills') }) }
            'agents' { $r.Add(@{ Id = 'agents'; Root = (Join-Path (Join-Path $HomeDir '.agents') 'skills') }) }
            'codex'  { $r.Add(@{ Id = 'codex'; Root = (Join-Path $(if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HomeDir '.codex' }) 'skills') }) }
            'opencode' { $r.Add(@{ Id = 'opencode'; Root = (Join-Path $HomeDir '.config/opencode/skills') }) }
        }
    }
    # 机器上已有 ~/.codex 就顺手一起装 (Codex 读它)
    $cx = Join-Path $HomeDir '.codex'
    if ((Test-Path -LiteralPath $cx -PathType Container) -and -not ($r | Where-Object { $_.Id -eq 'codex' })) { $r.Add(@{ Id = 'codex'; Root = (Join-Path $cx 'skills') }) }
    return @($r)
}

function Get-SkillState([string]$dest, [string]$required) {
    if (-not (Test-Path -LiteralPath $dest -PathType Container)) { return 'missing' }
    if (-not (Test-Path -LiteralPath (Join-Path $dest $required) -PathType Leaf)) { return 'broken' }
    if (Test-Path -LiteralPath (Join-Path $dest '.xy-install.json') -PathType Leaf) { return 'ok' }
    return 'manual'
}

function Get-Sha256([string]$p) { return ([BitConverter]::ToString([Security.Cryptography.SHA256]::HashData([IO.File]::ReadAllBytes($p))) -replace '-', '').ToLowerInvariant() }

# 69.0:下载改成“并行赛跑 + 内容校验”。
#   68.0 是按顺序一个一个试、每个最多等 20 s —— 国内镜像在境外慢、GitHub 在国内慢,最坏情况白白等 20 s。
#   现在所有地址同时开跑,【第一个内容合格的】获胜 (合格 = 是 zip,且里面真的有 Required 文件),其余立刻取消。
#   所有 Skill 同时开跑,总时限只有一个 ($BudgetSec)。全部失败时再整体重来一轮 (时限允许的话)。
function Test-ZipBytes([byte[]]$b, [string]$required) {
    if (-not $b -or $b.Length -lt 512 -or $b.Length -gt 80MB) { return ('文件大小不合理 (' + $(if ($b) { $b.Length } else { 0 }) + ' 字节)') }
    $ms = [IO.MemoryStream]::new($b)
    try {
        $z = [IO.Compression.ZipArchive]::new($ms, [IO.Compression.ZipArchiveMode]::Read)
        try {
            if ($z.Entries.Count -lt 1) { return 'zip 是空的' }
            $want = $required.Replace('\', '/')
            foreach ($e in $z.Entries) { $n = $e.FullName.Replace('\', '/'); if ($n -eq $want -or $n.EndsWith('/' + $want)) { return '' } }
            return ('压缩包里没有 ' + $required)
        } finally { $z.Dispose() }
    } catch { return ('不是有效的 zip: ' + $_.Exception.Message) } finally { $ms.Dispose() }
}

function Get-RaceUrls($spec) {
    $urls = [Collections.Generic.List[string]]::new()
    if ($Mirror) { foreach ($g in $spec.Gh) { $urls.Add(($Mirror.TrimEnd('/') + '/' + $g)) } }
    foreach ($u in $spec.Urls) { $urls.Add($u) }
    return @($urls | Select-Object -Unique)
}

function Start-ZipRace($spec) {
    $h = [Net.Http.HttpClientHandler]::new()
    try { $h.AutomaticDecompression = [Net.DecompressionMethods]::All; $h.DefaultProxyCredentials = [Net.CredentialCache]::DefaultCredentials } catch { }
    $http = [Net.Http.HttpClient]::new($h)
    $http.Timeout = [TimeSpan]::FromSeconds([Math]::Max(5, $BudgetSec))
    [void]$http.DefaultRequestHeaders.UserAgent.TryParseAdd('xingyi-eda/' + $script:Ver)
    $cts = [Threading.CancellationTokenSource]::new()
    $items = @(foreach ($u in (Get-RaceUrls $spec)) { [pscustomobject]@{ Url = $u; Task = $http.GetByteArrayAsync($u, $cts.Token); State = 'run'; Why = '' } })
    return [pscustomobject]@{ Spec = $spec; Http = $http; Cts = $cts; Items = $items; Wave = 1 }
}

function Wait-ZipRace($race, [string]$out, [DateTime]$deadline) {
    $win = $null; $why = ''
    try {
        while (-not $win) {
            $pending = @($race.Items | Where-Object { $_.State -eq 'run' })
            if (-not $pending.Count) {
                if ($race.Wave -lt 2 -and ($deadline - [DateTime]::UtcNow).TotalSeconds -gt 4) {
                    Start-Sleep -Milliseconds 600; $race.Wave = 2
                    foreach ($it in $race.Items) { $it.Task = $race.Http.GetByteArrayAsync($it.Url, $race.Cts.Token); $it.State = 'run' }
                    continue
                }
                break
            }
            $left = ($deadline - [DateTime]::UtcNow).TotalMilliseconds
            if ($left -le 0) { $why += ' (总时限 ' + $BudgetSec + ' s 已到)'; break }
            [void][Threading.Tasks.Task]::WaitAny([Threading.Tasks.Task[]]@($pending | ForEach-Object { $_.Task }), [int][Math]::Min(500, $left))
            foreach ($it in $pending) {
                if (-not $it.Task.IsCompleted) { continue }
                if ($it.Task.IsCanceled) { $it.State = 'fail'; $it.Why = '已取消'; continue }
                if ($it.Task.IsFaulted) { $it.State = 'fail'; $it.Why = $it.Task.Exception.GetBaseException().Message; $why = $it.Url + ' -> ' + $it.Why; continue }
                $bytes = [byte[]]$it.Task.Result
                $bad = Test-ZipBytes $bytes $race.Spec.Required
                if ($bad) { $it.State = 'fail'; $it.Why = $bad; $why = $it.Url + ' -> ' + $bad; continue }
                $it.State = 'win'
                [IO.File]::WriteAllBytes($out, $bytes)
                $win = @{ Ok = $true; Url = $it.Url; Sha = ([BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($bytes)) -replace '-', '').ToLowerInvariant() }
                break
            }
        }
    } finally {
        try { $race.Cts.Cancel() } catch { }
        try { $race.Http.Dispose() } catch { }
        try { $race.Cts.Dispose() } catch { }
    }
    if ($win) { return $win }
    return @{ Ok = $false; Error = $(if ($why) { $why } else { '没有可用的下载地址' }) }
}

# 解开后可能多套了一层 (GitHub 的 xxx-main/):找到真正含 Required 的那一层 —— 官方 README 特别提醒的“嵌套目录”坑
function Find-SkillRoot([string]$dir, [string]$required, [int]$depth = 0) {
    if (Test-Path -LiteralPath (Join-Path $dir $required) -PathType Leaf) { return $dir }
    if ($depth -ge 2) { return $null }
    foreach ($d in @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue)) { $r = Find-SkillRoot $d.FullName $required ($depth + 1); if ($r) { return $r } }
    return $null
}

function Install-OneSkill($spec, $roots, [string]$zip, $zinfo) {
    $res = @()
    $work = Join-Path ([IO.Path]::GetTempPath()) ('xy69-x-' + [guid]::NewGuid().ToString('N'))
    try {
        New-Item -ItemType Directory -Force -Path $work | Out-Null
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $work)       # .NET 自带 zip-slip 防护:条目越界会抛异常
        $src = Find-SkillRoot $work $spec.Required
        if (-not $src) { throw ('压缩包里找不到 ' + $spec.Required + ' (目录结构变了?)') }
        foreach ($t in $roots) {
            $dest = Join-Path $t.Root $spec.Name
            $state = Get-SkillState $dest $spec.Required
            try {
                $mk = Join-Path $dest '.xy-install.json'
                if ($state -eq 'ok' -and -not $Update -and -not $Force) { $res += [pscustomobject]@{ Target = $t.Id; Path = $dest; State = 'ok'; Action = '已在位' }; continue }
                if ($state -eq 'ok' -and $Update -and -not $Force) {
                    try { $m = Get-Content -LiteralPath $mk -Raw | ConvertFrom-Json; if ($m.sha256 -eq $zinfo.Sha) { $res += [pscustomobject]@{ Target = $t.Id; Path = $dest; State = 'ok'; Action = '已是最新' }; continue } } catch { }
                }
                if ($state -eq 'manual' -and -not $Force) { $res += [pscustomobject]@{ Target = $t.Id; Path = $dest; State = 'manual'; Action = '手动安装的版本,已保留 (-Force 才覆盖)' }; continue }
                New-Item -ItemType Directory -Force -Path $t.Root | Out-Null
                $new = $dest + '.xy-new'; $old = $dest + '.xy-old'
                foreach ($x in $new, $old) { if (Test-Path -LiteralPath $x) { Remove-Item -LiteralPath $x -Recurse -Force } }
                Copy-Item -LiteralPath $src -Destination $new -Recurse -Force
                if (-not (Test-Path -LiteralPath (Join-Path $new $spec.Required) -PathType Leaf)) { throw '复制后校验失败' }
                @{ installer = $script:Ver; skill = $spec.Name; source = $zinfo.Url; sha256 = $zinfo.Sha; installedAt = [DateTime]::UtcNow.ToString('o') } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $new '.xy-install.json') -Encoding utf8
                $had = Test-Path -LiteralPath $dest
                if ($had) { Move-Item -LiteralPath $dest -Destination $old }
                try { Move-Item -LiteralPath $new -Destination $dest }
                catch { if ($had -and (Test-Path -LiteralPath $old)) { Move-Item -LiteralPath $old -Destination $dest -Force }; throw }
                if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force -ErrorAction SilentlyContinue }
                $res += [pscustomobject]@{ Target = $t.Id; Path = $dest; State = 'ok'; Action = $(if ($had) { '已更新' } else { '已安装' }) }
            } catch { $res += [pscustomobject]@{ Target = $t.Id; Path = $dest; State = 'error'; Action = ('失败: ' + $_.Exception.Message) } }
        }
    } finally { if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue } }
    return $res
}

# ================================================================== 主流程
try { [void][IO.Compression.ZipFile] } catch { Add-Type -AssemblyName System.IO.Compression.FileSystem }
$sw = [Diagnostics.Stopwatch]::StartNew()
$Rep = [ordered]@{
    Version = $script:Ver; ClientOk = $false; Command = ''; Exe = ''; ClientDir = ''; Edition = ''; ClientVersion = ''; VersionOk = $false; OnPath = $false; Ambiguous = $false
    Connected = $null; Mode = ''; DocsDir = ''; Skills = @(); Warnings = @(); Env = [ordered]@{}; Ms = 0
}

Say ''
Say ('  嘉立创EDA 通道 · CU ' + $script:Ver + '  (体检' + $(if ($Install -or $Update) { ' + 安装' } else { ',只读' }) + ')') 'Cyan'

# ---- 1. 客户端
$cands = @(Find-ClientCandidates)
$infos = @(); foreach ($x in ($cands | Select-Object -First 4)) { try { $infos += Get-ClientInfo $x } catch { } }
$infos = @($infos | Where-Object { $_.Cli })
if (-not $infos.Count) {
    Say '  [缺失] 没有找到嘉立创EDA 专业版【桌面版】的命令行 (lceda-pro)。' 'Yellow'
    Say '         网页版没有 CLI。请安装桌面客户端 v4.1.70+ (推荐 v4.1.118+): https://lceda.cn  (国际版 easyeda.com)' 'Yellow'
    Say '         安装后重开终端即可;客户端本身不会被本脚本下载 (官方 Skill 的硬规则)。画板仍可走星驿原有的 桥接/网页 通道。' 'Gray'
} else {
    $ed = [string]$env:XY_EDA_EDITION
    $pick = $null
    if ($ed) { $pick = @($infos | Where-Object { $_.Command -eq $ed } | Sort-Object Version -Descending)[0] }
    if (-not $pick) { $pick = @($infos | Sort-Object @{ Expression = { if ($_.Command -eq 'lceda-pro') { 0 } else { 1 } } }, @{ Expression = { $_.Version }; Descending = $true })[0] }
    $Rep.ClientOk = $true; $Rep.Command = $pick.Command; $Rep.Exe = $pick.Exe; $Rep.ClientDir = $pick.Dir; $Rep.Edition = $pick.Edition
    $Rep.ClientVersion = $(if ($pick.Version) { [string]$pick.Version } else { '' }); $Rep.OnPath = $pick.OnPath
    $Rep.Ambiguous = [bool](@($infos | Select-Object -ExpandProperty Command -Unique).Count -gt 1)
    $Rep.VersionOk = [bool]($pick.Version -and $pick.Version -ge $script:MinCli)
    Say ('  [ ok ] 客户端 ' + $pick.Command + ' ' + $Rep.ClientVersion + ' (' + $(if ($pick.Edition -eq 'mainland') { '国内版 嘉立创EDA' } else { '国际版 EasyEDA' }) + ')  ' + $pick.Exe + '   [来源: ' + $pick.Source + ']') 'Green'
    if ($Rep.Ambiguous) { $other = $(if ($pick.Command -eq 'lceda-pro') { 'easyeda-pro' } else { 'lceda-pro' }); Warn ('两个版本都装了,本次使用 ' + $pick.Command + ' (想用另一个: $env:XY_EDA_EDITION=''' + $other + ''');同一任务里不要混用。') }
    if (-not $pick.Version) { Warn '读不到版本号;CLI 需要 v4.1.70+,请自行确认。' }
    elseif (-not $Rep.VersionOk) { Warn ('版本 ' + $pick.Version + ' 低于 4.1.70,没有 CLI 能力 —— 请升级客户端。') }
    elseif ($pick.Version -lt $script:RecCli) { Warn ('版本 ' + $pick.Version + ' 可用,但推荐 4.1.118+ (Source API 与画布一致性等待屏障)。') }
    if (-not $pick.OnPath) { Say '  [提示] 它不在 PATH 里:星驿会用绝对路径调用 (本进程已自动补 PATH,无需你操作)。' 'DarkGray' }
    if ($pick.Exe -match '(?i)unins|update|crash|helper|setup') { Warn '安装路径里含 setup/update 等字样,星驿引擎的候选过滤会跳过它;已通过 CU49_CLI_EXE 直接指定,若仍找不到请把客户端装到不含这些词的目录。' }

    # ---- 2. doctor / mode (这两条不需要编辑器在运行)
    if ($Rep.VersionOk) {
        $d = Invoke-Cli $pick.Exe @('doctor') 25; $de = Read-Envelope $d.Out
        if ($de -and $de.ok) {
            $Rep.Connected = [bool]$de.value.connected
            if ($Rep.Connected) { Say ('  [ ok ] 编辑器已连接 (bridge ' + $de.value.bridgeVersion + ')' + $(if ($de.value.versionMatch -eq $false) { ' —— 但 CLI 与桥版本不一致,请重启编辑器' } else { '' })) 'Green' }
            else { Say '  [等待] 客户端已装好,但还没有打开编辑器窗口:打开 嘉立创EDA 专业版 (或星驿里 /eda open)。' 'Yellow' }
            if ($de.value.versionMatch -eq $false) { Warn 'CLI 与编辑器桥版本不一致:重启编辑器;仍不行就升级客户端。' }
        } else { Say ('  [等待] doctor 没有给出结果 (' + $(if ($d.Timeout) { '超时' } else { '无 JSON 输出' }) + '),不影响安装 Skill。') 'DarkGray' }
        $m = Invoke-Cli $pick.Exe @('mode', 'query') 20; $me = Read-Envelope $m.Out
        if ($me -and $me.ok) {
            $Rep.Mode = [string]$me.value.mode
            Say ('  [模式] ' + $Rep.Mode + $(switch ($Rep.Mode) { 'HALF_OFFLINE' { '  (推荐:本地 .eprj3 工程 + CLI,最稳)' } 'ONLINE' { '  (在线模式不能切换;想要半离线请在启动客户端时选择)' } 'OFFLINE' { '  (全离线:没有云端/团队库)' } default { '' } })) $(if ($Rep.Mode -eq 'HALF_OFFLINE') { 'Green' } else { 'Gray' })
            if ($SetHalfOffline) {
                if ($Rep.Mode -eq 'OFFLINE') { $s = Invoke-Cli $pick.Exe @('mode', 'switch', '--target', 'half_offline') 20; $se = Read-Envelope $s.Out; if ($se -and $se.ok) { $Rep.Mode = 'HALF_OFFLINE'; Say '  [ ok ] 已切到半离线模式 (全局、持久;不重启编辑器,已开的窗口继续按原样运行)。' 'Green' } else { Warn '切换半离线失败,请在客户端里手动切换。' } }
                elseif ($Rep.Mode -eq 'ONLINE') { Warn 'ONLINE 模式无法用命令切换,请在启动客户端时选择“半离线”。' }
            }
        }
    }
}

# ---- 3. Skill
$roots = @(Get-TargetRoots)
$need = @{}
foreach ($spec in $script:Skills) {
    foreach ($t in $roots) { $st = Get-SkillState (Join-Path $t.Root $spec.Name) $spec.Required; if ($st -eq 'missing' -or $st -eq 'broken' -or $Update -or ($Force -and $st -ne 'ok')) { $need[$spec.Name] = $true } }
}
$all = @()
$races = @{}; $deadline = [DateTime]::UtcNow.AddSeconds($BudgetSec)
if ($Install -or $Update) { foreach ($spec in $script:Skills) { if ($need.ContainsKey($spec.Name)) { try { $races[$spec.Name] = Start-ZipRace $spec } catch { Warn ($spec.Name + ' 无法开始下载: ' + $_.Exception.Message) } } } }
foreach ($spec in $script:Skills) {
    $rows = @()
    if (($Install -or $Update) -and $need.ContainsKey($spec.Name)) {
        $zip = Join-Path ([IO.Path]::GetTempPath()) ('xy69-' + $spec.Name + '-' + [guid]::NewGuid().ToString('N') + '.zip')
        try {
            $z = $(if ($races.ContainsKey($spec.Name)) { Wait-ZipRace $races[$spec.Name] $zip $deadline } else { @{ Ok = $false; Error = '下载没有启动' } })
            if ($z.Ok) { Say ('  [下载] ' + $spec.Name + '  <- ' + $z.Url + '  sha256 ' + $z.Sha.Substring(0, 12)) 'DarkGray'; $rows = @(Install-OneSkill $spec $roots $zip $z) }
            else { Warn ($spec.Name + ' 下载失败 (' + $z.Error + ')。可设 XY_GH_MIRROR 或稍后重试;星驿原有的后台下载仍会作为兜底。'); $rows = @($roots | ForEach-Object { [pscustomobject]@{ Target = $_.Id; Path = (Join-Path $_.Root $spec.Name); State = 'error'; Action = '下载失败' } }) }
        } finally { Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue }
    } else {
        $rows = @($roots | ForEach-Object { $s = Get-SkillState (Join-Path $_.Root $spec.Name) $spec.Required; [pscustomobject]@{ Target = $_.Id; Path = (Join-Path $_.Root $spec.Name); State = $s; Action = $(switch ($s) { 'ok' { '已在位' } 'manual' { '手动安装,可用' } 'broken' { '目录不完整 (加 -Install 修复)' } default { '未安装 (加 -Install)' } }) } })
    }
    foreach ($r in $rows) {
        $col = switch ($r.State) { 'ok' { 'Green' } 'manual' { 'Green' } 'error' { 'Red' } default { 'Yellow' } }
        Say ('  [' + $(if ($r.State -in 'ok', 'manual') { ' ok ' } elseif ($r.State -eq 'error') { 'FAIL' } else { '缺失' }) + '] ' + $spec.Name.PadRight(12) + ' ' + $r.Target.PadRight(7) + ' ' + $r.Action + '   ' + $r.Path) $col
        $all += [pscustomobject]@{ Skill = $spec.Name; Target = $r.Target; State = $r.State; Action = $r.Action; Path = $r.Path }
    }
}
$Rep.Skills = $all

# 引擎读文档的目录:第一个真正含 references/_quick-reference.md 的
foreach ($x in @($all | Where-Object { $_.Skill -eq 'easyeda-api' -and $_.State -in 'ok', 'manual' })) { $Rep.DocsDir = $x.Path; break }

# ---- 4. 可选: 第三方 Skill (npx skills)
if ($Extra) {
    $npx = Get-Command npx -ErrorAction SilentlyContinue
    if (-not $npx) { Warn '没有 npx (Node.js),跳过 -Extra。' }
    else {
        Say '  [注意] -Extra 会运行第三方的 Skill 安装器 (npx skills),代码不是官方的,请自行评估。' 'Yellow'
        foreach ($repo in 'SeaHi-Mo/jlc-hw-skills', 'Chenzhouhui/lceda-pro-design') {
            try {
                $job = Start-Job -ScriptBlock { param($r) & npx --yes skills add $r -a codex -g -y 2>&1 | Out-String } -ArgumentList $repo
                if (Wait-Job $job -Timeout 150) { Say ('  [ ok ] npx skills add ' + $repo) 'Green' } else { Stop-Job $job; Warn ($repo + ' 超时 (150s)') }
                Remove-Job $job -Force -ErrorAction SilentlyContinue
            } catch { Warn ($repo + ' 失败: ' + $_.Exception.Message) }
        }
    }
}

# ---- 5. 给星驿引擎的环境变量 (只用引擎自己支持的开关;用户已设置的一律不覆盖)
if ($Rep.ClientOk -and $Rep.VersionOk) { $Rep.Env['CU49_CLI_EXE'] = $Rep.Exe }
if ($Rep.DocsDir) { $Rep.Env['CU46_DOCS'] = $Rep.DocsDir }
$Rep.Warnings = @($script:Warn)
$Rep.Ms = [int]$sw.ElapsedMilliseconds

$bad = @($all | Where-Object { $_.State -in 'missing', 'broken', 'error' }).Count
Say ''
if ($Rep.ClientOk -and $Rep.VersionOk -and -not $bad) { Say ('  结论: 就绪。用时 ' + $Rep.Ms + ' ms。画板时星驿会先走官方 CLI 通道,文档离线读取。') 'Green' }
elseif ($Rep.ClientOk -and $Rep.VersionOk) { Say ('  结论: 客户端就绪,Skill 还差 ' + $bad + ' 项 —— 运行时加 -Install。') 'Yellow' }
else { Say '  结论: 客户端还没就绪 (见上)。其余功能不受影响。' 'Yellow' }
Say ''

if ($Json) { [pscustomobject]$Rep | ConvertTo-Json -Depth 6 }
elseif ($PassThru) { [pscustomobject]$Rep }
