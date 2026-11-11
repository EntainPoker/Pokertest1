const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
const OLD = 'Plus 12 DB-backed service-registry caches (low risk, can go straight to QUERY_ONLY_REDIS).';
const NEW = 'The remaining caches are DB-backed (incl. 12 service-registry caches) and can go straight to QUERY_ONLY_REDIS.';
const keys = [];
for (let n = 46453; n <= 46476; n++) if (n !== 46454) keys.push('POK-' + n);
(async () => {
  for (const k of keys) {
    const r = await fetch(`https://entain.atlassian.net/rest/api/3/issue/${k}?fields=description,parent`, { headers: H });
    const f = (await r.json()).fields;
    if (!f.parent || f.parent.key !== 'POK-45298' || !f.description) continue;
    const s = JSON.stringify(f.description);
    if (!s.includes(OLD)) continue;
    const p = await fetch(`https://entain.atlassian.net/rest/api/3/issue/${k}`, { method: 'PUT', headers: H, body: JSON.stringify({ fields: { description: JSON.parse(s.split(OLD).join(NEW)) } }) });
    console.log((p.ok ? 'FIXED ' : 'FAILED ') + k);
  }
})();
