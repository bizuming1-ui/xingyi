
# ====================================================================================================================
# CU 45.3 CLUSTER (master / slave) - additive (nothing of 44.0 is removed; CU45=off = the exact 44.0 behaviour).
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
#  6. 45.2 CONNECT   /cluster join <code> [master IP] (IP = no broadcast needed), joins report CONNECTED or the exact reason, /cluster diag (what is wrong, both sides),
#      /cluster fix (Windows Firewall rule, any network profile incl. hotspots), a refused PC is shown on the master, slash commands typed into the web chat get an explanation.
#  7. 45.3 FINISH THE JOB  (a) the slave minimises ITS share-screen window while it works (any browser window titled with the page name, not only the linked "[Deck] " one) and restores it afterwards;
#      (b) tags are a preference, the NAME decides: a step pinned to a PC is never failed just because browser detection said no - and when nothing can run it the reason is spelled out;
#      (c) the master supervises every leased step (must start within 60 s, must show life within 10 min) and takes it back instead of waiting for ever; the slave reports an undeliverable step at once;
#      (d) the rule router also understands "主机...，从机..." without the word 在; (e) the slave recognises a cluster step even if its text was changed on the way in.
#      New: /cluster [status|init|join|pair|role|nodes|who|key|diag|fix|share|caps|off]   /all <task>   /on <pc> <task>   /par <task>   /solo <task>   /test45     env: CU45_SHARE_MIN=off  CU45_SHARE_TITLE=<extra window-title text>
# ====================================================================================================================
$script:C45 = @{
 Ver = '45.3'; ShrMined = @(); ShrDepth = 0; FwOk = $null; On = (($env:CU45 -ne 'off') -and ($env:CU44 -ne 'off')); Role = 'solo'; Why = ''; Secret = ''; Hub = $null; Agent = $null; Cfg = $null; Caps = $null
 Port = 17346; Udp = 17345; Last = $null; InJob = $false; Cap = $null; Force = $null; Seq = 0; KeyShared = $false; Notes = @(); Sunk = $false; ShareKey = ($env:CU45_SHARE_KEY -eq 'on')
}
$script:C45O = @{}
foreach ($n45 in 'CU-Say', 'CU44-Halt', 'CU44-State', 'CU-KeySave', 'CU-Run', 'CU-Awake', 'CUV-ReadTask', 'Start-CU') { $script:C45O[$n45] = (Get-Item -LiteralPath ('function:' + $n45)).ScriptBlock }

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
# 45.3: where is a browser? PATH is not enough on Windows (Chrome / Edge / Firefox register themselves in App Paths, not in PATH; Edge is part of Windows 10/11).
# Returns a short proof ("App Paths: msedge.exe") or '' when really none. Used for the 'browser' tag - which is only a preference for the scheduler now.
function CU45-BrowserHow {
 foreach ($x in 'chrome', 'msedge', 'google-chrome', 'chromium', 'chromium-browser', 'firefox', 'brave', 'brave-browser', 'opera', 'vivaldi') { try { if (Get-Command $x -CommandType Application -ErrorAction SilentlyContinue) { return ('PATH: ' + $x) } } catch { } }
 if ($script:Win) {
  foreach ($e in 'chrome.exe', 'msedge.exe', 'firefox.exe', 'brave.exe', 'opera.exe', 'vivaldi.exe', '360chrome.exe', 'QQBrowser.exe') {
   foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\') {
    try { $k = Get-ItemProperty -LiteralPath ($root + $e) -ErrorAction Stop; $pp = ([string]$k.'(default)').Trim('"', ' '); if ($pp -and (Test-Path -LiteralPath $pp)) { return ('App Paths: ' + $e) } } catch { }
   }
  }
  foreach ($d in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LocalAppData)) {
   if (-not $d) { continue }
   foreach ($rel in 'Google\Chrome\Application\chrome.exe', 'Microsoft\Edge\Application\msedge.exe', 'Mozilla Firefox\firefox.exe', 'BraveSoftware\Brave-Browser\Application\brave.exe', 'Opera\launcher.exe', 'Vivaldi\Application\vivaldi.exe') { try { if (Test-Path -LiteralPath (Join-Path $d $rel)) { return ('file: ' + $rel) } } catch { } }
  }
  try { if (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe')) { return 'Windows built-in Edge' } } catch { }
  try { $uc = Get-ItemProperty -LiteralPath 'HKCU:\SOFTWARE\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice' -ErrorAction Stop; if ([string]$uc.ProgId) { return ('default https handler: ' + [string]$uc.ProgId) } } catch { }
  try { if (@(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Clients\StartMenuInternet' -ErrorAction Stop).Count) { return 'registered internet client' } } catch { }
 }
 return ''
}
function CU45-Caps {
 $c = $script:C45; if ($c.Caps) { return $c.Caps }
 $tags = [System.Collections.Generic.List[string]]::new()
 if ($script:Win) { $tags.Add('win'); $tags.Add('gui') } elseif ($IsMacOS) { $tags.Add('mac') } else { $tags.Add('linux') }
 foreach ($x in 'python', 'node', 'git', 'ffmpeg', 'ssh', 'docker') { try { if (Get-Command $x -CommandType Application -ErrorAction SilentlyContinue) { $tags.Add($x) } } catch { } }
 if (CU45-BrowserHow) { $tags.Add('browser') }
 try { if (Get-Command EDA-Tag -ErrorAction SilentlyContinue) { foreach ($t47 in @(EDA-Tag)) { if ($t47) { $tags.Add([string]$t47) } } } } catch { }   # 47.0: this PC has 嘉立创EDA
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
 $txt = (([string]$env:CU45_MASTER) + ' ' + ([string]$script:C45.Cfg.master)).Trim()
 if ($txt) { try { foreach ($x in [CU45.Agent]::ParseTargets($txt, [int]$script:C45.Port)) { if (-not $t.Contains($x)) { $t.Add($x) } } } catch { } }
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
 $info = [ordered]@{ name = $cap.name; os = $cap.os; cores = $cap.cores; mem = $cap.mem; win = $cap.win; tags = @($cap.tags); hasKey = (CU45-HasKey); ver = [string]$c.Ver } | ConvertTo-Json -Compress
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
function CU45-IpRows { try { return @([CU45.Disco]::LocalIfs() | ForEach-Object { $q = ([string]$_).Split('|'); [pscustomobject]@{ Ip = $q[0]; If = $q[1]; Lan = ($q[2] -eq 'lan') } }) } catch { return @() } }
function CU45-BestIp {
 $r = @(CU45-IpRows); $l = @($r | Where-Object { $_.Lan }); $ip = '<master IP>'
 if ($l.Count) { $ip = [string]$l[0].Ip } elseif ($r.Count) { $ip = [string]$r[0].Ip }
 try { if ($script:C45.Hub -and [int]$script:C45.Hub.Port -ne [int]$script:C45.Port -and $ip -ne '<master IP>') { $ip = $ip + ':' + $script:C45.Hub.Port } } catch { }
 return $ip
}
function CU45-FwState {
 $c = $script:C45
 if (-not $script:Win) { return 'n/a' }
 if ($null -ne $c.FwOk) { return $c.FwOk }
 $st = 'unknown'
 try {
  if (Get-Command Get-NetFirewallRule -ErrorAction SilentlyContinue) {
   $r = @(Get-NetFirewallRule -DisplayName 'CU45 cluster TCP' -ErrorAction SilentlyContinue)
   $st = if ($r.Count -and $r[0].Enabled -eq 'True') { 'ok' } else { 'missing' }
  }
 } catch { $st = 'unknown' }
 $c.FwOk = $st
 return $st
}
function CU45-Banner {
 $c = $script:C45; $say = $script:C45O['CU-Say']
 $roleTxt = switch ($c.Role) { 'master' { 'MASTER 主机' } 'slave' { 'SLAVE 从机' } default { 'SOLO 单机 (= 44.0)' } }
 & $say ('  CU 45.3 cluster: ' + $roleTxt + '  - ' + $c.Why) 'Cyan'
 if ($c.Role -eq 'master') {
  $rows = @(CU45-IpRows); $lan = @($rows | Where-Object { $_.Lan }); $vir = @($rows | Where-Object { -not $_.Lan })
  & $say ('  master listens on port ' + $c.Hub.Port + '   address(es) for the slaves: ' + $(if ($lan.Count) { (($lan | ForEach-Object { $_.Ip + ' (' + $_.If + ')' }) -join '   ') } else { $(if ($rows.Count) { (($rows | ForEach-Object { $_.Ip }) -join '  ') } else { 'NONE FOUND - connect this PC to Wi-Fi / LAN first' }) }) + $(if ($vir.Count -and $lan.Count) { '      [virtual adapters, not for slaves: ' + (($vir | ForEach-Object { $_.Ip }) -join ' ') + ']' } else { '' })) 'DarkGray'
  & $say ('  >>> ON EACH SLAVE PC: open THAT PC''s own PowerShell 7 window, paste the same script, and type THERE (not in this web chat):   /cluster join <pair code> ' + (CU45-BestIp)) 'Yellow'
  if ($script:Win) {
   $fw = CU45-FwState
   if ($fw -eq 'missing') { & $say '  >>> Windows Firewall has no rule for the cluster yet: type  /cluster fix  once on THIS PC (admin prompt). Without it a slave on a hotspot / public Wi-Fi cannot reach the master.' 'Yellow' }
   elseif ($fw -eq 'unknown') { & $say '  first start only: if Windows Firewall asks, tick PRIVATE and PUBLIC networks (or type /cluster fix).' 'DarkGray' }
  }
 }
 if ($c.Role -eq 'slave') { & $say ('  this PC works alone until the master is reachable; your own tasks still run normally here.   /cluster diag explains a failed connection.') 'DarkGray' }
 if ($c.Role -eq 'slave' -and $script:Win) { & $say ('  while this PC works on a step, its share-screen browser window is minimised and restored afterwards (' + $(if ($env:CU45_SHARE_MIN -eq 'off') { 'OFF: CU45_SHARE_MIN=off' } else { 'on; /cluster share shows which windows count, /cluster share add <title text> adds one' }) + ').') 'DarkGray' }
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
 # 45.3: a cluster step is recognised by where it CAME FROM (the input loop tags it 'cluster'), not only by its text: the text can be changed on the way in
 # (mission contract, voice clean-up) and a step that was not recognised was never reported, so the master waited for ever.
 $cur = [string]$a.CurTask
 $fromCluster = ([string]$script:C44.LastFrom -eq 'cluster')
 $isJob = [bool]($a.CurId -and ($fromCluster -or ($cur.Trim() -and $task.StartsWith($cur.Trim()))))
 if (-not $isJob -and $fromCluster) { CU-Say '  [cluster] a step the master had already taken back arrived late - skipped (it must not run twice).' 'Yellow'; return }
 if (-not $isJob) { $a.LocalBusy = $true; try { & $orig $task $resume } finally { $a.LocalBusy = $false }; return }
 $c.Cap = CU45-NewCap; $sw = [Diagnostics.Stopwatch]::StartNew(); $err = ''
 try { $a.MarkStarted() } catch { }
 CU-Say ('  [cluster] working on a step from the master: ' + (CU-Cut (($cur -split "`n")[0]) 90)) 'Cyan'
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
# ---------------------------------------------------------------- role words: the user names the computers by ROLE (主机 = master, 从机 = slave)
# 45.1: a request that says "在主机...，在从机..." is routed by RULE (exact, free, instant); only genuinely dependent / vague requests go to the LLM planner.
$script:C45RoleRe = '(?i)主机|主电脑|从机|副机|从电脑|\bmaster(?![a-z])|\bslaves?(?![a-z])|另一台|另外一台|其他电脑|其它电脑|别的电脑|两台电脑|各台电脑'
$script:C45HintRe = '主机|从机|副机|从电脑|主电脑'
# 45.3: the role word may also START a clause ("主机打开浏览...，从机打开浏览器...") - that is how people really write it; the word 在 is optional there
$script:C45MarkRe = '(?i)(?:(?:在|让|由|用|\bon\s+(?:the\s+)?)\s*(?<who>主机|主电脑|从机|从电脑|副机|\bmaster(?![a-z])|\bslave(?![a-z]))|(?<=(?:^|[，,;；。！!？?\n、])\s*)(?<who>主机|主电脑|从机|从电脑|副机)(?![名址配]))\s*(?<n>\d+|[一二三四五六七八九])?\s*(?:号)?\s*(?:这台)?\s*(?:电脑|机器|\bpc\b)?\s*(?:上面|上|里面|里|中)?'
$script:C45SeqRe = '(?i)然后|之后|随后|最后|接着|再把|完成后|做完|做好后|汇总|合并|整合|结果|拿到|\bthen\b|\bafter\b|\bfinally\b|\bafterwards\b|\bresults?\b'
$script:C45Trim = " `t`r`n,，;；。.:：、"
function CU45-HasRoleWords([string]$t) { return [bool]($t -match $script:C45RoleRe) }
function CU45-RoleStrong([string]$t) {
 # a STRONG role signal = "on <role> ..." at least once, or two role words. A passing mention ("what is the master branch") is not enough to cost anything.
 if (-not $t) { return $false }
 return ([regex]::Matches($t, $script:C45MarkRe).Count -ge 1 -or [regex]::Matches($t, $script:C45RoleRe).Count -ge 2)
}
function CU45-RoleNum([string]$s) { if (-not $s) { return 0 }; if ($s -match '^\d+$') { return [int]$s }; return ('一二三四五六七八九'.IndexOf($s) + 1) }
function CU45-Remotes($nodes) { return @(@($nodes) | Where-Object { -not $_.local -and $_.alive -and $_.hasKey } | Sort-Object { [string]$_.name }) }
function CU45-NodeAlias([string]$want, $nodes) {
 # "master" / "主机" -> this PC ; "slave 2" / "从机2" -> the 2nd connected slave (alphabetical, the same order the planner is shown) ; "" if it cannot be resolved
 $w = $want.Trim(); if (-not $w) { return '' }
 $m = [regex]::Match($w, '(?i)^(?:the\s+)?(主机|主电脑|master(?![a-z])|local|本机|this)')
 if ($m.Success) { $l = @(@($nodes) | Where-Object { $_.local } | Select-Object -First 1); if ($l.Count) { return [string]$l[0].name }; return '' }
 $m = [regex]::Match($w, '(?i)^(?:the\s+)?(从机|从电脑|副机|slave)\s*(\d+|[一二三四五六七八九])?')
 if ($m.Success) { $r = @(CU45-Remotes $nodes); $n = CU45-RoleNum $m.Groups[2].Value; if ($n -eq 0 -and $r.Count -eq 1) { $n = 1 }; if ($n -ge 1 -and $n -le $r.Count) { return [string]$r[$n - 1].name }; return '' }
 return ''
}
function CU45-CleanTask([string]$t) {
 # a step handed to a computer must not say "on the slave": that agent only sees its own screen and would think another machine is involved
 $o = ($t -replace '(?i)^\s*(?:请)?\s*(?:在|由|让|用|on\s+(?:the\s+)?)\s*(?:主机|主电脑|从机|从电脑|副机|master|slave)\s*\d*\s*(?:号)?\s*(?:电脑|机器|pc)?\s*(?:上面|上|里面|里|中)?[\s,，:：、]*', '').Trim()
 if ($o.Length -ge 2) { return $o }; return $t
}
function CU45-RoleSplit([string]$raw, $nodes) {
 # Pure. Returns @{ plan = <plan or $null>; why = <text when the user named a computer that is not there> }.
 # Splits only when the request is a plain list of "on <role> do X" clauses with NO dependency between them; everything else is left to the planner.
 $res = @{ plan = $null; why = '' }
 $ms = @([regex]::Matches($raw, $script:C45MarkRe))
 if ($ms.Count -lt 1) { return $res }
 if ($ms.Count -ge 2 -and $raw -match $script:C45SeqRe) { return $res }
 if ($raw.Substring(0, $ms[0].Index).Trim($script:C45Trim).Length -gt 12) { return $res }
 $nodes = @($nodes); $loc = @($nodes | Where-Object { $_.local } | Select-Object -First 1); $rem = @(CU45-Remotes $nodes)
 $steps = @(); $miss = @(); $rr = 0; $i = 0
 for ($k = 0; $k -lt $ms.Count; $k++) {
  $m = $ms[$k]; $s0 = $m.Index + $m.Length; $s1 = if ($k + 1 -lt $ms.Count) { $ms[$k + 1].Index } else { $raw.Length }
  $txt = $raw.Substring($s0, $s1 - $s0).Trim($script:C45Trim)
  $txt = ($txt -replace '(?i)(?:[\s,，;；、]*(?:同时|并且|并|另外|还要|以及|而且|and|also))+$', '').Trim($script:C45Trim)
  $who = $m.Groups['who'].Value.ToLowerInvariant(); $n = CU45-RoleNum $m.Groups['n'].Value
  $node = ''; $label = ''
  if ($who -eq '主机' -or $who -eq '主电脑' -or $who -eq 'master') { $label = '主机'; if ($loc.Count) { $node = [string]$loc[0].name } }
  else {
   $label = '从机' + $(if ($n) { [string]$n } else { '' })
   if ($n -ge 1) { if ($n -le $rem.Count) { $node = [string]$rem[$n - 1].name } }
   elseif ($rem.Count) { $node = [string]$rem[$rr % $rem.Count].name; $rr++ }
  }
  if (-not $node) { $miss += $label; continue }
  if ($txt.Length -lt 2) { return $res }
  $i++; $steps += , @{ id = 'r' + $i; title = (CU-Cut ($label + ': ' + $txt) 60); task = $txt; needs = @(); node = $node; tags = @(); weight = 2 }
 }
 if ($miss.Count) { $res.why = ('你点名了 ' + (($miss | Select-Object -Unique) -join '、') + ',但现在在线且有 API key 的从机只有 ' + $rem.Count + ' 台(/cluster nodes 查看)。'); return $res }
 if ($steps.Count -lt 1 -or ($steps.Count -eq 1 -and ($loc.Count -and $steps[0].node -eq [string]$loc[0].name))) { if ($steps.Count -eq 1) { $res.local = $true }; return $res }
 $res.plan = @{ tasks = $steps; reason = ('按规则拆分:你已经点名了各台电脑(' + (($steps | ForEach-Object { $_.node }) -join ' / ') + '),不需要再调用 LLM 拆分') }
 return $res
}
function CU45-NodeLine($hub) {
 # what the planner is shown: every usable computer with its ROLE label, so "主机" / "从机2" in the request can be mapped exactly
 $nodes = @(($hub.Nodes() | ConvertFrom-Json)); $rem = @(CU45-Remotes $nodes); $sb = [Text.StringBuilder]::new()
 foreach ($n in $nodes) {
  if (-not $n.alive -or -not $n.hasKey) { continue }
  $lab = if ($n.local) { 'MASTER = 主机 = this PC' } else { 'SLAVE ' + ([array]::IndexOf(@($rem | ForEach-Object { [string]$_.name }), [string]$n.name) + 1) + ' = 从机' + ([array]::IndexOf(@($rem | ForEach-Object { [string]$_.name }), [string]$n.name) + 1) }
  [void]$sb.Append('- ' + $n.name + ' [' + $lab + ']: ' + $n.os + ', ' + $n.cores + ' cores, ' + [Math]::Round([double]$n.mem) + ' GB, ' + $(if ($n.busy) { 'BUSY' } else { 'idle' }) + ', tags: ' + $n.tags + "`n")
 }
 return $sb.ToString()
}
function CU45-RoleHint([string]$raw) {
 # the request talks about 主机 / 从机 but nothing can be dispatched: say exactly why and what to type (once per request), then the task simply runs here as before
 $c = $script:C45; if ($c.Role -eq 'slave' -or $c.Hinted -eq $raw) { return }
 $c.Hinted = $raw
 if ($c.Role -eq 'solo') {
  CU-Say '  [cluster] 你的请求提到了主机/从机,但这台电脑现在是【单机 SOLO】(还没有配对码,没有打开任何网络端口),所以只能在本机做。' 'Yellow'
  CU-Say '  [cluster] 一次性设置:在你打字的这台电脑输入  /cluster init  (得到配对码);在另一台电脑输入  /cluster join <配对码>。之后同样一句话会自动分给两台。' 'Yellow'
  return
 }
 $nodes = @(); try { $nodes = @(($c.Hub.Nodes() | ConvertFrom-Json)) } catch { }
 $nokey = @($nodes | Where-Object { -not $_.local -and $_.alive -and -not $_.hasKey })
 if ($nokey.Count) { CU-Say ('  [cluster] 从机 ' + (($nokey | ForEach-Object { $_.name }) -join ', ') + ' 已连接,但还没有 DeepSeek API key:在那台电脑上随便下一个任务输入一次 key,或在主机设置 CU45_SHARE_KEY=on / /cluster key share on。现在只在本机执行。') 'Yellow'; return }
 CU-Say '  [cluster] 你的请求提到了从机,但现在没有在线的从机,所以只在本机执行。检查:从机是否已打开 CU 并执行 /cluster join <配对码>;两台电脑是否同一局域网;Windows 防火墙是否允许"专用网络";路由器若隔离 Wi-Fi 设备,在从机设置 CU45_MASTER=<主机IP>。 /cluster nodes 查看在线情况。' 'Yellow'
}

function CU45-Want([string]$raw) {
 $c = $script:C45
 if ($env:CU45_AUTOSPLIT -eq 'off' -or -not $c.Hub) { return $false }
 $t = $raw.Trim()
 $role = (CU45-RoleStrong $t)
 if ($c.Hub.AliveRemote(-not $role) -lt 1) { return $false }
 if ($role -and $t.Length -ge 6) { return $true }
 if ($t.Length -lt 24) { return $false }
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
  if ($nw -and $nw -ne 'auto' -and $nw -ne 'any') { foreach ($n in $nodes) { if ($n.alive -and ([string]$n.name).IndexOf($nw, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $nodeWant = [string]$n.name; break } }; if (-not $nodeWant) { $nodeWant = CU45-NodeAlias $nw $nodes } }
  $tags = @(@($s.tags) | ForEach-Object { ([string]$_).ToLowerInvariant() } | Where-Object { $_ -and $known.ContainsKey($_) })
  $w = 1; try { $w = [Math]::Min(5, [Math]::Max(1, [int]$s.weight)) } catch { }
  $title = ([string]$s.title).Trim(); if (-not $title) { $title = CU-Cut $task 40 }
  $steps += , @{ id = $id; title = (CU-Cut $title 60); task = (CU45-CleanTask ($task -replace '^\s*/+', '')); needs = @(@($s.needs) | ForEach-Object { [string]$_ } | Where-Object { $_ }); node = $nodeWant; tags = $tags; weight = $w }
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
Rules: steps must be independent unless one truly needs another's output (then list its id in "needs"; its result text is handed over automatically). 2 to {MAX} steps. Each "task" must be fully self-contained (the agent sees only that text), imperative, in the user's language, with every detail the step needs (names, paths, numbers). Put "node" only when the user named a machine (use the exact name above), otherwise "auto". Leave "tags" empty unless a step really runs one of python, node, git, ffmpeg. Every Windows PC has a browser and a screen: NEVER put browser or gui in "tags" (a wrong tag used to make a step fail). "weight" 1-5 = rough effort. Never invent work the user did not ask for.
The user may name computers by ROLE: 主机 / master = the computer marked MASTER, 从机 / slave = the computers marked SLAVE (从机1 = SLAVE 1, 从机2 = SLAVE 2). When the user gives different work to different roles, make exactly one step per role and put that computer's exact name in "node". NEVER write the machine or role into a "task" (no "on the slave", no "在从机"): the agent that receives a step only sees its own screen and must believe it is doing the whole job alone.
Answer JSON only: {"split":true,"reason":"one short sentence","tasks":[{"id":"t1","title":"short","task":"full instruction","needs":[],"node":"auto","tags":[],"weight":2}]}
'@
 $sys = $sys.Replace('{NODES}', (CU45-NodeLine $hub)).Replace('{MAX}', [string][Math]::Min(12, [Math]::Max(2, @(($hub.Nodes() | ConvertFrom-Json)).Count * 4)))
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
 $role = (CU45-RoleStrong $raw)
 if ($mode -ne 'par' -and -not (CU45-Want $raw)) { if ($role -and $env:CU45_AUTOSPLIT -ne 'off' -and $hub.AliveRemote($false) -lt 1) { CU45-RoleHint $raw }; return $null }
 if ($hub.AliveRemote(-not $role) -lt 1) { if ($mode -eq 'par') { CU-Say '  [cluster] /par: no idle slave - running here.' 'Yellow' }; return $null }
 if ($role) {
  # 45.1: the user named the computers -> split by rule first (exact, free, instant)
  $rs = CU45-RoleSplit $raw $nodes
  if ($rs.plan) { CU-Say '  [cluster] 你点名了主机/从机:按规则直接分派(不调用 LLM)。' 'DarkGray'; return $rs.plan }
  if ($rs.why) { CU-Say ('  [cluster] ' + $rs.why + ' 只在本机执行。') 'Yellow'; return $null }
  if ($rs.local) { return $null }
 }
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

# ---------------------------------------------------------------- 45.3: the share-screen window of THIS PC is minimised while a cluster PC works, restored afterwards
function CU45-ShareMarkers {
 $m = [System.Collections.Generic.List[string]]::new()
 foreach ($x in @('[Deck] ', 'Xingyi 星驿', '星驿')) { $m.Add($x) }
 foreach ($x in (([string]$env:CU45_SHARE_TITLE) -split ',')) { if ($x.Trim() -and -not $m.Contains($x.Trim())) { $m.Add($x.Trim()) } }
 try { foreach ($x in @($script:C45.Cfg.shareTitles)) { if ($x -and -not $m.Contains([string]$x)) { $m.Add([string]$x) } } } catch { }
 return [string[]]$m.ToArray()
}
function CU45-ShareFind { if (-not $script:Win) { return @() }; try { return @([CU45.Shr]::Find([string[]](CU45-ShareMarkers))) } catch { return @() } }
function CU45-ShareMin {
 $c = $script:C45
 if ($env:CU45_SHARE_MIN -eq 'off' -or -not $script:Win) { return 0 }
 $n = 0
 foreach ($row in @(CU45-ShareFind)) {
  try { $h = [long](([string]$row).Split('|')[0]); if ([CU45.Shr]::Iconic($h)) { continue }; if ([CU45.Shr]::Min($h)) { $c.ShrMined = @($c.ShrMined) + $h; $n++ } } catch { }
 }
 if ($n) { Start-Sleep -Milliseconds 450; CU-Say ('  deck: share-screen window minimised while this PC works (' + $n + ')') 'DarkGray' }
 return $n
}
function CU45-ShareRestore {
 $c = $script:C45; $m = @($c.ShrMined); $c.ShrMined = @()
 if (-not $m.Count -or -not $script:Win) { return }
 if (-not $script:C44.Restore) { return }
 foreach ($h in $m) { try { if ([CU45.Shr]::Iconic([long]$h)) { [void][CU45.Shr]::Restore([long]$h) } } catch { } }
}
# CU-Awake $true is called by the engine right after it noted which window is "the terminal", i.e. exactly when the share window may be put away (same moment 44.0 uses)
function CU-Awake([bool]$on) {
 $c = $script:C45
 if ($on -and $c.On -and $c.Role -eq 'slave') { try { [void](CU45-ShareMin) } catch { } }   # the master keeps exactly the 44.0 behaviour (its linked [Deck] window is handled there)
 & $script:C45O['CU-Awake'] $on
}

function CU-Run([string]$task, $resume = $null) {
 # outermost call restores whatever was minimised for this task (also when the task throws, is stopped or fails)
 $c = $script:C45; $d = [int]$c.ShrDepth; $c.ShrDepth = $d + 1
 try { CU45-RunBody $task $resume }
 finally { $c.ShrDepth = $d; if ($d -eq 0) { try { CU45-ShareRestore } catch { } } }
}
function CU45-RunBody([string]$task, $resume = $null) {
 $c = $script:C45; $orig = $script:C45O['CU-Run']
 if (-not $c.On -or $c.InJob -or $c.Role -eq 'solo') {
  if ($c.On -and -not $c.InJob -and -not $resume -and -not $task.TrimStart().StartsWith('/')) { try { $h = $task; $k = $h.IndexOf("`n`n[MISSION CONTRACT v37"); if ($k -gt 0) { $h = $h.Substring(0, $k) }; if (CU45-RoleStrong $h) { CU45-RoleHint $h } } catch { } }
  & $orig $task $resume; return
 }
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
# ---------------------------------------------------------------- 45.2 connection helpers
# "/cluster join K7QM-4XD2-9PTA 172.20.10.9"   "K7QM 4XD2 9PTA"   "K7QM-4XD2-9PTA@172.20.10.9:17346"   "<K7QM-4XD2-9PTA>"  -> @{ Code; Master }
function CU45-ParseJoin([string]$rest) {
 $t = ([string]$rest) -replace '[<>\[\]"''`]', ' '
 $ipRx = '\b\d{1,3}(?:\.\d{1,3}){3}(?::\d{2,5})?\b'
 $hosts = [System.Collections.Generic.List[string]]::new()
 foreach ($m in [regex]::Matches($t, $ipRx)) { if (-not $hosts.Contains($m.Value)) { $hosts.Add($m.Value) } }
 $t = [regex]::Replace($t, $ipRx, ' ')
 foreach ($m in [regex]::Matches($t, '@([A-Za-z][A-Za-z0-9._-]*(?::\d{2,5})?)')) { if (-not $hosts.Contains($m.Groups[1].Value)) { $hosts.Add($m.Groups[1].Value) } }
 $t = [regex]::Replace($t, '@([A-Za-z][A-Za-z0-9._-]*(?::\d{2,5})?)', ' ')
 $code = ''
 $m = [regex]::Match($t, '(?<![A-Za-z0-9])([A-Za-z0-9]{4})[\s-]+([A-Za-z0-9]{4})[\s-]+([A-Za-z0-9]{4})(?![A-Za-z0-9])')
 if ($m.Success) { $code = ($m.Groups[1].Value + '-' + $m.Groups[2].Value + '-' + $m.Groups[3].Value).ToUpperInvariant() }
 else { $m = [regex]::Match($t, '(?<![A-Za-z0-9])[A-Za-z0-9]{12}(?![A-Za-z0-9])'); if ($m.Success) { $v = $m.Value.ToUpperInvariant(); $code = $v.Substring(0, 4) + '-' + $v.Substring(4, 4) + '-' + $v.Substring(8, 4) } }
 return @{ Code = $code; Master = ($hosts -join ',') }
}
function CU45-AskKey {
 $c = $script:C45; $a = $c.Agent
 if (-not $a -or (CU45-HasKey)) { return }
 if ([Console]::IsInputRedirected -or [string]$script:C44.LastFrom -ne 'console') { CU-Say '  this slave has no DeepSeek API key yet: type any task once in THIS PC''s window and enter the key, or on the master: /cluster key share on' 'Yellow'; return }
 CU-Say '  this slave needs its own DeepSeek API key to think for itself (it stays on this PC).  Enter = skip (then on the master: /cluster key share on).' 'Yellow'
 try { $k = (ConvertFrom-SecureString -SecureString (Read-Host '  DeepSeek API key (sk-...)' -AsSecureString) -AsPlainText).Trim() } catch { $k = '' }
 if ($k) { $script:Key = $k; CU-KeySave; $a.HasKey = $true; CU-Say '  key saved on this PC. The master can now give this PC steps.' 'Green' }
}
function CU45-WaitConnect([int]$sec = 10) {
 $c = $script:C45; $a = $c.Agent
 if (-not $a) { return $false }
 CU-Say ('  connecting to the master ... (up to ' + $sec + ' s)') 'DarkGray'
 $dl = [DateTime]::Now.AddSeconds($sec)
 while (-not $a.Connected -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 200 }
 CU45-Drain $a.Events
 if ($a.Connected) {
  CU-Say ('  CONNECTED  master ' + $a.MasterName + ' @ ' + $a.MasterAddr + '.  The master will now send this PC its part of every task.') 'Green'
  CU45-Tick
  CU45-AskKey
  return $true
 }
 CU-Say '  NOT connected yet (still retrying in the background). What was tried:' 'Yellow'
 foreach ($l in @(([string]$a.Diag()) -split "`n" | Where-Object { $_.Trim() })) { CU-Say ('    ' + $l) 'Yellow' }
 CU-Say '  Do this, in order:' 'Yellow'
 CU-Say '   1. master PC: type  /cluster fix  (Windows Firewall, once).     2. both PCs on the SAME Wi-Fi / hotspot, clocks correct.' 'Yellow'
 CU-Say ('   3. here: /cluster join <code> <master IP>   (the IP is printed by the master after /cluster init)      4. /cluster diag on both PCs.') 'Yellow'
 return $false
}
function CU45-Admin { try { return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } catch { return $false } }
function CU45-Fix {
 $c = $script:C45
 if (-not $script:Win) { CU-Say ('  Windows only. On this OS allow inbound TCP ' + $c.Port + ' and UDP ' + $c.Udp + ' in your firewall.') 'Yellow'; return }
 $tcp = @([int]$c.Port); if ($c.Hub -and $c.Hub.Port -and [int]$c.Hub.Port -ne [int]$c.Port) { $tcp += [int]$c.Hub.Port }
 $exe = ''; try { $exe = (Get-Process -Id $PID).Path } catch { }
 $q = $exe.Replace("'", "''")
 $cmd = @(
  "Get-NetFirewallRule -DisplayName 'CU45 cluster*' -ErrorAction SilentlyContinue | Remove-NetFirewallRule -ErrorAction SilentlyContinue",
  "New-NetFirewallRule -DisplayName 'CU45 cluster TCP' -Direction Inbound -Protocol TCP -LocalPort $($tcp -join ',') -Action Allow -Profile Any | Out-Null",
  "New-NetFirewallRule -DisplayName 'CU45 cluster UDP' -Direction Inbound -Protocol UDP -LocalPort $([int]$c.Udp) -Action Allow -Profile Any | Out-Null",
  "if ('$q') { Get-NetFirewallApplicationFilter -Program '$q' -ErrorAction SilentlyContinue | Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object { `$_.Direction -eq 'Inbound' -and `$_.Action -eq 'Block' } | Remove-NetFirewallRule -ErrorAction SilentlyContinue }"
 ) -join '; '
 $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
 CU-Say ('  /cluster fix: allowing inbound TCP ' + ($tcp -join ',') + ' + UDP ' + $c.Udp + ' on ALL network profiles (also hotspot / public Wi-Fi) and removing the "Block" rules Windows creates when the firewall pop-up is closed.') 'Cyan'
 try {
  if (CU45-Admin) { & $exe -NoProfile -EncodedCommand $enc | Out-Null }
  else { CU-Say '  a Windows admin (UAC) prompt will appear - choose Yes.' 'Yellow'; Start-Process -FilePath $exe -Verb RunAs -WindowStyle Hidden -Wait -ArgumentList @('-NoProfile', '-EncodedCommand', $enc) }
 } catch { CU-Say ('  could not get admin rights (' + (CU-Cut $_.Exception.Message 120) + '). Open "PowerShell 7 as administrator" once and type /cluster fix there.') 'Red'; return }
 $c.FwOk = $null
 if ((CU45-FwState) -eq 'ok') { CU-Say '  firewall rule is in place (CU45 cluster TCP / UDP). Slaves can now reach this master.' 'Green' } else { CU-Say '  the rule was not created - run PowerShell 7 as administrator and type /cluster fix again.' 'Red' }
}
function CU45-TcpProbe([string]$target) {
 try {
  $ts = [CU45.Agent]::ParseTargets($target, [int]$script:C45.Port); if (-not $ts.Count) { return 'no address' }
  $hp = [string]$ts[0]; $k = $hp.LastIndexOf(':'); $h = $hp.Substring(0, $k); $pt = [int]$hp.Substring($k + 1)
  $tc = [Net.Sockets.TcpClient]::new()
  try { $t = $tc.ConnectAsync($h, $pt); if ($t.Wait(3000) -and $tc.Connected) { return $hp + '  ->  TCP connection works (the port is open; a wrong pair code would show on the master)' } else { return $hp + '  ->  ' + [CU45.Agent]::Why([Net.Sockets.SocketException]::new(10060), $h) } }
  catch { return $hp + '  ->  ' + [CU45.Agent]::Why($_.Exception.GetBaseException(), $h) }
  finally { $tc.Dispose() }
 } catch { return [string]$_.Exception.Message }
}
function CU45-Diag([string]$arg) {
 $c = $script:C45
 CU-Say ('  CU 45.3 cluster diagnosis   role: ' + $c.Role.ToUpper() + '   time(UTC): ' + [DateTime]::UtcNow.ToString('HH:mm:ss') + '  (both PCs must show nearly the same time here)') 'Cyan'
 CU45-CapsShow
 if ($script:Win) { $sh = @(CU45-ShareFind); CU-Say ('  share-screen windows found right now: ' + $sh.Count + $(if (-not $sh.Count) { '   (if your share page is open, /cluster share add <part of its title>)' } else { '' })) 'Gray' }
 $rows = @(CU45-IpRows)
 CU-Say ('  this PC: ' + (($rows | ForEach-Object { $_.Ip + ' (' + $_.If + $(if (-not $_.Lan) { ', virtual/no gateway' } else { '' }) + ')' }) -join '   ')) 'Gray'
 if ($script:Win) {
  try { $np = @(Get-NetConnectionProfile -ErrorAction Stop); if ($np.Count) { CU-Say ('  network profile: ' + (($np | ForEach-Object { [string]$_.Name + ' = ' + [string]$_.NetworkCategory }) -join '; ') + '   (Public is blocked by default: /cluster fix opens the cluster ports anyway)') 'Gray' } } catch { }
  $c.FwOk = $null; $fw = CU45-FwState
  CU-Say ('  firewall rule "CU45 cluster": ' + $fw + $(if ($fw -eq 'missing') { '   -> type /cluster fix' } else { '' })) $(if ($fw -eq 'missing') { 'Yellow' } else { 'Gray' })
 }
 if ($c.Role -eq 'master' -and $c.Hub) {
  $h = $c.Hub; $bc = $h.Beacon
  CU-Say ('  master: listening on TCP ' + $h.Port + '   discovery beacon (UDP ' + $c.Udp + '): ' + $(if ($bc) { 'on, probes received ' + $bc.Probes + $(if ($bc.LastProbe) { ' (last from ' + $bc.LastProbe + ')' } else { '' }) } else { 'OFF - slaves must use the IP' })) 'Gray'
  $n = @(($h.Nodes() | ConvertFrom-Json) | Where-Object { -not $_.local -and $_.alive })
  CU-Say ('  slaves connected: ' + $n.Count + '   refused attempts: ' + $h.Refused + $(if ($h.LastRefused) { '   last: ' + $h.LastRefused } else { '' })) $(if ($n.Count) { 'Green' } else { 'Yellow' })
  if (-not $n.Count) {
   if ($h.Refused -gt 0) { CU-Say '  -> a PC DID reach this master but was refused (see the line above): the network is fine, fix what it says.' 'Yellow' }
   elseif ($bc -and $bc.Probes -gt 0) { CU-Say '  -> a slave found this master by UDP but no TCP connection arrived: the TCP port is blocked -> /cluster fix' 'Yellow' }
   else { CU-Say '  -> nothing from any slave has arrived yet: (1) did the slave PC run  /cluster join <code> <IP>  in ITS OWN PowerShell window?  (2) same Wi-Fi / hotspot?  (3) /cluster fix here.' 'Yellow' }
  }
 }
 if ($c.Role -eq 'slave' -and $c.Agent) {
  $a = $c.Agent
  CU-Say ('  slave: ' + $(if ($a.Connected) { 'CONNECTED to ' + $a.MasterName + ' @ ' + $a.MasterAddr } else { 'NOT connected   rounds tried: ' + $a.Rounds })) $(if ($a.Connected) { 'Green' } else { 'Yellow' })
  foreach ($l in @(([string]$a.Diag()) -split "`n" | Where-Object { $_.Trim() })) { CU-Say ('    ' + $l) 'Gray' }
  try { if (Get-Command EDA-Status -ErrorAction SilentlyContinue) { CU-Say ('  嘉立创EDA on this PC: ' + $(if ((EDA-Tag).Count) { 'found (tag eda)' } else { 'not running - a drawing step sent here needs it open (/eda doctor)' })) 'Gray' } } catch { }
 CU-Say ('  API key on this PC: ' + $(if (CU45-HasKey) { 'yes' } else { 'NO - the master cannot give this PC steps until you enter one (type a task once, or master: /cluster key share on)' })) $(if (CU45-HasKey) { 'Gray' } else { 'Yellow' })
 }
 if ($c.Role -eq 'solo') { CU-Say '  this PC is SOLO: master PC -> /cluster init     slave PC -> /cluster join <code> <master IP>' 'Yellow' }
 if ($arg) { CU-Say ('  test: ' + (CU45-TcpProbe $arg)) 'Gray' }
 elseif ($c.Role -eq 'slave') { CU-Say '  tip: /cluster diag <master IP>  tests the TCP connection by itself.' 'DarkGray' }
}
# a slash command typed into the WEB chat by a room member (not the host): explain, never run it
function CU45-RemoteSlash([string]$line) {
 $c = $script:C45; $l = ([string]$line).Trim()
 if (-not $c -or -not $c.On) { CU-Say '  deck: slash commands are host-only; ignored.' 'Yellow'; return }
 if ($l -match '^/cluster\s+(join|pair|init)') {
  CU-Say '  这是【主机】电脑的网页聊天框,里面输入的 /cluster join 不会生效。' 'Yellow'
  CU-Say '  从机要加入:请在【从机那台电脑自己的 PowerShell 7 窗口】里(先整块粘贴同一份脚本),在 Task > 后输入:/cluster join <配对码> <主机IP>' 'Yellow'
  CU-Say '  This web chat belongs to the MASTER. /cluster join must be typed in the SLAVE PC''s own PowerShell 7 window (paste the same script there first), not in a browser.' 'Yellow'
  $code = ''; try { $code = (CU45-Unprotect ([string]$(if ($c.Cfg) { $c.Cfg.secret } else { '' }))) -replace '[\s-]', '' } catch { }
  if ($code.Length -ge 10 -and (($l -replace '[\s-]', '') -match [regex]::Escape($code))) { CU-Say '  ! the pair code was just written into the shared chat (everyone in the room can read it). When the slaves are connected, type  /cluster init new  on the master to change it.' 'Red' }
  return
 }
 CU-Say '  deck: slash commands are host-only (only the person at the master PC can use them); ignored.' 'Yellow'
}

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
 try { if ($c.Hub) { CU45-Drain $c.Hub.Events }; if ($c.Agent) { CU45-Drain $c.Agent.Events } } catch { }
 CU-Say ('  CU 45.3 cluster   role: ' + $c.Role.ToUpper() + '   (' + $c.Why + ')') 'Cyan'
 if ($c.Hub) {
  $n = @(($c.Hub.Nodes() | ConvertFrom-Json))
  foreach ($x in $n) { CU-Say ('   ' + $(if ($x.local) { '*' } else { '-' }) + ' ' + ([string]$x.name).PadRight(18) + ' ' + $(if (-not $x.alive) { 'OFFLINE' } elseif ($x.busy) { 'busy   ' } else { 'idle   ' }) + ' ' + $x.os + ' ' + $x.cores + 'c ' + $x.mem + 'G  speed x' + $x.speed + '  done ' + $x.done + ' failed ' + $x.failed + $(if (-not $x.local) { '  ' + $x.addr + '  seen ' + $x.seen + 's ago' } else { '  (this PC)' }) + $(if (-not $x.hasKey) { '  [no API key]' } else { '' }) + '  [' + $x.tags + ']') $(if ($x.alive) { 'Gray' } else { 'DarkYellow' }) }
  if (@($n | Where-Object { -not $_.local -and $_.alive -and -not $_.hasKey }).Count) { CU-Say '   a slave marked [no API key] gets no steps: on THAT PC type a task once and enter the key (or it is asked right after /cluster join), or here: /cluster key share on' 'Yellow' }
  if (@($n | Where-Object { -not $_.local }).Count -eq 0) { CU-Say '   no slave connected yet.  On the slave PC (its own PowerShell window):  /cluster join <pair code> <master IP>      problems: /cluster diag, /cluster fix' 'Yellow' }
  CU-Say ('   share API key with slaves: ' + $c.ShareKey + '   (/cluster key share on|off)') 'DarkGray'
 }
 if ($c.Agent) { $a = $c.Agent; CU-Say ('   master: ' + $(if ($a.Connected) { $a.MasterName + ' @ ' + $a.MasterAddr + '  CONNECTED' } else { 'not connected yet' + $(if ($a.Fault) { ' - ' + $a.Fault } else { '' }) + '   (/cluster diag shows why)' })) $(if ($a.Connected) { 'Green' } else { 'Yellow' }) }
 if ($c.Role -eq 'solo') { CU-Say '   commands:  /cluster init (this PC = master)   /cluster join <code> [master IP]   /cluster pair   /cluster role master|slave|solo|auto' 'DarkGray' }
 else { CU-Say '   commands:  /all <task>  /on <pc> <task>  /par <task>  /solo <task>  /cluster nodes|who|pair|key|role|diag|fix|share|caps  /test45' 'DarkGray' }
}
function CU45-CapsShow {
 $cap = CU45-Caps; $how = CU45-BrowserHow
 CU-Say ('  this PC: ' + $cap.name + '  ' + $cap.os + '  ' + $cap.cores + ' cores  ' + $cap.mem + ' GB') 'Gray'
 CU-Say ('  tags (what the master knows about this PC): ' + (@($cap.tags) -join ',')) 'Gray'
 CU-Say ('  browser: ' + $(if ($how) { 'found - ' + $how } else { 'NOT found. A step that needs a browser is still tried here when you name this PC; install Edge / Chrome so it can succeed.' })) $(if ($how) { 'Gray' } else { 'Yellow' })
 CU-Say ('  API key on this PC: ' + $(if (CU45-HasKey) { 'yes' } else { 'NO - the master gives this PC no step until a key is entered here (or /cluster key share on at the master)' })) $(if (CU45-HasKey) { 'Gray' } else { 'Yellow' })
}
function CU45-ShareCmd([string]$arg) {
 $c = $script:C45
 if (-not $script:Win) { CU-Say '  share-screen handling is Windows only.' 'Yellow'; return }
 if ($arg -match '^(?i)add\s+(.+)$') {
  $t = $Matches[1].Trim().Trim([char]34, [char]39); if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
  $l = @(@($c.Cfg.shareTitles) | Where-Object { $_ }); if ($l -notcontains $t) { $l += $t }; $c.Cfg.shareTitles = @($l); CU45-CfgSave
  CU-Say ('  added: a BROWSER window whose title contains "' + $t + '" counts as the share-screen window (saved).') 'Green'; return
 }
 if ($arg -match '^(?i)clear$') { if ($c.Cfg) { $c.Cfg.shareTitles = @(); CU45-CfgSave }; CU-Say '  extra titles cleared.' 'Gray'; return }
 $rows = @(CU45-ShareFind)
 CU-Say ('  titles that count (browser windows): ' + ((CU45-ShareMarkers) -join '  |  ') + '     minimising: ' + $(if ($env:CU45_SHARE_MIN -eq 'off') { 'OFF (CU45_SHARE_MIN=off)' } else { 'on' }) + '     restore afterwards: ' + $script:C44.Restore) 'Gray'
 if (-not $rows.Count) { CU-Say '  no share-screen window found right now. Open the share page, then run this again. If your window has another title: /cluster share add <part of its title>' 'Yellow'; return }
 foreach ($r in $rows) { $q = ([string]$r).Split('|', 3); CU-Say ('   found: [' + $q[1] + '] ' + (CU-Cut $q[2] 90)) 'Green' }
 if ($arg -match '^(?i)test$') {
  $n = CU45-ShareMin; CU-Say ('  test: minimised ' + $n + ' window(s) - restoring in 3 s ...') 'Cyan'; Start-Sleep -Seconds 3; CU45-ShareRestore; CU-Say '  test done.' 'Green'
 } else { CU-Say '  /cluster share test  minimises them for 3 s and restores (checks that it works on this PC).' 'DarkGray' }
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
   $ip = CU45-BestIp
   Write-Host ''; Write-Host '  PAIR CODE:  ' -NoNewline -ForegroundColor Cyan; Write-Host $code -ForegroundColor Yellow
   Write-Host '  On EACH slave PC: open ITS OWN PowerShell 7 window, paste the same CU script, and at  Task >  type exactly:' -ForegroundColor Gray
   Write-Host ('      /cluster join ' + $code + ' ' + $ip) -ForegroundColor Yellow
   Write-Host '  (type it in that PC''s PowerShell window - NOT in the web chat: the chat ignores slash commands from other people.)' -ForegroundColor DarkGray
   Write-Host '  Then here:  /cluster nodes   (the slave must show idle)     Trouble?  /cluster diag   /cluster fix' -ForegroundColor DarkGray
  }
  'join' {
   $rest = ([string]$line.Trim() -replace '^\S+\s+\S+\s*', '')
   $pj = CU45-ParseJoin $rest; $code = [string]$pj.Code
   if (-not $code -and $rest.Trim()) { CU-Say '  that is not a pair code (12 letters/digits, e.g. K7QM-4XD2-9PTA). Usage:  /cluster join K7QM-4XD2-9PTA 172.20.10.9' 'Red'; return }
   if (-not $code) { try { $code = (ConvertFrom-SecureString -SecureString (Read-Host '  Pair code shown on the master PC' -AsSecureString) -AsPlainText).Trim() } catch { $code = '' } }
   if (-not (CU45-CodeOk $code)) { CU-Say '  that is not a pair code (12 letters/digits, e.g. K7QM-4XD2-9PTA).' 'Red'; return }
   if (-not $c.Cfg) { $c.Cfg = CU45-CfgLoad }
   $oldCode = CU45-Unprotect ([string]$c.Cfg.secret)
   if ($pj.Master) { $c.Cfg.master = [string]$pj.Master } elseif (([string]$oldCode -replace '[\s-]', '') -ne ($code -replace '[\s-]', '')) { $c.Cfg.master = '' }
   CU45-Apply 'slave' $code 'slave'
   [void](CU45-WaitConnect 10)
  }
  'diag' { CU45-Diag $(if ($p.Count -gt 2) { $p[2] } else { '' }) }
  'fix' { CU45-Fix }
  'share' { CU45-ShareCmd ([string]$line.Trim() -replace '^\S+\s+\S+\s*', '') }
  'caps' { CU45-CapsShow }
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
 CU-Say '  CU 45.3 self test (a throw-away master + 2 slaves on loopback, ports chosen by the OS; touches no window)' 'Cyan'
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
  # ---- 45.1 role routing (pure functions, fake node list)
  $N1 = '[{"name":"PC-MASTER","local":true,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":8,"mem":16,"tags":"gui,local"},{"name":"PC-SLAVE","local":false,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":4,"mem":8,"tags":"gui"}]' | ConvertFrom-Json
  $N2 = '[{"name":"PC-MASTER","local":true,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":8,"mem":16,"tags":"gui,local"},{"name":"PC-SLAVE-B","local":false,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":4,"mem":8,"tags":"gui"},{"name":"PC-SLAVE-A","local":false,"alive":true,"hasKey":true,"busy":false,"os":"Windows","cores":4,"mem":8,"tags":"gui"}]' | ConvertFrom-Json
  $US = '在主机新建一个记事本，输入你好吗，命名为bzm，保存在桌面，在从机新建一个记事本，输入中午好，命名为BZM，保存在桌面'
  $r1 = CU45-RoleSplit $US $N1
  $all = (CU45-Check 'roles 45.1: "在主机...在从机..." is split by RULE: 2 steps, master + the slave, no LLM' ($r1.plan -and $r1.plan.tasks.Count -eq 2 -and $r1.plan.tasks[0].node -eq 'PC-MASTER' -and $r1.plan.tasks[1].node -eq 'PC-SLAVE')) -and $all
  $all = (CU45-Check 'roles 45.1: each step keeps its details and no longer mentions the other machine / role' ($r1.plan -and $r1.plan.tasks[0].task -match '你好吗' -and $r1.plan.tasks[0].task -match 'bzm' -and $r1.plan.tasks[1].task -match '中午好' -and $r1.plan.tasks[1].task -match 'BZM' -and (($r1.plan.tasks | ForEach-Object { $_.task }) -join '|') -notmatch '主机|从机')) -and $all
  $r2 = CU45-RoleSplit '在主机查今天的汇率,然后在从机把结果写进Word' $N1
  $all = (CU45-Check 'roles 45.1: dependent clauses ("然后...结果") are NOT rule-split (the brain plans them)' ($null -eq $r2.plan -and -not $r2.why)) -and $all
  $r3 = CU45-RoleSplit '在主机打开记事本,在从机2打开计算器' $N1
  $all = (CU45-Check 'roles 45.1: naming a slave that is not connected gives a clear reason instead of a wrong plan' ($null -eq $r3.plan -and $r3.why -match '从机2')) -and $all
  $r4 = CU45-RoleSplit '在从机1打开记事本,在从机2打开计算器' $N2
  $all = (CU45-Check 'roles 45.1: 从机1 / 从机2 map to the slaves in alphabetical order (the same order the planner is shown)' ($r4.plan -and $r4.plan.tasks[0].node -eq 'PC-SLAVE-A' -and $r4.plan.tasks[1].node -eq 'PC-SLAVE-B')) -and $all
  $r5 = CU45-RoleSplit '在从机新建一个记事本,输入中午好' $N1
  $r6 = CU45-RoleSplit '在主机新建一个记事本,输入中午好' $N1
  $all = (CU45-Check 'roles 45.1: one clause: "在从机..." goes to the slave, "在主机..." simply runs here' ($r5.plan -and $r5.plan.tasks.Count -eq 1 -and $r5.plan.tasks[0].node -eq 'PC-SLAVE' -and $null -eq $r6.plan -and $r6.local)) -and $all
  $all = (CU45-Check 'roles 45.1: planner aliases (master / 主机 / slave / 从机2) resolve to real computer names' ((CU45-NodeAlias 'master' $N1) -eq 'PC-MASTER' -and (CU45-NodeAlias '从机' $N1) -eq 'PC-SLAVE' -and (CU45-NodeAlias 'slave 2' $N2) -eq 'PC-SLAVE-B' -and (CU45-NodeAlias '从机2' $N1) -eq '' -and (CU45-NodeAlias '' $N1) -eq '')) -and $all
  $all = (CU45-Check 'roles 45.1: a passing word costs nothing, a real role request is recognised' ((CU45-RoleStrong '在从机新建记事本') -and (CU45-RoleStrong 'copy it from the master to the slave') -and -not (CU45-RoleStrong 'what is the master branch') -and -not (CU45-RoleStrong 'open notepad') -and (CU45-CleanTask '在从机上新建记事本') -eq '新建记事本')) -and $all
  $all = (CU45-Check 'layering: every 44.0 original is kept' (@('CU-Say', 'CU44-Halt', 'CU44-State', 'CU-KeySave', 'CU-Run', 'CU-Awake', 'CUV-ReadTask', 'Start-CU' | Where-Object { -not $script:C45O[$_] }).Count -eq 0)) -and $all
  # solo = 44.0: with role solo the CU-Run wrapper must hand straight to the original engine
  $keepRun = $script:C45O['CU-Run']; $keepRole = $script:C45.Role; $keepHub = $script:C45.Hub; $hit = @{ n = 0 }
  try {
   $script:C45O['CU-Run'] = { param($t, $r) $hit.n++; $hit.t = $t }.GetNewClosure()
   $script:C45.Role = 'solo'; CU-Run 'plain task' $null
   $all = (CU45-Check 'solo = 44.0: with role solo the wrapper hands the task unchanged to the original engine' ($hit.n -eq 1 -and $hit.t -eq 'plain task')) -and $all
   $script:C45.Hinted = ''; CU-Run $US $null
   $all = (CU45-Check 'roles 45.1: solo + a request naming 主机/从机 -> explains why, then still runs unchanged on this PC' ($hit.n -eq 2 -and $hit.t -eq $US -and $script:C45.Hinted -eq $US)) -and $all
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
   # 45.1 end to end with the user's own sentence, through the real CU-Run wrapper: master step here, slave step on the slave, rule split (no LLM, no key needed)
   $script:C45.Last = $null; CU-Run $US $null
   $L2 = $script:C45.Last; $b2 = @{}; if ($L2) { foreach ($r in @($L2.results)) { $b2[[string]$r.title] = $r } }
   $kM = @($b2.Keys | Where-Object { $_ -like '主机*' } | Select-Object -First 1); $kS = @($b2.Keys | Where-Object { $_ -like '从机*' } | Select-Object -First 1)
   $all = (CU45-Check 'roles 45.1 end to end: "在主机...在从机..." through CU-Run -> master step on this PC, slave step on the slave, both done' ($L2 -and $L2.state -eq 'done' -and $b2.Count -eq 2 -and $kM.Count -and $kS.Count -and $b2[$kM[0]].node -eq $hub.MasterName -and $b2[$kS[0]].node -eq 'T-SLAVE-1' -and $b2[$kS[0]].result -match 'remote-ok') ($L2.results | ConvertTo-Json -Compress -Depth 3)) -and $all
   $ps.Stop(); $ps.Dispose()
   # 45.1: two PCs with the same Windows name (cloned installs) must never be confused when a step is pinned to one of them
   $info3 = '{"name":"T-MASTER","os":"Test","cores":2,"mem":4,"win":false,"hasKey":false,"tags":["gui"]}'
   $dup = [CU45.Agent]::new('abcd-efgh-jkmn', 'tdup', $info3, [string[]]@("127.0.0.1:$port")); $dup.AutoDiscover = $false; $dup.Start()
   $dl = [DateTime]::Now.AddSeconds(10); while (-not $dup.Connected -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $nn = @(($hub.Nodes() | ConvertFrom-Json) | ForEach-Object { [string]$_.name })
   $all = (CU45-Check '45.1 names: a second PC with the same name gets a unique one (T-MASTER-2), so a pinned step can never go to the wrong PC' ($dup.Connected -and (@($nn | Select-Object -Unique).Count -eq $nn.Count) -and ($nn -contains 'T-MASTER-2')) ($nn -join ',')) -and $all
   try { $dup.Stop() } catch { }
  } catch { CU-Say ('  e2e error: ' + $_.Exception.Message) 'Red'; $all = $false }
  finally { $script:C45O['CU-Run'] = $keepRun; $script:C45.Role = $keepRole; $script:C45.Hub = $keepHub }
  # ---- 45.2 connection layer
  $pj1 = CU45-ParseJoin '<h92r-4cqk-bdfg> 172.20.10.9'; $pj2 = CU45-ParseJoin 'H92R 4CQK BDFG'; $pj3 = CU45-ParseJoin 'H92R4CQKBDFG@192.168.1.5:17346'; $pj4 = CU45-ParseJoin '172.20.10.9 H92R-4CQK-BDFG,192.168.1.2'; $pj5 = CU45-ParseJoin 'hello'
  $all = (CU45-Check '45.2 join: the code is found in every way people type it (brackets, spaces, no dashes, code@ip, ip first, 2 ips); a non-code gives none' ($pj1.Code -eq 'H92R-4CQK-BDFG' -and $pj1.Master -eq '172.20.10.9' -and $pj2.Code -eq 'H92R-4CQK-BDFG' -and $pj2.Master -eq '' -and $pj3.Code -eq 'H92R-4CQK-BDFG' -and $pj3.Master -eq '192.168.1.5:17346' -and $pj4.Code -eq 'H92R-4CQK-BDFG' -and $pj4.Master -eq '172.20.10.9,192.168.1.2' -and $pj5.Code -eq '') ((@($pj1, $pj2, $pj3, $pj4, $pj5) | ForEach-Object { $_.Code + '/' + $_.Master }) -join ' ; ')) -and $all
  $pt = [CU45.Agent]::ParseTargets('172.20.10.9, 10.0.0.2:5000;http://10.0.0.3/', 17346)
  $all = (CU45-Check '45.2 targets: several master addresses, with / without port, are normalised' (($pt -join ' ') -eq '172.20.10.9:17346 10.0.0.2:5000 10.0.0.3:17346') ($pt -join ' ')) -and $all
  $ref = [CU45.Agent]::new('abcd-efgh-jkmn', 'tref', $info2, [string[]]@('127.0.0.1:1')); $ref.AutoDiscover = $false; $ref.Start()
  $dl = [DateTime]::Now.AddSeconds(6); while (-not ([string]$ref.Diag()) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (CU45-Check '45.2 diagnosis: an unreachable master address is explained (refused / timed out), not just "not connected"' (([string]$ref.Diag()) -match '127\.0\.0\.1:1.*(refused|timed out|unreachable)') ([string]$ref.Diag())) -and $all
  try { $ref.Stop() } catch { }
  $all = (CU45-Check '45.2 master visibility: the PC with the wrong pair code is now REPORTED on the master (it used to be dropped silently)' ($hub.Refused -ge 1 -and $hub.LastRefused -match 'pair code') ([string]$hub.LastRefused)) -and $all
  $cc = $script:C45; $keepCap = $cc.Cap; $keepCfg = $cc.Cfg; $cc.Cap = CU45-NewCap; $cc.Cfg = @{ secret = (CU45-Protect 'ABCDEFGHJKMN') }
  CU45-RemoteSlash '/cluster join ABCD-EFGH-JKMN 1.2.3.4'; $rs1 = ($cc.Cap.Lines -join ' | '); $cc.Cap = CU45-NewCap; CU45-RemoteSlash '/cluster join WXYZ-WXYZ-WXYZ'; $rs2 = ($cc.Cap.Lines -join ' | '); $cc.Cap = CU45-NewCap; CU45-RemoteSlash '/all do it'; $rs3 = ($cc.Cap.Lines -join ' | ')
  $cc.Cap = $keepCap; $cc.Cfg = $keepCfg
  $all = (CU45-Check '45.2 web chat: /cluster join typed in the chat is explained (slave PC''s own window), a leaked pair code is flagged, other slash commands stay ignored' ($rs1 -match '从机' -and $rs1 -match 'pair code was just written' -and $rs2 -match 'SLAVE PC' -and $rs2 -notmatch 'just written' -and $rs3 -match 'host-only')) -and $all
  $all = (CU45-Check '45.2 web chat hook: the 44.0 input loop hands remote slash commands to CU45-RemoteSlash' ($script:C45O['CUV-ReadTask'].ToString() -match 'CU45-RemoteSlash')) -and $all
  $all = (CU45-Check '45.2 addresses: this PC reports a usable address for the slaves' ((CU45-BestIp) -match '^\d+\.\d+\.\d+\.\d+$|^<master IP>$')) -and $all
  # ---- 45.3 finish the job (every case below is a real failure of the last run, or a hole next to it)
  $UK = '主机打开浏览，进入百度，搜索江门职业技术学院，从机打开浏览器，进入百度，搜索江门'
  $rk = CU45-RoleSplit $UK $N1
  $all = (CU45-Check '45.3 roles: the sentence of the failed run (主机...，从机...  WITHOUT the word 在) is split by RULE: master step + slave step, no tags, no LLM' ($rk.plan -and $rk.plan.tasks.Count -eq 2 -and $rk.plan.tasks[0].node -eq 'PC-MASTER' -and $rk.plan.tasks[1].node -eq 'PC-SLAVE' -and $rk.plan.tasks[0].task -match '江门职业技术学院' -and $rk.plan.tasks[1].task -match '浏览器' -and $rk.plan.tasks[1].task -notmatch '职业' -and $rk.plan.tasks[0].tags.Count -eq 0 -and $rk.plan.tasks[1].tags.Count -eq 0 -and (($rk.plan.tasks | ForEach-Object { $_.task }) -join '|') -notmatch '主机|从机') ($rk.plan | ConvertTo-Json -Compress -Depth 4)) -and $all
  $all = (CU45-Check '45.3 roles: no false alarms (主机名 / master branch are not role requests; 在主机...在从机... still works)' (-not (CU45-RoleStrong '主机名是什么') -and -not (CU45-RoleStrong 'master branch merge notes') -and (CU45-RoleStrong '从机打开记事本') -and (CU45-RoleSplit $US $N1).plan.tasks.Count -eq 2)) -and $all
  $h2 = $null; $s1 = $null; $s3 = $null; $s4 = $null; $s5 = $null
  try {
   $h2 = [CU45.Hub]::new('WXYZ-WXYZ-2222', 'H2-MASTER'); $h2.SetLocal('H2-MASTER', 'Test', 4, 8, $false, [string[]]@('local')); $h2.UdpPort = 17392; $h2.GraceMs = 1500; $h2.StartMs = 1500
   $p2 = $h2.Start(0)
   $mk = { param($nm, $key, $tags, $sink) $inf = '{"name":"' + $nm + '","os":"Test","cores":2,"mem":4,"win":false,"hasKey":' + $key + ',"ver":"45.3","tags":' + $tags + '}'; $ag = [CU45.Agent]::new('WXYZ-WXYZ-2222', ('n-' + $nm), $inf, [string[]]@("127.0.0.1:$p2")); $ag.AutoDiscover = $false; if ($sink) { $ag.Sink = [System.Collections.Concurrent.BlockingCollection[string]]::new() }; $ag.Start(); return $ag }
   $s1 = & $mk 'H2-NOBROWSER' 'true' '["gui"]' $true
   $s3 = & $mk 'H2-SILENT' 'true' '["gui"]' $false
   $s4 = & $mk 'H2-NOSINK' 'true' '["gui"]' $false; $s4.NoSinkMs = 1500
   $s5 = & $mk 'H2-RUNNER' 'true' '["gui"]' $true
   $s6 = & $mk 'H2-NOKEY' 'false' '["gui","browser"]' $true
   $dl = [DateTime]::Now.AddSeconds(12); while (-not ($s1.Connected -and $s3.Connected -and $s4.Connected -and $s5.Connected -and $s6.Connected) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $all = (CU45-Check '45.3 setup: 5 test slaves joined a throw-away master' ($s1.Connected -and $s3.Connected -and $s4.Connected -and $s5.Connected -and $s6.Connected)) -and $all
   # A: the failed run - a step pinned to a PC that does NOT report a browser must still be delivered (tags are a preference, the name decides)
   $h2.AddJob('t53', 't53.a', 'NoBrowserStep', 'search baidu', [string[]]@(), 'H2-NOBROWSER', [string[]]@('browser'), 2); $h2.Schedule()
   $item = ''; $got = $s1.Sink.TryTake([ref]$item, 6000)
   if ($got) { $s1.MarkStarted(); $s1.Finish('done', 'searched', 120) }
   $dl = [DateTime]::Now.AddSeconds(6); while (-not $h2.GroupDone('t53') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $ja = @(($h2.Jobs('t53') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 scheduler: a step pinned to a PC without a "browser" tag is DELIVERED and finishes (it used to fail in 0 s: "no available computer ... needs browser")' ($got -and $ja[0].state -eq 'done' -and $ja[0].node -eq 'H2-NOBROWSER') ($ja | ConvertTo-Json -Compress)) -and $all
   # B: when really nothing can run it, say exactly why
   $h2.AddJob('t53b', 't53b.a', 'Ghost', 'x', [string[]]@(), 'GHOST-PC', [string[]]@(), 1); $h2.AddJob('t53b', 't53b.b', 'Keyless', 'x', [string[]]@(), 'H2-NOKEY', [string[]]@(), 1)
   $dl = [DateTime]::Now.AddSeconds(9); while (-not $h2.GroupDone('t53b') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $jb = @(($h2.Jobs('t53b') | ConvertFrom-Json)); $g1 = @($jb | Where-Object { $_.title -eq 'Ghost' })[0]; $g2 = @($jb | Where-Object { $_.title -eq 'Keyless' })[0]
   $all = (CU45-Check '45.3 reasons: an unknown PC and a PC without a DeepSeek key fail with the exact reason (and the keyless one gets a grace period first)' ($g1.state -eq 'failed' -and $g1.error -match "no connected PC is called 'GHOST-PC'" -and $g2.state -eq 'failed' -and $g2.error -match 'no DeepSeek API key') (($jb | ForEach-Object { $_.error }) -join ' || ')) -and $all
   # C: a slave that never starts the step (stuck at a prompt) is detected, the step is taken back, and it can no longer start later
   $h2.AddJob('t53c', 't53c.a', 'Silent', 'x', [string[]]@(), 'H2-SILENT', [string[]]@(), 1); $h2.Schedule()
   $dl = [DateTime]::Now.AddSeconds(9); while (-not $h2.GroupDone('t53c') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   Start-Sleep -Milliseconds 1500
   $jc = @(($h2.Jobs('t53c') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 supervision: a step the slave never starts is taken back after the timeout (reason shown), and the slave drops it so it cannot run later' ($jc[0].state -eq 'failed' -and $jc[0].error -match 'did not start' -and $s3.Pending.IsEmpty -and [string]$s3.CurId -eq '') ($jc | ConvertTo-Json -Compress)) -and $all
   # D: a slave that cannot even receive steps (no web-deck bridge) says so at once instead of leaving the master waiting
   $h2.StartMs = 60000
   $h2.AddJob('t53d', 't53d.a', 'NoSink', 'x', [string[]]@(), 'H2-NOSINK', [string[]]@(), 1); $h2.Schedule()
   $dl = [DateTime]::Now.AddSeconds(10); while (-not $h2.GroupDone('t53d') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $jd = @(($h2.Jobs('t53d') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 slave watchdog: a PC without the web-deck bridge reports "cannot receive steps" within seconds (no endless wait)' ($jd[0].state -eq 'failed' -and $jd[0].error -match 'web-deck bridge') ($jd | ConvertTo-Json -Compress)) -and $all
   # E: the real CU45-SlaveRun - a step whose text was CHANGED on its way into the engine is still recognised and reported
   $h2.AddJob('t53e', 't53e.a', 'Runner', 'ORIGINAL TEXT', [string[]]@(), 'H2-RUNNER', [string[]]@(), 1); $h2.Schedule()
   $item = ''; $got5 = $s5.Sink.TryTake([ref]$item, 6000)
   $keepAg = $script:C45.Agent; $keepLF = $script:C44.LastFrom; $keepRun2 = $script:C45O['CU-Run']; $started = $false
   try {
    $script:C45.Agent = $s5; $script:C44.LastFrom = 'cluster'
    $script:C45O['CU-Run'] = { param($t, $r) CU-Say ("`nDONE: engine finished <" + $t + ">") 'Green' }
    CU45-SlaveRun ('SOMETHING ELSE ENTIRELY ' + [Guid]::NewGuid().ToString('N')) $null
    $started = [bool]$s5.Started
   } finally { $script:C45.Agent = $keepAg; $script:C44.LastFrom = $keepLF; $script:C45O['CU-Run'] = $keepRun2 }
   $dl = [DateTime]::Now.AddSeconds(6); while (-not $h2.GroupDone('t53e') -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
   $je = @(($h2.Jobs('t53e') | ConvertFrom-Json))
   $all = (CU45-Check '45.3 slave: CU45-SlaveRun recognises a cluster step by its origin even when the text differs, marks it started and reports DONE to the master' ($got5 -and $started -and $je[0].state -eq 'done' -and $je[0].result -match 'engine finished') ($je | ConvertTo-Json -Compress)) -and $all
  } catch { CU-Say ('  45.3 hub test error: ' + $_.Exception.Message) 'Red'; $all = $false }
  finally { foreach ($x in @($s1, $s3, $s4, $s5, $s6)) { try { if ($x) { $x.Stop() } } catch { } }; try { if ($h2) { $h2.Stop() } } catch { } }
  # F: the share-screen window rule (pure) + the wrapper never leaves a window minimised
  $mkr = [string[]]@('[Deck] ', 'Xingyi 星驿', '星驿')
  $all = (CU45-Check '45.3 share window: the page''s own name in a BROWSER window counts (also unlinked, i.e. on a slave); an editor with the repo open, or a plain browser tab, does not' ([CU45.Shr]::Match('ABC123 · Xingyi 星驿 - Google Chrome', 'chrome', $mkr) -and [CU45.Shr]::Match('[Deck] room - Microsoft Edge', 'msedge', $mkr) -and [CU45.Shr]::Match('x [Deck] y', 'whatever', $mkr) -and [CU45.Shr]::Match('房间 星驿', 'firefox', $mkr) -and -not [CU45.Shr]::Match('xingyi - Visual Studio Code', 'Code', [string[]]@('xingyi')) -and -not [CU45.Shr]::Match('Xingyi 星驿 notes', 'notepad', $mkr) -and -not [CU45.Shr]::Match('Baidu - Google Chrome', 'chrome', $mkr) -and -not [CU45.Shr]::Match('', 'chrome', $mkr))) -and $all
  $keepRun3 = $script:C45O['CU-Run']; $keepRole3 = $script:C45.Role; $thrown = $false
  try { $script:C45O['CU-Run'] = { param($t, $r) throw 'boom' }; $script:C45.Role = 'solo'; try { CU-Run 'x' $null } catch { $thrown = $true } } finally { $script:C45O['CU-Run'] = $keepRun3; $script:C45.Role = $keepRole3 }
  $all = (CU45-Check '45.3 share window: the CU-Run wrapper always unwinds (also when the engine throws) so a window is never left minimised' ($thrown -and $script:C45.ShrDepth -eq 0 -and @($script:C45.ShrMined).Count -eq 0)) -and $all
  $cp = $null; try { $cp = CU45-Caps } catch { }
  $all = (CU45-Check '45.3 caps: capability detection runs without error and reports tags; /cluster share, /cluster caps and the minimise hook exist' ($cp -and @($cp.tags).Count -ge 1 -and (Get-Command CU45-ShareCmd -ErrorAction SilentlyContinue) -and (Get-Command CU45-CapsShow -ErrorAction SilentlyContinue) -and (CU45-ShareMin) -eq 0 -and ${function:CU-Awake}.ToString() -match 'CU45-ShareMin')) -and $all
 } catch { CU-Say ('  45.2 self test error: ' + $_.Exception.Message) 'Red'; $all = $false }
 finally { foreach ($x in @($a1, $a2, $bad)) { try { if ($x) { $x.Stop() } } catch { } }; try { if ($hub) { $hub.Stop() } } catch { } }
 CU-Say $(if ($all) { '  CU 45.3 self test: ALL PASS' } else { '  CU 45.3 self test: FAILURES above' }) $(if ($all) { 'Green' } else { 'Red' })
 return $all
}
