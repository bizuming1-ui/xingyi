
# ====================================================================================================================
# CU 47.0 EDA LAYER (deeper than 46.0, not bigger). The AI drives the desktop 嘉立创EDA 专业版 (EasyEDA Pro) THROUGH ITS OWN JAVASCRIPT API instead of clicking pixels:
#   new project -> board -> schematic -> parts from the library -> nets -> PCB (import, outline, auto layout, auto route, DRC) -> save.
#   BRIDGE   a built-in C# bridge (same protocol as the official easyeda-api-skill: ports 49620-49629, WS /eda, POST /execute) on PLAIN TCP SOCKETS (no HTTP.sys).
#            47.0: it starts WITH CU (every PC: master and slaves), not at the first EDA request - so the extension "Run API Gateway" always finds it
#            (46.0 started it lazily: EDA toasted "Bridge not found" until the first drawing request). A supervisor re-binds it if it ever stops answering.
#            An already running official bridge is reused. No Node.js / npm. Every probe/request ignores system proxies (Clash & co.).
#   DOCTOR   /eda doctor explains in plain words why EDA is not connected (port taken, excluded port range, EDA not running, extension never knocked, ...).
#   AGENT    plan (spec, parts, nets) -> deterministic project bootstrap -> loop { LLM writes JS | looks up the official API docs | runs it | reads the result } -> verified DONE.
#            47.0: JS helpers for pins / placing / wiring / schematic->PCB; requests wait for the extension to reconnect instead of failing; a result that was in flight when
#            the link dropped is still delivered (the extension re-sends it).
#   CLUSTER  every PC runs its OWN bridge for its OWN EDA; the PC advertises the tag "eda"; "在主机...，在从机..." sends each board to one PC.
#   SAFE     only text that clearly asks for an EDA drawing job is taken (product word + drawing verb, no browser/search words); everything else is the untouched engine.
#            CU46=off = exactly 45.3.   CU47_BRIDGE=off = no eager start (46.0 behaviour).   /eda <request>  forces it.
# Commands: /eda [status|doctor|<request>|doc <q>|js <code>|bridge|restart|windows|use <id>|docs|stop]   /test47 (/test46)   Env: CU46=off  CU46_EDA=off  CU47_BRIDGE=off  CU46_TURNS=40  CU46_DOCS=<easyeda-api folder>
# ====================================================================================================================
$script:C46 = @{ Ver = '47.0'; On = (($env:CU46 -ne 'off') -and ($env:CU44 -ne 'off')); Bridge = $null; Port = 0; Http = $null; DocJob = $null; DocIdx = $null; DocDir = ''; InAgent = $false; Stop = $false; Ok = $false }
$script:C46O = @{}
foreach ($n46 in 'CU-Run', 'CUV-ReadTask') { $script:C46O[$n46] = (Get-Item -LiteralPath ('function:' + $n46)).ScriptBlock }
$script:C46O['Inner'] = $script:C45O['CU-Run']
$script:C46O['Start-CU'] = (Get-Item -LiteralPath 'function:Start-CU').ScriptBlock

# JavaScript helpers that are put in front of every code block (no comments: the bridge may flatten the code to one line)
$script:C46H = @'
const H={sleep:(ms)=>new Promise(r=>setTimeout(r,ms)),
pick:(d,ks)=>{const o={};for(const k of ks){const v=d&&d[k];if(v!==undefined&&v!==null)o[k]=(typeof v==='object')?JSON.stringify(v).slice(0,120):v}return o},
find:async(keys,n)=>Promise.all(keys.map(async k=>{try{const r=await eda.lib_Device.search(k,undefined,undefined,undefined,n||5);return {key:k,items:(r||[]).slice(0,n||5).map(d=>H.pick(d,['uuid','libraryUuid','name','supplierId','supplier','manufacturer','manufacturerId','description','footprint','classification']))}}catch(e){return {key:k,error:String(e&&e.message||e)}}})),
where:async()=>({project:await eda.dmt_Project.getCurrentProjectInfo(),doc:await eda.dmt_SelectControl.getCurrentDocumentInfo()}),
keys:(o)=>o?Array.from(new Set(Object.getOwnPropertyNames(Object.getPrototypeOf(o)).concat(Object.keys(o)))):[],
mm2mil:(mm)=>mm/0.0254,mm2sch:(mm)=>mm/0.254,
pins:async(id)=>{const ps=(await eda.sch_PrimitiveComponent.getAllPinsByPrimitiveId(id))||[];return ps.map(p=>{const g=(a,b)=>{try{if(typeof p['getState_'+a]==='function')return p['getState_'+a]()}catch(e){}return p[b]};return {number:g('PinNumber','pinNumber'),name:g('PinName','pinName'),x:g('X','x'),y:g('Y','y'),rot:g('Rotation','rotation')}})},
place:async(item,x,y,des,rot)=>{const c=await eda.sch_PrimitiveComponent.create(item,x,y,'',rot||0,false,true,true);const id=c.getState_PrimitiveId();let m;if(des){try{await eda.sch_PrimitiveComponent.modify(id,{designator:des})}catch(e){m=String(e&&e.message||e)}}return {id,designator:des,modifyError:m,pins:await H.pins(id)}},
wire:async(net,pts)=>eda.sch_PrimitiveWire.create(pts,net),
nets:async()=>{try{return await eda.sch_Netlist.getNetlist()}catch(e){return 'netlist error: '+String(e&&e.message||e)}},
toPcb:async()=>{const out={};try{out.schSaved=await eda.sch_Document.save()}catch(e){out.schSaveError=String(e&&e.message||e)}const pcbs=(await eda.dmt_Pcb.getAllPcbsInfo())||[];if(!pcbs.length)return {error:'the board has no PCB document'};out.tab=await eda.dmt_EditorControl.openDocument(pcbs[0].uuid);try{await eda.dmt_EditorControl.activateDocument(out.tab)}catch(e){out.activateError=String(e&&e.message||e)}await H.sleep(1000);out.imported=await eda.pcb_Document.importChanges();return out}};
'@

# ---------------------------------------------------------------- bridge client
function EDA-Core {
 [void][System.Net.Sockets.TcpListener]; [void][System.Net.WebSockets.WebSocket]; [void][System.Text.Json.JsonDocument]
 return [bool](CU43-Compile $script:C46Cs 'CU47.Bridge')
}
function EDA-Http {
 # UseProxy = $false: a system proxy (Clash, V2Ray, a company proxy ...) must never sit between CU and 127.0.0.1
 $c = $script:C46
 if (-not $c.Http) { $h = [Net.Http.HttpClientHandler]::new(); $h.UseProxy = $false; $c.Http = [Net.Http.HttpClient]::new($h); $c.Http.Timeout = [TimeSpan]::FromMinutes(35) }
 return $c.Http
}
function EDA-ProbeRows {
 # every port of the range at the same time, raw sockets: state = free | bridge | other | timeout
 if (-not (EDA-Core)) { return @() }
 $o = @(); foreach ($s in [CU47.Bridge]::ProbeAll(900)) { $q = ([string]$s).Split('|', 3); $o += [pscustomobject]@{ Port = [int]$q[0]; State = [string]$q[1]; Json = [string]$q[2] } }
 return $o
}
function EDA-Probe {
 # a bridge WITH a connected EDA window wins
 $found = @()
 foreach ($r in (EDA-ProbeRows)) {
  if ($r.State -ne 'bridge') { continue }
  try {
   $j = $r.Json | ConvertFrom-Json
   $kn = -1; if ($null -ne $j.knocks) { $kn = [long]$j.knocks }
   $ms = -1; if ($null -ne $j.msSinceKnock) { $ms = [long]$j.msSinceKnock }
   $found += [pscustomobject]@{ Port = $r.Port; Connected = [bool]$j.edaConnected; Windows = [int]$j.edaWindowCount; Active = [string]$j.activeWindowId; Impl = [string]$j.impl; Knocks = $kn; MsSinceKnock = $ms }
  } catch { }
 }
 if (-not $found.Count) { return $null }
 $w = @($found | Where-Object { $_.Connected })
 if ($w.Count) { return $w[0] }
 return $found[0]
}
function EDA-StartBridge {
 $c = $script:C46
 if ($c.Bridge) { return $c.Bridge.Port }
 if (-not (EDA-Core)) { throw 'the built-in EDA bridge did not compile' }
 $b = [CU47.Bridge]::new(); if ($env:CU47_ORIGINS -eq 'any') { $b.AllowOrigins = $true }
 $port = $b.Start()
 if ($port -lt 1) { $err = $b.LastError; $b.Dispose(); throw ('cannot listen on any port 49620-49629 (' + $err + ') - /eda doctor explains') }
 $b.Supervise(); $c.Bridge = $b; $c.Port = $port
 return $port
}
function EDA-StopBridge {
 $c = $script:C46
 if ($c.Bridge) { try { $c.Bridge.Dispose() } catch { } }
 $c.Bridge = $null; $c.Port = 0
}
function EDA-ProcInfo {
 # is the EDA desktop client running on this PC? (lceda-pro.exe / easyeda-pro.exe ...)
 try { return @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '(?i)lceda|easyeda|jlceda' -or $_.MainWindowTitle -match '嘉立创EDA|立创EDA|EasyEDA' } | Select-Object -First 4 | ForEach-Object { $_.ProcessName + '#' + $_.Id }) } catch { return @() }
}
function EDA-Tag {
 # what the cluster master learns about this PC
 $t = @(); $c = $script:C46
 if (-not $c.On) { return $t }
 try { if ((EDA-ProcInfo).Count -or ($c.Bridge -and $c.Bridge.WindowCount -gt 0)) { $t += 'eda' } } catch { }
 return $t
}
function EDA-Wait([int]$sec = 75) {
 # waits for the EDA extension to connect (it retries by itself: 3 s .. 30 s backoff); returns the probe result or $null
 $c = $script:C46; $t0 = [DateTime]::Now; $stage = 0
 while ($true) {
  $pr = EDA-Probe
  if ($pr) { $c.Port = $pr.Port; if ($pr.Connected) { return $pr } }
  $el = ([DateTime]::Now - $t0).TotalSeconds
  if ($el -ge $sec) { return $null }
  if ($stage -eq 0) { $stage = 1; CU-Say '  [eda] waiting for 嘉立创EDA (open it; the extension "Run API Gateway" connects by itself, top menu "API Gateway" -> 重新连接 makes it immediate) ...' 'Yellow' }
  elseif ($stage -eq 1 -and $el -ge 12) {
   $stage = 2
   if ($pr -and $pr.Knocks -eq 0) { CU-Say '  [eda] the extension has not knocked on the bridge yet. Is 嘉立创EDA 专业版 open, "Run API Gateway" installed with "允许外部交互" ticked, and not stopped (API Gateway menu)?' 'Yellow' }
   elseif ($pr -and $pr.Knocks -gt 0) { CU-Say ('  [eda] the extension knocked ' + $pr.Knocks + ' time(s) but is not registered yet - give it a few seconds, or API Gateway -> 重新连接.') 'Yellow' }
  }
  Start-Sleep -Milliseconds 600
 }
}
function EDA-Ensure([int]$waitSec = 0) {
 $c = $script:C46; $pr = EDA-Probe
 if (-not $pr) {
  $port = EDA-StartBridge; CU-Say ('  [eda] built-in bridge listening on 127.0.0.1:' + $port) 'Cyan'; $pr = EDA-Probe
 } else { $c.Port = $pr.Port }
 if ($pr -and $pr.Connected) { return $pr }
 if ($waitSec -gt 0) { return (EDA-Wait $waitSec) }
 return $pr
}
function EDA-Exec([string]$code, [int]$timeoutSec = 120, [bool]$helpers = $true, [int]$waitWindowSec = 0) {
 $c = $script:C46
 if ($c.Bridge) { $c.Port = $c.Bridge.Port }
 if (-not $c.Port) { return @{ ok = $false; error = 'no bridge'; result = '' } }
 $full = if ($helpers) { $script:C46H + $code } else { $code }
 $body = (@{ code = $full; timeoutMs = ($timeoutSec * 1000); waitForWindowMs = ($waitWindowSec * 1000) } | ConvertTo-Json -Compress)
 $txt = ''; $err = ''
 for ($try = 1; $try -le 2; $try++) {
  $sc = [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json')
  $cts = [Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds($timeoutSec + $waitWindowSec + 20)); $err = ''
  try { $r = (EDA-Http).PostAsync(('http://127.0.0.1:' + $c.Port + '/execute'), $sc, $cts.Token).GetAwaiter().GetResult(); $txt = $r.Content.ReadAsStringAsync().GetAwaiter().GetResult(); break }
  catch {
   $err = $_.Exception.Message
   if ($try -eq 1) { try { $pr = EDA-Ensure 0; if ($pr) { $c.Port = $pr.Port } } catch { } }   # the bridge was gone: find it again / start it again, then retry once
  }
 }
 if ($err) { return @{ ok = $false; error = ('bridge unreachable: ' + $err); result = '' } }
 try {
  $d = [System.Text.Json.JsonDocument]::Parse($txt); $root = $d.RootElement; $el = [System.Text.Json.JsonElement]::new()
  $okv = $false; if ($root.TryGetProperty('success', [ref]$el)) { $okv = ($el.ValueKind -eq 'True') }
  if ($okv) { $res = 'null'; if ($root.TryGetProperty('result', [ref]$el)) { $res = $el.GetRawText() }; $d.Dispose(); return @{ ok = $true; error = ''; result = $res } }
  $er = 'unknown error'; if ($root.TryGetProperty('error', [ref]$el)) { $er = $el.ToString() }; $d.Dispose()
  return @{ ok = $false; error = $er; result = '' }
 } catch { return @{ ok = $false; error = ('bad bridge answer: ' + (CU-Cut $txt 200)); result = '' } }
}

# ---------------------------------------------------------------- eager start (47.0) + doctor
function EDA-AutoStart {
 # called by Start-CU on EVERY PC (master, slaves, solo): the bridge is up before the user even opens 嘉立创EDA
 $c = $script:C46
 if (-not $c.On -or $env:CU47_BRIDGE -eq 'off' -or $env:CU46_EDA -eq 'off') { return }
 try {
  $pr = EDA-Probe
  if ($pr) { $c.Port = $pr.Port; CU-Say ('  [eda] 嘉立创EDA bridge already running on port ' + $pr.Port + $(if ($pr.Impl) { ' (' + $pr.Impl + ')' } else { ' (official)' }) + ' - reusing it' + $(if ($pr.Connected) { '; EDA is connected.' } else { '; waiting for EDA.' })) 'Cyan'; return }
  $port = EDA-StartBridge
  CU-Say ('  [eda] bridge ready on 127.0.0.1:' + $port + '  -  open 嘉立创EDA 专业版: its extension "Run API Gateway" connects by itself.   /eda status | /eda doctor') 'Cyan'
 } catch { CU-Say ('  [eda] bridge not started: ' + (CU-Cut $_.Exception.Message 160)) 'Yellow' }
}
function Start-CU {
 param([string]$Task = '')
 $c = $script:C46
 if ($c.On -and -not $Task.Trim() -and -not [Console]::IsInputRedirected) { try { EDA-AutoStart } catch { } }
 try { & $script:C46O['Start-CU'] -Task $Task }
 finally { try { EDA-StopBridge } catch { } }
}
function EDA-Doctor([switch]$Quiet) {
 # why is EDA not connected? Every finding is one line; the return value is @{ Ok; Lines }
 $c = $script:C46; $L = [System.Collections.Generic.List[string]]::new(); $bad = $false
 $add = { param($t, $k) $L.Add($k + ' ' + $t); if (-not $Quiet) { CU-Say ('  ' + $t) $(if ($k -eq '[ ok ]') { 'Green' } elseif ($k -eq '[warn]') { 'Yellow' } elseif ($k -eq '[FAIL]') { 'Red' } else { 'Gray' }) } }
 if (-not $Quiet) { CU-Say '  [eda] doctor: checking the whole chain  CU -> bridge -> extension -> 嘉立创EDA' 'Cyan' }
 & $add ('PowerShell ' + $PSVersionTable.PSVersion + ' on ' + [Runtime.InteropServices.RuntimeInformation]::OSDescription) '[info]'
 $rows = @(EDA-ProbeRows)
 $mine = if ($c.Bridge) { [int]$c.Bridge.Port } else { 0 }
 $bridges = @($rows | Where-Object { $_.State -eq 'bridge' })
 $others = @($rows | Where-Object { $_.State -eq 'other' -or $_.State -eq 'timeout' })
 foreach ($o in $others) {
  $who = ''
  if ($script:Win) { try { $cn = Get-NetTCPConnection -LocalPort $o.Port -State Listen -ErrorAction Stop | Select-Object -First 1; if ($cn) { $who = ' (process: ' + (Get-Process -Id $cn.OwningProcess -ErrorAction SilentlyContinue).ProcessName + ' #' + $cn.OwningProcess + ')' } } catch { } }
  & $add ('port ' + $o.Port + ' is used by another program (' + $o.State + ')' + $who + ' - the extension skips it, but close that program if no bridge can start') '[warn]'
 }
 if ($script:Win) {
  try {
   $ex = @(netsh int ipv4 show excludedportrange protocol=tcp 2>$null | ForEach-Object { if ($_ -match '^\s*(\d+)\s+(\d+)') { [pscustomobject]@{ A = [int]$Matches[1]; B = [int]$Matches[2] } } } | Where-Object { $_.B -ge 49620 -and $_.A -le 49629 })
   if ($ex.Count) { $bad = $true; & $add ('Windows (Hyper-V / WSL / Docker / winnat) has RESERVED ports ' + (($ex | ForEach-Object { [string]$_.A + '-' + $_.B }) -join ', ') + ' which overlap 49620-49629: nothing can listen there. Fix (admin PowerShell):  net stop winnat ; net start winnat   - then restart CU.') '[FAIL]' }
   else { & $add 'no Windows reserved port range overlaps 49620-49629' '[ ok ]' }
  } catch { }
 }
 if (-not $bridges.Count -and -not $c.Bridge) {
  & $add 'no bridge is running - starting one now' '[warn]'
  try { $p = EDA-StartBridge; & $add ('bridge started on 127.0.0.1:' + $p) '[ ok ]'; $rows = @(EDA-ProbeRows); $bridges = @($rows | Where-Object { $_.State -eq 'bridge' }) } catch { $bad = $true; & $add ('the bridge cannot start: ' + $_.Exception.Message) '[FAIL]' }
 }
 $cur = $null
 foreach ($b in $bridges) {
  try { $j = $b.Json | ConvertFrom-Json } catch { continue }
  $kind = if ($b.Port -eq $mine) { 'built-in bridge of this CU' } elseif ($j.impl) { 'bridge of another CU (' + $j.impl + ')' } else { 'official Node bridge' }
  & $add ('bridge on port ' + $b.Port + ' - ' + $kind + $(if ($j.listen) { ', listening on ' + $j.listen } else { '' })) '[ ok ]'
  if ($j.edaConnected) { $cur = $j; & $add ('EDA is CONNECTED to it (windows: ' + $j.edaWindowCount + ', active: ' + $j.activeWindowId + ')') '[ ok ]' }
  elseif ($null -ne $j.knocks) { $kn = [long]$j.knocks; if ($kn -le 0) { & $add 'the extension has NEVER knocked on this bridge since it started' '[warn]' } else { & $add ('the extension knocked ' + $kn + ' time(s), last ' + [int]([long]$j.msSinceKnock / 1000) + ' s ago, but no window is registered now') '[warn]' } }
 }
 if ($bridges.Count -gt 1) { & $add 'more than one bridge is running: the extension uses the first one it can handshake with; keep a single one (close the extra Node/Claude bridge)' '[warn]' }
 $pi = @(EDA-ProcInfo)
 if ($pi.Count) { & $add ('嘉立创EDA / EasyEDA is running on this PC: ' + ($pi -join ', ')) '[ ok ]' } else { $bad = $true; & $add ('no 嘉立创EDA / EasyEDA process was found on THIS PC. In a cluster every PC needs its own EDA: open 嘉立创EDA 专业版 on ' + [Environment]::MachineName) '[warn]' }
 if ($env:HTTP_PROXY -or $env:HTTPS_PROXY -or $env:ALL_PROXY) { & $add 'a proxy is set in the environment - CU ignores it for 127.0.0.1 (nothing to do)' '[info]' }
 if (-not $cur) {
  & $add 'checklist inside 嘉立创EDA 专业版 (the extension can only connect when ALL are true):' '[info]'
  & $add ' 1. Run API Gateway is installed (https://ext.lceda.cn/item/oshwhub/run-api-gateway) and ENABLED: 高级 -> 扩展管理器' '[info]'
  & $add ' 2. in that dialog "允许外部交互" is ticked (and "显示在顶部菜单"). Without it the extension cannot open ANY socket.' '[info]'
  & $add ' 3. the top menu "API Gateway" shows: 重新连接 / 停止连接 / 切换自动连接状态 / 关于.  Click 重新连接 now.' '[info]'
  & $add ' 4. if "停止连接" was clicked or auto-connect was switched off, 重新连接 resumes (then 切换自动连接状态 once to turn auto back on).' '[info]'
  & $add ' 5. still nothing: close 嘉立创EDA completely and open it again while this CU window stays open.' '[info]'
 }
 $r = @{ Ok = [bool]$cur; Lines = @($L); Bad = $bad }
 if (-not $Quiet) { if ($cur) { CU-Say '  [eda] doctor: everything is connected.' 'Green' } else { CU-Say '  [eda] doctor: not connected yet - follow the checklist above, then run  /eda status' 'Yellow' } }
 return $r
}

# ---------------------------------------------------------------- official API docs (local copy of easyeda-api-skill/references; downloaded once, in the background)
function EDA-DocsFind {
 $c = $script:C46; if ($c.DocDir -and (Test-Path -LiteralPath (Join-Path $c.DocDir 'references/_quick-reference.md'))) { return $c.DocDir }
 $cands = @($env:CU46_DOCS, (Join-Path (Join-Path $script:DataDir 'eda') 'easyeda-api'))
 $hm = [Environment]::GetFolderPath('UserProfile'); if ($hm) { $cands += (Join-Path $hm '.claude/skills/easyeda-api'), (Join-Path $hm '.config/opencode/skills/easyeda-api'), (Join-Path $hm '.agents/skills/easyeda-api'), (Join-Path $hm '.qwen/skills/easyeda-api') }
 foreach ($d in $cands) { if ($d -and (Test-Path -LiteralPath (Join-Path $d 'references/_quick-reference.md'))) { $c.DocDir = $d; return $d } }
 return ''
}
function EDA-DocsStart {
 $c = $script:C46
 if (EDA-DocsFind) { return }
 if ($c.DocJob) { return }
 $root = Join-Path $script:DataDir 'eda'
 $urls = @(); if ($env:CU46_DOCS_URL) { $urls += $env:CU46_DOCS_URL }
 $urls += 'https://image.lceda.cn/files/easyeda-api.zip', 'https://github.com/easyeda/easyeda-api-skill/releases/latest/download/easyeda-api-skill.zip', 'https://ghproxy.net/https://github.com/easyeda/easyeda-api-skill/releases/latest/download/easyeda-api-skill.zip'
 $work = {
  param($root, $urls)
  New-Item -ItemType Directory -Force -Path $root | Out-Null
  $zip = Join-Path $root 'skill.zip'; $tmp = Join-Path $root '_x'
  foreach ($u in $urls) {
   try {
    Invoke-WebRequest -Uri $u -OutFile $zip -TimeoutSec 90 -ErrorAction Stop
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
    $src = Join-Path $tmp 'easyeda-api'; if (-not (Test-Path -LiteralPath $src)) { $src = $tmp }
    $dst = Join-Path $root 'easyeda-api'; if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
    Move-Item -LiteralPath $src -Destination $dst -Force
    Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue; Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    return 'ok'
   } catch { }
  }
  return 'failed'
 }
 try { $c.DocJob = Start-ThreadJob -ScriptBlock $work -ArgumentList $root, $urls } catch { $c.DocJob = $null }
}
function EDA-DocsWait([int]$sec = 60) {
 $c = $script:C46
 if (EDA-DocsFind) { return $true }
 if ($c.DocJob) { try { [void](Wait-Job -Job $c.DocJob -Timeout $sec) } catch { } ; if ($c.DocJob.State -ne 'Running') { try { [void](Receive-Job -Job $c.DocJob -ErrorAction SilentlyContinue) } catch { }; $c.DocJob = $null } }
 return [bool](EDA-DocsFind)
}
function EDA-DocIndex {
 $c = $script:C46; if ($c.DocIdx) { return $c.DocIdx }
 $d = EDA-DocsFind; if (-not $d) { return @() }
 $rows = [System.Collections.Generic.List[string]]::new(); $cls = ''
 foreach ($l in [IO.File]::ReadLines((Join-Path $d 'references/_quick-reference.md'))) {
  if ($l -match '^## (\w+)\s*$') { $cls = $Matches[1]; continue }
  if ($cls -and $l -match '^- \*\*\w+\*\*: `(.+)`\s*$') { $sig = ($Matches[1] -replace '\s+', ' '); $nm = ''; if ($sig -match 'function\s+(\w+)') { $nm = $Matches[1] }; $rows.Add($cls + '.' + $nm + ' :: ' + $sig) }
 }
 $c.DocIdx = $rows.ToArray(); return $c.DocIdx
}
function EDA-DocClean([string]$s, [int]$max) { $s = ($s -replace '<!--.*?-->', '' -replace '(?i)</?(?:table|thead|tbody|tr|td|th|br|p|code|a|div|span|strong|em|li|ul|ol|pre|b|i)\b[^>]*>', ' ' -replace '\\([_*<>])', '$1' -replace '&lt;', '<' -replace '&gt;', '>' -replace '&amp;', '&' -replace '\s+', ' ').Trim(); return (CU-Cut $s $max) }
function EDA-Doc([string]$q) {
 $q = ([string]$q).Trim(); $d = EDA-DocsFind
 if (-not $q) { return 'empty query' }
 if (-not $d) { return 'API docs are not available on this PC (download failed or still running). Work from the FACTS, and introspect objects at run time with H.keys(obj).' }
 $ref = Join-Path $d 'references'
 if ($q -match '^[EI][A-Z]{2,5}_\w+$') {
  foreach ($sub in 'enums', 'interfaces', 'types') { $f = Join-Path $ref ($sub + '/' + $q + '.md'); if (Test-Path -LiteralPath $f) { return (EDA-DocClean ([IO.File]::ReadAllText($f)) 3200) } }
  return ('no enum/interface called ' + $q)
 }
 if ($q -match '^([A-Z]{3,4}_\w+)\.(\w+)') {
  $cl = $Matches[1]; $m = $Matches[2]; $f = Join-Path $ref ('classes/' + $cl + '.md')
  if (Test-Path -LiteralPath $f) {
   $t = [IO.File]::ReadAllText($f)
   $mm = [regex]::Match($t, '(?is)(# [A-Za-z]+\\?_[A-Za-z]+\.' + [regex]::Escape($m) + '(?:_\d+)?\(\) method.*?)(?=\n# [A-Za-z]+\\?_[A-Za-z]+\.|\z)')
   if ($mm.Success) { return (EDA-DocClean $mm.Groups[1].Value 3600) }
  }
 }
 if ($q -match '^[A-Z]{3,4}_\w+$') { $r = @(EDA-DocIndex | Where-Object { $_.StartsWith($q + '.') } | ForEach-Object { CU-Cut $_ 230 }); if ($r.Count) { return ((CU-Cut ($r -join "`n") 5200)) } }
 $toks = @(($q.ToLowerInvariant() -split '[^a-z0-9_]+') | Where-Object { $_ })
 $hits = @(EDA-DocIndex | Where-Object { $l = $_.ToLowerInvariant(); $ok = $true; foreach ($t in $toks) { if (-not $l.Contains($t)) { $ok = $false; break } }; $ok } | Select-Object -First 18 | ForEach-Object { CU-Cut $_ 260 })
 if ($hits.Count) { return ($hits -join "`n") }
 return ('nothing found for "' + $q + '" - try the class name (e.g. SCH_PrimitiveWire) or Class.method')
}

# ---------------------------------------------------------------- the agent
$script:C46Sys = @'
You operate EasyEDA Pro (嘉立创EDA 专业版) THROUGH ITS JAVASCRIPT API and finish the user's WHOLE design job yourself: project, schematic, PCB. Never ask the user anything: choose sensible defaults.
Every turn answer ONE JSON object: {"say":"<=20 words progress note in the user's language","action":"exec"|"doc"|"done"|"fail","code":"...","query":"...","note":"facts to remember (uuids, designators, sizes) - optional","summary":"..."}
- exec: "code" is the BODY of  async function(eda){...}.  Use return to send back SMALL JSON-serialisable data (summarise arrays). await every promise. NO comments, no Node/DOM APIs, no alert/confirm. The helper object H is predefined (do not redeclare it): H.find(['NE555','0603 10k'],5) searches the library for many keys IN PARALLEL; H.where() = current project + document; H.keys(obj) lists what an object offers; H.sleep(ms); H.mm2mil(mm); H.mm2sch(mm); H.pins(primitiveId) = [{number,name,x,y,rot}] of a placed part; H.place(searchHit,x,y,designator,rot) = place + set designator, returns {id,pins}; H.wire(net,[x1,y1,x2,y2,...]); H.nets() = the netlist; H.toPcb() = save the schematic, open the PCB document and importChanges(). Keep one exec under ~25 s; PCB auto layout / auto routing must use the start* job APIs and be polled in later execs.
- doc: "query" = "Class.method" (full signature + remarks) | "Class" (method list) | EnumName like EPCB_LayerId | keywords. Look a method up BEFORE its first use; never guess a signature or an enum value (use enum members, never raw numbers).
- done: ONLY after you read the result back (open project, component count, nets / netlist, ratlines, DRC ...). "summary" = what exists now, in the user's language.
- fail: only if truly impossible; "summary" = the exact reason.
FACTS (from the official skill):
1 Units: PCB = 1 mil (1 mm = 39.37). Schematic = 0.01 inch = 10 mil (1 mm = 3.937). Mixing them puts parts 10x away.
2 State: after createProject you MUST openProject (then waitForReady) before touching documents. sch_* APIs need the schematic PAGE document active, pcb_* the PCB document: dmt_EditorControl.openDocument(uuid) returns a tabId, activateDocument(tabId) switches. Check eda.dmt_SelectControl.getCurrentDocumentInfo().documentType (EDMT_EditorDocumentType).
3 Library: eda.lib_Device.search(key) is FUZZY (check name / supplierId of the hits); exact LCSC number: eda.lib_Device.searchByProperties({supplierId:'C1523'}). Prefer JLC basic parts. Place a part: eda.sch_PrimitiveComponent.create(item,x,y,'',rotation,false,true,true) with item = a search hit or {libraryUuid,uuid}. Give every part a unique designator (modify).
4 Wiring: pins of a placed part = await eda.sch_PrimitiveComponent.getAllPinsByPrimitiveId(id) (getState_PinNumber(); use H.keys(pin) to find the position getters). Connect with eda.sch_PrimitiveWire.create([x1,y1,x2,y2],'NETNAME') whose END POINTS are the pin ends (separate wire groups only connect when their end points touch), or place eda.sch_PrimitiveComponent.createNetFlag('Power'|'Ground',net,x,y,rot) / createNetPort('IN'|'OUT'|'BI',net,x,y,rot) exactly on a pin end. Keep parts on a 5-unit grid, >= 40 units apart. Verify with eda.sch_Netlist.getNetlist() and eda.sch_Net.getAllNets().
5 Change existing primitives: p=await X.get(id); a=p.toAsync(); a.setState_...(v); await a.done()  (or X.modify(id,{...})).
6 PCB order: sch_Document.save() -> open the PCB document -> pcb_Document.importChanges() (look up its signature) -> board outline (doc: PCB_PrimitiveLine / PCB_PrimitiveRegion, outline layer in EPCB_LayerId) -> pcb_Document.startAutoLayout() or placement by hand -> startAutoRouting() + poll getAutoJobStatus(jobId) in separate execs -> pcb_Drc.check(true,false,false) -> pcb_Document.save().
7 Never repeat a failing call unchanged: read the error, doc-check the signature, change the approach. If an API consistently fails although the call matches the docs it may be blocked by the edition/permission - say so in "fail".
'@

function EDA-Raw([string]$task) { $k = $task.IndexOf("`n`n[MISSION CONTRACT v37"); if ($k -gt 0) { $task = $task.Substring(0, $k) }; return $task.Trim() }
function EDA-Intent([string]$t) {
 if (-not $t -or $env:CU46_EDA -eq 'off') { return $false }
 $t = EDA-Raw $t
 if ($t -match '(?i)^\s*/?eda\s*[:：]\s*\S') { return $true }
 if ($t.StartsWith('/')) { return $false }
 $prod = '(?i)嘉立创\s*EDA|立创\s*EDA|\bEasyEDA\b|\bJLC\s*EDA\b|\bLCEDA\b|\bEDA\b\s*(?:专业版|Pro\b)'
 $act = '(?i)画|绘制|新建\s*(?:一个)?(?:工程|项目)|创建\s*(?:一个)?(?:工程|项目)|建立\s*(?:一个)?工程|原理图|\bPCB\b|schematic|\bdraw|new project|create (?:a )?project|layout|netlist|封装库'
 $no = '(?i)搜索|百度|浏览器|网页|网站|下载|教程|安装|卸载|browser|search|download|tutorial|install'
 return (($t -match $prod) -and ($t -match $act) -and ($t -notmatch $no))
}
function EDA-Json([string]$s) {
 try { return ($s | ConvertFrom-Json -Depth 30) } catch { }
 try { $f = CU-JsonFix $s; if ($f) { return ($f | ConvertFrom-Json -Depth 30) } } catch { }
 $i = $s.IndexOf('{'); $j = $s.LastIndexOf('}'); if ($i -ge 0 -and $j -gt $i) { try { return ($s.Substring($i, $j - $i + 1) | ConvertFrom-Json -Depth 30) } catch { } }
 return $null
}
function EDA-Bootstrap([string]$friendly) {
 $slug = (($friendly -replace '[^A-Za-z0-9-]', '') -replace '^-+', ''); if ($slug.Length -lt 2) { $slug = 'Project' }; if ($slug.Length -gt 24) { $slug = $slug.Substring(0, 24) }
 $slug = $slug + '-' + (Get-Date -Format 'yyMMddHHmmss')
 $fj = ($friendly | ConvertTo-Json -Compress); $sj = ($slug | ConvertTo-Json -Compress)
 return @"
const out={errs:[]};
const T=async(k,f)=>{try{return await f()}catch(e){out.errs.push(k+': '+String(e&&e.message||e));return undefined}};
const uuid=await T('createProject',()=>eda.dmt_Project.createProject($fj,$sj));
out.projectUuid=uuid;
if(!uuid){return out}
out.opened=await T('openProject',()=>eda.dmt_Project.openProject(uuid));
await T('waitForReady',()=>eda.dmt_Project.waitForReady(uuid,60000));
let boards=await T('boards',()=>eda.dmt_Board.getAllBoardsInfo())||[];
if(!boards.length){out.createdBoard=await T('createBoard',()=>eda.dmt_Board.createBoard());await T('wait2',()=>eda.dmt_Project.waitForReady(uuid,30000));boards=await T('boards2',()=>eda.dmt_Board.getAllBoardsInfo())||[]}
out.boards=boards.map(b=>H.pick(b,['name','schematic','pcb']));
let sch=await T('schematics',()=>eda.dmt_Schematic.getAllSchematicsInfo())||[];
let pages=await T('pages',()=>eda.dmt_Schematic.getAllSchematicPagesInfo())||[];
if(sch.length&&!pages.length){out.createdPage=await T('createPage',()=>eda.dmt_Schematic.createSchematicPage(sch[0].uuid));pages=await T('pages2',()=>eda.dmt_Schematic.getAllSchematicPagesInfo())||[]}
const pcbs=await T('pcbs',()=>eda.dmt_Pcb.getAllPcbsInfo())||[];
out.schematics=sch.map(s=>H.pick(s,['uuid','name']));out.pages=pages.map(p=>H.pick(p,['uuid','name','parentSchematicUuid']));out.pcbs=pcbs.map(p=>H.pick(p,['uuid','name']));
if(pages.length){out.schTab=await T('openPage',()=>eda.dmt_EditorControl.openDocument(pages[0].uuid))}
out.where=await T('where',()=>H.where());
return out;
"@
}
function EDA-Plan([string]$request) {
 $sys = @'
You are the lead engineer. Turn the user's request into a concrete design spec for an AI that will draw it in EasyEDA Pro through its API. Answer JSON only:
{"newProject":true|false,"projectName":"short friendly project name in the user's language","spec":"<=120 words: function, supply voltage, board size in mm, layers, special rules","parts":[{"ref":"U1","role":"what it is","search":"library search keyword e.g. NE555 or 0603 10k resistor","value":"10k"}],"nets":["VCC: U1.8 U1.4 R1.1","GND: U1.1 C1.2"],"doSchematic":true|false,"doPcb":true|false}
Rules: newProject is true unless the user clearly wants to work in the project that is already open. Choose common, cheap JLC basic parts (0603 passives, 2-layer board). Keep the part list complete and the nets consistent with real pin numbers. Max 40 parts. Do not ask questions.
'@
 try { $o = CU-Chat1 $sys ('REQUEST:' + "`n" + $request) 3500; $j = EDA-Json $o; if ($j) { return $j } } catch { CU-Say ('  [eda] planning call failed (' + (CU-Cut $_.Exception.Message 120) + ') - continuing without a plan.') 'Yellow' }
 return [pscustomobject]@{ newProject = $true; projectName = (CU-Cut $request 30); spec = $request; parts = @(); nets = @(); doSchematic = $true; doPcb = $true }
}
function EDA-Run([string]$request) {
 $c = $script:C46; $request = EDA-Raw $request
 $request = ($request -replace '(?i)^\s*/?eda\s*[:：]\s*', '')
 if ($c.InAgent) { throw 'EDA job already running' }
 $c.InAgent = $true; $c.Stop = $false; $sw = [Diagnostics.Stopwatch]::StartNew()
 try {
  CU-Say ('  [eda] 嘉立创EDA job: ' + (CU-Cut $request 120)) 'Cyan'
  # three things at once: docs download (background thread), bridge start / probe, the planning LLM call
  EDA-DocsStart
  $pr = $null; try { $pr = EDA-Ensure 0 } catch { CU-Say ('  [eda] FAILED: ' + $_.Exception.Message + ' (/eda doctor explains)') 'Red'; return }
  $plan = EDA-Plan $request
  if (-not ($pr -and $pr.Connected)) { $pr = EDA-Wait 75 }
  if (-not $pr) { [void](EDA-Doctor); CU-Say ('  [eda] FAILED: 嘉立创EDA is not connected to the bridge on this PC (' + [Environment]::MachineName + '). Fix the point marked above, then run the request again.') 'Red'; return }
  CU-Say ('  [eda] connected (port ' + $pr.Port + ', windows ' + $pr.Windows + ', ' + $(if ($pr.Impl) { $pr.Impl } else { 'official bridge' }) + ')') 'Green'
  $planTxt = (CU-Cut (($plan | ConvertTo-Json -Depth 8 -Compress)) 3800)
  CU-Say ('  [eda] plan: ' + (CU-Cut ([string]$plan.spec) 160) + '  parts=' + @($plan.parts).Count + ' nets=' + @($plan.nets).Count) 'Gray'
  $hist = [System.Collections.Generic.List[string]]::new(); $notes = ''; $okLast = $false; $everOk = $false; $prevCode = ''; $same = 0
  $first = if ([bool]$plan.newProject) { 'bootstrap' } else { 'where' }
  # deterministic first move: create + open the project, make sure a board / schematic page exist
  if ($first -eq 'bootstrap') {
   CU-Say '  [eda] new project ...' 'Cyan'
   $r = EDA-Exec (EDA-Bootstrap ([string]$plan.projectName)) 150 $true 25
   $hist.Add('turn 0 BOOTSTRAP ' + $(if ($r.ok) { 'ok: ' + (CU-Cut $r.result 1500) } else { 'ERROR: ' + (CU-Cut $r.error 500) })); if ($r.ok) { $okLast = $true }
   CU-Say ('  [eda] ' + $(if ($r.ok) { 'project ready' } else { 'bootstrap problem: ' + (CU-Cut $r.error 160) })) $(if ($r.ok) { 'Green' } else { 'Yellow' })
  } else { $r = EDA-Exec 'return await H.where();' 30 $true 25; $hist.Add('turn 0 WHERE ' + $(if ($r.ok) { CU-Cut $r.result 800 } else { 'ERROR: ' + $r.error })) }
  $max = 40; try { if ($env:CU46_TURNS) { $max = [Math]::Max(4, [Math]::Min(120, [int]$env:CU46_TURNS)) } } catch { }
  for ($turn = 1; $turn -le $max; $turn++) {
   if ($c.Stop) { CU-Say '  [eda] stopped.' 'Yellow'; return }
   $tail = @($hist | Select-Object -Last 7) -join "`n"
   $user = 'REQUEST: ' + $request + "`n" + 'PLAN: ' + $planTxt + "`n" + 'NOTES: ' + $notes + "`n" + 'HISTORY (oldest first):' + "`n" + $tail + "`n" + 'Turn ' + $turn + ' of ' + $max + '. Next action as JSON.'
   $out = $null; try { $out = CU-Chat1 $script:C46Sys $user 6500 } catch { CU-Say ('  [eda] model call failed: ' + (CU-Cut $_.Exception.Message 140)) 'Yellow'; Start-Sleep -Seconds 2; continue }
   $a = EDA-Json $out
   if (-not $a -or -not $a.action) { $hist.Add('turn ' + $turn + ' (your last answer was not valid JSON with an "action" - answer with exactly one JSON object)'); continue }
   $act = ([string]$a.action).ToLowerInvariant(); $say = ([string]$a.say).Trim()
   if ($a.note) { $notes = CU-Cut ($notes + ' | ' + [string]$a.note) 2200 }
   if ($say) { CU-Say ('  [eda ' + $turn + '] ' + $say) 'White' }
   switch ($act) {
    'doc' {
     [void](EDA-DocsWait 45)
     $q = [string]$a.query; $txt = EDA-Doc $q
     $hist.Add('turn ' + $turn + ' DOC "' + $q + '" -> ' + (CU-Cut $txt 2600)); CU-Say ('        doc: ' + (CU-Cut $q 80)) 'DarkGray'
    }
    'exec' {
     $code = [string]$a.code
     if (-not $code.Trim()) { $hist.Add('turn ' + $turn + ' exec had no code'); continue }
     if ($code -eq $prevCode) { $same++ } else { $same = 0 }; $prevCode = $code
     if ($same -ge 2) { $hist.Add('turn ' + $turn + ' STOP: you sent the same code 3 times. Change the approach or doc-check the API.'); continue }
     $r = EDA-Exec $code 120 $true 25
     if ($r.ok) { $okLast = $true; $everOk = $true; $hist.Add('turn ' + $turn + ' EXEC code: ' + (CU-Cut ($code -replace '\s+', ' ') 700) + "`n   RESULT: " + (CU-Cut $r.result 1500)); CU-Say ('        ok  ' + (CU-Cut $r.result 150)) 'DarkGreen' }
     else { $okLast = $false; $hist.Add('turn ' + $turn + ' EXEC code: ' + (CU-Cut ($code -replace '\s+', ' ') 700) + "`n   ERROR: " + (CU-Cut $r.error 700)); CU-Say ('        err ' + (CU-Cut $r.error 170)) 'DarkYellow' }
    }
    'done' {
     if (-not $everOk -or -not $okLast) { $hist.Add('turn ' + $turn + ' DONE REFUSED: the last exec failed or nothing was verified. Read the state back with a successful exec first.'); continue }
     $sum = ([string]$a.summary).Trim(); if (-not $sum) { $sum = 'EDA job finished' }
     CU-Say ('  [eda] finished in ' + [int]$sw.Elapsed.TotalSeconds + ' s, ' + $turn + ' steps') 'Gray'
     CU-Say ("`nDONE: " + $sum) 'Green'; return
    }
    'fail' { CU-Say ('  [eda] FAILED: ' + (CU-Cut ([string]$a.summary) 400)) 'Red'; return }
    default { $hist.Add('turn ' + $turn + ' unknown action "' + $act + '" - use exec | doc | done | fail') }
   }
  }
  CU-Say ('  [eda] FAILED: no result after ' + $max + ' steps. State: ' + (CU-Cut $notes 300)) 'Red'
 } finally { $c.InAgent = $false }
}

# ---------------------------------------------------------------- hooks: natural language (inner = cluster steps / solo, outer = master without role words)
$script:C45O['CU-Run'] = {
 param([string]$task, $resume = $null)
 if ($script:C46.On -and -not $resume -and -not $script:C46.InAgent -and (EDA-Intent $task)) { EDA-Run $task; return }
 & $script:C46O['Inner'] $task $resume
}
function CU-Run([string]$task, $resume = $null) {
 $c = $script:C46; $c5 = $script:C45
 if ($c.On -and -not $resume -and -not $c.InAgent -and $c5.Role -ne 'slave' -and -not $c5.InJob -and (EDA-Intent $task)) {
  $routed = $false; try { $routed = [bool]($c5.On -and $c5.Hub -and (CU45-RoleStrong (EDA-Raw $task))) } catch { }
  if (-not $routed) { EDA-Run $task; return }
 }
 & $script:C46O['CU-Run'] $task $resume
}
function CUV-ReadTask {
 $c = $script:C46
 if (-not $c.On -or [Console]::IsInputRedirected) { return (& $script:C46O['CUV-ReadTask']) }
 while ($true) {
  $line = & $script:C46O['CUV-ReadTask']
  if ($line -and $line -match '^/(eda|test46|test47)(\s|$)') { try { EDA-Cmd $line } catch { CU-Say ('  eda: ' + $_.Exception.Message) 'Red' }; continue }
  return $line
 }
}

# ---------------------------------------------------------------- commands
function EDA-Status {
 $c = $script:C46; $pr = EDA-Probe
 if (-not $pr) { CU-Say '  [eda] no bridge is running (it normally starts with CU; /eda bridge starts it, /eda doctor explains).' 'Yellow' }
 else {
  CU-Say ('  [eda] bridge on port ' + $pr.Port + ' (' + $(if ($pr.Impl) { $pr.Impl } else { 'official' }) + ')   EDA windows: ' + $pr.Windows + '   connected: ' + $pr.Connected + $(if ($pr.Knocks -ge 0) { '   extension knocks: ' + $pr.Knocks } else { '' })) $(if ($pr.Connected) { 'Green' } else { 'Yellow' })
  if ($c.Bridge -and $c.Bridge.Port -eq $pr.Port) { $ev = @($c.Bridge.Events() | Select-Object -Last 4); foreach ($e in $ev) { CU-Say ('        ' + $e) 'DarkGray' } }
 }
 $pi = @(EDA-ProcInfo); CU-Say ('  [eda] EDA process on this PC (' + [Environment]::MachineName + '): ' + $(if ($pi.Count) { $pi -join ', ' } else { 'none found' })) 'Gray'
 $d = EDA-DocsFind; CU-Say ('  [eda] API docs: ' + $(if ($d) { $d } elseif ($c.DocJob) { 'downloading ...' } else { 'not downloaded yet (/eda docs)' })) 'Gray'
 if ($pr -and $pr.Connected) { $r = EDA-Exec 'return await H.where();' 20; CU-Say ('  [eda] EDA says: ' + $(if ($r.ok) { CU-Cut $r.result 300 } else { $r.error })) 'Gray' }
 elseif ($pr) { CU-Say '  [eda] not connected: /eda doctor tells why.' 'Yellow' }
}
function EDA-Cmd([string]$line) {
 $t = $line.Trim()
 if ($t -match '^/test4[67]\b') { [void](EDA-SelfTest); return }
 $rest = ($t -replace '^/eda\s*', '')
 if (-not $script:C46.On) { CU-Say '  EDA layer is off (CU46=off or CU44=off).' 'Yellow'; return }
 if (-not $rest -or $rest -match '^status$') { EDA-Status; return }
 if ($rest -match '^doctor$') { [void](EDA-Doctor); return }
 if ($rest -match '^bridge$') { $pr = EDA-Ensure 30; if ($pr -and $pr.Connected) { CU-Say ('  [eda] connected on port ' + $pr.Port) 'Green' } else { CU-Say '  [eda] bridge is up but 嘉立创EDA is not connected yet (/eda doctor).' 'Yellow' }; return }
 if ($rest -match '^restart$') { EDA-StopBridge; Start-Sleep -Milliseconds 300; EDA-AutoStart; return }
 if ($rest -match '^windows$') { $pr = EDA-Ensure 0; if (-not $pr) { CU-Say '  [eda] no bridge.' 'Yellow'; return }; Write-Host ((EDA-Http).GetStringAsync(('http://127.0.0.1:' + $pr.Port + '/eda-windows')).GetAwaiter().GetResult()); return }
 if ($rest -match '^use\s+(\S+)$') { $pr = EDA-Ensure 0; if (-not $pr) { CU-Say '  [eda] no bridge.' 'Yellow'; return }; $sc = [Net.Http.StringContent]::new((@{ windowId = $Matches[1] } | ConvertTo-Json -Compress), [Text.Encoding]::UTF8, 'application/json'); $rr = (EDA-Http).PostAsync(('http://127.0.0.1:' + $pr.Port + '/eda-windows/select'), $sc).GetAwaiter().GetResult(); Write-Host ($rr.Content.ReadAsStringAsync().GetAwaiter().GetResult()); return }
 if ($rest -match '^docs$') { EDA-DocsStart; $ok = EDA-DocsWait 120; CU-Say ('  [eda] API docs ' + $(if ($ok) { 'ready: ' + (EDA-DocsFind) } else { 'could not be downloaded (set CU46_DOCS_URL or CU46_DOCS=<folder>)' })) $(if ($ok) { 'Green' } else { 'Yellow' }); return }
 if ($rest -match '^stop$') { $script:C46.Stop = $true; CU-Say '  [eda] stop requested.' 'Yellow'; return }
 if ($rest -match '^doc\s+(.+)$') { [void](EDA-DocsWait 60); Write-Host (EDA-Doc $Matches[1]); return }
 if ($rest -match '^js\s+(.+)$') { $pr = EDA-Ensure 20; if (-not ($pr -and $pr.Connected)) { CU-Say '  [eda] not connected (/eda doctor).' 'Yellow'; return }; $r = EDA-Exec $Matches[1] 120; Write-Host $(if ($r.ok) { $r.result } else { 'ERROR: ' + $r.error }); return }
 EDA-Run $rest
}

function EDA-TestHooks {
 # the two routing hooks, with the real engine replaced by sentinels: EDA text -> EDA-Run, everything else -> the untouched engine (cluster layer included)
 $log = [System.Collections.Generic.List[string]]::new(); $script:C46T2 = $log
 $keepInner = $script:C46O['Inner']; $keepOuter = $script:C46O['CU-Run']
 function EDA-Run([string]$request) { $script:C46T2.Add('EDA:' + $request) }
 try {
  $script:C46O['Inner'] = { param($t, $r) $script:C46T2.Add('INNER:' + $t) }
  $script:C46O['CU-Run'] = { param($t, $r) $script:C46T2.Add('CLUSTER:' + $t) }
  & $script:C45O['CU-Run'] '用嘉立创EDA新建工程并画原理图' $null
  & $script:C45O['CU-Run'] '打开记事本' $null
  CU-Run '用嘉立创EDA新建工程并画原理图' $null
  CU-Run '打开浏览器搜索嘉立创EDA教程' $null
  CU-Run '在从机上用嘉立创EDA画一个LED电路的原理图' $null
 } finally { $script:C46O['Inner'] = $keepInner; $script:C46O['CU-Run'] = $keepOuter }
 return @($log)
}

function EDA-TestAgent {
  $script:C46T = @{ n = 0; log = [System.Collections.Generic.List[string]]::new() }
  # local functions shadow the real ones only for the calls made from here (PowerShell scopes are dynamic) and disappear when this test returns
  function CU-Chat1([string]$system, [string]$user, [int]$maxTok = 1800) {
   $t = $script:C46T; $t.n++
   if ($system -match 'lead engineer') { return '{"newProject":true,"projectName":"测试555","spec":"555 blinker","parts":[{"ref":"U1","role":"timer","search":"NE555"}],"nets":["VCC: U1.8"],"doSchematic":true,"doPcb":false}' }
   switch ($t.n) {
    2 { return '{"say":"done too early","action":"done","summary":"x"}' }
    3 { return '{"say":"look up","action":"doc","query":"SCH_PrimitiveWire.create"}' }
    4 { return '{"say":"try","action":"exec","code":"FAIL ME"}' }
    5 { if ($user -notmatch 'ERROR: boom') { $t.log.Add('model did not see the error') }; return '{"say":"fixed","action":"exec","code":"return 42;","note":"U1 placed"}' }
    6 { return '{"say":"finish","action":"done","summary":"完成: 项目已建好"}' }
    default { return '{"action":"fail","summary":"script ended"}' }
   }
  }
  function EDA-Ensure([int]$waitSec = 0) { return [pscustomobject]@{ Port = 1; Connected = $true; Windows = 1; Active = 'w'; Impl = 'test' } }
  function EDA-DocsStart { }
  function EDA-Exec([string]$code, [int]$timeoutSec = 120, [bool]$helpers = $true, [int]$waitWindowSec = 0) {
   $script:C46T.log.Add($code.Substring(0, [Math]::Min(30, $code.Length)))
   if ($code -match 'FAIL ME') { return @{ ok = $false; error = 'boom'; result = '' } }
   return @{ ok = $true; error = ''; result = '{"ok":1}' }
  }
  function CU-Say([string]$text, [string]$color = 'Gray') { $script:C46T.log.Add('SAY:' + $text) }
  $script:C46.Port = 1
  EDA-Run 'eda: 画一个555电路'
  return $script:C46T.log
}

# ---------------------------------------------------------------- self test (/test47): real loopback bridge + a mock EDA window, no EDA needed
function EDA-RawWs([int]$port, [string]$extra) {
 # a browser-like WebSocket upgrade by hand: returns the raw response head
 $tc = [Net.Sockets.TcpClient]::new(); $tc.Connect('127.0.0.1', $port); $ns = $tc.GetStream(); $ns.ReadTimeout = 3000
 $rq = 'GET /eda HTTP/1.1' + "`r`n" + 'Host: 127.0.0.1:' + $port + "`r`n" + 'Connection: Upgrade' + "`r`n" + 'Upgrade: websocket' + "`r`n" + 'Origin: https://pro.lceda.cn' + "`r`n" + 'Sec-WebSocket-Version: 13' + "`r`n" + 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' + "`r`n" + 'Sec-WebSocket-Extensions: permessage-deflate; client_max_window_bits' + "`r`n" + $extra + "`r`n"
 $bb = [Text.Encoding]::ASCII.GetBytes($rq); $ns.Write($bb, 0, $bb.Length)
 $buf = New-Object byte[] 4096; $n = 0; $sw = [Diagnostics.Stopwatch]::StartNew()
 while ($n -lt 4000 -and $sw.ElapsedMilliseconds -lt 3000) { try { $k = $ns.Read($buf, $n, 4096 - $n) } catch { break }; if ($k -le 0) { break }; $n += $k; if ([Text.Encoding]::UTF8.GetString($buf, 0, $n) -match 'easyeda-bridge') { break } }
 $tc.Dispose(); return [Text.Encoding]::UTF8.GetString($buf, 0, $n)
}
function EDA-SelfTest {
 CU-Say '  CU 47.0 self test (own bridge + mock EDA window on loopback; EasyEDA itself is not needed)' 'Cyan'
 $all = $true; $b = $null; $b2 = $null; $mock = $null; $mock2 = $null; $blk = $null; $keepBridge = $script:C46.Bridge; $keepPort = $script:C46.Port; $keepHttp = $script:C46.Http
 $keepProxy = @($env:HTTP_PROXY, $env:HTTPS_PROXY, $env:ALL_PROXY)
 try {
  $all = (CU45-Check 'core: the C# bridge (plain TCP, no HTTP.sys) compiles' (EDA-Core)) -and $all
  $b = [CU47.Bridge]::new(); $port = $b.Start()
  $all = (CU45-Check 'bridge: listens on a port in 49620-49629 (127.0.0.1 and [::1])' ($port -ge 49620 -and $port -le 49629) ($port.ToString() + ' ' + $b.Where)) -and $all
  $b.Supervise(500); $script:C46.Bridge = $b; $script:C46.Port = $port
  $row = @(EDA-ProbeRows | Where-Object { $_.Port -eq $port })[0]
  $all = (CU45-Check 'probe: raw-socket scan of all ports finds the bridge (service easyeda-bridge)' ($row -and $row.State -eq 'bridge' -and $row.Json -match 'cu47-tcp')) -and $all
  $r0 = EDA-Exec 'return 1' 5 $false
  $all = (CU45-Check 'execute with no EDA window: clear error, no hang' ((-not $r0.ok) -and $r0.error -match 'No EDA window')) -and $all
  $raw = EDA-RawWs $port ''
  $all = (CU45-Check 'websocket: a browser-style upgrade (Origin + permessage-deflate offer) gets 101 with the exact RFC 6455 accept key and no extension' ($raw -match '^HTTP/1.1 101' -and $raw -match 's3pPLMBiTxaQ9kYGzzhZRbK\+xOo=' -and $raw -notmatch 'Sec-WebSocket-Extensions' -and $raw -match 'easyeda-bridge') ($raw -replace "`r`n", ' ').Substring(0, [Math]::Min(120, $raw.Length))) -and $all
  $all = (CU45-Check 'diagnostics: every knock of the extension is counted (so "Bridge not found" can be explained)' ($b.Knocks -ge 1 -and $b.MsSinceKnock -ge 0)) -and $all
  $mock = [CU47.MockEda]::new(); $mock.Start($port)
  $dl = [DateTime]::Now.AddSeconds(6); while ($b.WindowCount -lt 1 -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (CU45-Check 'extension handshake: a mock "Run API Gateway" registers as an EDA window' ($b.WindowCount -eq 1 -and $b.Registers -ge 1)) -and $all
  $r1 = EDA-Exec 'return {a:1,b:[1,2]};' 20
  $all = (CU45-Check 'execute: code reaches the EDA window and the JSON result comes back raw (helpers are prepended)' ($r1.ok -and $r1.result -match '"helpers":true' -and $r1.result -match '"len":\d+') ([string]$r1.result)) -and $all
  $r2 = EDA-Exec 'THROW now' 20 $false
  $all = (CU45-Check 'execute: an error inside EDA comes back as an error' ((-not $r2.ok) -and $r2.error -match 'mock failure') ([string]$r2.error)) -and $all
  $sw = [Diagnostics.Stopwatch]::StartNew(); $jobs = 1..8 | ForEach-Object { $h = EDA-Http; $h.PostAsync(('http://127.0.0.1:' + $port + '/execute'), [Net.Http.StringContent]::new((@{ code = ('SLOW ' + $_); timeoutMs = 20000 } | ConvertTo-Json -Compress), [Text.Encoding]::UTF8, 'application/json')) }
  [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($jobs), 15000); $sw.Stop()
  $okAll = (@($jobs | Where-Object { $_.Status -eq 'RanToCompletion' -and $_.Result.StatusCode -eq 200 }).Count -eq 8)
  $all = (CU45-Check 'parallel: 8 slow requests (300 ms each) are answered concurrently, not one after the other' ($okAll -and $sw.ElapsedMilliseconds -lt 2000) ([string]$sw.ElapsedMilliseconds + ' ms')) -and $all
  $ws = (EDA-Http).GetStringAsync(('http://127.0.0.1:' + $port + '/eda-windows')).GetAwaiter().GetResult() | ConvertFrom-Json
  $all = (CU45-Check 'official HTTP API: /eda-windows lists the window as active' ($ws.count -eq 1 -and $ws.windows[0].active)) -and $all
  $big = 'return "' + ('x' * 200000) + '".length;'
  $rb = EDA-Exec $big 30 $false
  $all = (CU45-Check 'large payloads: a 200 KB code block goes through fragmented frames and comes back' ($rb.ok -and $rb.result -match '"len":2000\d\d')) -and $all
  # a web page must not be able to drive EDA
  $sc = [Net.Http.StringContent]::new('{"code":"return 1"}', [Text.Encoding]::UTF8, 'application/json'); $rq = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, ('http://127.0.0.1:' + $port + '/execute')); $rq.Content = $sc; $rq.Headers.Add('Origin', 'https://evil.example')
  $rr = (EDA-Http).SendAsync($rq).GetAwaiter().GetResult()
  $all = (CU45-Check 'security: POST /execute carrying a browser Origin header is refused (403)' ([int]$rr.StatusCode -eq 403)) -and $all
  # proxy immunity (Clash & co.)
  $env:HTTP_PROXY = 'http://127.0.0.1:9'; $env:HTTPS_PROXY = 'http://127.0.0.1:9'; $env:ALL_PROXY = 'http://127.0.0.1:9'; $script:C46.Http = $null
  $rp = EDA-Exec 'return 5;' 10 $false; $row2 = @(EDA-ProbeRows | Where-Object { $_.Port -eq $port })[0]
  $env:HTTP_PROXY = $keepProxy[0]; $env:HTTPS_PROXY = $keepProxy[1]; $env:ALL_PROXY = $keepProxy[2]; $script:C46.Http = $null
  $all = (CU45-Check 'proxy: a dead system proxy does not break requests or the probe (UseProxy off, raw sockets)' ($rp.ok -and $rp.result -match 'len' -and $row2.State -eq 'bridge')) -and $all
  # the link drops while code is running: the extension re-sends the result after it reconnects
  $rd = EDA-Exec 'DROPLINK' 30 $false
  $all = (CU45-Check 'resilience: link dropped while code ran -> the result is delivered after the extension reconnects (not lost, not run twice)' ($rd.ok -and $mock.Handshakes -ge 2)) -and $all
  $dl = [DateTime]::Now.AddSeconds(6); while ($b.WindowCount -lt 1 -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $mock.Dispose(); $dl = [DateTime]::Now.AddSeconds(5); while ($b.WindowCount -gt 0 -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (CU45-Check 'disconnect: the window is dropped when the EDA side closes' ($b.WindowCount -eq 0)) -and $all
  # a request issued while EDA is (re)connecting waits for it instead of failing
  $mock2 = [CU47.MockEda]::new(); $mock2.StartAfter($port, 'mock-window-2', 1500)
  $rw = EDA-Exec 'return 9;' 20 $false 12
  $all = (CU45-Check 'wait-for-window: a request sent before the extension connected is held and runs as soon as it registers' ($rw.ok -and $rw.result -match 'len')) -and $all
  $mock2.Dispose()
  # port conflict: a second bridge takes the next free port, a stranger on a port is reported as "other"
  $b2 = [CU47.Bridge]::new(); $p2 = $b2.Start()
  $blk = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, $p2 + 1); $blkOk = $true; try { $blk.Start() } catch { $blkOk = $false }
  $rows2 = @(EDA-ProbeRows)
  $all = (CU45-Check 'ports: a second bridge takes the next free port; a foreign program on a port is classified "other"' ($p2 -gt $port -and (-not $blkOk -or @($rows2 | Where-Object { $_.Port -eq ($p2 + 1) -and $_.State -ne 'bridge' }).Count -eq 1))) -and $all
  try { $blk.Stop() } catch { }; $b2.Dispose()
  # self healing
  $b.BreakListener(); $dl = [DateTime]::Now.AddSeconds(14); while ($b.Heals -lt 1 -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 200 }; Start-Sleep -Milliseconds 300
  $all = (CU45-Check 'self-healing: a listener that stops answering is re-bound by the supervisor' ($b.Heals -ge 1 -and $b.SelfCheck(1500)) ('heals=' + $b.Heals)) -and $all
  # doctor / tags / eager start
  $dr = EDA-Doctor -Quiet
  $all = (CU45-Check 'doctor: explains the state without EDA (runs, finds the bridge, gives the checklist)' ($dr.Lines.Count -ge 4 -and (($dr.Lines -join ' ') -match 'bridge on port') -and (($dr.Lines -join ' ') -match '允许外部交互'))) -and $all
  $all = (CU45-Check 'cluster: this PC can advertise the tag "eda" and the capability list asks for it' ((Get-Command EDA-Tag -ErrorAction SilentlyContinue) -and (Get-Command CU45-Caps).ScriptBlock.ToString() -match 'EDA-Tag')) -and $all
  $all = (CU45-Check 'eager start: Start-CU starts the bridge BEFORE the first drawing request, and stops it on exit' ((Get-Command Start-CU).ScriptBlock.ToString() -match 'EDA-AutoStart' -and (Get-Command Start-CU).ScriptBlock.ToString() -match 'EDA-StopBridge' -and (Get-Command EDA-AutoStart -ErrorAction SilentlyContinue))) -and $all
  # intent routing: only clear drawing jobs, never browser tasks
  $yes = @('用嘉立创EDA新建工程并画一个555闪烁LED的原理图和PCB', '在立创EDA专业版里设计一块STM32最小系统板，画原理图和PCB', 'Use EasyEDA to create a project and draw the schematic', 'eda: 画一个LED电路')
  $no = @('打开浏览器，进入百度，搜索嘉立创EDA教程', '打开记事本写一段话', '主机打开浏览，进入百度，搜索江门职业技术学院，从机打开浏览器，进入百度，搜索江门', '下载并安装嘉立创EDA', '/cluster nodes', '用Excel画一个图表')
  $bad = @(); foreach ($s in $yes) { if (-not (EDA-Intent $s)) { $bad += ('MISSED: ' + $s) } }; foreach ($s in $no) { if (EDA-Intent $s) { $bad += ('HIJACKED: ' + $s) } }
  $all = (CU45-Check 'routing: EDA drawing requests are taken, browser / other tasks (incl. the cluster example) are left to the engine' ($bad.Count -eq 0) ($bad -join ' || ')) -and $all
  $all = (CU45-Check 'routing: the mission-contract suffix is ignored when deciding' ((EDA-Intent ("打开浏览器搜索天气`n`n[MISSION CONTRACT v37 ... 画原理图 嘉立创EDA")) -eq $false)) -and $all
  # docs (only when a local copy exists)
  if (EDA-DocsFind) {
   $d1 = EDA-Doc 'SCH_PrimitiveWire.create'; $d2 = EDA-Doc 'wire create'; $d3 = EDA-Doc 'PCB_Document'; $d4 = EDA-Doc 'EPCB_LayerId'
   $all = (CU45-Check 'docs: Class.method / keywords / class list / enum lookups return real signatures' ($d1 -match 'create' -and $d2 -match 'SCH_PrimitiveWire' -and $d3 -match 'importChanges' -and $d4.Length -gt 100) ((CU-Cut $d1 80))) -and $all
  } else { CU-Say '  (docs check skipped: no local API docs - /eda docs downloads them)' 'DarkGray' }
  # agent loop with a scripted model + scripted EDA: bootstrap, doc, failing exec, repair, refused early done, verified done
  $lg = (EDA-TestAgent) -join "`n"
  $all = (CU45-Check 'agent: bootstrap -> early "done" refused -> doc -> failing exec -> repaired with the error -> verified DONE line' ($lg -match 'DONE: 完成' -and $lg -match 'const out=\{errs' -and $lg -match 'return 42' -and $lg -notmatch 'model did not see' -and $lg -notmatch 'FAILED') ($lg -replace "`n", ' | ')) -and $all
  $all = (CU45-Check 'agent: the busy flag is released afterwards' (-not $script:C46.InAgent)) -and $all
  $hl = (EDA-TestHooks) -join ' | '
  $all = (CU45-Check 'hooks: EDA text is taken (inner = cluster step / solo, outer = master); a browser task goes on to the unchanged engine / cluster; with no cluster running a role word changes nothing' ($hl -eq 'EDA:用嘉立创EDA新建工程并画原理图 | INNER:打开记事本 | EDA:用嘉立创EDA新建工程并画原理图 | CLUSTER:打开浏览器搜索嘉立创EDA教程 | EDA:在从机上用嘉立创EDA画一个LED电路的原理图') $hl) -and $all
  $all = (CU45-Check 'hooks: CU-Run / CUV-ReadTask / the inner step runner are installed' ((Get-Command CU-Run).ScriptBlock.ToString() -match 'EDA-Intent' -and (Get-Command CUV-ReadTask).ScriptBlock.ToString() -match 'test46' -and $script:C45O['CU-Run'].ToString() -match 'EDA-Intent')) -and $all
 } catch { $all = (CU45-Check ('self test crashed: ' + $_.Exception.Message) $false) -and $all }
 finally {
  $env:HTTP_PROXY = $keepProxy[0]; $env:HTTPS_PROXY = $keepProxy[1]; $env:ALL_PROXY = $keepProxy[2]
  try { if ($blk) { $blk.Stop() } } catch { }
  foreach ($x in @($mock, $mock2, $b2, $b)) { try { if ($x) { $x.Dispose() } } catch { } }
  $script:C46.Bridge = $keepBridge; $script:C46.Port = $keepPort; $script:C46.Http = $keepHttp
 }
 if ($all) { CU-Say '  CU 47.0 self test: ALL PASS' 'Green' } else { CU-Say '  CU 47.0 self test: FAILURES above' 'Red' }
 return $all
}
