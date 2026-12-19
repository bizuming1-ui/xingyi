#requires -Version 7.4
# Use only with your reviewed, installed Xingyi CU 56.4 on Windows.
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw '需要 Windows 和 PowerShell 7.4+。' }
$cu = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu45/cu.ps1'
$page = Join-Path $PSScriptRoot 'web/index.html'
if (-not (Test-Path -LiteralPath $cu -PathType Leaf)) { throw '请先按原项目说明安装 CU 56.4。' }
$installed = [IO.File]::ReadAllText($cu)
$cuHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($installed)))
if ($cuHash -ne '78C44A53BD7FD84634AACFAD0644F26A89815AA896876E2D2B83DFED2DABC3B3') { throw '本机 CU 不是原版 56.4，请核对安装版本。' }
if (-not (Test-Path -LiteralPath $page -PathType Leaf)) { throw '缺少 web/index.html，请完整解压修复包。' }
$expected = '57156c1cb512a24c5ecb417fb2104695305aaf8bafd398598ac42cf301d1ffe3'
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $page).Hash -ne $expected) { throw '网页版本不一致，请重新解压同一份原始 ZIP，不要转换换行符。' }
Write-Host "Xingyi Dual 56.4 | local file | SHA256 $expected"
$start = [Diagnostics.ProcessStartInfo]::new()
$start.FileName = Join-Path $PSHOME 'pwsh.exe'
$start.UseShellExecute = $false
foreach ($a in @('-NoLogo','-NoProfile','-File',$cu)) { $start.ArgumentList.Add($a) }
$start.Environment['CU44_WEB_FILE'] = $page
$start.Environment['CU44_OPEN'] = 'on'
$start.Environment['CU44'] = 'on'
$child = [Diagnostics.Process]::Start($start)
$child.WaitForExit()
if ($child.ExitCode -ne 0) { throw "CU 返回错误代码 $($child.ExitCode)，请检查上面的输出。" }
