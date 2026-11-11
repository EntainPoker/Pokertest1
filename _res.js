const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Content-Type': 'application/json' };
(async () => {
  const t = await (await fetch('https://entain.atlassian.net/rest/api/3/issue/POK-41503/transitions?expand=transitions.fields', { headers: H })).json();
  const tr = t.transitions.find(x => x.to.name === 'Closed');
  console.log('allowed: ' + (tr.fields.resolution.allowedValues || []).map(v => v.name).join(' | '));
  for (const k of ['POK-41051', 'POK-41050', 'POK-40436', 'POK-41526', 'POK-41188']) {
    const f = (await (await fetch('https://entain.atlassian.net/rest/api/3/issue/' + k + '?fields=resolution,status', { headers: H })).json()).fields;
    console.log(k + ' -> ' + f.status.name + ' / ' + (f.resolution ? f.resolution.name : '-'));
  }
})();
