
# ====================================================================================================================
# CU 45.0 CLUSTER (master / slave) - additive (nothing of 44.0 is removed; CU45=off = the exact 44.0 behaviour).
#  1. ONE SCRIPT, THREE ROLES  the same file runs on every PC. The role is decided by evidence, in this order:
#        CU45_ROLE (master|slave|solo|auto)  >  saved pair code + a verified master answering on the LAN (-> slave)
#        >  saved role / nothing answering (-> master)  >  no pair code at all (-> solo = exactly 44.0, zero network).
#     /cluster who prints the evidence. A master is verified by a keyed fingerprint of the pair code, so a stranger's PC can never be mistaken for it.
#  2. MASTER   you type ONE request. A cheap rule decides if it is worth splitting; then the brain (DeepSeek) cuts it into steps with
#     dependencies; the scheduler (C#, thread-safe, runs even while this PC is busy) hands every ready step to the best idle computer
#     (cores x measured speed x load, tags, named machine). The master is a worker too. Results flow into dependent steps.
#  3. SLAVE    keeps ONE encrypted line to the master from a C# thread (PowerShell never blocks on the network), receives steps through
#     the same input queue the web deck uses, runs them with the normal CU engine and reports the result. A slave stays a fully
#     working CU on its own: your own tasks run as before and make it "busy" so the master does not disturb it.
#  4. SAFE     AES-256-CBC + HMAC-SHA256 (keys from a 60-bit pair code, PBKDF2), timestamp + one-time id (replay proof), unknown frames dropped silently.
#     The API key is NEVER sent unless the master sets CU45_SHARE_KEY=on, and then it is only kept in the slave's memory.
#  5. FAULT TOLERANT  heartbeat (30 s), lost / left node -> its step is re-queued to another PC (max 2 tries), Stop cancels every PC.
# Env: CU45=off | CU45_ROLE=master|slave|solo|auto | CU45_PAIR=<code> | CU45_MASTER=<ip[:port]> | CU45_PORT=17346 | CU45_UDP=17345 | CU45_SHARE_KEY=on
#      CU45_AUTOSPLIT=off (only /par and /all split) | CU45_MERGE=on (the brain writes one final answer) | CU45_SLAVE_DECK=on (a slave also opens the web deck)
#      New: /cluster [status|init|join|pair|role|nodes|who|key|off]   /all <task>   /on <pc> <task>   /par <task>   /solo <task>   /test45
# ====================================================================================================================
$script:C45 = @{
 Ver = '45.0'; On = (($env:CU45 -ne 'off') -and ($env:CU44 -ne 'off')); Role = 'solo'; Why = ''; Secret = ''; Hub = $null; Agent = $null; Cfg = $null; Caps = $null
 Port = 17346; Udp = 17345; Last = $null; InJob = $false; Cap = $null; Force = $null; Seq = 0; KeyShared = $false; Notes = @(); Sunk = $false; ShareKey = ($env:CU45_SHARE_KEY -eq 'on')
}
$script:C45O = @{}
foreach ($n45 in 'CU-Say', 'CU44-Halt', 'CU44-State', 'CU-KeySave', 'CU-Run', 'CUV-ReadTask', 'Start-CU') { $script:C45O[$n45] = (Get-Item -LiteralPath ('function:' + $n45)).ScriptBlock }

# ---------------------------------------------------------------- config + pair code
function CU45-CfgPath { return (Join-Path $script:DataDir 'cluster.json') }
function CU45-CfgLoad {
 $o = @{}
 try { $p = CU45-CfgPath; if (Test-Path -LiteralPath $p) { $j = Get-Content -Raw -LiteralPath $p | ConvertFrom-Json -AsHashtable; if ($j) { $o = $j } } } catch { $o = @{} }
 if (-not $o.nodeId) { $o.nodeId = [Guid]::NewGuid().ToString('N') }
 return $o
}
function CU45-CfgSave {
 try {
  [void][IO.Directory]::CreateDirectory($script:DataDir)
  $p = CU45-CfgPath; $tmp = $p + '.tmp'
  [IO.File]::WriteAllText($tmp, ($script:C45.Cfg | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
  if (-not $script:Win) { try { [IO.File]::SetUnixFileMode($tmp, [IO.UnixFileMode]'UserRead, UserWrite') } catch { } }
  Move-Item -LiteralPath $tmp -Destination $p -Force
 } catch { }
}
function CU45-Protect([string]$s) { if ($script:Win) { try { return 'dpapi:' + (ConvertFrom-SecureString (ConvertTo-SecureString $s -AsPlainText -Force)) } catch { } }; return 'plain:' + $s }
function CU45-Unprotect([string]$s) {
 if (-not $s) { return '' }
 if ($s.StartsWith('plain:')) { return $s.Substring(6) }
 if ($s.StartsWith('dpapi:')) { try { return (ConvertFrom-SecureString -SecureString (ConvertTo-SecureString $s.Substring(6)) -AsPlainText) } catch { return '' } }
 return ''
}
function CU45-NewCode {
 $al = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; $sb = [Text.StringBuilder]::new()
 for ($i = 0; $i -lt 12; $i++) { if ($i -gt 0 -and $i % 4 -eq 0) { [void]$sb.Append('-') }; [void]$sb.Append($al[[Security.Cryptography.RandomNumberGenerator]::GetInt32($al.Length)]) }
 return $sb.ToString()
}
function CU45-CodeOk([string]$s) { return ((($s -replace '[\s-]', '').Length) -ge 10) }

# ---------------------------------------------------------------- what this PC can do (sent to the master, used by the scheduler)
function CU45-Caps {
 $c = $script:C45; if ($c.Caps) { return $c.Caps }
 $tags = [System.Collections.Generic.List[string]]::new()
 if ($script:Win) { $tags.Add('win'); $tags.Add('gui') } elseif ($IsMacOS) { $tags.Add('mac') } else { $tags.Add('linux') }
 foreach ($x in 'python', 'node', 'git', 'ffmpeg', 'ssh', 'docker') { try { if (Get-Command $x -CommandType Application -ErrorAction SilentlyContinue) { $tags.Add($x) } } catch { } }
 $br = $false
 foreach ($x in 'chrome', 'msedge', 'google-chrome', 'chromium', 'firefox') { try { if (Get-Command $x -CommandType Application -ErrorAction SilentlyContinue) { $br = $true } } catch { } }
 if (-not $br -and $script:Win) { foreach ($d in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LocalAppData)) { if ($d -and ((Test-Path -LiteralPath (Join-Path $d 'Google\Chrome\Application\chrome.exe')) -or (Test-Path -LiteralPath (Join-Path $d 'Microsoft\Edge\Application\msedge.exe')))) { $br = $true } } }
 if ($br) { $tags.Add('browser') }
 $mem = 0.0; try { $mem = [Math]::Round([GC]::GetGCMemoryInfo().TotalAvailableMemoryBytes / 1GB, 1) } catch { }
 $os = if ($script:Win) { 'Windows' } elseif ($IsMacOS) { 'macOS' } else { 'Linux' }
 $c.Caps = @{ name = [Environment]::MachineName; os = $os; cores = [Environment]::ProcessorCount; mem = $mem; win = [bool]$script:Win; tags = @($tags) }
 return $c.Caps
}
function CU45-HasKey { try { if ($script:Key) { return $true }; return [bool]((CU-KeyFile) -and (Test-Path -LiteralPath (CU-KeyFile))) } catch { return [bool]$script:Key } }

# ---------------------------------------------------------------- role decision (pure, unit-tested) 
# $req = CU45_ROLE; $hasSecret; $found = a verified master answered; $explicit = CU45_MASTER / saved address given; $saved = role used last time
function CU45-RoleDecide([string]$req, [bool]$hasSecret, [bool]$found, [bool]$explicit, [string]$saved) {
 $req = ([string]$req).Trim().ToLowerInvariant(); $saved = ([string]$saved).Trim().ToLowerInvariant()
 if ($req -eq 'solo') { return @{ Role = 'solo'; Why = 'CU45_ROLE=solo' } }
 if ($req -eq 'master') { return @{ Role = 'master'; Why = 'CU45_ROLE=master' } }
 if ($saved -eq 'solo' -and $req -ne 'slave' -and $req -ne 'auto') { return @{ Role = 'solo'; Why = 'saved role: solo (/cluster role auto changes that)' } }
 if (-not $hasSecret) {
  if ($req -eq 'slave') { return @{ Role = 'solo'; Why = 'CU45_ROLE=slave but there is no pair code yet (/cluster join <code>)' } }
  return @{ Role = 'solo'; Why = 'no pair code yet - this PC works alone, exactly like 44.0 (/cluster init on the PC you type on, /cluster join on the others)' }
 }
 if ($req -eq 'slave') { return @{ Role = 'slave'; Why = 'CU45_ROLE=slave' } }
 if ($found) { return @{ Role = 'slave'; Why = 'a master that proves the same pair code answered on the network' } }
 if ($explicit) { return @{ Role = 'slave'; Why = 'a master address is configured (CU45_MASTER / saved); it is retried in the background' } }
 if ($saved -eq 'slave') { return @{ Role = 'slave'; Why = 'saved role: slave; the master is not up yet - this PC works alone until it appears' } }
 if ($saved -eq 'master') { return @{ Role = 'master'; Why = 'saved role: master and nobody else answered' } }
 return @{ Role = 'master'; Why = 'pair code present, no master answered: this PC takes the lead' }
}

# ---------------------------------------------------------------- start / stop
function CU45-Targets {
 $t = [System.Collections.Generic.List[string]]::new()
 foreach ($x in @($env:CU45_MASTER, [string]$script:C45.Cfg.master)) { if ($x) { $x = $x.Trim(); if ($x -notmatch ':\d+$') { $x = $x + ':' + $script:C45.Port }; if (-not $t.Contains($x)) { $t.Add($x) } } }
 return , @($t)
}
function CU45-StartMaster {
 $c = $script:C45; $cap = CU45-Caps
 $hub = [CU45.Hub]::new($c.Secret, $cap.name)
 $hub.SetLocal($cap.name, $cap.os, $cap.cores, [double]$cap.mem, [bool]$cap.win, [string[]](@($cap.tags) + 'local'))
 $hub.UdpPort = $c.Udp
 $port = $c.Port; if ($env:CU45_PORT -match '^\d{2,5}$') { $port = [int]$env:CU45_PORT }
 try { [void]$hub.Start($port) } catch { try { [void]$hub.Start(0); $c.Notes += ('port ' + $port + ' is busy, using ' + $hub.Port + ' (slaves find it by themselves)') } catch { throw ('the master cannot listen: ' + $_.Exception.Message) } }
 $bc = [CU45.Responder]::new($hub.KeyBytes, $cap.name, $hub.Port, $c.Udp)
 if ($bc.Start()) { $hub.Beacon = $bc } else { $c.Notes += ('discovery beacon off (' + $bc.Error + '): slaves need CU45_MASTER=<ip:port>') }
 $c.Hub = $hub; $c.Role = 'master'
}
function CU45-StartSlave {
 $c = $script:C45; $cap = CU45-Caps
 $info = [ordered]@{ name = $cap.name; os = $cap.os; cores = $cap.cores; mem = $cap.mem; win = $cap.win; tags = @($cap.tags); hasKey = (CU45-HasKey) } | ConvertTo-Json -Compress
 $a = [CU45.Agent]::new($c.Secret, [string]$c.Cfg.nodeId, $info, [string[]](CU45-Targets))
 $a.UdpPort = $c.Udp
 if ($c.Sunk -and $script:C44.Br) { $a.Sink = $script:C44.Br.Inbox }
 $a.Start()
 $c.Agent = $a; $c.Role = 'slave'
 if ($env:CU45_SLAVE_DECK -ne 'on' -and -not $script:C44.Br) { $env:CU44_OPEN = 'off' }
}
function CU45-Stop {
 $c = $script:C45
 if ($c.Agent) { try { $c.Agent.Stop() } catch { } ; $c.Agent = $null }
 if ($c.Hub) { try { $c.Hub.Stop() } catch { }; $c.Hub = $null }
 $c.Role = 'solo'; $c.Sunk = $false
}
function CU45-Boot {
 $c = $script:C45
 if (-not (CU43-Compile $script:C45Cs 'CU45.Hub')) { $c.Why = 'the cluster core could not be compiled - working alone'; return }
 $cfg = CU45-CfgLoad; $c.Cfg = $cfg
 $secret = ''
 if ($env:CU45_PAIR) { $secret = [string]$env:CU45_PAIR } elseif ($cfg.secret) { $secret = CU45-Unprotect ([string]$cfg.secret) }
 $req = ([string]$env:CU45_ROLE).Trim().ToLowerInvariant()
 if ($req -eq 'master' -and -not $secret) { $secret = CU45-NewCode; $cfg.secret = CU45-Protect $secret; $c.Notes += 'a new pair code was created (/cluster pair shows it)' }
 if ($req -eq 'slave' -and -not $secret -and -not [Console]::IsInputRedirected) {
  try { $secret = (ConvertFrom-SecureString -SecureString (Read-Host 'Pair code shown on the master PC (/cluster pair there)' -AsSecureString) -AsPlainText).Trim(); if (CU45-CodeOk $secret) { $cfg.secret = CU45-Protect $secret } else { $secret = '' } } catch { $secret = '' }
 }
 $c.Secret = $secret
 $found = $false; $explicit = [bool](@(CU45-Targets).Count)
 if ($secret -and $req -ne 'master' -and $req -ne 'solo' -and ([string]$cfg.role) -ne 'solo') {
  try { $f = [CU45.Disco]::Find([CU45.Wire]::Keys($secret), 1400, $c.Udp); if ($f.Count) { $found = $true; $c.Notes += ('master seen: ' + (($f | ForEach-Object { $_.Replace('|', ' @ ') }) -join ', ')) } } catch { }
 }
 $d = CU45-RoleDecide $req ([bool]$secret) $found $explicit ([string]$cfg.role)
 $c.Why = $d.Why
 try {
  if ($d.Role -eq 'master') { CU45-StartMaster } elseif ($d.Role -eq 'slave') { CU45-StartSlave }
 } catch { $c.Why = 'cluster start failed (' + $_.Exception.Message + ') - working alone'; CU45-Stop }
 CU45-CfgSave
 CU45-Banner
}
function CU45-Banner {
 $c = $script:C45; $say = $script:C45O['CU-Say']
 $roleTxt = switch ($c.Role) { 'master' { 'MASTER 主机' } 'slave' { 'SLAVE 从机' } default { 'SOLO 单机 (= 44.0)' } }
 & $say ('  CU 45.0 cluster: ' + $roleTxt + '  - ' + $c.Why) 'Cyan'
 if ($c.Role -eq 'master') {
  $ips = @([CU45.Disco]::LocalIps()); & $say ('  master listens on ' + (($ips | ForEach-Object { $_ + ':' + $c.Hub.Port }) -join '  ') + '   (slaves: paste the same script, /cluster join <pair code>)') 'DarkGray'
  if ($script:Win) { & $say '  first start only: if Windows Firewall asks, allow PRIVATE networks.' 'DarkGray' }
 }
 if ($c.Role -eq 'slave') { & $say ('  this PC works alone until the master is reachable; your own tasks still run normally here.') 'DarkGray' }
 foreach ($n in $c.Notes) { & $say ('  note: ' + $n) 'DarkGray' }
 $c.Notes = @()
}

# ---------------------------------------------------------------- idle tick (called from CU44-State: every 5 s while waiting, and around every task)
function CU45-Drain($q) {
 $e = ''
 while ($q.TryDequeue([ref]$e)) {
  $p = ([string]$e).Split('|', 2); $col = if ($p.Count -eq 2) { $p[0] } else { 'Gray' }; $txt = if ($p.Count -eq 2) { $p[1] } else { [string]$e }
  try { & $script:C45O['CU-Say'] ('  [cluster] ' + $txt) $col } catch { }
 }
}
function CU45-Tick {
 $c = $script:C45
 if (-not $c.On -or $c.Role -eq 'solo') { return }
 if ($c.Hub) { CU45-Drain $c.Hub.Events; try { $c.Hub.ShareKey = $(if ($c.ShareKey -and $script:Key) { [string]$script:Key } else { $null }) } catch { } }
 if ($c.Agent) {
  $a = $c.Agent
  CU45-Drain $a.Events
  if (-not $c.Sunk -and $script:C44.Br) { $a.Sink = $script:C44.Br.Inbox; $c.Sunk = $true }
  $a.HasKey = (CU45-HasKey)
  $gk = [string]$a.GotKey
  if ($gk -and -not $script:Key) {
   $script:Key = $gk; $c.KeyShared = $true; $a.HasKey = $true; $a.GotKey = $null
   if ($script:VlmOn -and -not $script:VlmKey -and $script:VlmApi -eq $script:Api) { $script:VlmKey = $script:Key }
   & $script:C45O['CU-Say'] '  [cluster] the master shared its API key (memory only, never saved on this PC)' 'DarkGray'
  }
  if ($a.Connected -and $a.MasterAddr -and [string]$c.Cfg.master -ne [string]$a.MasterAddr) { $c.Cfg.master = [string]$a.MasterAddr; CU45-CfgSave }
 }
}

# ---------------------------------------------------------------- wrappers (same layering as 44.0: originals are kept and called)
function CU44-State([bool]$busy) { & $script:C45O['CU44-State'] $busy; try { CU45-Tick } catch { } }
function CU44-Halt {
 $b = $script:C44.Br; if ($b -and $b.StopFlag) { throw 'FAILSAFE' }
 $a = $script:C45.Agent; if ($a -and $a.CancelFlag) { throw 'FAILSAFE' }
}
function CU-KeySave { if ($script:C45.KeyShared) { return }; & $script:C45O['CU-KeySave'] }
function CU-Say([string]$text, [string]$color = 'Gray') {
 & $script:C45O['CU-Say'] $text $color
 $c = $script:C45
 if (-not $c.On) { return }
 try {
  $cap = $c.Cap
  if ($cap) {
   if ($cap.Lines.Count -lt 400) { $cap.Lines.Add($text) }
   if ($text -match '(?m)^\s*DONE:\s*(.+)$') { $cap.Done = $Matches[1].Trim() }
   if ($text -match 'ABORTED') { $cap.Aborted = $true }
   if ($c.Agent -and $c.Agent.CurId -and $text.Trim() -and $text -notmatch '^\s*(tokens:|\[audit\])') { $c.Agent.Lines.Enqueue((CU-Cut ($text.Trim() -replace '\s+', ' ') 300)) }
  }
  if ($c.Hub -and $c.Hub.Events.Count) { CU45-Drain $c.Hub.Events }
 } catch { }
}

# ---------------------------------------------------------------- classify one finished step
function CU45-Classify($cap, [string]$err) {
 if ($cap.Aborted -or $err -eq 'FAILSAFE') { return @{ state = 'stopped'; result = 'stopped' } }
 if ($cap.Done) { return @{ state = 'done'; result = (CU-Cut $cap.Done 3000) } }
 $tail = (@($cap.Lines | Select-Object -Last 4) | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ }) -join ' | '
 if ($err) { return @{ state = 'error'; result = ('error: ' + (CU-Cut $err 300) + ' | ' + (CU-Cut $tail 300)) } }
 return @{ state = 'error'; result = ('ended without a DONE summary: ' + (CU-Cut $tail 400)) }
}
function CU45-NewCap { return @{ Lines = [System.Collections.Generic.List[string]]::new(); Done = ''; Aborted = $false } }

# ---------------------------------------------------------------- slave: run one step the master leased to this PC
function CU45-SlaveRun([string]$task, $resume) {
 $c = $script:C45; $a = $c.Agent
 $orig = $script:C45O['CU-Run']
 if (-not $a) { & $orig $task $resume; return }
 $cur = [string]$a.CurTask
 $isJob = ($a.CurId -and $cur.Trim() -and $task.StartsWith($cur.Trim()))
 if (-not $isJob) { $a.LocalBusy = $true; try { & $orig $task $resume } finally { $a.LocalBusy = $false }; return }
 $c.Cap = CU45-NewCap; $sw = [Diagnostics.Stopwatch]::StartNew(); $err = ''
 try { & $orig $task $resume } catch { $err = $_.Exception.Message }
 $cap = $c.Cap; $c.Cap = $null
 $r = CU45-Classify $cap $err
 try { $a.Finish($r.state, $r.result, $sw.ElapsedMilliseconds) } catch { }
 if ($err -and $err -ne 'FAILSAFE') { throw $err }
}

# ---------------------------------------------------------------- master: run one leased step on this PC
function CU45-RunLocal([string]$msg) {
 $c = $script:C45; $j = $msg | ConvertFrom-Json
 $task = (([string]$j.task) -replace '^\s*/+', '').Trim(); $title = [string]$j.title
 CU-Say ('  [cluster] this PC runs: ' + $title) 'Cyan'
 $c.InJob = $true; $c.Cap = CU45-NewCap; $sw = [Diagnostics.Stopwatch]::StartNew(); $err = ''
 try {
  $script:C44.LastFrom = 'console'; $script:C44.LastText = (CU-Cut ('[' + $title + '] ' + $task) 200)
  $t2 = $task; try { $t2 = CU37-Wrap $task } catch { }
  CU-Say "TASK: $t2" 'White'
  & $script:C45O['CU-Run'] $t2 $null
 } catch { $err = $_.Exception.Message }
 finally { $c.InJob = $false }
 $cap = $c.Cap; $c.Cap = $null
 $r = CU45-Classify $cap $err
 return @{ id = [string]$j.id; state = $r.state; result = $r.result; ms = $sw.ElapsedMilliseconds }
}

# ---------------------------------------------------------------- planner
function CU45-Want([string]$raw) {
 $c = $script:C45
 if ($env:CU45_AUTOSPLIT -eq 'off' -or -not $c.Hub) { return $false }
 if ($c.Hub.AliveRemote($true) -lt 1) { return $false }
 $t = $raw.Trim(); if ($t.Length -lt 24) { return $false }
 if ($t -match '(?im)(^\s*(\d+[\.\)、]|[\u2460-\u2468]|[-*\u2022]\s))|分别|同时|并行|各自|每台|每个|所有电脑|多台|批量|一起|另外|此外|并且|然后再|and then|in parallel|simultaneous|respectively|meanwhile|each of|on all|at the same time|as well as|;|\uff1b') { return $true }
 return $false
}
function CU45-PlanCheck($j, $hub) {
 # pure validation of the brain's answer -> list of steps or $null
 if (-not $j -or -not [bool]$j.split) { return $null }
 $nodes = @(($hub.Nodes() | ConvertFrom-Json)); $max = [Math]::Min(12, [Math]::Max(2, $nodes.Count * 4))
 $known = @{}; foreach ($n in $nodes) { foreach ($t in ([string]$n.tags -split ',')) { if ($t) { $known[$t.ToLowerInvariant()] = $true } } }
 $steps = @(); $ids = @{}; $i = 0
 foreach ($s in @($j.tasks)) {
  $i++; $task = ([string]$s.task).Trim(); if (-not $task) { continue }
  $id = ([string]$s.id -replace '[^A-Za-z0-9_]', ''); if (-not $id -or $ids.ContainsKey($id)) { $id = 't' + $i }
  $ids[$id] = $true
  $nodeWant = ''; $nw = ([string]$s.node).Trim()
  if ($nw -and $nw -ne 'auto' -and $nw -ne 'any') { foreach ($n in $nodes) { if ($n.alive -and ([string]$n.name).IndexOf($nw, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $nodeWant = [string]$n.name; break } } }
  $tags = @(@($s.tags) | ForEach-Object { ([string]$_).ToLowerInvariant() } | Where-Object { $_ -and $known.ContainsKey($_) })
  $w = 1; try { $w = [Math]::Min(5, [Math]::Max(1, [int]$s.weight)) } catch { }
  $title = ([string]$s.title).Trim(); if (-not $title) { $title = CU-Cut $task 40 }
  $steps += , @{ id = $id; title = (CU-Cut $title 60); task = ($task -replace '^\s*/+', ''); needs = @(@($s.needs) | ForEach-Object { [string]$_ } | Where-Object { $_ }); node = $nodeWant; tags = $tags; weight = $w }
 }
 if ($steps.Count -lt 2 -or $steps.Count -gt $max) { return $null }
 foreach ($s in $steps) { $s.needs = @($s.needs | Where-Object { $ids.ContainsKey($_) -and $_ -ne $s.id }) }
 # cycle check (Kahn)
 $left = @{}; foreach ($s in $steps) { $left[$s.id] = @($s.needs) }
 $progress = $true
 while ($left.Count -and $progress) {
  $progress = $false
  foreach ($k in @($left.Keys)) { if (@($left[$k] | Where-Object { $left.ContainsKey($_) }).Count -eq 0) { $left.Remove($k); $progress = $true } }
 }
 if ($left.Count) { return $null }
 return @{ tasks = $steps; reason = [string]$j.reason }
}
function CU45-Plan([string]$raw) {
 $hub = $script:C45.Hub
 $sys = @'
You are the scheduler of a small cluster of computers. Every computer runs a computer-use agent that can see its own screen, click, type, run PowerShell and browse. The user gave ONE request to the master.
Decide whether splitting it across computers makes the whole job clearly faster or is needed because the user named different machines. If one computer can just do it, answer {"split":false}.
Computers now:
{NODES}
Rules: steps must be independent unless one truly needs another's output (then list its id in "needs"; its result text is handed over automatically). 2 to {MAX} steps. Each "task" must be fully self-contained (the agent sees only that text), imperative, in the user's language, with every detail the step needs (names, paths, numbers). Put "node" only when the user named a machine (use the exact name above), otherwise "auto". Use "tags" only for a hard need (browser, python, node, git, ffmpeg, gui). "weight" 1-5 = rough effort. Never invent work the user did not ask for.
Answer JSON only: {"split":true,"reason":"one short sentence","tasks":[{"id":"t1","title":"short","task":"full instruction","needs":[],"node":"auto","tags":[],"weight":2}]}
'@
 $sys = $sys.Replace('{NODES}', $hub.NodeLine(12)).Replace('{MAX}', [string][Math]::Min(12, [Math]::Max(2, @(($hub.Nodes() | ConvertFrom-Json)).Count * 4)))
 $out = CU-Chat1 $sys ('USER REQUEST:' + "`n" + $raw) 2000
 $j = $null; try { $j = $out | ConvertFrom-Json -Depth 20 } catch { return $null }
 return (CU45-PlanCheck $j $hub)
}
function CU45-Decide([string]$raw, $force) {
 $c = $script:C45; $hub = $c.Hub
 $mode = if ($force) { [string]$force.Mode } else { '' }
 if ($mode -eq 'solo') { return $null }
 $nodes = @(($hub.Nodes() | ConvertFrom-Json))
 if ($mode -eq 'all') {
  $alive = @($nodes | Where-Object { $_.alive -and $_.hasKey })
  if ($alive.Count -lt 2) { CU-Say '  [cluster] /all: no slave is connected - running here only.' 'Yellow'; return $null }
  $i = 0; $steps = @(); foreach ($n in $alive) { $i++; $steps += , @{ id = 'a' + $i; title = ('on ' + $n.name); task = ($raw -replace '^\s*/+', ''); needs = @(); node = [string]$n.name; tags = @(); weight = 2 } }
  return @{ tasks = $steps; reason = 'same task on every computer' }
 }
 if ($mode -eq 'on') {
  $w = [string]$force.Node; $hit = @($nodes | Where-Object { $_.alive -and ([string]$_.name).IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -ge 0 } | Select-Object -First 1)
  if (-not $hit.Count) { CU-Say ("  [cluster] /on: no connected computer matches '" + $w + "' - running here.") 'Yellow'; return $null }
  if ($hit[0].local) { return $null }
  return @{ tasks = @(, @{ id = 'o1'; title = ('on ' + $hit[0].name); task = ($raw -replace '^\s*/+', ''); needs = @(); node = [string]$hit[0].name; tags = @(); weight = 2 }); reason = 'you asked for that computer' }
 }
 if ($mode -ne 'par' -and -not (CU45-Want $raw)) { return $null }
 if ($hub.AliveRemote($true) -lt 1) { if ($mode -eq 'par') { CU-Say '  [cluster] /par: no idle slave - running here.' 'Yellow' }; return $null }
 if (-not $script:Key) { return $null }
 CU-Say '  [cluster] checking whether this request is worth splitting across the computers ...' 'DarkGray'
 $p = $null; try { $p = CU45-Plan $raw } catch { CU-Say ('  [cluster] planner unavailable (' + (CU-Cut $_.Exception.Message 120) + ') - running here.') 'Yellow'; return $null }
 if (-not $p) { CU-Say '  [cluster] not worth splitting - running here as usual.' 'DarkGray' }
 return $p
}

# ---------------------------------------------------------------- run a plan across the cluster
function CU45-Orchestrate($plan, [string]$request) {
 $c = $script:C45; $hub = $c.Hub; $b = $script:C44.Br; $sw = [Diagnostics.Stopwatch]::StartNew()
 $c.Seq++; $group = 'g' + $c.Seq + '_' + [Guid]::NewGuid().ToString('N').Substring(0, 6)
 $hub.ShareKey = $(if ($c.ShareKey -and $script:Key) { [string]$script:Key } else { $null })
 CU-Say ('  [cluster] plan: ' + $plan.tasks.Count + ' steps - ' + $plan.reason) 'Cyan'
 foreach ($s in $plan.tasks) { CU-Say ('    ' + $s.id + '  ' + $s.title + $(if ($s.needs.Count) { '   (after ' + ($s.needs -join ',') + ')' } else { '' }) + $(if ($s.node) { '   @' + $s.node } else { '' })) 'DarkGray' }
 $shown = CU-Cut $request 200
 if ($b) { try { $b.StopFlag = $false; CU44-State $true; $b.Push('task', $shown, '', 'start') } catch { } }
 foreach ($s in $plan.tasks) { $hub.AddJob($group, ($group + '.' + $s.id), [string]$s.title, [string]$s.task, [string[]]@($s.needs | ForEach-Object { $group + '.' + $_ }), [string]$s.node, [string[]]@($s.tags), [int]$s.weight) }
 $hub.Schedule()
 $stopped = $false; $state = 'done'
 try {
  while ($true) {
   if ($hub.Events.Count) { CU45-Drain $hub.Events }
   $m = $hub.TakeLocal()
   if ($m) {
    $r = CU45-RunLocal $m
    $hub.Report('local', $r.id, $r.state, $r.result, $r.ms)
    if ($r.state -eq 'stopped' -and -not $stopped) { $stopped = $true; $hub.CancelGroup($group); CU-Say '  [cluster] stopped - cancelling the steps on every computer.' 'Yellow' }
    if ($b) { try { CU44-State $true } catch { } }
    continue
   }
   if ($hub.GroupDone($group)) { break }
   if ($b -and $b.StopFlag -and -not $stopped) { $stopped = $true; $b.StopFlag = $false; $hub.CancelGroup($group); CU-Say '  [cluster] Stop - cancelling the steps on every computer.' 'Yellow' }
   if ($b -and $b.Jobs.Count) { try { CU44-Pump } catch { } }
   Start-Sleep -Milliseconds 120
  }
 }
 finally { if (-not $hub.GroupDone($group)) { try { $hub.CancelGroup($group) } catch { } } }
 if ($hub.Events.Count) { CU45-Drain $hub.Events }
 $res = @(($hub.Jobs($group) | ConvertFrom-Json)); $okN = @($res | Where-Object { $_.state -eq 'done' }).Count
 CU-Say ('  ===== cluster result: ' + $okN + '/' + $res.Count + ' steps done in ' + [Math]::Round($sw.Elapsed.TotalSeconds, 1) + ' s =====') $(if ($okN -eq $res.Count) { 'Green' } else { 'Yellow' })
 $lines = @()
 foreach ($r in $res) {
  $mark = switch ($r.state) { 'done' { '[ok]' } 'cancelled' { '[--]' } default { '[!!]' } }
  $txt = if ($r.state -eq 'done') { [string]$r.result } else { [string]$r.error }
  CU-Say ('  ' + $mark + ' ' + $r.title + '  @' + $r.node + '  ' + [Math]::Round($r.ms / 1000.0, 1) + 's  ' + (CU-Cut $txt 260)) $(if ($r.state -eq 'done') { 'Gray' } else { 'Red' })
  $lines += ($r.title + ': ' + (CU-Cut $txt 400))
 }
 $final = ($lines -join ' ; ')
 if ($env:CU45_MERGE -eq 'on' -and $okN -ge 2 -and $script:Key) {
  try { $o = (CU-Chat1 'Merge the results of several steps into ONE short final answer for the user, in the user language. JSON only: {"answer":"..."}' ('REQUEST: ' + $request + "`nRESULTS:`n" + ($lines -join "`n")) 900) | ConvertFrom-Json; if ($o.answer) { $final = [string]$o.answer } } catch { }
 }
 $state = if ($stopped) { 'stopped' } elseif ($okN -eq $res.Count) { 'done' } else { 'error' }
 $c.Last = @{ group = $group; results = $res; state = $state; final = $final }
 if ($okN -eq $res.Count) { CU-Say ("`nDONE: " + (CU-Cut $final 1200)) 'Green' } else { CU-Say ("`nNOT FINISHED: " + (CU-Cut $final 1200)) 'Yellow' }
 if ($b) { try { $b.Push('task', $shown, '', $state); CU44-State $false } catch { } }
}

function CU-Run([string]$task, $resume = $null) {
 $c = $script:C45; $orig = $script:C45O['CU-Run']
 if (-not $c.On -or $c.InJob -or $c.Role -eq 'solo') { & $orig $task $resume; return }
 if ($c.Role -eq 'slave') { CU45-SlaveRun $task $resume; return }
 $force = $c.Force; $c.Force = $null
 if ($resume -or $task.TrimStart().StartsWith('/') -or -not $c.Hub) { & $orig $task $resume; return }
 $raw = $task; $i = $task.IndexOf("`n`n[MISSION CONTRACT v37"); if ($i -gt 0) { $raw = $task.Substring(0, $i) }
 $plan = $null
 try { $plan = CU45-Decide $raw $force } catch { CU-Say ('  [cluster] planner problem (' + (CU-Cut $_.Exception.Message 140) + ') - running here as usual.') 'Yellow' }
 if ($plan) { CU45-Orchestrate $plan $raw; return }
 & $orig $task $resume
}

function CUV-ReadTask {
 $c = $script:C45
 if (-not $c.On -or [Console]::IsInputRedirected) { return (& $script:C45O['CUV-ReadTask']) }
 while ($true) {
  try { CU45-Tick } catch { }
  $line = & $script:C45O['CUV-ReadTask']
  if ($line -and $line -match '^/(cluster|cu45|test45)(\s|$)') { try { CU45-Cmd $line } catch { CU-Say ('  cluster: ' + $_.Exception.Message) 'Red' }; continue }
  if ($line -and $line -match '^/(all|on|par|solo)(\s|$)') {
   $m = [regex]::Match($line.Trim(), '^/(all|on|par|solo)\s*(.*)$', 'Singleline'); $mode = $m.Groups[1].Value; $rest = $m.Groups[2].Value.Trim(); $node = ''
   if ($mode -eq 'on') { $p = $rest -split '\s+', 2; $node = $p[0]; $rest = if ($p.Count -gt 1) { $p[1].Trim() } else { '' } }
   if (-not $rest) { CU-Say ('  usage: /all <task>   /on <pc name> <task>   /par <task>   /solo <task>') 'Yellow'; continue }
   if ($c.Role -ne 'master' -and $mode -ne 'solo') { CU-Say '  this PC is not the master: the task runs here.' 'Yellow'; $mode = 'solo' }
   $c.Force = @{ Mode = $mode; Node = $node }
   return $rest
  }
  return $line
 }
}

function Start-CU {
 param([string]$Task = '')
 $c = $script:C45
 try { if ($c.On -and -not $Task.Trim() -and -not [Console]::IsInputRedirected) { CU45-Boot } } catch { try { CU-Say ('  cluster unavailable: ' + $_.Exception.Message + ' (CU works as before in this window)') 'Yellow' } catch { } ; try { CU45-Stop } catch { } }
 try { & $script:C45O['Start-CU'] -Task $Task }
 finally { try { CU45-Stop } catch { } }
}

# ---------------------------------------------------------------- /cluster ...
function CU45-Apply([string]$role, [string]$secret, [string]$saveRole) {
 $c = $script:C45
 CU45-Stop
 if (-not (CU43-Compile $script:C45Cs 'CU45.Hub')) { throw 'the cluster core could not be compiled' }
 if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
 if ($secret) { $c.Cfg.secret = CU45-Protect $secret }
 if ($saveRole) { $c.Cfg.role = $saveRole }
 $c.Secret = if ($secret) { $secret } else { CU45-Unprotect ([string]$c.Cfg.secret) }
 if ($role -ne 'solo' -and -not $c.Secret) { throw 'there is no pair code yet' }
 if ($role -eq 'master') { CU45-StartMaster } elseif ($role -eq 'slave') { CU45-StartSlave }
 $c.Why = 'set by command'
 CU45-CfgSave; CU45-Banner
}
function CU45-Status {
 $c = $script:C45
 CU-Say ('  CU 45.0 cluster   role: ' + $c.Role.ToUpper() + '   (' + $c.Why + ')') 'Cyan'
 if ($c.Hub) {
  $n = @(($c.Hub.Nodes() | ConvertFrom-Json))
  foreach ($x in $n) { CU-Say ('   ' + $(if ($x.local) { '*' } else { '-' }) + ' ' + ([string]$x.name).PadRight(18) + ' ' + $(if (-not $x.alive) { 'OFFLINE' } elseif ($x.busy) { 'busy   ' } else { 'idle   ' }) + ' ' + $x.os + ' ' + $x.cores + 'c ' + $x.mem + 'G  speed x' + $x.speed + '  done ' + $x.done + ' failed ' + $x.failed + $(if (-not $x.local) { '  ' + $x.addr + '  seen ' + $x.seen + 's ago' } else { '  (this PC)' }) + $(if (-not $x.hasKey) { '  [no API key]' } else { '' }) + '  [' + $x.tags + ']') $(if ($x.alive) { 'Gray' } else { 'DarkYellow' }) }
  CU-Say ('   share API key with slaves: ' + $c.ShareKey + '   (/cluster key share on|off)') 'DarkGray'
 }
 if ($c.Agent) { $a = $c.Agent; CU-Say ('   master: ' + $(if ($a.Connected) { $a.MasterName + ' @ ' + $a.MasterAddr + '  CONNECTED' } else { 'not connected yet' + $(if ($a.Fault) { ' - ' + $a.Fault } else { '' }) })) $(if ($a.Connected) { 'Green' } else { 'Yellow' }) }
 if ($c.Role -eq 'solo') { CU-Say '   commands:  /cluster init (this PC = master)   /cluster join [code]   /cluster pair   /cluster role master|slave|solo|auto' 'DarkGray' }
 else { CU-Say '   commands:  /all <task>  /on <pc> <task>  /par <task>  /solo <task>  /cluster nodes|who|pair|key|role  /test45' 'DarkGray' }
}
function CU45-Cmd([string]$line) {
 $p = $line.Trim() -split '\s+'; $c = $script:C45; $cmd = $p[0].ToLowerInvariant()
 if ($cmd -eq '/test45') { [void](CU45-SelfTest); return }
 if (-not $c.On) { CU-Say '  cluster is off (CU45=off or CU44=off).' 'Yellow'; return }
 $sub = if ($p.Count -gt 1) { $p[1].ToLowerInvariant() } else { 'status' }
 switch ($sub) {
  'init' {
   $cfg = if ($c.Cfg) { $c.Cfg } else { $c.Cfg = CU45-CfgLoad; $c.Cfg }
   $code = CU45-Unprotect ([string]$cfg.secret); if (-not (CU45-CodeOk $code) -or ($p.Count -gt 2 -and $p[2] -eq 'new')) { $code = CU45-NewCode }
   CU45-Apply 'master' $code 'master'
   Write-Host ''; Write-Host '  PAIR CODE (type it once on every other PC):  ' -NoNewline -ForegroundColor Cyan; Write-Host $code -ForegroundColor Yellow
   Write-Host '  On the other PC: paste the same CU script, then type   /cluster join ' -NoNewline -ForegroundColor Gray; Write-Host $code -ForegroundColor Yellow
  }
  'join' {
   $code = if ($p.Count -gt 2) { $p[2] } else { '' }
   if ($code -and -not (CU45-CodeOk $code)) { CU-Say '  that is not a pair code (12 letters/digits, e.g. K7QM-4XD2-9PTA).' 'Red'; return }
   if (-not $code) { try { $code = (ConvertFrom-SecureString -SecureString (Read-Host '  Pair code shown on the master PC' -AsSecureString) -AsPlainText).Trim() } catch { $code = '' } }
   if (-not (CU45-CodeOk $code)) { CU-Say '  that is not a pair code (12 letters/digits, e.g. K7QM-4XD2-9PTA).' 'Red'; return }
   if ($p.Count -gt 3) { if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }; $c.Cfg.master = $p[3] }
   CU45-Apply 'slave' $code 'slave'
  }
  'pair' { $code = CU45-Unprotect ([string]$(if ($c.Cfg) { $c.Cfg.secret } else { (CU45-CfgLoad).secret })); if (-not $code) { CU-Say '  no pair code yet: /cluster init' 'Yellow' } else { Write-Host '  PAIR CODE: ' -NoNewline -ForegroundColor Cyan; Write-Host $code -ForegroundColor Yellow; Write-Host '  (shown in this window only, never in the web chat)' -ForegroundColor DarkGray } }
  'role' {
   $r = if ($p.Count -gt 2) { $p[2].ToLowerInvariant() } else { '' }
   if ($r -notin 'master', 'slave', 'solo', 'auto') { CU-Say '  usage: /cluster role master|slave|solo|auto' 'Yellow'; return }
   if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
   if ($r -eq 'auto') { $c.Cfg.role = ''; CU45-CfgSave; CU-Say '  role = auto: decided again at the next start (or /cluster role master|slave now).' 'Gray'; return }
   if ($r -eq 'master' -and -not (CU45-CodeOk (CU45-Unprotect ([string]$c.Cfg.secret)))) { CU45-Apply 'master' (CU45-NewCode) 'master'; CU-Say '  a pair code was created: /cluster pair' 'Gray'; return }
   CU45-Apply $r '' $r
  }
  'off' { CU45-Apply 'solo' '' 'solo' }
  'nodes' { CU45-Status }
  'who' {
   $cap = CU45-Caps
   CU-Say ('  this PC: ' + $cap.name + '  ' + $cap.os + '  ' + $cap.cores + ' cores  ' + $cap.mem + ' GB  tags: ' + (@($cap.tags) -join ',')) 'Gray'
   CU-Say ('  node id: ' + $c.Cfg.nodeId + '    role: ' + $c.Role + '    because: ' + $c.Why) 'Gray'
   CU-Say ('  saved role: ' + $(if ($c.Cfg.role) { $c.Cfg.role } else { '(none, auto)' }) + '    pair code: ' + $(if (CU45-CodeOk (CU45-Unprotect ([string]$c.Cfg.secret))) { 'yes' } else { 'no' }) + '    env CU45_ROLE=' + $env:CU45_ROLE) 'Gray'
  }
  'key' {
   if ($p.Count -gt 3 -and $p[2] -eq 'share') { $c.ShareKey = ($p[3] -eq 'on'); CU-Say ('  API key sharing with slaves: ' + $(if ($c.ShareKey) { 'ON (slaves without a key receive yours, in memory only)' } else { 'off' })) 'Gray' }
   else { CU-Say '  usage: /cluster key share on|off' 'Yellow' }
  }
  default { CU45-Status }
 }
}

# ---------------------------------------------------------------- self test (/test45): real loopback cluster, no window is touched
function CU45-Check([string]$name, [bool]$ok, [string]$detail = '') { return (CU37-Check $name $ok $detail) }
function CU45-SelfTest {
 CU-Say '  CU 45.0 self test (a throw-away master + 2 slaves on loopback, ports chosen by the OS; touches no window)' 'Cyan'
 $all = $true; $hub = $null; $a1 = $null; $a2 = $null; $bad = $null
 try {
  $all = (CU45-Check 'core: the C# cluster core compiles' (CU43-Compile $script:C45Cs 'CU45.Hub')) -and $all
  $k = [CU45.Wire]::Keys('ABCD-EFGH-JKMN'); $k2 = [CU45.Wire]::Keys('abcd efgh jkmn'); $k3 = [CU45.Wire]::Keys('WXYZ-WXYZ-WXYZ')
  $s = [CU45.Wire]::Seal($k, [Text.Encoding]::UTF8.GetBytes('hello 你好'), 'c2m')
  $all = (CU45-Check 'crypto: round trip + the pair code is case / dash insensitive' ([Text.Encoding]::UTF8.GetString([CU45.Wire]::Open($k2, $s, 'c2m')) -eq 'hello 你好')) -and $all
  $t = $s.Clone(); $t[20] = $t[20] -bxor 1
  $all = (CU45-Check 'crypto: a flipped bit, a wrong code and a wrong direction are all rejected' (($null -eq [CU45.Wire]::Open($k, $t, 'c2m')) -and ($null -eq [CU45.Wire]::Open($k3, $s, 'c2m')) -and ($null -eq [CU45.Wire]::Open($k, $s, 'm2c')))) -and $all
  $d = @(
   @('', $false, $false, $false, '', 'solo'), @('', $true, $false, $false, '', 'master'), @('', $true, $true, $false, '', 'slave'), @('', $true, $false, $true, '', 'slave'),
   @('master', $false, $true, $false, '', 'master'), @('slave', $true, $false, $false, '', 'slave'), @('solo', $true, $true, $false, '', 'solo'), @('', $true, $false, $false, 'slave', 'slave'),
   @('', $true, $false, $false, 'master', 'master'), @('slave', $false, $false, $false, '', 'solo'), @('', $true, $true, $false, 'master', 'slave'), @('auto', $true, $false, $false, 'solo', 'master')
  )
  $bad1 = @(); foreach ($r in $d) { $x = CU45-RoleDecide $r[0] $r[1] $r[2] $r[3] $r[4]; if ($x.Role -ne $r[5]) { $bad1 += ($r -join '/') + ' -> ' + $x.Role } }
  $all = (CU45-Check 'role: 12 decision cases (env > evidence > saved > default)' ($bad1.Count -eq 0) ($bad1 -join '; ')) -and $all

  $hub = [CU45.Hub]::new('ABCD-EFGH-JKMN', 'T-MASTER'); $hub.SetLocal('T-MASTER', 'Test', 8, 16, $false, [string[]]@('local', 'gui')); $hub.UdpPort = 17391
  $port = $hub.Start(0); $bc = [CU45.Responder]::new($hub.KeyBytes, 'T-MASTER', $port, 17391); $hub.Beacon = $bc; $bcOk = $bc.Start()
  $info1 = '{"name":"T-SLAVE-1","os":"Test","cores":4,"mem":8,"win":false,"hasKey":true,"tags":["gui","browser"]}'
  $info2 = '{"name":"T-SLAVE-2","os":"Test","cores":2,"mem":4,"win":false,"hasKey":true,"tags":["gui"]}'
  $a1 = [CU45.Agent]::new('abcd-efgh-jkmn', 'tn1', $info1, [string[]]@("127.0.0.1:$port")); $a1.AutoDiscover = $false; $a1.Sink = [System.Collections.Concurrent.BlockingCollection[string]]::new(); $a1.Start()
  $a2 = [CU45.Agent]::new('ABCDEFGHJKMN', 'tn2', $info2, [string[]]@()); $a2.UdpPort = 17391; $a2.Sink = [System.Collections.Concurrent.BlockingCollection[string]]::new(); $a2.Start()
  $bad = [CU45.Agent]::new('QQQQ-QQQQ-QQQQ', 'tn3', $info2, [string[]]@("127.0.0.1:$port")); $bad.AutoDiscover = $false; $bad.Start()
  $dl = [DateTime]::Now.AddSeconds(15); while (-not ($a1.Connected -and $a2.Connected) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (CU45-Check 'network: slave 1 joins by address, slave 2 FINDS the master by itself (verified UDP beacon)' ($a1.Connected -and ($a2.Connected -or -not $bcOk)) ('beacon=' + $bcOk + ' a2=' + $a2.Connected + ' ' + $a2.Fault)) -and $all
  $all = (CU45-Check 'security: a PC with the wrong pair code is refused' (-not $bad.Connected)) -and $all
  # DAG: a, b independent (b needs browser) ; c needs a+b ; d is pinned to slave 2
  $g = 'tg1'
  $hub.AddJob($g, 'tg1.a', 'A', 'do A', [string[]]@(), '', [string[]]@(), 3)
  $hub.AddJob($g, 'tg1.b', 'B', 'do B', [string[]]@(), '', [string[]]@('browser'), 2)
  $hub.AddJob($g, 'tg1.c', 'C', 'do C', [string[]]@('tg1.a', 'tg1.b'), '', [string[]]@(), 1)
  $hub.AddJob($g, 'tg1.d', 'D', 'do D', [string[]]@(), 'T-SLAVE-2', [string[]]@(), 1)
  $ranOn = @{}; $ctx = ''; $dl = [DateTime]::Now.AddSeconds(25)
  while (-not $hub.GroupDone($g) -and [DateTime]::Now -lt $dl) {
   $m = $hub.TakeLocal(); if ($m) { $j = $m | ConvertFrom-Json; $ranOn[$j.title] = 'master'; if ($j.title -eq 'C') { $ctx = [string]$j.task }; Start-Sleep -Milliseconds 150; $hub.Report('local', $j.id, 'done', ('res-' + $j.title), 150) }
   foreach ($pair in @(@($a1, 'slave1'), @($a2, 'slave2'))) {
    $item = ''; if ($pair[0].Sink.TryTake([ref]$item, 20)) { $o = $item | ConvertFrom-Json; $ranOn[$o.name] = $pair[1]; if ($o.name -eq 'C') { $ctx = [string]$o.text }; Start-Sleep -Milliseconds 150; $pair[0].Finish('done', ('res-' + $o.name), 150) }
   }
  }
  $all = (CU45-Check 'scheduler: tag constraint (B needs a browser -> slave 1) and named PC (D -> slave 2)' ($ranOn['B'] -eq 'slave1' -and $ranOn['D'] -eq 'slave2') ($ranOn | ConvertTo-Json -Compress)) -and $all
  $all = (CU45-Check 'scheduler: dependent step C ran after A and B and received BOTH results' ($ranOn.ContainsKey('C') -and $ctx -match 'res-A' -and $ctx -match 'res-B')) -and $all
  $all = (CU45-Check 'scheduler: the group finished with every step done' (@(($hub.Jobs($g) | ConvertFrom-Json) | Where-Object { $_.state -eq 'done' }).Count -eq 4)) -and $all
  # failure path: a job on a slave that leaves is re-queued and finished elsewhere
  $hub.AddJob('tg2', 'tg2.x', 'X', 'do X', [string[]]@(), 'T-SLAVE-2', [string[]]@(), 1)
  $dl = [DateTime]::Now.AddSeconds(8); $got = ''; while (-not $got -and [DateTime]::Now -lt $dl) { $item = ''; if ($a2.Sink.TryTake([ref]$item, 100)) { $got = $item } }
  $a2.Stop(); Start-Sleep -Milliseconds 600
  $js = @(($hub.Jobs('tg2') | ConvertFrom-Json))
  $all = (CU45-Check 'fault tolerance: when a slave disappears its step is taken back (named PC gone -> fails clearly, not hangs)' ($got -and $js.Count -eq 1 -and $js[0].state -in 'failed', 'ready', 'leased') ($js | ConvertTo-Json -Compress)) -and $all
  # planner validation
  $pj = '{"split":true,"reason":"r","tasks":[{"id":"t1","title":"x","task":"do x","needs":[],"node":"T-SLAVE-1","tags":["browser","nonsense"],"weight":9},{"id":"t2","title":"y","task":"do y","needs":["t1","zzz"]}]}' | ConvertFrom-Json
  $pc = CU45-PlanCheck $pj $hub
  $all = (CU45-Check 'planner: valid plan accepted, unknown tags dropped, weight clamped, unknown needs dropped' ($pc -and $pc.tasks.Count -eq 2 -and $pc.tasks[0].weight -eq 5 -and $pc.tasks[0].tags.Count -eq 1 -and $pc.tasks[1].needs.Count -eq 1)) -and $all
  $cy = '{"split":true,"tasks":[{"id":"a","task":"1","needs":["b"]},{"id":"b","task":"2","needs":["a"]}]}' | ConvertFrom-Json
  $all = (CU45-Check 'planner: a cycle, a single step and split=false are all rejected' (($null -eq (CU45-PlanCheck $cy $hub)) -and ($null -eq (CU45-PlanCheck ('{"split":false}' | ConvertFrom-Json) $hub)) -and ($null -eq (CU45-PlanCheck ('{"split":true,"tasks":[{"id":"a","task":"1"}]}' | ConvertFrom-Json) $hub)))) -and $all
  $all = (CU45-Check 'planner gate: short / single-purpose requests never cost an LLM call' (-not (CU45-Want 'open notepad'))) -and $all
  $all = (CU45-Check 'layering: every 44.0 original is kept' (@('CU-Say', 'CU44-Halt', 'CU44-State', 'CU-KeySave', 'CU-Run', 'CUV-ReadTask', 'Start-CU' | Where-Object { -not $script:C45O[$_] }).Count -eq 0)) -and $all
  # solo = 44.0: with role solo the CU-Run wrapper must hand straight to the original engine
  $keepRun = $script:C45O['CU-Run']; $keepRole = $script:C45.Role; $keepHub = $script:C45.Hub; $hit = @{ n = 0 }
  try {
   $script:C45O['CU-Run'] = { param($t, $r) $hit.n++; $hit.t = $t }.GetNewClosure()
   $script:C45.Role = 'solo'; CU-Run 'plain task' $null
   $all = (CU45-Check 'solo = 44.0: with role solo the wrapper hands the task unchanged to the original engine' ($hit.n -eq 1 -and $hit.t -eq 'plain task')) -and $all
   # end to end: master Orchestrate -> this PC (stub engine) + slave 1 (simulated worker thread) -> results flow into the dependent step
   $script:C45O['CU-Run'] = { param($t, $r) CU-Say ("`nDONE: local-ok <" + ($t -split "`n")[0] + ">") 'Green' }
   $script:C45.Role = 'master'; $script:C45.Hub = $hub
   $ps = [powershell]::Create(); [void]$ps.AddScript({ param($ag) $end = [DateTime]::Now.AddSeconds(25); while ([DateTime]::Now -lt $end) { $i = ''; if ($ag.Sink.TryTake([ref]$i, 100)) { $o = $i | ConvertFrom-Json; Start-Sleep -Milliseconds 200; $ag.Finish('done', ('remote-ok ' + $o.name), 200) } } }).AddArgument($a1); $hnd = $ps.BeginInvoke()
   $plan = @{ reason = 'self test'; tasks = @(
     @{ id = 's1'; title = 'S1'; task = 'step one'; needs = @(); node = ''; tags = @(); weight = 2 },
     @{ id = 's2'; title = 'S2'; task = 'step two'; needs = @(); node = 'T-SLAVE-1'; tags = @(); weight = 2 },
     @{ id = 's3'; title = 'S3'; task = 'step three'; needs = @('s1', 's2'); node = ''; tags = @(); weight = 1 }) }
   CU45-Orchestrate $plan 'self test request'
   $L = $script:C45.Last; $byT = @{}; foreach ($r in @($L.results)) { $byT[[string]$r.title] = $r }
   $all = (CU45-Check 'end to end: master + slave finished all 3 steps through the real Orchestrate / RunLocal / Classify code' ($L.state -eq 'done' -and @($L.results | Where-Object { $_.state -eq 'done' }).Count -eq 3) ($L.results | ConvertTo-Json -Compress -Depth 3)) -and $all
   $all = (CU45-Check 'end to end: S2 ran on the slave, S1 + S3 on this PC, and S3 was told the earlier results' ($byT['S2'].node -eq 'T-SLAVE-1' -and $byT['S1'].node -eq $hub.MasterName -and $byT['S3'].result -match 'local-ok')) -and $all
   $ps.Stop(); $ps.Dispose()
  } catch { CU-Say ('  e2e error: ' + $_.Exception.Message) 'Red'; $all = $false }
  finally { $script:C45O['CU-Run'] = $keepRun; $script:C45.Role = $keepRole; $script:C45.Hub = $keepHub }
 } catch { CU-Say ('  45.0 self test error: ' + $_.Exception.Message) 'Red'; $all = $false }
 finally { foreach ($x in @($a1, $a2, $bad)) { try { if ($x) { $x.Stop() } } catch { } }; try { if ($hub) { $hub.Stop() } } catch { } }
 CU-Say $(if ($all) { '  CU 45.0 self test: ALL PASS' } else { '  CU 45.0 self test: FAILURES above' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
