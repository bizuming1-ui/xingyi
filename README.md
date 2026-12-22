# 星驿 Xingyi

Windows · PowerShell 7.4+（普通交互窗口，不要用管道/重定向）

## 一行启动（主机和从机都用这一行）

```powershell
irm https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/Get-Xingyi.ps1 | iex
```

jsDelivr 不通时：

```powershell
irm https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/Get-Xingyi.ps1 | iex
```

引导器每次先向 GitHub 询问 `main` 的最新提交号，再按 `@<提交号>` 整套下载
（`Install-Xingyi.ps1`、`computer use`、`web/index.html`），逐字节校验后才运行，
所以 GitHub 是什么版本，本机就运行什么版本，不会再被 CDN 的分支缓存拖在旧版本。

| 开关 | 作用 |
| --- | --- |
| `$env:XY_REF='<提交号/分支/标签>'` | 固定到某个版本（回滚用） |
| `$env:XY_OFFLINE='1'` | 不联网，直接用本机最近一次完整缓存 |
| `$env:XY_STRICT='1'` | 下载失败时报错，不退回旧缓存 |
| `$env:XY_PROFILE='1'` | 子进程加载你的 PowerShell 配置文件 |

本机缓存位置：`%LOCALAPPDATA%\xingyi\app\<提交号前12位>\`（只保留最近 3 个）。
