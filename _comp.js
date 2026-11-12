const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const B = 'https://entain.atlassian.net';
(async () => {
  const comps = await (await fetch(B + '/rest/api/3/project/POK/components', { headers: H })).json();
  console.log('POK components: ' + (Array.isArray(comps) ? comps.length + ' -> ' + comps.map(c => c.name).join(' | ') : JSON.stringify(comps).slice(0, 200)));
  // .COM tickets over the last 6 months: which components and labels are used
  let token, n = 0; const comp = {}, lab = {};
  do {
    const r = await (await fetch(B + '/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({
      jql: 'project = POK AND "Assigned Team[Dropdown]" = "POK>.com Poker" AND created >= -180d', maxResults: 100, fields: ['components', 'labels'], nextPageToken: token }) })).json();
    if (!r.issues) { console.log('search error ' + JSON.stringify(r).slice(0, 300)); break; }
    for (const i of r.issues) { n++; for (const c of i.fields.components || []) comp[c.name] = (comp[c.name] || 0) + 1; for (const l of i.fields.labels || []) lab[l] = (lab[l] || 0) + 1; }
    token = r.nextPageToken;
  } while (token);
  const top = o => Object.entries(o).sort((a, b) => b[1] - a[1]).slice(0, 40).map(([k, v]) => k + '=' + v).join(', ');
  console.log('.COM tickets (180d): ' + n);
  console.log('components used: ' + (top(comp) || 'none'));
  console.log('labels used: ' + (top(lab) || 'none'));
  // Open .COM epics = current feature areas
  const e = await (await fetch(B + '/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({
    jql: 'project = POK AND issuetype = Epic AND "Assigned Team[Dropdown]" = "POK>.com Poker" AND statusCategory != Done ORDER BY created DESC', maxResults: 100, fields: ['summary', 'status'] }) })).json();
  console.log('open .COM epics: ' + (e.issues ? e.issues.length : 'err ' + JSON.stringify(e).slice(0, 200)));
  for (const i of e.issues || []) console.log('  ' + i.key + ' | ' + i.fields.status.name + ' | ' + i.fields.summary);
})();
