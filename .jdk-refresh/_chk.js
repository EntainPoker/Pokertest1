const { execSync } = require('child_process');
const load = (rev) => {
  const txt = execSync(`git show ${rev}:.jdk-refresh/.live-pull.json`, { cwd: __dirname + '/..', maxBuffer: 1 << 26 }).toString().replace(/^\uFEFF/, '');
  return new Map(JSON.parse(txt).map(i => [i.key, i]));
};
const A = load('f409720'), B = load('f8fe9d7');
const sp = i => parseFloat(i && i.sp) || 0;
let tA = 0, tB = 0; for (const i of A.values()) tA += sp(i); for (const i of B.values()) tB += sp(i);
console.log(`total SP in pull: before=${tA} after=${tB}`);
const rows = [];
for (const k of new Set([...A.keys(), ...B.keys()])) {
  const a = A.get(k), b = B.get(k);
  if (sp(a) !== sp(b) || (!!a !== !!b)) rows.push(`${k} | SP ${a ? sp(a) : 'absent'} -> ${b ? sp(b) : 'absent'} | ${(b || a).status} | parent ${(b || a).parent} | ${(b || a).summary.trim().slice(0, 60)}`);
}
console.log(rows.length + ' tickets with SP change or added/removed:'); rows.forEach(r => console.log('  ' + r));
