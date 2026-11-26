# Builds poker-incident-sprint-dashboard.html from .incidents.json
# (written by pull-incidents.ps1) plus the ServiceNow no-Jira snapshot in
# build-com-dashboard.ps1.
#
# Done-in-sprint rule: CLOSED and ASSIGNED TO a .COM sprint. Nothing is
# credited to a sprint on the strength of its close date.

$ErrorActionPreference = 'Stop'
$DIR  = $PSScriptRoot
$OUT  = Join-Path (Split-Path $DIR -Parent) 'poker-incident-sprint-dashboard.html'
$DASH = "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\build-com-dashboard.ps1"

$d = Get-Content (Join-Path $DIR '.incidents.json') -Raw | ConvertFrom-Json
$curN = $d.currentSprint.n

function IsCom($r) { $r.comReason -eq 'team' -or $r.comReason -eq 'suggested' }

# In-sprint work is scoped by sprint membership, not Assigned Team: a ticket in
# a .COM sprint is .COM work by definition, whatever the team field says.
$done      = @($d.done)
$cancelled = @($d.cancelled)
$stillOpen = @($d.stillOpen | Where-Object { $_.sprint -lt $curN })
$current   = @($d.current)
# Off-sprint and backlog have no sprint to go on, so Assigned Team decides.
$offAll    = @($d.offSprint | Where-Object { IsCom $_ })
$backlogAll= @($d.backlog   | Where-Object { IsCom $_ })
$backlog   = @($backlogAll | Where-Object { -not $_.plannedIn })
$planned   = @($backlogAll | Where-Object { $_.plannedIn })
$mismatch  = @(($d.offSprint + $d.backlog) | Where-Object { $_.comReason -eq 'mismatch' })
$exOther   = @(($d.offSprint + $d.backlog) | Where-Object { $_.comReason -eq '' }).Count

function Esc([string]$s) { if ($null -eq $s) { '' } else { $s.Replace('&','&amp;').Replace('<','&lt;').Replace('>','&gt;') } }
function JiraLink([string]$k) { "<a href='https://entain.atlassian.net/browse/$k'>$k</a>" }
function SnLink([string]$i) {
  if (-not $i) { '<span class="muted">-</span>' }
  else { "<a href='https://entain.service-now.com/nav_to.do?uri=incident.do?sysparm_query=number=$i'>$i</a>" }
}
function PriCell([string]$p) {
  switch ($p) {
    'P1' { "<span class='pill p3'>P1</span>" } 'P2' { "<span class='pill p3'>P2</span>" }
    'P3' { "<span class='pill p3'>P3</span>" } 'P4' { "<span class='pill p4'>P4</span>" }
    'P5' { "<span class='pill p5'>P5</span>" }
    default { "<span class='pill pu' title='No ServiceNow priority on record'>?</span>" }
  }
}
function StatusCell([string]$s) {
  $cls = switch -Regex ($s) {
    'Closed|Done|Resolved|Fix Applied' { 's-done' }
    'In Progress|Testing|Ready'        { 's-prog' }
    'On Hold|Blocked|Awaiting'         { 's-block' }
    default                            { 's-todo' }
  }
  "<span class='pill $cls'>$(Esc $s)</span>"
}
function TeamCell($r) {
  if ($r.team) { "<span class='team'>$(Esc $r.team)</span>" }
  else { "<span class='pill pu' title='No Assigned Team in Jira'>not set</span>" }
}
function DateShort($iso) { if (-not $iso) { '-' } else { ([datetime]::Parse($iso)).ToString('dd MMM yy') } }
function AgeDays($iso) { if (-not $iso) { 0 } else { [int]((Get-Date).ToUniversalTime() - [datetime]::Parse($iso).ToUniversalTime()).TotalDays } }
function AgeCell($iso) { $a = AgeDays $iso; if ($a -gt 180) { "<b style='color:#bf2600'>${a}d</b>" } else { "${a}d" } }
function PriRank([string]$p) { switch ($p) { 'P1' {1} 'P2' {2} 'P3' {3} 'P4' {4} 'P5' {5} default {9} } }

# --- ServiceNow rows with no Jira ticket ------------------------------------
$snRows = @()
$dashRaw = [IO.File]::ReadAllText($DASH)
$snBlock = [regex]::Match($dashRaw, '(?s)\$snOpsData = @\(.*?\r?\n\)').Value
foreach ($line in ($snBlock -split "`n")) {
  if ($line -notmatch '@\{\s*INC=') { continue }
  $g = { param($f) $m = [regex]::Match($line, $f + '\s*=\s*"([^"]*)"'); if ($m.Success) { $m.Groups[1].Value } else { '' } }
  $snRows += [pscustomobject]@{ inc=(& $g 'INC'); desc=(& $g 'Desc'); pri=(& $g 'Pri'); status=(& $g 'Status'); assignee=(& $g 'Assignee') }
}
$snAsOf = [regex]::Match($dashRaw, '\$snAsOf = "([^"]+)"').Groups[1].Value

$sprintMeta = @{}
foreach ($s in $d.sprints) { $sprintMeta["$($s.n)"] = $s }
$byS = $done | Group-Object sprint
$nums = @($byS | ForEach-Object { [int]$_.Name } | Sort-Object)

$sumRows = ''
foreach ($n in $nums) {
  $rows = @(($byS | Where-Object { [int]$_.Name -eq $n }).Group)
  $meta = $sprintMeta["$n"]
  $p3 = @($rows | Where-Object { $_.pri -eq 'P3' }).Count
  $rep = @($rows | Where-Object { $_.inReport }).Count
  $window = if ($meta -and $meta.start) { "$(DateShort $meta.start) &ndash; $(DateShort $meta.end)" } else { '-' }
  $p3c = if ($p3) { "<b style='color:#bf2600'>$p3</b>" } else { '0' }
  $sumRows += "<tr><td class='key'><b>Sprint $n</b></td><td class='muted'>$window</td><td class='num'><b>$($rows.Count)</b></td><td class='num'>$p3c</td><td class='num'>$(@($rows | Where-Object { $_.pri -eq 'P4' }).Count)</td><td class='num'>$(@($rows | Where-Object { $_.pri -eq 'P5' }).Count)</td><td class='num'>$(@($rows | Where-Object { $_.pri -eq '-' }).Count)</td><td class='num'>$rep</td></tr>`n"
}

$detail = ''
foreach ($n in ($nums | Sort-Object -Descending)) {
  $rows = @(($byS | Where-Object { [int]$_.Name -eq $n }).Group) | Sort-Object { PriRank $_.pri }, { $_.resolved }
  $meta = $sprintMeta["$n"]
  $window = if ($meta -and $meta.start) { "$(DateShort $meta.start) &ndash; $(DateShort $meta.end)" } else { 'dates not recorded' }
  $p3 = @($rows | Where-Object { $_.pri -eq 'P3' }).Count
  $p3txt = if ($p3) { " &middot; <b style='color:#bf2600'>$p3 P3</b>" } else { '' }
  $detail += "<div class='panel'><h3><span>Sprint $n <span class='muted'>$window</span></span><span class='meta'>$($rows.Count) closed$p3txt</span></h3><table><thead><tr><th class='w1'>SN Pri</th><th class='w2'>Incident</th><th class='w2'>Jira</th><th class='w2'>Type</th><th>Description</th><th class='w3'>Assignee</th><th class='w3'>Assigned Team</th><th class='w2'>Closed</th><th class='w2'>In report</th></tr></thead><tbody>`n"
  foreach ($r in $rows) {
    $rep = if ($r.inReport) { "<span class='pill s-done'>yes</span>" } else { "<span class='pill s-block' title='A member of this sprint but not in its completed bucket, so it closed after the sprint ended'>closed later</span>" }
    $multi = if (@($r.sprintsOn).Count -gt 1) { " <span class='pill pu' title='Also in sprints $((@($r.sprintsOn) | Sort-Object) -join ', ')'>$(@($r.sprintsOn).Count) sprints</span>" } else { '' }
    $detail += "<tr><td>$(PriCell $r.pri)</td><td class='key'>$(SnLink $r.inc)</td><td class='key'>$(JiraLink $r.key)$multi</td><td class='muted'>$(Esc $r.type)</td><td>$(Esc $r.summary)</td><td>$(Esc $r.assignee)</td><td>$(TeamCell $r)</td><td class='muted'>$(DateShort $r.resolved)</td><td>$rep</td></tr>`n"
  }
  $detail += "</tbody></table></div>`n"
}

function Rows($set, [string]$mode) {
  $out = ''
  foreach ($r in $set) {
    $mid = switch ($mode) {
      'status'  { "<td>$(StatusCell $r.status)</td>" }
      'closed'  { "<td class='muted'>$(DateShort $r.resolved)</td>" }
      'planned' { "<td>$(StatusCell $r.status)</td><td class='key'><span class='pill s-prog'>Sprint $($r.plannedIn)</span></td>" }
      'sprint'  { "<td>$(StatusCell $r.status)</td><td class='key'>Sprint $($r.sprint)</td>" }
    }
    $out += "<tr><td>$(PriCell $r.pri)</td><td class='key'>$(SnLink $r.inc)</td><td class='key'>$(JiraLink $r.key)</td><td>$(Esc $r.summary)</td>$mid<td>$(Esc $r.assignee)</td><td>$(TeamCell $r)</td><td class='num'>$(AgeCell $r.created)</td></tr>`n"
  }
  $out
}
$curRows = Rows ($current | Sort-Object { PriRank $_.pri }) 'status'
if (-not $curRows) { $curRows = "<tr><td colspan='8' class='none'>No incidents on the current sprint board.</td></tr>" }
$blRows  = Rows ($backlog | Sort-Object { PriRank $_.pri }, { - (AgeDays $_.created) }) 'status'
$plRows  = Rows ($planned | Sort-Object { PriRank $_.pri }) 'planned'
if (-not $plRows) { $plRows = "<tr><td colspan='9' class='none'>Nothing parked in a later sprint.</td></tr>" }
$offRows = Rows ($offAll | Sort-Object { $_.resolved } -Descending) 'closed'
$soRows  = Rows ($stillOpen | Sort-Object sprint) 'sprint'
if (-not $soRows) { $soRows = "<tr><td colspan='9' class='none'>Nothing left behind in an earlier sprint.</td></tr>" }
$caRows  = Rows ($cancelled | Sort-Object sprint) 'sprint'
if (-not $caRows) { $caRows = "<tr><td colspan='9' class='none'>None.</td></tr>" }

$snBacklogRows = ''
foreach ($r in ($snRows | Sort-Object { PriRank $_.pri })) {
  $snBacklogRows += "<tr><td>$(PriCell $r.pri)</td><td class='key'>$(SnLink $r.inc)</td><td class='key'><span style='color:#bf2600;font-weight:700'>No Jira</span></td><td>$(Esc $r.desc)</td><td>$(StatusCell $r.status)</td><td>$(Esc $r.assignee)</td><td><span class='muted'>-</span></td><td class='num'>-</td></tr>`n"
}
$misRows = ''
foreach ($r in ($mismatch | Sort-Object key)) {
  $misRows += "<li>$(JiraLink $r.key) <b>$(Esc $r.inc)</b> &mdash; $(Esc $r.summary) <span class='muted'>(team says .COM, title points at $(Esc $r.suggested))</span></li>`n"
}

# off-sprint closures by month: shows this is a historical pattern, not current
$offByMonth = $offAll | Where-Object { $_.resolved } | Group-Object { ([datetime]::Parse($_.resolved)).ToString('yyyy-MM') } | Sort-Object Name -Descending
$offTrend = ($offByMonth | Select-Object -First 8 | ForEach-Object { "$($_.Name): <b>$($_.Count)</b>" }) -join ' &nbsp;&middot;&nbsp; '
$cut30 = (Get-Date).AddDays(-30)
$recentIn  = @($done   | Where-Object { $_.resolved -and [datetime]::Parse($_.resolved) -gt $cut30 }).Count
$recentOff = @($offAll | Where-Object { $_.resolved -and [datetime]::Parse($_.resolved) -gt $cut30 }).Count

$totDone = $done.Count
$totP3 = @($done | Where-Object { $_.pri -eq 'P3' }).Count
$totRep = @($done | Where-Object { $_.inReport }).Count
$unk = @($done + $offAll | Where-Object { $_.pri -eq '-' }).Count
$blP3 = @($backlog | Where-Object { $_.pri -eq 'P3' }).Count
$blP4 = @($backlog | Where-Object { $_.pri -eq 'P4' }).Count
$blP5 = @($backlog | Where-Object { $_.pri -eq 'P5' }).Count
$blTeam = @($backlog | Where-Object { $_.comReason -eq 'team' }).Count
$blSug = @($backlog | Where-Object { $_.comReason -eq 'suggested' }).Count
$snP3 = @($snRows | Where-Object { $_.pri -eq 'P3' }).Count
$oldest = if ($backlog.Count) { AgeDays (($backlog | Sort-Object { AgeDays $_.created } -Descending)[0]).created } else { 0 }
$pulled = ([datetime]::Parse($d.pulledAt)).ToString('dd MMM yyyy HH:mm')
$firstN = if ($nums.Count) { $nums[0] } else { 0 }
$lastN  = if ($nums.Count) { $nums[-1] } else { 0 }

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Poker .COM &mdash; Incident Sprint History &amp; Backlog</title>
<style>
  :root { --bg:#f4f5f7; --panel:#fff; --ink:#172b4d; --soft:#5e6c84; --line:#dfe1e6; --accent:#0052cc;
    --todo-bg:#dfe1e6; --todo-ink:#42526e; --prog-bg:#fff0b3; --prog-ink:#7f5f01;
    --done-bg:#d3f1e0; --done-ink:#006644; --block-bg:#ffebe6; --block-ink:#bf2600; }
  * { box-sizing:border-box; }
  body { margin:0; padding:24px; background:var(--bg); color:var(--ink);
         font:14px/1.5 -apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; }
  .wrap { max-width:1540px; margin:0 auto; }
  h1 { font-size:24px; margin:0 0 4px; }
  .sub { color:var(--soft); font-size:13px; margin:0 0 18px; }
  .cards { display:flex; flex-wrap:wrap; gap:12px; margin:18px 0; }
  .card { background:var(--panel); border:1px solid var(--line); border-radius:6px; padding:12px 16px; min-width:148px; }
  .card .n { font-size:26px; font-weight:600; }
  .card .l { color:var(--soft); font-size:12px; text-transform:uppercase; letter-spacing:.04em; }
  .tabs { display:flex; gap:4px; border-bottom:2px solid var(--line); margin:18px 0 0; flex-wrap:wrap; }
  .tab { padding:10px 18px; cursor:pointer; border:1px solid transparent; border-bottom:none;
         border-radius:6px 6px 0 0; font-weight:600; color:var(--soft); user-select:none; }
  .tab:hover { background:#eceef1; }
  .tab.on { background:var(--panel); border-color:var(--line); color:var(--ink); margin-bottom:-2px; }
  .page { display:none; padding-top:20px; }
  .page.on { display:block; }
  h2 { font-size:18px; margin:0 0 4px; padding-bottom:8px; border-bottom:2px solid var(--ink); }
  .hint { color:var(--soft); font-size:13px; margin:6px 0 14px; }
  .note { background:#fffae6; border-left:4px solid #ffc400; padding:10px 14px; border-radius:4px; font-size:13px; margin:0 0 16px; }
  .note ul { margin:8px 0 0 18px; padding:0; } .note li { margin:2px 0; }
  table { width:100%; border-collapse:collapse; background:var(--panel); }
  th,td { padding:8px 12px; text-align:left; vertical-align:top; border-bottom:1px solid var(--line); }
  thead th { font-size:11px; text-transform:uppercase; letter-spacing:.05em; color:var(--soft); background:#fafbfc; }
  tbody tr:last-child td { border-bottom:none; }
  tbody tr:hover { background:#f7f8f9; }
  td.key { white-space:nowrap; font-variant-numeric:tabular-nums; }
  td.num, th.num { text-align:right; white-space:nowrap; font-variant-numeric:tabular-nums; }
  tfoot td { font-weight:600; background:#fafbfc; border-top:2px solid var(--line); }
  .w1 { width:62px; } .w2 { width:106px; } .w3 { width:160px; }
  a { color:var(--accent); font-weight:600; text-decoration:none; }
  a:hover { text-decoration:underline; }
  .pill { display:inline-block; padding:2px 8px; border-radius:10px; font-size:12px; font-weight:600; white-space:nowrap; }
  .p3 { background:#ffebe6; color:#bf2600; } .p4 { background:#deebff; color:#0747a6; }
  .p5 { background:var(--todo-bg); color:var(--todo-ink); } .pu { background:#f0f1f3; color:#97a0af; }
  .s-todo { background:var(--todo-bg); color:var(--todo-ink); }
  .s-prog { background:var(--prog-bg); color:var(--prog-ink); }
  .s-done { background:var(--done-bg); color:var(--done-ink); }
  .s-block { background:var(--block-bg); color:var(--block-ink); }
  .muted { color:var(--soft); } .team { color:#006644; font-size:12px; }
  .none { color:var(--soft); font-style:italic; text-align:center; padding:16px; }
  .panel { background:var(--panel); border:1px solid var(--line); border-radius:6px; margin-bottom:16px; overflow:hidden; }
  .panel > h3 { margin:0; padding:10px 14px; background:#fafbfc; border-bottom:1px solid var(--line);
                font-size:14px; display:flex; justify-content:space-between; gap:12px; }
  .panel > h3 .meta { color:var(--soft); font-weight:400; }
  footer { margin-top:36px; padding-top:14px; border-top:1px solid var(--line); color:var(--soft); font-size:12px; }
  code { background:#f0f1f3; padding:1px 5px; border-radius:3px; font-size:12px; }
</style>
</head>
<body>
<div class="wrap">

<h1>Poker .COM &mdash; Incident Sprint History &amp; Backlog</h1>
<p class="sub">
  <b>Done in a sprint means closed AND assigned to that .COM sprint.</b> A close date is never used to credit a sprint.
  An incident is any ticket of type Incident or any ticket carrying an INC number, so incident-driven bugs and stories count too.
  Priority is <b>ServiceNow P1&ndash;P5</b>; Jira priority is a separate scale and is never used.
  <br>Sprint contents come from the Jira agile sprint API, the same source as the .COM Overview's Previous Sprint INCs tab.
  Off-sprint and backlog sections are scoped by Assigned Team <code>POK&gt;.com Poker</code> (or no team and no US/iPoker keyword); $exOther other-squad incidents and $($mismatch.Count) misclassified ones are excluded.
  <br>Live Jira data pulled $pulled UTC. ServiceNow no-Jira snapshot as of $snAsOf.
</p>

<div class="cards">
  <div class="card"><div class="n">$totDone</div><div class="l">Closed in a sprint</div></div>
  <div class="card"><div class="n">$totP3</div><div class="l">P3 closed in sprint</div></div>
  <div class="card"><div class="n">$($current.Count)</div><div class="l">On sprint $curN</div></div>
  <div class="card"><div class="n">$($backlog.Count)</div><div class="l">Backlog, unpicked</div></div>
  <div class="card"><div class="n">$($planned.Count)</div><div class="l">Parked in a later sprint</div></div>
  <div class="card"><div class="n">$($offAll.Count)</div><div class="l">Closed off-sprint, all time</div></div>
  <div class="card"><div class="n">$recentIn / $recentOff</div><div class="l">Last 30d: in sprint / off</div></div>
  <div class="card"><div class="n">$($snRows.Count)</div><div class="l">ServiceNow, no Jira</div></div>
  <div class="card"><div class="n">$oldest</div><div class="l">Oldest unpicked, days</div></div>
</div>

<div class="tabs">
  <div class="tab on" onclick="go('t1',this)">&#x2705; Closed in Sprint</div>
  <div class="tab" onclick="go('t2',this)">&#x1F3AF; Current Sprint $curN</div>
  <div class="tab" onclick="go('t3',this)">&#x1F4CB; Backlog by Priority</div>
  <div class="tab" onclick="go('t4',this)">&#x1F4E4; Closed Outside a Sprint</div>
</div>

<!-- TAB 1 -->
<div class="page on" id="t1">
  <h2>Incidents closed in each .COM sprint</h2>
  <p class="hint">
    Closed and assigned to that sprint: <b>$totDone</b> incidents across sprints $firstN&ndash;$lastN, of which $totRep sit in their sprint's own completed bucket.
    The rest were in the sprint but closed after it ended, marked <span class="pill s-block">closed later</span>.
    Where a ticket passed through several sprints it is credited to the last one, with a tag showing how many it touched.
    Sprints missing from the table held no incidents at all, Sprint 23 among them.
  </p>
  $(if ($unk) { "<div class='note'><b>$unk</b> older incidents have no ServiceNow priority on record and show <span class='pill pu'>?</span> rather than a guessed value. Jira priority is never substituted.</div>" })
  <table>
    <thead><tr><th class="w2">Sprint</th><th class="w3">Window</th><th class="num">Closed</th><th class="num">P3</th><th class="num">P4</th><th class="num">P5</th><th class="num">?</th><th class="num">In report</th></tr></thead>
    <tbody>
$sumRows
    </tbody>
    <tfoot><tr><td colspan="2">Total</td><td class="num">$totDone</td><td class="num">$totP3</td><td class="num">$(@($done | Where-Object { $_.pri -eq 'P4' }).Count)</td><td class="num">$(@($done | Where-Object { $_.pri -eq 'P5' }).Count)</td><td class="num">$(@($done | Where-Object { $_.pri -eq '-' }).Count)</td><td class="num">$totRep</td></tr></tfoot>
  </table>

  <h2 style="margin-top:28px">Sprint by sprint, newest first</h2>
  <p class="hint">Highest ServiceNow priority first within each sprint.</p>
$detail

  <h2 style="margin-top:28px">Left behind in an earlier sprint</h2>
  <p class="hint">Assigned to a sprint before sprint $curN and still not closed, so they count for no sprint at all.</p>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Status</th><th class="w2">Sprint</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$soRows
    </tbody>
  </table>

  <h2 style="margin-top:28px">Cancelled inside a sprint</h2>
  <p class="hint">Picked up in a sprint, then closed without a fix. Not counted as delivered.</p>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Status</th><th class="w2">Sprint</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$caRows
    </tbody>
  </table>
</div>

<!-- TAB 2 -->
<div class="page" id="t2">
  <h2>Incidents on $($d.currentSprint.name)</h2>
  <p class="hint">On the sprint $curN board now (sprint state: $($d.currentSprint.state)). These count for sprint $curN only once they are closed.</p>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Status</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$curRows
    </tbody>
  </table>
</div>

<!-- TAB 3 -->
<div class="page" id="t3">
  <h2>Unpicked .COM incident backlog &mdash; priority order</h2>
  <p class="hint">
    Open .COM incidents in no sprint at all: <b>$($backlog.Count)</b>. ServiceNow priority first, then oldest first; over 180 days flagged.
    $blP3 P3, $blP4 P4, $blP5 P5. $blTeam carry <code>POK&gt;.com Poker</code>, $blSug have no team and no US/iPoker keyword.
  </p>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Status</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$blRows
    </tbody>
    <tfoot><tr><td colspan="7">Unpicked open incidents</td><td class="num">$($backlog.Count)</td></tr></tfoot>
  </table>

  <h2 style="margin-top:28px">Already parked in a later sprint</h2>
  <p class="hint">Planned rather than unpicked: open and sitting in a sprint after sprint $curN.</p>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Status</th><th class="w2">Planned</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$plRows
    </tbody>
  </table>

  <h2 style="margin-top:28px">Also unpicked: ServiceNow incidents with no Jira ticket</h2>
  <p class="hint">From the hand-maintained cross-check ($snAsOf). No POK ticket exists, so no Jira-driven report sees them, including the backlog above. $snP3 are P3.</p>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Status</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$snBacklogRows
    </tbody>
    <tfoot><tr><td colspan="7">ServiceNow incidents with no Jira ticket</td><td class="num">$($snRows.Count)</td></tr></tfoot>
  </table>
  $(if ($misRows) { "<div class='note' style='margin-top:16px'><b>Excluded as misclassified</b> &mdash; Assigned Team says <code>POK&gt;.com Poker</code> but the title names another market:<ul>$misRows</ul></div>" })
</div>

<!-- TAB 4 -->
<div class="page" id="t4">
  <h2>Closed without ever being in a sprint</h2>
  <p class="hint">
    $($offAll.Count) .COM incidents closed with no .COM sprint membership, newest first. They count for no sprint, by your rule.
  </p>
  <div class="note">
    <b>This is a historical pattern, not current practice.</b> Closures by month: $offTrend.
    It stopped around July 2026: in the last 30 days $recentIn incidents closed inside a sprint against $recentOff outside one.
    The large early-2026 numbers are what would inflate any sprint history built from close dates instead of sprint membership.
  </div>
  <table>
    <thead><tr><th class="w1">SN Pri</th><th class="w2">Incident</th><th class="w2">Jira</th><th>Description</th><th class="w3">Closed</th><th class="w3">Assignee</th><th class="w3">Assigned Team</th><th class="num">Age</th></tr></thead>
    <tbody>
$offRows
    </tbody>
    <tfoot><tr><td colspan="7">Closed outside any sprint</td><td class="num">$($offAll.Count)</td></tr></tfoot>
  </table>
</div>

<footer>
  <p>
    Generated $pulled UTC from Entain Jira Cloud (project POK, board 520 sprint and sprint-report APIs) and the ServiceNow snapshot in <code>build-com-dashboard.ps1</code>.
    Sprint credit requires sprint membership plus a closed status. Close date is the status-category change into Done, because POK incidents never carry a resolution date.
    Rebuild: <code>.sprint-refresh\pull-incidents.ps1</code> then <code>.sprint-refresh\build-incident-dashboard.ps1</code>.
  </p>
</footer>

</div>
<script>
function go(id, el) {
  var i, pages = document.querySelectorAll('.page'), tabs = document.querySelectorAll('.tab');
  for (i = 0; i < pages.length; i++) { pages[i].classList.remove('on'); }
  for (i = 0; i < tabs.length; i++) { tabs[i].classList.remove('on'); }
  document.getElementById(id).classList.add('on');
  el.classList.add('on');
}
</script>
</body>
</html>
"@

[IO.File]::WriteAllText($OUT, $html, (New-Object System.Text.UTF8Encoding $false))
Write-Output "wrote $OUT ($([math]::Round((Get-Item $OUT).Length/1kb,1)) kb)"
Write-Output "done=$totDone (inReport=$totRep, P3=$totP3) current=$($current.Count) backlog=$($backlog.Count) planned=$($planned.Count) offSprint=$($offAll.Count) stillOpen=$($stillOpen.Count) cancelled=$($cancelled.Count)"
