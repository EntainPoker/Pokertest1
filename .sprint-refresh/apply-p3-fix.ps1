# P3 ledger fix, 25 Nov 2026.
#
# 1. A P3 that is RE-RAISED and worked again in a later sprint now counts as a
#    second P3 event in that later sprint. POK-46257 (INC2460480) is the case
#    that exposed this: raised in Sprint 15, re-raised and closed in Sprint 22,
#    but counted once in Sprint 15, so Sprint 22 showed zero P3s.
# 2. Live P3 discovery no longer starts at 14 Oct 2026 and no longer discards a
#    ticket just because its INC is already known, so re-raises are picked up
#    automatically on every refresh.
# 3. INC2523600 added to the not-counted list for a .COM call (PartyCasino label).
$ErrorActionPreference = 'Stop'
$target = "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\build-com-dashboard.ps1"
Copy-Item $target "$target.bak-25Nov-p3" -Force
Write-Output "backup: $target.bak-25Nov-p3"
$raw = [IO.File]::ReadAllText($target)
$orig = $raw

# --- 1) hand-verified re-raise entry ----------------------------------------
$anchor1 = '    @{ INC="INC2460480"; S=15; Raised="04 Aug 2026"; Note="re-raised as POK-46257 in Sprint 22"; Desc="Poker hand histories are missing" }'
if (-not $raw.Contains($anchor1)) { Write-Error 'ABORT: INC2460480 ledger line not found'; exit 1 }
$replace1 = $anchor1 + "`r`n" + '    @{ INC="INC2460480"; S=22; Raised="11 Nov 2026"; Note="re-raise of the Sprint 15 P3, worked as POK-46257"; Desc="Poker hand histories are missing (re-raised)" }'
$raw = $raw.Replace($anchor1, $replace1)

# --- 2) not-counted addition -------------------------------------------------
$anchor2 = '    @{ INC="INC2514593"; S=20; Raised="13 Oct 2026"; Note="In progress; worked via POK-46256"; Desc="Google reCAPTCHA on iOS &amp; Android Poker native clients" }'
if (-not $raw.Contains($anchor2)) { Write-Error 'ABORT: p3NotCounted anchor not found'; exit 1 }
$replace2 = $anchor2 + "`r`n" + '    @{ INC="INC2523600"; S=21; Raised="24 Oct 2026"; Note="New; PartyCasino.com label &ndash; confirm if .COM Poker"; Desc="Players cannot open their cases from the Party Cases promo" }'
$raw = $raw.Replace($anchor2, $replace2)

# --- 3) discovery pass: earlier floor + re-raise detection -------------------
$oldPull = @'
    $np3 = Invoke-JiraSearch ('project = POK AND summary ~ "P3" AND created >= "2026-10-14" AND ("Assigned Team" = "POK>.com Poker"' + $(if ($comSprintIdList) { " OR sprint in ($comSprintIdList)" } else { "" }) + ')') @("summary","created")
    $seenNp3 = @{}
    foreach ($it in @($np3)) {
        if ($it.fields.summary -notmatch '\bP3\b') { continue }
        $mm = [regex]::Match($it.fields.summary, "INC\d+"); if (-not $mm.Success) { continue }
        if ($ledgerIncs.ContainsKey($mm.Value) -or $seenNp3.ContainsKey($mm.Value)) { continue }
        $seenNp3[$mm.Value] = $true; $everP3New += $mm.Value
        $p3Ledger += @{ INC=$mm.Value; S=(Get-SprintNForDate $it.fields.created); Raised=([datetime]$it.fields.created).ToString("dd MMM yyyy"); Note="found live ($($it.key))"; Desc=($it.fields.summary -replace '^\s*INC\d+\s*-\s*P3\s*-\s*', '') }
    }
'@
$newPull = @'
    # Floor is Sprint 7's start, not 14 Oct, so the whole averaged window is
    # searched. A ticket is placed in the .COM sprint it was worked in (highest
    # .COM sprint on the ticket), falling back to the sprint its creation date
    # lands in.
    $np3 = Invoke-JiraSearch ('project = POK AND summary ~ "P3" AND created >= "2026-04-01" AND ("Assigned Team" = "POK>.com Poker"' + $(if ($comSprintIdList) { " OR sprint in ($comSprintIdList)" } else { "" }) + ')') @("summary","created","customfield_10020")
    $seenNp3 = @{}
    foreach ($it in @($np3)) {
        if ($it.fields.summary -notmatch '\bP3\b') { continue }
        $mm = [regex]::Match($it.fields.summary, "INC\d+"); if (-not $mm.Success) { continue }
        $incNo = $mm.Value
        $snWorked = 0
        foreach ($sp in @($it.fields.customfield_10020)) {
            if ($sp -and $sp.name -match '^\s*\.COM' -and $sp.name -match 'sprint\s*(\d+)') {
                $cand = [int]$matches[1]; if ($cand -gt $snWorked) { $snWorked = $cand }
            }
        }
        if (-not $snWorked) { $snWorked = Get-SprintNForDate $it.fields.created }
        $dedupe = "$incNo|$snWorked"
        if ($seenNp3.ContainsKey($dedupe)) { continue }
        $desc = ($it.fields.summary -replace '^\s*INC\d+\s*-\s*P3\s*-\s*', '')
        if ($ledgerIncs.ContainsKey($incNo)) {
            # Known P3. Count it again only when it was re-raised and worked in a
            # LATER sprint than any entry already held for that INC.
            $maxS = (@(@($p3Ledger | Where-Object { $_.INC -eq $incNo } | ForEach-Object { $_.S }) + 0) | Measure-Object -Maximum).Maximum
            if ($snWorked -le $maxS) { continue }
            $seenNp3[$dedupe] = $true
            $p3Ledger += @{ INC=$incNo; S=$snWorked; Raised=([datetime]$it.fields.created).ToString("dd MMM yyyy"); Note="re-raised, worked as $($it.key)"; Desc="$desc (re-raised)" }
            continue
        }
        $seenNp3[$dedupe] = $true; $everP3New += $incNo
        $p3Ledger += @{ INC=$incNo; S=$snWorked; Raised=([datetime]$it.fields.created).ToString("dd MMM yyyy"); Note="found live ($($it.key))"; Desc=$desc }
    }
'@
if (-not $raw.Contains($oldPull)) { Write-Error 'ABORT: new-P3 discovery block not found'; exit 1 }
$raw = $raw.Replace($oldPull, $newPull)

# --- 4) explain the rule in the panel blurb ---------------------------------
$oldBlurb = 'P3s raised in the running Sprint $currentSprintN are listed but only counted once it closes.'
if ($raw.Contains($oldBlurb)) {
  $raw = $raw.Replace($oldBlurb, 'P3s raised in the running Sprint $currentSprintN are listed but only counted once it closes. A P3 that is <b>re-raised</b> and worked again in a later sprint counts once more in that sprint.')
} else {
  Write-Output 'NOTE: panel blurb not found, skipped (cosmetic only)'
}

if ($raw -eq $orig) { Write-Error 'ABORT: nothing changed'; exit 1 }
[IO.File]::WriteAllText($target, $raw)

$err = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($target, [ref]$null, [ref]$err)
if ($err -and $err.Count) { Write-Output "SYNTAX ERRORS: $($err.Count)"; $err | Select-Object -First 5 | ForEach-Object { "  $($_.Message) line $($_.Extent.StartLineNumber)" } }
else { Write-Output 'syntax: OK' }
$chk = [IO.File]::ReadAllText($target)
Write-Output ("ledger entries now : {0}" -f ([regex]::Matches([regex]::Match($chk,'(?s)\$p3Ledger = @\(.*?\r?\n\)').Value,'INC="INC\d+"').Count))
Write-Output ("not-counted now    : {0}" -f ([regex]::Matches([regex]::Match($chk,'(?s)\$p3NotCounted = @\(.*?\r?\n\)').Value,'INC="INC\d+"').Count))
