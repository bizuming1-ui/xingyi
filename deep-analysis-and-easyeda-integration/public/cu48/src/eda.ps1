
# ====================================================================================================================
# CU 48.0 EDA LAYER (deeper than 46.0, not bigger). The AI drives the desktop 嘉立创EDA 专业版 (EasyEDA Pro) THROUGH ITS OWN JAVASCRIPT API instead of clicking pixels:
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
#            CU46=off = exactly 45.3.   CU47_BRIDGE=off = no eager start (46.0 behaviour).   CU48_AUTOBUILD=off = no deterministic schematic builder, CU48_WEB=off = never open the web editor by itself.   /eda <request>  forces it.
# 48.0: (1) "open the browser ... 嘉立创EDA ... draw" is now an EDA job (was refused -> pixel clicking); (2) the web editor pro.lceda.cn/editor is opened when no EDA window exists; (3) H.build builds the plan's schematic DETERMINISTICALLY (library match, grid, pin stubs carrying net names, power symbols, Protel2 netlist read-back + short/split check) and the model only repairs the report.
# Commands: /eda [status|doctor|<request>|doc <q>|js <code>|bridge|restart|windows|use <id>|docs|stop]   /test47 (/test46)   Env: CU46=off  CU46_EDA=off  CU47_BRIDGE=off  CU46_TURNS=40  CU46_DOCS=<easyeda-api folder>
# ====================================================================================================================
$script:C46 = @{ Ver = '48.0'; On = (($env:CU46 -ne 'off') -and ($env:CU44 -ne 'off')); Bridge = $null; Port = 0; Http = $null; DocJob = $null; DocIdx = $null; DocDir = ''; InAgent = $false; Stop = $false; Ok = $false }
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
nets:async()=>H.netmap(),
toPcb:async()=>{const out={};try{out.schSaved=await eda.sch_Document.save()}catch(e){out.schSaveError=String(e&&e.message||e)}const pcbs=(await eda.dmt_Pcb.getAllPcbsInfo())||[];if(!pcbs.length)return {error:'the board has no PCB document'};out.tab=await eda.dmt_EditorControl.openDocument(pcbs[0].uuid);try{await eda.dmt_EditorControl.activateDocument(out.tab)}catch(e){out.activateError=String(e&&e.message||e)}await H.sleep(1000);out.imported=await eda.pcb_Document.importChanges();return out},
snap:(v)=>Math.round(v/5)*5,
sch:async(keep)=>{if(keep)return 'kept';try{const pages=(await eda.dmt_Schematic.getAllSchematicPagesInfo())||[];if(!pages.length)return 'no schematic page';const tab=await eda.dmt_EditorControl.openDocument(pages[0].uuid);try{await eda.dmt_EditorControl.activateDocument(tab)}catch(e){}return 'page '+String(pages[0].name||pages[0].uuid)}catch(e){return 'ensure page: '+String(e&&e.message||e)}},
kind:(n)=>{const s=String(n).trim();if(/^(AGND|GNDA|AVSS)$/i.test(s))return 'AnalogGround';if(/^(GND|DGND|PGND|GNDD|VSS|0V|GROUND)$/i.test(s))return 'Ground';if(/^(\+?\d+(\.\d+)?V\d*|V(CC|DD|BAT|BUS|IN|OUT|REF|EE)\w*|[AD]VCC|AVDD|DVDD)$/i.test(s))return 'Power';return ''},
flagRot:(kind,d)=>{const t=d[0]===0?(d[1]>0?'u':'d'):(d[0]<0?'l':'r');const P={u:0,l:90,d:180,r:270};const G={d:0,r:90,u:180,l:270};return (kind==='Power'?P:G)[t]},
resolve:async(p)=>{if(p.uuid&&p.libraryUuid)return {item:{uuid:p.uuid,libraryUuid:p.libraryUuid},name:String(p.name||p.uuid)};let hits=[];if(p.supplierId){try{hits=(await eda.lib_Device.searchByProperties({supplierId:String(p.supplierId)}))||[]}catch(e){}}const keys=[p.search,p.name,p.role].filter(Boolean).map(String);for(const k of keys){if(hits.length)break;try{hits=(await eda.lib_Device.search(k,undefined,undefined,undefined,10))||[]}catch(e){}}if(!hits.length&&keys.length){const w=keys[0].split(/\s+/).filter(Boolean).sort((a,b)=>b.length-a.length)[0];if(w){try{hits=(await eda.lib_Device.search(w,undefined,undefined,undefined,10))||[]}catch(e){}}}if(!hits.length)return {err:'no library hit for '+keys.join(' / ')};const toks=String(p.search||p.name||'').toLowerCase().split(/[\s,\uff0c]+/).filter(Boolean);const val=String(p.value||'').toLowerCase().replace(/ohm|\u03c9/g,'');const sc=(h,i)=>{const t=[h.name,h.description,h.footprint,h.classification,h.manufacturerId,h.supplierId].join(' ').toLowerCase();let s=0;for(const k of toks){if(t.includes(k))s+=10}if(val&&t.includes(val))s+=6;if(/^C\d+/.test(String(h.supplierId||'')))s+=2;return s-i*0.1};let best=0,bs=-1e9;hits.forEach((h,i)=>{const s=sc(h,i);if(s>bs){bs=s;best=i}});const h=hits[best];return {item:h,name:String(h.name||'')+(h.supplierId?' ['+h.supplierId+']':'')}},
netmap:async()=>{let t;try{t=await eda.sch_Netlist.getNetlist('Protel2')}catch(e){return {error:'getNetlist: '+String(e&&e.message||e)}}if(typeof t!=='string')t=JSON.stringify(t);const nets={};const ls=t.split(/\r?\n/);let i=0,n=0;while(i<ls.length){if(ls[i].trim()==='('){const name=(ls[i+1]||'').trim();const pins=[];i+=2;while(i<ls.length&&ls[i].trim()!==')'){const m=ls[i].trim().split(/\s+/)[0];if(m)pins.push(m);i++}nets[name]=(nets[name]||[]).concat(pins);n++}i++}if(!n)return {error:'no nets parsed from the netlist',raw:String(t).slice(0,400)};return {nets,count:n}},
check:(exp,nl)=>{if(!nl||!nl.nets)return {ok:false,problems:[(nl&&nl.error)||'no netlist']};const A=nl.nets;const pinNet={};for(const k of Object.keys(A)){for(const p of A[k])pinNet[p]=k}const bad=[];const byAct={};for(const k of Object.keys(exp)){const names=new Set();for(const p of exp[k]){if(!pinNet[p])bad.push(k+': '+p+' is not in any net');else{names.add(pinNet[p]);(byAct[pinNet[p]]=byAct[pinNet[p]]||new Set()).add(k)}}if(names.size>1)bad.push(k+': split into '+Array.from(names).join(' | '))}for(const a of Object.keys(byAct)){if(byAct[a].size>1)bad.push('SHORT: '+Array.from(byAct[a]).join(' + ')+' are one net ('+a+')')}return {ok:!bad.length,problems:bad.slice(0,20)}},
build:async(spec)=>{const R={placed:[],errors:[],warnings:[]};const T0=Date.now();spec=spec||{};const parts=Array.isArray(spec.parts)?spec.parts:[];const nm={};const nin=spec.nets||{};if(Array.isArray(nin)){for(const s of nin){const m=String(s).match(/^\s*([^:\uff1a]+?)\s*[:\uff1a]\s*(.*)$/);if(m){const k=m[1].trim();nm[k]=(nm[k]||[]).concat(m[2].split(/[\s,\uff0c;\uff1b]+/).filter(Boolean))}}}else{for(const k of Object.keys(nin)){const v=nin[k];nm[k]=Array.isArray(v)?v.map(String):String(v).split(/[\s,\uff0c;\uff1b]+/).filter(Boolean)}}
R.page=await H.sch(spec.keepPage);
const res=await Promise.all(parts.map(p=>H.resolve(p).catch(e=>({err:String(e&&e.message||e)}))));
const X0=spec.x0||2000,Y0=spec.y0||2000,S=30,W=spec.width||2600;let cx=X0,cy=Y0,rowH=0;const E={};
const bx=(ps)=>({minX:Math.min(...ps.map(q=>q.x)),maxX:Math.max(...ps.map(q=>q.x)),minY:Math.min(...ps.map(q=>q.y)),maxY:Math.max(...ps.map(q=>q.y))});
const order=parts.map((p,i)=>i).sort((a,b)=>{const ka=/^U/i.test(String(parts[a].ref||''))?0:1,kb=/^U/i.test(String(parts[b].ref||''))?0:1;return ka-kb||a-b});
for(const i of order){const p=parts[i],r=res[i];const ref=String(p.ref||('P'+(i+1)));if(!r||r.err||!r.item){R.errors.push(ref+': '+((r&&r.err)||'unresolved'));continue}
try{const ax=cx,ay=cy;const pl=await H.place(r.item,ax,ay,ref,Number(p.rot)||0);if(pl.modifyError)R.warnings.push(ref+': designator not set ('+pl.modifyError+')');let pins=pl.pins||[];if(!pins.length){R.warnings.push(ref+': placed, but no pins could be read');E[ref]={id:pl.id,pins:[],box:null};continue}
if(pins.some(q=>!isFinite(q.x)||!isFinite(q.y))){R.errors.push(ref+': pin positions are unreadable - inspect one pin with H.keys(pin)');E[ref]={id:pl.id,pins:[],box:null};continue}
let b=bx(pins);const w=b.maxX-b.minX,h=b.maxY-b.minY;
if(cx>X0&&cx+S+w+S>X0+W){cx=X0;cy=cy+rowH+120;rowH=0}
const dx=H.snap(cx+S-b.minX),dy=H.snap(cy-b.minY);
if(dx||dy){try{await eda.sch_PrimitiveComponent.modify(pl.id,{x:ax+dx,y:ay+dy});pins=await H.pins(pl.id);b=bx(pins)}catch(e){R.warnings.push(ref+': move failed - '+String(e&&e.message||e))}}
E[ref]={id:pl.id,pins,box:b};cx=H.snap(b.maxX+S+80);rowH=Math.max(rowH,h);
R.placed.push({ref,part:r.name,pins:pins.length,at:[Math.round(b.minX),Math.round(b.minY)]})}catch(e){R.errors.push(ref+': place failed - '+String(e&&e.message||e))}}
const dir=(e,q)=>{const b=e.box;if(e.pins.length<2){const r=((Number(q.rot)||0)%360+360)%360;return r===0?[-1,0]:r===90?[0,-1]:r===180?[1,0]:[0,1]}const w=b.maxX-b.minX,h=b.maxY-b.minY;let horiz;if(w<1)horiz=false;else if(h<1)horiz=true;else{horiz=Math.min(q.x-b.minX,b.maxX-q.x)<=Math.min(q.y-b.minY,b.maxY-q.y)}if(horiz)return [q.x<(b.minX+b.maxX)/2?-1:1,0];return [0,q.y<(b.minY+b.maxY)/2?-1:1]};
const exp={};const used={};
for(const k of Object.keys(nm)){const kind=H.kind(k);exp[k]=[];for(const tok of nm[k]){const t=String(tok);let j=t.indexOf('.');if(j<0)j=t.indexOf(':');if(j<0)j=t.lastIndexOf('-');if(j<1){R.errors.push(k+': bad pin reference '+t);continue}
const ref=t.slice(0,j),pn=t.slice(j+1);const e=E[ref];if(!e){R.errors.push(k+': '+t+' - part '+ref+' is not on the sheet');continue}
let m=e.pins.filter(q=>String(q.number)===pn);if(!m.length)m=e.pins.filter(q=>String(q.name).toLowerCase()===pn.toLowerCase());
if(!m.length){R.errors.push(k+': '+ref+' has no pin '+pn+' (pins: '+e.pins.slice(0,24).map(q=>q.number+':'+q.name).join(' ')+')');continue}
for(const q of m){const key=ref+'-'+q.number;if(used[key]){if(used[key]!==k)R.warnings.push(key+' is listed in two nets ('+used[key]+', '+k+'); the first one is kept');continue}used[key]=k;exp[k].push(key);
const d=dir(e,q);const L=kind?20:30;const ex=q.x+d[0]*L,ey=q.y+d[1]*L;
try{const w=await eda.sch_PrimitiveWire.create([q.x,q.y,ex,ey],k);if(!w)R.errors.push(key+': the wire was not created');if(kind){const f=await eda.sch_PrimitiveComponent.createNetFlag(kind,k,ex,ey,H.flagRot(kind,d),false);if(!f)R.warnings.push(key+': the '+k+' symbol was not created')}}catch(e2){R.errors.push(key+': '+String(e2&&e2.message||e2))}}}}
const un=[];for(const ref of Object.keys(E)){for(const q of E[ref].pins){if(!used[ref+'-'+q.number])un.push(ref+'.'+q.number+(q.name?'('+q.name+')':''))}}if(un.length)R.unconnectedPins=un.slice(0,40);
try{await eda.sch_Document.save();R.saved=true}catch(e){R.saved='save failed: '+String(e&&e.message||e)}
R.verify=H.check(exp,await H.netmap());R.ms=Date.now()-T0;R.ok=!R.errors.length&&R.verify.ok;return R}};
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
  if ($stage -eq 0 -and $c.WebOpened) { $stage = 1; CU-Say '  [eda] web editor opened: log in at pro.lceda.cn if asked; the extension "Run API Gateway" must be installed with 允许外部交互 ticked; if Chrome/Edge asks to "access devices on your local network" click 允许. It connects 3~30 s after the editor has loaded (top menu API Gateway -> 重新连接 = immediate).' 'Yellow' }
  elseif ($stage -eq 0) { $stage = 1; CU-Say '  [eda] waiting for 嘉立创EDA (open it; the extension "Run API Gateway" connects by itself, top menu "API Gateway" -> 重新连接 makes it immediate) ...' 'Yellow' }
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
 if ($pi.Count) { & $add ('嘉立创EDA / EasyEDA is running on this PC: ' + ($pi -join ', ')) '[ ok ]' } else { $bad = $true; & $add ('no 嘉立创EDA / EasyEDA window was found on THIS PC (desktop client or a browser tab on pro.lceda.cn/editor). In a cluster every PC needs its own EDA: open 嘉立创EDA 专业版 on ' + [Environment]::MachineName) '[warn]' }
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
- exec: "code" is the BODY of  async function(eda){...}.  Use return to send back SMALL JSON-serialisable data (summarise arrays). await every promise. NO comments, no Node/DOM APIs, no alert/confirm. The helper object H is predefined (do not redeclare it): H.find(['NE555','0603 10k'],5) searches the library for many keys IN PARALLEL; H.where() = current project + document; H.keys(obj) lists what an object offers; H.sleep(ms); H.mm2mil(mm); H.mm2sch(mm); H.pins(primitiveId) = [{number,name,x,y,rot}] of a placed part; H.place(searchHit,x,y,designator,rot) = place + set designator, returns {id,pins}; H.wire(net,[x1,y1,x2,y2,...]); H.nets() = the netlist; H.toPcb() = save the schematic, open the PCB document and importChanges(); H.build(spec) = the whole schematic in ONE call (see FACT 8); H.netmap() = {nets:{NAME:['R1-1','U1-8']}} read from the Protel2 netlist. Keep one exec under ~25 s; PCB auto layout / auto routing must use the start* job APIs and be polled in later execs.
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
8 SCHEMATIC = H.build(spec) (deterministic, preferred): spec={parts:[{ref:'U1',search:'NE555',value:'',supplierId:'C..(optional)'}],nets:['VCC: U1.8 U1.4 R1.1','GND: U1.1 C1.2']} (a net member = designator.pinNumber or designator.pinName). It searches the library (best match), places the parts on a tidy grid, sets designators, draws a SHORT wire carrying the net name from every listed pin (wires with the same net name ARE connected; this is the safe way - never draw long wires between parts, overlapping wires of different nets are silently shorted), adds Power/Ground symbols for VCC/GND/+5V/3V3..., saves, reads the netlist back and returns {ok,errors,warnings,unconnectedPins,verify:{ok,problems},placed}. HISTORY turn 0 AUTOBUILD may already hold such a report of the plan: fix ONLY what it lists (wrong library part -> delete it and H.place the right one, then H.wire stubs; wrong pin -> a stub with H.wire; never place a designator twice). To add parts later call H.build({keepPage:true,parts:[only the new ones],nets:[only the pins of the new parts]}). DONE needs verify.ok==true or your own H.netmap() read-back proving every net.
7 Never repeat a failing call unchanged: read the error, doc-check the signature, change the approach. If an API consistently fails although the call matches the docs it may be blocked by the edition/permission - say so in "fail".
'@

function EDA-Raw([string]$task) { $k = $task.IndexOf("`n`n[MISSION CONTRACT v37"); if ($k -gt 0) { $task = $task.Substring(0, $k) }; return $task.Trim() }
function EDA-Intent([string]$t) {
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
function EDA-OpenWeb([string]$request) {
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
{"newProject":true|false,"projectName":"short friendly project name in the user's language","spec":"<=120 words: function, supply voltage, board size in mm, layers, special rules","parts":[{"ref":"U1","role":"what it is","search":"library search keyword e.g. NE555 or 0603 10k resistor","value":"10k","supplierId":"LCSC number like C1525 only if you are sure"}],"nets":["VCC: U1.8 U1.4 R1.1","GND: U1.1 C1.2"],"doSchematic":true|false,"doPcb":true|false}
Rules: newProject is true unless the user clearly wants to work in the project that is already open. Choose common, cheap JLC basic parts (0603 passives, 2-layer board). Keep the part list complete and the nets consistent with real pin numbers. Max 40 parts. Net names: VCC, GND, +5V, 3V3 for power (they become power symbols). EVERY pin that is used must appear in a net, written as designator.pinNumber (resistors, capacitors, LEDs: pins 1 and 2; an LED: 1 = cathode K, 2 = anode A; polarised parts: check the datasheet order). Pins that are not listed stay unconnected. Do not ask questions.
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
  if (-not ($pr -and $pr.Connected)) { [void](EDA-OpenWeb $request); $pr = EDA-Wait 90 }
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
  # 48.0: the plan's parts and nets are built DETERMINISTICALLY inside EDA (library search -> grid placement -> short named wires from every pin -> netlist read-back); the model only repairs what the report flags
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
  if ($line -and $line -match '^/(eda|test46|test47|test48)(\s|$)') { try { EDA-Cmd $line } catch { CU-Say ('  eda: ' + $_.Exception.Message) 'Red' }; continue }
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
 if ($t -match '^/test4[678]\b') { [void](EDA-SelfTest); return }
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
   if ($system -match 'lead engineer') { return '{"newProject":true,"projectName":"测试555","spec":"555 blinker","parts":[{"ref":"U1","role":"timer","search":"NE555"}],"nets":["VCC: U1.8"],"doSchematic":true,"doPcb":true}' }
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
 CU-Say '  CU 48.0 self test (own bridge + mock EDA window on loopback; EasyEDA itself is not needed)' 'Cyan'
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
  $yes = @('用嘉立创EDA新建工程并画一个555闪烁LED的原理图和PCB', '在立创EDA专业版里设计一块STM32最小系统板，画原理图和PCB', 'Use EasyEDA to create a project and draw the schematic', 'eda: 画一个LED电路', '打开一个浏览器，进入百度，进入嘉立创EDA专业版，新建一个工程，绘制一个简单的电路原理图', '打开浏览器进入嘉立创EDA专业版，画一个555闪烁灯的原理图')
  $no = @('打开浏览器，进入百度，搜索嘉立创EDA教程', '打开记事本写一段话', '主机打开浏览，进入百度，搜索江门职业技术学院，从机打开浏览器，进入百度，搜索江门', '下载并安装嘉立创EDA', '/cluster nodes', '用Excel画一个图表', '打开浏览器，进入百度，搜索嘉立创EDA原理图怎么画', '打开浏览器搜索嘉立创EDA原理图', '打开浏览器进入嘉立创EDA专业版官网')
  $bad = @(); foreach ($s in $yes) { if (-not (EDA-Intent $s)) { $bad += ('MISSED: ' + $s) } }; foreach ($s in $no) { if (EDA-Intent $s) { $bad += ('HIJACKED: ' + $s) } }
  $all = (CU45-Check 'routing: EDA drawing requests are taken, browser / other tasks (incl. the cluster example) are left to the engine' ($bad.Count -eq 0) ($bad -join ' || ')) -and $all
  $all = (CU45-Check 'routing: the mission-contract suffix is ignored when deciding' ((EDA-Intent ("打开浏览器搜索天气`n`n[MISSION CONTRACT v37 ... 画原理图 嘉立创EDA")) -eq $false)) -and $all
  $pl = [pscustomobject]@{ parts = @([pscustomobject]@{ ref = 'U1'; search = 'NE555'; value = ''; role = 'timer'; supplierId = 'C1525' }, [pscustomobject]@{ ref = 'R1'; search = '0603 10k'; value = '10k'; role = 'r' }); nets = @('VCC: U1.8 R1.1', [pscustomobject]@{ name = 'GND'; pins = @('U1.1', 'R1.2') }) }
  $spj = EDA-Spec $pl
  $all = (CU45-Check 'build: the plan becomes the spec of H.build (parts, supplier id kept, both net notations)' ($spj -match '"ref":"U1"' -and $spj -match '"supplierId":"C1525"' -and $spj -match '"GND: U1.1 R1.2"' -and $spj -match '"nets":\["VCC: U1.8 R1.1"' -and $spj -notmatch '"supplierId":"C1525".*"supplierId"') $spj) -and $all
  $all = (CU45-Check 'build: the JS helper carries the deterministic builder, the netlist parser and the checker' ($script:C46H -match 'build:async' -and $script:C46H -match 'netmap:async' -and $script:C46H -match "getNetlist\('Protel2'\)" -and $script:C46H -match 'check:\(exp,nl\)')) -and $all
  $all = (CU45-Check 'web editor: with no EDA window the browser version is the fallback (command exists; CU48_WEB=off disables)' ((Get-Command EDA-OpenWeb -ErrorAction SilentlyContinue) -and (Get-Command EDA-Run).ScriptBlock.ToString() -match 'EDA-OpenWeb' -and (Get-Command EDA-Run).ScriptBlock.ToString() -match 'H\.build')) -and $all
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
 if ($all) { CU-Say '  CU 48.0 self test: ALL PASS' 'Green' } else { CU-Say '  CU 48.0 self test: FAILURES above' 'Red' }
 return $all
}
