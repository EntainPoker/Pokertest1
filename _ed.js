const fs = require('fs');
const f = __dirname + '/German SAFE - Max 4 Tables Gameplay.html';
let t = fs.readFileSync(f, 'utf8');
const nl = t.includes('\r\n') ? '\r\n' : '\n';
// Replace whole lines matching a fragment (line-based to avoid exact-whitespace issues)
const lines = t.split(nl);
const rep = (frag, newLine) => {
  const i = lines.findIndex(l => l.includes(frag));
  if (i < 0) throw new Error('not found: ' + frag);
  if (lines.findIndex((l, j) => j > i && l.includes(frag)) >= 0) throw new Error('multiple: ' + frag);
  lines[i] = newLine;
};
const drop = (frag, count) => {
  const i = lines.findIndex(l => l.includes(frag));
  if (i < 0) throw new Error('not found: ' + frag);
  lines.splice(i, count);
};
const indent = l => l.match(/^\s*/)[0];
const swap = (frag, a, b) => { const i = lines.findIndex(l => l.includes(frag)); if (i < 0) throw new Error('nf ' + frag); lines[i] = lines[i].split(a).join(b); };

swap('across Cash, Fast Forward, Sit &amp; Go, Spins and MTT.', 'Cash, Fast Forward, Sit &amp; Go, Spins and MTT', 'Cash, Fast Forward, Spins and MTT');
swap('The warning shown when registering for an MTT / SNG / Spins', 'MTT / SNG / Spins', 'MTT or Spins');
swap('The 4-table cap covers Cash, FF, SNG, Spins and MTT', 'Cash, FF, SNG, Spins and MTT, and the only override is the Yes option when registering for an SNG / Spins / MTT', 'Cash, FF, Spins and MTT, and the only override is the Yes option when registering for an MTT or Spins');
// Section 3 rows: drop SNG (3 lines) and Satellites (3 lines)
drop('<tr><td><b>Sit &amp; Go / MTSG</b>', 3);
drop('<tr><td><b>Satellites</b>', 3);
swap('Offered (the 2020 spec said Spins would not be offered', 'Same as MTT / SNG:', 'Same as MTT:');
swap('<li><b>An SNG or Spins fills while 4 tables are already open.</b>', '<b>An SNG or Spins fills while 4 tables are already open.</b>', '<b>A Spins fills while 4 tables are already open.</b>');
drop('<li><b>Satellite win that auto-registers</b>', 1);
// Late registration on "registration active"
const qi = lines.findIndex(l => l.includes('At what point is the registration considered active'));
const pi = lines.findIndex((l, j) => j > qi && l.includes('When the <b>tournament begins</b>'));
if (qi < 0 || pi < 0 || pi - qi > 4) throw new Error('registration answer not found');
lines.splice(pi + 1, 0, indent(lines[pi]) + '<p><b>Late registration:</b> if the player registers after the tournament has already begun (during late registration), the registration is <b>active immediately</b>, because the tournament is already running.</p>');
t = lines.join(nl);
fs.writeFileSync(f, t);
const left = (t.match(/SNG|Sit &amp; Go|MTSG|atellite/g) || []);
console.log('OK. leftover SNG/satellite mentions: ' + left.length + (left.length ? ' -> ' + left.join(',') : ''));
