const fs = require('fs');
const path = require('path');
const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');
const key = process.argv[2] || 'POK-41939';

const blocks = [...html.matchAll(/<tr class="epic"[\s\S]*?(?=<tr class="epic"|<\/tbody>)/g)];
const b = blocks.map(m => m[0]).find(x => new RegExp('browse/' + key + '"').test(x.slice(0, x.indexOf('</tr>') + 5)));
const ks = b.indexOf('<table class="kids">');
const kt = b.slice(ks, b.indexOf('</table>', ks));
const body = kt.slice(kt.indexOf('<tbody>'));

const allKeys = [...new Set(body.match(/POK-\d+/g) || [])];
const matched = [...body.matchAll(/<tr>[\s\S]*?<\/tr>/g)].map(m => (m[0].match(/POK-\d+/) || [])[1]);
console.log('all keys in kids : ' + allKeys.join(', '));
console.log('keys matched     : ' + matched.join(', '));
console.log('MISSING          : ' + allKeys.filter(k => !matched.includes(k)).join(', '));
console.log('');
console.log('--- raw tbody, first 2500 chars ---');
console.log(body.slice(0, 2500));
