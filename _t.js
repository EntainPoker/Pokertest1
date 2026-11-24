// Diagnose token.txt without printing the token.
const fs = require('fs');
const p = 'C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt';
const st = fs.statSync(p);
const buf = fs.readFileSync(p);
const raw = buf.toString('utf8');
const hasBom = buf[0] === 0xEF && buf[1] === 0xBB && buf[2] === 0xBF;
const utf16 = (buf[0] === 0xFF && buf[1] === 0xFE) || (buf[0] === 0xFE && buf[1] === 0xFF);
const tok = raw.replace(/^\uFEFF/, '').trim();
const lines = raw.split(/\r?\n/).filter(l => l.trim());
console.log('file saved   : ' + st.mtime.toISOString());
console.log('bytes        : ' + buf.length + ' | BOM: ' + hasBom + ' | UTF-16: ' + utf16);
console.log('non-empty lines: ' + lines.length);
console.log('token length : ' + tok.length + ' | starts ATATT: ' + tok.startsWith('ATATT') + ' | spaces inside: ' + /\s/.test(tok) + ' | quotes: ' + /["']/.test(tok));
(async () => {
  for (const host of ['https://entain.atlassian.net']) {
    const H = { Authorization: 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + tok).toString('base64'), Accept: 'application/json' };
    const r = await fetch(host + '/rest/api/3/myself', { headers: H });
    console.log(host + '/myself -> HTTP ' + r.status + (r.ok ? ' | ' + (await r.json()).displayName : ''));
  }
})();
