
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
