import { useEffect, useState } from "react";
import { Lobby, type LobbyInit } from "./components/Lobby";
import { RoomView } from "./components/RoomView";
import type { Session } from "./lib/session";

/** #/r/<room>?t=relay|local&pw=1  → join link      #/j/<offer code> → offline invite link */
function parseHash(): LobbyInit {
  const h = location.hash.replace(/^#/, "");
  const j = h.match(/^\/j\/(SGO[01]O\.[A-Za-z0-9_-]+)/);
  if (j) return { offer: j[1] };
  const m = h.match(/^\/r\/([^?]+)(?:\?(.*))?$/);
  if (m) {
    const q = new URLSearchParams(m[2] ?? "");
    return { join: { id: decodeURIComponent(m[1]), t: q.get("t") === "local" ? "local" : "relay", pw: q.get("pw") === "1" } };
  }
  return {};
}

export default function App() {
  const [session, setSession] = useState<Session | null>(null);
  const [init] = useState<LobbyInit>(parseHash);

  useEffect(() => {
    document.title = session ? `${session.roomId} · Screego Simulator` : "Screego Simulator — screen sharing & collaborative coding";
  }, [session]);

  const enter = (s: Session) => {
    if (s.roomId) history.replaceState(null, "", `#/r/${encodeURIComponent(s.roomId)}?t=${s.role === "owner" && !s.transports.relay ? "local" : "relay"}`);
    setSession(s);
  };

  const leave = () => {
    history.replaceState(null, "", location.pathname + location.search);
    setSession(null);
  };

  return (
    <div className="h-dvh w-full bg-slate-950 overflow-hidden">
      {session ? (
        <RoomView key={session.roomId + session.role} session={session} onLeave={leave} />
      ) : (
        <div className="h-full overflow-y-auto">
          <Lobby init={init} onSession={enter} />
        </div>
      )}
    </div>
  );
}
