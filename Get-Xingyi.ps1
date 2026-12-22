# 星驿 Xingyi · Get-Xingyi.ps1  引导器 v2（只覆盖本文件；引擎 / 启动器 / 网页一个字节都不改）
#
# 一行命令（PowerShell 7.4+，普通交互窗口；主机和从机都用这一行）：
#   irm https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/Get-Xingyi.ps1 | iex
# 备用（jsDelivr 不通时）：
#   irm https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/Get-Xingyi.ps1 | iex
#
# 它解决的问题（v1 已有）：
#   1) jsDelivr 的 @main 是“分支缓存”（最长 12 小时），GitHub 已是新版而 CDN 仍发旧版。
#      → 先向 GitHub 问“main 现在是哪个提交(SHA)”，再按 @<SHA> 下载（@<SHA> 的内容永远不变）。
#   2) Install-Xingyi.ps1 需要 $PSScriptRoot 旁边有 “computer use” 和 web\index.html。
#      → 整套下载到 %LOCALAPPDATA%\xingyi\app\<SHA前12位>\ 后，以“文件”方式运行。
#   3) 能连上 GitHub API 时，用 git blob SHA-1 逐字节对照文件树，不一致就换镜像重下。
#
# v2 新增（全部是引导层加固，不碰引擎）：
#   A) 还没有 PowerShell 7.4+（例如在自带的 Windows PowerShell 5.1 里粘贴了命令）：
#      不再只报错——找到已装的 pwsh 就在新窗口里自动重跑；没有就用 winget 安装（先问你一次）再重跑。
#   B) 提交号解析多一条后备：GitHub API（每小时 60 次/IP，校园网/公司网共用出口时很容易被限流）
#      → git 智能 HTTP（github.com 主站，不走 API 限额）→ atom 订阅 → 才退到“浮动缓存”。
#   C) 下载更快失败、更少重复：每个镜像连接超时 15 秒、数据流停顿超过 30 秒即判失败（v1 的 -TimeoutSec 只管连接，下载中途卡住会无限等）；某镜像连不上后，后面的文件先不再等它；
#      整轮都失败时再整体重试 1 轮。
#   D) 自检与排错开关：XY_DIAG=1 只测各镜像连通性与耗时；XY_SKIP_HOSTS=a,b 跳过指定镜像。
#
# 开关：XY_REF=<分支/标签/完整SHA> 固定版本(回滚用) | XY_OFFLINE=1 直接用本机最新缓存 | XY_STRICT=1 下载失败不退回旧缓存
#       XY_NOPURGE=1 不顺手清 jsDelivr 旧缓存 | XY_PROFILE=1 子进程加载你的 PowerShell 配置文件(默认不加载)
#       XY_BOOT_TEST=1 只下载校验，不启动(自检用) | XY_AUTOINSTALL=1 缺 PowerShell 7 时不再询问直接用 winget 安装
#       XY_DIAG=1 只做网络连通性诊断 | XY_SKIP_HOSTS=cdn.jsdelivr.net,gcore.jsdelivr.net 跳过这些镜像主机
#
# 兼容性：本文件的语法同时能被 Windows PowerShell 5.1 解析（版本检查必须在 5.1 里也能运行），
#         所以不使用三元运算符 / ?? / && / || 等 PowerShell 7 专有语法。

function Invoke-XingyiBootstrap {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $owner = 'bizuming1-ui'; $repo = 'xingyi'
    $ref = 'main'; if ($env:XY_REF) { $ref = $env:XY_REF.Trim() }
    $isTest = ($env:XY_BOOT_TEST -eq '1')
    $S = @{ Host = ''; Dead = @{} }
    $files = @('Install-Xingyi.ps1', 'computer use', 'web/index.html')
    $skip = @(); if ($env:XY_SKIP_HOSTS) { $skip = @($env:XY_SKIP_HOSTS.Split(',') | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ }) }

    function Say([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }
    function Skipped([string]$url) { try { return ($skip -contains ([Uri]$url).Host.ToLowerInvariant()) } catch { return $false } }

    # ------------------------------------------------------------------ A) PowerShell 7.4+ 检查（5.1 里也要能跑到这里）
    $psv = $PSVersionTable.PSVersion
    if ($isTest -and $env:XY_FAKE_PSVER) { $psv = [version]$env:XY_FAKE_PSVER }
    if ($psv -lt [version]'7.4') {
        $u1 = 'https://cdn.jsdelivr.net/gh/' + $owner + '/' + $repo + '@main/Get-Xingyi.ps1'
        $u2 = 'https://raw.githubusercontent.com/' + $owner + '/' + $repo + '/main/Get-Xingyi.ps1'
        $child = ('$ProgressPreference=''SilentlyContinue''; try {{ irm {0} | iex }} catch {{ irm {1} | iex }}' -f ("'" + $u1 + "'"), ("'" + $u2 + "'"))

        function FindPwsh7 {
            $cand = @()
            if ($env:ProgramFiles) { $cand += (Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe') }
            if ($env:LOCALAPPDATA) { $cand += (Join-Path $env:LOCALAPPDATA 'Microsoft\powershell\pwsh.exe'); $cand += (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe') }
            $g = Get-Command pwsh -ErrorAction SilentlyContinue
            if ($g) { $cand += $g.Source }
            foreach ($p in $cand) {
                if ($p -and (Test-Path -LiteralPath $p -PathType Leaf)) {
                    try {
                        $v = (& $p -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion.ToString()' 2>$null | Select-Object -First 1)
                        if ($v -and ([version]($v -replace '[^0-9.].*$', '')) -ge [version]'7.4') { return $p }
                    } catch { }
                }
            }
            return $null
        }
        function Relaunch([string]$pwshPath) {
            Say ('  正在新窗口里用 PowerShell 7 重新运行引导器：' + $pwshPath) 'Green'
            if ($isTest) { Say '  XY_BOOT_TEST=1：只演示，不真的打开新窗口。' 'Yellow'; return }
            Start-Process -FilePath $pwshPath -ArgumentList @('-NoLogo', '-NoExit', '-ExecutionPolicy', 'Bypass', '-Command', ('"' + $child + '"'))
        }

        Say ''
        Say ('  当前是 PowerShell ' + $psv + '，星驿需要 PowerShell 7.4 或更新版本。') 'Yellow'
        $p7 = FindPwsh7
        if ($p7) { Say '  本机已经装有 PowerShell 7.4+。' 'Green'; Relaunch $p7; return }

        $wg = Get-Command winget -ErrorAction SilentlyContinue
        if (-not $wg) {
            throw ('没有找到 winget，无法自动安装。请手动安装 PowerShell 7（https://aka.ms/PSWindows 或微软商店搜索 “PowerShell”），然后在“PowerShell 7”窗口里重新运行同一行命令。')
        }
        $go = $true
        if ($env:XY_AUTOINSTALL -ne '1' -and -not $isTest) {
            $a = Read-Host '  现在用 winget 安装 PowerShell 7？(Y/n，约 100 MB，需要几分钟)'
            if ($a -match '^\s*[nN]') { $go = $false }
        }
        if (-not $go) { throw '已取消。请自行安装 PowerShell 7：winget install --id Microsoft.PowerShell -e   然后在“PowerShell 7”窗口里重新运行。' }
        if ($isTest) { Say '  XY_BOOT_TEST=1：会执行 winget install --id Microsoft.PowerShell -e（此处跳过）。' 'Yellow'; return }
        Say '  正在安装 PowerShell 7（winget）…' 'Cyan'
        & winget install --id Microsoft.PowerShell -e --accept-package-agreements --accept-source-agreements
        $p7 = FindPwsh7
        if (-not $p7) { throw '安装命令已结束，但仍找不到 PowerShell 7.4+。请关闭本窗口，从开始菜单打开“PowerShell 7”，再运行同一行命令。' }
        Relaunch $p7
        return
    }
    if (-not $isTest -and $env:XY_DIAG -ne '1') {
        if (-not $IsWindows) { throw '请使用 Windows 上的 PowerShell 7.4 或更新版本。' }
        if ([Console]::IsInputRedirected) { throw '请从交互式 PowerShell 7 窗口运行（不能是管道 / 重定向输入）。' }
    }

    # ------------------------------------------------------------------ 网络小工具
    function GetText([string]$url, [hashtable]$headers, [int]$sec) {
        if (Skipped $url) { return $null }
        try {
            $r = Invoke-WebRequest -Uri $url -Headers $headers -ConnectionTimeoutSeconds $sec -OperationTimeoutSeconds $sec -UserAgent 'xingyi-bootstrap' -UseBasicParsing -ErrorAction Stop
            $c = $r.Content
            if ($c -is [byte[]]) { $c = [Text.Encoding]::UTF8.GetString($c) }
            return [string]$c
        } catch { return $null }
    }

    # ------------------------------------------------------------------ D) 只做网络诊断
    if ($env:XY_DIAG -eq '1') {
        Say ''
        Say '  星驿 Xingyi 网络诊断（只测连通性与耗时，不下载、不启动）' 'Cyan'
        $probe = @(
            @('GitHub API        ', "https://api.github.com/repos/$owner/$repo/commits/$ref"),
            @('GitHub git 协议   ', "https://github.com/$owner/$repo.git/info/refs?service=git-upload-pack"),
            @('GitHub atom       ', "https://github.com/$owner/$repo/commits/$ref.atom"),
            @('cdn.jsdelivr.net  ', "https://cdn.jsdelivr.net/gh/$owner/$repo@$ref/README.md"),
            @('fastly.jsdelivr   ', "https://fastly.jsdelivr.net/gh/$owner/$repo@$ref/README.md"),
            @('gcore.jsdelivr    ', "https://gcore.jsdelivr.net/gh/$owner/$repo@$ref/README.md"),
            @('testingcf.jsdelivr', "https://testingcf.jsdelivr.net/gh/$owner/$repo@$ref/README.md"),
            @('raw.githubusercont', "https://raw.githubusercontent.com/$owner/$repo/$ref/README.md"),
            @('github.com/raw    ', "https://github.com/$owner/$repo/raw/$ref/README.md")
        )
        foreach ($p in $probe) {
            $sw = [Diagnostics.Stopwatch]::StartNew()
            $t = GetText $p[1] @{} 15
            $ms = $sw.ElapsedMilliseconds
            if ($t) { Say ('  OK    ' + $p[0] + '  ' + $ms + ' ms') 'Green' } else { Say ('  FAIL  ' + $p[0] + '  ' + $ms + ' ms') 'Red' }
        }
        Say '  至少要有：一个 GitHub 项（API / git 协议 / atom）+ 一个下载项（jsDelivr 或 raw）。' 'DarkGray'
        return
    }

    # ------------------------------------------------------------------ B) main 现在是哪个提交
    function ResolveSha {
        if ($ref -match '^[0-9a-fA-F]{40}$') { return $ref.ToLowerInvariant() }
        # 并行竞速（以前是 API 10 s → git 12 s → atom 12 s 依次等，最坏 34 s 才开始下载）：三条线路同时发出，谁先给出有效提交号就用谁；三条给的是同一个提交
        $q = [regex]::Escape($ref)
        $cands = @(
            @{ Kind = 'api';  Url = "https://api.github.com/repos/$owner/$repo/commits/$ref"; Accept = 'application/vnd.github.sha' },
            @{ Kind = 'git';  Url = "https://github.com/$owner/$repo.git/info/refs?service=git-upload-pack"; Accept = '' },
            @{ Kind = 'atom'; Url = "https://github.com/$owner/$repo/commits/$ref.atom"; Accept = '' }
        )
        $hc = $null; $jobs = @()
        try {
            $hc = New-Object System.Net.Http.HttpClient
            $hc.Timeout = [TimeSpan]::FromSeconds(12)
            [void]$hc.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent', 'xingyi-bootstrap')
            foreach ($c in $cands) {
                if (Skipped $c.Url) { continue }
                $req = New-Object System.Net.Http.HttpRequestMessage ([System.Net.Http.HttpMethod]::Get), $c.Url
                if ($c.Accept) { [void]$req.Headers.TryAddWithoutValidation('Accept', $c.Accept) }
                $jobs += @{ Kind = $c.Kind; Task = $hc.SendAsync($req) }
            }
            $pending = New-Object System.Collections.ArrayList
            foreach ($j in $jobs) { [void]$pending.Add($j) }
            $deadline = [DateTime]::UtcNow.AddSeconds(14)
            while ($pending.Count -gt 0 -and [DateTime]::UtcNow -lt $deadline) {
                $arr = [System.Threading.Tasks.Task[]]@($pending | ForEach-Object { [System.Threading.Tasks.Task]$_.Task })
                $k = [System.Threading.Tasks.Task]::WaitAny($arr, 500)
                if ($k -lt 0) { continue }
                $j = $pending[$k]; $pending.RemoveAt($k)
                $text = $null
                try {
                    $resp = $j.Task.GetAwaiter().GetResult()
                    if ([int]$resp.StatusCode -eq 200) { $text = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult() }
                    $resp.Dispose()
                } catch { $text = $null }
                if (-not $text) { continue }
                if ($j.Kind -eq 'api') { if ($text.Trim() -match '^[0-9a-f]{40}$') { return $text.Trim() } }
                elseif ($j.Kind -eq 'git') {
                    foreach ($pat in @("([0-9a-f]{40}) refs/heads/$q\b", "([0-9a-f]{40}) refs/tags/$q\^\{\}", "([0-9a-f]{40}) refs/tags/$q\b")) {
                        $m = [regex]::Match($text, $pat)
                        if ($m.Success) { return $m.Groups[1].Value }
                    }
                }
                else { $m = [regex]::Match($text, 'Grit::Commit/([0-9a-f]{40})'); if ($m.Success) { return $m.Groups[1].Value } }
            }
        } catch { }
        finally { if ($hc) { try { $hc.Dispose() } catch { } } }
        return $null
    }

    function GetTree([string]$sha) {
        $t = GetText "https://api.github.com/repos/$owner/$repo/git/trees/${sha}?recursive=1" @{} 15
        if (-not $t) { return $null }
        try {
            $j = $t | ConvertFrom-Json; $h = @{}
            foreach ($e in $j.tree) { if ($e.type -eq 'blob') { $h[[string]$e.path] = $e } }
            if ($j.truncated) { return $null }
            return $h
        } catch { return $null }
    }

    function BlobSha([byte[]]$b) {
        $pre = [Text.Encoding]::ASCII.GetBytes('blob ' + $b.Length + [char]0)
        $all = New-Object byte[] ($pre.Length + $b.Length)
        [Buffer]::BlockCopy($pre, 0, $all, 0, $pre.Length); [Buffer]::BlockCopy($b, 0, $all, $pre.Length, $b.Length)
        return [Convert]::ToHexString([Security.Cryptography.SHA1]::HashData($all)).ToLowerInvariant()
    }

    # 下载地址顺序：上次成功的主机 → 其余 → 本次已连不上的主机放最后；XY_SKIP_HOSTS 里的完全不用
    function UrlsFor([string]$rev, [string]$path, [bool]$floating) {
        $e = (($path -split '/') | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/'
        $cb = ''; if ($floating) { $cb = '?xy=' + [DateTime]::UtcNow.Ticks }
        $l = @(
            "https://cdn.jsdelivr.net/gh/$owner/$repo@$rev/$e",
            "https://fastly.jsdelivr.net/gh/$owner/$repo@$rev/$e",
            "https://gcore.jsdelivr.net/gh/$owner/$repo@$rev/$e",
            "https://raw.githubusercontent.com/$owner/$repo/$rev/$e$cb",
            "https://github.com/$owner/$repo/raw/$rev/$e$cb",
            "https://testingcf.jsdelivr.net/gh/$owner/$repo@$rev/$e"
        )
        $l = @($l | Where-Object { -not (Skipped $_) })
        $good = @($l | Where-Object { -not $S.Dead.ContainsKey(([Uri]$_).Host) })
        $dead = @($l | Where-Object { $S.Dead.ContainsKey(([Uri]$_).Host) })
        if ($S.Host) { $good = @($good | Where-Object { ([Uri]$_).Host -eq $S.Host }) + @($good | Where-Object { ([Uri]$_).Host -ne $S.Host }) }
        return @($good) + @($dead)
    }

    function Looks([string]$path, [byte[]]$b) {
        $head = [Text.Encoding]::UTF8.GetString($b, 0, [Math]::Min(16000, $b.Length))
        if ($path -eq 'Install-Xingyi.ps1') { return ($head.StartsWith('#requires') -and $b.Length -gt 500000) }
        if ($path -eq 'web/index.html') { return ($head -match 'name="xingyi-cu-bridge"' -and $head -match 'name="xingyi-roles"') }
        if ($path -eq 'computer use') { return ($b.Length -gt 500000) }
        return $true
    }

    # C) 每个镜像连接超时 15 秒、读数据停顿 30 秒；连不上的主机记入 Dead，后面的文件先不再等它；整轮失败再重试 1 轮
    function Fetch([string]$rev, [string]$path, [string]$dest, $entry, [bool]$floating) {
        $tmp = $dest + '.part'
        $why = ''
        foreach ($pass in 1..2) {
            foreach ($u in (UrlsFor $rev $path $floating)) {
                $h = ([Uri]$u).Host
                $inFlight = $true
                try {
                    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
                    Invoke-WebRequest -Uri $u -OutFile $tmp -ConnectionTimeoutSeconds 15 -OperationTimeoutSeconds 30 -UserAgent 'xingyi-bootstrap' -UseBasicParsing -ErrorAction Stop
                    $inFlight = $false
                    $b = [IO.File]::ReadAllBytes($tmp)
                    if ($b.Length -lt 1000) { throw '文件太小(被拦截或空页面)' }
                    if ($entry) {
                        if ([long]$entry.size -ne [long]$b.Length) { throw ('大小不一致：GitHub ' + $entry.size + ' / 收到 ' + $b.Length) }
                        if ((BlobSha $b) -ne [string]$entry.sha) { throw '与 GitHub 文件树的 SHA 不一致(镜像内容不对)' }
                    }
                    if (-not (Looks $path $b)) { throw '内容不是预期的文件' }
                    Move-Item -LiteralPath $tmp -Destination $dest -Force
                    $S.Host = $h
                    return $b.Length
                } catch {
                    $why = $_.Exception.Message
                    $S.Dead[$h] = $true
                    $tag = ''; if ($inFlight) { $tag = '（连接/传输失败）' }
                    Say ('    ! ' + $h + ' 失败' + $tag + '：' + $why + '，换下一个镜像') 'DarkYellow'
                }
            }
            if ($pass -eq 1) { Say '    ! 所有镜像本轮都失败，2 秒后整体重试一轮…' 'DarkYellow'; Start-Sleep -Seconds 2 }
        }
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw ('所有镜像都下载失败：' + $path + '（' + $why + '）。可运行 $env:XY_DIAG=''1'' 后再粘贴一行命令，查看是哪些线路不通。')
    }

    function LocalPath([string]$dir, [string]$path) { return (Join-Path $dir ($path.Replace('/', [string][IO.Path]::DirectorySeparatorChar))) }

    function Complete([string]$dir) {
        $mk = Join-Path $dir 'ok.json'
        if (-not (Test-Path -LiteralPath $mk -PathType Leaf)) { return $false }
        try {
            $j = Get-Content -LiteralPath $mk -Raw | ConvertFrom-Json
            foreach ($f in $files) {
                $p = LocalPath $dir $f
                if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return $false }
                if ((Get-Item -LiteralPath $p).Length -ne [long]$j.files.$f) { return $false }
            }
            return $true
        } catch { return $false }
    }

    function Newest([string]$base) {
        if (-not (Test-Path -LiteralPath $base)) { return $null }
        foreach ($d in (Get-ChildItem -LiteralPath $base -Directory | Sort-Object LastWriteTime -Descending)) { if (Complete $d.FullName) { return $d.FullName } }
        return $null
    }

    $local = [Environment]::GetFolderPath('LocalApplicationData')
    $base = Join-Path (Join-Path $local 'xingyi') 'app'
    [void][IO.Directory]::CreateDirectory($base)

    Say ''
    Say '  星驿 Xingyi 引导器 v2：确认 GitHub 上的最新版本，整套下载后再运行（不再依赖 CDN 的分支缓存）' 'Cyan'

    $dir = $null; $sha = $null; $fresh = $false
    if ($env:XY_OFFLINE -eq '1') {
        $dir = Newest $base
        if (-not $dir) { throw 'XY_OFFLINE=1，但本机没有任何完整的缓存版本。' }
        Say ('  XY_OFFLINE=1：使用本机缓存 ' + (Split-Path $dir -Leaf)) 'Yellow'
    } else {
        $sha = ResolveSha
        $floating = (-not $sha)
        if ($sha) {
            Say ('  GitHub ' + $ref + ' 的最新提交：' + $sha.Substring(0, 12)) 'Green'
            $dir = Join-Path $base $sha.Substring(0, 12)
            $rev = $sha
        } else {
            Say '  ! 连不上 GitHub（API / git 协议 / atom 都失败），无法确认最新提交号：先清 jsDelivr 的分支缓存，再按分支名下载（会在下方如实标注）。' 'Yellow'
            foreach ($f in $files) { [void](GetText ('https://purge.jsdelivr.net/gh/' + $owner + '/' + $repo + '@' + $ref + '/' + (($f -split '/' | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/')) @{} 6) }
            Start-Sleep -Seconds 3
            $dir = Join-Path $base ('floating-' + [DateTime]::Now.ToString('yyyyMMddHHmmss'))
            $rev = $ref
        }
        if ($sha -and (Complete $dir)) {
            Say ('  本机已有完整的 ' + $sha.Substring(0, 12) + '，无需重新下载。') 'Green'
        } else {
            try {
                $tree = $null; if ($sha) { $tree = GetTree $sha }
                if ($sha) { Say ('  GitHub 文件树校验：' + $(if ($tree) { '可用（逐字节对照 git blob SHA-1）' } else { '连不上或被限流（只靠 @提交号 的不可变地址 + 大小/内容特征保证）' })) 'DarkGray' }
                [void][IO.Directory]::CreateDirectory($dir)
                $sizes = [ordered]@{}
                foreach ($f in $files) {
                    $entry = $null; if ($tree) { $entry = $tree[$f]; if (-not $entry) { throw ('GitHub 文件树里没有 ' + $f) } }
                    $n = Fetch $rev $f (& { $p = LocalPath $dir $f; [void][IO.Directory]::CreateDirectory((Split-Path $p -Parent)); $p }) $entry $floating
                    $sizes[$f] = $n
                    Say ('  已下载 ' + $f + '  ' + [Math]::Round($n / 1KB) + ' KB  ← ' + $S.Host) 'Gray'
                }
                $mk = [ordered]@{ sha = $(if ($sha) { $sha } else { '' }); ref = $ref; floating = $floating; when = [DateTime]::Now.ToString('s'); files = $sizes }
                [IO.File]::WriteAllText((Join-Path $dir 'ok.json'), ($mk | ConvertTo-Json -Depth 4))
                $fresh = $true
            } catch {
                Say ('  ! 下载没有完成：' + $_.Exception.Message) 'Yellow'
                try { if ($dir -and (Test-Path -LiteralPath $dir) -and -not (Complete $dir)) { Remove-Item -LiteralPath $dir -Recurse -Force } } catch { }
                $dir = $null
                $old = Newest $base
                if ($old -and $env:XY_STRICT -ne '1') {
                    Say ('  ! 改用本机缓存的最近一次完整版本：' + (Split-Path $old -Leaf) + '（它可能不是 GitHub 上最新的；联网后重新运行即可更新）') 'Yellow'
                    $dir = $old
                } else { throw '没有可用的版本：请检查网络（能否打开 https://github.com），或设置代理后重试。' }
            }
        }
    }

    # 清理：只保留最近 3 个版本
    try { foreach ($d in @(Get-ChildItem -LiteralPath $base -Directory | Sort-Object LastWriteTime -Descending | Select-Object -Skip 3)) { if ($d.FullName -ne $dir) { Remove-Item -LiteralPath $d.FullName -Recurse -Force -ErrorAction SilentlyContinue } } } catch { }

    # 顺手清掉 jsDelivr 上旧的 @main 缓存，让别的电脑上的旧一行命令也立刻拿到新文件
    if ($fresh -and $ref -eq 'main' -and $env:XY_NOPURGE -ne '1' -and -not $isTest) {
        # 清缓存只是顺手的事：并行、不等结果（以前 4 个请求依次等，jsDelivr 慢时启动前白等最多 16 s）
        try {
            $hcp = New-Object System.Net.Http.HttpClient
            $hcp.Timeout = [TimeSpan]::FromSeconds(6)
            foreach ($f in 'Install-Xingyi.ps1', 'Start-Xingyi.ps1', 'Get-Xingyi.ps1', 'web/index.html') {
                $pu = 'https://purge.jsdelivr.net/gh/' + $owner + '/' + $repo + '@main/' + $f
                if (-not (Skipped $pu)) { [void]$hcp.GetAsync($pu) }
            }
        } catch { }
    }

    $launcher = LocalPath $dir 'Install-Xingyi.ps1'
    $page = LocalPath $dir 'web/index.html'
    $ver = ''
    try {
        $fs = [IO.File]::OpenRead($launcher); try { $buf = New-Object byte[] 3000; $k = $fs.Read($buf, 0, 3000) } finally { $fs.Dispose() }
        $m = [regex]::Match([Text.Encoding]::UTF8.GetString($buf, 0, $k), 'CU (\d+\.\d+)'); if ($m.Success) { $ver = $m.Groups[1].Value }
    } catch { }
    $build = ''
    try { $hb = [IO.File]::ReadAllBytes($page); $m2 = [regex]::Match([Text.Encoding]::UTF8.GetString($hb, 0, [Math]::Min(16000, $hb.Length)), 'name="xingyi-build"\s+content="(\d+)"'); if ($m2.Success) { $build = $m2.Groups[1].Value } } catch { }
    Say ('  即将启动：CU ' + $ver + '  | 网页 build ' + $build + '  | 位置 ' + $dir) 'Cyan'
    if ($isTest) { Say '  XY_BOOT_TEST=1：只下载校验，不启动。' 'Yellow'; return $dir }

    if (Get-Command Unblock-File -ErrorAction SilentlyContinue) { try { Get-ChildItem -LiteralPath $dir -Recurse -File | Unblock-File } catch { } }
    $pw = Join-Path $PSHOME 'pwsh.exe'
    $pa = @('-NoLogo')
    if ($env:XY_PROFILE -ne '1') { $pa += '-NoProfile' }
    $pa += @('-ExecutionPolicy', 'Bypass', '-File', $launcher)
    $env:XY_BOOT_DIR = $dir
    try { & $pw @pa } finally { Remove-Item Env:XY_BOOT_DIR -ErrorAction SilentlyContinue }
    if ($LASTEXITCODE -ne 0) { Say ('  启动器已退出（代码 ' + $LASTEXITCODE + '）。') 'Yellow' }
}
Invoke-XingyiBootstrap
