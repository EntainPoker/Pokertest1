const fs = require('fs');
const path = require('path');
const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');
const key = process.argv[2] || 'POK-41939';

const blocks = [...html.matchAll(/<tr class="epic"[\s\S]*?(?=<tr class="epic"|<\/tbody>)/g)];
const b = blocks.map(m => m[0]).find(x => new RegExp('browse/' + key + '"').test(x.slice(0, x.indexOf('</tr>') + 5)));
if (!b) { console.log('epic block not found'); process.exit(0); }

const ks = b.indexOf('<table class="kids">');
const kt = b.slice(ks, b.indexOf('</table>', ks));
const body = kt.slice(kt.indexOf('<tbody>'));

console.log('rows by <tr> count        : ' + (body.match(/<tr>/g) || []).length);
console.log('rows matching my anchor re: ' + (body.match(/<tr><td><a href="[^"]*?(POK-\d+)"[\s\S]*?<\/tr>/g) || []).length);
console.log('POK keys present in kids  : ' + [...new Set((body.match(/POK-\d+/g) || []))].length);
console.log('');
// Print each raw row so we can see which one differs
let i = 0;
for (const m of body.matchAll(/<tr>[\s\S]*?<\/tr>/g)) {
  i++;
  const k = (m[0].match(/(POK-\d+)/) || [])[1] || '(no key)';
  const cells = [...m[0].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1].replace(/<[^>]+>/g, '').trim());
  console.log(String(i).padStart(2) + '  ' + String(k).padEnd(11) + ' cells=' + cells.length + '  status=' + String(cells[3]).padEnd(12) + ' | ' + String(cells[2]).slice(0, 60));
}
