// Regenerates the psv files + data-as-of.txt from .live-pull.json (a fresh Jira pull).
const fs = require('fs');
const path = require('path');
const DIR = __dirname;
const data = JSON.parse(fs.readFileSync(path.join(DIR, '.live-pull.json'), 'utf8').replace(/^\uFEFF/, ''));

const spVal = v => (v === null || v === undefined || v === '') ? '' : String(v).replace(/\.0$/, '');
const isEpic = i => i.type === 'Epic';

const epics = data.filter(isEpic);
const children = data.filter(i => !isEpic(i) && i.parent);

// epics.psv : key|status|assignee|sp
const epicsPsv = ['key|status|assignee|sp'];
for (const e of epics) epicsPsv.push([e.key, e.status, e.assignee, spVal(e.sp)].join('|'));
fs.writeFileSync(path.join(DIR, 'epics.psv'), epicsPsv.join('\n') + '\n');

// targets.psv : key|dueDate|indicativeEnd  (ISO yyyy-mm-dd or blank)
const iso = d => { if (!d) return ''; const m = String(d).match(/^(\d{4}-\d{2}-\d{2})/); return m ? m[1] : ''; };
const targetsPsv = ['key|dueDate|indicativeEnd'];
for (const e of epics) targetsPsv.push([e.key, iso(e.due), iso(e.indEnd)].join('|'));
fs.writeFileSync(path.join(DIR, 'targets.psv'), targetsPsv.join('\n') + '\n');

// child-updates.psv : key|status|assignee|sp  (every child, authoritative)
const cuPsv = ['key|status|assignee|sp'];
for (const c of children) cuPsv.push([c.key, c.status, c.assignee, spVal(c.sp)].join('|'));
fs.writeFileSync(path.join(DIR, 'child-updates.psv'), cuPsv.join('\n') + '\n');

// new-children.psv : key|parent|type|summary  (children the HTML baseline may not have)
const ncPsv = ['key|parent|type|summary'];
for (const c of children) ncPsv.push([c.key, c.parent, c.type, String(c.summary).replace(/\|/g, '/')].join('|'));
fs.writeFileSync(path.join(DIR, 'new-children.psv'), ncPsv.join('\n') + '\n');

// summaries.psv : key|type|summary  (live titles for ALL tickets, epics + children)
const sanitize = s => String(s == null ? '' : s).replace(/\|/g, '/').replace(/[\r\n]+/g, ' ').trim();
const sumPsv = ['key|type|summary'];
for (const i of data) sumPsv.push([i.key, i.type, sanitize(i.summary)].join('|'));
fs.writeFileSync(path.join(DIR, 'summaries.psv'), sumPsv.join('\n') + '\n');

// data-as-of.txt : now (the moment of the live pull)
fs.writeFileSync(path.join(DIR, 'data-as-of.txt'), new Date().toISOString().slice(0, 19));

console.log('epics:', epics.length, '| children:', children.length);
console.log('wrote epics.psv, targets.psv, child-updates.psv, new-children.psv, data-as-of.txt');
