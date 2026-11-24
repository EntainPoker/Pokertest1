const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64'), Accept: 'application/json', 'Accept-Language': 'en-GB' };
(async () => {
  const me = await fetch('https://entain.atlassian.net/rest/api/3/myself', { headers: H });
  console.log('/myself -> HTTP ' + me.status + (me.ok ? ' | ' + (await me.json()).displayName : ' | ' + (await me.text()).slice(0, 150)));
  for (const k of ['POK-46254', 'POK-46263', 'POK-46453']) {
    const r = await fetch('https://entain.atlassian.net/rest/api/3/issue/' + k + '?fields=summary,status', { headers: H });
    const b = r.ok ? await r.json() : null;
    console.log(k + ' -> HTTP ' + r.status + (b ? ' | ' + b.fields.status.name + ' | ' + b.fields.summary : ' | ' + (await r.text()).slice(0, 150)));
  }
  const s = await fetch('https://entain.atlassian.net/rest/api/3/search/jql', { method: 'POST', headers: { ...H, 'Content-Type': 'application/json' }, body: JSON.stringify({ jql: 'key = POK-46254', maxResults: 1, fields: ['summary', 'status'] }) });
  const sb = await s.json();
  console.log('search key = POK-46254 -> HTTP ' + s.status + ' | issues: ' + ((sb.issues || []).length) + (sb.errorMessages ? ' | ' + sb.errorMessages.join(' ') : ''));
})();
