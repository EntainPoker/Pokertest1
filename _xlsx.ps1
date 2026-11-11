Add-Type -AssemblyName System.IO.Compression.FileSystem
$src = "C:\Users\Lloyd.Watts2\Downloads\CommonTC.xlsx"
$out = "C:\Users\Lloyd.Watts2\OneDrive - Entain Group\Desktop\PartyPoker NEW\_commontc"
New-Item -ItemType Directory -Force -Path $out | Out-Null
$zip = [System.IO.Compression.ZipFile]::OpenRead($src)
function ReadEntry($name) {
  $e = $zip.Entries | Where-Object { $_.FullName -eq $name }
  if (-not $e) { return $null }
  $sr = New-Object System.IO.StreamReader($e.Open())
  $t = $sr.ReadToEnd(); $sr.Close(); return [xml]$t
}
$ss = ReadEntry "xl/sharedStrings.xml"
$strings = @()
foreach ($si in $ss.sst.si) {
  if ($si.t) { $v = if ($si.t -is [string]) { $si.t } else { $si.t.'#text' } }
  else { $v = ($si.r | ForEach-Object { if ($_.t -is [string]) { $_.t } else { $_.t.'#text' } }) -join '' }
  $strings += $v
}
$wb = ReadEntry "xl/workbook.xml"
$rels = ReadEntry "xl/_rels/workbook.xml.rels"
foreach ($s in $wb.workbook.sheets.sheet) {
  $rid = $s.GetAttribute("id", "http://schemas.openxmlformats.org/officeDocument/2006/relationships")
  $target = ($rels.Relationships.Relationship | Where-Object { $_.Id -eq $rid }).Target
  $sx = ReadEntry ("xl/" + $target.TrimStart('/').Replace('xl/', ''))
  $lines = @()
  foreach ($row in $sx.worksheet.sheetData.row) {
    $cells = @{}; $max = 0
    foreach ($c in $row.c) {
      $col = ($c.r -replace '\d', ''); $n = 0
      foreach ($ch in $col.ToCharArray()) { $n = $n * 26 + ([int]$ch - 64) }
      $val = $c.v
      if ($c.t -eq 's' -and $val -ne $null) { $val = $strings[[int]$val] }
      elseif ($c.t -eq 'inlineStr') { $val = $c.is.t }
      $cells[$n] = ("" + $val) -replace "`r?`n", ' / '
      if ($n -gt $max) { $max = $n }
    }
    $lines += ((1..$max | ForEach-Object { $cells[$_] }) -join "`t")
  }
  $file = Join-Path $out (($s.name -replace '[^\w\-]', '_') + ".tsv")
  [System.IO.File]::WriteAllLines($file, $lines, (New-Object System.Text.UTF8Encoding($false)))
  "{0} -> {1} rows" -f $s.name, $lines.Count
}
$zip.Dispose()
