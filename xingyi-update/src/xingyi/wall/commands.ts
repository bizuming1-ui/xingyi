/**
 * The web console: commands you type INTO THE WEBSITE (no PowerShell window needed).
 *
 *   slave PC   /share              → prints the pairing password and starts sharing this screen
 *   master PC  paste the password  → its screen appears on the wall (several passwords at once are fine)
 *
 * The console is not an operating-system shell: a web page cannot (and must not) run programs
 * on your PC. It runs the site's own commands, and - only when the page is linked to the local
 * CU agent - can forward a line to it with /cu (see cu.ts).
 */
import { siteBase } from "../lib/session";
import { cuLinked, cuListen, cuSend } from "./cu";
import { runSelfTest, type Kind } from "./selftest";
import { MAX_SLAVES, WallSlave, type WallHub } from "./wall";
import { extractCodes } from "./wallcode";

export type Role = "master" | "slave" | "sim";

export interface CmdEnv {
  hub: WallHub;
  slave: WallSlave;
  print(t: string, k?: Kind): void;
  setRole(r: Role): void;
  clear(): void;
}

export const HELP = `命令(带不带 / 都行):
  【从机电脑】
  /share [名字]      生成配对密码并开始共享本机屏幕(浏览器会弹窗让你选屏幕)
  /code              再显示一次当前密码          /new   换一个新密码并重新共享
  /stop              停止共享并作废密码          /kick  踢掉当前所有观看者
  【主机电脑】
  粘贴密码           直接粘贴 XY-XXXX-XXXX-XXXX-XXXX 即可上墙(一次可粘贴多个)
  /add <密码…>       同上          /list   查看墙上所有从机
  /remove <序号|密码|all>          /focus <序号>  放大某台    /grid  恢复平铺
  【模拟器 / 自检】
  /sim [n]           启动 n 台虚拟从机(默认 3)并接入墙    /sim stop  关闭它们
  /test [net] [n]    自动测试整条流程;net = 只走互联网通道
  【其它】
  /cu <内容>         把一行发给本机的 CU(仅当本页由 CU 启动器打开);例:/cu /cluster join <码> <IP>
  /clear  清屏       /help  帮助`;

/* ---------- virtual fleet (simulator) ---------- */
const fleet: WallSlave[] = [];
export const fleetSize = () => fleet.length;

function startFleet(hub: WallHub, n: number, print: CmdEnv["print"]) {
  for (let i = 0; i < n; i++) {
    if (hub.list.length >= MAX_SLAVES) {
      print(`屏幕墙已满(最多 ${MAX_SLAVES} 台)`, "err");
      break;
    }
    const s = new WallSlave();
    const idx = fleet.length;
    const code = s.start({ source: "sim", name: `虚拟从机 ${idx < 26 ? String.fromCharCode(65 + idx) : idx + 1}`, hue: (idx * 67 + 200) % 360 });
    fleet.push(s);
    const r = hub.add(code, "sim");
    print(r.ok ? `虚拟从机 ${idx + 1}:${code}  → 已接入墙` : `虚拟从机 ${idx + 1}:${code}  ${r.reason}`, r.ok ? "ok" : "err");
  }
}

export function stopFleet(hub: WallHub): number {
  const n = fleet.length;
  fleet.splice(0).forEach((s) => s.stop());
  hub.clear("sim");
  return n;
}

/* ---------- CU pass-through ---------- */
let stopTap: (() => void) | null = null;

async function toCu(text: string, env: CmdEnv) {
  if (!cuLinked()) {
    env.print("这个页面没有链接到本机 CU。要用 /cu,请用 CU 启动器打开本页(地址里带 #cu=端口.令牌),或在房间里的 Agent 面板链接一次。", "err");
    return;
  }
  stopTap ??= cuListen((t) => env.print("[CU] " + t, "dim"));
  const err = await cuSend(text);
  env.print(err ? err : `已发给本机 CU:${text}`, err ? "err" : "ok");
}

/* ---------- parser ---------- */
const ALIAS: Record<string, string> = {
  share: "share", 共享: "share", 分享: "share", pair: "share", 配对: "share", run: "share",
  stop: "stop", 停止: "stop",
  new: "new", 新密码: "new",
  code: "code", 密码: "code",
  kick: "kick", 踢人: "kick",
  add: "add", join: "add", 添加: "add", 连接: "add",
  remove: "remove", rm: "remove", del: "remove", 删除: "remove",
  list: "list", ls: "list", 列表: "list",
  focus: "focus", 放大: "focus",
  grid: "grid", 平铺: "grid",
  sim: "sim", 模拟: "sim",
  test: "test", 自检: "test",
  clear: "clear", cls: "clear", 清屏: "clear",
  help: "help", "?": "help", 帮助: "help",
  cu: "cu",
  cluster: "cluster",
};

function addCodes(text: string, env: CmdEnv): boolean {
  const f = extractCodes(text);
  f.bad.forEach((b) => env.print("✘ " + b, "err"));
  if (!f.codes.length) return f.bad.length > 0;
  env.setRole("master");
  for (const c of f.codes) {
    const r = env.hub.add(c);
    if (!r.ok) env.print(`✘ ${c}  ${r.reason}`, "err");
    else if (r.dup) env.print(`ℹ ${c}  已经在墙上了`, "dim");
    else env.print(`✔ ${c}  已添加,正在连接从机…(从机页面必须保持打开并已在共享)`, "ok");
  }
  return true;
}

/** Runs one console line. NOTE: the "/share" branch must stay free of `await` before slave.start():
 *  the browser only opens the screen picker inside the user's click / Enter gesture. */
export async function runCommand(raw: string, env: CmdEnv): Promise<void> {
  const line = raw.trim();
  if (!line) return;
  env.print("› " + line, "dim");

  const m = line.replace(/^[/!]/, "").match(/^(\S+)\s*([\s\S]*)$/);
  const head = (m?.[1] ?? "").toLowerCase();
  const args = (m?.[2] ?? "").trim();
  const cmd = ALIAS[head];

  if (!cmd) {
    if (addCodes(line, env)) return;
    env.print(`不认识的命令「${head}」。输入 /help 查看全部命令;要连接从机,直接粘贴它的密码。`, "err");
    return;
  }

  switch (cmd) {
    case "share": {
      const sim = /(^|\s)--sim(\s|$)/.test(args);
      const fresh = /(^|\s)--new(\s|$)/.test(args);
      const name = args.replace(/(^|\s)--(sim|new)(?=\s|$)/g, " ").trim();
      env.setRole("slave");
      const code = env.slave.start({ source: sim ? "sim" : "screen", name: name || undefined, fresh });
      env.print(`✔ 配对密码:${code}`, "ok");
      env.print(`  ① ${sim ? "(模拟画面,无需选择)" : "在浏览器弹出的窗口里选择要共享的屏幕"}`, "out");
      env.print("  ② 在主机电脑的屏幕共享网站里粘贴这个密码,从机屏幕就会显示在主机上", "out");
      env.print(`  快捷链接:${siteBase()}#/wall?add=${code}`, "dim");
      return;
    }
    case "stop":
      env.slave.stop();
      env.print("已停止共享,密码作废。", "ok");
      return;
    case "new": {
      env.setRole("slave");
      const code = env.slave.start({ source: "screen", fresh: true });
      env.print(`✔ 新配对密码:${code}(旧密码已作废)`, "ok");
      return;
    }
    case "code": {
      const s = env.slave.state.get();
      env.print(s.code ? `当前配对密码:${s.code}   观看者:${s.viewers.length}` : "还没有密码,运行 /share 生成。", s.code ? "ok" : "err");
      return;
    }
    case "kick": {
      const n = env.slave.kickAll();
      env.print(n ? `已踢掉 ${n} 位观看者(密码仍然有效,/new 可换新密码)` : "当前没有观看者。", n ? "ok" : "dim");
      return;
    }
    case "add":
      if (!addCodes(args, env)) env.print("没有识别到密码。格式:XY-XXXX-XXXX-XXXX-XXXX", "err");
      return;
    case "list": {
      const l = env.hub.list;
      if (!l.length) env.print("墙上还没有从机。粘贴从机的密码即可。", "dim");
      l.forEach((e, i) => {
        const users = e.session?.client.state.room?.users ?? [];
        const sh = users.find((u) => u.streaming && !u.you);
        env.print(`${i + 1}. ${e.code}  ${e.phase === "online" ? (sh ? `在线 · ${sh.name} 正在共享` : "在线 · 从机尚未开始共享") : e.note}`, e.phase === "online" ? "ok" : "out");
      });
      return;
    }
    case "remove": {
      const l = env.hub.list;
      if (args === "all" || args === "全部") {
        env.hub.clear("user");
        env.hub.clear("sim");
        env.print("已清空屏幕墙。", "ok");
        return;
      }
      const n = Number(args);
      const f = extractCodes(args).codes[0];
      const e = Number.isInteger(n) && n >= 1 ? l[n - 1] : f ? l.find((x) => x.code === f) : undefined;
      if (!e) env.print("用法:/remove <序号|密码|all>(序号见 /list)", "err");
      else {
        env.hub.remove(e.id);
        env.print(`已移除 ${e.code}`, "ok");
      }
      return;
    }
    case "focus": {
      const e = env.hub.list[Number(args) - 1];
      if (!e) env.print("用法:/focus <序号>", "err");
      else env.hub.focus.set(e.id);
      return;
    }
    case "grid":
      env.hub.focus.set(null);
      return;
    case "sim": {
      env.setRole("master");
      if (/^(stop|off|关闭)$/i.test(args)) {
        env.print(`已关闭 ${stopFleet(env.hub)} 台虚拟从机。`, "ok");
        return;
      }
      const n = Math.max(1, Math.min(8, Number(args) || 3));
      startFleet(env.hub, n, env.print);
      return;
    }
    case "test": {
      env.setRole("sim");
      const net = /\bnet\b/i.test(args);
      const n = Number(args.replace(/\D/g, "")) || 2;
      await runSelfTest(env.hub, env.print, { net, n });
      return;
    }
    case "clear":
      env.clear();
      return;
    case "help":
      env.print(HELP, "out");
      return;
    case "cu":
      await toCu(args, env);
      return;
    case "cluster":
      await toCu("/cluster " + args, env);
      return;
  }
}
