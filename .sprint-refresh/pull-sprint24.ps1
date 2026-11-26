# Pull everything the Sprint 24 planning dashboard needs, live from Jira.
# Read-only. Writes .sprint-refresh\.s24-pull.json
#
# Host MUST be entain.atlassian.net (entaingroup.atlassian.net returns 401 / empty).
# Token is the same one the incident report uses.

$ErrorActionPreference = 'Stop'
$DIR   = $PSScriptRoot
$BOARD = 520
$BASE  = 'https://entain.atlassian.net'
$SPRINT_PREV = 'Sprint 23'   # the sprint being reviewed
$SPRINT_NEXT = 'sprint 24'   # the sprint being planned
$SP_FIELD = 'customfield_10042'
$TEAM_FIELD = 'customfield_10449'

$token = (Get-Content "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\token.txt" -Raw).Trim()
$email = 'lloyd.watts2@entaingroup.com'
$b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$email`:$token"))
$headers = @{ Authorization = "Basic $b64"; Accept = 'application/json'; 'Content-Type' = 'application/json' }

# --- auth check: fail loudly rather than writing an empty pull -----------------
try {
  $me = Invoke-RestMethod -Uri "$BASE/rest/api/3/myself" -Headers $headers
  Write-Output "auth OK as $($me.displayName)"
} catch {
  Write-Error "ABORT: Jira auth failed ($($_.Exception.Message)). Rotate token.txt at https://id.atlassian.com/manage-profile/security/api-tokens"
  exit 1
}

# --- all sprints on the board -------------------------------------------------
$sprints = @(); $start = 0
do {
  $r = Invoke-RestMethod -Uri "$BASE/rest/agile/1.0/board/$BOARD/sprint?startAt=$start&maxResults=50" -Headers $headers
  $sprints += $r.values; $start += 50
} while (-not $r.isLast)

# Board 520 also shows other teams' sprints (RFR, Rounders, US POKER, FullHouse,
# Pocket Coders), several of which reuse the same sprint numbers. Only .COM Poker
# sprints count, and their names vary: ".COM POKER- Sprint 01 2026",
# ".COM poker Sprint 15 2026", ".COM Poker Sprint 23", ".COM Poker sprint 24".
$comSprints = $sprints | Where-Object {
  $_.name -match '^\s*\.COM' -and $_.name -match 'sprint\s*\d+' -and $_.name -notmatch 'bucket|candidate'
}

function Find-Sprint([string]$needle) {
  $hit = $comSprints | Where-Object { $_.name -match [regex]::Escape($needle) } | Select-Object -First 1
  if (-not $hit) { Write-Error "ABORT: no .COM sprint on board $BOARD matching '$needle'"; exit 1 }
  $hit
}
$prev = Find-Sprint $SPRINT_PREV
$next = Find-Sprint $SPRINT_NEXT
$prevNum = [int]([regex]::Match($prev.name,'sprint\s*(\d+)','IgnoreCase').Groups[1].Value)
Write-Output "prev = $($prev.name) [$($prev.id)] $($prev.state) $($prev.startDate) -> $($prev.endDate)"
Write-Output "next = $($next.name) [$($next.id)] $($next.state)"

# --- Greenhopper sprint reports (completed / not completed / punted) ----------
# Used for the review buckets, and across older sprints to find punted work
# whose story points were never credited.
function Get-SprintReport($sprintId) {
  $u = "$BASE/rest/greenhopper/1.0/rapid/charts/sprintreport?rapidViewId=$BOARD&sprintId=$sprintId"
  try { (Invoke-RestMethod -Uri $u -Headers $headers).contents } catch { $null }
}

# Sprint number is the first number after "sprint"; a trailing year ("Sprint 15
# 2026") must not be mistaken for it.
$numbered = $comSprints | ForEach-Object {
  [pscustomobject]@{ id = $_.id; name = $_.name; state = $_.state; n = [int]([regex]::Match($_.name,'sprint\s*(\d+)','IgnoreCase').Groups[1].Value) }
} | Sort-Object n

$reports = @{}
foreach ($s in ($numbered | Where-Object { $_.n -ge 15 })) {
  $rep = Get-SprintReport $s.id
  if ($rep) {
    $reports["$($s.n)"] = [pscustomobject]@{
      sprintId     = $s.id
      sprintName   = $s.name
      completed    = @($rep.completedIssues        | ForEach-Object { $_.key })
      notCompleted = @($rep.issuesNotCompletedInCurrentSprint | ForEach-Object { $_.key })
      punted       = @($rep.puntedIssues           | ForEach-Object { $_.key })
      doneElsewhere= @($rep.issuesCompletedInAnotherSprint    | ForEach-Object { $_.key })
    }
    Write-Output ("report s{0,-3} completed={1,-3} notDone={2,-3} punted={3}" -f $s.n, $reports["$($s.n)"].completed.Count, $reports["$($s.n)"].notCompleted.Count, $reports["$($s.n)"].punted.Count)
  }
}

# --- issues on each sprint ----------------------------------------------------
$fields = @('summary','status','assignee','issuetype','created','priority',$SP_FIELD,$TEAM_FIELD)
function Search-Jql([string]$jql) {
  $out = @(); $tok = $null
  do {
    $body = @{ jql = $jql; maxResults = 100; fields = $fields }
    if ($tok) { $body.nextPageToken = $tok }
    $resp = Invoke-RestMethod -Uri "$BASE/rest/api/3/search/jql" -Method Post -Headers $headers -Body ($body | ConvertTo-Json -Compress)
    $out += $resp.issues; $tok = $resp.nextPageToken
  } while ($tok)
  $out
}

$prevIssues = Search-Jql "sprint = $($prev.id) ORDER BY key ASC"
$nextIssues = Search-Jql "sprint = $($next.id) ORDER BY key ASC"
Write-Output "prev sprint issues = $($prevIssues.Count); next sprint issues = $($nextIssues.Count)"
if ($prevIssues.Count -lt 1) { Write-Error 'ABORT: previous sprint returned no issues'; exit 1 }

# --- older backlog: punted between s15 and prev, never completed anywhere -----
$everCompleted = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($k in $reports.Keys) {
  foreach ($key in $reports[$k].completed)     { [void]$everCompleted.Add($key) }
  foreach ($key in $reports[$k].doneElsewhere) { [void]$everCompleted.Add($key) }
}
$puntedFrom = @{}
foreach ($k in ($reports.Keys | Sort-Object { [int]$_ })) {
  foreach ($key in $reports[$k].punted) { if (-not $puntedFrom.ContainsKey($key)) { $puntedFrom[$key] = "Sprint $k" } }
}
# Jira's punted bucket misses tickets that were added to a sprint and pulled out
# again within minutes of the start (POK-42139/42145/42164 around Sprint 20), and
# tickets that still hold membership of an older sprint. Carry the keys already
# known from the previous planning page so nothing drops off silently; each is
# re-checked live below and only shown while still open.
$carryStaleKeys = @(
  'POK-39784','POK-40962','POK-41359','POK-42139','POK-42145','POK-42164',
  'POK-43684','POK-43955','POK-43957','POK-43958','POK-43980','POK-43984',
  'POK-45293','POK-45830'
)
$carryPuntedFrom = @{ 'POK-42139' = 'Sprint 20'; 'POK-42145' = 'Sprint 20'; 'POK-42164' = 'Sprint 20' }
foreach ($k in $carryPuntedFrom.Keys) { if (-not $puntedFrom.ContainsKey($k)) { $puntedFrom[$k] = $carryPuntedFrom[$k] } }

$staleKeys = @(@($puntedFrom.Keys) + $carryStaleKeys | Sort-Object -Unique | Where-Object { -not $everCompleted.Contains($_) })
$staleIssues = @()
if ($staleKeys.Count) {
  $staleIssues = Search-Jql ("key in (" + (($staleKeys | ForEach-Object { $_ }) -join ',') + ") AND statusCategory != Done ORDER BY key ASC")
}
Write-Output "punted-never-credited (still open) = $($staleIssues.Count)"

# --- sprint-field changelog for every key in play -----------------------------
# Jira records only CHANGES, so the sprint a ticket started in shows up as the
# earliest entry's fromString. Needed to split committed-at-start from
# added-mid-sprint, and to date the removals.
# Punted keys are in neither sprint any more, so they must be added explicitly
# or the removal dates are missing.
$puntedPrev = @()
if ($reports.ContainsKey("$($prevNum)")) { $puntedPrev = $reports["$($prevNum)"].punted }
$allKeys = @($prevIssues.key) + @($nextIssues.key) + @($puntedPrev) + @($staleIssues.key) | Sort-Object -Unique
$sprintHistory = @{}
foreach ($key in $allKeys) {
  $entries = @(); $startAt = 0
  do {
    $cl = Invoke-RestMethod -Uri "$BASE/rest/api/3/issue/$key/changelog?startAt=$startAt&maxResults=100" -Headers $headers
    foreach ($h in $cl.values) {
      foreach ($item in $h.items) {
        if ($item.field -eq 'Sprint') {
          $entries += [pscustomobject]@{ at = $h.created; from = $item.fromString; to = $item.psobject.Properties['toString'].Value }
        }
      }
    }
    $startAt += 100
  } while (-not $cl.isLast)
  if ($entries.Count) { $sprintHistory[$key] = @($entries | Sort-Object at) }
}
Write-Output "sprint changelogs captured for $($sprintHistory.Count) of $($allKeys.Count) keys"

function Norm($issues) {
  foreach ($it in $issues) {
    $f = $it.fields
    [pscustomobject]@{
      key      = $it.key
      summary  = $f.summary
      status   = $f.status.name
      category = $f.status.statusCategory.name
      assignee = if ($f.assignee) { $f.assignee.displayName } else { 'Unassigned' }
      type     = $f.issuetype.name
      sp       = $f.$SP_FIELD
      team     = if ($f.$TEAM_FIELD) { $f.$TEAM_FIELD.value } else { $null }
      created  = $f.created
    }
  }
}

[pscustomobject]@{
  pulledAt      = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
  board         = $BOARD
  prevSprint    = [pscustomobject]@{ id = $prev.id; name = $prev.name; state = $prev.state; start = $prev.startDate; end = $prev.endDate; complete = $prev.completeDate }
  nextSprint    = [pscustomobject]@{ id = $next.id; name = $next.name; state = $next.state }
  prevIssues    = @(Norm $prevIssues)
  nextIssues    = @(Norm $nextIssues)
  staleBacklog  = @(Norm $staleIssues)
  puntedFrom    = $puntedFrom
  reports       = $reports
  sprintHistory = $sprintHistory
} | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $DIR '.s24-pull.json') -Encoding UTF8

Write-Output "wrote $(Join-Path $DIR '.s24-pull.json')"
