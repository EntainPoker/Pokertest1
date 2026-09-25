// Rebuilds poker-incident-report.html from the PSV snapshots in this folder.
// Implements INCIDENT_REPORT_SPEC.md: categorisation, team suggestion,
// misassignment detection, risk scoring and percentile ranking.
//
// Data is pulled from Jira via MCP and written to PSVs by hand; this script only
// transforms and renders. DATA_AS_OF is anchored to Jira's own clock, not the
// local machine clock (the two disagree - see notes at the bottom of the report).

const fs = require('fs');
const path = require('path');

const OUT_DIR = 'C:\\Users\\Lloyd.Watts2\\OneDrive - Entain Group\\Desktop\\Kiro Incident Reports';
const OUT = path.join(OUT_DIR, 'poker-incident-report.html');

const DATA_AS_OF = new Date('2026-08-26T13:04:00');   // latest record observed in Jira
const NOW_MS = DATA_AS_OF.getTime();

// ---------- psv ----------
// summary is the last column and may itself contain "|", so split with a limit
// and rejoin the tail rather than assuming a fixed field count.
function psv(file) {
  const raw = fs.readFileSync(path.join(__dirname, file), 'utf8').trim().split(/\r?\n/);
  const head = raw[0].split('|');
  const n = head.length;
  return raw.slice(1).filter(l => l.trim()).map(line => {
    const parts = line.split('|');
    const cells = parts.slice(0, n - 1);
    cells.push(parts.slice(n - 1).join('|'));
    const o = {};
    head.forEach((h, i) => o[h] = (cells[i] === undefined ? '' : cells[i]).trim());
    return o;
  });
}

const esc = s => String(s == null ? '' : s)
  .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

// ---------- helpers ----------
const POK_TEAMS = ['POK>US Poker', 'POK>iPoker', 'POK>.com Poker'];

function incNumber(summary) {
  const m = summary.match(/(INC\d+)/);
  return m ? m[1] : '';
}

// ServiceNow priority code, carried in the summary as "INC... - P<n> - ...".
// The number behaves like an SLA target in hours: lower = more urgent.
// P16 is always followed by "Moderate", P120 always by "Low".
// Jira's own priority field is maintained separately and contradicts this, so it
// is deliberately not used here.
const P_ORDER = { P3: 1, P4: 2, P5: 3, P16: 4, P120: 5 };
function pCode(summary) {
  const m = summary.match(/\bP(3|4|5|16|120)\b/);
  return m ? 'P' + m[1] : '';
}
function pRank(code) {
  return P_ORDER[code] || 6;   // no code sorts last, as requested
}

function cleanSummary(summary) {
  let s = summary;
  s = s.replace(/^INC\d+\s*-\s*/, '');          // leading INC number
  s = s.replace(/^P\d+\s*-\s*/, '');            // priority code e.g. P4 -
  s = s.replace(/^(Low|Moderate|High|Critical)\s*-\s*/i, '');
  s = s.replace(/\s*-\s*INC\d+\s*$/, '');       // trailing INC number
  s = s.replace(/^iPoker\/Portal:\s*/i, '');
  return s.trim();
}

const IPOKER_RE = [/france/i, /\.fr\b/i, /\bfr\b/i, /spain/i, /\.es\b/i, /italy/i, /\.it\b/i,
  /ipoker/i, /portal:/i, /gioco/i, /digitale/i, /ladbrokes\.be/i, /ladbrokes\.it/i,
  /greece/i, /greek/i, /\.gr\b/i, /optibet/i];
const US_RE = [/ontario/i, /\bus\b/i, /betmgm/i, /\bnj\b/i, /\bpa\b/i, /\bmi\b/i,
  /ppnj/i, /us-pp/i, /\bmgm\b/i, /borgata/i];

const anyMatch = (re, s) => re.some(r => r.test(s));

function suggestTeam(summary) {
  if (anyMatch(IPOKER_RE, summary)) return 'POK>iPoker';
  if (anyMatch(US_RE, summary)) return 'POK>US Poker';
  return 'POK>.com Poker';
}

// Only flag when the summary actively points at a *different specific* team.
function mismatch(team, summary) {
  const ip = anyMatch(IPOKER_RE, summary);
  const us = anyMatch(US_RE, summary);
  if (team === 'POK>iPoker' && us && !ip) return 'POK>US Poker';
  if (team === 'POK>US Poker' && ip && !us) return 'POK>iPoker';
  if (team === 'POK>.com Poker' && ip && !us) return 'POK>iPoker';
  if (team === 'POK>.com Poker' && us && !ip) return 'POK>US Poker';
  return null;
}

const REG_RE = [/regulat/i, /\bsafe\b/i, /anj /i, /ontario/i, /compliance/i, /anatel/i, /deadline/i, /decree/i];
const FLOW_RE = [/deposit/i, /cashout/i, /withdraw/i, /payout/i, /login/i, /log in/i,
  /cannot play/i, /can't play/i, /not working/i, /unable to play/i, /unable to log/i,
  /cash game freeze/i, /gameplay/i, /buy-in/i, /not function/i, /not load/i,
  /blank page/i, /app crash/i, /disconnect/i, /unable to view/i, /unable to register/i,
  /unable to download/i, /frozen/i, /freez/i, /crash/i];
const MULTI_RE = [/multiple/i, /players/i, /\bmass\b/i, /all user/i, /all player/i, /\d+ player/i, /\d+\+/];
const SEC_RE = [/security/i, /\bxss\b/i, /vulnerab/i, /chip dump/i, /\bbot\b/i, /cheat/i,
  /fraud/i, /encrypt/i, /\bssl\b/i, /penetrat/i, /\bvapt\b/i, /misconfigur/i];
const SINGLE_RE = [/single player/i, /single customer/i, /single user/i, /one player/i];

function score(summary, days) {
  let s = 0;
  if (anyMatch(REG_RE, summary)) s += 100;
  if (anyMatch(FLOW_RE, summary)) s += 95;
  if (anyMatch(MULTI_RE, summary)) s += 80;
  else if (anyMatch(SINGLE_RE, summary)) s += 30;
  else s += 30;
  if (anyMatch(SEC_RE, summary)) s += 50;
  s += Math.min(30, Math.round((days / 180) * 30));
  return s;
}

function daysOpen(created) {
  if (!created) return 0;
  const d = new Date(created + 'T00:00:00');
  return Math.max(0, Math.round((NOW_MS - d.getTime()) / 86400000));
}

// Sprint row order, requested as: In Progress, On Hold, Open, New, Ready for Rollout, Closed.
// Six further statuses exist in the data that were not named; each is folded into the
// nearest named band and listed here explicitly so the choice is auditable:
//   Testing in Progress -> In Progress band     Blocked -> On Hold band
//   Ready for review / Ready for Testing / Tested OK / Fix Applied -> Ready for Rollout band
// Named statuses lead their band. Ready for Rollout is placed last in the pre-done
// band so it lands immediately above Closed, as requested.
const STATUS_RANK = {
  'in progress': 1.0, 'testing in progress': 1.1,
  'on hold': 2.0, 'blocked': 2.1,
  'open': 3.0,
  'new': 4.0,
  'fix applied': 5.0, 'ready for review': 5.1, 'ready for testing': 5.2,
  'tested ok': 5.3, 'ready for rollout': 5.4,
  'closed': 6.0, 'cancelled': 6.1, 'done': 6.2
};
const statusRank = st => {
  const r = STATUS_RANK[String(st).toLowerCase().trim()];
  return r === undefined ? 4.5 : r;   // anything unrecognised sits between New and the ready band
};
const isDone = st => /^(closed|cancelled|done)$/i.test(String(st).trim());

function statusClass(st) {
  if (/^(on hold|blocked)$/i.test(st)) return 'status-hold';
  if (/^(new|open|in assessment|ready for)/i.test(st)) return 'status-new';
  return 'status-fix';
}

const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
function fmtDate(iso) {
  if (!iso) return '-';
  const m = iso.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (!m) return '-';
  return `${m[3]} ${MON[+m[2] - 1]} ${m[1]}`;
}

// ---------- load ----------
const backlog = psv('backlog.psv');
const closed = psv('closed.psv');
const otherSquads = psv('other-squads.psv');
const sprints = [
  { name: '.COM Poker \u2014 .COM Sprint 17', cls: 'ch-com', flag: '\u{1F30D}', rows: psv('sprint-com.psv') },
  { name: 'iPoker \u2014 iPoker Sprint 17', cls: 'ch-ip', flag: '\u{1F3B2}', rows: psv('sprint-ipoker.psv') },
  { name: 'US Poker \u2014 US poker sprint 17 2026', cls: 'ch-us', flag: '\u{1F1FA}\u{1F1F8}', rows: psv('sprint-us.psv') }
];

// ---------- enrich backlog ----------
for (const t of backlog) {
  t.inc = incNumber(t.summary);
  t.desc = cleanSummary(t.summary);
  t.p = pCode(t.summary);
  t.pRank = pRank(t.p);
  t.days = daysOpen(t.created);
  t.score = score(t.summary, t.days);
  t.isPok = POK_TEAMS.includes(t.team);
  t.isOther = t.team && !t.isPok;          // e.g. CYBER>..., GAMP>...
  t.suggested = (!t.team) ? suggestTeam(t.summary) : null;
  t.mismatch = t.isPok ? mismatch(t.team, t.summary) : null;
}

// percentile ranking across the whole open set
const sorted = [...backlog].sort((a, b) => a.score - b.score);
backlog.forEach(t => {
  const rank = sorted.findIndex(x => x === t);
  const pct = rank / (sorted.length - 1 || 1);
  t.risk = pct >= 0.90 ? 'vhigh' : pct >= 0.70 ? 'high' : pct >= 0.40 ? 'medium' : 'low';
});
const RISK_LABEL = { low: 'Low', medium: 'Medium', high: 'High', vhigh: 'Very High' };

// ---------- groups ----------
// Order within every squad: P3, P4, P5, P16, P120, then no code.
// Risk score breaks ties inside a P-band.
const byPriority = (a, b) => a.pRank - b.pRank || b.score - a.score;

const gUS = backlog.filter(t => t.team === 'POK>US Poker').sort(byPriority);
const gIP = backlog.filter(t => t.team === 'POK>iPoker').sort(byPriority);
const gCOM = backlog.filter(t => t.team === 'POK>.com Poker').sort(byPriority);
const gUN = backlog.filter(t => !t.team).sort(byPriority);
const gOT = backlog.filter(t => t.isOther).sort(byPriority);

// ---------- metrics ----------
const total = backlog.length;
const stale = backlog.filter(t => t.days > 180).length;
const avgDays = Math.round(backlog.reduce((s, t) => s + t.days, 0) / total);
const p3 = backlog.filter(t => t.p === 'P3').length;
const urgent = backlog.filter(t => ['P3', 'P4', 'P5'].includes(t.p)).length;
const noCode = backlog.filter(t => !t.p).length;
const CREATED_7D = 9;   // project = POK AND issuetype = Incident AND created >= -7d
const within7d = c => (NOW_MS - new Date(c.lastUpdated + 'T00:00:00').getTime()) / 86400000 <= 7;
// Closed and Cancelled are reported separately: "Closed" means the work was done,
// "Cancelled" means it was dropped. Mixing them overstates delivery.
const resolvedRows = closed.filter(c => /^closed$/i.test(c.status));
const cancelledRows = closed.filter(c => /^cancelled$/i.test(c.status));
const closed7d = closed.filter(within7d).length;
const resolved7d = resolvedRows.filter(within7d).length;
const cancelled7d = cancelledRows.filter(within7d).length;
const netChange = CREATED_7D - closed7d;
const pc = n => Math.round(n / total * 100);

// ---------- render: backlog rows ----------
function teamCell(t) {
  if (t.suggested) return `<span style="color:#dc3545;font-weight:700">${esc(t.suggested)}?</span>`;
  if (t.mismatch) return `<span style="color:#e67e22;font-weight:700" title="Check: this ticket may belong to ${esc(t.mismatch)}">${esc(t.team)}!</span>`;
  return esc(t.team);
}
const dash = v => (v === '' || v == null) ? '-' : esc(v);

function backlogTable(rows) {
  return `<table><tr><th>INC #</th><th>P</th><th>Short Description</th><th>Status</th><th>Days</th><th>Assigned Team</th><th>Assignee</th><th>SP</th><th>ETA Review</th><th>ETA Start</th><th>ETA End</th><th>Risk Level</th><th>Jira</th></tr>` +
    rows.map(t => `<tr><td>${t.inc || '-'}</td>` +
      `<td><span class="pcode ${t.p ? 'p-' + t.p.toLowerCase() : 'p-none'}">${t.p || '&mdash;'}</span></td>` +
      `<td>${esc(t.desc)}</td>` +
      `<td class="${statusClass(t.status)}">${esc(t.status)}</td><td>${t.days}</td>` +
      `<td>${teamCell(t)}</td><td>${dash(t.assignee === 'Unassigned' ? '' : t.assignee)}</td>` +
      `<td>${dash(t.sp)}</td><td>-</td><td>-</td><td>-</td>` +
      `<td><span class="badge badge-${t.risk}">${RISK_LABEL[t.risk]}</span></td>` +
      `<td><a href="https://entain.atlassian.net/browse/${t.key}" target="_blank">${t.key}</a></td></tr>`).join('') +
    `</table>`;
}

// ---------- render: sprint ----------
function sprintBlock(s) {
  // band first, then keep identical statuses together, then assignee, then key
  s.rows.sort((a, b) =>
    statusRank(a.status) - statusRank(b.status) ||
    a.status.localeCompare(b.status) ||
    (a.assignee || '').localeCompare(b.assignee || '') ||
    a.key.localeCompare(b.key, undefined, { numeric: true }));
  const done = s.rows.filter(r => isDone(r.status)).length;
  const prog = s.rows.filter(r => !isDone(r.status) && !/^(open|new)$/i.test(r.status)).length;
  const todo = s.rows.length - done - prog;
  const pctDone = s.rows.length ? Math.round(done / s.rows.length * 100) : 0;
  const sp = s.rows.reduce((a, r) => a + (parseFloat(r.sp) || 0), 0);
  return `<div class="ch ${s.cls}">${s.flag} ${esc(s.name)} &mdash; ${s.rows.length} items, ${sp} SP</div>
<div style="display:flex;gap:20px;margin:8px 0;font-size:12px"><span><b style="color:#28a745">${done}</b> Done</span><span><b style="color:#007bff">${prog}</b> In Progress</span><span><b style="color:#6c757d">${todo}</b> To Do</span><span style="margin-left:auto"><b>${pctDone}%</b> complete</span></div>
<div style='background:#eee;border-radius:4px;height:8px;margin:8px 0;overflow:hidden'><div style='display:flex;height:100%'><div style='width:${pctDone}%;background:#28a745'></div><div style='width:${s.rows.length ? Math.round(prog / s.rows.length * 100) : 0}%;background:#007bff'></div></div></div>
<table><tr><th>Key</th><th>Summary</th><th>Status</th><th>Assignee</th><th>SP</th></tr>` +
    s.rows.map(r => `<tr><td><a href="https://entain.atlassian.net/browse/${r.key}" target="_blank">${r.key}</a></td>` +
      `<td>${esc(r.summary)}</td><td class="${statusClass(r.status)}">${esc(r.status)}</td>` +
      `<td>${dash(r.assignee === 'Unassigned' ? '' : r.assignee)}</td><td>${dash(r.sp)}</td></tr>`).join('') +
    `</table>`;
}

const sprintTotals = sprints.reduce((a, s) => {
  a.total += s.rows.length;
  a.done += s.rows.filter(r => isDone(r.status)).length;
  return a;
}, { total: 0, done: 0 });

// ---------- render: closed ----------
function closedTable(rows) {
  return `<table><tr><th>INC #</th><th>Short Description</th><th>Resolution</th><th>Last Updated</th><th>Assigned Team</th><th>Assignee</th><th>Jira</th></tr>` +
    rows.map(c => `<tr><td>${incNumber(c.summary) || '-'}</td><td>${esc(cleanSummary(c.summary))}</td>` +
      `<td style='color:#28a745;font-weight:600'>${esc(c.status)}</td><td>${fmtDate(c.lastUpdated)}</td>` +
      `<td>${dash(c.team)}</td><td>${dash(c.assignee === 'Unassigned' ? '' : c.assignee)}</td>` +
      `<td><a href="https://entain.atlassian.net/browse/${c.key}" target="_blank">${c.key}</a></td></tr>`).join('') +
    `</table>`;
}

const STAMP = 'Wednesday, 26 August 2026';

const DATE_NOTE = `<div class="sb caution"><b>Note on dates:</b> POK incidents do not have Jira's <i>Resolution Date</i> field populated &mdash; it is empty on every incident in the project. The date below is therefore <b>Last Updated</b>, not a verified closure date. For most tickets the two coincide, but they can diverge: POK-39250 was moved to Closed on 27 July yet last updated on 3 August. Exact closure dates are recoverable from each ticket's status history if needed.</div>`;

const CSS = `<style>
*{margin:0;padding:0;box-sizing:border-box}body{font-family:'Segoe UI',sans-serif;background:#f5f5f5;color:#333}
.hdr{background:linear-gradient(135deg,#1a1a5e,#2d2d8a);color:#fff;padding:30px;text-align:center}
.hdr h1{font-size:24px}.hdr p{font-size:13px;opacity:.8}.hdr .dt{font-size:11px;opacity:.6;margin-top:4px}
.wrap{max-width:1500px;margin:0 auto;padding:20px}
.mbar{display:flex;justify-content:center;gap:15px;margin:20px 0;flex-wrap:wrap}
.mb{background:#fff;border-radius:8px;padding:12px 20px;text-align:center;box-shadow:0 2px 4px rgba(0,0,0,.1);min-width:110px}
.mb .v{font-size:26px;font-weight:700;color:#1a1a5e}.mb .l{font-size:10px;color:#666;margin-top:3px}
.mb.warn .v{color:#bf2600}
sec{display:block;background:#fff;border-radius:8px;padding:18px;margin:18px 0;box-shadow:0 2px 4px rgba(0,0,0,.1);overflow-x:auto}
sec h2{color:#1a1a5e;font-size:16px;margin-bottom:12px;padding-bottom:6px;border-bottom:2px solid #1a1a5e}
table{width:100%;border-collapse:collapse;font-size:11px}
th{background:#1a1a5e;color:#fff;padding:7px 6px;text-align:left;white-space:nowrap;font-size:10px}
td{padding:5px 6px;border-bottom:1px solid #eee;font-size:11px}tr:hover{background:#f8f8ff}
.badge{padding:2px 6px;border-radius:10px;font-size:9px;font-weight:700;color:#fff;white-space:nowrap}
.badge-low{background:#28a745}.badge-medium{background:#fd7e14}.badge-high{background:#dc3545}.badge-vhigh{background:#7b1fa2}
.pcode{display:inline-block;min-width:34px;text-align:center;padding:2px 5px;border-radius:3px;font-size:9px;font-weight:700;white-space:nowrap}
.p-p3{background:#7b1fa2;color:#fff}.p-p4{background:#dc3545;color:#fff}.p-p5{background:#fd7e14;color:#fff}
.p-p16{background:#ffe08a;color:#7f5f01}.p-p120{background:#d7dce2;color:#42526e}.p-none{background:#f4f5f7;color:#97a0af}
.status-new{color:#007bff}.status-hold{color:#6c757d}.status-fix{color:#28a745}
.ch{color:#fff;padding:9px 14px;border-radius:4px;margin:14px 0 8px;font-size:13px;font-weight:700}
.ch-us{background:#c0392b}.ch-ip{background:#8e44ad}.ch-com{background:#2c3e50}.ch-un{background:#e67e22}.ch-ot{background:#16a085}.ch-os{background:#2980b9}.ch-sn{background:#d35400}
.sb{background:#f0f4ff;border-left:4px solid #1a1a5e;padding:12px;margin:8px 0;line-height:1.6;font-size:12px}
.sb.caution{background:#fff8f0;border-left-color:#bf2600}
a{color:#007bff;text-decoration:none}a:hover{text-decoration:underline}
.rl{display:flex;gap:12px;margin:8px 0;font-size:11px;align-items:center;flex-wrap:wrap}
.placeholder{background:#fff3cd;border:2px dashed #ffc107;border-radius:8px;padding:16px;margin:10px 0;font-size:12px;color:#856404;text-align:center}
.tabs{display:flex;gap:0;margin:0 0 0;background:#1a1a5e;border-radius:8px 8px 0 0;overflow:hidden}
.tab{padding:12px 24px;cursor:pointer;color:#fff;opacity:.6;font-size:13px;font-weight:600;border:none;background:none;transition:all .2s}
.tab:hover{opacity:.9}
.tab.active{opacity:1;background:rgba(255,255,255,.15);border-bottom:3px solid #fff}
.tab-content{display:none}
.tab-content.active{display:block}
</style>`;

const JS = `<script>
function switchTab(tabName){
  document.querySelectorAll('.tab-content').forEach(function(el){el.classList.remove('active')});
  document.querySelectorAll('.tab').forEach(function(el){el.classList.remove('active')});
  document.getElementById('tab-'+tabName).classList.add('active');
  document.querySelector('[data-tab="'+tabName+'"]').classList.add('active');
}
</script>`;

const html = `<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><title>Poker Report - 26 Aug 2026</title>
${CSS}
${JS}
</head><body>
<div class="hdr"><h1>Poker Daily Report</h1><p>Gaming Technology Operations &mdash; Incident Management &amp; Sprint Delivery</p><p class="dt">${STAMP}</p></div>
<div class="wrap">
<div class="tabs">
<button class="tab active" data-tab="incidents" onclick="switchTab('incidents')">&#x1F4CB; Incident Backlog</button>
<button class="tab" data-tab="sprint" onclick="switchTab('sprint')">&#x1F680; Current Sprint</button>
<button class="tab" data-tab="closed" onclick="switchTab('closed')">&#x2705; Recently Closed (${resolvedRows.length})</button>
<button class="tab" data-tab="cancelled" onclick="switchTab('cancelled')">&#x1F6AB; Cancelled (${cancelledRows.length})</button>
</div>

<div id="tab-incidents" class="tab-content active">
<div class="mbar">
<div class="mb"><div class="v">${total}</div><div class="l">Total Open Incidents</div></div>
<div class="mb"><div class="v">${p3}</div><div class="l">P3 Critical</div></div>
<div class="mb warn"><div class="v">${stale}</div><div class="l">Stale (&gt;180 days)</div></div>
<div class="mb"><div class="v">${closed7d}</div><div class="l">Resolved This Week</div></div>
<div class="mb"><div class="v">~${avgDays}</div><div class="l">Avg Days Open</div></div>
<div class="mb warn"><div class="v">${netChange >= 0 ? '+' : ''}${netChange}</div><div class="l">Net Change (WoW)</div></div>
</div>
<sec><h2>Executive Summary</h2><div class="sb">
<b>Overview:</b> The Poker incident backlog stands at <b>${total} open incidents</b> as of 26 August 2026 &mdash; up from 81 on 31 July. Categorised by assigned team: .COM Poker (${gCOM.length}), Unassigned (${gUN.length}), US Poker (${gUS.length}), iPoker (${gIP.length}), Other Teams (${gOT.length}).<br><br>
<b>Key Concerns:</b> ${gUN.length} incidents have no POK team assigned and require review &mdash; that is ${pc(gUN.length)}% of the backlog. ${stale} incidents are stale (&gt;180 days). ${CREATED_7D} raised in the last 7 days against ${closed7d} resolved, a net change of ${netChange >= 0 ? '+' : ''}${netChange}.<br><br>
<b>Distribution:</b> .COM Poker (${gCOM.length}, ${pc(gCOM.length)}%) | US Poker (${gUS.length}, ${pc(gUS.length)}%) | iPoker (${gIP.length}, ${pc(gIP.length)}%) | Unassigned (${gUN.length}, ${pc(gUN.length)}%) | Other Teams (${gOT.length}, ${pc(gOT.length)}%)
</div></sec>
<sec><h2>Prioritisation Rules</h2><div class="sb">
Incidents are scored using weighted factors to determine <b>Risk Level</b>:<br><br>
<table style="width:auto;font-size:12px"><tr><th>Factor</th><th>Weight</th></tr>
<tr><td>Hard deadline / regulatory impact</td><td>100/100</td></tr>
<tr><td>Critical user flow (login, deposit, play, payouts, withdrawals)</td><td>95/100</td></tr>
<tr><td>Multi-player issue</td><td>80/100</td></tr>
<tr><td>Security / cheating / chip dumping</td><td>50/100</td></tr>
<tr><td>Single player issue / Default</td><td>30/100</td></tr>
<tr><td>Days open (scaled to 180d max)</td><td>0-30/100</td></tr>
</table><br>
<div class="rl"><b>Levels:</b> <span class="badge badge-low">Low</span> Bottom 40% <span class="badge badge-medium">Medium</span> 40-70% <span class="badge badge-high">High</span> 70-90% <span class="badge badge-vhigh">Very High</span> Top 10%</div>
<br><b>Legend:</b> <span style="color:#dc3545;font-weight:700">Red text?</span> = Suggested team (unassigned) | <span style="color:#e67e22;font-weight:700">Orange text!</span> = Possible misassignment (hover for details)
</div>
<div class="sb"><b>Row order &mdash; ServiceNow P-code.</b> Within every squad, incidents are ordered
<span class="pcode p-p3">P3</span> <span class="pcode p-p4">P4</span> <span class="pcode p-p5">P5</span>
<span class="pcode p-p16">P16</span> <span class="pcode p-p120">P120</span> <span class="pcode p-none">&mdash;</span>,
with Risk Level breaking ties inside a band. The P number behaves like an SLA target in hours, so lower is more urgent
(P16 is always labelled "Moderate" in the ticket title, P120 always "Low").<br><br>
Open backlog by code: P3 ${p3} &middot; P4 ${backlog.filter(t => t.p === 'P4').length} &middot; P5 ${backlog.filter(t => t.p === 'P5').length} &middot; P16 ${backlog.filter(t => t.p === 'P16').length} &middot; P120 ${backlog.filter(t => t.p === 'P120').length} &middot; no code ${noCode}.<br><br>
<b>Caution:</b> ${noCode === 1 ? 'one incident carries' : noCode + ' incidents carry'} no P-code and therefore ${noCode === 1 ? 'sorts' : 'sort'} to the bottom of ${noCode === 1 ? 'its' : 'their'} squad
&mdash; ${backlog.filter(t => !t.p).map(t => {
  const full = t.desc;
  let snip = full.slice(0, 60);
  if (full.length > 60) snip = snip.replace(/\s+\S*$/, '') + '\u2026';
  return `<a href="https://entain.atlassian.net/browse/${t.key}" target="_blank">${t.key}</a> (&ldquo;${esc(snip)}&rdquo;)`;
}).join(', ')}.
${noCode ? 'These use the older <i>[High Priority]</i> / <i>[Urgent Priority]</i> title format instead of a P number, so despite appearing last they may be more urgent than anything above them.' : ''}
</div></sec>
<sec><h2>Full Incident List (All ${total} Open)</h2>
<div class="ch ch-us">&#x1F1FA;&#x1F1F8; US Poker (${gUS.length} incidents)</div>${backlogTable(gUS)}
<div class="ch ch-ip">&#x1F3B2; iPoker (${gIP.length} incidents - Playtech/Portal)</div>${backlogTable(gIP)}
<div class="ch ch-com">.COM Poker (${gCOM.length} incidents - PartyPoker, bwin, Crystalbet, Optibet, ROW)</div>${backlogTable(gCOM)}
<div class="ch ch-un">&#x2753; Unassigned Incidents (${gUN.length} - to be reviewed)</div>${backlogTable(gUN)}
<div class="ch ch-ot">&#x1F504; Poker Items Assigned to Other Teams (${gOT.length})</div>${backlogTable(gOT)}
<div class="ch ch-os">&#x1F4E5; Tickets on Poker from Other Squads (${otherSquads.length})</div>
<table><tr><th>INC #</th><th>Short Description</th><th>Status</th><th>Days</th><th>Assignee (Squad)</th><th>Project</th><th>Jira</th></tr>
${otherSquads.map(o => `<tr><td>${incNumber(o.summary) || '-'}</td><td>${esc(cleanSummary(o.summary))}</td><td class="${statusClass(o.status)}">${esc(o.status)}</td><td>${daysOpen(o.created)}</td><td>${esc(o.assignee)} (${esc(o.squad)})</td><td>${esc(o.project)}</td><td><a href="https://entain.atlassian.net/browse/${o.key}" target="_blank">${o.key}</a></td></tr>`).join('')}
</table>
<div class="ch ch-sn">&#x1F50D; ServiceNow Incidents (No Jira Ticket)</div>
<div class="placeholder">&#x1F512; Awaiting ServiceNow API access.</div>
</sec>
</div>

<div id="tab-sprint" class="tab-content">
<div class="mbar">
<div class="mb"><div class="v">${sprintTotals.total}</div><div class="l">Total Sprint Items</div></div>
<div class="mb"><div class="v">${sprintTotals.done}</div><div class="l">Done This Sprint</div></div>
<div class="mb"><div class="v">${sprintTotals.total - sprintTotals.done}</div><div class="l">Remaining</div></div>
<div class="mb"><div class="v">${Math.round(sprintTotals.done / sprintTotals.total * 100)}%</div><div class="l">Overall Progress</div></div>
</div>
<sec><h2>&#x1F680; Active Sprint Status &mdash; Sprint 17</h2>
${sprints.map(sprintBlock).join('\n')}
</sec>
</div>

<div id="tab-closed" class="tab-content">
<div class="mbar">
<div class="mb"><div class="v">${resolvedRows.length}</div><div class="l">Closed (Last 90 Days)</div></div>
<div class="mb"><div class="v">${resolved7d}</div><div class="l">Closed This Week</div></div>
<div class="mb"><div class="v">${Math.round(resolvedRows.length / closed.length * 100)}%</div><div class="l">Share of Resolutions</div></div>
</div>
<sec><h2>&#x2705; Recently Closed Incidents (Last 90 Days) &mdash; ${resolvedRows.length}</h2>
<div class="sb">These were <b>worked and closed</b>. Cancelled tickets are listed on their own tab so delivery is not overstated &mdash; of ${closed.length} resolutions in the last 90 days, ${cancelledRows.length} (${Math.round(cancelledRows.length / closed.length * 100)}%) were cancelled rather than fixed.</div>
${DATE_NOTE}
${closedTable(resolvedRows)}
</sec>
</div>

<div id="tab-cancelled" class="tab-content">
<div class="mbar">
<div class="mb warn"><div class="v">${cancelledRows.length}</div><div class="l">Cancelled (Last 90 Days)</div></div>
<div class="mb warn"><div class="v">${cancelled7d}</div><div class="l">Cancelled This Week</div></div>
<div class="mb warn"><div class="v">${Math.round(cancelledRows.length / closed.length * 100)}%</div><div class="l">Share of Resolutions</div></div>
</div>
<sec><h2 style="color:#bf2600;border-bottom-color:#bf2600">&#x1F6AB; Cancelled Incidents (Last 90 Days) &mdash; ${cancelledRows.length}</h2>
<div class="sb caution">These were <b>closed without being fixed</b>. ${cancelledRows.length} of ${closed.length} resolutions in the last 90 days (${Math.round(cancelledRows.length / closed.length * 100)}%) ended this way, and ${cancelledRows.filter(c => !c.team).length} of them had no assigned team. A high cancellation rate usually means duplicates, tickets raised against the wrong product, or issues that aged out &mdash; worth a look at the pattern rather than the individual rows.</div>
${DATE_NOTE}
${closedTable(cancelledRows)}
</sec>
</div>

<div style="text-align:center;padding:20px;color:#666;font-size:11px">
Jira data as of <b>26 August 2026</b> | Source: Jira POK (read-only) |
<span style="color:#dc3545;font-weight:700">Red?</span> = Suggested team |
<span style="color:#e67e22;font-weight:700">Orange!</span> = Check assignment<br>
Sprint tables omit the Type column: the MCP gateway strips Jira's <i>issuetype</i> field on every route, so it cannot be populated without guessing. ETA Review / Start / End are unset on all open incidents in Jira.
</div>
</div></body></html>
`;

if (!fs.existsSync(OUT_DIR)) throw new Error('Output folder not found: ' + OUT_DIR);
const BACKUP = path.join(__dirname, 'poker-incident-report.BACKUP-31Jul.html');
if (fs.existsSync(OUT) && !fs.existsSync(BACKUP)) fs.copyFileSync(OUT, BACKUP);
fs.writeFileSync(OUT, html);

console.log('open incidents   :', total, '(US', gUS.length + ', iPoker', gIP.length + ', .COM', gCOM.length + ', Unassigned', gUN.length + ', Other', gOT.length + ')');
console.log('sum of groups    :', gUS.length + gIP.length + gCOM.length + gUN.length + gOT.length, '(must equal', total + ')');
console.log('risk spread      :', ['vhigh', 'high', 'medium', 'low'].map(r => r + '=' + backlog.filter(t => t.risk === r).length).join(' '));
console.log('stale >180d      :', stale, '| avg days', avgDays, '| P3', p3);
console.log('created 7d       :', CREATED_7D, '| closed 7d', closed7d, '| net', netChange);
console.log('P-code spread    :', ['P3', 'P4', 'P5', 'P16', 'P120'].map(p => p + '=' + backlog.filter(t => t.p === p).length).join(' '), 'none=' + noCode, '| urgent P3-P5 =', urgent);
for (const [label, g] of [['.COM', gCOM], ['iPoker', gIP], ['US', gUS], ['Unassigned', gUN]]) {
  console.log('  ' + label.padEnd(11) + 'order: ' + g.map(t => t.p || '-').join(' '));
}
console.log('mismatch flags   :', backlog.filter(t => t.mismatch).length);
console.log('suggested teams  :', backlog.filter(t => t.suggested).length);
console.log('sprint items     :', sprintTotals.total, '(done', sprintTotals.done + ')');
console.log('closed 90d       :', closed.length, '-> Closed', resolvedRows.length, '/ Cancelled', cancelledRows.length, '(' + Math.round(cancelledRows.length / closed.length * 100) + '% cancelled)');
for (const s of sprints) {
  const seq = [];
  let last = null;
  for (const r of s.rows) { if (r.status !== last) { seq.push(r.status); last = r.status; } }
  console.log('  ' + s.name.replace(/.*\u2014 /, '').padEnd(26) + seq.join(' > '));
}
console.log('other squads     :', otherSquads.length);
console.log('written          :', OUT);
