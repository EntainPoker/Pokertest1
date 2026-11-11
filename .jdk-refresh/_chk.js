const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json' };
(async () => {
  for (const k of ['POK-41415', 'POK-41503', 'POK-41188']) {
    const d = await (await fetch(`https://entain.atlassian.net/rest/api/3/issue/${k}/changelog?maxResults=100`, { headers: H })).json();
    console.log('== ' + k);
    for (const h of d.values.filter(h => new Date(h.created) >= new Date('2026-11-09')))
      for (const x of h.items) console.log(`  ${h.created.slice(0, 19)} | ${h.author ? h.author.displayName : '?'} | ${x.field}: ${x.fromString} -> ${x.toString}`);
  }
})();
