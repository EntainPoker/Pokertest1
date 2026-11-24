const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json' };
const adf = n => !n ? '' : n.type === 'text' ? n.text : (n.content || []).map(adf).join(n.type === 'paragraph' || n.type === 'listItem' ? '\n' : '');
(async () => {
  const r = await fetch('https://entain.atlassian.net/rest/api/3/issue/POK-46254?fields=summary,status,assignee,reporter,issuetype,priority,customfield_10042,customfield_10020,parent,created,updated,description,comment,customfield_10449', { headers: H });
  if (!r.ok) { console.log('HTTP ' + r.status + ' ' + (await r.text()).slice(0, 200)); return; }
  const f = (await r.json()).fields;
  console.log('Summary : ' + f.summary);
  console.log('Type    : ' + f.issuetype.name + ' | Status: ' + f.status.name + ' | Priority: ' + (f.priority ? f.priority.name : '-'));
  console.log('Assignee: ' + (f.assignee ? f.assignee.displayName : 'Unassigned') + ' | Reporter: ' + (f.reporter ? f.reporter.displayName : '-'));
  console.log('Team    : ' + (f.customfield_10449 ? f.customfield_10449.value : '-') + ' | SP: ' + (f.customfield_10042 ?? '-'));
  console.log('Epic    : ' + (f.parent ? f.parent.key + ' - ' + f.parent.fields.summary : '-'));
  console.log('Sprints : ' + ((f.customfield_10020 || []).map(s => s.name + ' (' + s.state + ')').join('; ') || '-'));
  console.log('Created : ' + f.created.slice(0, 10) + ' | Updated: ' + f.updated.slice(0, 10));
  console.log('Description:\n' + adf(f.description).trim().slice(0, 1500));
  const c = (f.comment && f.comment.comments) || [];
  console.log('Comments: ' + c.length);
  for (const x of c.slice(-3)) console.log('  [' + x.created.slice(0, 10) + '] ' + x.author.displayName + ': ' + adf(x.body).trim().slice(0, 300));
})();
