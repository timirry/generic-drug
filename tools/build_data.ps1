$ErrorActionPreference = 'Stop'
$root = 'c:\Users\zhang\CodeBuddy\11.27 genericdrug'
$en = Get-Content "$root\tools\products_raw.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$cn = Get-Content "$root\tools\products_cn.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$cmap = Get-Content "$root\tools\category_map.json" -Raw -Encoding UTF8 | ConvertFrom-Json

function Norm([string]$s) {
  if (-not $s) { return '' }
  $s = $s.ToLower() -replace '\b(tablets?|capsules?|injection|oral solution|film coated|sustained release|dry powder|powder|gel|cream|patch|solution|suspension|granules|drops|spray|chewable|dispersible)\b', ''
  return ($s -replace '[^a-z0-9]', '')
}
function Dose([string]$s) {
  $m = [regex]::Match($s, '(?i)(\d+(?:\.\d+)?\s*(?:mg|mcg|g|ml|iu|units))')
  if ($m.Success) { return ($m.Groups[1].Value -replace '\s', '').ToLower() }
  return ''
}
function Slugify([string]$s) {
  if (-not $s) { return 'medicine' }
  $s = $s.ToLower() -replace '[^a-z0-9]+', '-' -replace '^-+|-+$', ''
  if (-not $s) { return 'medicine' }
  return $s
}
function Clean([string]$s) {
  if (-not $s) { return '' }
  $s = $s -replace '(?i)\bLucius\b', 'the manufacturer'
  $s = $s -replace '(?i)\bLuci[A-Za-z0-9]+\b', 'this medicine'
  $s = $s -replace '(?i)from\s*FDA\s*[,\uff0c]?\s*\d{4}\.\d{1,2}', ''
  $s = $s -replace '(?i)\bFDA\s*[,\uff0c]\s*\d{4}\.\d{1,2}', ''
  $s = $s -replace '\s+', ' '
  return $s.Trim()
}
function HasChinese([string]$s) { return ($s -match '[\u4e00-\u9fff]') }
function TranslateForm([string]$s) {
  if (-not $s) { return 'Tablets' }
  $s = $s.Trim()
  $map = @{
    '\u7247\u5242' = 'Tablets'
    '\u80f6\u56ca' = 'Capsules'
    '\u6ce8\u5c04\u7528|\u6ce8\u5c04\u5242' = 'Injection'
    '\u53e3\u670d\u6eb6\u6db2' = 'Oral solution'
    '\u9897\u7c92\u5242' = 'Granules'
    '\u5206\u6563\u7247' = 'Dispersible tablets'
    '\u7f13\u91ca\u7247' = 'Extended-release tablets'
    '\u5e72\u6df7\u60ac\u5242' = 'Dry suspension'
    '\u8f6f\u818f' = 'Ointment'
    '\u51dd\u80f6' = 'Gel'
    '\u8d34\u5242' = 'Patch'
    '\u6eb6\u7247' = 'Solution'
    '\u7c89\u5242' = 'Powder'
  }
  foreach ($k in $map.Keys) { if ($s -match $k) { return $map[$k] } }
  if ($s -match '[\u4e00-\u9fff]') { return 'Tablets' }
  return $s
}
function GuessCategory([string]$name) {
  $n = $name.ToLower()
  if ($n -match 'hiv|tenofovir|emtricitabine|bictegravir|dolutegravir|letermovir|sofosbuvir|velpatasvir|ledipasvir|ritonavir|lopinavir|darunavir|atazanavir|efavirenz|nevirapine|abacavir|lamivudine|entecavir|acyclovir|valacyclovir|ganciclovir|favipiravir|remdesivir|nirmatrelvir|oseltamivir|baloxavir|ribavirin') { return 'Antiviral' }
  if ($n -match 'tinib|zumab|mab|parib|lisib|raf|rectinib|tinib|azole|mustine|platin|taxel|tecan|mitomycin| hydroxyurea|lenalidomide|pomalidomide|bortezomib|carfilzomib|daratumumab|venetoclax|olaparib|niraparib|rucaparib|abiraterone|enzalutamide|apalutamide|anastrozole|letrozole|exemestane|tamoxifen|fulvestrant|everolimus|temsirolimus|sirolimus') { return 'Oncology' }
  if ($n -match 'sartan|pril|amlodipine|nifedipine|diltiazem|verapamil|bisoprolol|metoprolol|carvedilol|atorvastatin|rosuvastatin|simvastatin|ezetimibe|clopidogrel|ticagrelor|prasugrel|rivaroxaban|apixaban|dabigatran|edoxaban|warfarin|ambrisentan|bosentan|macitentan|sildenafil|tadalafil|vardenafil|diuretic|furosemide|spironolactone') { return 'Cardiovascular' }
  if ($n -match 'metformin|sitagliptin|vildagliptin|linagliptin|dapagliflozin|empagliflozin|canagliflozin|liraglutide|semaglutide|insulin|pioglitazone|gliclazide|glimepiride|levothyroxine|methimazole|orlistat|orforglipron|tirzepatide') { return 'Metabolic & Endocrine' }
  if ($n -match 'infliximab|adalimumab|etanercept|tocilizumab|ustekinumab|secukinumab|baricitinib|tofacitinib|upadacitinib|methotrexate|leflunomide|hydroxychloroquine|mycophenolate|tacrolimus|cyclosporine|prednisone|dexamethasone|methylprednisolone|fingolimod|dimethoxy|teriflunomide|ocrelizumab|natalizumab') { return 'Immunology' }
  if ($n -match 'alzheimer|donepezil|rivastigmine|galantamine|memantine|levodopa|pramipexole|ropinirole|selegiline|rasagiline|gabapentin|pregabalin|carbamazepine|phenytoin|valproate|lamotrigine|topiramate|levetiracetam|lacosamide|zenzamidate|cenobamate|sertraline|fluoxetine|paroxetine|citalopram|escitalopram|venlafaxine|duloxetine|bupropion|mirtazapine|trazodone|buspirone|quetiapine|olanzapine|risperidone|aripiprazole|haloperidol|clozapine|zolpidem|lemborexant|suvorexant|modafinil') { return 'Neurology & Mental Health' }
  if ($n -match 'omeprazole|pantoprazole|esomeprazole|lansoprazole|rabeprazole|domperidone|metoclopramide|ondansetron|loperamide|mesalazine|sulfasalazine|aderbasib| Ursodeoxycholic|ursodiol|febuxostat|allopurinol|colchicine|tamsulosin|silodosin|finasteride|dutasteride|sildenafil|vardenafil') { return 'Gastro & Urinary' }
  return 'General Medicine'
}

$products = New-Object System.Collections.ArrayList
$usedKeys = @{}
$usedSlugs = @{}
$idx = 0

foreach ($p in $en) {
  $name = Clean $p.name
  $name = $name -replace '\s*\([^)]*\)', ''
  $name = ($name -replace '\s+', ' ').Trim()
  if (-not $name) { continue }
  $dose = Dose ($p.specs + ' ' + $p.name)
  $key = (Norm $name) + '|' + $dose
  if ($usedKeys.ContainsKey($key)) { continue }
  $usedKeys[$key] = $true
  $slug = Slugify ($name + ' ' + $dose)
  if ($usedSlugs.ContainsKey($slug)) { $idx++; $slug = "$slug-$idx" }
  $usedSlugs[$slug] = $true
  $cat = 'General Medicine'
  if ($cmap -and $cmap.PSObject.Properties.Name -contains $p.slug) { $cat = $cmap.($p.slug) }
  $sections = @()
  foreach ($s in $p.sections) {
    $t = Clean $s.text
    $h = Clean $s.heading
    if ($t.Length -gt 8 -and -not (HasChinese $t) -and -not (HasChinese $h)) { $sections += [pscustomobject]@{ heading = $h; text = $t } }
  }
  $ind = Clean $p.indications
  if ((HasChinese $ind) -or $ind.Length -lt 15) { $ind = "Uses and dosing depend on the individual patient. Consult a licensed clinician for approved indications and directions." }
  [void]$products.Add([pscustomobject]@{
    slug = $slug
    name = $name
    generic = $name
    strength = if ($dose) { $dose } else { Clean $p.specs }
    dosageForm = TranslateForm $p.dosageForm
    category = $cat
    indications = $ind
    intro = Clean $p.intro
    sections = $sections
    source = "en"
  })
}

foreach ($p in $cn) {
  $name = Clean $p.enName
  if (-not $name) { continue }
  $name = $name -replace '(?i)\b(tablets?|capsules?|injection|oral solution|granules|powder|gel|cream)\b', ''
  $name = ($name -replace '\s+', ' ').Trim()
  $name = $name -replace '(?i)\bSuninitib\b', 'Sunitinib'
  if ($name.Length -lt 3) { continue }
  $dose = Dose ($p.specs + ' ' + $p.enName)
  $key = (Norm $name) + '|' + $dose
  if ($usedKeys.ContainsKey($key)) { continue }
  $usedKeys[$key] = $true
  $slug = Slugify ($name + ' ' + $dose)
  if ($usedSlugs.ContainsKey($slug)) { $idx++; $slug = "$slug-$idx" }
  $usedSlugs[$slug] = $true
  $form = TranslateForm $p.dosageForm
  $strength = if ($dose) { $dose } else { Clean $p.specs }
  $sentence = "$name is a generic medicine supplied as $form ($strength). Medicine information should always be reviewed by a qualified healthcare professional before use."
  [void]$products.Add([pscustomobject]@{
    slug = $slug
    name = $name
    generic = $name
    strength = $strength
    dosageForm = $form
    category = GuessCategory $name
    indications = "Uses and dosing depend on the individual patient. Consult a licensed clinician for approved indications and directions."
    intro = $sentence
    sections = @()
    source = "cn"
  })
}

if (-not (Test-Path "$root\data")) { New-Item -ItemType Directory -Path "$root\data" | Out-Null }
$json = $products | ConvertTo-Json -Depth 6
[IO.File]::WriteAllText("$root\data\products.json", $json, (New-Object Text.UTF8Encoding $false))
"TOTAL=$($products.Count)"
$products | Group-Object category | ForEach-Object { "$($_.Name): $($_.Count)" }
