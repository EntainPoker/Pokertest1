$ErrorActionPreference = 'Stop'
$DIR = $PSScriptRoot
$token = (Get-Content "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\token.txt" -Raw).Trim()
$email = 'lloyd.watts2@entaingroup.com'
$b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$email`:$token"))
$headers = @{ Authorization = "Basic $b64"; Accept = "application/json"; "Content-Type" = "application/json" }
$jql = (Get-Content (Join-Path $DIR 'export-jql.txt') -Raw).Trim()
$fields = @("summary","status","assignee","issuetype","parent","duedate","customfield_10042","customfield_10451","customfield_10452")

$all = @()
$next = $null
$page = 0
do {
  $body = @{ jql = $jql; maxResults = 100; fields = $fields }
  if ($next) { $body.nextPageToken = $next }
  $resp = Invoke-RestMethod -Uri "https://entain.atlassian.net/rest/api/3/search/jql" -Method Post -Headers $headers -Body ($body | ConvertTo-Json -Compress)
  $all += $resp.issues
  $next = $resp.nextPageToken
  $page++
} while ($next)

# Fail-fast guard: never overwrite good data with an empty pull
if ($all.Count -lt 100) {
  Write-Error "ABORT: only $($all.Count) issues returned; leaving .live-pull.json untouched"
  exit 1
}

# Normalize to the shape refresh-from-live.js expects
$norm = foreach ($it in $all) {
  $f = $it.fields
  $type = $f.issuetype.name
  [pscustomobject]@{
    key      = $it.key
    type     = if ($type -eq 'Epic') { 'Epic' } else { $type }
    status   = $f.status.name
    assignee = if ($f.assignee) { $f.assignee.displayName } else { 'Unassigned' }
    sp       = $f.customfield_10042
    parent   = if ($f.parent) { $f.parent.key } else { '' }
    due      = if ($f.duedate) { $f.duedate } else { '' }
    indEnd   = if ($f.customfield_10452) { $f.customfield_10452 } else { '' }
    summary  = $f.summary
  }
}

$norm | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $DIR '.live-pull.json') -Encoding UTF8
Write-Output "pages=$page total=$($all.Count) normalized=$($norm.Count)"
