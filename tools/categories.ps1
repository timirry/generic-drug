$ErrorActionPreference = 'SilentlyContinue'
$root = 'c:\Users\zhang\CodeBuddy\11.27 genericdrug'
$depts = @{
  'oncology' = 'Oncology'
  'hematology' = 'Hematology'
  'nephrology' = 'Nephrology'
  'endocrinology' = 'Endocrinology'
  'gastroenterology' = 'Gastroenterology'
  'dermatology' = 'Dermatology'
  'neurology' = 'Neurology'
  'rheumatology' = 'Rheumatology'
  'infectiondept' = 'Infectious Disease'
}
$map = @{}
foreach ($slug in $depts.Keys) {
  $u = "https://www.laoslucius.com/$slug/"
  $r = Invoke-WebRequest -Uri $u -TimeoutSec 20 -UseBasicParsing
  $h = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
  $links = [regex]::Matches($h, 'href="/([a-z0-9-]+)/"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
  foreach ($l in $links) { if (-not $map.ContainsKey($l)) { $map[$l] = $depts[$slug] } }
  "mapped $slug -> $($map.Count)"
}
$json = $map | ConvertTo-Json -Depth 2
[IO.File]::WriteAllText("$root\tools\category_map.json", $json, (New-Object Text.UTF8Encoding $false))
"DONE map=$($map.Count)"
