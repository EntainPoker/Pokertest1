# Apply the 25 Nov 2026 ServiceNow hand-refresh to build-com-dashboard.ps1.
# Updates $snAsOf, rebuilds $snOpsData from the live no-Jira cross-check, and
# adds the ServiceNow priorities for backlog INCs that had none.
$ErrorActionPreference = 'Stop'
$target = "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\build-com-dashboard.ps1"
$bak = "$target.bak-25Nov"
Copy-Item $target $bak -Force
Write-Output "backup: $bak"

$raw = [IO.File]::ReadAllText($target)
$orig = $raw

# --- 1) as-of date -----------------------------------------------------------
$raw = $raw -replace '\$snAsOf = "12 Nov 2026"', '$snAsOf = "25 Nov 2026"'

# --- 2) $snOpsData: active Poker INCs with no Jira ---------------------------
# Derived 25 Nov 2026 from ServiceNow (167 active LO-Poker / LO-US POKER CLIENT
# incidents, 53 of them with no POK Jira ticket) filtered to .COM squad members,
# the two who moved to iPoker, Ramesh Sriramula's portal rows and the
# unassigned .COM-label items. Sorted by priority.
$newRows = @'
$snOpsData = @(
    # --- Cross-check 25 Nov 2026: active in ServiceNow, no POK Jira ticket ---
    @{ INC="INC2505773"; Desc="partypoker.com Brazil users are not able to login and download the app"; Pri="P3"; Status="New"; Assignee="Unassigned"; Sub="Account.Web"; Com=$true }
    @{ INC="INC2501650"; Desc="PartyPoker Site Crash and Service Disruption Process"; Pri="P3"; Status="New"; Assignee="Unassigned"; Sub="Poker.Frontend"; Com=$true }
    @{ INC="INC2476758"; Desc="iPoker/Portal: Players facing login issue related to PartyPoker.es desktop app"; Pri="P3"; Status="Resolved"; Assignee="Ramesh Sriramula"; Sub="" }
    @{ INC="INC2385947"; Desc="iPoker/Portal: pp_Morkwa555 has issues with the tickets section on the phone app"; Pri="P4"; Status="In progress"; Assignee="Ramesh Sriramula"; Sub="" }
    @{ INC="INC2546581"; Desc="PEG ALERT::R5003::Application Not running::ie1p1xrpgs049.ie01.bpty"; Pri="P4"; Status="New"; Assignee="Unassigned"; Sub="" }
    @{ INC="INC2186045"; Desc="INTON2024PT: Unsupported JBoss Web Server"; Pri="P5"; Status="Awaiting"; Assignee="Vithal Mavuluri"; Sub="" }
    @{ INC="INC2333312"; Desc="[Claranet] Unsupported Server Software"; Pri="P5"; Status="Awaiting"; Assignee="Vithal Mavuluri"; Sub="" }
    @{ INC="INC2485812"; Desc="Insecure App Transport Security (ATS)"; Pri="P5"; Status="In progress"; Assignee="Simhadri Madhavi"; Sub="" }
    @{ INC="INC2456624"; Desc="iPoker/Portal: Remember Me login feature not functioning correctly"; Pri="P5"; Status="In progress"; Assignee="Ramesh Sriramula"; Sub="" }
    @{ INC="INC2485319"; Desc="iPoker/Portal: fr_Voodoomamajujuu 2 steps verification"; Pri="P5"; Status="In progress"; Assignee="Ramesh Sriramula"; Sub="Workplace.User.Account" }
    @{ INC="INC2479010"; Desc="Single player pp_TrishaM90 unable to view hand replays (PartyPoker.com)"; Pri="P5"; Status="New"; Assignee="Unassigned"; Sub="Account.Web"; Com=$true }
    @{ INC="INC2481132"; Desc="Poker process list data not available in whitepages since 2 Aug"; Pri="P5"; Status="New"; Assignee="Unassigned"; Sub="" }
    @{ INC="INC2485989"; Desc="Last Login missing on the PLP page, and the Sports tab opens in the browser instead of the client"; Pri="P5"; Status="Awaiting"; Assignee="Mahesh Eerla"; Sub="LO-US POKER CLIENT" }
    @{ INC="INC2527180"; Desc="iPoker/Portal: missing data on mygame (poker)"; Pri="P5"; Status="In progress"; Assignee="Mahesh Eerla"; Sub="" }
)
'@
$pattern = '(?s)\$snOpsData = @\(.*?\r?\n\)\r?\n'
if ($raw -notmatch $pattern) { Write-Error 'ABORT: could not find the $snOpsData block'; exit 1 }
$raw = [regex]::Replace($raw, $pattern, ($newRows -replace '\$','$$') + "`r`n", 1)

# --- 3) $snPriByInc: priorities for backlog INCs that had none ---------------
$additions = @'
    # --- added 25 Nov 2026: open backlog INCs that had no ServiceNow priority (all P4) ---
    "INC2496980"="P4"; "INC2499402"="P4"; "INC2500490"="P4"; "INC2506674"="P4"; "INC2507473"="P4"; "INC2513370"="P4"; "INC2516928"="P4";
    "INC2517906"="P4"; "INC2520097"="P4"; "INC2523964"="P4"; "INC2524770"="P4"; "INC2524854"="P4"; "INC2525430"="P4"; "INC2526967"="P4";
    "INC2528045"="P4"; "INC2529287"="P4"; "INC2532991"="P4"; "INC2533338"="P4"; "INC2534264"="P4"; "INC2534559"="P4"; "INC2534651"="P4";
    "INC2535810"="P4"; "INC2536629"="P4"; "INC2537377"="P4"; "INC2537666"="P4"; "INC2538770"="P4"; "INC2539973"="P4"; "INC2540587"="P4";
    "INC2540924"="P4"; "INC2540935"="P4"; "INC2542572"="P4"; "INC2543405"="P4"; "INC2543858"="P4"; "INC2543970"="P4"; "INC2544160"="P4";
    "INC2544171"="P4"; "INC2544947"="P4"; "INC2546879"="P4"
'@
$anchor = '    "INC2477084"="P4"; "INC2489747"="P4"'
if ($raw -notmatch [regex]::Escape($anchor)) { Write-Error 'ABORT: could not find the $snPriByInc anchor line'; exit 1 }
$raw = $raw.Replace($anchor, $anchor + ";`r`n" + $additions)

if ($raw -eq $orig) { Write-Error 'ABORT: nothing changed'; exit 1 }
[IO.File]::WriteAllText($target, $raw)

# --- verify ------------------------------------------------------------------
$chk = [IO.File]::ReadAllText($target)
Write-Output ("snAsOf 25 Nov : {0}" -f ($chk -match '\$snAsOf = "25 Nov 2026"'))
Write-Output ("snOpsData rows: {0}" -f ([regex]::Matches([regex]::Match($chk,'(?s)\$snOpsData = @\(.*?\r?\n\)').Value,'@\{ INC=').Count))
Write-Output ("priority map   : {0} INCs" -f ([regex]::Matches($chk,'"INC\d{7}"=').Count))
$err = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($target, [ref]$null, [ref]$err)
if ($err -and $err.Count) { Write-Output "SYNTAX ERRORS: $($err.Count)"; $err | Select-Object -First 5 | ForEach-Object { "  $($_.Message) (line $($_.Extent.StartLineNumber))" } }
else { Write-Output 'syntax: OK' }
