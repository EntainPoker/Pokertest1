# Handover — Wire Live ServiceNow Pull into Daily Poker Incident Report

Last updated: 4 Sep 2026. Purpose: let a fresh chat resume without re-learning context.

## The goal (current task)
Make the daily report script `build-report.ps1` pull **live from BOTH Jira and ServiceNow**.
Jira live pull already works. The **"ServiceNow Unassigned Incidents (No Jira Ticket)"** section
currently renders from a **static snapshot** (21 INCs) baked into the script. We want it to
auto-refresh daily like the Jira data does.

## Where everything lives
- Script: `C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\Kiro Incident Reports\build-report.ps1` (~653 lines, syntax-valid)
- Output HTML: `...\Kiro Incident Reports\poker-incident-report.html` (live, shared via OneDrive link)
- Jira token: `...\Kiro Incident Reports\token.txt` (read at runtime, not hardcoded)
- Scheduled task: `PokerIncidentReport` runs `run-report.cmd` daily at **10:45** (logged-on only)
- MCP config (user-level, both servers connected): `C:\Users\Lloyd.Watts2\.kiro\settings\mcp.json`
  - Contains `Jira-Cloud` + `servicenow-mcp-aws-prod`. Agent CANNOT edit this file (kiro-scope deny); user edits manually.

## Editing gotcha (IMPORTANT)
The `Kiro Incident Reports` folder is OUTSIDE the workspace root. Editing files there with the
**edit tool triggers a cosmetic ENOENT snapshot error** (`mkdir ...snapshots...`). Edits still save,
but to avoid noise: **edit those files via the terminal** (Get-Content / Set-Content / here-strings),
not the edit tool. This handover file is INSIDE the workspace so it's safe to edit normally.

## What is DONE
- ServiceNow MCP connected + tested (auth resolves as Lloyd Watts2 via the gateway).
- Identified all Poker INCs via assignment group `LO-Poker (LO-POK)`.
- Found the 21 INCs with NO Jira key and built a static section in `build-report.ps1`.
- Ran the script successfully; verified the section renders: 21 red "No Jira" badges, dedup works,
  P3/P4/P5 present, two sub-headers (Operational vs Security-vuln) correct.
- `$SERVICENOW_ENABLED = $false` flag exists at config (line ~14) — still false (static mode).

## The BLOCKER (why the task is paused)
The scheduled script runs **headless** — no Kiro, no MCP gateway. It must hit ServiceNow's REST
Table API directly with its own credential (same pattern as Jira's `token.txt`). Before writing
`Invoke-ServiceNowSearch` I need from the user:

1. **Which ServiceNow REST auth method is available?**
   - Basic auth (username + password), OR
   - OAuth client credentials (client_id + client_secret), OR
   - API key / bearer token.
2. **Is direct REST to `https://entain.service-now.com` permitted from this machine?**
   (MCP routes via `servicenow.mcp-prod.aws.entain`; a headless script hits the instance directly.
   If Entain blocks direct REST — VPN/IP allowlist/gateway-only — basic auth won't help.)
   Quick check: browsing to
   `https://entain.service-now.com/api/now/table/incident` while logged in should return JSON,
   not a login redirect.

DO NOT guess the auth method — a wrong guess fails silently at 10:45 daily (the exact failure
mode we hardened Jira against with the fail-fast guard).

## Next steps (once auth is known)
1. Create `servicenow-secret.txt` (or `servicenow-token.txt`) beside the script — same read pattern as `token.txt`.
2. Write `Invoke-ServiceNowSearch` calling `GET /api/now/table/incident` with the auth.
3. Query: `assignment_group.name=LO-Poker (LO-POK)^active=true`
   Fields: `number, short_description, priority, state, assigned_to, assignment_group, subcategory, u_business_service, comments_and_work_notes`.
4. Parse the POK key from `comments_and_work_notes` (format: "Jira Incident created: POK-XXXXX").
   Note: `u_jira_issue_id` and `u_external_reference` are BOTH empty — key only lives in work notes.
5. Cross-reference against the dashboard's Jira INC set; only show INCs NOT already on the dashboard.
6. Set `$SERVICENOW_ENABLED = $true`; replace static `$snOpsData`/`$snSecData` with the live pull.
7. **Fail-safe**: if the SN call errors or returns 0, fall back to the static snapshot so the report
   never breaks (matches the existing fail-fast philosophy).
8. Run script, verify the section, edit via terminal (not edit tool) to avoid ENOENT.

## Script anchors (for the implementer)
- Config: `$JIRA_BASE_URL`, `$JIRA_EMAIL`, `token.txt` read, `$SERVICENOW_ENABLED = $false` (line ~14).
- Global `$headers`/`$auth` defined near config (sprint/agile calls run OUTSIDE `Invoke-JiraSearch` — keep them global).
- Static SN vars already in script: `$snAsOf`, `$snTableHeader`, `$snOpsData` (7 rows), `$snSecData` (14 rows),
  `$snOpsRows`, `$snSecRows`, `$snOpsCount`, `$snSecCount`, `$snTotal`. Inserted before `$html = @"`.
- Table header: `$tableHeader` (12 cols). Unassigned red style: `<span style='color:#dc3545;font-weight:700'>TEXT?</span>`.
- CSS: `.ch-sn{background:#d35400}`, `.placeholder{...}`.
- Syntax check: `[System.Management.Automation.Language.Parser]::ParseFile("build-report.ps1",[ref]$null,[ref]$null)`.

## The 21 no-Jira INCs (verified in rendered HTML)
Operational (7): INC2490533 (VIP tables/Optibet/P5/Sampath Kumar Koninti), INC2487504 (Danske Spil EOD/P3/Naupada Kishan Patnaik),
INC2481132 (whitepages/P5/Unassigned), INC2479010 (hand replays pp_TrishaM90/P5/Unassigned),
INC2485319 (2-step verif/P5/Ramesh Sriramula), INC2449740 (player notes pp_MaNogueira23/P5/Sampath),
INC2318759 (200 NL tables/P4/Naupada).
Security-vuln (14, all Unassigned): INC2480692, INC2485856, INC2485889, INC2485819, INC2485828, INC2485845,
INC2485881, INC2485812, INC2485799, INC2485783, INC2485869, INC2485766, INC2485697, INC2333312.
Example INC2476932 (Sampath, HAS POK-44242) correctly NOT shown in SN section (dedup works).
