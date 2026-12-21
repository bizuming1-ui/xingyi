# 星驿 Xingyi · 一条命令：自动从 GitHub 拉取最新代码 → 校验 → 启动（主机、从机用同一条命令）
#
# 用法（PowerShell 7.4+，主机和每台从机都一样）：
#   irm https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/Install-Xingyi.ps1 | iex
#
# 这个文件只“搬运”：不改 Start-Xingyi.ps1、不改 computer use 引擎、不改 web/ 页面，
# 它们按 GitHub 上的原样放在本机 %LOCALAPPDATA%\Xingyi\repo，然后用和你手动运行完全相同的命令启动：
#   pwsh -NoProfile -ExecutionPolicy Bypass -File <repo>\Start-Xingyi.ps1
#
# 可选环境变量（全都不设就是默认行为）：
#   XY_UPDATE=off     不联网更新，直接用本机上次拉取的版本（离线 / 想固定版本时）
#   XY_REF=<分支|标签|提交号>   拉取指定版本，默认 main（想让两台电脑永远同版本，两台设同一个提交号）
#   XY_REPO=<owner/repo>        默认 bizuming1-ui/xingyi
#   XY_HOME=<目录>              默认 %LOCALAPPDATA%\Xingyi
#   XY_MIRROR=<镜像前缀>        GitHub 直连不通时才用，例如 https://你信任的代理 （第三方镜像能改代码，默认不启用）
#   XY_SHORTCUT=off             不创建桌面快捷方式
#   XY_NOLAUNCH=1               只更新不启动
#   XY_SOURCE=<zip 地址>        直接指定 zip 来源（测试 / 内网用）

& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

    function Say([string]$m, [string]$c = 'Gray') { Write-Host ('[星驿] ' + $m) -ForegroundColor $c }

    if ($PSVersionTable.PSVersion -lt [version]'7.4') {
        throw ('需要 PowerShell 7.4 或更新版本（当前 ' + $PSVersionTable.PSVersion + '）。安装：winget install --id Microsoft.PowerShell -e ，装好后打开 “PowerShell 7” 再运行本命令。')
    }

    $repoName = if ($env:XY_REPO) { $env:XY_REPO } else { 'bizuming1-ui/xingyi' }
    $ref      = if ($env:XY_REF)  { $env:XY_REF }  else { 'main' }
    $base     = if ($env:XY_HOME) { $env:XY_HOME } else { Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Xingyi' }
    $repoDir  = Join-Path $base 'repo'
    $stampF   = Join-Path $base 'installed.json'
    [void][IO.Directory]::CreateDirectory($base)

    # ---- 检查一份代码树是否完整、可用（返回空字符串 = 合格，否则是原因）
    function Test-Tree([string]$dir) {
        $ps1 = Join-Path $dir 'Start-Xingyi.ps1'
        $eng = Join-Path $dir 'computer use'
        $web = Join-Path $dir 'web/index.html'
        if (-not (Test-Path -LiteralPath $ps1 -PathType Leaf)) { return '缺少 Start-Xingyi.ps1' }
        if (-not (Test-Path -LiteralPath $eng -PathType Leaf)) { return '缺少 computer use（引擎）' }
        if (-not (Test-Path -LiteralPath $web -PathType Leaf)) { return '缺少 web/index.html（没有它会退回旧页面，和模拟器不一致）' }
        if ((Get-Item -LiteralPath $ps1).Length -lt 400000) { return 'Start-Xingyi.ps1 太小，下载不完整' }
        if ((Get-Item -LiteralPath $eng).Length -lt 400000) { return 'computer use 太小，下载不完整' }
        # 网页必须是 build 87 以上，并带集群桥与角色标记，启动器才会采用它
        $b = [IO.File]::ReadAllBytes($web); $head = [Text.Encoding]::UTF8.GetString($b, 0, [Math]::Min(16000, $b.Length))
        $m = [regex]::Match($head, 'name="xingyi-build"\s+content="(\d+)"')
        if (-not $m.Success -or [int]$m.Groups[1].Value -lt 87) { return 'web/index.html 版本低于 build 87' }
        if ($head -notmatch 'name="xingyi-cu-bridge"' -or $head -notmatch 'name="xingyi-roles"') { return 'web/index.html 缺少集群桥/角色标记' }
        # 语法检查：一次有问题的提交不会把主机和从机一起搞坏
        $errs = $null; [void][Management.Automation.Language.Parser]::ParseFile($ps1, [ref]$null, [ref]$errs)
        if ($errs -and $errs.Count -gt 0) { return ('Start-Xingyi.ps1 有语法错误：' + $errs[0].Message) }
        return ''
    }

    function Get-Stamp { try { return (Get-Content -Raw -LiteralPath $stampF | ConvertFrom-Json) } catch { return $null } }

    function Get-LatestSha {
        if ($env:XY_SOURCE) { return '' }
        try {
            $r = Invoke-RestMethod -Uri "https://api.github.com/repos/$repoName/commits/$ref" -Headers @{ 'User-Agent' = 'xingyi-bootstrap'; 'Accept' = 'application/vnd.github.sha' } -TimeoutSec 15
            $s = ([string]$r).Trim(); if ($s -match '^[0-9a-f]{40}$') { return $s }
        } catch { }
        return ''
    }

    function Get-Zip([string]$dest) {
        $urls = [Collections.Generic.List[string]]::new()
        if ($env:XY_SOURCE) { $urls.Add($env:XY_SOURCE) }
        else {
            $urls.Add("https://codeload.github.com/$repoName/zip/$ref")
            $urls.Add("https://github.com/$repoName/archive/$ref.zip")
            if ($env:XY_MIRROR) { $urls.Add($env:XY_MIRROR.TrimEnd('/') + "/https://github.com/$repoName/archive/$ref.zip") }
        }
        $last = ''
        foreach ($u in $urls) {
            foreach ($try in 1..2) {
                try {
                    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }
                    Invoke-WebRequest -Uri $u -OutFile $dest -TimeoutSec 300 -Headers @{ 'User-Agent' = 'xingyi-bootstrap' }
                    $z = [IO.Compression.ZipFile]::OpenRead($dest); $z.Dispose()   # 打不开 = 下载损坏
                    return $true
                } catch { $last = $_.Exception.Message; Start-Sleep -Milliseconds 800 }
            }
        }
        Say ('下载失败：' + $last) 'Yellow'
        return $false
    }

    function Update-Repo {
        $stage = Join-Path $base ('stage-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
        [void][IO.Directory]::CreateDirectory($stage)
        try {
            $zip = Join-Path $stage 'src.zip'
            if (-not (Get-Zip $zip)) { return $false }
            $x = Join-Path $stage 'x'
            [IO.Compression.ZipFile]::ExtractToDirectory($zip, $x)
            $roots = @(Get-ChildItem -LiteralPath $x -Directory)
            $src = if ($roots.Count -eq 1 -and -not (Test-Path -LiteralPath (Join-Path $x 'Start-Xingyi.ps1'))) { $roots[0].FullName } else { $x }
            $why = Test-Tree $src
            if ($why) { Say ('新下载的版本不合格（' + $why + '），保留本机原有版本。') 'Yellow'; return $false }
            # 换上新版：先整目录替换；有进程占用时退而求其次逐文件覆盖
            $swapped = $false
            if (Test-Path -LiteralPath $repoDir) {
                $old = $repoDir + '.old-' + [DateTime]::Now.Ticks
                try { Move-Item -LiteralPath $repoDir -Destination $old -Force; Move-Item -LiteralPath $src -Destination $repoDir -Force; $swapped = $true; Remove-Item -LiteralPath $old -Recurse -Force -ErrorAction SilentlyContinue }
                catch {
                    if (-not (Test-Path -LiteralPath $repoDir) -and (Test-Path -LiteralPath $old)) { Move-Item -LiteralPath $old -Destination $repoDir -Force }
                }
            } else { Move-Item -LiteralPath $src -Destination $repoDir -Force; $swapped = $true }
            if (-not $swapped) {
                Copy-Item -Path (Join-Path $src '*') -Destination $repoDir -Recurse -Force
            }
            return $true
        } finally { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
    }

    # ================= 1) 拉取 / 更新 =================
    $have = (Test-Path -LiteralPath $repoDir) -and -not (Test-Tree $repoDir)
    if ($env:XY_UPDATE -eq 'off') {
        if (-not $have) { throw '本机还没有星驿代码，不能使用 XY_UPDATE=off。去掉它联网拉取一次即可。' }
        Say '已按 XY_UPDATE=off 跳过更新，使用本机现有版本。'
    } else {
        $sha = Get-LatestSha
        $st = Get-Stamp
        if ($have -and $sha -and $st -and $st.sha -eq $sha) {
            Say ('代码已是 GitHub 最新（' + $sha.Substring(0, 7) + '），无需下载。') 'Green'
        } else {
            Say ('正在从 GitHub 拉取 ' + $repoName + '@' + $ref + ' ' + $(if ($sha) { '(' + $sha.Substring(0, 7) + ')' } else { '' }) + ' ...')
            if (Update-Repo) {
                @{ sha = $sha; ref = $ref; repo = $repoName; time = [DateTime]::Now.ToString('s') } | ConvertTo-Json | Set-Content -LiteralPath $stampF -Encoding utf8
                Say '拉取完成，已校验：引擎、web 页面、启动器齐全，语法通过。' 'Green'
            } elseif ($have) {
                Say '无法更新，改用本机上次拉取的版本继续启动。' 'Yellow'
            } else {
                throw ('第一次拉取失败，本机没有可用版本。请检查网络能否打开 https://github.com ；GitHub 直连不通时可设置 XY_MIRROR，或在能上网的电脑下载 https://github.com/' + $repoName + '/archive/' + $ref + '.zip ，解压到 ' + $repoDir + ' 后用 XY_UPDATE=off 运行。')
            }
        }
    }

    $why = Test-Tree $repoDir
    if ($why) { throw ('本机代码不可用：' + $why + '。删除 ' + $repoDir + ' 后重新运行本命令。') }

    # 版本号与网页版本（给你确认“和模拟器同一套页面”）
    $hdr = (Get-Content -LiteralPath (Join-Path $repoDir 'Start-Xingyi.ps1') -TotalCount 2) -join ' '
    $ver = [regex]::Match($hdr, 'CU\s+(\d+\.\d+)'); $verText = if ($ver.Success) { 'CU ' + $ver.Groups[1].Value } else { '' }
    $wb = [IO.File]::ReadAllBytes((Join-Path $repoDir 'web/index.html')); $wh = [Text.Encoding]::UTF8.GetString($wb, 0, [Math]::Min(16000, $wb.Length))
    Say ('启动器 ' + $verText + '  |  网页 build ' + [regex]::Match($wh, 'name="xingyi-build"\s+content="(\d+)"').Groups[1].Value + '（与模拟器同一页面）  |  目录 ' + $repoDir) 'Cyan'

    # ================= 2) 桌面快捷方式（以后双击即“更新并启动”，可用 XY_SHORTCUT=off 关闭）=================
    if ($IsWindows -and $env:XY_SHORTCUT -ne 'off' -and $env:XY_NOLAUNCH -ne '1') {
        try {
            $self = Join-Path $repoDir 'Install-Xingyi.ps1'
            $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) '星驿 Xingyi.lnk'
            if ((Test-Path -LiteralPath $self) -and -not (Test-Path -LiteralPath $lnk)) {
                $sh = New-Object -ComObject WScript.Shell; $s = $sh.CreateShortcut($lnk)
                $s.TargetPath = (Get-Process -Id $PID).Path
                $s.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $self + '"'
                $s.WorkingDirectory = $repoDir; $s.Description = '星驿：自动更新并启动（主机/从机通用）'; $s.Save()
                Say '已在桌面创建快捷方式「星驿 Xingyi」：以后双击即可（自动更新并启动）。'
            }
        } catch { }
    }

    if ($env:XY_NOLAUNCH -eq '1') { Say '已按 XY_NOLAUNCH=1 只更新、不启动。' 'Green'; return }
    if (-not $IsWindows) { throw '启动器只能在 Windows 上运行。' }

    # ================= 3) 启动：与手动运行的命令完全相同 =================
    Say '启动中（第一次会让你输入一次 DeepSeek API key，之后自动记住）...' 'Cyan'
    $pwsh = (Get-Process -Id $PID).Path
    Push-Location -LiteralPath $repoDir
    try { & $pwsh -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoDir 'Start-Xingyi.ps1') }
    finally { Pop-Location }
}
