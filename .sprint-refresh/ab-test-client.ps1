# A/B: were the PokerTable.test.tsx failures already there before the avatar work?
# Swaps PokerTable.tsx and PlayerSeat.tsx back to their pre-change versions,
# runs the test file, then always restores.
$ErrorActionPreference = 'Stop'
$repo = 'c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW'
$pt = Join-Path $repo 'packages\client\src\components\table\PokerTable.tsx'
$ps = Join-Path $repo 'packages\client\src\components\table\PlayerSeat.tsx'
$savePt = Join-Path $env:TEMP 'PokerTable.current.tsx'
$savePs = Join-Path $env:TEMP 'PlayerSeat.current.tsx'

function Run-Test([string]$tag) {
  $log = Join-Path $env:TEMP "abc-$tag.txt"
  Push-Location (Join-Path $repo 'packages\client')
  & npx vitest run src/components/table/PokerTable.test.tsx *> $log
  Pop-Location
  $txt = Get-Content $log -Raw
  $m = [regex]::Match($txt, 'Tests\s+(\d+)\s+failed\s*\|\s*(\d+)\s+passed')
  if ($m.Success) { "{0,-7} -> {1} failed, {2} passed" -f $tag, $m.Groups[1].Value, $m.Groups[2].Value }
  else {
    $m2 = [regex]::Match($txt, 'Tests\s+(\d+)\s+passed')
    if ($m2.Success) { "{0,-7} -> 0 failed, {1} passed" -f $tag, $m2.Groups[1].Value } else { "{0,-7} -> unparsed" -f $tag }
  }
}

Copy-Item $pt $savePt -Force
Copy-Item $ps $savePs -Force
try {
  Push-Location $repo
  # Last commit before the Avatar component existed at all.
  $base = (git log -S'from ' + [char]39 + './Avatar' + [char]39 --format='%H' -- packages/client/src/components/table/PokerTable.tsx | Select-Object -Last 1)
  if (-not $base) { $base = (git log --format='%H' -- packages/client/src/components/table/PokerTable.tsx | Select-Object -Skip 1 -First 1) }
  git show "$base^:packages/client/src/components/table/PokerTable.tsx" | Out-File $pt -Encoding utf8
  git show "$base^:packages/client/src/components/table/PlayerSeat.tsx"  | Out-File $ps -Encoding utf8
  Pop-Location
  Write-Output "baseline commit: $base^"
  Write-Output ("pre-change files have <Avatar: {0} (expect 0)" -f ((Select-String -Path $pt -Pattern '<Avatar' | Measure-Object).Count))
  Run-Test 'BEFORE'
}
finally {
  Copy-Item $savePt $pt -Force
  Copy-Item $savePs $ps -Force
}
Write-Output ("restored, <Avatar refs: {0} (expect 1)" -f ((Select-String -Path $pt -Pattern '<Avatar' | Measure-Object).Count))
Run-Test 'AFTER'
