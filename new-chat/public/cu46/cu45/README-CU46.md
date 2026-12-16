## CU 46.0 —— AI 直接操控桌面「嘉立创EDA 专业版」:新建工程 → 原理图 → PCB

> 46.0 = 45.3 的**加深**,不是加肥。44.0 的 13,204 行和 45.3 的 `cluster.ps1`、`cu45.cs` **一字节没动**(与 45.3 对比:只有 3 行文件头注释不同,其余全是新增的 `eda.cs` + `eda.ps1`)。
> `CU46=off` = 精确的 45.3;`CU45=off` = 精确的 44.0。

## 一、为什么这样做(思路)

| 问题 | 旧办法 | 46.0 |
| --- | --- | --- |
| 让 AI 画图 | 截屏 + 视觉模型 + 点鼠标:慢、易错,EDA 画布像素级点元件几乎不可能画对 | **走 EDA 自己的 JavaScript API**(嘉立创官方 `easyeda-api-skill` 的 WebSocket 桥)。AI 写代码 → 桥送进 EDA → 读回结果。没有一次鼠标点击。 |
| 桥从哪来 | 官方桥要装 Node.js + npm + 解压 skill | **内置 C# 桥**(同一协议:端口 49620-49629、`/health`、WS `/eda`、`POST /execute`)。已经有官方桥在跑就直接复用;否则 CU 自己起,**不需要 Node**。你截图里已启用的 `Run API Gateway V1.0.9` 会自己连上来。 |
| AI 乱猜 API | 容易写错签名/枚举/单位 | 自动下载官方 API 文档到本机(后台线程),AI 先 `doc` 查签名再写代码;提示词内置官方 skill 的硬规则(PCB 单位 1mil、原理图单位 10mil、先 openProject、枚举不许写数字…)。 |
| 一步错全盘错 | — | 闭环:`规划 → 确定性建工程脚本 → {AI 写 JS | 查文档 | 执行 | 读结果}` 循环;失败把**原始错误**回喂给 AI;同一段代码连发 3 次会被拦;**没有读回验证的 done 会被拒绝**。 |

### 并行(真正有效的几处)
1. **10 个端口同时探测**(原来逐个等超时)。
2. **三件事同时做**:文档下载(后台线程) + 桥启动/探测 + 规划模型调用。
3. **EDA 里的库搜索并行**:`H.find([...])` = `Promise.all`,几十个元件一次查完。
4. **桥本身并发**:多个请求同时在飞(自测里 8 个各 300ms 的请求 ≈ 350ms 完成,不是 2.4s)。
5. **主机 + 从机**:EDA 文档只能有一个写入者,所以**一台电脑内部不拆画图步骤**(拆了会互相踩)。并行靠整板为单位:`在主机用嘉立创EDA画A板,在从机用嘉立创EDA画B板` 由 45.3 的调度器各派一台,各自走自己电脑上的 EDA;从机的 EDA 步骤也会被 DONE/错误如实回报给主机。没有点名角色时,EDA 请求**不会**被规划器拆到没装 EDA 的电脑上。

### 关于「用全球最强的编程语言协同」
本项目已经是 **PowerShell 7(编排) + C#(加密、网络、调度、窗口 API、现在加上 EDA 桥,内嵌编译并缓存) + JavaScript(在 EDA 里执行的部分,这是 EDA 唯一的 API 语言)** + 原有 /native 的 C/C++/Rust/Python。再加语言 = 每台电脑装工具链,会破坏"整块粘贴即运行",所以没有加。

## 二、需要更新到 GitHub 的文件

**必须只改 1 个**(仓库根目录,文件名带空格、无扩展名):

| GitHub 路径 | 用本包的 |
| --- | --- |
| `computer use` | `computer use`(480 KB,**不要在网页里粘贴**,用 Add file → Upload files 拖进去覆盖同名文件) |

**建议同时更新(让仓库完整、可重新构建):**

| GitHub 路径 | 动作 | 用本包的 |
| --- | --- | --- |
| `cu45/src/eda.ps1` | **新增** | `cu45/src/eda.ps1` |
| `cu45/src/eda.cs` | **新增** | `cu45/src/eda.cs` |
| `cu45/build.py` | 覆盖 | `cu45/build.py` |
| `cu45/dist/cu45.ps1` | 覆盖 | `cu45/dist/cu45.ps1` |
| `cu45/dist/computer use` | **新增**(build.py 默认拿它当模板) | `cu45/dist/computer use` |
| `cu45/README-CU46.md` | 新增 | 本文件 |

**不用动**:`cu45/src/cluster.ps1`、`cu45/src/cu45.cs`(与 45.3 逐字节相同)、`src/`、`package.json`、`index.html`、`.github/workflows/pages.yml`、`new-chat (1)/`。网页不用重新部署。

重新构建:`python3 cu45/build.py`(只改 `src/` 里的文件,其余自动生成;可重复构建)。

## 三、完整的 PowerShell 7 代码在哪

本交付包里:**`public/cu46/`**(预览站点下载路径 `/cu46/...`)

```
public/cu46/computer use              ← 整块粘贴进 PowerShell 7 回车即安装并运行(= cu45/dist/computer use)
public/cu46/cu45/dist/cu45.ps1        ← 完整的、已展开的 PowerShell 7 脚本(1.06 MB,含 44.0 全部功能 + 45.3 集群 + 46.0 EDA)
public/cu46/cu45/src/...              ← 源文件
```
安装后位置:`%LocalAppData%\cu45\cu.ps1`(旧版自动备份为 `cu.ps1.prev`;你装的 44.0 不受影响)。

## 四、怎么运行

1. 嘉立创EDA 专业版保持打开,扩展 `Run API Gateway` 已启用(你的截图就是)。
2. 把 `computer use` 整块粘贴到 **PowerShell 7**(不是 Windows PowerShell 5.1)回车。
3. 在 `Task >` 后直接说话,例如:
   - `用嘉立创EDA新建工程,画一个555闪烁LED电路的原理图和PCB`
   - `/eda 在当前工程里加一页原理图,画 STM32F103C8T6 最小系统`
4. 自检(不需要 EDA):`/test46`(17-18 项)、`/test45`(46 项)。
5. 排错:`/eda status`(桥、EDA 窗口、文档)、`/eda docs`(下载官方 API 文档;GitHub 慢就设 `CU46_DOCS_URL=<zip 地址>` 或 `CU46_DOCS=<已有 easyeda-api 目录>`,装过官方 skill 的会被自动发现)、`/eda doc SCH_PrimitiveWire.create`、`/eda js return await eda.dmt_Project.getCurrentProjectInfo()`、`/eda stop`。
6. EDA 一直"未连接":在 EDA 顶部菜单 `API Gateway` 里确认已启用/重新连接;若你同时开着 Claude Code 等的官方桥,CU 会复用它,不会抢端口。

命令一览:`/eda [status|<需求>|doc <q>|docs|js <code>|bridge|stop]`  `/test46`  环境变量:`CU46=off`、`CU46_EDA=off`(只保留 /eda 命令,不做自然语言路由)、`CU46_TURNS=40`。

### 自然语言路由的安全规则(保证原功能不被破坏)
只有同时满足"出现 嘉立创EDA/立创EDA/EasyEDA/LCEDA" + "画/绘制/新建工程/原理图/PCB/schematic…" 且**不含** 搜索/百度/浏览器/下载/安装/教程 等词才会被 EDA 层接管;其它一切原样交给引擎(自测里包含你那句"主机打开浏览…从机打开浏览器…"不被劫持)。想强制:`/eda ...` 或 `eda: ...`。

## 五、证据(本次真实跑过,PowerShell 7.4.6,Linux)
* 与 45.3 逐行 diff:旧内容只有 3 行头注释不同,其余 +756 行全是新增。`cluster.ps1`、`cu45.cs` SHA-256 与 GitHub 上一致。
* `/test46` 全部通过:C# 桥编译;端口 49620;并行探测;无 EDA 窗口时秒回明确错误;模拟的 `Run API Gateway` 握手注册;代码到 EDA 并原样取回 JSON;EDA 内报错回传;8 并发请求 ≈350ms;官方 `/eda-windows` 兼容;断线摘除;路由矩阵(含你原来的集群句子不被劫持);文档查询(Class.method / 关键词 / 类 / 枚举,用官方 skill 真实文档);智能体闭环(早 done 被拒 → 查文档 → 失败 → 带错误修复 → 验证后 DONE);钩子(EDA 文本被接管,浏览器任务原样走原引擎/集群)。
* `/test45` 全部通过(集群 46 项,含你那次失败日志的回归)。
* 安装块:大小 + SHA-256 + 语法门通过;在空白用户目录里真实安装成功;`dist/cu45.ps1` 与安装块解出的内容逐字节相同。

## 六、诚实的边界
* 这里没有 Windows,也没有真正的嘉立创EDA。桥协议、API 名称、签名、单位规则都来自官方 `easyeda-api-skill` 源码和文档并做了对照,桥用"假 EDA 窗口"端到端测过;**真实 EDA 里画图的质量取决于 DeepSeek 写 JS 的能力和 EDA 的 API 权限**。第一次请用小需求(如 555 闪烁灯)验证,AI 遇到错误会自己查文档、改代码重试(最多 40 步,`CU46_TURNS` 可调)。
* 原理图连线是 AI 按引脚坐标用导线/网络标识完成,最后用网表读回验证;复杂板子(几十个器件、高速/差分)仍需要人工复核 DRC 和布线。
* 自动布局/布线是 EDA 自带引擎(官方 API `startAutoLayout / startAutoRouting`),CU 用"启动 + 轮询"避免官方桥 30 秒超时;内置桥的超时可达 30 分钟。
* 文档下载走 GitHub Releases(失败时回退到一个公共镜像,仅下载 markdown 文档,不执行);不想联网下载就设 `CU46_DOCS`。
