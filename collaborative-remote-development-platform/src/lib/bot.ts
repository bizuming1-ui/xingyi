import { RoomClient } from "./client";
import { fromChanges } from "./ot";
import { createLoopbackPair } from "./pipe";
import type { SimServer } from "./server";
import { getSettings } from "./settings";

const LINES = [
  "// concurrent edit from a simulated collaborator",
  "int answer = 42;",
  "fn main() {}",
  "print('hello from bot')",
  "__global__ void k() {}",
  "const x: number = 1;",
];

/**
 * A headless collaborator living in this tab. It joins through the very same protocol as a
 * remote user, so it exercises OT convergence and the WebRTC sharing path end to end.
 */
export function spawnBot(server: SimServer, o: { name: string; edit: boolean; share: boolean }) {
  const [clientSide, serverSide] = createLoopbackPair();
  const client = new RoomClient(() => ({ ...getSettings(), name: o.name, framerate: 24 }));
  server.attach(serverSide);
  client.connect(clientSide, { id: server.cfg.id, password: server.cfg.password });

  const fileName = `bot_${o.name.toLowerCase().replace(/\W+/g, "_")}.txt`;
  let created = false;
  let shared = false;
  let n = 0;
  const timer = setInterval(() => {
    if (client.state.status !== "connected") return;
    if (o.share && !shared) {
      shared = true;
      client.startShare("sim").catch(() => undefined);
    }
    if (!o.edit) return;
    const f = client.state.files.find((x) => x.name === fileName);
    if (!f) {
      if (!created) {
        created = true;
        client.createFile(fileName, "# scratch file edited by " + o.name + "\n");
      }
      return;
    }
    const doc = client.docs.get(f.id);
    if (!doc) return;
    const len = doc.text.length;
    const pos = Math.floor(Math.random() * (len + 1));
    const del = len > 400 && Math.random() < 0.5 ? Math.min(len - pos, 20) : 0;
    const line = LINES[n++ % LINES.length] + "\n";
    doc.local(fromChanges(len, [{ from: pos, to: pos + del, insert: line }]));
    client.sendCursor(doc.id, pos + line.length, pos + line.length);
  }, 1800);

  return () => {
    clearInterval(timer);
    client.leave();
  };
}
