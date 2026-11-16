const fs = require('fs');
const f = __dirname + '/German SAFE - Max 4 Tables Gameplay.html';
let t = fs.readFileSync(f, 'utf8');
const E = [
  ['<div class="q">How is it ensured that the player can only play at four tables at the same time at 9 p.m.?</div>',
   '<div class="q">How is it ensured that the player can only actively participate in four tables simultaneously when the tournaments begin at 9:00 p.m.?</div>'],
  ['<div class="q">Is the player informed about this or is a game automatically &ldquo;paused&rdquo; or closed.</div>',
   '<div class="q">Is the player informed that the limit has been reached, or is a game automatically paused or closed?</div>'],
  ['<div class="q">If a sit-out occurs automatically, how is it decided which table or game is &ldquo;paused&rdquo; or closed?</div>',
   '<div class="q">If an automatic sit-out occurs, how does the platform determine which table or game is paused, closed or placed into auto-fold?</div>'],
  ['<div class="q">How is a potential automatic pause reported to the Safe Server?</div>',
   '<div class="q">How is any automatic pause or sit-out event reported to the German Safe Server?</div>'],
];
for (const [o, n] of E) {
  const c = t.split(o).length - 1;
  if (c !== 1) throw new Error('expected 1, found ' + c + ': ' + o.slice(0, 80));
  t = t.replace(o, () => n);
}
// add "The regulators have asked:" after the section 1 scenario
const scen = 'the player is already participating in cash games at two tables.</p>';
if (t.split(scen).length - 1 !== 1) throw new Error('scenario 1 not found');
t = t.replace(scen, () => scen + '\n  <p class="q" style="margin-bottom:0">The regulators have asked:</p>');
// Q4 answer: Rajendra confirmed the pause only; mark sit-out as still to confirm
const oldA = '<span class="confirmed">&#10004; Confirmed.</span>';
const q4 = t.indexOf('How is any automatic pause or sit-out event reported to the German Safe Server?');
const a4 = t.indexOf(oldA, q4);
const s2 = t.indexOf('<h2>2. Tournament Registration');
if (q4 < 0 || a4 < 0 || a4 > s2) throw new Error('Q4 answer not found');
t = t.slice(0, a4) + '<span class="confirmed">&#10004; Confirmed for a pause.</span>\n    <span class="confirm">&#9888; To confirm with Engineering: whether a <b>sit-out / auto-fold</b> event is reported to the Safe Server (the answer above covers a pause only).</span>' + t.slice(a4 + oldA.length);
fs.writeFileSync(f, t);
console.log('OK');
