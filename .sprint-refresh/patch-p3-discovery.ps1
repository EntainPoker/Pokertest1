# Replaces the live P3 discovery block in build-com-dashboard.ps1:
#  - search floor moves from 14 Oct 2026 back to Sprint 7's start
#  - a ticket is placed in the .COM sprint it was WORKED in
#  - a known INC counts again when re-raised into a later sprint
$ErrorActionPreference = 'Stop'
$p = "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\build-com-dashboard.ps1"
$old = [IO.File]::ReadAllLines($p)
if ($old[3093] -notmatch 'NEW P3s found live' -or $old[3096] -notmatch '2026-10-14' -or $old[3101] -notmatch 'ledgerIncs.ContainsKey') {
  Write-Error 'ABORT: block not where expected'; exit 1
}

$q = [char]39   # single quote
$mid = New-Object System.Collections.Generic.List[string]
$mid.Add('# NEW P3s found live: "P3" in a .COM ticket title (team or .COM sprint). The floor is Sprint 7 start so the')
$mid.Add('# whole averaged window is searched. A known INC counts again only if it was RE-RAISED into a later sprint.')
$mid.Add('$everP3New = @()')
$mid.Add('try {')
$mid.Add('    $p3Jql = ' + $q + 'project = POK AND summary ~ "P3" AND created >= "2026-04-01" AND ("Assigned Team" = "POK>.com Poker"' + $q + ' + $(if ($comSprintIdList) { " OR sprint in ($comSprintIdList)" } else { "" }) + ' + $q + ')' + $q)
$mid.Add('    $np3 = Invoke-JiraSearch $p3Jql @("summary","created","customfield_10020")')
$mid.Add('    $seenNp3 = @{}')
$mid.Add('    foreach ($it in @($np3)) {')
$mid.Add('        if ($it.fields.summary -notmatch ' + $q + '\bP3\b' + $q + ') { continue }')
$mid.Add('        $mm = [regex]::Match($it.fields.summary, "INC\d+"); if (-not $mm.Success) { continue }')
$mid.Add('        $incNo = $mm.Value')
$mid.Add('        # Sprint it was worked in: highest .COM sprint on the ticket, else the sprint its creation date falls in.')
$mid.Add('        $snWorked = 0')
$mid.Add('        foreach ($sp in @($it.fields.customfield_10020)) {')
$mid.Add('            if ($sp -and $sp.name -match ' + $q + '^\s*\.COM' + $q + ' -and $sp.name -match ' + $q + 'sprint\s*(\d+)' + $q + ') {')
$mid.Add('                $cand = [int]$matches[1]; if ($cand -gt $snWorked) { $snWorked = $cand }')
$mid.Add('            }')
$mid.Add('        }')
$mid.Add('        if (-not $snWorked) { $snWorked = Get-SprintNForDate $it.fields.created }')
$mid.Add('        $dedupe = "$incNo|$snWorked"')
$mid.Add('        if ($seenNp3.ContainsKey($dedupe)) { continue }')
$mid.Add('        $p3Desc = ($it.fields.summary -replace ' + $q + '^\s*INC\d+\s*-\s*P3\s*-\s*' + $q + ', ' + $q + $q + ')')
$mid.Add('        if ($ledgerIncs.ContainsKey($incNo)) {')
$mid.Add('            # Already known. Count again only when re-raised into a later sprint.')
$mid.Add('            $maxS = (@(@($p3Ledger | Where-Object { $_.INC -eq $incNo } | ForEach-Object { $_.S }) + 0) | Measure-Object -Maximum).Maximum')
$mid.Add('            if ($snWorked -le $maxS) { continue }')
$mid.Add('            $seenNp3[$dedupe] = $true')
$mid.Add('            $p3Ledger += @{ INC=$incNo; S=$snWorked; Raised=([datetime]$it.fields.created).ToString("dd MMM yyyy"); Note="re-raised, worked as $($it.key)"; Desc="$p3Desc (re-raised)" }')
$mid.Add('            continue')
$mid.Add('        }')
$mid.Add('        $seenNp3[$dedupe] = $true; $everP3New += $incNo')
$mid.Add('        $p3Ledger += @{ INC=$incNo; S=$snWorked; Raised=([datetime]$it.fields.created).ToString("dd MMM yyyy"); Note="found live ($($it.key))"; Desc=$p3Desc }')

$out = New-Object System.Collections.Generic.List[string]
foreach ($l in $old[0..3092]) { $out.Add($l) }
foreach ($l in $mid) { $out.Add($l) }
foreach ($l in $old[3104..($old.Count-1)]) { $out.Add($l) }
[IO.File]::WriteAllLines($p, $out.ToArray())

$err = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($p, [ref]$null, [ref]$err)
if ($err -and $err.Count) {
  Write-Output "SYNTAX ERRORS: $($err.Count)"
  $err | Select-Object -First 5 | ForEach-Object { "  line $($_.Extent.StartLineNumber): $($_.Message)" }
} else { Write-Output 'syntax: OK' }
$txt = [IO.File]::ReadAllText($p)
Write-Output ("lines: {0}" -f ([IO.File]::ReadAllLines($p)).Count)
Write-Output ("re-raise logic present: {0}" -f $txt.Contains('re-raised, worked as'))
Write-Output ("old floor gone: {0}" -f (-not $txt.Contains('created >= "2026-10-14"')))
