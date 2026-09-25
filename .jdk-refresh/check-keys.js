// Reports whether a given list of ticket keys appears on the dashboard,
// what status each shows, and which epic (and which section) it sits under.
const fs = require('fs');
const path = require('path');

const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');

const keys = (process.argv[2] || '').split(',').map(s => s.trim()).filter(Boolean);

const closedIdx = html.indexOf('Closed JDK Epics');

// Split the document into per-epic blocks (epic row + its kid table)
const blocks = [...html.matchAll(/<tr class="epic"[\s\S]*?(?=<tr class="epic"|<\/tbody>)/g)];

const loc = {};
for (const m of blocks) {
  const b = m[0];
  const ek = (b.match(/browse\/(POK-\d+)/) || [])[1];
  const est = (b.match(/<span class="pill [^"]*">([^<]*)<\/span>/) || [])[1];
  const section = m.index > closedIdx ? 'CLOSED section' : 'OPEN section';
  for (const k of keys) {
    if (new RegExp('browse/' + k + '"').test(b)) loc[k] = { epic: ek, epicStatus: est, section };
  }
}

let present = 0;
const missing = [];
for (const k of keys) {
  const re = new RegExp('<tr><td><a href="[^"]*' + k + '"[^>]*>[\\s\\S]*?<\\/tr>');
  const m = html.match(re);
  if (!m) { missing.push(k); continue; }
  present++;
  const st = (m[0].match(/<span class="pill [^"]*">([^<]*)<\/span>/) || [])[1];
  const cells = [...m[0].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1].replace(/<[^>]+>/g, '').trim());
  const assignee = cells[4] || '';
  const sp = cells[5] || '';
  const l = loc[k] || {};
  console.log(
    k.padEnd(10) +
    ' status: ' + String(st).padEnd(12) +
    ' assignee: ' + assignee.padEnd(26) +
    ' sp: ' + String(sp).padEnd(4) +
    ' under ' + String(l.epic).padEnd(10) +
    ' [' + String(l.epicStatus).padEnd(14) + '] ' + l.section
  );
}
console.log('---');
console.log('present on dashboard: ' + present + ' / ' + keys.length);
console.log('missing: ' + (missing.length ? missing.join(',') : 'none'));
