
# ====================================================================================================================
# CU 57.0 layer - PAGE LOCK: THE SAME PAGE ON EVERY PC (deeper, not bigger).  CU57=off = the exact 56.4 (this whole block is skipped).
#   Why two PCs showed two different pages (read from the code, then reproduced - not guessed):
#     The bridge (127.0.0.1:17341) serves ONE page from memory. 44.0 / 56.0 fetch it from GitHub Pages at start-up (20 s, 2 tries) and, when that
#     fails - github.io is slow or blocked on that network - fall back to  <DataDir>\web\index.html : a copy saved days or weeks ago.  The old
#     copy was accepted as long as it contained "xingyi-cu-bridge" (true for every build since 44), so a PC with a broken connection showed the OLD
#     lobby (no 从机 / 主机 cards, "Same-browser tabs" toggle) while the other PC showed the new one.  Same for an old CU44_WEB_FILE.
#     The browser cache is NOT the cause: the bridge answers every page request with Cache-Control: no-store.
#   What this layer does (all fail-open; nothing of 56.x is removed or edited - it only replaces the page SOURCE that 56.0 already calls):
#     1. BUILT-IN PAGE  the exact page of this CU release (build 57, with the role cards) is inside this script, brotli packed, length + SHA-256 checked.
#                       Default = serve it. Offline, blocked github.io, old cache, wrong folder: the result is the same bytes on every PC.
#     2. NEVER OLDER    a page is accepted only when it has the agent marker AND the role-card marker AND build >= the built-in build.  An old cache /
#                       old CU44_WEB_FILE / old mirror is refused (and said so in plain words), then replaced by the good page on disk.
#     3. NEWER IS OK    when you publish build 58+ to GitHub, PCs that can reach a mirror (github.io, jsDelivr x3, raw.githubusercontent) in 5 s take it;
#                       PCs that cannot keep build 57 - both still show the 从机 / 主机 cards.  Same build = built-in bytes, so two PCs never differ.
#     4. /deck lock     what is served, why, and the fingerprint (same on both PCs).     /deck free   stops an OLD CU window that holds port 17341.
#     5. /test57        self test (no network, no window).
#   Env: CU57=off | CU57_ONLINE=off (never download) | CU57_BUDGET=5 (1..20 s) | CU57_MIRRORS=<urls, comma separated> | CU57_FILE=force (trust CU44_WEB_FILE)
# ====================================================================================================================
if ($env:CU57 -ne 'off') {
try {

$script:C57 = @{ Ver = '57.0'; Build = __C57_BUILD__; Len = __C57_LEN__; B64Len = __C57_B64LEN__; Sha = '__C57_SHA__'; Page = $null; Source = ''; Why = ''; Picked = ''; PickedSha = ''; PickedBuild = 0; Seam = ''; Old = $null; FetchFn = $null; Budget = 5 }
try { if ($env:CU57_BUDGET -match '^\d{1,2}$' -and [int]$env:CU57_BUDGET -ge 1 -and [int]$env:CU57_BUDGET -le 20) { $script:C57.Budget = [int]$env:CU57_BUDGET } } catch { }
$script:C57O = @{}
foreach ($n57 in 'CU44-Cmd', 'CU56-Diag', 'CUV-ReadTask') { $script:C57O[$n57] = (Get-Item -LiteralPath ('function:' + $n57)).ScriptBlock }

$script:C57B64 = @"
__C57_B64__
"@

# the meta tags at the top of a page: agent bridge, role cards, build number
function CU57-Meta([byte[]]$b) {
 $r = @{ Bridge = $false; Roles = $false; Build = 0 }
 try {
  if (-not $b -or $b.Length -lt 40) { return $r }
  $t = [Text.Encoding]::UTF8.GetString($b, 0, [Math]::Min($b.Length, 16000))
  $r.Bridge = $t.Contains('xingyi-cu-bridge')
  $r.Roles = [regex]::IsMatch($t, 'name=["'']?xingyi-roles["'']?\s+content=["'']?1')
  $m = [regex]::Match($t, 'name=["'']?xingyi-build["'']?\s+content=["'']?(\d{1,6})')
  if ($m.Success) { $r.Build = [int]$m.Groups[1].Value }
 } catch { }
 return $r
}
# a page is good when it can run the agent link, shows the 从机 / 主机 cards and is not older than $min
function CU57-Good([byte[]]$b, [int]$min) {
 $m = CU57-Meta $b
 return [bool]($m.Bridge -and $m.Roles -and $m.Build -ge $min)
}
function CU57-Hash([byte[]]$b) { return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($b)).ToLowerInvariant() }

# the page packed into this script (null = damaged -> the 56.x behaviour stays)
function CU57-Embedded {
 $z = $script:C57
 if ($z.Page) { return , ([byte[]]$z.Page) }
 try {
  $clean = ([string]$script:C57B64) -replace '\s', ''
  if ($clean.Length -ne $z.B64Len) { return $null }
  $ms = [IO.MemoryStream]::new([Convert]::FromBase64String($clean))
  $br = [IO.Compression.BrotliStream]::new($ms, [IO.Compression.CompressionMode]::Decompress)
  $o = [IO.MemoryStream]::new(); $br.CopyTo($o); $br.Dispose()
  $b = $o.ToArray()
  if ($b.Length -ne $z.Len) { return $null }
  if ((CU57-Hash $b) -ne $z.Sha) { return $null }
  if (-not (CU57-Good $b $z.Build)) { return $null }
  $z.Page = $b
  return , $b
 } catch { return $null }
}

function CU57-Urls {
 $c = $script:C44; $u = [Collections.Generic.List[string]]::new()
 try { if ($c.Cloud) { $u.Add([string]$c.Cloud) } } catch { }
 try {
  if (([string]$c.Cloud).TrimEnd('/') -eq 'https://bizuming1-ui.github.io/xingyi') {
   foreach ($m in 'https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/web/index.html', 'https://fastly.jsdelivr.net/gh/bizuming1-ui/xingyi@main/web/index.html', 'https://gcore.jsdelivr.net/gh/bizuming1-ui/xingyi@main/web/index.html', 'https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/web/index.html') { $u.Add($m) }
  }
 } catch { }
 foreach ($m in @(([string]$env:CU57_MIRRORS) -split ',')) { $m = $m.Trim(); if ($m -match '^https?://') { $u.Add($m) } }
 return $u.ToArray()
}

# all mirrors at the same time, the first page that is NEWER than the built-in one wins, hard stop after $sec seconds
function CU57-Fetch([string[]]$urls, [int]$sec) {
 $z = $script:C57; $h = $null
 try {
  $h = [Net.Http.HttpClient]::new(); $h.Timeout = [TimeSpan]::FromSeconds($sec)
  $stamp = [string][DateTime]::UtcNow.Ticks
  $pend = [Collections.Generic.List[object]]::new()
  foreach ($u in $urls) { try { $pend.Add($h.GetByteArrayAsync($u + $(if ($u.Contains('?')) { '&' } else { '?' }) + 'cu=' + $stamp)) } catch { } }
  $end = [DateTime]::UtcNow.AddSeconds($sec)
  while ($pend.Count -gt 0) {
   $ms = [int][Math]::Ceiling(($end - [DateTime]::UtcNow).TotalMilliseconds)
   if ($ms -le 0) { break }
   $arr = [Threading.Tasks.Task[]]@($pend.ToArray())
   $i = [Threading.Tasks.Task]::WaitAny($arr, $ms)
   if ($i -lt 0) { break }
   $t = $pend[$i]; $pend.RemoveAt($i)
   if ($t.Status -eq [Threading.Tasks.TaskStatus]::RanToCompletion) {
    $b = [byte[]]$t.Result
    $m = CU57-Meta $b
    if ($m.Bridge -and $m.Roles -and $m.Build -gt $z.Build) { return , $b }
   }
  }
 } catch { }
 finally { if ($h) { try { $h.Dispose() } catch { } } }
 return $null
}
function CU57-Online {
 $z = $script:C57
 if ($env:CU57_ONLINE -eq 'off' -or $env:CU44_WEB_FILE) { return $null }
 $urls = @(CU57-Urls)
 if (-not $urls.Count) { return $null }
 if ($z.FetchFn) { return (& $z.FetchFn $urls $z.Budget) }
 return (CU57-Fetch $urls $z.Budget)
}

# keep <DataDir>\web\index.html equal to the page that is served, so an older CU (or CU57=off) on this PC never finds an old copy any more
function CU57-Cache([byte[]]$b) {
 try {
  $file = Join-Path (Join-Path $script:DataDir 'web') 'index.html'
  if (Test-Path -LiteralPath $file) {
   $old = [IO.File]::ReadAllBytes($file)
   if ($old.Length -eq $b.Length -and (CU57-Hash $old) -eq (CU57-Hash $b)) { return }
  }
  [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
  $tmp = $file + '.new'; [IO.File]::WriteAllBytes($tmp, $b); Move-Item -LiteralPath $tmp -Destination $file -Force
 } catch { }
}

# the page source 56.0 asks for (replaces the "download, else old cache" function of 44.0; that one stays as the fallback when the built-in page is damaged)
function CU57-Page {
 $c = $script:C44; $z = $script:C57
 $emb = CU57-Embedded
 if ($null -eq $emb) { $z.Source = 'old'; $z.Why = 'the built-in page is damaged - 56.x behaviour'; return (& $z.Old) }
 $emb = [byte[]]$emb
 $pick = $emb; $src = 'built-in'; $why = ''
 $f = [string]$env:CU44_WEB_FILE
 if ($f -and (Test-Path -LiteralPath $f -PathType Leaf)) {
  $fb = $null; try { $fb = [IO.File]::ReadAllBytes($f) } catch { }
  if ($null -ne $fb -and ((CU57-Good $fb $z.Build) -or ($env:CU57_FILE -eq 'force' -and $fb.Length -gt 0))) { $pick = $fb; $src = 'file' }
  else {
   $why = 'CU44_WEB_FILE (' + $f + ') is an OLD page (build ' + (CU57-Meta $fb).Build + ', no role cards) and was NOT used'
   try { CU-Say ('  ! web deck: ' + $why + ' - the built-in page build ' + $z.Build + ' is used instead.') 'Yellow' } catch { }
  }
 }
 else {
  $ob = CU57-Online
  if ($null -ne $ob) { $pick = [byte[]]$ob; $src = 'online'; $z.Why = '' }
 }
 CU57-Cache $pick
 $m = CU57-Meta $pick
 $z.Source = $src; $z.Why = $why; $z.Picked = $src; $z.PickedSha = (CU57-Hash $pick).Substring(0, 8); $z.PickedBuild = $m.Build
 $c.PageNote = $(if ($src -eq 'file') { 'local file' } else { 'fresh ' + $(if ($src -eq 'online') { 'newer page from the internet' } else { 'built-in page (page lock 57)' }) })
 return , $pick
}

# install the seam: 56.0 calls  $script:C56O['CU44-Page']  (its retry / honesty / fingerprint stay as they are)
if (-not ($script:C56O -and $script:C56O.ContainsKey('CU44-Page'))) { throw 'the 56.0 layer is off (CU56=off): nothing to lock' }
$script:C57.Old = $script:C56O['CU44-Page']
$script:C56O['CU44-Page'] = { CU57-Page }
$script:C57.Seam = '56.0'

function CU57-Lock {
 $z = $script:C57; $c = $script:C44
 $emb = CU57-Embedded
 CU-Say '  CU 57.0 page lock   (the fingerprint must be the same on both PCs)' 'Cyan'
 CU-Say ('  built-in : ' + $(if ($emb) { 'ok | build ' + $z.Build + ' | ' + [Math]::Round($z.Len / 1MB, 2) + ' MB | sha ' + $z.Sha.Substring(0, 8) } else { 'DAMAGED (56.x behaviour)' })) $(if ($emb) { 'Green' } else { 'Red' })
 CU-Say ('  serving  : ' + $(if ($z.Picked) { $z.Picked + ' | build ' + $z.PickedBuild + ' | sha ' + $z.PickedSha } else { 'not loaded yet' }) + '     rule: marker + role cards + build >= ' + $z.Build) 'Gray'
 if ($z.Why) { CU-Say ('  note     : ' + $z.Why) 'Yellow' }
 CU-Say ('  online   : ' + $(if ($env:CU57_ONLINE -eq 'off' -or $env:CU44_WEB_FILE) { 'off' } else { 'only a NEWER build is taken (' + $z.Budget + ' s, ' + @(CU57-Urls).Count + ' mirrors)' }) + '     seam: ' + $z.Seam) 'Gray'
 CU-Say '  /deck lock  /deck free  /deck refresh  /deck diag  /test57     env: CU57=off CU57_ONLINE=off CU57_BUDGET CU57_MIRRORS CU57_FILE=force' 'DarkGray'
}

# an OLD CU window that still holds port 17341 keeps serving its old page there; find it and, on request, stop exactly that CU window
function CU57-Free {
 if (-not $script:Win) { CU-Say '  deck free: only on Windows' 'Yellow'; return }
 $pref = 17341; if ($env:CU44_PORT -match '^\d{2,5}$') { $pref = [int]$env:CU44_PORT }
 try {
  $cn = @(Get-NetTCPConnection -LocalPort $pref -State Listen -ErrorAction Stop)[0]
  if (-not $cn) { CU-Say ('  deck free: nothing listens on port ' + $pref) 'Green'; return }
  if ([int]$cn.OwningProcess -eq $PID) { CU-Say ('  deck free: port ' + $pref + ' is held by THIS window - nothing to do') 'Green'; return }
  $pr = Get-Process -Id $cn.OwningProcess -ErrorAction Stop
  $cmd = ''; try { $cmd = [string](Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId=' + $pr.Id) -ErrorAction Stop).CommandLine } catch { }
  if ($pr.ProcessName -match '^(pwsh|powershell)$' -and $cmd -match '(?i)cu45|cu\.ps1|cu5\d|computer') {
   Stop-Process -Id $pr.Id -Force -ErrorAction Stop
   CU-Say ('  deck free: stopped the OLD CU window (pid ' + $pr.Id + ') that held port ' + $pref + '. Close this window and start CU again: it will use port ' + $pref + ' and the new page.') 'Green'
  }
  else { CU-Say ('  deck free: port ' + $pref + ' is held by ' + $pr.ProcessName + ' (pid ' + $pr.Id + '), which is not a CU window - not touched. Close it yourself or set CU44_PORT.') 'Yellow' }
 } catch { CU-Say ('  deck free: could not look at port ' + $pref + ' (' + $_.Exception.Message + ')') 'Yellow' }
}

function CU44-Cmd([string]$line) {
 $p = $line.Trim() -split '\s+'
 if ($p[0].ToLowerInvariant() -eq '/deck' -and $p.Count -gt 1) {
  $sub = $p[1].ToLowerInvariant()
  if ($sub -eq 'lock') { CU57-Lock; return }
  if ($sub -eq 'free') { CU57-Free; return }
 }
 & $script:C57O['CU44-Cmd'] $line
}
function CU56-Diag {
 & $script:C57O['CU56-Diag']
 try { $z = $script:C57; if ($z.Picked) { CU-Say ('  lock   : page lock 57 | serving ' + $z.Picked + ' | build ' + $z.PickedBuild + ' | sha ' + $z.PickedSha + $(if ($z.Why) { ' | ' + $z.Why } else { '' })) 'Gray' } } catch { }
}
function CUV-ReadTask {
 while ($true) {
  $line = & $script:C57O['CUV-ReadTask']
  if ($null -ne $line -and ([string]$line) -match '^\s*/test57\s*$') { try { [void](CU57-SelfTest) } catch { CU-Say ('  test57: ' + $_.Exception.Message) 'Red' }; continue }
  return $line
 }
}

function CU57-SelfTest {
 CU-Say '  CU 57.0 self test (no network, no window)' 'Cyan'
 $all = $true; $z = $script:C57; $c = $script:C44
 $ok = { param([string]$n, $v, [string]$d) return (CU44-Check $n ([bool]$v) $d) }
 $saveDir = $script:DataDir; $saveFile = $env:CU44_WEB_FILE; $saveOn = $env:CU57_ONLINE; $saveFetch = $z.FetchFn; $saveNote = $c.PageNote; $saveForce = $env:CU57_FILE
 $tmp = Join-Path ([IO.Path]::GetTempPath()) ('cu57-test-' + [Guid]::NewGuid().ToString('N'))
 try {
  [void][IO.Directory]::CreateDirectory($tmp)
  $script:DataDir = $tmp; Remove-Item -LiteralPath 'Env:CU44_WEB_FILE' -ErrorAction SilentlyContinue; Remove-Item -LiteralPath 'Env:CU57_FILE' -ErrorAction SilentlyContinue; $env:CU57_ONLINE = 'off'
  $mk = { param([int]$b, [bool]$roles, [string]$x) [Text.Encoding]::UTF8.GetBytes('<html><head><meta name="xingyi-cu-bridge" content="44" /><meta name="xingyi-build" content="' + $b + '" />' + $(if ($roles) { '<meta name="xingyi-roles" content="1" />' } else { '' }) + '</head><body>' + $x + '</body></html>') }
  $emb = CU57-Embedded
  $all = (& $ok '57 built-in page: unpacks, length + SHA-256 match, has agent marker + role cards + build' ($null -ne $emb -and (CU57-Good ([byte[]]$emb) $z.Build) -and (CU57-Meta ([byte[]]$emb)).Build -eq $z.Build) '') -and $all
  $all = (& $ok '57 build 44..56 style pages (no role cards) are NOT good; a page without the agent marker is NOT good; build 57 / 58 with cards are good' ((-not (CU57-Good (& $mk 56 $false 'old') 57)) -and (-not (CU57-Good (& $mk 99 $false 'x') 57)) -and (-not (CU57-Good ([Text.Encoding]::UTF8.GetBytes('<html><meta name="xingyi-roles" content="1"><meta name="xingyi-build" content="99"></html>')) 57)) -and (CU57-Good (& $mk 57 $true 'n') 57) -and (CU57-Good (& $mk 58 $true 'n') 57)) '') -and $all
  # 1. default: the built-in page, whatever is in the old cache
  $cf = Join-Path (Join-Path $tmp 'web') 'index.html'; [void][IO.Directory]::CreateDirectory((Split-Path -Parent $cf)); [IO.File]::WriteAllBytes($cf, [byte[]](& $mk 50 $false 'OLD CACHED LOBBY'))
  $r = [byte[]](CU57-Page)
  $all = (& $ok '57 an old cached copy in <DataDir>\web is never served: the built-in page is (same sha on every PC)' ((CU57-Hash $r) -eq $z.Sha -and ([string]$c.PageNote).StartsWith('fresh built-in')) ([string]$c.PageNote)) -and $all
  $all = (& $ok '57 ...and the old cache file is replaced by the good page, so an older CU on this PC cannot show the old lobby either' ((CU57-Hash ([IO.File]::ReadAllBytes($cf))) -eq $z.Sha) '') -and $all
  # 2. CU44_WEB_FILE
  $old = Join-Path $tmp 'old.html'; [IO.File]::WriteAllBytes($old, [byte[]](& $mk 55 $false 'OLD FILE')); $env:CU44_WEB_FILE = $old
  $r = [byte[]](CU57-Page)
  $all = (& $ok '57 an OLD CU44_WEB_FILE is refused (warning printed) and the built-in page is served' ((CU57-Hash $r) -eq $z.Sha -and $z.Why -like '*OLD page*') $z.Why) -and $all
  $new = Join-Path $tmp 'new.html'; [IO.File]::WriteAllBytes($new, [byte[]](& $mk 90 $true 'NEWER FILE')); $env:CU44_WEB_FILE = $new
  $r = [byte[]](CU57-Page)
  $all = (& $ok '57 a good CU44_WEB_FILE (cards, build >= 57) is used, source = local file' ([Text.Encoding]::UTF8.GetString($r).Contains('NEWER FILE') -and $c.PageNote -eq 'local file') ([string]$c.PageNote)) -and $all
  Remove-Item -LiteralPath 'Env:CU44_WEB_FILE' -ErrorAction SilentlyContinue
  # 3. online (stubbed): only NEWER builds are taken
  $env:CU57_ONLINE = 'on'
  $z.FetchFn = { param($u, $s) return , ([byte[]](& $mk 58 $true 'ONLINE 58')) }
  $r = [byte[]](CU57-Page)
  $all = (& $ok '57 online: a newer build (58, with cards) is taken' ([Text.Encoding]::UTF8.GetString($r).Contains('ONLINE 58') -and ([string]$c.PageNote) -like '*newer page*') ([string]$c.PageNote)) -and $all
  $z.FetchFn = { param($u, $s) return $null }
  $r = [byte[]](CU57-Page)
  $all = (& $ok '57 online: no answer (blocked network) -> the built-in page, no delay, no error' ((CU57-Hash $r) -eq $z.Sha) '') -and $all
  # 4. through the 56.0 seam: the 56 wrapper still produces its fingerprint and says "fresh", never "CACHED OLD COPY"
  $env:CU57_ONLINE = 'off'
  $r = [byte[]](CU44-Page)
  $all = (& $ok '57 seam: CU44-Page (56.0 wrapper -> 57 page lock) returns the built-in page and 56.0 labels it fresh, not CACHED OLD COPY' ((CU57-Hash $r) -eq $z.Sha -and ([string]$c.PageNote) -notlike 'CACHED OLD COPY*' -and $script:C56.Source -eq 'fresh') ([string]$c.PageNote)) -and $all
  $all = (& $ok '57 kept: the 44.0 page function (fallback) and the 56.x layers are still there' ($z.Old -and (Get-Command CU56-Refresh -ErrorAction SilentlyContinue) -and (Get-Command CU56-SelfTest -ErrorAction SilentlyContinue) -and $script:C57O['CU44-Cmd'] -and $script:C57O['CU56-Diag']) '') -and $all
  # 5. the page that CU50 injects into is still valid after injection (the wall script is added before </body>, the meta tags stay on top)
  try { $inj = [byte[]](CU50-Inject ([byte[]]$emb) 17343); $all = (& $ok '57 page + the 50.x wall script: still good after injection' (CU57-Good $inj $z.Build) '') -and $all } catch { $all = (& $ok '57 page + the 50.x wall script' $false $_.Exception.Message) -and $all }
 }
 catch { CU-Say ('  [FAIL] self test aborted: ' + $_.Exception.Message) 'Red'; $all = $false }
 finally {
  $script:DataDir = $saveDir; $z.FetchFn = $saveFetch; $c.PageNote = $saveNote
  if ($null -eq $saveFile) { Remove-Item -LiteralPath 'Env:CU44_WEB_FILE' -ErrorAction SilentlyContinue } else { $env:CU44_WEB_FILE = $saveFile }
  if ($null -eq $saveOn) { Remove-Item -LiteralPath 'Env:CU57_ONLINE' -ErrorAction SilentlyContinue } else { $env:CU57_ONLINE = $saveOn }
  if ($null -eq $saveForce) { Remove-Item -LiteralPath 'Env:CU57_FILE' -ErrorAction SilentlyContinue } else { $env:CU57_FILE = $saveForce }
  try { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } catch { }
 }
 if ($all) { CU-Say '  CU 57.0 self test: ALL PASS' 'Green' } else { CU-Say '  CU 57.0 self test: FAILURES above' 'Red' }
 return $all
}

try { Write-Host '  CU 57.0 layer: page lock - the SAME share-screen page (with the 从机 / 主机 cards) on every PC, never an old cached copy   (/deck lock, /deck free, /test57, CU57=off)' -ForegroundColor DarkCyan } catch { }

}
catch { try { Write-Host ('  CU 57.0 layer not loaded (' + $_.Exception.Message + ') - running as 56.4') -ForegroundColor Yellow } catch { } }
}

# ====================================================================================================================
# CU 58.0 layer - THE MASTER ONLY DISPATCHES AND WATCHES (deeper, not bigger).  CU58=off = the exact 57.0 (this whole block is skipped).
#   What the code of 45.3 + 50.0 really did (read, then reproduced with real TCP between a master and slaves - not guessed):
#     50.0 already had "the master only dispatches", but only as a half measure:  [CU50 Idle = MasterIdle]
#       1. no slave connected      -> the master quietly RAN the task itself ("only DISPATCHES while a slave is connected")
#       2. a step pinned to the master (在主机..., /on <master>, the planner writing node=<master>) -> scheduled on the master (MasterIdle only skips UNpinned steps)
#       3. /all counted the master as a worker too; the planner / rule router returning "nothing to split" -> run here; planner crash -> "running here as usual"
#       4. nothing told you what a slave was doing, apart from raw log lines
#   What this layer does (every piece is fail-open: a problem in it only means "57.0 behaviour"; nothing of 57.0 is removed or edited):
#     1. DISPATCH ONLY  an active MASTER never executes a task. Not when no slave is there (it WAITS up to CU58_WAIT s, then says exactly why and what to type),
#                       not when the text says 在主机/master, not for /all, /on <master>, not when the planner fails. Every request becomes steps for slaves.
#                       The only way to run something on the master is the explicit  /solo <task>  (or CU58_MASTER_WORKS=on / CU50_MASTER_WORKS=on for the old behaviour).
#     2. SAFETY NET     the master's own "run a step here" function refuses, so even a bug elsewhere can never make the master execute a step.
#     3. WATCH          while a plan runs, the master prints a monitor board every CU58_BOARD s (default 15): each slave idle / working / offline, the step it is on,
#                       how long, its last sign of life; waiting / failed steps.  /board and /cluster board show the same at any time.
#     4. ROLE PANEL     every PC prints the two roles (主机 MASTER / 从机 SLAVE) and which one it is, whether it is a master, a slave or alone (solo).
#   Commands: /board  /cluster board  /cluster mode [dispatch|work]  /test58      Env: CU58=off | CU58_MASTER_WORKS=on | CU58_WAIT=25 | CU58_BOARD=15 (0 = off)
# ====================================================================================================================
if ($env:CU58 -ne 'off') {
try {

$script:C58 = @{ Ver = '58.0'; On = $true; Hub = $null; Mon = $null; Wait = 25; Board = 15; Works = $false }
try { if ($env:CU58_WAIT -match '^\d{1,3}$' -and [int]$env:CU58_WAIT -le 300) { $script:C58.Wait = [int]$env:CU58_WAIT } } catch { }
try { if ($env:CU58_BOARD -match '^\d{1,3}$' -and ([int]$env:CU58_BOARD -eq 0 -or ([int]$env:CU58_BOARD -ge 5 -and [int]$env:CU58_BOARD -le 300))) { $script:C58.Board = [int]$env:CU58_BOARD } } catch { }
$script:C58.Works = [bool]($env:CU58_MASTER_WORKS -eq 'on' -or $env:CU50_MASTER_WORKS -eq 'on')
$script:C58O = @{}
foreach ($n58 in 'CU45-StartMaster', 'CU45-Stop', 'CU45-Decide', 'CU45-RunBody', 'CU45-RunLocal', 'CU45-Orchestrate', 'CU45-Banner', 'CU45-Status', 'CU45-Cmd', 'CUV-ReadTask') { $script:C58O[$n58] = (Get-Item -LiteralPath ('function:' + $n58)).ScriptBlock }

function CU58-Say([string]$t, [string]$col = 'Gray') { try { & $script:C45O['CU-Say'] $t $col } catch { try { Write-Host $t } catch { } } }

# true only for a REAL running master (the hub this layer saw being started); throw-away hubs of the self tests are never affected
function CU58-Active {
 try {
  $z = $script:C58; $c = $script:C45
  if (-not $z.On -or $z.Works -or -not $c -or -not $c.On -or $c.Role -ne 'master' -or -not $c.Hub -or -not $z.Hub) { return $false }
  return [bool][object]::ReferenceEquals($c.Hub, $z.Hub)
 } catch { return $false }
}
# keep the master's own node out of the scheduler. 50.0 has a flag for it; if that flag is missing, the node is marked offline through reflection
function CU58-Exclude($hub, [bool]$on = $true) {
 if (-not $hub) { return }
 try { $hub.MasterIdle = $on; return } catch { }
 try {
  $f = $hub.GetType().GetField('nodes', [Reflection.BindingFlags]'NonPublic,Instance')
  $n = $f.GetValue($hub)['local']; if ($n) { $n.Alive = (-not $on) }
 } catch { }
}
function CU58-Nodes { try { return @(($script:C45.Hub.Nodes() | ConvertFrom-Json)) } catch { return @() } }
function CU58-Slaves($nodes) { return @(@($nodes) | Where-Object { -not $_.local } | Sort-Object { [string]$_.name }) }
function CU58-Names($list) { return ((@($list) | ForEach-Object { [string]$_.name }) -join ', ') }

# ---------------------------------------------------------------- the two roles, always on screen (pure: returns text + colour)
function CU58-PanelLines([string]$role, [bool]$works) {
 $m = $(if ($role -eq 'master') { '>>' } else { '  ' }); $s = $(if ($role -eq 'slave') { '>>' } else { '  ' }); $o = $(if ($role -eq 'solo') { '>>' } else { '  ' })
 $me = switch ($role) { 'master' { '主机 MASTER' } 'slave' { '从机 SLAVE' } default { '单机 SOLO' } }
 $mt = $(if ($role -eq 'master') { $(if ($works) { '分配任务 + 监控从机 (CU58_MASTER_WORKS=on: 主机也干活)' } else { '只分配任务 + 监控从机,自己不执行任务' }) } else { '只分配任务 + 监控从机,自己不执行任务   在这台电脑输入: /cluster init' })
 $st = $(if ($role -eq 'slave') { '接收主机派来的任务,在这台电脑的屏幕上执行' } else { '接收主机派来的任务并执行   在这台电脑自己的 PowerShell 7 窗口输入: /cluster join <配对码> <主机IP>' })
 $so = $(if ($role -eq 'solo') { '不联网,和 44.0 完全一样 (现在)' } else { '' })
 $r = @()
 $r += , @(('  ======== 角色 ROLE   这台电脑 = ' + $me + ' ========'), 'Cyan')
 $r += , @(('  ' + $m + ' 主机 MASTER  ' + $mt), $(if ($role -eq 'master') { 'Green' } else { 'DarkGray' }))
 $r += , @(('  ' + $s + ' 从机 SLAVE   ' + $st), $(if ($role -eq 'slave') { 'Green' } else { 'DarkGray' }))
 if ($role -eq 'solo') { $r += , @(('  ' + $o + ' 单机 SOLO    ' + $so), 'Green') }
 $r += , @('  监控 / 任务分配情况随时查看:  /board   (主机: 每台从机在做什么、做了多久、最近动静)', 'DarkGray')
 return $r
}
function CU58-Panel {
 $c = $script:C45; $role = [string]$c.Role; if ($role -notin 'master', 'slave') { $role = 'solo' }
 foreach ($l in (CU58-PanelLines $role ([bool]$script:C58.Works))) { CU58-Say $l[0] $l[1] }
}

# ---------------------------------------------------------------- the monitor board (pure: returns lines)
function CU58-BoardLines($hub, [string]$grp, $mon) {
 $out = [Collections.Generic.List[object]]::new()
 $nodes = @(); try { $nodes = @(($hub.Nodes() | ConvertFrom-Json)) } catch { }
 $sl = @(CU58-Slaves $nodes); $on = @($sl | Where-Object { $_.alive })
 $jobs = @(); if ($grp) { try { $jobs = @(($hub.Jobs($grp) | ConvertFrom-Json)) } catch { } }
 $done = @($jobs | Where-Object { $_.state -eq 'done' }).Count
 $el = ''; if ($mon -and $mon.Sw) { $t = $mon.Sw.Elapsed; $el = ' ' + [string]::Format('{0:00}:{1:00}', [int][Math]::Floor($t.TotalMinutes), $t.Seconds) }
 $mode = $(if (CU58-Active) { '主机=只调度不执行' } else { '主机=调度+执行' })
 $out.Add(@(('  [监控' + $el + '] ' + $mode + ' | 从机 ' + $on.Count + '/' + $sl.Count + ' 在线 | 步骤 ' + $done + '/' + $jobs.Count + ' 完成'), 'Cyan'))
 $now = [DateTime]::UtcNow
 foreach ($n in $sl) {
  $j = @($jobs | Where-Object { $_.state -eq 'leased' -and [string]$_.node -eq [string]$n.name } | Select-Object -First 1)
  $last = ''
  if ($mon -and $mon.Last.ContainsKey([string]$n.name)) { $q = $mon.Last[[string]$n.name]; $last = '   最近动静 ' + [int]($now - $q.At).TotalSeconds + 's 前: ' + (CU-Cut ([string]$q.Text) 70) }
  if (-not $n.alive) { $out.Add(@(('   x ' + ([string]$n.name).PadRight(16) + ' 离线 (' + $n.seen + ' s 没有心跳)'), 'DarkYellow')); continue }
  if (-not $n.hasKey) { $out.Add(@(('   ! ' + ([string]$n.name).PadRight(16) + ' 已连接,但没有 DeepSeek API key -> 不会收到任务 (在那台电脑输入一次 key,或 /cluster key share on)'), 'Yellow')); continue }
  if ($j.Count) {
   $sec = 0; if ($mon) { if (-not $mon.Seen.ContainsKey([string]$j[0].id)) { $mon.Seen[[string]$j[0].id] = $now }; $sec = [int]($now - $mon.Seen[[string]$j[0].id]).TotalSeconds }
   $out.Add(@(('   * ' + ([string]$n.name).PadRight(16) + ' 工作中 ' + $sec + 's  ' + (CU-Cut ([string]$j[0].title) 40) + $last), 'Green'))
  }
  elseif ($n.busy) { $out.Add(@(('   * ' + ([string]$n.name).PadRight(16) + ' 忙 (在做它自己的任务)' + $last), 'Gray')) }
  else { $out.Add(@(('   o ' + ([string]$n.name).PadRight(16) + ' 空闲  已完成 ' + $n.done + ' 失败 ' + $n.failed), 'Gray')) }
 }
 if (-not $sl.Count) { $out.Add(@('   (没有从机连接)  在从机电脑自己的 PowerShell 7 窗口输入:  /cluster join <配对码> ' + (CU45-BestIp) + '     配对码: /cluster pair', 'Yellow')) }
 foreach ($j in @($jobs | Where-Object { $_.state -in 'waiting', 'ready' })) { $out.Add(@(('   - 等待: ' + (CU-Cut ([string]$j.title) 50) + $(if ($j.state -eq 'ready') { ' (没有空闲从机,排队中)' } else { ' (等前面的步骤)' })), 'DarkGray')) }
 foreach ($j in @($jobs | Where-Object { $_.state -in 'failed', 'cancelled' })) { $out.Add(@(('   ! ' + $j.state + ': ' + (CU-Cut ([string]$j.title) 40) + '  ' + (CU-Cut ([string]$j.error) 140)), 'Red')) }
 return , @($out.ToArray())
}
function CU58-BoardTick($hub, [string]$grp) {
 $z = $script:C58; $mon = $z.Mon
 if (-not $mon -or $z.Board -le 0) { return }
 $now = [DateTime]::UtcNow
 if (($now - $mon.LastBoard).TotalSeconds -lt $z.Board) { return }
 $mon.LastBoard = $now
 foreach ($l in (CU58-BoardLines $hub $grp $mon)) { CU58-Say $l[0] $l[1] }
}
# the same as 45.3 CU45-Drain, and it remembers the last line of every slave (for the board)
function CU58-Drain($q) {
 $e = ''; $mon = $script:C58.Mon
 while ($q.TryDequeue([ref]$e)) {
  $p = ([string]$e).Split('|', 2); $col = $(if ($p.Count -eq 2) { $p[0] } else { 'Gray' }); $txt = $(if ($p.Count -eq 2) { $p[1] } else { [string]$e })
  try { if ($mon -and $txt -match '^\[([^\]]+)\]\s+(.+)$') { $mon.Last[$Matches[1]] = @{ Text = $Matches[2]; At = [DateTime]::UtcNow } } } catch { }
  CU58-Say ('  [cluster] ' + $txt) $col
 }
}

# ---------------------------------------------------------------- no slave: wait a little, then say exactly why nothing runs (the master never runs it itself)
function CU58-WaitSlave {
 $z = $script:C58; $c = $script:C45; $b = $script:C44.Br
 $nodes = CU58-Nodes; $sl = @(CU58-Slaves $nodes); $nokey = @($sl | Where-Object { $_.alive -and -not $_.hasKey })
 CU-Say '  [master] 主机只负责分配任务和监控,不亲自执行 -- 但现在没有可用的从机。' 'Yellow'
 if ($nokey.Count) { CU-Say ('  [master] 从机 ' + (CU58-Names $nokey) + ' 已连接,但还没有 DeepSeek API key,所以收不到任务:在那台电脑上输入一次 key,或在主机输入 /cluster key share on') 'Yellow' }
 if ($z.Wait -gt 0) { CU-Say ('  [master] 等待从机上线,最多 ' + $z.Wait + ' 秒 ... (网页 Stop 键可取消)') 'Yellow' }
 $end = [DateTime]::UtcNow.AddSeconds($z.Wait)
 while ([DateTime]::UtcNow -lt $end) {
  try { CU45-Tick } catch { }
  $use = @(CU45-Remotes (CU58-Nodes))
  if ($use.Count) { CU-Say ('  [master] 从机 ' + (CU58-Names $use) + ' 已就绪,继续分配任务。') 'Green'; return $true }
  if ($b -and $b.StopFlag) { try { $b.StopFlag = $false } catch { }; CU-Say '  [master] 已取消。任务没有执行。' 'Yellow'; return $false }
  if ($b -and $b.Jobs.Count) { try { CU44-Pump } catch { } }
  Start-Sleep -Milliseconds 250
 }
 $nodes = CU58-Nodes; $sl = @(CU58-Slaves $nodes); $nokey = @($sl | Where-Object { $_.alive -and -not $_.hasKey }); $off = @($sl | Where-Object { -not $_.alive })
 CU-Say '  [master] 任务没有执行(主机不会自己做)。原因:' 'Yellow'
 if ($nokey.Count) { CU-Say ('    - 从机 ' + (CU58-Names $nokey) + ' 已连接,但还没有 DeepSeek API key:在那台电脑上输入一次 key,或在主机输入 /cluster key share on') 'Yellow' }
 if ($off.Count) { CU-Say ('    - 从机 ' + (CU58-Names $off) + ' 离线(没有心跳):检查那台电脑的 CU 窗口、网络、防火墙(/cluster diag、/cluster fix)') 'Yellow' }
 if (-not $sl.Count) { CU-Say ('    - 还没有任何从机连接。在从机电脑自己的 PowerShell 7 窗口输入:  /cluster join <配对码> ' + (CU45-BestIp) + '    (配对码在主机输入 /cluster pair 查看)') 'Yellow' }
 CU-Say '  [master] 想在主机本机做这一次:  /solo <任务>     永久恢复"主机也干活":环境变量 CU58_MASTER_WORKS=on     /board 查看全部状态' 'DarkGray'
 return $false
}

# ---------------------------------------------------------------- steps pinned to the master are handed to the slaves
function CU58-Retarget($plan, $nodes) {
 $loc = @(@($nodes) | Where-Object { $_.local } | Select-Object -First 1); if (-not $loc.Count -or -not $plan) { return $plan }
 $ln = [string]$loc[0].name; $moved = 0
 # weight 1: the scheduler hands out heavier (= still pinned) steps first, so the freed step lands on a slave that no other step is waiting for
 foreach ($s in @($plan.tasks)) { if ([string]$s.node -ne '' -and [string]$s.node -eq $ln) { $s.node = ''; $s.weight = 1; $moved++ } }
 if ($moved) { CU-Say ('  [master] 主机只调度:' + $moved + ' 个原本指给"主机"的步骤改派给最合适的从机。') 'DarkGray' }
 return $plan
}
function CU58-Single([string]$raw) {
 $t = (CU45-CleanTask $raw); if (-not $t.Trim()) { $t = $raw }
 return @{ reason = '主机只调度:整个请求交给最合适的从机'; tasks = @(, @{ id = 'm1'; title = (CU-Cut (($raw -replace '\s+', ' ').Trim()) 50); task = $t; needs = @(); node = ''; tags = @(); weight = 2 }) }
}

# /all = the same task on every SLAVE (the master is not a worker), everything else = what 45.3 + 50.0 decided, minus any step on the master
function CU45-Decide([string]$raw, $force) {
 if (-not (CU58-Active)) { return (& $script:C58O['CU45-Decide'] $raw $force) }
 $c = $script:C45; $hub = $c.Hub; $mode = $(if ($force) { [string]$force.Mode } else { '' })
 CU58-Exclude $hub
 $nodes = CU58-Nodes
 if ($mode -eq 'all') {
  $use = @(CU45-Remotes $nodes); if (-not $use.Count) { return $null }
  $i = 0; $steps = @(); foreach ($n in $use) { $i++; $steps += , @{ id = 'a' + $i; title = ('on ' + $n.name); task = ($raw -replace '^\s*/+', ''); needs = @(); node = [string]$n.name; tags = @(); weight = 2 } }
  return @{ tasks = $steps; reason = '同一个任务派给每一台从机 (主机不执行)' }
 }
 $plan = & $script:C58O['CU45-Decide'] $raw $force
 if ($plan) { return (CU58-Retarget $plan $nodes) }
 return $null
}

# a step the scheduler would still hand to the master (a bug elsewhere, a race) is refused here - the master never executes a step
function CU45-RunLocal([string]$msg) {
 if (-not (CU58-Active)) { return (& $script:C58O['CU45-RunLocal'] $msg) }
 $j = $msg | ConvertFrom-Json
 CU-Say ('  [master] 拒绝在主机上执行步骤: ' + [string]$j.title + '  (主机只分配和监控)') 'Yellow'
 return @{ id = [string]$j.id; state = 'error'; result = 'the master only dispatches and watches; it does not run steps (CU 58.0). /solo <task> runs one task on the master, CU58_MASTER_WORKS=on restores the old behaviour.'; ms = 0 }
}

# 45.3 CU45-Orchestrate + the watch: no step runs here, a board every CU58_BOARD s, the slaves' last lines are remembered
function CU45-Orchestrate($plan, [string]$request) {
 if (-not (CU58-Active)) { & $script:C58O['CU45-Orchestrate'] $plan $request; return }
 $c = $script:C45; $hub = $c.Hub; $b = $script:C44.Br; $sw = [Diagnostics.Stopwatch]::StartNew(); $z = $script:C58
 CU58-Exclude $hub
 $c.Seq++; $group = 'g' + $c.Seq + '_' + [Guid]::NewGuid().ToString('N').Substring(0, 6)
 $hub.ShareKey = $(if ($c.ShareKey -and $script:Key) { [string]$script:Key } else { $null })
 CU-Say ('  [cluster] plan: ' + $plan.tasks.Count + ' steps - ' + $plan.reason + '   [主机只调度,不执行]') 'Cyan'
 foreach ($s in $plan.tasks) { CU-Say ('    ' + $s.id + '  ' + $s.title + $(if ($s.needs.Count) { '   (after ' + ($s.needs -join ',') + ')' } else { '' }) + $(if ($s.node) { '   @' + $s.node } else { '' })) 'DarkGray' }
 $shown = CU-Cut $request 200
 if ($b) { try { $b.StopFlag = $false; CU44-State $true; $b.Push('task', $shown, '', 'start') } catch { } }
 $z.Mon = @{ Sw = $sw; Seen = @{}; Last = @{}; LastBoard = [DateTime]::UtcNow }
 foreach ($s in $plan.tasks) { $hub.AddJob($group, ($group + '.' + $s.id), [string]$s.title, [string]$s.task, [string[]]@($s.needs | ForEach-Object { $group + '.' + $_ }), [string]$s.node, [string[]]@($s.tags), [int]$s.weight) }
 $hub.Schedule()
 $stopped = $false; $state = 'done'
 try {
  while ($true) {
   if ($hub.Events.Count) { CU58-Drain $hub.Events }
   $m = $hub.TakeLocal()
   if ($m) {
    $r = CU45-RunLocal $m
    $hub.Report('local', $r.id, $r.state, $r.result, $r.ms)
    if ($b) { try { CU44-State $true } catch { } }
    continue
   }
   if ($hub.GroupDone($group)) { break }
   if ($b -and $b.StopFlag -and -not $stopped) { $stopped = $true; $b.StopFlag = $false; $hub.CancelGroup($group); CU-Say '  [cluster] Stop - cancelling the steps on every computer.' 'Yellow' }
   if ($b -and $b.Jobs.Count) { try { CU44-Pump } catch { } }
   try { CU58-BoardTick $hub $group } catch { }
   Start-Sleep -Milliseconds 120
  }
 }
 finally { if (-not $hub.GroupDone($group)) { try { $hub.CancelGroup($group) } catch { } }; $z.Mon = $null }
 if ($hub.Events.Count) { CU45-Drain $hub.Events }
 $res = @(($hub.Jobs($group) | ConvertFrom-Json)); $okN = @($res | Where-Object { $_.state -eq 'done' }).Count
 CU-Say ('  ===== cluster result: ' + $okN + '/' + $res.Count + ' steps done in ' + [Math]::Round($sw.Elapsed.TotalSeconds, 1) + ' s =====') $(if ($okN -eq $res.Count) { 'Green' } else { 'Yellow' })
 $lines = @()
 foreach ($r in $res) {
  $mark = switch ($r.state) { 'done' { '[ok]' } 'cancelled' { '[--]' } default { '[!!]' } }
  $txt = $(if ($r.state -eq 'done') { [string]$r.result } else { [string]$r.error })
  CU-Say ('  ' + $mark + ' ' + $r.title + '  @' + $r.node + '  ' + [Math]::Round($r.ms / 1000.0, 1) + 's  ' + (CU-Cut $txt 260)) $(if ($r.state -eq 'done') { 'Gray' } else { 'Red' })
  $lines += ($r.title + ': ' + (CU-Cut $txt 400))
 }
 $final = ($lines -join ' ; ')
 if ($env:CU45_MERGE -eq 'on' -and $okN -ge 2 -and $script:Key) {
  try { $o = (CU-Chat1 'Merge the results of several steps into ONE short final answer for the user, in the user language. JSON only: {"answer":"..."}' ('REQUEST: ' + $request + "`nRESULTS:`n" + ($lines -join "`n")) 900) | ConvertFrom-Json; if ($o.answer) { $final = [string]$o.answer } } catch { }
 }
 $state = $(if ($stopped) { 'stopped' } elseif ($okN -eq $res.Count) { 'done' } else { 'error' })
 $c.Last = @{ group = $group; results = $res; state = $state; final = $final }
 if ($okN -eq $res.Count) { CU-Say ("`nDONE: " + (CU-Cut $final 1200)) 'Green' } else { CU-Say ("`nNOT FINISHED: " + (CU-Cut $final 1200)) 'Yellow' }
 if ($b) { try { $b.Push('task', $shown, '', $state); CU44-State $false } catch { } }
}

# the entry of every task on the master: wait for a slave / refuse / dispatch - never run here (slash commands, /resume, /solo and every non-master role are handed to 45.3 unchanged)
function CU45-RunBody([string]$task, $resume = $null) {
 if (-not (CU58-Active)) { & $script:C58O['CU45-RunBody'] $task $resume; return }
 $c = $script:C45; $z = $script:C58
 $mode = $(if ($c.Force) { [string]$c.Force.Mode } else { '' })
 if ($resume -or $c.InJob -or $task.TrimStart().StartsWith('/') -or -not $c.Hub) { & $script:C58O['CU45-RunBody'] $task $resume; return }
 if ($mode -eq 'solo') { CU-Say '  [master] /solo: 这一次在主机本机执行(你明确要求)。' 'Yellow'; & $script:C58O['CU45-RunBody'] $task $resume; return }
 $force = $c.Force; $c.Force = $null
 CU58-Exclude $c.Hub
 $raw = $task; $i = $task.IndexOf("`n`n[MISSION CONTRACT v37"); if ($i -gt 0) { $raw = $task.Substring(0, $i) }
 $nodes = CU58-Nodes
 # /on <name>: a slave -> as asked; the master itself (or a role word for it) -> the best slave; unknown name -> nothing runs
 if ($mode -eq 'on' -and $force.Node) {
  $w = [string]$force.Node; $al = CU45-NodeAlias $w $nodes; if ($al) { $w = $al }
  $hit = @($nodes | Where-Object { $_.alive -and ([string]$_.name).IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -ge 0 } | Select-Object -First 1)
  if ($hit.Count -and $hit[0].local) { CU-Say '  [master] /on 指的是主机本身:主机不执行,改派给最合适的从机。' 'Yellow'; $force = $null }
  elseif (-not $hit.Count) { CU-Say ('  [master] /on: 没有叫 "' + $force.Node + '" 的在线电脑(从机: ' + $(if (@(CU58-Slaves $nodes).Count) { CU58-Names (CU58-Slaves $nodes) } else { '无' }) + ')。任务没有执行。') 'Yellow'; return }
 }
 if (-not @(CU45-Remotes $nodes).Count) { if (-not (CU58-WaitSlave)) { return } }
 $plan = $null
 try { $plan = CU45-Decide $raw $force } catch { CU-Say ('  [cluster] planner problem (' + (CU-Cut $_.Exception.Message 140) + ') - the whole request goes to one slave.') 'Yellow' }
 if (-not $plan) { if ($mode -eq 'all' -and -not @(CU45-Remotes (CU58-Nodes)).Count) { CU-Say '  [master] 没有在线的从机,任务没有执行。' 'Yellow'; return }; $plan = CU58-Single $raw }
 CU45-Orchestrate $plan $raw
}

# ---------------------------------------------------------------- start / stop / banner / commands
function CU45-StartMaster {
 & $script:C58O['CU45-StartMaster']
 try {
  $c = $script:C45; $script:C58.Hub = $c.Hub
  if ($c.Hub -and -not $script:C58.Works) { CU58-Exclude $c.Hub; CU-Say '  CU 58.0 master: DISPATCH ONLY - this PC assigns tasks to the slaves and watches them; it never executes a task itself (/board, /solo <task>, CU58_MASTER_WORKS=on).' 'Cyan' }
 } catch { }
}
function CU45-Stop { try { $script:C58.Hub = $null; $script:C58.Mon = $null } catch { }; & $script:C58O['CU45-Stop'] }
function CU45-Banner { & $script:C58O['CU45-Banner']; try { CU58-Panel } catch { } }
function CU45-Status {
 & $script:C58O['CU45-Status']
 try { if (CU58-Active) { CU-Say '   mode: DISPATCH ONLY - the master (*) assigns and watches, the slaves (-) execute.   /board = what every slave is doing   /cluster mode work = let the master work too' 'DarkGray' } } catch { }
}
function CU58-Show {
 $c = $script:C45; $z = $script:C58
 try { CU45-Tick } catch { }
 foreach ($l in (CU58-PanelLines $(if ($c.Role -in 'master', 'slave') { [string]$c.Role } else { 'solo' }) ([bool]$z.Works))) { CU-Say $l[0] $l[1] }
 if ($c.Role -eq 'master' -and $c.Hub) {
  $g = ''; try { if ($c.Last) { $g = [string]$c.Last.group } } catch { }
  foreach ($l in (CU58-BoardLines $c.Hub $g $null)) { CU-Say $l[0] $l[1] }
  if (-not $g) { CU-Say '   (还没有派过任务:直接输入你的要求,主机会把它分给从机)' 'DarkGray' }
 }
 elseif ($c.Role -eq 'slave' -and $c.Agent) { $a = $c.Agent; CU-Say ('   主机: ' + $(if ($a.Connected) { [string]$a.MasterName + ' @ ' + [string]$a.MasterAddr + '  已连接' } else { '还没连上' + $(if ($a.Fault) { ' - ' + $a.Fault } else { '' }) + '   (/cluster diag)' })) $(if ($a.Connected) { 'Green' } else { 'Yellow' }) }
}
function CU58-Mode([string]$arg) {
 $z = $script:C58; $c = $script:C45; $a = $arg.Trim().ToLowerInvariant()
 if ($c.Role -ne 'master') { CU-Say ('  mode: only a master has a mode (this PC is ' + $c.Role + ').') 'Yellow'; return }
 if ($a -in 'work', 'works', 'on') { $z.Works = $true; CU58-Exclude $c.Hub $false; CU-Say '  mode: the master ALSO works (57.0 behaviour) until this window is closed.  /cluster mode dispatch  switches back.' 'Yellow'; return }
 if ($a -in 'dispatch', 'only', 'off') { $z.Works = $false; CU58-Exclude $c.Hub $true; CU-Say '  mode: DISPATCH ONLY - the master assigns tasks and watches; the slaves execute.' 'Green'; return }
 CU-Say ('  mode: ' + $(if (CU58-Active) { 'DISPATCH ONLY (the master never executes a task)' } else { 'master also works' }) + '      /cluster mode dispatch | work') 'Gray'
}
function CU45-Cmd([string]$line) {
 try {
  $p = $line.Trim() -split '\s+'
  if ($script:C58.On -and $p.Count -ge 2 -and $p[0].ToLowerInvariant() -eq '/cluster') {
   $sub = $p[1].ToLowerInvariant()
   if ($sub -eq 'board') { CU58-Show; return }
   if ($sub -eq 'mode') { CU58-Mode $(if ($p.Count -gt 2) { $p[2] } else { '' }); return }
  }
 } catch { CU-Say ('  cluster: ' + $_.Exception.Message) 'Red'; return }
 & $script:C58O['CU45-Cmd'] $line
}
function CUV-ReadTask {
 while ($true) {
  $line = & $script:C58O['CUV-ReadTask']
  if ($null -ne $line -and ([string]$line) -match '^\s*/test58\s*$') { try { [void](CU58-SelfTest) } catch { CU-Say ('  test58: ' + $_.Exception.Message) 'Red' }; continue }
  if ($null -ne $line -and ([string]$line) -match '^\s*/board\s*$') { try { CU58-Show } catch { CU-Say ('  board: ' + $_.Exception.Message) 'Red' }; continue }
  return $line
 }
}

# ---------------------------------------------------------------- /test58: a throw-away master + 2 slaves on loopback (real TCP, the real Orchestrate / RunBody / Decide code, a stub engine); no window is touched
function CU58-SelfTest {
 CU-Say '  CU 58.0 self test (a throw-away master + 2 slaves on loopback, ports chosen by the OS; touches no window)' 'Cyan'
 $all = $true; $z = $script:C58; $c = $script:C45
 $ok = { param([string]$n, $v, [string]$d) return (CU45-Check $n ([bool]$v) $d) }
 $keep = @{ Role = $c.Role; Hub = $c.Hub; Force = $c.Force; Last = $c.Last; Cap = $c.Cap; Run = $script:C45O['CU-Run']; ZHub = $z.Hub; Wait = $z.Wait; Works = $z.Works; Board = $z.Board; Hinted = $c.Hinted }
 $hub = $null; $a1 = $null; $a2 = $null; $ps = $null; $hnd = $null; $stopW = [ref]$false
 try {
  $all = (& $ok '58 the cluster core compiles' (CU43-Compile $script:C45Cs 'CU45.Hub')) -and $all
  $hub = [CU45.Hub]::new('TEST-PAIR-5800', 'M58'); $hub.SetLocal('M58', 'Test', 8, 16, $false, [string[]]@('local')); $hub.UdpPort = 17393; $hub.GraceMs = 2500; $hub.StartMs = 4000
  $port = $hub.Start(0)
  $c.Role = 'master'; $c.Hub = $hub; $z.Hub = $hub; $z.Works = $false; $z.Wait = 1; $z.Board = 5; $c.Force = $null
  $log = [Collections.Concurrent.ConcurrentQueue[string]]::new(); $local = [Collections.Concurrent.ConcurrentQueue[string]]::new()
  $script:C45O['CU-Run'] = { param($t, $r) $local.Enqueue([string]$t) }.GetNewClosure()
  $cap = { $c.Cap = CU45-NewCap }; $lines = { $x = ($c.Cap.Lines -join ' | '); $c.Cap = $null; $x }
  # 0. the panel shows BOTH roles on every kind of PC
  $pm = ((CU58-PanelLines 'master' $false) | ForEach-Object { $_[0] }) -join "`n"; $pl = ((CU58-PanelLines 'slave' $false) | ForEach-Object { $_[0] }) -join "`n"; $po = ((CU58-PanelLines 'solo' $false) | ForEach-Object { $_[0] }) -join "`n"
  $both = { param($t) ($t -match '主机 MASTER') -and ($t -match '从机 SLAVE') }
  $all = (& $ok '58 role panel: a master, a slave and a solo PC all show BOTH cards (主机 MASTER / 从机 SLAVE) and mark which one this PC is' ((& $both $pm) -and (& $both $pl) -and (& $both $po) -and $pm -match '>> 主机 MASTER' -and $pl -match '>> 从机 SLAVE' -and $po -match '>> 单机 SOLO')) -and $all
  # 1. NO slave: the old code ran the task on the master; now it waits, refuses, and the engine is never called
  & $cap; $sw = [Diagnostics.Stopwatch]::StartNew(); CU-Run 'open notepad and type hello' $null; $t1 = & $lines
  $all = (& $ok '58 no slave connected: the master does NOT run the task itself - it waits (CU58_WAIT), then says why and what to type' ($local.Count -eq 0 -and $t1 -match '不亲自执行' -and $t1 -match '/cluster join' -and $t1 -match '/solo' -and $sw.Elapsed.TotalSeconds -ge 0.9) ($t1)) -and $all
  # two real slaves
  $info = { param($nm, $key) '{"name":"' + $nm + '","os":"Test","cores":4,"mem":8,"win":false,"hasKey":' + $key + ',"ver":"58.0","tags":["gui"]}' }
  $a1 = [CU45.Agent]::new('TEST-PAIR-5800', 'n58a', (& $info 'T58-A' 'true'), [string[]]@("127.0.0.1:$port")); $a1.AutoDiscover = $false; $a1.Sink = [Collections.Concurrent.BlockingCollection[string]]::new(); $a1.Start()
  $a2 = [CU45.Agent]::new('TEST-PAIR-5800', 'n58b', (& $info 'T58-B' 'true'), [string[]]@("127.0.0.1:$port")); $a2.AutoDiscover = $false; $a2.Sink = [Collections.Concurrent.BlockingCollection[string]]::new(); $a2.Start()
  $dl = [DateTime]::Now.AddSeconds(15); while (-not ($a1.Connected -and $a2.Connected) -and [DateTime]::Now -lt $dl) { Start-Sleep -Milliseconds 100 }
  $all = (& $ok '58 setup: 2 slaves joined the throw-away master' ($a1.Connected -and $a2.Connected)) -and $all
  # the slaves' "engines": take the step, mark it started, report DONE (what 45.3 CU45-SlaveRun does with the real engine)
  $ps = [powershell]::Create(); [void]$ps.AddScript({ param($w1, $w2, $q, $stop) $ag = @(@($w1, 'T58-A'), @($w2, 'T58-B')); $end = [DateTime]::Now.AddSeconds(120); while ([DateTime]::Now -lt $end -and -not $stop.Value) { foreach ($x in $ag) { $i = ''; if ($x[0].Sink.TryTake([ref]$i, 40)) { $o = $i | ConvertFrom-Json; $q.Enqueue($x[1] + '|' + [string]$o.text); try { $x[0].MarkStarted() } catch { }; Start-Sleep -Milliseconds 250; $x[0].Finish('done', ('did ' + $x[1]), 250) } } } }).AddArgument($a1).AddArgument($a2).AddArgument($log).AddArgument($stopW); $hnd = $ps.BeginInvoke()
  # 2. a plain request goes whole to a slave, the master engine is never called
  $c.Last = $null; & $cap; CU-Run 'open notepad and type hello' $null; $t2 = & $lines
  $L = $c.Last; $ran = @(); if ($L) { $ran = @($L.results | ForEach-Object { [string]$_.node }) }
  $all = (& $ok '58 plain request: the whole request is dispatched to ONE slave, finishes DONE, and the master engine is not called' ($L -and $L.state -eq 'done' -and $ran.Count -eq 1 -and $ran[0] -like 'T58-*' -and $local.Count -eq 0 -and $t2 -match '主机只调度') (($ran -join ',') + ' state=' + $(if ($L) { $L.state })) ) -and $all
  # 3. the user's own kind of sentence: 在主机 ... 在从机 ...  -> BOTH go to slaves (45.3 would run the first one on the master)
  $US = '在主机新建一个记事本，输入你好吗，命名为bzm，保存在桌面，在从机新建一个记事本，输入中午好，命名为BZM，保存在桌面'
  $c.Last = $null; & $cap; CU-Run $US $null; $t3 = & $lines
  $L = $c.Last; $ran = @(); if ($L) { $ran = @($L.results | ForEach-Object { [string]$_.node }) }
  $texts = @(); $tmp = ''; while ($log.TryDequeue([ref]$tmp)) { $texts += $tmp }
  $all = (& $ok '58 "在主机...在从机...": both steps finish DONE on SLAVES - on two DIFFERENT slaves, in parallel - none on the master; the master step was re-assigned (and said so)' ($L -and $L.state -eq 'done' -and $ran.Count -eq 2 -and @($ran | Where-Object { $_ -like 'T58-*' }).Count -eq 2 -and @($ran | Select-Object -Unique).Count -eq 2 -and $local.Count -eq 0 -and $t3 -match '改派') (($ran -join ',') + ' local=' + $local.Count)) -and $all
  $all = (& $ok '58 what a slave receives is the plain job (no 主机 / 从机 words), with the details intact' (@($texts | Where-Object { $_ -match '你好吗' }).Count -eq 1 -and @($texts | Where-Object { $_ -match '中午好' }).Count -eq 1 -and (($texts -join '|') -notmatch '主机|从机')) ($texts -join ' || ')) -and $all
  # 4. /all = every SLAVE once, the master is not a worker
  $c.Force = @{ Mode = 'all'; Node = '' }; $c.Last = $null; & $cap; CU-Run 'write one line into notepad' $null; [void](& $lines)
  $L = $c.Last; $ran = @(); if ($L) { $ran = @($L.results | ForEach-Object { [string]$_.node } | Sort-Object) }
  $all = (& $ok '58 /all: one step per SLAVE (2), none on the master' ($L -and $L.state -eq 'done' -and ($ran -join ',') -eq 'T58-A,T58-B' -and $local.Count -eq 0) ($ran -join ',')) -and $all
  # 5. /on <master>: the master is asked to do it -> the best slave does it;  /on <unknown>: nothing runs
  $c.Force = @{ Mode = 'on'; Node = 'M58' }; $c.Last = $null; & $cap; CU-Run 'do the thing' $null; $t5 = & $lines
  $L = $c.Last; $ran = @(); if ($L) { $ran = @($L.results | ForEach-Object { [string]$_.node }) }
  $all = (& $ok '58 /on <the master>: handed to a slave (master never executes), and said so' ($L -and $L.state -eq 'done' -and $ran.Count -eq 1 -and $ran[0] -like 'T58-*' -and $local.Count -eq 0 -and $t5 -match '主机不执行') ($ran -join ',')) -and $all
  $c.Force = @{ Mode = 'on'; Node = 'NO-SUCH-PC' }; $c.Last = $null; & $cap; CU-Run 'do the thing' $null; $t5b = & $lines
  $all = (& $ok '58 /on <unknown PC>: nothing runs anywhere (the old code ran it on the master) and the answer lists the slaves' ($null -eq $c.Last -and $local.Count -eq 0 -and $t5b -match '没有叫' -and $t5b -match 'T58-') $t5b) -and $all
  # 6. /solo is the one explicit way to run on the master
  $c.Force = @{ Mode = 'solo'; Node = '' }; & $cap; CU-Run 'run only here' $null; [void](& $lines)
  $all = (& $ok '58 /solo <task>: the explicit exception - it runs on the master (this is the only way)' ($local.Count -eq 1 -and $local.ToArray()[0] -eq 'run only here')) -and $all
  # 7. a step pinned to the master that still reaches the scheduler is refused (safety net) instead of executed
  $before = $local.Count
  $plan = @{ reason = 'safety net'; tasks = @(, @{ id = 'p1'; title = 'PinnedToMaster'; task = 'x'; needs = @(); node = 'M58'; tags = @(); weight = 1 }) }
  & $cap; CU45-Orchestrate $plan 'safety net'; $t7 = & $lines
  $L = $c.Last; $r7 = $(if ($L) { @($L.results)[0] } else { $null })
  $all = (& $ok '58 safety net: a step pinned to the master is REFUSED (reported as failed with the reason), the engine is not called' ($local.Count -eq $before -and $r7 -and $r7.state -eq 'failed' -and ([string]$r7.error) -match 'only dispatches') ($(if ($r7) { $r7.state + ' ' + $r7.error })) ) -and $all
  # 8. the planner: a plan with a step on the master is re-targeted before it is scheduled
  $nodes = CU58-Nodes; $pl2 = @{ reason = 'r'; tasks = @(@{ id = 'a'; title = 'A'; task = 'a'; needs = @(); node = 'M58'; tags = @(); weight = 1 }, @{ id = 'b'; title = 'B'; task = 'b'; needs = @(); node = 'T58-A'; tags = @(); weight = 1 }) }
  [void](CU58-Retarget $pl2 $nodes)
  $all = (& $ok '58 re-target: a step pinned to the master loses the pin (the scheduler then picks a slave); a step pinned to a slave keeps it' ($pl2.tasks[0].node -eq '' -and $pl2.tasks[1].node -eq 'T58-A')) -and $all
  # 9. the board
  $bl = ((CU58-BoardLines $hub '' $null) | ForEach-Object { $_[0] }) -join "`n"
  $all = (& $ok '58 board: shows the mode, every slave and its state' ($bl -match '只调度不执行' -and $bl -match 'T58-A' -and $bl -match 'T58-B' -and $bl -match '2/2 在线') ($bl -replace "`n", ' / ')) -and $all
  # 10. the old behaviour is one switch away: with CU58_MASTER_WORKS the master runs its own pinned step again (57.0)
  $z.Works = $true; $before = $local.Count
  $plan = @{ reason = 'old'; tasks = @(, @{ id = 'q1'; title = 'PinnedOld'; task = 'old way'; needs = @(); node = 'M58'; tags = @(); weight = 1 }) }
  $script:C45O['CU-Run'] = { param($t, $r) $local.Enqueue([string]$t); CU-Say ("`nDONE: old-ok") 'Green' }.GetNewClosure()
  & $cap; CU45-Orchestrate $plan 'old way'; [void](& $lines)
  $all = (& $ok '58 CU58_MASTER_WORKS=on = exactly the 57.0 behaviour: the master runs a step pinned to it' ((-not (CU58-Active)) -and $local.Count -eq $before + 1 -and $c.Last.state -eq 'done')) -and $all
  $z.Works = $false
  # 11. the flag fallback (a hub without MasterIdle): the master's node can still be taken out of the scheduler
  CU58-Exclude $hub $false; $loc0 = @(CU58-Nodes | Where-Object { $_.local })[0].alive
  $nf = $hub.GetType().GetField('nodes', [Reflection.BindingFlags]'NonPublic,Instance'); $nf.GetValue($hub)['local'].Alive = $false; $loc1 = @(CU58-Nodes | Where-Object { $_.local })[0].alive; $nf.GetValue($hub)['local'].Alive = $true
  $all = (& $ok '58 fallback: the master node can be switched off / on through reflection (used only when the 50.0 flag is missing)' ($loc0 -eq $true -and $loc1 -eq $false)) -and $all
  # 12. inactive for everything that is not a real master: solo PCs keep 44.0, slaves keep 45.3
  $c.Role = 'solo'; $c.Hub = $null
  $all = (& $ok '58 solo / slave PCs are untouched (not active)' (-not (CU58-Active))) -and $all
  $c.Role = 'master'; $c.Hub = $hub
  $all = (& $ok '58 kept: every 45.3 / 50.0 function this layer wraps is still reachable' ((@('CU45-StartMaster', 'CU45-Stop', 'CU45-Decide', 'CU45-RunBody', 'CU45-RunLocal', 'CU45-Orchestrate', 'CU45-Banner', 'CU45-Status', 'CU45-Cmd', 'CUV-ReadTask') | Where-Object { -not $script:C58O[$_] }).Count -eq 0)) -and $all
 }
 catch { CU-Say ('  [FAIL] self test aborted: ' + $_.Exception.Message + '  ' + $_.ScriptStackTrace) 'Red'; $all = $false }
 finally {
  try { $stopW.Value = $true } catch { }
  try { if ($hnd) { [void]$hnd.AsyncWaitHandle.WaitOne(3000) } } catch { }
  try { if ($ps) { $ps.Dispose() } } catch { }
  foreach ($x in @($a1, $a2)) { try { if ($x) { $x.Stop() } } catch { } }
  try { if ($hub) { $hub.Stop() } } catch { }
  $c.Role = $keep.Role; $c.Hub = $keep.Hub; $c.Force = $keep.Force; $c.Last = $keep.Last; $c.Cap = $keep.Cap; $c.Hinted = $keep.Hinted
  $script:C45O['CU-Run'] = $keep.Run; $z.Hub = $keep.ZHub; $z.Wait = $keep.Wait; $z.Works = $keep.Works; $z.Board = $keep.Board; $z.Mon = $null
 }
 if ($all) { CU-Say '  CU 58.0 self test: ALL PASS' 'Green' } else { CU-Say '  CU 58.0 self test: FAILURES above' 'Red' }
 return $all
}

try { Write-Host '  CU 58.0 layer: the master only DISPATCHES and WATCHES - it never runs a task itself; every PC shows the 主机 / 从机 role panel   (/board, /cluster mode, /test58, CU58=off, CU58_MASTER_WORKS=on)' -ForegroundColor DarkCyan } catch { }

}
catch { try { Write-Host ('  CU 58.0 layer not loaded (' + $_.Exception.Message + ') - running as 57.0') -ForegroundColor Yellow } catch { } }
}

