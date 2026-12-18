import { Activity, ArrowDownLeft, ArrowUpRight, Cpu, Server } from "lucide-react";
import { useEffect, useMemo, useState } from "react";
import type { LogEntry } from "../lib/protocol";
import type { Session } from "../lib/session";
import { Store, useStore } from "../lib/store";
import { connectionPath } from "../lib/stats";
import { cn } from "../utils/cn";
import { Modal, Toggle } from "./ui";

const empty = new Store<LogEntry[]>([]);

const MAPPING: [string, string][] = [
  ["Go server (ws/rooms.go, room.go)", "SimServer — runs in the owner's tab"],
  ["WebSocket /stream", "Pipe: BroadcastChannel · WebRTC data channel (relay / manual)"],
  ["create / join / name", "same events; join carries optional room password"],
  ["share → hostsession + clientsession", "identical: one P2P session per (sharer, viewer) pair"],
  ["hostoffer / clientanswer / hostice / clientice", "relayed verbatim by SimServer, ICE queued until remote SDP is set"],
  ["endshare / stopshare", "identical, also fired on disconnects"],
  ["Connection modes local / stun / turn", "ICE server list per room mode (Settings → Network)"],
  ["Embedded TURN server", "bring-your-own TURN (browser cannot host one)"],
  ["—", "extensions: op/ack/resync (OT), fs, chat, cursor, run, perm, kick"],
];

export function Inspector({ session, onClose }: { session: Session; onClose: () => void }) {
  const [tab, setTab] = useState<"events" | "sessions" | "server" | "map">("events");
  const st = useStore(session.client.store);
  const clientLog = useStore(session.client.logs);
  const serverLog = useStore(session.server?.logs ?? empty);
  const [hideNoise, setHideNoise] = useState(true);
  const [snap, setSnap] = useState<ReturnType<NonNullable<Session["server"]>["snapshot"]> | null>(null);

  useEffect(() => {
    if (tab !== "server" || !session.server) return;
    const f = () => setSnap(session.server!.snapshot());
    f();
    const t = setInterval(f, 1000);
    return () => clearInterval(t);
  }, [tab, session.server]);

  const merged = useMemo(() => {
    const noise = new Set(["op", "ack", "cursor", "chat", "run"]);
    return [...clientLog, ...serverLog]
      .filter((e) => !(hideNoise && noise.has(e.type)))
      .sort((a, b) => a.ts - b.ts || a.id - b.id)
      .slice(-250);
  }, [clientLog, serverLog, hideNoise]);

  const tabs = [
    ["events", "Signalling events"],
    ["sessions", `WebRTC sessions (${st.sessions.length})`],
    ...(session.server ? [["server", "Server state"]] : []),
    ["map", "Screego ↔ Simulator"],
  ] as const;

  return (
    <Modal
      onClose={onClose}
      wide
      title={
        <>
          <Activity size={16} className="text-violet-400" /> Inspector
        </>
      }
    >
      <div className="flex flex-wrap gap-1 mb-4 p-1 rounded-lg bg-slate-950 w-fit">
        {tabs.map(([id, label]) => (
          <button key={id} onClick={() => setTab(id as typeof tab)} className={cn("px-3 h-8 rounded-md text-sm", tab === id ? "bg-slate-800 text-white" : "text-slate-400 hover:text-slate-200")}>
            {label}
          </button>
        ))}
      </div>

      {tab === "events" && (
        <>
          <div className="mb-3">
            <Toggle checked={hideNoise} onChange={setHideNoise} label="Hide high-frequency events (op, ack, cursor, chat, run)" />
          </div>
          <div className="rounded-lg bg-slate-950 border border-slate-800 max-h-[52vh] overflow-auto font-mono text-[11.5px]">
            {merged.length === 0 && <div className="p-3 text-slate-600">No events yet.</div>}
            {merged.map((e) => (
              <div key={`${e.dir}${e.id}`} className="flex gap-2 px-2.5 py-1 border-b border-slate-900 hover:bg-slate-900/60">
                <span className="text-slate-600 shrink-0">{new Date(e.ts).toLocaleTimeString([], { hour12: false })}</span>
                <span className="shrink-0 w-4 mt-0.5">
                  {e.dir === "in" ? <ArrowDownLeft size={12} className="text-sky-400" /> : e.dir === "out" ? <ArrowUpRight size={12} className="text-amber-400" /> : e.dir === "srv" ? <Server size={12} className="text-fuchsia-400" /> : <Cpu size={12} className="text-slate-500" />}
                </span>
                <span className={cn("shrink-0 w-28 truncate", e.dir === "srv" ? "text-fuchsia-300" : e.dir === "in" ? "text-sky-300" : e.dir === "out" ? "text-amber-300" : "text-slate-400")}>{e.type}</span>
                <span className="text-slate-400 break-all">{e.info}</span>
              </div>
            ))}
          </div>
        </>
      )}

      {tab === "sessions" && (
        <div className="space-y-2">
          {st.sessions.length === 0 && <p className="text-sm text-slate-500">No active WebRTC sessions. They appear when someone shares their screen.</p>}
          {st.sessions.map((s) => {
            const peer = st.room?.users.find((u) => u.id === s.peer)?.name ?? s.peer;
            return (
              <div key={s.sid} className="rounded-lg border border-slate-800 bg-slate-950 p-3 text-xs">
                <div className="flex flex-wrap items-center gap-2 text-sm">
                  <span className="font-mono text-slate-500">{s.sid}</span>
                  <span className="text-slate-200">{s.role === "host" ? `you → ${peer}` : `${peer} → you`}</span>
                  <span className={cn("px-1.5 rounded", s.conn === "connected" ? "bg-emerald-500/15 text-emerald-300" : s.conn === "failed" ? "bg-rose-500/15 text-rose-300" : "bg-amber-500/15 text-amber-300")}>{s.conn}</span>
                  <span className="text-slate-500">ice: {s.ice}</span>
                  {connectionPath(s.stats) && <span className="text-violet-300">{connectionPath(s.stats)}</span>}
                </div>
                {s.stats && (
                  <div className="mt-2 grid grid-cols-2 sm:grid-cols-4 gap-x-4 gap-y-1 text-slate-400">
                    <span>res: <b className="text-slate-200">{s.stats.width ? `${s.stats.width}×${s.stats.height}` : "—"}</b></span>
                    <span>fps: <b className="text-slate-200">{s.stats.fps}</b></span>
                    <span>bitrate: <b className="text-slate-200">{s.stats.bitrateKbps} kbit/s</b></span>
                    <span>codec: <b className="text-slate-200">{s.stats.codec || "—"}</b></span>
                    <span>rtt: <b className="text-slate-200">{s.stats.rttMs} ms</b></span>
                    <span>jitter: <b className="text-slate-200">{s.stats.jitterMs} ms</b></span>
                    <span>loss: <b className="text-slate-200">{s.stats.lossPct}%</b></span>
                    <span>path: <b className="text-slate-200">{s.stats.localType}↔{s.stats.remoteType} {s.stats.protocol}</b></span>
                    {s.stats.limit && <span className="text-amber-300">limited: {s.stats.limit}</span>}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}

      {tab === "server" && snap && (
        <pre className="rounded-lg bg-slate-950 border border-slate-800 p-3 text-[11.5px] text-slate-300 max-h-[56vh] overflow-auto">{JSON.stringify(snap, null, 2)}</pre>
      )}

      {tab === "map" && (
        <div className="rounded-lg border border-slate-800 overflow-hidden text-sm">
          <div className="grid grid-cols-2 bg-slate-950 text-xs font-semibold text-slate-400">
            <div className="px-3 py-2">Screego (Go + React)</div>
            <div className="px-3 py-2">This simulator (browser only)</div>
          </div>
          {MAPPING.map(([a, b]) => (
            <div key={a + b} className="grid grid-cols-2 border-t border-slate-800">
              <div className="px-3 py-2 text-slate-300 font-mono text-xs">{a}</div>
              <div className="px-3 py-2 text-slate-400 text-xs">{b}</div>
            </div>
          ))}
        </div>
      )}
    </Modal>
  );
}
