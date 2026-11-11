// Rebuilds poker-jdk-epic-dashboard.html with refreshed Jira data.
// Preserves the original <style>, <script>, layout and Target column verbatim.
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const SRC = path.join(ROOT, 'poker-jdk-epic-dashboard.html');
const OUT = SRC;
const BACKUP = path.join(__dirname, 'poker-jdk-epic-dashboard.BACKUP-18Aug.html');

const html = fs.readFileSync(SRC, 'utf8');
if (!fs.existsSync(BACKUP)) fs.writeFileSync(BACKUP, html);

// ---------- helpers ----------
const strip = s => s.replace(/<[^>]+>/g, '').trim();
function esc(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}
function psv(file) {
  const lines = fs.readFileSync(path.join(__dirname, file), 'utf8').trim().split(/\r?\n/);
  const head = lines[0].split('|');
  return lines.slice(1).filter(l => l.trim()).map(l => {
    const c = l.split('|');
    const o = {};
    head.forEach((h, i) => o[h] = (c[i] === undefined ? '' : c[i]));
    return o;
  });
}
const DONE = new Set(['Closed']);
const TODO = new Set(['Open', 'New', 'Ready for Sprint']);
function cat(status) {
  if (DONE.has(status)) return 'done';
  if (TODO.has(status)) return 'todo';
  return 'prog';
}
// Epic-level Pending SP total is only surfaced for epics owned by Lloyd or Rajendra.
function isPendingOwner(assignee) {
  const a = String(assignee || '').toLowerCase();
  return a.includes('lloyd') || a.includes('rajendra');
}
function pill(status) {
  const c = cat(status);
  const cls = c === 'done' ? 'st-closed' : (c === 'todo' ? 'st-new' : 'st-prog');
  return `<span class="pill ${cls}">${esc(status)}</span>`;
}
const num = v => (v === '' || v === null || v === undefined) ? '-' : v;

// ---------- 1. parse existing HTML ----------
const blocks = html.split(/<tr class="epic"/).slice(1);
const epics = [];
for (const raw of blocks) {
  const block = '<tr class="epic"' + raw;
  const keyM = block.match(/browse\/([A-Z]+-\d+)/);
  if (!keyM) continue;
  const row = block.slice(0, block.indexOf('</tr>'));
  const cells = [...row.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(m => m[1]);
  const e = {
    key: keyM[1],
    summaryHtml: cells[1] || '',
    status: strip(cells[2] || ''),
    assignee: strip(cells[3] || ''),
    epicSp: strip(cells[4] || ''),
    target: strip(cells[8] || ''),   // preserved verbatim
    children: []
  };
  const ks = block.indexOf('<table class="kids">');
  if (ks !== -1) {
    const kids = block.slice(ks, block.indexOf('</table>', ks));
    const body = kids.slice(kids.indexOf('<tbody>'));
    for (const m of body.matchAll(/<tr>([\s\S]*?)<\/tr>/g)) {
      const c = [...m[1].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1]);
      if (c.length < 6) continue;
      const ck = (c[0].match(/browse\/([A-Z]+-\d+)/) || [])[1];
      if (!ck) continue;
      e.children.push({
        key: ck,
        typeHtml: c[1],
        summaryHtml: c[2],
        status: strip(c[3]),
        assignee: strip(c[4]),
        sp: strip(c[5]) === '-' ? '' : strip(c[5])
      });
    }
  }
  // Guard: an epic must only appear once (POK-40379 was once rendered in two sections).
  if (epics.some(x => x.key === e.key)) continue;
  epics.push(e);
}

// ---------- 2. apply refreshed data ----------
const epicUpd = new Map(psv('epics.psv').map(r => [r.key, r]));

// Target column = Indicative End Date (customfield_10452), formatted dd-MMM-yy
const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
function fmtTarget(iso) {
  if (!iso) return '';
  const m = iso.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (!m) return '';
  return `${m[3]}-${MON[parseInt(m[2], 10) - 1]}-${m[1].slice(2)}`;
}
const targets = new Map(psv('targets.psv').map(r => [r.key, {
  due: fmtTarget(r.dueDate),
  indEnd: fmtTarget(r.indicativeEnd)
}]));
let targetsChanged = 0;

// children-full-A.psv was the 24 Aug 13:00 authoritative re-pull of POK-40379's
// children. It has since been baked into the HTML, so the HTML is now the newer
// baseline and re-applying that file only churns rows backwards. Kept on disk for
// history, no longer applied.
const childUpd = new Map(psv('child-updates.psv').map(r => [r.key, r]));
const newKids = psv('new-children.psv');
// Live summaries (titles) for ALL tickets, so epic/child names stay current. Read-only override.
const sumUpd = fs.existsSync(path.join(__dirname, 'summaries.psv'))
  ? new Map(psv('summaries.psv').map(r => [r.key, r.summary]))
  : new Map();

const changed = { epics: 0, children: 0, added: 0, newEpics: [] };
// New epics: any epic in the live pull (epics.psv) that is not yet in the HTML gets a fresh row.
// Its children are then attached by the new-children step below. Once rendered, later builds parse it like any other epic.
for (const [k, u] of epicUpd) {
  if (epics.some(e => e.key === k)) continue;
  epics.push({ key: k, summaryHtml: esc(sumUpd.get(k) || k), status: u.status, assignee: u.assignee, epicSp: u.sp || '', target: '', children: [] });
  changed.newEpics.push(k);
}
const epicByKey = new Map(epics.map(e => [e.key, e]));

for (const e of epics) {
  const u = epicUpd.get(e.key);
  if (!u) continue;
  const before = [e.status, e.assignee, e.epicSp].join('|');
  e.status = u.status || e.status;
  e.assignee = u.assignee || e.assignee;
  e.epicSp = u.sp || '';
  if ([e.status, e.assignee, e.epicSp].join('|') !== before) changed.epics++;
}

// Refresh epic titles from live summaries (read-only).
for (const e of epics) { if (sumUpd.has(e.key)) e.summaryHtml = esc(sumUpd.get(e.key)); }

for (const e of epics) {
  const t = targets.get(e.key);
  if (!t) { e.due = ''; e.indEnd = ''; continue; }
  if (t.indEnd !== e.target) targetsChanged++;
  e.due = t.due;
  e.indEnd = t.indEnd;
}

for (const e of epics) {
  for (const c of e.children) {
    const u = childUpd.get(c.key);
    if (!u) continue;
    const before = [c.status, c.assignee, c.sp].join('|');
    c.status = u.status || c.status;
    c.assignee = u.assignee || c.assignee;
    c.sp = u.sp || '';
    if ([c.status, c.assignee, c.sp].join('|') !== before) changed.children++;
  }
}

// Refresh child titles from live summaries (read-only).
for (const e of epics) for (const c of e.children) { if (sumUpd.has(c.key)) c.summaryHtml = esc(sumUpd.get(c.key)); }

const existing = new Set();
for (const e of epics) for (const c of e.children) existing.add(c.key);
for (const n of newKids) {
  if (existing.has(n.key)) continue;
  const parent = epicByKey.get(n.parent);
  if (!parent) { console.warn('WARN new child parent not found:', n.key, n.parent); continue; }
  const u = childUpd.get(n.key) || { status: 'Open', assignee: 'Unassigned', sp: '' };
  parent.children.push({
    key: n.key,
    typeHtml: n.type,
    summaryHtml: esc(n.summary),
    status: u.status,
    assignee: u.assignee,
    sp: u.sp || ''
  });
  changed.added++;
}

// ---------- 2b. re-home children to their LIVE parent epic ----------
// The child list per epic is parsed from the previous HTML, so a ticket moved to another epic in Jira
// would otherwise stay under its old epic forever. Use .live-pull.json (parent field) as the source of truth.
//  - live parent is an epic on this dashboard  -> move the row there
//  - live parent is NOT on this dashboard       -> drop the row (it has left the JDK epics)
//  - ticket not in the live pull at all         -> left where it is (reported)
const REHOME_DRY = process.argv.includes('--rehome-dry');
const livePath = path.join(__dirname, '.live-pull.json');
const liveParent = new Map();
if (fs.existsSync(livePath)) {
  const live = JSON.parse(fs.readFileSync(livePath, 'utf8').replace(/^\uFEFF/, ''));
  for (const i of live) liveParent.set(i.key, i.parent || '');
}
const rehome = { moved: [], dropped: [], notLive: [] };
if (liveParent.size) {
  for (const e of epics) {
    const keep = [];
    for (const c of e.children) {
      if (!liveParent.has(c.key)) { rehome.notLive.push(`${c.key} (under ${e.key})`); keep.push(c); continue; }
      const lp = liveParent.get(c.key);
      if (lp === e.key) { keep.push(c); continue; }
      const target = epicByKey.get(lp);
      if (target) { rehome.moved.push({ c, from: e.key, to: lp }); }
      else { rehome.dropped.push(`${c.key} ${e.key} -> ${lp || 'no parent'}`); }
    }
    if (!REHOME_DRY) e.children = keep;
  }
  if (!REHOME_DRY) {
    for (const m of rehome.moved) {
      const t = epicByKey.get(m.to);
      if (!t.children.some(x => x.key === m.c.key)) t.children.push(m.c);
    }
  }
}
console.log(`re-home ${REHOME_DRY ? '(DRY RUN) ' : ''}  : moved ${rehome.moved.length}, dropped ${rehome.dropped.length}, not in live pull ${rehome.notLive.length}`);
if (REHOME_DRY || process.argv.includes('--rehome-verbose')) {
  for (const m of rehome.moved) console.log(`  MOVE ${m.c.key} ${m.from} -> ${m.to} | ${strip(m.c.summaryHtml).slice(0, 70)}`);
  for (const d of rehome.dropped) console.log(`  DROP ${d}`);
  for (const n of rehome.notLive) console.log(`  NOT-LIVE ${n}`);
}
if (REHOME_DRY) { console.log('dry run only - no files written'); process.exit(0); }

// ---------- 3. recompute rollups ----------
for (const e of epics) {
  e.tickets = e.children.length;
  e.childSp = e.children.reduce((s, c) => s + (parseFloat(c.sp) || 0), 0);
  // Pending SP = sum of SP on OPEN child tickets (orange pending estimates), tallied to epic level.
  // Only surfaced at epic level when the EPIC is assigned to Neha or Shaik.
  const rawPending = e.children.reduce((s, c) => s + ((cat(c.status) !== 'done') ? (parseFloat(c.sp) || 0) : 0), 0);
  e.pendingSp = isPendingOwner(e.assignee) ? rawPending : 0;
  // In Progress SP = SP on children actively being worked (cat 'prog': In Progress, Testing in Progress, etc.) — excludes not-started (todo) and done.
  const rawInProg = e.children.reduce((s, c) => s + ((cat(c.status) === 'prog') ? (parseFloat(c.sp) || 0) : 0), 0);
  e.inProgSp = isPendingOwner(e.assignee) ? rawInProg : 0;
  e.done = e.children.filter(c => cat(c.status) === 'done').length;
  e.pct = e.tickets ? Math.round(e.done / e.tickets * 100) : 0;
}

// These Phase 0-to-4 epics are technically Closed in Jira but displayed at the BOTTOM of the Open section.
const MOVE_TO_OPEN_KEYS = new Set(['POK-41941','POK-42077','POK-41958','POK-41957','POK-41943','POK-41949','POK-41942','POK-41951']);
// The "JDK Closed" section holds these key completed programme epics.
const JDK_CLOSED_KEYS = new Set(['POK-39358','POK-35689']);

// POK-40379 is the original umbrella JDK epic. It sits in its own "Original JDK Epic"
// section ABOVE the Open section and is excluded from Open totals + the Pending SP by-assignee breakdown.
const ORIGINAL_EPIC_KEYS = new Set(['POK-40379']);

const openEpicsBase = epics
  .filter(e => cat(e.status) !== 'done' && !ORIGINAL_EPIC_KEYS.has(e.key))
  .sort((a, b) => b.tickets - a.tickets);
const allClosedEpics = epics.filter(e => cat(e.status) === 'done').sort((a, b) => b.tickets - a.tickets);
const movedToOpen = allClosedEpics.filter(e => MOVE_TO_OPEN_KEYS.has(e.key));
// Open section = genuinely-open epics first, then the moved Phase 0-4 epics at the bottom.
const openEpics = [...openEpicsBase, ...movedToOpen];
// Original JDK Epic section (its own group, above Open).
const originalEpics = epics.filter(e => ORIGINAL_EPIC_KEYS.has(e.key));
const jdkClosedEpics = allClosedEpics.filter(e => JDK_CLOSED_KEYS.has(e.key));
// POK-40379 always lives in the Original JDK Epic section, even once it is Closed in Jira (closed 11 Nov 2026).
const closedEpics = allClosedEpics.filter(e => !JDK_CLOSED_KEYS.has(e.key) && !MOVE_TO_OPEN_KEYS.has(e.key) && !ORIGINAL_EPIC_KEYS.has(e.key));

// Open child tickets sitting inside Closed epics.
// These render inside collapsed rows in the Closed section, so they are invisible
// to the eye and to browser find (display:none). Surface them at top level.
const orphans = [];
for (const e of closedEpics) {
  for (const c of e.children) {
    if (cat(c.status) === 'done') continue;
    orphans.push({ ...c, epicKey: e.key, epicStatus: e.status });
  }
}
orphans.sort((a, b) =>
  a.epicKey.localeCompare(b.epicKey, undefined, { numeric: true }) ||
  a.key.localeCompare(b.key, undefined, { numeric: true }));
const orphanEpicCount = new Set(orphans.map(o => o.epicKey)).size;

const totalChildren = epics.reduce((s, e) => s + e.tickets, 0);
const totalOpenTickets = epics.reduce((s, e) => s + e.children.filter(c => cat(c.status) !== 'done').length, 0);
const totalSp = epics.reduce((s, e) => s + e.childSp, 0);

const byAssignee = new Map();
for (const e of openEpicsBase) {
  const a = e.assignee || 'Unassigned';
  byAssignee.set(a, (byAssignee.get(a) || 0) + 1);
}
const assigneeRows = [...byAssignee.entries()].sort((a, b) => b[1] - a[1]);
const unassignedOpenEpics = byAssignee.get('Unassigned') || 0;

// ---------- 4. emit ----------
function epicRow(e, id) {
  const kids = e.children.map(c => {
    const isOpen = cat(c.status) !== 'done';
    const isProg = cat(c.status) === 'prog';
    const hasSp = c.sp !== '' && c.sp != null && !isNaN(parseFloat(c.sp));
    // Pending SP = estimate on an open ticket that still needs review (orange bold). Confirmed SP stays in the SP column.
    const pendingCell = (isOpen && hasSp) ? `<td class="num pendingsp">${num(c.sp)}</td>` : `<td class="num">-</td>`;
    const spCell = (!isOpen && hasSp) ? `<td class="num">${num(c.sp)}</td>` : `<td class="num">-</td>`;
    // In Progress SP = SP on a ticket actively being worked (In Progress / Testing in Progress).
    const inProgCell = (isProg && hasSp) ? `<td class="num inprogsp">${num(c.sp)}</td>` : `<td class="num">-</td>`;
    return `<tr><td><a href="https://entain.atlassian.net/browse/${c.key}" target="_blank">${c.key}</a></td>` +
      `<td>${c.typeHtml}</td><td>${c.summaryHtml}</td><td>${pill(c.status)}</td>` +
      `<td>${esc(c.assignee)}</td>${spCell}${inProgCell}${pendingCell}</tr>`;
  }).join('');
  return `<tr class="epic" onclick="tog('${id}')"><td><span class="caret">&#9656;</span> ` +
    `<a href="https://entain.atlassian.net/browse/${e.key}" target="_blank" onclick="event.stopPropagation()">${e.key}</a></td>` +
    `<td>${e.summaryHtml}</td><td>${pill(e.status)}</td><td>${esc(e.assignee)}</td>` +
    `<td class="num">${num(e.epicSp)}</td><td class="num">${e.childSp || 0}</td>` +
    `<td class="num${e.inProgSp > 0 ? ' inprogsp' : ''}">${e.inProgSp > 0 ? e.inProgSp : '-'}</td>` +
    `<td class="num${e.pendingSp > 0 ? ' pendingsp' : ''}">${e.pendingSp > 0 ? e.pendingSp : '-'}</td>` +
    `<td class="num tc">${e.tickets}</td>` +
    `<td><div class="bar"><span style="width:${e.pct}%"></span></div><small>${e.done}/${e.tickets}</small></td>` +
    `<td>${e.due || '-'}</td><td>${e.indEnd || '-'}</td></tr>` +
    `<tr id="${id}" class="kidrow"><td colspan="12"><table class="kids"><thead><tr><th>Ticket</th><th>Type</th><th>Summary</th><th>Status</th><th>Assignee</th><th>SP</th><th>In Progress SP</th><th>Pending SP</th></tr></thead><tbody>${kids}</tbody></table></td></tr>`;
}

const styleM = html.match(/<style>[\s\S]*?<\/style>/);
const scriptM = html.match(/<script>[\s\S]*?<\/script>/);

// Extra CSS for the "open tickets in closed epics" panel.
// Guarded by a marker so repeated rebuilds don't append it twice.
const CSS_MARKER = '/*orphan-panel*/';
const EXTRA_CSS = CSS_MARKER +
  '.card h2.warn{color:#bf2600;border-bottom-color:#bf2600}' +
  '.mb.warn .v{color:#bf2600}' +
  '.warnnote{font-size:11px;color:#5e6c84;margin-bottom:10px;line-height:1.5}' +
  'table.flat tbody td{font-size:12px}' +
  'table.flat a{color:#0052cc;text-decoration:none;font-weight:600}' +
  'table.flat a:hover{text-decoration:underline}' +
  'table.flat tbody tr:hover{background:#fff8f7}' +
  'td.pendingsp{color:#e07000;font-weight:700}' +
  'td.inprogsp{color:#0052cc;font-weight:700}' +
  'tr.totals{background:#f4f5f7;border-top:2px solid #c1c7d0;font-weight:700}' +
  'tr.totals td{padding-top:8px;padding-bottom:8px}' +
  'tr.totals td.pendingsp{color:#e07000}tr.totals td.inprogsp{color:#0052cc}';
let style = styleM[0].includes(CSS_MARKER)
  ? styleM[0]
  : styleM[0].replace('</style>', EXTRA_CSS + '</style>');
// Ensure the Pending SP style exists even if the orphan-panel marker was already present from an earlier build.
if (!style.includes('td.pendingsp')) {
  style = style.replace('</style>', 'td.pendingsp{color:#e07000;font-weight:700}</style>');
}
// Ensure the In Progress SP style exists even if the CSS marker was already present from an earlier build.
if (!style.includes('td.inprogsp')) {
  style = style.replace('</style>', 'td.inprogsp{color:#0052cc;font-weight:700}tr.totals td.inprogsp{color:#0052cc}</style>');
}
// Ensure the totals-row style exists even if the CSS marker was already present from an earlier build.
if (!style.includes('tr.totals')) {
  style = style.replace('</style>',
    'tr.totals{background:#f4f5f7;border-top:2px solid #c1c7d0;font-weight:700}' +
    'tr.totals td{padding-top:8px;padding-bottom:8px}' +
    'tr.totals td.pendingsp{color:#e07000}</style>');
}

const orphanCard = orphans.length ? `
<div class="card">
<h2 class="warn">Open Tickets Inside Closed Epics (${orphans.length})</h2>
<div class="warnnote">
These ${orphans.length} tickets are still open, but their parent epic has been closed &mdash; spread across ${orphanEpicCount} closed epics.
Because the parent is closed they sit in collapsed rows in the Closed section below, which also makes them invisible to browser search (Ctrl+F).
Either the work is genuinely outstanding and the epic was closed early, or the work is done and these were never closed.
</div>
<table class="flat"><thead><tr><th>Ticket</th><th>Summary</th><th>Status</th><th>Assignee</th><th>SP</th><th>Parent Epic</th><th>Parent Status</th></tr></thead><tbody>
${orphans.map(o =>
  `<tr><td><a href="https://entain.atlassian.net/browse/${o.key}" target="_blank">${o.key}</a></td>` +
  `<td>${o.summaryHtml}</td><td>${pill(o.status)}</td><td>${esc(o.assignee)}</td>` +
  `<td class="num">${num(o.sp)}</td>` +
  `<td><a href="https://entain.atlassian.net/browse/${o.epicKey}" target="_blank">${o.epicKey}</a></td>` +
  `<td>${pill(o.epicStatus)}</td></tr>`).join('\n')}
</tbody></table>
</div>` : '';

const DAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June',
                'July', 'August', 'September', 'October', 'November', 'December'];
const pad = n => String(n).padStart(2, '0');
function fmtStamp(d) {
  return `${DAYS[d.getDay()]}, ${d.getDate()} ${MONTHS[d.getMonth()]} ${d.getFullYear()}` +
         ` at ${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

// "Jira data as of" must reflect when the data was actually pulled from Jira,
// NOT when this file was last rebuilt. Rebuilding without a fresh Jira pull
// (e.g. a layout change, or Jira unreachable) must not advance this date.
// Update data-as-of.txt only when a real Jira pull happens.
const AS_OF_FILE = path.join(__dirname, 'data-as-of.txt');
if (!fs.existsSync(AS_OF_FILE)) {
  throw new Error('Missing .jdk-refresh/data-as-of.txt - set it to the ISO timestamp of the last Jira pull');
}
const asOfRaw = fs.readFileSync(AS_OF_FILE, 'utf8').trim();
const asOf = new Date(asOfRaw);
if (isNaN(asOf)) throw new Error('data-as-of.txt is not a parseable date: ' + asOfRaw);
const STAMP = fmtStamp(asOf);
const BUILT = fmtStamp(new Date());
const staleNote = (Date.now() - asOf.getTime()) > 12 * 3600 * 1000
  ? ` &middot; <strong>Jira data is ${Math.floor((Date.now() - asOf.getTime()) / 3600000)}h old</strong>`
  : '';
const HEAD_TABLE = '<table><thead><tr><th>Epic</th><th>Summary</th><th>Status</th><th>Assignee</th><th>Epic SP</th><th>Child SP</th><th>In Progress SP</th><th>Pending SP</th><th>Tickets</th><th>Progress</th><th>Due Date</th><th>Indicative End</th></tr></thead><tbody>';

// Totals row for the bottom of the Open section: sum of epic-level Pending SP + Child SP + Tickets.
const openPendingTotal = openEpics.reduce((s, e) => s + (e.pendingSp > 0 ? e.pendingSp : 0), 0);
const openInProgTotal = openEpics.reduce((s, e) => s + (e.inProgSp > 0 ? e.inProgSp : 0), 0);
const openChildSpTotal = openEpics.reduce((s, e) => s + (e.childSp || 0), 0);
const openTicketsTotal = openEpics.reduce((s, e) => s + e.tickets, 0);

// Pending SP by CHILD-ticket assignee: sum SP of every OPEN child ticket that has SP (the orange cells),
// grouped by that ticket's own assignee. Only counts children inside epics that contribute to the
// epic-level Pending SP total (owned by Lloyd or Rajendra), so this breakdown tallies to the same
// number as the Open totals row. Excludes the Original JDK Epic (not in openEpics).
const pendingByAssignee = new Map();
let pendingBreakdownTotal = 0;
const unassignedPendingTickets = []; // individual unassigned child tickets in the breakdown
for (const e of openEpics) {
  if (!isPendingOwner(e.assignee)) continue; // same rule as the epic-level Pending SP total
  for (const c of e.children) {
    const isOpen = cat(c.status) !== 'done';
    const spNum = parseFloat(c.sp);
    if (isOpen && !isNaN(spNum) && spNum > 0) {
      const a = c.assignee || 'Unassigned';
      pendingByAssignee.set(a, (pendingByAssignee.get(a) || 0) + spNum);
      pendingBreakdownTotal += spNum;
      if (!c.assignee || c.assignee === 'Unassigned') {
        unassignedPendingTickets.push({ ...c, epicKey: e.key });
      }
    }
  }
}
const pendingRows = [...pendingByAssignee.entries()].sort((a, b) => b[1] - a[1]);
unassignedPendingTickets.sort((a, b) => a.key.localeCompare(b.key, undefined, { numeric: true }));
const unassignedPendingTotal = unassignedPendingTickets.reduce((s, c) => s + (parseFloat(c.sp) || 0), 0);
const OPEN_TOTALS_ROW =
  '<tr class="totals"><td></td><td></td><td></td><td></td>' +
  '<td class="num">&mdash;</td>' +
  `<td class="num">${openChildSpTotal}</td>` +
  `<td class="num inprogsp">${openInProgTotal}</td>` +
  `<td class="num pendingsp">${openPendingTotal}</td>` +
  `<td class="num tc">${openTicketsTotal}</td>` +
  '<td></td><td></td><td></td></tr>';

// Pending SP by child-ticket assignee (orange cells), excludes the Original JDK Epic (POK-40379).
const pendingBreakdownCard = pendingRows.length ? `
<div class="card">
<h2>Pending SP by Assignee</h2>
<div class="sortnote">Orange Pending SP from open child tickets in the Open JDK Epics section, tallied by the ticket's assignee. Excludes the Original JDK Epic.</div>
<table class="flat"><thead><tr><th>Assignee</th><th>Pending SP</th></tr></thead><tbody>
${pendingRows.map(([a, n]) => `<tr><td>${esc(a)}</td><td class="num pendingsp">${n % 1 === 0 ? n : n.toFixed(1)}</td></tr>`).join('\n')}
<tr class="totals"><td>Total</td><td class="num pendingsp">${pendingBreakdownTotal % 1 === 0 ? pendingBreakdownTotal : pendingBreakdownTotal.toFixed(1)}</td></tr>
</tbody></table>
</div>` : '';

// Unassigned child tickets that make up the "Unassigned" row of the breakdown above.
const unassignedTicketsCard = unassignedPendingTickets.length ? `
<div class="card">
<h2>Unassigned Child Tickets Pending SP (${unassignedPendingTickets.length})</h2>
<div class="sortnote">The individual open, unassigned child tickets (with Pending SP) that make up the &ldquo;Unassigned&rdquo; row in the breakdown above.</div>
<table class="flat"><thead><tr><th>Ticket</th><th>Summary</th><th>Status</th><th>Pending SP</th><th>Parent Epic</th></tr></thead><tbody>
${unassignedPendingTickets.map(c =>
  `<tr><td><a href="https://entain.atlassian.net/browse/${c.key}" target="_blank">${c.key}</a></td>` +
  `<td>${c.summaryHtml}</td><td>${pill(c.status)}</td>` +
  `<td class="num pendingsp">${num(c.sp)}</td>` +
  `<td><a href="https://entain.atlassian.net/browse/${c.epicKey}" target="_blank">${c.epicKey}</a></td></tr>`).join('\n')}
<tr class="totals"><td>Total</td><td></td><td></td><td class="num pendingsp">${unassignedPendingTotal % 1 === 0 ? unassignedPendingTotal : unassignedPendingTotal.toFixed(1)}</td><td></td></tr>
</tbody></table>
</div>` : '';

// Original JDK Epic section (POK-40379) — sits above the Open section, excluded from Open totals + breakdown.
const originalCard = originalEpics.length ? `
<div class="card">
<h2>Original JDK Epic (${originalEpics.length})</h2>
<div class="sortnote">The original umbrella JDK epic. Its Pending SP is tracked separately and is NOT included in the Open JDK Epics totals or the Pending SP by Assignee breakdown.</div>
${HEAD_TABLE}
${originalEpics.map((e, i) => epicRow(e, 'orig' + (i + 1))).join('\n')}
</tbody></table>
</div>` : '';

const out = `<!DOCTYPE html>
<html lang="en"><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Poker JDK Upgrade - Epic Dashboard</title>
${style}</head><body>
<div class="hdr">
<h1>Poker JDK Upgrade &mdash; Epic Dashboard</h1>
<p>POK Project &mdash; JDK / Java Migration Epics</p>
<p class="dt">Jira data as of ${STAMP}${staleNote}</p>
</div>
<div class="wrap">
<div class="mbar">
<div class="mb"><div class="v">${openEpicsBase.length}</div><div class="l">Open Epics</div></div>
<div class="mb"><div class="v">${closedEpics.length}</div><div class="l">Closed Epics</div></div>
<div class="mb"><div class="v">${unassignedOpenEpics}</div><div class="l">Unassigned</div></div>
<div class="mb"><div class="v">${totalChildren}</div><div class="l">Child Tickets</div></div>
<div class="mb"><div class="v">${totalOpenTickets}</div><div class="l">Open Tickets</div></div>
<div class="mb"><div class="v">${totalSp}</div><div class="l">Story Points</div></div>
<div class="mb warn"><div class="v">${orphans.length}</div><div class="l">Open in Closed Epics</div></div>
</div>

${originalCard}
<div class="card">
<h2>Open JDK Epics (${openEpics.length})</h2>
<div class="ctrl">
<button id="toggleBtn" class="btn" onclick="toggleAll()">&#9654;&nbsp;&nbsp;Expand all epics</button>
<button class="btn sec" onclick="setAll(false)">Collapse all</button>
<span class="hint">Click any epic row to show the tickets inside it</span>
</div>
<div class="sortnote">Sorted by ticket count &mdash; epics with the most tickets first.</div>
${HEAD_TABLE}
${openEpics.map((e, i) => epicRow(e, 'o' + (i + 1))).join('\n')}
${OPEN_TOTALS_ROW}
</tbody></table>
</div>
${pendingBreakdownCard}
${unassignedTicketsCard}
${orphanCard}
<div class="side">
<div class="card"><h2>Open Epics by Assignee</h2>
<table><thead><tr><th>Assignee</th><th>Epics</th></tr></thead><tbody>${assigneeRows.map(([a, n]) => `<tr><td>${esc(a)}</td><td class="num">${n}</td></tr>`).join('')}</tbody></table>
</div>
</div>

<div class="card">
<h2 class="closed">JDK Closed (${jdkClosedEpics.length})</h2>
<div class="sortnote">Completed Phase 0&ndash;4 JDK upgrade epics (with delivered child work).</div>
${HEAD_TABLE}
${jdkClosedEpics.map((e, i) => epicRow(e, 'j' + (i + 1))).join('\n')}
</tbody></table>
</div>

<div class="card">
<h2 class="closed">Obsolete JDK (${closedEpics.length})</h2>
${HEAD_TABLE}
${closedEpics.map((e, i) => epicRow(e, 'c' + (i + 1))).join('\n')}
</tbody></table>
</div>

<div class="ft">Jira data as of ${STAMP} &middot; page rebuilt ${BUILT} &middot; Source: Jira POK project (read-only) &middot; Epic SP = points on the epic; Child SP = sum of points on its tickets &middot; Due Date = Jira due date; Indicative End = Indicative End Date field</div>
</div>
${scriptM[0]}
</body></html>
`;

fs.writeFileSync(OUT, out);

console.log('epics            :', epics.length, '(open', openEpics.length + ', closed', closedEpics.length + ')');
console.log('new epics added  :', changed.newEpics.length ? changed.newEpics.join(', ') : 'none');
console.log('epic rows changed:', changed.epics);
console.log('child rows chgd  :', changed.children);
console.log('children added   :', changed.added);
console.log('child tickets    :', totalChildren, '(open', totalOpenTickets + ')');
console.log('story points     :', totalSp);
console.log('unassigned open  :', unassignedOpenEpics);
console.log('backup           :', fs.existsSync(BACKUP) ? 'kept' : 'none');
