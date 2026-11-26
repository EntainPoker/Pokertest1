# A/B: do the server test failures predate the emote handler?
# Swaps in the pre-change index.ts, runs the one test file that imports it,
# then restores. Always restores, even on error.
$ErrorActionPreference = 'Stop'
$repo = 'c:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW'
$idx  = Join-Path $repo 'packages\server\src\index.ts'
$safe = Join-Path $env:TEMP 'index.ts.current'
$log  = Join-Path $env:TEMP 'ab-test.txt'

Copy-Item $idx $safe -Force
try {
  Push-Location $repo
  # 411533a added the handler, so its parent is the last state without it.
  git show '411533a^:packages/server/src/index.ts' | Out-File $idx -Encoding utf8
  Pop-Location
  $hasEmote = (Select-String -Path $idx -Pattern 'game:emote' | Measure-Object).Count
  Write-Output "swapped in pre-change index.ts (game:emote refs: $hasEmote, expect 0)"

  Push-Location (Join-Path $repo 'packages\server')
  & npx vitest run src/services/lobbyService.test.ts 2>&1 | Out-File $log -Encoding utf8
  Pop-Location
  $before = (Get-Content $log | Select-String -Pattern 'Tests  ' | Select-Object -Last 1).Line
  Write-Output "BEFORE my change -> $before"
}
finally {
  Copy-Item $safe $idx -Force
  $restored = (Select-String -Path $idx -Pattern 'game:emote' | Measure-Object).Count
  Write-Output "restored current index.ts (game:emote refs: $restored, expect 3)"
}

Push-Location (Join-Path $repo 'packages\server')
& npx vitest run src/services/lobbyService.test.ts 2>&1 | Out-File $log -Encoding utf8
Pop-Location
$after = (Get-Content $log | Select-String -Pattern 'Tests  ' | Select-Object -Last 1).Line
Write-Output "AFTER  my change -> $after"
