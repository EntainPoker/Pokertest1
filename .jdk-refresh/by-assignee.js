// Lists OPEN epics on the dashboard for the given assignee name(s),
// with summary, status, child ticket progress and dates.
//
// NOTE on parsing: epic blocks are found by splitting on '<tr class="epic"',
// the same way build.js does. Do NOT use a lookahead that stops at '</tbody>' -
// the nested kids table has its own </tbody>, which truncates the block and
// silently drops the last child row of every epic.
const fs = require('fs');
const path = require('path');
const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');

const names = (process.argv[2] || '').split(';').map(s => s.trim()).filter(Boolean);

const openStart = html.indexOf('Open JDK Epics');
const closedStart = html.indexOf('Closed JDK Epics');
const openSection = html.slice(openStart, closedStart);

const strip = s => s.replace(/<[^>]+>/g, '').trim();
const blocks = openSection.split('<tr class="epic"').slice(1);

let grand = { epics: 0, kids: 0, openKids: 0, sp: 0 };

for (const name of names) {
  const rows = [];
  for (const raw of blocks) {
    const b = '<tr class="epic"' + raw;
    const key = (b.match(/browse\/(POK-\d+)/) || [])[1];
    const epicRow = b.slice(0, b.indexOf('</tr>'));
    const cells = [...epicRow.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1]);
    const assignee = strip(cells[3] || '');
    if (assignee !== name) continue;
    const prog = b.match(/<small>(\d+)\/(\d+)<\/small>/) || [];

    const kids = [];
    const ks = b.indexOf('<table class="kids">');
    if (ks !== -1) {
      const endIdx = b.indexOf('</table>', ks);
      const kt = b.slice(ks, endIdx === -1 ? undefined : endIdx);
      for (const km of kt.matchAll(/<tr><td><a href="[^"]*?(POK-\d+)"[\s\S]*?<\/tr>/g)) {
        const kc = [...km[0].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(x => x[1]);
        kids.push({
          key: km[1],
          type: strip(kc[1] || ''),
          summary: strip(kc[2] || ''),
          status: strip(kc[3] || ''),
          assignee: strip(kc[4] || ''),
          sp: strip(kc[5] || '')
        });
      }
    }
    rows.push({
      key,
      summary: strip(cells[1] || ''),
      status: strip(cells[2] || ''),
      childSp: strip(cells[5] || ''),
      tickets: strip(cells[6] || ''),
      done: prog[1], all: prog[2],
      due: strip(cells[8] || ''),
      indEnd: strip(cells[9] || ''),
      kids
    });
  }

  console.log('\n=========== ' + name + ' \u2014 ' + rows.length + ' open epic(s) ===========');
  for (const r of rows) {
    const open = r.kids.filter(k => k.status !== 'Closed');
    // integrity check: parsed kid count must equal the epic's own ticket count
    const ok = String(r.kids.length) === String(r.all) ? '' : '  <-- MISMATCH parsed ' + r.kids.length + ' vs ' + r.all;
    console.log('\n' + r.key + '  [' + r.status + ']  ' + r.summary);
    console.log('   ' + r.done + '/' + r.all + ' done   child SP ' + r.childSp +
                '   due ' + r.due + '   indicative end ' + r.indEnd + ok);
    console.log('   ' + open.length + ' of ' + r.kids.length + ' tickets still open:');
    for (const k of open) {
      console.log('     ' + k.key.padEnd(11) + String(k.status).padEnd(12) + String(k.assignee).padEnd(30) +
                  'sp ' + String(k.sp).padEnd(3) + ' ' + k.summary);
    }
    grand.epics++; grand.kids += r.kids.length; grand.openKids += open.length;
    grand.sp += open.reduce((s, k) => s + (parseFloat(k.sp) || 0), 0);
  }
}
console.log('\n--- combined: ' + grand.epics + ' open epics, ' + grand.openKids +
            ' open tickets of ' + grand.kids + ', ' + grand.sp + ' open story points ---');
