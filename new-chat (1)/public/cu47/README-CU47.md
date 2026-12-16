# CU 47.0 —— 嘉立创EDA 桥接「随 CU 启动、永不丢失」版(比 46.0 更深,不是更大)

> 47.0 = 46.0 的**加深**。44.0 的 13,204 行引擎:与 46.0 / 45.3 逐行对比,**只有头部 2 行注释不同**。
> `CU46=off` = 精确的 45.3;`CU45=off` = 精确的 44.0;`CU47_BRIDGE=off` = 46.0 的「用到才启动」行为。

## 一、「未找到 Bridge 服务」到底是怎么来的(读了官方扩展 `eext-run-api-gateway` 和 `easyeda-api-skill` 的源码)

EDA 里弹出的 `Bridge not found, retrying in N (k)` / `仍未找到 Bridge 服务` 是**扩展**发的:它每次尝试依次拨 `ws://127.0.0.1:49620…49629/eda`(记住上次成功的端口),
每个端口只给 2.5 秒完成握手(`{"type":"handshake","service":"easyeda-bridge"}`),全部失败就按 3→30 秒退避重试。所以只有这几种原因:

| # | 原因 | 46.0 | 47.0 |
|---|---|---|---|
| 1 | **桥根本没在跑**。46.0 的桥是「第一次让 AI 画图时」才启动的:你先开 EDA、扩展一直在敲一扇还不存在的门 → 一直弹「未找到 Bridge」。 | 惰性启动 | **随 CU 启动**(主机、从机、单机都一样,`Start-CU` 外层包装),退出时才关。启动即显示 `bridge ready on 127.0.0.1:49620` |
| 2 | Windows 上 `HttpListener`(HTTP.sys)绑定失败 / 被占用 / URL 保留冲突 / Host 头检查。 | 用 HttpListener | **整个重写为纯 TCP 套接字**(`TcpListener` + 手写 HTTP/RFC6455 握手 + `WebSocket.CreateFromStream`),不再碰 HTTP.sys |
| 3 | 系统代理(Clash、V2Ray、公司代理)把 CU 对 `127.0.0.1` 的探测/请求拐走 → CU 自己也「找不到桥」。 | `HttpClient` 默认走代理 | `UseProxy=false` + 探测改用原始套接字(10 个端口并行,不经 HTTP 栈) |
| 4 | 桥进程里的监听器悄悄失效。 | 无人看管 | **监督线程**每 4 秒用自己的 `/health` 做端到端自检,连续 2 次失败就重新绑定(同端口优先) |
| 5 | EDA 连接在代码执行中途断开 → 结果丢了,AI 以为失败又重画一遍。 | 立即判失败 | 扩展断线重连后会**重发结果**(官方 1.0.8 的 outbox);47.0 的桥给 30 秒宽限接住这条结果;请求还可「等扩展重连」最多 25 秒再失败 |
| 6 | 端口 49620-49629 被 Hyper-V / WSL / Docker(winnat)**保留**,或被别的程序占。 | 只报一句话 | `/eda doctor` 读 `netsh int ipv4 show excludedportrange`、`Get-NetTCPConnection`,指名道姓告诉你是谁、怎么修 |
| 7 | 扩展没开「**允许外部交互**」/ 点过「停止连接」/ 扩展没装。EDA 这头的问题,程序在外面改不了。 | 等 30 秒后一句话 | 桥**计数扩展每一次敲门**:`knocks=0` ⇒ 扩展根本没来(检查清单第 1-5 条);`knocks>0` 但没注册 ⇒ 握手问题。等待 75 秒(覆盖 3→30 秒退避)并在 12 秒时给出针对性提示 |

另外加了安全项:带浏览器 `Origin` 头的 `POST /execute` 一律 403(防止任意网页驱动你的 EDA)。`CU47_ORIGINS=any` 可关。

## 二、主机 + 从机怎么真正连上 EDA

- **每台电脑各有自己的桥、各连自己的 EDA**(EDA 文档只能一个写入者;桥只监听 127.0.0.1,不暴露到局域网)。主机、从机两边都随 CU 启动。
- 从机收到主机派来的「画图」步骤时,走 45.3 的「按来源识别」+ 46.0 的 EDA 钩子,在**从机本机**的 EDA 里完成,并把 `DONE:` / 失败原因回报给主机。
- 能力标签:从机的 `/cluster caps`、`/cluster nodes` 现在会显示 `eda`(本机有 EDA 进程或已连上时),并多一行「嘉立创EDA on this PC」。标签只是偏好,**点名为准**(45.3 的规则不变)。
- 用法:`在主机用嘉立创EDA画A板的原理图和PCB,在从机用嘉立创EDA画B板的原理图和PCB`。**从机要先打开自己的嘉立创EDA**(从机 `/eda doctor` 告诉你缺什么)。
- 失败时从机窗口会自动运行 doctor,原因会随「ended without a DONE summary」一起回到主机汇总里。

## 三、AI 画图更稳(少量、有针对性的加深)

- 注入的 JS 助手 `H` 新增:`H.pins(id)`(引脚号/名/x/y)、`H.place(hit,x,y,位号,旋转)`(放置+改位号+取引脚)、`H.wire(net,[x1,y1,…])`、`H.nets()`、`H.toPcb()`(保存原理图 → 打开 PCB → `importChanges()`)。签名都对照官方文档核对过。
- 所有 EDA 调用带 `waitForWindow`:扩展正在重连时等待而不是失败。
- 文档下载多一个国内镜像 `image.lceda.cn/files/easyeda-api.zip`(GitHub 慢/不通时回退)。
- 连不上时不再只是一句话,而是运行完整 doctor。

## 四、文件在哪里

| 路径(本项目) | 用途 |
|---|---|
| **`cu47/dist/computer use`** | ★ **粘贴即安装并运行**的完整 PowerShell 7 代码(497 KB,= 44.0 全部功能 + 45.3 集群 + 46.0 EDA + 47.0 加深)。网页下载:`/cu47/computer-use.ps1` |
| `cu47/dist/cu45.ps1` | 展开后的完整脚本(1.1 MB)。网页下载:`/cu47/cu47-full.ps1` |
| `cu47/src/eda.cs` / `eda.ps1` | 47.0 新写的 C# 桥 / PowerShell 层(源码) |
| `cu47/src/cluster.ps1`、`cu45.cs` | 与 45.3 相比只在 `cluster.ps1` 加了 2 处(`eda` 标签、`/cluster caps` 多一行) |
| `cu47/build.py` | 可重复构建:`python3 cu47/build.py` |

安装后位置:`%LocalAppData%\cu45\cu.ps1`(旧版自动备份为 `cu.ps1.prev`,你的 44.0 / 45.x / 46.0 都不受影响)。

## 五、怎么运行(两台电脑各做各的)

1. 两台电脑都装 **PowerShell 7**(`winget install --id Microsoft.PowerShell -e`),都装 **嘉立创EDA 专业版** + 扩展 **Run API Gateway**,并在 高级 → 扩展管理器 里勾选 **允许外部交互**(必须)与「显示在顶部菜单」。
2. **每台**把 `computer use` 整块粘贴进 PowerShell 7,回车。看到绿/青色的  
   `[eda] bridge ready on 127.0.0.1:49620 - open 嘉立创EDA 专业版 ...`  
   **然后**再打开(或保持打开)嘉立创EDA。扩展 3~30 秒内自己连上(EDA 里会提示 `Bridge connected (port 49620)`);想立刻连:顶部菜单 `API Gateway → 重新连接`。
3. 验证:`/eda status`(应显示 connected: True 和 EDA 返回的当前工程信息)。任何异常:`/eda doctor`。
4. 主机:`/cluster fix`(一次)→ `/cluster init`;从机(它自己的 PowerShell 窗口):`/cluster join 码 主机IP`。
5. 说话即可:`用嘉立创EDA新建工程,画一个555闪烁LED电路的原理图和PCB`;或集群:`在主机用嘉立创EDA画…,在从机用嘉立创EDA画…`。第一次用小需求验证。

命令:`/eda [status|doctor|<需求>|doc <Class.method>|js <代码>|bridge|restart|windows|use <id>|docs|stop]`、`/test47`(`/test46` 同)、`/test45`、`/cluster caps`。
环境变量:`CU47_BRIDGE=off`、`CU46=off`、`CU46_EDA=off`、`CU46_TURNS=40`、`CU46_DOCS=<已有 easyeda-api 目录>`、`CU46_DOCS_URL=<zip>`、`CU47_ORIGINS=any`。

## 六、证据(本次真实跑过:PowerShell 7.4.6,Linux)

- **44.0 逐行对比**:13,204 行里只有 2 行头注释不同。
- **`/test47` 28 项全过**:纯 TCP 桥编译、端口、原始套接字探测、**浏览器式 WebSocket 升级(带 Origin 与 permessage-deflate 报价)得到 RFC 6455 标准握手值**、敲门计数、扩展注册、代码往返、EDA 内报错、8 并发 ≈ 320 ms、官方 `/eda-windows`、200 KB 大代码分片、Origin 拒绝、**死代理下仍可用**、**执行中断线后结果仍送达(且只执行一次)**、「等扩展连上再执行」、端口占用/外来程序分类、**监听器被破坏后监督线程自愈**、doctor、集群标签、随 CU 启动、路由矩阵(含你那句「主机打开浏览…从机打开浏览器…」不被劫持)、智能体闭环、钩子。
- **`/test45` 46 项全过**(集群、从机监督、共享窗口等,与 45.3 相同)。
- **独立交叉验证**:用 Node 22 的**真实 WebSocket 客户端**(行为同浏览器/EDA 扩展:校验 handshake 的 service、`register`、`ping/pong`、`new AsyncFunction('eda', code)` 执行并回传)连桥;`curl` 走 127.0.0.1、localhost、[::1]、`Expect: 100-continue` 大请求均通过。
- **真实 pty 交互运行**已安装的脚本:启动即出现 bridge ready;`/eda status`、`/test47` 正常;与 CU 引擎共存。
- **安装块**:大小 + SHA-256 + 语法门通过,在空白用户目录里真实安装成功。

## 七、诚实的边界

- 这里没有 Windows,也没有真正的嘉立创EDA。**EDA 内部**的两件事我无法替你改:扩展是否安装/启用/勾选「允许外部交互」、是否点过「停止连接」。47.0 的做法是让 **CU 这一侧永远在、永远可被发现**,并在另一侧出问题时**精确指出是哪一条**。
- 桥协议、握手、报文格式逐项对照了官方 `bridge-server.mjs` 和扩展 `index.ts`;API 助手的签名对照官方 `references` 文档。但**真实 EDA 里画图的质量取决于 DeepSeek 写 JS 的能力和 EDA API 权限**:请先用小需求(555 闪烁灯)验证;复杂板子仍需要你复核 DRC 与布线。
- 两台电脑各自需要打开自己的 EDA;桥不跨机器(这是有意的:安全 + EDA 文档单写者)。
- 「全球最强语言协同」:本项目是 **PowerShell 7(编排) + C#(加密/网络/调度/窗口 API/EDA 桥,内嵌编译并缓存) + JavaScript(在 EDA 里执行,EDA 唯一的 API 语言)**,构建脚本用 Python,验证用 Node。再加语言意味着每台电脑装工具链,破坏「整块粘贴即运行」——是更大,不是更优。
