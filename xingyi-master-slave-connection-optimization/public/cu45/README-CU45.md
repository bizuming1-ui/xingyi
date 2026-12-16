# CU 45.2 —— 主从集群"连得上、看得见、修得好"版

> 45.2 = 45.1 的**加深**,不是加肥。44.0 的全部代码没动:与 45.1 对比,44.0 部分只有 **3 行**不同(2 行文件头注释 + 1 行"网页聊天里的 / 命令"提示)。

## 一、你的截图说明了什么(真正的根因)

截图里:

```
(主机 lucky-tiger)  /cluster init            → 主机成功变成 MASTER
(访客 fuzzy-falcon) /cluster join H92R-...   → deck: slash commands are host-only; ignored.
(主机 lucky-tiger)  /cluster nodes           → 只有 * SUPER(this PC),没有任何从机
```

| # | 根因 | 45.2 的处理 |
| - | ---- | ----------- |
| 1 | **`/cluster join` 被输进了"网页聊天框"**(那里是主机的聊天,来自房间访客的 `/` 命令按设计一律忽略)。`/cluster join` 必须输进**从机那台电脑自己的 PowerShell 7 窗口**。从机根本没有启动集群,所以主机永远看不到它。 | 网页聊天里有人输入 `/cluster join` 时,不再只说 "ignored",而是用中英文说明**该在哪里输**;若配对码已被写进公共聊天,会红字警告并提示换码(`/cluster init new`)。`/cluster init` 打印的是**可直接复制的整行** `/cluster join 码 主机IP`。 |
| 2 | 主机在 **172.20.10.x(手机热点)**,热点/公共 Wi-Fi 在 Windows 里是 **Public 网络**,防火墙默认**拦截入站**;点掉弹窗还会生成 **Block 规则**(优先级高于 Allow)。 | 新命令 **`/cluster fix`**(主机上输一次,弹一次管理员确认):放行 TCP 17346 + UDP 17345(**所有网络类型**),并删除 pwsh 的入站 Block 规则。启动横幅会检测规则是否存在并提示。 |
| 3 | 发现靠 **UDP 广播**,路由器/热点/虚拟网卡常拦截;主机还列出 VMware/Hyper-V 的虚拟网卡 IP(192.168.233.1 / 192.168.144.1),容易给错地址。 | 主机按"有网关的真实网卡优先"排序,**只推荐真实局域网 IP**;`/cluster join 码 IP` 直连,不依赖广播;广播探测改为每 0.45 秒重发(UDP 会丢包)。支持多个 IP:`/cluster join 码 ip1,ip2`。 |
| 4 | 失败是**静默**的:从机只显示"works alone",主机什么都不显示;时钟差 >5 分钟、配对码错都被悄悄丢弃。 | 从机 `join` 后**等待并明确报告** `CONNECTED` 或**逐个地址的失败原因**(拒绝 / 超时=防火墙 / 不在同一网络 / 握手被拒);主机会显示 "某 IP 到达了主机但被拒绝:配对码不同 / 时钟差 N 分钟"——这同时证明网络是通的。 |
| 5 | 从机**没有 DeepSeek key** 时,主机永远不会给它分任务(`[no API key]`),而从机只有收到任务才会问 key → 死锁。 | 从机 `join` 成功后**立刻当场询问一次 key**(Enter 跳过则提示用主机的 `/cluster key share on`)。 |

## 二、新增命令(都很小、都有自测)

| 命令 | 在哪台电脑 | 作用 |
| ---- | ---------- | ---- |
| `/cluster init` | 主机 | 生成配对码,打印"从机该输入的整行命令"(含主机真实 IP) |
| `/cluster join <码> [主机IP]` | **从机自己的 PowerShell 窗口** | 加入并等待结果;码可写成 `K7QM 4XD2 9PTA` / `<K7QM-4XD2-9PTA>` / `码@IP:端口` |
| `/cluster diag [主机IP]` | 两台都可 | 诊断:时间、网卡、网络类型(Public/Private)、防火墙规则、UDP 探测数、被拒绝次数、逐地址失败原因;带 IP 时单独测 TCP |
| `/cluster fix` | 主机 | 一次性放行防火墙(管理员确认一次) |
| `/cluster nodes` | 主机 | 同前;现在会提示"还没有从机"和"哪台从机缺 key" |

其余(`/all /on /par /solo`、"在主机…在从机…"规则拆分、`/test45`)**保持原样**。

## 三、交付物在哪个文件夹

本项目的 **`cu45/`** 文件夹(网页首页也能下载,对应 `public/cu45/`):

| 文件 | 作用 |
| ---- | ---- |
| **`cu45/dist/computer use`** | ⭐ **完整 PowerShell 7 安装块 CU 45.2**(447,160 字节,含 44.0 全部功能 + 主从集群 + 本次修复)。整块粘贴到 PowerShell 7 回车即可。 |
| `cu45/dist/cu45.ps1` | 同一份代码的明文版(980,090 字节,SHA-256 `AAAD4871E6BD…`),可 `pwsh -File` 运行 / 审阅 / diff |
| `cu45/src/cluster.ps1` | PowerShell 层(角色、路由、命令、诊断、防火墙、自测) |
| `cu45/src/cu45.cs` | C# 核心(加密传输、发现、调度器、从机代理、诊断) |
| `cu45/build.py` | 可重现构建:`python3 cu45/build.py`(已验证两次构建逐字节相同) |

## 四、需要更新 GitHub 里的哪些文件

**必须只改 1 个:**

1. 仓库**根目录**的 `computer use`(无扩展名)→ 打开 → 全选删除 → 粘贴 `cu45/dist/computer use` 的全部内容 → 提交。

**建议同时更新(让仓库完整,方便以后 diff / 重建):**

| GitHub 路径 | 用本包的 |
| ----------- | -------- |
| `cu45/src/cluster.ps1` | `cu45/src/cluster.ps1` |
| `cu45/src/cu45.cs` | `cu45/src/cu45.cs` |
| `cu45/build.py` | `cu45/build.py` |
| `cu45/dist/cu45.ps1`(新增) | `cu45/dist/cu45.ps1` |
| `cu45/README-CU45.md` | 本文件 |

**不用动**:`src/`、`package.json`、`index.html`、`.github/workflows/pages.yml`、`new-chat/`。网页不用重新部署。
(你仓库里 `cu45/` 和 `new-chat/cu45/` 各有一份旧文件,运行只用根目录的 `computer use`,旧文件可以保留或删除。)

## 五、怎么运行(两台电脑各做各的,顺序不要乱)

**主机(你打字下任务的那台):**

1. 打开 PowerShell 7,整块粘贴 `computer use`,回车。
2. 在 `Task >` 输入 `/cluster fix`(只需一次,点"是")。
3. 输入 `/cluster init`。窗口里会出现(只在窗口里,不进网页聊天):

   ```
   PAIR CODE:  H92R-4CQK-BDFG
       /cluster join H92R-4CQK-BDFG 172.20.10.9
   ```

**从机(另一台电脑):**

4. 打开**这台电脑自己的** PowerShell 7 窗口(**不是浏览器、不是网页聊天**),整块粘贴同一份 `computer use`,回车。
5. 在它的 `Task >` 后原样输入主机给你的那一整行:`/cluster join H92R-4CQK-BDFG 172.20.10.9`
6. 看到绿色 `CONNECTED master … @ …` 即成功;随后输入 DeepSeek key(只存在从机本机)。

**回到主机:**

7. `/cluster nodes` → 从机显示 `idle` 且没有 `[no API key]`。
8. 对主机说:

> 在主机新建一个记事本,输入你好吗,命名为bzm,保存在桌面,在从机新建一个记事本,输入中午好,命名为BZM,保存在桌面

主机显示 `按规则直接分派(不调用 LLM)`,主机电脑和从机电脑各自动手,最后汇总。

两台电脑都先运行一次 `/test45`(自测,不动任何窗口)。

## 六、排错(按顺序)

| 现象 | 处理 |
| ---- | ---- |
| 网页聊天里提示"这是主机的聊天框" | 你把 `/cluster join` 输错地方了,去**从机自己的 PowerShell 窗口**输 |
| join 后黄字 "timed out" | 主机防火墙:主机输 `/cluster fix`;两台是否在同一个 Wi-Fi / 热点 |
| "refused" | 主机没在监听:主机是否执行过 `/cluster init`、端口是否一致 |
| "reached, but refused the handshake" | 配对码不对或两台电脑时间差 >5 分钟(主机窗口会同时写出具体原因) |
| "no master answered the broadcast" | 广播被拦截,直接带 IP:`/cluster join 码 主机IP`;IP 在主机 `/cluster init` 的输出里 |
| 从机 `[no API key]` | 在从机输入 key,或主机 `/cluster key share on` |
| 不确定哪里坏了 | 两台各输 `/cluster diag`,把输出对照看 |

## 七、"原功能没有被破坏"的证据(本次真实跑过,PowerShell 7.4.6)

* 44.0 部分逐行 diff:13,205 行里只有 3 行不同(2 行头注释 + 1 行聊天提示钩子;`CU45=off` 时钩子退回原提示)。
* `/test45`:原 28 项全部保持通过,新增 7 项(join 解析 5 种写法、多地址规范化、失败原因解释、主机可见"被拒绝"、网页聊天提示与泄露警告、输入循环钩子、地址推荐),**共 35 项 ALL PASS**。
* **两个独立 pwsh 进程**真实联调(真 TCP + 加密通道 + UDP 发现):`/cluster init` → 另一进程 `/cluster join 码 IP` 报 `CONNECTED`;错误配对码被拒并在主机显示原因;不带 IP 时通过 UDP 广播自动找到主机;`/cluster diag` 两侧输出正常。
* 安装块:大小 + SHA-256 + 语法门通过;安装出的文件与 `cu45.ps1` 逐字节一致;构建可重现。

## 八、诚实的边界

* 测试环境是 Linux 上的 PowerShell 7.4.6(真实 TCP/UDP,替身引擎代替 GUI 自动化)。**真实 Windows 防火墙弹窗/`/cluster fix` 的 UAC、真实记事本自动化、真实 DeepSeek 规划质量、路由器是否隔离设备**,只能在你的电脑上验证——所以才加了 `/cluster diag` 把每一步的原因直接显示出来。
* 不做公网穿透(用同一局域网、手机热点,或 Tailscale/VPN 后 `/cluster join 码 对方IP`);只传文本结果,不在电脑间搬文件。
* 关于"用全球所有最强语言":CU 原有 C / C++ / Rust / Python 的 `/native` 层;集群是 **PowerShell 7(编排) + C#(网络/加密/调度,内嵌编译并缓存)**。再叠加别的语言要每台电脑装工具链,会破坏"整块粘贴即运行",是"更大"不是"更优",所以没有加。
