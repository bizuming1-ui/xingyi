import { newPairCode, parsePairCodes, wallLink } from "./pair";
import { SlaveLink } from "./slave";
import { wall } from "./wall";

export interface Check {
  ok: boolean | null;
  t: string;
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function until<T>(fn: () => T | undefined | false, ms: number, step = 150): Promise<T | undefined> {
  const end = Date.now() + ms;
  for (;;) {
    const v = fn();
    if (v) return v;
    if (Date.now() > end) return undefined;
    await sleep(step);
  }
}

/** does the stream really deliver moving pictures? (decoded in a hidden <video>) */
async function framesFlow(stream: MediaStream): Promise<string | null> {
  const v = document.createElement("video");
  v.muted = true;
  v.playsInline = true;
  v.srcObject = stream;
  v.style.cssText = "position:fixed;left:-9999px;width:16px;height:16px";
  document.body.appendChild(v);
  try {
    await v.play().catch(() => undefined);
    const ok = await until(() => v.videoWidth > 0 && v.currentTime > 0, 15000);
    if (!ok) return null;
    const t0 = v.currentTime;
    await sleep(900);
    return v.currentTime > t0 ? `${v.videoWidth}×${v.videoHeight}` : null;
  } finally {
    v.srcObject = null;
    v.remove();
  }
}

/**
 * End-to-end check of the whole pairing chain inside this one browser tab:
 * code → slave room → wall entry → WebRTC video → viewer count → clean shutdown.
 * Everything is the real production code path; only the transport (BroadcastChannel instead of
 * the internet) and the picture source (animated canvas instead of a real screen) differ.
 */
export async function runSelfTest(report: (c: Check) => void): Promise<boolean> {
  let pass = true;
  const step = (ok: boolean, t: string) => {
    if (!ok) pass = false;
    report({ ok, t });
    return ok;
  };

  // 1. pair code format
  const c = newPairCode("relay");
  const parsed = parsePairCodes(`请粘贴:${c.code.toLowerCase().replace(/-/g, " ")}。`)[0];
  step(/^XY(-[2-9A-HJKMNP-Z]{4}){4}$/.test(c.code) && parsed?.code === c.code, `配对码格式与容错解析:${c.code}`);
  const multi = parsePairCodes(`${wallLink("https://x.y/", newPairCode("relay").code)}\n${newPairCode("relay").code}\nXY-NOPE`);
  step(multi.length === 2, "从链接 / 多行文本里一次识别多个码");
  step(newPairCode("relay").code !== newPairCode("relay").code, "配对码随机不重复");

  // 2. browser capabilities
  step(typeof RTCPeerConnection !== "undefined" && typeof BroadcastChannel !== "undefined", "浏览器支持 WebRTC / BroadcastChannel");

  // 3. slave
  const link = new SlaveLink({ transport: "local", persist: false, name: "自检从机" });
  let code = "";
  try {
    code = await link.share("sim");
    step(/^XS-/.test(code) && link.state.get().phase === "live", `从机运行 share → 得到配对码 ${code}`);
  } catch (e) {
    step(false, `从机 share 失败:${(e as Error).message}`);
    return false;
  }

  // 4. host pastes the code
  const r = wall.addText(code, false);
  step(r.added.length === 1, "主机粘贴配对码 → 屏幕墙新增一台");
  const room = code.toLowerCase();
  const live = await until(() => wall.entries.get().find((e) => e.room === room && e.phase === "live"), 30000);
  step(!!live, live ? "主机已加入从机房间,识别到从机正在共享" : `主机没有进入直播状态(${wall.entries.get().find((e) => e.room === room)?.note ?? "无记录"})`);

  // 5. real video
  if (live?.session) {
    const stream = await until(() => live.session!.client.state.remote[0]?.stream, 25000);
    if (stream) {
      const res = await framesFlow(stream);
      step(!!res, res ? `WebRTC 画面正在流动(${res})` : "收到了视频轨,但画面没有推进");
    } else {
      const fb = await until(() => Object.keys(live.session!.client.frames.get()).length > 0, 10000);
      step(!!fb, fb ? "WebRTC 视频未建立,保底画面通道正常" : "既没有 WebRTC 视频也没有保底画面");
    }
  }

  // 6. the slave sees its viewer
  const seen = await until(() => link.state.get().viewers.length >= 1, 8000);
  step(!!seen, seen ? `从机看到了主机:${link.state.get().viewers.join("、")}` : "从机没有看到观看者");

  // 7. shutdown
  wall.remove(room);
  link.stop();
  step(link.state.get().phase === "idle" && !wall.has(room), "清理:屏幕墙移除、从机房间关闭");
  return pass;
}
