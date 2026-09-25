// Full detail for one epic as it currently stands on the dashboard:
// epic row fields plus every child ticket (open and closed).
const fs = require('fs');
const path = require('path');
const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');

const key = (process.argv[2] || '').trim();
const strip = s => s.replace(/<[^>]+>/g, '').trim();

const closedStart = html.indexOf('Closed JDK Epics');
const blocks = html.split('<tr class="epic"').slice(1);
let offset = html.indexOf('<tr class="epic"');

let found = null;
let pos = offset;
for (const raw of blocks) {
  const b = '<tr class="epic"' + raw;
  const k = (b.match(/browse\/(POK-\d+)/) || [])[1];
  if (k === key) { found = { b, pos }; break; }
  pos += raw.length + '<tr class="epic"'.length;
}
if (!found) { console.log(key + ' not found on dashboard'); process.exit(0); }

const b = found.b;
const section = found.pos > closedStart ? 'CLOSED section' : 'OPEN section';
const epicRow = b.slice(0, b.indexOf('</tr>'));
const cells = [...epicRow.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1]);
const prog = b.match(/<small>(\d+)\/(\d+)<\/small>/) || [];

console.log('=== ' + key + ' ===');
console.log('summary        : ' + strip(cells[1] || ''));
console.log('status         : ' + strip(cells[2] || '') + '   (' + section + ')');
console.log('assignee       : ' + strip(cells[3] || ''));
console.log('epic SP        : ' + strip(cells[4] || ''));
console.log('child SP total : ' + strip(cells[5] || ''));
console.log('tickets        : ' + strip(cells[6] || ''));
console.log('progress       : ' + prog[1] + '/' + prog[2]);
console.log('due date       : ' + strip(cells[8] || ''));
console.log('indicative end : ' + strip(cells[9] || ''));
console.log('link           : https://entain.atlassian.net/browse/' + key);

const ks = b.indexOf('<table class="kids">');
if (ks === -1) { console.log('\nno child tickets'); process.exit(0); }
const endIdx = b.indexOf('</table>', ks);
const kt = b.slice(ks, endIdx === -1 ? undefined : endIdx);

const kids = [];
for (const km of kt.matchAll(/<tr><td><a href="[^"]*?(POK-\d+)"[\s\S]*?<\/tr>/g)) {
  const kc = [...km[0].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1]);
  kids.push({
    key: km[1], type: strip(kc[1] || ''), summary: strip(kc[2] || ''),
    status: strip(kc[3] || ''), assignee: strip(kc[4] || ''), sp: strip(kc[5] || '')
  });
}

console.log('\nchild tickets (' + kids.length + ') ' +
  (String(kids.length) === String(prog[2]) ? '- reconciles with epic ticket count' : '- MISMATCH vs ' + prog[2]));
console.log('');
for (const k of kids) {
  const mark = k.status === 'Closed' ? '[x]' : '[ ]';
  console.log('  ' + mark + ' ' + k.key.padEnd(11) + String(k.type).padEnd(8) +
    String(k.status).padEnd(12) + String(k.assignee).padEnd(31) + 'sp ' + String(k.sp).padEnd(4) + k.summary);
}
const open = kids.filter(k => k.status !== 'Closed');
console.log('\nopen: ' + open.length + '   closed: ' + (kids.length - open.length) +
  '   open SP: ' + open.reduce((s, k) => s + (parseFloat(k.sp) || 0), 0));
const byA = {};
for (const k of open) byA[k.assignee] = (byA[k.assignee] || 0) + 1;
console.log('open tickets by owner: ' + Object.entries(byA).map(([a, n]) => a + ' (' + n + ')').join(', '));
