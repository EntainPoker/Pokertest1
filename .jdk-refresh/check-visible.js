// Confirms the given keys now appear in the always-visible orphan panel,
// i.e. outside any display:none .kidrow block, so Ctrl+F can find them.
const fs = require('fs');
const path = require('path');
const html = fs.readFileSync(path.join(__dirname, '..', 'poker-jdk-epic-dashboard.html'), 'utf8');

const panelStart = html.indexOf('<h2 class="warn">');
const panelEnd = html.indexOf('</table>', panelStart);
const panel = html.slice(panelStart, panelEnd);

const keys = (process.argv[2] || 'POK-42248,POK-42291,POK-42277').split(',').map(s => s.trim());
for (const k of keys) {
  const inPanel = new RegExp('browse/' + k + '"').test(panel);
  console.log('  ' + k.padEnd(11) + (inPanel ? 'visible in top-level panel  -> Ctrl+F will find it' : 'NOT in panel'));
}
console.log('  panel spans chars ' + panelStart + '-' + panelEnd + ', contains no .kidrow: ' + !panel.includes('kidrow'));
