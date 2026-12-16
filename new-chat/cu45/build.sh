#!/bin/bash
# Builds cu45.ps1 = CU 44.0 (unchanged, extracted from the published installer) + the CU 45.0 cluster layer.
set -e
cd "$(dirname "$0")"
BASE=${1:-/tmp/x/inner.ps1}
OUT=${2:-dist/cu45.ps1}
mkdir -p dist
python3 - "$BASE" "$OUT" <<'PY'
import sys
base,out=sys.argv[1],sys.argv[2]
b=open(base,encoding='utf-8').read()
tail="if ($env:CU_NOMAIN -ne '1') { Start-CU -Task ($args -join ' ') }"
assert b.rstrip().endswith(tail), "unexpected end of base script"
body=b.rstrip()[:-len(tail)]
lines=body.split('\n')
assert lines[0].startswith('#Requires')
hdr=["# CU 45.0 = CU 44.0 (every feature kept, CU45=off = the exact 44.0 behaviour) + CLUSTER: one script, three roles (master / slave / solo). You give ONE request to the master;",
     "#        it splits it, schedules the steps over every PC (itself included), and merges the results. Details: the CU 45.0 section near the end of this file. New: /cluster, /all, /on, /par, /solo, /test45."]
body='\n'.join([lines[0]]+hdr+lines[1:])
cs=open('src/cu45.cs',encoding='utf-8').read()
assert "\n'@" not in cs
cl=open('src/cluster.ps1',encoding='utf-8').read()
res=body+"\n# ====================================================================================================================\n# CU 45.0 C# CORE (compiled once by CU43-Compile, cached): wire crypto, discovery, scheduler hub, slave agent\n$script:C45Cs = @'\n"+cs+"\n'@\n"+cl+"\n"+tail+"\n"
open(out,'w',encoding='utf-8',newline='\n').write(res)
print(len(res.encode()))
PY
