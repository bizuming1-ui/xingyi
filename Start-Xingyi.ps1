#requires -Version 7.4
# Xingyi 启动器 (CU 58.0)。双击/运行:  pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi.ps1
#   - 没装 / 版本低于 58.0 时,先用同目录的 "computer use" 安装(不需要联网)
#   - 然后启动 CU。CU 58.0 = 页面锁 57(每台电脑都是同一个有 从机 / 主机 卡片的页面)
#                         + 主机只分配任务和监控从机、自己不执行任务(58)
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw '需要 Windows 和 PowerShell 7.4+。' }
$pw = Join-Path $PSHOME 'pwsh.exe'
$cu = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu45/cu.ps1'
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

$start = [Diagnostics.ProcessStartInfo]::new()
$start.FileName = $pw
$start.UseShellExecute = $false
foreach ($a in @('-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $cu)) { $start.ArgumentList.Add($a) }
# 旁边的 web/index.html 只有在"够新、带角色卡片"时才会被采用,否则 CU 会说明原因并改用内置页面
if (Test-Path -LiteralPath $page -PathType Leaf) { $start.Environment['CU44_WEB_FILE'] = $page }
$start.Environment['CU44_OPEN'] = 'on'
$start.Environment['CU44'] = 'on'
$child = [Diagnostics.Process]::Start($start)
$child.WaitForExit()
if ($child.ExitCode -ne 0) { throw "CU 返回错误代码 $($child.ExitCode),请检查上面的输出。" }
