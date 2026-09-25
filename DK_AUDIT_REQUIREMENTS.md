# DK Annual Re-Certification 2026 — Audit Requirements (Poker)

> Source: eCOGRA / DK annual revision workbook (SCP.07.01 Games-Online Betting).
> Period under review: 1 November 2025 - 31 October 2026.
> Respondent columns: Mansuri Nikhil Kumar (Casino) and Lloyd Watts (Poker).
> Full sheet ~139 rows. Transcribed from legible screenshots as they are supplied.
>
> KEY: All 2025 Testing Results reference the SPORTSBOOK (bwin.dk/da/sports or sports help).
> Those are prior-year sportsbook answers and are NOT our answer. For the POKER column
> (Lloyd Watts), 2026 answers must reference the poker help pages (help.bwin.dk/da/poker-help/...).

---

## 3 Written presentation — 3.1 Game rules and instructions

### 3.1.1.1 (3.1.1 General) — Games Testing
- Requirement: All written information, game rules and instructions shall be true and unambiguous.
- Procedure: Verify that game rules are true, fair, unambiguous and arranged in accordance with the actual game.
- Status: Open.

### 3.1.1.2 (3.1.1 General) — Games Testing
- Requirement: Written information, game rules and instructions shall be in Danish and be both grammatically and syntactically correct.
- Procedure: Confirm with the game supplier that game rules are professionally translated (grammatically/syntactically correct). Front-end testing: ensure all game information/text is in Danish and both grammatically and syntactically sound — Game rules; Pay tables; Game history.
- Status: Open.

### 3.1.1.3 (3.1.1 General) — Discussion
- Requirement: (as 3.1.1.2 — Danish, grammatically/syntactically correct)
- Procedure: How is it ensured that the written instructions and game rules are grammatically and syntactically correct?
- 2025 note: Per Andreas Marangella, rules written in English by a localisation team then translated by the official translation agency.
- Status: Open.

### 3.1.1.x — basic version language is Danish (ref VERIFY) — Games Testing
- Requirement: The basic version language is Danish (if several languages are used).
- Procedure: Inspect the game from initial load; review game help/rules/paytable/history to ensure it presents in Danish by default. Other languages allowed if offered, but default = Danish.
- Status: Open.

### 3.1.1.x — same across all language versions (ref VERIFY) — Games Testing
- Requirement: All written information/rules/instructions must be the same in all language versions and displayed in the customer's chosen language.
- Procedure: Inspect the game unit; confirm rules professionally translated into Danish and default is Danish.
- Status: Open.

## 3.1.2 Game rules and instructions

### 3.1.2.1 — Games Testing
- Requirement: All games must have associated game rules and instructions for all aspects of the game.
- Procedure: Engage in gameplay; verify rules cover all aspects — dissemination policy; trigger/retrigger conditions; for games of luck, how often cards are shuffled / number of decks, etc.
- Status: Open.

### 3.1.2.x — accessible from all gaming areas (ref VERIFY) — Games Testing
- Requirement: Platform must ensure rules/instructions (incl. restrictions on gaming) are easily accessible from all gaming areas related to the game.
- Procedure: Verify rules/restrictions readily accessible from all game pages (hyperlink/menu on all relevant pages) and reflected in game history.
- Status: Open.

### 3.1.2.3 — Games Testing
- Requirement: Game rules/instructions must be available through the game media and on the same device used to play.
- Procedure: Verify rules available to the player through the game media on the same device where the game is played.
- Status: Open.

### 3.1.2.4 — Games Testing / Discussion
- Requirement: Game rules/instructions shall be available without it being necessary to place a stake.
- Procedure (Games Testing): Inspect interface; verify rules and paytable info available at all times without needing to place a stake/bet.
- Procedure (Discussion): Are game rules and instructions available without it being necessary to place a stake?
- 2025 (gist): Rules accessible on all pages via Terms & Conditions in footer; confirmed available without placing a stake.
- Status: Open.

### 3.1.2.5 — Discussion
- Requirement: Game rules/instructions shall be available during the entire game.
- Procedure: Are game rules and playing instructions always available during the entire game (visible/accessible before, during and after any game event)?
- Status: Open.

### 3.1.2.5 — Discussion (temporary character change)
- Requirement: (as above)
- Procedure: When a game temporarily changes character when played, are rules/instructions changed correspondingly (e.g. bonus rounds)?
- 2025: N/A for Sportsbook. POKER 2026: likely N/A (no bonus-round character change) — verify.
- Status: Open.

### 3.1.2.6 — Games Testing (x2 rows: statement + question form)
- Requirement: Game rules must contain adequate information about all features thereby increasing the chances of winning and the winning sizes in the individual game.
- Procedure: Engage in gameplay; verify rules include adequate info about all functions by which chances of winning and sizes of prizes are increased.
- Status: Open.

### N/A (3.1) — Games Testing
- Requirement: Game rules/instructions may not change during the course of the game.
- Procedure: Verify game rules are date stamped and/or versioned.
- 2025: N/A for online games.
- Status: Open.

---

## 3.2 Stakes and winnings — Information about stakes and winnings

### 3.2.1.1 — Games Testing (+ Discussion variant, ref VERIFY)
- Requirement: The game platform shall clearly display the bet denomination or currency of the game.
- Procedure (Games Testing): Inspect interface; confirm clear display of bet denomination (tokens and their value) or currency.
- Procedure (Discussion): Is the bet denomination or currency clearly displayed when placing a bet?
- Status: Open.

### 3.2.1.2 — Games Testing
- Requirement: Platform shall clearly display the customer's possible stake, actual stake and (if relevant) a currency→bet-denomination conversion (rate of exchange easy to infer).
- Procedure: Verify (i) possible & actual stake clearly displayed when wagering; (ii) if relevant, conversion displayed so rate of exchange is easy to infer.
- 2025 (gist): Possible stake N/A for Sportsbook (customer selects stake).
- Status: Open.

### 3.2.1.3 — Games Testing
- Requirement: The game platform shall display the player's possible winnings.
- Procedure: Inspect betting interface; verify all possible winnings displayed to the player.
- Status: Open.

---

## Lower-confidence earlier rows (VERIFY wording against sheet)
### 4.1 Visual presentation — Graphics
- 4.1.1.1 (General): Show the customer the stake being placed — game unit value + total amount clearly displayed. [Discussion/Games Testing]
- 4.1.1.2 (Results): Clearly and unambiguously display the outcome of the bet. [Games Testing]
### 5.1 General game functions — Game execution
- 5.1.1.1: Bets settled per applicable game rules. [Games Testing]
- 5.1.1.2: Player makes an active choice to place a bet (clicks not queued). [Games Testing]
- 5.1.1.3: Bet resolutions derived from customer actions per informed consent. [Games Testing]
- 5.1.2.1-5.1.2.4: RNG certified + related functions (seeding/mapping/shuffling). [Game Engine Testing]
### 7.1 Management of game functions (marked "Land Based Betting only" — likely N/A for online poker)
- 7.1.1.1-7.1.1.4, 7.1.2.x: enable/disable betting on events; logs of activation/deactivation.

---

## TODO
- Capture remaining rows (screenshot ~9-11 rows per image, full width).
- Confirm refs marked VERIFY.
- Mark Casino-only rows vs Poker rows.
- For each Poker row: map to poker help page URL(s) + exact lines for 2026 evidence.

---

## BATCH 3 — 3.2.1.5 through 5.1.1.3 (from legible screenshot)
> Note: several 2025 results here were answered via VIDEO EVIDENCE / platform inspection (not a URL).
> For these, 2026 poker evidence may be gameplay/video capture rather than a help page.

### 3.2.1.5 (3.2 Stakes and winnings — 3.2.1 Information about stakes and winnings) — Games Testing — POKER
- Requirement: The game platform shall clearly display the minimum stake.
- Procedure: Inspect the game interface and verify that the minimum stake that can be placed in the game is clearly displayed when wagering.
- 2025 (gist): bwin.dk/da/sports — min bet value 0.15 DKK; possible returns must be greater than the stake.
- Status: Open.

### 4.1.1.1 (4 Visual presentation — 4.1 Graphics — 4.1.1 General) — Games Testing — POKER
- Requirement: The game platform shall ensure that the balance of the gambling account is shown or readily accessible from all game pages.
- Procedure: Through inspection of the various game screens/pages, confirm the account balance is easily visible/accessible from all game pages (game screen and help screens).
- 2025 (gist): video evidence confirmed balance easily visible/accessible from all game pages.
- Status: Open.

### 4.1.1.1 (4.1.1 General) — Discussion — POKER
- Requirement: (as above)
- Procedure: Is the balance of the gambling account shown or readily accessible from all game pages of each game?
- Status: Open.

### 4.1.1.2 (4.1.1 General) — Games Testing — POKER  (ref VERIFY)
- Requirement: The game platform shall show the customer the amount of the stake he or she is placing, including the game unit stake and the total stake.
- Procedure: Inspect the game interface and verify the unit stake (e.g. bet per line / straight bet in roulette) and the total bet amount are clearly displayed to the player.
- 2025 (gist): platform inspection confirmed unit stake and total bet amount clearly displayed.
- Status: Open.

### 4.1.1.2 (4.1.1 General) — Discussion — POKER  (ref VERIFY)
- Requirement: (as above)
- Procedure: Is the amount of the stake the customer is placing, including the game unit stake and total stake, displayed on each game?
- Status: Open.

### 4.1.2.1 (4.1 Graphics — 4.1.2 Results) — Games Testing — CASINO + POKER
- Requirement: The game platform shall clearly and unambiguously display the outcome of the bet.
- Procedure: Place multiple bets on the wagering product on offer to verify the outcome of the bet is clearly and unambiguously displayed on the game screen.
- 2025 (gist): video evidence confirmed outcome clearly/unambiguously displayed on the game screen.
- Status: Open.

### 4.1.2.1 (4.1.2 Results) — Discussion — CASINO + POKER
- Requirement: (as above)
- Procedure: (outcome of the bet clearly/unambiguously displayed — discussion)
- Status: Open.

### 5.1.1.1 (5 General game functions — 5.1 Game execution — 5.1 General) — Games Testing — CASINO + POKER
- Requirement: Bets must at all times be settled in accordance with the applicable game rules.
- Procedure: Place multiple bets on the wagering product and review the wagering rules to verify bets are settled in accordance with the applicable wagering rules.
- 2025 (gist): video evidence confirmed bets settled per applicable wagering rules.
- Status: Open.

### 5.1.1.2 (5.1 Game execution) — Games Testing — CASINO + POKER
- Requirement: The game platform shall ensure that the player makes an active choice to place a bet.
- Procedure: Ensure participation is subject to informed consent, i.e. the system does not force a wager by virtue of clicking on an outcome in the menu.
- 2025 (gist): video evidence confirmed system does not force a wager; player has active choice to click and place the bet before it is placed.
- Status: Open.

### 5.1.1.3 (5.1 Game execution) — Games Testing — CASINO + POKER
- Requirement: The game platform shall ensure that all instructions derived from the customer's actions are based on informed consent.
- Procedure: Attempt to place multiple bets by repeatedly clicking the action button to verify repeated clicks on the same action button are not queued (e.g. "buy bet" must not be queued so the player buys the bet several times).
- 2025 (gist): video evidence confirmed bets cannot be queued; forced delay when placing a bet; repeated clicks do not queue multiple bets.
- Status: Open.

---

## BATCH 4 — 5.1.2.x RNG rows + 3.1.2 "rules may not change" rows (from legible screenshot)
> EVIDENCE TYPE FLAG: 5.1.2.x RNG rows are NOT answerable from poker help pages — they require
> RNG certification / Game Engine Testing (eCOGRA Data Services). The 3.1.2 "may not change"
> rows are mostly N/A for online games (except date-stamped confirmation).

### 5.1.2.1 (5 General game functions — 5.1 Game execution — 5.1.2 The games use of RNG) — Game Engine Testing — CASINO + POKER
- Requirement: The generation of results in games with an element of chance shall be based on a certified Random Number Generator (RNG) and related functionality (seeding, mapping, shuffling, etc.).
- Procedure: Remote testing performed over RNG by eCOGRA Data Services.
- 2025 (gist): Per Nina Simple (Compliance Executive) — Entain does not offer Virtual sports.
- EVIDENCE: RNG certification / Game Engine Testing (NOT help pages).
- Status: Open.

### 5.1.2.1 (5.1.2 RNG) — Games Testing — CASINO + POKER
- Requirement: (as above)
- Procedure: Refer to the Game Engine Testing conducted for the game.
- Status: Open.

### 5.1.2.2 (5.1.2 RNG) — Game Engine Testing — CASINO + POKER
- Requirement: Functionality with an element of chance but not used for generating results shall be based on a certified RNG and related functionality (seeding, mapping, shuffling, etc.).
- Procedure: Remote testing performed over RNG by eCOGRA Data Services.
- EVIDENCE: RNG certification / Game Engine Testing (NOT help pages).
- Status: Open.

### 5.1.2.2 (5.1.2 RNG) — Games Testing — CASINO + POKER
- Requirement: (as above)
- Procedure: Refer to the Game Engine Testing conducted for the game.
- Status: Open.

### 5.1.2.3 (5.1.2 RNG) — Games Testing — CASINO + POKER
- Requirement: When RNG output is received (e.g. when a game requests the RNG for a series of values), the output must be used in the order it is received.
- Procedure: Refer to the Game Engine Testing conducted for the game.
- EVIDENCE: RNG certification / Game Engine Testing (NOT help pages).
- Status: Open.

### N/A (3 Written presentation — 3.1 — 3.1.2 Game rules and instructions) — Discussion — CASINO + POKER
- Requirement: Game rules and instructions may not change during the course of the game.
- Procedure: Are game rules date stamped?
- 2025 (gist): Per Jasen Syme and Mansuri Nikhil Kumar — game rules are date stamped.
- POKER NOTE: Poker help "Tournament Rules" page shows "Last modification date: 12/6/2023" — supports date-stamping. Check other poker pages for date stamps.
- Status: Open.

### N/A (3.1.2) — Discussion — CASINO + POKER
- Requirement: (as above)
- Procedure: Does the software allow the Licensee to make changes to game rules or bet ratios/pay tables outside the development process? Is a standard process followed ensuring existing bets are not altered?
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.1.2) — Discussion — CASINO + POKER
- Requirement: (as above)
- Procedure: How is it ensured that game rules do not change for bets/stakes already placed?
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.1.2) — Samples — CASINO + POKER
- Requirement: (as above)
- Procedure: Provide a sample of 5 changes to game rules (across products) that occurred during the period under review.
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.1.2) — Samples (2nd row) — CASINO + POKER
- Requirement: (as above)
- Procedure: Provide a sample of 5 changes to game rules (across products) that occurred during the period under review.
- 2025: Not applicable for online games.
- Status: Open.

---

## BATCH 5 — remaining 3.1.2 Samples + all of 7.1 Management of game functions (from legible screenshot)
> BIG FLAG: The ENTIRE 7.1 section is marked "This is applicable to Land Based Betting only".
> => N/A for online poker. Mark all 7.1 rows Not Applicable (justification: land-based betting only).
> None of the 7.1 rows require poker help-page evidence.

### 3.1.2 (Samples) x3 more rows — CASINO + POKER
- Requirement: Game rules and instructions may not change during the course of the game.
- Procedure: Provide a sample of 5 changes to game rules (across products) that occurred during the period under review.
- 2025: Not applicable for online games.
- Status: Open.

### 7.1.1.1 (7 Management of game functions — 7.1 General — 7.1.1 Activation and deactivation of games) — Discussion — LAND BASED ONLY (N/A poker)
- Requirement: The game platform must have a function that can disable the possibility of placing a bet on a specific event.
- Procedure: Does the game platform provide means to enable and disable the possibility of placing a bet on a specific event?
- 2025 (gist): Confirmed the platform allows disabling placing bets on a specific event.
- Status: Open. (N/A for online poker)

### 7.1.1.1 — Discussion — LAND BASED ONLY (N/A poker)
- Requirement: (as above)
- Procedure: Where a need to disable betting on an event arises, is this performed by the software provider or Licensee?
- 2025 (gist): Entain is both software provider and Licensee; performs the disabling.
- Status: Open. (N/A for online poker)

### 7.1.1.1 — Discussion — LAND BASED ONLY (N/A poker)
- Requirement: (as above)
- Procedure: Is a formal documented procedure in place for the disabling of betting on events (by individual event and by group of events)?
- 2025 (gist): There is a formal document in place for disabling betting events.
- Status: Open. (N/A for online poker)

### 7.1.1.1 — Documentation — LAND BASED ONLY (N/A poker)
- Requirement: (as above)
- Procedure: Provide the formal documented policy/procedures to enable or disable betting on events. Alternatively, provide a description of the automated controls ensuring disabled events are unavailable to customers.
- 2025: Refer to column 7 for documentation provided.
- Status: Open. (N/A for online poker)

### 7.1.1.2 — Discussion — LAND BASED ONLY (N/A poker)
- Requirement: The game platform must have a function that can disable the possibility of placing bets on all events.
- Procedure: Does the game platform provide means to enable and disable the placing of bets on all events?
- 2025 (gist): Platform allows enabling/disabling of all events hosted by Entain.
- Status: Open. (N/A for online poker)

### 7.1.1.2 — Documentation — LAND BASED ONLY (N/A poker)
- Requirement: (as above)
- Procedure: Refer to 7.1.1.1.
- Status: Open. (N/A for online poker)

### 7.1.1.3 — Discussion — LAND BASED ONLY (N/A poker)
- Requirement: Information about activation and deactivation shall be saved in a log.
- Procedure: Is information recorded and retained in logs on activation and deactivation events performed on customers' gambling accounts?
- 2025 (gist): Confirmed activation/deactivation actions saved in logs for online betting; refer to page 2 of evidence document.
- Status: Open. (N/A for online poker)

---

## BATCH 6 — 7.1 log/error-handling rows + 3.3 Return to Player rows (from legible screenshot)
> FLAGS:
> - 7.1.1.3 walkthrough = Land Based only (N/A poker).
> - 7.1.4.x Error handling = Poker + Casino, APPLICABLE to online. 2025 pointed to sportsbook
>   betting-rules error-handling section + Kibana logging. Poker help likely lacks this =>
>   evidence probably platform/Kibana, not a help page. VERIFY.
> - All 3.3 Return to Player (RTP) rows = N/A for online games (mark Not Applicable).

### 7.1.1.3 (7.1.1 Activation and deactivation of games) — Walkthrough — LAND BASED ONLY (N/A poker)
- Requirement: Information about activation and deactivation shall be saved in a log.
- Procedure: Observe a staff member perform the standard deactivation of an event on the test environment (or obtain a test report), and verify that information is recorded/retained in logs on activation and deactivation events.
- 2025 (gist): Evidence under "Operational Procedures"; steps documented; records kept in a log.
- Status: Open. (N/A for online poker)

### 7.1.4.1 (7.1.4 Error handling procedures) — Discussion — CASINO + POKER — APPLICABLE ONLINE (ref VERIFY)
- Requirement: The game platform shall immediately record all system errors. Cause and solution are registered when these are known.
- Procedure: Are all system errors recorded by the base platform, including their cause and solution?
- 2025 (gist): Sportsbook betting-rules error-handling section (A6.8); all errors logged during bet placement, viewable in Kibana dashboard.
- EVIDENCE NOTE: likely platform/Kibana + rules; check if poker help has any error-handling content.
- Status: Open.

### 7.1.4.1 (7.1.4 Error handling) — Documentation — CASINO + POKER — APPLICABLE ONLINE
- Requirement: (as above)
- Procedure: Provide a report of customers with incomplete games (categorised by cause).
- 2025 (gist): Errors logged during bet placement, viewable in Kibana; no open bets due to technical errors; on a system error the user sees a technical error message above the betslip and is advised to retry; user complaints raise an incident, relevant teams diagnose/resolve.
- Status: Open.

### 7.1.4.x (7.1.4 Error handling) — Discussion — CASINO + POKER — APPLICABLE ONLINE
- Requirement: The game platform shall be able to generate a report based on the data collected in accordance with 7.1.4.1.
- Procedure: Can reports be generated for all system errors, including their cause and solution?
- 2025 (gist): Reports can be generated from all logs captured at bet-placement time.
- Status: Open.

### N/A (3.1.2 Game rules and instructions) — Discussion — CASINO + POKER
- Requirement: It must be stated in the game rules what happens to the customer's stake if a game is still unfinished after 90 days.
- Procedure: Do the game rules state error-handling procedures and what happens to the customer's stake where a game remains incomplete?
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3 Return to players — 3.3.1 General) — Games Testing — CASINO + POKER
- Requirement: The game platform shall inform the customer of the theoretical return to player (RTP) when using an optimal game strategy, and it shall be clear which game options are not part of an optimal strategy. Info available in the game rules for each game.
- Procedure: If the game type's strategy could impact RTP, verify (i) rules display RTP under optimal strategy; (ii) it is clear which options are not part of optimal strategy. (Note: optimal game strategy typically in games against the house, e.g. blackjack and poker.)
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Games Testing — CASINO + POKER
- Requirement: The theoretical return to player stated in the game rules must be correct.
- Procedure: Review game artwork (rules, help screens, paytable) and compare displayed RTP to game deliverables (spec doc, maths par sheet); validate RTP consistent across artwork/docs and correct in game rules.
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Games Testing — CASINO + POKER
- Requirement: (as above — RTP must be correct)
- Procedure: Refer to the GET testing performed for the game.
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Game Engine Testing — CASINO + POKER
- Requirement: (as above — RTP must be correct)
- Procedure: Remote testing performed over RNG by eCOGRA Data Services.
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Game Engine Testing — CASINO + POKER
- Requirement: The theoretical return to player must not be manipulated.
- Procedure: Remote testing performed over RNG by eCOGRA Data Services.
- 2025: Not applicable for online games.
- Status: Open.

---

## BATCH 7 — 3.3.1 RTP/jackpot rows + 4.1.1 terminal (land-based) visual rows (from legible screenshot)
> ALL ROWS THIS BATCH ARE NON-POKER: either N/A for online games or Land Based Betting only.
> None require poker help-page evidence.

### N/A (3.3 Return to players — 3.3.1 General) — Discussion — CASINO + POKER
- Requirement: The theoretical return to player must not be manipulated.
- Procedure: How is it ensured that the return to player is not manipulated by the system?
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Walkthrough — CASINO + POKER
- Requirement: (as above — RTP not manipulated)
- Procedure: Inspect the automated controls in place that ensure return to player is not manipulated by the system.
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Discussion — CASINO + POKER
- Requirement: If a deposit is made for a jackpot in connection with a game, the effect of the jackpot must be considered when stating the return to player.
- Procedure: When a progressive prize is offered, does the theoretical minimum RTP include or exclude the progressive return, and is this correctly displayed to the customer?
- 2025: Not applicable for online games.
- Status: Open.

### N/A (3.3.1 General) — Documentation — CASINO + POKER
- Requirement: (as above — jackpot considered in RTP)
- Procedure: Provide evidence of how considerations of jackpot contributions by players are considered when stating the return to player.
- 2025: Not applicable for online games.
- Status: Open.

### N/A (4 Visual presentation — 4.1 Graphics — 4.1.1 General) — Discussion — CASINO + POKER
- Requirement: The game platform shall ensure that the balance of the gambling account is easily visible from all game pages.
- Procedure: Is the balance of the gambling account shown or readily accessible from all game pages of each game?
- 2025: Not applicable for online games.
- Status: Open.

### 4.1.1 (4.1.1 General) — Games Testing — LAND BASED ONLY (N/A poker)
- Requirement: The game platform must ensure that the game account balance is displayed or easily available on the terminal.
- Procedure: Through inspection of screens/pages, confirm the account balance is easily visible/accessible on the terminal's screen/interface.
- Status: Open. (Land based only)

### 4.1.1 (4.1.1 General) — Discussion — LAND BASED ONLY (N/A poker)
- Requirement: (as above — balance on terminal)
- Procedure: Is the balance of the gambling account shown or readily accessible on the terminal's screen/interface?
- Status: Open. (Land based only)

### 4.1.1 (4.1.1 General) — Games Testing — LAND BASED ONLY (N/A poker)
- Requirement: The game platform must ensure that the name of the game is visible to the customer in all contexts.
- Procedure: Through inspection of screens/pages/terminal interfaces/machine body, confirm the game name is shown in all contexts.
- Status: Open. (Land based only)

### 4.1.1 (4.1.1 General) — Games Testing — LAND BASED ONLY (N/A poker)
- Requirement: The game platform must show the customer what he is depositing, including the game stake unit and the total stake.
- Procedure: Inspect the gameplay screen/terminal interface and confirm the deposit made by a customer is displayed, including the game stake unit and total stake.
- Status: Open. (Land based only)

### N/A (4.1.1 General) — Games Testing — CASINO + POKER
- Requirement: In games with interactive gambling options (e.g. roulette, blackjack, etc.), the illustrations shall unambiguously show the type and value of all stakes and allow changing and resetting stakes.
- Procedure: Wager different amounts and ensure both wins and losses occur; for each game played, verify by observation that the type and value of all stakes are unambiguously displayed and can be changed/reset.
- 2025: Not applicable for online games.
- Status: Open.

---

## BATCH 8 — 4.1.1 "change character" + 4.1.2 Results + 4.1.7 Dice + 5.1.1 (from legible screenshot)
> REVIEW FLAG: The four 4.1.2 "Results" rows explicitly mention POKER and look relevant to poker
> gameplay (outcome displayed clearly / for an appropriate time), but 2025 (sportsbook) marked them
> N/A online. For POKER these may be APPLICABLE — evidence would be gameplay/video, NOT help pages.
> Dice rows = N/A (Entain offers no dice games in DK). "Change character/bonus round" rows = safe N/A for poker.

### N/A (4 Visual presentation — 4.1 Graphics — 4.1.1 General) — Games Testing — CASINO + POKER
- Requirement: If a game temporarily changes so it differs significantly from the base game, the game must indicate the current status. (Coaching note: it must be clear to the player which mode of the game they are in.)
- Procedure: Using an emulation tool, participate in gameplay and trigger game features; verify it is clear to the player when there is a transition between the base game and any feature/bonus games.
- 2025: Not applicable for online games. (POKER: safe N/A — no bonus rounds.)
- Status: Open.

### N/A (4.1.1 General) — Discussion — CASINO + POKER
- Requirement: (as above)
- Procedure: If a game can temporarily change character (deviating significantly from the basic game), does the game show the current status for the next change (e.g. bonus rounds)?
- 2025: Not applicable for online games.
- Status: Open.

### N/A (4.1.1 General) — Discussion — CASINO + POKER
- Requirement: (as above)
- Procedure: Which casino or poker games are able to temporarily change character so they deviate significantly from the basic game (e.g. bonus rounds)?
- 2025: Not applicable for online games.
- Status: Open.

### 4.1.2 (4.1 Graphics — 4.1.2 Results) — Games Testing — CASINO + POKER — REVIEW (may be applicable to poker)
- Requirement: The game platform shall display outcomes clearly and unambiguously.
- Procedure: Verify that game outcomes and winnings are clearly and unambiguously displayed on the game screen.
- 2025: Not applicable for online games (sportsbook). POKER: likely APPLICABLE — gameplay/video evidence.
- Status: Open.

### 4.1.2 (4.1.2 Results) — Discussion — CASINO + POKER — REVIEW
- Requirement: (as above)
- Procedure: Are the outcomes and winnings of casino and poker games displayed in a clear and specific manner (consistently displayed in the same manner)?
- 2025: Not applicable for online games. POKER: likely APPLICABLE.
- Status: Open.

### 4.1.2 (4.1.2 Results) — Games Testing — CASINO + POKER — REVIEW
- Requirement: The game platform shall display the outcome of the game for an appropriate period of time, so the player has time to understand the outcome and result.
- Procedure: Participate in multiple rounds to verify outcomes/winnings are displayed for an appropriate period (enough to understand), after a round concludes and before a new game can be initiated.
- 2025: Not applicable for online games. POKER: likely APPLICABLE — gameplay/video evidence.
- Status: Open.

### 4.1.2 (4.1.2 Results) — Discussion — CASINO + POKER — REVIEW
- Requirement: (as above)
- Procedure: Is the outcome of casino and poker games displayed for an appropriate period for a player to understand the outcome and result (e.g. until the next stake is placed)?
- 2025: Not applicable for online games. POKER: likely APPLICABLE.
- Status: Open.

### N/A (4.1 Graphics — 4.1.7 Dice) — Games Testing — CASINO + POKER
- Requirement: It shall be clear which side of the dice decides the game. (Applicable to Dice games.)
- Procedure: For dice games, ensure it is clearly displayed in the game-screen animation and communicated in the game rules which side of the die decides the outcome.
- 2025: Not applicable — Entain does not offer dice games in Denmark.
- Status: Open.

### N/A (4.1.7 Dice) — Discussion — CASINO + POKER
- Requirement: (as above)
- Procedure: Is it clear which side of the die decides the game in each casino game using dice?
- 2025: Not applicable — Entain does not offer dice games in Denmark.
- Status: Open.

### N/A (5 General game functions — 5.1 Game execution — 5.1.1 General) — Games Testing — CASINO + POKER
- Requirement: Games must at all times be executed in accordance with the applicable game rules.
- Procedure: Engage in gameplay and review the game artwork to verify the game operates exactly in accordance with the game rules and that all aspects pertinent to the game are clearly communicated in the game rules.
- 2025: Not applicable for online games. (POKER: review — game execution per rules may be applicable; likely gameplay evidence.)
- Status: Open.

---

## BATCH 9 — 5.1 Game execution (5.1.1 / 5.1.3 / 5.1.4) (from legible screenshot)
> Many of these are POKER-specific rows (Lloyd Watts only). 2025 marked most N/A online, but several
> look APPLICABLE to poker — do not blindly accept N/A. Key flags below.
> HELP-PAGE RELEVANT: the final 5.1.4 "skill affects outcome / rules communicate optimal strategy" row
> maps to poker help "Gode råd/tips" + "How it works" (bluffing/strategy) content.

### N/A (5 General game functions — 5.1 Game execution — 5.1.1 General) — Games Testing — CASINO + POKER
- Requirement: The game platform shall ensure the player makes an active choice of playing a game before the game starts.
- Procedure: Ensure participation is subject to informed consent — system does not force a wager by virtue of selecting the game.
- 2025: Not applicable for online games.
- Status: Open.

### 5.1.1 (5.1.1 General) — Games Testing — LAND BASED ONLY (N/A poker)
- Requirement: The game platform shall ensure the player makes an active choice to place a bet or play a game.
- Procedure: Ensure informed consent — system does not force a wager by clicking on an outcome in the menu.
- Status: Open. (Land based only)

### N/A (5.1.1 General) — Games Testing — CASINO + POKER
- Requirement: Games shall be independent of the characteristics of the customer's equipment and/or communication channel.
- Procedure: Confirm with the software provider that (i) only graphical elements are handled on the player device; (ii) all other elements managed on Supplier/Operator server; (iii) game math and data storage correctly reflected in code. Front-end: (iv) when a connection is broken, the game cannot continue. (Ensures outcomes depend on server confirmation; broken connection disables play.)
- 2025: Not applicable for online games.
- Status: Open.

### N/A (5.1.1 General) — Discussion — POKER
- Requirement: (as above — server-authoritative / independent of customer equipment)
- Procedure: Confirm with software provider that only graphical elements are on the player device, all other elements on Supplier/Operator server, and game math/data storage correctly reflected in code.
- 2025: Not applicable for online games.
- Status: Open.

### 5.1.1 (5.1.1 General) — Games Testing — POKER — REVIEW
- Requirement: The game platform shall ensure at least 3 seconds elapse between each settlement of a given game.
- Procedure: Verify through observation that each game round lasts a period of at least 3 seconds.
- 2025: Not applicable for online games. (POKER: likely N/A — not a rapid-settlement game — but confirm.)
- Status: Open.

### 5.1.3 (5.1 Game execution — 5.1.3 Games without stakes) — Games Testing — POKER — REVIEW (likely APPLICABLE)
- Requirement: Games without stakes (free/fun/trial games) must be run by an RNG certified to Danish Gambling Authority SCP.01, with the same game logic as when played with stakes.
- Procedure: If offered, inspect the free-play game and ensure it does not provide additional info/graphics vs the real-money game that could create a higher expectation of winnings; verify free-play win/loss/outcome and rules match the real-money game.
- POKER NOTE: Poker offers Play-for-Fun => likely APPLICABLE, not N/A. Evidence = RNG certification (SCP.01), not help pages.
- Status: Open.

### 5.1.3 (5.1.3 Games without stakes) — Walkthrough — POKER — REVIEW
- Requirement: (as above)
- Procedure: Source-code review of modules where RNG is called during free-to-play, plus logical walkthroughs of RNG calls, to verify the free-play RNG is integrated and certified to SCP.01.
- Evidence: RNG certification / source-code review (NOT help pages).
- Status: Open.

### 5.1.4 (5.1 Game execution — 5.1.4 Accurate representation of chance) — Games Testing — POKER — REVIEW
- Requirement: All game events shall be presented correctly.
- Procedure: Observe gameplay over 10+ rounds and inspect hand history/game history to ensure the game does not give a false expectation of better odds by misrepresenting event occurrence (displayed results must match hand/game history). (Coaching: no messages like "you just missed it" or "wager more to improve your chances".)
- 2025: Not applicable for online games. (POKER: possibly applicable — evidence via gameplay/hand history.)
- Status: Open.

### 5.1.4 (5.1.4) — Games Testing — POKER — REVIEW
- Requirement: All game events shall be presented correctly.
- Procedure: Observe play-mode over 10+ rounds and ensure it is identical to real-play by inspecting graphics/messages during wagering, playing rules, and virtual payout percentages vs the real-play variant.
- 2025: Not applicable for online games. (POKER: relates to Play-for-Fun parity.)
- Status: Open.

### 5.1.4 (5.1.4) — Games Testing — POKER — HELP-PAGE RELEVANT
- Requirement: Games shall give a fair impression of whether a customer is able to affect the outcome.
- Procedure: (i) Ensure the game rules clearly communicate whether skill can affect the outcome and, if so, provide instructions on optimal strategy/best chances of winning; (ii) where outcomes are completely random, ensure the rules do not communicate that the customer has any control.
- POKER NOTE: Answerable from poker help pages — "Gode råd/tips" per variant + "How it works" (strategy/bluffing). Poker = skill+chance; rules do give strategy guidance.
- Status: Open.

---

## BATCH 10 — end of 5.1.4 + Section 6.1 PEER-TO-PEER GAMES (core poker section) (from legible screenshot)
> IMPORTANT: 6.1 Peer-to-peer games = the core POKER-specific section (all Lloyd Watts / Poker).
> These are LIVE poker scope, not N/A. Evidence largely lives in PartyPoker T&Cs / Anti-Cheating Policy
> (help.partypoker.dk/en/...) and back-office audit logs — NOT the bwin game-rules help pages.
> ACTION: we will also need the PartyPoker T&C pages (Gaming Services; Forfeiture & Account Closure; Anti-Cheating Policy).

### 5.1.4 (5.1 Game execution — 5.1.4 Accurate representation of chance) — Games Testing — POKER
- Requirement: The game platform shall ensure that all games presented as based on random outcomes have the same chance of producing a given combination each time the game is played.
- Procedure: (i) Request clarification from the supplier on functionality to change expected RTP ratios and how rules/RTP info is updated for the player; (ii) front-end: ensure the game performs per rules and pay tables and that rules/pay tables are date-stamped/versioned.
- 2025: Not applicable for online games.
- Status: Open.

### 5.1.4 (5.1.4) — Games Testing — POKER
- Requirement: (as above — equal chance each time)
- Procedure: Ensure the theoretical RTP is aligned with the RTP displayed in the game rules, XML file and Parsheet.
- 2025: Not applicable for online games.
- Status: Open.

### 6.1.1.1 (6 Special game functions — 6.1 Peer-to-peer games — 6.1.1 General) — Documentation — POKER — APPLICABLE
- Requirement: The game platform shall keep a log of all participants in the games of the licence holder.
- Procedure: Provide the audit logs maintained by the back-office application used to retain details of all participants in peer-to-peer games.
- 2025 (gist): Back-office application maintains logs of all participants in peer-to-peer games; kept up to 90 days, then available on request. (Refer 6.1.1.1 Audit logs.)
- EVIDENCE: back-office audit logs / screen prints (NOT help pages).
- Status: Open.

### 6.1.1 (6.1.1 General) — Discussion — POKER — APPLICABLE
- Requirement: The game platform shall include steps to prevent customers from playing against themselves.
- Procedure: Does the poker supplier have controls to prevent customers from playing against themselves?
- 2025: (marked N/A online in cell — but POKER APPLICABLE; needs supplier controls answer.)
- Status: Open.

### 6.1.1 (6.1.1 General) — Discussion — POKER — APPLICABLE
- Requirement: The game platform shall, as far as possible, include a limitation so the same equipment is not used by one or more participants in the peer-to-peer system at the same time.
- Procedure: Does the game platform, as far as possible, include controls preventing players participating from the same equipment in peer-to-peer games?
- Status: Open.

### 6.1.1 (6.1.1 General) — Documentation — POKER
- Requirement: (as above — same-equipment limitation)
- Procedure: Refer to 6.1.1.1.
- Status: Open.

### 6.1.2 (6.1 Peer-to-peer games — 6.1.2 Rules and information) — Discussion — POKER — APPLICABLE
- Requirement: The rules shall contain a ban against customers playing against themselves, irrespective of whether through the same operator or not.
- Procedure: Do the poker rules contain a ban against customers playing against themselves (through the same operator or not)?
- 2025 (gist): Per James Byrne — defined in General T&Cs under "Collusion and Cheating".
  - EVIDENCE URL: https://help.partypoker.dk/en/general-information/legal-matters/general-terms-and-conditions#Gaming_Services
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Games Testing — POKER — APPLICABLE
- Requirement: (as above — ban on playing against themselves)
- Procedure: Inspect the poker game rules and confirm they contain a ban against customers playing against themselves (through the same operator or not).
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Discussion — POKER — APPLICABLE
- Requirement: The rules shall prohibit collusion, etc.
- Procedure: Do the poker rules prohibit collusion, etc.?
- 2025 (gist): Per James Byrne — fraud/collusion = material breach; defined in T&Cs under "FORFEITURE & ACCOUNT CLOSURE"; full Collusion & Cheating section under "Anti-Cheating Policy".
  - EVIDENCE URL: https://help.partypoker.dk/en/general-information/legal-matters/general-terms-and-conditions#Forfeiture_and_Account_Closure
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Games Testing — POKER — APPLICABLE
- Requirement: (as above — prohibit collusion)
- Procedure: Inspect the poker game rules and confirm they prohibit collusion. (Collusion = two or more players at a table working together to win more money from other players.)
- Status: Open.

---

## BATCH 11 — rest of 6.1.2 (poker rules) + 6.2.5 Live casino equipment (from legible screenshot)
> 6.1.2 rows = LIVE POKER, evidenced by PartyPoker T&C / help pages (URLs below).
> 6.2.5 rows = LIVE CASINO gambling equipment (roulette wheels, card shufflers/mixers) => N/A for online poker.
> NEW POKER EVIDENCE URLS:
>  - Anti-Cheating / Gaming Services: help.partypoker.dk/en/general-information/legal-matters/general-terms-and-conditions#Gaming_Services
>  - Disconnection & Cancellation Policy: help.partypoker.dk/en/general-information/legal-matters/general-terms-and-conditions/disconnection-and-cancellation-policy
>  - Rake & blind structure: help.partypoker.dk/en/poker/how-to-play/software/rake-blind-structure

### 6.1.2 (6.1 Peer-to-peer games — 6.1.2 Rules and information) — Discussion — POKER — APPLICABLE
- Requirement: The rules shall address the customer's use of end-user automation (bots).
- Procedure: Do the poker rules address the customer's use of end-user automation (bots)?
- 2025 (gist): Per James Byrne — addressed in Anti-Cheating Policy; Entain prevents unfair practices (collusion, non-human players/bots, chip-dumping, scripting, etc.); full Automation Bots section under "Anti-Cheating Policy".
  - EVIDENCE URL: help.partypoker.dk/en/general-information/legal-matters/general-terms-and-conditions#Gaming_Services
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Discussion — CASINO + POKER — APPLICABLE
- Requirement: The rules shall address how interruptions of ongoing games are handled.
- Procedure: Do the poker rules address how interruptions of ongoing games are handled?
- 2025 (gist): Per James Byrne — Entain has a separate T&C section stating how interruptions are handled.
  - EVIDENCE URL: help.partypoker.dk/en/general-information/legal-matters/general-terms-and-conditions/disconnection-and-cancellation-policy
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Games Testing — CASINO + POKER — APPLICABLE
- Requirement: (as above — interruptions of ongoing games)
- Procedure: Inspect the poker rules and confirm whether they address how interruptions of ongoing games are handled.
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Discussion — POKER — APPLICABLE
- Requirement: It must be clear from the game rules if a commission is charged and with what amount / percentage of the stake.
- Procedure: Are fees, etc. clearly stated and accessible to all potential customers?
- 2025 (gist): Per James Byrne — poker played in USD; on buy-in/tournament registration the exchange rate and Danish value are shown; any rake or tournament entry fees are shown in the game rules.
  - EVIDENCE URL: help.partypoker.dk/en/poker/how-to-play/software/rake-blind-structure
- Status: Open.

### 6.1.2 (6.1.2 Rules and information) — Games Testing — POKER — APPLICABLE
- Requirement: (as above — commission/rake clearly stated)
- Procedure: Inspect the rules and confirm whether there are any fees, and that they are clearly stated and accessible to all potential customers. (Coaching: commission = participation fee/rake paid to take part, e.g. bingo/poker, in addition to the stake; not included in the prize pool.)
- Status: Open.

### N/A (6 Special game functions — 6.2 Live casino gambling — 6.2.5 Gambling equipment) — Documentation — CASINO + POKER
- Requirement: The probability of winning on the individual numbers on the roulette wheel must be equal.
- Procedure: What tests ensure equal probability on individual roulette numbers? Provide evidence (historic data, weighing the wheel, measurement checks).
- 2025: Not applicable for online games. (LIVE CASINO — N/A poker.)
- Status: Open.

### N/A (6.2.5 Gambling equipment) — Documentation — CASINO + POKER
- Requirement: Roulette wheels used exclusively for live casino must be certified at most every 1 year; wheels from a physical land-based casino at most every 2 years.
- Procedure: Provide evidence the live-casino roulette wheels were certified within a maximum 1-year interval.
- 2025: Not applicable for online games. (LIVE CASINO — N/A poker.)
- Status: Open.

### N/A (6.2.5 Gambling equipment) — Discussion — CASINO + POKER
- Requirement: The card shuffler must be designed so it can eradicate any pattern(s) introduced into the playing cards before they are placed in the shuffler that would affect the next game's outcome.
- Procedure: Are cards manually shuffled before entering the card shuffler? If not, what controls are in place?
- 2025: Not applicable for online games. (LIVE CASINO — N/A poker.)
- Status: Open.

### N/A (6.2.5 Gambling equipment) — Documentation — CASINO + POKER
- Requirement: (as above — card shuffler eradicates patterns)
- Procedure: Provide the live-dealer procedural policy/document outlining the process for shuffling cards manually before entering the card shufflers.
- 2025: Not applicable for online games. (LIVE CASINO — N/A poker.)
- Status: Open.

### N/A (6.2.5 Gambling equipment) — Discussion — CASINO + POKER
- Requirement: It must not be possible to disturb or interrupt the operation of the card mixer (except on power interruption) without it being detected.
- Procedure: What controls ensure card mixers are not disturbed or interrupted without detection?
- 2025: Not applicable for online games. (LIVE CASINO — N/A poker.)
- Status: Open.

---

## BATCH 12 — 6.2.5 Live casino gambling equipment (card shufflers / card shoe) (from legible screenshot)
> ALL live-casino equipment rows => N/A for online poker. None require poker evidence.
> Respondent: Mansuri Nikhil Kumar (Casino) + Lloyd Watts (Poker) listed, but disposition N/A online for all.

### 6.2.5 (6 Special game functions — 6.2 Live casino gambling — 6.2.5 Gambling equipment) — CASINO (N/A poker)
Group of 10 rows, all "Not applicable for online games":
1. (Walkthrough) Inspect controls preventing card mixers being disturbed/interrupted and controls detecting such disturbances/interruptions.
2. (Walkthrough) Card shuffler must shuffle/deliver cards without leaving marks/damage that let a player identify specific cards — inspect 10 cards across a sample of 5 shufflers for marks.
3. (Discussion) How often is maintenance performed on card shufflers?
4. (Discussion) How often are card shufflers tested to ensure they leave no marks and work as intended?
5. (Documentation) Obtain the policy describing how often maintenance should be performed on card shufflers and other live-dealer studio equipment.
6. (Documentation) Obtain evidence of maintenance performed on card shufflers, in line with the policy above.
7. (Discussion) How often are cards inspected for marks before use in live-dealer games, and procedures for marked cards?
8. (Discussion) Card shuffler must not provide information letting the player predict the outcome, track played/upcoming cards, analyse probability, or analyse strategy — how is this ensured?
9. (Walkthrough) Walkthrough of the mechanism/controls ensuring the shuffler provides no such information.
10. (Discussion) Mechanisms/controls preventing tampering with any card inserted in the card shoe.
- Status: Open (all). Disposition: N/A for online poker (live casino equipment).

---

## BATCH 13 (FINAL) — 6.2.5 Live casino gambling equipment (card shoe) (from legible screenshots)
> ALL live-casino card-shoe rows => N/A for online poker. None require poker evidence.

### 6.2.5 (6 Special game functions — 6.2 Live casino gambling — 6.2.5 Gambling equipment) — CASINO (N/A poker)
Group of rows, all "Not applicable for online games":
1. (Walkthrough) Walkthrough of mechanisms/controls preventing tampering with any card inserted in the card shoe.
2. (Samples x5) Card shoe designed to deal cards without revealing their value — for a sample of 5 tables, observe gameplay and ensure dealt card values are not revealed.
3. (Discussion) If a card value dealt by the card shoe is revealed, what process is followed?
4. (Samples x4) Card shoe must have a cover hiding the back of the cards (back visible only enough to allow distribution) — inspect a sample of 5 card shoes for the cover.
5. (Discussion) How often is maintenance (cleaning, checks for flaws/irregularities) performed on card shoes?
6. (Discussion) How often are card shoes tested to ensure they leave no marks on cards?
7. (Documentation) Obtain the policy describing maintenance frequency for card shoes and other live-dealer studio equipment.
8. (Documentation) Obtain evidence of maintenance performed on card shoes, in line with the policy.
9. (Samples x2) Inspect a sample of 5 card shoes to ensure no hidden spaces.
- Status: Open (all). Disposition: N/A for online poker (live casino equipment).

---

## CAPTURE COMPLETE
All workbook rows transcribed (Sections 3, 4, 5, 6, 7). Breakdown for POKER:

### POKER-APPLICABLE (need 2026 evidence) — priority list
- 3.1.1.1 true & unambiguous — poker help game rules pages
- 3.1.1.2 / 3.1.1.3 Danish + grammatically correct — poker help pages (Danish)
- 3.1.1.x default language Danish; same across language versions — poker help/client
- 3.1.2.1 rules cover all aspects — poker help game rules
- 3.1.2.x accessible from all gaming areas — poker help / client
- 3.1.2.3 available on same device — client
- 3.1.2.4 available without placing a stake — poker help (T&C footer)
- 3.1.2.5 available during entire game — poker help / client
- 3.1.2.6 rules contain adequate info on features/winning — poker help
- 3.2.1.1 / 3.2.1.2 / 3.2.1.3 / 3.2.1.5 stake denomination, possible/actual stake, winnings, min stake — client/gameplay
- 4.1.1.1 / 4.1.1.2 account balance + stake shown on all pages — client/gameplay
- 4.1.2.1 outcome displayed clearly/unambiguously — gameplay/video
- 4.1.2 (Results, REVIEW) outcome clear + shown for appropriate time — gameplay/video
- 5.1.1.1 / 5.1.1.2 / 5.1.1.3 bets settled per rules; active choice; no queued clicks — gameplay/video
- 5.1.2.x RNG — RNG certification / Game Engine Testing (NOT help pages)
- 5.1.3 free-play parity + certified RNG — RNG cert / source review (Play-for-Fun exists)
- 5.1.4 skill affects outcome / rules give strategy — poker help "Gode råd/tips" + "How it works"
- 5.1.4 (others, REVIEW) accurate representation / no false expectation — gameplay/hand history
- 6.1.1.1 log all participants — back-office audit logs
- 6.1.1 prevent self-play; same-equipment limit — supplier controls
- 6.1.2 rules ban self-play — PartyPoker T&C (Gaming Services)
- 6.1.2 rules prohibit collusion — PartyPoker T&C (Forfeiture & Account Closure / Anti-Cheating Policy)
- 6.1.2 rules address bots — Anti-Cheating Policy
- 6.1.2 rules address interruptions — Disconnection & Cancellation Policy
- 6.1.2 commission/rake disclosed — rake & blind structure page
- 7.1.4.x error handling — platform/Kibana (check poker help too)
- N/A date-stamped rule (3.1.2) — supported by "Last modification date" on poker help pages

### N/A FOR POKER (mark Not Applicable)
- All 7.1 Activation/deactivation rows — Land Based Betting only
- All 3.3 Return to Player (RTP) rows — N/A online games
- All 6.2 / 6.2.5 Live casino gambling equipment rows — live casino only
- 3.1.2 "5 sample rule changes" + "changes outside dev process" + "90 days unfinished" — N/A online
- 4.1.1 terminal-based visual rows; 4.1.7 Dice (no dice in DK); 4.1.1 "change character/bonus" — N/A poker

### KEY EVIDENCE SOURCES FOR POKER
1. bwin/da poker help (game rules + FAQ): help.bwin.dk/da/poker-help/...  (need to re-capture content)
2. PartyPoker T&C / policies: help.partypoker.dk/en/general-information/legal-matters/...
   - #Gaming_Services (self-play ban, bots)
   - #Forfeiture_and_Account_Closure (collusion)
   - /disconnection-and-cancellation-policy (interruptions)
3. Rake & blind structure: help.partypoker.dk/en/poker/how-to-play/software/rake-blind-structure
4. Gameplay/video capture (stake, balance, outcome display, informed consent)
5. RNG certification / Game Engine Testing (eCOGRA) — RNG & free-play rows
6. Back-office audit logs — participant logging
