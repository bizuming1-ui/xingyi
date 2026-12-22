# 星驿 Xingyi · Add-Guard.ps1（可选，一次性）
# 作用：给 Install-Xingyi.ps1 / Start-Xingyi.ps1 各插入一段 12 行“引导守卫”，位置在第一行 $ErrorActionPreference = 'Stop' 之前。
#   - 被 “irm ... | iex” 直接执行（$PSScriptRoot 为空）时：自动转交 Get-Xingyi.ps1（先问 GitHub 最新提交，整套下载，再按文件方式运行）。
#   - 被当作文件运行（$PSScriptRoot 有值，包括引导器启动的）时：守卫完全不执行，其余 14000+ 行一个字节没动。
#   - 可重复运行：已经有守卫就跳过。保持 UTF-8 无 BOM、LF 换行，与原文件一致。
# 用法（在你本地 git 克隆的仓库根目录里，PowerShell 7）：
#   pwsh -File .\Add-Guard.ps1
#   git add -A; git commit -m "Add bootstrap guard"; git push
param([string]$Root = (Get-Location).Path)
$ErrorActionPreference = 'Stop'
$marker = '# ---- XINGYI BOOTSTRAP GUARD ----'
$guard = @'
# ---- XINGYI BOOTSTRAP GUARD ----
# 被 "irm ... | iex" 直接执行时 $PSScriptRoot 为空：旁边没有 computer use / web\index.html，下面的 Join-Path 会直接报错 → 转交引导器
if ([string]::IsNullOrEmpty($PSScriptRoot)) {
    $xyBootText = $null
    foreach ($xyBootUrl in 'https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/Get-Xingyi.ps1', 'https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/Get-Xingyi.ps1') {
        try { $xyBootText = Invoke-RestMethod -Uri $xyBootUrl -TimeoutSec 20; if ([string]$xyBootText -like '*Invoke-XingyiBootstrap*') { break }; $xyBootText = $null } catch { $xyBootText = $null }
    }
    if (-not $xyBootText) { throw '无法下载引导器 Get-Xingyi.ps1，请检查网络后重试。' }
    Invoke-Expression ([string]$xyBootText)
    return
}
# ---- END BOOTSTRAP GUARD ----
'@.Replace("`r`n", "`n") + "`n"
$utf8 = [Text.UTF8Encoding]::new($false)
foreach ($name in 'Install-Xingyi.ps1', 'Start-Xingyi.ps1') {
    $p = Join-Path $Root $name
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { Write-Host "跳过（不存在）：$name" -ForegroundColor Yellow; continue }
    $t = [IO.File]::ReadAllText($p, $utf8)
    if ($t.Contains($marker)) { Write-Host "已有守卫，跳过：$name" -ForegroundColor Green; continue }
    $at = $t.IndexOf("`n`$ErrorActionPreference = 'Stop'`n", [StringComparison]::Ordinal)
    if ($at -lt 0) { throw "$name 里没找到 `$ErrorActionPreference = 'Stop' 这一行，已停止（文件不是预期的版本）。" }
    $new = $t.Substring(0, $at + 1) + $guard + $t.Substring($at + 1)
    [IO.File]::WriteAllText($p, $new, $utf8)
    Write-Host "已加入守卫：$name（+$($guard.Length) 字符）" -ForegroundColor Green
}
