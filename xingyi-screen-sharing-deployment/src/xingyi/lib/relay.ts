import { Bus, type Json } from "./bus";
import { HybridPipe, laneCrypto } from "./hybrid";
import { iceFor } from "./ice";
import { createGuestLink, createHostLink, type GuestLink, type HostLink } from "./rtc";
import { iceForMode } from "./settings";
import { uid } from "./store";
import { onTick } from "./ticker";

/**
 * Serverless rendezvous between a guest that only knows the room code and the owner's browser.
 *
 *  1. The guest says `hello` on every channel (4 MQTT brokers + ntfy over 443). Any ONE shared
 *     channel is enough. The owner answers `welcome` at once -> the guest is in the room within
 *     a second or two, over the encrypted broker lane of a HybridPipe.
 *  2. In parallel both sides run a trickle-ICE WebRTC negotiation through the same channels.
 *     When the data channel opens, the pipe upgrades to it; if it never opens (strict NAT) the
 *     room simply keeps working on the broker lane and the negotiation is retried with back-off.
 *  3. Screen video is negotiated later *inside* the room (see client.ts) with its own retries.
 */

/* ------------------------------------------------------------------ owner */

interface Peer {
  gid: string;
  att: number;
  link?: HostLink;
  offerMsg?: Json;
  accepted: boolean;
  pipe?: HybridPipe;
}

/** Owner side: answer hellos, build one HybridPipe per guest and hand it to `attach`. */
export function listenRelay(room: string, attach: (p: HybridPipe) => void, onStatus: (n: number) => void): () => void {
  const peers = new Map<string, Peer>();
  const closed = new Set<string>();
  let stopped = false;

  const sendTo = (gid: string, data: Json, o?: { weak?: boolean; bulk?: boolean }) => bus.publish("c/" + gid, data, o);

  const pipeFor = (p: Peer): HybridPipe => {
    if (p.pipe) return p.pipe;
    const pipe = (p.pipe = new HybridPipe());
    pipe.setBroker(
      (frame) =>
        void laneCrypto(room)
          .then((c) => c.enc(frame))
          .then((f) => !stopped && sendTo(p.gid, { t: "f", g: p.gid, f }, { bulk: true })),
      () => bus.bulkCount > 0,
    );
    pipe.onTeardown(() => {
      closed.add(p.gid);
      if (closed.size > 400) closed.delete(closed.values().next().value as string);
      peers.delete(p.gid);
      p.link?.cancel();
    });
    attach(pipe);
    return pipe;
  };

  const negotiate = async (p: Peer, a: number) => {
    try {
      const link = await createHostLink(iceFor(iceForMode("stun"), Math.min(a, 2)), (c) => sendTo(p.gid, { t: "ice", g: p.gid, a, c }), 18000 + Math.min(a, 2) * 6000);
      if (stopped || p.att !== a) return link.cancel();
      p.link = link;
      p.offerMsg = { t: "offer", g: p.gid, a, sdp: link.offer };
      sendTo(p.gid, p.offerMsg);
      link.opened
        .then(({ dc, pc }) => {
          if (stopped || p.att !== a || !peers.has(p.gid)) return pc.close();
          pipeFor(p).setRtc(dc, pc);
        })
        .catch(() => undefined);
    } catch {
      if (p.att === a) p.att = a - 0.5; // allow the same attempt number to be retried
    }
  };

  const bus: Bus = new Bus(
    room,
    async (_box, d) => {
      const gid = String(d.g ?? "");
      if (!gid || closed.has(gid) || stopped) return;
      if (d.t === "hello") {
        let p = peers.get(gid);
        if (!p) {
          p = { gid, att: -1, accepted: false };
          peers.set(gid, p);
          const ref = p;
          // hello-only ghosts (guest gave up before sending any data) are swept after a while
          setTimeout(() => {
            if (!ref.pipe && peers.get(gid) === ref) {
              peers.delete(gid);
              ref.link?.cancel();
            }
          }, 120000);
        }
        sendTo(gid, { t: "welcome", g: gid }, { weak: true });
        const a = Number(d.a) || 0;
        if (a === p.att) {
          if (p.offerMsg) sendTo(gid, p.offerMsg, { weak: true });
          return;
        }
        if (a < p.att) return;
        p.link?.cancel();
        p.link = undefined;
        p.offerMsg = undefined;
        p.accepted = false;
        p.att = a;
        void negotiate(p, a);
      } else if (d.t === "answer") {
        const p = peers.get(gid);
        if (!p || Number(d.a) !== p.att || !p.link || p.accepted || typeof d.sdp !== "string") return;
        p.accepted = true;
        p.link.accept(d.sdp).catch(() => undefined);
      } else if (d.t === "ice") {
        const p = peers.get(gid);
        if (p && Number(d.a) === p.att && p.link && Array.isArray(d.c)) p.link.addCandidates(d.c);
      } else if (d.t === "f" && typeof d.f === "string") {
        const plain = await (await laneCrypto(room)).dec(d.f);
        if (plain === null || closed.has(gid)) return;
        let p = peers.get(gid);
        if (!p) {
          p = { gid, att: -1, accepted: false };
          peers.set(gid, p);
        }
        pipeFor(p).receive(plain, "broker");
      }
    },
    (n) => onStatus(n),
  );
  bus.start(["srv"]);
  return () => {
    stopped = true;
    bus.stop();
    peers.forEach((p) => p.link?.cancel());
  };
}

/* ------------------------------------------------------------------ guest */

/**
 * Guest side. Resolves as soon as the owner has acknowledged us (usually 1-2 s). The returned
 * pipe keeps upgrading itself to a direct WebRTC channel in the background.
 */
export function connectRelay(room: string, onStatus: (s: string) => void, signal?: AbortSignal): Promise<HybridPipe> {
  return new Promise((resolve, reject) => {
    const gid = uid(10);
    const pipe = new HybridPipe();
    const t0 = Date.now();
    let welcomed = false;
    let stopped = false;
    let att = 0;
    let negotiating = false; // an offer for `att` has been received
    let negStart = 0;
    let retryAt = 0;
    let rtcOk = false;
    let helloN = 0;
    let ansN = 0;
    const links = new Map<number, GuestLink>();
    const answers = new Map<number, Json>();
    const pendingIce = new Map<number, RTCIceCandidateInit[]>();

    const dispose = () => {
      if (stopped) return;
      stopped = true;
      stopTick();
      links.forEach((l) => l.cancel());
      bus.stop();
    };

    const fail = (msg: string) => {
      if (welcomed || stopped) return;
      dispose();
      pipe.discard();
      reject(new Error(msg));
    };

    const nextAttempt = (delay: number) => {
      links.get(att)?.cancel();
      negotiating = false;
      retryAt = Date.now() + delay;
    };

    const onOffer = (a: number, sdp: string) => {
      if (a !== att || rtcOk) return;
      const known = answers.get(a);
      if (known) return void bus.publish("srv", known, { weak: true });
      if (negotiating) return;
      negotiating = true;
      negStart = Date.now();
      const level = Math.min(a, 2);
      createGuestLink(sdp, iceFor(iceForMode("stun"), level), (c) => bus.publish("srv", { t: "ice", g: gid, a, c }), 18000 + level * 6000)
        .then((link) => {
          if (stopped) return link.cancel();
          links.set(a, link);
          const msg = { t: "answer", g: gid, a, sdp: link.answer };
          answers.set(a, msg);
          bus.publish("srv", msg);
          const early = pendingIce.get(a);
          if (early) link.addCandidates(early);
          pendingIce.delete(a);
          link.opened
            .then(({ dc, pc }) => {
              if (stopped || rtcOk || pipe.rtcActive) return pc.close();
              rtcOk = true;
              pipe.setRtc(dc, pc);
            })
            .catch(() => {
              if (!stopped && !rtcOk && att === a) nextAttempt(Math.min(60000, 1500 * 2 ** a));
            });
        })
        .catch(() => {
          if (!stopped && att === a) nextAttempt(Math.min(60000, 1500 * 2 ** a));
        });
    };

    const bus: Bus = new Bus(
      room,
      async (_box, d) => {
        if (d.g !== gid || stopped) return;
        if (d.t === "welcome") {
          if (!welcomed) {
            welcomed = true;
            onStatus("Room found — joining…");
            resolve(pipe);
          }
        } else if (d.t === "offer") {
          if (typeof d.sdp === "string") onOffer(Number(d.a) || 0, d.sdp);
        } else if (d.t === "ice" && Array.isArray(d.c)) {
          const a = Number(d.a) || 0;
          const l = links.get(a);
          if (l) l.addCandidates(d.c);
          else pendingIce.set(a, [...(pendingIce.get(a) ?? []), ...d.c]);
        } else if (d.t === "f" && typeof d.f === "string") {
          const plain = await (await laneCrypto(room)).dec(d.f);
          if (plain !== null) pipe.receive(plain, "broker");
        }
      },
      (n, total) => {
        if (welcomed) return;
        onStatus(n ? `Contacting the room… (${n}/${total} channels online)` : "Connecting to rendezvous channels…");
        // do not wait for the next 1 s tick: say hello the moment any channel comes up
        if (n > 0 && !stopped) bus.publish("srv", { t: "hello", g: gid, a: att }, { weak: true });
      },
    );

    pipe.setBroker(
      (frame) =>
        void laneCrypto(room)
          .then((c) => c.enc(frame))
          .then((f) => !stopped && bus.publish("srv", { t: "f", g: gid, f }, { bulk: true })),
      () => bus.bulkCount > 0 && welcomed,
    );
    // the data channel died after it was up: rebuild it with a fresh negotiation
    pipe.rtcLost = () => {
      rtcOk = false;
      att++;
      negotiating = false;
      retryAt = Date.now() + 800;
    };
    pipe.onTeardown(dispose);
    bus.start(["c/" + gid]);

    const stopTick = onTick(() => {
      if (stopped) return;
      const now = Date.now();
      if (!welcomed) {
        if (bus.connected) bus.publish("srv", { t: "hello", g: gid, a: att }, { weak: true });
        if (now - t0 > 50000) fail(`Room "${room}" was not found. Check the code, and make sure the host still has the room open (the host's browser tab must stay open).`);
        return;
      }
      if (rtcOk) return;
      if (negotiating && now - negStart > 30000) nextAttempt(0);
      if (negotiating) {
        // the answer may have been lost on every channel: repeat it for a few seconds
        const m = answers.get(att);
        if (m && now - negStart < 12000 && ++ansN % 3 === 0) bus.publish("srv", m, { weak: true });
      }
      if (!negotiating) {
        if (retryAt && now >= retryAt) {
          att++;
          retryAt = 0;
          helloN = 0;
        }
        if (!retryAt && (helloN++ < 6 || helloN % 3 === 0)) bus.publish("srv", { t: "hello", g: gid, a: att }, { weak: true });
      }
    });

    signal?.addEventListener("abort", () => fail("Cancelled"));
    if (signal?.aborted) fail("Cancelled");
  });
}
