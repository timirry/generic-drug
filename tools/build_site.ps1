$ErrorActionPreference = 'Stop'
$root = 'c:\Users\zhang\CodeBuddy\11.27 genericdrug'
$site = 'https://genericdrug.world'
$siteName = 'GenericDrug.World'
$email = 'info@genericdrug.world'
$products = Get-Content "$root\data\products.json" -Raw -Encoding UTF8 | ConvertFrom-Json

function Esc([string]$s) { if (-not $s) { return '' }; return [Net.WebUtility]::HtmlEncode($s) }
function Slug([string]$s) { $s = $s.ToLower() -replace '[^a-z0-9]+', '-' -replace '^-+|-+$', ''; if (-not $s) { return 'general' }; return $s }
function Cut([string]$s, [int]$n) { if (-not $s) { return '' }; if ($s.Length -le $n) { return $s }; return ($s.Substring(0, $n - 1).TrimEnd() + '...') }
function Save([string]$rel, [string]$html) {
  $full = Join-Path $root $rel
  $dir = Split-Path $full -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  [IO.File]::WriteAllText($full, $html, (New-Object Text.UTF8Encoding $false))
}
function Ld([object]$o) { return ($o | ConvertTo-Json -Depth 10 -Compress) }

$categories = @($products | Group-Object category | Sort-Object Count -Descending | ForEach-Object {
  [pscustomobject]@{ name = $_.Name; slug = (Slug $_.Name); count = $_.Count }
})
$catBySlug = @{}
foreach ($c in $categories) { $catBySlug[$c.slug] = $c.name }
$icons = @('+', 'o', 'v', 'x', '~', '*', '!', '#', '@', '^', '&', '%')

function Head([string]$title, [string]$desc, [string]$canonical, [string]$ld, [string]$active) {
  $nav = @(
    @{ label = 'Home'; href = '/'; key = 'home' },
    @{ label = 'Drug Library'; href = '/drugs/'; key = 'drugs' },
    @{ label = 'Guides'; href = '/guides/'; key = 'guides' },
    @{ label = 'About'; href = '/about.html'; key = 'about' },
    @{ label = 'Contact'; href = '/contact.html'; key = 'contact' }
  )
  $navHtml = ''
  foreach ($n in $nav) {
    $cur = ''
    if ($n.key -eq $active) { $cur = ' aria-current="page"' }
    $navHtml += '<a href="' + $n.href + '"' + $cur + '>' + $n.label + '</a>'
  }
  $ldScript = ''
  if ($ld) { $ldScript = '<script type="application/ld+json">' + $ld + '</script>' }
  return @"
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$title</title>
<meta name="description" content="$(Esc $desc)">
<meta name="robots" content="index, follow, max-snippet:-1, max-image-preview:large">
<link rel="canonical" href="$site$canonical">
<meta property="og:type" content="website">
<meta property="og:site_name" content="$siteName">
<meta property="og:title" content="$(Esc $title)">
<meta property="og:description" content="$(Esc $desc)">
<meta property="og:url" content="$site$canonical">
<meta property="og:locale" content="en_US">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="$(Esc $title)">
<meta name="twitter:description" content="$(Esc $desc)">
<meta name="theme-color" content="#0b6b6b">
<link rel="icon" href="/assets/favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="/assets/css/style.css">
<script src="/assets/js/main.js" defer></script>
$ldScript
</head>
<body>
<header class="site-header">
  <div class="wrap header-inner">
    <a class="brand" href="/" aria-label="$siteName home"><span class="brand-mark">+</span>Generic<span>Drug.World</span></a>
    <button class="menu-toggle" aria-label="Toggle navigation" aria-expanded="false">&#9776;</button>
    <nav class="nav" aria-label="Main navigation">$navHtml<a class="nav-cta" href="/contact.html">Get in touch</a></nav>
  </div>
</header>
"@
}

function Footer() {
  return @"
<footer class="site-footer">
  <div class="wrap">
    <div class="footer-grid">
      <div>
        <h3>About this project</h3>
        <p class="small">$siteName is an independent, non-commercial information project. We publish free reference material about generic medicines so that patients and caregivers can ask better questions.</p>
        <div class="disclaimer-box">We do not sell medicines, do not provide prescriptions, and do not offer personal medical advice. Always consult a licensed healthcare professional.</div>
      </div>
      <div>
        <h3>Explore</h3>
        <ul>
          <li><a href="/drugs/">Drug library</a></li>
          <li><a href="/guides/">Patient guides</a></li>
          <li><a href="/about.html">Our mission</a></li>
          <li><a href="/contact.html">Contact</a></li>
        </ul>
      </div>
      <div>
        <h3>Important</h3>
        <ul>
          <li><a href="/disclaimer.html">Medical disclaimer</a></li>
          <li><a href="/privacy.html">Privacy policy</a></li>
          <li><a href="/contact.html#corrections">Report a correction</a></li>
        </ul>
      </div>
    </div>
    <div class="footer-note">&copy; <span id="year">2026</span> $siteName. Information published for educational purposes only. &middot; <a href="/sitemap.xml">Sitemap</a></div>
  </div>
</footer>
</body>
</html>
"@
}

$ldSite = Ld @{
  '@context' = 'https://schema.org'
  '@type' = 'WebSite'
  name = $siteName
  url = $site + '/'
  description = 'Independent, free educational information about generic medicines.'
  inLanguage = 'en'
  publisher = @{ '@type' = 'Organization'; name = $siteName; url = $site }
  potentialAction = @{
    '@type' = 'SearchAction'
    target = $site + '/drugs/?q={search_term_string}'
    'query-input' = 'required name=search_term_string'
  }
}

# ---------------- Home ----------------
$catCards = ''
for ($i = 0; $i -lt $categories.Count; $i++) {
  $c = $categories[$i]
  $icon = $icons[$i % $icons.Length]
  $catCards += @"
<a class="card" href="/categories/$($c.slug)/">
  <div class="card-icon">$icon</div>
  <h3>$(Esc $c.name)</h3>
  <p>Browse $($c.count) medicine reference pages in this therapeutic area.</p>
  <span class="card-meta">View category &rarr;</span>
</a>
"@
}
$featured = @($products | Select-Object -First 6)
$featuredCards = ''
foreach ($p in $featured) {
  $featuredCards += '<a class="med-item" href="/drugs/' + $p.slug + '.html"><span class="tag">' + (Esc $p.category) + '</span><strong>' + (Esc $p.name) + '</strong><small>' + (Esc $p.strength) + ' &middot; ' + (Esc $p.dosageForm) + '</small></a>'
}
$homeDesc = 'Free, independent reference library covering ' + $products.Count + ' generic medicines, with clear information on strength, dosage form and safe use.'
$homeHtml = (Head "$siteName | Free Generic Medicine Information" $homeDesc '/' $ldSite 'home') + @"
<main>
  <section class="hero">
    <div class="wrap hero-inner">
      <div>
        <div class="eyebrow"><span class="dot"></span> Independent health information</div>
        <h1>Clear information about generic medicines, for everyone.</h1>
        <p class="hero-lead">An open educational library that helps patients and caregivers understand medicine names, strengths and safe use questions before speaking with a clinician.</p>
        <form class="search-box" id="hero-search-form" role="search">
          <label class="sr-only" for="hero-search">Search medicines</label>
          <input id="hero-search" type="search" placeholder="Search by medicine name, e.g. metformin" autocomplete="off">
          <button class="btn btn-primary" type="submit">Search</button>
        </form>
        <p class="hero-note">Free to read. No registration. No product sales.</p>
      </div>
      <aside class="hero-card" aria-label="Library at a glance">
        <h3>The library at a glance</h3>
        <div class="stat-row"><div><strong>$($products.Count)</strong><span>Medicine reference pages</span></div><div><strong>$($categories.Count)</strong><span>Therapeutic areas</span></div></div>
        <div class="stat-row"><div><strong>6</strong><span>Patient guides</span></div><div><strong>100%</strong><span>Free to access</span></div></div>
        <div class="hero-badge">Every page includes a medical disclaimer and encourages consultation with a licensed professional.</div>
      </aside>
    </div>
  </section>

  <section class="section">
    <div class="wrap">
      <div class="section-head">
        <div><div class="kicker">Browse by category</div><h2>Find information by therapeutic area</h2></div>
        <p>Organised, straightforward pages that group medicines by the conditions they are commonly associated with.</p>
      </div>
      <div class="grid cols-4">$catCards</div>
    </div>
  </section>

  <section class="section alt">
    <div class="wrap">
      <div class="section-head">
        <div><div class="kicker">Recently added</div><h2>Popular medicine pages</h2></div>
        <p><a href="/drugs/">Browse the complete drug library &rarr;</a></p>
      </div>
      <div class="med-list">$featuredCards</div>
    </div>
  </section>

  <section class="section">
    <div class="wrap">
      <div class="section-head">
        <div><div class="kicker">Patient guides</div><h2>Understand the basics</h2></div>
        <p><a href="/guides/">Read all guides &rarr;</a></p>
      </div>
      <div class="grid cols-3">
        <a class="guide-card" href="/guides/what-are-generic-medicines/"><time>Guide</time><h3>What are generic medicines?</h3><p>How generic medicines are defined, approved and monitored.</p></a>
        <a class="guide-card" href="/guides/how-to-read-a-medicine-label/"><time>Guide</time><h3>How to read a medicine label</h3><p>A practical walkthrough of names, strengths and expiry dates.</p></a>
        <a class="guide-card" href="/guides/questions-to-ask-your-doctor/"><time>Guide</time><h3>Questions to ask your doctor</h3><p>Useful prompts for safer, more informed conversations.</p></a>
      </div>
    </div>
  </section>

  <section class="section alt">
    <div class="wrap">
      <div class="cta">
        <div><h2>Questions about a page?</h2><p>Report a correction or ask about our editorial approach. We reply to content-related messages.</p></div>
        <a class="btn" href="/contact.html">Contact the team</a>
      </div>
    </div>
  </section>
</main>
"@ + (Footer)
Save 'index.html' $homeHtml

# ---------------- Drug library ----------------
$allItems = ''
foreach ($p in $products) {
  $allItems += '<a class="med-item" data-category="' + (Esc $p.category) + '" href="/drugs/' + $p.slug + '.html"><span class="tag">' + (Esc $p.category) + '</span><strong>' + (Esc $p.name) + '</strong><small>' + (Esc $p.strength) + ' &middot; ' + (Esc $p.dosageForm) + '</small></a>'
}
$chipHtml = '<button class="chip active" data-category="All">All medicines</button>'
foreach ($c in $categories) { $chipHtml += '<button class="chip" data-category="' + (Esc $c.name) + '">' + (Esc $c.name) + ' (' + $c.count + ')</button>' }
$ldLibrary = Ld @{ '@context' = 'https://schema.org'; '@type' = 'CollectionPage'; name = 'Drug Library'; url = $site + '/drugs/'; numberOfItems = $products.Count }
$libHtml = (Head 'Drug Library | Browse Generic Medicines' ('Search and browse ' + $products.Count + ' generic medicine reference pages by name, strength and therapeutic category.') '/drugs/' $ldLibrary 'drugs') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span>Drug Library</div>
      <h1>Drug Library</h1>
      <p class="lead">Browse $($products.Count) medicine reference pages. Use the search box or filter by therapeutic area.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap">
      <div class="filters">
        <input class="search-inline" id="medicine-search" type="search" placeholder="Search medicine name or strength" aria-label="Search medicines">
      </div>
      <div class="filters">$chipHtml</div>
      <p class="count" id="result-count">$($products.Count) medicines shown</p>
      <div class="med-list" id="medicine-list">$allItems</div>
      <div class="callout"><strong>Note:</strong> A listing here does not mean a medicine is approved for use in your country. Treatment decisions must be made with a qualified healthcare professional.</div>
    </div>
  </section>
</main>
"@ + (Footer)
Save 'drugs/index.html' $libHtml

# ---------------- Categories ----------------
foreach ($c in $categories) {
  $items = @($products | Where-Object { $_.category -eq $c.name })
  $list = ''
  foreach ($p in $items) {
    $list += '<a class="med-item" href="/drugs/' + $p.slug + '.html"><span class="tag">' + (Esc $p.strength) + '</span><strong>' + (Esc $p.name) + '</strong><small>' + (Esc $p.dosageForm) + '</small></a>'
  }
  $cdesc = 'Browse ' + $c.count + ' generic medicine reference pages in ' + $c.name + '. Free educational information.'
  $ldCat = Ld @{
    '@context' = 'https://schema.org'
    '@type' = 'CollectionPage'
    name = $c.name
    description = $cdesc
    url = $site + '/categories/' + $c.slug + '/'
    numberOfItems = $c.count
    breadcrumb = @{ '@type' = 'BreadcrumbList'; itemListElement = @(
      @{ '@type' = 'ListItem'; position = 1; name = 'Home'; item = $site + '/' },
      @{ '@type' = 'ListItem'; position = 2; name = 'Drug Library'; item = $site + '/drugs/' },
      @{ '@type' = 'ListItem'; position = 3; name = $c.name; item = $site + '/categories/' + $c.slug + '/' }
    ) }
  }
  $html = (Head ($c.name + ' Medicines | ' + $siteName) $cdesc ('/categories/' + $c.slug + '/') $ldCat 'drugs') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span><a href="/drugs/">Drug Library</a><span>/</span>$(Esc $c.name)</div>
      <h1>$(Esc $c.name)</h1>
      <p class="lead">$($c.count) medicine reference pages. Select a medicine for strength, form and usage information.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap">
      <div class="med-list">$list</div>
      <div class="callout"><strong>Safety first:</strong> Information on these pages is educational only and is not a substitute for professional medical advice.</div>
    </div>
  </section>
</main>
"@ + (Footer)
  Save ('categories/' + $c.slug + '/index.html') $html
}

# ---------------- Medicine detail pages ----------------
foreach ($p in $products) {
  $desc = Cut ($p.name + ' ' + $p.strength + ' - ' + $p.indications) 155
  $sectionsHtml = ''
  foreach ($s in $p.sections) {
    $sectionsHtml += '<h2>' + (Esc $s.heading) + '</h2><p>' + (Esc $s.text) + '</p>'
  }
  if (-not $sectionsHtml) {
    $sectionsHtml = '<h2>How this information is presented</h2><p>Each page in the library focuses on the medicine name, strength and dosage form. Detailed dosing and safety information should come from the official product leaflet and your treating clinician.</p>'
  }
  $related = @($products | Where-Object { $_.category -eq $p.category -and $_.slug -ne $p.slug } | Select-Object -First 5)
  $relatedHtml = ''
  foreach ($r in $related) { $relatedHtml += '<li><a href="/drugs/' + $r.slug + '.html">' + (Esc $r.name) + '</a><span>' + (Esc $r.strength) + ' &middot; ' + (Esc $r.dosageForm) + '</span></li>' }
  $catSlug = (Slug $p.category)
  $ldDrug = Ld @{
    '@context' = 'https://schema.org'
    '@type' = 'MedicalWebPage'
    name = $p.name + ' ' + $p.strength
    description = $desc
    url = $site + '/drugs/' + $p.slug + '.html'
    inLanguage = 'en'
    lastReviewed = '2026-11-27'
    about = @{
      '@type' = 'Drug'
      name = $p.name
      genericName = $p.generic
      dosageForm = $p.dosageForm
      strength = $p.strength
    }
    breadcrumb = @{ '@type' = 'BreadcrumbList'; itemListElement = @(
      @{ '@type' = 'ListItem'; position = 1; name = 'Home'; item = $site + '/' },
      @{ '@type' = 'ListItem'; position = 2; name = 'Drug Library'; item = $site + '/drugs/' },
      @{ '@type' = 'ListItem'; position = 3; name = $p.category; item = $site + '/categories/' + $catSlug + '/' },
      @{ '@type' = 'ListItem'; position = 4; name = $p.name; item = $site + '/drugs/' + $p.slug + '.html' }
    ) }
  }
  $html = (Head ($p.name + ' ' + $p.strength + ' | ' + $siteName) $desc ('/drugs/' + $p.slug + '.html') $ldDrug 'drugs') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span><a href="/drugs/">Drug Library</a><span>/</span><a href="/categories/$catSlug/">$(Esc $p.category)</a><span>/</span>$(Esc $p.name)</div>
      <h1>$(Esc $p.name) <span class="muted">$(Esc $p.strength)</span></h1>
      <p class="lead">$(Esc (Cut $p.indications 220))</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap detail-layout">
      <article class="content">
        <div class="fact-grid">
          <div class="fact"><span>Generic name</span><strong>$(Esc $p.generic)</strong></div>
          <div class="fact"><span>Strength</span><strong>$(Esc $p.strength)</strong></div>
          <div class="fact"><span>Dosage form</span><strong>$(Esc $p.dosageForm)</strong></div>
          <div class="fact"><span>Category</span><strong><a href="/categories/$catSlug/">$(Esc $p.category)</a></strong></div>
        </div>
        <h2>Overview</h2>
        <p>$(Esc $p.intro)</p>
        <h2>Indications and use</h2>
        <p>$(Esc $p.indications)</p>
        $sectionsHtml
        <div class="callout warn"><strong>Important safety information:</strong> This page is for education only. It is not a prescription, dosage instruction or recommendation. Medicines should be used only under the guidance of a licensed healthcare professional, and local regulatory status may differ.</div>
        <div class="related">
          <h2>Related medicines</h2>
          <div class="med-list">$relatedHtml</div>
        </div>
      </article>
      <aside class="sidebar">
        <h3>At a glance</h3>
        <ul>
          <li>Name<span>$(Esc $p.name)</span></li>
          <li>Strength<span>$(Esc $p.strength)</span></li>
          <li>Form<span>$(Esc $p.dosageForm)</span></li>
          <li>Category<span>$(Esc $p.category)</span></li>
        </ul>
        <p class="small muted" style="margin-top:18px">Last reviewed 27 November 2026.</p>
        <a class="btn btn-ghost" style="width:100%;margin-top:12px" href="/contact.html#corrections">Suggest a correction</a>
      </aside>
    </div>
  </section>
</main>
"@ + (Footer)
  Save ('drugs/' + $p.slug + '.html') $html
}

# ---------------- Guides ----------------
$guides = @(
  @{ slug = 'what-are-generic-medicines'; title = 'What Are Generic Medicines?'; desc = 'A plain-language explanation of generic medicines, how they are evaluated, and why they matter to patients.'; sections = @(
    @{ h = 'The basic idea'; p = @('A generic medicine is a product that contains the same active ingredient as an already authorised reference medicine. It is designed to be interchangeable in clinical practice, which means patients can often access the same therapeutic effect at a lower cost.') },
    @{ h = 'What "same" means'; p = @('Regulators generally require the generic product to contain the same active ingredient, strength, dosage form and route of administration as the reference product. Inactive ingredients may differ, and those differences are usually not clinically meaningful for most patients.') },
    @{ h = 'Why access matters'; p = @('When proven treatment options become more affordable, adherence often improves. This is especially important for long-term therapies, where cost can otherwise interrupt treatment.') },
    @{ h = 'Questions to keep in mind'; p = @('Always confirm that a product is authorised in your jurisdiction, check the expiry date, and ask a pharmacist to explain any difference you notice in appearance or packaging.') }
  ) },
  @{ slug = 'how-to-read-a-medicine-label'; title = 'How to Read a Medicine Label'; desc = 'Learn how to identify the active ingredient, strength, dosage form and expiry date on a medicine label.'; sections = @(
    @{ h = 'Start with the active ingredient'; p = @('Product names can be confusing. The active ingredient is the part that produces the therapeutic effect. Look for it near the top of the label or in the ingredients list, rather than relying on a brand name.') },
    @{ h = 'Check the strength and unit'; p = @('Strengths are usually expressed in milligrams (mg), micrograms (mcg) or units. Two products with the same name can have different strengths, so never assume that two boxes are interchangeable.') },
    @{ h = 'Understand the form'; p = @('Tablets, capsules, extended-release formulations and injections are not interchangeable without professional guidance. The dosage form affects how quickly and how long a medicine works.') },
    @{ h = 'Expiry and storage'; p = @('Check the expiry date before use. Store medicines as directed on the packaging, typically in a cool, dry place away from direct sunlight and out of reach of children.') }
  ) },
  @{ slug = 'understanding-quality-standards'; title = 'Understanding Quality Standards'; desc = 'An introduction to manufacturing standards, bioequivalence and why independent product information matters.'; sections = @(
    @{ h = 'Good manufacturing practice'; p = @('Medicines should be produced under Good Manufacturing Practice (GMP), a system that covers facilities, equipment, training, documentation and quality control. GMP helps reduce the risk of contamination and batch-to-batch variation.') },
    @{ h = 'Bioequivalence in plain language'; p = @('Bioequivalence studies compare how the body absorbs two products. When products are bioequivalent, they are expected to deliver comparable exposure to the active ingredient under the conditions studied.') },
    @{ h = 'Why documentation matters'; p = @('Batch records, laboratory testing and regulatory approvals are part of the evidence chain. Patients are entitled to ask pharmacists which authority has authorised a product and where it was manufactured.') },
    @{ h = 'Be cautious online'; p = @('Unverified websites may sell products with unclear origins. Check regulatory databases, look for clear contact information, and be wary of offers that seem unusually cheap.') }
  ) },
  @{ slug = 'questions-to-ask-your-doctor'; title = 'Questions to Ask Your Doctor'; desc = 'A practical checklist of questions to ask before starting or changing a medicine.'; sections = @(
    @{ h = 'Before starting'; p = @('Ask what the medicine is for, how it works, how long treatment usually lasts, and what alternatives exist. Understanding the goal of treatment makes it easier to recognise whether it is helping.') },
    @{ h = 'About side effects'; p = @('Ask which side effects are common, which are serious, and what you should do if they occur. Clarify whether any symptoms require stopping the medicine immediately.') },
    @{ h = 'About interactions'; p = @('Bring a complete list of prescription medicines, over-the-counter products and supplements. Ask whether any combinations should be avoided, including with food or alcohol.') },
    @{ h = 'About follow-up'; p = @('Ask when you should be reviewed, what tests may be needed, and how to contact the clinic if concerns arise between appointments.') }
  ) },
  @{ slug = 'safe-storage-and-disposal'; title = 'Safe Storage and Disposal'; desc = 'Simple habits that keep medicines effective at home and reduce environmental harm.'; sections = @(
    @{ h = 'Keep a stable environment'; p = @('Most medicines should be stored in their original packaging, at room temperature and away from moisture, heat and direct sunlight. Bathrooms are often too humid for long-term storage.') },
    @{ h = 'Keep records'; p = @('Retain the leaflet and packaging where possible. If a medicine looks different from usual, check with a pharmacist before taking it.') },
    @{ h = 'Dispose responsibly'; p = @('Do not flush medicines down the toilet unless specifically instructed. Many pharmacies offer take-back services for unused or expired products.') },
    @{ h = 'Keep out of reach'; p = @('Store medicines where children and pets cannot access them. Use child-resistant containers where available and never describe medicine as sweets.') }
  ) },
  @{ slug = 'finding-reliable-medicine-information'; title = 'Finding Reliable Medicine Information'; desc = 'How to evaluate online health information and recognise trustworthy sources.'; sections = @(
    @{ h = 'Look for authorship and review'; p = @('Reliable pages identify who wrote or reviewed the content and when it was last updated. Anonymous medical claims should be treated with caution.') },
    @{ h = 'Check the purpose of the site'; p = @('Understand whether a website is educational, commercial or promotional. Clear separation between information and sales is a good sign.') },
    @{ h = 'Cross-check important claims'; p = @('For decisions about treatment, verify information with regulators, professional bodies or your treating clinician rather than relying on a single page.') },
    @{ h = 'Protect your privacy'; p = @('Be careful about sites that request personal health details without a clear privacy policy. You should not need to share medical records to read general information.') }
  ) }
)
foreach ($g in $guides) {
  $body = ''
  foreach ($s in $g.sections) {
    $body += '<h2>' + (Esc $s.h) + '</h2>'
    foreach ($para in $s.p) { $body += '<p>' + (Esc $para) + '</p>' }
  }
  $ldGuide = Ld @{
    '@context' = 'https://schema.org'
    '@type' = 'Article'
    headline = $g.title
    description = $g.desc
    url = $site + '/guides/' + $g.slug + '/'
    datePublished = '2026-11-27'
    dateModified = '2026-11-27'
    inLanguage = 'en'
    author = @{ '@type' = 'Organization'; name = $siteName }
  }
  $html = (Head ($g.title + ' | ' + $siteName) $g.desc ('/guides/' + $g.slug + '/') $ldGuide 'guides') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span><a href="/guides/">Guides</a><span>/</span>$(Esc $g.title)</div>
      <h1>$(Esc $g.title)</h1>
      <p class="lead">$(Esc $g.desc)</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap detail-layout">
      <article class="content">
        $body
        <div class="callout warn"><strong>Reminder:</strong> These guides are general education and do not replace personal medical advice from a qualified professional.</div>
      </article>
      <aside class="sidebar">
        <h3>More guides</h3>
        <ul>
          <li><a href="/guides/what-are-generic-medicines/">What are generic medicines?</a></li>
          <li><a href="/guides/how-to-read-a-medicine-label/">How to read a label</a></li>
          <li><a href="/guides/understanding-quality-standards/">Quality standards</a></li>
          <li><a href="/guides/questions-to-ask-your-doctor/">Questions to ask your doctor</a></li>
          <li><a href="/guides/safe-storage-and-disposal/">Storage and disposal</a></li>
          <li><a href="/guides/finding-reliable-medicine-information/">Reliable information online</a></li>
        </ul>
      </aside>
    </div>
  </section>
</main>
"@ + (Footer)
  Save ('guides/' + $g.slug + '/index.html') $html
}

$guideCards = ''
foreach ($g in $guides) {
  $guideCards += '<a class="guide-card" href="/guides/' + $g.slug + '/"><time>Patient guide</time><h3>' + (Esc $g.title) + '</h3><p>' + (Esc $g.desc) + '</p></a>'
}
$ldGuides = Ld @{ '@context' = 'https://schema.org'; '@type' = 'CollectionPage'; name = 'Patient Guides'; url = $site + '/guides/' }
$html = (Head ('Patient Guides | ' + $siteName) 'Practical guides to understanding medicines and using online health information safely.' '/guides/' $ldGuides 'guides') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span>Guides</div>
      <h1>Patient Guides</h1>
      <p class="lead">Short, practical articles about medicines, safety and evaluating health information.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap"><div class="grid cols-3">$guideCards</div></div>
  </section>
</main>
"@ + (Footer)
Save 'guides/index.html' $html

# ---------------- Static pages ----------------
$aboutHtml = (Head ('About Us | ' + $siteName) 'Learn about the mission, editorial principles and independence of GenericDrug.World.' '/about.html' '' 'about') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span>About</div>
      <h1>About this project</h1>
      <p class="lead">$siteName is an independent educational resource about generic medicines.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap content">
      <h2>Our mission</h2>
      <p>Reliable medicine information should be available to everyone, regardless of where they live or how much they can afford to pay. This project collects and organises reference material into clear, free-to-read pages that help patients ask better questions.</p>
      <h2>What we publish</h2>
      <p>Medicine name, strength, dosage form and general usage information; therapeutic category overviews; and practical patient guides about safe medicine use and health literacy.</p>
      <h2>Editorial principles</h2>
      <ul>
        <li>Keep information educational, neutral and easy to understand.</li>
        <li>Show dates and sources of review where available.</li>
        <li>Clearly separate reference information from commercial activity.</li>
        <li>Correct errors promptly when they are reported.</li>
      </ul>
      <h2>What we do not do</h2>
      <p>We do not sell medicines, issue prescriptions, provide diagnosis or offer personal medical advice. We do not ask visitors to disclose medical records in order to read our pages.</p>
      <div class="callout"><strong>Independence:</strong> This site is not affiliated with any pharmaceutical manufacturer. Product names are used for reference purposes only.</div>
    </div>
  </section>
</main>
"@ + (Footer)
Save 'about.html' $aboutHtml

$contactHtml = (Head ('Contact | ' + $siteName) 'Contact GenericDrug.World for content corrections, questions or editorial enquiries.' '/contact.html' '' 'contact') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span>Contact</div>
      <h1>Contact the team</h1>
      <p class="lead">We welcome content corrections and general questions about how this information library works.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap content">
      <h2>Email</h2>
      <p><a href="mailto:$email">$email</a></p>
      <h2 id="corrections">Report a correction</h2>
      <p>If you notice an error on a medicine page, please send the page address and a short description of the issue. We review every message and update content when appropriate.</p>
      <h2>What we cannot help with</h2>
      <p>We cannot provide medical advice, diagnose conditions or recommend treatment. For personal health questions, please speak with a licensed healthcare professional in your country.</p>
      <div class="callout warn"><strong>No sales:</strong> This website does not sell or distribute medicines, and email contact is for editorial matters only.</div>
    </div>
  </section>
</main>
"@ + (Footer)
Save 'contact.html' $contactHtml

$disclaimerHtml = (Head ('Medical Disclaimer | ' + $siteName) 'Read the medical disclaimer for GenericDrug.World information pages.' '/disclaimer.html' '' '') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span>Medical Disclaimer</div>
      <h1>Medical disclaimer</h1>
      <p class="lead">Please read this carefully before using the information on this website.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap content">
      <h2>Educational use only</h2>
      <p>All content on $siteName is provided for general education and reference. It is not medical advice, diagnosis or treatment, and it does not create a clinician-patient relationship.</p>
      <h2>Professional guidance</h2>
      <p>Never start, stop or change a medicine based solely on information from this site. Always consult a qualified healthcare professional who knows your medical history.</p>
      <h2>Regulatory status</h2>
      <p>A medicine appearing in our library does not imply that it is authorised, registered or available in your country. Regulatory statuses differ between jurisdictions and can change over time.</p>
      <h2>Accuracy</h2>
      <p>We aim to keep information accurate and up to date, but we make no guarantee of completeness. Packaging and leaflets from the manufacturer and local regulator should always be treated as the primary source.</p>
      <h2>No sales</h2>
      <p>This website does not sell, dispense or deliver medicines. Any third-party site linked from or referencing this project is independent and not endorsed by us.</p>
    </div>
  </section>
</main>
"@ + (Footer)
Save 'disclaimer.html' $disclaimerHtml

$privacyHtml = (Head ('Privacy Policy | ' + $siteName) 'How GenericDrug.World handles visitor information.' '/privacy.html' '' '') + @"
<main>
  <section class="page-head">
    <div class="wrap">
      <div class="breadcrumbs"><a href="/">Home</a><span>/</span>Privacy Policy</div>
      <h1>Privacy policy</h1>
      <p class="lead">We aim to provide information without collecting unnecessary personal data.</p>
    </div>
  </section>
  <section class="section">
    <div class="wrap content">
      <h2>What we collect</h2>
      <p>The site is a static information resource. We do not require accounts and do not ask visitors to submit medical records. Basic server logs may record technical information such as browser type and requested pages.</p>
      <h2>Cookies</h2>
      <p>We do not use advertising or tracking cookies. Essential browser behaviour is limited to loading the page and its style sheets.</p>
      <h2>Email contact</h2>
      <p>If you choose to email us, we use your message only to respond to your enquiry. Please avoid sending sensitive health information.</p>
      <h2>Third-party links</h2>
      <p>Links to other websites are provided for reference. We are not responsible for their content or privacy practices.</p>
    </div>
  </section>
</main>
"@ + (Footer)
Save 'privacy.html' $privacyHtml

$notFound = (Head ('Page Not Found | ' + $siteName) 'The requested page could not be found.' '/404.html' '' '') + @"
<main>
  <section class="section">
    <div class="wrap content center">
      <h1>Page not found</h1>
      <p class="lead">The page you requested may have moved or never existed.</p>
      <p><a class="btn btn-primary" href="/">Return to homepage</a> <a class="btn btn-ghost" href="/drugs/">Browse the drug library</a></p>
    </div>
  </section>
</main>
"@ + (Footer)
Save '404.html' $notFound

# ---------------- SEO files ----------------
$urls = New-Object System.Collections.ArrayList
[void]$urls.Add(@{ loc = $site + '/'; pri = '1.0'; freq = 'weekly' })
foreach ($path in @('/drugs/', '/guides/', '/about.html', '/contact.html', '/disclaimer.html', '/privacy.html')) {
  [void]$urls.Add(@{ loc = $site + $path; pri = '0.8'; freq = 'monthly' })
}
foreach ($c in $categories) { [void]$urls.Add(@{ loc = $site + '/categories/' + $c.slug + '/'; pri = '0.7'; freq = 'monthly' }) }
foreach ($g in $guides) { [void]$urls.Add(@{ loc = $site + '/guides/' + $g.slug + '/'; pri = '0.7'; freq = 'monthly' }) }
foreach ($p in $products) { [void]$urls.Add(@{ loc = $site + '/drugs/' + $p.slug + '.html'; pri = '0.6'; freq = 'monthly' }) }
$xml = '<?xml version="1.0" encoding="UTF-8"?>' + "`n" + '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'
foreach ($u in $urls) {
  $xml += "`n  <url><loc>" + (Esc $u.loc) + "</loc><lastmod>2026-11-27</lastmod><changefreq>" + $u.freq + "</changefreq><priority>" + $u.pri + "</priority></url>"
}
$xml += "`n</urlset>`n"
Save 'sitemap.xml' $xml
Save 'robots.txt' ("User-agent: *`nAllow: /`n`nSitemap: $site/sitemap.xml`n")

Save 'assets/favicon.svg' @"
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="16" fill="#0b6b6b"/><path d="M28 14h8v14h14v8H36v14h-8V36H14v-8h14V14z" fill="#fff"/></svg>
"@

"PAGES=$($urls.Count)"
