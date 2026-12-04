import { DCPipe, type Pipe } from "./pipe";
import type { ICEServer, TransportKind } from "./protocol";
import { candidateBatcher, rtcConfig } from "./ice";
import { iceForBootstrap } from "./settings";

/** Wait until ICE gathering completes (non-trickle handshake, so the SDP is self-contained). */
function gathered(pc: RTCPeerConnection, timeout = 4500): Promise<void> {
  return new Promise((resolve) => {
    if (pc.iceGatheringState === "complete") return resolve();
    const done = () => {
      pc.removeEventListener("icegatheringstatechange", check);
      clearTimeout(t);
      resolve();
    };
    const check = () => pc.iceGatheringState === "complete" && done();
    const t = setTimeout(done, timeout);
    pc.addEventListener("icegatheringstatechange", check);
  });
}

function dcOpen(dc: RTCDataChannel, pc: RTCPeerConnection, kind: TransportKind, timeout = 60000): Promise<Pipe> {
  return new Promise((resolve, reject) => {
    const t = setTimeout(() => {
      reject(new Error("Timed out while establishing the peer connection"));
      pc.close();
    }, timeout);
    const ok = () => {
      clearTimeout(t);
      resolve(new DCPipe(dc, pc, kind));
    };
    if (dc.readyState === "open") ok();
    else dc.onopen = ok;
    pc.addEventListener("connectionstatechange", () => {
      if (pc.connectionState === "failed") {
        clearTimeout(t);
        reject(new Error("WebRTC connection failed (try a TURN server in Settings)"));
      }
    });
  });
}

export interface HostHandshake {
  offer: string;
  accept(answer: string): Promise<Pipe>;
  cancel(): void;
}

/** Owner side: create an offer for one guest. */
export async function createHostHandshake(kind: TransportKind, ice: ICEServer[] = iceForBootstrap()): Promise<HostHandshake> {
  const pc = new RTCPeerConnection(rtcConfig(ice));
  const dc = pc.createDataChannel("screego-sim", { ordered: true });
  await pc.setLocalDescription(await pc.createOffer());
  await gathered(pc);
  return {
    offer: pc.localDescription!.sdp,
    accept: async (answer: string) => {
      await pc.setRemoteDescription({ type: "answer", sdp: answer });
      return dcOpen(dc, pc, kind);
    },
    cancel: () => pc.close(),
  };
}

export interface GuestHandshake {
  answer: string;
  pipe: Promise<Pipe>;
  cancel(): void;
}

/** Guest side: consume an offer, produce an answer. */
export async function createGuestHandshake(offer: string, kind: TransportKind, ice: ICEServer[] = iceForBootstrap()): Promise<GuestHandshake> {
  const pc = new RTCPeerConnection(rtcConfig(ice));
  const pipe = new Promise<Pipe>((resolve, reject) => {
    pc.ondatachannel = (e) => dcOpen(e.channel, pc, kind).then(resolve, reject);
    pc.addEventListener("connectionstatechange", () => {
      if (pc.connectionState === "failed") reject(new Error("WebRTC connection failed"));
    });
  });
  pipe.catch(() => undefined);
  await pc.setRemoteDescription({ type: "offer", sdp: offer });
  await pc.setLocalDescription(await pc.createAnswer());
  await gathered(pc);
  return { answer: pc.localDescription!.sdp, pipe, cancel: () => pc.close() };
}

/* ---------- copy & paste codes ---------- */

const toB64 = (u: Uint8Array) => {
  let s = "";
  u.forEach((b) => (s += String.fromCharCode(b)));
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};
const fromB64 = (s: string) => {
  const b = atob(s.replace(/-/g, "+").replace(/_/g, "/"));
  return Uint8Array.from(b, (c) => c.charCodeAt(0));
};

async function pipeThrough(data: Uint8Array, stream: CompressionStream | DecompressionStream) {
  const w = stream.writable.getWriter();
  w.write(data as unknown as BufferSource);
  w.close();
  return new Uint8Array(await new Response(stream.readable).arrayBuffer());
}

export type CodeKind = "offer" | "answer";

export async function encodeCode(kind: CodeKind, sdp: string): Promise<string> {
  const raw = new TextEncoder().encode(sdp);
  const tag = kind === "offer" ? "O" : "A";
  if (typeof CompressionStream !== "undefined") {
    try {
      return `SGO1${tag}.${toB64(await pipeThrough(raw, new CompressionStream("deflate-raw")))}`;
    } catch {
      /* fall through */
    }
  }
  return `SGO0${tag}.${toB64(raw)}`;
}

export async function decodeCode(code: string): Promise<{ kind: CodeKind; sdp: string }> {
  const m = code.trim().match(/SGO([01])([OA])\.([A-Za-z0-9_-]+)/);
  if (!m) throw new Error("Invalid code");
  let bytes = fromB64(m[3]);
  if (m[1] === "1") bytes = await pipeThrough(bytes, new DecompressionStream("deflate-raw"));
  return { kind: m[2] === "O" ? "offer" : "answer", sdp: new TextDecoder().decode(bytes) };
}

/** Candidate type summary of a connection, e.g. "host", "srflx" or "relay". */
export function candidateKinds(sdp: string | undefined): string[] {
  if (!sdp) return [];
  return Array.from(new Set(Array.from(sdp.matchAll(/ typ (host|srflx|relay|prflx)/g)).map((m) => m[1])));
}

/* ---------- trickle links (used by the relay): no waiting for ICE gathering ---------- */

export interface OpenLink {
  dc: RTCDataChannel;
  pc: RTCPeerConnection;
}

function waitOpen(pc: RTCPeerConnection, getDc: () => Promise<RTCDataChannel>, timeout: number): Promise<OpenLink> {
  return new Promise((resolve, reject) => {
    let done = false;
    const fail = (msg: string) => {
      if (done) return;
      done = true;
      clearTimeout(t);
      try {
        pc.close();
      } catch {
        /* noop */
      }
      reject(new Error(msg));
    };
    const t = setTimeout(() => fail("Timed out while establishing the peer connection"), timeout);
    const check = () => {
      if (pc.connectionState === "failed" || pc.iceConnectionState === "failed") fail("WebRTC connection failed");
      else if (pc.connectionState === "closed") fail("closed");
    };
    pc.addEventListener("connectionstatechange", check);
    pc.addEventListener("iceconnectionstatechange", check);
    getDc().then(
      (dc) => {
        const ok = () => {
          if (done) return;
          done = true;
          clearTimeout(t);
          resolve({ dc, pc });
        };
        if (dc.readyState === "open") ok();
        else dc.addEventListener("open", ok);
      },
      (e) => fail(String(e)),
    );
  });
}

function candidateSink(pc: RTCPeerConnection) {
  let remoteSet = false;
  const pending: RTCIceCandidateInit[] = [];
  return {
    add(list: RTCIceCandidateInit[]) {
      for (const c of list) {
        if (remoteSet) pc.addIceCandidate(c).catch(() => undefined);
        else pending.push(c);
      }
    },
    ready() {
      remoteSet = true;
      pending.splice(0).forEach((c) => pc.addIceCandidate(c).catch(() => undefined));
    },
  };
}

export interface HostLink {
  offer: string;
  addCandidates(c: RTCIceCandidateInit[]): void;
  accept(answer: string): Promise<void>;
  opened: Promise<OpenLink>;
  cancel(): void;
}

/** Owner side: offer is ready immediately; candidates stream out through `onCandidates`. */
export async function createHostLink(ice: ICEServer[], onCandidates: (c: RTCIceCandidateInit[]) => void, timeout = 20000): Promise<HostLink> {
  const pc = new RTCPeerConnection(rtcConfig(ice));
  const dc = pc.createDataChannel("screego-sim", { ordered: true });
  const batch = candidateBatcher(onCandidates);
  pc.onicecandidate = (e) => batch.push(e.candidate);
  const sink = candidateSink(pc);
  const opened = waitOpen(pc, async () => dc, timeout);
  opened.catch(() => undefined);
  try {
    await pc.setLocalDescription(await pc.createOffer());
  } catch (e) {
    pc.close();
    throw e;
  }
  return {
    offer: pc.localDescription!.sdp,
    addCandidates: sink.add,
    accept: async (answer) => {
      await pc.setRemoteDescription({ type: "answer", sdp: answer });
      sink.ready();
    },
    opened,
    cancel: () => pc.close(),
  };
}

export interface GuestLink {
  answer: string;
  addCandidates(c: RTCIceCandidateInit[]): void;
  opened: Promise<OpenLink>;
  cancel(): void;
}

/** Guest side: consume an offer, answer at once, trickle candidates both ways. */
export async function createGuestLink(offer: string, ice: ICEServer[], onCandidates: (c: RTCIceCandidateInit[]) => void, timeout = 20000): Promise<GuestLink> {
  const pc = new RTCPeerConnection(rtcConfig(ice));
  const batch = candidateBatcher(onCandidates);
  pc.onicecandidate = (e) => batch.push(e.candidate);
  const sink = candidateSink(pc);
  const opened = waitOpen(
    pc,
    () => new Promise<RTCDataChannel>((res) => (pc.ondatachannel = (e) => res(e.channel))),
    timeout,
  );
  opened.catch(() => undefined);
  try {
    await pc.setRemoteDescription({ type: "offer", sdp: offer });
    sink.ready();
    await pc.setLocalDescription(await pc.createAnswer());
  } catch (e) {
    pc.close();
    throw e;
  }
  return { answer: pc.localDescription!.sdp, addCandidates: sink.add, opened, cancel: () => pc.close() };
}
