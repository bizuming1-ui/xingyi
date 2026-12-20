#requires -Version 7.4
<#
  星驿 Xingyi · CU 69.0 · 嘉立创EDA 通道启动器 (Start-Xingyi.ps1 和引擎一个字节都不动)

  它只做三件事,然后原样启动 Start-Xingyi.ps1:
    1. 体检:找嘉立创EDA 专业版【桌面版】自带的 CLI (lceda-pro / easyeda-pro),核对 v4.1.70+。
    2. 缺什么补什么:官方 Skill (easyeda-api / easyeda-cli) 缺了才下载,已在位就零网络、零等待。
     69.0:下载改为【并行赛跑 + 内容校验】—— 所有镜像/GitHub 同时开跑,第一个内容合格的获胜 (实测首次安装 24 s → 2 s);
     总时限由 XY_EDA_BUDGET 控制 (默认 30 s,两个 Skill 共用一个时限)。
    3. 用引擎【自己支持】的环境变量把结果交给它:
         CU49_CLI_EXE  引擎直接用这个客户端,跳过它对 C:\ D:\ E:\ 的目录扫描
         CU46_DOCS     引擎直接读本地官方 API 文档,第一次画板不再等后台下载 (慢网络下最多省 60 s)
         PATH          (仅本进程) 让引擎的 Get-Command lceda-pro 也能命中

  任何一步失败都只打印原因,然后照常启动 —— 最坏情况 = 直接运行 Start-Xingyi.ps1。
  你已经设置过的环境变量一律不覆盖。 XY_EDA=off 整个跳过。

  用法 (主机和每台从机都用它启动;从机要自己装嘉立创EDA 桌面版):
    pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1
    pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1 -DryRun     # 只看决定,不启动
    pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1 -NoInstall  # 只体检,不下载
#>
[CmdletBinding()]
param(
    [switch]$NoInstall,
    [switch]$DryRun,
    [Parameter(ValueFromRemainingArguments = $true)] [string[]]$Rest
)

$ErrorActionPreference = 'Continue'
$xyHere = $PSScriptRoot
$xyLauncher = Join-Path $xyHere 'Start-Xingyi.ps1'
$xyInstaller = Join-Path $xyHere 'tools/jlceda/Install-JlcEda.ps1'

if (-not (Test-Path -LiteralPath $xyLauncher -PathType Leaf)) { throw ('找不到 ' + $xyLauncher + ' —— 请把本文件放在 Start-Xingyi.ps1 同一个文件夹。') }

$xyRep = $null
if ($env:XY_EDA -eq 'off') {
    Write-Host '  EDA 通道已关闭 (XY_EDA=off),直接启动星驿。' -ForegroundColor DarkGray
} elseif (-not (Test-Path -LiteralPath $xyInstaller -PathType Leaf)) {
    Write-Host '  没有找到 tools/jlceda/Install-JlcEda.ps1,跳过 EDA 体检,直接启动星驿。' -ForegroundColor Yellow
} else {
    try {
        $xyBudget = 30; if ($env:XY_EDA_BUDGET -match '^\d{1,3}$' -and [int]$env:XY_EDA_BUDGET -ge 5) { $xyBudget = [int]$env:XY_EDA_BUDGET }
        $xyArgs = @{ Quiet = $true; PassThru = $true; BudgetSec = $xyBudget }
        if (-not $NoInstall) { $xyArgs.Install = $true }
        $xyRep = @(& $xyInstaller @xyArgs)[-1]
    } catch {
        Write-Host ('  EDA 体检出错,已跳过 (不影响启动): ' + $_.Exception.Message) -ForegroundColor Yellow
        $xyRep = $null
    }
}

if ($xyRep) {
    $xyOk = [bool]($xyRep.ClientOk -and $xyRep.VersionOk)
    # 环境变量 —— 只补空缺,绝不覆盖用户已设的
    if ($xyOk -and $xyRep.Env['CU49_CLI_EXE'] -and -not $env:CU49_CLI_EXE) { $env:CU49_CLI_EXE = [string]$xyRep.Env['CU49_CLI_EXE'] }
    if ($xyRep.Env['CU46_DOCS'] -and -not $env:CU46_DOCS) { $env:CU46_DOCS = [string]$xyRep.Env['CU46_DOCS'] }
    if ($xyOk -and -not $xyRep.OnPath -and $xyRep.ClientDir) {
        $sep = [IO.Path]::PathSeparator
        if (($env:PATH -split [regex]::Escape($sep)) -notcontains $xyRep.ClientDir) { $env:PATH = $xyRep.ClientDir + $sep + $env:PATH }
    }

    $xySk = @($xyRep.Skills | Where-Object { $_.State -in 'ok', 'manual' } | Select-Object -ExpandProperty Skill -Unique)
    if ($xyOk) {
        Write-Host ('  EDA 69.0: 嘉立创EDA CLI ' + $xyRep.Command + ' ' + $xyRep.ClientVersion + ' 就绪' + $(if ($xyRep.Mode) { ' · ' + $xyRep.Mode } else { '' }) + $(if ($xyRep.Connected) { ' · 编辑器已连接' } else { ' · 编辑器还没打开' }) + '   Skill: ' + $(if ($xySk.Count) { $xySk -join ' + ' } else { '无' }) + '   (' + $xyRep.Ms + ' ms)') -ForegroundColor Cyan
    } elseif ($xyRep.ClientOk) {
        Write-Host ('  EDA 69.0: 客户端版本 ' + $xyRep.ClientVersion + ' 过低 (CLI 需要 v4.1.70+),星驿将走 桥接/网页 通道。请升级嘉立创EDA 桌面版。') -ForegroundColor Yellow
    } else {
        Write-Host '  EDA 69.0: 没找到嘉立创EDA 桌面版的 CLI (网页版没有 CLI)。画板将走星驿原有的 桥接/网页 通道;装好桌面版 v4.1.70+ 后重启即可。' -ForegroundColor Yellow
    }
    $xyBadSk = @($xyRep.Skills | Where-Object { $_.State -in 'missing', 'broken', 'error' } | Select-Object -ExpandProperty Skill -Unique)
    if ($xyBadSk.Count) { Write-Host ('  [注意] Skill 未就绪: ' + ($xyBadSk -join ', ') + ' —— 星驿原有的后台文档下载仍会兜底;网络好了再运行一次即可 (只补缺的)。') -ForegroundColor Yellow }
    foreach ($w in @($xyRep.Warnings)) { Write-Host ('  [注意] ' + $w) -ForegroundColor Yellow }
}

if ($DryRun) {
    Write-Host ''
    Write-Host '  [DryRun] 将传给引擎的环境变量:' -ForegroundColor Cyan
    foreach ($k in 'CU49_CLI_EXE', 'CU46_DOCS') { Write-Host ('    ' + $k + ' = ' + [Environment]::GetEnvironmentVariable($k)) }
    Write-Host ('  [DryRun] 然后会运行: ' + $xyLauncher + ' ' + ($Rest -join ' ')) -ForegroundColor Cyan
    return
}

& $xyLauncher @Rest
