#!/usr/bin/env python3
"""CU 45.1 build (reproducible, no network).

  python3 build.py [previous cu45.ps1 = dist/cu45.ps1] [outdir = dist] [previous installer = dist/computer use]
  (default: rebuild in place from the files already in dist/ after you edited src/cu45.cs or src/cluster.ps1)

Stage 1  dist/cu45.ps1     = everything of the previous CU45 script that comes BEFORE the cluster layer (= CU 44.0, untouched)
                              + src/cu45.cs (C# core, embedded as a here-string) + src/cluster.ps1 (PowerShell cluster layer) + the original last line.
Stage 2  dist/computer use = the paste-in installer: the previous installer's own head/tail (size check, SHA-256, syntax gate, .prev backup, launchers)
                              around the new gzip+base64 payload.
Only src/cu45.cs and src/cluster.ps1 are ever edited; CU 44.0 code is never touched."""
import sys, os, re, gzip, base64, hashlib

here = os.path.dirname(os.path.abspath(__file__))
prev = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, 'dist', 'cu45.ps1')
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, 'dist')
tpl = sys.argv[3] if len(sys.argv) > 3 else os.path.join(here, 'dist', 'computer use')
os.makedirs(out, exist_ok=True)
rd = lambda p: open(p, encoding='utf-8').read()

# ---------------- stage 1
b = rd(prev)
MARK = "# ====================================================================================================================\n# CU 45.0 C# CORE"
MARK2 = "# ====================================================================================================================\n# CU 45.1 C# CORE"
i = b.find(MARK)
if i < 0: i = b.find(MARK2)
assert i > 0, 'cluster layer marker not found in the previous script'
base = b[:i]
tail = "if ($env:CU_NOMAIN -ne '1') { Start-CU -Task ($args -join ' ') }"
assert b.rstrip().endswith(tail), 'unexpected end of previous script'
lines = base.split('\n')
for k in (1, 2):   # the two header comment lines
    lines[k] = lines[k].replace('CU 45.0', 'CU 45.1')
base = '\n'.join(lines)
cs = rd(os.path.join(here, 'src/cu45.cs')); cl = rd(os.path.join(here, 'src/cluster.ps1'))
assert "\n'@" not in cs
res = base + "# ====================================================================================================================\n# CU 45.1 C# CORE (compiled once by CU43-Compile, cached): wire crypto, discovery, scheduler hub, slave agent\n$script:C45Cs = @'\n" + cs + "\n'@\n" + cl + "\n" + tail + "\n"
src = res.encode('utf-8')
open(os.path.join(out, 'cu45.ps1'), 'wb').write(src)
print('cu45.ps1 bytes', len(src))

# ---------------- stage 2
sha = hashlib.sha256(src).hexdigest().upper()
b64 = base64.b64encode(gzip.compress(src, 9, mtime=0)).decode()
pl = [b64[k:k + 240] for k in range(0, len(b64), 240)]
ol = rd(tpl).split('\n')
i0 = next(k for k, l in enumerate(ol) if l.startswith("$b64 = @'"))
i1 = next(k for k, l in enumerate(ol) if l.strip() == "'@" and k > i0)
head = '\n'.join(ol[:i0 + 1]); tl = '\n'.join(ol[i1:])
whole = head + '\n' + '\n'.join(pl) + '\n' + tl
m = re.search(r"unpacks CU 45\.\d \((\d+) bytes\)", head); old_size = m.group(1)
m = re.search(r"\$clean\.Length -ne (\d+)", tl); old_b64 = m.group(1)
m = re.search(r"\$sha -ne '([0-9A-F]{64})'", tl); old_sha = m.group(1)
whole = whole.replace(old_size, str(len(src))).replace(old_b64, str(len(b64))).replace(old_sha, sha)
whole = whole.replace('CU 45.0', 'CU 45.1').replace("version = '45.0'", "version = '45.1'")
whole = re.sub(r"Write-Host 'New in 45\.\d:[^\n]*\n", "Write-Host 'New in 45.1: you can now say it in plain words - e.g. \"在主机新建记事本...,在从机新建记事本...\" - and the master sends each part to the right PC (rule based, no extra LLM call). Main PC: /cluster init  -> pair code.  Other PCs: /cluster join <code>.  /cluster who | /cluster nodes | /all | /on | /par | /solo | /test45   (CU45=off = exactly 44.0)' -ForegroundColor DarkGray\n", whole)
open(os.path.join(out, 'computer use'), 'w', encoding='utf-8', newline='\n').write(whole)
print('installer bytes', len(whole.encode()), 'sha', sha[:12], 'b64', len(b64))
