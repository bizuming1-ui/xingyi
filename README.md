# CU 57.0 —— 页面锁:每台电脑都显示同一个有「从机 / 主机」的页面

> 57.0 = 56.4 的**加深**,不是加肥。44.0 → 56.4 的全部引擎代码一个字节没动(安装器会逐字节重建 56.4 并校验);只在末尾**追加**一层 `CU 57.0 layer`。
> `CU57=off` = 精确的 56.4。

## 一、为什么不同电脑会跳出不同的页面(读代码 + 实际复现)

CU 在本机开一个小服务器 `127.0.0.1:17341`,浏览器看到的就是它**内存里的那一份页面**。这份页面怎么来的(44.0 / 56.0 的 `CU44-Page`):

1. 启动时去 GitHub Pages 下载最新页面(20 秒超时,重试 2 次);
2. **下载失败**(github.io 慢/被墙/公司网络拦截) → **悄悄改用** `<DataDir>\web\index.html` 里**以前存的旧副本**;
3. 旧副本只要含 `xingyi-cu-bridge` 就被接受 —— 而 44 之后的每个版本都含它。

所以网络不好的那台电脑显示的是几天甚至几周前的旧大厅(没有 从机/主机 卡片,有 "Same-browser tabs" 开关,地址栏带 `#go=roles`),网络好的那台显示新页面。**这就是你两张截图的区别。** 同样的路径还有:旧的 `CU44_WEB_FILE`、被旧 CU 窗口占住 17341 端口。

浏览器缓存**不是**原因:桥对每个页面请求都回 `Cache-Control: no-store`。

我在 Linux 的 PowerShell 7.4.6 里**真实复现**了:断网 + 旧缓存 → 56.4 返回旧大厅(`hasRoleCards=False`);同样条件 57.0 返回新页面(`hasRoleCards=True`)。

## 二、57.0 怎么保证(全部 fail-open,失败就退回 56.4 的行为)

| 机制 | 说明 |
| --- | --- |
| **内置页面** | 本版本对应的页面(build 57,带角色卡片)Brotli 压缩后放在安装脚本里,启动时校验长度 + SHA-256。默认就用它:断网、被墙、旧缓存、放错目录,**每台电脑拿到的字节完全一样**(指纹 `6d4e7c9e`)。 |
| **绝不更旧** | 页面必须同时有 ①agent 标记 ②角色卡片标记 `xingyi-roles` ③build ≥ 内置版本,才会被采用。旧缓存 / 旧 `CU44_WEB_FILE` / 旧镜像一律拒绝并明确说明,然后把好页面写回 `<DataDir>\web\index.html`(连旧版 CU 也不会再读到旧页面)。 |
| **允许更新** | 以后你发布 build 58+,能在 5 秒内连上镜像(github.io、jsDelivr ×3、raw.githubusercontent,**同时**请求)的电脑会采用;连不上的保持 build 57。同 build = 内置字节,所以两台电脑不会不同。 |
| **页面自带版本** | 大厅左上角显示 `build 57`,两台电脑必须是同一个数字。 |
| **端口** | `/deck free`:找到占着 17341 的**旧 CU 窗口**并只停掉它(不是 CU 的程序绝不碰)。 |

新增命令:`/deck lock`(显示在服务哪一份页面 + 指纹)、`/deck free`、`/test57`;环境变量:`CU57=off`、`CU57_ONLINE=off`、`CU57_BUDGET=5`、`CU57_MIRRORS=url,url`、`CU57_FILE=force`。

## 三、证据(真实跑过,PowerShell 7.4.6)

* 安装器:大小 + SHA-256 + 语法门全部通过,且**两次构建逐字节相同**(`node cu57/build.mjs`)。
* `/test57` **11 项 ALL PASS**(内置页解包与校验 · 旧缓存不会被服务且被替换 · 旧 `CU44_WEB_FILE` 被拒 · 新文件被用 · 在线新版被采用 · 断网退回内置 · 与 56.0 的接口 · 与 50.x 注入脚本兼容 …)。
* 镜像抓取:挂起的镜像 3 秒硬超时;同版本/旧版本/无卡片/垃圾页一律不采用;更新版本 ~250 ms 采用。
* **回归**:44.0 / 56.0 / 56.1–56.3 / 55 / 54 / 53 / 51 / 50 / 45 / 43 / 42 全部自测与 56.4 一致通过(`/test45` 46/46)。

## 四、需要覆盖 GitHub 里的哪些文件

**必须只改 1 个**(解决问题的就是它,页面已经包含在里面):

| GitHub 路径 | 动作 |
| --- | --- |
| `computer use`(根目录,无扩展名,中间有空格,约 1.06 MB) | **整个覆盖**。用 *Add file → Upload files* 拖同名文件最稳,不要在网页编辑器里粘贴。 |

**建议同时更新**(让 GitHub Pages 的页面也是 build 57,且仓库完整):

| GitHub 路径 | 动作 |
| --- | --- |
| `web/index.html` | 覆盖(1.49 MB,上传) |
| `index.html` | 覆盖(两行 meta:build 57 + `xingyi-roles`) |
| `src/xingyi/components/Lobby.tsx` | 覆盖(页眉加 `build 57` 徽标) |
| `src/xingyi/lib/build.ts` | **新增** |
| `Start-Xingyi.ps1` | 覆盖(去掉写死的 56.4 哈希,否则新版会被它拒绝) |
| `README.md` | 覆盖(本文件) |
| `cu57/layer57.ps1`、`cu57/patch564.ps1`、`cu57/build.mjs` | **新增**(可重新构建;不需要运行) |

**不用动**:`package.json`、`vite.config.ts`、`.github/workflows/pages.yml`、`cu45/`、`kaggle`、`xingyi-screen-sharing-deployment/`、`src` 下其余文件。

## 五、每台电脑怎么升级与验证(主机、从机都要做)

1. 把新的 `computer use` 整块粘贴进 **PowerShell 7** 回车。(1 MB 的粘贴若不放心:把文件保存下来,运行 `pwsh -NoProfile -ExecutionPolicy Bypass -File ".\computer use"`。)
2. 启动后应看到两行青色字:`CU 57.0 layer: page lock …` 和 `Web deck: … page: fresh built-in page (page lock 57) | 1.42 MB | sha 6d4e7c9e | build 57`。
3. 输入 `/deck lock`:**两台电脑的 sha 必须一样**。浏览器里大厅应有 **从机 · 运行指令得到密码** 和 **主机 · 粘贴密码看屏幕** 两张卡片,页眉 `build 57`。
4. 输入 `/test57` 应为 ALL PASS。
5. 还是旧页面?先 `/deck free`(可能是旧 CU 窗口占着 17341),关掉本窗口重开;浏览器标签按 Ctrl+F5。

## 六、诚实的边界

* **镜像的信任**:在线镜像(github.io、jsDelivr、raw.githubusercontent)都指向你自己的仓库;但页面会拿到本机桥的令牌,所以如果你要最严格的模式,设 `CU57_ONLINE=off`:此时每台电脑**只**用内置页面。

* 测试环境是 Linux 上的 PowerShell 7.4.6(真实 TCP、真实桥、真实安装器);真实 Windows 窗口/浏览器启动、`/deck free` 里的 `Get-NetTCPConnection`/`Stop-Process` 只能在你的电脑上验证 —— 它们被 try/catch 包住,失败只会打印原因。
* 安装脚本变大 ≈ 0.5 MB(页面的 Brotli 副本)。这是"每台电脑字节一致"唯一不依赖网络的办法;不想要时 `CU57=off` 即 56.4。
* 关于"多语言协同":引擎仍是 PowerShell 7(编排)+ C#(桥、加密、调度,内嵌编译)+ 原有 C/C++/Rust/Python `/native` 层 + TypeScript/React(页面);本次新增的构建器是 Node(`cu57/build.mjs`)。再叠加语言就要求每台电脑装工具链,会破坏"整块粘贴即运行"。
