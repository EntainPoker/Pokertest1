const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const AUTH = 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64');
(async () => {
  const r = await fetch('https://entain.atlassian.net/rest/api/3/search/jql', { method: 'POST', headers: { Authorization: AUTH, Accept: 'application/json', 'Content-Type': 'application/json' },
    body: JSON.stringify({ jql: 'parent = POK-45298 ORDER BY key', maxResults: 100, fields: ['summary', 'issuetype', 'priority', 'assignee', 'status', 'customfield_10449'] }) });
  const d = await r.json();
  console.log('children: ' + d.issues.length);
  for (const i of d.issues) console.log([i.key, i.fields.issuetype.name, i.fields.priority.name, i.fields.assignee && i.fields.assignee.displayName, i.fields.status.name, i.fields.customfield_10449 && i.fields.customfield_10449.value, i.fields.summary].join(' | '));
})();
