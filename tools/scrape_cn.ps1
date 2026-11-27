$ErrorActionPreference = 'SilentlyContinue'
$root = 'c:\Users\zhang\CodeBuddy\11.27 genericdrug'
$list = [IO.File]::ReadAllText("$root\raw_list.html")
$links = [regex]::Matches($list, 'href="(/a/[a-z0-9/]+/\d{4}/\d{4}/\d+\.html)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
"LINKS=$($links.Count)"

function Decode([string]$s) {
  if (-not $s) { return '' }
  $s = [Net.WebUtility]::HtmlDecode($s)
  $s = $s.Replace([char]0x00A0, ' ')
  return ($s -replace '\s+', ' ').Trim()
}
function GetPart([string]$h, [string]$pattern) {
  $m = [regex]::Match($h, $pattern, 'Singleline,IgnoreCase')
  if ($m.Success) { return $m.Groups[1].Value } else { return '' }
}

$products = New-Object System.Collections.ArrayList
$i = 0
foreach ($p in $links) {
  $i++
  try {
    $r = Invoke-WebRequest -Uri ("http://www.luciusmed.com" + $p) -TimeoutSec 20 -UseBasicParsing
    $h = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    $title = Decode (GetPart $h '<div id="titleBox"[^>]*>(.*?)</div>')
    $common = Decode (GetPart $h 'id="commonBox"[^>]*>(.*?)</span>')
    $specs = Decode (GetPart $h 'id="specsBox"[^>]*>(.*?)</span>')
    $dosage = Decode (GetPart $h 'id="dosageBox"[^>]*>(.*?)</span>')
    $packing = Decode (GetPart $h 'id="packingBox"[^>]*>(.*?)</span>')
    $detail = GetPart $h '(?is)<div id="detailBox"[^>]*>(.*?)</div>'
    $text = $detail -replace '(?is)<script.*?</script>', ' '
    $text = $text -replace '(?s)<[^>]+>', ' '
    $text = Decode $text
    $enRaw = Decode (GetPart $text '(?<=\u82f1\u6587\u540d\u79f0)\s*[:\uff1a]\s*(.*?)\s+\u836f\u54c1\u6279\u51c6\u6587\u53f7')
    if (-not $enRaw) { $enRaw = Decode (GetPart $text '(?<=\u82f1\u6587\u540d\u79f0)\s*[:\uff1a]\s*([A-Za-z][A-Za-z0-9\s\-/]{2,60})') }
    $enRaw = $enRaw -replace '^([A-Za-z])\s+', '$1'
    $enRaw = $enRaw -replace '\s+', ' '
    [void]$products.Add([pscustomobject]@{
      cnTitle = $title
      cnName = $common
      enName = $enRaw
      specs = $specs
      dosageForm = $dosage
      packing = $packing
      source = ("http://www.luciusmed.com" + $p)
    })
    if ($i % 25 -eq 0) { "fetched $i / $($links.Count)" }
  } catch { if ($i -le 3) { "ERR $i $($_.Exception.Message)" } }
}
$json = $products | ConvertTo-Json -Depth 4
[IO.File]::WriteAllText("$root\tools\products_cn.json", $json, (New-Object Text.UTF8Encoding $false))
"DONE products=$($products.Count)"
