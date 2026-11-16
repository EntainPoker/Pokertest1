$f = "c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW\German SAFE - Max 4 Tables Gameplay.html"
$t = [System.IO.File]::ReadAllText($f)
$e = [ordered]@{
  # style + legend for confirmed answers
  '  .risk { display: block;' = '  .confirmed { display: block; margin-top: 8px; padding: 6px 10px; background: var(--ok-bg); color: var(--ok); border-left: 3px solid var(--ok); border-radius: 3px; font-size: 13px; font-weight: 600; }' + "`n" + '  .lg-ok { background: var(--ok-bg); color: var(--ok); }' + "`n" + '  .risk { display: block;';
  '  <span class="lg-e">' = '  <span class="lg-ok">&#10004; Confirmed</span>' + "`n" + '  <span class="lg-e">';
  # Q1 game types
  'across Cash, Fast Forward, Sit &amp; Go and MTT.' = 'across Cash, Fast Forward, Sit &amp; Go, Spins and MTT.';
  'The warning shown when registering for an MTT / SNG with 4 tables open' = 'The warning shown when registering for an MTT / SNG / Spins with 4 tables open';
  'The spec sets the 4-table cap for Cash, FF, SNG and MTT, and the only override it describes is the Yes option when registering for an SNG / MTT.' = 'The 4-table cap covers Cash, FF, SNG, Spins and MTT, and the only override is the Yes option when registering for an SNG / Spins / MTT.';
  # Safe Server - automatic pause
  '    <p>Not covered by the spec. In 2020 no reporting to the regulator was required until a licence was issued (&ldquo;XMLs will need to be sent when this comes through in 2022&rdquo;).</p>' + "`n" + '    <span class="confirm">&#9888; Engineering / Platform to provide the current Safe Server events: table open/close, sit-out, auto-fold and tournament seating.</span>' =
  '    <p>It is <b>not reported</b>. A tournament table that is blocked by the 4-table limit, and the player being sat out and blinded out on it, are not sent to the Safe Server as a pause event.</p>' + "`n" + '    <span class="confirmed">&#10004; Confirmed.</span>';
  # Registration active
  '    <p>Not stated in the spec.</p>' + "`n" + '    <span class="confirm">&#9888; Engineering to confirm.</span>' + "`n" + '  </div>' + "`n`n" + '  <div class="q">Is an active participation' =
  '    <p>When the <b>tournament begins</b> &ndash; the point at which the player''s tournament table would load (or would load if it were not blocked by the 4-table limit).</p>' + "`n" + '    <span class="confirmed">&#10004; Confirmed.</span>' + "`n" + '  </div>' + "`n`n" + '  <div class="q">Is an active participation';
  # Safe Server - no-show
  '    <p>Not covered by the spec.</p>' + "`n" + '    <span class="confirm">&#9888; Engineering to confirm.</span>' =
  '    <p><b>Yes.</b> This is considered <b>active participation</b> and is reported as such, even though the player has not attended or actively played.</p>' + "`n" + '    <span class="confirmed">&#10004; Confirmed.</span>';
  # Section 3 Spins row
  '      <tr><td><b>Spins</b></td><td><span class="pill p-no">No</span></td>' + "`n" + '          <td class="ans">Not offered on .DE.</td>' + "`n" + '          <td class="cf">Confirm still true.</td></tr>' =
  '      <tr><td><b>Spins</b></td><td><span class="pill p-ok">Yes</span></td>' + "`n" + '          <td class="ans">Offered (the 2020 spec said Spins would not be offered; this has changed). Same as MTT / SNG: with 4 tables active the player is <b>warned</b> they already have 4 tables active, but <b>can still register</b>. Counts towards the 4.</td>' + "`n" + '          <td class="cf">Recording to show the warning and the player still being able to register.</td></tr>';
  # Section 4 + next steps
  '    <li><b>An SNG fills while 4 tables are already open.</b> It starts immediately but cannot be opened.</li>' = '    <li><b>An SNG or Spins fills while 4 tables are already open.</b> It starts immediately but cannot be opened, and the player is blinded out.</li>';
  '    <li><b>Engineering / Platform:</b> list the Safe Server events for table open/close, sit-out, auto-fold, registration and seating.</li>' = '    <li><b>Engineering / Platform:</b> provide evidence of the Safe Server reporting: no pause event is reported for a blocked table, and a no-show is reported as active participation from tournament start.</li>'
}
foreach ($k in $e.Keys) {
  $n = ([regex]::Matches($t, [regex]::Escape($k))).Count
  if ($n -ne 1) { throw "Expected 1 match, found $n for: $($k.Substring(0,[Math]::Min(70,$k.Length)))" }
  $t = $t.Replace($k, $e[$k])
}
[System.IO.File]::WriteAllText($f, $t, (New-Object System.Text.UTF8Encoding($false)))
"OK " + $e.Count + " edits"
