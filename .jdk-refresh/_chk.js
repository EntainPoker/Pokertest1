const fs = require('fs');
const root = __dirname + '/../';
const html = fs.readFileSync(root + 'poker-jdk-epic-dashboard.html', 'utf8');
const live = new Map(JSON.parse(fs.readFileSync(__dirname + '/.live-pull.json', 'utf8').replace(/^\uFEFF/, '')).map(i => [i.key, i]));
console.log('sections: ' + [...html.matchAll(/<h2[^>]*>([^<]+)<\/h2>/g)].map(m => m[1]).join(' | '));
const blocks = html.split(/<tr class="epic"/).slice(1);
const epicSeen = {}, childSeen = {}; let wrong = [];
for (const b of blocks) {
  const ek = b.match(/browse\/([A-Z]+-\d+)/)[1];
  epicSeen[ek] = (epicSeen[ek] || 0) + 1;
  const ks = b.indexOf('<table class="kids">'); if (ks < 0) continue;
  const body = b.slice(ks, b.indexOf('</table>', ks));
  for (const m of body.matchAll(/<tr><td><a href="https:\/\/entain\.atlassian\.net\/browse\/([A-Z]+-\d+)"/g)) {
    const ck = m[1]; childSeen[ck] = (childSeen[ck] || []).concat(ek);
    const l = live.get(ck); if (l && l.parent !== ek) wrong.push(`${ck} shown under ${ek}, live parent ${l.parent}`);
  }
}
const dupE = Object.entries(epicSeen).filter(([, n]) => n > 1), dupC = Object.entries(childSeen).filter(([, a]) => a.length > 1);
console.log('epic rows: ' + blocks.length + ' | duplicate epics: ' + (dupE.map(x => x.join('x')).join(', ') || 'none'));
console.log('child rows: ' + Object.keys(childSeen).length + ' | children under >1 epic: ' + (dupC.map(([k, a]) => k + '[' + a + ']').join(', ') || 'none'));
console.log('children under the wrong epic vs Jira: ' + (wrong.length ? '\n  ' + wrong.join('\n  ') : 'none'));
const liveKids = [...live.values()].filter(i => i.type !== 'Epic' && i.parent);
const missing = liveKids.filter(i => !childSeen[i.key]);
console.log('live JDK children missing from dashboard: ' + (missing.length ? missing.map(i => i.key + '(' + i.parent + ')').join(', ') : 'none'));
for (const k of ['POK-41531', 'POK-41532', 'POK-43955']) console.log(k + ' -> ' + (childSeen[k] || ['NOT SHOWN']).join(','));
