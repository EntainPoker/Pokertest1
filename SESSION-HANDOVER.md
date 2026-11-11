# Session Handover — Poker .COM Dashboards (as of 9 Nov 2026)

Paste this into a new chat to restore context. The steering file `.kiro\steering\poker-incident-report.md` also loads automatically and holds the detailed runbook.

## Who / how to work with me
- I'm Lloyd Watts2, PM for the Entain Poker .COM squad. I'm non-technical, so keep answers short and plain.
- **Verify, don't guess.** Check claims in Jira or ServiceNow before stating them. I've been annoyed before by mislabelled people and assumptions presented as fact.
- At the end of any task, give me a clickable file:/// link to the output.

## Standing rules (do not break)
1. **P-levels (P1–P5) come from ServiceNow ONLY.** Never map a Jira priority to one (High ≠ P2, Medium ≠ P3). If the P-level is unknown, show `-`.
2. **Mahesh Eerla and Goutham Pogaku have moved to iPoker.** Exclude them from .COM P3 counts and squad lists. Flag any .COM tickets still assigned to Goutham for reassignment.
3. **Updates must not touch the Q4 Overview and Q4 Roadmap tabs** of the .COM Overview.
4. **Avg P3 Raised** counts from Sprint 7 onward (currently 16 P3s ÷ 15 sprints = 1.1). Each P3 belongs to the sprint it was raised in (ServiceNow opened date). P3s in the running sprint count only once that sprint closes.
5. **Never hardcode the Jira token.** Scripts read it from `token.txt`.

## Jira / ServiceNow technical facts
- Jira host: **https://entain.atlassian.net** (NOT entaingroup.atlassian.net, which gives a false 401 or empty results). User: `lloyd.watts2@entaingroup.com`.
- Token: `Desktop\Kiro Incident Reports\token.txt`. Last replaced 6 Nov, using the `JIRA_API_TOKEN` value from `~/.kiro/settings/mcp.json`. The `=` near the end of the token is valid.
- Search endpoint: `POST /rest/api/3/search/jql`, paginated via `nextPageToken`.
- Fields: SP = `customfield_10042`, Sprint = `customfield_10020`, Assigned Team = `customfield_10449`, indicative end = `customfield_10452`.
- Boards: .COM = 520, US = 526, iPoker = 517.
- .COM sprint IDs: S20 = 48690, S21 = 51933, **S22 = 51934** (28 Oct – 10 Nov 15:04 UTC), S23 = 52226, S24 = 52227.
- Sprint report: `GET /rest/greenhopper/1.0/rapid/charts/sprintreport?rapidViewId=520&sprintId=<id>`.
- **ServiceNow** is reachable only through the MCP inside chat (`get_incident_by_number`, `list_incidents`). It can't be used from scripts because there's no API login (servicenow-secret.txt is missing). ServiceNow data gets refreshed manually in chat.
- **Confluence:** the agent can't create pages. It produces paste-ready HTML using Confluence palette colours inline.

## Working gotchas
- Multi-line PowerShell commands get swallowed. Write a `.ps1` file and run it with `powershell -ExecutionPolicy Bypass -File`.
- Files in `Kiro Incident Reports` sit outside the workspace, so the edit tool often fails there ("Failed to save" or ENOENT snapshot). Patch them with PowerShell scripts instead, using exact-match replace checks and writing CRLF, UTF-8 without BOM.
- In the Jira changelog, read `toString` via `$it.psobject.Properties["toString"].Value`.
- Delete temp `_*.ps1` / `_*.txt` files when finished.

## Dashboards & where they live
### 1. Poker .COM Overview (self-updating daily)
- Location: `Desktop\Kiro Incident Reports\`. Generator `build-com-dashboard.ps1` writes `poker-com-overview.html` and `backup poker-com-overview.html`.
- Scheduled task **PokerComOverview** runs daily at **11:30** via `run-com-dashboard.cmd`. That runs build-squad-sp.ps1 → build-epic-remaining.ps1 → build-com-dashboard.ps1, then copies the backup.
- Sprint discovery is live (`$comBoardSprints`, `$lastClosedN`, `$currentSprintN`).
- ServiceNow data (`$snOpsData`) is hand-maintained. Last cross-check was 9 Nov: no mismatches.
- The Avg P3 box has a clickable per-sprint drop-down.
- Last full refresh: 9 Nov 17:02.

### 2. Poker Incident Report
- `Kiro Incident Reports\build-report.ps1` writes `poker-incident-report.html`.
- Scheduled task **PokerIncidentReport** runs daily at 10:45.
- Has a fail-fast guard: if 0 incidents come back, the old report stays and the run is logged as FAILED.

### 3. JDK Epic Dashboard
- Pipeline, run in `PartyPoker NEW\.jdk-refresh\`: `pull-live.ps1` → `node refresh-from-live.js` → `node build.js` → `node build-confluence.js`.
- Outputs (workspace root): `poker-jdk-epic-dashboard.html` and `poker-jdk-epic-dashboard-confluence.html`.
- Last refresh 9 Nov 11:24: 766 tickets, 88 epics, 687 children, 1014 SP.

### 4. Active Poker Labels
- `PartyPoker NEW\active-poker-labels-dashboard.html` has .COM, iPoker and US sections.
- `PartyPoker NEW\poker-label-matrix-confluence.html` is the Confluence paste version.
- Changes already made: added PartyPoker.com Brazil and ladbrokes.be; removed dankespil and crystalbet.

### 5. Sprint planning dashboards (static HTML, no generator)
- `PartyPoker NEW\sprint-22-planning-dashboard.html` is the original.
- `PartyPoker NEW\sprint-23-planning-dashboard.html` was **built 9 Nov 17:34 and is DONE**. It's a static snapshot.
- **Format (keep this order for future sprints):**
  1. Review cards
  2. Committed at start
  3. Added mid-sprint, with dates
  4. Removed after start, with dates
  5. Older backlog (pulled out of a sprint, SP never credited)
  6. Outcome: Closed first, then Still open
  7. Next sprint planning: Carried over, then New tickets (pulled-out tickets plus manual adds)
  8. By person
- Use the Sprint report plus the Sprint-field changelog to sort committed, added and removed. Sort by status: Closed → Ready for Rollout → Testing → Fix In Progress → In Progress → Open. SP totals exclude unestimated tickets.

## Sprint 23 dashboard — key content
- **S22:**
  - Committed: 13 tickets, 36 pts.
  - Added: 4 tickets, 8 pts — POK-44488 (30 Oct), 46314 (created in-sprint 2 Nov), 46372 (6 Nov), and 46290 (moved from S23, 6 Nov).
  - Removed: 0.
- **As of 9 Nov:** 4 Closed (46163, 46210, 46257, 46290) = 5 pts. 13 still open = 39 pts.
- **Planned for S22 but never on the board:**
  - POK-44447 and POK-43442 were moved to S23 before the start.
  - POK-45293 and POK-45830 are still in the Refinement Bucket.
  - POK-45864 was cancelled (POK-46257 replaced it).
  - POK-44959, 46065 and 46169 closed in S21.
- **S23 candidates (11 items, 19 pts):**
  - Already in S23: 44447, 43442, 46260, 46259, 46120.
  - Never added to S22: 45293, 45830.
  - Manual adds: POK-46313, POK-43158, and INC2505773 + INC2501650 (both P3, no Jira yet).
- **Older backlog:** 13 tickets, 26 pts. POK-43665 is now closed and was dropped. 4 tickets are still assigned to Goutham (40962, 41359, 43979, 43984).
- **Possible follow-up:** after S22 closes on 10 Nov, re-pull the outcome and carry-over to see what closed on the final day.

## Open decisions (waiting on me)
1. **5 extra ServiceNow P3s** not counted in the average yet ("to confirm"): INC2500145, INC2501650, INC2505773, INC2505846, INC2514593.
2. **11 incidents closed in ServiceNow but still open in Jira**, still shown on the dashboard. Decide whether to remove them: INC2304477, INC2363448, INC2363803, INC2386192, INC2386870, INC2414689, INC2418972, INC2427095, INC2433820, INC2436710, INC2444249.
3. **Two new Mac login P4s** were flagged on 9 Nov: INC2534651 and INC2534559.

## Useful reference
- **DBA team** (verified in ServiceNow):
  - Venkata Ramana Sasanapuri (Database Engineering Manager)
  - Priyadarsini Rout (Database Engineer III)
  - Matthew Ross (Database Engineer II)
  - Head: Mark Hammond
- **ServiceNow incident link format:** `https://entain.service-now.com/nav_to.do?uri=incident.do?sysparm_query=number=INCxxxxxxx`
- **reCAPTCHA / security contacts:**
  - Sepideh Larimian (PPOS)
  - Uday (iOS, not POS)
  - Rahul Mengale (AppSec)
- **Wagering limits** are set at product level (per Kiran). CLS/SPO belongs to Sports.
