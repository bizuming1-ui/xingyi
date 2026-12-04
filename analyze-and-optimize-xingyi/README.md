# Xingyi 星驿 — 屏幕共享 + 多人协作编程(纯静态版)

## 为什么之前别人打不开?
`https://xxxx.arena.site/?embed=true#/r/...` 是 **arena.ai 的预览地址**,只有你在 arena.ai 里才能打开,
其他人访问只会看到 *Preview Unavailable*。这不是代码错误,而是地址本身不对外开放。
另外原版是 Next.js + PostgreSQL,依赖服务端 `/api/*`,换到任何静态托管都会失效。

## 现在的做法
- 整个应用构建为**一个自包含文件** `dist/index.html`(无外链资源、无后端、无数据库),可放在任何静态托管上。
- 房间发现:公共 MQTT(WSS)+ ntfy.sh(443),访客输入房间码/点链接约 1 秒入房;随后自动升级为 WebRTC P2P。
- 邀请链接不再带 `?embed=true`;若当前是预览/本机地址,界面会提示并允许填写「公开网址」,邀请链接据此生成。

## 部署(任选其一,3 分钟)
1. **Netlify Drop**:把 `dist/index.html` 拖到 https://app.netlify.com/drop
2. **GitHub Pages**:推送本项目到 GitHub → Settings → Pages → Source 选 *GitHub Actions*(已带 `.github/workflows/pages.yml`)
3. **Vercel / Cloudflare Pages**:Build `npm run build`,Output `dist`

部署后把网址填进 设置 → Public site address,再邀请别人。房主的标签页需保持打开(房间运行在房主浏览器里)。

## 网络很严格时(对称 NAT / 屏蔽 UDP)
免费且无需账号的公共 TURN 已不存在(openrelay.metered.ca 已失效)。请在 设置 → TURN 里填你自己的 TURN,
或构建时设置 `VITE_TURN_URLS` / `VITE_TURN_USERNAME` / `VITE_TURN_CREDENTIAL`(Cloudflare Realtime TURN、Metered 免费账号均可)。

## 开发
`npm i && npm run dev` · `npm run build`
