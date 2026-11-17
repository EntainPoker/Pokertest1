// Builds "JIRA ticket status overview.html" from live Jira.
// Scope: every Epic in POK with Assigned Team = POK>.com Poker, and the child tickets under them.
// One tab per status (fixed list, in the order of the Flow & WIP chart). Under each tab, one accordion
// per epic that has at least one child in that status; expanding shows only those children.
// Run:  node build.js      (from this folder)
const fs = require('fs');
const path = require('path');

const HOST = 'https://entain.atlassian.net';
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const OUT = path.join(__dirname, '..', 'JIRA ticket status overview.html');

const STATUSES = ['New', 'In Progress', 'Open', 'On Hold', 'Ready for Testing', 'Ready for Rollout', 'Review in Progress',
  'Testing in Progress', 'Tested OK', 'Blocked', 'Ready for Review', 'Fix In Progress', 'Fix Applied',
  'Ready for Estimation', 'In Assessment', 'Ready for Sprint', 'Accepted'];

async function search(jql, fields) {
  const out = []; let tok;
  do {
    const r = await fetch(HOST + '/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({ jql, maxResults: 100, fields, nextPageToken: tok }) });
    const d = await r.json();
    if (!r.ok) throw new Error(r.status + ' ' + JSON.stringify(d).slice(0, 300));
    out.push(...d.issues); tok = d.nextPageToken;
  } while (tok);
  return out;
}
const esc = s => String(s == null ? '' : s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const norm = s => String(s).trim().toLowerCase();

(async () => {
  // 1. .COM epics
  const epics = await search('project = POK AND issuetype = Epic AND "Assigned Team[Dropdown]" = "POK>.com Poker" ORDER BY key DESC',
    ['summary', 'status', 'assignee']);
  if (epics.length < 5) throw new Error('Only ' + epics.length + ' .COM epics returned - aborting, existing page left untouched');
  const epicByKey = new Map(epics.map(e => [e.key, e]));

  // 2. children of those epics (chunked)
  const keys = epics.map(e => e.key);
  const kids = [];
  for (let i = 0; i < keys.length; i += 80) {
    kids.push(...await search(`parent in (${keys.slice(i, i + 80).join(',')}) ORDER BY key`,
      ['summary', 'status', 'assignee', 'issuetype', 'parent', 'customfield_10042', 'updated']));
  }

  // 3. bucket: status -> epic -> tickets
  const want = new Map(STATUSES.map(s => [norm(s), s]));
  const buckets = new Map(STATUSES.map(s => [s, new Map()]));
  const other = {};
  for (const k of kids) {
    const st = want.get(norm(k.fields.status.name));
    if (!st) { other[k.fields.status.name] = (other[k.fields.status.name] || 0) + 1; continue; }
    const ek = k.fields.parent.key;
    const m = buckets.get(st);
    if (!m.has(ek)) m.set(ek, []);
    m.get(ek).push(k);
  }

  // 4. HTML
  const now = new Date();
  const asOf = now.toLocaleString('en-GB', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' });
  const slug = s => 's-' + s.toLowerCase().replace(/[^a-z0-9]+/g, '-');
  const total = s => [...buckets.get(s).values()].reduce((a, l) => a + l.length, 0);

  const tabs = STATUSES.map((s, i) =>
    `<button class="tab${i === 0 ? ' active' : ''}" data-tab="${slug(s)}">${esc(s.toUpperCase())} <span class="cnt">${total(s)}</span></button>`).join('\n      ');

  const panels = STATUSES.map((s, i) => {
    const m = buckets.get(s);
    const epicKeys = [...m.keys()].sort((a, b) => m.get(b).length - m.get(a).length || a.localeCompare(b, undefined, { numeric: true }));
    const body = epicKeys.length ? epicKeys.map(ek => {
      const e = epicByKey.get(ek);
      const list = m.get(ek).sort((a, b) => a.key.localeCompare(b.key, undefined, { numeric: true }));
      const rows = list.map(k => {
        const f = k.fields;
        const sp = f.customfield_10042 == null ? '–' : f.customfield_10042;
        return `<tr><td class="key"><a href="${HOST}/browse/${k.key}" target="_blank">${k.key}</a></td><td>${esc(f.summary.trim())}</td>` +
          `<td>${esc(f.issuetype.name)}</td><td>${esc(f.assignee ? f.assignee.displayName : 'Unassigned')}</td><td class="num">${sp}</td></tr>`;
      }).join('');
      return `<details class="epic"><summary><span class="caret">&#9656;</span>` +
        `<a class="ekey" href="${HOST}/browse/${ek}" target="_blank" onclick="event.stopPropagation()">${ek}</a>` +
        `<span class="ename">${esc(e.fields.summary.trim())}</span>` +
        `<span class="estat">${esc(e.fields.status.name)}</span>` +
        `<span class="ecnt">${list.length} ticket${list.length === 1 ? '' : 's'}</span></summary>` +
        `<table><thead><tr><th>Ticket</th><th>Summary</th><th>Type</th><th>Assignee</th><th class="num">SP</th></tr></thead><tbody>${rows}</tbody></table></details>`;
    }).join('\n') : '<p class="none">No tickets in this status.</p>';
    return `<section class="panel${i === 0 ? ' active' : ''}" id="${slug(s)}">
      <div class="phead"><h2>${esc(s)}</h2><span>${total(s)} tickets across ${epicKeys.length} epic${epicKeys.length === 1 ? '' : 's'}</span>
      ${epicKeys.length ? '<button class="mini" onclick="toggleAll(this,true)">Expand all</button><button class="mini" onclick="toggleAll(this,false)">Collapse all</button>' : ''}</div>
      ${body}
    </section>`;
  }).join('\n');

  const inScope = STATUSES.reduce((a, s) => a + total(s), 0);
  const otherTxt = Object.entries(other).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${esc(k)} (${v})`).join(', ');

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>JIRA ticket status overview</title>
<style>
  :root { --bg:#f4f5f7; --panel:#fff; --ink:#172b4d; --soft:#5e6c84; --line:#dfe1e6; --accent:#0052cc; --navy:#243357; }
  * { box-sizing: border-box; }
  body { margin:0; padding:24px; background:var(--bg); color:var(--ink); font:14px/1.5 -apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; }
  .wrap { max-width:1400px; margin:0 auto; }
  header.page { background:linear-gradient(135deg,#243357,#2f2b57); color:#fff; border-radius:8px; padding:18px 24px; margin-bottom:16px; }
  header.page h1 { margin:0 0 4px; font-size:22px; }
  header.page p { margin:0; color:#c9d1e6; font-size:12px; }
  .tabs { display:flex; flex-wrap:wrap; gap:6px; margin-bottom:16px; }
  .tab { border:1px solid var(--line); background:var(--panel); color:var(--ink); border-radius:6px; padding:7px 11px; font-size:12px; font-weight:700; letter-spacing:.03em; cursor:pointer; }
  .tab:hover { border-color:var(--accent); }
  .tab.active { background:var(--navy); color:#fff; border-color:var(--navy); }
  .tab .cnt { display:inline-block; min-width:20px; margin-left:4px; padding:0 6px; border-radius:10px; background:#dfe1e6; color:var(--ink); font-size:11px; }
  .tab.active .cnt { background:#fff; color:var(--navy); }
  .panel { display:none; background:var(--panel); border:1px solid var(--line); border-radius:8px; padding:16px 20px; }
  .panel.active { display:block; }
  .phead { display:flex; align-items:baseline; gap:12px; flex-wrap:wrap; margin-bottom:12px; padding-bottom:8px; border-bottom:2px solid var(--ink); }
  .phead h2 { margin:0; font-size:18px; }
  .phead span { color:var(--soft); font-size:13px; }
  .mini { margin-left:auto; border:1px solid var(--line); background:#fafbfc; border-radius:4px; padding:3px 9px; font-size:12px; cursor:pointer; }
  .mini + .mini { margin-left:0; }
  details.epic { border:1px solid var(--line); border-radius:6px; margin-bottom:8px; background:#fff; }
  details.epic > summary { list-style:none; cursor:pointer; padding:10px 14px; display:flex; align-items:center; gap:10px; background:#fafbfc; border-radius:6px; }
  details.epic > summary::-webkit-details-marker { display:none; }
  details.epic[open] > summary { border-bottom:1px solid var(--line); border-radius:6px 6px 0 0; }
  .caret { color:var(--soft); transition:transform .15s; }
  details.epic[open] .caret { transform:rotate(90deg); }
  .ekey { color:var(--accent); font-weight:700; text-decoration:none; white-space:nowrap; }
  .ename { flex:1; font-weight:600; }
  .estat { font-size:11px; color:var(--soft); background:#ebecf0; border-radius:3px; padding:1px 6px; white-space:nowrap; }
  .ecnt { font-size:12px; color:#fff; background:var(--accent); border-radius:10px; padding:1px 9px; white-space:nowrap; }
  table { width:100%; border-collapse:collapse; }
  th, td { padding:8px 14px; text-align:left; border-bottom:1px solid var(--line); vertical-align:top; }
  th { font-size:11px; text-transform:uppercase; letter-spacing:.05em; color:var(--soft); background:#fff; }
  tbody tr:last-child td { border-bottom:none; }
  tbody tr:hover { background:#f7f8f9; }
  td.key { white-space:nowrap; }
  td.key a { color:var(--accent); font-weight:700; text-decoration:none; }
  td.key a:hover, .ekey:hover { text-decoration:underline; }
  .num { text-align:right; white-space:nowrap; }
  .none { color:var(--soft); font-style:italic; }
  footer.page { color:var(--soft); font-size:12px; margin-top:12px; }
</style>
</head>
<body>
<div class="wrap">
  <header class="page">
    <h1>JIRA ticket status overview</h1>
    <p>.COM Poker epics (Assigned Team = POK&gt;.com Poker) &middot; ${epics.length} epics &middot; ${inScope} tickets in the statuses below &middot; Live Jira data as of ${esc(asOf)}</p>
  </header>
  <nav class="tabs">
      ${tabs}
  </nav>
  ${panels}
  <footer class="page">Source: Entain Jira Cloud, project POK. Tickets are the children of .COM-assigned epics. Tickets in other statuses are not shown${otherTxt ? ': ' + otherTxt : ''}.</footer>
</div>
<script>
  document.querySelectorAll('.tab').forEach(b => b.addEventListener('click', () => {
    document.querySelectorAll('.tab').forEach(x => x.classList.toggle('active', x === b));
    document.querySelectorAll('.panel').forEach(p => p.classList.toggle('active', p.id === b.dataset.tab));
  }));
  function toggleAll(btn, open) { btn.closest('.panel').querySelectorAll('details.epic').forEach(d => d.open = open); }
</script>
</body>
</html>
`;
  fs.writeFileSync(OUT, html);
  console.log('epics: ' + epics.length + ' | children: ' + kids.length + ' | in tabs: ' + inScope);
  console.log(STATUSES.map(s => s + '=' + total(s) + '/' + buckets.get(s).size + 'ep').join(' | '));
  console.log('other statuses (not shown): ' + (otherTxt || 'none'));
  console.log('wrote ' + OUT);
})().catch(e => { console.error('FAILED: ' + e.message); process.exit(1); });
