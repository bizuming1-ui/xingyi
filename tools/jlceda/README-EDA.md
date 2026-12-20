# CU 69.0 · 嘉立创EDA 通道(68.0 的加深,不是加肥)

> 69.0 只改 **3 个已有文件 + 本说明**,没有新增任何文件。`Start-Xingyi.ps1`(322 KB)、`computer use`(引擎 CU 58.0,SHA-256 固定)、`web/`、`src/`、`cu45/`、`cu57/` **一个字节没动**。
> 出口不变:不用 `Start-Xingyi-EDA.ps1`,直接运行 `Start-Xingyi.ps1` = 精确的 67.0;`XY_EDA=off` = 同样直接启动。

## 一、68.0 → 69.0 改了什么(实测找到的缺口)

在真实网络上运行 68.0 的安装器,发现唯一的大浪费:**下载是按顺序一个一个试、每个地址最多等 20 s**。
`image.lceda.cn` 的 `easyeda-api.zip` 从境外实测要 19 s;而 GitHub 只要 2.7 s。68.0 先试国内镜像,到 20 s 超时才换 GitHub,首次安装 **24.4 s**;启动器里每个 Skill 还各有一份 25 s 时限,最坏要卡住启动 50 s。

| # | 68.0 | 69.0 |
| --- | --- | --- |
| 1 | 下载地址按顺序试,慢的挡住快的 | **并行赛跑**:所有地址同时开跑,第一个**内容合格**的获胜,其余立刻取消。国内/境外谁快用谁,不用你判断 |
| 2 | 只检查“是个 zip” | **内容校验**:zip 里必须真的有 `references/_quick-reference.md` / `SKILL.md`。镜像返回错页面、被劫持、结构变了——直接淘汰,不会装进一个坏 Skill |
| 3 | 两个 Skill 一个接一个下,各有各的时限 | 两个 Skill **同时**下,**共用一个总时限**(安装器 40 s,启动器默认 30 s,`XY_EDA_BUDGET` 可改)。一个用时 = 最慢的那个,不是两个相加 |
| 4 | 全部失败时只有一行提示 | 启动器额外点名**哪个 Skill 没就绪**,并说明星驿原有的后台文档下载仍会兜底;失败后不会留下半截目录(已测) |
| 5 | 系统代理 | 沿用系统代理(HttpClient 默认读取),企业网络同样可用 |

不变:官方 Skill 来源、原子替换 + 失败还原、不覆盖手动安装的 Skill、只读体检、`-Update`、`-SetHalfOffline`、`-Extra`、给引擎的环境变量(`CU49_CLI_EXE` / `CU46_DOCS`)。

## 二、需要覆盖的文件(只有这 4 个,全部是**已有文件**)

| GitHub 路径 | 动作 |
| --- | --- |
| `Start-Xingyi-EDA.ps1`(根目录) | **整个覆盖** |
| `tools/jlceda/Install-JlcEda.ps1` | **整个覆盖** |
| `tools/jlceda/check_install.py` | **整个覆盖** |
| `tools/jlceda/README-EDA.md` | 整个覆盖(可选,只是说明) |

**不要动**:`Start-Xingyi.ps1`、`README.md`、`computer use`、`web/`、`src/`、`cu45/`、`cu57/`、`.github/`。

网页操作:进入文件 → 右上角铅笔 **Edit** → 全选删除 → 粘贴新内容 → **Commit changes**。每个文件约 30 KB 以内,编辑器不会卡。
粘贴后核对:`Get-FileHash .\Start-Xingyi-EDA.ps1 -Algorithm SHA256`,与模拟器页面显示的 SHA-256 比较(GitHub 网页粘贴会统一成 LF,哈希按 LF 版本给出)。

## 三、怎么运行

```powershell
# 主机、每台从机都这样启动(从机要自己装好嘉立创EDA 桌面版 v4.1.70+)
pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1 -DryRun      # 只看决定,不启动
pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1 -NoInstall   # 只体检,不下载
```

首次运行(有网):`EDA 69.0: 嘉立创EDA CLI lceda-pro 4.1.x 就绪 · HALF_OFFLINE · 编辑器还没打开   Skill: easyeda-api + easyeda-cli   (约 2 s)`,之后每次约 0.3–0.5 s、零网络。

单独体检 / 安装 / 复核:

```powershell
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1             # 只读体检
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Install    # 安装/修复 Skill
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Update     # 重新下载,有变化才替换
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -SetHalfOffline
python tools/jlceda/check_install.py                                # 用 Python 独立复核
```

## 四、关于“网页版”——必须说清楚的事实

官方文档明确写:**命令行 CLI 只存在于桌面客户端(v4.1.70+);浏览器 / 在线版本不支持**。所以:

* 有桌面版:引擎走官方 `lceda-pro invoke`(更快、不抢焦点、不依赖标签页)。每台从机装桌面版,**半离线**模式最稳。
* 只有网页版:没有 CLI 可装,69.0 也不会假装有。引擎仍走它原有的 “桥接 / 网页” 通道(Run API Gateway 扩展 + 本地桥),文档同样由 `easyeda-api` Skill 离线提供,第一次画板不用再等下载。
* 要让引擎强制走网页:`CU49_TRANSPORT=bridge`(引擎自带开关)。

`easyeda-api` 的文档由**星驿引擎**读取(已用真实引擎验证);`easyeda-cli` 的 SKILL.md 是给 Claude Code / Codex 等支持 SKILL.md 的 Agent 用的,星驿引擎自己不读它——这一点不夸大。

## 五、环境变量(都可选;你设置的永远优先)

| 变量 | 作用 |
| --- | --- |
| `XY_EDA=off` | 整个跳过体检 |
| `XY_EDA_BUDGET=5..999` | **69.0** 启动器里 Skill 下载的总时限(秒,默认 30) |
| `XY_EDA_EXE=<路径>` | 手动指定 `lceda-pro.exe` |
| `XY_EDA_EDITION=lceda-pro\|easyeda-pro` | 两个版本都装时选哪个(默认国内版) |
| `XY_GH_MIRROR=<前缀>` | GitHub 加速前缀;默认**不使用**任何第三方代理,填了也只是赛跑的选手之一,内容不合格会被淘汰 |
| `CU49_CLI_EXE` / `CU46_DOCS` | 引擎自己的开关,本层只在你没设时帮你设好 |
| `CU49_TRANSPORT=cli\|bridge\|auto`、`CU49_BROWSER=off`、`CU46_TURNS=40` | 引擎原有开关,没改 |

## 六、验证了什么、没验证什么(诚实版)

**已在 Linux + PowerShell 7.4.6 上实测(真实网络、真实官方 Skill、真实展开的 CU 58.0 引擎、模拟的 `lceda-pro`)**

| 测试 | 结果 |
| --- | --- |
| 首次安装,68.0 vs 69.0(同一台机器、同一网络) | **24.4 s → 1.8–2.2 s**(两个 Skill × 两个目标全部装好) |
| 再次启动 | 0.45 s,零网络 |
| 投毒:镜像返回一个**有效 zip 但缺少必需文件** | 被淘汰,真源获胜,4/4 安装成功 |
| 网络黑洞(连接上不回应),总时限 6 s | 6.9 s 返回,没有半截目录,没有临时文件残留 |
| 全部连接被拒绝 | 2 s 内返回,逐项报告失败,不影响启动 |
| 真实引擎读我们装的东西 | `EDA-DocsFind` 命中安装目录;`EDA-CliFind` 返回交给它的路径;`EDA-CliRun doctor` 解析出官方信封 |
| 启动器 `-DryRun` / 正常启动 / `XY_EDA=off` / 没有客户端 | 参数原样转交,环境变量正确,最坏情况 = 直接运行 `Start-Xingyi.ps1` |
| 两个 .ps1 的 PowerShell 语法解析 | 0 个错误 |
| Python 复核:通过 / 未装 / 多套一层 | 退出码 0 / 1 / 1,并指出“多套了一层: inner/”;报告 API 条目 2127 |

**没有、也无法在这里验证**:真实的 Windows 桌面与鼠标键盘、真实的 `lceda-pro.exe`(用的是输出官方 JSON 信封的模拟程序)、Windows 注册表分支、国内网络下赛跑的实际胜者(本机在境外,只测到 GitHub 获胜与国内镜像慢的情形)、真实大模型画板质量。画 PCB 的成败最终取决于模型与客户端版本,本层只负责把通道和文档准备好、并且快。

## 七、语言分工(没有为了凑数而引入工具链)

PowerShell 7(启动与安装,并行下载用 .NET `HttpClient` 任务)· C#(引擎里已有的 CLI 通道)· JavaScript(在 EDA 内通过 `invoke` 执行)· Python(独立复核)· TypeScript(浏览器模拟器)。
Rust / C / C++ 没有放进运行时:瓶颈是网络与模型,不是 CPU;而它们会要求**每台从机**额外装编译器,增加出错面。

## 八、排错

| 现象 | 处理 |
| --- | --- |
| `没找到嘉立创EDA 桌面版的 CLI` | 装桌面版 v4.1.70+(lceda.cn),重开终端;或 `XY_EDA_EXE` 手动指定 |
| `Skill 未就绪: …` | 网络好了再运行一次(只补缺的);或设 `XY_GH_MIRROR`、加大 `XY_EDA_BUDGET` |
| PowerShell 里 `$x = & lceda-pro --help` 是空的 | 正常:GUI 子系统程序。本层与引擎都用 .NET 进程 / 文件重定向抓输出 |
| `编辑器还没打开` | 打开客户端,或星驿里 `/eda open` |
| `CLI 与编辑器桥版本不一致` | 完全退出并重开客户端;还不行就升级 |
| 安装路径里有 `setup` / `update` / `helper` 字样 | 引擎候选过滤会跳过;已用 `CU49_CLI_EXE` 直接指定,仍不行就把客户端装到别的目录 |
