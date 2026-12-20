# CU 68.0 · 嘉立创EDA 通道(新增 4 个文件,不覆盖任何已有文件)

> 68.0 = 67.0 的**补缺**,不是加肥。`Start-Xingyi.ps1`、`computer use`(引擎 CU 58.0,SHA-256 固定)、`web/`、`src/`、`cu45/`、`cu57/` **一个字节没动**。
> 出口:不用 `Start-Xingyi-EDA.ps1`,直接运行 `Start-Xingyi.ps1` = 精确的 67.0。`XY_EDA=off` = 同样直接启动。

## 一、先说清楚:引擎里已经有什么、缺什么

读引擎源码(把 `computer use` 在本机展开后核对,SHA-256 与启动器里固定的一致)得到:

| 已经有(不重做) | 缺的(68.0 补) |
| --- | --- |
| CU46–49 的嘉立创EDA 层:内置 C# 桥、官方 **CLI 通道**(`EDA-CliFind / CliRun / CliExec`,`invoke --code-file`)、自动布局/布线/DRC 助手、`/eda doctor` | **安装**:引擎不会装 Skill,也不会帮你确认客户端版本够不够(CLI 要 v4.1.70+) |
| 官方 API 文档:引擎在**后台线程**从 3 个地址挨个下载,每个最多 90 s,画板时最多再等 60 s | 文档**预先放好**:有网时安装一次,以后启动 0.2 s、零网络;慢网络下第一次画板不再卡住 |
| 找客户端:`PATH` → 进程 → 扫 `C:\ D:\ E:\` 目录 → 注册表 | 找到之后把**确切路径**用 `CU49_CLI_EXE` 交给它,跳过扫描;两个版本都装时明确选一个并提醒 |
| — | **安装的是官方 Skill**:`easyeda-api`(引擎读的文档)+ `easyeda-cli`(官方 CLI Skill),原子替换、失败还原、不覆盖你手动装的 |

## 二、要放进 GitHub 的文件(全部是**新增**)

| GitHub 路径 | 动作 |
| --- | --- |
| `Start-Xingyi-EDA.ps1`(根目录) | **新增** |
| `tools/jlceda/Install-JlcEda.ps1` | **新增** |
| `tools/jlceda/check_install.py` | **新增** |
| `tools/jlceda/README-EDA.md` | **新增**(就是本文件) |

网页操作:仓库首页 → **Add file → Create new file** → 文件名框里直接输入 `tools/jlceda/Install-JlcEda.ps1`(输入 `/` 会自动建文件夹)→ 粘贴内容 → **Commit changes**。四个文件各做一次。每个文件都小于 30 KB,网页编辑器不会卡。

粘贴后可以核对:`Get-FileHash .\Start-Xingyi-EDA.ps1 -Algorithm SHA256`,与模拟器页面上显示的 SHA-256 比较(注意:网页粘贴会把换行统一成 LF,哈希按 LF 版本给出)。

## 三、怎么运行

```powershell
# 主机、每台从机都这样启动(从机要自己装好嘉立创EDA 桌面版)
pwsh -NoProfile -ExecutionPolicy Bypass -File .\Start-Xingyi-EDA.ps1
```

首次运行会看到类似:

```
EDA 68.0: 嘉立创EDA CLI lceda-pro 4.1.123 就绪 · HALF_OFFLINE · 编辑器还没打开   Skill: easyeda-api + easyeda-cli   (6665 ms)
```

之后每次约 0.2–0.7 s。其它参数:`-DryRun`(只显示决定,不启动)· `-NoInstall`(只体检,不下载)。

单独体检 / 安装:

```powershell
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1             # 只读体检
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Install    # 安装/修复 Skill
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -Update     # 重新下载,有变化才替换
pwsh -NoProfile -File .\tools\jlceda\Install-JlcEda.ps1 -SetHalfOffline   # 把客户端切到半离线(仅当它处于 OFFLINE 时可切)
python tools/jlceda/check_install.py                                # 用 Python 独立复核 Skill 是否装对
```

然后在星驿里照常下任务,例如:`用嘉立创EDA桌面版画一块 CH340C USB 转串口小板,两层板,完成原理图、布局、布线并跑 DRC`。
有用的引擎命令(引擎自带,68.0 没改):`/eda doctor` · `/eda cli` · `/eda open` · `/eda status` · `/test49`。

## 四、桌面版还是网页版?—— **桌面版(半离线模式)**

| | 桌面版 + CLI | 网页版 |
| --- | --- | --- |
| 命令行 CLI | **有**(v4.1.70+,官方文档明确写:浏览器版没有) | 没有 |
| 通道 | 官方 `lceda-pro invoke`:不需要装扩展、不占端口、不用勾“允许外部交互” | 只能走 “Run API Gateway” 扩展 + 本地桥,多一层,也更容易被浏览器/代理/端口拦住 |
| 稳定性 | 本地 `.eprj3` 工程,编辑器保存即落盘 | 依赖网页、登录态、浏览器标签页在前台 |
| 速度 | Source API 直接改源数据,不用逐笔渲染画布 | 经画布 API |
| 并行(集群) | 每台从机一个桌面版窗口,互不抢焦点 | 同机多个标签页会互相抢 |

建议:每台电脑装**桌面版**,首选**半离线**模式 + 本地工程。只有在没有桌面版、或你明确说“用网页版/浏览器”时,引擎才会走网页(它按你的措辞判断:出现“桌面版/客户端/命令行/CLI”就走桌面)。

## 五、环境变量(都可选;你设置的永远优先)

| 变量 | 作用 |
| --- | --- |
| `XY_EDA=off` | 整个跳过 68.0 的体检 |
| `XY_EDA_EXE=<路径>` | 手动指定 `lceda-pro.exe` |
| `XY_EDA_EDITION=lceda-pro\|easyeda-pro` | 两个版本都装时选哪个(默认国内版 `lceda-pro`) |
| `XY_GH_MIRROR=<前缀>` | GitHub 加速前缀;**默认不使用任何第三方代理**,只有你填了才会用 |
| `CU49_CLI_EXE` / `CU46_DOCS` | 引擎自己的开关,68.0 只在你没设时帮你设好 |
| `CU49_TRANSPORT=cli\|bridge\|auto`、`CU49_BROWSER=off`、`CU46_TURNS=40` | 引擎原有开关,没改 |

## 六、验证了什么、没验证什么(诚实版)

**已在 Linux + PowerShell 7.4.6 上实测**(用真实展开的 CU 58.0 引擎、真实的官方 Skill 下载、一个会输出官方 JSON 信封的模拟 `lceda-pro`):

- 引擎读到我们装好的文档:`EDA-DocsFind` 命中、`EDA-DocIndex` 解析出 **1420 条 API**;`EDA-CliFind` 返回我们交给它的路径;`EDA-CliRun doctor` 解析出官方信封。
- 首次安装 ≈ 6.7 s(含两个 Skill 下载),再次启动 ≈ 0.25 s、零网络。
- 嵌套目录(`easyeda-cli/easyeda-cli-skill-main/SKILL.md`)被识别为损坏并修复;手动安装的完整 Skill 被保留;`-Update` 内容没变时不重复写。
- 断网:有总时限(每个 Skill 默认 50 s,启动器里 25 s),失败只提示,照常启动。
- 版本过低(4.1.60)、两个版本同装、找不到客户端:都给出明确说明,不阻塞启动。
- `Start-Xingyi.ps1` 与引擎全程**逐字节未改**(哈希核对)。

**没有、也无法在这里验证**:真实的 Windows 桌面与鼠标键盘、真实的 `lceda-pro.exe`(用了模拟的 JSON 输出)、Windows 注册表分支、真实的 `-Extra`(第三方 `npx skills` 安装器)、真实的大模型画板质量。画 PCB 的成败最终取决于模型与客户端版本,本层只负责把通道和文档准备到最好。

## 七、没有用 Rust / C / C++ 的原因

瓶颈在“等客户端回应、等模型、等网络”,不在 CPU;而 Rust/C/C++ 会要求**每台从机**额外装工具链。68.0 的语言分工:PowerShell 7(启动与安装)· C#(引擎里已有的通道)· JavaScript(在 EDA 内执行)· Python(独立复核)· TypeScript(浏览器模拟器)。

## 八、排错

| 现象 | 处理 |
| --- | --- |
| `没找到嘉立创EDA 桌面版的 CLI` | 装桌面版 v4.1.70+(lceda.cn),重开终端;或 `XY_EDA_EXE` 手动指定 |
| PowerShell 里 `$x = & lceda-pro --help` 是空的 | 正常:它是 GUI 子系统程序。本层与引擎都用 .NET 进程/文件重定向抓输出 |
| `编辑器还没打开` | 打开客户端,或星驿里 `/eda open` |
| `CLI 与编辑器桥版本不一致` | 完全退出并重开客户端;还不行就升级 |
| 安装路径里有 `setup`/`update` 字样 | 引擎的候选过滤会跳过;已用 `CU49_CLI_EXE` 直接指定,仍不行就把客户端装到别的目录 |
| 下载失败 | 稍后重试;或设 `XY_GH_MIRROR`;引擎原有的后台下载仍然是兜底 |
