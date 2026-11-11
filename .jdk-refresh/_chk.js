const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const jqlTxt = fs.readFileSync(__dirname + '/export-jql.txt', 'utf8');
const listed = new Set((jqlTxt.match(/key in \(([^)]+)\)/)[1]).split(',').map(s => s.trim()));
(async () => {
  const r = await fetch('https://entain.atlassian.net/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({
    jql: 'project = POK AND issuetype = Epic AND (summary ~ "JDK" OR summary ~ "Java") ORDER BY created DESC', maxResults: 200, fields: ['summary', 'status', 'assignee', 'created', 'parent'] }) });
  const d = await r.json();
  console.log('JDK/Java epics found: ' + d.issues.length + ' | already listed: ' + d.issues.filter(i => listed.has(i.key)).length);
  for (const i of d.issues.filter(i => !listed.has(i.key))) {
    const k = await (await fetch('https://entain.atlassian.net/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({ jql: `parent = ${i.key}`, maxResults: 100, fields: ['status'] }) })).json();
    console.log(`  NEW ${i.key} | ${i.fields.status.name} | ${i.fields.assignee ? i.fields.assignee.displayName : 'Unassigned'} | created ${i.fields.created.slice(0, 10)} | parent ${i.fields.parent ? i.fields.parent.key : '-'} | children ${k.issues.length} | ${i.fields.summary}`);
  }
})();
