// Temp: write short descriptions into the Terracotta -> Redis stories (POK-45298 children).
const fs = require('fs');
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const AUTH = 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64');
const H = { Authorization: AUTH, Accept: 'application/json', 'Content-Type': 'application/json' };
const HOST = 'https://entain.atlassian.net';
const CONF = 'https://confluence.corp.entaingroup.com/pages/viewpage.action?pageId=384695659';
const REG = 'Plus 12 DB-backed service-registry caches (low risk, can go straight to QUERY_ONLY_REDIS).';
const LOW = 'Low risk: no lockstep needed; can move QOT → QOR (or 4-phase if traffic is high).';
const LOCK = 'Lockstep: must migrate together with the other services sharing these caches (4-phase QOT → QBT → QBR → QOR).';

const D = {
  'POK-46453': ['11 caches, all DB-backed service-registry caches (also on UDC and PPAC).', LOW],
  'POK-46455': ['TO CONFIRM: PokerAdmin is not listed in CommonTC.xlsx. Confirm which TC cluster it uses (or whether it uses Terracotta at all) before estimating.'],
  'POK-46456': ['Listed as ConnectionService.Gaming(poker): 32 caches, 20 with no DB fallback — player Sessions, AccountNames/ScreenNames, UserStates, UserProfiles, CSIDCache, blockedIp-cache. ' + REG, LOCK + ' Session group: ConnectionServiceNG, PokerLobbyService, poker_crm_layer, Bots_Detection.'],
  'POK-46457': ['Listed as ConnectionService.NonGaming(poker): 32 caches, 20 with no DB fallback — player Sessions, AccountNames/ScreenNames, UserStates, UserProfiles, CSIDCache, blockedIp-cache. ' + REG, LOCK + ' Session group: Connection Service, PokerLobbyService, poker_crm_layer, Bots_Detection.'],
  'POK-46458': ['Covers the 4 game servers in CommonTC.xlsx: CashGameServer, FFGameServer, SNGGameServer, MTCT Gameserver. Each has 114 caches, 90 with no DB fallback (72 poker game-state — tables, wait lists, settlement, tournaments, challenges — plus 18 session caches). Highest-risk part of the migration.', LOCK + ' Game-server group: the 4 game servers plus Poker GSCT and Poker MTCT Controller.'],
  'POK-46459': ['Listed as GSCT Controller: 83 caches, 61 poker game-state caches with no DB fallback, shared with the game servers (incl. MTSG_LOCK_CACHE). ' + REG, LOCK + ' Game-server group. Check for native Terracotta lock usage (needs pg-toolkit drop-in wrapper code change).'],
  'POK-46460': ['83 caches, 61 poker game-state caches with no DB fallback, shared with the game servers (incl. MTSG_LOCK_CACHE). ' + REG, LOCK + ' Game-server group. Check for native Terracotta lock usage (needs pg-toolkit drop-in wrapper code change).'],
  'POK-46461': ['Listed as PokerCrmLayer: 23 caches, 11 session caches with no DB fallback — Sessions, UserStates, UserProfiles, AccountNames/ScreenNames (Poker, Casino, Bingo, Backgammon). ' + REG, LOCK + ' Session group.'],
  'POK-46462': ['Listed as ClubManager: 13 caches, only 1 with no DB fallback (PokerClubNames, also used by the game servers). ' + REG, 'Low–medium risk: take PokerClubNames through the 4-phase path; coordinate timing with the game-server group.'],
  'POK-46463': ['14 caches, 2 poker game-state caches with no DB fallback (ACTIVE_PDS_TYPE_CACHE, DUMMY_PDS_CACHE). ' + REG, 'Medium risk: the 2 no-fallback caches need the 4-phase path; the rest can go straight to Redis.'],
  'POK-46464': ['41 caches, 29 with no DB fallback — 18 shared session caches plus 11 lobby caches (playerVsLobbyType, table / tournament / SNG JP / featured-table filter criteria). ' + REG, LOCK + ' Session group.'],
  'POK-46465': ['12 caches, all DB-backed service-registry caches.', LOW],
  'POK-46466': ['13 caches, 1 with no DB fallback: PUS_MAIL_LOCK_CACHE (a lock cache). ' + REG, 'Check for native Terracotta lock usage — if used, swap to the pg-toolkit drop-in wrapper (small code change).'],
  'POK-46467': ['12 caches, all DB-backed service-registry caches.', LOW],
  'POK-46468': ['TO CONFIRM: assumed to be "EPS" in CommonTC.xlsx — 12 caches, all DB-backed service-registry caches.', LOW],
  'POK-46469': ['TO CONFIRM: eprotector_service_ignite is not listed in CommonTC.xlsx (name suggests Ignite rather than Terracotta). Confirm it is in scope before estimating.'],
  'POK-46470': ['TO CONFIRM: assumed to be "pokerPlaytechIntegration" in CommonTC.xlsx — 20 caches, 8 with no DB fallback (WalletSession, WalletSessionVsTransaction, TransactionData, PokerRgCache, userProfile, AccountNameVsAccountId, ClientIPAdress, RequestCount). ' + REG, 'Medium risk: the 8 no-fallback caches need the 4-phase path.'],
  'POK-46471': ['Listed as PokerMyGameService: 12 caches, all DB-backed service-registry caches.', LOW],
  'POK-46472': ['TO CONFIRM: AvatarServer is not listed in CommonTC.xlsx. Confirm which TC cluster it uses (or whether it uses Terracotta at all) before estimating.'],
  'POK-46473': ['Listed as Bots Detection: 30 caches, 18 shared session caches with no DB fallback (Sessions, AnonymousSessions, AccountNames/ScreenNames, UserStates, UserProfiles). ' + REG, LOCK + ' Session group.'],
  'POK-46474': ['Listed as BotsPHope: 12 caches, all DB-backed service-registry caches.', LOW],
  'POK-46475': ['Listed as PokerHHCacheService: 12 caches, all DB-backed service-registry caches.', LOW],
  'POK-46476': ['Listed as PokerHHProService: 12 caches, all DB-backed service-registry caches.', LOW],
};

const para = (content) => ({ type: 'paragraph', content });
const txt = (t, marks) => marks ? { type: 'text', text: t, marks } : { type: 'text', text: t };
function adf(lines) {
  return {
    type: 'doc', version: 1, content: [
      ...lines.map(l => l.startsWith('TO CONFIRM:')
        ? para([txt('TO CONFIRM:', [{ type: 'strong' }]), txt(l.slice('TO CONFIRM:'.length))])
        : para([txt(l)])),
      para([txt('Approach: terracotta-redis-dropin (no app code changes for caching). Source: CommonTC.xlsx, ', [{ type: 'em' }]),
        txt('Terracotta → Redis Migration — Drop-In Approach', [{ type: 'em' }, { type: 'link', attrs: { href: CONF } }]), txt('.', [{ type: 'em' }])]),
    ],
  };
}

(async () => {
  for (const [key, lines] of Object.entries(D)) {
    const g = await fetch(`${HOST}/rest/api/3/issue/${key}?fields=description,parent`, { headers: H });
    if (!g.ok) { console.log('FAILED read ' + key + ' ' + g.status); continue; }
    const f = (await g.json()).fields;
    if (!f.parent || f.parent.key !== 'POK-45298') { console.log('SKIP ' + key + ' (not under POK-45298)'); continue; }
    const hasDesc = f.description && JSON.stringify(f.description).replace(/"type":"(doc|paragraph)"|"version":1|[{}\[\],:"]|content/g, '').trim().length > 0;
    if (hasDesc) { console.log('SKIP ' + key + ' (already has a description)'); continue; }
    const p = await fetch(`${HOST}/rest/api/3/issue/${key}`, { method: 'PUT', headers: H, body: JSON.stringify({ fields: { description: adf(lines) } }) });
    console.log((p.ok ? 'UPDATED ' : 'FAILED  ') + key + (p.ok ? '' : ' ' + p.status + ' ' + (await p.text()).slice(0, 300)));
  }
})();
