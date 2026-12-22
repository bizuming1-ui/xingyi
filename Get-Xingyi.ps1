# 星驿 Xingyi · Get-Xingyi.ps1  引导器（新增文件，原有文件一个字节都不用改）
#
# 一行命令（PowerShell 7.4+，普通交互窗口）：
#   irm https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/Get-Xingyi.ps1 | iex
# 备用（jsDelivr 不通时）：
#   irm https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/Get-Xingyi.ps1 | iex
#
# 它解决的两个问题：
#   1) jsDelivr 的 @main 是“分支缓存”（s-maxage=43200 = 12 小时，浏览器 7 天），GitHub 已经是新版，CDN 仍然发旧版。
#      → 本引导器先向 GitHub 问“main 现在是哪一个提交(SHA)”，再按 @<SHA> 下载。@<SHA> 的内容永远不变，不存在“旧缓存”。
#   2) Install-Xingyi.ps1 需要 $PSScriptRoot 旁边有 “computer use”（原版引擎）和 web\index.html（网页，build 87+）。
#      “irm | iex” 时 $PSScriptRoot 是空的：启动器第 34 行 Join-Path 直接报错，网页也永远用不上，只能退回引擎内置的旧页面(build 57)。
#      → 本引导器把三个文件整套下载到 %LOCALAPPDATA%\xingyi\app\<SHA前12位>\ ，再用“真正的文件”方式运行，
#        于是 $PSScriptRoot 正确，web\index.html 被启动器采用（和仓库里的网页逐字节一致）。
#
# 安全：只下载本仓库的三个文件；能连上 GitHub API 时，用 git blob SHA-1 逐字节对照 GitHub 的文件树，不一致就换镜像重下。
# 开关：XY_REF=<分支/标签/完整SHA> 固定版本(回滚用) | XY_OFFLINE=1 直接用本机最新缓存 | XY_NOPURGE=1 不顺手清 jsDelivr 旧缓存
#       XY_PROFILE=1 子进程加载你的 PowerShell 配置文件(默认不加载) | XY_BOOT_TEST=1 只下载校验，不启动(自检用)

function Invoke-XingyiBootstrap {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $owner = 'bizuming1-ui'; $repo = 'xingyi'
    $ref = 'main'; if ($env:XY_REF) { $ref = $env:XY_REF.Trim() }
    $isTest = ($env:XY_BOOT_TEST -eq '1')
    $S = @{ Host = '' }
    $files = @('Install-Xingyi.ps1', 'computer use', 'web/index.html')

    function Say([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }

    if ($PSVersionTable.PSVersion -lt [version]'7.4') {
        throw '需要 PowerShell 7.4 或更新版本。安装：winget install --id Microsoft.PowerShell -e   然后在“PowerShell 7”窗口里重新运行。'
    }
    if (-not $isTest) {
        if (-not $IsWindows) { throw '请使用 Windows 上的 PowerShell 7.4 或更新版本。' }
        if ([Console]::IsInputRedirected) { throw '请从交互式 PowerShell 7 窗口运行（不能是管道 / 重定向输入）。' }
    }

    function GetText([string]$url, [hashtable]$headers, [int]$sec) {
        try {
            $r = Invoke-WebRequest -Uri $url -Headers $headers -TimeoutSec $sec -UserAgent 'xingyi-bootstrap' -UseBasicParsing -ErrorAction Stop
            $c = $r.Content
            if ($c -is [byte[]]) { $c = [Text.Encoding]::UTF8.GetString($c) }
            return [string]$c
        } catch { return $null }
    }

    # main 现在是哪个提交：GitHub API → GitHub atom（两者都直接问 GitHub，不经过任何 CDN 缓存）
    function ResolveSha {
        if ($ref -match '^[0-9a-fA-F]{40}$') { return $ref.ToLowerInvariant() }
        $t = GetText "https://api.github.com/repos/$owner/$repo/commits/$ref" @{ Accept = 'application/vnd.github.sha' } 10
        if ($t -and $t.Trim() -match '^[0-9a-f]{40}$') { return $t.Trim() }
        $t = GetText "https://github.com/$owner/$repo/commits/$ref.atom" @{} 12
        if ($t) { $m = [regex]::Match($t, 'Grit::Commit/([0-9a-f]{40})'); if ($m.Success) { return $m.Groups[1].Value } }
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
        if ($S.Host) { $l = @($l | Where-Object { ([Uri]$_).Host -eq $S.Host }) + @($l | Where-Object { ([Uri]$_).Host -ne $S.Host }) }
        return $l
    }

    function Looks([string]$path, [byte[]]$b) {
        $head = [Text.Encoding]::UTF8.GetString($b, 0, [Math]::Min(16000, $b.Length))
        if ($path -eq 'Install-Xingyi.ps1') { return ($head.StartsWith('#requires') -and $b.Length -gt 500000) }
        if ($path -eq 'web/index.html') { return ($head -match 'name="xingyi-cu-bridge"' -and $head -match 'name="xingyi-roles"') }
        if ($path -eq 'computer use') { return ($b.Length -gt 500000) }
        return $true
    }

    function Fetch([string]$rev, [string]$path, [string]$dest, $entry, [bool]$floating) {
        $tmp = $dest + '.part'
        $why = ''
        foreach ($u in (UrlsFor $rev $path $floating)) {
            try {
                if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
                Invoke-WebRequest -Uri $u -OutFile $tmp -TimeoutSec 60 -UserAgent 'xingyi-bootstrap' -UseBasicParsing -ErrorAction Stop
                $b = [IO.File]::ReadAllBytes($tmp)
                if ($b.Length -lt 1000) { throw '文件太小(被拦截或空页面)' }
                if ($entry) {
                    if ([long]$entry.size -ne [long]$b.Length) { throw ('大小不一致：GitHub ' + $entry.size + ' / 收到 ' + $b.Length) }
                    if ((BlobSha $b) -ne [string]$entry.sha) { throw '与 GitHub 文件树的 SHA 不一致(镜像内容不对)' }
                }
                if (-not (Looks $path $b)) { throw '内容不是预期的文件' }
                Move-Item -LiteralPath $tmp -Destination $dest -Force
                $S.Host = ([Uri]$u).Host
                return $b.Length
            } catch {
                $why = $_.Exception.Message
                Say ('    ! ' + ([Uri]$u).Host + ' 失败：' + $why + '，换下一个镜像') 'DarkYellow'
            }
        }
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw ('所有镜像都下载失败：' + $path + '（' + $why + '）')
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
    Say '  星驿 Xingyi 引导器：确认 GitHub 上的最新版本，整套下载后再运行（不再依赖 CDN 的分支缓存）' 'Cyan'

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
            Say '  ! 连不上 GitHub API，无法确认最新提交号：先清 jsDelivr 的分支缓存，再按分支名下载（会在下方如实标注）。' 'Yellow'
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
                if ($sha) { Say ('  GitHub 文件树校验：' + $(if ($tree) { '可用（逐字节对照 git blob SHA-1）' } else { '连不上（只靠 @提交号 的不可变地址保证内容）' })) 'DarkGray' }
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
        foreach ($f in 'Install-Xingyi.ps1', 'Start-Xingyi.ps1', 'Get-Xingyi.ps1', 'web/index.html') { [void](GetText ('https://purge.jsdelivr.net/gh/' + $owner + '/' + $repo + '@main/' + $f) @{} 4) }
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
