# 星驿 Link(`xl`)—— 多从机屏幕共享 + Kaggle 克隆语音「想在哪台电脑播就在哪台电脑播」

> 一个 PowerShell 7 脚本(内嵌 C#,首次运行编译一次并缓存)。**不修改** Computer Use(`computer use` / `cu45`)的任何功能,
> 也不占用它的端口。没有 Node、没有 Python、没有任何要装的东西:每台电脑只要有 **PowerShell 7**(`winget install --id Microsoft.PowerShell -e`)。

## 一、三条命令

| 在哪台电脑 | 命令 | 结果 |
| --- | --- | --- |
| **从机** | `xl share` | 打印一个密码 `XL-XXXXX-XXXXX-…`(同时复制到剪贴板) |
| **主机** | `xl view XL-XXXXX-…` | 浏览器(Edge 应用窗口)里实时显示这台从机的屏幕;**再运行一次 `xl view <另一个密码>` 就多一台**,可同时显示多台 |
| **主机或任意一台从机** | `xl voice QP-XXXXX-XXXXX-XXXXX-XXXXX` | Kaggle 的克隆语音在**这台**电脑播放(当场说一句「克隆语音已经在这台电脑上就绪」) |

`xl` 就是下面这一行(第一次不需要下载任何文件;GitHub 打不开时自动换 jsDelivr 镜像)。把末尾的 `share` 换成 `view 密码` / `voice 配对码` 即可:

```powershell
$u='https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/xingyi-link/xl.ps1','https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/xingyi-link/xl.ps1'; $w=New-Object Net.WebClient; $w.Encoding=[Text.Encoding]::UTF8; $s=$null; foreach($x in $u){ try{ $s=$w.DownloadString($x); break }catch{} }; & ([scriptblock]::Create($s.TrimStart([char]0xFEFF))) share
```

从机运行 `xl share` 后,屏幕上已经打印好「主机要粘贴的完整命令」,直接复制整行到主机即可。

其他:`xl say 你好`(用克隆语音说话)· `xl voice -Release`(放弃克隆语音)· `xl status` · `xl stop` · `xl fix`(防火墙)· `xl test`(自检)· `xl install`(保存到本机,以后离线用)。

## 二、要放进 GitHub 的文件(与仓库路径一一对应)

| 仓库路径 | 动作 | 说明 |
| --- | --- | --- |
| `xingyi-link/xl.ps1` | **新增** | 唯一必须的运行文件(≈100 KB)。 |
| `xingyi-link/README.md` | 新增 | 本文件。 |
| `xingyi-link/build.py` + `xingyi-link/src/` | 新增(可选) | 源文件(`xl.head.ps1` + `xl.cs` + `viewer.html`),`python3 xingyi-link/build.py` 重新生成 `xl.ps1`。 |
| `kaggle` | **覆盖** | Kaggle 单元 V33(= V32 + 「搬声音」)。58 个内嵌文件里 57 个逐字节不变,只有 `go/gateway/owner.go` 多一个动作。 |
| `computer use` | **覆盖** | CU 54.1(= 54.0 + 一条策略:`xl voice` 标记过的从机也允许用克隆语音)。 |
| `tools/build_kaggle_v33.py`、`tools/build_cu541.py` | 新增(可选) | 可重复构建上面两个文件的脚本。 |

**不用动**:`src/`、`package.json`、`index.html`、`.github/workflows/pages.yml`、`cu45/`(网页与 Pages 部署不受影响)。
文件名 `computer use` 带空格、无扩展名,请在网页里用 *Add file → Upload files* 拖同名文件覆盖(不要在网页里粘贴 500 KB)。

## 三、每个功能到底怎么工作

### 屏幕共享(比旧的「从机屏幕墙」更好的地方)
* **一条长连接,推流不轮询**:主机对每台从机建立一条加密的持久连接;浏览器用 `multipart/x-mixed-replace`(MJPEG)直接收,没有每 600 ms 一次的轮询,也没有每帧一个 HTTP 请求。
* **抓屏更快更准**:Windows GDI `StretchBlt` 直接缩放到目标尺寸(旧版先抓整屏再 GDI+ 缩放);按 DPI 感知抓取(缩放 125%/150% 的屏幕不再被裁掉);画上鼠标指针;抓到的像素做整帧哈希,**没变化不发送**,只发心跳。
* **文字清晰**:画面一静止 ~0.2 秒,补发一帧全宽、高画质的「定格帧」;动起来时用较低画质保证流畅。
* **自适应**:发送变慢(网络差 / 从机忙)自动降分辨率与画质,恢复后自动升回;永远丢旧帧,不累积延迟。
* **多从机**:查看器按窗口大小自动选最优列数;1 台时 1920 px,2–4 台 1280 px,5–9 台 960 px,更多 640 px(每台还可手动选 省流/标准/高清)。点画面放大(右侧缩略条保留其它从机),`1`–`9` 切换,`←/→` 换台,`F` 全屏,`Esc` 返回网格,双击画面全屏。
* **自动重连**:从机睡眠/断网/换 WiFi 后,主机自动重连;从机的「共享」期间电脑不会进入睡眠。
* **安全**:密码里的 96 位随机密钥 → 每帧 AES-256-GCM 加密 + 连接口令(HMAC)验证;密码错 = 从机拒绝;查看器只监听 `127.0.0.1`(并检查 Host / 自定义头,防止别的网页跨站操作)。**只读**:不提供远程控制。
* 从机屏幕被锁定 / 弹出 UAC 安全桌面时,画面显示「已锁定」而不是卡住。

### 密码
`XL-` + Base32:12 字节随机密钥 + 端口 + 最多 3 个本机 IPv4(局域网地址优先,其次 Tailscale/VPN 的 100.64/10,虚拟网卡靠后)+ CRC。复制少一个字符会被立刻发现。大小写 / 空格 / 连字符都不影响。主机会**并行**尝试密码里所有地址,谁先通用谁。
同一台从机的密码在重启后保持不变(`xl share -New` 换新),主机的从机列表也会记住(`xl view` 不带参数即重连全部)。

### 克隆语音「搬到这台电脑」
* 找地址:用配对码从中继(ntfy)取 Kaggle 单元发布的**加密**地址(与 CU 41.0 自动配对同一格式)。
* **搬声音**:Kaggle V33 的网关新增 `POST /api/owner {"action":"takeover"}`,凭 `HMAC(ownerKey,"claim|机器指纹")`(和说话用的 `speak|` 签名不同,抓到说话请求头也不能拿来抢)。同一时刻仍然只有一台电脑能出克隆声(V32 的主人锁语义不变)。
* 播放:流式接收 `/api/speak`(24 kHz PCM),WinMM 6×60 ms 无缝缓冲,400 ms 预缓冲。`xl voice` 之后本机 `127.0.0.1:17410` 有一个说话接口(`xl say`、其它脚本都能用)。Kaggle 换了会话(地址变了)会自动重新查找。
* **Computer Use**:`xl voice` 会在 `%LocalAppData%\cu44\voice-here.flag` 写入本机指纹。CU 54.1 看到它,就允许这台电脑(哪怕是从机)用克隆语音播报。已经在运行的 CU 输入 `/kaggle owner here` 即时生效,否则重启 CU。机器指纹与 CU 54 的 `CU54-Fp` 逐字节相同,所以 CU 和 `xl` 共用同一个绑定。

## 四、排错

| 现象 | 处理 |
| --- | --- |
| `xl view` 显示「连不上 …」 | 两台电脑要在同一局域网(或同一个 Tailscale / ZeroTier);在**从机**运行 `xl fix`(管理员确认一次)放行 TCP 17390-17399。 |
| 「密码不对,或时钟相差超过 30 分钟」 | 重新完整复制密码;或校准两台电脑的时间。 |
| 画面一直「已锁定」 | 从机在锁屏 / UAC 界面 / 远程桌面被最小化;解锁即恢复。 |
| `xl voice` 找不到地址 | Kaggle 单元还没运行到「克隆语音已就绪」;或 ntfy.sh 连不上 → `xl voice -Url https://….trycloudflare.com`(Kaggle 单元打印的网址)或 `-Server <你自己的 ntfy>`。 |
| 「Kaggle 单元还是 V32」 | 用本仓库新的 `kaggle`(V33)重新运行;或先在原来那台电脑上 `xl voice -Release`。 |
| 没声音但显示成功 | 远程桌面要开「远程音频播放」;`xl test` 会检查声卡。 |
| Defender / 安全软件拦截 | 脚本包含屏幕抓取与音频播放的代码(从内存运行),被拦截时请把 `%LocalAppData%\xingyi-link` 加入排除项,或用 `xl install` 落盘运行。 |

## 五、诚实的边界
* 屏幕抓取(GDI)、WinMM 播放、防火墙、UAC 这几处只能在真实 Windows 上跑;本包在 Linux 的 PowerShell 7.4.6 上跑通了其余全部(密码、加密、真实 TCP、多从机、MJPEG、重连、错误密码拒绝、Kaggle 签名与 Beacon 解密与 Python/Go 参考向量一致、对一个模拟的 Kaggle 网关做完整的 找地址→搬声音→流式说话)。第一次在 Windows 上请先运行 `xl test`,它会把这几项也检查一遍。
* 跨公网(两台电脑不在同一网络)不内置中继:请用 Tailscale / ZeroTier 等虚拟局域网,密码里会自动带上它的地址。
* **安全提醒**:`kaggle` 与 `computer use` 里内置了你的配对码(`QP-…`)。**这个仓库是公开的**,任何人都能看到它,从而算出你的 Beacon 话题与主人密钥、冒用你的克隆语音。建议立刻换一个新配对码(Kaggle 单元的 `PAIR_CODE`,以及各电脑上的 `xl voice <新配对码>`),并把含配对码的两个文件放进**私有**仓库;`xl.ps1` 不含任何密钥,可以单独放在公开仓库。
