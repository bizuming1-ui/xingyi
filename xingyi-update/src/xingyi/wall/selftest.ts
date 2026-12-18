/**
 * Browser simulator / self test.  It runs the REAL code path of the product with virtual slave PCs:
 *
 *   virtual slave  =  WallSlave.start({source:"sim"})   (creates a room, issues a password, shares a canvas desktop)
 *   master         =  the real WallHub.add(password)    (joins that room exactly like a master on another PC)
 *
 * and waits until the master really decodes moving video from every virtual slave.
 * `net: true` switches off the same-browser shortcut so the pictures must travel the internet path
 * (public rendezvous brokers + WebRTC / fallback picture) - the same path two PCs use.
 */
import { newCode, parseCode } from "./wallcode";
import { wallOpts, WallSlave, type WallHub } from "./wall";

export type Kind = "ok" | "err" | "dim" | "out";
type Print = (t: string, k?: Kind) => void;

declare global {
  interface Window {
    __wallSelfTest?: { done: boolean; ok: boolean; lines: string[] };
  }
}

const sleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

/** true once `stream` decodes real, advancing video */
async function playsVideo(stream: MediaStream, ms: number): Promise<boolean> {
  const v = document.createElement("video");
  v.muted = true;
  v.playsInline = true;
  v.srcObject = stream;
  v.style.cssText = "position:fixed;left:-9999px;width:2px;height:2px";
  document.body.appendChild(v);
  try {
    void v.play().catch(() => undefined);
    const t0 = Date.now();
    while (Date.now() - t0 < ms) {
      if (v.videoWidth > 0 && v.currentTime > 0.4) return true;
      await sleep(250);
    }
    return false;
  } finally {
    v.remove();
    v.srcObject = null;
  }
}

export async function runSelfTest(hub: WallHub, print: Print, o: { n?: number; net?: boolean } = {}): Promise<boolean> {
  const n = Math.max(1, Math.min(8, o.n ?? 2));
  const rec: string[] = [];
  const say: Print = (t, k = "out") => {
    rec.push((k === "ok" ? "PASS " : k === "err" ? "FAIL " : "     ") + t);
    window.__wallSelfTest = { done: false, ok: true, lines: rec };
    print(t, k);
  };
  let ok = true;
  const check = (cond: boolean, what: string, hint = "") => {
    if (!cond) ok = false;
    say(what + (!cond && hint ? ` —— ${hint}` : ""), cond ? "ok" : "err");
    return cond;
  };

  say(`开始自检(${n} 台虚拟从机${o.net ? ",仅走互联网通道" : ""})…`, "dim");

  /* ---- 1. browser capabilities ---- */
  check(typeof crypto !== "undefined" && !!crypto.subtle, "WebCrypto 可用(加密通道需要 https 或 localhost)", "用 http 打开的页面里加密会退化为明文");
  check(typeof RTCPeerConnection !== "undefined", "WebRTC 可用");
  check(!!navigator.mediaDevices && typeof navigator.mediaDevices.getDisplayMedia === "function", "屏幕捕获 getDisplayMedia 可用(从机真实共享需要)", "手机浏览器通常不支持共享屏幕");
  check(typeof BroadcastChannel !== "undefined", "BroadcastChannel 可用(同一浏览器内的快速通道)");
  check(typeof HTMLCanvasElement.prototype.captureStream === "function", "canvas.captureStream 可用(虚拟桌面需要)");

  /* ---- 2. password format ---- */
  const c = newCode();
  const p = parseCode(c);
  check(p.ok && p.code === c, `密码生成与解析一致:${c}`);
  const swapped = c.slice(0, 3) + c[4] + c[3] + c.slice(5);
  check(c[3] === c[4] || !parseCode(swapped).ok, "相邻字符抄反会被校验发现");
  const bad = c.slice(0, 5) + (c[5] === "2" ? "3" : "2") + c.slice(6);
  check(!parseCode(bad).ok, "单个字符抄错会被校验发现");
  check(parseCode(c.toLowerCase().replace(/-/g, " ")).ok, "小写 / 空格 / 无横线的写法也能识别");

  /* ---- 3. end-to-end ---- */
  const prevLocal = wallOpts.local;
  if (o.net) wallOpts.local = false;
  const slaves: WallSlave[] = [];
  const entries: string[] = [];
  try {
    const t0 = Date.now();
    for (let i = 0; i < n; i++) {
      const s = new WallSlave();
      const code = s.start({ source: "sim", name: `虚拟从机 ${String.fromCharCode(65 + i)}`, hue: (i * 67 + 200) % 360 });
      slaves.push(s);
      const r = hub.add(code, "sim");
      if (!r.ok) {
        check(false, `主机接受密码 ${code}`, r.reason);
        continue;
      }
      entries.push(r.entry.id);
    }
    say(`已启动 ${slaves.length} 台虚拟从机,主机正在用它们的密码连接…`, "dim");

    const limit = o.net ? 75000 : 25000;
    const done = new Set<string>();
    while (Date.now() - t0 < limit && done.size < entries.length) {
      for (const id of entries) {
        if (done.has(id)) continue;
        const e = hub.list.find((x) => x.id === id);
        const st = e?.session?.client.state;
        const fr = e?.session ? e.session.client.frames.get() : {};
        const rs = st?.remote[0];
        if (rs && (await playsVideo(rs.stream, 4000))) {
          done.add(id);
          say(`${e?.code}  收到实时画面(${Math.round((Date.now() - t0) / 100) / 10}s,通道:${st?.transport === "local" ? "同浏览器" : "互联网"} / ${st?.lane ?? "-"},WebRTC 视频)`, "ok");
        } else if (Object.keys(fr).length) {
          done.add(id);
          say(`${e?.code}  收到实时画面(${Math.round((Date.now() - t0) / 100) / 10}s,保底画面)`, "ok");
        }
      }
      await sleep(300);
    }
    for (const id of entries) {
      if (!done.has(id)) {
        const e = hub.list.find((x) => x.id === id);
        check(false, `${e?.code} 在 ${Math.round(limit / 1000)} 秒内没有收到画面(状态:${e?.phase},${e?.note || "-"})`, o.net ? "检查网络能否访问公共 MQTT 代理(broker.emqx.io 等),或在设置里加 TURN" : "");
      }
    }
    check(entries.length === n && done.size === n, `主机屏幕墙同时显示 ${done.size}/${n} 台从机`);

    /* ---- 4. a vanished slave is noticed and the wall keeps working ---- */
    if (entries.length >= 2 && done.size === n) {
      slaves[0].stop();
      let seen = false;
      for (let i = 0; i < 40 && !seen; i++) {
        await sleep(250);
        seen = hub.list.find((x) => x.id === entries[0])?.phase !== "online";
      }
      check(seen, "一台从机退出后,墙上对应窗口变为“等待重连”");
      const other = hub.list.find((x) => x.id === entries[1]);
      check(other?.phase === "online", "其余从机不受影响");
    }
  } finally {
    wallOpts.local = prevLocal;
    slaves.forEach((s) => s.stop());
    entries.forEach((id) => hub.remove(id));
  }

  say(ok ? "全部通过 ALL PASS" : "有失败项,见上方 FAIL 行", ok ? "ok" : "err");
  window.__wallSelfTest = { done: true, ok, lines: rec };
  return ok;
}
