/**
 * Optional pass-through to the computer-use agent (CU, PowerShell 7) on THIS PC.
 *
 * Only active when this page was opened by the CU launcher (the loopback bridge address is in
 * `deck`, exactly as the room's agent chat uses it). Nothing here changes the PowerShell side:
 * it uses the existing, token-protected `/cu/cmd` and `/cu/events` endpoints, and the command goes
 * in as `from: "host"` - the same as typing it into the agent chat of your own page.
 *
 * That makes   /cu /cluster join <code> <master IP>   work from the web console of a slave PC.
 */
import { deck } from "../lib/deck";

const url = (path: string, q = "") => {
  const d = deck.get();
  return d ? `${d.base}${path}?t=${encodeURIComponent(d.token)}${q}` : "";
};

export const cuLinked = () => !!deck.get();

/** returns an error text, or null when the agent accepted the line */
export async function cuSend(text: string): Promise<string | null> {
  const u = url("/cu/cmd");
  if (!u) return "这个页面没有链接到本机的 CU(用 CU 启动器打开的页面才有)。";
  try {
    const r = await fetch(u, { method: "POST", headers: { "Content-Type": "text/plain;charset=UTF-8" }, body: JSON.stringify({ text, from: "host", name: "wall" }) });
    const j = (await r.json().catch(() => ({}))) as { ok?: boolean; error?: string };
    if (!r.ok || !j.ok) return j.error ?? `CU 拒绝了这条命令(HTTP ${r.status})`;
    return null;
  } catch (e) {
    return "连不上本机 CU:" + (e as Error).message;
  }
}

interface Ev {
  id: number;
  ts: number;
  k: string;
  t?: string;
}

/** print what the agent says (only lines produced after this call). Returns a stop function. */
export function cuListen(print: (t: string) => void): () => void {
  const u = url("/cu/events", "&since=0");
  if (!u) return () => undefined;
  const from = Date.now() - 1500;
  let es: EventSource | null = null;
  try {
    es = new EventSource(u);
  } catch {
    return () => undefined;
  }
  es.onmessage = (m) => {
    try {
      const ev = JSON.parse(m.data) as Ev;
      if (ev.ts < from) return;
      if ((ev.k === "say" || ev.k === "sys") && ev.t) print(ev.t);
    } catch {
      /* ignore a malformed frame */
    }
  };
  return () => es?.close();
}
