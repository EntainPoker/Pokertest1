# Wires Avatar + emotes into PokerTable.tsx.
# Line-index based: the file is CRLF and multi-line literal matching is brittle.
$ErrorActionPreference = 'Stop'
$f = 'c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW\packages\client\src\components\table\PokerTable.tsx'
Copy-Item $f "$f.bak" -Force
$lines = [System.Collections.Generic.List[string]]::new([IO.File]::ReadAllLines($f))

function Find-One([string]$needle) {
  $hits = @()
  for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Contains($needle)) { $hits += $i } }
  if ($hits.Count -ne 1) { throw "expected exactly 1 line containing '$needle', found $($hits.Count)" }
  $hits[0]
}

# --- hero avatar block (patch later lines first so earlier indices stay valid) ---
$heroIdx = Find-One 'getAvatarGradient(heroPlayer.username)'
if (-not $lines[$heroIdx + 2].Contains('heroPlayer.username.charAt(0).toUpperCase()')) {
  throw "hero block does not end where expected at line $($heroIdx + 3)"
}
$heroNew = [string[]]@(
  '              <Avatar',
  '                username={heroPlayer.username}',
  '                sizeClass="w-9 h-9 sm:w-11 sm:h-11"',
  '                textClass="text-sm sm:text-base"',
  '                ringClass={currentPlayerIndex === bottomIndex ? ''ring-2 ring-poker-gold'' : ''ring-2 ring-gray-600/50''}',
  '                emote={activeEmotes[heroPlayer.playerId] ?? null}',
  '                bubbleSide="top"',
  '              />'
)
$lines.RemoveRange($heroIdx, 3)
$lines.InsertRange($heroIdx, $heroNew)

# --- opponent avatar block ---
$oppIdx = Find-One 'getAvatarGradient(p.username)'
if (-not $lines[$oppIdx + 2].Contains('p.username.charAt(0).toUpperCase()')) {
  throw "opponent block does not end where expected at line $($oppIdx + 3)"
}
$oppNew = [string[]]@(
  '                  <Avatar',
  '                    username={p.username}',
  '                    sizeClass="w-7 h-7 sm:w-9 sm:h-9"',
  '                    textClass="text-[10px] sm:text-xs"',
  '                    ringClass={currentPlayerIndex === idx ? ''ring-2 ring-poker-gold animate-pulse'' : ''ring-1 ring-gray-600/50''}',
  '                    emote={activeEmotes[p.playerId] ?? null}',
  '                    dimmed={isFolded}',
  '                    bubbleSide="top"',
  '                  />'
)
$lines.RemoveRange($oppIdx, 3)
$lines.InsertRange($oppIdx, $oppNew)

# --- emote bar above the action panel ---
$panelIdx = Find-One 'ZONE 3: Betting controls'
$barNew = [string[]]@(
  '      {/* Table emotes - only when seated at a live table */}',
  '      {gameId && currentPlayerId && (',
  '        <div className="shrink-0 w-full pb-1">',
  '          <EmoteBar onEmote={sendEmote} disabled={onCooldown} />',
  '        </div>',
  '      )}',
  ''
)
$lines.InsertRange($panelIdx, $barNew)

# --- hook call ---
$hookIdx = Find-One 'const myHoleCards = useGameStore((s) => s.myHoleCards);'
$lines.Insert($hookIdx + 1, '  const { activeEmotes, sendEmote, onCooldown } = useEmotes(gameId, currentPlayerId);')

# --- imports ---
$impIdx = Find-One "import { getPositionLabels } from '../../services/positionLabels';"
$lines.InsertRange($impIdx + 1, [string[]]@(
  "import { Avatar } from './Avatar';",
  "import { EmoteBar } from './EmoteBar';",
  "import { useEmotes } from '../../hooks/useEmotes';"
))

[IO.File]::WriteAllLines($f, $lines.ToArray())

$chk = [IO.File]::ReadAllText($f)
Write-Output ("Avatar import   : {0}" -f $chk.Contains("import { Avatar } from './Avatar';"))
Write-Output ("useEmotes hook  : {0}" -f $chk.Contains('useEmotes(gameId, currentPlayerId)'))
Write-Output ("EmoteBar render : {0}" -f $chk.Contains('<EmoteBar onEmote={sendEmote}'))
Write-Output ("Avatar usages   : {0}" -f ([regex]::Matches($chk, '<Avatar').Count))
Write-Output ("old inline avatars left: {0}" -f ([regex]::Matches($chk, 'getAvatarGradient\(').Count))
