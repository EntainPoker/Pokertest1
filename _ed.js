const fs = require('fs');
const f = __dirname + '/German SAFE - Max 4 Tables Gameplay.html';
let t = fs.readFileSync(f, 'utf8');
const nl = t.includes('\r\n') ? '\r\n' : '\n';
const J = (...a) => a.join(nl);
const E = [
  ['  .risk { display: block;',
   '  .confirmed { display: block; margin-top: 8px; padding: 6px 10px; background: var(--ok-bg); color: var(--ok); border-left: 3px solid var(--ok); border-radius: 3px; font-size: 13px; font-weight: 600; }' + nl +
   '  .lg-ok { background: var(--ok-bg); color: var(--ok); }' + nl + '  .risk { display: block;'],
  ['  <span class="lg-e">', '  <span class="lg-ok">&#10004; Confirmed</span>' + nl + '  <span class="lg-e">'],
  ['across Cash, Fast Forward, Sit &amp; Go and MTT.', 'across Cash, Fast Forward, Sit &amp; Go, Spins and MTT.'],
  ['The warning shown when registering for an MTT / SNG with 4 tables open', 'The warning shown when registering for an MTT / SNG / Spins with 4 tables open'],
  ['The spec sets the 4-table cap for Cash, FF, SNG and MTT, and the only override it describes is the Yes option when registering for an SNG / MTT.',
   'The 4-table cap covers Cash, FF, SNG, Spins and MTT, and the only override is the Yes option when registering for an SNG / Spins / MTT.'],
  [J('    <p>Not covered by the spec. In 2020 no reporting to the regulator was required until a licence was issued (&ldquo;XMLs will need to be sent when this comes through in 2022&rdquo;).</p>',
     '    <span class="confirm">&#9888; Engineering / Platform to provide the current Safe Server events: table open/close, sit-out, auto-fold and tournament seating.</span>'),
   J('    <p>It is <b>not reported</b>. A tournament table blocked by the 4-table limit, and the player being sat out and blinded out on it, are not sent to the Safe Server as a pause event.</p>',
     '    <span class="confirmed">&#10004; Confirmed.</span>')],
  [J('    <p>Not stated in the spec.</p>', '    <span class="confirm">&#9888; Engineering to confirm.</span>'),
   J('    <p>When the <b>tournament begins</b> &ndash; the point at which the player\'s tournament table would load (or would load if it were not blocked by the 4-table limit).</p>',
     '    <span class="confirmed">&#10004; Confirmed.</span>')],
  [J('    <p>Not covered by the spec.</p>', '    <span class="confirm">&#9888; Engineering to confirm.</span>'),
   J('    <p><b>Yes.</b> This is considered <b>active participation</b>, even though the player has not attended or actively played.</p>',
     '    <span class="confirmed">&#10004; Confirmed.</span>')],
  [J('      <tr><td><b>Spins</b></td><td><span class="pill p-no">No</span></td>', '          <td class="ans">Not offered on .DE.</td>', '          <td class="cf">Confirm still true.</td></tr>'),
   J('      <tr><td><b>Spins</b></td><td><span class="pill p-ok">Yes</span></td>',
     '          <td class="ans">Offered (the 2020 spec said Spins would not be offered; this has changed). Same as MTT / SNG: with 4 tables active the player is <b>warned</b> they already have 4 tables active, but <b>can still register</b>. Counts towards the 4.</td>',
     '          <td class="cf">Recording to show the warning and the player still being able to register.</td></tr>')],
  ['    <li><b>An SNG fills while 4 tables are already open.</b> It starts immediately but cannot be opened.</li>',
   '    <li><b>An SNG or Spins fills while 4 tables are already open.</b> It starts immediately but cannot be opened, and the player is blinded out.</li>'],
  ['    <li><b>Engineering / Platform:</b> list the Safe Server events for table open/close, sit-out, auto-fold, registration and seating.</li>',
   '    <li><b>Engineering / Platform:</b> provide evidence of the Safe Server reporting &ndash; no pause event for a blocked table; a no-show reported as active participation from tournament start.</li>'],
];
for (const [o, n] of E) {
  const c = t.split(o).length - 1;
  if (c !== 1) throw new Error(`expected 1 match, found ${c}: ${o.slice(0, 70)}`);
  t = t.replace(o, () => n);
}
fs.writeFileSync(f, t);
console.log('OK ' + E.length + ' edits');
