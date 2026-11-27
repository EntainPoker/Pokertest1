# Wires the deal choreography into PokerTable.tsx.
# Line-based: the file is CRLF and multi-line literals do not match.
$ErrorActionPreference = 'Stop'
$f = 'c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW\packages\client\src\components\table\PokerTable.tsx'
$lines = [System.Collections.Generic.List[string]]::new([IO.File]::ReadAllLines($f))

function FindOne([string]$needle) {
  $hits = @()
  for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Contains($needle)) { $hits += $i } }
  if ($hits.Count -ne 1) { throw "expected 1 line with '$needle', found $($hits.Count)" }
  $hits[0]
}

# --- 1) animate the hero character (insert after its username prop) ---
$u = FindOne 'username={heroPlayer.username}'
$lines.Insert($u + 1, '                animationClass={avatarPhaseClass(dealPhase)}')

# --- 2) peel the hero's cards ---
$replaced = 0
for ($i = 0; $i -lt $lines.Count; $i++) {
  if ($lines[$i].Trim() -eq '<div className="scale-110 sm:scale-125 origin-bottom">') {
    $lines[$i] = $lines[$i].Replace(
      '<div className="scale-110 sm:scale-125 origin-bottom">',
      '<div className={`scale-110 sm:scale-125 origin-bottom ${cardPhaseClass(dealPhase)}`}>')
    $replaced++
  }
}
if ($replaced -lt 1) { throw 'hero card wrapper not found' }

# --- 3) run the hook ---
$h = FindOne 'const { activeEmotes, sendEmote, onCooldown } = useEmotes(gameId, currentPlayerId);'
$lines.Insert($h + 1, '  // Deal choreography: the character reaches for the hole cards, peels them, returns to its slot.')
$lines.Insert($h + 2, '  const dealPhase = useDealAnimation(handState?.handNumber, myHoleCards.length);')

# --- 4) import ---
$imp = FindOne "import { useEmotes } from '../../hooks/useEmotes';"
$lines.Insert($imp + 1, "import { useDealAnimation, avatarPhaseClass, cardPhaseClass } from '../../hooks/useDealAnimation';")

[IO.File]::WriteAllLines($f, $lines.ToArray())
$t = [IO.File]::ReadAllText($f)
Write-Output ("import       : {0}" -f $t.Contains('useDealAnimation, avatarPhaseClass'))
Write-Output ("hook call    : {0}" -f $t.Contains('const dealPhase = useDealAnimation'))
Write-Output ("card peel    : {0} places" -f ([regex]::Matches($t, 'cardPhaseClass\(dealPhase\)').Count))
Write-Output ("avatar anim  : {0} places" -f ([regex]::Matches($t, 'animationClass=\{avatarPhaseClass').Count))
