import { Bot, Crown, Eraser, MonitorUp, Send, Terminal, UserX, Users, MessageSquare, Check, X as XIcon, Loader2, Radio } from "lucide-react";
import { useEffect, useMemo, useRef, useState } from "react";
import type { RoomClient } from "../lib/client";
import { spawnBot } from "../lib/bot";
import type { RunEntry } from "../lib/protocol";
import type { Session } from "../lib/session";
import { useStore } from "../lib/store";
import { cn } from "../utils/cn";
import { Badge, Button, inputCls, Toggle } from "./ui";

type Tab = "console" | "chat" | "people";

export function BottomPanel({ session, onClose }: { session: Session; onClose?: () => void }) {
  const client = session.client;
  const st = useStore(client.store);
  const [tab, setTab] = useState<Tab>("console");
  const [seenChat, setSeenChat] = useState(0);
  const [clearedAt, setClearedAt] = useState(0);
  const bots = useRef<{ name: string; stop: () => void }[]>([]);
  const [botCount, setBotCount] = useState(0);

  useEffect(() => {
    if (tab === "chat") setSeenChat(st.chat.length);
  }, [tab, st.chat.length]);
  useEffect(
    () => () => {
      bots.current.splice(0).forEach((b) => b.stop());
    },
    [],
  );

  const runs = st.runs.filter((r) => r.ts > clearedAt);
  const unread = Math.max(0, st.chat.length - seenChat);
  const runningCount = st.runs.filter((r) => r.status === "running").length;

  const addBot = (share: boolean) => {
    if (!session.server) return;
    const names = ["Ada", "Linus", "Grace", "Dennis", "Margaret", "Ken"];
    const name = `${names[bots.current.length % names.length]} (bot)`;
    bots.current.push({ name, stop: spawnBot(session.server, { name, edit: true, share }) });
    setBotCount(bots.current.length);
  };
  const clearBots = () => {
    bots.current.splice(0).forEach((b) => b.stop());
    setBotCount(0);
  };

  const tabs: { id: Tab; icon: typeof Terminal; label: string; badge?: number }[] = [
    { id: "console", icon: Terminal, label: "Console", badge: runningCount || undefined },
    { id: "chat", icon: MessageSquare, label: "Chat", badge: tab !== "chat" && unread ? unread : undefined },
    { id: "people", icon: Users, label: `People · ${st.room?.users.length ?? 0}` },
  ];

  return (
    <div className="flex flex-col h-full min-h-0 bg-slate-950 border-t border-slate-800">
      <div className="flex items-center h-9 px-1 border-b border-slate-800 shrink-0">
        {tabs.map((t) => (
          <button
            key={t.id}
            onClick={() => setTab(t.id)}
            className={cn(
              "flex items-center gap-1.5 px-3 h-full text-xs font-medium border-b-2 -mb-px",
              tab === t.id ? "border-violet-500 text-slate-100" : "border-transparent text-slate-500 hover:text-slate-300",
            )}
          >
            <t.icon size={13} />
            {t.label}
            {t.badge ? <span className="min-w-4 h-4 px-1 rounded-full bg-violet-600 text-white text-[10px] grid place-items-center">{t.badge}</span> : null}
          </button>
        ))}
        <div className="flex-1" />
        {tab === "console" && (
          <Button variant="ghost" size="sm" onClick={() => setClearedAt(Date.now())} title="Clear (local)">
            <Eraser size={13} /> Clear
          </Button>
        )}
        {onClose && (
          <Button variant="ghost" size="icon" onClick={onClose} title="Hide panel">
            <XIcon size={14} />
          </Button>
        )}
      </div>
      <div className="flex-1 min-h-0">
        {tab === "console" && <Console runs={runs} client={client} />}
        {tab === "chat" && <Chat client={client} />}
        {tab === "people" && <People session={session} addBot={addBot} clearBots={clearBots} botCount={botCount} />}
      </div>
    </div>
  );
}

function Console({ runs, client }: { runs: RunEntry[]; client: RoomClient }) {
  const st = useStore(client.store);
  const ref = useRef<HTMLDivElement>(null);
  const stick = useRef(true);
  useEffect(() => {
    const el = ref.current;
    if (el && stick.current) el.scrollTop = el.scrollHeight;
  }, [runs]);
  const colorOf = (id: string) => st.room?.users.find((u) => u.id === id)?.color ?? "#94a3b8";
  return (
    <div
      ref={ref}
      onScroll={(e) => {
        const el = e.currentTarget;
        stick.current = el.scrollHeight - el.scrollTop - el.clientHeight < 40;
      }}
      className="h-full overflow-auto p-3 font-mono text-[12.5px] leading-relaxed space-y-3"
    >
      {runs.length === 0 && (
        <div className="text-slate-600 font-sans text-sm">
          Output of <span className="text-emerald-400">Run</span> appears here for everybody in the room.
          <br />
          <span className="text-xs">JS/TS &amp; Python run in your browser · C / C++ / Rust compile remotely · CUDA → PTX</span>
        </div>
      )}
      {runs.map((r) => (
        <div key={r.rid}>
          <div className="flex items-center gap-2 font-sans text-xs text-slate-400">
            <span className="h-2 w-2 rounded-full" style={{ background: colorOf(r.user) }} />
            <span className="text-slate-200 font-medium">{r.userName}</span> ran <span className="text-violet-300">{r.file}</span>
            <Badge>{r.lang}</Badge>
            {r.status === "running" && <Loader2 size={12} className="animate-spin text-amber-300" />}
            {r.status === "done" && <Check size={13} className="text-emerald-400" />}
            {r.status === "error" && <XIcon size={13} className="text-rose-400" />}
            {r.ms !== undefined && (
              <span className="text-slate-500">
                {r.ms} ms{r.code ? ` · exit ${r.code}` : ""}
              </span>
            )}
          </div>
          <pre className="mt-1 whitespace-pre-wrap break-words pl-4 border-l border-slate-800">
            {r.lines.map((l, i) => (
              <div key={i} className={l.k === "err" ? "text-rose-300" : l.k === "info" ? "text-sky-300/70" : "text-slate-200"}>
                {l.t || "\u00a0"}
              </div>
            ))}
            {r.status !== "running" && r.lines.length === 0 && <div className="text-slate-600">(no output)</div>}
          </pre>
        </div>
      ))}
    </div>
  );
}

function Chat({ client }: { client: RoomClient }) {
  const st = useStore(client.store);
  const [text, setText] = useState("");
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    ref.current?.scrollTo({ top: ref.current.scrollHeight });
  }, [st.chat.length]);
  const submit = () => {
    client.sendChat(text);
    setText("");
  };
  return (
    <div className="h-full flex flex-col">
      <div ref={ref} className="flex-1 overflow-auto p-3 space-y-2 text-sm">
        {st.chat.length === 0 && <div className="text-slate-600 text-sm">No messages yet. Say hi 👋</div>}
        {st.chat.map((m) => (
          <div key={m.id}>
            <span className="font-semibold text-xs" style={{ color: m.color }}>
              {m.name}
            </span>
            <span className="text-[10px] text-slate-600 ml-2">{new Date(m.ts).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}</span>
            <div className="text-slate-200 whitespace-pre-wrap break-words">{m.text}</div>
          </div>
        ))}
      </div>
      <form
        className="flex gap-2 p-2 border-t border-slate-800"
        onSubmit={(e) => {
          e.preventDefault();
          submit();
        }}
      >
        <input className={inputCls} value={text} onChange={(e) => setText(e.target.value)} placeholder="Message the room…" maxLength={2000} />
        <Button variant="primary" type="submit" size="icon" aria-label="Send">
          <Send size={14} />
        </Button>
      </form>
    </div>
  );
}

function People({
  session,
  addBot,
  clearBots,
  botCount,
}: {
  session: Session;
  addBot: (share: boolean) => void;
  clearBots: () => void;
  botCount: number;
}) {
  const { client } = session;
  const st = useStore(client.store);
  const me = st.me;
  const users = st.room?.users ?? [];
  const [name, setName] = useState(me?.name ?? "");
  const isOwner = !!me?.owner;
  const transports = useMemo(() => ({ loopback: "this tab", local: "same browser", relay: "relay P2P", manual: "manual P2P" }) as const, []);
  return (
    <div className="h-full overflow-auto p-3 space-y-3">
      <div className="space-y-1.5">
        {users.map((u) => (
          <div key={u.id} className="flex items-center gap-2.5 rounded-lg bg-slate-900/70 border border-slate-800 px-2.5 py-1.5">
            <span className="h-7 w-7 rounded-full grid place-items-center text-xs font-bold text-slate-950 shrink-0" style={{ background: u.color }}>
              {u.name.slice(0, 1).toUpperCase()}
            </span>
            <div className="min-w-0 flex-1">
              <div className="text-sm text-slate-100 truncate flex items-center gap-1.5">
                {u.name}
                {u.you && <span className="text-[10px] text-slate-500">(you)</span>}
                {u.owner && <Crown size={12} className="text-amber-300" />}
                {u.streaming && (
                  <Badge className="text-emerald-300 border-emerald-500/40">
                    <Radio size={10} /> live
                  </Badge>
                )}
              </div>
              <div className="text-[10px] text-slate-500">
                {transports[u.transport]} · {u.canEdit ? "can edit" : "view only"}
              </div>
            </div>
            {isOwner && !u.owner && (
              <>
                <Toggle checked={u.canEdit} onChange={(v) => client.setPerm(u.id, v)} label={<span className="text-[10px] text-slate-500">edit</span>} />
                <Button variant="ghost" size="icon" title="Remove from room" onClick={() => client.kick(u.id)}>
                  <UserX size={14} className="text-rose-400" />
                </Button>
              </>
            )}
          </div>
        ))}
      </div>

      <form
        className="flex gap-2"
        onSubmit={(e) => {
          e.preventDefault();
          if (name.trim()) client.setName(name.trim());
        }}
      >
        <input className={inputCls} value={name} onChange={(e) => setName(e.target.value)} placeholder="Your display name" maxLength={32} />
        <Button type="submit">Rename</Button>
      </form>

      {isOwner && (
        <div className="rounded-xl border border-slate-800 p-3 space-y-3">
          <Toggle
            checked={st.room?.writeMode === "selected"}
            onChange={(v) => client.setWriteMode(v ? "selected" : "everyone")}
            label={
              <span>
                Guests are <b>view-only</b> by default <span className="text-slate-500 text-xs">(grant edit per person)</span>
              </span>
            }
          />
          <div>
            <div className="text-xs font-medium text-slate-400 mb-1.5 flex items-center gap-1.5">
              <Bot size={13} /> Simulator
            </div>
            <div className="flex flex-wrap gap-2">
              <Button size="sm" onClick={() => addBot(false)}>
                <Bot size={13} /> Add editing bot
              </Button>
              <Button size="sm" onClick={() => addBot(true)}>
                <MonitorUp size={13} /> Bot sharing a fake desktop
              </Button>
              {botCount > 0 && (
                <Button size="sm" variant="danger" onClick={clearBots}>
                  Remove {botCount} bot(s)
                </Button>
              )}
            </div>
            <p className="text-[11px] text-slate-500 mt-1.5">
              Bots join through the real protocol (OT edits in their own scratch file, WebRTC video sessions) — handy to verify everything with a single tab.
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
