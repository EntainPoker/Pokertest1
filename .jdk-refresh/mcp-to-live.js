// Converts MCP search JSON batches (saved as .mcp-batch-*.json) into .live-pull.json
// in the normalized shape refresh-from-live.js expects:
//   { key, type, status, assignee, sp, parent, due, indEnd, summary }
const fs = require('fs');
const path = require('path');
const DIR = __dirname;

const files = fs.readdirSync(DIR).filter(f => /^\.mcp-batch-.*\.json$/.test(f)).sort();
if (!files.length) { console.error('no .mcp-batch-*.json files found'); process.exit(1); }

const byKey = new Map();
let raw = 0;
for (const f of files) {
  const j = JSON.parse(fs.readFileSync(path.join(DIR, f), 'utf8').replace(/^\uFEFF/, ''));
  const issues = j.issues || j; // accept either {issues:[...]} or [...]
  for (const it of issues) {
    raw++;
    const fld = it.fields || it;
    const type = (fld.issuetype && fld.issuetype.name) || it.type ||
                 (it.issuetype && it.issuetype.name) || '';
    const status = (it.status && (it.status.name || it.status)) ||
                   (fld.status && fld.status.name) || '';
    const assignee = (it.assignee && (it.assignee.display_name || it.assignee.displayName)) ||
                     (fld.assignee && (fld.assignee.displayName || fld.assignee.display_name)) ||
                     'Unassigned';
    const spRaw = (it.customfield_10042 && it.customfield_10042.value !== undefined)
                    ? it.customfield_10042.value
                    : (fld.customfield_10042 !== undefined ? fld.customfield_10042 : null);
    const parent = (it.parent && it.parent.key) || (fld.parent && fld.parent.key) || '';
    const due = it.duedate || fld.duedate || '';
    const indEndRaw = (it.customfield_10452 && it.customfield_10452.value !== undefined)
                        ? it.customfield_10452.value
                        : (fld.customfield_10452 !== undefined
                            ? (fld.customfield_10452 && fld.customfield_10452.value !== undefined ? fld.customfield_10452.value : fld.customfield_10452)
                            : '');
    const summary = it.summary || fld.summary || '';
    byKey.set(it.key, {
      key: it.key,
      type: type === 'Epic' ? 'Epic' : type,
      status,
      assignee: assignee === 'Unassigned' ? 'Unassigned' : assignee,
      sp: (spRaw === null || spRaw === undefined) ? null : spRaw,
      parent,
      due: due || '',
      indEnd: indEndRaw || '',
      summary,
    });
  }
}

const arr = [...byKey.values()];
fs.writeFileSync(path.join(DIR, '.live-pull.json'), JSON.stringify(arr, null, 0));
console.log('batches:', files.length, '| raw rows:', raw, '| unique keys:', arr.length,
            '| epics:', arr.filter(a => a.type === 'Epic').length,
            '| children:', arr.filter(a => a.type !== 'Epic' && a.parent).length);
