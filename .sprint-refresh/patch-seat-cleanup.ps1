# 1) Remove the now-unused local avatar gradient helper from PokerTable.
# 2) Point PlayerSeat at the shared Avatar component so both seats agree.
$ErrorActionPreference = 'Stop'
$base = 'c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW\packages\client\src\components\table'

# ---------- PokerTable: drop dead helper ----------
$pt = Join-Path $base 'PokerTable.tsx'
$lines = [System.Collections.Generic.List[string]]::new([IO.File]::ReadAllLines($pt))
$start = -1
for ($i = 0; $i -lt $lines.Count; $i++) {
  if ($lines[$i].Contains('// Avatar color helper')) { $start = $i; break }
}
if ($start -lt 0) { throw 'avatar color helper comment not found' }
$end = -1
for ($i = $start; $i -lt [Math]::Min($start + 20, $lines.Count); $i++) {
  if ($lines[$i].Contains('return avatarColors[colorIndex];')) { $end = $i + 1; break }   # +1 for the closing brace
}
if ($end -lt 0) { throw 'end of helper not found' }
if (-not $lines[$end].Trim().StartsWith('}')) { throw "expected closing brace at line $($end + 1), got: $($lines[$end])" }
$count = $end - $start + 1
$lines.RemoveRange($start, $count)
[IO.File]::WriteAllLines($pt, $lines.ToArray())
Write-Output "PokerTable: removed $count lines of dead helper"

# ---------- PlayerSeat: use Avatar ----------
$ps = Join-Path $base 'PlayerSeat.tsx'
$t = [IO.File]::ReadAllText($ps)

$t = $t.Replace(
  "import type { HandPlayer, Card as CardType } from '@spin-and-go/shared';",
  "import type { HandPlayer, Card as CardType, EmoteId } from '@spin-and-go/shared';")
$t = $t.Replace(
  "import { Card } from '../shared/Card';",
  "import { Card } from '../shared/Card';`r`nimport { Avatar } from './Avatar';")
$t = $t.Replace(
  "  /** Position label (BTN, SB, BB, UTG, etc.) */`r`n  positionLabel?: string;",
  "  /** Position label (BTN, SB, BB, UTG, etc.) */`r`n  positionLabel?: string;`r`n  /** Active emote above this seat, if any */`r`n  emote?: EmoteId | null;")
$t = $t.Replace(
  'export function PlayerSeat({ player, isActive, isDealer, showCards, holeCards = [], lastAction, isWinner, positionLabel }: PlayerSeatProps) {',
  'export function PlayerSeat({ player, isActive, isDealer, showCards, holeCards = [], lastAction, isWinner, positionLabel, emote = null }: PlayerSeatProps) {')

$lines2 = [System.Collections.Generic.List[string]]::new($t -split "`r`n")

# drop the local gradient block: "// Generate a consistent color..." .. "avatarColors[colorIndex];"
$s2 = -1
for ($i = 0; $i -lt $lines2.Count; $i++) { if ($lines2[$i].Contains('// Generate a consistent color from the username')) { $s2 = $i; break } }
if ($s2 -lt 0) { throw 'PlayerSeat gradient comment not found' }
$e2 = -1
for ($i = $s2; $i -lt [Math]::Min($s2 + 20, $lines2.Count); $i++) { if ($lines2[$i].Contains('const avatarGradient = avatarColors[colorIndex];')) { $e2 = $i; break } }
if ($e2 -lt 0) { throw 'PlayerSeat gradient end not found' }
$lines2.RemoveRange($s2, $e2 - $s2 + 1)

# replace the avatar circle div (from the "Avatar circle" comment to its closing </div>)
$a1 = -1
for ($i = 0; $i -lt $lines2.Count; $i++) { if ($lines2[$i].Contains('{/* Avatar circle with status ring */}')) { $a1 = $i; break } }
if ($a1 -lt 0) { throw 'PlayerSeat avatar circle comment not found' }
$a2 = -1
for ($i = $a1; $i -lt [Math]::Min($a1 + 30, $lines2.Count); $i++) { if ($lines2[$i].Trim() -eq '</div>') { $a2 = $i; break } }
if ($a2 -lt 0) { throw 'PlayerSeat avatar circle end not found' }
$newAvatar = [string[]]@(
  '      {/* Avatar with status ring, emote bubble and FOLD overlay */}',
  '      <div className="relative">',
  '        <Avatar',
  '          username={player.username}',
  '          sizeClass="w-10 h-10 sm:w-12 sm:h-12"',
  '          textClass="text-sm sm:text-base"',
  '          ringClass={',
  "            isActive",
  "              ? 'ring-2 ring-poker-gold animate-pulse'",
  "              : isFolded",
  "              ? 'ring-1 ring-red-500/50'",
  "              : isWinner",
  "              ? 'ring-2 ring-yellow-400 animate-winner-glow'",
  "              : 'ring-2 ring-gray-600/50'",
  '          }',
  '          emote={emote}',
  '        />',
  '        {isFolded && (',
  '          <span className="absolute inset-0 flex items-center justify-center bg-black/50 rounded-full text-[8px] font-black text-red-400">',
  '            FOLD',
  '          </span>',
  '        )}',
  '      </div>'
)
$lines2.RemoveRange($a1, $a2 - $a1 + 1)
$lines2.InsertRange($a1, $newAvatar)

[IO.File]::WriteAllLines($ps, $lines2.ToArray())
$chk = [IO.File]::ReadAllText($ps)
Write-Output ("PlayerSeat uses Avatar : {0}" -f $chk.Contains('<Avatar'))
Write-Output ("PlayerSeat dead code   : {0}" -f ([regex]::Matches($chk, 'avatarColors').Count))
