#!/usr/bin/env python3
"""Builds the CU 45.0 installer block ("computer use") from dist/cu45.ps1, keeping the 44.0 installer's structure
(size check, SHA-256, syntax gate, .prev backup, launcher) and adding cu45-master / cu45-slave launchers."""
import gzip, base64, hashlib, re, sys, urllib.request
src = open('dist/cu45.ps1', 'rb').read()                      # UTF-8, no BOM, LF
sha = hashlib.sha256(src).hexdigest().upper()
gz = gzip.compress(src, 9, mtime=0)
b64 = base64.b64encode(gz).decode()
lines = [b64[i:i+240] for i in range(0, len(b64), 240)]
old = urllib.request.urlopen('https://raw.githubusercontent.com/bizuming1-ui/xingyi/HEAD/computer%20use').read().decode('utf-8')
ol = old.split('\n')
i0 = next(i for i, l in enumerate(ol) if l.startswith("$b64 = @'"))
i1 = next(i for i, l in enumerate(ol) if l.strip() == "'@" and i > i0)
head, tail = ol[:i0 + 1], ol[i1:]
head = '\n'.join(head); tail = '\n'.join(tail)
# ---- header comments
new_head_comments = """# CU 45.0 installer - paste this WHOLE block into PowerShell 7 (pwsh 7.x) and press Enter.
# CU 45.0 = CU 44.0 (every feature kept) + CLUSTER: the SAME script runs on every PC and works out by itself whether it is the MASTER, a SLAVE or SOLO.
# You give ONE request to the master; it splits it (only when that is worth it), schedules the steps over all PCs (itself included), and merges the results.
# What it does: unpacks CU 45.0 (%d bytes), verifies size + SHA-256, runs a SYNTAX GATE (the script must parse before anything is written),
# keeps a previous 45.x as cu.ps1.prev, writes <LocalAppData>\\cu45\\cu.ps1 + manifest.json + launchers "cu45", "cu45-master", "cu45-slave", then starts it.
# Isolation: your installed CU 44.0 (<LocalAppData>\\cu44\\cu.ps1) and older versions are NOT touched. CU 45.0 keeps using the same DATA folder (key, settings, log) as 44.0
# plus one new file there: cluster.json (node id + pair code). CU45=off = exactly 44.0.  No admin rights.  CU_INSTALL_ONLY=1 = install without starting.
""" % len(src)
head_lines = head.split('\n')
k = next(i for i, l in enumerate(head_lines) if l.startswith('& {'))
head = new_head_comments + '\n'.join(head_lines[k:])
head = head.replace("$b64 = @'", "$b64 = @'")
tail = tail.replace('390748', str(len(b64))).replace('857408', str(len(src)))
tail = re.sub(r"E8388B24E3BC961D0B6160936EBC8CB7AE4CDDFBD655E88FE80266072558A7FE", sha, tail)
tail = tail.replace('CU 44.0', 'CU 45.0').replace('cu44', 'cu45').replace("'44.0'", "'45.0'").replace('44.x', '45.x')
# launchers
launch = r"""
try {
 foreach ($r in @(@('cu45-master', 'master'), @('cu45-slave', 'slave'))) {
  if ($IsWindows) { [IO.File]::WriteAllText((Join-Path $dir ($r[0] + '.cmd')), "@echo off`r`nset CU45_ROLE=$($r[1])`r`n`"$pw`" -NoLogo -NoProfile -ExecutionPolicy Bypass -File `"%~dp0cu.ps1`" %*`r`n") }
  else { $sh2 = Join-Path $dir $r[0]; [IO.File]::WriteAllText($sh2, "#!/bin/sh`nCU45_ROLE=$($r[1]) exec `"$pw`" -NoLogo -NoProfile -File `"$file`" `"`$@`"`n"); [IO.File]::SetUnixFileMode($sh2, [IO.UnixFileMode]'UserRead, UserWrite, UserExecute, GroupRead, GroupExecute, OtherRead, OtherExecute') }
 }
} catch { }
"""
marker = "Write-Host 'New in 45.0:"
m = re.search(r"Write-Host 'New in 4[45]\.0:[^\n]*\n", tail)
assert m, 'banner line not found'
newmsg = "Write-Host 'New in 45.0: CLUSTER - one script, three roles. Main PC: type  /cluster init  (shows a pair code). Other PCs: paste this same script, type  /cluster join <code>.  Then give ONE request to the master: it splits it and uses every PC.  /cluster  /all  /on  /par  /solo  /test45   (CU45=off = exactly 44.0)' -ForegroundColor DarkGray\n"
tail = tail[:m.start()] + launch.lstrip('\n') + newmsg + tail[m.end():]
out = head + '\n' + '\n'.join(lines) + '\n' + tail
open('dist/computer use', 'w', encoding='utf-8', newline='\n').write(out)
print('script bytes', len(src), 'sha', sha[:12], 'b64 chars', len(b64), 'installer bytes', len(out.encode()))
