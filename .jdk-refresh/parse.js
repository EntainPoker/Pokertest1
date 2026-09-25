// Parses the existing poker-jdk-epic-dashboard.html into a JSON model.
// Output: .jdk-refresh/model.json  { epics: [ {key,summary,epicSp,target,children:[{key,type,summary}]} ] }
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const SRC = path.join(ROOT, 'poker-jdk-epic-dashboard.html');
const OUT = path.join(__dirname, 'model.json');

const html = fs.readFileSync(SRC, 'utf8');

function decode(s) {
  return s
    .replace(/<[^>]+>/g, '')
    .replace(/&mdash;/g, '\u2014')
    .replace(/&ndash;/g, '\u2013')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&nbsp;/g, ' ')
    .trim();
}

// Split the doc into epic blocks. Each epic row starts with <tr class="epic" onclick="tog('xN')">
const epicSplit = html.split(/<tr class="epic"/).slice(1);

const epics = [];
for (const blockRaw of epicSplit) {
  const block = '<tr class="epic"' + blockRaw;

  // Epic key
  const keyM = block.match(/browse\/([A-Z]+-\d+)/);
  if (!keyM) continue;
  const key = keyM[1];

  // The epic <tr> ends at the first </tr>; cells within it
  const rowEnd = block.indexOf('</tr>');
  const row = block.slice(0, rowEnd);
  const cells = [...row.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(m => m[1]);
  // cells: 0 key, 1 summary, 2 status, 3 assignee, 4 epicSp, 5 childSp, 6 tickets, 7 progress, 8 target
  const summary = cells[1] ? decode(cells[1]) : '';
  const epicSp = cells[4] ? decode(cells[4]) : '';
  const target = cells[8] ? decode(cells[8]) : '';

  // Child rows live inside the following <table class="kids"> ... </table>
  const kidsStart = block.indexOf('<table class="kids">');
  const children = [];
  if (kidsStart !== -1) {
    const kidsEnd = block.indexOf('</table>', kidsStart);
    const kids = block.slice(kidsStart, kidsEnd);
    const body = kids.slice(kids.indexOf('<tbody>'));
    const rows = [...body.matchAll(/<tr>([\s\S]*?)<\/tr>/g)].map(m => m[1]);
    for (const r of rows) {
      const c = [...r.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(m => m[1]);
      if (c.length < 6) continue;
      const ck = (c[0].match(/browse\/([A-Z]+-\d+)/) || [])[1];
      if (!ck) continue;
      children.push({ key: ck, type: decode(c[1]), summary: decode(c[2]) });
    }
  }

  epics.push({ key, summary, epicSp, target, children });
}

fs.mkdirSync(__dirname, { recursive: true });
fs.writeFileSync(OUT, JSON.stringify({ epics }, null, 1));

// Reporting
const allChildKeys = [];
for (const e of epics) for (const c of e.children) allChildKeys.push(c.key);
const uniqueChildren = [...new Set(allChildKeys)];

console.log('epics parsed        :', epics.length);
console.log('child rows total    :', allChildKeys.length);
console.log('unique child keys   :', uniqueChildren.length);

// Which epics did the Jira fetch miss?
const psv = fs.readFileSync(path.join(__dirname, 'epics.psv'), 'utf8').trim().split(/\r?\n/).slice(1);
const fetched = new Set(psv.map(l => l.split('|')[0]));
const missing = epics.map(e => e.key).filter(k => !fetched.has(k));
console.log('epics NOT fetched   :', missing.length ? missing.join(', ') : 'none');

// Emit the child key list in batches for querying
const BATCH = 120;
const batches = [];
for (let i = 0; i < uniqueChildren.length; i += BATCH) batches.push(uniqueChildren.slice(i, i + BATCH));
fs.writeFileSync(path.join(__dirname, 'child-batches.txt'),
  batches.map((b, i) => `--- BATCH ${i + 1} (${b.length}) ---\n${b.join(',')}`).join('\n\n'));
console.log('child batches       :', batches.length, '(written to child-batches.txt)');
