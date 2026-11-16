const fs = require('fs');
const f = __dirname + '/German SAFE - Max 4 Tables Gameplay.html';
let t = fs.readFileSync(f, 'utf8');
const rep = (o, n) => { const c = t.split(o).length - 1; if (c !== 1) throw new Error('expected 1, found ' + c + ': ' + o.slice(0, 80)); t = t.replace(o, () => n); };

rep('<p>The platform does not choose and does not pause or close a table itself. To free a space, the <b>player closes one of their open tables</b>, then opens the waiting tournament from <b>My Tourneys</b>. There is no separate &ldquo;switch table&rdquo; option; closing a table is the only way to free a space.</p>',
    '<p>The platform never pauses or closes a table the player already has open. A tournament that <b>starts once the player already has 4 tables open</b> is the one placed into <b>sit-out / auto-fold</b>.</p>\n    <p>The player can then choose to close one of their open tables and open that tournament from <b>My Tourneys</b>. There is no separate &ldquo;switch table&rdquo; option; closing a table is the only way to free a space.</p>');
rep('The only way a player can end up with more than 4 tables is through <b>registered tournaments starting</b>.',
    'The only way a player can hold more than 4 <b>tournament seats</b> is through <b>registered tournaments starting</b>.');
fs.writeFileSync(f, t);
console.log('OK');
