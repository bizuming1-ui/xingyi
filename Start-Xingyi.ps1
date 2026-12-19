#requires -Version 7.4
# 星驿 Xingyi · CU 61.0 网页启动器
# 基于 CU 58.0 · 32f4592 · 只替换本文件（61.0 = 60.0 的加深：同一层、同一出口，CU61=off 即原 58.1 行为；引擎与 computer use 一个字节没动）
# 保留原引擎、网页、语音、屏幕共享与调度器

$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw '请使用 Windows PowerShell 7.4 或更新版本。' }
if ([Console]::IsInputRedirected) { throw '请从交互式 PowerShell 7 启动。' }
$xyRoot = [Environment]::GetFolderPath('LocalApplicationData')
$xyEngine = Join-Path $xyRoot 'cu45/cu.ps1'
$xyInstaller = Join-Path $PSScriptRoot 'computer use'
$xyHash = '55FBBAFD7C341DB875EB50A7B6E9333F5A1E4B9A95D7ACE3958086D80FF8837F'

# 安装前检查版本，避免覆盖其它引擎
function Test-XyEngine {
    (Test-Path -LiteralPath $xyEngine -PathType Leaf) -and
    (Get-FileHash -LiteralPath $xyEngine).Hash -eq $xyHash
}
if (!(Test-XyEngine)) {
    if (!(Test-Path -LiteralPath $xyInstaller)) { throw '请把原版 computer use 放在启动器旁边。' }
    $sourceText = [IO.File]::ReadAllText($xyInstaller).Replace("`r`n", "`n")
    $fileHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($sourceText)))
    if ($fileHash -ne 'A30CF8FAC979110AC9E403D69E2422F4AA70ACF7F38637ECE3D4E89E0FEC5526') { throw '需要 32f4592 的原版 computer use，请检查版本。' }
    if (Test-Path -LiteralPath $xyEngine) {
        Copy-Item -LiteralPath $xyEngine -Destination ($xyEngine + '.backup-' + [DateTime]::Now.Ticks)
    }
    $env:CU_INSTALL_ONLY = '1'
    try { & ([scriptblock]::Create($sourceText)) } finally { Remove-Item Env:CU_INSTALL_ONLY }
    if (!(Test-XyEngine)) { throw '引擎安装或散列校验失败，已停止。' }
}

# 仅加载经过校验的引擎，不进入终端任务循环
$env:CU_NOMAIN = '1'
$env:CU44 = $env:CU45 = $env:CU55 = $env:CU57 = $env:CU58 = 'on'
$env:CU44_OPEN = $env:CU45_SLAVE_DECK = 'on'
$env:CU57_ONLINE = $env:CU58_MASTER_WORKS = $env:CU50_MASTER_WORKS = 'off'
$env:CU45_SHARE_KEY = 'off'
$env:CU45_PORT = '17346'
$env:CU44_WEB_FILE = $null
. $xyEngine
Remove-Item Env:CU_NOMAIN -ErrorAction SilentlyContinue
CU-KeyLoad
if (!$script:C55.On -or !$script:C58.On) { throw '集群模块没有就绪。' }

# CU 61.0 层：引擎校验并加载之后才追加；语法检查或加载失败 → 自动退回 58.1（原引擎一个字节没动）
$xyLayer = @'
# CU 61.0 layer - 60.0 deepened, not enlarged: faster + more reliable model transport, strict AND salvaging plan reading, grounded-action discipline.
# Pure addition: every function below captures the 58.0 original first and falls back to it (CU61=off = exactly 58.0).
# Sources of ideas: Jev-style "decision, not authority" loops (closed candidate set, re-check before commit,
# deterministic stop rules, evidence) + measured stalls of the model call (stale pooled connection, hung stream).
# 61.0 adds: a reply cut off by the token limit keeps its COMPLETE actions (saves a whole model round trip, the half-written
# action is never run); Python-style True/False/None is read; the first-try cut also follows the slow tail (p90), not only the median.

$script:C61O = @{ 'CU-Post' = ${function:CU-Post}; 'CU-Parse' = ${function:CU-Parse}; 'CUV-ReadTask' = ${function:CUV-ReadTask} }
$script:C61 = @{ On = ($env:CU61 -ne 'off' -and $env:CU60 -ne 'off'); Ver = '61.0'; TmoMin = 60; Lat = [Collections.Generic.List[int]]::new(); Calls = 0; Ms = [long]0; Max = 0; Retry = 0; Hung = 0; Norm = 0; Salv = 0; Loose = 0 }
if ($env:CU61_TMO_MIN -match '^\d{1,3}$') { $script:C61.TmoMin = [Math]::Max(1, [int]$env:CU61_TMO_MIN) }
$script:C61Bool = @('done', 'enter', 'paste', 'clear', 'force', 'send', 'close', 'page')
$script:C61Num = @('id', 'id2', 'n', 'x', 'y', 'x2', 'y2', 'dy', 'w', 'h', 'frames', 's', 'from', 'rate', 'every', 'timeout')

# ---------------------------------------------------------------- model transport
# attempt timeout: a normal reply takes seconds; a stream that is silent for max(60 s, 5 x median + 30 s, 2.5 x p90 + 30 s) is dead.
# It is cut and re-sent at once (the full engine timeout applies to the re-send), instead of waiting 120 s first.
function CU61-Timeout([string]$what, [int]$timeout) {
    $c = $script:C61
    if ($env:CU61_FASTTIMEOUT -eq 'off' -or $what -ne 'DeepSeek' -or $timeout -gt 150) { return $timeout }
    $t = [int]$c.TmoMin
    if ($c.Lat.Count -ge 3) {
        $s = @($c.Lat | Sort-Object)
        $t = [Math]::Max($t, [int][Math]::Ceiling(5 * $s[[int]($s.Count / 2)] / 1000.0) + 30)
        $t = [Math]::Max($t, [int][Math]::Ceiling(2.5 * $s[[int][Math]::Floor(0.9 * ($s.Count - 1))] / 1000.0) + 30)
    }
    return [Math]::Min($timeout, $t)
}
function CU61-Note([int]$ms) {
    $c = $script:C61
    $c.Calls++; $c.Ms += $ms; if ($ms -gt $c.Max) { $c.Max = $ms }
    $c.Lat.Add($ms); if ($c.Lat.Count -gt 20) { $c.Lat.RemoveAt(0) }
}
function CU61-Wait([double]$sec) {
    $until = [DateTime]::UtcNow.AddSeconds($sec)
    while ($true) {
        $left = ($until - [DateTime]::UtcNow).TotalMilliseconds
        if ($left -le 0) { break }
        CU-Failsafe
        Start-Sleep -Milliseconds ([int][Math]::Max(1, [Math]::Min(100, $left)))
    }
}
function CU-Post([string]$url, [string]$key, [scriptblock]$mk, [string]$what, [int]$tries = 6, [int]$patience = 360, [int]$timeout = 120) {
    if (-not $script:C61.On) { return (& $script:C61O['CU-Post'] $url $key $mk $what $tries $patience $timeout) }
    $c = $script:C61
    $clock = [Diagnostics.Stopwatch]::StartNew(); $i = 0; $patience = [Math]::Max($patience, 2 * $timeout + 60)
    $full = $timeout; $tmo = CU61-Timeout $what $timeout
    while ($true) {
        $i++; $code = 0; $txt = ''; $ra = 0; $hung = $false
        $sw = [Diagnostics.Stopwatch]::StartNew(); $cts = [Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds($tmo))
        try {
            $req = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post, $url)
            if ($url -like 'https:*') { $req.Version = [Version]'2.0'; $req.VersionPolicy = [Net.Http.HttpVersionPolicy]::RequestVersionOrLower }
            [void]$req.Headers.TryAddWithoutValidation('Authorization', "Bearer $key")
            $req.Content = & $mk
            $resp = $script:LlmHttp.SendAsync($req, [Net.Http.HttpCompletionOption]::ResponseContentRead, $cts.Token).GetAwaiter().GetResult()
            $code = [int]$resp.StatusCode; $txt = $resp.Content.ReadAsStringAsync($cts.Token).GetAwaiter().GetResult()
            try { $ra = [int]$resp.Headers.RetryAfter.Delta.TotalSeconds } catch { }
            if (-not $ra) { try { $d = $resp.Headers.RetryAfter.Date; if ($d) { $ra = [int][Math]::Max(0, ($d - [DateTimeOffset]::UtcNow).TotalSeconds) } } catch { } }
            $resp.Dispose(); $req.Dispose()
        } catch {
            $ex = $_.Exception; while ($ex.InnerException -and $ex -isnot [OperationCanceledException]) { $ex = $ex.InnerException }
            $hung = $cts.IsCancellationRequested
            $txt = if ($hung) { "no reply within $tmo s" } else { $ex.Message }
        } finally { $cts.Dispose() }
        $res = [pscustomobject]@{ Code = $code; Text = $txt; Ms = [int]$sw.ElapsedMilliseconds }
        if ($code -eq 200) { if ($what -eq 'DeepSeek') { CU61-Note $res.Ms }; return $res }
        if ($code -ge 400 -and $code -lt 500 -and $code -notin 408, 429) { return $res }
        $net = ($code -eq 0)
        if (($net -and $clock.Elapsed.TotalSeconds -gt $patience) -or (-not $net -and $i -ge $tries)) { return $res }
        $c.Retry++
        $base = if ($code -eq 429) { 1.5 } elseif ($net) { 0.3 } else { 0.7 }
        $wait = [Math]::Min(20.0, $base * [Math]::Pow(2, [Math]::Min($i - 1, 5))) * (0.6 + 0.4 * (Get-Random -Maximum 1.0))
        if ($hung) { $c.Hung++; $tmo = $full; $wait = 0.1 }
        if ($ra -gt 0) { $wait = [Math]::Min(90.0, [double]$ra) }
        CU-Say ('  {0}: {1} - retry {2} in {3:0.#}s' -f $what, $(if ($net) { 'no connection (' + (CU-Cut $txt 80) + ')' } else { "HTTP $code" }), $i, $wait) 'DarkYellow'
        CU61-Wait $wait
    }
}

# ---------------------------------------------------------------- plan reading
# Models sometimes send "done":"false" or "enter":"false" as TEXT; in PowerShell a non-empty string is TRUE, which finishes
# a task early or presses Enter by mistake. Numbers sent as text ("id":"12") are made real numbers. Typed text is never touched.
function CU61-Bool($v) {
    switch -regex (([string]$v).Trim().ToLowerInvariant()) { '^(true|yes)$' { return $true } '^(false|no)$' { return $false } }
    return $null
}
function CU61-Norm($p) {
    $c = $script:C61; $n = 0
    if ($null -eq $p -or $p -isnot [pscustomobject]) { return }
    if ($p.PSObject.Properties['done'] -and $p.done -is [string]) { $b = CU61-Bool $p.done; if ($null -ne $b) { $p.done = $b; $n++ } }
    if ($p.PSObject.Properties['actions'] -and $p.actions -is [pscustomobject]) { $p.actions = @($p.actions); $n++ }
    foreach ($a in @($p.actions)) {
        if ($a -isnot [pscustomobject]) { continue }
        foreach ($pr in @($a.PSObject.Properties)) {
            $v = $pr.Value
            if ($v -isnot [string]) { continue }
            if ($script:C61Bool -contains $pr.Name) {
                $b = CU61-Bool $v; if ($null -ne $b) { $pr.Value = $b; $n++ }
            } elseif ($script:C61Num -contains $pr.Name -and $v -match '^\s*-?\d{1,9}(\.\d{1,3})?\s*$') {
                $d = [double]::Parse($v.Trim(), [Globalization.CultureInfo]::InvariantCulture)
                $pr.Value = $(if ($d -eq [Math]::Floor($d)) { [int]$d } else { $d }); $n++
            }
        }
    }
    $c.Norm += $n
}
# Python-style literals (True / False / None) outside strings -> JSON. Strings are never touched.
function CU61-Loose([string]$t) {
    $sb = [Text.StringBuilder]::new($t.Length + 8); $q = $false; $e = $false; $n = $t.Length; $k = 0
    while ($k -lt $n) {
        $ch = $t[$k]
        if ($q) { [void]$sb.Append($ch); if ($e) { $e = $false } elseif ($ch -eq '\') { $e = $true } elseif ($ch -eq '"') { $q = $false }; $k++; continue }
        if ($ch -eq '"') { $q = $true; [void]$sb.Append($ch); $k++; continue }
        if ([char]::IsLetter($ch) -and ($k -eq 0 -or -not [char]::IsLetterOrDigit($t[$k - 1]))) {
            $m = [regex]::Match($t.Substring($k, [Math]::Min(5, $n - $k)), '^(True|False|None)(?![A-Za-z0-9_])')
            if ($m.Success) { [void]$sb.Append($(switch ($m.Value) { 'True' { 'true' } 'False' { 'false' } default { 'null' } })); $k += $m.Length; continue }
        }
        [void]$sb.Append($ch); $k++
    }
    return $sb.ToString()
}
# A reply that was cut off (token limit) or lost its closing brackets: keep ONLY the actions that are complete objects.
# The half-written action is dropped and never run, done is forced false, so the next turn simply re-reads the screen and continues.
# One whole model round trip is saved. Anything unclear (an unparseable complete action, no complete action) -> $null = 58.0 asks again.
function CU61-Salvage([string]$raw) {
    $s = $raw.Trim(); $i = $s.IndexOf('{'); if ($i -lt 0) { return $null }
    $a = $s.IndexOf('"actions"', $i); if ($a -lt 0) { return $null }
    $b = $s.IndexOf('[', $a); if ($b -lt 0 -or $s.Substring($a + 9, $b - $a - 9).Trim() -ne ':') { return $null }
    $items = [Collections.Generic.List[string]]::new(); $d = 0; $q = $false; $e = $false; $st = -1
    for ($k = $b + 1; $k -lt $s.Length; $k++) {
        $ch = $s[$k]
        if ($q) { if ($e) { $e = $false } elseif ($ch -eq '\') { $e = $true } elseif ($ch -eq '"') { $q = $false }; continue }
        if ($ch -eq '"') { $q = $true } elseif ($ch -eq '{' -or $ch -eq '[') { if ($d -eq 0) { if ($ch -eq '[') { return $null }; $st = $k }; $d++ }
        elseif ($ch -eq '}' -or $ch -eq ']') { $d--; if ($d -lt 0) { break }; if ($d -eq 0 -and $ch -eq '}' -and $st -ge 0) { $items.Add($s.Substring($st, $k - $st + 1)); $st = -1 } }
    }
    if ($items.Count -eq 0) { return $null }
    $acts = @()
    foreach ($it in $items) {
        $o = $null
        try { $o = $it | ConvertFrom-Json -Depth 20 -ErrorAction Stop } catch { try { $o = (CU-JsonFix $it) | ConvertFrom-Json -Depth 20 -ErrorAction Stop } catch { } }
        if ($o -isnot [pscustomobject] -or -not $o.PSObject.Properties['a']) { return $null }
        $acts += $o
    }
    $head = $s.Substring($i, $a - $i); $thought = ''; $memo = $null; $budget = $null
    $m = [regex]::Match($head, '"thought"\s*:\s*("(?:[^"\\]|\\.)*")'); if ($m.Success) { try { $thought = [string]($m.Groups[1].Value | ConvertFrom-Json) } catch { } }
    $m = [regex]::Match($head, '"memo"\s*:\s*("(?:[^"\\]|\\.)*")'); if ($m.Success) { try { $memo = [string]($m.Groups[1].Value | ConvertFrom-Json) } catch { } }
    $m = [regex]::Match($head, '"budget"\s*:\s*(\d{1,4})\s*[,}]'); if ($m.Success) { $budget = [int]$m.Groups[1].Value }
    $p = [pscustomobject]@{ thought = $(if ($thought) { $thought } else { '(reply was cut off: running only its complete actions)' }); actions = @($acts); done = $false }
    if ($memo) { $p | Add-Member -NotePropertyName memo -NotePropertyValue $memo }
    if ($null -ne $budget) { $p | Add-Member -NotePropertyName budget -NotePropertyValue $budget }
    return $p
}
function CU-Parse([string]$raw) {
    if (-not $script:C61.On) { return (& $script:C61O['CU-Parse'] $raw) }
    $c = $script:C61
    if ($raw -and $raw.IndexOf('think>', [StringComparison]::OrdinalIgnoreCase) -ge 0) { $raw = [regex]::Replace($raw, '(?is)<think>.*?</think>', '') }
    $p = & $script:C61O['CU-Parse'] $raw
    if ($null -eq $p -and $raw -and $env:CU61_SALVAGE -ne 'off') {
        try {
            if ($raw -cmatch '(?<![A-Za-z0-9_"])(True|False|None)(?![A-Za-z0-9_"])') { $p = & $script:C61O['CU-Parse'] (CU61-Loose $raw); if ($null -ne $p) { $c.Loose++ } }
            if ($null -eq $p -and $raw.IndexOf('"actions"', [StringComparison]::Ordinal) -ge 0) {
                $p = CU61-Salvage $raw
                if ($null -ne $p) {
                    $c.Salv++
                    if ($script:Fin -eq 'length') { $script:MaxTok = [Math]::Min(4000, [int]$script:MaxTok * 2) }
                    CU-Say ('  CU61: reply was cut off - kept its {0} complete action(s), dropped the unfinished one (no extra model round trip)' -f @($p.actions).Count) 'DarkYellow'
                }
            }
        } catch { $p = $null }
    }
    if ($null -ne $p) { try { CU61-Norm $p } catch { } }
    return $p
}

# ---------------------------------------------------------------- discipline (system prompt, appended once)
$script:C61Prompt = (@(
    'CU 61 DISCIPLINE (the host executes only what you name; you decide, the host verifies):',
    ' a. Ground every target: use only an id or visible text present in the CURRENT observation. Ids renumber after any change: never reuse an old id.',
    ' b. Before a commit (send / delete / pay / submit / publish) the observation must show the right item, recipient and amount. Two candidates fit = look or ocr first; still unsure = ask. Never guess.',
    ' c. After a state-changing action name the change you expect and verify it next turn. NO VISIBLE EFFECT = switch tier, never repeat.',
    ' d. Save round trips: within the batching rule, put the whole safe sequence (focus field, type, key) in ONE turn, and do not spend a turn on look / ocr when the observation already answers.',
    ' e. done=true only with evidence copied from the current observation.',
    ' f. Latency is output tokens: thought under 15 words; keep answer / evidence / lesson empty until they are needed; never inline long text in one reply, split it.'
) -join "`n")
if ($script:C61.On -and $env:CU61_PROMPT -ne 'off') {
    try { if (([string]$script:SysTail) -notmatch 'CU 61 DISCIPLINE') { $script:SysTail = [string]$script:SysTail + "`n" + $script:C61Prompt } } catch { }
}

# ---------------------------------------------------------------- commands: /cu61 [status|on|off|test]   /test61
function CU61-Status {
    $c = $script:C61
    CU-Say ('  CU {0} layer: {1}   (CU61=off restores the exact 58.0 behaviour)' -f $c.Ver, $(if ($c.On) { 'ON' } else { 'OFF (pass-through)' })) 'Cyan'
    CU-Say ('  model calls   {0} ok, average {1} ms, slowest {2} ms | retries {3}, silent streams cut early {4}' -f $c.Calls, $(if ($c.Calls) { [int]($c.Ms / $c.Calls) } else { 0 }), $c.Max, $c.Retry, $c.Hung) 'Gray'
    CU-Say ('  plan reading  {0} text values turned into real booleans / numbers | {1} cut-off replies salvaged | {2} Python-style replies read' -f $c.Norm, $c.Salv, $c.Loose) 'Gray'
    CU-Say ('  first-try cut {0} s (CU61_TMO_MIN), CU61_FASTTIMEOUT=off / CU61_PROMPT=off / CU61_SALVAGE=off switch parts off' -f (CU61-Timeout 'DeepSeek' 120)) 'Gray'
}
function CU61-SelfTest {
    $c = $script:C61
    $t = { param([string]$n, [bool]$v) if ($v) { $script:C61T.Ok++; CU-Say ('  PASS  ' + $n) 'Green' } else { $script:C61T.Bad++; CU-Say ('  FAIL  ' + $n) 'Red' } }
    $script:C61T = @{ Ok = 0; Bad = 0 }
    $save = @{ On = $c.On; Calls = $c.Calls; Ms = $c.Ms; Max = $c.Max; Retry = $c.Retry; Hung = $c.Hung; Norm = $c.Norm; TmoMin = $c.TmoMin; Lat = @($c.Lat) }
    $c.On = $true
    CU-Say 'CU 61.0 self-test' 'Cyan'
    try {
        $p = CU-Parse ('<think>{"x":1}</think>```json' + "`n" + '{"thought":"t","actions":{"a":"key","keys":"enter","n":"2","enter":"false"},"done":"false"}' + "`n" + '```')
        & $t 'reasoning text and code fences are stripped' ($null -ne $p -and $p.thought -eq 't')
        & $t '"done":"false" is a real false' ($p.done -is [bool] -and $p.done -eq $false)
        & $t 'one action object becomes a list' (@($p.actions).Count -eq 1 -and $p.actions -is [array])
        & $t '"enter":"false" is a real false' ($p.actions[0].enter -is [bool] -and $p.actions[0].enter -eq $false)
        & $t '"n":"2" is a real number' ($p.actions[0].n -is [int] -and $p.actions[0].n -eq 2)
        $q = CU-Parse '{"actions":[{"a":"type","text":"true","find":"12"}],"done":true}'
        & $t 'typed text stays exactly as written' ($q.actions[0].text -is [string] -and $q.actions[0].text -eq 'true' -and $q.actions[0].find -eq '12')
        & $t 'broken reply still returns null' ($null -eq (CU-Parse 'no json here'))
        $cut = '{"thought":"fill form","memo":"[ ] a [ ] b","budget":1,"actions":[{"a":"b_type","id":4,"text":"Hello, world","enter":false},{"a":"key","keys":"tab"},{"a":"b_type","id":5,"text":"half writt'
        $sv = CU-Parse $cut
        & $t 'cut-off reply keeps its 2 complete actions' ($null -ne $sv -and @($sv.actions).Count -eq 2 -and $sv.actions[0].text -eq 'Hello, world' -and $sv.actions[1].keys -eq 'tab')
        & $t 'the half-written action is never kept, done is false' ($sv.done -eq $false -and -not ($sv.actions | Where-Object { [string]$_.text -like 'half*' }) -and $sv.thought -eq 'fill form' -and $sv.budget -eq 1 -and $sv.memo -eq '[ ] a [ ] b')
        & $t 'a reply cut inside the FIRST action is refused (58.0 asks again)' ($null -eq (CU-Parse '{"thought":"t","actions":[{"a":"b_type","id":4,"text":"unfin'))
        & $t 'a complete action without "a" is refused' ($null -eq (CU-Parse '{"thought":"t","actions":[{"id":4},{"a":"key","keys":"x"'))
        & $t 'braces and quotes inside a typed text do not confuse the scan' ($(CU-Parse '{"actions":[{"a":"type","text":"}],{\"x\":1"},{"a":"wait","s":1},{"a":"typ').actions.Count -eq 2)
        $py = CU-Parse '{"thought":"t","actions":[{"a":"b_type","id":3,"text":"True and None","enter":True}],"done":False}'
        & $t 'Python True/False/None is read, typed text untouched' ($null -ne $py -and $py.done -eq $false -and $py.actions[0].enter -eq $true -and $py.actions[0].text -eq 'True and None')
        $c.Lat.Clear(); $c.TmoMin = 60
        & $t 'first-try cut is 60 s with no history' ((CU61-Timeout 'DeepSeek' 120) -eq 60)
        foreach ($m in 1..17) { $c.Lat.Add(4000) }; foreach ($m in 1..3) { $c.Lat.Add(40000) }
        & $t 'a fast median does not hide a slow tail (p90 rule: 4 s median alone would cut at 60 s)' ((CU61-Timeout 'DeepSeek' 120) -eq 120)
        $c.Lat.Clear()
        & $t 'thinking calls and other services keep their timeout' ((CU61-Timeout 'DeepSeek' 300) -eq 300 -and (CU61-Timeout 'EYES' 120) -eq 120)
        foreach ($m in 20000, 20000, 20000) { $c.Lat.Add($m) }
        & $t 'cut grows with slow history (5 x median + 30 s)' ((CU61-Timeout 'DeepSeek' 120) -eq 120)
        $c.Lat.Clear()
        # real loopback server: 503, 429 (Retry-After 0), a silent stream, then a good answer
        $lt = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0); $lt.Start(); $port = $lt.LocalEndpoint.Port; $lt.Stop()
        $srv = {
            param($port, $plan)
            $l = [Net.HttpListener]::new(); $l.Prefixes.Add("http://127.0.0.1:$port/"); $l.Start(); $n = 0
            try {
                while ($n -lt $plan.Count) {
                    $ctx = $l.GetContext(); $s = $plan[$n]; $n++
                    try {
                        if ($s -eq 'hang') { Start-Sleep -Milliseconds 1700 }
                        $code = if ($s -in '503', '429') { [int]$s } else { 200 }
                        if ($s -eq '429') { $ctx.Response.Headers['Retry-After'] = '0' }
                        $b = [Text.Encoding]::UTF8.GetBytes('{"n":' + $n + '}'); $ctx.Response.StatusCode = $code; $ctx.Response.ContentLength64 = $b.Length
                        $ctx.Response.OutputStream.Write($b, 0, $b.Length); $ctx.Response.Close()
                    } catch { }
                }
            } finally { $l.Stop() }
        }
        $ps = [powershell]::Create(); [void]$ps.AddScript($srv).AddArgument($port).AddArgument(@('503', '429', 'hang', '200')); $h = $ps.BeginInvoke()
        try {
            $up = $false; for ($k = 0; $k -lt 40 -and -not $up; $k++) { try { $tc = [Net.Sockets.TcpClient]::new('127.0.0.1', $port); $tc.Dispose(); $up = $true } catch { Start-Sleep -Milliseconds 100 } }
            & $t 'loopback server is up' $up
            $c.TmoMin = 1
            $mk = { [Net.Http.StringContent]::new('{}', [Text.Encoding]::UTF8, 'application/json') }
            $sw = [Diagnostics.Stopwatch]::StartNew()
            $r = CU-Post "http://127.0.0.1:$port/chat/completions" 'k' $mk 'DeepSeek' 6 360 120
            $sw.Stop()
            & $t ('503 -> 429 -> silent stream -> 200 recovered in {0:0.0} s (58.0 needs 15 s or more here)' -f $sw.Elapsed.TotalSeconds) ($r.Code -eq 200 -and $r.Text -match '"n":4')
            & $t 'recovery took under 7 s' ($sw.Elapsed.TotalSeconds -lt 7)
            & $t 'the silent stream was cut by the first-try limit' ($c.Hung -ge 1)
        } finally { try { $ps.Stop() } catch { }; $ps.Dispose() }
        $c.On = $false
        & $t 'CU61 off passes parse straight to 58.0' ($null -ne (CU-Parse '{"a":1}'))
    } catch { & $t ('self-test crashed: ' + $_.Exception.Message) $false }
    finally {
        $c.On = $save.On; $c.Calls = $save.Calls; $c.Ms = $save.Ms; $c.Max = $save.Max; $c.Retry = $save.Retry; $c.Hung = $save.Hung; $c.Norm = $save.Norm; $c.TmoMin = $save.TmoMin
        $c.Lat.Clear(); foreach ($m in $save.Lat) { $c.Lat.Add([int]$m) }
    }
    $ok = $script:C61T.Ok; $bad = $script:C61T.Bad
    CU-Say ('  CU 61.0 self-test: {0} passed, {1} failed' -f $ok, $bad) $(if ($bad) { 'Red' } else { 'Green' })
    return ($bad -eq 0)
}
function CU61-Cmd([string]$line) {
    $p = @($line.Trim() -split '\s+')
    if ($p[0] -eq '/test61') { [void](CU61-SelfTest); return }
    $sub = if ($p.Count -gt 1) { $p[1].ToLowerInvariant() } else { 'status' }
    switch ($sub) {
        'off' { $script:C61.On = $false; CU-Say '  CU61: off for this session (pass-through to 58.0).' 'Yellow' }
        'on' { $script:C61.On = $true; CU-Say '  CU61: on.' 'Green' }
        'test' { [void](CU61-SelfTest) }
        default { CU61-Status }
    }
}
function CUV-ReadTask {
    while ($true) {
        $line = & $script:C61O['CUV-ReadTask']
        if ($line -and $line -match '^/(cu61|test61)(\s|$)') { try { CU61-Cmd $line } catch { CU-Say ('  cu61: ' + $_.Exception.Message) 'Red' }; continue }
        return $line
    }
}
try { Write-Host '  CU 61.0 layer: faster model retries, silent-stream cut, strict + salvaging plan reading, grounded-action discipline   (/cu61, /test61, CU61=off)' -ForegroundColor Cyan } catch { }
'@
if ($env:CU61 -ne 'off' -and $env:CU60 -ne 'off') {
    try { . ([scriptblock]::Create($xyLayer.Replace("`r`n", "`n"))) }
    catch {
        if ($script:C61) { $script:C61.On = $false }
        Write-Host ('  CU 61.0 层没有启用，已退回 58.1：' + $_.Exception.Message) -ForegroundColor Yellow
    }
}
# 自检模式：$env:CU61_TEST=1 → 只跑 CU 61.0 的自检（本机回环假服务器，不碰桌面、不开浏览器），然后退出
if ($env:CU61_TEST -eq '1') {
    if ($script:C61 -and $script:C61.On) { $xyOk = @(CU61-SelfTest)[-1]; exit $(if ($xyOk) { 0 } else { 1 }) }
    Write-Host '  CU 61.0 层未启用，无法自检。' -ForegroundColor Yellow; exit 1
}
$xyCode = CU45-NewCode
$xyIPs = @([Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() | Where-Object { $_.OperationalStatus -eq 'Up' } | ForEach-Object { $_.GetIPProperties().UnicastAddresses } | Where-Object { $_.Address.AddressFamily -eq 'InterNetwork' -and $_.Address.IPAddressToString -match '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)' } | ForEach-Object { $_.Address.IPAddressToString })
$xyNonce = CU44-Hex 32
$xyPage = @'
<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>星驿 · 集群配置</title>
<style>body{background:#080f1e;color:#eef5ff;font:16px/1.65 system-ui;margin:6vh auto;max-width:520px;padding:20px}form{padding:30px;background:#101c31;border:1px solid #263859;border-radius:20px}small,p{color:#a3b7d4}b{color:#64dffd}input:not([type=checkbox]),button{box-sizing:border-box;width:100%;padding:14px;margin:9px 0 18px;border:1px solid #355074;border-radius:10px;background:#081222;color:white;font-size:16px}button{background:#2563eb;cursor:pointer}button:disabled{opacity:.5}#roles{display:flex;gap:12px}#roles button{background:#172641}#roles .on{background:#163566;border-color:#4892ff}output{color:#78eecc;display:block;white-space:pre-line}</style>
<form id="setup" autocomplete="off"><b>星驿 / XINGYI　·　CU 61.0</b><h1>配置这台电脑</h1>
<div id="roles"><button type="button" class="on">主机 · 分配任务</button><button type="button">从机 · 执行任务</button></div>
<section id="primary">主机地址　<b>__IPS__</b><p>本次配对码　<b id="secret">读取中…</b><br>请私下交给从机用户，启动后再加入。每次启动生成新码。</p></section>
<section id="worker" hidden>主机局域网 IPv4<input id="ip" placeholder="192.168.1.10">配对码<input id="pair" placeholder="XXXX-XXXX-XXXX"></section>
本机 DeepSeek API Key<input id="api" type="password" autocomplete="new-password" placeholder="__KEY__">
<small>使用原引擎的本机密钥保存设置，不通过聊天发送。只在可信专用网络中配对。</small><p><label><input id="agree" type="checkbox" required> 我授权此集群在从机桌面执行任务，已核对设备。</label></p>
<button id="go">启动主机</button><output id="msg"></output></form>
<script>
const el=id=>document.getElementById(id), token=location.hash.slice(1);history.replaceState(null,'','/');let slave=false;
el('go').disabled=true;
fetch('/pair',{method:'POST',headers:{'X-Xingyi':token}}).then(async r=>{if(!r.ok)throw Error();el('secret').textContent=await r.text();el('go').disabled=false}).catch(()=>el('msg').value='启动链接已失效，请重启启动器。');
document.querySelectorAll('#roles button').forEach((b,i)=>b.onclick=()=>{slave=!!i;el('primary').hidden=slave;el('worker').hidden=!slave;el('go').textContent=slave?'加入主机':'启动主机';el('agree').checked=false;document.querySelector('#roles .on').classList.remove('on');b.classList.add('on')});
el('setup').onsubmit=async e=>{e.preventDefault();el('go').disabled=true;el('msg').value='正在启动原版 CU 引擎…';try{
const r=await fetch('/start',{method:'POST',headers:{'Content-Type':'application/json','X-Xingyi':token},body:JSON.stringify({role:slave?'slave':'master',ip:el('ip').value.trim(),pair:el('pair').value,key:el('api').value.trim(),agree:el('agree').checked})});
const text=await r.text();if(!r.ok)throw Error(text);el('api').value='';location.replace(text)
}catch(err){el('msg').value=err.message+'（如已关闭或刷新页面，请重启启动器）';el('go').disabled=false}};
</script></html>
'@
$xyHint = if ($script:Key) { '留空使用本机已有密钥' } else { 'sk-…（必填）' }
$xyPage = $xyPage.Replace('__IPS__',($xyIPs -join ' / ')).Replace('__KEY__',$xyHint)

# 面板只在本机内存中注入，原版 HTML 文件不变
$xyPanel = @'
<script>
(()=>{
let token=new URLSearchParams(location.hash.slice(1)).get('cu')?.split('.')[1];
try {token ||= JSON.parse(sessionStorage.getItem('xy.deck')||'null')?.token} catch {}
if(!/^[a-f0-9]{48}$/.test(token||''))return;
addEventListener('DOMContentLoaded',()=>{
const box=document.createElement('aside');document.body.append(box);box.style='position:fixed;right:16px;top:16px;z-index:2147483646';const root=box.attachShadow({mode:'closed'});
root.innerHTML=`<style>details{font:15px/1.65 system-ui;background:#101d32;color:#ecf5ff;border:1px solid #416089;padding:15px;border-radius:14px;max-width:min(385px,80vw);max-height:80vh;overflow:auto}summary,button{cursor:pointer;color:#7bdcff}pre{white-space:pre-wrap;overflow-wrap:anywhere;max-height:175px;overflow:auto}textarea,button{padding:10px;border-radius:8px;background:#203454;color:white;border:1px solid #385674}textarea{box-sizing:border-box;width:100%}button:disabled{opacity:.5}button:first-of-type{background:#2563eb}</style><details open><summary>星驿 · 任务调度　（点击收起）</summary><pre id="state">等待本机连接…</pre><div hidden><textarea placeholder="输入要分配给从机的任务" rows="3" maxlength="3000"></textarea><button disabled>分配任务</button> <button>停止当前任务</button></div><pre id="log"></pre></details>`;
const q=s=>root.querySelector(s),state=q('#state'),log=q('#log'),send=q('button'),input=q('textarea');let ready=false,pending=false,last=0;
function note(t){log.textContent=(t+'\n'+log.textContent).slice(0,3500)}
const stream=new EventSource('/cu/events?t='+token+'&since=0');
stream.onerror=()=>{ready=false;send.disabled=true;state.textContent='本机连接中断，正在重连…'};
stream.onmessage=e=>{const ev=JSON.parse(e.data);if(ev.k==='cluster'){
 const s=JSON.parse(ev.t),main=s.role==='master',nodes=s.slaves||[];last=Date.now();q('div').hidden=!main;
 ready=main&&nodes.some(n=>n.alive&&n.key);send.disabled=!ready||pending;
 state.textContent=main?'主机 · '+s.ip+'\n'+(nodes.map(n=>n.name+'　'+(!n.alive?'离线':!n.key?'缺少密钥':n.busy?'执行中':'就绪')).join('\n')||'等待从机加入 · 请核对 IP 和配对码'):'从机 · '+(s.master.connected?'已连接 '+s.master.name:'未连接 '+(s.master.fault||'正在重试，请核对 IP、配对码和防火墙'));
 }else if(['task','line','error','say'].includes(ev.k)&&ev.t)note(ev.t)};
setInterval(()=>{if(last&&Date.now()-last>25000){send.disabled=true;ready=false;state.textContent='等待最新集群状态…'}},3000);
async function post(path,data){const r=await fetch('/cu/'+path+'?t='+token,{method:'POST',headers:{'Content-Type':'text/plain;charset=UTF-8'},body:JSON.stringify(data)});const j=await r.json();if(!r.ok||!j.ok)throw Error(j.error||'请求被拒绝')}
send.onclick=async()=>{const text=input.value.trim();if(!ready||pending)return;if(!text||text.startsWith('/'))return note('请填写普通任务，不要输入命令');pending=send.disabled=true;try{await post('cmd',{text,from:'host',name:'本机'});input.value='';note('已提交，等待引擎反馈')}catch(e){note(e.message)}finally{pending=false;send.disabled=!ready}};
q('button:last-child').onclick=()=>post('stop',{}).then(()=>note('已请求停止，需核对从机状态')).catch(e=>note(e.message));
});})();
</script>
'@
function Send-Xy($ctx,$status,$text,$mime='text/plain') {
    $resp=$ctx.Response
    $resp.StatusCode=$status
    $resp.ContentType="$mime; charset=utf-8"
    $resp.Headers['Cache-Control']='no-store'
    $resp.Headers['Referrer-Policy']='no-referrer'
    $resp.Headers['Content-Security-Policy']="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"
    $resp.Close([Text.Encoding]::UTF8.GetBytes([string]$text),$false)
}
# 随机端口被占用时换端口重试（原来只试一次，撞上就直接报错）
$xyServer=$null;$xyOrigin=''
foreach ($xyTry in 1..8) {
    $xyOrigin='http://127.0.0.1:'+(Get-Random -Minimum 22000 -Maximum 48000)
    $xyProbe=[Net.HttpListener]::new(); $xyProbe.Prefixes.Add("$xyOrigin/")
    try { $xyProbe.Start(); $xyProbe.Stop(); $xyProbe.Close(); $xyServer=[Net.HttpListener]::new(); $xyServer.Prefixes.Add("$xyOrigin/"); break } catch { try { $xyProbe.Close() } catch {} }
}
if (!$xyServer) { throw '找不到可用的本机端口，请关闭占用端口的程序后重试。' }
$script:xyPending=$null
$script:xyReady=$false
try {
    $xyServer.Start()
    Start-Process "$xyOrigin/#$xyNonce"
    while (!$script:xyPending) {
        $ctx=$xyServer.GetContext(); $req=$ctx.Request
        if ($req.HttpMethod -eq 'GET' -and $req.RawUrl -eq '/') {
            if ($req.Headers['Sec-Fetch-Site'] -notin @('none','same-origin',$null)) { Send-Xy $ctx 403 '禁止跨站访问'; continue }
            Send-Xy $ctx 200 $xyPage 'text/html'; continue
        }
        if ($req.HttpMethod -eq 'POST' -and $req.RawUrl -eq '/pair' -and $req.Headers['Origin'] -ceq $xyOrigin -and $req.Headers['X-Xingyi'] -ceq $xyNonce) {
            Send-Xy $ctx 200 $xyCode; continue
        }
        if ($req.HttpMethod -ne 'POST' -or $req.RawUrl -ne '/start' -or $req.Headers['Origin'] -cne $xyOrigin -or $req.Headers['X-Xingyi'] -cne $xyNonce -or $req.ContentLength64 -lt 1 -or $req.ContentLength64 -gt 4096) { Send-Xy $ctx 403 '无效请求'; continue }
        try { $data=([IO.StreamReader]::new($req.InputStream)).ReadToEnd() | ConvertFrom-Json -ErrorAction Stop } catch { Send-Xy $ctx 400 '格式错误'; continue }
        if ($data.role -cnotin @('master','slave') -or $data.agree -ne $true) { Send-Xy $ctx 400 '请选择角色并确认授权'; continue }
        if ((!$data.key -and !$script:Key) -or ($data.key -and $data.key -notmatch '^sk-[a-zA-Z0-9_-]{12,200}$')) { Send-Xy $ctx 400 '请检查本机 DeepSeek 密钥格式'; continue }
        $xyRole=[string]$data.role
        if ($xyRole -eq 'slave') {
            $addr=$null
            if ($data.ip -notmatch '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)' -or ![Net.IPAddress]::TryParse([string]$data.ip,[ref]$addr) -or $addr.ToString() -ne $data.ip) { Send-Xy $ctx 400 '请输入主机的局域网 IPv4 地址'; continue }
            $pair=([string]$data.pair -replace '[-\s]','').ToUpperInvariant()
            if ($pair -notmatch '^[A-Z2-9]{12}$') { Send-Xy $ctx 400 '配对码须为 12 位'; continue }
            $xyCode=$pair.Insert(8,'-').Insert(4,'-')
            $env:CU45_MASTER=$data.ip+':17346'
        } else { $env:CU45_MASTER=$null }
        if ($data.key) { $script:Key=[string]$data.key; $data.key=$null; CU-KeySave }
        $script:VlmAsked=$true
        $env:CU45_ROLE=$xyRole
        $script:xyPending=$ctx
    }
    # 仅在引擎启动过程中传递配对码
    $script:xyBoot=${function:CU45-Boot}
    function CU45-Boot {
        $env:CU45_PAIR=$xyCode
        try { & $script:xyBoot } finally { Remove-Item Env:CU45_PAIR -ErrorAction SilentlyContinue }
    }
    $script:xyOpen=${function:CU44-Open}
    function CU44-Open([string]$url) {
        if (!$script:xyPending) { & $script:xyOpen $url; return }
        if ($url -notmatch '^http://127\.0\.0\.1:\d+/#cu=' -or $script:C45.Role -ne $xyRole -or ($xyRole -eq 'master' -and (!(CU58-Active) -or $script:C45.Hub.Port -ne 17346))) {
            Send-Xy $script:xyPending 503 '启动失败，请关闭旧 CU、检查 17346 端口后重新启动。'
            $script:xyPending=$null; throw '引擎或调度状态不正确'
        }
        $bridge=$script:C44.Br
        $html=[Text.Encoding]::UTF8.GetString($bridge.Html)
        $bridge.Html=[Text.Encoding]::UTF8.GetBytes($html.Replace('</head>',($xyPanel+'</head>')))
        Send-Xy $script:xyPending 200 $url
        $script:xyPending=$null
        $xyServer.Stop()
        $script:xyReady=$true
    }
    $script:xyRead=${function:CUV-ReadTask}
    function CUV-ReadTask {
        if (!$script:xyReady -or !$script:C44.Br) { throw '本机网页桥未就绪，请重启。' }
        $line=& $script:xyRead
        if ($xyRole -eq 'master' -and !(CU58-Active)) { throw '调度模式已退出，停止接收任务。' }
        return $line
    }
    Start-CU
} finally {
    if ($script:xyPending) { try { Send-Xy $script:xyPending 503 '启动未完成，请检查引擎和端口。' } catch {} }
    $xyServer.Close()
}
