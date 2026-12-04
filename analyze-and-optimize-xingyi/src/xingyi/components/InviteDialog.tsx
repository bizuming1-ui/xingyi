import { Check, ClipboardPaste, Copy, Link2, Loader2, QrCode, Radio, Users2 } from "lucide-react";
import { useState } from "react";
import { createHostHandshake, decodeCode, encodeCode, type HostHandshake } from "../lib/rtc";
import { inviteLink, siteBase, type Session } from "../lib/session";
import { useStore } from "../lib/store";
import { Bus } from "../lib/bus";
import { useSettings } from "../lib/settings";
import { cn } from "../utils/cn";
import { Badge, Button, copyText, Modal } from "./ui";
import { ReachNotice } from "./Reach";

function CopyRow({ label, value, mono = true }: { label: string; value: string; mono?: boolean }) {
  const [ok, setOk] = useState(false);
  return (
    <div>
      <div className="text-xs text-slate-400 mb-1">{label}</div>
      <div className="flex gap-2">
        <input
          readOnly
          value={value}
          onFocus={(e) => e.currentTarget.select()}
          className={cn("flex-1 min-w-0 h-9 rounded-lg bg-slate-950 border border-slate-700 px-3 text-xs text-slate-200 outline-none", mono && "font-mono")}
        />
        <Button
          onClick={() => {
            copyText(value);
            setOk(true);
            setTimeout(() => setOk(false), 1500);
          }}
        >
          {ok ? <Check size={14} className="text-emerald-400" /> : <Copy size={14} />}
          {ok ? "Copied" : "Copy"}
        </Button>
      </div>
    </div>
  );
}

export function InviteDialog({ session, onClose }: { session: Session; onClose: () => void }) {
  useSettings(); // invite links follow the "public site address" setting live
  const [tab, setTab] = useState<"link" | "manual">("link");
  const brokers = useStore(session.brokers);
  const room = useStore(session.client.store).room;
  const locked = !!room?.locked;

  // manual handshake state
  const [hs, setHs] = useState<HostHandshake | null>(null);
  const [offer, setOffer] = useState("");
  const [answer, setAnswer] = useState("");
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  const create = async () => {
    hs?.cancel();
    setBusy(true);
    setMsg(null);
    setAnswer("");
    try {
      const h = await createHostHandshake("manual");
      setHs(h);
      setOffer(await encodeCode("offer", h.offer));
    } catch (e) {
      setMsg({ ok: false, text: (e as Error).message });
    }
    setBusy(false);
  };

  const connect = async () => {
    if (!hs || !session.server) return;
    setBusy(true);
    setMsg(null);
    try {
      const d = await decodeCode(answer);
      if (d.kind !== "answer") throw new Error("This is not an answer code");
      const pipe = await hs.accept(d.sdp);
      session.server.attach(pipe);
      setMsg({ ok: true, text: "Guest connected! They will appear in the People list once they join." });
      setHs(null);
      setOffer("");
      setAnswer("");
    } catch (e) {
      setMsg({ ok: false, text: (e as Error).message || "Could not connect" });
    }
    setBusy(false);
  };

  const base = siteBase();

  return (
    <Modal
      onClose={() => {
        hs?.cancel();
        onClose();
      }}
      wide
      title={
        <>
          <Users2 size={17} className="text-violet-400" /> Invite people
        </>
      }
    >
      <div className="flex gap-1 mb-4 p-1 rounded-lg bg-slate-950 w-fit">
        {(
          [
            ["link", "Room link", Link2],
            ["manual", "Offline invite code", QrCode],
          ] as const
        ).map(([id, label, Icon]) => (
          <button
            key={id}
            onClick={() => setTab(id)}
            className={cn("flex items-center gap-1.5 px-3 h-8 rounded-md text-sm", tab === id ? "bg-slate-800 text-white" : "text-slate-400 hover:text-slate-200")}
          >
            <Icon size={14} />
            {label}
          </button>
        ))}
      </div>

      {tab === "link" && (
        <div className="space-y-4">
          <ReachNotice compact />
          <CopyRow label="Room code" value={session.roomId} />
          {session.transports.relay ? (
            <>
              <CopyRow label="Invite link (works across the internet)" value={inviteLink(session.roomId, "relay", locked)} />
              <div className="flex items-center gap-2 text-xs">
                <Badge className={brokers ? "text-emerald-300 border-emerald-500/40" : "text-amber-300 border-amber-500/40"}>
                  <Radio size={11} /> {brokers ? `${brokers}/${Bus.TOTAL} rendezvous channels online` : "connecting to rendezvous channels…"}
                </Badge>
                <span className="text-slate-500">Guests join within seconds via an encrypted broker lane, then upgrade to a direct P2P link.</span>
              </div>
            </>
          ) : (
            <p className="text-sm text-amber-300/90 rounded-lg bg-amber-500/10 border border-amber-500/30 p-3">
              Internet rendezvous is disabled for this room. Use the offline invite code, or recreate the room with “Online relay” enabled.
            </p>
          )}
          {session.transports.local && <CopyRow label="Same-browser link (another tab on this computer)" value={inviteLink(session.roomId, "local", locked)} />}
          {locked && <p className="text-xs text-slate-400">🔒 The room is password protected — share the password separately.</p>}
          <p className="text-xs text-slate-500 leading-relaxed">
            The room lives in <b className="text-slate-300">your</b> browser tab (it plays the role of the Screego server). Keep this tab open while others are connected; when you leave,
            the room closes.
          </p>
        </div>
      )}

      {tab === "manual" && (
        <div className="space-y-4">
          <p className="text-sm text-slate-400">
            No server, no broker: exchange two short codes over any chat app. Perfect for locked-down networks. Each guest needs their own code.
          </p>
          <ol className="space-y-4 text-sm">
            <li className="space-y-2">
              <div className="font-medium text-slate-200">1 · Create an invite for one guest</div>
              <Button onClick={create} disabled={busy}>
                {busy && !offer ? <Loader2 size={14} className="animate-spin" /> : <QrCode size={14} />} {offer ? "Create a new invite" : "Create invite"}
              </Button>
              {offer && (
                <div className="space-y-2">
                  <CopyRow label="Invite code → send to the guest" value={offer} />
                  <CopyRow label="…or an invite link (code embedded)" value={`${base}#/j/${offer}`} />
                </div>
              )}
            </li>
            <li className={cn("space-y-2", !offer && "opacity-40 pointer-events-none")}>
              <div className="font-medium text-slate-200">2 · Paste the guest’s answer code</div>
              <textarea
                value={answer}
                onChange={(e) => setAnswer(e.target.value)}
                rows={3}
                placeholder="SGO1A.…"
                className="w-full rounded-lg bg-slate-950 border border-slate-700 p-2 text-xs font-mono text-slate-200 outline-none focus:border-violet-500"
              />
              <div className="flex gap-2">
                <Button variant="ghost" onClick={() => navigator.clipboard?.readText().then(setAnswer).catch(() => undefined)}>
                  <ClipboardPaste size={14} /> Paste
                </Button>
                <Button variant="primary" onClick={connect} disabled={busy || !answer.trim()}>
                  {busy && offer ? <Loader2 size={14} className="animate-spin" /> : null} Connect
                </Button>
              </div>
            </li>
          </ol>
          {msg && <p className={cn("text-sm rounded-lg p-2.5 border", msg.ok ? "text-emerald-300 bg-emerald-500/10 border-emerald-500/30" : "text-rose-300 bg-rose-500/10 border-rose-500/30")}>{msg.text}</p>}
        </div>
      )}
    </Modal>
  );
}
