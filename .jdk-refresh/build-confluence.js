// Builds a Confluence copy-paste version of poker-jdk-epic-dashboard.html.
// Same sections, numbers and epic tables as the dashboard; child-ticket rows are left out
// (Confluence cannot run the expand/collapse script). Colours use the Confluence editor palette
// and are written inline so they survive a paste. Run after build.js.
const fs = require('fs');
const path = require('path');
const ROOT = path.join(__dirname, '..');
const SRC = path.join(ROOT, 'poker-jdk-epic-dashboard.html');
const OUT = path.join(ROOT, 'poker-jdk-epic-dashboard-confluence.html');
let html = fs.readFileSync(SRC, 'utf8');

// Confluence palette
const NAVY = '#0747a6', HEAD = '#f4f5f7', LINE = '#c1c7d0', INK = '#172b4d';
const PILL = { prog: '#b3d4ff', closed: '#79f2c0', new: '#c1c7d0', hold: '#ffbdad', other: '#f4f5f7' };
const B = `border:1px solid ${LINE};padding:5px 7px;`;
const bg = c => ` bgcolor="${c}" data-highlight-colour="${c}" style="${B}background-color:${c};`;

const strip = s => s.replace(/<[^>]+>/g, '').replace(/\s+/g, ' ').trim();
// drop the hidden child-ticket rows (nested tables)
html = html.replace(/<tr id="[^"]*" class="kidrow">[\s\S]*?<\/table><\/td><\/tr>/g, '');

const title = strip((html.match(/<h1[^>]*>([\s\S]*?)<\/h1>/) || [])[1] || 'Poker JDK Upgrade - Epic Dashboard');
const hdrP = [...((html.match(/<div class="hdr">([\s\S]*?)<\/div>/) || [])[1] || '').matchAll(/<p[^>]*>([\s\S]*?)<\/p>/g)].map(m => strip(m[1]));
const kpis = [...html.matchAll(/<div class="mb"><div class="v">([\s\S]*?)<\/div><div class="l">([\s\S]*?)<\/div><\/div>/g)].map(m => [strip(m[1]), strip(m[2])]);

function convCell(inner, isTh) {
  // status pill -> coloured cell
  const pm = inner.match(/<span class="pill st-(\w+)">([\s\S]*?)<\/span>/);
  if (pm && strip(inner) === strip(pm[2])) {
    const c = PILL[pm[1]] || PILL.other;
    return `<td${bg(c)}color:${INK};font-size:11px;font-weight:700;white-space:nowrap;">${strip(pm[2])}</td>`;
  }
  // progress bar -> text bar
  const bm = inner.match(/<div class="bar"><span style="width:(\d+)%"><\/span><\/div>\s*<small>([\s\S]*?)<\/small>/);
  if (bm) {
    const pct = +bm[1], full = Math.round(pct / 10);
    const bar = `<span style="color:#00875a;">${'&#9608;'.repeat(full)}</span><span style="color:${LINE};">${'&#9608;'.repeat(10 - full)}</span>`;
    return `<td style="${B}white-space:nowrap;font-size:11px;">${bar} ${pct}% <span style="color:#6b778c;">(${strip(bm[2])})</span></td>`;
  }
  let txt = inner.replace(/<span class="caret">[\s\S]*?<\/span>\s*/g, '')
                 .replace(/ onclick="[^"]*"/g, '').replace(/ class="[^"]*"/g, '');
  txt = txt.replace(/<(?!\/?a\b|\/?b\b|\/?strong\b|br\b)[^>]+>/g, '').trim();
  if (isTh) return `<th${bg(NAVY)}color:#ffffff;font-size:11px;text-align:left;white-space:nowrap;">${txt}</th>`;
  return null; // caller styles numeric / plain cells
}

function convTable(tbl) {
  const rows = [...tbl.matchAll(/<tr([^>]*)>([\s\S]*?)<\/tr>/g)];
  let out = `<table data-layout="full-width" width="100%" style="border-collapse:collapse;width:100%;font-family:Arial,sans-serif;font-size:12px;"><tbody>`;
  for (const r of rows) {
    const attrs = r[1], body = r[2];
    const isTotal = /class="[^"]*total/.test(attrs);
    const cells = [...body.matchAll(/<(t[hd])([^>]*)>([\s\S]*?)<\/t[hd]>/g)];
    out += '<tr>';
    for (const c of cells) {
      const tag = c[1], cattr = c[2], inner = c[3];
      const span = (cattr.match(/colspan="(\d+)"/) || [])[0] || '';
      const conv = convCell(inner, tag === 'th');
      if (conv) { out += span ? conv.replace(/^<(t[hd])/, `<$1 ${span}`) : conv; continue; }
      const cls = (cattr.match(/class="([^"]*)"/) || [])[1] || '';
      let style = B + 'color:' + INK + ';';
      if (/\bnum\b/.test(cls)) style += 'text-align:right;white-space:nowrap;';
      if (/inprogsp/.test(cls)) style += 'color:#0747a6;font-weight:700;';
      if (/pendingsp/.test(cls)) style += 'color:#ff8b00;font-weight:700;';
      let txt = inner.replace(/<span class="caret">[\s\S]*?<\/span>\s*/g, '').replace(/ onclick="[^"]*"/g, '').replace(/ class="[^"]*"/g, '')
                     .replace(/<(?!\/?a\b|\/?b\b|\/?strong\b|br\b)[^>]+>/g, '').trim();
      if (isTotal) { out += `<td ${span}${bg(HEAD)}${style.replace(B, '')}font-weight:700;">${txt}</td>`; continue; }
      out += `<td ${span} style="${style}">${txt}</td>`;
    }
    out += '</tr>';
  }
  return out + '</tbody></table>';
}

// Sections: each <h2> and the content up to the next <h2>
const parts = html.split(/(?=<h2[^>]*>)/).slice(1);
let sections = '';
for (const p of parts) {
  const h2 = strip((p.match(/<h2[^>]*>([\s\S]*?)<\/h2>/) || [])[1] || '');
  const afterH2 = p.replace(/^<h2[^>]*>[\s\S]*?<\/h2>/, '');
  const firstTbl = afterH2.indexOf('<table');
  const intro = (firstTbl > 0 ? afterH2.slice(0, firstTbl) : '').replace(/<button[\s\S]*?<\/button>/g, '');
  const notes = [...intro.matchAll(/<(p|div)[^>]*class="(?:sub|note|hint|desc|small)[^"]*"[^>]*>([\s\S]*?)<\/\1>/g)].map(m => strip(m[2])).filter(Boolean);
  // the outer table of this section (top-level <table>...</table>)
  let tblHtml = '';
  if (firstTbl >= 0) {
    let depth = 0, i = firstTbl, end = -1;
    const re = /<\/?table\b[^>]*>/g; re.lastIndex = firstTbl;
    let m; while ((m = re.exec(afterH2))) { depth += m[0][1] === '/' ? -1 : 1; if (depth === 0) { end = re.lastIndex; break; } }
    if (end > 0) tblHtml = afterH2.slice(firstTbl, end);
  }
  sections += `<h2 style="color:${INK};">${h2}</h2>`;
  for (const n of notes) sections += `<p style="color:#6b778c;font-size:12px;"><em>${n}</em></p>`;
  if (tblHtml) sections += convTable(tblHtml);
  sections += '<p>&nbsp;</p>';
}

const kpiTable = `<table data-layout="full-width" width="100%" style="border-collapse:collapse;width:100%;font-family:Arial,sans-serif;"><tbody><tr>` +
  kpis.map(k => `<td${bg(HEAD)}text-align:center;"><span style="font-size:20px;font-weight:700;color:${NAVY};">${k[0]}</span><br><span style="font-size:10px;color:#6b778c;">${k[1].toUpperCase()}</span></td>`).join('') +
  `</tr></tbody></table>`;

const content = `<table data-layout="full-width" width="100%" style="border-collapse:collapse;width:100%;"><tbody><tr><td${bg(NAVY)}color:#ffffff;text-align:center;padding:14px;">` +
  `<span style="font-size:20px;font-weight:700;color:#ffffff;">${title}</span>` + hdrP.map(t => `<br><span style="font-size:11px;color:#ffffff;">${t}</span>`).join('') +
  `</td></tr></tbody></table><p>&nbsp;</p>` + kpiTable + '<p>&nbsp;</p>' + sections;

const page = `<!DOCTYPE html><html><head><meta charset="utf-8"><title>${title} - Confluence paste</title>
<style>body{font-family:Arial,sans-serif;margin:20px;color:${INK}}.bar{margin-bottom:14px;padding:10px 14px;background:#deebff;border-radius:4px;font-size:13px}
.bar button{margin-right:10px;padding:6px 14px;font-weight:600;cursor:pointer;background:#0052cc;color:#fff;border:0;border-radius:3px}#msg{color:#006644;font-weight:600}</style></head><body>
<div class="bar"><button onclick="copyIt()">Copy for Confluence</button><span id="msg"></span><br><br>
Click <b>Copy for Confluence</b>, open the Confluence page in edit mode, click into it and press <b>Ctrl+V</b>. Epic tables only &mdash; child tickets are on the live dashboard.</div>
<div id="holder">${content}</div>
<script>function copyIt(){var r=document.createRange();r.selectNodeContents(document.getElementById('holder'));var s=window.getSelection();s.removeAllRanges();s.addRange(r);var ok=document.execCommand('copy');s.removeAllRanges();document.getElementById('msg').textContent=ok?'Copied. Now paste into Confluence.':'Copy failed - select the content with the mouse and press Ctrl+C.';}</script>
</body></html>`;
fs.writeFileSync(OUT, page);
console.log(`wrote ${path.basename(OUT)} | kpis ${kpis.length} | sections ${parts.length} | ${(page.length / 1024).toFixed(0)} KB`);
