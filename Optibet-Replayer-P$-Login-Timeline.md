# Optibet — Hand Replayer / P$ / E7 Staging Login — Incident Timeline

**Period:** 19 Aug – 10 Sep 2026
**Compiled:** 10 Sep 2026 (from Teams chats, emails, meeting notes)
**Coordinator:** Lloyd Watts2

**Legend:** (E) email · (T) Teams chat · (M) meeting · (R) RISK activity
*Dates from relative labels ("Monday" etc.) mapped against explicit email weekdays (19 Aug = Wed … 10 Sep = Thu). Items marked ~approx where the source gave no exact date.*

## Tickets / RISK
- **POK-43283** — Poker Hand Replayer for Optibet (original defect; EE & LT/LV)
- **POK-43971 / INC2470013** — Not able to use P$ for registration (also referenced via POK-44240; INC later Cancelled)
- **POK-44184** — **RISK**: E7 staging login blocking validation of the replayer fix. Risk Score 17.5 (Probability 4 "Likely" × Impact 4 "Significant"); Risk Impact Date 26 Aug 2026; Reporter Lloyd Watts2; blocked by POK-44240/INC2470013
- **POK-44743** — Game table replayer not loading (optibetlv / pp.com) in staging
- **POK-39407 / INC2363803** — earlier (Mar 2026) Optibet.ee replayer incident (closed)

---

## Timeline

### 19 Aug (Wed) — raised
- **17:37 (E)** Lloyd → Maksims/Valentin (cc Andrew Lowery, Naupada, Goutham): POK-43971/INC2470013 (P$) + POK-43283 (Hand Replayer); highest priority, no release date yet.
- **17:39 (T)** Lloyd → Naupada Kishan Patnaik & Goutham Pogaku: looped in Maksims' email; both tickets in current sprint; prioritise + provide ETA.

### 20 Aug (Thu)
- **06:51 (T)** Naupada: confirmed P3 incident; QA to reproduce the INC locally + the "my tournament" INC (another P3).

### ~21 Aug (Fri) — login blocker appears
- QA created new optibet EE/LV test users in E7; login returns "internal error" (screenshot 21 Aug 17:56). *(Gayathri)*

### ~21–24 Aug (approx)
- (T) Staging blocked on optibet logins; "client handshake issue and most servers in a crashed state"; Vithal & Goutham informed, Goutham investigating; Lloyd flagged POK-43283 as priority.

### 24 Aug (Mon) — ownership hunt
- **14:00 (M)** Lloyd asked Suribabu Gorle / Pradnya Shendre / Sivakumar Mopuri for help; blocked on P3.
- (T) Debate "portal or core?" Sivakumar asked for error + creds; Gayathri shared internal error + creds; "E7 logins are up, confirm?" → still internal error (also in browser). "This page is not Vanilla Login, not owned by us." Lloyd added ChandraGiri S D Subrahmanyam to locate the team; Ramesh: Core owns login → Gopi Chand Muppalla (Core Portal) can help; James Byrne added Gopi. Lloyd: "we have a fix but can't log into E7 to verify"; noted regulator complaints / licence risk. *(POK-44184)*

### 26 Aug (Wed)
- **10:44–10:54 (M)** "E7 staging login issues" — invited Gopi, Ramesh, Sivakumar, Gayathri, Mahesh Eerla, Sunanda, Pradnya; Cloudflare Access sign-in URL examined; Gopi: "Sunanda already shared details"; added Sugata Maji.
- **(R) RISK POK-44184 raised** (Risk Impact Date 26 Aug 2026) — stated **Core Portal needed to fix the E7 staging login** blocking replayer validation. Risk Score 17.5 (Likely × Significant); blocked by POK-44240/INC2470013.
- **14:24 (E)** Valentin: "Let me take this up with our tech team — will get back this/early next week."

### 27 Aug (Thu)
- **06:35 (E)** Gopi forwarded the meeting "E7 Staging login for verification issues – Poker Hand Replayer for Optibet."
- **09:03 (E)** Valentin: "We found the issue on our end — the authentication request fails due to an internal bug within…" (Optibet-side bug).

### 28 Aug (Fri)
- **11:29 (E)** Valentin: "Issue should be resolved now — our QA logged in via our poker login form." Lloyd: still can't validate → pushed the verification call to next week.

### 31 Aug (Mon)
- **07:52 (T)** Ramesh: EntainIndia.com not whitelisted in Cloudflare — asked Optibet to add it.
- **08:13 (T)** Gayathri: optibetlv login → "Go to login" redirect loop (lvvideo 1).

### 1 Sep (Tue)
- **13:31 (E)** Valentin: please share egress IPs to compare against the Cloudflare whitelist.
- **13:38–14:54 (T)** Lloyd requested egress IPs; Ramesh → network team; Durga Prasad Thota POC; Lloyd added Durga.

### 2 Sep (Wed)
- **04:48 (E)** Lloyd forwarded the thread to Durga.
- **11:38 (T)** Gayathri: both EE & LV still looping (eevideo1, lvvideo4).
- **11:40–11:41 (T)** Valentin updated the whitelist ("not all IPs were whitelisted before"), asked to re-check.
- **(E)** Lloyd emailed the 8 Hyderabad egress IPs to Valentin.

### 3 Sep (Thu)
- **09:43 (T)** Lloyd chased Ramesh for an update.
- **10:49 (E)** Lloyd cancelled the scheduled call — "no longer required, resolution still in progress."
- **12:51 (T)** Escalated to Srikant Rajagopal & Aakarsh Satyam — blocked >1 week; asked if the prod issue could be impacting staging.
- **12:54 (T)** Srikant: staging & prod NOT related; asked Monika Tomar to check staging → Monika added Prajmi Maddu.
- **15:23–15:25 (T)** access to login recordings requested/granted.

### 4 Sep (Fri)
- **04:18** access granted (Gayathri).
- **06:40–06:48** Prajmi asked to retry; same issue both brands.
- **08:44–09:41** (call + Kibana logs) Prajmi: "login SUCCESS from CORE side" (EE oe_oeewtqomEpX1, LV ov_olY1at2t5uwR) → needs Wallet team.
- **10:13–10:32** Lloyd asked for a wallet POC (Vijendar?); Prajmi → Suman Kumar Jha; Lloyd added Suman, asked to prioritise.
- **13:11–13:12** Monika added Manasa Pakki — PPOS team support needed.
- **15:05** Lloyd: retest — Suman attempted a fix.
- **15:52** Gayathri: EE → redirects to PLP but not logged in; LV → logs in but technical/chips error on taking seat/registering (oeplayer.mp4, lvplayer.mp4).
- **16:01** Suman: outbound calls fine — not wallet.
- **16:34** Naupada: wallet failure — NullPointerException at OVWalletRMExtStep / TECHNICAL_ERROR on pool buy-in (gs.log/wallet.log).
- *(late)* Suman pushed an SSL fix to test on staging — "may need to wait til Monday."

### 6 Sep (Sat) — RISK updated
- **(R)** RISK POK-44184 resolution plan updated to reflect it "touches across multiple teams — needs investigation to unblock login on E7 staging." **Re-assigned to ChandraGiri S D Subrahmanyam.**

### 7 Sep (Mon) — RISK actioned + LOGIN FIXED
- **(R)** RISK POK-44184 **re-assigned to Tiffany Kelly Sjothun**, who **picked it up immediately**.
- **08:25 (T)** Lloyd added a sync session; **09:58–12:22** Rajendra/Naupada connected with Suman.
- Suman diagnosed SSL context / corrupted truststore in the gateway; deployed truststore backup → **login unblocked** (QA-confirmed). But PLP & entering-games issues surfaced.
- Multi-team call: staging login fully resolved; remaining = a Wallet issue preventing funds being used for gameplay.

### 8 Sep (Tue)
- **16:17 (T)** Naupada: "No request in the CS logs."
- **18:02 (T)** Sampath: SSL Handshake Error WSAGetLastError=10054 ("connection reset by peer").
- **18:06 (T)** Naupada: needs to be checked with BCM.

### 9 Sep (Wed) — P$ deep dive & config fix
- **04:51** Naupada: buy-in deducted from cash despite priority set (logs).
- **06:58** Suman → PenchalaSai; asked TD balance. **07:34** Gayathri: TD balance = 100.
- **08:50** PenchalaSai: try now. **09:29** Gayathri: MTCT 308462001 — cash deducted instead of P$.
- **10:09** PenchalaSai: fixed from config file — Tourney Token debit working.
- **10:23** Rajendra: same config issue in prod? **10:35** Gayathri: P$-first works (308453992), but cash-first still deducts P$ (308453993).
- **13:07** PenchalaSai: wallet received Tourney Token as first priority in that request.
- **14:12** Lloyd: still open — asked Suman to prioritise P$. **14:34** Suman: will check with PenchalaSai.
- **15:13** PenchalaSai: Tourney-Token-first is expected behaviour, same in prod, no recent code changes.
- **15:52–15:54** Naupada: then what was the morning fix? Need same fix in product. Suman: prod P$ also not working? Naupada: yes — if only P$ balance, registration doesn't happen at all.
- **15:58** Suman: the P$-first config seems to have been disabled — unsure since when. **16:09** Naupada: can we enable it now.

### 10 Sep (Thu) — validation + prod enablement
- **09:14 (T)** Lloyd: has it been enabled? status?
- **11:38 (E)** Maksims Gorbacs escalation — 4 issues (Replayer ~6mo, P$ ~1.5mo, Notes ~2wk, MyGame 3 days), 2 VIP players lost, regulatory concerns.
- **13:47–13:50 (T)** PenchalaSai → Rajendra validate E7; Rajendra: majority working.
- **15:58 (T)** Gayathri: all cases verified working in staging.
- **(M/T) P$ prod enablement:** config for P$-first enabled in staging, needs prod; "understand why it was disabled first"; P$ now owned by Rewards team. Meetings 10:30 / 11:32–11:48 / 13:42; Vijendar Kalyankar dropped off; Karthik Kumar Kolipaka & Rajendra invited; Lloyd named meeting "Optibet P$ prod enablement – Follow up"; Suman: Maksims sent another email, need it released today; Krishna K Kondisetty deployed to lower env, verifying, prod deploy scheduled next-day first hour.
- **Edge case:** txn 837906873 PENDING → failed INSUFFICIENT_ACCOUNT_BALANCE (Tourney Token); player had cash but P$-insufficient buy-ins fail without falling back to cash; fine after switching to P$-first.

---

## RISK ownership journey (POK-44184)
Raised against **Core Portal (26 Aug)** → widened to **multiple teams + ChandraGiri S D Subrahmanyam (6 Sep)** → **Tiffany Kelly Sjothun (7 Sep, picked up immediately)** → login unblocked **7 Sep** (Suman truststore fix) → P$ config fix **9–10 Sep**.

## Root-cause chain
1. Couldn't test — E7 staging login "internal error"; ownership unclear (not Vanilla login). Contributing causes: Entain-side staging servers crashed / client-handshake issue + Optibet Cloudflare not whitelisting Entain India egress IPs.
2. Whitelist updated (egress IPs shared) — login still failed.
3. Core confirmed login OK their side → real blocker was corrupted SSL truststore in the Wallet gateway → Suman's truststore backup unblocked login (7 Sep).
4. Post-login — gameplay failed (couldn't use funds).
5. P$ (Play $) priority config had been disabled → PenchalaSai re-enabled → verified in staging (10 Sep).
6. Prod deploy of the P$ config scheduled (next-day first hour); P$ ownership now with Rewards.

## Open items
- Confirm prod P$ config shipped ("next-day first hour").
- Why P$-first config was disabled originally.
- SSL handshake 10054 → BCM.
- Maksims' Notes (~2wk) and MyGame (3 days) issues not resolved in these threads; Replayer (POK-43283/POK-44743) validation was gated behind all the above.

## Cast
- **Optibet / Entain NCE:** Maksims Gorbacs (Director of Poker), Valentin Burlaka (Head of Product, Baltics), Julija Kandijeva.
- **Poker (Entain):** Lloyd Watts2 (coordinator), James Byrne, Ramesh Sriramula; QA Gayathri Devi Nuggu; .COM Poker Naupada Kishan Patnaik, Goutham Pogaku, Rajendra Prasad Kathera, Sampath Kumar Koninti; Mahesh Eerla (replayer).
- **Core / Core Portal:** Srikant Rajagopal, Monika Tomar, Prajmi Maddu, Gopi Chand Muppalla, Sivakumar Mopuri, Suribabu Gorle, Pradnya Shendre, Sunanda Garlapati, ChandraGiri S D Subrahmanyam, Tiffany Kelly Sjothun; PPOS Manasa Pakki.
- **Wallet / Rewards:** Suman Kumar Jha, PenchalaSai Kosuru, Krishna K Kondisetty, Karthik Kumar Kolipaka, Vijendar Kalyankar.
- **Network/Infra:** Durga Prasad Thota.
