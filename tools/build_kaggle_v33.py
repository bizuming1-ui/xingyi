#!/usr/bin/env python3
"""Build the Kaggle cell V33 from V32 (reproducible, offline).

    python3 tools/build_kaggle_v33.py <V32 kaggle file> <output file>

Exactly ONE embedded file changes: go/gateway/owner.go (adds the `takeover` action).  The other 57 embedded files stay byte for byte
identical (their SHA-256 prefixes are checked again below).  Everything else is a header comment + the version string of the unpack message.
"""
import base64, hashlib, re, sys, zlib

src_path, out_path = sys.argv[1], sys.argv[2]
src = open(src_path, encoding="utf-8").read()

m = re.search(r"    'go/gateway/owner\.go': \('([0-9a-f]{12})', \(\n(.*?)\n    \)\),\n", src, re.S)
assert m, "owner.go entry not found"
old_hash = m.group(1)
old_b64 = "".join(re.findall(r"'([^']*)'", m.group(2)))
old = zlib.decompress(base64.b64decode(old_b64))
assert hashlib.sha256(old).hexdigest()[:12] == old_hash, "owner.go hash mismatch: the input is damaged"
text = old.decode("utf-8")

# ---- patch 1: the POST handler learns `takeover` (anchor must be unique) ----
A1 = '''		if req.Action == "release" && authed && (cur == "" || cur == fp) {'''
B1 = '''		// V33 TAKEOVER: any computer that knows the pair code may move the clone voice to itself (so it can be played on the host OR on any slave).
		// It needs the HMAC tag of scope "claim" (different from the "speak" tag, so a captured speak header can never be replayed to take the voice).
		if req.Action == "takeover" {
			if validFP(fp) && !strings.HasPrefix(fp, "probe-") && hmac.Equal([]byte(au), []byte(o.tag("claim", fp))) {
				o.mu.Lock()
				prev := o.fp
				o.fp = fp
				_ = os.MkdirAll(filepath.Dir(o.path), 0o755)
				b, _ := json.Marshal(map[string]string{"fp": fp})
				_ = os.WriteFile(o.path, b, 0o600)
				o.mu.Unlock()
				writeJSON(w, 200, map[string]any{"locked": true, "bound": true, "mine": true, "taken": true, "moved": prev != "" && prev != fp})
				return
			}
			writeJSON(w, 401, map[string]any{"error": "takeover needs the owner credentials derived from the pair code"})
			return
		}
		if req.Action == "release" && authed && (cur == "" || cur == fp) {'''
assert text.count(A1) == 1
text = text.replace(A1, B1)

# ---- patch 2: read the auth header once (shared by `authed` and `takeover`) ----
A2 = '''	authed := o.on && validFP(fp) && hmac.Equal([]byte(strings.ToLower(strings.TrimSpace(r.Header.Get("X-CU-Auth")))), []byte(o.tag("speak", fp)))'''
B2 = '''	au := strings.ToLower(strings.TrimSpace(r.Header.Get("X-CU-Auth")))
	authed := o.on && validFP(fp) && hmac.Equal([]byte(au), []byte(o.tag("speak", fp)))'''
assert text.count(A2) == 1
text = text.replace(A2, B2)

# ---- patch 3: GET tells clients that takeover exists (V33) ----
A3 = '''writeJSON(w, 200, map[string]any{"locked": o.on, "bound": bound, "mine": authed && bound && cur == fp})'''
B3 = '''writeJSON(w, 200, map[string]any{"locked": o.on, "bound": bound, "mine": authed && bound && cur == fp, "takeover": true})'''
assert text.count(A3) == 1
text = text.replace(A3, B3)
text = text.replace("//   * GET /api/owner -> {locked, bound, mine}", "//   * V33: POST /api/owner {\"action\":\"takeover\"} with X-CU-Auth = HMAC(ownerKey, \"claim|\" + fingerprint) moves the voice to the caller.\n//   * GET /api/owner -> {locked, bound, mine, takeover}")

new = text.encode("utf-8")
new_hash = hashlib.sha256(new).hexdigest()[:12]
b64 = base64.b64encode(zlib.compress(new, 9)).decode()
chunks = [b64[i:i + 120] for i in range(0, len(b64), 120)]
entry = "    'go/gateway/owner.go': ('%s', (\n%s\n    )),\n" % (new_hash, "\n".join("        '%s'" % c for c in chunks))
out = src[:m.start()] + entry + src[m.end():]

HEAD = '''# =============================================================================
# QTTS V33.0 「TAKEOVER · 克隆声想在哪台电脑播就在哪台电脑播」 · 在 V32 之上只增不删: 58 个内嵌文件里 57 个逐字节不变(SHA-256 已校验),只有 go/gateway/owner.go 多了一个动作。
#   更深,不是更大:
#     · POST /api/owner {"action":"takeover"}: 任何知道配对码的电脑(主机或任意一台从机)都可以把克隆声「搬」到自己身上。凭证是 HMAC(ownerKey,"claim|"+机器指纹)
#       (与说话用的 "speak|" 标签不同,抓到说话请求头也不能拿来抢声音)。V32 的主人锁语义不变: 同一时刻仍然只有一台电脑能用克隆声; 浏览器 Voice Lab / 本机自检不受影响。
#     · 配套: 仓库里的 xingyi-link/xl.ps1 —— 在想听声音的那台电脑的 PowerShell 7 里运行  xl voice  即可(自动找到本单元地址 → 搬声音 → 当场用克隆声说一句确认)。
#   用法与 V32 完全相同: 整段粘贴到第 1 个 Cell(GPU T4 x2 · Internet On)→ Run。 QTTS_OWNER_LOCK=0 可关闭主人锁(那时任何电脑都能用,takeover 不需要)。
# =============================================================================
'''
out = HEAD + out
out = out.replace("QTTS V32.0 · ONE-STEP · ALWAYS HOT · OWNER ONLY · 含 V31 / V30", "QTTS V33.0 · TAKEOVER · 含 V32 / V31 / V30", 1)

# ---- verify: every OTHER embedded file is unchanged ----
def entries(t):
    d = {}
    for mm in re.finditer(r"    '([^']+)': \('([0-9a-f]{12})', \(\n(.*?)\n    \)\),\n", t, re.S):
        d[mm.group(1)] = (mm.group(2), mm.group(3))
    return d
a, b = entries(src), entries(out)
assert a.keys() == b.keys() and len(a) >= 50
changed = [k for k in a if a[k] != b[k]]
assert changed == ["go/gateway/owner.go"], changed
for k, (h, body) in b.items():
    raw = zlib.decompress(base64.b64decode("".join(re.findall(r"'([^']*)'", body))))
    assert hashlib.sha256(raw).hexdigest()[:12] == h, k
open(out_path, "w", encoding="utf-8", newline="\n").write(out)
print("OK  files=%d  changed=%s  new owner.go hash=%s  bytes=%d" % (len(b), changed, new_hash, len(out.encode())))
