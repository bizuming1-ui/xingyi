#!/usr/bin/env python3
"""Build the installer "computer use" (CU 54.1) from the CU 54.0 installer.   python3 tools/build_cu541.py "computer use" "computer use.new"

CU 54.1 = CU 54.0 + ONE policy change, 6 anchored one-line patches, all inside the CU 54 layer:
   a slave is allowed to use the Kaggle clone voice when `xl voice` (xingyi-link) has marked THIS computer (file  <CU data dir>\\voice-here.flag
   whose first field is this computer's fingerprint) or when CU54_VOICE=here.  Everything else (CU54=off, CU54_VOICE=off, owner binding on Kaggle) is unchanged.
Verified here: the rebuilt CU 53.0 / 52.0 / 50.0 inside the installer still have the SHA-256 the installer checks (it checks them itself again on your PC).
Needs `brotli` (pip install brotli) or node.js to (de)compress the payload."""
import sys, re, base64, hashlib, subprocess, os

src_path, out_path = sys.argv[1], sys.argv[2]
raw = open(src_path, encoding='utf-8').read()
m = re.search(r"^\$b64 = @'\n(.*?)\n'@\n", raw, re.S | re.M)
head, b64, tail = raw[:m.start(1)], m.group(1), raw[m.end(1):]

def brotli_dec(b):
    try:
        import brotli; return brotli.decompress(b)
    except ImportError:
        return subprocess.run(['node', '-e', 'const z=require("zlib");const c=[];process.stdin.on("data",d=>c.push(d)).on("end",()=>process.stdout.write(z.brotliDecompressSync(Buffer.concat(c))))'], input=b, capture_output=True, check=True).stdout
def brotli_enc(b):
    try:
        import brotli; return brotli.compress(b, quality=11, lgwin=24)
    except ImportError:
        js = 'const z=require("zlib");const c=[];process.stdin.on("data",d=>c.push(d)).on("end",()=>process.stdout.write(z.brotliCompressSync(Buffer.concat(c),{params:{[z.constants.BROTLI_PARAM_QUALITY]:11,[z.constants.BROTLI_PARAM_LGWIN]:24}})))'
        return subprocess.run(['node', '-e', js], input=b, capture_output=True, check=True).stdout

old = brotli_dec(base64.b64decode(re.sub(r'\s', '', b64)))
sha = lambda x: hashlib.sha256(x).hexdigest().upper()
assert sha(old) == re.search(r"\$sha -ne '([0-9A-F]{64})'", tail).group(1), 'input is not the expected CU 54.0 installer'
text = old.decode('utf-8')
LAYER, LAYER_LEN = (int(x) for x in re.search(r"\$text\.Remove\((\d+), (\d+)\)", tail).groups())
assert sha(text[:LAYER].encode() + text[LAYER + LAYER_LEN:].encode()) == re.search(r"\$sha53 -ne '([0-9A-F]{64})'", tail).group(1)

def patch(t, a, b):
    assert t.count(a) == 1, ('anchor not unique/found', a[:70], t.count(a))
    return t.replace(a, b)

lay = text[LAYER:LAYER + LAYER_LEN]
HERE = r'''# CU 54.1: `xl voice` (xingyi-link) marks THIS computer as the place where the clone voice must play, even when it is a slave.
function CU54X-Here {
 try {
  if ($env:CU54_HERE_OFF -eq '1') { return $false }
  if ($env:CU54_VOICE -eq 'here') { return $true }
  $f = Join-Path $script:DataDir 'voice-here.flag'
  if (Test-Path -LiteralPath $f) { return ([IO.File]::ReadAllText($f).Split('|')[0].Trim() -eq (CU54-Fp)) }
 } catch { }
 return $false
}
'''
lay = patch(lay, "function CU54-Allowed {", HERE + "function CU54-Allowed {")
lay = patch(lay, " if ((CU54-Role) -eq 'slave') { return $false }", " if ((CU54-Role) -eq 'slave' -and -not (CU54X-Here)) { return $false }")
lay = patch(lay, "if ((CU54-Role) -eq 'slave') { return 'this PC is a SLAVE' }", "if ((CU54-Role) -eq 'slave' -and -not (CU54X-Here)) { return 'this PC is a SLAVE (run `xl voice` here, or set CU54_VOICE=here, to let it speak with the clone voice)' }")
lay = patch(lay, "Ver = '54.0'; On = $true;", "Ver = '54.1'; On = $true;")
lay = patch(lay, "$script:C54.On = $true; $script:C54.Owner = $true; $env:CU54_VOICE = $null;", "$env:CU54_HERE_OFF = '1'; $script:C54.On = $true; $script:C54.Owner = $true; $env:CU54_VOICE = $null;")
lay = patch(lay, "finally { $script:C54.On = $sv.On;", "finally { $env:CU54_HERE_OFF = $null; $script:C54.On = $sv.On;")
new_text = text[:LAYER] + lay + text[LAYER + LAYER_LEN:]
nb = new_text.encode('utf-8'); d = len(lay) - LAYER_LEN
assert len(new_text) == len(text) + d
# the pristine 53.0 must still come out of the new text
assert sha(new_text[:LAYER].encode() + new_text[LAYER + len(lay):].encode()) == re.search(r"\$sha53 -ne '([0-9A-F]{64})'", tail).group(1)

comp = brotli_enc(nb); assert brotli_dec(comp) == nb
nb64 = base64.b64encode(comp).decode(); lines = [nb64[i:i + 120] for i in range(0, len(nb64), 120)]
def num(t, pat, new): 
    assert len(re.findall(pat, t)) == 1, pat
    return re.sub(pat, new, t)
tail2 = tail
tail2 = num(tail2, r"\$clean\.Length -ne \d+", "$clean.Length -ne %d" % len(nb64))
tail2 = tail2.replace("of 498260 characters", "of %d characters" % len(nb64))
tail2 = num(tail2, r"\$bytes\.Length -ne \d+", "$bytes.Length -ne %d" % len(nb))
tail2 = tail2.replace("of 1469036 bytes", "of %d bytes" % len(nb))
tail2 = num(tail2, r"\$sha -ne '[0-9A-F]{64}'", "$sha -ne '%s'" % sha(nb))
tail2 = num(tail2, r"\$text\.Length -ne \d+", "$text.Length -ne %d" % len(new_text))
tail2 = num(tail2, r"\$text\.Remove\(\d+, \d+\)", "$text.Remove(%d, %d)" % (LAYER, len(lay)))
tail2 = tail2.replace("version = '54.0'", "version = '54.1'").replace("CU 54.0 is already installed", "CU 54.1 is already installed").replace("Verified CU 54.0:", "Verified CU 54.1:").replace("(CU 54.0, sha256 verified", "(CU 54.1, sha256 verified")
tail2 = tail2.replace("Write-Host 'New in 54.0 (deeper, not bigger):", "Write-Host 'New in 54.1: a SLAVE can speak with the clone voice too - run  xl voice  (xingyi-link) on that PC, or set CU54_VOICE=here. Nothing else changed.' -ForegroundColor Cyan\nWrite-Host 'New in 54.0 (deeper, not bigger):", 1)
head2 = re.sub(r"^# CU 54\.0 installer", "# CU 54.1 installer", head, count=1)
open(out_path, 'w', encoding='utf-8', newline='\n').write(head2 + "\n".join(lines) + tail2)
print('OK  script %d -> %d chars (+%d)  payload %d chars  sha %s' % (len(text), len(new_text), d, len(nb64), sha(nb)[:12]))
