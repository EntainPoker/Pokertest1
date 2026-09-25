// Compares each epic's current Indicative End on the dashboard against the
// value recorded in yesterday's 24 Aug pull, and reports the shift in days.
const fs = require('fs');
const path = require('path');
const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');

const prev = {
  'POK-41931': '17-Sep-26', 'POK-41952': '29-Sep-26', 'POK-41953': '29-Sep-26',
  'POK-41954': '29-Sep-26', 'POK-41955': '29-Sep-26', 'POK-41956': '22-Sep-26',
  'POK-42057': '17-Sep-26', 'POK-42058': '17-Sep-26', 'POK-42060': '17-Sep-26',
  'POK-42061': '17-Sep-26', 'POK-42062': '24-Sep-26', 'POK-42063': '24-Sep-26',
  'POK-42064': '24-Sep-26', 'POK-42067': '17-Sep-26', 'POK-42068': '17-Sep-26',
  'POK-42069': '03-Sep-26', 'POK-42070': '17-Sep-26', 'POK-42071': '17-Sep-26',
  'POK-42074': '17-Sep-26', 'POK-42075': '29-Sep-26', 'POK-42078': '17-Sep-26'
};

const MON = { Jan: 0, Feb: 1, Mar: 2, Apr: 3, May: 4, Jun: 5, Jul: 6, Aug: 7, Sep: 8, Oct: 9, Nov: 10, Dec: 11 };
function parse(s) {
  const m = s.match(/^(\d+)-(\w+)-(\d+)$/);
  if (!m) return null;
  return new Date(2000 + parseInt(m[3], 10), MON[m[2]], parseInt(m[1], 10));
}

const blocks = html.split('<tr class="epic"').slice(1);
let moved = 0, pulled = 0, pushed = 0;
console.log('epic        24 Aug      25 Aug      shift');
for (const raw of blocks) {
  const b = '<tr class="epic"' + raw;
  const k = (b.match(/browse\/(POK-\d+)/) || [])[1];
  if (!prev[k]) continue;
  const row = b.slice(0, b.indexOf('</tr>'));
  const cells = [...row.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1].replace(/<[^>]+>/g, '').trim());
  const now = cells[9];
  const a = parse(prev[k]), c = parse(now);
  if (!a || !c) continue;
  const d = Math.round((c - a) / 86400000);
  if (d === 0) continue;
  moved++;
  if (d > 0) pushed++; else pulled++;
  console.log(k + '  ' + prev[k].padEnd(12) + now.padEnd(12) + (d > 0 ? '+' : '') + d + 'd');
}
console.log('');
console.log('moved: ' + moved + '   pushed later: ' + pushed + '   pulled earlier: ' + pulled);
