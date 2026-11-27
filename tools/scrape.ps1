$ErrorActionPreference = 'SilentlyContinue'
$root = 'c:\Users\zhang\CodeBuddy\11.27 genericdrug'
$urls = [IO.File]::ReadAllLines("$root\source_urls.txt") | Where-Object { $_ -match '^https://www\.laoslucius\.com/[a-z0-9-]+/$' } | Sort-Object -Unique
"URLS=$($urls.Count)"

function Decode([string]$s) {
  if (-not $s) { return '' }
  $s = [Net.WebUtility]::HtmlDecode($s)
  $s = $s.Replace([char]0x00A0, ' ')
  return ($s -replace '\s+', ' ').Trim()
}
function StripTags([string]$s) {
  if (-not $s) { return '' }
  $s = $s -replace '(?is)<script.*?</script>', ' '
  $s = $s -replace '(?is)<style.*?</style>', ' '
  $s = $s -replace '(?s)<[^>]+>', ' '
  return Decode $s
}
function GetPart([string]$h, [string]$pattern) {
  $m = [regex]::Match($h, $pattern, 'Singleline,IgnoreCase')
  if ($m.Success) { return $m.Groups[1].Value } else { return '' }
}

$products = New-Object System.Collections.ArrayList
$i = 0
foreach ($u in $urls) {
  $i++
  try {
    $r = Invoke-WebRequest -Uri $u -TimeoutSec 20 -UseBasicParsing
    $h = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    if ($h -notmatch '<div class="yaopt">') { continue }
    $slug = ([uri]$u).AbsolutePath.Trim('/')
    $titleRaw = GetPart $h '<div class="yaopt">\s*<h1>(.*?)</h1>'
    $name = StripTags $titleRaw
    $name = ($name -replace '\s*\(Luci[^)]*\)', '' -replace '\s*\(lucius[^)]*\)', '').Trim()
    $alias = StripTags (GetPart $h '<span>Another Name</span>(.*?)</p>')
    $indications = StripTags (GetPart $h '<span>Indications</span>\s*</p>\s*<p>(.*?)</p>')
    if (-not $indications) { $indications = StripTags (GetPart $h '<span>Indications</span>(.*?)</p>') }
    $specsBlock = GetPart $h '<span>Specs</span>\s*</p>\s*<ul>(.*?)</ul>'
    $specs = StripTags $specsBlock
    $dosage = StripTags (GetPart $h '<b>Dosage form:</b>(.*?)</p>')
    $intro = StripTags (GetPart $h '<div class="wwlbtza">Introduction of .*?</div>\s*<p>(.*?)</p>')
    $instructionsBlock = GetPart $h '<div class="wwlbtza">Instructions of .*?</div>(.*?)</div>'
    $sections = New-Object System.Collections.ArrayList
    if ($instructionsBlock) {
      foreach ($m in [regex]::Matches($instructionsBlock, '(?is)<h[23][^>]*>(.*?)</h[23]>\s*(.*?)(?=<h[23][^>]*>|$)')) {
        $heading = StripTags $m.Groups[1].Value
        $text = StripTags $m.Groups[2].Value
        if ($heading -and $text -and $heading -notmatch 'Lucius|Certificate|Test Report|Approval') {
          [void]$sections.Add([pscustomobject]@{ heading = $heading; text = $text })
        }
      }
    }
    [void]$products.Add([pscustomobject]@{
      slug = $slug
      name = $name
      alias = $alias
      generic = ($alias -split ',')[0].Trim()
      indications = $indications
      specs = $specs
      dosageForm = $dosage
      intro = $intro
      sections = $sections.ToArray()
      source = $u
    })
    if ($i % 25 -eq 0) { "fetched $i / $($urls.Count), products=$($products.Count)" }
  } catch { }
}

$json = $products | ConvertTo-Json -Depth 6
[IO.File]::WriteAllText("$root\tools\products_raw.json", $json, (New-Object Text.UTF8Encoding $false))
"DONE products=$($products.Count)"
