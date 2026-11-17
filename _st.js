const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const B = 'https://entain.atlassian.net';
async function search(jql, fields) {
  const out = []; let tok;
  do {
    const r = await fetch(B + '/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({ jql, maxResults: 100, fields, nextPageToken: tok }) });
    const d = await r.json();
    if (!r.ok) throw new Error(JSON.stringify(d).slice(0, 300));
    out.push(...d.issues); tok = d.nextPageToken;
  } while (tok);
  return out;
}
(async () => {
  const fields = ['summary', 'status', 'assignee', 'issuetype', 'customfield_10042', 'parent', 'customfield_10020', 'statuscategorychangedate', 'updated', 'customfield_10449'];
  const base = 'project = POK AND status in ("Ready for Estimation", "Ready for Sprint")';
  const team = await search(base + ' AND "Assigned Team[Dropdown]" = "POK>.com Poker" ORDER BY status, key', fields);
  const board = await search(base + ' AND filter IN ("Board 520") ORDER BY key', ['status']).catch(() => null);
  // board 520 issues in these statuses (in case some lack the team field)
  const b520 = []; let s = 0;
  for (;;) {
    const r = await (await fetch(`${B}/rest/agile/1.0/board/520/issue?jql=${encodeURIComponent('status in ("Ready for Estimation", "Ready for Sprint")')}&fields=summary,status,assignee,customfield_10449&maxResults=100&startAt=${s}`, { headers: H })).json();
    if (!r.issues) { console.log('board error ' + JSON.stringify(r).slice(0, 200)); break; }
    b520.push(...r.issues); s += r.issues.length; if (!r.issues.length || s >= r.total) break;
  }
  const teamKeys = new Set(team.map(i => i.key));
  const onlyBoard = b520.filter(i => !teamKeys.has(i.key));
  const now = Date.now();
  const rows = team.map(i => {
    const f = i.fields;
    const since = f.statuscategorychangedate ? new Date(f.statuscategorychangedate) : null;
    return { key: i.key, status: f.status.name, type: f.issuetype.name, summary: f.summary.trim(), assignee: f.assignee ? f.assignee.displayName : 'Unassigned',
      sp: f.customfield_10042 == null ? '' : f.customfield_10042, epic: f.parent ? f.parent.key : '', sprint: (f.customfield_10020 || []).map(x => x.name).join('; '),
      updated: f.updated.slice(0, 10) };
  });
  fs.writeFileSync(__dirname + '/_st.json', JSON.stringify({ rows, onlyBoard: onlyBoard.map(i => ({ key: i.key, status: i.fields.status.name, team: i.fields.customfield_10449 ? i.fields.customfield_10449.value : '(none)', summary: i.fields.summary, assignee: i.fields.assignee ? i.fields.assignee.displayName : 'Unassigned' })) }, null, 1));
  const by = {}; for (const r of rows) by[r.status] = (by[r.status] || 0) + 1;
  console.log('team field = POK>.com Poker: ' + rows.length + ' ' + JSON.stringify(by));
  console.log('board 520 in these statuses: ' + b520.length + ' | on board but NOT team .COM: ' + onlyBoard.length);
  for (const r of rows) console.log([r.status, r.key, r.type, r.assignee, r.sp, r.epic, r.updated, r.sprint, r.summary].join(' | '));
  console.log('--- on board 520 without .COM team:');
  for (const i of onlyBoard) console.log([i.fields.status.name, i.key, i.fields.customfield_10449 ? i.fields.customfield_10449.value : '(none)', i.fields.assignee ? i.fields.assignee.displayName : 'Unassigned', i.fields.summary].join(' | '));
})().catch(e => console.error('FAILED ' + e.message));
