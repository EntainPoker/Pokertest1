const fs = require('fs');
const raw = JSON.parse(fs.readFileSync(__dirname + '/.live-pull.json', 'utf8').replace(/^\uFEFF/, ''));
const items = Array.isArray(raw) ? raw : (raw.issues || raw.items || Object.values(raw)[0]);
console.log('records: ' + items.length + ' | sample keys: ' + Object.keys(items[0]).join(','));
const get = (o, ...names) => { for (const n of names) { if (o[n] !== undefined) return o[n]; if (o.fields && o.fields[n] !== undefined) return o.fields[n]; } return undefined; };
const s = v => (v && typeof v === 'object') ? (v.name || v.value || JSON.stringify(v)) : v;
const epics = items.filter(i => /epic/i.test(s(get(i, 'issuetype', 'type', 'issueType')) || ''));
console.log('epics in pull: ' + epics.length);
const since = new Date(Date.now() - 2 * 864e5);
for (const e of epics) {
  const upd = new Date(s(get(e, 'updated')) || 0);
  if (upd >= since) console.log('  updated<2d: ' + (e.key || get(e, 'key')) + ' | ' + s(get(e, 'status')) + ' | ' + s(get(e, 'summary')));
}
