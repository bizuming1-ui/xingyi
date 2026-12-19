# CU 56.4 | Computer Use · Xingyi
# 增量汇总长任务、保留近期证据、禁止本地语音回退

function CUS-Engine {
    if ($script:Say.Engine -eq 'mock') { return @{ Kind = 'mock'; Name = 'mock' } }
    if ($script:Say.Engine -eq 'off' -or $env:CU54_VOICE -eq 'off') { return $null }
    try {
        if (-not (CU54-Allowed)) { return $null }
        try { CUA-Tick } catch { }
        if ($script:CukBridge) { CUK-Rescue }
        if ($script:Cuk.Enabled -and $script:CukBridge -and
            $script:CukEng.Kind -eq 'kaggle' -and (CU54-Allowed)) {
            return $script:CukEng
        }
    } catch { return $null }
    return $null
}
if ($script:C53) { $script:C53.Strict = $true }
function CU53-SetStrict([string]$v) {
    CU-Say '  CU 56.4: clone only is locked. No bridge = text only.' 'Yellow'
}
function CUS-NoVoiceHint {
    if (-not $script:CU564Hint) {
        $script:CU564Hint = $true
        Write-Host '  CU 56.4: clone unavailable. Text only. Check /kaggle status.' -ForegroundColor Yellow
    }
}

# Each task has its own List[string]. Process each evicted step only once.
function CU-Earlier($prog) {
    if ($prog -isnot [Collections.Generic.List[string]]) { return (& $script:CU564Earlier $prog) }
    $m = $script:CU564Window
    if (-not [object]::ReferenceEquals($m.List, $prog)) {
        $m = @{ List = $prog; Count = 0; Failed = 0; First = ''; Actions = @{};
                Why = [Collections.Generic.Queue[string]]::new(); Summary = '' }
        $script:CU564Window = $m
    }
    $drop = $prog.Count - 40
    if ($drop -gt 0) {
        for ($i = 0; $i -lt $drop; $i++) {
            $line = $prog[$i]
            if ($m.Count -eq 0) { $m.First = CU-Cut $line 70 }
            $m.Count++
            if ($line -match 'FAILED') {
                $m.Failed++
                if ($m.Why.Count -ge 3) { [void]$m.Why.Dequeue() }
                $m.Why.Enqueue((CU-Cut $line 90))
            }
            if ($line -match '\[([^\]]+)\]\s+(?:FAILED|ok)$') {
                foreach ($a in ($Matches[1] -split ',')) {
                    if ($m.Actions.ContainsKey($a) -or $m.Actions.Count -lt 128) { $m.Actions[$a]++ }
                }
            }
        }
        $prog.RemoveRange(0, $drop)
        $top = @($m.Actions.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Key)x$($_.Value)" })
        $m.Summary = "(+$($m.Count) archived; $($m.Failed) failed; mostly $($top -join ' '); first: $($m.First); latest failures: $($m.Why -join ' // '))`n"
    }
    if ($m.LastSize -ne $prog.Count -or $drop -gt 0 -or $null -eq $m.View) {
        $m.View = $m.Summary + (& $script:CU564Earlier $prog)
        $m.LastSize = $prog.Count
    }
    return $m.View
}
