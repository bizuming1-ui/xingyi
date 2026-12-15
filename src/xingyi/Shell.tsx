import { useEffect, useRef, useState } from "react";
import { Lobby, type LobbyInit } from "./components/Lobby";
import { RoomView } from "./components/RoomView";
import { deck } from "./lib/deck";
import type { Session } from "./lib/session";
import { useStore } from "./lib/store";

const TITLE = "Xingyi 星驿 — screen sharing & collaborative coding";

/** #/r/<room>?t=relay|local&pw=1  → join link      #/j/<offer code> → offline invite link */
function parseHash(): LobbyInit {
  const h = location.hash.replace(/^#/, "");
  const j = h.match(/^\/j\/(SGO[01]O\.[A-Za-z0-9_-]+)/);
  if (j) return { offer: j[1] };
  const m = h.match(/^\/r\/([^?]+)(?:\?(.*))?$/);
  if (m) {
    let id = m[1];
    try {
      id = decodeURIComponent(id);
    } catch {
      /* keep the raw text: a hand-typed link must not crash the page */
    }
    const q = new URLSearchParams(m[2] ?? "");
    return { join: { id, t: q.get("t") === "local" ? "local" : "relay", pw: q.get("pw") === "1" } };
  }
  return {};
}

export default function App() {
  const [session, setSession] = useState<Session | null>(null);
  const [init, setInit] = useState<LobbyInit>(parseHash);
  const [epoch, setEpoch] = useState(0);
  const inRoom = useRef(false);
  inRoom.current = !!session;

  // "[Deck] " marks the window for the PowerShell agent (it minimises exactly this window while it works)
  const linked = !!useStore(deck);
  useEffect(() => {
    document.title = (linked ? "[Deck] " : "") + (session ? `${session.roomId} · Xingyi 星驿` : TITLE);
  }, [session, linked]);

  // a new invite link pasted into this very tab only changes the hash: pick it up without a reload
  useEffect(() => {
    const onHash = () => {
      if (inRoom.current) return;
      setInit(parseHash());
      setEpoch((e) => e + 1);
    };
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, []);

  const enter = (s: Session) => {
    if (s.roomId) history.replaceState(null, "", `#/r/${encodeURIComponent(s.roomId)}?t=${s.role === "owner" && !s.transports.relay ? "local" : "relay"}`);
    setSession(s);
  };

  const leave = () => {
    history.replaceState(null, "", location.pathname + location.search);
    setInit({});
    setEpoch((e) => e + 1);
    setSession(null);
  };

  return (
    <div className="h-dvh w-full bg-slate-950 overflow-hidden">
      {session ? (
        <RoomView key={session.roomId + session.role} session={session} onLeave={leave} />
      ) : (
        <div className="h-full overflow-y-auto">
          <Lobby key={epoch} init={init} onSession={enter} />
        </div>
      )}
    </div>
  );
}
