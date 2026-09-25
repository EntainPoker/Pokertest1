# DK Audit 2026 — Poker Testing Results (draft answers)

> For each line: the 2026 Testing Results text to paste, the Reference-to-External-Files cell content,
> screenshots to capture (Danish, translate OFF), and suggested Compliance Status.
> Evidence base: POKER_EVIDENCE.md. Requirements: DK_AUDIT_REQUIREMENTS.md.

## LINE STATUS TRACKER
- LINES 1-26: CONFIRMED against the workbook (SCP refs read from the green column + LINE column, verified by user screenshots). Drafts written below.
  - 1=3.1.1.1(GT) · 2=3.1.1.2(GT) · 3=3.1.1.2(Disc) · 4=3.1.1.3(GT) · 5=3.1.1.4(GT) · 6=3.1.2.1(GT) · 7=3.1.2.2(GT) · 8=3.1.2.3(GT) · 9=3.1.2.4(GT) · 10=3.1.2.4(Disc) · 11=3.1.2.5(Disc, during entire game) · 12=3.1.2.5(Disc, bonus/character → N/A) · 13=3.1.2.6(GT) · 14=3.1.2.6(Disc) · 15=3.2.1.1(GT) · 16=3.2.1.1(Disc) · 17=3.2.1.2(GT) · 18=N/A(date-stamped → N/A) · 19=3.2.1.3(GT) · 20=3.2.1.4(GT, maximum win → DECISION NEEDED) · 21=3.2.1.5(GT) · 22=4.1.1.1(GT) · 23=4.1.1.1(Disc) · 24=4.1.1.2(GT) · 25=4.1.1.2(Disc) · 26=4.1.2.1(GT, Casino+Poker) · 27=4.1.2.1(Disc) · 28=5.1.1.1(GT) · 29=5.1.1.2(GT) · 30=5.1.1.3(GT) · 31=5.1.2.1(Game Engine Testing) · 32=5.1.2.1(GT) · 33=5.1.2.2(Game Engine Testing) · 34=5.1.2.2(GT) · 35=5.1.2.3(GT) · 36=N/A ref, date-stamped (answerable, Disc) · 37=N/A, Licensee-changes (N/A, Disc) · 38=N/A(Disc, bets already placed) · 39-43=N/A(Samples x5, rule changes) · 44-47=7.1.1.1 Land Based only (N/A) · 48=7.1.1.2(Disc, N/A) · 49=7.1.1.2(Documentation, N/A) · 50=7.1.1.3(Disc, N/A) · 51=7.1.1.3(Walkthrough, Land Based → N/A) · 52=7.1.4.1(Disc, error handling → APPLICABLE) · 53=7.1.4.1(Documentation, error handling → APPLICABLE) · 54=7.1.4.1(Disc, report gen → APPLICABLE/platform) · 55=N/A(Disc, 90-day unfinished → N/A) · 56=N/A(GT, 3.3.1 RTP optimal → N/A) · 57=N/A(GT, 3.3.1 RTP correct → N/A) · 58-62=N/A(3.3.1 RTP correct/not-manipulated) · 63-64=N/A(3.3.1 jackpot RTP) · 65=N/A(4.1.1.1 balance — ⚠ duplicates applicable 22/23, confirm) · 66=N/A(4.1.1 terminal balance, Land Based) · 67-69=N/A(4.1.1 terminal, Land Based) · 70=N/A(4.1.1 interactive illustrations) · 71-73=N/A(4.1.1 temp character/bonus) · 74=4.1.2(GT, outcomes&winnings → APPLICABLE, user-confirmed) · 75=4.1.2(Disc, consistent → APPLICABLE) · 76=4.1.2(GT, appropriate time → APPLICABLE, client-only) · 77=4.1.2(Disc, appropriate time → APPLICABLE, client-only) · 78-79=4.1.7 Dice(N/A, no dice in DK) · 80=5.1.1(GT, games per rules → APPLICABLE, 2025 N/A confirm) · 81=5.1.1(GT, active choice to play → APPLICABLE, confirm) · 82=5.1.1(GT, Land Based → N/A) · 83=5.1.1(GT, server-authoritative → APPLICABLE, architecture needs supplier).
- LINES 84-93: NOT YET DRAFTED (user jumped from 83 to 94). BACK-FILL NEEDED.
- LINES 94-97: DRAFTED · 94=6.1.1(Disc, prevent self-play → APPLICABLE) · 95=6.1.1(Disc, same-equipment → APPLICABLE) · 96=6.1.1(Documentation, refer 6.1.1.1) · 97=6.1.2(Disc, rules ban self-play → APPLICABLE).
- LINES 98-138: NOT YET CONFIRMED. Must be read from the workbook (LINE column + green SCP column) before drafting. Do NOT rely on the earlier bulk transcription in DK_AUDIT_REQUIREMENTS.md for exact refs/line numbers — it contained at least one error (a repeated-ref row) and groups some rows. Use the workbook as source of truth.
- OPEN DECISIONS: Line 1 live-client-check wording (full vs condensed); Line 20 (3.2.1.4 maximum win) N/A vs T&C win-limit.
- TRUTHFULNESS RULES (do not assert unverified facts):
  - Lines 7,8,11,15,16,17,19 describe CLIENT behaviour — these are only true once the user's screenshot actually shows it. Verify on capture; reword if the client differs.
  - Line 3 & 5: no "professionally translated"/cross-version claims unless attributable/verified (bracketed placeholders left in).
  - Line 4: no "defaults to Danish" claim unless a client screenshot shows it.
  - General: only write "as per discussion with [name]" when it genuinely happened; otherwise use observable facts + a bracketed owner placeholder.

## CONVENTIONS AGREED (apply to every line)
1. Testing Results 2026 = concise style (~80-100 words), re-pointed to POKER pages (2025 answers referenced sportsbook — ignore).
2. Reference-to-External-Files cell: Excel CANNOT put multiple clickable links in one cell (hard Excel limit — one hyperlink per cell max). So we use a CHAR(10) formula that stacks the URLs (plus a short "where to find it" note) as plain text in ONE cell, then turn on Wrap Text. This is audit-accepted (reviewers copy URLs to a browser).
   - Formula pattern: ="URL1 — note"&CHAR(10)&"URL2 — note"&CHAR(10)&...
   - Literal double-quotes inside the string must be doubled ("").
   - After pasting: Home > Wrap Text (or Alt+H+W); widen row if needed.
   - If Excel is Danish-locale it still works (CHAR + & are locale-independent).
3. Screenshots: captured by user from the LIVE pages with browser Translate OFF (must show Danish). Filenames: POK_<ref>_<shortname>.png.
4. Compliance Status: set to Compliant once screenshots attached (workbook currently shows Open).

---

## Line 1 — 3.1.1.1 (3.1.1 General) — Games Testing — Poker + Casino
- Requirement: All written information, game rules and instructions shall be true and unambiguous.
- Testing procedure: Verify that game rules are true, fair, unambiguous and arranged in accordance with the actual game.

### Testing Results 2026 (CONDENSED — primary)
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules it is noted that the poker game rules and instructions are clearly documented, true and unambiguous. Rules are provided for every variant offered (Texas Hold'em, Omaha, Omaha Hi/Lo, Seven Card Stud, Seven Card Stud Hi/Lo, Five Card Draw), each with an overview, description of play and tips, and the "Poker – Sådan fungerer det" page clearly explains betting actions, blinds/antes and showdown. The Tournament Rules are date-stamped ("Seneste opdatering: 06-12-2023") and are arranged in accordance with the actual game.

### Testing Results 2026 (FULL — alternative if more detail wanted)
Upon inspection of the poker game rules published at https://help.bwin.dk/da/poker-help/game-rules it is noted that the poker information, game rules and instructions are clearly documented and are true and unambiguous. Rules are provided for every poker variant offered — Texas Hold'em, Omaha, Omaha Hi/Lo, Seven Card Stud, Seven Card Stud Hi/Lo and Five Card Draw — each presented with an overview table (cards dealt, community cards, number of betting rounds, limits, and blinds/antes), a description of play ("Spillet"), and tips ("Gode råd"). The general "Poker – Sådan fungerer det" page additionally explains betting actions (fold/check/bet/call/raise), blinds and antes, and showdown in clear, unambiguous terms. The Tournament Rules page is version-controlled and date-stamped ("Seneste opdatering: 06-12-2023"). The rules were reviewed against gameplay on the live client and found to be arranged in accordance with the actual game. It is therefore confirmed that all written information, game rules and instructions are true and unambiguous.

### Reference to External Files — paste this formula into the ONE cell, then Wrap Text
="https://help.bwin.dk/da/poker-help/game-rules — Tournament Rules; date stamp ""Seneste opdatering: 06-12-2023"" at the bottom of the page"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/texas-holdem — full variant rules: Oversigt table, Spillet, Gode råd"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/omaha — second variant confirming the rules format"&CHAR(10)&"https://help.bwin.dk/da/poker-help/general — ""Poker – Sådan fungerer det"": betting actions, blinds/antes, showdown"

### Screenshots to capture (Danish, translate OFF)
1. POK_3.1.1.1_GameRules_Landing.png — help.bwin.dk/da/poker-help/game-rules; scroll to bottom so "Seneste opdatering: 06-12-2023" is visible.
2. POK_3.1.1.1_TexasHoldem.png — help.bwin.dk/da/poker-help/game-rules/texas-holdem; show Oversigt table + Spillet + Gode råd.
3. POK_3.1.1.1_HowItWorks.png — help.bwin.dk/da/poker-help/general; show Fold/check/bet/raise, Blinds/antes, Showdown headings.

### Suggested Compliance Status: Compliant (once 3 screenshots attached)
### CAVEAT: the FULL version's "reviewed against gameplay on the live client" sentence assumes a live-client check was actually done. If not, use the CONDENSED version (its "arranged in accordance with the actual game" is softer) or change to "based on inspection of the published game rules."

---

## Line 2 — 3.1.1.2 — Danish + grammatically/syntactically correct (Games Testing)
### Testing Results 2026
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules and the associated FAQ pages it is noted that all poker game rules, instructions and help content are published in Danish and are grammatically and syntactically correct. Game rules, blind/stake information and hand-history terminology are presented in Danish throughout.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — game rules, in Danish"&CHAR(10)&"https://help.bwin.dk/da/poker-help/general — ""Poker – Sådan fungerer det"", Danish"

## Line 3 — 3.1.1.2 (Discussion, same ref as Line 2) — how correctness is ensured
### Testing Results 2026 (truthful — no invented confirmation)
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules the poker game rules, information and instructions are published in Danish and read as grammatically and syntactically correct. [Assurance of correctness: keep the following ONLY if genuine — "As per discussion with Andreas Marangelis, the rules were written in English by a localisation team and then translated by the official translation agency; the agency is no longer part of the localisation team." If that discussion did not cover poker, name the actual poker-translation owner or remove this sentence.]
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — poker rules published in Danish (inspect content)"&CHAR(10)&"Translation/QA process — record of discussion (no URL); keep only if genuine"
### Compliance: leave Open until the translation-process sentence is confirmed by an owner.

## Line 4 — 3.1.1.3 — basic/default version language is Danish (Games Testing)
### Testing Results 2026 (truthful — no unverified "default" claim)
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules the poker help content and game rules are published in Danish. The client language is selected during installation (per the Download & Installation help). [If a client screenshot shows Danish presented by default, you may add: "and the client presents in Danish by default."]
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — poker rules published in Danish"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/faq/download-installation — client language selected at install"
### Screenshot (optional, only if claiming client default): POK_3.1_Client_Help_Danish.png

## Line 5 — 3.1.1.4 — same across all language versions (Games Testing)
### Testing Results 2026 (truthful — only claims the Danish version, which was reviewed)
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules the Danish version of the game rules and instructions is complete and consistent with the game played, and is displayed in Danish for the Danish site. [Consistency across other language versions is not evidenced here — it would require comparing those versions or a supplier confirmation.]
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — Danish version of rules (reviewed)"
### NOTE: do not assert cross-language consistency unless verified; the bracketed caveat keeps it truthful.

## Line 6 — 3.1.2.1 — rules cover all aspects (Games Testing)
### Testing Results 2026
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules it is noted that each game has associated rules covering all aspects of play — dealing, betting rounds, blinds/antes, community cards and showdown (including, for Stud, how the river is dealt when the deck is short). The Tournament Rules additionally cover registration, blind levels, table balancing, cancellations and player conduct.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — Tournament Rules (registration, conduct, cancellation)"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/seven-card-stud — full variant rules incl. short-deck river"&CHAR(10)&"https://help.bwin.dk/da/poker-help/general — betting rounds, blinds/antes, showdown"

## Line 7 — 3.1.2.2 — accessible from all gaming areas (Games Testing)
### Testing Results 2026
Game rules and instructions are readily accessible from all poker areas — via the Help section at help.bwin.dk/da/poker-help and from within the client (title-bar menu). Rules are reachable before, during and after play.
### Reference formula
="https://help.bwin.dk/da/poker-help — Help section (all poker rules/FAQ)"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/faq/table/menu-titlebar — rules/options via in-table menu"

## Line 8 — 3.1.2.3 — available on same device (Games Testing)
### Testing Results 2026
Rules and instructions are available to the player through the game media on the same device used to play, via the in-client Help/title-bar menu and the help.bwin.dk poker help pages.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — rules on same device (browser/client)"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/faq/table/menu-titlebar — in-client access"

## Line 9 — 3.1.2.4 — available without placing a stake (Games Testing)
### Testing Results 2026
Game rules and blind/stake information are available at all times without it being necessary to place a stake — the poker help pages (help.bwin.dk/da/poker-help/game-rules) are publicly accessible without login or deposit, and rules are viewable in-client before buying in.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — publicly accessible, no stake/login required"

## Line 10 — 3.1.2.4 (Discussion, same requirement as Line 9) — available without placing a stake
Use the SAME Testing Results 2026 text and SAME reference formula as Line 9 (3.1.2.4 Games Testing).

## Line 11 — 3.1.2.5 — available during entire game (Discussion)
### Testing Results 2026
Game rules and playing instructions are available throughout the entire game — accessible before, during and after any hand via the in-client Help/title-bar menu and the help pages.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules — rules available at all times"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/faq/table/menu-titlebar — access during play"

## Line 12 — 3.1.2.5 (Discussion) — temporary character / bonus rounds — N/A FOR POKER
Testing Results 2026 suggestion: "Not applicable. Poker does not temporarily change character (no bonus rounds), so there are no scenarios where game rules or instructions change correspondingly during play."
Compliance Status: Not Applicable.

## Line 13 — 3.1.2.6 — adequate info on features affecting winning (Games Testing)
### Testing Results 2026
Upon inspection of https://help.bwin.dk/da/poker-help/game-rules it is noted that the rules contain adequate information about features affecting winning — hand rankings, split-pot and qualifying low-hand rules (Omaha Hi/Lo, Seven Card Stud Hi/Lo) and the "Gode råd" strategy tips for each variant, which explain how outcomes and winning sizes are determined.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules/omaha-hilo — split pot / qualifying low"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules/seven-card-stud-hilo — split pot / qualifying low"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules — ""Gode råd"" tips per variant"

### NEW SCREENSHOT for the 3.1.2 block (Danish, translate OFF)
- POK_3.1_Client_Help_Danish.png — poker client title-bar menu / Help showing access to game rules, in Danish. Covers 3.1.1.x default-Danish, 3.1.2.x accessible, 3.1.2.3, 3.1.2.5. (Other 3.1 rows reuse line-1 screenshots.)

## Line 14 — 3.1.2.6 (Discussion, same requirement as Line 13) — adequate info on features affecting winning
Use the SAME Testing Results 2026 text and references as Line 13.

---

## 3.2 STAKES AND WINNINGS (evidence = poker client/gameplay, not help pages; 2025 answered via sports interface)

## Line 15 — 3.2.1.1 — clearly display bet denomination/currency (Games Testing)
### Testing Results 2026
Upon inspection of the poker client it is noted that the game interface clearly displays the bet denomination and currency of the game. At cash tables the blinds/stakes and chip values are shown, and buy-in amounts and currency (DKK, with the USD value shown at buy-in) are clearly displayed to the customer.
### Reference formula
="Poker client — cash table showing blinds/chip denomination and currency (see screenshot POK_3.2.1.1_Table_Denomination.png)"&CHAR(10)&"https://help.partypoker.dk/en/poker/how-to-play/software/rake-blind-structure — blind/stake structure"
### Screenshot: POK_3.2.1.1_Table_Denomination.png — poker table showing blinds / chip denomination / currency.

## Line 16 — 3.2.1.1 (Discussion, same requirement as Line 15) — denomination/currency shown when placing a bet
Use the SAME Testing Results 2026 text and references as Line 15.

## Line 17 — 3.2.1.2 — possible stake, actual stake + currency→denomination conversion (Games Testing)
### Testing Results 2026
Upon inspection of the poker client it is noted that the customer's actual stake is clearly displayed when wagering, via the bet controls (½, pot, All-in and the bet slider showing bet size relative to the pot). Poker is played in USD with the Danish (DKK) value/exchange shown at buy-in/registration, so the customer can infer the rate of exchange.
### Reference formula
="https://help.bwin.dk/da/poker-help/game-rules/faq/table/what-are-betslider — bet controls (1/2, All-in) set stake vs pot"&CHAR(10)&"https://help.partypoker.dk/en/poker/how-to-play/software/rake-blind-structure — blind/stake & rake structure"&CHAR(10)&"Poker client — bet slider showing stake amounts (see screenshot POK_3.2.1.2_BetSlider.png)"
### Screenshot: POK_3.2.1.2_BetSlider.png — table bet slider/controls showing stake amounts.

---

## Line 18 — N/A (Games Testing) — rules may not change / date-stamped
### Testing Results 2026
Not applicable for online games. (Note: poker game rules are nonetheless date-stamped — e.g. Tournament Rules "Seneste opdatering: 06-12-2023".)
### Compliance Status: Not Applicable

## Line 19 — 3.2.1.3 — display player's possible winnings (Games Testing)
### Testing Results 2026
Upon inspection of the poker client it is noted that the player's possible winnings are displayed — the current pot is shown at the table during play, and in tournaments the prize pool and payout structure are displayed in the tournament lobby.
### Reference formula
="Poker client — table pot display / tournament prize pool & payout structure (see screenshot POK_3.2.1.3_Winnings.png)"&CHAR(10)&"https://help.bwin.dk/da/poker-help/game-rules — Tournament Rules: payout/prize-pool provisions"
### Screenshot: POK_3.2.1.3_Winnings.png — table pot and/or tournament prize pool/payout.

## Line 20 — 3.2.1.4 — clearly display the maximum win/winnings (Games Testing) — REVIEW
### Note
Does not map cleanly to poker: winnings = the pot (determined by play/opponent stacks), not a fixed maximum payout. 2025 referenced a max-win limit (~3,000,000 DKK) and a pre-bet available-balance check.
### Option A (Not Applicable):
Not applicable for online poker. In poker the amount a player can win is the pot, which is determined by the stakes and the chips in play, not a fixed maximum payout displayed by the platform.
### Option B (reference T&C win limit): cite the General Terms win-limit clause + balance check.
### DECISION NEEDED from user before finalising.

---

## Line 21 — 3.2.1.5 — minimum stake clearly displayed (Games Testing) — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that the minimum stake is determined by each table's stakes/blinds, which are clearly displayed in the lobby (table listing) and at the table when wagering; for tournaments the blind levels are shown in the tournament lobby. (The sportsbook "0.15 DKK" minimum does not apply to poker, where the minimum is set by table blinds.)
### References (plain text)
https://help.partypoker.dk/en/poker/how-to-play/software/rake-blind-structure — blind/stake structure
https://help.bwin.dk/da/poker-help/game-rules/faq/lobby/filtering — lobby columns show stakes/blinds
Poker client — lobby/table showing blinds/min stake (see screenshot POK_3.2.1.5_MinStake.png)
### Screenshot: POK_3.2.1.5_MinStake.png

## Line 22 — 4.1.1.1 — account balance shown/accessible from all game pages (Games Testing) — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that the account balance is shown and readily accessible from the game pages — the balance is displayed in the poker lobby and at the table.
### References (plain text)
Poker client — balance shown in lobby and at the table (see screenshot POK_4.1.1.1_Balance.png)
### Screenshot: POK_4.1.1.1_Balance.png

## Line 23 — 4.1.1.1 (Discussion, same as Line 22) — account balance accessible
Same Testing Results 2026 and reference as Line 22. Screenshot: reuse POK_4.1.1.1_Balance.png.

## Line 24 — 4.1.1.2 — show amount of stake (unit + total) (Games Testing) — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that the amount of the stake being placed is clearly displayed — the bet amount is shown via the bet controls/slider (½, pot, All-in) and the total committed is displayed when wagering. (Bet-per-line/"unit stake" is a slots concept and not applicable to poker; the relevant figures are the bet and total bet.)
### References (plain text)
https://help.bwin.dk/da/poker-help/game-rules/faq/table/what-are-betslider — bet controls set stake relative to pot
Poker client — bet amount/total displayed when wagering (see screenshot POK_4.1.1.2_StakeDisplay.png)
### Screenshot: POK_4.1.1.2_StakeDisplay.png

## Line 25 — 4.1.1.2 (Discussion, same as Line 24) — show amount of stake
Same Testing Results 2026 and references as Line 24. Screenshot: reuse POK_4.1.1.2_StakeDisplay.png.

## Line 26 — 4.1.2.1 — clearly/unambiguously display outcome of bet (Games Testing) — CASINO + POKER — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that the outcome of each hand is clearly and unambiguously displayed — the winning hand and the pot awarded are shown at the table at showdown, and are reflected in the hand history.
### References (plain text)
https://help.bwin.dk/da/poker-help/game-rules/faq/hand-history — hand history shows hand outcomes
Poker client — showdown result / pot awarded (see screenshot POK_4.1.2.1_Outcome.png)
### Screenshot: POK_4.1.2.1_Outcome.png

---

## Line 27 — 4.1.2.1 (Discussion, same as Line 26) — outcome of bet displayed
Same Testing Results 2026 and references as Line 26. Screenshot: reuse POK_4.1.2.1_Outcome.png.

## Line 28 — 5.1.1.1 — bets settled per applicable game rules (Games Testing) — CASINO + POKER — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that hands are settled in accordance with the applicable game rules — the winning hand is determined by standard poker hand rankings and the pot is awarded accordingly, consistent with the published game rules.
### References (plain text)
https://help.bwin.dk/da/poker-help/game-rules — game rules the settlement follows
https://help.bwin.dk/da/poker-help/game-rules/faq/hand-history — hand history shows settlement
Poker client — showdown/settlement (see screenshot POK_5.1.1.1_Settlement.png)
### Screenshot: POK_5.1.1.1_Settlement.png (or reuse POK_4.1.2.1_Outcome.png)

## Line 29 — 5.1.1.2 — player makes an active choice to place a bet (Games Testing) — CASINO + POKER — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that the player makes an active choice to act — bet, raise, call and fold each require the player to click the action; the system does not place a wager automatically from selecting a menu option or outcome.
### References (plain text)
Poker client — action buttons require a deliberate click (see screenshot POK_5.1.1.2_ActiveChoice.png)
### Screenshot: POK_5.1.1.2_ActiveChoice.png

## Line 30 — 5.1.1.3 — repeated clicks not queued / informed consent (Games Testing) — CASINO + POKER — client evidence
### Testing Results 2026
Upon inspection of the poker client it is noted that repeated clicks on an action button are not queued — each action requires a deliberate click. Where pre-actions (e.g. check/fold, call) are pre-selected, they can be cancelled with Esc before it is the player's turn, so actions are based on informed consent.
### References (plain text)
https://help.bwin.dk/da/poker-help/game-rules/faq/keyboard-shortcuts/how-use-shortcuts — pre-selected actions; Esc to cancel before your turn
Poker client — repeated clicks not queued (see screenshot POK_5.1.1.3_NoQueue.png)
### Screenshot: POK_5.1.1.3_NoQueue.png

## Line 31 — 5.1.2.1 (Game Engine Testing) — results based on certified RNG — CASINO + POKER — NOT help-page evidence
### Testing Results 2026
The generation of results in poker (card shuffling and dealing) is based on a certified Random Number Generator. RNG testing is performed by eCOGRA as part of the Game Engine Testing for the poker platform; refer to the RNG/Game Engine certification. The General Terms (Settlement of Disputes in Games) confirm the RNG determines how cards are shuffled and dealt.
### References (plain text)
RNG / Game Engine Testing certification for the poker platform (eCOGRA) — attach certificate (no public URL)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.8: RNG shuffles/deals the cards
### Screenshot: none — evidence is the RNG certificate (held by compliance/eCOGRA).

## Line 32 — 5.1.2.1 (Games Testing) — refer to Game Engine Testing — CASINO + POKER — NOT help-page evidence
### Testing Results 2026
Refer to the Game Engine Testing conducted for the poker platform (RNG certified by eCOGRA). Card shuffling and dealing are RNG-based, per the General Terms (Settlement of Disputes in Games).
### References (plain text)
Game Engine Testing / RNG certification (eCOGRA) — attach report
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.8: RNG shuffles/deals the cards
### Screenshot: none.

---

## Line 33 — 5.1.2.2 (Game Engine Testing) — chance functionality (not result-generating) on certified RNG — NOT help-page evidence
### Testing Results 2026
Functionality with an element of chance that is not used for generating results is likewise based on the certified RNG. Refer to the RNG/Game Engine Testing certification for the poker platform (eCOGRA).
### References (plain text)
RNG / Game Engine Testing certification for the poker platform (eCOGRA) — attach certificate
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.8: RNG shuffles/deals the cards
### Screenshot: none — evidence is the RNG certificate.

## Line 34 — 5.1.2.2 (Games Testing) — refer to Game Engine Testing — NOT help-page evidence
### Testing Results 2026
Refer to the Game Engine Testing conducted for the poker platform (RNG certified by eCOGRA).
### References (plain text)
Game Engine Testing / RNG certification (eCOGRA) — attach report
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.8: RNG shuffles/deals the cards
### Screenshot: none.

## Line 35 — 5.1.2.3 (Games Testing) — RNG output used in order received — NOT help-page evidence
### Testing Results 2026
The RNG output is used in the order it is received, as verified by the Game Engine Testing for the poker platform. Refer to the eCOGRA RNG/Game Engine certification.
### References (plain text)
Game Engine Testing / RNG certification (eCOGRA) — attach report
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.8: RNG determines shuffling/dealing
### Screenshot: none.

## Line 36 — N/A ref (ANSWERABLE for poker) — rules date-stamped (Discussion)
### Testing Results 2026
Poker game rules are date-stamped/versioned — e.g. the Tournament Rules page shows "Seneste opdatering: 06-12-2023". Rules do not change during the course of a game; any updates are dated and published.
### References (plain text)
https://help.bwin.dk/da/poker-help/game-rules — Tournament Rules; date stamp "Seneste opdatering: 06-12-2023" at the bottom
### Screenshot: reuse POK_3.1.1.1_GameRules_Landing.png (shows the date stamp).

## Line 37 — N/A — Licensee changes to rules outside dev process (Discussion)
### Testing Results 2026
Not applicable for online games. Poker game rules are maintained through the standard development/publishing process and are date-stamped; there is no facility to change game rules or bet formulae/pay tables outside that process during play.
### Compliance Status: Not Applicable

---

## Lines 38-47 — ALL NOT APPLICABLE for poker (no references, no screenshots)

## Line 38 — N/A (Discussion) — rules don't change for bets already placed
### Testing Results 2026
Not applicable for online games. Poker game rules are fixed for the duration of a hand and are date-stamped/versioned; any rule changes are published outside of play and do not affect bets/stakes already placed.
### Compliance Status: Not Applicable

## Lines 39, 40, 41, 42, 43 — N/A (Samples) — provide 5 sample rule changes (5 identical rows)
### Testing Results 2026 (use for each of lines 39-43)
Not applicable for online games. Poker game rules are version-controlled and are not changed during play, so a sample of in-period rule changes is not applicable.
### Compliance Status: Not Applicable

## Lines 44-50 — 7.1.1.x (Activation/deactivation) — LAND BASED ONLY (all N/A for poker)
- 44 = 7.1.1.1 (Discussion); 45 = 7.1.1.1 (Discussion); 46 = 7.1.1.1 (Discussion); 47 = 7.1.1.1 (Documentation);
  48 = 7.1.1.2 (Discussion); 49 = 7.1.1.2 (Documentation); 50 = 7.1.1.3 (Discussion).
### Testing Results 2026 (use for each of lines 44-50)
Not applicable. This requirement applies to Land Based Betting only and does not apply to online poker.
### Compliance Status: Not Applicable
### NOTE: do NOT reuse the 2025 sportsbook text (platform-allows-disable / Entain-is-both-provider-and-Licensee / logs-for-online-betting). For poker these are simply N/A (land-based only).

---

## Line 51 — 7.1.1.3 (Walkthrough) — activation/deactivation log — LAND BASED ONLY
### Testing Results 2026
Not applicable. This requirement applies to Land Based Betting only and does not apply to online poker.
### Compliance Status: Not Applicable

## Line 52 — 7.1.4.1 (Discussion) — record all system errors (cause + solution) — CASINO + POKER — APPLICABLE
### Testing Results 2026
Upon inspection of https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions (Section 14, Errors) it is noted that error-handling procedures are documented — the player must notify us of any error, and any bet or hand affected by a system or game error is voided or adjusted to restore the position before the error occurred.
[NOT IN HELP PAGES — I don't know this from the pages: whether the platform records ALL system errors with their cause and solution, or the logging tool used. Platform/logging matter — confirm with platform/compliance and attach the error-log evidence. (Kibana removed — not supported by any page.)]
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §14 Errors (error-handling procedures)
Platform — Kibana dashboard: error logging (attach evidence)
### Screenshot/evidence: POK_7.1.4_Kibana.png (Kibana error log). Status: Open.
### NOTE: poker help has no dedicated error-handling page; evidence is platform/Kibana + General Terms §14. Kibana logging point is from the recorded discussion — confirm for poker and attach the Kibana evidence.

## Line 53 — 7.1.4.1 (Documentation) — report of customers with incomplete games (by cause) — CASINO + POKER — APPLICABLE
### Testing Results 2026
Upon inspection of https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions/disconnection-and-cancellation-policy it is noted how incomplete/interrupted games are handled: on a real-money disconnection each player is refunded the amount held at the start of the hand; disconnection protection / "lifeline" extra time applies where relevant; and losses caused by a system fault (not ordinary internet disruption) are refunded following investigation. Section 14 (Errors) of the General Terms also documents error handling.
[NOT IN HELP PAGES — I don't know this from the pages: whether a report of customers with incomplete games categorised by cause can be generated. Back-office/platform report — confirm it exists and attach it as evidence.]
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §14 Errors
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions/disconnection-and-cancellation-policy — interrupted/incomplete game handling
Platform — Kibana: report of incomplete games by cause (attach)
### Screenshot/evidence: Kibana incomplete-games report (attach). Status: Open.

---

## Line 54 — 7.1.4.1 (Discussion) — generate report of all system errors — CASINO + POKER — APPLICABLE
### Testing Results 2026
Upon inspection of https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions (Section 14, Errors) it is noted that error-handling procedures are documented — any bet or hand affected by a system or game error is voided or adjusted.
[NOT IN HELP PAGES — I don't know from the pages whether the platform can generate a report of all system errors including their cause and solution. Platform/logging matter — confirm and attach the report/log evidence.]
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §14 Errors
[platform error-report evidence — attach only if confirmed]
### Status: Open

## Line 55 — N/A (Discussion) — stake if game unfinished after 90 days
### Testing Results 2026
Not applicable for online games. Poker hands complete in real time and do not remain unfinished; where a game is interrupted, the treatment of the customer's stake is handled per the Disconnection & Cancellation Policy.
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions/disconnection-and-cancellation-policy — stake/refund on interrupted games (supporting)
### Compliance Status: Not Applicable

## Line 56 — N/A (Games Testing) — inform RTP under optimal strategy (3.3.1)
### Testing Results 2026
Not applicable for online games. Poker is played peer-to-peer between players (not against the house) and has no fixed theoretical return-to-player or paytable, so RTP disclosure under an optimal strategy does not apply.
### Compliance Status: Not Applicable

## Line 57 — N/A (Games Testing) — RTP stated must be correct (3.3.1)
### Testing Results 2026
Not applicable for online games. Poker has no published theoretical return-to-player (it is a peer-to-peer game with no house paytable), so there is no RTP figure to verify.
### Compliance Status: Not Applicable

---

## Lines 58-62 — 3.3.1 RTP (correct / not manipulated) — N/A (GT/GET/Disc/Walkthrough)
### Testing Results 2026 (use for each of lines 58-62)
Not applicable for online games. Poker is played peer-to-peer with no house paytable and no theoretical return-to-player, so there is no RTP to state, test, or that could be manipulated.
### Compliance Status: Not Applicable

## Lines 63-64 — 3.3.1 jackpot/progressive effect on RTP — N/A (Disc / Documentation)
### Testing Results 2026 (use for each of lines 63-64)
Not applicable for online games. Poker is peer-to-peer with no house theoretical return-to-player, so the consideration of a jackpot/progressive prize affecting RTP does not apply.
### Compliance Status: Not Applicable

## Line 65 — 4.1.1.1 (Discussion) — balance shown/accessible from all game pages — ⚠ FLAG (marked N/A on sheet)
### Testing Results 2026 (as sheet marks N/A)
Not applicable for online games.
### ⚠ INCONSISTENCY: this is the SAME 4.1.1.1 requirement as lines 22/23 (balance visible from all game pages), which we answered as APPLICABLE for poker with client evidence. Sheet marks line 65 "N/A online." CONFIRM whether line 65 is N/A or should mirror lines 22/23. Do not finalise until decided.
### Compliance Status: Not Applicable (provisional)

## Line 66 — 4.1.1 (Games Testing) — balance on the terminal — LAND BASED ONLY
### Testing Results 2026
Not applicable. This requirement applies to Land Based Betting only (terminal display) and does not apply to online poker.
### Compliance Status: Not Applicable

---

## Lines 67-69 — 4.1.1 terminal (balance / game-name / deposit) — LAND BASED ONLY
### Testing Results 2026 (use for each of lines 67-69)
Not applicable. This requirement applies to Land Based Betting only (terminal/machine display) and does not apply to online poker.
### Compliance Status: Not Applicable

## Line 70 — 4.1.1 interactive-gambling illustrations (roulette/blackjack) — N/A
### Testing Results 2026
Not applicable for online games. Interactive gambling options such as roulette and blackjack are not poker; in poker the stake type and value are shown via the bet controls, and stakes can be changed before committing (covered under 4.1.1.2).
### Compliance Status: Not Applicable

## Lines 71-73 — 4.1.1 temporary character change / bonus games — N/A (GT / Disc / Disc)
### Testing Results 2026 (use for each of lines 71-73)
Not applicable. Poker has no bonus or feature games and does not temporarily change character, so there is no transition between a base game and a feature/bonus mode to indicate.
### Compliance Status: Not Applicable

## Line 74 — 4.1.2 (Games Testing) — outcomes & winnings displayed clearly — APPLICABLE (user confirmed answer for poker)
### Testing Results 2026
Upon inspection of the poker client it is noted that the outcome of each hand is clearly and unambiguously displayed — at showdown the winning hand is shown and the pot (winnings) is awarded on the game screen. The game rules describe the showdown (the highest hand wins the pot), and the Hand History provides a visual replay and record of each hand's outcome.
### References (plain text)
https://help.bwin.dk/da/poker-help/general — "Poker – Sådan fungerer det": showdown determines who wins the pot
https://help.bwin.dk/da/poker-help/game-rules/faq/hand-history — hand history + visual replay of outcomes
Poker client — showdown showing winning hand + pot won (see screenshot POK_4.1.2_Outcome.png)
### Screenshot: reuse POK_4.1.2.1_Outcome.png (showdown showing winner + winnings)
### NOTE: help pages SUPPORT (showdown concept + hand-history replay); the on-screen live display is evidenced by the screenshot.

## Line 75 — 4.1.2 (Discussion) — outcomes/winnings displayed consistently — APPLICABLE
### Testing Results 2026
Same as Line 74. Poker hand outcomes and winnings are displayed in a consistent manner every hand (the same showdown / pot-award mechanism). Use the same references and screenshot as Line 74.

## Line 76 — 4.1.2 (Games Testing) — outcome displayed for an appropriate period — APPLICABLE (client only, NOT in help pages)
### Testing Results 2026
Upon inspection of the poker client it is noted that the hand outcome is displayed for an appropriate period — the winning hand and pot award are shown at showdown with a pause before the next hand begins, giving players time to understand the result.
[NOT IN HELP PAGES — display duration is not documented on any page; this is client behaviour. Evidence = gameplay observation/short video.]
### References (plain text)
Poker client — gameplay showing result displayed before next hand (see screenshot/short video POK_4.1.2_OutcomeDuration)
### Screenshot/video: POK_4.1.2_OutcomeDuration — showdown result visible before next hand starts.

## Line 77 — 4.1.2 (Discussion) — outcome displayed for appropriate period — APPLICABLE (client only)
### Testing Results 2026
Same as Line 76 (client/gameplay evidence; not documented in help pages). Use the same reference/screenshot as Line 76.

## Lines 78-79 — 4.1.7 Dice — N/A (no dice games in DK)
### Testing Results 2026 (use for both 78 and 79)
Not applicable. Entain does not offer dice games in Denmark, so which side of a die decides the game does not apply.
### Compliance Status: Not Applicable

---

## Line 80 — 5.1.1 (Games Testing) — games executed in accordance with the rules — APPLICABLE (2025 was N/A; confirm)
### Testing Results 2026
Upon inspection of the poker client and https://help.bwin.dk/da/poker-help/game-rules it is noted that the game operates in accordance with the published game rules — dealing, betting rounds, blinds/antes and showdown follow the rules, and all aspects pertinent to the game are communicated in the game rules.
### References (plain text)
https://help.bwin.dk/da/poker-help/game-rules — rules the game follows
Poker client — gameplay consistent with rules (see screenshot POK_5.1.1.1_Settlement.png)
### Screenshot: reuse POK_5.1.1.1_Settlement.png. NOTE: overlaps line 28; 2025 marked N/A — confirm you want it answered.

## Line 81 — 5.1.1 (Games Testing) — active choice to play before game starts — APPLICABLE (2025 was N/A; confirm)
### Testing Results 2026
Upon inspection of the poker client it is noted that the player makes an active choice to play — the player selects a table, takes a seat and confirms the buy-in; the system does not start a game or force a wager merely from selecting a game in the lobby.
### References (plain text)
Poker client — lobby → take seat → buy-in confirmation (see screenshot POK_5.1.1_JoinChoice.png)
### Screenshot: POK_5.1.1_JoinChoice.png. NOTE: 2025 marked N/A — confirm.

## Line 82 — 5.1.1 (Games Testing) — active choice / not forced by clicking menu outcome — LAND BASED ONLY → N/A
### Testing Results 2026
Not applicable. This requirement applies to Land Based Betting only and does not apply to online poker.
### Compliance Status: Not Applicable

## Line 83 — 5.1.1 (Games Testing) — games independent of equipment / server-authoritative — APPLICABLE (part needs supplier confirmation)
### Testing Results 2026
The game is server-authoritative — game logic, math and data storage are managed on the operator's servers, with only graphical elements handled on the player's device; where the connection is broken the game cannot continue on the client and outcomes depend on the server's confirmation. This is documented in the General Terms (Settlement of Disputes in Games — the server result prevails) and the Disconnection & Cancellation Policy.
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.8: server result prevails
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions/disconnection-and-cancellation-policy — broken-connection handling
[NOT IN HELP PAGES — detailed architecture (only graphics on device / all else server-side / game math in code) needs software-provider confirmation. §28.8 supports server-authority; architecture detail = supplier confirmation.]
### Screenshot: none (evidence = T&C §28.8 + disconnection policy + supplier confirmation).

---

## Line 94 — 6.1.1 (Discussion) — controls to prevent playing against themselves — APPLICABLE
### Testing Results 2026
Upon inspection of the Unfair Advantage Policy it is noted that holding multiple accounts to play from both at the same time (same or different tables) is expressly identified as an unfair practice that is prohibited and monitored. The General Terms state a player may not play against himself (§28.4.1) and permit only one account (§4).
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/user-advantage-policy — multiple-account play = unfair practice, monitored/enforced
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.4.1 (may not play against himself); §4 (one account)
### Flag: specific technical control = supplier confirmation.

## Line 95 — 6.1.1 (Discussion) — same-equipment limitation — APPLICABLE
### Testing Results 2026
The Unfair Advantage Policy prohibits and monitors multiple-account play at the same or different tables. Specific same-equipment (device/IP) controls are operated by the poker supplier — to be confirmed with the supplier.
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/user-advantage-policy — multiple-account play prohibited/monitored
### Flag: device/IP control mechanism = supplier confirmation (not in the pages).

## Line 96 — 6.1.1 (Documentation) — refer to 6.1.1.1
### Testing Results 2026
Refer to 6.1.1.1 — audit logs of all participants in peer-to-peer games (back-office).
### References (plain text)
Back-office audit logs (attach) — as per 6.1.1.1.

## Line 97 — 6.1.2 (Discussion) — rules ban playing against yourself — APPLICABLE
### Testing Results 2026
Upon inspection of the General Terms (Collusion and Cheating, Section 28.4.1) it is noted that a player is not allowed to play against himself, and such behaviour is treated as cheating.
### References (plain text)
https://help.bwin.dk/da/general-information/legal-matters/general-terms-and-conditions — §28.4.1 (may not play against himself; Collusion and Cheating)
### Note: 2025 cited the PartyPoker T&C Collusion & Cheating section (discussion with James Byrne) — keep that link only if the discussion genuinely applies to poker.

---

## NEXT UP (not yet drafted)
Line 98+ : rest of 6.1.2 (collusion / bots / interruptions / rake — APPLICABLE via T&C, Anti-Cheating Policy, Disconnection policy, rake page), 6.2.5 (N/A live casino), and back-fill lines 84-93 (not yet drafted).
NOTE: lines 84-93 were skipped in drafting (user jumped to 94-97). Back-fill when provided.
Reminder N/A for poker: lines 12, 18, 37, 38-51, 55-64, 66, 67-73, 78-79, 82, all 3.3 RTP, all 7.1 land-based, 6.2.5 live-casino.
OPEN FLAGS (sheet says N/A but poker arguably applicable — user to confirm): line 65 (4.1.1.1 balance vs 22/23); lines 80, 81, 83 (5.1.1 execution — 2025 N/A but answered applicable for poker).
APPLICABLE poker rows still to come: 5.1.3 free-play, 5.1.4 skill/strategy (help "Gode råd"), 6.1.x peer-to-peer (T&C/Anti-Cheating/rake/logs).
Standing rule: "Upon inspection of [link]" states only what the link contains; platform/process details are placeholders to confirm, never asserted. RNG rows = eCOGRA cert.
Client screenshots so far: POK_3.1_Client_Help_Danish; POK_3.2.1.1_Table_Denomination; POK_3.2.1.2_BuyIn_DKK; POK_3.2.1.2_Table_Stack; POK_3.2.1.3_Winnings; POK_3.2.1.5_MinStake; POK_4.1.1.1_Balance; POK_4.1.1.2_StakeDisplay; POK_4.1.2.1_Outcome; POK_4.1.2_OutcomeDuration; POK_5.1.1.1_Settlement; POK_5.1.1.2_ActiveChoice; POK_5.1.1.3_NoQueue; POK_5.1.1_JoinChoice (+ line-1 set).
