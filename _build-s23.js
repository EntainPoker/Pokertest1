// Temp generator: rebuilds sprint-23-planning-dashboard.html from live Jira data.
const fs = require('fs');
const path = require('path');

const HOST = 'https://entain.atlassian.net';
const EMAIL = 'lloyd.watts2@entaingroup.com';
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const AUTH = 'Basic ' + Buffer.from(EMAIL + ':' + TOKEN).toString('base64');
const BOARD = 520, S22 = 51934, S23 = 52226;
const OUT = path.join(__dirname, 'sprint-23-planning-dashboard.html');
const SP = 'customfield_10042', SPRINT = 'customfield_10020';

// ---- Hand-curated inputs (carried from the existing page) ----
const OLDER_BACKLOG = [ // key -> sprint it was punted from
  ['POK-39784', 'Sprint 17'], ['POK-43684', 'Sprint 17'], ['POK-42164', 'Sprint 20'],
  ['POK-40962', 'Sprint 17'], ['POK-41359', 'Sprint 17'], ['POK-42139', 'Sprint 20'],
  ['POK-42145', 'Sprint 20'], ['POK-43955', 'Sprint 18'], ['POK-43957', 'Sprint 18'],
  ['POK-43958', 'Sprint 18'], ['POK-43979', 'Sprint 17'], ['POK-43980', 'Sprint 17'],
  ['POK-43984', 'Sprint 17'],
];
const NEVER_ADDED = ['POK-45293', 'POK-45830'];
const MANUAL_ADDS = ['POK-46313', 'POK-43158', 'POK-46419', 'POK-44869'];
const MANUAL_INCS = [
  { key: 'INC2505773', summary: 'P3 - partypoker.com Brazil users are not able to login and download the app' },
  { key: 'INC2501650', summary: 'P3 - PartyPoker Site Crash and Service Disruption Process' },
];
const EXTRA_TAGS = {
  'POK-46074': [['grey', 'carried from S21']],
  'POK-44447': [['grey', 'pulled from S22 pre-start']],
  'POK-43442': [['grey', 'pulled from S22 pre-start']],
  'POK-45293': [['grey', 'pulled from S21']],
  'POK-45830': [['grey', 'pulled from S21']],
  'POK-39784': [['blue', 'reassigned from Goutham']],
};
const GOUTHAM = 'Goutham Pogaku';
const PERSON_ORDER = ['Naupada Kishan Patnaik', 'Rajendra Prasad Kathera', 'Vithal Mavuluri', 'Sampath Kumar Koninti',
  'Simhadri Madhavi', 'Lloyd Watts2', 'Gayathri Devi Nuggu', 'Saikrishna Muthoju', 'Bharani Kumar Adusumilli', 'Pandhiri Bharath'];

// ---- HTTP ----
async function get(url) {
  const r = await fetch(HOST + url, { headers: { Authorization: AUTH, Accept: 'application/json' } });
  if (!r.ok) throw new Error(r.status + ' ' + url);
  return r.json();
}
async function post(url, body) {
  const r = await fetch(HOST + url, { method: 'POST', headers: { Authorization: AUTH, Accept: 'application/json', 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  if (!r.ok) throw new Error(r.status + ' ' + url);
  return r.json();
}
async function issues(keys) {
  const out = {};
  for (let i = 0; i < keys.length; i += 50) {
    const chunk = keys.slice(i, i + 50);
    let token;
    do {
      const res = await post('/rest/api/3/search/jql', { jql: 'key in (' + chunk.join(',') + ')', maxResults: 100, fields: ['summary', 'status', 'assignee', SP, SPRINT, 'created'], nextPageToken: token });
      for (const it of res.issues) out[it.key] = it;
      token = res.nextPageToken;
    } while (token);
  }
  return out;
}
async function changelog(key) {
  const all = []; let start = 0;
  for (;;) {
    const res = await get('/rest/api/3/issue/' + key + '/changelog?startAt=' + start + '&maxResults=100');
    all.push(...res.values);
    if (res.isLast || !res.values.length) break;
    start += res.values.length;
  }
  return all;
}

// ---- helpers ----
const esc = s => String(s == null ? '' : s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const p2 = n => String(n).padStart(2, '0');
const dShort = d => p2(d.getUTCDate()) + ' ' + MON[d.getUTCMonth()];
const dTime = d => dShort(d) + ' ' + p2(d.getUTCHours()) + ':' + p2(d.getUTCMinutes());
const dLong = d => d.getUTCDate() + ' ' + MON[d.getUTCMonth()] + ' ' + d.getUTCFullYear();
const spOf = it => { const v = it && it.fields[SP]; return typeof v === 'number' ? v : null; };
const spTxt = v => v == null ? '—' : (Number.isInteger(v) ? String(v) : v.toFixed(1));
const sum = list => list.reduce((a, r) => a + (r.sp || 0), 0);
function rank(st) {
  const s = st.toLowerCase();
  if (['closed', 'done', 'resolved'].includes(s)) return 0;
  if (s.includes('ready for rollout')) return 1;
  if (s.includes('testing')) return 2;
  if (s.includes('fix in progress')) return 3;
  if (s.includes('in progress')) return 4;
  if (s.includes('review')) return 4.5;
  if (s.includes('hold') || s.includes('block')) return 5;
  if (s === 'new') return 6;
  if (s === 'open') return 7;
  return 8;
}
function pillClass(it) {
  const s = it.fields.status.name.toLowerCase(), cat = it.fields.status.statusCategory.key;
  if (s.includes('hold') || s.includes('block') || s.includes('cancel')) return 's-block';
  if (cat === 'done') return 's-done';
  if (cat === 'indeterminate') return 's-prog';
  return 's-todo';
}
const isDone = it => it.fields.status.statusCategory.key === 'done';
const sprintNames = it => (it.fields[SPRINT] || []).map(s => s.name);

function row(r, extraCols) {
  const tags = (r.tags || []).map(([c, t]) => ` <span class="tag${c ? ' ' + c : ''}">${esc(t)}</span>`).join('');
  const link = r.inc
    ? `https://entain.service-now.com/nav_to.do?uri=incident.do?sysparm_query=number=${r.key}`
    : `https://entain.atlassian.net/browse/${r.key}`;
  const extra = (extraCols || []).map(c => `<td>${esc(c)}</td>`).join('');
  return `      <tr><td><span class="pill ${r.pill}">${esc(r.status)}</span></td><td class="key"><a href="${link}">${r.key}</a></td><td>${esc(r.summary)}${tags}</td>${extra}<td>${esc(r.assignee)}</td><td class="sp">${spTxt(r.sp)}</td></tr>`;
}
function mk(it, tags) {
  return {
    key: it.key, summary: it.fields.summary.trim(), status: it.fields.status.name, pill: pillClass(it),
    assignee: it.fields.assignee ? it.fields.assignee.displayName : 'Unassigned', sp: spOf(it),
    tags: [...(EXTRA_TAGS[it.key] || []), ...(tags || [])], it,
  };
}
const byStatus = (a, b) => rank(a.status) - rank(b.status) || a.key.localeCompare(b.key);
function statusBreakdown(list) {
  const m = new Map();
  for (const r of [...list].sort(byStatus)) m.set(r.status, (m.get(r.status) || 0) + 1);
  return [...m].map(([s, n]) => n + ' ' + s).join(', ');
}
const noEst = list => list.filter(r => r.sp == null).map(r => r.key);

(async () => {
  const now = new Date();
  const s22 = await get('/rest/agile/1.0/sprint/' + S22);
  const s23 = await get('/rest/agile/1.0/sprint/' + S23);
  const rep = (await get(`/rest/greenhopper/1.0/rapid/charts/sprintreport?rapidViewId=${BOARD}&sprintId=${S22}`)).contents;
  const added = new Set(Object.keys(rep.issueKeysAddedDuringSprint || {}));
  const completedKeys = [...rep.completedIssues, ...(rep.issuesCompletedInAnotherSprint || [])].map(i => i.key);
  const notDoneKeys = rep.issuesNotCompletedInCurrentSprint.map(i => i.key);
  const puntedKeys = rep.puntedIssues.map(i => i.key);
  const allS22 = [...new Set([...completedKeys, ...notDoneKeys, ...puntedKeys])];

  // S23 sprint contents
  const s23Keys = []; let start = 0;
  for (;;) {
    const r = await get(`/rest/agile/1.0/sprint/${S23}/issue?fields=summary&maxResults=100&startAt=${start}`);
    s23Keys.push(...r.issues.map(i => i.key));
    start += r.issues.length;
    if (!r.issues.length || start >= r.total) break;
  }

  const allKeys = [...new Set([...allS22, ...s23Keys, ...OLDER_BACKLOG.map(x => x[0]), ...NEVER_ADDED, ...MANUAL_ADDS])];
  const I = await issues(allKeys);
  const missing = allKeys.filter(k => !I[k]);
  if (missing.length) console.log('WARN not returned:', missing.join(','));
  if (Object.keys(I).length < 20) throw new Error('Too few issues returned - aborting, page left untouched');

  const s22Start = new Date(s22.activatedDate || s22.startDate);
  const s22End = new Date(s22.completeDate || s22.endDate);
  const s22Closed = s22.state === 'closed';

  // Added / removed dates from the Sprint-field changelog
  const sprintMoves = {};
  for (const k of [...added, ...puntedKeys]) {
    const cl = await changelog(k);
    const ev = [];
    for (const h of cl) for (const item of h.items) {
      if (item.field !== 'Sprint') continue;
      const from = item.fromString || '', to = item.toString || '';
      ev.push({ when: new Date(h.created), from, to });
    }
    sprintMoves[k] = ev;
  }
  const s22Name = s22.name, s23Name = s23.name;
  function addedInfo(k) {
    const ev = (sprintMoves[k] || []).filter(e => e.to.includes(s22Name) && !e.from.includes(s22Name) && e.when >= s22Start);
    const it = I[k];
    if (ev.length) {
      const e = ev[ev.length - 1];
      return { label: dTime(e.when), fromS23: e.from.includes(s23Name) };
    }
    return { label: 'in-sprint (created ' + dShort(new Date(it.fields.created)) + ')', fromS23: false };
  }
  function removedInfo(k) {
    const ev = (sprintMoves[k] || []).filter(e => e.from.includes(s22Name) && !e.to.includes(s22Name));
    return ev.length ? dTime(ev[ev.length - 1].when) : '—';
  }
  const olderKeys = new Set(OLDER_BACKLOG.map(x => x[0]));

  // ---- Sprint 22 review ----
  const committed = allS22.filter(k => !added.has(k) && I[k]).map(k => mk(I[k])).sort(byStatus);
  const addedRows = [...added].filter(k => I[k]).map(k => {
    const a = addedInfo(k); const tags = [];
    if (a.fromS23) tags.push(['grey', 'moved from S23']);
    if (puntedKeys.includes(k)) tags.push(['amber', 'removed again ' + removedInfo(k)]);
    if (olderKeys.has(k) || k === 'POK-44488') tags.push(['grey', 'from older backlog']);
    const r = mk(I[k], tags); r.addedLabel = a.label; return r;
  }).sort(byStatus);
  const removed = puntedKeys.filter(k => I[k]).map(k => { const r = mk(I[k], added.has(k) ? [['blue', 'added mid-sprint, then removed']] : []); r.removedLabel = removedInfo(k); return r; }).sort(byStatus);

  // ---- Outcome ----
  const midTag = k => added.has(k) ? [['blue', 'mid-sprint add']] : [];
  const completed = completedKeys.filter(k => I[k]).map(k => mk(I[k], midTag(k))).sort(byStatus);
  const stillOpen = notDoneKeys.filter(k => I[k]).map(k => mk(I[k], midTag(k))).sort(byStatus);

  // ---- Carry-over ----
  const carry = notDoneKeys.filter(k => I[k]).map(k => {
    const names = new Set(sprintNames(I[k])); names.add(s23Name);
    const n = names.size; const tags = [];
    if (n >= 3) tags.push(['grey', n + (n === 3 ? 'rd' : 'th') + ' sprint']);
    return mk(I[k], tags);
  }).sort(byStatus);
  const carryKeys = new Set(notDoneKeys);

  // ---- Candidates ----
  const manualSet = new Set(MANUAL_ADDS), neverSet = new Set(NEVER_ADDED);
  const inS23 = new Set(s23Keys);
  const already = s23Keys.filter(k => I[k] && !carryKeys.has(k) && !manualSet.has(k) && !neverSet.has(k) && !allS22.includes(k))
    .map(k => mk(I[k], olderKeys.has(k) ? [['grey', 'from older backlog']] : [])).sort(byStatus);
  const never = NEVER_ADDED.filter(k => I[k]).map(k => mk(I[k], inS23.has(k) ? [['blue', 'now in S23']] : [])).sort(byStatus);
  const manual = MANUAL_ADDS.filter(k => I[k]).map(k => mk(I[k], [['', 'manual add']]));
  const incs = MANUAL_INCS.map(x => ({ key: x.key, inc: true, summary: x.summary, status: 'No Jira', pill: 's-todo', assignee: 'Unassigned', sp: null, tags: [['', 'manual add'], ['amber', 'No Jira yet']] }));
  const candJira = [...already, ...never, ...manual];
  const candAll = [...candJira, ...incs];

  // ---- Older backlog ----
  const olderDropped = [];
  const older = [];
  for (const [k, from] of OLDER_BACKLOG) {
    const it = I[k]; if (!it) continue;
    if (isDone(it)) { olderDropped.push(k + ' (' + it.fields.status.name + ')'); continue; }
    if (inS23.has(k) || allS22.includes(k)) { olderDropped.push(k + ' (now in a sprint)'); continue; }
    const tags = [];
    const asg = it.fields.assignee ? it.fields.assignee.displayName : '';
    if (asg === GOUTHAM) tags.push(['amber', 'Goutham → iPoker, reassign']);
    const r = mk(it, tags); r.from = from; older.push(r);
  }
  older.sort(byStatus);
  const goutham = [...older, ...candJira, ...carry].filter(r => r.assignee === GOUTHAM);

  // ---- By person ----
  const people = new Map();
  for (const r of [...carry, ...candJira]) {
    const p = r.assignee || 'Unassigned';
    if (!people.has(p)) people.set(p, []);
    people.get(p).push(r);
  }
  const order = [...people.keys()].sort((a, b) => {
    const ia = PERSON_ORDER.indexOf(a), ib = PERSON_ORDER.indexOf(b);
    return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib) || a.localeCompare(b);
  });

  // ---- HTML ----
  const asOf = dLong(now) + ' ' + p2(now.getUTCHours()) + ':' + p2(now.getUTCMinutes()) + ' UTC';
  const asOfShort = dShort(now);
  const old = fs.readFileSync(OUT, 'utf8');
  const head = old.slice(0, old.indexOf('<body>'));
  const table = (cols, rows, foot, extraFn) => `  <table>
    <thead>
      <tr>${cols.map(c => c === 'Pts' ? '<th class="sp">Pts</th>' : `<th>${c}</th>`).join('')}</tr>
    </thead>
    <tbody>
${rows.length ? rows.map(r => row(r, extraFn ? extraFn(r) : null)).join('\n') : `      <tr><td colspan="${cols.length}" class="none">None.</td></tr>`}
    </tbody>
    <tfoot>
      <tr><td colspan="${cols.length - 1}">${foot}</td><td class="sp">${spTxt(sum(rows))}</td></tr>
    </tfoot>
  </table>`;
  const groupRow = t => `      <tr><td colspan="5" class="none">${t} ↓</td></tr>`;

  const s22Overdue = !s22Closed && now > s22End;
  const s22State = s22Closed ? `closed ${dTime(s22End)} UTC`
    : s22Overdue ? `past its end date (${dTime(s22End)} UTC) but not yet closed in Jira`
    : `still active (ends ${dTime(s22End)} UTC)`;
  const S5 = ['Status', 'Ticket', 'Description', 'Assignee', 'Pts'];

  let h = `<body>
<div class="wrap">

<header class="page">
  <h1>POK .COM Team — Sprint 23 Planning</h1>
  <p class="sub">
    Sprint 22 review plus Sprint 23 carry-over and proposed new intake.
    Sprint 22 ran ${dShort(s22Start)} – ${dShort(s22End)} ${s22End.getUTCFullYear()} (board ${BOARD}, sprint ${S22}) and is ${s22State}. Sprint 23 (sprint ${S23}) is ${esc(s23.state)}. Live Jira data pulled ${asOf}. Project POK, Entain Jira Cloud.
  </p>
</header>

<!-- ============================================================ -->
<!-- PART 1 — SPRINT 22 REVIEW                                     -->
<!-- ============================================================ -->
<div class="phase review">📋 Sprint 22 Review</div>
<p class="phase-sub">What was committed at the start of Sprint 22 (${dShort(s22Start)}), what was added mid-sprint, and what was removed after the sprint started.</p>

<div class="cards">
  <div class="card"><div class="n">${committed.length}</div><div class="l">Committed at start</div></div>
  <div class="card"><div class="n">${addedRows.length}</div><div class="l">Added mid-sprint</div></div>
  <div class="card"><div class="n">${removed.length}</div><div class="l">Removed after start</div></div>
  <div class="card"><div class="n">${committed.length + addedRows.length - removed.length}</div><div class="l">On S22 board</div></div>
</div>

<section class="block">
  <h2>Tickets committed to Sprint 22 (at start)</h2>
  <p class="hint">From the Sprint 22 report (sprint ${S22}): tickets on the board at the start (${dTime(s22Start)} UTC), excluding those added mid-sprint. ${committed.length} tickets, live statuses as of ${asOfShort}. Sorted Closed → Ready for Rollout → Testing → Fix In Progress → In Progress → Open.</p>
${table(S5, committed, `Committed at start — ${committed.length} tickets &middot; ${esc(statusBreakdown(committed))}`)}
</section>

<section class="block">
  <h2>New tickets added mid Sprint 22</h2>
  <p class="hint">From the Sprint 22 report's "added during sprint" list, with the date each was added taken from the Jira Sprint-field changelog (UTC). Sorted by status.</p>
${table(['Status', 'Ticket', 'Description', 'Added to S22', 'Assignee', 'Pts'], addedRows, `Added mid-sprint — ${addedRows.length} tickets`, r => [r.addedLabel])}
</section>

<section class="block">
  <h2>Tickets removed from Sprint 22 after it started</h2>
  <p class="hint">From the Sprint 22 report's removed (punted) bucket.${removed.length ? '' : ' Nothing was taken out of Sprint 22 after it started.'}</p>
  <div class="note">
    <strong>Planned for Sprint 22 but not on the board at start</strong>: these were on the Sprint 22 planning page and the changelog shows why they're missing.
    <strong>POK-44447</strong> and <strong>POK-43442</strong> were added to Sprint 22 on 28 Oct, then moved to Sprint 23 at 14:59 and 12:48 UTC, before the 15:05 start.
    <strong>POK-45293</strong> and <strong>POK-45830</strong> were never added.
    <strong>POK-45864</strong> is Cancelled; POK-46257 replaced it.
    <strong>POK-44959</strong>, <strong>POK-46065</strong> and <strong>POK-46169</strong> were all closed on 28 Oct, inside Sprint 21.
  </div>
${table(['Status', 'Ticket', 'Description', 'Removed from S22', 'Assignee', 'Pts'], removed, `Removed after start — ${removed.length} tickets`, r => [r.removedLabel])}
</section>

<section class="block">
  <h2>Older backlog — pulled out of a sprint, SP never credited</h2>
  <p class="hint">Tickets <strong>punted (removed)</strong> from a sprint between Sprint 15 and Sprint 22 that never reached any sprint's completed bucket, so their story points were never credited. Candidates to pull into a live sprint and close. Live statuses as of ${asOfShort}.${olderDropped.length ? ' Dropped since the last update: <strong>' + esc(olderDropped.join(', ')) + '</strong>.' : ''} Sorted On Hold → New → Open.</p>
${table(['Status', 'Ticket', 'Description', 'Punted from', 'Assignee', 'Pts'], older, `Older backlog — ${older.length} tickets${older.filter(r => r.assignee === GOUTHAM).length ? ' (' + older.filter(r => r.assignee === GOUTHAM).length + ' still assigned to Goutham Pogaku, who has moved to iPoker)' : ''}`, r => [r.from])}
</section>

<hr class="pagebreak">

<!-- ============================================================ -->
<!-- PART 2 — SPRINT 22 OUTCOME                                    -->
<!-- ============================================================ -->
<div class="phase review">✅ Sprint 22 Outcome</div>
<p class="phase-sub">${s22Closed ? `<strong>Final outcome</strong>: Sprint 22 closed ${dTime(s22End)} UTC.` : s22Overdue ? `Where the Sprint 22 board stands <strong>as of ${asOfShort}</strong>. The sprint passed its end date (${dTime(s22End)} UTC) but has not been closed in Jira yet, so this is near-final.` : `Where the Sprint 22 board stands <strong>as of ${asOfShort}</strong> (the sprint ends ${dTime(s22End)} UTC).`} Completed work versus work not completed, covering both committed and mid-sprint tickets.</p>

<section class="block">
  <h2>Sprint 22 — Completed</h2>
  <p class="hint">Tickets in the Sprint 22 report's completed bucket (sprint ${S22}). ${completed.length} tickets.</p>
${table(S5, completed, `Completed — ${completed.length} tickets`)}
</section>

<section class="block">
  <h2>Sprint 22 — Not completed</h2>
  <p class="hint">Tickets on the Sprint 22 board that were not completed${s22Closed ? ' when the sprint closed' : ''}. These carry into Sprint 23. ${stillOpen.length} tickets, live statuses as of ${asOfShort}.</p>
${table(S5, stillOpen, `Not completed — ${stillOpen.length} tickets`)}
</section>

<hr class="pagebreak">

<!-- ============================================================ -->
<!-- PART 3 — SPRINT 23 PLANNING                                   -->
<!-- ============================================================ -->
<div class="phase">🚀 Sprint 23 Planning</div>
<p class="phase-sub">Carry-over from Sprint 22 plus proposed new intake and manual adds for Sprint 23 (Jira sprint ${S23}, ${esc(s23.state)}).</p>

<div class="cards">
  <div class="card"><div class="n">${carry.length}</div><div class="l">Carried over</div></div>
  <div class="card"><div class="n">${spTxt(sum(carry))}</div><div class="l">Carry-over pts</div></div>
  <div class="card"><div class="n">${candAll.length}</div><div class="l">Candidate tickets</div></div>
  <div class="card"><div class="n">${spTxt(sum(candAll))}</div><div class="l">Candidate pts</div></div>
</div>

<section class="block">
  <h2>Carried over from Sprint 22</h2>
  <p class="hint">Every ticket not completed in Sprint 22. Live statuses as of ${asOfShort}.</p>
${table(S5, carry, `Carry-over subtotal — ${carry.length} tickets`)}
</section>

<section class="block">
  <h2>New tickets to pull into Sprint 23</h2>
  <p class="hint">Three parts. First, tickets <strong>already in Sprint 23 in Jira</strong> (excluding the carry-over above and the manual adds). Second, tickets <strong>planned for Sprint 22 but never added</strong>. Third, the <strong>manual adds</strong> for Sprint 23. P-levels for the INCs come from ServiceNow.</p>
  <table>
    <thead>
      <tr><th>Status</th><th>Ticket</th><th>Description</th><th>Assignee</th><th class="sp">Pts</th></tr>
    </thead>
    <tbody>
${groupRow('already in Sprint 23 in Jira')}
${already.length ? already.map(r => row(r)).join('\n') : '      <tr><td colspan="5" class="none">None.</td></tr>'}
${groupRow('planned for Sprint 22, never added')}
${never.map(r => row(r)).join('\n')}
${groupRow('manual adds for Sprint 23 planning')}
${[...manual, ...incs].map(r => row(r)).join('\n')}
    </tbody>
    <tfoot>
      <tr><td colspan="4">Backlog candidates — ${candAll.length} items (${already.length} already in S23 + ${never.length} never added to S22 + ${manual.length + incs.length} manual adds). ${noEst(candAll).length ? esc(noEst(candJira).join(', ')) + (incs.length ? ' and the ' + incs.length + ' INCs' : '') + ' have no estimate.' : ''}</td><td class="sp">${spTxt(sum(candAll))}</td></tr>
    </tfoot>
  </table>
</section>

<section class="block">
  <h2>Sprint 23 by person</h2>
  <p class="hint">Carry-over from Sprint 22 plus backlog candidates and manual adds, grouped by current Jira assignee. Final allocation confirmed at planning. Points exclude tickets with no estimate.</p>
`;
  const personTbl = (name, rows, meta, foot) => `
  <div class="person">
    <h3><span>${esc(name)}</span><span class="meta">${meta}</span></h3>
    <table>
      <thead><tr><th>Status</th><th>Ticket</th><th>Description</th><th>Assignee in Jira</th><th class="sp">Pts</th></tr></thead>
      <tbody>
${rows.map(r => '  ' + row(r)).join('\n')}
      </tbody>
      <tfoot><tr><td colspan="4">${foot}</td><td class="sp">${rows.some(r => r.sp != null) ? spTxt(sum(rows)) : '—'}</td></tr></tfoot>
    </table>
  </div>
`;
  for (const p of order) {
    const rows = people.get(p).sort(byStatus);
    h += personTbl(p, rows, `${rows.length} ticket${rows.length === 1 ? '' : 's'} · ${spTxt(sum(rows))} pts`, 'Subtotal');
  }
  if (incs.length) h += personTbl('Unassigned (no Jira yet)', incs.map(r => ({ ...r, tags: [], assignee: '—' })), `${incs.length} items · — pts`, 'Subtotal: a Jira ticket and estimate are needed before planning');
  if (goutham.length) h += `
  <div class="note">
    <strong>Goutham Pogaku</strong> has moved to iPoker but is still the Jira assignee on ${goutham.length} ticket${goutham.length === 1 ? '' : 's'}: ${goutham.map(r => r.key).join(', ')} (${spTxt(sum(goutham))} pts). Reassign them before pulling any into Sprint 23.
  </div>
`;
  h += `</section>

<footer class="page">
  <p>
    Generated ${asOf} from Entain Jira Cloud, project POK, using the Jira REST API, the Jira Sprint-field changelog and the Greenhopper Sprint 22 report (board ${BOARD}, sprint ${S22}).
    Sprint 22 is ${s22State}. Point totals exclude tickets with no estimate. INC P-levels come from ServiceNow.
  </p>
</footer>

</div>
</body>
</html>
`;
  fs.writeFileSync(OUT, head + h, 'utf8');

  // summary for chat
  const L = (t, list) => console.log(t + ': ' + list.length + ' / ' + spTxt(sum(list)) + ' pts -> ' + list.map(r => r.key + '[' + r.status + '|' + r.assignee + '|' + spTxt(r.sp) + ']').join(', '));
  console.log('S22 state=' + s22.state + ' start=' + s22Start.toISOString() + ' end=' + s22End.toISOString() + ' | S23 state=' + s23.state);
  L('COMMITTED', committed); L('ADDED', addedRows); console.log('ADDED dates: ' + addedRows.map(r => r.key + '=' + r.addedLabel).join(', '));
  L('REMOVED', removed); L('COMPLETED', completed); L('NOT DONE', stillOpen); L('CARRY', carry);
  L('ALREADY S23', already); L('NEVER', never); L('MANUAL', manual); L('OLDER', older);
  console.log('Older dropped: ' + olderDropped.join(', '));
  console.log('S23 keys: ' + s23Keys.join(','));
  console.log('People: ' + order.map(p => p + '=' + people.get(p).length).join(', '));
})().catch(e => { console.error('FAILED:', e.message); process.exit(1); });
