/**
 * Pair codes — the one-line "password" a slave (从机) shows and the host (主机) pastes.
 *
 *   XY-K7M2-9QDA-X4PT-HW3C     real slave, reached over the internet (serverless rendezvous)
 *   XS-K7M2-9QDA-X4PT-HW3C     simulated slave, reached through this browser only (simulator)
 *
 * The 16 random characters (31-letter alphabet, no 0/1/I/L/O → ~79 bit) ARE the room id of the
 * slave's room. The room id is what the existing transport already hides: public brokers only
 * ever see a hash of it as topic, and the control lane is AES-GCM encrypted with a key derived
 * from it. So knowing the code is exactly what lets the host in — no extra server, no account.
 */
export type PairTransport = "relay" | "local";

export interface PairCode {
  /** canonical display form, e.g. XY-K7M2-9QDA-X4PT-HW3C */
  code: string;
  /** room id used on the wire (lower case, the existing transports lower-case anyway) */
  room: string;
  transport: PairTransport;
}

const ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"; // 31 symbols

function randomChars(n: number): string {
  let out = "";
  const limit = 256 - (256 % ALPHABET.length); // rejection sampling: no modulo bias
  while (out.length < n) {
    const buf = new Uint8Array(n * 2);
    crypto.getRandomValues(buf);
    for (const b of buf) {
      if (b < limit && out.length < n) out += ALPHABET[b % ALPHABET.length];
    }
  }
  return out;
}

export function newPairCode(transport: PairTransport = "relay"): PairCode {
  const c = randomChars(16);
  return fromParts(transport === "local" ? "XS" : "XY", [c.slice(0, 4), c.slice(4, 8), c.slice(8, 12), c.slice(12, 16)]);
}

function fromParts(prefix: string, g: string[]): PairCode {
  const code = `${prefix}-${g.join("-")}`;
  return { code, room: code.toLowerCase(), transport: prefix === "XS" ? "local" : "relay" };
}

const RE = /(?:^|[^A-Z0-9])(X[YS])[-_ ]?([A-Z2-9]{4})[-_ ]?([A-Z2-9]{4})[-_ ]?([A-Z2-9]{4})[-_ ]?([A-Z2-9]{4})(?![A-Z0-9])/g;

/** Finds every pair code in arbitrary pasted text (a bare code, a host link, several lines …). */
export function parsePairCodes(text: string): PairCode[] {
  const seen = new Set<string>();
  const out: PairCode[] = [];
  for (const m of text.toUpperCase().matchAll(RE)) {
    const p = fromParts(m[1], [m[2], m[3], m[4], m[5]]);
    if (!seen.has(p.room)) {
      seen.add(p.room);
      out.push(p);
    }
  }
  return out;
}

/** XY-••••-••••-••••-HW3C : enough to tell tiles apart, not enough to shoulder-surf */
export function maskCode(code: string): string {
  const g = code.split("-");
  return g.length === 5 ? `${g[0]}-••••-••••-••••-${g[4]}` : code;
}

/** Link that opens the host's screen wall and adds this slave by itself. */
export function wallLink(base: string, code: string): string {
  return `${base}#/w/${code}`;
}
