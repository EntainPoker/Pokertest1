# Clone the 11 KO Series - November 2026 stories (POK-45438) into the
# Winter Poker Championships Dec 2026 epic (POK-45439).
#
# Default is a DRY RUN: writes .winter-payloads.json and prints a preview.
# Pass -Create to actually create the issues in Jira.
param(
  [switch]$Create,
  [string]$FixVersionId = ''   # optional: Jira version id to set as Fix Version
)

$ErrorActionPreference = 'Stop'
$DIR    = $PSScriptRoot
$BASE   = 'https://entain.atlassian.net'
$EPIC   = 'POK-45439'          # Winter Poker Championships Dec 2026
$SOURCE = @('POK-46208','POK-46209','POK-46210','POK-46211','POK-46212','POK-46213','POK-46214','POK-46314','POK-46482','POK-46481','POK-46480')
$FIGMA  = 'https://www.figma.com/design/iieQctya9PLI6g7k1SQMHy/Winter-Online-Champions?node-id=7006-6'
$GOLIVE_TEXT = '8th Dec 2026'
$GOLIVE_DATE = '2026-12-08'
$SP_FIELD   = 'customfield_10042'
$TEAM_FIELD = 'customfield_10449'

$token = (Get-Content "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\token.txt" -Raw).Trim()
$email = 'lloyd.watts2@entaingroup.com'
$b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$email`:$token"))
$headers = @{ Authorization = "Basic $b64"; Accept = 'application/json'; 'Content-Type' = 'application/json' }

$me = Invoke-RestMethod -Uri "$BASE/rest/api/3/myself" -Headers $headers
Write-Output "auth OK as $($me.displayName); reporter = $($me.accountId)"

# Wording swap. Order matters: the longest, most specific patterns first, so
# "KO Series April" loses the month rather than leaving "Winter ... April".
function Convert-Wording([string]$s) {
  if (-not $s) { return $s }
  # Swap the Figma URL FIRST. The source URLs contain "KO_Series", so doing the
  # wording swap first puts spaces inside the URL and the match then stops short,
  # leaving half the old query string dangling after the new link.
  $s = [regex]::Replace($s, 'https://www\.figma\.com/design/[^\]\|\s]+', $FIGMA)
  # -creplace, not -replace: the default operator ignores case, so the
  # "KO SERIES" rule would otherwise shout every mixed-case mention too.
  $s = $s -creplace 'KO Series Nov 2026', 'Winter Poker Championship'
  $s = $s -creplace 'KO series Nov 2026', 'Winter Poker Championship'
  $s = $s -creplace 'KO Series April',    'Winter Poker Championship'
  $s = $s -creplace 'KO_Series',          'Winter Poker Championship'
  $s = $s -creplace 'KO SERIES',          'WINTER POKER CHAMPIONSHIP'
  $s = $s -creplace 'KO Series',          'Winter Poker Championship'
  $s = $s -creplace 'KO series',          'Winter Poker Championship'
  $s = $s -replace '17th Nov 2026', $GOLIVE_TEXT
  # Source spacing and indentation left as-is, so the copies read like the originals.
  $s
}

$payloads = @()
foreach ($key in $SOURCE) {
  $src = Invoke-RestMethod -Uri "$BASE/rest/api/2/issue/$key`?fields=summary,description,priority,assignee,$SP_FIELD,$TEAM_FIELD,duedate,issuetype" -Headers $headers
  $f = $src.fields

  $summary = Convert-Wording $f.summary
  $desc    = if ($f.description) { Convert-Wording $f.description } else { $summary }

  $fields = @{
    project     = @{ key = 'POK' }
    issuetype   = @{ name = 'Story' }
    parent      = @{ key = $EPIC }
    summary     = $summary
    description = $desc
    reporter    = @{ id = $me.accountId }
  }
  if ($f.priority)    { $fields.priority    = @{ id = $f.priority.id } }
  if ($f.assignee)    { $fields.assignee    = @{ id = $f.assignee.accountId } }
  if ($null -ne $f.$SP_FIELD) { $fields[$SP_FIELD] = $f.$SP_FIELD }
  if ($f.$TEAM_FIELD) { $fields[$TEAM_FIELD] = @{ value = $f.$TEAM_FIELD.value } }
  # Source due dates were the KO go-live; move them to the Winter go-live.
  if ($f.duedate)     { $fields.duedate     = $GOLIVE_DATE }
  if ($FixVersionId)  { $fields.fixVersions = @(@{ id = $FixVersionId }) }

  $payloads += [pscustomobject]@{
    source   = $key
    summary  = $summary
    assignee = $(if ($f.assignee) { $f.assignee.displayName } else { 'Unassigned' })
    priority = $f.priority.name
    sp       = $f.$SP_FIELD
    due      = $fields.duedate
    fields   = $fields
  }
}

$payloads | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $DIR '.winter-payloads.json') -Encoding UTF8

Write-Output ''
Write-Output ("{0,-10} {1,-9} {2,-4} {3,-24} {4,-12} {5}" -f 'SOURCE','PRIORITY','SP','ASSIGNEE','DUE','NEW SUMMARY')
foreach ($p in $payloads) {
  Write-Output ("{0,-10} {1,-9} {2,-4} {3,-24} {4,-12} {5}" -f $p.source, $p.priority, $p.sp, $p.assignee, $p.due, $p.summary)
}
Write-Output ''
Write-Output ("total story points: {0}" -f (($payloads | Measure-Object -Property sp -Sum).Sum))

if (-not $Create) {
  Write-Output ''
  Write-Output 'DRY RUN — nothing created. Re-run with -Create to create these 11 stories.'
  exit 0
}

Write-Output ''
# Idempotency guard: a summary already on the epic is never created again, so a
# retry after a partial failure cannot produce duplicates.
$existingBody = @{ jql = "parent = $EPIC"; maxResults = 100; fields = @('summary') } | ConvertTo-Json -Compress
$existing = (Invoke-RestMethod -Uri "$BASE/rest/api/3/search/jql" -Method Post -Headers $headers -Body $existingBody).issues
$existingSummaries = @($existing | ForEach-Object { $_.fields.summary.Trim() })
Write-Output "epic $EPIC already has $($existingSummaries.Count) children"

foreach ($p in $payloads) {
  if ($existingSummaries -contains $p.summary.Trim()) {
    Write-Output ("skipped (already on epic)  {0}" -f $p.summary)
    continue
  }
  $json = @{ fields = $p.fields } | ConvertTo-Json -Depth 8
  # The source text carries non-breaking spaces and en dashes. PowerShell 5.1
  # encodes a string body with the default codepage, which corrupts them and
  # Jira then rejects the request as malformed JSON. Send UTF-8 bytes instead.
  $bytes = [Text.Encoding]::UTF8.GetBytes($json)
  try {
    $new = Invoke-RestMethod -Uri "$BASE/rest/api/2/issue" -Method Post -Headers $headers -Body $bytes -ContentType 'application/json; charset=utf-8'
    Write-Output ("created {0}  <- {1}  {2}" -f $new.key, $p.source, $p.summary)
  } catch {
    Write-Output ("FAILED  <- {0}  {1}" -f $p.source, $p.summary)
    Write-Output ("  {0}" -f $_.ErrorDetails.Message)
  }
}
