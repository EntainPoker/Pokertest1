const fs = require('fs');
const items = JSON.parse(fs.readFileSync(__dirname + '/.live-pull.json', 'utf8').replace(/^\uFEFF/, ''));
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const epics = items.filter(i => /epic/i.test(i.type)).map(i => i.key);
const byStatus = {}; for (const i of items.filter(i => /epic/i.test(i.type))) byStatus[i.status] = (byStatus[i.status] || 0) + 1;
console.log('epic statuses in pull: ' + JSON.stringify(byStatus));
(async () => {
  for (const [label, jql] of [
    ['epics status changed since 10 Nov', `key in (${epics.join(',')}) AND status changed AFTER "2026-11-10"`],
    ['children: SP changed since 10 Nov', `parent in (${epics.join(',')}) AND "Story Points" changed AFTER "2026-11-10"`],
  ]) {
    const r = await fetch('https://entain.atlassian.net/rest/api/3/search/jql', { method: 'POST', headers: H, body: JSON.stringify({ jql, maxResults: 100, fields: ['summary', 'status', 'customfield_10042'], expand: 'changelog' }) });
    const d = await r.json();
    if (!r.ok) { console.log(label + ' ERROR ' + JSON.stringify(d).slice(0, 300)); continue; }
    console.log('== ' + label + ': ' + d.issues.length);
    for (const i of d.issues) {
      const ch = (i.changelog ? i.changelog.histories : []).filter(h => new Date(h.created) >= new Date('2026-11-10'))
        .flatMap(h => h.items.filter(x => ['status', 'Story Points'].includes(x.field)).map(x => `${x.field}: ${x.fromString} -> ${x.toString} (${h.author ? h.author.displayName : '?'}, ${h.created.slice(0, 16)})`));
      console.log('  ' + i.key + ' | now ' + i.fields.status.name + ' | ' + ch.join('; ') + ' | ' + i.fields.summary.trim().slice(0, 70));
    }
  }
})();
