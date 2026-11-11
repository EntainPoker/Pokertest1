// Temp: create one Story per service under epic POK-45298, modelled on POK-46453.
const fs = require('fs');
const HOST = 'https://entain.atlassian.net';
const TOKEN = fs.readFileSync('C:/Users/Lloyd.Watts2/OneDrive - Entain Group/Desktop/Kiro Incident Reports/token.txt', 'utf8').trim();
const AUTH = 'Basic ' + Buffer.from('lloyd.watts2@entaingroup.com:' + TOKEN).toString('base64');
const H = { Authorization: AUTH, Accept: 'application/json', 'Content-Type': 'application/json' };
const EPIC = 'POK-45298', TEMPLATE = 'POK-46453';
const SERVICES = ['PokerAdmin', 'Connection Service', 'ConnectionServiceNG', 'Poker GS', 'Poker GSCT',
  'Poker MTCT Controller', 'poker_crm_layer', 'PokerClubManager', 'PokerDataService', 'PokerLobbyService',
  'PokerRNGService', 'PokerUtilityService', 'PWFS', 'EProtectorService', 'eprotector_service_ignite',
  'Poker Integration Service', 'poker_mygame_service', 'AvatarServer', 'Bots_Detection', 'Bots_pHope',
  'poker_hhcacheservice', 'poker_hhprocservice'];

async function j(method, url, body) {
  const r = await fetch(HOST + url, { method, headers: H, body: body ? JSON.stringify(body) : undefined });
  const t = await r.text();
  if (!r.ok) throw new Error(r.status + ' ' + url + ' ' + t.slice(0, 400));
  return t ? JSON.parse(t) : {};
}

(async () => {
  const tpl = (await j('GET', `/rest/api/3/issue/${TEMPLATE}?fields=project,priority,assignee,customfield_10449,parent,issuetype`)).fields;
  if (!tpl.parent || tpl.parent.key !== EPIC) throw new Error('Template is not under ' + EPIC);
  // Story issue type id for POK
  const meta = await j('GET', `/rest/api/3/issue/createmeta/${tpl.project.key}/issuetypes`);
  const story = (meta.issueTypes || meta.values || []).find(t => t.name === 'Story');
  if (!story) throw new Error('Story type not found');
  // existing children (avoid duplicates)
  const ex = await j('POST', '/rest/api/3/search/jql', { jql: `parent = ${EPIC}`, maxResults: 100, fields: ['summary'] });
  const existing = new Set(ex.issues.map(i => i.fields.summary.trim().toLowerCase()));

  for (const s of SERVICES) {
    const summary = 'Migrate terracotta to Redis - ' + s;
    if (existing.has(summary.toLowerCase())) { console.log('SKIP (exists): ' + summary); continue; }
    const fields = {
      project: { key: tpl.project.key },
      issuetype: { id: story.id },
      summary,
      parent: { key: EPIC },
      priority: { id: tpl.priority.id },
    };
    if (tpl.assignee) fields.assignee = { accountId: tpl.assignee.accountId };
    if (tpl.customfield_10449) fields.customfield_10449 = { id: tpl.customfield_10449.id };
    try {
      const r = await j('POST', '/rest/api/3/issue', { fields });
      console.log('CREATED ' + r.key + ' | ' + summary);
    } catch (e) {
      console.log('FAILED  ' + summary + ' | ' + e.message);
      if (SERVICES.indexOf(s) === 0) throw new Error('First create failed - stopping');
    }
  }
})().catch(e => { console.error('ABORT: ' + e.message); process.exit(1); });
