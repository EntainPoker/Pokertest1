const fs = require('fs');
const f = __dirname + '/export-jql.txt';
fs.copyFileSync(f, f + '.bak-11Nov');
let t = fs.readFileSync(f, 'utf8');
const add = ['POK-46416', 'POK-46168', 'POK-46063'];
let n = 0;
t = t.replace(/(key in \(|parent in \()([^)]+)\)/g, (m, pre, list) => {
  const keys = list.split(',').map(s => s.trim());
  for (const k of add) if (!keys.includes(k)) keys.push(k);
  n++;
  return pre + keys.join(',') + ')';
});
if (n !== 2) throw new Error('expected 2 lists, found ' + n);
fs.writeFileSync(f, t);
console.log('export-jql.txt updated (both lists) with ' + add.join(', '));
