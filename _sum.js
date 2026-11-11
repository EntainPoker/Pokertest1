const fs = require('fs');
const dir = __dirname + '/_commontc/';
const out = {};
for (const sheet of ['GVC', 'LCG', 'UDC', 'PPAC']) {
  const lines = fs.readFileSync(dir + sheet + '.tsv', 'utf8').split(/\r?\n/).filter(Boolean);
  const hdr = lines[0].split('\t');
  for (const l of lines.slice(1)) {
    const c = l.split('\t'); if (!c[1]) continue;
    const r = Object.fromEntries(hdr.map((h, i) => [h, (c[i] || '').trim()]));
    const s = r.Service;
    const o = out[s] = out[s] || { sheets: new Set(), total: 0, nofb: 0, comments: {}, nofbNames: [], fbNames: [], evict: {}, pattern: {} };
    o.sheets.add(sheet);
    if (sheet !== 'GVC' && o.sheets.has('GVC')) continue; // count caches once (GVC is the main sheet)
    o.total++;
    const nofb = /^no/i.test(r['DB Fallback']);
    if (nofb) { o.nofb++; o.nofbNames.push(r['Cache Name']); } else o.fbNames.push(r['Cache Name']);
    const cm = r.Comments || '(none)'; o.comments[cm] = (o.comments[cm] || 0) + 1;
    o.evict[r.Eviction] = (o.evict[r.Eviction] || 0) + 1;
    o.pattern[r.Pattern] = (o.pattern[r.Pattern] || 0) + 1;
  }
}
for (const [s, o] of Object.entries(out).sort()) {
  console.log(`== ${s} [${[...o.sheets].join(',')}] caches=${o.total} noFallback=${o.nofb}`);
  console.log('   comments: ' + JSON.stringify(o.comments) + ' | pattern: ' + JSON.stringify(o.pattern));
  if (o.nofb) console.log('   noFB: ' + o.nofbNames.slice(0, 25).join(', ') + (o.nofbNames.length > 25 ? ' …+' + (o.nofbNames.length - 25) : ''));
  const nonReg = o.fbNames.filter(n => !/node|service|Url|class|container|Lookup/i.test(n));
  if (nonReg.length) console.log('   FB (non-registry): ' + nonReg.slice(0, 15).join(', ') + (nonReg.length > 15 ? ' …+' + (nonReg.length - 15) : ''));
}
