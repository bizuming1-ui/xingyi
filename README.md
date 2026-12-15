# Xingyi 星驿 — 浏览器内屏幕共享 + 多人协作编程

发一个房间链接,对方在**任何网络**下都能看到你的屏幕、和你一起写代码。
整个应用构建成**一个自包含文件** `dist/index.html`:无后端、无数据库,可放在任何静态托管上。

## 为什么别人以前看不到你的屏幕

1. **网址不对外开放**:`*.arena.site` / `localhost` / `file://` 只有你自己能打开。→ 必须部署到公开网址(下面用 GitHub Pages)。
2. **画面只走 WebRTC**:遇到对称 NAT / UDP 被屏蔽又没有 TURN,对方永远停在「连接中」。→ 本版本新增 **保底画面**。

## 本版本的加深(不加肥,原有功能全部保留)

| 改进 | 说明 |
| --- | --- |
| **保底画面** | WebRTC 直连失败(约 9 秒)时,观看者自动向共享者请求低帧率 JPEG 画面,经**已有的 AES-GCM 加密通道**(MQTT)送达;直连恢复后自动切回高清。共享者只在有人需要时才编码,画面没变化时不发送。 |
| **不阻塞协作** | 保底帧可丢弃:积压超过阈值直接丢,不会堵住聊天 / 代码同步;MQTT 上行拥塞时丢弃而不是排队。 |
| **一键自检** | 检测浏览器能力、网址是否公开、4 个 MQTT 通道 + ntfy 可达性、NAT/UDP 类型、TURN 配置,给出「对方能否看到你」的结论。 |
| **内置分步向导** | 首页「部署 & 使用向导」:GitHub 部署、开启 Pages、拿到网址、开始共享、对方怎么看、故障对照表,可勾选进度。 |
| **补全部署工作流** | 原仓库 README 说带了 `pages.yml` 但实际缺失。现已补上,根目录或子文件夹都能自动识别。 |
| **统计增强** | 观看端用「已解码帧数」判断视频是否真的在流动(静止画面不会被误判为故障)。 |

## 部署到 GitHub Pages(约 5 分钟)

1. 把本项目文件(`src/`、`index.html`、`package.json`、`package-lock.json`、`tsconfig.json`、`vite.config.ts`、`README.md`)上传到仓库**根目录**。不要上传 `node_modules`、`dist`。
2. 仓库页面 → **Add file → Create new file**,文件名输入 `.github/workflows/pages.yml`,粘贴本项目 `.github/workflows/pages.yml` 的内容,提交。(网页拖拽上传常会忽略以点开头的文件夹,所以要手动创建。)
3. **Settings → Pages → Build and deployment → Source** 选 **GitHub Actions**。
4. **Actions** 标签等 `Deploy to GitHub Pages` 变绿 ✓(1–2 分钟)。
5. 访问 `https://<用户名>.github.io/<仓库名>/`(如 `https://bizuming1-ui.github.io/xingyi/`)。**之后所有操作都在这个网址里进行**。

其他托管同样可用:Netlify Drop(拖 `dist/index.html`)、Vercel / Cloudflare Pages(Build `npm run build`,Output `dist`)。

## 使用

- **房主(电脑)**:打开公开网址 → Create room → Share screen → Invite → 复制链接发给对方。**保持标签页开着**(房间运行在你的浏览器里)。
- **对方**:点链接即可。几秒内出现高清画面;若网络严格,约 9 秒后自动显示保底画面(也可点「立即显示保底画面」)。

## 想要始终高清:配置 TURN(可选)

免费且无需账号的公共 TURN 已不存在。有自己的 TURN(Cloudflare Realtime TURN、Metered 免费账号均可)时:

- 在应用 **设置 → TURN** 里填写(双方都填),或
- 在仓库 **Settings → Secrets and variables → Actions** 添加 `VITE_TURN_URLS`(逗号分隔)、`VITE_TURN_USERNAME`、`VITE_TURN_CREDENTIAL`,重新部署后写入构建。

## 开发

```bash
npm install
npm run dev     # 本地开发
npm run build   # 生成单文件 dist/index.html
```

## 本版本 (44.0):网页聊天指挥 Computer Use —— 一条 PowerShell 同时打开共享页面

| 需求 | 实现 |
| --- | --- |
| **一条 pwsh 同时打开共享屏幕页面** | 根目录 `computer use` 是 CU 44.0 安装块。整块粘贴进 PowerShell 7 → 安装 → 启动 CU → 在本机 `127.0.0.1` 开一个只监听本机的桥,并用默认浏览器打开**最新的共享屏幕页面**(启动时从你的 GitHub Pages 读取一次,离线用缓存),已自动连接到这个 CU。 |
| **仍可用网址进入** | GitHub Pages 的公开网址完全保留,别人照旧用邀请链接加入。邀请链接始终指向公开网址(不是 127.0.0.1)。 |
| **共享时右侧整列 = 聊天记录** | 有人在共享时,右侧(原代码编辑器 + 控制台)整列切换为 **Computer Use 聊天**:你的指令、CU 的全部输出、任务开始/完成/停止。顶部小标签 `Agent / Code` 可随时切回代码编辑器(编辑器一直保留,功能不变)。 |
| **打字 / 空格语音** | 输入框打字回车即下达;输入框为空时按 **空格** 开始说话,再按一次空格发送(Esc 取消,发送前有 1.6 秒可取消/编辑)。语音优先用本机 CU 自带识别引擎(本地 Whisper / 云 / Windows,国内也能用),也可选浏览器 SpeechRecognition。 |
| **开始工作前自动最小化共享界面** | 任务开始时,标题带 `[Deck] ` 的共享页面浏览器窗口被最小化(CU 把它当作自己的控制台,不会去点它),任务结束(完成 / 停止 / 出错)自动恢复。共享继续进行。 |
| **停止** | 聊天里的 Stop 按钮:在 CU 的下一个动作之前中止(与原来的"鼠标移到左上角"同一机制)。 |

### 安全

* 桥只监听 `127.0.0.1`,每次启动一个随机 192 位令牌,校验 Host 与 Origin(防 DNS 重绑定 / 恶意网页)。
* **房间里的其他人默认不能指挥你的电脑**。只有主机在聊天标题栏勾选"允许成员指挥"后,成员才能下指令;成员不能使用 `/` 开头的管理命令(如 `/full`)。PowerShell 里设 `CU44_REMOTE=off` 可彻底禁止。
* `CU44=off` 回到与 43.0 完全相同的行为;所有 43.0 的命令与自测(`/test`、`/test43` …)保持不变,新增 `/deck`、`/test44`。

### 使用

1. 把本仓库对应文件上传到 GitHub(见下),等 Actions 的 `Deploy to GitHub Pages` 变绿。
2. 在要被控制的电脑上,打开 **PowerShell 7**,整块粘贴 `computer use` 的内容,回车。
3. 浏览器自动打开页面 → **Create room → Share screen**。右侧自动变成 Computer Use 聊天。首次提问时在 PowerShell 窗口输入一次 DeepSeek API key。
4. 在聊天里打字或按空格说话。远程查看的人看到同一份聊天与屏幕;要让他们也能指挥,勾选"允许成员指挥"。

环境变量:`CU44_PORT` `CU44_WEB` `CU44_WEB_FILE` `CU44_OPEN=off` `CU44_BROWSER` `CU44_MINIMIZE=off` `CU44_RESTORE=off` `CU44_REMOTE=off` `CU44_ORIGINS`。
