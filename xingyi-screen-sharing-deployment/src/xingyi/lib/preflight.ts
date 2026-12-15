import { BROKERS } from "./bus";
import { probeNetwork, userTurn, type NetReport } from "./ice";
import { MiniMqtt } from "./mqtt";
import { reachability, siteBase } from "./session";
import { getSettings } from "./settings";
import { uid } from "./store";

export type CheckState = "pending" | "run" | "ok" | "warn" | "fail";

export interface Check {
  id: "secure" | "site" | "brokers" | "ntfy" | "net" | "turn";
  state: CheckState;
  title: string;
  detail: string;
}

export interface Verdict {
  level: "great" | "good" | "limited" | "bad";
  title: string;
  text: string;
}

const hasBuiltinTurn = () => String(import.meta.env.VITE_TURN_URLS ?? "").trim().length > 0;

export const initialChecks = (): Check[] => [
  { id: "secure", state: "pending", title: "浏览器能力 Browser", detail: "" },
  { id: "site", state: "pending", title: "网址是否对外公开 Public address", detail: "" },
  { id: "brokers", state: "pending", title: "信令通道 MQTT brokers (别人靠它找到你)", detail: "" },
  { id: "ntfy", state: "pending", title: "备用通道 ntfy.sh (443 端口)", detail: "" },
  { id: "net", state: "pending", title: "网络类型 NAT / UDP (决定能否直连)", detail: "" },
  { id: "turn", state: "pending", title: "中继服务器 TURN (可选的保底)", detail: "" },
];

/** can this machine open a WebSocket to the broker and finish the MQTT handshake? */
function probeBroker(url: string, timeout = 8000): Promise<{ ok: boolean; ms: number }> {
  return new Promise((resolve) => {
    const t0 = performance.now();
    const c = new MiniMqtt(url, "sgo-chk-" + uid(8));
    let done = false;
    const end = (ok: boolean) => {
      if (done) return;
      done = true;
      clearTimeout(timer);
      c.close();
      resolve({ ok, ms: Math.round(performance.now() - t0) });
    };
    const timer = setTimeout(() => end(false), timeout);
    c.onconnect = () => end(true);
    c.connect();
  });
}

async function probeNtfy(timeout = 7000): Promise<boolean> {
  const ctl = new AbortController();
  const t = setTimeout(() => ctl.abort(), timeout);
  try {
    const r = await fetch("https://ntfy.sh/v1/health", { signal: ctl.signal, cache: "no-store" });
    return r.ok;
  } catch {
    return false;
  } finally {
    clearTimeout(t);
  }
}

export interface PreflightResult {
  checks: Check[];
  brokersOk: number;
  nat: NetReport["nat"] | "unknown";
  verdict: Verdict;
}

export function judge(checks: Check[], brokersOk: number, ntfyOk: boolean, nat: PreflightResult["nat"], turn: boolean): Verdict {
  const reachable = brokersOk > 0 || ntfyOk;
  if (!reachable)
    return {
      level: "bad",
      title: "这个网络连不上任何信令通道",
      text: "访客无法通过房间码找到你。请换一个网络(例如手机热点),或使用「离线邀请码」手动交换两段文字。",
    };
  const direct = nat === "cone" || nat === "none" || nat === "unknown";
  const siteBad = checks.find((c) => c.id === "site")?.state === "warn";
  if (brokersOk === 0)
    return {
      level: "limited",
      title: "只有 ntfy 可用,画面保底通道受限",
      text: "对方能找到你,但 MQTT 通道全部不通,无法使用保底画面。能否看到画面取决于 WebRTC 直连是否成功。建议换网络或配置 TURN。",
    };
  if (turn)
    return {
      level: "great",
      title: siteBad ? "网络很好,但请先部署到公开网址" : "对方一定能看到你的屏幕",
      text: "已配置 TURN 中继:即使直连失败,视频也会经中继送达。再加上保底画面,双重保障。" + (siteBad ? " 当前网址别人打不开,请先按向导部署到 GitHub Pages。" : ""),
    };
  if (direct)
    return {
      level: "good",
      title: siteBad ? "网络条件良好,但请先部署到公开网址" : "大概率可以高清直连;失败时自动降级",
      text: "你的网络允许 WebRTC 直连。若对方网络更严格导致直连失败,约 9 秒后对方会自动切换到「保底画面」(低帧率,但一定能看到)。" + (siteBad ? " 当前网址别人打不开,请先按向导部署到 GitHub Pages。" : ""),
    };
  return {
    level: "limited",
    title: "直连很可能失败,将使用保底画面",
    text: "检测到严格 NAT 或 UDP 被屏蔽。对方仍可通过加密通道看到你的屏幕(约 1 帧/秒的低帧率画面)。要获得流畅高清,请在「设置 → TURN」添加中继服务器。" + (siteBad ? " 另外,当前网址别人打不开,请先部署。" : ""),
  };
}

/** Run every check; `onUpdate` receives the whole list after each step. */
export async function runPreflight(onUpdate: (c: Check[], v: Verdict | null) => void): Promise<PreflightResult> {
  const checks = initialChecks();
  const set = (id: Check["id"], state: CheckState, detail: string) => {
    const c = checks.find((x) => x.id === id)!;
    c.state = state;
    c.detail = detail;
    onUpdate(checks.map((x) => ({ ...x })), null);
  };
  checks.forEach((c) => (c.state = "run"));
  onUpdate(checks.map((x) => ({ ...x })), null);

  // 1. browser capability
  {
    const rtc = typeof RTCPeerConnection !== "undefined";
    const disp = !!navigator.mediaDevices?.getDisplayMedia;
    const sec = window.isSecureContext;
    const mobile = /Android|iPhone|iPad|iPod/i.test(navigator.userAgent);
    if (!rtc) set("secure", "fail", "此浏览器不支持 WebRTC,无法共享/观看画面。请换最新版 Chrome / Edge / Firefox。");
    else if (!sec) set("secure", "warn", "不是 https 页面:无法共享屏幕(只能观看/编辑)。部署到 GitHub Pages 后会自动是 https。");
    else if (!disp || mobile) set("secure", "warn", "此设备不能共享屏幕(手机浏览器通常不支持),但可以观看和编辑。共享请用电脑上的 Chrome / Edge。");
    else set("secure", "ok", "WebRTC、安全上下文、屏幕捕获(getDisplayMedia)均可用。");
  }

  // 2. public address
  {
    const r = reachability();
    const custom = getSettings().publicUrl.trim();
    if (r === "public") set("site", "ok", `别人可以打开:${siteBase()}`);
    else if (custom) set("site", "ok", `当前页面是 ${r === "preview" ? "预览" : r === "file" ? "本地文件" : "本机"} 地址,但邀请链接会使用你填写的公开网址:${siteBase()}`);
    else set("site", "warn", r === "preview" ? "这是预览地址,别人打不开。请先部署到 GitHub Pages(见下方步骤)。" : r === "file" ? "你打开的是本地文件,别人打不开。请先部署。" : "这是本机/局域网地址,外网的人打不开。请先部署。");
  }

  // 3-5 run concurrently
  let brokersOk = 0;
  let ntfyOk = false;
  let net: NetReport | null = null;
  const names = BROKERS.map((u) => new URL(u.replace(/^wss?:/, "https:")).host);
  await Promise.all([
    Promise.all(BROKERS.map((u) => probeBroker(u))).then((res) => {
      brokersOk = res.filter((r) => r.ok).length;
      const list = res.map((r, i) => `${r.ok ? "✓" : "✗"} ${names[i]}${r.ok ? ` ${r.ms}ms` : ""}`).join("  ·  ");
      set("brokers", brokersOk >= 2 ? "ok" : brokersOk === 1 ? "warn" : "fail", `${brokersOk}/${BROKERS.length} 可用。 ${list}`);
    }),
    probeNtfy().then((ok) => {
      ntfyOk = ok;
      set("ntfy", ok ? "ok" : "warn", ok ? "ntfy.sh 可达(很多受限网络里只有 443 端口通)。" : "ntfy.sh 不可达,不影响使用(MQTT 可用即可)。");
    }),
    probeNetwork().then(
      (r) => {
        net = r;
        const st = r.nat === "blocked" ? "fail" : r.nat === "symmetric" ? "warn" : "ok";
        set("net", st, r.summary);
      },
      () => set("net", "fail", "无法进行 WebRTC 探测。"),
    ),
  ]);

  // 6. TURN
  const turn = hasBuiltinTurn() || userTurn().some((t) => t.urls.length);
  set("turn", turn ? "ok" : "warn", turn ? "已配置 TURN:直连失败时视频经中继送达。" : "未配置 TURN。没关系:直连失败时会自动使用「保底画面」。想要高清稳定可在设置里添加。");

  const nat = (net as NetReport | null)?.nat ?? "unknown";
  const verdict = judge(checks, brokersOk, ntfyOk, nat, turn);
  onUpdate(checks.map((x) => ({ ...x })), verdict);
  return { checks, brokersOk, nat, verdict };
}
