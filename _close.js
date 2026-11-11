// Temp: close the POK-40379 children listed in the screenshots. Run with "go" to execute; otherwise dry run.
const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const HOST = 'https://entain.atlassian.net';
const GO = process.argv[2] === 'go';
const KEYS = [41503, 41502, 41501, 41500, 41499, 41498, 41497, 41493, 41492, 41483, 41482, 41478, 41477, 41473, 41472,
  41466, 41465, 41461, 41460, 41459, 41449, 41447, 41444, 41443, 41442, 41441, 41440, 41439, 41438, 41419, 41418,
  41417, 41416, 41415, 41049, 40431].map(n => 'POK-' + n);

(async () => {
  console.log((GO ? 'EXECUTE' : 'DRY RUN') + ' - ' + KEYS.length + ' tickets');
  let ok = 0, skip = 0, fail = 0;
  for (const k of KEYS) {
    const r = await fetch(`${HOST}/rest/api/3/issue/${k}?fields=summary,status,parent`, { headers: H });
    if (!r.ok) { console.log('FAIL read ' + k + ' ' + r.status); fail++; continue; }
    const f = (await r.json()).fields;
    const parent = f.parent ? f.parent.key : '-';
    if (parent !== 'POK-40379') { console.log(`SKIP ${k} parent=${parent}`); skip++; continue; }
    if (f.status.statusCategory.key === 'done') { console.log(`SKIP ${k} already ${f.status.name}`); skip++; continue; }
    const t = await (await fetch(`${HOST}/rest/api/3/issue/${k}/transitions?expand=transitions.fields`, { headers: H })).json();
    const tr = t.transitions.find(x => x.to.name.toLowerCase() === 'closed') || t.transitions.find(x => /close/i.test(x.name));
    if (!tr) { console.log(`FAIL ${k} no Closed transition from "${f.status.name}" (available: ${t.transitions.map(x => x.name + '->' + x.to.name).join(', ')})`); fail++; continue; }
    const req = Object.entries(tr.fields || {}).filter(([, v]) => v.required).map(([n]) => n);
    if (!GO) { console.log(`OK   ${k} | ${f.status.name} -> ${tr.to.name} via "${tr.name}" | required: ${req.join(',') || 'none'} | ${f.summary.trim()}`); ok++; continue; }
    const body = { transition: { id: tr.id } };
    if (req.includes('resolution')) body.fields = { resolution: { name: 'Done' } };
    const p = await fetch(`${HOST}/rest/api/3/issue/${k}/transitions`, { method: 'POST', headers: H, body: JSON.stringify(body) });
    if (p.ok) { console.log(`CLOSED ${k} | ${f.summary.trim()}`); ok++; }
    else { console.log(`FAIL ${k} ${p.status} ${(await p.text()).slice(0, 300)}`); fail++; }
  }
  console.log(`--- ok=${ok} skipped=${skip} failed=${fail}`);
})();
