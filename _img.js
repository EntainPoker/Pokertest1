const fs = require('fs');
const f = __dirname + '/German SAFE - Max 4 Tables Gameplay.html';
let t = fs.readFileSync(f, 'utf8');
const D = 'C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/';
const P = 'C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Pictures/Screenshots/';
const shots = [
  [D + 'MTT 4 tables.png', 'With 4 tables active, the player tries to register for a tournament (PartyPoker Tour Path Round 1) and is warned: &ldquo;You can only play 4 tables concurrently. Do you want to proceed?&rdquo;'],
  [D + 'Germany 4+ tables - MTT Success.png', 'After clicking <b>Yes</b>, the registration still goes through: &ldquo;Registration successful. This tournament has been added to your tournaments list.&rdquo;'],
  [P + 'Germany max 4 tables MTT.png', 'The same warning when registering for an MTT (The Sunday Carnival Sub-Feeder) with 4 tables active.'],
  [D + 'Germany max 4 Tables - more than 4.png', '<b>My Tourneys</b> shows every tournament the player is registered for or playing, with an <b>Open</b> button to open a tournament table once a space is free.'],
];
if (t.includes('id="evidence-shots"')) throw new Error('screenshots already added');
const figs = shots.map(([p, cap], i) => {
  const b64 = fs.readFileSync(p).toString('base64');
  return `    <figure class="shot"><img src="data:image/png;base64,${b64}" alt="Screenshot ${i + 1}"><figcaption><b>${i + 1}.</b> ${cap}</figcaption></figure>`;
}).join('\n');
const block = `
  <div id="evidence-shots">
    <h3 class="shots-h">Screenshots (bwin.de client, 16 Nov 2026)</h3>
${figs}
  </div>
`;
// insert at end of section 2 (the </section> just before section 3)
const s3 = t.indexOf('<h2>3. How the 4-table limit works by game type</h2>');
const end2 = t.lastIndexOf('</section>', s3);
if (s3 < 0 || end2 < 0) throw new Error('section markers not found');
t = t.slice(0, end2) + block + t.slice(end2);
const css = '  .shots-h { margin: 22px 0 10px; font-size: 15px; }\n  figure.shot { margin: 0 0 18px; border: 1px solid var(--line); border-radius: 6px; overflow: hidden; background: #fafbfc; }\n  figure.shot img { display: block; width: 100%; height: auto; }\n  figure.shot figcaption { padding: 8px 12px; font-size: 13px; color: var(--ink); border-top: 1px solid var(--line); }\n</style>';
t = t.replace('</style>', () => css);
fs.writeFileSync(f, t);
console.log('OK, size ' + Math.round(fs.statSync(f).size / 1024) + ' KB');
