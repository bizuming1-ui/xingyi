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
