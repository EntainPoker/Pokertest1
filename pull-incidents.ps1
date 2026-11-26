# Poker Incident Report Builder v3
# LIVE Jira pull + Team-based categorisation + Misassignment detection
# ============================================================

# ============================================================
# CONFIGURATION
# ============================================================
$JIRA_BASE_URL = "https://entain.atlassian.net"
$JIRA_EMAIL = "lloyd.watts2@entaingroup.com"
# Token is read from token.txt (kept beside this script, NOT hardcoded)
$tokenFile = Join-Path $PSScriptRoot "token.txt"
if (Test-Path $tokenFile) { $JIRA_API_TOKEN = ([IO.File]::ReadAllText($tokenFile)).Trim() } else { Write-Host "ERROR: token.txt not found beside build-report.ps1. Create it containing your Jira API token." -ForegroundColor Red; exit 1 }
$ENABLE_OTHER_SQUADS_QUERY = $true

# ---- ServiceNow (live pull, same Basic-auth pattern as Jira) ----
# Secret is read from servicenow-secret.txt beside this script (NOT hardcoded).
# File should contain a SINGLE line: the account password OR an API key for
# basic auth against the Table API. Username is $SN_USER below.
# If the file is absent/empty, the script falls back to the static snapshot.
$SN_BASE_URL  = "https://entain.service-now.com"
$SN_USER      = "lloyd.watts2@entaingroup.com"
$snSecretFile = Join-Path $PSScriptRoot "servicenow-secret.txt"
$SERVICENOW_ENABLED = $false
$SN_SECRET = $null
if (Test-Path $snSecretFile) {
    $SN_SECRET = ([IO.File]::ReadAllText($snSecretFile)).Trim()
    if ($SN_SECRET) { $SERVICENOW_ENABLED = $true }
}

# Run log (timestamped, appended each run)
$logFile = Join-Path $PSScriptRoot "run-log.txt"
function Write-RunLog($msg) { Add-Content -Path $logFile -Value ((Get-Date).ToString("yyyy-MM-dd HH:mm:ss") + "  " + $msg) }

# Global auth header (used by sprint/agile calls outside Invoke-JiraSearch)
$auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${JIRA_EMAIL}:${JIRA_API_TOKEN}"))
$headers = @{ "Authorization" = "Basic $auth"; "Content-Type" = "application/json" }

# ============================================================
# .COM BOARD 520 SPRINT DISCOVERY (live). Every sprint-dependent section reads from this,
# so nothing needs editing when a sprint rolls over.
# ============================================================
$comBoardSprints = @()
try {
    $bs = 0
    do {
        $br = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/agile/1.0/board/520/sprint?startAt=$bs&maxResults=50" -Method GET -Headers $headers
        foreach ($v in @($br.values)) {
            $mm = [regex]::Match($v.name, '(?i)\.com\s*poker\s*sprint\s*0*(\d+)')
            if ($mm.Success) { $comBoardSprints += [PSCustomObject]@{ N=[int]$mm.Groups[1].Value; Id=[int]$v.id; State=$v.state; Name=$v.name; Start=$v.startDate; End=$v.endDate } }
        }
        $bs += 50
    } while (-not $br.isLast -and @($br.values).Count -gt 0)
} catch { Write-Host "  [sprints] board 520 sprint discovery failed: $($_.Exception.Message)" -ForegroundColor Yellow }
$comBoardSprints  = @($comBoardSprints | Sort-Object N -Unique)
$closedComSprints = @($comBoardSprints | Where-Object { $_.State -eq "closed" })
$activeComSprint  = @($comBoardSprints | Where-Object { $_.State -eq "active" }) | Select-Object -First 1
$lastClosedN      = if ($closedComSprints.Count) { ($closedComSprints | Measure-Object N -Maximum).Maximum } else { 21 }
$currentSprintN   = if ($activeComSprint) { $activeComSprint.N } else { $lastClosedN + 1 }
# Between sprints (last one closed, next not started yet) use the next future sprint so its planned tickets still show.
$currentComSprint = if ($activeComSprint) { $activeComSprint } else { @($comBoardSprints | Where-Object { $_.N -eq $currentSprintN }) | Select-Object -First 1 }
$maxKnownSprintN  = if ($comBoardSprints.Count) { ($comBoardSprints | Measure-Object N -Maximum).Maximum } else { $currentSprintN }
$comSprintIdList  = (@($comBoardSprints | Where-Object { $_.State -ne "future" } | ForEach-Object { $_.Id }) -join ",")
Write-Host ".COM sprints: last closed = Sprint $lastClosedN, current = Sprint $currentSprintN (id $($activeComSprint.Id)), known up to Sprint $maxKnownSprintN"

# ============================================================
# SHARED TABLE HELPERS (consistent template across all sections)
# ============================================================
# Build a clickable ServiceNow link for an INC number. If INC is missing/"-",
# returns plain text. ServiceNow deep-link opens the incident by number.
function Get-IncCell($inc) {
    if (-not $inc -or $inc -eq "-") { return "-" }
    $u = "$SN_BASE_URL/incident.do?sysparm_query=number=$inc"
    return "<a href='$u' target='_blank'>$inc</a>"
}
# Extract a P-level (P1..P5) from a summary/description string; "-" if none.
function Get-PriorityLabel($text) {
    if (-not $text) { return "-" }
    $m = [regex]::Match($text, "\bP([1-5])\b")
    if ($m.Success) { return "P" + $m.Groups[1].Value }
    return "-"
}

# ============================================================
# POKER SQUAD ROSTER
# ============================================================
$pokerSquad = @{
    "iPoker" = @(
        "Ramesh Sriramula", "Shiva Krishna Reddy Kamireddy", "Kavya Bandari",
        "Abhishek Bhaskaran", "Mahesh Eerla", "Upender Sangam", "Sushmitha Meda",
        "Lakshmi Devi Addepalli", "Praneet Kumar Kuna", "Preeti Saini",
        "Tejaswi Vankadara", "James Byrne"
    )
    ".COM" = @(
        "Rajendra Prasad Kathera", "Vithal Mavuluri", "Sampath Kumar Koninti",
        "Naupada Kishan Patnaik", "Goutham Pogaku", "Simhadri Madhavi",
        "Bharani Kumar Adusumilli", "Saikrishna Muthoju", "Pandhiri Bharath",
        "Gayathri Devi Nuggu", "Lloyd Watts2"
    )
    "US" = @(
        "Banisetty Avinash", "Prem Kumar Adepu", "Anurag Gusain", "Shaik Rajiya",
        "Patel Sravya", "Kasmitha Murari", "Vasa Sanjeevani", "Nibedita Barik",
        "Nilakantam Nehasree", "Chinthalapati Sravani", "Puneet Mehta2",
        "Devi Abhigna Amarraju", "Melissa Chloe Price", "Radhika Gunde",
        "Kiran Kumar Chowdhary"
    )
}

function Get-SquadForPerson($name) {
    foreach ($squad in $pokerSquad.Keys) {
        if ($pokerSquad[$squad] -contains $name) { return $squad }
    }
    return "Unknown"
}

# ============================================================
# JIRA API
# ============================================================
function Invoke-JiraSearch($jql, $fields) {
    $auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${JIRA_EMAIL}:${JIRA_API_TOKEN}"))
    $headers = @{ "Authorization" = "Basic $auth"; "Content-Type" = "application/json" }
    $maxResults = 100
    $allIssues = @()
    $seenK = @{}
    $nextToken = $null
    $jsPage = 0
    $fieldsList = $fields -join ","
    $encodedJql = [System.Uri]::EscapeDataString($jql)
    do {
        $tokenParam = if ($nextToken) { "&nextPageToken=$nextToken" } else { "" }
        $url = "$JIRA_BASE_URL/rest/api/3/search/jql?jql=$encodedJql&fields=$fieldsList&maxResults=$maxResults$tokenParam"
        $newInBatch = 0
        try {
            $response = Invoke-RestMethod -Uri $url -Method GET -Headers $headers
            foreach ($bi in @($response.issues)) { if (-not $seenK.ContainsKey($bi.key)) { $seenK[$bi.key] = $true; $allIssues += $bi; $newInBatch++ } }
            $nextToken = if ($response.PSObject.Properties['nextPageToken']) { $response.nextPageToken } else { $null }
            $jsPage++
        } catch {
            Write-Host "ERROR: Jira API call failed: $($_.Exception.Message)"
            break
        }
    # Token-based paging; continue while a token is returned and new rows arrive. Cap 30 pages.
    } while ($nextToken -and $newInBatch -gt 0 -and $jsPage -lt 30)
    return @($allIssues)
}

# ============================================================
# SERVICENOW API (Table API, Basic auth - same pattern as Jira)
# ============================================================
function Invoke-ServiceNowSearch($query, $fields) {
    $snAuth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${SN_USER}:${SN_SECRET}"))
    $snHeaders = @{ "Authorization" = "Basic $snAuth"; "Accept" = "application/json" }
    $all = @()
    $offset = 0
    $limit = 100
    $fieldsList = $fields -join ","
    $encodedQuery = [System.Uri]::EscapeDataString($query)
    do {
        # sysparm_display_value=all returns both display + value for reference/choice fields
        $url = "$SN_BASE_URL/api/now/table/incident?sysparm_query=$encodedQuery&sysparm_fields=$fieldsList&sysparm_display_value=all&sysparm_limit=$limit&sysparm_offset=$offset"
        try {
            $resp = Invoke-RestMethod -Uri $url -Method GET -Headers $snHeaders
        } catch {
            Write-Host "ERROR: ServiceNow API call failed: $($_.Exception.Message)" -ForegroundColor Yellow
            return $null   # signal failure so caller can fall back to static data
        }
        $batch = @($resp.result)
        if ($batch.Count -gt 0) { $all += $batch }
        $offset += $limit
    } while ($batch.Count -eq $limit)
    return @($all)
}

# Return the TRUE total row count for a query via the aggregate API (sysparm_count).
# Used to verify the paginated pull fetched everything (completeness guard).
function Get-ServiceNowCount($query) {
    $snAuth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${SN_USER}:${SN_SECRET}"))
    $snHeaders = @{ "Authorization" = "Basic $snAuth"; "Accept" = "application/json" }
    $encodedQuery = [System.Uri]::EscapeDataString($query)
    $url = "$SN_BASE_URL/api/now/stats/incident?sysparm_query=$encodedQuery&sysparm_count=true"
    try {
        $resp = Invoke-RestMethod -Uri $url -Method GET -Headers $snHeaders
        return [int]$resp.result.stats.count
    } catch {
        Write-Host "WARN: ServiceNow count query failed: $($_.Exception.Message)" -ForegroundColor Yellow
        return -1   # -1 signals "count unknown" so caller can decide
    }
}

# ============================================================
# KEYWORD DETECTION (for suggestions + misassignment)
# ============================================================
function Get-SuggestedTeam($desc) {
    $lower = $desc.ToLower()
    if ($lower -match 'france|\.fr\b|bwin\.fr|\bfr\b|spain|\.es\b|italy|\.it\b|bwin\.it|ipoker|portal:|gioco|digitale|ladbrokes\.be|ladbrokes\.it') {
        return "POK>iPoker"
    }
    if ($lower -match 'ontario|\bus\b|betmgm|\bnj\b|\bpa\b|\bmi\b|ppnj|us-pp|\bmgm\b') {
        return "POK>US Poker"
    }
    return $null  # No strong signal - default/COM (no mismatch trigger)
}

# ============================================================
# LIVE PULL: POK INCIDENTS
# ============================================================
Write-Host "Pulling POK incidents from Jira..."
$pokJql = "project = POK AND issuetype = Incident AND status NOT IN (Closed, Done, Cancelled) ORDER BY created DESC"
$pokFields = @("summary", "status", "priority", "created", "customfield_10449", "customfield_10042", "customfield_10016", "customfield_10451", "customfield_10452", "assignee")
$pokIssues = Invoke-JiraSearch $pokJql $pokFields
Write-Host "Retrieved $($pokIssues.Count) open POK incidents."

# ============================================================
# FAIL-FAST GUARD: never overwrite the report with empty data
# (e.g. expired token / auth failure returning 0 rows)
# ============================================================
if (@($pokIssues).Count -eq 0) {
    Write-Host ""
    Write-Host "ABORTING: 0 open POK incidents returned from Jira." -ForegroundColor Red
    Write-Host "This usually means the API token is expired/invalid or access was lost." -ForegroundColor Red
    Write-Host "The existing poker-com-overview.html has been left UNCHANGED." -ForegroundColor Yellow
    Write-Host "Fix: generate a new token at https://id.atlassian.com/manage-profile/security/api-tokens and update the script/token file."
    Write-RunLog "COM-DASHBOARD FAILED - 0 open incidents (token/auth issue); existing report left unchanged"
    exit 1
}

# ============================================================
# RISK SCORING
# ============================================================
function Get-RiskScore($summary, $days) {
    $lower = $summary.ToLower()
    $score = 0
    # Factor 1: Regulatory/deadline (100)
    if ($lower -match 'regulat|safe|anj |ontario|compliance|anatel|deadline') { $score += 100 }
    # Factor 2: Critical user flow (95)
    if ($lower -match 'deposit|cashout|withdraw|payout|login|log in|cannot play|can''t play|not working|unable to play|unable to log|cash game freeze|gameplay|buy-in|not function|not load|blank page|app crash|disconnect') { $score += 95 }
    # Factor 3/5/6: Player count (mutually exclusive)
    if ($lower -match 'multiple|players|mass|all user|all player|\d+ player|\d+\+') { $score += 80 }
    elseif ($lower -match 'single player|single customer|single user|one player') { $score += 30 }
    else { $score += 30 }  # Default
    # Factor 4: Security (50)
    if ($lower -match 'security|xss|vulnerab|chip dump|bot |cheat|fraud|encrypt|ssl |penetrat|vapt') { $score += 50 }
    # Factor 7: Days open (0-30)
    $score += [math]::Min(30, [math]::Round(($days / 180) * 30))
    return $score
}

# ============================================================
# PARSE POK ISSUES INTO TICKET OBJECTS
# ============================================================
$tickets = @()
foreach ($issue in $pokIssues) {
    $summary = $issue.fields.summary
    $created = [datetime]$issue.fields.created
    $days = [math]::Round(((Get-Date) - $created).TotalDays)
    $teamObj = $issue.fields.customfield_10449
    $team = if ($teamObj -and $teamObj.value) { $teamObj.value } else { "Unassigned" }
    $sp1 = $issue.fields.customfield_10042
    $sp2 = $issue.fields.customfield_10016
    $sp = if ($sp1) { "$sp1" } elseif ($sp2) { "$sp2" } else { "-" }
    $etaStart = if ($issue.fields.customfield_10451) { $issue.fields.customfield_10451 } else { "-" }
    $etaEnd = if ($issue.fields.customfield_10452) { $issue.fields.customfield_10452 } else { "-" }
    $incMatch = [regex]::Match($summary, '(INC\d+)')
    $inc = if ($incMatch.Success) { $incMatch.Value } else { "-" }
    # Clean description
    $desc = $summary -replace '^INC\d+\s*-?\s*(P\d+\s*-?\s*)?', ''
    if ($desc.Length -gt 75) { $desc = $desc.Substring(0,72) + "..." }
    # Status class
    $statusName = $issue.fields.status.name
    $statusClass = switch -Wildcard ($statusName) {
        "*Hold*" { "status-hold" }
        "*Fix*" { "status-fix" }
        "*Progress*" { "status-fix" }
        default { "status-new" }
    }
    $tickets += [PSCustomObject]@{
        INC = $inc; Desc = $desc; StatusClass = $statusClass; StatusText = $statusName
        Days = $days; Team = $team; SP = $sp; ETAReview = "-"; ETAStart = $etaStart; ETAEnd = $etaEnd
        Key = $issue.key; Score = (Get-RiskScore $summary $days); Summary = $summary
        Assignee = if ($issue.fields.assignee) { $issue.fields.assignee.displayName } else { "-" }
    }
}

# Percentile-rank and assign risk levels
$sorted = $tickets | Sort-Object Score
for ($i = 0; $i -lt $sorted.Count; $i++) {
    $pct = ($i / [math]::Max(1, $sorted.Count)) * 100
    if ($pct -ge 90) { $sorted[$i] | Add-Member -NotePropertyName BadgeClass -NotePropertyValue "badge-vhigh" -Force; $sorted[$i] | Add-Member -NotePropertyName RiskLevel -NotePropertyValue "Very High" -Force }
    elseif ($pct -ge 70) { $sorted[$i] | Add-Member -NotePropertyName BadgeClass -NotePropertyValue "badge-high" -Force; $sorted[$i] | Add-Member -NotePropertyName RiskLevel -NotePropertyValue "High" -Force }
    elseif ($pct -ge 40) { $sorted[$i] | Add-Member -NotePropertyName BadgeClass -NotePropertyValue "badge-medium" -Force; $sorted[$i] | Add-Member -NotePropertyName RiskLevel -NotePropertyValue "Medium" -Force }
    else { $sorted[$i] | Add-Member -NotePropertyName BadgeClass -NotePropertyValue "badge-low" -Force; $sorted[$i] | Add-Member -NotePropertyName RiskLevel -NotePropertyValue "Low" -Force }
}
$tickets = $sorted

# ============================================================
# RISK LOOKUP for reuse in other sections (e.g. Evgeni list).
# 1) Map each backlog INC -> its computed RiskLevel/BadgeClass.
# 2) Capture the raw-score thresholds at the 40/70/90 percentile
#    boundaries so off-backlog INCs can be ranked with the SAME scale.
# ============================================================
$riskByInc = @{}
foreach ($t in $tickets) { if ($t.INC -and $t.INC -ne "-") { $riskByInc[$t.INC] = @{ RiskLevel = $t.RiskLevel; BadgeClass = $t.BadgeClass } } }
# Priority lookup: INC -> "P#", sourced from the backlog tickets (real priority from summary).
# Authoritative ServiceNow priorities for ALL report INCs (pulled live from ServiceNow via MCP, 205 INCs).
# Priority is sourced from ServiceNow (not Jira story priority) per requirement. Refresh by re-pulling.
$snPriByInc = @{
    # --- P3 (only these are above P4 in the whole Poker backlog; no P1/P2 exist) ---
    "INC2465646"="P3"; "INC2414456"="P3"; "INC2470013"="P3"; "INC2476932"="P3"; "INC2470167"="P3"; "INC2487504"="P3"; "INC2493942"="P3";
    # --- P5 ---
    "INC2240779"="P5"; "INC2185335"="P5"; "INC2251607"="P5"; "INC2317052"="P5"; "INC2217154"="P5"; "INC2243941"="P5"; "INC2347567"="P5";
    "INC2333312"="P5"; "INC2243131"="P5"; "INC2308094"="P5"; "INC2355368"="P5"; "INC2349582"="P5"; "INC2377760"="P5"; "INC2392099"="P5";
    "INC2379299"="P5"; "INC2357696"="P5"; "INC2402960"="P5"; "INC2456624"="P5"; "INC2449740"="P5"; "INC2480692"="P5"; "INC2485697"="P5";
    "INC2485766"="P5"; "INC2485783"="P5"; "INC2485799"="P5"; "INC2485812"="P5"; "INC2485819"="P5"; "INC2485828"="P5"; "INC2485845"="P5";
    "INC2485856"="P5"; "INC2485869"="P5"; "INC2485881"="P5"; "INC2485889"="P5"; "INC2479010"="P5"; "INC2481132"="P5"; "INC2485319"="P5";
    # --- P4 (everything else) ---
    "INC2311517"="P4"; "INC2268525"="P4"; "INC2311032"="P4"; "INC2323846"="P4"; "INC2323625"="P4"; "INC2278664"="P4"; "INC2319141"="P4";
    "INC2326441"="P4"; "INC2325520"="P4"; "INC2128610"="P4"; "INC2290003"="P4"; "INC2287160"="P4"; "INC2295199"="P4"; "INC2333965"="P4";
    "INC2316654"="P4"; "INC2304477"="P4"; "INC2316979"="P4"; "INC2304956"="P4"; "INC2333349"="P4"; "INC2277161"="P4"; "INC2292749"="P4";
    "INC2318759"="P4"; "INC2237129"="P4"; "INC2318320"="P4"; "INC2328920"="P4"; "INC2219475"="P4"; "INC2314708"="P4"; "INC2344391"="P4";
    "INC2282175"="P4"; "INC2319696"="P4"; "INC2395303"="P4"; "INC2360272"="P4"; "INC2357653"="P4"; "INC2354541"="P4"; "INC2353210"="P4";
    "INC2363448"="P4"; "INC2385957"="P4"; "INC2392253"="P4"; "INC2397103"="P4"; "INC2360831"="P4"; "INC2386870"="P4"; "INC2377155"="P4";
    "INC2375903"="P4"; "INC2350616"="P4"; "INC2384928"="P4"; "INC2367657"="P4"; "INC2385105"="P4"; "INC2348619"="P4"; "INC2386192"="P4";
    "INC2354912"="P4"; "INC2388740"="P4"; "INC2394436"="P4"; "INC2367619"="P4"; "INC2392251"="P4"; "INC2394278"="P4"; "INC2392140"="P4";
    "INC2351887"="P4"; "INC2375771"="P4"; "INC2367668"="P4"; "INC2398992"="P4"; "INC2368862"="P4"; "INC2365580"="P4"; "INC2385947"="P4";
    "INC2394210"="P4"; "INC2402944"="P4"; "INC2424791"="P4"; "INC2438190"="P4"; "INC2443872"="P4"; "INC2435279"="P4"; "INC2421956"="P4";
    "INC2418972"="P4"; "INC2406650"="P4"; "INC2442300"="P4"; "INC2440955"="P4"; "INC2440924"="P4"; "INC2411310"="P4"; "INC2414689"="P4";
    "INC2409017"="P4"; "INC2417700"="P4"; "INC2419002"="P4"; "INC2409075"="P4"; "INC2421455"="P4"; "INC2410393"="P4"; "INC2443769"="P4";
    "INC2427616"="P4"; "INC2434951"="P4"; "INC2429318"="P4"; "INC2417938"="P4"; "INC2437045"="P4"; "INC2408415"="P4"; "INC2442733"="P4";
    "INC2436710"="P4"; "INC2433634"="P4"; "INC2427095"="P4"; "INC2442729"="P4"; "INC2401016"="P4"; "INC2420442"="P4"; "INC2418290"="P4";
    "INC2441426"="P4"; "INC2433820"="P4"; "INC2403118"="P4"; "INC2421024"="P4"; "INC2401416"="P4"; "INC2466181"="P4"; "INC2464906"="P4";
    "INC2462201"="P4"; "INC2471498"="P4"; "INC2464540"="P4"; "INC2460557"="P4"; "INC2453591"="P4"; "INC2462500"="P4"; "INC2460480"="P3";
    "INC2455385"="P4"; "INC2472424"="P4"; "INC2462089"="P4"; "INC2461558"="P4"; "INC2470428"="P4"; "INC2466429"="P4"; "INC2444249"="P4";
    "INC2470379"="P4"; "INC2443901"="P4"; "INC2473695"="P4"; "INC2470370"="P4"; "INC2455287"="P4"; "INC2448957"="P4"; "INC2469672"="P4";
    "INC2451782"="P4"; "INC2473645"="P4"; "INC2457293"="P4"; "INC2448039"="P4"; "INC2448313"="P4"; "INC2470259"="P4"; "INC2473542"="P4";
    "INC2456734"="P4"; "INC2465099"="P4"; "INC2465626"="P4"; "INC2470411"="P4"; "INC2470376"="P4"; "INC2465449"="P4"; "INC2451783"="P4";
    "INC2467254"="P4"; "INC2490533"="P5"; "INC2475474"="P4"; "INC2476200"="P4"; "INC2482288"="P4"; "INC2494504"="P4"; "INC2482064"="P4";
    "INC2477880"="P4"; "INC2483836"="P4"; "INC2492822"="P4"; "INC2479190"="P4"; "INC2490833"="P4"; "INC2478533"="P4"; "INC2486377"="P4";
    "INC2465652"="P4"; "INC2494496"="P4"; "INC2483117"="P4"; "INC2476344"="P4"; "INC2477470"="P4"; "INC2477071"="P4"; "INC2483928"="P4";
    "INC2477084"="P4"; "INC2489747"="P4";
    # --- added 25 Nov 2026: open backlog INCs that had no ServiceNow priority (all P4) ---
    "INC2496980"="P4"; "INC2499402"="P4"; "INC2500490"="P4"; "INC2506674"="P4"; "INC2507473"="P4"; "INC2513370"="P4"; "INC2516928"="P4";
    "INC2517906"="P4"; "INC2520097"="P4"; "INC2523964"="P4"; "INC2524770"="P4"; "INC2524854"="P4"; "INC2525430"="P4"; "INC2526967"="P4";
    "INC2528045"="P4"; "INC2529287"="P4"; "INC2532991"="P4"; "INC2533338"="P4"; "INC2534264"="P4"; "INC2534559"="P4"; "INC2534651"="P4";
    "INC2535810"="P4"; "INC2536629"="P4"; "INC2537377"="P4"; "INC2537666"="P4"; "INC2538770"="P4"; "INC2539973"="P4"; "INC2540587"="P4";
    "INC2540924"="P4"; "INC2540935"="P4"; "INC2542572"="P4"; "INC2543405"="P4"; "INC2543858"="P4"; "INC2543970"="P4"; "INC2544160"="P4";
    "INC2544171"="P4"; "INC2544947"="P4"; "INC2546879"="P4"
}
$priByInc = @{}
foreach ($t in $tickets) { if ($t.INC -and $t.INC -ne "-") { $p = Get-PriorityLabel $t.Summary; if ($p -ne "-") { $priByInc[$t.INC] = $p } } }
# Resolve a priority: prefer explicit summary text, else the backlog map by INC, else "-".
function Get-PriorityForInc($inc, $summary) {
    if ($inc -and $snPriByInc.ContainsKey($inc)) { return $snPriByInc[$inc] }
    $p = Get-PriorityLabel $summary
    if ($p -ne "-") { return $p }
    if ($inc -and $priByInc.ContainsKey($inc)) { return $priByInc[$inc] }
    return "-"
}
$scoresAsc = @($tickets | Sort-Object Score | Select-Object -ExpandProperty Score)
function Get-ScoreAtPct($pct) {
    if ($scoresAsc.Count -eq 0) { return 0 }
    $idx = [int][math]::Floor(($pct/100.0) * $scoresAsc.Count)
    if ($idx -ge $scoresAsc.Count) { $idx = $scoresAsc.Count - 1 }
    return $scoresAsc[$idx]
}
$thr90 = Get-ScoreAtPct 90; $thr70 = Get-ScoreAtPct 70; $thr40 = Get-ScoreAtPct 40
# Return @{RiskLevel;BadgeClass} for an INC: reuse backlog value if present,
# else score its summary with Get-RiskScore and map against the same thresholds.
function Get-RiskForInc($inc, $summary, $days) {
    if ($inc -and $riskByInc.ContainsKey($inc)) { return $riskByInc[$inc] }
    $s = Get-RiskScore $summary $days
    if ($s -ge $thr90) { return @{ RiskLevel="Very High"; BadgeClass="badge-vhigh" } }
    elseif ($s -ge $thr70) { return @{ RiskLevel="High"; BadgeClass="badge-high" } }
    elseif ($s -ge $thr40) { return @{ RiskLevel="Medium"; BadgeClass="badge-medium" } }
    else { return @{ RiskLevel="Low"; BadgeClass="badge-low" } }
}

# ============================================================
# CATEGORISE
# ============================================================
$usPoker = @($tickets | Where-Object { $_.Team -eq 'POK>US Poker' } | Sort-Object Score -Descending)
$iPokerList = @($tickets | Where-Object { $_.Team -eq 'POK>iPoker' } | Sort-Object Score -Descending)
$comPoker = @($tickets | Where-Object { $_.Team -eq 'POK>.com Poker' } | Sort-Object Score -Descending)
$unassigned = @($tickets | Where-Object { $_.Team -eq 'Unassigned' } | Sort-Object Score -Descending)
$otherTeams = @($tickets | Where-Object { $_.Team -ne 'POK>US Poker' -and $_.Team -ne 'POK>iPoker' -and $_.Team -ne 'POK>.com Poker' -and $_.Team -ne 'Unassigned' } | Sort-Object Score -Descending)

Write-Host "US: $($usPoker.Count), iPoker: $($iPokerList.Count), .COM: $($comPoker.Count), Unassigned: $($unassigned.Count), Other Teams: $($otherTeams.Count)"

# ============================================================
# RECENTLY CLOSED INCIDENTS (last 90 days)
# ============================================================
Write-Host "Pulling recently closed incidents (last 90 days)..."
$closedJql = "project = POK AND issuetype = Incident AND statusCategory = Done AND status != Cancelled AND statusCategoryChangedDate >= -90d ORDER BY statusCategoryChangedDate DESC"
$closedFields = @("summary", "status", "statuscategorychangedate", "customfield_10449", "assignee")
$closedIssues = Invoke-JiraSearch $closedJql $closedFields
Write-Host "Found $($closedIssues.Count) recently closed incidents."

$closedRows = ""
$resolvedThisWeek = 0
foreach ($ci in $closedIssues) {
    $summary = $ci.fields.summary
    $incMatch = [regex]::Match($summary, '(INC\d+)')
    $inc = if ($incMatch.Success) { $incMatch.Value } else { "-" }
    $desc = $summary -replace '^INC\d+\s*-?\s*(P\d+\s*-?\s*)?', ''
    if ($desc.Length -gt 70) { $desc = $desc.Substring(0,67) + "..." }
    $closedDateRaw = $ci.fields.statuscategorychangedate
    $resolvedDate = if ($closedDateRaw) { ([datetime]$closedDateRaw).ToString("dd MMM yyyy") } else { "-" }
    $resolvedDt = if ($closedDateRaw) { [datetime]$closedDateRaw } else { $null }
    if ($resolvedDt -and $resolvedDt -gt (Get-Date).AddDays(-7)) { $resolvedThisWeek++ }
    $teamObj = $ci.fields.customfield_10449
    $team = if ($teamObj -and $teamObj.value) { $teamObj.value } else { "Unassigned" }
    $assignee = if ($ci.fields.assignee) { $ci.fields.assignee.displayName } else { "-" }
    $statusName = $ci.fields.status.name
    $link = "$JIRA_BASE_URL/browse/$($ci.key)"
    $closedRows += "<tr><td>$inc</td><td>$desc</td><td>$(Get-PriorityForInc $inc $summary)</td><td style='color:#28a745;font-weight:600'>$statusName</td><td>$resolvedDate</td><td>$team</td><td>$assignee</td><td><a href='$link' target='_blank'>$($ci.key)</a></td></tr>"
}
Write-Host "Resolved this week: $resolvedThisWeek"

# ============================================================
# RECENTLY CANCELLED INCIDENTS (last 90 days)
# ============================================================
Write-Host "Pulling recently cancelled incidents (last 90 days)..."
$cancelledJql = "project = POK AND issuetype = Incident AND status = Cancelled AND statusCategoryChangedDate >= -90d ORDER BY statusCategoryChangedDate DESC"
$cancelledFields = @("summary", "status", "statuscategorychangedate", "customfield_10449", "assignee")
$cancelledIssues = Invoke-JiraSearch $cancelledJql $cancelledFields
Write-Host "Found $($cancelledIssues.Count) recently cancelled incidents."

$cancelledRows = ""
foreach ($ci in $cancelledIssues) {
    $summary = $ci.fields.summary
    $incMatch = [regex]::Match($summary, '(INC\d+)')
    $inc = if ($incMatch.Success) { $incMatch.Value } else { "-" }
    $desc = $summary -replace '^INC\d+\s*-?\s*(P\d+\s*-?\s*)?', ''
    if ($desc.Length -gt 70) { $desc = $desc.Substring(0,67) + "..." }
    $cancelledDateRaw = $ci.fields.statuscategorychangedate
    $cancelledDate = if ($cancelledDateRaw) { ([datetime]$cancelledDateRaw).ToString("dd MMM yyyy") } else { "-" }
    $teamObj = $ci.fields.customfield_10449
    $team = if ($teamObj -and $teamObj.value) { $teamObj.value } else { "Unassigned" }
    $assignee = if ($ci.fields.assignee) { $ci.fields.assignee.displayName } else { "-" }
    $link = "$JIRA_BASE_URL/browse/$($ci.key)"
    $cancelledRows += "<tr><td>$inc</td><td>$desc</td><td>$(Get-PriorityForInc $inc $summary)</td><td style='color:#6c757d;font-weight:600'>Cancelled</td><td>$cancelledDate</td><td>$team</td><td>$assignee</td><td><a href='$link' target='_blank'>$($ci.key)</a></td></tr>"
}

# ============================================================
# MISASSIGNMENT DETECTION
# ============================================================
function Get-TeamCellHtml($ticket) {
    $team = $ticket.Team
    $desc = $ticket.Summary
    
    # Unassigned: red suggestion with ?
    if ($team -eq 'Unassigned') {
        $suggested = Get-SuggestedTeam $desc
        if ($suggested) {
            $sugText = ($suggested -replace '>', '&gt;') + "?"
        } else {
            $sugText = "POK&gt;.com Poker?"
        }
        return "<span style='color:#dc3545;font-weight:700'>$sugText</span>"
    }
    
    # Non-POK team (CYBER, GAMP etc): show team name normally
    if ($team -ne 'POK>US Poker' -and $team -ne 'POK>iPoker' -and $team -ne 'POK>.com Poker') {
        return $team
    }
    
    # Check for misassignment: does summary suggest a DIFFERENT team?
    $suggested = Get-SuggestedTeam $desc
    if ($suggested -and $suggested -ne $team) {
        # Mismatch detected!
        $escapedTeam = $team -replace '>', '&gt;'
        $escapedSuggested = $suggested -replace '>', '&gt;'
        return "<span style='color:#e67e22;font-weight:700' title='Check: this ticket may belong to $escapedSuggested'>$escapedTeam!</span>"
    }
    
    # No mismatch - show normally
    return $team
}

# ============================================================
# BUILD TABLE ROWS
# ============================================================
$tableHeader = "<tr><th>INC #</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Close Reason</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>Risk Level</th><th>Jira</th></tr>"
$colgroup = "<colgroup><col style='width:8%'><col style='width:30%'><col style='width:5%'><col style='width:9%'><col style='width:11%'><col style='width:10%'><col style='width:9%'><col style='width:3%'><col style='width:7%'><col style='width:8%'></colgroup>"

function Build-Row($t) {
    $teamCell = Get-TeamCellHtml $t
    $link = "$JIRA_BASE_URL/browse/$($t.Key)"
    return "<tr><td>$(Get-IncCell $t.INC)</td><td>$($t.Desc)</td><td>$(Get-PriorityForInc $t.INC $t.Summary)</td><td class='$($t.StatusClass)'>$($t.StatusText)</td><td>$($t.Days)</td><td>$teamCell</td><td>$($t.Assignee)</td><td>$($t.SP)</td><td>$($t.ETAReview)</td><td>$($t.ETAStart)</td><td><span class='badge $($t.BadgeClass)'>$($t.RiskLevel)</span></td><td><a href='$link' target='_blank'>$($t.Key)</a></td></tr>"
}

# Dedicated layout for the Incident Backlog tab (isolated from other tabs). 12 cols matching Build-Row.
$backlogHeader = "<tr><th>INC #</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Days</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>ETA Review</th><th>ETA Start</th><th>Risk Level</th><th>Jira</th></tr>"
$backlogColgroup = "<colgroup><col style='width:7%'><col style='width:24%'><col style='width:4%'><col style='width:8%'><col style='width:4%'><col style='width:10%'><col style='width:9%'><col style='width:3%'><col style='width:7%'><col style='width:7%'><col style='width:7%'><col style='width:6%'></colgroup>"
$usRows = ($usPoker | ForEach-Object { Build-Row $_ }) -join ""
$ipRows = ($iPokerList | ForEach-Object { Build-Row $_ }) -join ""
$comRows = ($comPoker | ForEach-Object { Build-Row $_ }) -join ""
$unRows = ($unassigned | ForEach-Object { Build-Row $_ }) -join ""
$otherRows = ($otherTeams | ForEach-Object { Build-Row $_ }) -join ""

# ============================================================
# OTHER SQUADS QUERY
# ============================================================
$otherSquadTickets = @()
$otherSquadRows = ""
if ($ENABLE_OTHER_SQUADS_QUERY) {
    $allMembers = @()
    foreach ($squad in $pokerSquad.Keys) { $allMembers += $pokerSquad[$squad] }
    $assigneeList = ($allMembers | ForEach-Object { "`"$_`"" }) -join ", "
    $osJql = "issuetype = Incident AND status NOT IN (Closed, Done, Cancelled) AND project != POK AND (assignee IN ($assigneeList) OR `"Assigned Team`" IN (`"POK>US Poker`", `"POK>iPoker`", `"POK>.com Poker`")) ORDER BY created DESC"
    Write-Host "Running Other Squads query..."
    $osFields = @("summary", "status", "created", "assignee", "project", "customfield_10449")
    $osIssues = Invoke-JiraSearch $osJql $osFields
    foreach ($issue in $osIssues) {
        $created = [datetime]$issue.fields.created
        $days = [math]::Round(((Get-Date) - $created).TotalDays)
        $assignee = if ($issue.fields.assignee) { $issue.fields.assignee.displayName } else { "Unassigned" }
        $squad = Get-SquadForPerson $assignee
        $summary = $issue.fields.summary
        $incMatch = [regex]::Match($summary, '(INC\d+)')
        $inc = if ($incMatch.Success) { $incMatch.Value } else { "-" }
        $desc = $summary -replace '^INC\d+\s*-?\s*(P\d+\s*-?\s*)?', ''
        if ($desc.Length -gt 70) { $desc = $desc.Substring(0,67) + "..." }
        $statusClass = if ($issue.fields.status.name -match 'Hold') { "status-hold" } else { "status-new" }
        $otherSquadTickets += [PSCustomObject]@{
            INC=$inc; Desc=$desc; StatusClass=$statusClass; StatusText=$issue.fields.status.name
            Days=$days; Team="$assignee ($squad)"; Project=$issue.fields.project.key; Key=$issue.key
        }
    }
    Write-Host "Found $($otherSquadTickets.Count) non-POK incidents on poker squad."
    if ($otherSquadTickets.Count -gt 0) {
        $osTableHeader = $backlogHeader
        $otherSquadRows = ($otherSquadTickets | ForEach-Object {
            $link = "$JIRA_BASE_URL/browse/$($_.Key)"
            "<tr><td>$(Get-IncCell $_.INC)</td><td>$($_.Desc)</td><td>$(Get-PriorityForInc $_.INC $_.Desc)</td><td class='$($_.StatusClass)'>$($_.StatusText)</td><td>$($_.Days)</td><td>$($_.Team)</td><td>$($_.Team)</td><td>-</td><td>-</td><td>-</td><td>-</td><td><a href='$link' target='_blank'>$($_.Key)</a></td></tr>"
        }) -join ""
    }
}

# Build Other Squads HTML
if ($otherSquadTickets.Count -gt 0) {
    $otherSquadHtml = "<div class=`"ch ch-os`">&#x1F4E5; Tickets on Poker from Other Squads ($($otherSquadTickets.Count))</div><table>$colgroup$osTableHeader$otherSquadRows</table>"
} else {
    $otherSquadHtml = "<div class=`"ch ch-os`">&#x1F4E5; Tickets on Poker from Other Squads (0)</div><div class='placeholder'>&#x2705; No non-POK incidents currently assigned to poker squad members or poker teams.</div>"
}

# ============================================================
# METRICS
# ============================================================
$total = $tickets.Count
$stale = @($tickets | Where-Object { $_.Days -ge 180 }).Count
$avgDays = if ($total -gt 0) { [math]::Round(($tickets | Measure-Object -Property Days -Average).Average) } else { 0 }
$p3Count = @($tickets | Where-Object { $_.Summary -match 'P3' }).Count
$reportDate = (Get-Date).ToString("dddd, MMMM d, yyyy")
$reportDateShort = (Get-Date).ToString("d MMMM yyyy")
$reportTimestamp = (Get-Date).ToString("dddd, d MMMM yyyy HH:mm") + " (local machine time)"


# ============================================================
# SPRINT DATA PULL
# ============================================================
Write-Host "Pulling active sprint data..."

$sprintConfigs = @(
    @{Name="US Poker"; BoardId=526; Emoji="&#x1F1FA;&#x1F1F8;"; CssClass="ch-us"},
    @{Name=".COM Poker"; BoardId=520; Emoji="&#x1F30D;"; CssClass="ch-com"},
    @{Name="iPoker"; BoardId=517; Emoji="&#x1F3B2;"; CssClass="ch-ip"}
)

$sprintHtml = ""
$totalSprintItems = 0
$totalDone = 0
$comSprintIncidents = @()   # .COM sprint issues that are Incidents (for the .COM Active INC Backlog tab)
$comSprintIncKeys = @{}     # keys of .COM sprint incidents, to exclude from section 2

foreach ($sc in $sprintConfigs) {
    # Get active sprint
    $sprintUrl = "https://entain.atlassian.net/rest/agile/1.0/board/$($sc.BoardId)/sprint?state=active"
    try {
        $sprintResp = Invoke-RestMethod -Uri $sprintUrl -Method GET -Headers $headers
        $activeSprint = @($sprintResp.values)[0]
    } catch {
        Write-Host "  $($sc.Name): No active sprint found"
        continue
    }
    
    if (-not $activeSprint) { continue }
    
    $sprintName = $activeSprint.name
    $sprintEnd = if ($activeSprint.endDate) { ([datetime]$activeSprint.endDate).ToString("d MMM yyyy") } else { "-" }
    
    # Get sprint issues (exclude sub-tasks)
    $jql = "sprint = `"$sprintName`" AND issuetype NOT IN (Sub-task, Sub-Bug) ORDER BY status DESC, assignee ASC"
    $encodedJql = [System.Uri]::EscapeDataString($jql)
    $allSprintIssues = @()
    $seenKeys = @{}
    $nextToken = $null
    $spPage = 0
    do {
        $tokenParam = if ($nextToken) { "&nextPageToken=$nextToken" } else { "" }
        $url = "https://entain.atlassian.net/rest/api/3/search/jql?jql=$encodedJql&fields=summary,status,assignee,issuetype,priority,customfield_10042,customfield_10016&maxResults=100$tokenParam"
        $resp = Invoke-RestMethod -Uri $url -Method GET -Headers $headers
        $spBatch = @($resp.issues)
        # Add only NEW keys (dedup backstop in case the endpoint repeats a page)
        $newInBatch = 0
        foreach ($bi in $spBatch) { if (-not $seenKeys.ContainsKey($bi.key)) { $seenKeys[$bi.key] = $true; $allSprintIssues += $bi; $newInBatch++ } }
        $nextToken = if ($resp.PSObject.Properties['nextPageToken']) { $resp.nextPageToken } else { $null }
        $spPage++
    # Continue only while the API hands back a nextPageToken AND the last page added new rows.
    # Hard cap at 15 pages as a final safeguard.
    } while ($nextToken -and $newInBatch -gt 0 -and $spPage -lt 15)
    
    $done = @($allSprintIssues | Where-Object { $_.fields.status.statusCategory.name -eq 'Done' }).Count
    $inProg = @($allSprintIssues | Where-Object { $_.fields.status.statusCategory.name -eq 'In Progress' }).Count
    $todo = @($allSprintIssues | Where-Object { $_.fields.status.statusCategory.name -eq 'To Do' }).Count
    $sprintTotal = $allSprintIssues.Count
    $pctDone = if ($sprintTotal -gt 0) { [math]::Round(($done / $sprintTotal) * 100) } else { 0 }
    
    $totalSprintItems += $sprintTotal
    $totalDone += $done

    # Capture .COM sprint INCIDENTS for the ".COM Active INC Backlog" tab (section 1).
    if ($sc.Name -eq ".COM Poker") {
        foreach ($si in $allSprintIssues) {
            if ($si.fields.issuetype.name -eq "Incident" -or $si.fields.summary -match "INC\d+") {
                $sumc = $si.fields.summary
                $incm = [regex]::Match($sumc, "(INC\d+)")
                $incnum = if ($incm.Success) { $incm.Value } else { "-" }
                $comSprintIncidents += [PSCustomObject]@{
                    Key = $si.key; INC = $incnum; Summary = $sumc
                    Status = $si.fields.status.name
                    StatusCat = $si.fields.status.statusCategory.name
                    Pri = $(if ($si.fields.priority -and $si.fields.priority.name -match "\bP([1-5])\b") { "P" + $matches[1] } else { "-" })   # explicit P-level only; NEVER derived from Jira priority
                    Assignee = if ($si.fields.assignee) { $si.fields.assignee.displayName } else { "-" }
                }
                if ($incnum -ne "-") { $comSprintIncKeys[$incnum] = $true }
            }
        }
    }
    
    Write-Host "  $($sc.Name) ($sprintName): $sprintTotal items | Done: $done | In Progress: $inProg | To Do: $todo"
    
    # Build sprint rows
    $sprintRows = ""
    foreach ($si in $allSprintIssues) {
        $summary = $si.fields.summary
        if ($summary.Length -gt 70) { $summary = $summary.Substring(0,67) + "..." }
        $assignee = if ($si.fields.assignee) { $si.fields.assignee.displayName } else { "-" }
        $sp = $si.fields.customfield_10042
        if (-not $sp) { $sp = $si.fields.customfield_10016 }
        if (-not $sp) { $sp = "-" }
        $statusName = $si.fields.status.name
        $statusCat = $si.fields.status.statusCategory.name
        $statusClass = switch ($statusCat) {
            "Done" { "status-fix" }
            "In Progress" { "status-new" }
            default { "status-hold" }
        }
        $link = "https://entain.atlassian.net/browse/$($si.key)"
        $spm = [regex]::Match($si.fields.summary, "(INC\d+)"); $spInc = if ($spm.Success) { $spm.Value } else { "-" }; $spPri = Get-PriorityForInc $spInc $si.fields.summary
        $sprintRows += "<tr><td><a href='$link' target='_blank'>$($si.key)</a></td><td>$summary</td><td>$spPri</td><td class='$statusClass'>$statusName</td><td>$assignee</td><td>$sp</td><td>$($si.fields.issuetype.name)</td></tr>"
    }
    
    $sprintTableHeader = "<tr><th>Key</th><th>Summary</th><th>Priority</th><th>Status</th><th>Assignee</th><th>SP</th><th>Type</th></tr>"
    
    # Progress bar
    $progDone = if ($sprintTotal -gt 0) { [math]::Round(($done / $sprintTotal) * 100) } else { 0 }
    $progInProg = if ($sprintTotal -gt 0) { [math]::Round(($inProg / $sprintTotal) * 100) } else { 0 }
    $progBar = "<div style='background:#eee;border-radius:4px;height:8px;margin:8px 0;overflow:hidden'><div style='display:flex;height:100%'><div style='width:${progDone}%;background:#28a745'></div><div style='width:${progInProg}%;background:#007bff'></div></div></div>"
    
    $sprintHtml += @"
<div class="ch $($sc.CssClass)">$($sc.Emoji) $($sc.Name) &mdash; $sprintName (ends $sprintEnd)</div>
<div style="display:flex;gap:20px;margin:8px 0;font-size:12px"><span><b style="color:#28a745">$done</b> Done</span><span><b style="color:#007bff">$inProg</b> In Progress</span><span><b style="color:#6c757d">$todo</b> To Do</span><span style="margin-left:auto"><b>$pctDone%</b> complete</span></div>
$progBar
<table>$sprintTableHeader$sprintRows</table>

"@
}

Write-Host "Total sprint items across all squads: $totalSprintItems (Done: $totalDone)"

# ============================================================
# .COM ACTIVE INC BACKLOG TAB DATA
# Section 1: .COM incidents in the current .COM sprint.
# Section 2: In-Progress POK incidents (all squads) NOT in the .COM sprint.
# ============================================================
$comSprintIncHeader = $activeHeader
# INC2363803 (Hand Replayer) is re-opened and part of current sprint work but not on the board scan - inject it.
if (-not ($comSprintIncidents | Where-Object { $_.INC -eq "INC2363803" })) {
    $comSprintIncidents += [PSCustomObject]@{ Key="POK-44962"; INC="INC2363803"; Summary="iPoker/Portal: Multiple Player Hand Replayer Issue: Optibet.ee players are not able to use the Poker replay button on the poker tables (In Progress)"; Status="In Progress"; StatusCat="In Progress"; Pri="P4"; Assignee="Mahesh Eerla" }
    $comSprintIncKeys["INC2363803"] = $true
}
$comSprintIncCount = @($comSprintIncidents).Count

# Section 2: In-Progress incidents across all squads not in the .COM sprint.
$otherInProg = @($tickets | Where-Object {
    $_.StatusText -match "Progress|Assessment|Testing|Applied|Review|Open" -and -not $comSprintIncKeys.ContainsKey($_.INC)
} | Sort-Object Score -Descending)
# Dedicated layout for the .COM Active INC Backlog tab (isolated from other tabs). 11 cols incl. ETA Review.
$activeHeader = "<tr><th>INC #</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Close Reason</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>ETA Review</th><th>Risk Level</th><th>Jira</th></tr>"
$activeColgroup = "<colgroup><col style='width:8%'><col style='width:26%'><col style='width:5%'><col style='width:9%'><col style='width:10%'><col style='width:10%'><col style='width:9%'><col style='width:4%'><col style='width:7%'><col style='width:6%'><col style='width:6%'></colgroup>"
$otherInProgHeader = $activeHeader
# --- ServiceNow close_code per INC (Close Reason column) ---
$closeCodeByInc = @{
    "INC2170944"="Not Solved (Not Reproducible)"
    "INC2215792"="Cancelled by caller"
    "INC2219433"="Not Solved (Not Reproducible)"
    "INC2231682"="Not Solved (Not Reproducible)"
    "INC2239355"="Not Solved (Not Reproducible)"
    "INC2250352"="Cancelled by caller"
    "INC2254587"="Solved (Permanently)"
    "INC2259398"="Cancelled by caller"
    "INC2264436"="Not Solved (Not Reproducible)"
    "INC2266277"="Solved (Permanently)"
    "INC2268525"="Solved (Permanently)"
    "INC2269545"="Cancelled by caller"
    "INC2271709"="Cancelled by caller"
    "INC2277161"="Cancelled by caller"
    "INC2278664"="Solved (Permanently)"
    "INC2282175"="Solved (Permanently)"
    "INC2290003"="Solved (Work Around)"
    "INC2292749"="Solved On-Call (permanently)"
    "INC2293541"="Solved (Work Around)"
    "INC2297085"="Cancelled by caller"
    "INC2308094"="Solved (Work Around)"
    "INC2308304"="Solved (Permanently)"
    "INC2309983"="Cancelled by caller"
    "INC2311032"="Solved (Permanently)"
    "INC2311517"="-"
    "INC2312305"="Cancelled by caller"
    "INC2313421"="Solved (Work Around)"
    "INC2313425"="Solved (Work Around)"
    "INC2313746"="Cancelled by caller"
    "INC2316472"="Solved (Permanently)"
    "INC2317052"="Solved (Permanently)"
    "INC2318133"="Cancelled by caller"
    "INC2318320"="Solved (Permanently)"
    "INC2318966"="Solved (Work Around)"
    "INC2319141"="Solved (Permanently)"
    "INC2319268"="Solved (Permanently)"
    "INC2322930"="Duplicate Incident"
    "INC2323077"="Cancelled by caller"
    "INC2323245"="Cancelled by caller"
    "INC2323625"="Not Solved (Not Reproducible)"
    "INC2323846"="Solved (Permanently)"
    "INC2326434"="Cancelled by caller"
    "INC2326441"="-"
    "INC2328959"="Duplicate Incident"
    "INC2329056"="Duplicate Incident"
    "INC2330242"="Not solved (no fault found)"
    "INC2331887"="Solved (Work Around)"
    "INC2331921"="Cancelled by caller"
    "INC2332557"="Duplicate Incident"
    "INC2333965"="Solved (Work Around)"
    "INC2337431"="Cancelled by caller"
    "INC2339704"="Duplicate Incident"
    "INC2344391"="-"
    "INC2346268"="Cancelled by caller"
    "INC2346941"="Cancelled by caller"
    "INC2347381"="Duplicate Incident"
    "INC2347567"="Solved (Permanently)"
    "INC2348619"="Not solved (no fault found)"
    "INC2349060"="Cancelled by caller"
    "INC2349582"="Solved (Permanently)"
    "INC2350616"="Solved (Permanently)"
    "INC2350842"="Cancelled by caller"
    "INC2352299"="Not Solved (Not Reproducible)"
    "INC2353210"="Solved (Permanently)"
    "INC2353629"="Solved (Permanently)"
    "INC2354577"="Duplicate Incident"
    "INC2355017"="Cancelled by caller"
    "INC2355368"="-"
    "INC2356769"="Cancelled by caller"
    "INC2357653"="Not solved (no fault found)"
    "INC2361376"="Duplicate Incident"
    "INC2364394"="Duplicate Incident"
    "INC2364549"="Cancelled by caller"
    "INC2364808"="Solved (Permanently)"
    "INC2365580"="Solved (Work Around)"
    "INC2367799"="Cancelled by caller"
    "INC2368804"="Duplicate Incident"
    "INC2369463"="Cancelled by caller"
    "INC2369858"="Solved (Permanently)"
    "INC2370810"="Solved (Work Around)"
    "INC2371106"="Solved On-Call (permanently)"
    "INC2371678"="-"
    "INC2373308"="Duplicate Incident"
    "INC2375903"="Solved (Permanently)"
    "INC2376041"="Duplicate Incident"
    "INC2377155"="-"
    "INC2379294"="Solved (Permanently)"
    "INC2379299"="-"
    "INC2382876"="Cancelled by caller"
    "INC2383807"="Duplicate Incident"
    "INC2385051"="Not solved (no fault found)"
    "INC2385290"="Solved (Work Around)"
    "INC2385957"="Cancelled by caller"
    "INC2386529"="Cancelled by caller"
    "INC2386871"="Cancelled by caller"
    "INC2387293"="Solved (Work Around)"
    "INC2390356"="Cancelled by caller"
    "INC2393406"="Duplicate Incident"
    "INC2394278"="-"
    "INC2394436"="Not Solved (Not Reproducible)"
    "INC2397103"="Cancelled by caller"
    "INC2397397"="Cancelled by caller"
    "INC2398035"="Duplicate Incident"
    "INC2398501"="Cancelled by caller"
    "INC2399454"="Not Solved (Not Reproducible)"
    "INC2400190"="Not Solved (Not Reproducible)"
    "INC2401016"="Cancelled by caller"
    "INC2401416"="Cancelled by caller"
    "INC2402455"="Not solved (no fault found)"
    "INC2403238"="Solved On-Call (workaround)"
    "INC2407535"="Solved (Permanently)"
    "INC2409075"="Solved (Permanently)"
    "INC2410190"="Not solved (no fault found)"
    "INC2410393"="-"
    "INC2410678"="Solved (Permanently)"
    "INC2411310"="Solved On-Call (permanently)"
    "INC2412382"="Duplicate Incident"
    "INC2414456"="Solved (Permanently)"
    "INC2414593"="Duplicate Incident"
    "INC2417897"="Not solved (not reproducible)"
    "INC2428872"="Not Solved (Not Reproducible)"
    "INC2429318"="Solved (Permanently)"
    "INC2443769"="Not Solved (Not Reproducible)"
    "INC2448039"="Solved (Work Around)"
    "INC2460557"="Solved (Permanently)"
    "INC2461558"="Solved (Permanently)"
    "INC2465646"="-"
    "INC2465652"="Solved (Permanently)"
    "INC2470013"="Solved (Permanently)"
    "INC2470167"="-"
    "INC2476932"="Solved (Permanently)"
    "INC2414175"="-"
    "INC2428922"="Solved (Permanently)"
    "INC2487504"="-"
    "INC2493942"="Solved (Permanently)"
}
$otherInProgRows = ($otherInProg | ForEach-Object {
    $lk = "$JIRA_BASE_URL/browse/$($_.Key)"
    $cc2 = if ($closeCodeByInc.ContainsKey($_.INC) -and $closeCodeByInc[$_.INC]) { $closeCodeByInc[$_.INC] } else { "-" }
    "<tr><td>$(Get-IncCell $_.INC)</td><td>$($_.Desc)</td><td>$(Get-PriorityForInc $_.INC $_.Summary)</td><td class='$($_.StatusClass)'>$($_.StatusText)</td><td style='font-size:10px'>$cc2</td><td>$($_.Team)</td><td>$($_.Assignee)</td><td>$($_.SP)</td><td>$($_.ETAStart)</td><td><span class='badge $($_.BadgeClass)'>$($_.RiskLevel)</span></td><td><a href='$lk' target='_blank'>$($_.Key)</a></td></tr>"
}) -join ""
$otherInProgCount = @($otherInProg).Count

# ============================================================
# EVGENI ANGELOV INCIDENTS (fixed list, .COM Active INC Backlog tab)
# Pulled from ServiceNow (snapshot). INC# links to ServiceNow; Jira link where a POK key exists.
# ============================================================
$evgeniData = @(
    @{ INC="INC2128610"; Desc="iPoker/Portal: Brazilian players on partypoker.com unable to log in on desktop client"; Pri="P4"; Status="Awaiting"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="-" }
    @{ INC="INC2219475"; Desc="iPoker/Portal: iPoker ARC lvl 3/4 journeys can't be dismissed"; Pri="P4"; Status="Awaiting"; Assignee="Kavya Bandari"; Team="POK>iPoker"; Jira="POK-37170" }
    @{ INC="INC2240779"; Desc="Single Player Impacting: cr_1489456 Cannot play Poker Cash Games"; Pri="P5"; Status="Awaiting"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="-" }
    @{ INC="INC2243131"; Desc="Non Player Impacting: TID 415535233 paused after late reg"; Pri="P5"; Status="Awaiting"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="POK-38875" }
    @{ INC="INC2251607"; Desc="iPoker/Portal: bwin.it AND Gioco Digitale Teaser carousel Issue"; Pri="P5"; Status="Awaiting"; Assignee="Upender Sangam"; Team="POK>iPoker"; Jira="POK-38864" }
    @{ INC="INC2318759"; Desc="Cash Game Issue: Real Name Cash Game Tables 200 NL Missing (Server)"; Pri="P4"; Status="Awaiting"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="-" }
    @{ INC="INC2328920"; Desc="iPoker/Portal: Responsible Gaming Link Directing to Broken Page / PP.COM"; Pri="P4"; Status="Awaiting"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-39008" }
    @{ INC="INC2333349"; Desc="iPoker/Portal: Optibet.lv leaderboard cannot be seen on the website"; Pri="P4"; Status="Awaiting"; Assignee="Upender Sangam"; Team="POK>iPoker"; Jira="POK-39044" }
    @{ INC="INC2344391"; Desc="iPoker/Portal: My Game Issue: Players unable to download hand histories"; Pri="P4"; Status="In progress"; Assignee="Mahesh Eerla"; Team="POK>iPoker"; Jira="POK-39170" }
    @{ INC="INC2375771"; Desc="Single Player: ov_xHwOsEcSbI can't register for any tournament from phone"; Pri="P4"; Status="Awaiting"; Assignee="Simhadri Madhavi"; Team="POK>.com Poker"; Jira="POK-40927" }
    @{ INC="INC2377155"; Desc="Single Player Issue: Player experiencing poker cash game freeze"; Pri="P4"; Status="In progress"; Assignee="Sampath Kumar Koninti"; Team="POK>.com Poker"; Jira="POK-39784" }
    @{ INC="INC2379299"; Desc="Multiple Player Client Issue: Technical issue in cash poker table"; Pri="P5"; Status="Awaiting"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="POK-39815" }
    @{ INC="INC2385947"; Desc="iPoker/Portal: pp_Morkwa555 tickets section issue on phone app"; Pri="P4"; Status="In progress"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-40190" }
    @{ INC="INC2392140"; Desc="iPoker/Portal: Poker pages not loading when navigating in Greek labels"; Pri="P4"; Status="Awaiting"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-40704" }
    @{ INC="INC2403118"; Desc="Transaction Investigation Request: Mystery Transaction on oe_XqapJ4DxcU"; Pri="P4"; Status="Awaiting"; Assignee="Goutham Pogaku"; Team="POK>.com Poker"; Jira="POK-40966" }
    @{ INC="INC2421455"; Desc="Tournament check user pp_JordzQc"; Pri="P4"; Status="Awaiting"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="POK-41359" }
    @{ INC="INC2434951"; Desc="Single player issue - oy_Paul5868 disconnected from specific poker tables"; Pri="P4"; Status="In progress"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="POK-44867" }
    @{ INC="INC2437045"; Desc="iPoker/Portal: VIP player pp_Guibonini2 unable to download Hand History"; Pri="P4"; Status="In progress"; Assignee="Mahesh Eerla"; Team="POK>iPoker"; Jira="POK-42403" }
    @{ INC="INC2442300"; Desc="iPoker/Portal: Google poker feed issue"; Pri="P4"; Status="In progress"; Assignee="Mahesh Eerla"; Team="POK>iPoker"; Jira="POK-42856" }
    @{ INC="INC2443872"; Desc="Player ov_EsbPlF8fVe suspended in 2021, but still accessed gameplay"; Pri="P4"; Status="Awaiting"; Assignee="Goutham Pogaku"; Team="POK>.com Poker"; Jira="POK-43122" }
    @{ INC="INC2448957"; Desc="iPoker/Portal: pe_peVTdh050893 cannot login on the Poker App"; Pri="P4"; Status="In progress"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-43173" }
    @{ INC="INC2455287"; Desc="Single customer issue: Cards not dealt in poker"; Pri="P4"; Status="In progress"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="POK-43442" }
    @{ INC="INC2456624"; Desc="iPoker/Portal: Remember Me login feature not functioning correctly"; Pri="P5"; Status="In progress"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="-" }
    @{ INC="INC2456734"; Desc="iPoker/Portal: Session issues in iPoker / fr_Voodoomamajujuu (moved to Core)"; Pri="P4"; Status="In progress"; Assignee="Ramjan Vali Shaik"; Team="LO-Core"; Jira="POK-43561 (cancelled)" }
    @{ INC="INC2457293"; Desc="ol_iaPH61CkEA: accounts marked with flag and notes lose the notes and flag"; Pri="P4"; Status="In progress"; Assignee="Goutham Pogaku"; Team="POK>.com Poker"; Jira="POK-43735" }
    @{ INC="INC2465099"; Desc="iPoker/Portal: Promotions not Visible to Stakeholders on bwin.de"; Pri="P4"; Status="In progress"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-44169" }
    @{ INC="INC2465449"; Desc="iPoker/Portal: Issue with Teaser Images on Ladbrokes Poker Site"; Pri="P4"; Status="In progress"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-43907" }
    @{ INC="INC2465646"; Desc="Partypoker.com users unable to view tournaments in their accounts"; Pri="P3"; Status="In progress"; Assignee="Naupada Kishan Patnaik"; Team="POK>.com Poker"; Jira="POK-43961" }
    @{ INC="INC2466181"; Desc="iPoker/Portal: fr_Mr.Liu Session not validated error {IN1341529}"; Pri="P4"; Status="In progress"; Assignee="Shiva Krishna Reddy Kamireddy"; Team="POK>iPoker"; Jira="POK-43743" }
    @{ INC="INC2486377"; Desc="PartyPoker.com login stuck in loop on MAC"; Pri="P4"; Status="Awaiting"; Assignee="Unassigned"; Team="POK>.com Poker"; Jira="POK-44807" }
    @{ INC="INC2489747"; Desc="Poker tables freezing"; Pri="P4"; Status="In progress"; Assignee="Sampath Kumar Koninti"; Team="POK>.com Poker"; Jira="POK-44869" }
    @{ INC="INC2490833"; Desc="Single Player Issue: Cashier error in app (PC)"; Pri="P4"; Status="New"; Assignee="Unassigned"; Team="POK>.com Poker"; Jira="POK-45068" }
    @{ INC="INC2494496"; Desc="iPoker/Portal: gd_172699725 unable to join premio matto tables"; Pri="P4"; Status="In progress"; Assignee="Ramesh Sriramula"; Team="POK>iPoker"; Jira="POK-45094" }
)
# Build a single data row (12-col template)
# Notes for the Evgeni list. .COM items = "Pending analysis" by default,
# with two specific overrides. iPoker / other teams = blank.
# ETA Review for the Evgeni list. Specific overrides, then .COM default = 2027.
function Get-EvgeniEtaReview($e) {
    if ($e.INC -eq "INC2465646") { return "In progress" }
    if ($e.INC -eq "INC2377155") { return "In progress" }
    if ($e.INC -eq "INC2489747") { return "October 2026" }
    if ($e.Team -like "*.com*" -or $e.Team -like "*.COM*") { return "2027" }
    return "-"
}
function Get-EvgeniNote($e) {
    if ($e.INC -eq "INC2465646") { return "In progress in current sprint" }
    if ($e.INC -eq "INC2377155") { return "Server bug that is blocking is currently in progress - <a href='https://entain.atlassian.net/browse/POK-43665' target='_blank'>POK-43665</a>" }
    if ($e.INC -in @("INC2434951","INC2489747","INC2455287","INC2457293")) { return "On Hold" }
    if ($e.Team -like "*.com*" -or $e.Team -like "*.COM*") { return "Pending analysis" }
    return ""
}
function Build-EvgeniRow($e) {
    $jiraCell = if ($e.Jira -eq "-") { "<span style='color:#dc3545;font-weight:700'>No info</span>" } elseif ($e.Jira -match '(POK-\d+)') { "<a href='$JIRA_BASE_URL/browse/$($matches[1])' target='_blank'>$($e.Jira)</a>" } else { $e.Jira }
    $assigneeCell = if ($e.Assignee -eq "Unassigned") { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" } else { $e.Assignee }
    $rk = Get-RiskForInc $e.INC $e.Desc 0
    $riskCell = "<span class='badge $($rk.BadgeClass)'>$($rk.RiskLevel)</span>"
    $noteCell = Get-EvgeniNote $e
    $etaReviewCell = Get-EvgeniEtaReview $e
    "<tr><td>$(Get-IncCell $e.INC)</td><td>$($e.Desc)</td><td>$($e.Pri)</td><td class='status-new'>$($e.Status)</td><td>-</td><td>$($e.Team)</td><td>$assigneeCell</td><td>-</td><td>$etaReviewCell</td><td>$riskCell</td><td>$jiraCell</td><td style='font-size:11px'>$noteCell</td></tr>"
}
# Group by team, then order by priority (P1..P5) within each team.
# Team display order: iPoker, .COM Poker, then anything else (e.g. LO-Core).
function Get-TeamRank($t) {
    switch -Wildcard ($t) { "*iPoker*" {0} "*.com*" {1} "*.COM*" {1} default {2} }
}
# Rank risk level for sorting: Very High(0) > High(1) > Medium(2) > Low(3).
function Get-RiskRank($e) {
    $rl = (Get-RiskForInc $e.INC $e.Desc 0).RiskLevel
    switch ($rl) { "Very High" {0} "High" {1} "Medium" {2} default {3} }
}
$evgeniSorted = $evgeniData | Sort-Object @{Expression={ Get-TeamRank $_.Team }}, @{Expression={ if ($_.Pri -match '(\d)') { [int]$matches[1] } else { 9 } }}, @{Expression={ Get-RiskRank $_ }}
$evgeniRows = ""
$lastTeam = $null
foreach ($e in $evgeniSorted) {
    if ($e.Team -ne $lastTeam) {
        $grpCount = @($evgeniData | Where-Object { $_.Team -eq $e.Team }).Count
        $evgeniRows += "<tr><td colspan='12' style='background:#e8e8f5;font-weight:700;color:#1a1a5e;padding:6px 8px'>$($e.Team) ($grpCount)</td></tr>"
        $lastTeam = $e.Team
    }
    $evgeniRows += Build-EvgeniRow $e
}
$evgeniCount = $evgeniData.Count
# Evgeni table has an extra far-right Notes column (13 cols total).
$evgeniHeader = "<tr><th>INC #</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Close Reason</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>ETA Review</th><th>Risk Level</th><th>Jira</th><th>Notes</th></tr>"
$evgeniColgroup = "<colgroup><col style='width:7%'><col style='width:22%'><col style='width:4%'><col style='width:8%'><col style='width:8%'><col style='width:9%'><col style='width:10%'><col style='width:3%'><col style='width:7%'><col style='width:6%'><col style='width:6%'><col style='width:10%'></colgroup>"

$closedTableHeader = "<tr><th>INC #</th><th>Short Description</th><th>Priority</th><th>Resolution</th><th>Closed Date</th><th>Assigned Team</th><th>Assignee</th><th>Jira</th></tr>"

# ============================================================
# SERVICENOW UNASSIGNED (NO JIRA) POKER INCIDENTS
# ------------------------------------------------------------
# Active ServiceNow incidents on the Poker assignment group / Poker
# subcategory / poker-squad members that are NOT yet on the Jira
# dashboard above (i.e. no POK Jira ticket linked). Assignee is taken
# from the ServiceNow ticket; Jira column shows "No Jira".
# Source: ServiceNow prod (assignment_group = LO-Poker (LO-POK)),
# pulled manually via MCP as-of the date below. The daily scheduled
# script cannot reach ServiceNow directly yet, so this list is a
# point-in-time snapshot maintained here until ServiceNow REST access
# is wired into the pull.
# ============================================================
$snAsOf = "25 Nov 2026"
$snTableHeader = $backlogHeader
# .COM squad members (matches the .COM Squad Members tab). ServiceNow incidents assigned to
# any of these people are included in the .COM Full INC Backlog, section 2.
$comSquadNames = @(
    "Lloyd Watts2", "Rajendra Prasad Kathera",
    "Naupada Kishan Patnaik", "Vithal Mavuluri",
    "Sampath Kumar Koninti", "Simhadri Madhavi",
    "Gayathri Devi Nuggu", "Bharani Kumar Adusumilli", "Pandhiri Bharath", "Saikrishna Muthoju"
)
# Recently moved to iPoker. Their incidents are listed in section 3 of the .COM Full INC Backlog for review.
$movedSquadNames = @("Mahesh Eerla", "Goutham Pogaku")
# Active ServiceNow Poker INCs with NO POK Jira ticket. Squad-member rows refreshed 6 Nov 2026
# from ServiceNow (active=true, assigned to a .COM squad member) and checked against Jira POK.
# Ramesh / Unassigned rows are kept for the ServiceNow tab but are not squad members.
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
$snOpsRows = ($snOpsData | ForEach-Object {
    "<tr><td>$(Get-IncCell $_.INC)</td><td>$($_.Desc)</td><td>$($_.Pri)</td><td class='status-new'>$($_.Status)</td><td>-</td><td>LO-Poker (LO-POK)</td><td>$($_.Assignee)</td><td>-</td><td>-</td><td>-</td><td>-</td><td><span style='color:#dc3545;font-weight:700'>No Jira</span></td></tr>"
}) -join ""

# Augment priority map with human-verified static priorities (Evgeni + SN ops)
foreach ($e in $evgeniData) { if ($e.INC -and $e.Pri -match '^P\d$') { $priByInc[$e.INC] = $e.Pri } }
foreach ($o in $snOpsData) { if ($o.INC -and $o.Pri -match '^P\d$') { if (-not $priByInc.ContainsKey($o.INC)) { $priByInc[$o.INC] = $o.Pri } } }
$comSprintIncRows = ($comSprintIncidents | ForEach-Object {
    $sc = switch ($_.StatusCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
    $sm = $_.Summary; if ($sm.Length -gt 80) { $sm = $sm.Substring(0,77) + "..." }
    if ($_.INC -eq "INC2470167" -or $_.INC -eq "INC2363803") { $sm += " (In Progress)" }
    $lk = "$JIRA_BASE_URL/browse/$($_.Key)"
    $pcell = $(Get-PriorityForInc $_.INC $_.Summary); if ($pcell -eq "-" -and $_.Pri -and $_.Pri -ne "-") { $pcell = $_.Pri }
    $cc1 = if ($closeCodeByInc.ContainsKey($_.INC) -and $closeCodeByInc[$_.INC]) { $closeCodeByInc[$_.INC] } else { "-" }
    $rk1 = Get-RiskForInc $_.INC $sm 0
    "<tr><td>$(Get-IncCell $_.INC)</td><td>$sm</td><td>$pcell</td><td class='$sc'>$($_.Status)</td><td style='font-size:10px'>$cc1</td><td>POK&gt;.com Poker</td><td>$($_.Assignee)</td><td>-</td><td>-</td><td><span class='badge $($rk1.BadgeClass)'>$($rk1.RiskLevel)</span></td><td><a href='$lk' target='_blank'>$($_.Key)</a></td></tr>"
}) -join ""

# ============================================================
# .COM FULL INC BACKLOG (tab) - Section 2 data
# Merge: SN no-Jira ops assigned to a .COM squad member (see $comSquadNames),
#        Unassigned Jira incidents suggested as .com Poker,
#        Assigned POK>.com Poker Jira incidents.
# Exclude anything already in the .COM current sprint. Unify to a common shape.
# ============================================================
$comFull = @()
$comFullSeen = @{}
function Add-ComFull($inc,$desc,$pri,$status,$statusClass,$assignee,$key,$src) {
    if ($movedSquadNames -contains $assignee) { return }   # moved to iPoker: shown in section 3
    if ($inc -and $inc -ne "-" -and $comSprintIncKeys.ContainsKey($inc)) { return }   # already in sprint section
    $dk = if ($inc -and $inc -ne "-") { $inc } else { $key }
    if ($dk -and $comFullSeen.ContainsKey($dk)) { return }
    if ($dk) { $comFullSeen[$dk] = $true }
    $script:comFull += [PSCustomObject]@{ INC=$inc; Desc=$desc; Pri=$pri; Status=$status; StatusClass=$statusClass; Assignee=$assignee; Key=$key; Source=$src }
}
# 1) SN no-Jira operational, assigned to any .COM squad member ($comSquadNames)
foreach ($o in $snOpsData) {
    if ($comSquadNames -contains $o.Assignee -or $o.Com) {
        Add-ComFull $o.INC $o.Desc $o.Pri $o.Status "status-new" $o.Assignee $(if ($o.Key) { $o.Key } else { "" }) "ServiceNow"
    }
}
# 2) Unassigned Jira incidents whose suggested team is .com Poker
foreach ($t in $unassigned) {
    $sug = Get-SuggestedTeam $t.Summary
    if (-not $sug) { $sug = "POK>.com Poker" }   # default suggestion is .COM
    if ($sug -eq "POK>.com Poker") {
        Add-ComFull $t.INC $t.Desc (Get-PriorityForInc $t.INC $t.Summary) $t.StatusText $t.StatusClass "Unassigned" $t.Key "Unassigned (suggested .COM)"
    }
}
# 3) Assigned POK>.com Poker Jira incidents
foreach ($t in $comPoker) {
    Add-ComFull $t.INC $t.Desc (Get-PriorityForInc $t.INC $t.Summary) $t.StatusText $t.StatusClass $t.Assignee $t.Key "POK>.com Poker"
}

# Sort .COM Full section 2 by Priority (P1..P5) then Risk (VH>High>Med>Low)
$comFullSorted = $comFull | Sort-Object `
    @{Expression={ if ($_.Pri -match '(\d)') { [int]$matches[1] } else { 9 } }}, `
    @{Expression={ $rl=(Get-RiskForInc $_.INC $_.Desc 0).RiskLevel; switch ($rl) { "Very High" {0} "High" {1} "Medium" {2} default {3} } }}
# Live Jira "Assigned Team" (customfield_10449) for each section-2 row, shown in its own green column.
# Separate from the "Assigned Team" column next to it (which is the dashboard's .COM categorisation).
$jiraTeamByKey = @{}
$jtKeys = @($comFullSorted | Where-Object { $_.Key -match '^[A-Z]+-\d+$' } | ForEach-Object { $_.Key } | Select-Object -Unique)
for ($jt = 0; $jt -lt $jtKeys.Count; $jt += 50) {
    $jtChunk = $jtKeys[$jt..([Math]::Min($jt + 49, $jtKeys.Count - 1))]
    try {
        $jtBody = @{ jql = "key in (" + ($jtChunk -join ",") + ")"; maxResults = 100; fields = @("customfield_10449") } | ConvertTo-Json -Compress
        $jtRes = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/api/3/search/jql" -Method POST -Headers $headers -Body $jtBody
        foreach ($ji in @($jtRes.issues)) { $jiraTeamByKey[$ji.key] = $(if ($ji.fields.customfield_10449 -and $ji.fields.customfield_10449.value) { $ji.fields.customfield_10449.value } else { "" }) }
    } catch { Write-Host "  [com-full] Jira Assigned Team lookup failed: $($_.Exception.Message)" }
}
Write-Host ".COM Full INC Backlog: Jira Assigned Team looked up for $($jiraTeamByKey.Count) of $($jtKeys.Count) Jira keys"
$comFullHeader = "<tr><th>INC #</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Close Reason</th><th>Jira Assigned Team</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>Risk Level</th><th>Jira</th></tr>"
$comFullColgroup = "<colgroup><col style='width:8%'><col style='width:25%'><col style='width:5%'><col style='width:8%'><col style='width:10%'><col style='width:9%'><col style='width:9%'><col style='width:9%'><col style='width:3%'><col style='width:7%'><col style='width:7%'></colgroup>"
$comFullRows = ($comFullSorted | ForEach-Object {
    $rk = Get-RiskForInc $_.INC $_.Desc 0
    $riskCell = "<span class='badge $($rk.BadgeClass)'>$($rk.RiskLevel)</span>"
    $incCell = if ($_.INC -and $_.INC -ne "-") { Get-IncCell $_.INC } else { "-" }
    $jiraCell = if ($_.Key) { "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>" } else { "<span style='color:#dc3545;font-weight:700'>No Jira</span>" }
    $asgCell = if ($_.Assignee -eq "Unassigned") { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" } else { $_.Assignee }
    $ccF = if ($closeCodeByInc -and $closeCodeByInc.ContainsKey($_.INC) -and $closeCodeByInc[$_.INC]) { $closeCodeByInc[$_.INC] } else { "-" }
    $ccFcell = if ($ccF -ne "-") { $st = if ($ccF -like "Cancelled*") { " style='color:#d9534f;font-weight:600'" } else { "" }; "<span$st>$ccF</span>" } else { "-" }
    $jtCell = if (-not $_.Key) { "<span style='color:#999'>-</span>" } elseif ($jiraTeamByKey.ContainsKey($_.Key)) { $(if ($jiraTeamByKey[$_.Key]) { "<span style='color:#28a745;font-weight:600'>" + ($jiraTeamByKey[$_.Key] -replace '>','&gt;') + "</span>" } else { "<span style='color:#999;font-style:italic'>Not set</span>" }) } else { "<span style='color:#999'>-</span>" }
    "<tr><td>$incCell</td><td>$($_.Desc)</td><td>$($_.Pri)</td><td class='$($_.StatusClass)'>$($_.Status)</td><td style='font-size:10px'>$ccFcell</td><td>$jtCell</td><td>POK&gt;.com Poker</td><td>$asgCell</td><td>-</td><td>$riskCell</td><td>$jiraCell</td></tr>"
}) -join ""
$comFullCount = @($comFull).Count

# ============================================================
# .COM FULL INC BACKLOG - Section 3: open incidents assigned to squad members who moved to iPoker
# (Jira open POK incidents + ServiceNow no-Jira snapshot), for review.
# ============================================================
$movedIncs = @(); $movedSeen = @{}
foreach ($t in $tickets) {
    if ($movedSquadNames -contains $t.Assignee) {
        $dk = if ($t.INC -and $t.INC -ne "-") { $t.INC } else { $t.Key }
        if ($movedSeen.ContainsKey($dk)) { continue }; $movedSeen[$dk] = $true
        $movedIncs += [PSCustomObject]@{ INC=$t.INC; Desc=$t.Desc; Pri=(Get-PriorityForInc $t.INC $t.Summary); Status=$t.StatusText; StatusClass=$t.StatusClass; Assignee=$t.Assignee; Key=$t.Key; Team=$t.Team }
    }
}
foreach ($o in $snOpsData) {
    if ($movedSquadNames -contains $o.Assignee) {
        if ($movedSeen.ContainsKey($o.INC)) { continue }; $movedSeen[$o.INC] = $true
        $movedIncs += [PSCustomObject]@{ INC=$o.INC; Desc=$o.Desc; Pri=$o.Pri; Status=$o.Status; StatusClass="status-new"; Assignee=$o.Assignee; Key=""; Team="ServiceNow (no Jira)" }
    }
}
$movedRows = ($movedIncs | Sort-Object Assignee, @{Expression={ if ($_.Pri -match '(\d)') { [int]$matches[1] } else { 9 } }} | ForEach-Object {
    $rk = Get-RiskForInc $_.INC $_.Desc 0
    $riskCell = "<span class='badge $($rk.BadgeClass)'>$($rk.RiskLevel)</span>"
    $incCell = if ($_.INC -and $_.INC -ne "-") { Get-IncCell $_.INC } else { "-" }
    $jiraCell = if ($_.Key) { "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>" } else { "<span style='color:#dc3545;font-weight:700'>No Jira</span>" }
    $teamCell = "$($_.Team)" -replace '>', '&gt;'
    "<tr><td>$incCell</td><td>$($_.Desc)</td><td>$($_.Pri)</td><td class='$($_.StatusClass)'>$($_.Status)</td><td>-</td><td>$teamCell</td><td>$($_.Assignee)</td><td>-</td><td>$riskCell</td><td>$jiraCell</td></tr>"
}) -join ""
if (-not $movedRows) { $movedRows = "<tr><td colspan='10' style='text-align:center;color:#999'>No open incidents assigned to Mahesh Eerla or Goutham Pogaku.</td></tr>" }
$movedCount = @($movedIncs).Count

# ============================================================
# .COM PREVIOUS SPRINT INCs (tab) - live scan of closed .COM sprints 01-18
# Collect incident-type tickets (or any ticket carrying an INC number),
# deduped across sprints. Preserve status (incl. Closed) and priority.
# ============================================================
Write-Host "Scanning previous .COM sprints for incidents..."
# Sprints 1-6 (old ids) + every CLOSED .COM sprint from Sprint 7 on, discovered live from board 520.
$prevComSprintIds = @(5719,5722,5724,5717,5726,5721) + @($closedComSprints | Where-Object { $_.N -ge 7 } | ForEach-Object { $_.Id })
if (@($closedComSprints).Count -eq 0) { $prevComSprintIds = @(5719,5722,5724,5717,5726,5721,33521,35072,36156,36875,38586,40184,41609,42944,44379,46092,47445,48691,47446) }
$sprintNumById = @{}; foreach ($cs in $comBoardSprints) { $sprintNumById[$cs.Id] = $cs.N }
$prevAutoSprints = @{}   # Jira key -> sprint numbers it appeared in (for incidents new since the manual maps)
# Map Jira named priority -> P-level
function ConvertTo-PLevel($name) {
    # Incident priority (P1-P5) comes from ServiceNow ONLY. Jira priority (Highest/High/Medium/Low/Lowest)
    # has NO correlation to P-levels and must NEVER be mapped. Only pass through an explicit P-level.
    if (-not $name) { return "-" }
    if ($name -match "(P[1-5])") { return $matches[1] }
    return "-"
}
# Prefer the authoritative SN priority; fall back to the Jira-derived P-level.
function Resolve-PrevPri($inc, $jiraP) {
    if ($inc -and $snPriByInc.ContainsKey($inc)) { return $snPriByInc[$inc] }
    if ($jiraP) { return $jiraP }
    return "-"
}
$prevSprintIncs = @()
$prevSeen = @{}
# Jira keys handled manually via $prevExtra (below) � skip them in the board scan so we do not get a duplicate auto-row.
# NB: incident P-level comes from ServiceNow only; the board scan's Jira->P fallback must not own these rows.
@("POK-43283") | ForEach-Object { $prevSeen[$_] = $true }
foreach ($sid in $prevComSprintIds) {
    $st = 0
    do {
        try {
            $rr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/agile/1.0/sprint/$sid/issue?startAt=$st&maxResults=100&fields=summary,status,assignee,issuetype,priority" -Method GET -Headers $headers
        } catch { break }
        foreach ($bi in @($rr.issues)) {
            $isInc = ($bi.fields.issuetype.name -eq "Incident") -or ($bi.fields.summary -match "INC\d+")
            if ($isInc -and $sprintNumById.ContainsKey($sid)) {
                if (-not $prevAutoSprints.ContainsKey($bi.key)) { $prevAutoSprints[$bi.key] = New-Object System.Collections.ArrayList }
                [void]$prevAutoSprints[$bi.key].Add($sprintNumById[$sid])
            }
            if ($isInc -and -not $prevSeen.ContainsKey($bi.key)) {
                $prevSeen[$bi.key] = $true
                $m = [regex]::Match($bi.fields.summary, "(INC\d+)")
                $incNum = if ($m.Success) { $m.Value } else { "-" }
                $asg = if ($bi.fields.assignee) { $bi.fields.assignee.displayName } else { "Unassigned" }
                $prName = if ($bi.fields.priority) { $bi.fields.priority.name } else { "" }
                $desc = $bi.fields.summary -replace "^INC\d+\s*-?\s*(P\d+\s*-?\s*)?", ""
                if ($desc.Length -gt 80) { $desc = $desc.Substring(0,77) + "..." }
                $prevSprintIncs += [PSCustomObject]@{ Key=$bi.key; INC=$incNum; Desc=$desc; Pri=(Resolve-PrevPri $incNum (ConvertTo-PLevel $prName)); Status=$bi.fields.status.name; StatusCat=$bi.fields.status.statusCategory.name; Assignee=$asg; Summary=$bi.fields.summary }
            }
        }
        $st += 100
        $tot = if ($rr.PSObject.Properties["total"]) { $rr.total } else { $st }
    } while ($st -lt $tot)
}
Write-Host "Previous-sprint incidents found: $($prevSprintIncs.Count)"

# --- Resolved dates from ServiceNow (resolved_at, dd MMM yyyy). Blank = still open/awaiting. ---
$resolvedByInc = @{
    "INC2268525"="18 Mar 2026"; "INC2277161"="16 Apr 2026"; "INC2278664"="01 Jul 2026"; "INC2282175"="28 Jan 2026"
    "INC2290003"="23 Jun 2026"; "INC2292749"="25 May 2026"; "INC2308094"="23 Jun 2026"; "INC2311032"="08 Apr 2026"
    "INC2311517"="01 Apr 2026"; "INC2317052"="15 Apr 2026"; "INC2318320"="30 Mar 2026"; "INC2319141"="30 Jan 2026"
    "INC2323625"="06 May 2026"; "INC2323846"="27 Aug 2026"; "INC2333965"="09 Feb 2026"; "INC2347567"="04 Jun 2026"
    "INC2348619"="14 Apr 2026"; "INC2349582"="27 Jul 2026"; "INC2350616"="02 Apr 2026"; "INC2353210"="05 Mar 2026"
    "INC2357653"="18 May 2026"; "INC2365580"="26 Mar 2026"; "INC2375903"="21 Jul 2026"; "INC2394278"="15 Sep 2026"
    "INC2394436"="01 Sep 2026"; "INC2397103"="04 Jun 2026"; "INC2401016"="04 Jun 2026"; "INC2409075"="29 May 2026"
    "INC2414456"="02 Jun 2026"; "INC2417897"="09 Jun 2026"; "INC2428922"="04 Jul 2026"; "INC2429318"="14 Jul 2026"
    "INC2443769"="14 Jul 2026"; "INC2460557"="04 Aug 2026"; "INC2461558"="15 Sep 2026"; "INC2465652"="15 Sep 2026"
    "INC2470013"="11 Sep 2026"; "INC2476932"="23 Sep 2026"; "INC2493942"="23 Sep 2026"
    "INC2170944"="11 Jun 2026"
    "INC2215792"="10 Jun 2026"
    "INC2219433"="12 Jun 2026"
    "INC2231682"="15 Jun 2026"
    "INC2239355"="15 Jun 2026"
    "INC2250352"="16 Apr 2026"
    "INC2254587"="04 Feb 2026"
    "INC2259398"="13 Apr 2026"
    "INC2264436"="12 Jun 2026"
    "INC2266277"="29 Jan 2026"
    "INC2269545"="12 Mar 2026"
    "INC2271709"="01 Feb 2026"
    "INC2293541"="20 Mar 2026"
    "INC2297085"="09 Jun 2026"
    "INC2308304"="29 Jan 2026"
    "INC2309983"="11 Feb 2026"
    "INC2312305"="12 Mar 2026"
    "INC2313421"="30 Jan 2026"
    "INC2313425"="22 Jan 2026"
    "INC2313746"="18 Mar 2026"
    "INC2316472"="18 May 2026"
    "INC2318133"="11 Jun 2026"
    "INC2318966"="13 Feb 2026"
    "INC2319268"="29 Jan 2026"
    "INC2322930"="27 Jan 2026"
    "INC2323077"="16 Apr 2026"
    "INC2323245"="30 Jan 2026"
    "INC2326434"="13 Apr 2026"
    "INC2328959"="05 Jun 2026"
    "INC2329056"="04 Feb 2026"
    "INC2330242"="25 Feb 2026"
    "INC2331887"="05 Jun 2026"
    "INC2331921"="09 Jun 2026"
    "INC2332557"="06 Feb 2026"
    "INC2337431"="09 Mar 2026"
    "INC2339704"="16 Feb 2026"
    "INC2346268"="11 May 2026"
    "INC2346941"="25 May 2026"
    "INC2347381"="25 Feb 2026"
    "INC2349060"="04 Mar 2026"
    "INC2350842"="08 Apr 2026"
    "INC2352299"="14 May 2026"
    "INC2353629"="05 Mar 2026"
    "INC2354577"="06 Mar 2026"
    "INC2355017"="18 Mar 2026"
    "INC2356769"="11 Jun 2026"
    "INC2361376"="05 Jun 2026"
    "INC2364394"="18 Mar 2026"
    "INC2364549"="20 Mar 2026"
    "INC2364808"="26 Jun 2026"
    "INC2367799"="08 Jun 2026"
    "INC2368804"="05 Jun 2026"
    "INC2369463"="06 Apr 2026"
    "INC2369858"="07 Apr 2026"
    "INC2370810"="09 Apr 2026"
    "INC2371106"="30 Mar 2026"
    "INC2371678"="05 Jun 2026"
    "INC2373308"="31 Mar 2026"
    "INC2376041"="06 Apr 2026"
    "INC2379294"="13 May 2026"
    "INC2382876"="11 Jun 2026"
    "INC2383807"="05 Jun 2026"
    "INC2385051"="17 Apr 2026"
    "INC2385290"="24 May 2026"
    "INC2385957"="31 Jul 2026"
    "INC2386529"="05 May 2026"
    "INC2386871"="08 May 2026"
    "INC2387293"="05 Jun 2026"
    "INC2390356"="05 May 2026"
    "INC2393406"="29 Apr 2026"
    "INC2397397"="08 May 2026"
    "INC2398035"="06 May 2026"
    "INC2398501"="08 Jun 2026"
    "INC2399454"="08 May 2026"
    "INC2400190"="08 Jun 2026"
    "INC2401416"="17 Sep 2026"
    "INC2402455"="12 May 2026"
    "INC2403238"="22 May 2026"
    "INC2407535"="14 Jun 2026"
    "INC2410190"="22 May 2026"
    "INC2410678"="28 May 2026"
    "INC2411310"="01 Sep 2026"
    "INC2412382"="26 May 2026"
    "INC2414593"="29 May 2026"
    "INC2428872"="23 Jun 2026"
    "INC2448039"="23 Jul 2026"
}

# --- Ever-P3 tracking + inject P3-flagged INCs that arent in the scanned sprints ---
# "Marked as P3 at some point?" � Yes + date where known (from ServiceNow priority-change notes / Slack).
$everP3 = @{
    "INC2363803" = "Yes"
    "INC2465646" = "Yes"
    "INC2414456" = "Yes"
    "INC2470013" = "Yes"
    "INC2476932" = "Yes - 27 Aug 2026 (P1 -> P3)"
    "INC2470167" = "Yes - 17 Aug 2026"
    "INC2428922" = "Yes - Jun 2026"
    "INC2379299" = "Yes - 19 May 2026 (later P3 -> P5)"
    "INC2417897" = "Yes - 02 Jun 2026 (Slack; SN now P4)"
    "INC2487504" = "Yes"
    "INC2493942" = "Yes"
    "INC2414175" = "Yes"
    "INC2410678" = "Yes - 22 May 2026"
    "INC2414593" = "Yes - 29 May 2026"
    "INC2448039" = "Yes - 20 Jul 2026"
    "INC2502154" = "Yes - Q4 Sprint 20 (P3 in title; POK-45850)"
    "INC2460480" = "Yes - 04 Aug 2026 (Sprint 15; re-raised as POK-46257 in Sprint 22)"
}
# P3-flagged poker INCs that were NOT picked up by the .COM sprint-board scan � inject them so the tab is complete.
# INC : Desc : SN priority : Status : StatusCat : Jira key (POK cross-check)
$prevExtra = @(
    [PSCustomObject]@{ INC="INC2363803"; Desc="iPoker/Portal: Multiple Player Hand Replayer Issue: Optibet.ee players are not able to use the Poker replay button on the poker tables (In Progress)"; Pri="P4"; Status="In Progress"; StatusCat="In Progress"; Key="POK-44962"; Assignee="Mahesh Eerla" }
    [PSCustomObject]@{ INC="INC2470167"; Desc="Poker Notes disappearing on Optibet (In Progress)"; Pri="P3"; Status="In Progress"; StatusCat="In Progress"; Key="POK-43924"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2428922"; Desc="Multiple players can't log in to the poker app (Optibet.lv)"; Pri="P3"; Status="Closed"; StatusCat="Done"; Key=""; Assignee="Mohammed Samad" }
    [PSCustomObject]@{ INC="INC2476932"; Desc="Issue with our Poker Client (VC reCaptcha)"; Pri="P3"; Status="Resolved"; StatusCat="Done"; Key="POK-44242"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2417897"; Desc="Crystalbet Login Issue: Crystalbet Poker app not working"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41364"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2487504"; Desc="Danske Spil | C4 | Safe Poker | Entain PokerCashGame EOD"; Pri="P3"; Status="In Progress"; StatusCat="In Progress"; Key=""; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2493942"; Desc="Poker ACQ Landing Pages Are Experiencing Technical Errors"; Pri="P3"; Status="Resolved"; StatusCat="Done"; Key=""; Assignee="Mahesh Eerla" }
    [PSCustomObject]@{ INC="INC2414175"; Desc="Client Rakeback Issue: Rakeback points calculation (Optibet.ee)"; Pri="P4"; Status="In Progress"; StatusCat="In Progress"; Key="POK-41236"; Assignee="LO-CRM" }
    [PSCustomObject]@{ INC="INC2318759"; Desc="Cash Game Issue: Real Name Cash Game Tables 200 NL Missing (Server)"; Pri="P4"; Status="Awaiting"; StatusCat="In Progress"; Key="POK-43984"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2490533"; Desc="VIP has a technical problem with the tables (Optibet)"; Pri="P5"; Status="In Progress"; StatusCat="In Progress"; Key="POK-44940"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2467254"; Desc="sbgreece CUSTOMER_ACCOUNT_TRAN XML Validation Failure - Missing Payment Provider Fields"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-45130"; Assignee="Rajendra Prasad Kathera" }
    [PSCustomObject]@{ INC="INC2170944"; Desc="Single Player Hand History Issue - Poker Hand dispute (partypoker.com)"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38870"; Assignee="Mridul Biswas" }
    [PSCustomObject]@{ INC="INC2215792"; Desc="iPoker/Portal Blog Nav Issue: on.partypoker.ca Blog Issue"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38871"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2219433"; Desc="Poker Club Issue: pp_LBC888 unable to create a club"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38882"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2231682"; Desc="Show Cards Options Remained After Hand Ended"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38838"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2239355"; Desc="App Banner Issue (Client): PartyPoker Mobile App"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38861"; Assignee="Banisetty Avinash" }
    [PSCustomObject]@{ INC="INC2250352"; Desc="Chat Issue: pd_pospisil999 unable to use chat while playing poker"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38883"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2254587"; Desc="Multiplayer Screen Name Issue: new .de players can't set screenname"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38841"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2259398"; Desc="Location Issue: br_MAMALIOGKAS getting location error on client"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38862"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2264436"; Desc="Android Issue: cr_1205122 unable to access the application"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38839"; Assignee="Prem Kumar Adepu" }
    [PSCustomObject]@{ INC="INC2266277"; Desc="MyGame whiz issue: oe_r3UAZxgXXI unable to download hand history"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38855"; Assignee="Aila Supriya" }
    [PSCustomObject]@{ INC="INC2269545"; Desc=".de post login window reappearing in poker VC lobby"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38845"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2271709"; Desc="Session Limit Issue: frequent errors causing disconnections"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38900"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2293541"; Desc="Ladbrokes App not showing personal data section"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39036"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2297085"; Desc="Danske Spil Transaction: amount deducted while logged out"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38877"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2308304"; Desc="MyGame Issue: pp_Berzerk8 unable to access MyGame in lobby"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38849"; Assignee="Aila Supriya" }
    [PSCustomObject]@{ INC="INC2309983"; Desc="Client Issue: pp_Punters97 software closing after login"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38858"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2312305"; Desc="Notes Issue: pp_asbarreto facing notes issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38850"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2313421"; Desc="SAFE Error BWIN pokertournament"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38869"; Assignee="Santoshaswathi Mishra" }
    [PSCustomObject]@{ INC="INC2313425"; Desc="Danske Spil SAFE Error BWIN pokertournament"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38867"; Assignee="Santoshaswathi Mishra" }
    [PSCustomObject]@{ INC="INC2313746"; Desc="Re-entry query: pp_MariaDark"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38874"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2316472"; Desc="MAC Issue: tournament filter app issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38851"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2318133"; Desc="Android poker app issue on Xiaomi device"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38852"; Assignee="Prem Kumar Adepu" }
    [PSCustomObject]@{ INC="INC2318966"; Desc="Danske Spil SAFE error BWIN_EOD"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38868"; Assignee="Santoshaswathi Mishra" }
    [PSCustomObject]@{ INC="INC2319268"; Desc="MyGame unavailable (server) Danske Spil"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-38863"; Assignee="Aila Supriya" }
    [PSCustomObject]@{ INC="INC2322930"; Desc="DS Mac poker app crash, single customer"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38896"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2323077"; Desc="pd_Nostersblade unable to see other player chip balance"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38897"; Assignee="Prem Kumar Adepu" }
    [PSCustomObject]@{ INC="INC2323245"; Desc="pp_HiMePlz unable to connect to the server on client"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38898"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2326434"; Desc="iOS: pp_Coby147Max unable to login (.com)"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38935"; Assignee="Banisetty Avinash" }
    [PSCustomObject]@{ INC="INC2326441"; Desc="Deposit Issue: pp_EvDawg2003 unable to reopen products"; Pri="P4"; Status="In Progress"; StatusCat="In Progress"; Key="POK-38936"; Assignee="Shruthi Medchalam Sri" }
    [PSCustomObject]@{ INC="INC2328959"; Desc="MyGame Issue: pp_Leodensian MyGame not loading"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38964"; Assignee="Mahesh Eerla" }
    [PSCustomObject]@{ INC="INC2329056"; Desc="MAC Tahoe: pp_ifeeellucky poker app issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38965"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2330242"; Desc="Coral Android app display issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-38980"; Assignee="Prem Kumar Adepu" }
    [PSCustomObject]@{ INC="INC2331887"; Desc="Bounty Payout Issue: tournament 418490307 pd_Balui"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39021"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2331921"; Desc="ds_1098884 poker tourney issues"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39022"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2332557"; Desc="MAC Tahoe: oy_James5060 poker app issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39032"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2337431"; Desc="pp_Noble8fold losing connection, client crashes"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39096"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2339704"; Desc="MAC Tahoe: pp_xxtilter69xx420 app keeps crashing"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39114"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2346268"; Desc="Failed login attempts observed (server)"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39180"; Assignee="Nikolay Panov" }
    [PSCustomObject]@{ INC="INC2346941"; Desc="Notes: pp_iagolamego cannot create notes"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39195"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2347381"; Desc="oe_bIAGzQH0Aq poker cash games error"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39208"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2349060"; Desc="Login: oe_V1wzkDLJkq poker client login issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39248"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2350842"; Desc="Login: by_byrXNP308492 unable to login"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39258"; Assignee="Prem Kumar Adepu" }
    [PSCustomObject]@{ INC="INC2352299"; Desc="Client Navigation: Sports to Casino issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40666"; Assignee="Simhadri Madhavi" }
    [PSCustomObject]@{ INC="INC2353629"; Desc="BO Issue: unable to change prize structures"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39286"; Assignee="Vithal Mavuluri" }
    [PSCustomObject]@{ INC="INC2354577"; Desc="Poker client crashes: pp_Kesh2Much"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39289"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2355017"; Desc="MAC: pp_Section52 internal error after update"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39351"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2356769"; Desc="iOS: oy_JuxterTwist app freezing during game"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39296"; Assignee="Simhadri Madhavi" }
    [PSCustomObject]@{ INC="INC2361376"; Desc="iOS: oy_bigwicks unable to play cash games"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39355"; Assignee="Simhadri Madhavi" }
    [PSCustomObject]@{ INC="INC2364394"; Desc="Replay mode is not working"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39431"; Assignee="Mahesh Eerla" }
    [PSCustomObject]@{ INC="INC2364549"; Desc="MAC: unable to register for poker tournaments"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39433"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2364808"; Desc="iOS mobile application issues"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39435"; Assignee="Simhadri Madhavi" }
    [PSCustomObject]@{ INC="INC2367799"; Desc="iPoker GDIT registration black page"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39470"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2368804"; Desc="Hand History Viewing Issue: pd_MihaiD"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39479"; Assignee="Mahesh Eerla" }
    [PSCustomObject]@{ INC="INC2369463"; Desc="Notes: bz_Luckyme_4968 unable to view notes"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39485"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2369858"; Desc="Coral poker tickets display issue"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-39558"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2370810"; Desc="eProtector: discrepancy/delay in alerts"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39579"; Assignee="Goutham Pogaku" }
    [PSCustomObject]@{ INC="INC2371106"; Desc="Partypoker P`$: .Com T&C update request"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39578"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2371678"; Desc="MyGame: pp_ajcpp123 unable to open previous hands"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39570"; Assignee="Mahesh Eerla" }
    [PSCustomObject]@{ INC="INC2373308"; Desc="Tickets Display Coral: missing poker tickets"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39580"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2376041"; Desc="oe_O3S2q9d8YF unable to join poker tables"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39783"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2379294"; Desc="Coral poker tickets display issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39816"; Assignee="Ramesh Sriramula" }
    [PSCustomObject]@{ INC="INC2382876"; Desc="Coral teaser image misalignment"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-39944"; Assignee="Simhadri Madhavi" }
    [PSCustomObject]@{ INC="INC2383807"; Desc="Notes: bz_Luckyme_4968 unable to view notes"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40034"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2385051"; Desc="Drop Investigation: POKER drop across all Ontario labels"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40172"; Assignee="Rajendra Prasad Kathera" }
    [PSCustomObject]@{ INC="INC2385290"; Desc="ry_Benni88888 stuck winnings in poker wallet"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40189"; Assignee="Marin Shiyashki" }
    [PSCustomObject]@{ INC="INC2385957"; Desc="Ladbrokes/Coral EUR10 poker ticket not credited"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40191"; Assignee="RoselleJeneve Galvez" }
    [PSCustomObject]@{ INC="INC2386529"; Desc="Ladbrokes poker download client issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40212"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2386871"; Desc="PartyPoker cash game lobby issues"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-40768"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2387293"; Desc="Mystery bounty not received: oe_IpZVUpBu6b"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40323"; Assignee="Goutham Pogaku" }
    [PSCustomObject]@{ INC="INC2390356"; Desc="pp_brainscan147 app issues after update"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40640"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2393406"; Desc="Unable to see hand history, lobby not refreshing"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40761"; Assignee="Anurag Gusain" }
    [PSCustomObject]@{ INC="INC2397397"; Desc="gd_alessia39X55 cannot login onto Poker App"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40801"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2398035"; Desc="Notes: pp_MaNogueira23 unable to create/edit notes"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40802"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2398501"; Desc="gd_Silvana04B99 unable to use poker app"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40883"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2399454"; Desc="Optibet desktop poker client + Party BO issues"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40890"; Assignee="Naupada Kishan Patnaik" }
    [PSCustomObject]@{ INC="INC2400190"; Desc="ROW back office tourney search not working"; Pri="P5"; Status="Closed"; StatusCat="Done"; Key="POK-40901"; Assignee="Mridul Biswas" }
    [PSCustomObject]@{ INC="INC2401416"; Desc="Geolocation: oe_SJHFZUHUlZ IP issue"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40906"; Assignee="Nikolay Panov" }
    [PSCustomObject]@{ INC="INC2402455"; Desc="Missing language option in Bwin.de client"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40948"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2403238"; Desc="pp_brainscan147 app issues after update"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-40967"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2407535"; Desc="Casino Spins drop in overall P1 cluster"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41001"; Assignee="Raviteja Gollamandala" }
    [PSCustomObject]@{ INC="INC2410190"; Desc="Observed drop in POKER MTCT Tourney"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41134"; Assignee="Mridul Biswas" }
    [PSCustomObject]@{ INC="INC2410678"; Desc="Stuck FF Tables after INC2410169"; Pri="P3"; Status="Closed"; StatusCat="Done"; Key="POK-41166"; Assignee="Rajendra Prasad Kathera" }
    [PSCustomObject]@{ INC="INC2411310"; Desc="cr_107362 unable to register for poker tournaments"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41167"; Assignee="Simhadri Madhavi" }
    [PSCustomObject]@{ INC="INC2412382"; Desc="Stuck funds on Fast Forward NLH (`$100-`$200)"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41202"; Assignee="Goutham Pogaku" }
    [PSCustomObject]@{ INC="INC2414593"; Desc="br_Foxtrot_158655 unable to login via desktop software"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41244"; Assignee="Goutham Pogaku" }
    [PSCustomObject]@{ INC="INC2428872"; Desc="Crystalbet Login: Crystalbet poker app not working"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-41755"; Assignee="Sampath Kumar Koninti" }
    [PSCustomObject]@{ INC="INC2448039"; Desc="Count mismatch DE MultiPlayerMatchResult (bwin/Ladbrokes)"; Pri="P4"; Status="Closed"; StatusCat="Done"; Key="POK-43192"; Assignee="Naupada Kishan Patnaik" }
)
foreach ($e in $prevExtra) {
    if (-not $prevSeen.ContainsKey($e.INC)) {
        $prevSeen[$e.INC] = $true
        $prevSprintIncs += [PSCustomObject]@{ Key=$e.Key; INC=$e.INC; Desc=$e.Desc; Pri=$e.Pri; Status=$e.Status; StatusCat=$e.StatusCat; Assignee=$e.Assignee; Summary=$e.Desc }
    }
}
# --- Jira Sprint field (customfield_10020): the .COM sprint the ticket was in when closed. Blank = no sprint assigned. ---
$sprintByInc = @{
    "INC2268525"="05"
    "INC2277161"="17"
    "INC2278664"="07"
    "INC2282175"="02"
    "INC2290003"="12"
    "INC2292749"="01"
    "INC2308094"="12"
    "INC2311032"="05"
    "INC2311517"="06"
    "INC2317052"="06"
    "INC2318320"="05"
    "INC2319141"="02"
    "INC2323625"="09"
    "INC2323846"="13"
    "INC2333965"="03"
    "INC2344391"="05"
    "INC2347567"="05"
    "INC2348619"="05"
    "INC2349582"="08"
    "INC2350616"="05"
    "INC2353210"="05"
    "INC2355368"="05"
    "INC2357653"="10"
    "INC2365580"="06"
    "INC2375903"="14"
    "INC2377155"="16"
    "INC2379299"="11"
    "INC2394278"="15"
    "INC2394436"="13"
    "INC2397103"="11"
    "INC2401016"="11"
    "INC2409075"="11"
    "INC2410393"="10"
    "INC2414456"="11"
    "INC2429318"="14"
    "INC2443769"="14"
    "INC2460557"="15"
    "INC2461558"="18"
    "INC2465646"="18"
    "INC2465652"="18"
    "INC2470013"="18"
}
# --- Reconciled status per INC (Jira status vs ServiceNow state/close_code) ---
#   Resolved | Closed / Cancelled | Cancelled | Open | CONFLICT (SN resolved but Jira cancelled)
$reconByInc = @{
    "INC2170944"="Resolved"
    "INC2215792"="Closed / Cancelled"
    "INC2219433"="Resolved"
    "INC2231682"="Resolved"
    "INC2239355"="Resolved"
    "INC2250352"="Closed / Cancelled"
    "INC2254587"="Resolved"
    "INC2259398"="Closed / Cancelled"
    "INC2264436"="Resolved"
    "INC2266277"="Resolved"
    "INC2268525"="Resolved"
    "INC2269545"="Closed / Cancelled"
    "INC2271709"="Closed / Cancelled"
    "INC2277161"="Closed / Cancelled"
    "INC2278664"="Resolved"
    "INC2282175"="Resolved"
    "INC2290003"="Resolved"
    "INC2292749"="Resolved"
    "INC2293541"="Resolved"
    "INC2297085"="Closed / Cancelled"
    "INC2308094"="Resolved"
    "INC2308304"="Resolved"
    "INC2309983"="Closed / Cancelled"
    "INC2311032"="Resolved"
    "INC2311517"="Resolved"
    "INC2312305"="Closed / Cancelled"
    "INC2313421"="Resolved"
    "INC2313425"="Resolved"
    "INC2313746"="Closed / Cancelled"
    "INC2316472"="Resolved"
    "INC2317052"="Resolved"
    "INC2318133"="Closed / Cancelled"
    "INC2318320"="Resolved"
    "INC2318966"="Resolved"
    "INC2319141"="Resolved"
    "INC2319268"="Resolved"
    "INC2322930"="Resolved"
    "INC2323077"="Closed / Cancelled"
    "INC2323245"="Closed / Cancelled"
    "INC2323625"="Resolved"
    "INC2323846"="Resolved"
    "INC2326434"="Closed / Cancelled"
    "INC2326441"="Open"
    "INC2328959"="Resolved"
    "INC2329056"="Resolved"
    "INC2330242"="Resolved"
    "INC2331887"="Resolved"
    "INC2331921"="Closed / Cancelled"
    "INC2332557"="Resolved"
    "INC2333965"="Resolved"
    "INC2337431"="Closed / Cancelled"
    "INC2339704"="Resolved"
    "INC2344391"="Open"
    "INC2346268"="Closed / Cancelled"
    "INC2346941"="Closed / Cancelled"
    "INC2347381"="Resolved"
    "INC2347567"="Resolved"
    "INC2348619"="Resolved"
    "INC2349060"="Closed / Cancelled"
    "INC2349582"="Resolved"
    "INC2350616"="Resolved"
    "INC2350842"="Closed / Cancelled"
    "INC2352299"="Resolved"
    "INC2353210"="Resolved"
    "INC2353629"="Resolved"
    "INC2354577"="Resolved"
    "INC2355017"="Closed / Cancelled"
    "INC2355368"="Open"
    "INC2356769"="Closed / Cancelled"
    "INC2357653"="Resolved"
    "INC2361376"="Resolved"
    "INC2364394"="Resolved"
    "INC2364549"="Closed / Cancelled"
    "INC2364808"="Resolved"
    "INC2365580"="Resolved"
    "INC2367799"="Closed / Cancelled"
    "INC2368804"="Resolved"
    "INC2369463"="Closed / Cancelled"
    "INC2369858"="Resolved"
    "INC2370810"="Resolved"
    "INC2371106"="Resolved"
    "INC2371678"="Resolved"
    "INC2373308"="Resolved"
    "INC2375903"="Resolved"
    "INC2376041"="Resolved"
    "INC2377155"="Open"
    "INC2379294"="Resolved"
    "INC2379299"="Open"
    "INC2382876"="Closed / Cancelled"
    "INC2383807"="Resolved"
    "INC2385051"="Resolved"
    "INC2385290"="Resolved"
    "INC2385957"="Cancelled"
    "INC2386529"="Closed / Cancelled"
    "INC2386871"="Closed / Cancelled"
    "INC2387293"="Resolved"
    "INC2390356"="Closed / Cancelled"
    "INC2393406"="Resolved"
    "INC2394278"="Resolved"
    "INC2394436"="Resolved"
    "INC2397103"="Closed / Cancelled"
    "INC2397397"="Closed / Cancelled"
    "INC2398035"="Resolved"
    "INC2398501"="Closed / Cancelled"
    "INC2399454"="Resolved"
    "INC2400190"="Resolved"
    "INC2401016"="Closed / Cancelled"
    "INC2401416"="Cancelled"
    "INC2402455"="Resolved"
    "INC2403238"="Resolved"
    "INC2407535"="Resolved"
    "INC2409075"="Resolved"
    "INC2410190"="Resolved"
    "INC2410393"="Open"
    "INC2410678"="Resolved"
    "INC2411310"="Resolved"
    "INC2412382"="Resolved"
    "INC2414456"="Resolved"
    "INC2414593"="Resolved"
    "INC2417897"="Resolved"
    "INC2428872"="Resolved"
    "INC2429318"="Resolved"
    "INC2443769"="Resolved"
    "INC2448039"="Resolved"
    "INC2460557"="Resolved"
    "INC2461558"="Resolved"
    "INC2465646"="Open"
    "INC2465652"="Resolved"
    "INC2470013"="Resolved"
    "INC2470167"="Open"
    "INC2476932"="Resolved"
    "INC2414175"="Open"
    "INC2428922"="Resolved"
    "INC2487504"="Open"
    "INC2493942"="Resolved"
}
# --- All .COM sprints each INC was assigned to (Jira Sprint field, full list) ---
$allSprintsByInc = @{
    "INC2470167"=".COM Sprint 19"
    "INC2363803"=".COM Sprint 15, .COM Sprint 16, .COM Sprint 18"
    "INC2268525"=".COM Sprint 5, .COM Sprint 6"
    "INC2277161"=".COM Sprint 17"
    "INC2278664"=".COM Sprint 7"
    "INC2282175"=".COM Sprint 2"
    "INC2290003"=".COM Sprint 12"
    "INC2292749"=".COM Sprint 1"
    "INC2308094"=".COM Sprint 12"
    "INC2311032"=".COM Sprint 3, .COM Sprint 4, .COM Sprint 5, .COM Sprint 6"
    "INC2311517"=".COM Sprint 6"
    "INC2317052"=".COM Sprint 6, .COM Sprint 7"
    "INC2318320"=".COM Sprint 5"
    "INC2319141"=".COM Sprint 2"
    "INC2323625"=".COM Sprint 8, .COM Sprint 9"
    "INC2323846"=".COM Sprint 13"
    "INC2333965"=".COM Sprint 3"
    "INC2344391"=".COM Sprint 5, .COM Sprint 6, .COM Sprint 7"
    "INC2347567"=".COM Sprint 5"
    "INC2348619"=".COM Sprint 5, .COM Sprint 6, .COM Sprint 7"
    "INC2349582"=".COM Sprint 6, .COM Sprint 7, .COM Sprint 8, .COM Sprint 9, .COM Sprint 10, .COM Sprint 11, .COM Sprint 15"
    "INC2350616"=".COM Sprint 5"
    "INC2353210"=".COM Sprint 5"
    "INC2355368"=".COM Sprint 5, .COM Sprint 6"
    "INC2357653"=".COM Sprint 10"
    "INC2365580"=".COM Sprint 6"
    "INC2375903"=".COM Sprint 14"
    "INC2377155"=".COM Sprint 15, .COM Sprint 16"
    "INC2379299"=".COM Sprint 11, .COM Sprint 12"
    "INC2394278"=".COM Sprint 15"
    "INC2394436"=".COM Sprint 13"
    "INC2397103"=".COM Sprint 11"
    "INC2401016"=".COM Sprint 11"
    "INC2409075"=".COM Sprint 11"
    "INC2410393"=".COM Sprint 10, .COM Sprint 11"
    "INC2414456"=".COM Sprint 11"
    "INC2429318"=".COM Sprint 14"
    "INC2443769"=".COM Sprint 14"
    "INC2460557"=".COM Sprint 15"
    "INC2461558"=".COM Sprint 18"
    "INC2465646"=".COM Sprint 18, .COM Sprint 19"
    "INC2465652"=".COM Sprint 18"
    "INC2470013"=".COM Sprint 17, .COM Sprint 18"
    "INC2318759"=".COM Refinement"
    "INC2414175"=".COM Refinement"
    "INC2490533"=".COM Refinement"
    "INC2476932"=".COM Refinement"
    "INC2467254"=".COM Refinement"
}
# --- Secondary Jira ticket per INC (shows a 2nd POK link in the Jira column) ---
$extraJiraByInc = @{
    "INC2363803"="POK-43283"
    "INC2476932"="POK-44848"
}
# --- Raw per-system status: INC -> @(ServiceNow state, Jira status) ---
$snJiraByInc = @{
    "INC2170944"=@("Closed","Closed")
    "INC2215792"=@("Closed","Closed")
    "INC2219433"=@("Closed","Closed")
    "INC2231682"=@("Closed","Closed")
    "INC2239355"=@("Closed","Closed")
    "INC2250352"=@("Closed","Closed")
    "INC2254587"=@("Closed","Closed")
    "INC2259398"=@("Closed","Closed")
    "INC2264436"=@("Closed","Closed")
    "INC2266277"=@("Closed","Closed")
    "INC2268525"=@("Closed","Closed")
    "INC2269545"=@("Closed","Closed")
    "INC2271709"=@("Closed","Closed")
    "INC2277161"=@("Closed","Closed")
    "INC2278664"=@("Closed","Closed")
    "INC2282175"=@("Closed","Closed")
    "INC2290003"=@("Closed","Closed")
    "INC2292749"=@("Closed","Closed")
    "INC2293541"=@("Closed","Closed")
    "INC2297085"=@("Closed","Closed")
    "INC2308094"=@("Closed","Closed")
    "INC2308304"=@("Closed","Closed")
    "INC2309983"=@("Closed","Closed")
    "INC2311032"=@("Closed","Closed")
    "INC2311517"=@("Closed","Closed")
    "INC2312305"=@("Closed","Closed")
    "INC2313421"=@("Closed","Closed")
    "INC2313425"=@("Closed","Closed")
    "INC2313746"=@("Closed","Closed")
    "INC2316472"=@("Closed","Closed")
    "INC2317052"=@("Closed","Closed")
    "INC2318133"=@("Closed","Closed")
    "INC2318320"=@("Closed","Closed")
    "INC2318966"=@("Closed","Closed")
    "INC2319141"=@("Closed","Closed")
    "INC2319268"=@("Closed","Closed")
    "INC2322930"=@("Closed","Closed")
    "INC2323077"=@("Closed","Closed")
    "INC2323245"=@("Closed","Closed")
    "INC2323625"=@("Closed","Closed")
    "INC2323846"=@("Resolved","Closed")
    "INC2326434"=@("Closed","Closed")
    "INC2326441"=@("In progress","Cancelled")
    "INC2328959"=@("Closed","Closed")
    "INC2329056"=@("Closed","Closed")
    "INC2330242"=@("Closed","Closed")
    "INC2331887"=@("Closed","Closed")
    "INC2331921"=@("Closed","Closed")
    "INC2332557"=@("Closed","Closed")
    "INC2333965"=@("Closed","Closed")
    "INC2337431"=@("Closed","Closed")
    "INC2339704"=@("Closed","Closed")
    "INC2344391"=@("In progress","Fix Applied")
    "INC2346268"=@("Closed","Closed")
    "INC2346941"=@("Closed","Closed")
    "INC2347381"=@("Closed","Closed")
    "INC2347567"=@("Closed","Closed")
    "INC2348619"=@("Closed","Closed")
    "INC2349060"=@("Closed","Closed")
    "INC2349582"=@("Closed","Closed")
    "INC2350616"=@("Closed","Closed")
    "INC2350842"=@("Closed","Closed")
    "INC2352299"=@("Closed","Closed")
    "INC2353210"=@("Closed","Closed")
    "INC2353629"=@("Closed","Closed")
    "INC2354577"=@("Closed","Closed")
    "INC2355017"=@("Closed","Closed")
    "INC2355368"=@("Awaiting","New")
    "INC2356769"=@("Closed","Closed")
    "INC2357653"=@("Closed","Closed")
    "INC2361376"=@("Closed","Closed")
    "INC2364394"=@("Closed","Closed")
    "INC2364549"=@("Closed","Closed")
    "INC2364808"=@("Closed","Closed")
    "INC2365580"=@("Closed","Closed")
    "INC2367799"=@("Closed","Closed")
    "INC2368804"=@("Closed","Closed")
    "INC2369463"=@("Closed","Closed")
    "INC2369858"=@("Closed","Closed")
    "INC2370810"=@("Closed","Closed")
    "INC2371106"=@("Closed","Closed")
    "INC2371678"=@("Closed","Closed")
    "INC2373308"=@("Closed","Closed")
    "INC2375903"=@("Closed","Closed")
    "INC2376041"=@("Closed","Closed")
    "INC2377155"=@("In progress","On Hold")
    "INC2379294"=@("Closed","Closed")
    "INC2379299"=@("Awaiting","On Hold")
    "INC2382876"=@("Closed","Closed")
    "INC2383807"=@("Closed","Closed")
    "INC2385051"=@("Closed","Closed")
    "INC2385290"=@("Closed","Closed")
    "INC2385957"=@("Closed","Cancelled")
    "INC2386529"=@("Closed","Closed")
    "INC2386871"=@("Closed","Closed")
    "INC2387293"=@("Closed","Closed")
    "INC2390356"=@("Closed","Closed")
    "INC2393406"=@("Closed","Closed")
    "INC2394278"=@("Closed","Closed")
    "INC2394436"=@("Closed","Closed")
    "INC2397103"=@("Closed","Closed")
    "INC2397397"=@("Closed","Closed")
    "INC2398035"=@("Closed","Closed")
    "INC2398501"=@("Closed","Closed")
    "INC2399454"=@("Closed","Closed")
    "INC2400190"=@("Closed","Closed")
    "INC2401016"=@("Closed","Closed")
    "INC2401416"=@("Closed","Cancelled")
    "INC2402455"=@("Closed","Closed")
    "INC2403238"=@("Closed","Closed")
    "INC2407535"=@("Closed","Closed")
    "INC2409075"=@("Closed","Closed")
    "INC2410190"=@("Closed","Closed")
    "INC2410393"=@("Awaiting","On Hold")
    "INC2410678"=@("Closed","Closed")
    "INC2411310"=@("Closed","Closed")
    "INC2412382"=@("Closed","Closed")
    "INC2414456"=@("Closed","Closed")
    "INC2414593"=@("Closed","Closed")
    "INC2417897"=@("Closed","Closed")
    "INC2428872"=@("Closed","Closed")
    "INC2429318"=@("Closed","Closed")
    "INC2443769"=@("Closed","Closed")
    "INC2448039"=@("Closed","Closed")
    "INC2460557"=@("Closed","Closed")
    "INC2461558"=@("Closed","Closed")
    "INC2465646"=@("In progress","In Progress")
    "INC2465652"=@("Closed","Closed")
    "INC2470013"=@("Closed","Closed")
    "INC2470167"=@("In progress","Cancelled")
    "INC2476932"=@("Resolved","Closed")
    "INC2414175"=@("In progress","N/A")
    "INC2428922"=@("Closed","N/A")
    "INC2487504"=@("In progress","N/A")
    "INC2493942"=@("Resolved","N/A")
}
# Cancelled set = anything reconciled as Cancelled or Closed / Cancelled (drives greying + summary).
$cancelledIncs = @{}
foreach ($k in $reconByInc.Keys) { if ($reconByInc[$k] -eq "Cancelled" -or $reconByInc[$k] -eq "Closed / Cancelled") { $cancelledIncs[$k] = $true } }
# .COM sprint calendar 2026: name -> [start,end] (resolved date maps to the sprint it closed in)
$comSprints = @(
    @{ N="01"; S=[datetime]"2026-01-07"; E=[datetime]"2026-01-20" },
    @{ N="02"; S=[datetime]"2026-01-21"; E=[datetime]"2026-02-03" },
    @{ N="03"; S=[datetime]"2026-02-04"; E=[datetime]"2026-02-17" },
    @{ N="04"; S=[datetime]"2026-02-18"; E=[datetime]"2026-03-03" },
    @{ N="05"; S=[datetime]"2026-03-04"; E=[datetime]"2026-03-17" },
    @{ N="06"; S=[datetime]"2026-03-18"; E=[datetime]"2026-03-31" },
    @{ N="07"; S=[datetime]"2026-04-01"; E=[datetime]"2026-04-14" },
    @{ N="08"; S=[datetime]"2026-04-15"; E=[datetime]"2026-04-28" },
    @{ N="09"; S=[datetime]"2026-04-29"; E=[datetime]"2026-05-12" },
    @{ N="10"; S=[datetime]"2026-05-13"; E=[datetime]"2026-05-27" },
    @{ N="11"; S=[datetime]"2026-05-28"; E=[datetime]"2026-06-10" },
    @{ N="12"; S=[datetime]"2026-06-11"; E=[datetime]"2026-06-23" },
    @{ N="13"; S=[datetime]"2026-06-24"; E=[datetime]"2026-07-07" },
    @{ N="14"; S=[datetime]"2026-07-08"; E=[datetime]"2026-07-21" },
    @{ N="15"; S=[datetime]"2026-07-22"; E=[datetime]"2026-08-04" },
    @{ N="16"; S=[datetime]"2026-08-05"; E=[datetime]"2026-08-19" },
    @{ N="17"; S=[datetime]"2026-08-20"; E=[datetime]"2026-09-02" },
    @{ N="18"; S=[datetime]"2026-09-03"; E=[datetime]"2026-09-15" },
    @{ N="19"; S=[datetime]"2026-09-16"; E=[datetime]"2026-09-30" }
)
function Get-SprintForInc($inc) {
    # Only show a resolved-in-sprint if the JIRA ticket is actually Closed/Cancelled.
    $js = if ($snJiraByInc.ContainsKey($inc)) { $snJiraByInc[$inc][1] } else { "" }
    if ($js -ne "Closed" -and $js -ne "Cancelled") { return "-" }
    if ($sprintByInc.ContainsKey($inc) -and $sprintByInc[$inc]) { return "Resolved .COM Sprint " + $sprintByInc[$inc] }
    return "-"
}
# Auto-fill incidents that are not in the hand-maintained maps (new since the last manual update), so
# recently completed / cancelled / duplicate incidents from newer sprints appear with sensible values.
foreach ($it in $prevSprintIncs) {
    if (-not $it.INC -or $it.INC -eq "-") { continue }
    $nums = if ($prevAutoSprints.ContainsKey($it.Key)) { @($prevAutoSprints[$it.Key] | Sort-Object -Unique) } else { @() }
    if (-not $allSprintsByInc.ContainsKey($it.INC) -and $nums.Count) {
        $allSprintsByInc[$it.INC] = ($nums | ForEach-Object { ".COM Sprint $_" }) -join ", "
    }
    if (-not $reconByInc.ContainsKey($it.INC)) {
        if ($it.Status -match '(?i)cancel|duplicate|reject') { $it.StatusCat = "Cancelled" }
        elseif ($it.StatusCat -ne "Done") { $it.StatusCat = "In Progress" }
        if (-not $snJiraByInc.ContainsKey($it.INC)) {
            $js = if ($it.StatusCat -eq "Cancelled") { "Cancelled" } elseif ($it.StatusCat -eq "Done") { "Closed" } else { $it.Status }
            $snJiraByInc[$it.INC] = @("-", $js)
        }
        if ($it.StatusCat -eq "Done" -and -not $sprintByInc.ContainsKey($it.INC) -and $nums.Count) {
            $sprintByInc[$it.INC] = "$(($nums | Measure-Object -Maximum).Maximum)"
        }
    }
}
# Apply reconciled status (Jira vs ServiceNow). CONFLICT = SN resolved but Jira cancelled.
foreach ($it in $prevSprintIncs) {
    $rc = if ($reconByInc.ContainsKey($it.INC)) { $reconByInc[$it.INC] } else { $null }
    switch ($rc) {
        "Resolved"           { $it.Status = "Resolved";           $it.StatusCat = "Done" }
        "Closed / Cancelled" { $it.Status = "Closed / Cancelled"; $it.StatusCat = "Cancelled" }
        "Cancelled"          { $it.Status = "Cancelled";          $it.StatusCat = "Cancelled" }
        "CONFLICT"           { $it.Status = "Cancelled or Resolved?"; $it.StatusCat = "Conflict" }
        "Open"               { $it.Status = "Open";               $it.StatusCat = "In Progress" }
    }
}
# Sprint sort key: open/unresolved = 99 (top), else sprint number (19 high .. 1 low); earlier/unknown = 0.
function Get-SprintNumForInc($inc) {
    if ($sprintByInc.ContainsKey($inc) -and $sprintByInc[$inc]) { return [int]$sprintByInc[$inc] }
    return 99
}
# Order: still-open first (sprint 99), then Sprint 19 -> Sprint 1 (descending). Within a sprint: Priority then Risk.
$prevSprintSorted = $prevSprintIncs | Sort-Object `
    @{Expression={ Get-SprintNumForInc $_.INC }; Descending=$true}, `
    @{Expression={ if ($_.Pri -match '(\d)') { [int]$matches[1] } else { 9 } }; Descending=$false}, `
    @{Expression={ $rl=(Get-RiskForInc $_.INC $_.Desc 0).RiskLevel; switch ($rl) { "Very High" {0} "High" {1} "Medium" {2} default {3} } }; Descending=$false}
$prevRowObjs = ($prevSprintSorted | ForEach-Object {
    $rk = Get-RiskForInc $_.INC $_.Desc 0
    $riskCell = "<span class='badge $($rk.BadgeClass)'>$($rk.RiskLevel)</span>"
    $scls = switch ($_.StatusCat) { "Done" {"status-fix"} "In Progress" {"status-new"} "Cancelled" {"status-cancel"} "Conflict" {"status-conflict"} default {"status-hold"} }
    if ($_.Status -eq "Closed / Cancelled") { $scls = "status-closedcancel" }
    $incCell = if ($_.INC -and $_.INC -ne "-") { Get-IncCell $_.INC } else { "-" }
    $jiraCell = "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>"
    $asgCell = if ($_.Assignee -eq "Unassigned") { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" } else { $_.Assignee }
    $p3cell = if ($everP3.ContainsKey($_.INC)) { "<span style='color:#d9534f;font-weight:700'>" + $everP3[$_.INC] + "</span>" } else { "No" }
    $jc = if ($_.Key) { "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>" } else { "<span style='color:#999'>No Jira</span>" }
            if ($extraJiraByInc.ContainsKey($_.INC) -and $extraJiraByInc[$_.INC]) { $jc += " <a href='$JIRA_BASE_URL/browse/$($extraJiraByInc[$_.INC])' target='_blank'>$($extraJiraByInc[$_.INC])</a>" }
    $rescell = if ($resolvedByInc.ContainsKey($_.INC) -and $resolvedByInc[$_.INC]) { $resolvedByInc[$_.INC] } else { "-" }
    $sprintcell = Get-SprintForInc $_.INC
    $sj = if ($snJiraByInc.ContainsKey($_.INC)) { $snJiraByInc[$_.INC] } else { @("-","-") }
    $snState = $sj[0]; $jiraState = $sj[1]
    $qmark = if ($_.StatusCat -eq 'Conflict') { "<span style='color:#d9534f;font-weight:700'>&#x2753; </span>" } else { "" }
    $statuscell = "<span class='$scls'>$qmark$($_.Status)</span><br><span style='font-size:10px;color:#666'>ServiceNow: $snState<br>JIRA: $jiraState</span>"
    $cc = if ($closeCodeByInc.ContainsKey($_.INC) -and $closeCodeByInc[$_.INC]) { $closeCodeByInc[$_.INC] } else { "-" }
    $ccStyle = if ($cc -like "Cancelled*") { " style='color:#d9534f;font-weight:600'" } else { "" }
    $closecell = if ($cc -ne "-") { "<span style='font-size:11px'>ServiceNow &ndash;<br><span$ccStyle>$cc</span></span>" } else { "-" }
    $insprintcell = if ($allSprintsByInc.ContainsKey($_.INC) -and $allSprintsByInc[$_.INC]) { $allSprintsByInc[$_.INC] } else { "-" }
    $isDup = ($closeCodeByInc.ContainsKey($_.INC) -and $closeCodeByInc[$_.INC] -eq "Duplicate Incident")
    $bucket = if ($_.StatusCat -eq "Cancelled" -or $isDup) { "CD" } elseif ($_.StatusCat -eq "In Progress") { "OP" } else { "RS" }
    $rowHtml = "<tr><td>{{N}}</td><td>$incCell</td><td>$($_.Desc)</td><td>$($_.Pri)</td><td>$statuscell</td><td>$closecell</td><td>POK&gt;.com Poker</td><td>$asgCell</td><td>-</td><td>$riskCell</td><td>$jc</td><td>$p3cell</td><td>$insprintcell</td><td>$rescell</td><td>$sprintcell</td></tr>"
    $sprintsRaw = if ($allSprintsByInc.ContainsKey($_.INC) -and $allSprintsByInc[$_.INC]) { $allSprintsByInc[$_.INC] } else { "" }
    [PSCustomObject]@{ Bucket=$bucket; Html=$rowHtml; INC=$_.INC; StatusCat=$_.StatusCat; Sprints=$sprintsRaw }
})
# Sub-tabs are FILTERS over the same list. OR (combined) = OP + RS. Number each view independently.
$opObjs = @($prevRowObjs | Where-Object { $_.Bucket -eq "OP" })
$rsObjs = @($prevRowObjs | Where-Object { $_.Bucket -eq "RS" })
$orObjs = @($prevRowObjs | Where-Object { $_.Bucket -eq "OP" -or $_.Bucket -eq "RS" })
$cdObjs = @($prevRowObjs | Where-Object { $_.Bucket -eq "CD" })
$n = 0; $prevRowsOP = ($opObjs | ForEach-Object { $n++; $_.Html.Replace("{{N}}", "$n") }) -join ""
$n = 0; $prevRowsRS = ($rsObjs | ForEach-Object { $n++; $_.Html.Replace("{{N}}", "$n") }) -join ""
$n = 0; $prevRowsOR = ($orObjs | ForEach-Object { $n++; $_.Html.Replace("{{N}}", "$n") }) -join ""
$n = 0; $prevRowsCD = ($cdObjs | ForEach-Object { $n++; $_.Html.Replace("{{N}}", "$n") }) -join ""
$prevCountOP = $opObjs.Count
$prevCountRS = $rsObjs.Count
$prevCountOR = $orObjs.Count
$prevCountCD = $cdObjs.Count
# 5th filter sub-tab: INCs that have a .COM sprint assigned OR .COM Refinement.
$csObjs = @($prevRowObjs | Where-Object { $_.Sprints -match "\.COM Sprint" -or $_.Sprints -match "\.COM Refinement" })
$n = 0; $prevRowsCS = ($csObjs | ForEach-Object { $n++; $_.Html.Replace("{{N}}", "$n") }) -join ""
$prevCountCS = $csObjs.Count
$prevSprintCount = @($prevSprintIncs).Count
# Summary counts driven by reconciled status.
$prevResolved  = @($prevSprintIncs | Where-Object { $reconByInc[$_.INC] -eq "Resolved" }).Count
$prevCancelled = @($prevSprintIncs | Where-Object { $reconByInc[$_.INC] -eq "Cancelled" -or $reconByInc[$_.INC] -eq "Closed / Cancelled" }).Count
$prevOpen      = @($prevSprintIncs | Where-Object { $reconByInc[$_.INC] -eq "Open" }).Count
$prevConflict  = @($prevSprintIncs | Where-Object { $reconByInc[$_.INC] -eq "CONFLICT" }).Count
$prevClosed = $prevResolved
$prevColgroup = "<colgroup><col style='width:3%'><col style='width:6%'><col style='width:14%'><col style='width:3%'><col style='width:9%'><col style='width:8%'><col style='width:7%'><col style='width:7%'><col style='width:3%'><col style='width:5%'><col style='width:5%'><col style='width:6%'><col style='width:9%'><col style='width:7%'><col style='width:8%'></colgroup>"
$prevHeader = "<tr><th>Number</th><th>INC #</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Close Reason</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>Risk Level</th><th>Jira</th><th>Marked as P3?</th><th>In Sprint</th><th>Resolved in ServiceNow Date</th><th>Resolved in JIRA Sprint</th></tr>"

# ============================================================
# .COM SPRINTS TAB -- group the same INC list by .COM sprint.
# Only INCs that have a .COM sprint assigned OR .COM Refinement.
# Order: Open/In Progress on top, then Sprint 19..2 desc, then Refinement.
# ============================================================
function Build-SprintSection($title, $objs, $emoji) {
    if (-not $objs -or @($objs).Count -eq 0) { return "" }
    $n = 0
    $rows = (@($objs) | ForEach-Object { $n++; $_.Html.Replace("{{N}}", "$n") }) -join ""
    $cnt = @($objs).Count
    return "<div class='ch ch-com' style='margin-top:14px'>$emoji $title ($cnt)</div><div class='tblscroll'><table>$prevColgroup$prevHeader$rows</table></div>"
}
# Consider only rows that touch a .COM sprint or Refinement.
$sprintRowObjs = @($prevRowObjs | Where-Object { $_.Sprints -match "\.COM Sprint" -or $_.Sprints -match "\.COM Refinement" })
$comSprintsSections = ""
# 1) Open / In Progress on top (any that are open, regardless of sprint).
$openObjs = @($sprintRowObjs | Where-Object { $_.StatusCat -eq "In Progress" })
$comSprintsSections += Build-SprintSection "Open / In Progress" $openObjs "&#x1F535;"
# 2) Sprint 19 down to 2 (descending). Exclude open ones (already shown on top).
for ($sp = $lastClosedN; $sp -ge 2; $sp--) {
    $rx = "\.COM Sprint 0*$sp(\D|$)"
    $spObjs = @($sprintRowObjs | Where-Object { $_.StatusCat -ne "In Progress" -and $_.Sprints -match $rx })
    $comSprintsSections += Build-SprintSection ".COM Sprint $sp" $spObjs "&#x1F4C5;"
}
# 3) Refinement last (non-open).
$refObjs = @($sprintRowObjs | Where-Object { $_.StatusCat -ne "In Progress" -and $_.Sprints -match "\.COM Refinement" })
$comSprintsSections += Build-SprintSection ".COM Refinement" $refObjs "&#x1F9F9;"
$comSprintsTotal = @($sprintRowObjs).Count
$comSprintsOpenCount = @($openObjs).Count

# ============================================================
# .COM REPORT SEPT  -- data block
# ============================================================

# --- Section 1: Upcoming Epics & Initiatives (live pull, roadmap epics) ---
$roadmapKeys = @("POK-66","POK-67","POK-128","POK-39133","POK-39945","POK-40379","POK-45040","POK-45082","POK-45298","POK-39166","POK-43172","POK-43171","POK-45440","POK-45438","POK-45439")
$riceOverride = @{ "POK-45440" = 3.0 }  # RICE not yet set in Jira; computed R1.5 I2 C4 E4 S1
# SP Remaining per epic (open child-ticket SP; JDK overridden to 118). Produced by build-epic-remaining.ps1.
$epicRemaining = @{}; $epicRemainingNote = @{}
$REM_FILE = Join-Path $PSScriptRoot '.epic-remaining.json'
if (Test-Path $REM_FILE) {
    $remJson = Get-Content $REM_FILE -Raw | ForEach-Object { $_ -replace "^\uFEFF","" } | ConvertFrom-Json
    foreach ($p in $remJson.epics.PSObject.Properties) {
        $epicRemaining[$p.Name] = [double]$p.Value.remaining
        if ($p.Value.note) { $epicRemainingNote[$p.Name] = $p.Value.note }
    }
}

# SP Remaining overrides for roadmap epics -- take the SP added in the Q4 sprint plan.
# (Prioritisation POK-45440 = 23 total scope, even though only 8 SP falls in Q4.)
$spRemainPlanOverride = @{
    "POK-39166" = 3    # Embedded Casino - Coral AN
    "POK-66"    = 3    # Ladbrokes Mobile Lobby 1.5
    "POK-67"    = 6    # Bwin Mobile Lobby 1.5 (3 + 3)
    "POK-45298" = 13   # Terracotta -> Redis Migration
    "POK-39133" = 5    # UKGC Session Time Phase 2
    "POK-45438" = 3    # Mystery Bounty Series
    "POK-45082" = 13   # Mobile reCAPTCHA
    "POK-45040" = 5    # DWS Migration
    "POK-45440" = 23   # Prioritisation of Segment Overflow (full scope)
}
foreach ($k in $spRemainPlanOverride.Keys) {
    $epicRemaining[$k] = [double]$spRemainPlanOverride[$k]
    $epicRemainingNote.Remove($k) | Out-Null
}
function Get-SpRemainingCell($key) {
    if ($epicRemaining.ContainsKey($key)) {
        $v = $epicRemaining[$key]
        if ($v -gt 0) {
            $note = if ($epicRemainingNote.ContainsKey($key)) { " <span style='color:#8a93a6;font-size:10px'>($($epicRemainingNote[$key]))</span>" } else { "" }
            return "<b style='color:#e0873a'>$("{0:0.#}" -f $v)</b>$note"
        } else { return "<span style='color:#4a5568'>&mdash;</span>" }
    }
    return "<span style='color:#4a5568'>&mdash;</span>"
}
$roadmapJql = "key in (" + ($roadmapKeys -join ",") + ") ORDER BY key ASC"
$roadmapFields = @("summary","status","priority","customfield_10463","customfield_10451","customfield_10452")
$roadmapIssues = Invoke-JiraSearch $roadmapJql $roadmapFields

function Format-RoadmapDate($d) {
    if (-not $d) { return "&mdash;" }
    try { return ([datetime]$d).ToString("dd MMM yyyy") } catch { return $d }
}
# Effective RICE = Jira value, else override map, else -1 (sinks no-RICE to the bottom).
function Get-EffRice($iss) {
    $r = $iss.fields.customfield_10463
    if (($null -eq $r -or "$r" -eq "") -and $riceOverride.ContainsKey($iss.key)) { $r = $riceOverride[$iss.key] }
    if ($null -eq $r -or "$r" -eq "") { return -1 } else { return [double]$r }
}
# Sort roadmap lists by RICE descending (highest first); no-RICE epics fall to the bottom, then by key.
$roadmapSorted = $roadmapIssues | Sort-Object @{Expression={ Get-EffRice $_ }; Descending=$true}, @{Expression={ $_.key }}

$roadmapRows = ($roadmapSorted | ForEach-Object {
    $summary = $_.fields.summary
    $statusName = $_.fields.status.name
    $statusCat  = $_.fields.status.statusCategory.name
    $pri = if ($_.fields.priority) { $_.fields.priority.name } else { "&mdash;" }
    $rice = $_.fields.customfield_10463
    if (($null -eq $rice -or "$rice" -eq "") -and $riceOverride.ContainsKey($_.key)) { $rice = $riceOverride[$_.key] }
    $riceCell = if ($null -ne $rice -and "$rice" -ne "") { "{0:0.0}" -f [double]$rice } else { "<span style='color:#999'>&mdash;</span>" }
    $startCell = Format-RoadmapDate $_.fields.customfield_10451
    $endCell   = Format-RoadmapDate $_.fields.customfield_10452
    $scls = switch ($statusCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
    $jiraLink = "<a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a>"
    "<tr><td>$jiraLink</td><td>$summary</td><td>$pri</td><td class='$scls'>$statusName</td><td>$startCell</td><td>$endCell</td><td style='text-align:center;font-weight:700'>$riceCell</td><td style='text-align:center'>$(Get-SpRemainingCell $_.key)</td></tr>"
}) -join ""
$roadmapCount = @($roadmapIssues).Count
# RICE lookup for initiative cards (Jira value, else override).
$riceByKey = @{}
foreach ($iss in $roadmapSorted) {
    $rv = $iss.fields.customfield_10463
    if (($null -eq $rv -or "$rv" -eq "") -and $riceOverride.ContainsKey($iss.key)) { $rv = $riceOverride[$iss.key] }
    if ($null -ne $rv -and "$rv" -ne "") { $riceByKey[$iss.key] = [double]$rv }
}
# Returns RICE + SP-remaining tags for an initiative's epic key (for the Q4 Overview cards).
function Get-InitTags($key) {
    $out = ""
    if ($riceByKey.ContainsKey($key)) { $out += "<span class='tag tag-rice'>RICE $("{0:0.0}" -f $riceByKey[$key])</span>" }
    if ($epicRemaining.ContainsKey($key) -and $epicRemaining[$key] -gt 0) {
        $note = if ($epicRemainingNote.ContainsKey($key)) { " ($($epicRemainingNote[$key]))" } else { "" }
        $out += "<span class='tag tag-sp'>$("{0:0.#}" -f $epicRemaining[$key]) SP left$note</span>"
    }
    return $out
}

# ============================================================
# Q4 SPRINT PLAN (provisional) — planned epics + planned SP per Sprint 20-26.
# Hardcoded planning allocations (manually maintained). Layout mirrors the Upcoming Q4 Epics list.
# ============================================================
# Lookup epic meta (name, priority, status, dates) from the roadmap issues already pulled.
$epicMeta = @{}
foreach ($iss in $roadmapSorted) {
    $epicMeta[$iss.key] = @{
        name   = $iss.fields.summary
        pri    = if ($iss.fields.priority) { $iss.fields.priority.name } else { "&mdash;" }
        status = $iss.fields.status.name
        scat   = $iss.fields.status.statusCategory.name
        start  = Format-RoadmapDate $iss.fields.customfield_10451
        end    = Format-RoadmapDate $iss.fields.customfield_10452
    }
}
# Fallback names for keys not in the roadmap set (e.g. POK-128 label).
$planNameFallback = @{ "POK-128" = "Poker DevOps: .Com Liquidity Incidents/Bugs" }

# Plan definition: sprint number -> @{ range; items = @( @{key; sp} ) }
$q4Plan = [ordered]@{
    "20" = @{ range="30 Sep &ndash; 13 Oct 2026"; items=@(
        @{key="POK-128"; sp=10}, @{key="POK-40379"; sp=30}, @{key="POK-45082"; sp=5}, @{key="POK-45040"; sp=5}) }
    "21" = @{ range="14 Oct &ndash; 27 Oct 2026"; items=@(
        @{key="POK-128"; sp=10}, @{key="POK-40379"; sp=30}, @{key="POK-45082"; sp=8}, @{key="POK-39166"; sp=3}) }
    "22" = @{ range="28 Oct &ndash; 10 Nov 2026"; items=@(
        @{key="POK-128"; sp=10}, @{key="POK-40379"; sp=30}, @{key="POK-66"; sp=3}, @{key="POK-67"; sp=3}) }
    "23" = @{ range="11 Nov &ndash; 24 Nov 2026"; items=@(
        @{key="POK-128"; sp=10}, @{key="POK-40379"; sp=28}, @{key="POK-67"; sp=3}) }
    "24" = @{ range="25 Nov &ndash; 8 Dec 2026"; items=@(
        @{key="POK-128"; sp=10}, @{key="POK-45298"; sp=13}, @{key="POK-39133"; sp=5}, @{key="POK-45438"; sp=3}) }
    "25" = @{ range="9 Dec &ndash; 22 Dec 2026"; items=@(
        @{key="POK-128"; sp=10}, @{key="POK-45438"; sp=3}) }
    "26" = @{ range="23 Dec 2026 onward"; items=@(
        @{key="POK-128"; sp=10}) }
}

$q4PlanColgroup = "<colgroup><col style='width:9%'><col style='width:31%'><col style='width:10%'><col style='width:14%'><col style='width:11%'><col style='width:11%'><col style='width:14%'></colgroup>"
$q4PlanHeader = "<thead><tr><th>Epic</th><th>Name</th><th>Priority</th><th>Status</th><th>Indicative Start</th><th>Indicative End</th><th>Planned SP</th></tr></thead>"

# Build sub-tab buttons + panels
$q4PlanBtns = ""
$q4PlanPanels = ""
$q4PlanFirst = $true
foreach ($sn in $q4Plan.Keys) {
    $active = if ($q4PlanFirst) { " active" } else { "" }
    $plan = $q4Plan[$sn]
    $rows = ""
    $planTotal = 0.0
    foreach ($it in $plan.items) {
        $k = $it.key; $sp = [double]$it.sp; $planTotal += $sp
        $meta = if ($epicMeta.ContainsKey($k)) { $epicMeta[$k] } else { $null }
        $name = if ($meta) { $meta.name } elseif ($planNameFallback.ContainsKey($k)) { $planNameFallback[$k] } else { "&mdash;" }
        $pri  = if ($meta) { $meta.pri } else { "&mdash;" }
        $stat = if ($meta) { $meta.status } else { "&mdash;" }
        $scls = if ($meta) { switch ($meta.scat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} } } else { "status-hold" }
        $st   = if ($meta -and $meta.start) { $meta.start } else { "&mdash;" }
        $en   = if ($meta -and $meta.end) { $meta.end } else { "&mdash;" }
        $link = "<a href='$JIRA_BASE_URL/browse/$k' target='_blank'>$k</a>"
        $rows += "<tr><td>$link</td><td>$name</td><td>$pri</td><td class='$scls'>$stat</td><td>$st</td><td>$en</td><td style='text-align:center;font-weight:700;color:#e0873a'>$("{0:0.#}" -f $sp) SP</td></tr>"
    }
    $rows += "<tr class='sqtot'><td colspan='6' style='text-align:right'>Planned total &mdash; Sprint $sn</td><td style='text-align:center;font-weight:800;color:#e0873a'>$("{0:0.#}" -f $planTotal) SP</td></tr>"
    $sub = "<div class='sb' style='font-size:11px;margin:4px 0 6px'><b>Sprint $sn</b> &middot; $($plan.range) &mdash; provisional epic allocation and planned SP. The .COM Sprints Overview shows the actual committed tickets once the sprint runs.</div>" +
           "<table style='width:100%;table-layout:fixed'>$q4PlanColgroup$q4PlanHeader<tbody>$rows</tbody></table>"
    $q4PlanBtns += "<button class='subtab$active' data-group='q4plan' data-sub='p$sn' onclick=""switchSub('q4plan','p$sn')"">Sprint $sn</button>"
    $q4PlanPanels += "<div id='sub-q4plan-p$sn' class='subtab-content$active' data-group='q4plan'>$sub</div>"
    $q4PlanFirst = $false
}

# Grand total planned SP across ALL Q4 sprints (for the plan header box).
$q4GrandTotal = 0.0
foreach ($sn in $q4Plan.Keys) { foreach ($it in $q4Plan[$sn].items) { $q4GrandTotal += [double]$it.sp } }

# ============================================================
# Q4 initiative-card stat boxes: Story Points Q4, Work Planned (sprints), Team, RICE, Est. delivery.
# Q4 SP + sprint range are computed from $q4Plan; team/est-delivery/committed are per-item metadata.
# ============================================================
# Per-initiative metadata keyed by init number.
$initMeta = @{
    1  = @{ key=$null;        team="Server &amp; Client"; est="Ongoing";               committed=$true;  spOverride=40 }
    2  = @{ key="POK-45082";  team="Mobile";              est="End October";           committed=$true }
    3  = @{ key="POK-40379";  team="Server";              est="End November";          committed=$true;  spOverride=118 }
    4  = @{ key="POK-45040";  team="Server";              est="Mid October";           committed=$true }
    5  = @{ key="POK-45298";  team="Server";              est="End November";          committed=$true }
    6  = @{ key="POK-39133";  team="Server &amp; Client"; est="Stretch 2026";          committed=$true }
    7  = @{ key="POK-39166";  team="Mobile";              est="End October";           committed=$true }
    8  = @{ key="POK-66";     team="Mobile";              est="Mid November";          committed=$true }
    9  = @{ key="POK-45438";  team="Server &amp; Client"; est="Nov 2026 &ndash; Jan 2027"; committed=$true }
    10 = @{ key="POK-43172";  team="Server";              est=$null;                   committed=$false }
    11 = @{ key="POK-43171";  team="Server";              est=$null;                   committed=$false }
    12 = @{ key="POK-45440";  team="Server";              est=$null;                   committed=$false }
}

# Compute total planned Q4 SP + the list of sprint numbers each epic key appears in (from $q4Plan).
$planSpByKey = @{}; $planSprintsByKey = @{}
foreach ($sn in $q4Plan.Keys) {
    foreach ($it in $q4Plan[$sn].items) {
        $k = $it.key
        $planSpByKey[$k] = ($planSpByKey[$k] + [double]$it.sp)
        if (-not $planSprintsByKey.ContainsKey($k)) { $planSprintsByKey[$k] = New-Object System.Collections.ArrayList }
        [void]$planSprintsByKey[$k].Add([int]$sn)
    }
}
function Get-PlanSprintRange($key) {
    if (-not $planSprintsByKey.ContainsKey($key)) { return $null }
    $ns = @($planSprintsByKey[$key] | Sort-Object -Unique)
    if ($ns.Count -eq 1) { return "Sprint $($ns[0])" }
    # contiguous? show range, else comma list
    $contig = $true; for ($i=1;$i -lt $ns.Count;$i++){ if ($ns[$i] -ne $ns[$i-1]+1) { $contig=$false; break } }
    if ($contig) { return "Sprints $($ns[0])&ndash;$($ns[-1])" } else { return "Sprints " + ($ns -join ', ') }
}

# Renders the stat-box row for an initiative (num). Boxes shown only when data exists.
function Get-InitBoxes($num) {
    if (-not $initMeta.ContainsKey($num)) { return "" }
    $m = $initMeta[$num]; $key = $m.key
    $dash = "&mdash;"
    # Values (dash when missing)
    $sp = if ($m.ContainsKey('spOverride')) { [double]$m.spOverride } elseif ($key -and $planSpByKey.ContainsKey($key)) { $planSpByKey[$key] } else { $null }
    $spVal = if ($null -ne $sp -and $sp -gt 0) { "{0:0.#}" -f $sp } else { $dash }
    $range = if ($num -eq 1) { "Sprints 20&ndash;26" } elseif ($key) { Get-PlanSprintRange $key } else { $null }
    $rangeVal = if ($range) { $range } else { $dash }
    $teamVal = if ($m.team) { $m.team } else { $dash }
    $riceVal = if ($key -and $riceByKey.ContainsKey($key)) { "{0:0.0}" -f $riceByKey[$key] } else { $dash }
    $estVal = if ($m.est) { $m.est } else { $dash }
    # Order: Team (far left), Work Planned, Story Points (middle), RICE, Estimated Delivery
    $boxes = ""
    $boxes += "<div class='ibox ibox-team'><div class='ibox-l'>Team</div><div class='ibox-v ibox-v-sm'>$teamVal</div><div class='ibox-s'>discipline</div></div>"
    $boxes += "<div class='ibox ibox-plan'><div class='ibox-l'>Work Planned</div><div class='ibox-v ibox-v-sm'>$rangeVal</div><div class='ibox-s'>scheduled sprints</div></div>"
    $boxes += "<div class='ibox ibox-sp'><div class='ibox-l'>Story Points &mdash; Q4</div><div class='ibox-v'>$spVal</div><div class='ibox-s'>total for the quarter</div></div>"
    $boxes += "<div class='ibox ibox-rice'><div class='ibox-l'>RICE Score</div><div class='ibox-v'>$riceVal</div><div class='ibox-s'>prioritisation</div></div>"
    $boxes += "<div class='ibox ibox-est'><div class='ibox-l'>Estimated Delivery</div><div class='ibox-v ibox-v-sm'>$estVal</div><div class='ibox-s'>target</div></div>"
    return "<div class='iboxrow'>$boxes</div>"
}
$q4PlanHtml = "<div class='q4sec'>&#x1F5FA;&#xFE0F; Q4 Sprint Plan &mdash; Provisional (Sprints 20&ndash;26)</div>" +
    "<div class='sb' style='font-size:12px;margin-bottom:10px'>What we <b>plan</b> to put into each Q4 sprint and the planned story points. Provisional &mdash; actuals are shown on the .COM Sprints Overview once each sprint completes.</div>" +
    "<div class='qrow qrow-plan'><span class='qlabel qlabel-q4'>Q4</span>$q4PlanBtns<div class='q4plantot'><div class='q4plantot-l'>TOTAL PLANNED &mdash; Q4</div><div class='q4plantot-v'>$("{0:0.#}" -f $q4GrandTotal) SP</div><div class='q4plantot-s'>all 6 sprints combined</div></div></div>" +
    $q4PlanPanels

# Independent copy for the Q4 Overview page (unique sub-tab group so it does not clash with the Roadmap tab plan).
$q4PlanHtmlOv = $q4PlanHtml -replace "q4plan'", "q4planov'" -replace 'sub-q4plan-', 'sub-q4planov-'

# ============================================================
# Q4 ROADMAP TAB -- timeline (Gantt) + list views from the roadmap epics.
# ============================================================
# Axis: Jul 2026 -> Feb 2027 (8 months) to comfortably fit indicative dates.
$axisStart = [datetime]"2026-07-01"
$axisEnd   = [datetime]"2027-03-01"
$axisSpanDays = ($axisEnd - $axisStart).TotalDays
$axisMonths = @()
$cur = $axisStart
while ($cur -lt $axisEnd) { $axisMonths += $cur; $cur = $cur.AddMonths(1) }
$monthCount = $axisMonths.Count
# Month header cells (equal width)
$q4MonthHeader = ($axisMonths | ForEach-Object {
    $q = switch ($_.Month) { {$_ -in 1..3} {"Q1"} {$_ -in 4..6} {"Q2"} {$_ -in 7..9} {"Q3"} default {"Q4"} }
    "<div class='tlmonth'>$($_.ToString('MMM')) <span style='opacity:.5'>$($_.ToString('yy'))</span></div>"
}) -join ""

function Get-BarGeom($startD, $endD) {
    if (-not $startD) { return $null }
    try { $s = [datetime]$startD } catch { return $null }
    $e = if ($endD) { try { [datetime]$endD } catch { $s.AddDays(14) } } else { $s.AddDays(14) }
    if ($e -lt $s) { $e = $s.AddDays(14) }
    # clamp to axis
    if ($s -lt $axisStart) { $s = $axisStart }
    if ($e -gt $axisEnd) { $e = $axisEnd }
    $left = [math]::Round((($s - $axisStart).TotalDays / $axisSpanDays) * 100, 2)
    $width = [math]::Round((($e - $s).TotalDays / $axisSpanDays) * 100, 2)
    if ($width -lt 1.5) { $width = 1.5 }
    return @{ Left=$left; Width=$width }
}

# Timeline rows
$q4TimelineRows = ($roadmapSorted | ForEach-Object {
    $summary = $_.fields.summary
    $shortSum = if ($summary.Length -gt 46) { $summary.Substring(0,44) + "..." } else { $summary }
    $statusCat = $_.fields.status.statusCategory.name
    $pri = if ($_.fields.priority) { $_.fields.priority.name } else { "-" }
    $rice = $_.fields.customfield_10463
    if (($null -eq $rice -or "$rice" -eq "") -and $riceOverride.ContainsKey($_.key)) { $rice = $riceOverride[$_.key] }
    $riceTxt = if ($null -ne $rice -and "$rice" -ne "") { "{0:0.0}" -f [double]$rice } else { "-" }
    $sD = $_.fields.customfield_10451; $eD = $_.fields.customfield_10452
    $geom = Get-BarGeom $sD $eD
    $barCls = switch ($statusCat) { "Done" {"tlbar-done"} "In Progress" {"tlbar-prog"} default {"tlbar-todo"} }
    $sTxt = if ($sD) { try { ([datetime]$sD).ToString("dd MMM yyyy") } catch { "TBC" } } else { "TBC" }
    $eTxt = if ($eD) { try { ([datetime]$eD).ToString("dd MMM yyyy") } catch { "TBC" } } else { "TBC" }
    $tip = "$($_.key) &middot; $pri &middot; RICE $riceTxt &middot; $sTxt &rarr; $eTxt"
    $barHtml = if ($geom) {
        "<div class='tlbar $barCls' style='left:$($geom.Left)%;width:$($geom.Width)%' title='$tip'><span>$($_.key)</span></div>"
    } else {
        "<div class='tlnodate' title='No indicative dates set'>&mdash; no dates &mdash;</div>"
    }
    "<div class='tlrow'><div class='tllabel'><a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a><span class='tlname'>$shortSum</span></div><div class='tltrack'>$barHtml</div></div>"
}) -join ""

# ============================================================
# UPCOMING Q4 EPICS card (.COM Sprints Overview) - live: every open .COM epic whose indicative
# start/end window overlaps Q4 (1 Sep - 31 Dec of the current year). The Q4 Roadmap tab keeps its own list.
# ============================================================
$q4WinStart = [datetime]"$((Get-Date).Year)-09-01"; $q4WinEnd = [datetime]"$((Get-Date).Year)-12-31"
$q4EpicIssues = @()
try { $q4EpicIssues = @(Invoke-JiraSearch 'project = POK AND issuetype = Epic AND "Assigned Team" = "POK>.com Poker" AND statusCategory != Done ORDER BY key ASC' $roadmapFields) }
catch { Write-Host "  [overview] Q4 epics pull failed: $($_.Exception.Message)" }
$q4Epics = @($q4EpicIssues | Where-Object {
    $s = $_.fields.customfield_10451; $e = $_.fields.customfield_10452
    $s -and $e -and ([datetime]$s -le $q4WinEnd) -and ([datetime]$e -ge $q4WinStart)
} | Sort-Object @{Expression={ [datetime]$_.fields.customfield_10451 }}, @{Expression={ $_.key }})
$q4EpicCount = $q4Epics.Count
$q4EpicRows = ($q4Epics | ForEach-Object {
    $pri = if ($_.fields.priority) { $_.fields.priority.name } else { "&mdash;" }
    $rice = $_.fields.customfield_10463
    if (($null -eq $rice -or "$rice" -eq "") -and $riceOverride.ContainsKey($_.key)) { $rice = $riceOverride[$_.key] }
    $riceCell = if ($null -ne $rice -and "$rice" -ne "") { "{0:0.0}" -f [double]$rice } else { "<span style='color:#999'>&mdash;</span>" }
    $scls = switch ($_.fields.status.statusCategory.name) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
    "<tr><td><a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a></td><td>$($_.fields.summary)</td><td>$pri</td><td class='$scls'>$($_.fields.status.name)</td><td>$(Format-RoadmapDate $_.fields.customfield_10451)</td><td>$(Format-RoadmapDate $_.fields.customfield_10452)</td><td style='text-align:center;font-weight:700'>$riceCell</td><td style='text-align:center'>$(Get-SpRemainingCell $_.key)</td></tr>"
}) -join ""
if (-not $q4EpicRows) { $q4EpicRows = "<tr><td colspan='8' style='text-align:center;color:#999'>No open .COM epics with dates in Q4.</td></tr>" }
$q4EpicTimelineRows = ($q4Epics | ForEach-Object {
    $summary = $_.fields.summary
    $shortSum = if ($summary.Length -gt 46) { $summary.Substring(0,44) + "..." } else { $summary }
    $pri = if ($_.fields.priority) { $_.fields.priority.name } else { "-" }
    $sD = $_.fields.customfield_10451; $eD = $_.fields.customfield_10452
    $geom = Get-BarGeom $sD $eD
    $barCls = switch ($_.fields.status.statusCategory.name) { "Done" {"tlbar-done"} "In Progress" {"tlbar-prog"} default {"tlbar-todo"} }
    $tip = "$($_.key) &middot; $pri &middot; $(Format-RoadmapDate $sD) &rarr; $(Format-RoadmapDate $eD)"
    $barHtml = if ($geom) { "<div class='tlbar $barCls' style='left:$($geom.Left)%;width:$($geom.Width)%' title='$tip'><span>$($_.key)</span></div>" } else { "<div class='tlnodate'>&mdash; no dates &mdash;</div>" }
    "<div class='tlrow'><div class='tllabel'><a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a><span class='tlname'>$shortSum</span></div><div class='tltrack'>$barHtml</div></div>"
}) -join ""
Write-Host ".COM Sprints Overview: upcoming Q4 epics (live, dates overlap Q4) = $q4EpicCount"
# ============================================================
# Q4 OVERVIEW -- narrative + rebuilt Embedded Casino slide (HTML)
# ============================================================
# Build an approximated stacked-area chart (iPhone Web vs Native) with a release marker.
# 27 pre + 27 post data points (indicative shape: web dominant pre, native rises post 26 May).
$chartW = 1000; $chartH = 260; $n = 54; $relIdx = 27
$rand = New-Object System.Random 42
$webPts = @(); $natPts = @()
for ($i=0; $i -lt $n; $i++) {
    $base = 350000 + ($rand.Next(-60000,90000))
    if ($i -lt $relIdx) { $web = $base; $nat = 5000 + $rand.Next(0,8000) }
    else { $prog = ($i - $relIdx) / [double]($n - $relIdx); $nat = [int](40000 + $prog*230000 + $rand.Next(-25000,25000)); $web = [int]($base*0.7 - $prog*90000 + $rand.Next(-30000,30000)); if ($web -lt 60000) { $web = 60000 + $rand.Next(0,30000) } }
    $webPts += ,@($i,$web); $natPts += ,@($i,$nat)
}
$maxTot = 0; for ($i=0; $i -lt $n; $i++) { $t = $webPts[$i][1] + $natPts[$i][1]; if ($t -gt $maxTot) { $maxTot = $t } }
$maxTot = [math]::Ceiling($maxTot/100000)*100000
function PX($i) { [math]::Round(($i/($n-1))*$chartW,1) }
function PY($v) { [math]::Round($chartH - ($v/$maxTot)*$chartH,1) }
# Native area (bottom layer)
$natArea = "0,$chartH "; for ($i=0;$i -lt $n;$i++){ $natArea += "$(PX $i),$(PY $natPts[$i][1]) " }; $natArea += "$chartW,$chartH"
# Web area (stacked on native)
$webTop = @(); for ($i=0;$i -lt $n;$i++){ $webTop += ,@($i, ($natPts[$i][1]+$webPts[$i][1])) }
$webArea = ""; for ($i=0;$i -lt $n;$i++){ $webArea += "$(PX $i),$(PY $webTop[$i][1]) " }
for ($i=$n-1;$i -ge 0;$i--){ $webArea += "$(PX $i),$(PY $natPts[$i][1]) " }
$relX = PX $relIdx
$q4Chart = "<svg viewBox='0 0 $chartW $chartH' preserveAspectRatio='none' style='width:100%;height:230px;display:block'>" +
    "<polygon points='$webArea' fill='#c8811f' opacity='0.92'/>" +
    "<polygon points='$natArea' fill='#7b5cff' opacity='0.95'/>" +
    "<line x1='$relX' y1='0' x2='$relX' y2='$chartH' stroke='#ff5a5a' stroke-width='1.5' stroke-dasharray='5,4'/>" +
    "<text x='$($relX+6)' y='16' fill='#ff8a8a' font-size='11' font-family='Segoe UI'>Release 26 May</text>" +
    "</svg>"

# --- Velocity averages (last completed sprints via GreenHopper velocity endpoint; count is dynamic = $velCount) ---
# Committed = estimated at sprint start; Velocity = completed. Matches Jira's velocity report.
$velAvgCommitted = 0; $velAvgVelocity = 0; $velCount = 0
try {
    $vr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/greenhopper/1.0/rapid/charts/velocity?rapidViewId=520" -Method GET -Headers $headers
    $cSum = 0.0; $dSum = 0.0; $vCnt = 0
    foreach ($p in $vr.velocityStatEntries.PSObject.Properties) {
        $cSum += [double]$p.Value.estimated.value
        $dSum += [double]$p.Value.completed.value
        $vCnt++
    }
    if ($vCnt -gt 0) {
        $velAvgCommitted = [math]::Round($cSum / $vCnt, 1)
        $velAvgVelocity  = [math]::Round($dSum / $vCnt, 1)
        $velCount = $vCnt
    }
} catch { Write-Host "  [overview] velocity endpoint failed: $($_.Exception.Message)" }
Write-Host ".COM Sprints Overview: velocity avg committed=$velAvgCommitted, avg velocity=$velAvgVelocity (over $velCount sprints)"
# Q4 committable SP estimate = avg velocity x 6 sprints (rounded).
$q4Committable = [math]::Round($velAvgVelocity * 6)
$q4OverviewHtml = @"
<sec><h2>&#x1F3AF; Q4 Overview &mdash; .COM Initiatives &amp; Analysis</h2>
<div class="kpis" style="margin-top:6px">
<div class="kpi"><div class="ico">&#x1F3AF;</div><div class="v">274</div><div class="l">AVG VELOCITY &mdash; Q4<br>(45.6 &times; 6 sprints)</div></div>
<div class="kpi"><div class="ico">&#x1F465;</div><div class="v">256</div><div class="l">CURRENT SQUAD VELOCITY<br>(lost Goutham &asymp;2.8/sprint)</div></div>
<div class="kpi"><div class="ico">&#x1F384;</div><div class="v" style="color:#f87171;-webkit-text-fill-color:#f87171">&minus;40</div><div class="l">XMAS HOLIDAY PERIOD<br>(reduced capacity)</div></div>
<div class="kpi kpi-plan"><div class="ico">&#x2705;</div><div class="v">216</div><div class="l">APPROX Q4 CAPACITY<br>(net available SP)</div></div>
<div class="kpi kpi-plan"><div class="ico">&#x2705;</div><div class="v">36</div><div class="l">APPROX CAPACITY<br>per sprint</div></div>
<div class="kpi kpi-plan"><div class="ico">&#x2705;</div><div class="v">7.2</div><div class="l">INCIDENT RESERVE / SPRINT<br>(&asymp;20%)</div></div>
</div>
<div class="q4sec" style="margin-top:16px">&#x1F4DD; Q4 Executive Summary</div>
<div class="q4sum">

  <div class="q4sum-lead">
    Increased holidays and the loss of squad members to the iPoker squad (<b>Goutham</b> &amp; <b>Mahesh</b>) leave .COM Poker with an estimated <b class="hl">216 SP</b> of delivery capacity for Q4. Of this, <b class="hl">~40 SP (20%)</b> is ring-fenced for incidents &mdash; 2 open P3s plus a run-rate of ~0.8 P3/sprint &mdash; leaving the balance for the prioritised initiatives below.
    <br><br>
    Even on these numbers the squad is <b class="hl">already stretched</b>, and on current capacity we are <b class="hl">likely to slip on both the JDK Upgrade and the Terracotta &rarr; Redis Migration</b> &mdash; the two largest server commitments, which are sequentially dependent (Redis is gated on JDK 8). There is little-to-no contingency in the plan. <b class="hl">If we lose either of our two server resources, we will not be able to deliver JDK in Q4</b>, which in turn pushes Terracotta &rarr; Redis past the December code freeze. Compounding this, the <b class="hl">increased holidays through December</b> mean squad velocity will <b class="hl">tail off towards the end of the year</b>, further reducing what can realistically be delivered in the final weeks of Q4.
  </div>

  <div class="q4sum-grid">

    <div class="q4card q4card-commit">
      <div class="q4card-h">&#x1F3AF; Committed &mdash; must land in Q4</div>
      <ul>
        <li><b>JDK Upgrade</b> &mdash; ~<b>118 SP</b> remaining. Target mid&ndash;November; <b>end of November</b> more realistic for our remaining assigned items. Pre-requisite for Terracotta.</li>
        <li><b>Incidents</b> &mdash; ~<b>40 SP</b> reserved across the quarter (2 open P3s + ongoing run-rate).</li>
        <li><b>Mobile reCAPTCHA</b> (UK login security risk) &mdash; ~<b>15 SP</b> remaining; resolution likely <b>end of October</b>. After JDK &amp; incidents, ~<b>60 SP</b> remains to achieve this.</li>
      </ul>
    </div>

    <div class="q4card q4card-stretch">
      <div class="q4card-h">&#x26A0;&#xFE0F; Tight / stretch &mdash; conditional on capacity</div>
      <ul>
        <li><b>Terracotta &rarr; Redis Migration</b> &mdash; hard deadline <b>end of November</b> (gated by JDK). Extremely tight with current resource; worst case must land before the <b>December code freeze</b>.</li>
        <li><b>UKGC Session Time Phase 2</b> &mdash; Phase 1 delivered earlier in 2026; Phase 2 pushed back on server-resource constraints. A <b>stretch goal</b> for 2026.</li>
      </ul>
    </div>

    <div class="q4card q4card-flow">
      <div class="q4card-h">&#x1F501; Q4 Client</div>
      <ul>
        <li><b>Embedded Casino &amp; Mobile Lobby 1.5</b> &mdash; resume once reCAPTCHA lands. <b>Ladbrokes</b> &amp; <b>Bwin</b> Lobby 1.5 expected before code freeze, with <b>Coral</b> embedded casino live. Ladbrokes/Bwin embedded casino continues into 2027.</li>
        <li><b>Mystery Bounty Series</b> &amp; <b>Winter Poker Championships</b> &mdash; part of the shared Poker Rooms calendar. Series events drive ~<b>+4% GGR</b>; can be accommodated in Q4.</li>
      </ul>
    </div>

    <div class="q4card q4card-risk">
      <div class="q4card-h">&#x1F6AB; Unlikely to make Q4</div>
      <ul>
        <li><b>Prioritisation of Segment Overflow</b> &mdash; deprecated API (PC block event &ndash; get event status) still called by Casino &amp; Poker, causing high load and blocking the Italy migration DB upgrades. Requires legacy-code investigation and removal of all references.</li>
        <li><b>Entain Business Messaging Platform</b> &mdash; wider, on-going business initiative (data teams). Effort not yet estimated.</li>
        <li><b>Data Anonymisation (Phase 2)</b> &mdash; wider, on-going business initiative (data teams). Effort not yet estimated.</li>
      </ul>
    </div>

  </div>
  <div style="font-size:11px;color:#8a93a6;margin-top:4px">Data as of <b>$reportTimestamp</b>.</div>
</div>

$q4PlanHtmlOv

<div class="q4sec" style="margin-top:20px">&#x1F3AF; Q4 Priorities</div>

<!-- 1. Open P3 Incidents -->
<div class="q4subhead q4subhead-commit">&#x2705; COMMITTED Q4 ITEMS</div>
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">1</span>&#x1F6A8; Existing Open P3 Incidents &amp; Q4 Buffer</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc">Highest-priority issues on the existing live platform &mdash; these come first. Plus a buffer for new P3 incidents likely to arrive during Q4.</p>$(Get-InitBoxes 1)
  <div class="vm-wrap"><button class="vm-btn" onclick="toggleVm(this)"><span class="vm-caret">&#9654;</span><span class="vm-lbl">View more</span></button><div class="vm-body"><table style="margin-top:8px">
    <colgroup><col style="width:14%"><col style="width:46%"><col style="width:8%"><col style="width:16%"><col style="width:16%"></colgroup>
    <thead><tr><th>INC#</th><th>Short Description</th><th>Priority</th><th>Assignee</th><th>Jira</th></tr></thead>
    <tbody>
      <tr><td><a href="https://entain.service-now.com/incident.do?sysparm_query=number=INC2465646" target="_blank">INC2465646</a></td><td>Partypoker.com users unable to view tournaments in their accounts</td><td>P3</td><td>Naupada Kishan Patnaik</td><td><a href="$JIRA_BASE_URL/browse/POK-43961" target="_blank">POK-43961</a></td></tr>
      <tr><td><a href="https://entain.service-now.com/incident.do?sysparm_query=number=INC2470167" target="_blank">INC2470167</a></td><td>Optibet player notes (In Progress)</td><td>P3</td><td>&mdash;</td><td><a href="$JIRA_BASE_URL/browse/POK-43924" target="_blank">POK-43924</a></td></tr>
      <tr><td colspan="5" style="color:#9aa6bd;font-style:italic">+ buffer reserved for new P3 incidents expected during Q4</td></tr>
    </tbody>
  </table></div></div>
</div>

<!-- 2. Mobile Recaptcha -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">2</span>&#x1F510; Mobile reCAPTCHA Implementation</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-45082" target="_blank">POK-45082</a> &mdash; addresses the <b>security risk of user accounts being hacked</b> via mobile login. Estimated by Madhavi at approximately <b>2 sprints</b>.</p>$(Get-InitBoxes 2)
</div>

<!-- 3. JDK Upgrade -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">3</span>&#x2699;&#xFE0F; JDK Upgrade &mdash; Java 7 to Java 8 (Phase 4)</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-40379" target="_blank">POK-40379</a> &mdash; a <b>big-rock objective</b> that underpins both <b>security and performance</b> across Poker services. Unblocks the UKGC Phase 2 server-side analysis.</p>$(Get-InitBoxes 3)
</div>

<!-- 4. DWS Migration -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">4</span>&#x1F504; DWS Migration Initiative (OY, SI Labels)</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-45040" target="_blank">POK-45040</a> &mdash; supporting the migration as part of a <b>wider group initiative</b>. Work to start next sprint (<b>30 Sep</b>).</p>$(Get-InitBoxes 4)
</div>

<!-- 5. Terracotta to Redis Migration -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">5</span>&#x1F5C4;&#xFE0F; Terracotta &rarr; Redis Migration</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-45298" target="_blank">POK-45298</a> &mdash; migrate caching and state-management workloads from <b>Terracotta to Redis</b> to improve performance, horizontal scalability and operational resilience. Reduces latency during high-traffic events and aligns the Accounts platform with modern, cloud-native caching. <b>Hard deadline:</b> decommissioning of Terracotta (<b>JDK 8 is a pre-requisite</b>; code freeze targeted for December). Indicative window <b>27 Oct &rarr; 30 Nov 2026</b>.</p>$(Get-InitBoxes 5)
</div>
<!-- 5. UKGC Session Time Phase 2 -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">6</span>&#x23F1;&#xFE0F; UKGC Session Time &mdash; Phase 2</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-39133" target="_blank">POK-39133</a> / <a href="$JIRA_BASE_URL/browse/POK-43158" target="_blank">POK-43158</a> &mdash; server-side analysis to be completed <b>post-JDK</b>. Only Phase 1 has been completed since the request came in back in <b>February</b>. The regulatory expectation is for Phase 2 to be done by now; if the UKGC requests evidence of the changes made, this will need to be picked up as a priority.</p>$(Get-InitBoxes 6)
</div>

<!-- 6. Embedded Casino Coral AN -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">7</span>&#x1F3B0; .COM Embedded Casino &mdash; Coral (Android)</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-39166" target="_blank">POK-39166</a> &mdash; release support for Coral Android embedded casino. Embedded casino is already live for Partypoker, delivering a <b>+11%</b> stakes uplift &mdash; performance analysis below. Coral follows once Lobby 1.5 and reCAPTCHA are cleared.</p>$(Get-InitBoxes 7)
  <div class="vm-wrap"><button class="vm-btn" onclick="toggleVm(this)"><span class="vm-caret">&#9654;</span><span class="vm-lbl">View more</span></button><div class="vm-body"><div style="margin-top:12px"><!-- Rebuilt Embedded Casino slide -->
<div class="slide">
  <div class="slide-top">
    <div class="slide-titles">
      <h3>Embedded Casino Partypoker &mdash; iOS Performance</h3>
      <div class="slide-sub">27-Day Pre vs Post Analysis &middot; Release 26th May</div>
    </div>
    <div class="slide-pill">.COM Poker</div>
  </div>
  <div class="slide-body">
    <div class="slide-text">
      <div class="slide-h">KEY FINDING</div>
      <p>On 26th May we embedded casino within the Partypoker native iOS app, driving <b>1,858 players</b> to migrate from iPhone web to iPhone native, and delivering a <b>+11.14% uplift in daily stakes</b> across the total player base.</p>
      <div class="slide-h" style="margin-top:14px">KEY OBSERVATIONS</div>
      <p>Casino game performance was analysed post-launch, with no material change in player game preferences by game or by RTP &mdash; confirming the uplift is likely due to the embedded experience. An initial <b>+20%</b> uplift was seen in the first week, stabilising at <b>+11.14%</b> over the full 27-day post-launch period.</p>
    </div>
    <div class="slide-stats">
      <div class="slide-stat"><div class="ss-l">Daily Stakes</div><div class="ss-v">+11.14%</div></div>
      <div class="slide-stat"><div class="ss-l">Daily Stakes per player</div><div class="ss-v">+12.83%</div></div>
      <div class="slide-stat"><div class="ss-l">Stakes per Active / day</div><div class="ss-v">&pound;23 &rarr; &pound;25</div></div>
    </div>
  </div>
  <div class="slide-chart">
    <div class="sc-title">Daily Stakes by Interface (Stacked)</div>
    $q4Chart
    <div class="sc-legend"><span><i style="background:#c8811f"></i>iPhone Web-based</span><span><i style="background:#7b5cff"></i>iPhone Native</span></div>
  </div>
</div></div></div></div>
</div>
<!-- 7. Mobile Lobby 1.5 (Ladbrokes/Bwin) -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">8</span>&#x1F4F1; Mobile Lobby 1.5 &mdash; Ladbrokes &amp; Bwin</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-66" target="_blank">POK-66</a> (Ladbrokes) / <a href="$JIRA_BASE_URL/browse/POK-67" target="_blank">POK-67</a> (Bwin) &mdash; Lobby 1.5 is a <b>pre-requisite for embedded casino</b> on these labels. Coral, Ladbrokes and Bwin have repeatedly slipped while the team juggles incidents and Series events. Current status per label:</p>$(Get-InitBoxes 8)
  <div class="vm-wrap"><button class="vm-btn" onclick="toggleVm(this)"><span class="vm-caret">&#9654;</span><span class="vm-lbl">View more</span></button><div class="vm-body"><table style="margin-top:8px">
    <colgroup><col style="width:16%"><col style="width:60%"><col style="width:24%"></colgroup>
    <thead><tr><th>Label</th><th>Latest Status</th><th>Stage</th></tr></thead>
    <tbody>
      <tr><td><b>Partypoker</b></td><td>Mobile Lobby 1.5 released on <b>iOS</b> and <b>Android</b>.</td><td><span class="pill pill-done">Released</span></td></tr>
      <tr><td><b>Coral</b></td><td>Android &amp; iOS Lobby 1.5 released. Embedded casino UAT to begin, targeting an <b>October</b> release &mdash; but mobile login <b>reCAPTCHA</b> for UK labels must be prioritised first due to login security risk.</td><td><span class="pill pill-done">Lobby released</span></td></tr>
      <tr><td><b>Ladbrokes</b></td><td>iOS Lobby 1.5 <b>rejected</b> due to ATT (App Tracking Transparency) message &mdash; requires new wording and re-submission.</td><td><span class="pill pill-block">iOS rejected</span></td></tr>
      <tr><td><b>Bwin</b></td><td><b>Android:</b> code review pending (to be picked up by Prem) &rarr; QA test &rarr; merge &rarr; sanity test &rarr; submit to Play Store. <b>iOS:</b> yet to start.</td><td><span class="pill pill-prog">In dev</span></td></tr>
    </tbody>
  </table>
  <p style="margin-top:8px;font-size:12px;color:#9aa6bd">Embedding casino for <b>Ladbrokes</b> and <b>Bwin</b> follows once their Lobby 1.5 releases are complete.</p></div></div>
</div>

<!-- Series Impact Analysis -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">9</span>&#x1F3C6; Mystery Bounty Series &amp; Winter Poker Championship</span><span class='committed-badge'>COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-45438" target="_blank">POK-45438</a> (Mystery Bounty Series, 29 Nov &ndash; 7 Dec) &amp; <a href="$JIRA_BASE_URL/browse/POK-45439" target="_blank">POK-45439</a> (Winter Poker Championships, 3 &ndash; 18 Jan). Ahead of the <b>Mystery Bounty Series</b> and <b>Winter Poker Championship</b> (Nov 2026 &ndash; Jan 2027), we analysed the .COM player base across matched <b>Non-Series</b>, <b>Millions</b> and <b>KO Series</b> periods to size the expected commercial impact. The pattern is consistent: <b>Series don't materially grow player headcount &mdash; they deepen engagement and monetisation of the existing base</b>. During <b>Millions</b>, GGR per day rose <b>+5.2%</b> and GGR per player <b>+4.2%</b> with players essentially flat (+0.8%), confirming the lift comes from higher activity per player rather than acquisition. The effect is concentrated in <b>MTT</b> play on the flagship labels. We should therefore plan these Q4 series to <b>maximise MTT participation and retention</b> of the active base rather than expecting an acquisition spike.</p>$(Get-InitBoxes 9)
  <div class="vm-wrap"><button class="vm-btn" onclick="toggleVm(this)"><span class="vm-caret">&#9654;</span><span class="vm-lbl">View more</span></button><div class="vm-body"><table style="margin-top:8px">
    <colgroup><col style="width:34%"><col style="width:22%"><col style="width:22%"><col style="width:22%"></colgroup>
    <thead><tr><th>Metric (per day, .COM)</th><th>Non-Series</th><th>Millions</th><th>KO Series</th></tr></thead>
    <tbody>
      <tr><td>Avg daily players</td><td>16,258</td><td>16,387 <span style="color:#4ade80">(+0.8%)</span></td><td>15,634 <span style="color:#f87171">(&minus;3.8%)</span></td></tr>
      <tr><td>Avg stakes per day</td><td>&pound;2,154,993</td><td>&pound;2,210,055 <span style="color:#4ade80">(+2.6%)</span></td><td>&pound;2,135,262 <span style="color:#f87171">(&minus;0.9%)</span></td></tr>
      <tr><td>Avg stakes per player / day</td><td>&pound;132.71</td><td>&pound;134.70 <span style="color:#4ade80">(+1.5%)</span></td><td>&pound;136.25 <span style="color:#4ade80">(+2.7%)</span></td></tr>
      <tr><td>Avg GGR per day</td><td>&pound;65,136</td><td>&pound;68,504 <span style="color:#4ade80">(+5.2%)</span></td><td>&pound;64,769 <span style="color:#f87171">(&minus;0.6%)</span></td></tr>
      <tr><td>Avg GGR per player / day</td><td>&pound;4.00</td><td>&pound;4.17 <span style="color:#4ade80">(+4.2%)</span></td><td>&pound;4.13 <span style="color:#4ade80">(+3.2%)</span></td></tr>
    </tbody>
  </table>
  <div class="sb" style="font-size:11px;margin-top:8px"><b>How to read this:</b> figures are matched per-day averages across .COM. <span style="color:#4ade80">Green</span> = uplift vs Non-Series, <span style="color:#f87171">red</span> = decline. <b>Millions</b> is the strongest signal (GGR/day +5.2%); <b>KO Series</b> is a shorter 9-day window so treat as indicative. Correlation not causation &mdash; series periods may coincide with promotions and seasonality.</div></div></div>
</div>

<!-- 8. Entain Business Messaging Platform -->
<div class="q4subhead q4subhead-not">&#x1F6AB; NOT COMMITTED Q4 ITEMS</div>
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">10</span>&#x1F4AC; Entain Business Messaging Platform &mdash; Poker</span><span class='committed-badge-not'>NOT COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-43172" target="_blank">POK-43172</a> &mdash; part of a <b>wider business initiative</b>. Ticket requirements still need to be filled in. (Indicative: 17 Nov &ndash; 31 Dec 2026.)</p>$(Get-InitBoxes 10)
</div>

<!-- 9. Data Anonymization Phase 2 -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">11</span>&#x1F512; Data Anonymization &mdash; Phase 2</span><span class='committed-badge-not'>NOT COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/COM-1187" target="_blank">COM-1187</a> / <a href="$JIRA_BASE_URL/browse/POK-43171" target="_blank">POK-43171</a> &mdash; part of a <b>wider business / compliance initiative</b>. Poker ticket details still need to be filled in. (COM-1187 due 27 Nov 2026.)</p>$(Get-InitBoxes 11)
</div>

<!-- 10. Overflow Segment Spike -->
<div class="initiative">
  <div class="init-head"><span class="init-title"><span class="init-num">12</span>&#x1F50D; Prioritisation of Segment Overflow</span><span class='committed-badge-not'>NOT COMMITTED</span></div>
  <p class="init-desc"><a href="$JIRA_BASE_URL/browse/POK-45440" target="_blank">POK-45440</a> &mdash; part of a <b>wider business initiative</b>.</p>$(Get-InitBoxes 12)
  <div class="vm-wrap"><button class="vm-btn" onclick="toggleVm(this)"><span class="vm-caret">&#9654;</span><span class="vm-lbl">View more</span></button><div class="vm-body"><p><b>Main issue:</b> the deprecated API (PC block event &ndash; get event status) is still being called by <b>Casino &amp; Poker</b>, causing high load and <b>blocking database upgrades for the Italy migration</b>.</p>
  <p><b>Action:</b> investigate legacy code to clarify the exact use cases for the problematic API calls, then identify and remove all relevant references to the deprecated API in the legacy codebase.</p>
  <table style="margin-top:8px">
    <colgroup><col style="width:76%"><col style="width:24%"></colgroup>
    <thead><tr><th>Scope</th><th style="text-align:center">Story Points</th></tr></thead>
    <tbody>
      <tr><td>Tournament Registration (SNG / SNGJP / MTCT)</td><td style="text-align:center">11</td></tr>
      <tr><td>Poker Client Handshake</td><td style="text-align:center">7</td></tr>
      <tr><td>Cross-cutting (SR contract, error handling, perf)</td><td style="text-align:center">5</td></tr>
      <tr><td style="font-weight:700">Grand Total</td><td style="text-align:center;font-weight:700">23 SP</td></tr>
    </tbody>
  </table></div></div>
</div>
</sec>
"@

# --- Section 2 & 3 shared source: all .COM sprint incidents, Sprint 02..19 ---
# Sprint 01 (id 5719) is excluded per scope (history is Sprint 2 -> 19).
# Sprint 20 (active) = id 48690, appended to the previous-sprint ids minus 5719. (Sprint 19 id 47446 now closed, in prevComSprintIds.)
$comHistSprintIds = @($prevComSprintIds | Where-Object { $_ -ne 5719 }) + @($(if ($activeComSprint) { $activeComSprint.Id }))
$comHistIncs = @()
$comHistSeen = @{}
foreach ($sid in $comHistSprintIds) {
    $st = 0
    do {
        try {
            $rr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/agile/1.0/sprint/$sid/issue?startAt=$st&maxResults=100&fields=summary,status,assignee,issuetype,priority" -Method GET -Headers $headers
        } catch { break }
        foreach ($bi in @($rr.issues)) {
            $isInc = ($bi.fields.issuetype.name -eq "Incident") -or ($bi.fields.summary -match "INC\d+")
            if ($isInc -and -not $comHistSeen.ContainsKey($bi.key)) {
                $comHistSeen[$bi.key] = $true
                $m = [regex]::Match($bi.fields.summary, "(INC\d+)")
                $incNum = if ($m.Success) { $m.Value } else { "-" }
                $prName = if ($bi.fields.priority) { $bi.fields.priority.name } else { "" }
                $pLevel = Resolve-PrevPri $incNum (ConvertTo-PLevel $prName)
                $comHistIncs += [PSCustomObject]@{
                    Key=$bi.key; INC=$incNum; Desc=$bi.fields.summary; P=$pLevel;
                    Status=$bi.fields.status.name; StatusCat=$bi.fields.status.statusCategory.name;
                    Assignee=$(if ($bi.fields.assignee) { $bi.fields.assignee.displayName } else { "Unassigned" })
                }
            }
        }
        $st += 100
        $tot = if ($rr.PSObject.Properties["total"]) { $rr.total } else { $st }
    } while ($st -lt $tot)
}

# --- Section 2: Incidents summary (open + in progress) ---
$comOpenIncs = @($comHistIncs | Where-Object { $_.StatusCat -ne "Done" })
$comInProgIncs = @($comHistIncs | Where-Object { $_.StatusCat -eq "In Progress" })
$comOpenCount = $comOpenIncs.Count
$comInProgCount = $comInProgIncs.Count
$comTotalHist = @($comHistIncs).Count

$comInProgRows = ($comInProgIncs | Sort-Object @{Expression={ if ($_.P -match '(\d)') { [int]$matches[1] } else { 9 } }} | ForEach-Object {
    $incCell = if ($_.INC -and $_.INC -ne "-") { Get-IncCell $_.INC } else { "-" }
    $jiraCell = "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>"
    $desc = $_.Desc -replace "^INC\d+\s*-?\s*(P\d+\s*-?\s*)?", ""
    if ($desc.Length -gt 90) { $desc = $desc.Substring(0,87) + "..." }
    if ($_.INC -eq "INC2470167" -or $_.INC -eq "INC2363803") { $desc += " (In Progress)" }
    $asgCell = if ($_.Assignee -eq "Unassigned") { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" } else { $_.Assignee }
    "<tr><td>$incCell</td><td>$desc</td><td>$($_.P)</td><td class='status-new'>$($_.Status)</td><td>$asgCell</td><td>$jiraCell</td></tr>"
}) -join ""
if (-not $comInProgRows) { $comInProgRows = "<tr><td colspan='6' style='text-align:center;color:#999'>No .COM incidents currently in progress.</td></tr>" }
# --- Active P3-or-higher .COM incidents (P1/P2/P3) that are NOT Done. Priority is ServiceNow-sourced where known. ---
# Pool = .COM Full INC Backlog sections 1 + 2 (current sprint + every other open .COM incident).
$p3Pool = @()
foreach ($si in $comSprintIncidents) {
    if ($si.StatusCat -eq "Done") { continue }
    $p3Pool += [PSCustomObject]@{ Key=$si.Key; INC=$si.INC; Desc=$si.Summary; P=(Get-PriorityForInc $si.INC $si.Summary); Status=$si.Status; StatusCat=$si.StatusCat; Assignee=$si.Assignee }
}
foreach ($cf in $comFull) {
    $cat = switch ($cf.StatusClass) { "status-fix" {"Done"} "status-new" {"In Progress"} default {"To Do"} }
    $p3Pool += [PSCustomObject]@{ Key=$cf.Key; INC=$cf.INC; Desc=$cf.Desc; P=$cf.Pri; Status=$cf.Status; StatusCat=$cat; Assignee=$cf.Assignee }
}
# Also any open incident that sits in a .COM sprint (any sprint, incl. non-Incident tickets carrying an INC).
foreach ($hi in $comHistIncs) {
    if ($hi.StatusCat -eq "Done") { continue }
    $hp = if ($hi.P -and $hi.P -ne "-") { $hi.P } else { Get-PriorityForInc $hi.INC $hi.Desc }
    $p3Pool += [PSCustomObject]@{ Key=$hi.Key; INC=$hi.INC; Desc=$hi.Desc; P=$hp; Status=$hi.Status; StatusCat=$hi.StatusCat; Assignee=$hi.Assignee }
}
# Also any OPEN .COM ticket with P1/P2/P3 in its title, even with no INC number (e.g. P3 delivery tickets).
try {
    $p3t = Invoke-JiraSearch ('project = POK AND summary ~ "P3" AND statusCategory != Done AND ("Assigned Team" = "POK>.com Poker"' + $(if ($comSprintIdList) { " OR sprint in ($comSprintIdList)" } else { "" }) + ')') @("summary","status","assignee")
    foreach ($it in @($p3t)) {
        $pm = [regex]::Match($it.fields.summary, '\bP([123])\b'); if (-not $pm.Success) { continue }
        $im = [regex]::Match($it.fields.summary, 'INC\d+')
        $p3Pool += [PSCustomObject]@{ Key=$it.key; INC=$(if ($im.Success) { $im.Value } else { "-" }); Desc=$it.fields.summary; P=("P" + $pm.Groups[1].Value); Status=$it.fields.status.name; StatusCat=$it.fields.status.statusCategory.name; Assignee=$(if ($it.fields.assignee) { $it.fields.assignee.displayName } else { "Unassigned" }) }
    }
} catch { Write-Host "  [overview] open P3-ticket pull failed: $($_.Exception.Message)" }
# .COM squad only: incidents assigned to people who moved to iPoker are reviewed in Full INC Backlog section 3.
$p3Pool = @($p3Pool | Where-Object { $movedSquadNames -notcontains $_.Assignee })
$p3Seen = @{}
$comP3Plus = @($p3Pool | Where-Object { ($_.P -match '^P[123]$' -or $_.INC -eq "INC2363803" -or $_.INC -eq "INC2470167") -and $_.StatusCat -ne "Done" } | Where-Object {
    $dk = if ($_.INC -and $_.INC -ne "-") { $_.INC } else { $_.Key }
    if ($p3Seen.ContainsKey($dk)) { $false } else { $p3Seen[$dk] = $true; $true }
})
$comP3PlusCount = $comP3Plus.Count
$comP3PlusRows = ($comP3Plus | Sort-Object @{Expression={ if ($_.P -match '(\d)') { [int]$matches[1] } else { 9 } }} | ForEach-Object {
    $incCell = if ($_.INC -and $_.INC -ne "-") { Get-IncCell $_.INC } else { "-" }
    $jiraCell = if ($_.Key) { "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>" } else { "<span style='color:#dc3545;font-weight:700'>No Jira</span>" }
    $desc = $_.Desc -replace "^INC\d+\s*-?\s*(P\d+\s*-?\s*)?", ""
    if ($desc.Length -gt 90) { $desc = $desc.Substring(0,87) + "..." }
    if ($_.INC -eq "INC2470167" -or $_.INC -eq "INC2363803") { $desc += " (In Progress)" }
    $asgCell = if ($_.Assignee -eq "Unassigned") { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" } else { $_.Assignee }
    $scls = switch ($_.StatusCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
    $pcellP3 = if (($_.INC -eq "INC2363803" -or $_.INC -eq "INC2470167") -and ($_.P -notmatch "P[123]$")) { "P3" } else { $_.P }
    "<tr><td>$incCell</td><td>$desc</td><td>$pcellP3</td><td class='$scls'>$($_.Status)</td><td>$asgCell</td><td>$jiraCell</td></tr>"
}) -join ""
if (-not $comP3PlusRows) { $comP3PlusRows = "<tr><td colspan='6' style='text-align:center;color:#999'>No active P3-or-higher .COM incidents.</td></tr>" }

# --- Recently Closed P3 (Q4): live query of P3-in-title tickets in Q4 sprints (20/21/22) that are now Closed/Done. ---
# Q4 P3 detection rule: "P3" in the title, Q4 sprints (Sprint 20 onward), de-duplicated by INC.
$q4ClosedP3Rows = ""
$q4ClosedP3Count = 0
try {
    $q4jql = 'project = POK AND summary ~ "P3" AND statusCategory = Done AND status != Cancelled AND resolved >= -30d AND ("Assigned Team" = "POK>.com Poker"' + $(if ($comSprintIdList) { " OR sprint in ($comSprintIdList)" } else { "" }) + ') ORDER BY resolved DESC'
    $q4body = @{ jql = $q4jql; maxResults = 50; fields = @("summary","status","assignee") } | ConvertTo-Json -Compress
    $q4res = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/api/3/search/jql" -Headers @{ Authorization = $headers.Authorization; Accept = "application/json"; "Content-Type"="application/json" } -Method POST -Body $q4body
    $q4seen = @{}
    $rows = foreach ($it in @($q4res.issues)) {
        $m = [regex]::Match($it.fields.summary, "(INC\d+)")
        $incNum = if ($m.Success) { $m.Value } else { "-" }
        if ($incNum -ne "-" -and $q4seen.ContainsKey($incNum)) { continue }  # de-dup by INC
        if ($incNum -ne "-") { $q4seen[$incNum] = $true }
        $incCell = if ($incNum -ne "-") { Get-IncCell $incNum } else { "-" }
        $jiraCell = "<a href='$JIRA_BASE_URL/browse/$($it.key)' target='_blank'>$($it.key)</a>"
        $desc = $it.fields.summary -replace "^\s*P3\s*-?\s*", "" -replace "^INC\d+\s*-?\s*(P3\s*-?\s*)?", ""
        if ($desc.Length -gt 90) { $desc = $desc.Substring(0,87) + "..." }
        $asg = if ($it.fields.assignee) { $it.fields.assignee.displayName } else { "Unassigned" }
        "<tr><td>$incCell</td><td>$desc</td><td>P3</td><td class='status-fix'>$($it.fields.status.name)</td><td>$asg</td><td>$jiraCell</td></tr>"
    }
    $q4ClosedP3Rows = ($rows -join "")
    $q4ClosedP3Count = $q4seen.Count
    if (-not $q4ClosedP3Rows) { $q4ClosedP3Count = @($q4res.issues).Count }
} catch { Write-Host "  [overview] Q4 closed-P3 pull failed: $($_.Exception.Message)" }
if (-not $q4ClosedP3Rows) { $q4ClosedP3Rows = "<tr><td colspan='6' style='text-align:center;color:#999'>No recently closed Q4 P3 incidents.</td></tr>" }
Write-Host ".COM Sprints Overview: closed P3 (last 30 days) = $q4ClosedP3Count"

# --- Section 3: Historical P1/P2/P3 across .COM sprints 2-19 (authoritative SN priorities) ---
$histP1 = @($comHistIncs | Where-Object { $_.P -eq "P1" }).Count
$histP2 = @($comHistIncs | Where-Object { $_.P -eq "P2" }).Count
$histP3 = @($comHistIncs | Where-Object { $_.P -eq "P3" }).Count
$histP4 = @($comHistIncs | Where-Object { $_.P -eq "P4" }).Count
$histP5 = @($comHistIncs | Where-Object { $_.P -eq "P5" }).Count
# "Worked" = reached a done/in-progress state (i.e. actively picked up), vs simply raised.
$histWorkedP1 = @($comHistIncs | Where-Object { $_.P -eq "P1" -and $_.StatusCat -ne "To Do" }).Count
$histWorkedP2 = @($comHistIncs | Where-Object { $_.P -eq "P2" -and $_.StatusCat -ne "To Do" }).Count
$histWorkedP3 = @($comHistIncs | Where-Object { $_.P -eq "P3" -and $_.StatusCat -ne "To Do" }).Count
Write-Host ".COM Report Sept: roadmap=$roadmapCount, histIncs=$comTotalHist, open=$comOpenCount, inProg=$comInProgCount, P1=$histP1 P2=$histP2 P3=$histP3 P4=$histP4 P5=$histP5"

# Security / VAPT vulnerability findings (auto-raised by Vulnerability Integration, all Unassigned) with no Jira ticket
$snSecData = @(
    @{ INC="INC2480692"; Desc="Vulnerable Session management"; Pri="P5"; Risk="High" }
    @{ INC="INC2485856"; Desc="Sensitive information (SSO) in GET request"; Pri="P5"; Risk="High" }
    @{ INC="INC2485889"; Desc="Session Not Expired After User Logout"; Pri="P5"; Risk="High" }
    @{ INC="INC2485819"; Desc="Session not invalidated after password change"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485828"; Desc="Password Reset Allows Reuse of Previous Password"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485845"; Desc="Session timeout missing for inactive session"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485881"; Desc="Sensitive Information Stored in Log Files"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485812"; Desc="Insecure App Transport Security (ATS)"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485799"; Desc="Account Lockout missing after multiple failed login attempts"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485783"; Desc="Stack Trace Disclosure"; Pri="P5"; Risk="Medium" }
    @{ INC="INC2485869"; Desc="User enumeration"; Pri="P5"; Risk="Low" }
    @{ INC="INC2485766"; Desc="Concurrent user login"; Pri="P5"; Risk="Low" }
    @{ INC="INC2485697"; Desc="Server banner disclosure"; Pri="P5"; Risk="Low" }
    @{ INC="INC2333312"; Desc="[Claranet] Unsupported Server Software (regulatory impact)"; Pri="P5"; Risk="High" }
)
$snSecRows = ($snSecData | ForEach-Object {
    $rb = switch ($_.Risk) { "High" {"badge-high"} "Medium" {"badge-medium"} default {"badge-low"} }
    "<tr><td>$(Get-IncCell $_.INC)</td><td>$($_.Desc)</td><td>$($_.Pri)</td><td class='status-new'>New</td><td>-</td><td>LO-Poker (LO-POK)</td><td><span style='color:#dc3545;font-weight:700'>Unassigned</span></td><td>-</td><td>-</td><td>-</td><td><span class='badge $rb'>$($_.Risk)</span></td><td><span style='color:#dc3545;font-weight:700'>No Jira</span></td></tr>"
}) -join ""

$snOpsCount = $snOpsData.Count
$snSecCount = $snSecData.Count
$snTotal = $snOpsCount + $snSecCount

# ------------------------------------------------------------
# LIVE ServiceNow override (falls back to the static snapshot above
# if disabled, the call fails, or 0 rows are returned).
# ------------------------------------------------------------
if ($SERVICENOW_ENABLED) {
    Write-Host "Pulling Poker incidents from ServiceNow..."
    # Active incidents on the Poker assignment group. work_notes/comments carry the POK key if linked.
    $snQuery  = "assignment_group.name=LO-Poker (LO-POK)^active=true^ORDERBYDESCsys_created_on"
    $snFields = @("number","short_description","priority","state","assigned_to","assignment_group","subcategory","u_business_service","category","work_notes","comments","comments_and_work_notes")
    $snRaw = Invoke-ServiceNowSearch $snQuery $snFields

    # --- COMPLETENESS GUARD ---------------------------------------------
    # Verify the paginated pull fetched EVERY active row. Compare the number
    # of rows returned against the true count from the aggregate API. If they
    # do not match, the pull is incomplete (e.g. a paging cap) - do NOT publish
    # a partial list; warn, log, and fall back to the maintained static snapshot.
    $snFetched = @($snRaw).Count
    $snTrueCount = Get-ServiceNowCount $snQuery
    if ($snTrueCount -ge 0 -and $snFetched -ne $snTrueCount) {
        Write-Host "ABORTING ServiceNow live section: fetched $snFetched rows but server reports $snTrueCount active LO-Poker incidents (incomplete pull)." -ForegroundColor Red
        Write-Host "Keeping the static snapshot so the report is never built from a partial list." -ForegroundColor Yellow
        Write-RunLog "SN GUARD - incomplete pull ($snFetched of $snTrueCount); kept static snapshot"
        $snRaw = $null   # force the fallback path below
    } elseif ($snTrueCount -lt 0) {
        Write-Host "WARN: could not verify ServiceNow total (count query failed); proceeding with $snFetched fetched rows." -ForegroundColor Yellow
    } else {
        Write-Host "Completeness check OK: fetched $snFetched of $snTrueCount active LO-Poker incidents." -ForegroundColor Green
    }
    # --------------------------------------------------------------------

    if ($null -ne $snRaw -and @($snRaw).Count -gt 0) {
        Write-Host "Retrieved $(@($snRaw).Count) ServiceNow Poker incidents."
        # Build the set of INCs already on the Jira dashboard (dedup key)
        $jiraIncSet = @{}
        foreach ($t in $tickets) { if ($t.INC -and $t.INC -ne "-") { $jiraIncSet[$t.INC] = $true } }

        # Helper: pull a display value whether the field came back as string or {display_value}
        function Get-SnVal($field) {
            if ($null -eq $field) { return "" }
            if ($field -is [string]) { return $field }
            if ($field.PSObject.Properties['display_value']) { return [string]$field.display_value }
            return [string]$field
        }

        $liveOps = @()
        $liveSec = @()
        foreach ($r in $snRaw) {
            $num = Get-SnVal $r.number
            # Skip if this INC is already tracked as a Jira POK ticket on the dashboard
            if ($jiraIncSet.ContainsKey($num)) { continue }
            # Parse a POK key out of the work notes / comments; if present it IS linked -> skip
            $notes = (Get-SnVal $r.work_notes) + " " + (Get-SnVal $r.comments) + " " + (Get-SnVal $r.comments_and_work_notes)
            if ($notes -match 'POK-\d+') { continue }

            $desc = Get-SnVal $r.short_description
            if ($desc.Length -gt 75) { $desc = $desc.Substring(0,72) + "..." }
            $pri  = Get-SnVal $r.priority          # e.g. "5 - Planning"
            $priShort = if ($pri -match '(\d)') { "P$($matches[1])" } else { $pri }
            $state = Get-SnVal $r.state
            $assignee = Get-SnVal $r.assigned_to; if (-not $assignee) { $assignee = "Unassigned" }
            $grp = Get-SnVal $r.assignment_group; if (-not $grp) { $grp = "LO-Poker (LO-POK)" }
            $sub = Get-SnVal $r.subcategory
            $svc = Get-SnVal $r.u_business_service
            $subSvc = (@($sub,$svc) | Where-Object { $_ }) -join " / "
            if (-not $subSvc) { $subSvc = Get-SnVal $r.category }

            $assigneeCell = if ($assignee -eq "Unassigned") { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" } else { $assignee }
            $row = "<tr><td>$num</td><td>$desc</td><td>$priShort</td><td class='status-new'>$state</td><td>$assigneeCell</td><td>$grp</td><td>$subSvc</td><td><span style='color:#dc3545;font-weight:700'>No Jira</span></td></tr>"

            # Security/VAPT findings are Unassigned vulnerability rows; everything else is operational
            if ($assignee -eq "Unassigned" -and ($desc -match '(?i)vulnerab|session|disclosure|lockout|enumeration|banner|stack trace|password|transport security|unsupported server')) {
                $liveSec += $row
            } else {
                $liveOps += $row
            }
        }

        if (($liveOps.Count + $liveSec.Count) -gt 0) {
            $snOpsRows  = $liveOps -join ""
            $snSecRows  = $liveSec -join ""
            $snOpsCount = $liveOps.Count
            $snSecCount = $liveSec.Count
            $snTotal    = $snOpsCount + $snSecCount
            $snAsOf     = (Get-Date).ToString("d MMM yyyy") + " (live)"
            Write-Host "ServiceNow (live): $snOpsCount operational + $snSecCount security = $snTotal no-Jira INCs."
        } else {
            Write-Host "ServiceNow returned rows but none were no-Jira Poker INCs; keeping static snapshot." -ForegroundColor Yellow
        }
    } else {
        Write-Host "ServiceNow pull failed or empty; keeping static snapshot." -ForegroundColor Yellow
    }
} else {
    Write-Host "ServiceNow live pull disabled (no servicenow-secret.txt); using static snapshot."
}


# ============================================================
# .COM SPRINTS OVERVIEW -- data pull (sprints 12..19 committed tickets + velocity averages)
# ============================================================
# Sprint number -> board 520 sprint id.
# Every closed + active .COM sprint from Sprint 7 on (live). Future sprints show as plan placeholders.
$comSprintPairs = @($comBoardSprints | Where-Object { $_.N -ge 7 -and $_.State -ne "future" } | ForEach-Object { @{ Num=$_.N; Id=$_.Id } })
if ($comSprintPairs.Count -eq 0) { $comSprintPairs = @( @{Num=7;Id=33521}, @{Num=8;Id=35072}, @{Num=9;Id=36156}, @{Num=10;Id=36875}, @{Num=11;Id=38586}, @{Num=12;Id=40184}, @{Num=13;Id=41609}, @{Num=14;Id=42944}, @{Num=15;Id=44379}, @{Num=16;Id=46092}, @{Num=17;Id=47445}, @{Num=18;Id=48691}, @{Num=19;Id=47446}, @{Num=20;Id=48690} ) }
$SP_FIELD = "customfield_10042"   # Story Points (confirmed live field for board 520)

# Pull each sprint's committed issues.
$comSprintIssues = @{}   # sprintNum -> array of issue objects
foreach ($pair in $comSprintPairs) {
    $num = $pair.Num; $sid = $pair.Id
    $issues = @(); $st = 0
    do {
        try {
            $rr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/agile/1.0/sprint/$sid/issue?startAt=$st&maxResults=100&fields=summary,status,issuetype,assignee,priority,$SP_FIELD" -Method GET -Headers $headers
        } catch { break }
        $issues += @($rr.issues)
        $st += 100
        $tot = if ($rr.PSObject.Properties["total"]) { $rr.total } else { $st }
    } while ($st -lt $tot)
    $comSprintIssues["$num"] = $issues
}

# Build per-sprint committed-ticket tables (Sprint 12..19).
$comSprintColgroup = "<colgroup><col style='width:10%'><col style='width:44%'><col style='width:12%'><col style='width:16%'><col style='width:8%'><col style='width:10%'></colgroup>"
$comSprintHeader = "<tr><th>Jira</th><th>Summary</th><th>Type</th><th>Status</th><th>SP</th><th>Assignee</th></tr>"
$comSprintTables = @{}   # sprintNum -> {Html, Committed(count), SP(sum), Done(count), DoneSP}
foreach ($pair in $comSprintPairs) {
    $num = $pair.Num
    # Exclude Sub-tasks from the committed-ticket tables (parent stories/bugs/tasks only).
    # Exclude ALL sub-item types (Sub-task, Sub Test Execution, etc.) via the issuetype.subtask flag.
    $issues = @($comSprintIssues["$num"] | Where-Object { -not $_.fields.issuetype.subtask })
    $spSum = 0.0; $doneSp = 0.0; $doneCnt = 0
    $rows = (@($issues) | ForEach-Object {
        $sp = $_.fields.$SP_FIELD
        $spVal = if ($sp) { [double]$sp } else { 0 }
        $spSum += $spVal
        $stCat = $_.fields.status.statusCategory.name
        if ($stCat -eq "Done") { $doneSp += $spVal; $doneCnt++ }
        $scls = switch ($stCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
        $spCell = if ($sp) { "{0:0.#}" -f $spVal } else { "<span style='color:#bbb'>&mdash;</span>" }
        $asg = if ($_.fields.assignee) { $_.fields.assignee.displayName } else { "<span style='color:#999'>Unassigned</span>" }
        $link = "<a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a>"
        "<tr><td>$link</td><td>$($_.fields.summary)</td><td>$($_.fields.issuetype.name)</td><td class='$scls'>$($_.fields.status.name)</td><td style='text-align:center'>$spCell</td><td>$asg</td></tr>"
    }) -join ""
    $comSprintTables["$num"] = [PSCustomObject]@{
        Html = $rows
        Committed = @($issues).Count
        SP = $spSum
        Done = $doneCnt
        DoneSP = $doneSp
    }
}
Write-Host ".COM Sprints Overview: pulled -- committed counts: $(( $comSprintPairs | ForEach-Object { "$($_.Num)=$($comSprintTables[""$($_.Num)""].Committed)" }) -join ' ')"
# --- Build the Sprint sub-tab buttons + content panels (Sprint 12..26) for the overview tab ---
# ============================================================
# ============================================================
# .COM SQUAD MEMBERS + per-sprint SP-by-developer tables (from .squad-sp.json)
# Produced by build-squad-sp.ps1 (changelog attribution; first-dev-assignee; credit in closed sprint).
# ============================================================
$squadRosterHtml = ""
$squadSprintTables = @{}   # sprint number (string) -> dev-SP table HTML for that sprint
$SQUAD_FILE = Join-Path $PSScriptRoot '.squad-sp.json'
if (Test-Path $SQUAD_FILE) {
    $sq = Get-Content $SQUAD_FILE -Raw | ForEach-Object { $_ -replace "^\uFEFF","" } | ConvertFrom-Json
    $sqSprints = @($sq.sprints)                       # 7..18
    $nSprints = $sqSprints.Count
    function Get-DevSp($dev, $s) {
        $m = $sq.matrix.$dev
        if ($m -and $m.PSObject.Properties[[string]$s]) { return [double]$m.PSObject.Properties[[string]$s].Value }
        return 0
    }
    function Get-DevTotal($dev) {
        $t = 0.0; foreach ($s in $sqSprints) { $t += (Get-DevSp $dev $s) }; return $t
    }

    # Credited developers, in display order (used for both roster avg + per-sprint tables).
    $matrixDevs = @(
        @{Name="Naupada Kishan Patnaik"; Cat="Server"},
        @{Name="Vithal Mavuluri"; Cat="Server"},
        @{Name="Goutham Pogaku"; Cat="Server"},
        @{Name="Sampath Kumar Koninti"; Cat="Client"},
        @{Name="Simhadri Madhavi"; Cat="Mobile"},
        @{Name="Rajendra Prasad Kathera"; Cat="Tech Lead"}
    )

    # ---- Roster (grouped) with Avg SP/sprint ----
    $roster = @(
        @{ Group="Product Manager"; Members=@( @{Name="Lloyd Watts2"; Sub="Product Manager"; Dev=$null} ) },
        @{ Group="Tech Lead";       Members=@( @{Name="Rajendra Prasad Kathera"; Sub="Tech Lead"; Dev="Rajendra Prasad Kathera"} ) },
        @{ Group="Server";          Members=@(
            @{Name="Naupada Kishan Patnaik"; Sub="Server"; Dev="Naupada Kishan Patnaik"},
            @{Name="Vithal Mavuluri"; Sub="Server"; Dev="Vithal Mavuluri"}
        ) },
        @{ Group="Client";          Members=@( @{Name="Sampath Kumar Koninti"; Sub="Client"; Dev="Sampath Kumar Koninti"} ) },
        @{ Group="Mobile";          Members=@( @{Name="Simhadri Madhavi"; Sub="iOS + Android"; Dev="Simhadri Madhavi"} ) },
        @{ Group="QA";              Members=@(
            @{Name="Gayathri Devi Nuggu"; Sub="QA"; Dev=$null},
            @{Name="Bharani Kumar Adusumilli"; Sub="QA"; Dev=$null},
            @{Name="Pandhiri Bharath"; Sub="QA"; Dev=$null},
            @{Name="Saikrishna Muthoju"; Sub="QA"; Dev=$null}
        ) }
    )
    $rosterRows = ""
    foreach ($grp in $roster) {
        $rosterRows += "<tr class='sqgrp'><td colspan='3'>$($grp.Group)</td></tr>"
        foreach ($mem in $grp.Members) {
            $avgCell = "<span style='color:#4a5568'>&mdash;</span>"
            if ($mem.Dev) {
                $tot = Get-DevTotal $mem.Dev
                $avg = if ($nSprints -gt 0) { [math]::Round($tot / $nSprints, 1) } else { 0 }
                $avgCell = "<b style='color:#7b5cff'>$("{0:0.0}" -f $avg)</b> <span style='color:#8a93a6;font-size:11px'>SP/sprint</span>"
            }
            $rosterRows += "<tr><td style='font-weight:600'>$($mem.Name)</td><td style='color:#8a93a6'>$($mem.Sub)</td><td style='text-align:right'>$avgCell</td></tr>"
        }
    }
    $squadRosterHtml = @"
<sec><h2>&#x1F465; .COM Squad Members</h2>
<div class="sb" style="font-size:12px">Current .COM Poker squad. <b>Avg SP/sprint</b> is credited developer story points delivered across Sprints $($sqSprints[0])&ndash;$($sqSprints[-1]) ($nSprints sprints), divided by $nSprints. Mahesh Eerla and Goutham Pogaku have moved to iPoker; their open incidents are in section 3 of the .COM Full INC Backlog. Story points are credited to the <b>first developer assigned</b> to a ticket (QA/testing reassignments are ignored), and counted in the sprint the ticket was <b>closed</b>. Data as of <b>$reportTimestamp</b>.</div>
<table style="margin-top:12px">
<colgroup><col style="width:40%"><col style="width:34%"><col style="width:26%"></colgroup>
<thead><tr><th>Member</th><th>Discipline</th><th style="text-align:right">Avg SP / Sprint</th></tr></thead>
<tbody>$rosterRows</tbody>
</table>
</sec>
"@

    # ---- Per-sprint SP-by-developer tables ----
    foreach ($s in $sqSprints) {
        $rows = ""
        $sprintTotal = 0.0
        # sort devs by SP delivered this sprint, descending
        $ranked = $matrixDevs | Sort-Object @{Expression={ Get-DevSp $_.Name $s }; Descending=$true}
        foreach ($d in $ranked) {
            $v = Get-DevSp $d.Name $s
            $sprintTotal += $v
            $spCell = if ($v -eq 0) { "<span style='color:#4a5568'>&middot;</span>" } elseif ($v % 1 -eq 0) { "{0:0}" -f $v } else { "{0:0.#}" -f $v }
            $rows += "<tr><td style='font-weight:600'>$($d.Name)</td><td style='color:#8a93a6'>$($d.Cat)</td><td style='text-align:center;font-weight:700'>$spCell</td></tr>"
        }
        $rows += "<tr class='sqtot'><td>All developers</td><td></td><td style='text-align:center;font-weight:700'>$("{0:0.#}" -f $sprintTotal)</td></tr>"
        $squadSprintTables["$s"] = @"
<table style="margin-top:6px">
<colgroup><col style="width:52%"><col style="width:30%"><col style="width:18%"></colgroup>
<thead><tr><th style="text-align:left">Developer</th><th style="text-align:left">Discipline</th><th style="text-align:center">SP Delivered</th></tr></thead>
<tbody>$rows</tbody>
</table>
"@
    }

    # ---- Full matrix (devs x all sprints) — shown underneath the sprint panels ----
    $mHead = "<tr><th style='text-align:left'>Developer</th><th style='text-align:left'>Discipline</th>"
    foreach ($s in $sqSprints) { $mHead += "<th>S$s</th>" }
    $mHead += "<th>Total</th><th>Avg</th></tr>"
    $mRows = ""
    $colTotals = @{}; foreach ($s in $sqSprints) { $colTotals["$s"] = 0.0 }
    $grandTotal = 0.0
    foreach ($d in $matrixDevs) {
        $row = "<tr><td style='text-align:left;font-weight:600'>$($d.Name)</td><td style='text-align:left;color:#8a93a6'>$($d.Cat)</td>"
        $tot = 0.0
        foreach ($s in $sqSprints) {
            $v = Get-DevSp $d.Name $s
            $tot += $v; $colTotals["$s"] += $v
            $cell = if ($v -eq 0) { "<span style='color:#4a5568'>&middot;</span>" } elseif ($v % 1 -eq 0) { "{0:0}" -f $v } else { "{0:0.#}" -f $v }
            $row += "<td>$cell</td>"
        }
        $grandTotal += $tot
        $avg = if ($nSprints -gt 0) { [math]::Round($tot / $nSprints, 1) } else { 0 }
        $row += "<td style='font-weight:700'>$("{0:0.#}" -f $tot)</td><td style='font-weight:700;color:#7b5cff'>$("{0:0.0}" -f $avg)</td></tr>"
        $mRows += $row
    }
    $totRow = "<tr class='sqtot'><td style='text-align:left'>All developers</td><td></td>"
    foreach ($s in $sqSprints) {
        $cv = $colTotals["$s"]
        $cell = if ($cv -eq 0) { "<span style='color:#4a5568'>&middot;</span>" } elseif ($cv % 1 -eq 0) { "{0:0}" -f $cv } else { "{0:0.#}" -f $cv }
        $totRow += "<td>$cell</td>"
    }
    $totAvg = if ($nSprints -gt 0) { [math]::Round($grandTotal / $nSprints, 1) } else { 0 }
    $totRow += "<td style='font-weight:700'>$("{0:0.#}" -f $grandTotal)</td><td style='font-weight:700'>$("{0:0.0}" -f $totAvg)</td></tr>"
    $mRows += $totRow
    $squadMatrixHtml = @"
<div class="ch ch-com" style="margin-top:18px">&#x1F464; SP Delivered per Developer &mdash; Sprint by Sprint ($($sqSprints[0])&ndash;$($sqSprints[-1]))</div>
<div class="sb" style="font-size:11px;margin-bottom:8px">Credited developer SP, counted in the sprint each ticket was closed. First-developer-assigned rule (original assignee credited even if later reassigned to QA); QA/testing-only tickets excluded. &middot; = no SP that sprint.</div>
<div class="tblscroll"><table class="sqmatrix">
<thead>$mHead</thead>
<tbody>$mRows</tbody>
</table></div>
"@
}
# 12..19 populated from live pull; 20..26 are empty Q4 placeholders.
$q2Btns = ""; $q3Btns = ""; $q4Btns = ""
$ovSprintPanels = ""
$ovFirst = $true
foreach ($n in 7..([math]::Max(26, $maxKnownSprintN))) {
    $active = if ($n -eq $currentSprintN) { " active" } else { "" }
    $t = if ($comSprintTables.ContainsKey("$n")) { $comSprintTables["$n"] } else { $null }
    if ($t) {
        $lbl = "Sprint $n ($($t.Committed))"
        $ticketView = "<div class='ch ch-com'>&#x1F4C5; .COM Sprint $n &mdash; Committed Tickets ($($t.Committed))" +
               " &nbsp;|&nbsp; SP: $("{0:0.#}" -f $t.SP) &nbsp;|&nbsp; Done: $($t.Done) ($("{0:0.#}" -f $t.DoneSP) SP)</div>" +
               "<div class='tblscroll'><table>$comSprintColgroup$comSprintHeader$($t.Html)</table></div>"
        $spView = if ($squadSprintTables.ContainsKey("$n")) {
            "<div class='ch ch-com'>&#x1F464; .COM Sprint $n &mdash; SP Delivered by Developer</div>" +
            "<div class='sb' style='font-size:11px;margin-bottom:6px'>Credited developer SP for tickets <b>closed in Sprint $n</b>. First-developer-assigned rule; QA/testing reassignments excluded.</div>" +
            $squadSprintTables["$n"]
        } else { "<div class='sb' style='font-size:12px;margin:8px 0'>No developer SP data for this sprint.</div>" }
        $sub = "<div class='spvtoggle'>" +
               "<button class='spvbtn active' id='spvbtn-tickets-s$n' onclick=""showSpv('tickets','s$n')"">&#x1F4CB; JIRA Ticket List</button>" +
               "<button class='spvbtn' id='spvbtn-sp-s$n' onclick=""showSpv('sp','s$n')"">&#x1F464; SP Delivered by Developer</button>" +
               "</div>" +
               "<div class='spvview active' id='spvview-tickets-s$n'>$ticketView</div>" +
               "<div class='spvview' id='spvview-sp-s$n'>$spView</div>"
    } else {
        $lbl = "Sprint $n"
        $sub = "<div class='ch ch-com'>&#x1F4C5; .COM Sprint $n &mdash; Q4 Plan</div>" +
               "<div class='sb' style='font-size:12px;margin:8px 0'>No tickets committed yet. Placeholder tickets for Q4 planning will appear here once added.</div>"
    }
    $btn = "<button class='subtab$active' data-group='ovsprints' data-sub='s$n' onclick=""switchSub('ovsprints','s$n')"">$lbl</button>"
    if ($n -ge 7 -and $n -le 12) { $q2Btns += $btn }
    elseif ($n -ge 13 -and $n -le 19) { $q3Btns += $btn }
    else { $q4Btns += $btn }
    $ovSprintPanels += "<div id='sub-ovsprints-s$n' class='subtab-content$active' data-group='ovsprints'>$sub</div>"
    $ovFirst = $false
}
# Stack quarters on their own lines: Q2 row, Q3 row, Q4 row.
$ovSprintBtns = "<div class='qrow'><span class='qlabel'>Q2</span>$q2Btns</div>" +
                "<div class='qrow'><span class='qlabel'>Q3</span>$q3Btns</div>" +
                "<div class='qrow'><span class='qlabel qlabel-q4'>Q4</span>$q4Btns</div>"

# --- Open Risks: ALL POK risks that are not Done (user will filter later). ---
$riskRows = ""; $riskOpenCount = 0
try {
    $rbody = @{ jql = 'project = POK AND issuetype = Risk AND statusCategory != Done AND ("Assigned Team" = "POK>.com Poker" OR reporter in ("Gayathri Devi Nuggu","Pandhiri Bharath","Vithal Mavuluri","Naupada Kishan Patnaik","Bharani Kumar Adusumilli","Saikrishna Muthoju","Goutham Pogaku","Rajendra Prasad Kathera","Sampath Kumar Koninti","Simhadri Madhavi","Mahesh Eerla","Lloyd Watts2")) ORDER BY priority DESC, created DESC'; maxResults = 100; fields = @("summary","status","priority","assignee","created") } | ConvertTo-Json -Compress
    $rr2 = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/api/3/search/jql" -Headers @{ Authorization = $headers.Authorization; Accept = "application/json"; "Content-Type"="application/json" } -Method POST -Body $rbody
    $riskOpenCount = @($rr2.issues).Count
    $riskRows = (@($rr2.issues) | ForEach-Object {
        $link = "<a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a>"
        $st = $_.fields.status.name; $stCat = $_.fields.status.statusCategory.name
        $scls = switch ($stCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
        $pri = if ($_.fields.priority) { $_.fields.priority.name } else { "&mdash;" }
        $asg = if ($_.fields.assignee) { $_.fields.assignee.displayName } else { "<span style='color:#999'>Unassigned</span>" }
        $cr = if ($_.fields.created) { try { ([datetime]$_.fields.created).ToString("dd MMM yyyy") } catch { "-" } } else { "-" }
        "<tr><td>$link</td><td>$($_.fields.summary)</td><td>$pri</td><td class='$scls'>$st</td><td>$asg</td><td>$cr</td></tr>"
    }) -join ""
} catch { Write-Host "  [overview] open risks pull failed: $($_.Exception.Message)" }
if (-not $riskRows) { $riskRows = "<tr><td colspan='6' style='text-align:center;color:#999'>No open POK risks found.</td></tr>" }
Write-Host ".COM Sprints Overview: open POK risks = $riskOpenCount"
# --- Staging .COM Issues list (Bugs + Risks only) for the accordion, ported from the daily report. ---
$stagingListRows = ""; $stagingListCount = 0; $slBug = 0; $slRisk = 0
try {
    $slAll = @(); $slTok = $null
    do {
        $slb = @{ jql = 'project = POK AND issuetype in (Bug, Risk) AND created >= "2026-01-01" AND (summary ~ "staging" OR summary ~ "E7") AND ("Assigned Team" = "POK>.com Poker" OR reporter in ("Gayathri Devi Nuggu","Pandhiri Bharath","Vithal Mavuluri","Naupada Kishan Patnaik","Bharani Kumar Adusumilli","Saikrishna Muthoju","Goutham Pogaku","Rajendra Prasad Kathera","Sampath Kumar Koninti","Simhadri Madhavi","Mahesh Eerla","Lloyd Watts2")) ORDER BY issuetype ASC, created DESC'; maxResults = 100; fields = @("summary","status","issuetype","assignee","reporter","created") }
        if ($slTok) { $slb.nextPageToken = $slTok }
        $slr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/api/3/search/jql" -Headers @{ Authorization = $headers.Authorization; Accept = "application/json"; "Content-Type"="application/json" } -Method POST -Body ($slb | ConvertTo-Json -Compress)
        $slAll += @($slr.issues); $slTok = $slr.nextPageToken
    } while ($slTok)
    # Dedupe POK-39098 (duplicate of POK-39097)
    $slAll = @($slAll | Where-Object { $_.key -ne "POK-39098" })
    $stagingListCount = $slAll.Count
    $slTypeOrder = @{ "Risk"=0; "Bug"=1 }
    $slSorted = $slAll | Sort-Object @{Expression={ if ($slTypeOrder.ContainsKey($_.fields.issuetype.name)) { $slTypeOrder[$_.fields.issuetype.name] } else { 9 } }}, @{Expression={ $_.fields.created }; Descending=$true}
    $stagingListRows = ($slSorted | ForEach-Object {
        $tn = $_.fields.issuetype.name
        if ($tn -eq "Bug") { $slBug++ } elseif ($tn -eq "Risk") { $slRisk++ }
        $link = "<a href='$JIRA_BASE_URL/browse/$($_.key)' target='_blank'>$($_.key)</a>"
        $stCat = $_.fields.status.statusCategory.name
        $scls = switch ($stCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
        $tcls = switch ($tn) { "Risk" {"background:#e02424"} "Bug" {"background:#e67e22"} default {"background:#777"} }
        $typeCell = "<span style='color:#fff;padding:2px 8px;border-radius:10px;font-size:9px;font-weight:700;$tcls'>$tn</span>"
        $cr = if ($_.fields.created) { try { ([datetime]$_.fields.created).ToString("dd MMM yyyy") } catch { "-" } } else { "-" }
        $rep = if ($_.fields.reporter) { $_.fields.reporter.displayName } else { "-" }
        $asg = if ($_.fields.assignee) { $_.fields.assignee.displayName } else { "<span style='color:#dc3545;font-weight:700'>Unassigned</span>" }
        $rowStyle = if ($tn -eq "Risk") { " style='background:rgba(224,36,36,.12)'" } else { "" }
        "<tr$rowStyle><td>$link</td><td>$typeCell</td><td>$($_.fields.summary)</td><td class='$scls'>$($_.fields.status.name)</td><td>$cr</td><td>$rep</td><td>$asg</td></tr>"
    }) -join ""
} catch { Write-Host "  [overview] staging list pull failed: $($_.Exception.Message)" }
if (-not $stagingListRows) { $stagingListRows = "<tr><td colspan='7' style='text-align:center;color:#999'>No .COM staging/E7 tickets found.</td></tr>" }
Write-Host ".COM Sprints Overview: staging list = $stagingListCount (Risk=$slRisk, Bug=$slBug)"
# --- Avg P3 raised per sprint: count of INCs ever marked P3 (from $everP3) / completed sprints. ---
# everP3Count = curated count of INCs ever escalated to/marked P3, divided by completed 2026 sprints.
# Completed 2026 sprints = last CLOSED .COM sprint number (live), so every average rolls forward on its own.
$sprintsCompleted2026 = $lastClosedN
# ============================================================
# P3 LEDGER - every .COM P3 raised, with the sprint it was RAISED in (ServiceNow opened date, else the
# first Jira ticket). Hand-verified entries + any NEW P3 INC found live ("P3" in a .COM ticket title).
# Avg P3 Raised = P3s raised in COMPLETED sprints from Sprint 7 / completed sprints since Sprint 7.
# P3s raised in the running sprint are listed in the drop-down but only counted once that sprint closes.
# Priority comes from ServiceNow only (never from Jira priority).
# ============================================================
$p3Ledger = @(
    @{ INC="INC2363803"; S=0;  Raised="17 Mar 2026"; Note="before Sprint 7; SN now P4"; Desc="iPoker/Portal: Multiple Player Hand Replayer Issue (Optibet.ee)" }
    @{ INC="INC2379299"; S=7;  Raised="09 Apr 2026"; Note="later P3 &rarr; P5";      Desc="Multiple Player Client Issue: technical issue in cash poker table" }
    @{ INC="INC2410678"; S=10; Raised="22 May 2026"; Note="";                         Desc="Stuck FF Tables: stuck Fast Forward tables" }
    @{ INC="INC2414175"; S=11; Raised="28 May 2026"; Note="SN now P4";                Desc="Client Rakeback Issue: rakeback system not working" }
    @{ INC="INC2414456"; S=11; Raised="28 May 2026"; Note="";                         Desc="Multiple Player Login Issue: players cannot log in" }
    @{ INC="INC2414593"; S=11; Raised="28 May 2026"; Note="SN now P4";                Desc="Customer br_Foxtrot_158655 unable to log in" }
    @{ INC="INC2417897"; S=11; Raised="02 Jun 2026"; Note="P3 per Slack; SN now P4";  Desc="Crystalbet Login Issue: Crystalbet Poker app not loading" }
    @{ INC="INC2428922"; S=12; Raised="18 Jun 2026"; Note="";                         Desc="Multiple players can't log in to the poker app (Optibet.lv)" }
    @{ INC="INC2448039"; S=14; Raised="15 Jul 2026"; Note="SN now P4";                Desc="Count mismatch issues for Germany" }
    @{ INC="INC2460480"; S=15; Raised="04 Aug 2026"; Note="re-raised as POK-46257 in Sprint 22"; Desc="Poker hand histories are missing" }
    @{ INC="INC2465646"; S=16; Raised="10 Aug 2026"; Note="";                         Desc="Partypoker.com users unable to view tournaments" }
    @{ INC="INC2470013"; S=16; Raised="17 Aug 2026"; Note="";                         Desc="Not able to use P$ for registration" }
    @{ INC="INC2470167"; S=16; Raised="17 Aug 2026"; Note="";                         Desc="Poker Notes disappearing on Optibet" }
    @{ INC="INC2476932"; S=17; Raised="26 Aug 2026"; Note="P1 &rarr; P3";             Desc="Issue with our Poker Client" }
    @{ INC="INC2487504"; S=18; Raised="10 Sep 2026"; Note="";                         Desc="Danske Spil Safe Poker - PokerCashGame EOD" }
    @{ INC="INC2493942"; S=19; Raised="18 Sep 2026"; Note="";                         Desc="Poker ACQ landing pages experiencing technical errors" }
    @{ INC="INC2502154"; S=20; Raised="30 Sep 2026"; Note="";                         Desc="ADM notification: gaming sessions open beyond the permitted limits" }
)
# P3s in ServiceNow on .COM labels that are NOT in the average yet (awaiting confirmation that they are .COM P3s).
$p3NotCounted = @(
    @{ INC="INC2500145"; S=19; Raised="27 Sep 2026"; Note="Closed";                   Desc="PartyPoker.de - Kafka alert PokerLugasKafkaConsumer" }
    @{ INC="INC2501650"; S=19; Raised="29 Sep 2026"; Note="New, unassigned";          Desc="PartyPoker site crash and service disruption" }
    @{ INC="INC2505773"; S=20; Raised="01 Oct 2026"; Note="New, unassigned";          Desc="partypoker.com Brazil users unable to log in and download the app" }
    @{ INC="INC2505846"; S=20; Raised="02 Oct 2026"; Note="Closed";                   Desc="SPINS Leaderboard not working correctly (PartyPoker.com)" }
    @{ INC="INC2514593"; S=20; Raised="13 Oct 2026"; Note="In progress; worked via POK-46256"; Desc="Google reCAPTCHA on iOS &amp; Android Poker native clients" }
)
$ledgerIncs = @{}; foreach ($l in $p3Ledger) { $ledgerIncs[$l.INC] = $true }; foreach ($l in $p3NotCounted) { $ledgerIncs[$l.INC] = $true }
function Get-SprintNForDate($d) {
    try { $dt = [datetime]$d } catch { return 0 }
    foreach ($cs in $comBoardSprints) {
        if (-not $cs.Start) { continue }
        $cEnd = if ($cs.End) { ([datetime]$cs.End).AddHours(12) } else { [datetime]"2099-01-01" }
        if ($dt -ge [datetime]$cs.Start -and $dt -lt $cEnd) { return $cs.N }
    }
    return 0
}
# NEW P3s found live: "P3" in a .COM ticket title (team or .COM sprint), created on/after 14 Oct, de-duplicated by INC.
$everP3New = @()
try {
    $np3 = Invoke-JiraSearch ('project = POK AND summary ~ "P3" AND created >= "2026-10-14" AND ("Assigned Team" = "POK>.com Poker"' + $(if ($comSprintIdList) { " OR sprint in ($comSprintIdList)" } else { "" }) + ')') @("summary","created")
    $seenNp3 = @{}
    foreach ($it in @($np3)) {
        if ($it.fields.summary -notmatch '\bP3\b') { continue }
        $mm = [regex]::Match($it.fields.summary, "INC\d+"); if (-not $mm.Success) { continue }
        if ($ledgerIncs.ContainsKey($mm.Value) -or $seenNp3.ContainsKey($mm.Value)) { continue }
        $seenNp3[$mm.Value] = $true; $everP3New += $mm.Value
        $p3Ledger += @{ INC=$mm.Value; S=(Get-SprintNForDate $it.fields.created); Raised=([datetime]$it.fields.created).ToString("dd MMM yyyy"); Note="found live ($($it.key))"; Desc=($it.fields.summary -replace '^\s*INC\d+\s*-\s*P3\s*-\s*', '') }
    }
} catch { Write-Host "  [overview] new-P3 pull failed: $($_.Exception.Message)" }
$everP3Count = @($p3Ledger).Count
$p3Since7    = @($p3Ledger | Where-Object { $_.S -ge 7 -and $_.S -le $lastClosedN })
$p3Sprints7  = [math]::Max(1, $lastClosedN - 6)
$avgP3PerSprint = [math]::Round($p3Since7.Count / $p3Sprints7, 1)
Write-Host ".COM Sprints Overview: Avg P3 = $($p3Since7.Count) P3s in Sprints 7-$lastClosedN / $p3Sprints7 sprints = $avgP3PerSprint (ledger $everP3Count; new live: $($everP3New -join ', '))"
# Drop-down table: one row per sprint, newest first.
function P3Cell($items) {
    if (-not @($items).Count) { return "<span style='color:#4a5568'>&mdash;</span>" }
    return (@($items) | ForEach-Object {
        $n = if ($_.Note) { " <span style='color:#8a93a6;font-size:10px'>($($_.Note))</span>" } else { "" }
        "<div style='margin:2px 0'>$(Get-IncCell $_.INC) &middot; $($_.Desc) <span style='color:#8a93a6;font-size:10px'>&middot; $($_.Raised)</span>$n</div>"
    }) -join ""
}
$p3AvgRows = ""
for ($n = $currentSprintN; $n -ge 7; $n--) {
    $items = @($p3Ledger | Where-Object { $_.S -eq $n })
    $running = ($n -gt $lastClosedN)
    $lbl = if ($running) { "Sprint $n <span style='color:#e0873a;font-size:10px'>(running &mdash; counted when it closes)</span>" } else { "Sprint $n" }
    $cnt = if ($running) { "<span style='color:#e0873a'>$($items.Count)</span>" } else { "<b>$($items.Count)</b>" }
    $p3AvgRows += "<tr><td style='white-space:nowrap'>$lbl</td><td>$(P3Cell $items)</td><td style='text-align:center'>$cnt</td></tr>"
}
$pre7 = @($p3Ledger | Where-Object { $_.S -lt 7 })
$p3AvgRows += "<tr><td style='white-space:nowrap'>Before Sprint 7 <span style='color:#8a93a6;font-size:10px'>(not in average)</span></td><td>$(P3Cell $pre7)</td><td style='text-align:center;color:#8a93a6'>$($pre7.Count)</td></tr>"
$p3AvgRows += "<tr class='sqtot'><td>Sprints 7&ndash;$lastClosedN</td><td>$($p3Since7.Count) P3s &divide; $p3Sprints7 completed sprints</td><td style='text-align:center'>$avgP3PerSprint / sprint</td></tr>"
$p3NcRows = (@($p3NotCounted) | Sort-Object { -$_.S } | ForEach-Object { "<tr><td>Sprint $($_.S)</td><td>$(Get-IncCell $_.INC) &middot; $($_.Desc) <span style='color:#8a93a6;font-size:10px'>&middot; $($_.Raised) ($($_.Note))</span></td><td style='text-align:center'>P3</td></tr>" }) -join ""

# --- Staging-environment login issues (MANUAL LIST for now; auto staging/E7 search to come later). ---
# Each entry: Label shown + optional Jira key. All are login issues.
$stagingLoginIssues = @(
    @{ Name="Optibet staging login issue (.lv)"; Key="" }
    @{ Name="Optibet staging login issue (.ee)"; Key="" }
    @{ Name="Optibet staging login issue (.lt)"; Key="" }
    @{ Name="LCG staging logins are down"; Key="POK-45288" }
)
# Staging figures: derive from the LIVE staging list counts above so the table and the
# averages can never disagree. Fall back to last-known values if the live pull failed.
$stagingBugsTotal   = if ($slBug  -gt 0) { $slBug }  else { 48 }   # live .COM staging/E7 bugs
$stagingRisksTotal  = if ($slRisk -gt 0) { $slRisk } else { 5 }    # live .COM staging/E7 risks
# Staging login issues = hand-counted baseline of 19 (14 bugs + 5 risks, to 28 Sep 2026) + login-related
# staging/E7 tickets raised since, found live in the staging list ("login" / "sign in" in the title).
$stagingLoginBaseline = 19
$stagingLoginNew = @($slAll | Where-Object { $_.fields.created -and ([datetime]$_.fields.created -gt [datetime]"2026-09-28") -and $_.fields.summary -match '(?i)log\s?-?in|sign\s?-?in' }).Count
$stagingLoginTotal = $stagingLoginBaseline + $stagingLoginNew
$avgStagingIssues   = [math]::Round($stagingBugsTotal  / $sprintsCompleted2026, 1)   # bugs / completed sprints
$avgStagingRisks    = [math]::Round($stagingRisksTotal / $sprintsCompleted2026, 1)   # risks / completed sprints
$avgStagingPerSprint = [math]::Round($stagingLoginTotal / $sprintsCompleted2026, 1)  # login issues / completed sprints
$stagingRows = (@($stagingLoginIssues) | ForEach-Object {
    $link = if ($_.Key) { "<a href='$JIRA_BASE_URL/browse/$($_.Key)' target='_blank'>$($_.Key)</a>" } else { "<span style='color:#999'>&mdash;</span>" }
    "<tr><td>$($_.Name)</td><td>Login</td><td>$link</td></tr>"
}) -join ""
# --- Current Active Sprint (19) incidents: FIXED curated list with POK ticket(s) + live Jira status. ---
# Each: INC, Desc, Pri (as directed), primary POK key, optional 2nd key. Jira status pulled live below.
$sprint19Incs = @()
try {
    $cs = 0
    do {
        $csr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/agile/1.0/sprint/$($currentComSprint.Id)/issue?startAt=$cs&maxResults=100&fields=summary,issuetype,priority,status" -Method GET -Headers $headers
        foreach ($bi in @($csr.issues)) {
            $isInc = ($bi.fields.issuetype.name -eq "Incident") -or ($bi.fields.summary -match "INC\d+")
            # Incidents plus any ticket with P1/P2/P3 in the title (e.g. P3 work tickets with no INC number). All statuses.
            if (-not $isInc -and $bi.fields.summary -notmatch '\bP[123]\b') { continue }
            $m = [regex]::Match($bi.fields.summary, "(INC\d+)")
            $incNum = if ($m.Success) { $m.Value } else { "-" }
            # Strip a leading "INCxxxx - " / "INCxxxx: " prefix from the description if present.
            $desc = ($bi.fields.summary -replace "^\s*INC\d+\s*[-:]\s*", "").Trim()
            # P-level: ServiceNow only. If a known SN P-level exists use it, else dash. NEVER derive from Jira priority.
            $pri = Get-PriorityForInc $incNum $bi.fields.summary   # ServiceNow, else explicit P in title, else -
            $sprint19Incs += @{ INC=$incNum; Desc=$desc; Pri=$pri; Keys=@($bi.key); Cat=$bi.fields.status.statusCategory.name }
        }
        $cs += 100
    } while ($cs -lt $csr.total)
} catch { Write-Host "  [overview] Sprint $currentSprintN incident pull failed: $($_.Exception.Message)" }
# Pull live Jira status for every referenced key.
$jiraStatusByKey = @{}
$allKeys = @($sprint19Incs | ForEach-Object { $_.Keys } | Select-Object -Unique)
try {
    if (-not $allKeys.Count) { throw "skip" }
    $jql = "key in (" + ($allKeys -join ",") + ")"
    $sbody = @{ jql = $jql; maxResults = 50; fields = @("status","assignee") } | ConvertTo-Json -Compress
    $sr = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/api/3/search/jql" -Headers @{ Authorization = $headers.Authorization; Accept = "application/json"; "Content-Type"="application/json" } -Method POST -Body $sbody
    foreach ($it in @($sr.issues)) { $jiraStatusByKey[$it.key] = @{ Name=$it.fields.status.name; Cat=$it.fields.status.statusCategory.name; Asg=$(if($it.fields.assignee){$it.fields.assignee.displayName}else{"-"}) } }
} catch { if ($_.Exception.Message -ne "skip") { Write-Host "  [overview] sprint19 jira status pull failed: $($_.Exception.Message)" } }

# Open / in-progress first, then done; within each, by P-level.
$sprint19Incs = @($sprint19Incs | Sort-Object @{Expression={ if ($_.Cat -eq "Done") { 1 } else { 0 } }}, @{Expression={ if ($_.Pri -match '(\d)') { [int]$matches[1] } else { 9 } }})
$sprint19Rows = (@($sprint19Incs) | ForEach-Object {
    $incCell = if ($_.INC -and $_.INC -ne "-") { Get-IncCell $_.INC } else { $_.INC }
    # Jira links (all keys)
    $jiraLinks = (@($_.Keys) | ForEach-Object { "<a href='$JIRA_BASE_URL/browse/$_' target='_blank'>$_</a>" }) -join " "
    # Jira status = status of the PRIMARY (first) key
    $primary = $_.Keys[0]
    $js = if ($jiraStatusByKey.ContainsKey($primary)) { $jiraStatusByKey[$primary] } else { $null }
    $jsName = if ($js) { $js.Name } else { "-" }
    $jsCat  = if ($js) { $js.Cat } else { "" }
    $jsAsg  = if ($js) { $js.Asg } else { "-" }
    $jscls = switch ($jsCat) { "Done" {"status-fix"} "In Progress" {"status-new"} default {"status-hold"} }
    "<tr><td>$incCell</td><td>$($_.Desc)</td><td>$($_.Pri)</td><td class='$jscls'>$jsName</td><td>$jsAsg</td><td>$jiraLinks</td></tr>"
}) -join ""
$sprint19Count = @($sprint19Incs).Count
Write-Host ".COM Sprints Overview: Sprint $currentSprintN incidents = $sprint19Count"
Write-Host ".COM Sprints Overview: everP3=$everP3Count (avg $avgP3PerSprint/sprint), staging login issues=$stagingCount (avg $avgStagingPerSprint/sprint)"

# ============================================================
# GENERATE HTML
# ============================================================
$html = @"
<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><title>Poker .COM Overview - $(Get-Date -Format 'dd MMM yyyy')</title>
<style>
*{margin:0;padding:0;box-sizing:border-box}body{font-family:'Segoe UI',sans-serif;background:#f5f5f5;color:#333}
.hdr{background:linear-gradient(135deg,#1a1a5e,#2d2d8a);color:#fff;padding:30px;text-align:center}
.hdr h1{font-size:24px}.hdr p{font-size:13px;opacity:.8}.hdr .dt{font-size:11px;opacity:.6;margin-top:4px}
.wrap{max-width:1800px;margin:0 auto;padding:20px}
.mbar{display:flex;justify-content:center;gap:15px;margin:20px 0;flex-wrap:wrap}
.mb{background:#fff;border-radius:8px;padding:12px 20px;text-align:center;box-shadow:0 2px 4px rgba(0,0,0,.1);min-width:110px}
.mb .v{font-size:26px;font-weight:700;color:#1a1a5e}.mb .l{font-size:10px;color:#666;margin-top:3px}
sec{display:block;background:#fff;border-radius:8px;padding:18px;margin:18px 0;box-shadow:0 2px 4px rgba(0,0,0,.1);overflow-x:auto}
sec h2{color:#1a1a5e;font-size:16px;margin-bottom:12px;padding-bottom:6px;border-bottom:2px solid #1a1a5e}
table{width:100%;border-collapse:collapse;font-size:11px;table-layout:fixed}.tblscroll{overflow-x:auto;width:100%}.tblscroll table{min-width:1650px}.tblscroll2{overflow-x:auto;width:100%}.tblscroll2 table{min-width:1100px}
th{background:#1a1a5e;color:#fff;padding:7px 6px;text-align:left;white-space:nowrap;font-size:10px}
td{padding:5px 6px;border-bottom:1px solid #eee;font-size:11px;overflow:hidden;text-overflow:ellipsis;vertical-align:top;word-wrap:break-word}tr:hover{background:#f8f8ff}
.badge{padding:2px 6px;border-radius:10px;font-size:9px;font-weight:700;color:#fff;white-space:nowrap}
.badge-low{background:#28a745}.badge-medium{background:#fd7e14}.badge-high{background:#dc3545}.badge-vhigh{background:#7b1fa2}
.status-new{color:#007bff}.status-hold{color:#6c757d}.status-fix{color:#28a745}.status-cancel{color:#adb5bd;font-style:italic}.status-conflict{color:#d9534f;font-weight:700}.status-closedcancel{color:#d9534f;font-weight:600}
.ch{color:#fff;padding:9px 14px;border-radius:4px;margin:14px 0 8px;font-size:13px;font-weight:700}
.ch-us{background:#c0392b}.ch-ip{background:#8e44ad}.ch-com{background:#2c3e50}.ch-un{background:#e67e22}.ch-ot{background:#16a085}.ch-os{background:#2980b9}.ch-sn{background:#d35400}
.sb{background:#f0f4ff;border-left:4px solid #1a1a5e;padding:12px;margin:8px 0;line-height:1.6;font-size:12px}
a{color:#007bff;text-decoration:none}a:hover{text-decoration:underline}
.rl{display:flex;gap:12px;margin:8px 0;font-size:11px;align-items:center;flex-wrap:wrap}
.placeholder{background:#fff3cd;border:2px dashed #ffc107;border-radius:8px;padding:16px;margin:10px 0;font-size:12px;color:#856404;text-align:center}
.tabs{display:flex;flex-wrap:wrap;gap:0;margin:0 0 0;background:#1a1a5e;border-radius:8px 8px 0 0}
.tab{padding:12px 18px;cursor:pointer;color:#fff;opacity:.6;font-size:13px;font-weight:600;border:none;background:none;transition:all .2s;white-space:nowrap}
.tab:hover{opacity:.9}
.tab.active{opacity:1;background:rgba(255,255,255,.15);border-bottom:3px solid #fff}
tr.sqgrp td{background:#20264a;color:#9db2ff;font-weight:700;font-size:11px;letter-spacing:.04em;text-transform:uppercase;padding:6px 10px}table.sqmatrix th,table.sqmatrix td{text-align:center;padding:6px 8px;font-size:12px}table.sqmatrix tbody tr:hover{background:#1a1f3d}tr.sqtot td{border-top:2px solid #3a4373;font-weight:700;background:#20264a}.tab-content{display:none}.subtab{padding:8px 18px;cursor:pointer;font-size:12px;font-weight:600;border:none;background:#e9ecef;color:#495057;border-radius:6px 6px 0 0;margin-right:4px}.subtab.active{background:#2c3e7a;color:#fff}.subtab-content{display:none}.subtab-content.active{display:block}
.tab-content.active{display:block}
/* ===== DARK THEME + INTERACTIVE OVERRIDES (Poker .COM Overview) ===== */
body{background:#0e1016 !important;color:#d7dce5 !important}
.wrap{max-width:1500px}
.hdr{background:linear-gradient(135deg,#141a2e,#0b1020) !important;border-bottom:1px solid #2a3350}
.hdr h1{background:linear-gradient(90deg,#7aa2ff,#a78bfa);-webkit-background-clip:text;background-clip:text;-webkit-text-fill-color:transparent}
sec{background:#161a26 !important;box-shadow:0 4px 18px rgba(0,0,0,.45) !important;border:1px solid #232a3d}
sec h2{color:#eef2ff !important;border-bottom:2px solid #34405f !important}
td{border-bottom:1px solid #232a3d !important;color:#cbd3e1}
tr:hover{background:#1d2333 !important}
th{background:#20264a !important}
.sb{background:#141a2e !important;border-left:4px solid #7aa2ff !important;color:#aeb8cc !important}
a{color:#7aa2ff}
.tabs{background:#0b0e18 !important;border:1px solid #232a3d;border-bottom:none}
.subtab{background:#1b2233 !important;color:#9aa6bd !important}
.subtab.active{background:linear-gradient(135deg,#3b4fb0,#6d4bd8) !important;color:#fff !important}
.tblscroll table,table{background:transparent}
.ch-com{background:linear-gradient(135deg,#243357,#2f2b57) !important}
.status-new{color:#5aa9ff}.status-fix{color:#4ade80}.status-hold{color:#94a3b8}

/* ---- Stat tiles (non-clickable KPIs with emoji) ---- */
.kpis{display:flex;justify-content:center;gap:16px;margin:22px 0;flex-wrap:wrap}
.kpi{background:linear-gradient(160deg,#1a2138,#141a2b);border:1px solid #2a3350;border-radius:14px;padding:16px 22px;text-align:center;min-width:150px;box-shadow:0 6px 16px rgba(0,0,0,.4);position:relative;overflow:hidden}
.kpi:before{content:"";position:absolute;inset:0;background:radial-gradient(120px 60px at 80% -10%,rgba(122,162,255,.18),transparent)}
.kpi .ico{font-size:24px;line-height:1}
.kpi .v{font-size:30px;font-weight:800;margin:4px 0;background:linear-gradient(90deg,#8ab4ff,#b39dfb);-webkit-background-clip:text;background-clip:text;-webkit-text-fill-color:transparent}
.kpi .l{font-size:10.5px;color:#9aa6bd;letter-spacing:.3px}.kpi-plan{padding:21px 29px;min-width:195px;border:2px solid #34d399;box-shadow:0 6px 20px rgba(52,211,153,.22)}.kpi-plan .v{font-size:39px}.kpi-plan .ico{font-size:31px}.kpi-plan .l{font-size:12px;color:#b6f0d8}.q4sum{margin-top:10px}.q4sum-lead{font-size:15px;line-height:1.7;color:#cbd3e1;background:linear-gradient(160deg,#1a2138,#141a2b);border:1px solid #2a3350;border-left:3px solid #6d4bd8;border-radius:10px;padding:14px 18px;margin-bottom:14px}.q4sum .hl{color:#8ab4ff}.q4sum-grid{display:grid;grid-template-columns:1fr 1fr;gap:14px}@media(max-width:900px){.q4sum-grid{grid-template-columns:1fr}}.q4card{background:linear-gradient(160deg,#1a2138,#141a2b);border:1px solid #2a3350;border-radius:10px;padding:14px 16px}.q4card-h{font-size:16px;font-weight:800;letter-spacing:.3px;margin-bottom:8px;padding-bottom:6px;border-bottom:1px solid #2a3350}.q4card ul{margin:0;padding-left:16px}.q4card li{font-size:13.5px;line-height:1.65;color:#c3cbdb;margin-bottom:7px}.q4card li:last-child{margin-bottom:0}.q4card-commit{border-left:3px solid #34d399}.q4card-commit .q4card-h{color:#34d399}.q4card-stretch{border-left:3px solid #f1c40f}.q4card-stretch .q4card-h{color:#f1c40f}.q4card-flow{border-left:3px solid #60a5fa}.q4card-flow .q4card-h{color:#60a5fa}.q4card-risk{border-left:3px solid #e0873a}.q4card-risk .q4card-h{color:#f0a860}

/* ---- Clickable header buttons + single full-width shared panel ---- */
.exrow{display:grid;grid-template-columns:repeat(4,1fr);gap:14px;margin:18px 0 0}
.exbtn{display:flex;align-items:center;gap:12px;padding:16px 18px;cursor:pointer;user-select:none;background:linear-gradient(160deg,#1a2138,#141a2b);border:1px solid #2a3350;border-radius:14px;transition:transform .15s ease,box-shadow .15s ease,border-color .15s,background .15s;position:relative}
.exbtn:hover{transform:translateY(-2px);box-shadow:0 10px 24px rgba(0,0,0,.5);border-color:#4457a6}
.exbtn .eico{font-size:22px}
.exbtn .etxt{flex:1}
.exbtn .etitle{font-size:12.5px;font-weight:700;color:#eef2ff}
.exbtn .ecount{font-size:22px;font-weight:800;color:#8ab4ff}
.exbtn .echev{font-size:12px;color:#8090b0;transition:transform .25s ease}
.exbtn.active{background:linear-gradient(135deg,#3b4fb0,#6d4bd8);border-color:#6d4bd8;box-shadow:0 8px 22px rgba(109,75,216,.45)}
.exbtn.active .etitle,.exbtn.active .ecount,.exbtn.active .echev{color:#fff}
.exbtn.active .echev{transform:rotate(180deg)}
/* connector notch under the active button */
.exbtn.active:after{content:"";position:absolute;left:50%;bottom:-11px;transform:translateX(-50%) rotate(45deg);width:16px;height:16px;background:#6d4bd8;border-left:1px solid #6d4bd8;border-top:1px solid #6d4bd8;z-index:3}
.expanel-wrap{margin:14px 0 4px}
.expanel{display:none;background:linear-gradient(160deg,#1a2138,#141a2b);border:1px solid #6d4bd8;border-radius:14px;padding:18px;box-shadow:0 10px 30px rgba(0,0,0,.5);animation:panelIn .28s ease}
.expanel.active{display:block}.kpi.active{border-color:#6d4bd8;box-shadow:0 0 0 2px #6d4bd8,0 8px 22px rgba(109,75,216,.45)}
.expanel h3{font-size:14px;color:#eef2ff;margin-bottom:12px;display:flex;align-items:center;gap:8px}
.expanel .tblscroll table{min-width:900px}
@keyframes panelIn{from{opacity:0;transform:translateY(-6px)}to{opacity:1;transform:translateY(0)}}
.qlabel{display:inline-flex;align-items:center;font-weight:800;font-size:12px;color:#4ade80;margin:0 8px 0 4px;padding:4px 10px;border-radius:6px;background:rgba(74,222,128,.12);border:1px solid rgba(74,222,128,.35);letter-spacing:.5px}
.qlabel-q4{color:#b39dfb;background:rgba(179,157,251,.12);border-color:rgba(179,157,251,.4)}
.qrow{display:flex;flex-wrap:wrap;align-items:center;gap:4px;margin-bottom:8px}.qrow-plan{flex-wrap:nowrap}.q4plantot{margin-left:auto;text-align:center;background:linear-gradient(160deg,#243357,#2f2b57);border:1.5px solid #6d4bd8;border-radius:10px;padding:8px 18px;box-shadow:0 4px 14px rgba(109,75,216,.3)}.q4plantot-l{font-size:9.5px;font-weight:700;letter-spacing:.4px;text-transform:uppercase;color:#b39dfb;margin-bottom:2px}.q4plantot-v{font-size:24px;font-weight:800;color:#e6ebf5;line-height:1.1}.q4plantot-s{font-size:9px;color:#9aa6bd;margin-top:2px}@media(max-width:760px){.qrow-plan{flex-wrap:wrap}.q4plantot{margin-left:0;margin-top:8px}}
.qrow .qlabel{min-width:42px;justify-content:center}
.acc{margin:18px 0 4px;border:1px solid #2a3350;border-radius:12px;overflow:hidden;background:linear-gradient(160deg,#1a2138,#141a2b)}
.acchead{display:flex;align-items:center;gap:10px;padding:14px 16px;cursor:pointer;user-select:none;font-weight:700;color:#eef2ff;font-size:13px}
.acchead .account{margin-left:auto;font-size:20px;font-weight:800;color:#8ab4ff}
.acchead .accchev{font-size:12px;color:#8090b0;transition:transform .25s ease}
.acc.open .accchev{transform:rotate(180deg)}
.accbody{max-height:0;opacity:0;overflow:hidden;transition:max-height .4s ease,opacity .3s ease,padding .3s ease;padding:0 16px}
.acc.open .accbody{max-height:4000px;opacity:1;padding:0 16px 16px}
.accbody .tblscroll table{min-width:900px}
/* ---- Q4 Roadmap timeline ---- */
.rmtoggle,.sotoggle,.spvtoggle{display:flex;gap:6px;margin:6px 0 14px}
.rmbtn,.sobtn,.spvbtn{padding:8px 18px;cursor:pointer;font-size:12px;font-weight:700;border:1px solid #2a3350;background:#1b2233;color:#9aa6bd;border-radius:8px}
.rmbtn.active,.sobtn.active,.spvbtn.active{background:linear-gradient(135deg,#3b4fb0,#6d4bd8);color:#fff;border-color:#6d4bd8}
.rmview,.soview,.spvview{display:none}.rmview.active,.soview.active,.spvview.active{display:block}
.tlwrap{border:1px solid #2a3350;border-radius:12px;overflow:hidden;background:#141a2b}
.tlhead{display:flex;border-bottom:1px solid #2a3350}
.tlhead .tlspacer{width:280px;flex:0 0 280px;padding:10px 12px;font-size:11px;font-weight:700;color:#9aa6bd;border-right:1px solid #2a3350}
.tlhead .tlmonths{flex:1;display:flex}
.tlmonth{flex:1;text-align:center;padding:10px 4px;font-size:11px;font-weight:700;color:#cbd3e1;border-left:1px solid #232a3d}
.tlrow{display:flex;align-items:center;border-bottom:1px solid #1e2436;min-height:40px}
.tlrow:hover{background:#1a2033}
.tllabel{width:280px;flex:0 0 280px;padding:8px 12px;border-right:1px solid #2a3350;font-size:11px;overflow:hidden}
.tllabel a{font-weight:700}
.tllabel .tlname{display:block;color:#aeb8cc;font-size:10.5px;margin-top:2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tltrack{flex:1;position:relative;height:40px;background:repeating-linear-gradient(90deg,transparent,transparent calc(12.5% - 1px),#232a3d calc(12.5% - 1px),#232a3d 12.5%)}
.tlbar{position:absolute;top:9px;height:22px;border-radius:6px;display:flex;align-items:center;padding:0 8px;box-shadow:0 2px 8px rgba(0,0,0,.4);cursor:default;overflow:hidden}
.tlbar span{font-size:10px;font-weight:700;color:#fff;white-space:nowrap}
.tlbar-todo{background:linear-gradient(135deg,#3b4fb0,#4a63c8)}
.tlbar-prog{background:linear-gradient(135deg,#2563eb,#3b82f6)}
.tlbar-done{background:linear-gradient(135deg,#1f9d55,#28a745)}
.tlnodate{position:absolute;left:8px;top:11px;font-size:10px;color:#6c7a94;font-style:italic}
/* ---- Q4 Overview slide + initiatives ---- */
.slide{background:linear-gradient(160deg,#0d0f1a,#14101f);border:1px solid #2a2350;border-radius:14px;padding:22px;box-shadow:0 10px 30px rgba(0,0,0,.5)}
.slide-top{display:flex;align-items:flex-start;justify-content:space-between;gap:16px}
.slide-titles h3{font-size:20px;color:#fff;font-weight:800}
.slide-sub{color:#9aa6bd;font-size:12px;margin-top:2px}
.slide-pill{background:linear-gradient(135deg,#c026d3,#a21caf);color:#fff;font-weight:800;font-size:13px;padding:10px 20px;border-radius:8px;white-space:nowrap;box-shadow:0 4px 14px rgba(192,38,211,.4)}
.slide-body{display:flex;gap:24px;margin-top:16px}
.slide-text{flex:1.6}
.slide-text p{color:#cbd3e1;font-size:13px;line-height:1.6;margin-top:4px}
.slide-h{color:#38bdf8;font-size:12px;font-weight:800;letter-spacing:.5px}
.slide-stats{flex:1;display:flex;flex-direction:column;gap:14px}
.slide-stat .ss-l{color:#9aa6bd;font-size:13px}
.slide-stat .ss-v{color:#4ade80;font-size:26px;font-weight:800}
.slide-chart{margin-top:18px;background:#0a0c15;border:1px solid #221c3f;border-radius:10px;padding:12px}
.sc-title{color:#eef2ff;font-size:12px;font-weight:700;margin-bottom:8px}
.sc-legend{display:flex;gap:18px;justify-content:flex-end;margin-top:6px;font-size:10.5px;color:#9aa6bd}
.sc-legend i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:5px;vertical-align:middle}
.initiative{background:linear-gradient(160deg,#161a26,#12172400);border:1px solid #232a3d;border-radius:12px;padding:16px;margin-top:28px}
.init-head{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:8px}
.q4sec{color:#fff;font-size:20px;font-weight:800;letter-spacing:.3px;padding:14px 18px;margin:30px 0 6px;border-radius:10px;background:linear-gradient(135deg,#243357,#2f2b57);border:1px solid #3a4373;border-left:4px solid #6d4bd8;box-shadow:0 4px 14px rgba(0,0,0,.35)}.q4sec-sub{font-size:13px;font-weight:500;color:#aab4cc;margin:2px 0 14px;padding-left:2px}.q4subhead{font-size:15px;font-weight:800;letter-spacing:.4px;margin:22px 0 12px;padding:8px 0 8px 14px;border-left:4px solid #34d399}.q4subhead-commit{color:#34d399;border-left-color:#34d399}.q4subhead-not{color:#f0a860;border-left-color:#e0873a;margin-top:30px}.committed-badge{background:rgba(52,211,153,.14);color:#34d399;border:1.5px solid #34d399;border-radius:20px;font-size:10px;font-weight:800;letter-spacing:.5px;padding:4px 12px;margin-left:auto}.committed-badge-not{background:rgba(224,135,58,.14);color:#f0a860;border:1.5px solid #e0873a;border-radius:20px;font-size:10px;font-weight:800;letter-spacing:.5px;padding:4px 12px;margin-left:auto}.init-desc{font-size:12.5px;color:#aeb8cc;margin:8px 0 2px;line-height:1.5}.init-desc a{color:#8ab4ff}.vm-wrap{margin-top:10px;border-top:1px solid #232a3d;padding-top:2px;text-align:center}.vm-btn{display:inline-flex;align-items:center;gap:6px;cursor:pointer;background:none;border:0;color:#8ab4ff;font-size:12px;font-weight:700;letter-spacing:.3px;padding:8px 2px;font-family:inherit}.vm-btn:hover{color:#b39dfb}.vm-btn .vm-caret{transition:transform .2s;font-size:10px}.vm-btn.open .vm-caret{transform:rotate(90deg)}.vm-body{display:none;margin-top:8px;animation:vmIn .2s ease}.vm-body.open{display:block}@keyframes vmIn{from{opacity:0;transform:translateY(-4px)}to{opacity:1;transform:none}}.iboxrow{display:flex;flex-wrap:wrap;gap:8px;margin:10px 0 4px}.ibox{flex:1;min-width:104px;background:linear-gradient(160deg,#1a2138,#141a2b);border:1px solid #2a3350;border-radius:9px;padding:8px 10px;text-align:center}.ibox-l{font-size:9px;font-weight:700;letter-spacing:.4px;text-transform:uppercase;color:#8ab4ff;margin-bottom:4px}.ibox-v{font-size:19px;font-weight:800;color:#e6ebf5;line-height:1.1}.ibox-v-sm{font-size:13px}.ibox-s{font-size:8.5px;color:#8a93a6;margin-top:3px}.ibox-sp .ibox-v{color:#e0873a}.ibox-rice .ibox-v{color:#b39dfb}.ibox-est .ibox-v{color:#f0a860}.ibox-team .ibox-v{color:#60a5fa}.ibox-plan .ibox-v{color:#8ab4ff}
.init-title{font-size:18px;font-weight:800;color:#eef2ff}
.initiative p{color:#cbd3e1;font-size:13px;line-height:1.6}

.pill-done{background:rgba(34,197,94,.16);color:#4ade80;border:1px solid rgba(34,197,94,.4)}
.pill-prog{background:rgba(59,130,246,.16);color:#60a5fa;border:1px solid rgba(59,130,246,.4)}
.pill-block{background:rgba(224,36,36,.16);color:#f87171;border:1px solid rgba(224,36,36,.4)}
.init-num{display:inline-flex;align-items:center;justify-content:center;width:26px;height:26px;border-radius:50%;background:linear-gradient(135deg,#3b4fb0,#6d4bd8);color:#fff;font-size:13px;font-weight:800;margin-right:8px;flex:0 0 26px}
.init-title{display:inline-flex;align-items:center}
.init-tags{display:flex;gap:5px;flex-wrap:wrap;align-items:center;margin-left:auto;margin-right:10px}
.tag{font-size:9.5px;font-weight:700;padding:3px 9px;border-radius:20px;white-space:nowrap}
.tag-server{background:rgba(59,130,246,.16);color:#60a5fa;border:1px solid rgba(59,130,246,.4)}
.tag-client{background:rgba(20,184,166,.16);color:#2dd4bf;border:1px solid rgba(20,184,166,.4)}
.tag-mobile{background:rgba(168,85,247,.16);color:#c084fc;border:1px solid rgba(168,85,247,.4)}
.tag-team{background:rgba(148,163,184,.14);color:#cbd3e1;border:1px solid rgba(148,163,184,.35)}.tag-rice{background:rgba(123,92,255,.16);color:#b39dfb;border:1px solid rgba(123,92,255,.45);font-weight:800}.tag-sp{background:rgba(224,135,58,.16);color:#f0a860;border:1px solid rgba(224,135,58,.45)}
</style>
<script>
function toggleVm(btn){var b=btn.parentNode.querySelector(".vm-body");var l=btn.querySelector(".vm-lbl");var open=b.classList.toggle("open");btn.classList.toggle("open",open);if(l)l.textContent=open?"View less":"View more";}
function toggleAcc(id){ var c=document.getElementById(id); if(c){ c.classList.toggle("open"); } }
function showPanel(name){
  var btns=document.querySelectorAll(".exbtn,.kpi[id^='btn-']");
  var panels=document.querySelectorAll(".expanel");
  var target=document.getElementById("panel-"+name);
  var btn=document.getElementById("btn-"+name);
  var isOpen=target.classList.contains("active");
  btns.forEach(function(b){b.classList.remove("active")});
  panels.forEach(function(p){p.classList.remove("active")});
  if(!isOpen){ target.classList.add("active"); btn.classList.add("active"); }
}
function showSpv(v, s){ document.querySelectorAll(".spvview").forEach(function(e){if(e.id.endsWith("-"+s)) e.classList.remove("active")}); document.querySelectorAll(".spvbtn").forEach(function(b){if(b.id.endsWith("-"+s)) b.classList.remove("active")}); var view=document.getElementById("spvview-"+v+"-"+s); if(view) view.classList.add("active"); var btn=document.getElementById("spvbtn-"+v+"-"+s); if(btn) btn.classList.add("active"); }
function showRmView(v, scope){ scope = scope || "rm"; document.querySelectorAll("."+scope+"view").forEach(function(e){e.classList.remove("active")}); document.querySelectorAll("."+scope+"btn").forEach(function(b){b.classList.remove("active")}); document.getElementById(scope+"view-"+v).classList.add("active"); document.getElementById(scope+"btn-"+v).classList.add("active"); }
function switchSub(group, name){
document.querySelectorAll('.subtab-content[data-group="'+group+'"]').forEach(function(el){el.classList.remove('active')});
document.querySelectorAll('.subtab[data-group="'+group+'"]').forEach(function(el){el.classList.remove('active')});
document.getElementById('sub-'+group+'-'+name).classList.add('active');
document.querySelector('.subtab[data-group="'+group+'"][data-sub="'+name+'"]').classList.add('active');
}
function switchTab(tabName){
  document.querySelectorAll('.tab-content').forEach(function(el){el.classList.remove('active')});
  document.querySelectorAll('.tab').forEach(function(el){el.classList.remove('active')});
  document.getElementById('tab-'+tabName).classList.add('active');
  document.querySelector('[data-tab="'+tabName+'"]').classList.add('active');
}
</script>
</head><body>
<div class="hdr"><h1>Poker .COM Overview</h1><p>Gaming Technology Operations &mdash; .COM Sprint Delivery &amp; Incident View</p><p class="dt">$reportDate</p><p class="dt" style="margin-top:2px">&#x1F550; Data last refreshed: <b>$reportTimestamp</b></p></div>
<div class="wrap">
<div class="tabs">
<button class="tab active" data-tab="comoverview" onclick="switchTab('comoverview')">&#x1F4C8; .COM Sprints Overview</button>
<button class="tab" data-tab="q4overview" onclick="switchTab('q4overview')">&#x1F3AF; Q4 Overview</button>
<button class="tab" data-tab="q4roadmap" onclick="switchTab('q4roadmap')">&#x1F5FA;&#xFE0F; Q4 Roadmap</button>
<button class="tab" data-tab="squad" onclick="switchTab('squad')">&#x1F465; .COM Squad Members</button>
<button class="tab" data-tab="comfull" onclick="switchTab('comfull')">&#x1F30D; .COM Full INC Backlog</button>
<button class="tab" data-tab="comprev" onclick="switchTab('comprev')">&#x1F4C5; .COM Previous Sprint INCs</button>
</div>

<!-- .COM PREVIOUS SPRINT INCs TAB -->
<div id="tab-comprev" class="tab-content">
<div class="mbar">
<div class="mb"><div class="v">$prevSprintCount</div><div class="l">Previous Sprint INCs</div></div>
<div class="mb"><div class="v" style="color:#28a745">$prevClosed</div><div class="l">Closed / Resolved</div></div>
<div class="mb"><div class="v" style="color:#adb5bd">$prevCancelled</div><div class="l">Cancelled (not worked)</div></div>
<div class="mb"><div class="v" style="color:#007bff">$prevOpen</div><div class="l">Still Open</div></div>
<div class="mb"><div class="v" style="color:#d9534f">$prevConflict</div><div class="l">Conflict (SN vs Jira)</div></div>
</div>
<sec><h2>&#x1F4C5; .COM Previous Sprint INCs</h2>
<div class="sb" style="font-size:12px">All incident tickets picked up across previous .COM sprints (01&ndash;$lastClosedN), deduplicated. Shows the status the ticket ended in &mdash; <b>Closed/Resolved</b> where worked, <b>Cancelled</b> (greyed, italic) where closed without a fix, or still open. Priority is taken from ServiceNow. The <b>Resolved in JIRA Sprint</b> column shows the .COM sprint the Jira ticket was in when it was <b>Closed</b> (blank if the Jira ticket is not yet closed, or no sprint was assigned). <b>Resolved in ServiceNow Date</b> is the ServiceNow resolved date. <b>In Sprint</b> lists every .COM sprint the ticket touched. Status is reconciled between Jira and ServiceNow &mdash; <b>Closed / Cancelled</b> (red) means the Jira ticket closed but ServiceNow marked it cancelled. This tab is split into filter sub-tabs: <b>Open / Resolved</b> (combined), <b>Open</b>, <b>Resolved</b>, and <b>Cancelled / Duplicate</b> (cancelled, closed-without-fix, and duplicates &mdash; duplicates keep their Resolved label). Ordered by Priority, then Risk level. Data as of <b>$reportTimestamp</b>.</div>
<div style="margin-bottom:0">
<button class="subtab active" data-group="comprev" data-sub="or" onclick="switchSub('comprev','or')">&#x1F4CB; Open / Resolved ($prevCountOR)</button>
<button class="subtab" data-group="comprev" data-sub="op" onclick="switchSub('comprev','op')">&#x1F535; Open ($prevCountOP)</button>
<button class="subtab" data-group="comprev" data-sub="rs" onclick="switchSub('comprev','rs')">&#x2705; Resolved ($prevCountRS)</button>
<button class="subtab" data-group="comprev" data-sub="cd" onclick="switchSub('comprev','cd')">&#x1F6AB; Cancelled / Duplicate ($prevCountCD)</button>
<button class="subtab" data-group="comprev" data-sub="cs" onclick="switchSub('comprev','cs')">&#x1F5C2;&#xFE0F; Has .COM Sprint ($prevCountCS)</button>
</div>
<div id="sub-comprev-or" class="subtab-content active" data-group="comprev">
<div class="ch ch-com">&#x1F4CB; Open &amp; Resolved &mdash; Previous .COM Sprints ($prevCountOR)</div>
<div class="tblscroll"><table>$prevColgroup$prevHeader$prevRowsOR</table></div>
</div>
<div id="sub-comprev-op" class="subtab-content" data-group="comprev">
<div class="ch ch-com">&#x1F535; Open &amp; In Progress &mdash; Previous .COM Sprints ($prevCountOP)</div>
<div class="tblscroll"><table>$prevColgroup$prevHeader$prevRowsOP</table></div>
</div>
<div id="sub-comprev-rs" class="subtab-content" data-group="comprev">
<div class="ch ch-com">&#x2705; Resolved &mdash; Previous .COM Sprints ($prevCountRS)</div>
<div class="tblscroll"><table>$prevColgroup$prevHeader$prevRowsRS</table></div>
</div>
<div id="sub-comprev-cd" class="subtab-content" data-group="comprev">
<div class="ch ch-com">&#x1F6AB; Cancelled &amp; Duplicate &mdash; Previous .COM Sprints ($prevCountCD)</div>
<div class="tblscroll"><table>$prevColgroup$prevHeader$prevRowsCD</table></div>
</div>
<div id="sub-comprev-cs" class="subtab-content" data-group="comprev">
<div class="ch ch-com">&#x1F5C2;&#xFE0F; Has .COM Sprint or Refinement ($prevCountCS)</div>
<div class="tblscroll"><table>$prevColgroup$prevHeader$prevRowsCS</table></div>
</div>
</sec>
</div>


<!-- .COM SPRINTS OVERVIEW TAB -->
<div id="tab-comoverview" class="tab-content active">

<!-- KPI stat tiles (non-clickable) -->
<div class="kpis">
  <div class="kpi"><div class="ico">&#x1F4CA;</div><div class="v">$velAvgCommitted</div><div class="l">AVG COMMITTED SP<br>(last $velCount sprints)</div></div>
  <div class="kpi"><div class="ico">&#x1F680;</div><div class="v">$velAvgVelocity</div><div class="l">AVG VELOCITY<br>(SP delivered / sprint)</div></div>
  <div class="kpi" id="btn-p3avg" onclick="showPanel('p3avg')" style="cursor:pointer" title="Click for the P3s raised in each sprint"><div class="ico"><svg width='24' height='24' viewBox='0 0 24 24' style='vertical-align:middle'><path d='M12 2 L23 21 H1 Z' fill='#f1c40f' stroke='#b8930b' stroke-width='1' stroke-linejoin='round'/><rect x='11' y='8' width='2' height='7' rx='1' fill='#000'/><circle cx='12' cy='18' r='1.3' fill='#000'/></svg></div><div class="v">$avgP3PerSprint</div><div class="l">AVG P3 RAISED<br>per sprint (since S7) &#x25BC;</div></div>
  <div class="kpi"><div class="ico">&#x1F41E;</div><div class="v">$avgStagingIssues</div><div class="l">AVG STAGING ISSUES<br>per sprint</div></div>
  <div class="kpi"><div class="ico"><svg width='24' height='24' viewBox='0 0 24 24' style='vertical-align:middle'><path d='M12 2 L23 21 H1 Z' fill='#e02424' stroke='#a11' stroke-width='1' stroke-linejoin='round'/><rect x='11' y='8' width='2' height='7' rx='1' fill='#000'/><circle cx='12' cy='18' r='1.3' fill='#000'/></svg></div><div class="v">$avgStagingRisks</div><div class="l">AVG STAGING RISKS<br>per sprint</div></div>
  <div class="kpi"><div class="ico">&#x1F5DD;&#xFE0F;</div><div class="v">$avgStagingPerSprint</div><div class="l">AVG STAGING LOGIN<br>issues / sprint</div></div>
</div>

<sec><h2>&#x1F4C8; .COM Sprints Overview</h2>
<div class="sb" style="font-size:12px">Delivery snapshot for the .COM squad. <b>Avg Committed SP</b> and <b>Avg Velocity</b> are taken from Jira's velocity report for the last <b>$velCount</b> completed sprints (most recent through Sprint $lastClosedN). Priorities are sourced from <b>ServiceNow</b>. Click a card below to expand it. Data as of <b>$reportTimestamp</b>.</div>

<!-- Clickable expandable cards (collapsed by default) -->
<div class="exrow">
  <div class="exbtn" id="btn-sprint19" onclick="showPanel('sprint19')"><span class="eico">&#x2757;</span><span class="etxt"><span class="etitle">Sprint $currentSprintN Incidents</span></span><span class="ecount">$sprint19Count</span><span class="echev">&#x25BC;</span></div>
  <div class="exbtn" id="btn-p3" onclick="showPanel('p3')"><span class="eico">&#x26A0;&#xFE0F;</span><span class="etxt"><span class="etitle">Active P3 or Higher</span></span><span class="ecount">$comP3PlusCount</span><span class="echev">&#x25BC;</span></div>
  <div class="exbtn" id="btn-q4p3" onclick="showPanel('q4p3')"><span class="eico">&#x2705;</span><span class="etxt"><span class="etitle">Recently Closed P3 (30 days)</span></span><span class="ecount">$q4ClosedP3Count</span><span class="echev">&#x25BC;</span></div>
  <div class="exbtn" id="btn-epics" onclick="showPanel('epics')"><span class="eico">&#x1F5FA;&#xFE0F;</span><span class="etxt"><span class="etitle">Upcoming Q4 Epics</span></span><span class="ecount">$q4EpicCount</span><span class="echev">&#x25BC;</span></div>
  <div class="exbtn" id="btn-risks" onclick="showPanel('risks')"><span class="eico"><svg width='24' height='24' viewBox='0 0 24 24' style='vertical-align:middle'><path d='M12 2 L23 21 H1 Z' fill='#e02424' stroke='#a11' stroke-width='1' stroke-linejoin='round'/><rect x='11' y='8' width='2' height='7' rx='1' fill='#000'/><circle cx='12' cy='18' r='1.3' fill='#000'/></svg></span><span class="etxt"><span class="etitle">Open Risks (.COM)</span></span><span class="ecount">$riskOpenCount</span><span class="echev">&#x25BC;</span></div>
</div>

<div class="expanel-wrap">
  <div class="expanel" id="panel-p3avg">
    <h3>&#x26A0;&#xFE0F; Avg P3 Raised &mdash; since Sprint 7 ($avgP3PerSprint per sprint)</h3>
    <div class="sb" style="font-size:11px;margin-bottom:6px"><b>$($p3Since7.Count) P3s</b> raised in Sprints 7&ndash;$lastClosedN &divide; <b>$p3Sprints7</b> completed sprints = <b>$avgP3PerSprint</b> per sprint. A P3 is counted in the sprint it was <b>raised</b> (ServiceNow opened date, else its first Jira ticket). P3s raised in the running Sprint $currentSprintN are listed but only counted once it closes. Priority is from ServiceNow only. New P3s (P3 in a .COM ticket title) are added automatically on each run.</div>
    <div class="tblscroll2"><table>
    <colgroup><col style="width:17%"><col style="width:71%"><col style="width:12%"></colgroup>
    <thead><tr><th>Sprint</th><th>P3s raised</th><th style="text-align:center">Count</th></tr></thead>
    $p3AvgRows
    </table></div>
    <div class="ch ch-com" style="margin-top:14px">&#x2753; P3 in ServiceNow on a .COM label &mdash; not in the average yet (to confirm)</div>
    <div class="tblscroll2"><table>
    <colgroup><col style="width:17%"><col style="width:71%"><col style="width:12%"></colgroup>
    <thead><tr><th>Sprint raised</th><th>Incident</th><th style="text-align:center">SN priority</th></tr></thead>
    $p3NcRows
    </table></div>
  </div>
  <div class="expanel" id="panel-sprint19">
    <h3>&#x1F525; Sprint $currentSprintN Incidents &amp; P3 tickets ($sprint19Count)</h3>
    <div class="tblscroll"><table>
    <colgroup><col style="width:11%"><col style="width:42%"><col style="width:9%"><col style="width:15%"><col style="width:15%"><col style="width:8%"></colgroup>
    <thead><tr><th>INC#</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Assignee</th><th>Jira</th></tr></thead>
    $sprint19Rows
    </table></div>
  </div>
  <div class="expanel" id="panel-p3">
    <h3>&#x26A0;&#xFE0F; Active P3 or Higher Incidents ($comP3PlusCount)</h3>
    <div class="tblscroll"><table>
    <colgroup><col style="width:11%"><col style="width:42%"><col style="width:9%"><col style="width:15%"><col style="width:15%"><col style="width:8%"></colgroup>
    <thead><tr><th>INC#</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Assignee</th><th>Jira</th></tr></thead>
    $comP3PlusRows
    </table></div>
  </div>
  <div class="expanel" id="panel-q4p3">
    <h3>&#x2705; Recently Closed P3 &mdash; last 30 days ($q4ClosedP3Count)</h3>
    <div class="sb" style="font-size:11px;margin-bottom:6px">.COM incidents with P3 in the title that were closed (not cancelled) in the last 30 days. De-duplicated by INC. Live from Jira.</div>
    <div class="tblscroll"><table>
    <colgroup><col style="width:11%"><col style="width:42%"><col style="width:9%"><col style="width:15%"><col style="width:15%"><col style="width:8%"></colgroup>
    <thead><tr><th>INC#</th><th>Short Description</th><th>Priority</th><th>Status</th><th>Assignee</th><th>Jira</th></tr></thead>
    $q4ClosedP3Rows
    </table></div>
  </div>
  <div class="expanel" id="panel-epics">
    <h3>&#x1F5FA;&#xFE0F; Upcoming Q4 Epics ($q4EpicCount)</h3>
    <div class="sb" style="font-size:11px;margin-bottom:6px">Every open .COM epic whose indicative start&ndash;end dates fall anywhere in 1 Sep &ndash; 31 Dec. Live from Jira, sorted by start date.</div>
    <div class="sotoggle">
      <button class="sobtn active" id="sobtn-list" onclick="showRmView('list','so')">&#x1F4CB; List</button>
      <button class="sobtn" id="sobtn-timeline" onclick="showRmView('timeline','so')">&#x1F4C5; Timeline</button>
    </div>
    <div class="soview active" id="soview-list">
      <div class="tblscroll"><table>
      <colgroup><col style="width:9%"><col style="width:30%"><col style="width:10%"><col style="width:13%"><col style="width:11%"><col style="width:11%"><col style="width:7%"><col style="width:9%"></colgroup>
      <thead><tr><th>Epic</th><th>Name</th><th>Priority</th><th>Status</th><th>Indicative Start</th><th>Indicative End</th><th>RICE</th><th>SP Remaining</th></tr></thead>
      $q4EpicRows
      </table></div>
    </div>
    <div class="soview" id="soview-timeline">
      <div class="tlwrap">
        <div class="tlhead"><div class="tlspacer">Epic</div><div class="tlmonths">$q4MonthHeader</div></div>
        $q4EpicTimelineRows
      </div>
      <div class="sb" style="font-size:11px;margin-top:8px">Bar colour = status: <span style="color:#3b82f6;font-weight:700">In Progress</span> &middot; <span style="color:#28a745;font-weight:700">Done</span> &middot; <span style="color:#4a63c8;font-weight:700">To Do</span>. Epics with no indicative dates are flagged. Hover a bar for details.</div>
    </div>
  </div>
  <div class="expanel" id="panel-risks">
    <h3>Open Risks &mdash; .COM ($riskOpenCount)</h3>
    <div class="tblscroll"><table>
    <colgroup><col style="width:9%"><col style="width:45%"><col style="width:10%"><col style="width:14%"><col style="width:14%"><col style="width:8%"></colgroup>
    <thead><tr><th>Risk</th><th>Summary</th><th>Priority</th><th>Status</th><th>Assignee</th><th>Raised</th></tr></thead>
    $riskRows
    </table></div>
    <div class="sb" style="font-size:11px;margin-top:8px">Open .COM risks (issuetype = Risk, not Done) &mdash; Assigned Team = POK&gt;.com Poker or raised by a .COM squad member.</div>
  </div>
</div>

<div class="ch ch-com" style="margin-top:18px">&#x1F4CA; Sprint-by-Sprint &mdash; Committed Tickets</div>
<div style="margin-bottom:0">$ovSprintBtns</div>
$ovSprintPanels

$squadMatrixHtml

<div class="acc" id="acc-staging">
  <div class="acchead" onclick="toggleAcc('acc-staging')"><span>&#x1F527; Staging Environment Issues &mdash; 2026 (.COM)</span><span class="account">$stagingListCount</span><span class="accchev">&#x25BC;</span></div>
  <div class="accbody">
    <div class="sb" style="font-size:11px;margin:10px 0">All .COM staging / E7 <b>Bugs</b> and <b>Risks</b> raised in 2026 (Risks highlighted, listed first). $slRisk risks &middot; $slBug bugs. Keyword-based (staging / E7); POK-39098 de-duplicated against POK-39097.</div>
    <div class="tblscroll"><table>
    <colgroup><col style="width:8%"><col style="width:7%"><col style="width:44%"><col style="width:12%"><col style="width:9%"><col style="width:10%"><col style="width:10%"></colgroup>
    <thead><tr><th>Jira</th><th>Type</th><th>Summary</th><th>Status</th><th>Raised</th><th>Reporter</th><th>Assignee</th></tr></thead>
    $stagingListRows
    </table></div>
  </div>
</div>
<div class="sb" style="font-size:11px;margin-top:6px"><b>Staging metrics (2026, over $sprintsCompleted2026 completed sprints):</b> Avg Staging Issues = $stagingBugsTotal bugs &divide; $sprintsCompleted2026 = <b>$avgStagingIssues</b>. Avg Staging Risks = $stagingRisksTotal &divide; $sprintsCompleted2026 = <b>$avgStagingRisks</b>. Avg Staging Login Issues = $stagingLoginTotal login-related ($stagingLoginBaseline counted to 28 Sep + $stagingLoginNew new since) &divide; $sprintsCompleted2026 = <b>$avgStagingPerSprint</b>. <b>Avg P3 Raised</b> = $($p3Since7.Count) P3s raised in Sprints 7&ndash;$lastClosedN &divide; $p3Sprints7 = <b>$avgP3PerSprint</b> (click the box for the per-sprint list). Full staging list lives on the main report's Staging .COM Issues tab.</div>
</sec>
</div>

<!-- .COM FULL INC BACKLOG TAB -->
<div id="tab-comfull" class="tab-content">
<div class="mbar">
<div class="mb"><div class="v">$comSprintIncCount</div><div class="l">.COM Sprint Incidents</div></div>
<div class="mb"><div class="v">$comFullCount</div><div class="l">Other .COM Backlog</div></div>
<div class="mb"><div class="v">$movedCount</div><div class="l">Moved to iPoker (review)</div></div>
</div>
<sec><h2>&#x1F30D; .COM Full INC Backlog</h2>
<div class="sb" style="font-size:12px">Section 1: .COM incidents in the <b>current .COM sprint</b>. Section 2: <b>all other .COM incidents</b> not in the sprint &mdash; ServiceNow no-Jira tickets assigned to .COM squad members, Unassigned incidents suggested as .COM, and assigned POK&gt;.com Poker incidents. Section 3: open incidents assigned to Mahesh Eerla and Goutham Pogaku (moved to iPoker), for review. Ordered by Priority, then Risk level. Data as of <b>$reportTimestamp</b>.</div>
<div class="ch ch-com">&#x1F3AF; .COM Incidents in Current Sprint ($comSprintIncCount)</div>
<div class="tblscroll2"><table>$activeColgroup$comSprintIncHeader$comSprintIncRows</table></div>
<div class="ch ch-com" style="margin-top:16px">&#x1F4CB; All Other .COM Incidents &mdash; by Priority then Risk ($comFullCount)</div>
<div class="tblscroll2"><table>$comFullColgroup$comFullHeader$comFullRows</table></div>
<div class="ch ch-com" style="margin-top:16px">&#x1F501; Moved to iPoker &mdash; Mahesh Eerla &amp; Goutham Pogaku ($movedCount)</div>
<div class="sb" style="font-size:11px;margin:6px 0">Open incidents assigned to squad members who recently moved to iPoker, for review. Not counted in the sections above.</div>
<div class="tblscroll2"><table>$colgroup$tableHeader$movedRows</table></div>
</sec>
</div>
<!-- Q4 OVERVIEW TAB -->
<div id="tab-q4overview" class="tab-content">
$q4OverviewHtml
</div>

<!-- Q4 ROADMAP TAB -->
<div id="tab-q4roadmap" class="tab-content">
<sec><h2>&#x1F5FA;&#xFE0F; Q4 Roadmap &mdash; Upcoming Epics ($roadmapCount)</h2>
<div class="sb" style="font-size:12px">Upcoming .COM epics plotted by their <b>indicative start/end dates</b> from Jira. Switch to <b>List</b> for priority and RICE score. Data as of <b>$reportTimestamp</b>.</div>
<div class="rmtoggle">
  <button class="rmbtn active" id="rmbtn-timeline" onclick="showRmView('timeline')">&#x1F4C5; Timeline</button>
  <button class="rmbtn" id="rmbtn-list" onclick="showRmView('list')">&#x1F4CB; List</button>
</div>
<div class="rmview active" id="rmview-timeline">
  <div class="tlwrap">
    <div class="tlhead"><div class="tlspacer">Epic</div><div class="tlmonths">$q4MonthHeader</div></div>
    $q4TimelineRows
  </div>
  <div class="sb" style="font-size:11px;margin-top:8px">Bar colour = status: <span style="color:#3b82f6;font-weight:700">In Progress</span> &middot; <span style="color:#28a745;font-weight:700">Done</span> &middot; <span style="color:#4a63c8;font-weight:700">To Do</span>. Epics with no indicative dates are flagged. Hover a bar for details.</div>
</div>
<div class="rmview" id="rmview-list">
  <table>
  <colgroup><col style="width:9%"><col style="width:30%"><col style="width:10%"><col style="width:13%"><col style="width:11%"><col style="width:11%"><col style="width:7%"><col style="width:9%"></colgroup>
  <thead><tr><th>Epic</th><th>Name</th><th>Priority</th><th>Status</th><th>Indicative Start</th><th>Indicative End</th><th>RICE</th><th>SP Remaining</th></tr></thead>
  $roadmapRows
  </table>
</div>
$q4PlanHtml
</sec>
</div>
<div id="tab-squad" class="tab-content">
$squadRosterHtml
</div>
<div style="text-align:center;padding:20px;color:#666;font-size:11px">Generated <b>$reportDateShort</b> | Source: Jira POK | <span style="color:#dc3545;font-weight:700">Red?</span> = Suggested team | <span style="color:#e67e22;font-weight:700">Orange!</span> = Check assignment</div>
</div></body></html>
"@

$outputPath = "c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\poker-com-overview.html"
$html | Out-File $outputPath -Encoding UTF8 -NoNewline
Write-Host "`nReport generated: $($html.Length) bytes"
Write-Host "Saved to: $outputPath"
Write-RunLog "COM-DASHBOARD SUCCESS - $total open, $($closedIssues.Count) closed, $($cancelledIssues.Count) cancelled, $totalSprintItems sprint items"
Write-Host "Done."



















