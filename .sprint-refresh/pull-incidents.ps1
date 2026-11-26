# Incident history + backlog pull for the .COM incident dashboard.
# Read-only. Writes .sprint-refresh\.incidents.json
#
# RULE (from the squad): an incident counts as done in a sprint only if it is
# CLOSED and was ASSIGNED TO that .COM sprint. Close dates never infer a sprint.
#
# Sprint contents come from the agile sprint-issue endpoint, the same source the
# Poker .COM Overview's "Previous Sprint INCs" tab uses, and an incident is any
# ticket of type Incident OR any ticket carrying an INC number in its title
# (incident-derived bugs and stories are most of the in-sprint work).

$ErrorActionPreference = 'Stop'
$DIR   = $PSScriptRoot
$BASE  = 'https://entain.atlassian.net'
$BOARD = 520
$SP_FIELD   = 'customfield_10042'
$TEAM_FIELD = 'customfield_10449'
$SPRINT_FIELD = 'customfield_10020'
$DASH = "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\build-com-dashboard.ps1"

$token = (Get-Content "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\token.txt" -Raw).Trim()
$b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("lloyd.watts2@entaingroup.com`:$token"))
$headers = @{ Authorization = "Basic $b64"; Accept = 'application/json'; 'Content-Type' = 'application/json' }
$me = Invoke-RestMethod -Uri "$BASE/rest/api/3/myself" -Headers $headers
Write-Output "auth OK as $($me.displayName)"

# --- ServiceNow priority map, reused from the .COM dashboard script ----------
$snPri = @{}
$dashRaw = [IO.File]::ReadAllText($DASH)
$snBlock = [regex]::Match($dashRaw, '(?s)\$snPriByInc = @\{.*?\r?\n\}').Value
foreach ($m in [regex]::Matches($snBlock, '"(INC\d{7})"\s*=\s*"(P\d)"')) { $snPri[$m.Groups[1].Value] = $m.Groups[2].Value }
Write-Output "ServiceNow priority map: $($snPri.Count) INCs"

function Get-Inc([string]$summary) {
  $m = [regex]::Match($summary, 'INC\d{6,}')
  if ($m.Success) { $m.Value } else { '' }
}
# P-level is ServiceNow's. An explicit P1-P5 in the title counts because that
# text is copied from the incident. Jira priority is NEVER mapped.
function Get-PLevel([string]$inc, [string]$summary) {
  if ($inc -and $snPri.ContainsKey($inc)) { return $snPri[$inc] }
  $m = [regex]::Match($summary, '\bP[1-5]\b')
  if ($m.Success) { return $m.Value }
  '-'
}
# Copied from build-com-dashboard.ps1 so .COM scope matches the overview.
# Keep in sync if the keyword list changes there.
function Get-SuggestedTeam($desc) {
    $lower = $desc.ToLower()
    if ($lower -match 'france|\.fr\b|bwin\.fr|\bfr\b|spain|\.es\b|italy|\.it\b|bwin\.it|ipoker|portal:|gioco|digitale|ladbrokes\.be|ladbrokes\.it') {
        return "POK>iPoker"
    }
    if ($lower -match 'ontario|\bus\b|betmgm|\bnj\b|\bpa\b|\bmi\b|ppnj|us-pp|\bmgm\b') {
        return "POK>US Poker"
    }
    return $null
}
# Used for work that was never in a .COM sprint, where Assigned Team is the
# only signal. Tickets inside a .COM sprint need no such test: the squad's own
# sprint is the authority on what the squad worked.
function Get-ComScope([string]$team, [string]$summary) {
  $sug = Get-SuggestedTeam $summary
  if ($team -eq 'POK>.com Poker') { if ($sug) { return 'mismatch' } else { return 'team' } }
  if ($team -eq 'POK>US Poker' -or $team -like '*iPoker*') { return '' }
  if ($null -eq $sug) { return 'suggested' }
  ''
}
function Is-IncidentFields($f) {
  ($f.issuetype.name -eq 'Incident') -or ($f.summary -match 'INC\d{6,}')
}

function Search-Jql([string]$jql, [string[]]$fields) {
  $out = @(); $tok = $null
  do {
    $body = @{ jql = $jql; maxResults = 100; fields = $fields }
    if ($tok) { $body.nextPageToken = $tok }
    $r = Invoke-RestMethod -Uri "$BASE/rest/api/3/search/jql" -Method Post -Headers $headers -Body ($body | ConvertTo-Json -Compress)
    $out += $r.issues; $tok = $r.nextPageToken
  } while ($tok)
  $out
}
$FIELDS = @('summary','status','assignee','issuetype','created','statuscategorychangedate',$SPRINT_FIELD,$SP_FIELD,$TEAM_FIELD)

# --- .COM sprints on board 520 ----------------------------------------------
$sprints = @(); $start = 0
do {
  $r = Invoke-RestMethod -Uri "$BASE/rest/agile/1.0/board/$BOARD/sprint?startAt=$start&maxResults=50" -Headers $headers
  $sprints += $r.values; $start += 50
} while (-not $r.isLast)
$comSprints = $sprints | Where-Object {
  $_.name -match '^\s*\.COM' -and $_.name -match 'sprint\s*\d+' -and $_.name -notmatch 'bucket|candidate'
} | ForEach-Object {
  [pscustomobject]@{
    id = $_.id; name = $_.name; state = $_.state
    n = [int]([regex]::Match($_.name,'sprint\s*(\d+)','IgnoreCase').Groups[1].Value)
    start = $_.startDate; end = $_.endDate
  }
} | Sort-Object n
Write-Output ".COM sprints: $($comSprints.Count) (sprint $($comSprints[0].n) to $($comSprints[-1].n))"

# --- enumerate every sprint's contents --------------------------------------
# The sprint-issue endpoint lists what the sprint holds now, which is the record
# of what was assigned to it. Collect sprint numbers per key.
$sprintsByKey = @{}
$incidentKeys = @{}
foreach ($s in $comSprints) {
  $st = 0; $tot = 0
  do {
    try {
      $rr = Invoke-RestMethod -Uri "$BASE/rest/agile/1.0/sprint/$($s.id)/issue?startAt=$st&maxResults=100&fields=summary,issuetype" -Headers $headers
    } catch { break }
    foreach ($bi in @($rr.issues)) {
      if (-not (Is-IncidentFields $bi.fields)) { continue }
      $incidentKeys[$bi.key] = $true
      if (-not $sprintsByKey.ContainsKey($bi.key)) { $sprintsByKey[$bi.key] = New-Object System.Collections.Generic.List[int] }
      if (-not $sprintsByKey[$bi.key].Contains($s.n)) { [void]$sprintsByKey[$bi.key].Add($s.n) }
    }
    $st += 100
    $tot = if ($rr.PSObject.Properties['total']) { $rr.total } else { $st }
  } while ($st -lt $tot)
}
Write-Output "incident tickets found across .COM sprints: $($incidentKeys.Count)"

# --- sprint reports: what each sprint's own report counted as completed ------
$reportCompleted = @{}
foreach ($s in ($comSprints | Where-Object { $_.state -eq 'closed' })) {
  $u = "$BASE/rest/greenhopper/1.0/rapid/charts/sprintreport?rapidViewId=$BOARD&sprintId=$($s.id)"
  try { $rep = (Invoke-RestMethod -Uri $u -Headers $headers).contents } catch { continue }
  foreach ($k in @($rep.completedIssues | ForEach-Object { $_.key })) { $reportCompleted["$k|$($s.n)"] = $true }
}
Write-Output "sprint-report completed entries: $($reportCompleted.Count)"

# --- live detail for every in-sprint incident -------------------------------
$detail = @{}
$keys = @($incidentKeys.Keys)
for ($i = 0; $i -lt $keys.Count; $i += 80) {
  $chunk = $keys[$i..([Math]::Min($i+79, $keys.Count-1))]
  foreach ($it in (Search-Jql ("key in (" + ($chunk -join ',') + ")") $FIELDS)) { $detail[$it.key] = $it }
}
Write-Output "detail pulled for $($detail.Count) of $($keys.Count) in-sprint incidents"

function Norm($it, $sprintN) {
  $f = $it.fields
  $inc = Get-Inc $f.summary
  $team = if ($f.$TEAM_FIELD) { $f.$TEAM_FIELD.value } else { '' }
  [pscustomobject]@{
    key       = $it.key
    inc       = $inc
    summary   = $f.summary
    status    = $f.status.name
    category  = $f.status.statusCategory.name
    assignee  = if ($f.assignee) { $f.assignee.displayName } else { 'Unassigned' }
    type      = $f.issuetype.name
    sp        = $f.$SP_FIELD
    team      = $team
    pri       = Get-PLevel $inc $f.summary
    created   = $f.created
    resolved  = $f.statuscategorychangedate
    sprint    = $sprintN
    sprintsOn = @(if ($sprintsByKey.ContainsKey($it.key)) { $sprintsByKey[$it.key] } else { @() })
    comReason = Get-ComScope $team $f.summary
    suggested = Get-SuggestedTeam $f.summary
  }
}

# --- buckets for in-sprint incidents ----------------------------------------
# done      = closed and assigned to a .COM sprint (the squad's rule)
# cancelled = assigned to a sprint, closed without a fix
# stillOpen = assigned to a past sprint, never finished
$done = @(); $cancelled = @(); $stillOpen = @()
foreach ($k in $keys) {
  if (-not $detail.ContainsKey($k)) { continue }
  $it = $detail[$k]
  $nums = @($sprintsByKey[$k])
  if (-not $nums.Count) { continue }
  $sn = ($nums | Measure-Object -Maximum).Maximum
  $row = Norm $it $sn
  $row | Add-Member -NotePropertyName inReport -NotePropertyValue ($reportCompleted.ContainsKey("$k|$sn"))
  if ($it.fields.status.name -eq 'Cancelled') { $cancelled += $row }
  elseif ($it.fields.status.statusCategory.name -eq 'Done') { $done += $row }
  else { $stillOpen += $row }
}
Write-Output "in-sprint: done=$($done.Count) cancelled=$($cancelled.Count) stillOpen=$($stillOpen.Count)"

# --- current sprint ----------------------------------------------------------
$cur = $comSprints | Where-Object { $_.state -eq 'active' } | Select-Object -First 1
if (-not $cur) { $cur = $comSprints | Where-Object { $_.state -eq 'future' } | Sort-Object n | Select-Object -First 1 }
$curIssues = @()
foreach ($it in (Search-Jql "sprint = $($cur.id)" $FIELDS)) { if (Is-IncidentFields $it.fields) { $curIssues += Norm $it $cur.n } }
Write-Output "current sprint = $($cur.name) [$($cur.state)]; incidents on it: $($curIssues.Count)"

# --- closed incidents that were never in any .COM sprint --------------------
# Same incident definition, so incident-derived bugs and stories are included.
$closedJql = 'project = POK AND (issuetype = Incident OR summary ~ "INC") AND statusCategory = Done AND status != Cancelled ORDER BY statusCategoryChangedDate DESC'
$offSprint = @()
foreach ($it in (Search-Jql $closedJql $FIELDS)) {
  if (-not (Is-IncidentFields $it.fields)) { continue }
  if ($sprintsByKey.ContainsKey($it.key)) { continue }
  $row = Norm $it $null
  $row | Add-Member -NotePropertyName inReport -NotePropertyValue $false
  $offSprint += $row
}
Write-Output "closed incidents never in a .COM sprint: $($offSprint.Count)"

# --- open backlog ------------------------------------------------------------
$openJql = 'project = POK AND (issuetype = Incident OR summary ~ "INC") AND status NOT IN (Closed, Done, Cancelled) ORDER BY created ASC'
$backlog = @()
$curKeys = @($curIssues.key)
foreach ($it in (Search-Jql $openJql $FIELDS)) {
  if (-not (Is-IncidentFields $it.fields)) { continue }
  if ($curKeys -contains $it.key) { continue }
  $row = Norm $it $null
  $future = @($row.sprintsOn | Where-Object { $_ -gt $cur.n })
  $row | Add-Member -NotePropertyName plannedIn -NotePropertyValue $(if ($future.Count) { ($future | Measure-Object -Minimum).Minimum } else { $null })
  $backlog += $row
}
Write-Output "open incidents not on the current sprint: $($backlog.Count)"

[pscustomobject]@{
  pulledAt      = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
  currentSprint = [pscustomobject]@{ n = $cur.n; id = $cur.id; name = $cur.name; state = $cur.state; start = $cur.start; end = $cur.end }
  sprints       = @($comSprints | ForEach-Object { [pscustomobject]@{ n = $_.n; name = $_.name; state = $_.state; start = $_.start; end = $_.end } })
  done          = $done
  cancelled     = $cancelled
  stillOpen     = $stillOpen
  current       = $curIssues
  offSprint     = $offSprint
  backlog       = $backlog
} | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $DIR '.incidents.json') -Encoding UTF8
Write-Output 'wrote .incidents.json'
