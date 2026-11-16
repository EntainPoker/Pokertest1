const fs = require('fs');
const f = __dirname + '/German SAFE - Max 4 Tables Gameplay.html';
let t = fs.readFileSync(f, 'utf8');
const rep = (o, n) => { const c = t.split(o).length - 1; if (c !== 1) throw new Error('expected 1, found ' + c + ': ' + o.slice(0, 90)); t = t.replace(o, () => n); };

// Section 1 questions back to the wording that was sent
rep('<div class="q">How is it ensured that the player can only actively participate in four tables simultaneously when the tournaments begin at 9:00 p.m.?</div>',
    '<div class="q">How is it ensured that the player can only play at four tables at the same time at 9 p.m.?</div>');
rep('<div class="q">Is the player informed that the limit has been reached, or is a game automatically paused or closed?</div>',
    '<div class="q">Is the player informed about this or is a game automatically &ldquo;paused&rdquo; or closed.</div>');
rep('<div class="q">If an automatic sit-out occurs, how does the platform determine which table or game is paused, closed or placed into auto-fold?</div>',
    '<div class="q">If a sit-out occurs automatically, how is it decided which table or game is &ldquo;paused&rdquo; or closed?</div>');
rep('<div class="q">How is any automatic pause or sit-out event reported to the German Safe Server?</div>',
    '<div class="q">How is a potential automatic pause reported to the Safe Server?</div>');
// Remove "The regulators have asked:" from section 1 only
rep('the player is already participating in cash games at two tables.</p>\n  <p class="q" style="margin-bottom:0">The regulators have asked:</p>',
    'the player is already participating in cash games at two tables.</p>');
// Q3 answer back
rep('<p>The platform never pauses or closes a table the player already has open. A tournament that <b>starts once the player already has 4 tables open</b> is the one placed into <b>sit-out / auto-fold</b>.</p>\n    <p>The player can then choose to close one of their open tables and open that tournament from <b>My Tourneys</b>. There is no separate &ldquo;switch table&rdquo; option; closing a table is the only way to free a space.</p>',
    '<p>The platform does not choose and does not pause or close a table itself. To free a space, the <b>player closes one of their open tables</b>, then opens the waiting tournament from <b>My Tourneys</b>. There is no separate &ldquo;switch table&rdquo; option; closing a table is the only way to free a space.</p>');
rep('The only way a player can hold more than 4 <b>tournament seats</b> is through <b>registered tournaments starting</b>.',
    'The only way a player can end up with more than 4 tables is through <b>registered tournaments starting</b>.');
// Q4 answer back to plain Confirmed
rep('<span class="confirmed">&#10004; Confirmed for a pause.</span>\n    <span class="confirm">&#9888; To confirm with Engineering: whether a <b>sit-out / auto-fold</b> event is reported to the Safe Server (the answer above covers a pause only).</span>',
    '<span class="confirmed">&#10004; Confirmed.</span>');
fs.writeFileSync(f, t);
console.log('OK');
