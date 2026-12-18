/**
 * Pairing password ("配对密码") for the screen wall.
 *
 *   XY-ABCD-EFGH-JKMN-PQRS      15 random characters (≈ 74 bits) + 1 check character
 *
 * - Alphabet has no 0 / 1 / I / L / O, so it survives being read aloud or typed from a photo.
 * - The 16th character is a checksum: a single wrong character or two swapped neighbours is
 *   detected at once in the master's page ("password typo") instead of after a 50 s timeout.
 * - The code is also the room id of the slave's room: the rendezvous topic is only a hash of it
 *   and the broker lane is AES-GCM encrypted with a key derived from it (see relay.ts / hybrid.ts),
 *   so whoever does not know the password can neither find nor read the room.
 */
const AL = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"; // 31 symbols (prime -> the checksum below catches every single typo)

const checkChar = (body: string): string => {
  let sum = 0;
  for (let i = 0; i < body.length; i++) sum += (AL.indexOf(body[i]) + 1) * (i + 1);
  return AL[sum % AL.length];
};

const group = (raw: string) => `XY-${raw.slice(0, 4)}-${raw.slice(4, 8)}-${raw.slice(8, 12)}-${raw.slice(12, 16)}`;

/** a fresh random password, e.g. XY-7K3M-9QPD-4TXA-H2WC */
export function newCode(): string {
  let body = "";
  const buf = new Uint8Array(32);
  while (body.length < 15) {
    crypto.getRandomValues(buf);
    for (const b of buf) {
      if (b < 248 && body.length < 15) body += AL[b % AL.length]; // 248 = 31 * 8: no modulo bias
    }
  }
  return group(body + checkChar(body));
}

/** room id used on the wire (lower case: both the topic hash and the lane key are case-insensitive) */
export const roomOf = (code: string) => code.toLowerCase();

export type ParsedCode = { ok: true; code: string; room: string } | { ok: false; reason: string };

/** validate and normalise one password typed or pasted by a person */
export function parseCode(text: string): ParsedCode {
  const raw = text.toUpperCase().replace(/[^A-Z0-9]/g, "");
  const body = raw.startsWith("XY") && raw.length === 18 ? raw.slice(2) : raw;
  if (body.length !== 16) return { ok: false, reason: `密码应有 16 位字符(现在 ${body.length} 位)` };
  for (const ch of body) if (!AL.includes(ch)) return { ok: false, reason: `密码里有无法识别的字符「${ch}」(本密码不含 0 1 I L O)` };
  if (checkChar(body.slice(0, 15)) !== body[15]) return { ok: false, reason: "密码校验失败:有字符抄错或漏了,请重新复制" };
  const code = group(body);
  return { ok: true, code, room: roomOf(code) };
}

export interface Found {
  codes: string[];
  /** fragments that looked like a password but are wrong (with the reason) */
  bad: string[];
}

/** pull every password out of arbitrary pasted text (several at once, a whole link, a chat message …) */
export function extractCodes(text: string): Found {
  const out: string[] = [];
  const bad: string[] = [];
  const re = /XY[\s_-]*([A-Z0-9]{4})[\s_-]*([A-Z0-9]{4})[\s_-]*([A-Z0-9]{4})[\s_-]*([A-Z0-9]{4})/gi;
  for (const m of text.matchAll(re)) {
    const p = parseCode(m[1] + m[2] + m[3] + m[4]);
    if (p.ok) {
      if (!out.includes(p.code)) out.push(p.code);
    } else bad.push(`${m[0].trim()} → ${p.reason}`);
  }
  return { codes: out, bad };
}
