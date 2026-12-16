import re
src = open('/tmp/xy/cu47/src/eda.ps1', encoding='utf-8').read()
def rep(old, new, count=1):
    global src
    assert src.count(old) >= 1, 'NOT FOUND: ' + old[:80]
    src = src.replace(old, new, count)

# ---- 1. JS helpers
h48 = open('/tmp/xy/c48/h48.js', encoding='utf-8').read().rstrip('\n')
rep("return out}};\n'@", "return out},\n" + h48 + "};\n'@")
rep("nets:async()=>{try{return await eda.sch_Netlist.getNetlist()}catch(e){return 'netlist error: '+String(e&&e.message||e)}},", "nets:async()=>H.netmap(),")

# ---- 2. system prompt: new fact 8 + helper list
rep("H.toPcb() = save the schematic, open the PCB document and importChanges().",
    "H.toPcb() = save the schematic, open the PCB document and importChanges(); H.build(spec) = the whole schematic in ONE call (see FACT 8); H.netmap() = {nets:{NAME:['R1-1','U1-8']}} read from the Protel2 netlist.")
rep("7 Never repeat a failing call unchanged:",
    "8 SCHEMATIC = H.build(spec) (deterministic, preferred): spec={parts:[{ref:'U1',search:'NE555',value:'',supplierId:'C..(optional)'}],nets:['VCC: U1.8 U1.4 R1.1','GND: U1.1 C1.2']} (a net member = designator.pinNumber or designator.pinName). It searches the library (best match), places the parts on a tidy grid, sets designators, draws a SHORT wire carrying the net name from every listed pin (wires with the same net name ARE connected; this is the safe way - never draw long wires between parts, overlapping wires of different nets are silently shorted), adds Power/Ground symbols for VCC/GND/+5V/3V3..., saves, reads the netlist back and returns {ok,errors,warnings,unconnectedPins,verify:{ok,problems},placed}. HISTORY turn 0 AUTOBUILD may already hold such a report of the plan: fix ONLY what it lists (wrong library part -> delete it and H.place the right one, then H.wire stubs; wrong pin -> a stub with H.wire; never place a designator twice). To add parts later call H.build({keepPage:true,parts:[only the new ones],nets:[only the pins of the new parts]}). DONE needs verify.ok==true or your own H.netmap() read-back proving every net.\n7 Never repeat a failing call unchanged:")

# ---- 3. plan prompt
rep('"parts":[{\\"ref\\":\\"U1\\",\\"role\\":\\"what it is\\",\\"search\\":\\"library search keyword e.g. NE555 or 0603 10k resistor\\",\\"value\\":\\"10k\\"}]'.replace('\\"','"') if False else '"parts":[{"ref":"U1","role":"what it is","search":"library search keyword e.g. NE555 or 0603 10k resistor","value":"10k"}]',
    '"parts":[{"ref":"U1","role":"what it is","search":"library search keyword e.g. NE555 or 0603 10k resistor","value":"10k","supplierId":"LCSC number like C1525 only if you are sure"}]')
rep("Max 40 parts. Do not ask questions.",
    "Max 40 parts. Net names: VCC, GND, +5V, 3V3 for power (they become power symbols). EVERY pin that is used must appear in a net, written as designator.pinNumber (resistors, capacitors, LEDs: pins 1 and 2; an LED: 1 = cathode K, 2 = anode A; polarised parts: check the datasheet order). Pins that are not listed stay unconnected. Do not ask questions.")

# ---- 4. intent
i0 = src.index("function EDA-Intent([string]$t) {")
i1 = src.index("function EDA-Json([string]$s) {")
new_intent = r'''function EDA-Intent([string]$t) {
 # 48.0: "open the browser, go to Baidu, enter 嘉立创EDA, new project, draw a schematic" IS a drawing job (46.0/47.0 refused it because of the word "browser" and fell back to clicking pixels).
 #       Still left to the engine: searching / downloading / installing / "how to ..." questions, and anything that does not name 嘉立创EDA/EasyEDA.
 if (-not $t -or $env:CU46_EDA -eq 'off') { return $false }
 $t = EDA-Raw $t
 if ($t -match '(?i)^\s*/?eda\s*[:：]\s*\S') { return $true }
 if ($t.StartsWith('/')) { return $false }
 $prod = '(?i)嘉立创\s*EDA|立创\s*EDA|\bEasyEDA\b|\bJLC\s*EDA\b|\bLCEDA\b|\bEDA\b\s*(?:专业版|Pro\b)'
 $act = '(?i)画|绘制|新建\s*(?:一个|1个)?(?:工程|项目)|创建\s*(?:一个|1个)?(?:工程|项目)|建立\s*(?:一个|1个)?(?:工程|项目)|原理图|\bPCB\b|schematic|\bdraw|new project|create (?:a )?project|layout|netlist|封装库'
 $draw = '(?i)画|绘制|新建\s*(?:一个|1个)?(?:工程|项目)|创建\s*(?:一个|1个)?(?:工程|项目)|建立\s*(?:一个|1个)?(?:工程|项目)|\bdraw|new project|create (?:a )?project|design a'
 $hard = '(?i)下载|教程|安装|卸载|怎么|如何|怎样|画法|讲解|介绍|区别|价格|多少钱|注册|tutorial|download|install|how to|what is'
 $soft = '(?i)搜索|百度|浏览器|网页|网站|browser|search'
 if (($t -notmatch $prod) -or ($t -notmatch $act) -or ($t -match $hard)) { return $false }
 if ($t -match $soft) { return ($t -match $draw) }
 return $true
}
'''
src = src[:i0] + new_intent + src[i1:]

# ---- 5. open web + spec builder (before EDA-Json)
newfn = r'''function EDA-OpenWeb([string]$request) {
 # 48.0: the browser version of 嘉立创EDA 专业版 (pro.lceda.cn/editor) has the same top menu "API Gateway", so when no EDA window exists on this PC the bridge is served by a browser tab: open it.
 $c = $script:C46
 if ($env:CU48_WEB -eq 'off') { return $false }
 if (@(EDA-ProcInfo).Count) { return $false }
 if ($c.WebOpened -and ([DateTime]::Now - $c.WebOpened).TotalMinutes -lt 3) { return $false }
 $url = 'https://pro.lceda.cn/editor'; if ($env:CU48_WEB_URL) { $url = $env:CU48_WEB_URL }
 try { Start-Process $url; $c.WebOpened = [DateTime]::Now; CU-Say ('  [eda] no 嘉立创EDA window on this PC - opening the web editor in your browser: ' + $url) 'Cyan'; return $true }
 catch { CU-Say ('  [eda] could not open the browser (' + (CU-Cut $_.Exception.Message 100) + ') - open 嘉立创EDA 专业版 yourself.') 'Yellow'; return $false }
}
function EDA-Spec($plan) {
 # 48.0: the plan (parts + nets) as the spec of the in-EDA deterministic builder H.build
 $parts = @()
 foreach ($p in @($plan.parts)) {
  if (-not $p -or -not $p.ref) { continue }
  $o = [ordered]@{ ref = [string]$p.ref; search = [string]$p.search; value = [string]$p.value; role = [string]$p.role }
  if ($p.supplierId -and ([string]$p.supplierId) -match '^C\d+$') { $o.supplierId = [string]$p.supplierId }
  $parts += [pscustomobject]$o
 }
 if (-not $parts.Count) { return $null }
 $nets = @()
 foreach ($n in @($plan.nets)) {
  if ($n -is [string]) { $nets += $n }
  elseif ($n -and $n.name -and $n.pins) { $nets += ([string]$n.name + ': ' + (@($n.pins) -join ' ')) }
 }
 if (-not $nets.Count) { return $null }
 return (@{ parts = $parts; nets = $nets } | ConvertTo-Json -Depth 6 -Compress)
}
function EDA-BuildNote($r) {
 # compact, model-friendly summary of an H.build report
 if (-not $r.ok) { return ('H.build crashed: ' + (CU-Cut $r.error 400)) }
 $rep = EDA-Json $r.result; if (-not $rep) { return (CU-Cut $r.result 900) }
 $pl = (@($rep.placed) | ForEach-Object { [string]$_.ref + '=' + (CU-Cut ([string]$_.part) 40) }) -join '; '
 $s = 'ok=' + $rep.ok + '; placed: ' + $pl
 if (@($rep.errors).Count) { $s += '; ERRORS: ' + ((@($rep.errors) | Select-Object -First 8) -join ' | ') }
 if (@($rep.warnings).Count) { $s += '; warnings: ' + ((@($rep.warnings) | Select-Object -First 4) -join ' | ') }
 if ($rep.verify -and -not $rep.verify.ok) { $s += '; VERIFY: ' + ((@($rep.verify.problems) | Select-Object -First 8) -join ' | ') }
 if (@($rep.unconnectedPins).Count) { $s += '; unconnected pins: ' + ((@($rep.unconnectedPins) | Select-Object -First 12) -join ' ') }
 return (CU-Cut $s 1700)
}
'''
rep("function EDA-Json([string]$s) {", newfn + "function EDA-Json([string]$s) {")

# ---- 6. EDA-Run changes
rep("if (-not ($pr -and $pr.Connected)) { $pr = EDA-Wait 75 }", "if (-not ($pr -and $pr.Connected)) { [void](EDA-OpenWeb $request); $pr = EDA-Wait 90 }")
auto = r'''  # 48.0: the plan's parts and nets are built DETERMINISTICALLY inside EDA (library search -> grid placement -> short named wires from every pin -> netlist read-back); the model only repairs what the report flags
  if ($first -eq 'bootstrap' -and [bool]$plan.doSchematic -and $env:CU48_AUTOBUILD -ne 'off') {
   $sj = $null; try { $sj = EDA-Spec $plan } catch { }
   if ($sj) {
    CU-Say ('  [eda] building the schematic from the plan (' + @($plan.parts).Count + ' parts) ...') 'Cyan'
    $r = EDA-Exec ('return await H.build(' + $sj + ');') 170 $true 25
    $note = EDA-BuildNote $r
    $hist.Add('turn 0 AUTOBUILD (H.build of the plan) ' + $note)
    if ($r.ok) { $rep = EDA-Json $r.result; $good = [bool]($rep -and $rep.ok); if ($good -and -not [bool]$plan.doPcb) { $everOk = $true; $okLast = $true } elseif (-not $good) { $okLast = $false }; CU-Say ('  [eda] ' + $(if ($good) { 'schematic built and verified against the netlist' } else { 'schematic built, the report lists points to repair' })) $(if ($good) { 'Green' } else { 'Yellow' }) }
    else { CU-Say ('  [eda] auto-build problem: ' + (CU-Cut $r.error 160)) 'Yellow' }
    $notes = CU-Cut ('AUTOBUILD: ' + $note) 900
   }
  }
'''
rep("  $max = 40; try {", auto + "  $max = 40; try {")

# ---- 7. wait text
rep("  if ($stage -eq 0) { $stage = 1; CU-Say",
    "  if ($stage -eq 0 -and $c.WebOpened) { $stage = 1; CU-Say '  [eda] web editor opened: log in at pro.lceda.cn if asked; the extension \"Run API Gateway\" must be installed with 允许外部交互 ticked; if Chrome/Edge asks to \"access devices on your local network\" click 允许. It connects 3~30 s after the editor has loaded (top menu API Gateway -> 重新连接 = immediate).' 'Yellow' }\n  elseif ($stage -eq 0) { $stage = 1; CU-Say")
rep("no 嘉立创EDA / EasyEDA process was found on THIS PC. In a cluster every PC needs its own EDA: open 嘉立创EDA 专业版 on '",
    "no 嘉立创EDA / EasyEDA window was found on THIS PC (desktop client or a browser tab on pro.lceda.cn/editor). In a cluster every PC needs its own EDA: open 嘉立创EDA 专业版 on '")

# ---- 8. versions + commands
src = src.replace('CU 47.0', 'CU 48.0')
rep("Ver = '47.0'", "Ver = '48.0'")
src = src.replace("^/test4[67]\\b", "^/test4[678]\\b") if "^/test4[67]\\b" in src else src
assert '^/test4[678]' in src, 'test regexp'
rep("(eda|test46|test47)", "(eda|test46|test47|test48)")
rep("CU46=off = exactly 45.3.   CU47_BRIDGE=off = no eager start (46.0 behaviour).", "CU46=off = exactly 45.3.   CU47_BRIDGE=off = no eager start (46.0 behaviour).   CU48_AUTOBUILD=off = no deterministic schematic builder, CU48_WEB=off = never open the web editor by itself.")
rep("# Commands: /eda [status|doctor", "# 48.0: (1) \"open the browser ... 嘉立创EDA ... draw\" is now an EDA job (was refused -> pixel clicking); (2) the web editor pro.lceda.cn/editor is opened when no EDA window exists; (3) H.build builds the plan's schematic DETERMINISTICALLY (library match, grid, pin stubs carrying net names, power symbols, Protel2 netlist read-back + short/split check) and the model only repairs the report.\n# Commands: /eda [status|doctor")

rep('"doSchematic":true,"doPcb":false}\'', '"doSchematic":true,"doPcb":true}\'')
# ---- 9. self-test additions
rep("'eda: 画一个LED电路')\n", "'eda: 画一个LED电路', '打开一个浏览器，进入百度，进入嘉立创EDA专业版，新建一个工程，绘制一个简单的电路原理图', '打开浏览器进入嘉立创EDA专业版，画一个555闪烁灯的原理图')\n")
rep("'用Excel画一个图表')", "'用Excel画一个图表', '打开浏览器，进入百度，搜索嘉立创EDA原理图怎么画', '打开浏览器搜索嘉立创EDA原理图', '打开浏览器进入嘉立创EDA专业版官网')")
extra = r'''  $pl = [pscustomobject]@{ parts = @([pscustomobject]@{ ref = 'U1'; search = 'NE555'; value = ''; role = 'timer'; supplierId = 'C1525' }, [pscustomobject]@{ ref = 'R1'; search = '0603 10k'; value = '10k'; role = 'r' }); nets = @('VCC: U1.8 R1.1', [pscustomobject]@{ name = 'GND'; pins = @('U1.1', 'R1.2') }) }
  $spj = EDA-Spec $pl
  $all = (CU45-Check 'build: the plan becomes the spec of H.build (parts, supplier id kept, both net notations)' ($spj -match '"ref":"U1"' -and $spj -match '"supplierId":"C1525"' -and $spj -match '"GND: U1.1 R1.2"' -and $spj -match '"nets":\["VCC: U1.8 R1.1"' -and $spj -notmatch '"supplierId":"C1525".*"supplierId"') $spj) -and $all
  $all = (CU45-Check 'build: the JS helper carries the deterministic builder, the netlist parser and the checker' ($script:C46H -match 'build:async' -and $script:C46H -match 'netmap:async' -and $script:C46H -match "getNetlist\('Protel2'\)" -and $script:C46H -match 'check:\(exp,nl\)')) -and $all
  $all = (CU45-Check 'web editor: with no EDA window the browser version is the fallback (command exists; CU48_WEB=off disables)' ((Get-Command EDA-OpenWeb -ErrorAction SilentlyContinue) -and (Get-Command EDA-Run).ScriptBlock.ToString() -match 'EDA-OpenWeb' -and (Get-Command EDA-Run).ScriptBlock.ToString() -match 'H\.build')) -and $all
'''
rep("  # docs (only when a local copy exists)", extra + "  # docs (only when a local copy exists)")
open('/tmp/xy/c48/eda48.ps1', 'w', encoding='utf-8').write(src)
open('/tmp/xy/c48/src/eda.ps1', 'w', encoding='utf-8').write(src)
print('patched', len(src))
