# Poker Incident Report — Runbook & Memory

Persistent notes so we don't re-learn these the hard way. Last updated: 25 Sep 2026.

## What it is
A self-contained HTML dashboard of POK incidents, pulled live from Jira and written to a single HTML file. Four tabs: Incident Backlog, Current Sprint, Recently Closed, Cancelled.

## Where it lives (OUTSIDE the workspace)
- Folder: `C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\`
- `build-report.ps1` — the generator (live Jira pull + HTML template)
- `poker-incident-report.html` — the output (shared via OneDrive link; replacing the file preserves the link)
- `token.txt` — the Jira API token (read by the script; NOT hardcoded)
- `run-report.cmd` — wrapper the scheduled task calls
- `run-log.txt` — timestamped SUCCESS/FAILED line per run
- `INCIDENT_REPORT_SPEC.md` — full spec
- `build-report.ps1.bak` / `.bak2` — backups

## How to refresh manually
Run from that folder:
`powershell -ExecutionPolicy Bypass -File "build-report.ps1"`
It pulls live data and rewrites the HTML. Read-only against Jira.

## Daily auto-run
Windows Scheduled Task **`PokerIncidentReport`** runs `run-report.cmd` **daily at 10:45** (only when the user is logged on).
- Change time: `schtasks /Change /TN "PokerIncidentReport" /ST 08:30`
- Check next run: `schtasks /Query /TN "PokerIncidentReport" /FO LIST`
- Remove: `schtasks /Delete /TN "PokerIncidentReport" /F`

## Token rotation (the #1 cause of past breakage)
- Jira API tokens expire. When they do, the old behaviour was a SILENT overwrite with 0 incidents.
- Now: a **fail-fast guard** aborts and leaves the existing report untouched if 0 incidents are returned; `run-log.txt` records `FAILED`.
- To rotate: create a new token at https://id.atlassian.com/manage-profile/security/api-tokens (sign in as lloyd.watts2@entaingroup.com), then paste it into `token.txt`. No code editing needed. Set expiry to max (1 year) + calendar reminder.
- Note: the token in `.kiro/settings/mcp.json` is a PROXY credential (routes via Entain's MCP gateway) and does NOT work for direct REST/Basic auth — don't reuse it in the script.

## Priority: ServiceNow ONLY — NO Jira correlation (told twice; do not forget)
- Incident priority is **P1–P5** and comes from **ServiceNow only**. Jira priority is **Highest/High/Medium/Low/Lowest**. These are **two independent scales with NO correlation whatsoever.**
- **NEVER** derive a P-level from a Jira priority. "High" does **NOT** mean P2. "Medium" does **NOT** mean P3. There is no mapping — do not invent one.
- If an INC's P-level isn't known, leave it as `-` or take it from ServiceNow (`get_incident_by_number` → `priority`). Do not fall back to the Jira ticket's priority.
- **FIXED (24 Sep 2026):** `ConvertTo-PLevel` in `build-report.ps1` no longer maps Jira priority to P-levels. It now returns the P-level ONLY if the text already contains an explicit `P1`-`P5`, otherwise `-`. Do NOT reintroduce the `"High"{"P2"} "Medium"{"P3"}...` switch — that was the repeated bug (caused INC2363803 to wrongly show P2). If an INC's real P-level is known, add it to `$snPriByInc` (SN-priority override map, ~line 278).

## Gotchas already fixed (don't reintroduce)
1. **`$headers` scope** — the agile/sprint API calls run OUTSIDE `Invoke-JiraSearch`, so `$auth`/`$headers` are defined globally near the config. If sprints show empty, check this first.
2. **Cancelled incidents have `statusCategory = Done`** — so the Recently Closed query must include `AND status != Cancelled` to avoid double-counting; the Cancelled tab uses `status = Cancelled`.
3. **Sprint boards**: US Poker = 526, .COM Poker = 520, iPoker = 517. Active-sprint endpoint: `/rest/agile/1.0/board/{id}/sprint?state=active`.

## JDK Epic Dashboard — separate artifact + refresh pipeline
- **Output:** `poker-jdk-epic-dashboard.html` in the workspace root (`PartyPoker NEW`).
- **Generator lives in** `.jdk-refresh\`: `pull-live.ps1` (live Jira pull) → `refresh-from-live.js` (writes psv files) → `build.js` (rebuilds the HTML).
- **Refresh sequence** (run from `.jdk-refresh`):
  1. `powershell -ExecutionPolicy Bypass -File "pull-live.ps1"` — pulls all ~717 JDK tickets to `.live-pull.json` (read-only).
  2. `node refresh-from-live.js` — regenerates epics.psv, targets.psv, child-updates.psv, new-children.psv, summaries.psv, data-as-of.txt.
  3. `node build.js` — rebuilds `poker-jdk-epic-dashboard.html` (keeps a backup).

### CRITICAL — correct Jira host (the #1 cause of "auth failing")
- Direct REST/Basic auth MUST use **`https://entain.atlassian.net`** — the host from `JIRA_URL` in `~/.kiro/settings/mcp.json`.
- **`entaingroup.atlassian.net` is WRONG** and returns 401 on `/myself` and empty `{"issues":[]}` on search, which looks exactly like an expired/corrupted token but is NOT. If auth "fails", check the host FIRST before assuming the token is bad.
- The token (`ATATT…=<hex>`) legitimately contains an `=` near the end — that is part of the token, not corruption. Don't try to "fix" it.
- Same email as the incident report: `lloyd.watts2@entaingroup.com`. Endpoint: `POST /rest/api/3/search/jql` with `{jql,maxResults,fields}`, paginate via `nextPageToken`. `pull-live.ps1` already does this correctly and has a fail-fast guard (aborts if <100 issues).
- The `token.txt` used here is the SAME Jira API token as the incident report (Kiro Incident Reports folder). The MCP `JIRA_API_TOKEN` value in mcp.json is the same string but is a PROXY credential for the MCP gateway — for the *script* just read `token.txt`.
- SP field = `customfield_10042`; indicative end = `customfield_10452`.

### Pending SP rules
- Child-level orange Pending SP shows for every OPEN ticket that has SP.
- Epic-level Pending SP total shows ONLY for epics assigned to **Lloyd Watts2** or **Rajendra Prasad Kathera** (`isPendingOwner` in build.js) — not Neha/Shaik/others.

## Kiro checkpoint (ENOENT) errors
Editing files in the report folder with the edit tool triggers `ENOENT: no such file or directory, mkdir ...snapshots\...\c:\Users\...` — a Kiro snapshot bug because the folder is OUTSIDE the workspace. It's cosmetic (edits still save). To avoid it: edit these files via the terminal, or open `Kiro Incident Reports` as its own workspace folder.

## Categorisation (by Assigned Team `customfield_10449`)
`POK>US Poker` → US · `POK>iPoker` → iPoker · `POK>.com Poker` → .COM · null/other → Unassigned (with keyword-based suggested team). Risk level = weighted score, percentile-ranked.
