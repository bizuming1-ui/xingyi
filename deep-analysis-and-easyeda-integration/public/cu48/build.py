#!/usr/bin/env python3
"""CU 48.0 build (reproducible, no network).

  python3 build.py [previous cu45.ps1 = dist/cu45.ps1] [outdir = dist] [previous installer = dist/computer use]
  (default: rebuild in place from the files already in dist/ after you edited src/cu45.cs or src/cluster.ps1)

Stage 1  dist/cu45.ps1     = everything of the previous CU45 script that comes BEFORE the cluster layer (= CU 44.0, untouched)
                              + src/cu45.cs (C# core, embedded as a here-string) + src/cluster.ps1 (PowerShell cluster layer) + the original last line.
Stage 2  dist/computer use = the paste-in installer: the previous installer's own head/tail (size check, SHA-256, syntax gate, .prev backup, launchers)
                              around the new gzip+base64 payload.
Only src/cu45.cs and src/cluster.ps1 are ever edited; CU 44.0 code is never touched."""
import sys, os, re, gzip, base64, hashlib
VER = '48.0'
# the ONE edit in the 44.0 part (a single line, applied idempotently): a slash command typed into the WEB chat by a room member is passed to
# CU45-RemoteSlash (which explains why it is ignored and where /cluster join has to be typed) instead of a bare 'ignored'.
HOOK_OLD = "CU-Say '  deck: slash commands are host-only; ignored.' 'Yellow'; Write-Host $prompt"
HOOK_NEW = "if (Get-Command CU45-RemoteSlash -ErrorAction SilentlyContinue) { CU45-RemoteSlash $line } else { CU-Say '  deck: slash commands are host-only; ignored.' 'Yellow' }; Write-Host $prompt"

here = os.path.dirname(os.path.abspath(__file__))
prev = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, 'dist', 'cu45.ps1')
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, 'dist')
tpl = sys.argv[3] if len(sys.argv) > 3 else os.path.join(here, 'dist', 'computer use')
os.makedirs(out, exist_ok=True)
rd = lambda p: open(p, encoding='utf-8').read()

# ---------------- stage 1
b = rd(prev)
MARK = "# ====================================================================================================================\n# CU 45.0 C# CORE"
m0 = re.search(r"# =+\n# CU 4[5678]\.\d C# CORE", b)
i = m0.start() if m0 else -1
assert i > 0, 'cluster layer marker not found in the previous script'
base = b[:i]
tail = "if ($env:CU_NOMAIN -ne '1') { Start-CU -Task ($args -join ' ') }"
assert b.rstrip().endswith(tail), 'unexpected end of previous script'
lines = base.split('\n')
for k in (1, 2):   # the two header comment lines
    lines[k] = re.sub(r'CU 4[5678]\.\d', 'CU ' + VER, lines[k])
base = '\n'.join(lines)
if HOOK_OLD in base: base = base.replace(HOOK_OLD, HOOK_NEW, 1)
assert HOOK_NEW in base, 'deck hook line not found'
assert base.count('CU45-RemoteSlash') == 2
cs = rd(os.path.join(here, 'src/cu45.cs')); cl = rd(os.path.join(here, 'src/cluster.ps1'))
es = rd(os.path.join(here, 'src/eda.cs')); ep = rd(os.path.join(here, 'src/eda.ps1'))
assert "\n'@" not in cs and "\n'@" not in es
res = base + "# ====================================================================================================================\n# CU " + VER + " C# CORE (compiled once by CU43-Compile, cached): wire crypto, discovery, scheduler hub, slave agent\n$script:C45Cs = @'\n" + cs + "\n'@\n" + cl + "\n" + "# ====================================================================================================================\n# CU " + VER + " EDA C# CORE (compiled once by CU43-Compile, cached): built-in EasyEDA bridge (same protocol as the official one)\n$script:C46Cs = @'\n" + es + "\n'@\n" + ep + "\n" + tail + "\n"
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
m = re.search(r"unpacks CU 4[5678]\.\d \((\d+) bytes\)", head); old_size = m.group(1)
m = re.search(r"\$clean\.Length -ne (\d+)", tl); old_b64 = m.group(1)
m = re.search(r"\$sha -ne '([0-9A-F]{64})'", tl); old_sha = m.group(1)
def fix(t):   # only head / tail of the installer are edited, never the payload
    t = t.replace(old_size, str(len(src))).replace(old_b64, str(len(b64))).replace(old_sha, sha)
    t = re.sub(r'CU 4[5678]\.\d', 'CU ' + VER, t)
    t = t.replace('No admin rights.', 'No admin rights needed to run (only the optional /cluster fix on the master asks for the Windows UAC prompt, once).')
    t = re.sub(r"version = '4[5678]\.\d'", "version = '" + VER + "'", t)
    return t
NEW = ("Write-Host 'New in " + VER + ": the sentence open the browser / go to Baidu / enter 嘉立创EDA / new project / draw a schematic is now ONE drawing job done through the EDA API (no more pixel clicking); the web editor pro.lceda.cn/editor is opened by itself when no EDA window exists; the plan is built DETERMINISTICALLY in EDA (library match, grid, named pin wires, power symbols, netlist read-back with short/split check). " \
       "Say it in plain words (\"用嘉立创EDA新建工程，画一个555闪烁LED的原理图和PCB\") or type /eda <request>.  /eda status | doctor | doc <Class.method> | docs | /test48.  CU46=off = exactly 45.3.  CU47_BRIDGE=off = 46.0 behaviour.  CU48_AUTOBUILD=off | CU48_WEB=off.  " \
       "Cluster as before: main PC /cluster init; other PCs, in THEIR OWN PowerShell window: /cluster join <code> <master IP>; /cluster diag | caps | share | fix | nodes | /all | /on | /par | /solo | /test45' -ForegroundColor DarkGray\n")
head = re.sub(r"Write-Host 'New in 4[5678]\.\d:[^\n]*\n", lambda m: NEW, fix(head) + '\n')[:-1]
tl = re.sub(r"Write-Host 'New in 4[5678]\.\d:[^\n]*\n", lambda m: NEW, fix(tl) + '\n')[:-1]
whole = head + '\n' + '\n'.join(pl) + '\n' + tl
open(os.path.join(out, 'computer use'), 'w', encoding='utf-8', newline='\n').write(whole)
print('installer bytes', len(whole.encode()), 'sha', sha[:12], 'b64', len(b64))
