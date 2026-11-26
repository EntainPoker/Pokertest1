# Poker Incident Report — Runbook & Memory

Persistent notes so we don't re-learn these the hard way. Last updated: 28 Sep 2026.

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
  4. `node build-confluence.js` — writes `poker-jdk-epic-dashboard-confluence.html` (Confluence copy-paste version: same sections/epic tables, no child rows, inline Confluence-palette colours, text progress bars). Paste target: Confluence space INIPOK → page "Poker JDK Migration".

### CRITICAL — correct Jira host (the #1 cause of "auth failing")
- Direct REST/Basic auth MUST use **`https://entain.atlassian.net`** — the host from `JIRA_URL` in `~/.kiro/settings/mcp.json`.
- **`entaingroup.atlassian.net` is WRONG** and returns 401 on `/myself` and empty `{"issues":[]}` on search, which looks exactly like an expired/corrupted token but is NOT. If auth "fails", check the host FIRST before assuming the token is bad.
- The token (`ATATT…=<hex>`) legitimately contains an `=` near the end — that is part of the token, not corruption. Don't try to "fix" it.
- Same email as the incident report: `lloyd.watts2@entaingroup.com`. Endpoint: `POST /rest/api/3/search/jql` with `{jql,maxResults,fields}`, paginate via `nextPageToken`. `pull-live.ps1` already does this correctly and has a fail-fast guard (aborts if <100 issues).
- The `token.txt` used here is the SAME Jira API token as the incident report (Kiro Incident Reports folder). The MCP `JIRA_API_TOKEN` value in mcp.json is the same string but is a PROXY credential for the MCP gateway — for the *script* just read `token.txt`.
- SP field = `customfield_10042`; indicative end = `customfield_10452`.

### Epic moves / new epics (fixed 11 Nov 2026)
- build.js parses each epic's child list from the PREVIOUS HTML. It now **re-homes every child to its live parent** from `.live-pull.json` (step 2b), so tickets moved between epics in Jira move on the dashboard too. Dry-run: `node build.js --rehome-dry`; list moves: `--rehome-verbose`.
- **New epics are NOT auto-discovered**: the pull scope is the fixed key list in `export-jql.txt` (both the `key in (...)` AND `parent in (...)` lists). Add new JDK epic keys to BOTH lists. Added 11 Nov: POK-46416 (BKO), POK-46168, POK-46063. build.js creates a row for any epic in the pull that isn't on the page yet.
- To spot missing epics: search `project = POK AND issuetype = Epic AND (summary ~ "JDK" OR summary ~ "Java")` and compare with the list.
- POK-40379 (Original JDK Epic) was Closed in Jira on 11 Nov; build.js keeps it only in the Original section (excluded from Obsolete) and de-dupes epics on parse.
- Known non-live rows kept as-is: COR-90769, COR-93024 (COR project, still under POK-40379); POK-42335/42333/42248 under epics 42334/42332/42247, which no longer return from Jira (deleted or no access).

### Pending SP rules
- Child-level orange Pending SP shows for every OPEN ticket that has SP.
- Epic-level Pending SP total shows ONLY for epics assigned to **Lloyd Watts2** or **Rajendra Prasad Kathera** (`isPendingOwner` in build.js) — not Neha/Shaik/others.

## Poker .COM Overview dashboard — separate artifact + scripts
- **Output:** `poker-com-overview.html` in `Kiro Incident Reports\`. **Backup:** `backup poker-com-overview.html` (static copy; refresh by re-copying the main file — it does NOT auto-update).
- **Main generator:** `build-com-dashboard.ps1` — live Jira pull + full HTML. Uses the SAME `token.txt` and host `https://entain.atlassian.net` as everything else.
- **Tabs (in order):** .COM Sprints Overview → Q4 Overview → Q4 Roadmap → .COM Squad Members → .COM Full INC Backlog → .COM Previous Sprint INCs.
- There is also an older `build-com-dashboard-q4.ps1` → `poker-com-overview-q4-2026.html` (an earlier standalone copy; not the live one).

### Daily auto-run (added 6 Nov 2026)
- Scheduled task **`PokerComOverview`** runs `run-com-dashboard.cmd` **daily at 11:30** (interactive only; StartWhenAvailable). It runs build-squad-sp → build-epic-remaining → build-com-dashboard, then copies the backup. Log lines are prefixed `COM-DASHBOARD` in `run-log.txt`.
- The separate `PokerIncidentReport` task (09:45, `run-report.cmd` → `build-report.ps1`) is a different report and is unchanged.
- **Sprints are discovered live** from board 520 (`$comBoardSprints`, `$lastClosedN`, `$currentSprintN`, `$activeComSprint`). Nothing sprint-numbered is hand-edited any more: current-sprint card, sprint-by-sprint panels, averages divisor (= last closed sprint), Previous Sprint INCs scan and SP-per-developer range all roll forward on their own.
- **Between sprints** (last sprint closed, next not started) there is NO active sprint. `$currentComSprint` (added 11 Nov 2026) falls back to the next future sprint so the current-sprint incident pull still works; the status pull skips cleanly when there are no keys. Before this fix it threw two `400 Bad Request` errors. Backup of the pre-fix script: `build-com-dashboard.ps1.bak-11Nov`.
- **Baselines + live additions** (do not "simplify" to live-only): Avg P3 = hand-verified `$p3Ledger` + P3-in-title INCs found live; Avg Staging Login = 19 hand-counted to 28 Sep + login/sign-in staging tickets raised since. A pure keyword count gives 11, not 19.

### P3 ledger — part of EVERY full update (added 25 Nov 2026)
- **Avg P3 Raised** counts entries in `$p3Ledger` with `S` between 7 and the last closed sprint, divided by that sprint count. The ledger is a historical record: an INC stays in it even after ServiceNow drops it to P4/P5, so a live `priority=P3` query can never reproduce it.
- **A re-raised P3 counts again.** If a P3-titled .COM ticket is worked in a LATER sprint than any existing ledger entry for that INC, it is a second P3 event in that sprint. Added after POK-46257 (INC2460480) showed Sprint 22 as zero: raised in Sprint 15, re-raised and closed in Sprint 22. The live pass now detects this automatically and tags it `re-raised, worked as POK-xxxxx`. It found two more the ledger had collapsed: INC2470167 (POK-43924, Sprint 19) and INC2470013 (POK-44240, Sprint 17). Count went 16 → 19, avg 0.9 → 1.1.
- Discovery floor is **2026-04-01** (Sprint 7's start), not 14 Oct, and a ticket is placed in the **highest .COM sprint on the ticket**, falling back to its creation date. Pre-change script: `build-com-dashboard.ps1.bak-25Nov-p3`.
- **ServiceNow priority choice values are NOT sequential**: P1=`1`, P2=`15`, **P3=`2`**, P4=`3`, P5=`4`. So `priority=2` lists P3s and `priority=3` lists P4s. Getting this wrong returns confidently wrong data.
- Cross-check to run each time: ServiceNow `priority=2^assignment_group.nameINLO-Poker (LO-POK),LO-US POKER CLIENT^opened_at>=<window>` against `$p3Ledger` + `$p3NotCounted`. On 25 Nov that left 10 unlisted, of which 8 were iPoker/US-label (out of .COM scope) and 2 pre-dated Sprint 7; only INC2523600 (PartyCasino.com) needed a decision, parked in `$p3NotCounted`.
- Mahesh Eerla and Goutham Pogaku moved to iPoker: removed from the squad roster and `$comSquadNames`; their incidents show in section 3 of the .COM Full INC Backlog (`$movedSquadNames`). Goutham stays in the SP-per-developer history.
- Still NOT live: the ServiceNow no-Jira list `$snOpsData` and `$snPriByInc` (no `servicenow-secret.txt`). Refresh by hand via the ServiceNow MCP. Last cross-check **25 Nov 2026** (`$snAsOf`), done by deriving the list from live data instead of patching it: 167 active LO-Poker + LO-US POKER CLIENT incidents, 114 with a Jira, **53 with none**, filtered to 14 rows (.COM squad + the two who moved to iPoker + Ramesh Sriramula's portal rows + unassigned .COM-label items). Dropped 7 that now have a Jira or are no longer active (INC2462201, INC2419402, INC2514593, INC2490533, INC2318759, INC2449740, INC2128610); added 5 (INC2476758, INC2546581, INC2385947, INC2456624, INC2527180). `$snPriByInc` gained 38 open-backlog INCs that had no SN priority, all P4. Pre-change script: `build-com-dashboard.ps1.bak-25Nov`.
- **Only `$snOpsData` rows with a `$comSquadNames` assignee or `Com=$true` render** (section 2); Mahesh/Goutham rows render in section 3. Ramesh Sriramula and unassigned no-label rows sit in the data but are invisible on the page — that is why "14 rows" and "8 visible" both appear. Set `Com=$true` to surface one.
- **Excluded from `$snOpsData` by choice** (would otherwise add ~39 rows): Tenable/pentest vulnerability INCs (about 25 of them, all P5 unassigned) and US-label items (pa.betmgm.com, giocodigitale.it, co.betmgm.com) owned by other squads.
- **New-incident check (how to):** (1) SN `assignment_group.name=LO-Poker (LO-POK)^active=true^opened_at>=<last check>`; (2) SN `active=true^assigned_to.nameIN<squad names>`; compare each INC against the Full INC Backlog tab. New SN incidents normally get a Jira POK ticket automatically ("Jira Incident created" work note), so they arrive via the live Jira pull.
- **"Jira Assigned Team" column** (added 12 Nov 2026) on the .COM Full INC Backlog section 2 table ("All Other .COM Incidents"): live Jira `customfield_10449` for each row's POK key, green text; grey "Not set" if blank; "-" if no Jira. It is NOT the "Assigned Team" column next to it (that one is the dashboard's .COM categorisation, always POK>.com Poker). Section 2 has its own `$comFullHeader` / `$comFullColgroup`; the shared `$tableHeader` / `$colgroup` are unchanged. Pre-change script: `build-com-dashboard.ps1.bak-12Nov`.
- **Known classification gap:** Jira incidents with NO Assigned Team default to .COM unless the Jira title contains a market keyword (`Get-SuggestedTeam`). The ServiceNow label (e.g. BetMGM, on.partypoker.ca) is not used. Example 12 Nov: INC2535810 (BetMGM NJ/MI/PA/WV) and INC2534264 (on.partypoker.ca, Ontario → US per the keyword rule) show as suggested .COM.

### Refresh sequence (run from `Kiro Incident Reports\`)
Two helper scripts produce cached JSON that `build-com-dashboard.ps1` reads. Run them first if you want those numbers refreshed, then run the main build (or just run `run-com-dashboard.cmd`):
1. `powershell -ExecutionPolicy Bypass -File "build-squad-sp.ps1"` → `.squad-sp.json` (per-dev SP per sprint, Sprint 7 to last closed). Caches attributions in `.squad-sp.json` (`attrib`), so only new done tickets need a changelog call (~10s daily; ~90s full). Tickets still in the active sprint are not credited until it closes.
2. `powershell -ExecutionPolicy Bypass -File "build-epic-remaining.ps1"` → `.epic-remaining.json` (SP remaining per roadmap epic).
3. `powershell -ExecutionPolicy Bypass -File "build-com-dashboard.ps1"` → rebuilds the HTML.
4. Refresh backup: `Copy-Item "poker-com-overview.html" "backup poker-com-overview.html" -Force`.
The main build still works if the two JSON files are stale/missing — it just uses the cached values (or blanks).

### Squad SP attribution (`build-squad-sp.ps1`)
- Credits a ticket's SP to the **first DEVELOPER assigned**, counted in the sprint the ticket **closed**. QA/testing reassignments are ignored.
- **CRITICAL changelog gotcha:** Jira's changelog only records assignee *changes* (`fromString`→`toString`). The ORIGINAL developer appears only in the EARLIEST change's `fromString`, so the sequence is seeded with that then each `toString`. Missing this drops ~40% of tickets as "unattributed" (the POK-40360 bug). Also `toString` must be read via `$it.psobject.Properties["toString"].Value` — plain `.toString` hits PowerShell's `.ToString()` method.
- Credited devs (edit `$devs` map): Naupada Kishan Patnaik, Vithal Mavuluri, Goutham Pogaku (all Server), Sampath Kumar Koninti (Client), Simhadri Madhavi (Mobile), Rajendra Prasad Kathera (Tech Lead). QA excluded: Bharani, Saikrishna, Gayathri Devi Nuggu, Pandhiri Bharath.
- Feeds: the per-sprint "SP Delivered by Developer" toggle on each sprint panel, the full SP matrix under the sprint panels, and the Avg SP/sprint on the Squad Members tab.

### SP Remaining per epic (`build-epic-remaining.ps1`)
- = sum of SP on each roadmap epic's OPEN (not-Done) child tickets. **Override map at the top of the script** for manual values — currently `POK-40379 = 118 (80 Server + 38 QA)`. Add more overrides there as needed, then re-run + rebuild.
- Surfaced as the "SP Remaining" column on both epic lists and as an "SP left" tag on the Q4 Overview initiative cards.

### Q4 Sprint Plan (provisional) — hardcoded
- The Sprint 20–26 provisional plan on the Q4 Roadmap tab lives in the **`$q4Plan` ordered hashtable** inside `build-com-dashboard.ps1` (sprint → range + list of `@{key; sp}`). Edit that to change allocations/dates. Epic names/priorities/dates are pulled live; the SP and sprint buckets are the manual plan.
- Q4 capacity tiles: committable = `$velAvgVelocity × 6` (dynamic, ~274); incident reserve ~10/sprint & ~60/Q4 are FIXED strings.

### .COM CSS/JS notes
- Dark KPI tiles use `.kpi`/`.kpis`. Per-sprint SP toggle uses scope `spv` (`showSpv(v,s)`); Q4 Roadmap timeline/list toggle uses scope `rm`; Sprints-Overview Upcoming-Epics toggle uses scope `so`. Sprint sub-tabs use `switchSub(group,name)` — groups: `ovsprints` (overview), `q4plan` (roadmap plan).
- Tag classes: `tag-rice`, `tag-sp` (added for the initiative cards).

## Kiro checkpoint (ENOENT) errors
Editing files in the report folder with the edit tool triggers `ENOENT: no such file or directory, mkdir ...snapshots\...\c:\Users\...` — a Kiro snapshot bug because the folder is OUTSIDE the workspace. It's cosmetic (edits still save). To avoid it: edit these files via the terminal, or open `Kiro Incident Reports` as its own workspace folder.

## Categorisation (by Assigned Team `customfield_10449`)
`POK>US Poker` → US · `POK>iPoker` → iPoker · `POK>.com Poker` → .COM · null/other → Unassigned (with keyword-based suggested team). Risk level = weighted score, percentile-ranked.
