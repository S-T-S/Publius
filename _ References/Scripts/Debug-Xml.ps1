$path = 'C:\Users\Scott.Surber\Source Code\GitHub\S-T-S\Publius\CFR\Downloads\ECFR-title48.xml'
Write-Host "Checking: $path"
[xml]$x = Get-Content -Path $path -Raw

Write-Host "Root Name: $($x.DocumentElement.Name)"
Write-Host 'Child Nodes of Root:'
$x.DocumentElement.ChildNodes | ForEach-Object { $_.Name }

# List all unique tag names
$allTags = $x.SelectNodes('//*') | ForEach-Object { $_.Name } | Select-Object -Unique
Write-Host "Unique Tags in Document: $($allTags -join ', ')"

# Check specifically for HD or similar
$hds = $x.SelectNodes('//HD')
Write-Host "HD nodes: $($hds.Count)"
if ($hds.Count -gt 0) { Write-Host "First HD: $($hds[0].InnerText)" }

# Check content of CFRTITLE
if ($x.CFRDOC.TITLE.CFRTITLE) {
    Write-Host "CFRTITLE Text: $($x.CFRDOC.TITLE.CFRTITLE.InnerText)"
}

# Check for PART nodes
$parts = $x.SelectNodes('//PART')
Write-Host "Total PART nodes: $($parts.Count)"

if ($parts.Count -gt 0) {
    Write-Host 'First PART Children:'
    $parts[0].ChildNodes | ForEach-Object { $_.Name }

    # Check for direct text or headers in PART
    if ($parts[0].EAR) { Write-Host "PART EAR: $($parts[0].EAR.InnerText)" }
    if ($parts[0].HD) { Write-Host "PART HD: $($parts[0].HD.InnerText)" }
    if ($parts[0].RESERVED) { Write-Host "PART RESERVED: $($parts[0].RESERVED.InnerText)" }
}

# Check for SECTION nodes?
$sections = $x.SelectNodes('//SECTION')
Write-Host "Total SECTION nodes: $($sections.Count)"
if ($sections.Count -gt 0) {
    Write-Host 'First SECTION Children:'
    $sections[0].ChildNodes | ForEach-Object { $_.Name }
}

# Check TITLE node content
if ($x.CFRDOC.TITLE) {
    Write-Host "`nTITLE Node found. Children:"
    $x.CFRDOC.TITLE.ChildNodes | ForEach-Object { $_.Name }
    Write-Host "Title InnerText snippet: $($x.CFRDOC.TITLE.InnerText.ToString().Substring(0, 50))"
}

# Check for HEAD/P anywhere
$heads = $x.SelectNodes('//HEAD')
Write-Host "`nTotal HEAD nodes: $($heads.Count)"
if ($heads.Count -gt 0) {
    Write-Host "First HEAD: $($heads[0].InnerText)"
}

$paras = $x.SelectNodes('//P')
Write-Host "Total P nodes: $($paras.Count)"
if ($paras.Count -gt 0) {
    Write-Host "Parent of first P: $($paras[0].ParentNode.Name)"
}

# Check ZIP existence
$zipUrl = 'https://www.govinfo.gov/bulkdata/CFR/2024/CFR-2024.zip'
try {
    $z = Invoke-WebRequest -Uri $zipUrl -Method Head -UserAgent 'Mozilla/5.0' -ErrorAction SilentlyContinue
    if ($z.StatusCode -eq 200) { Write-Host 'CFR-2024.zip exists!' } else { Write-Host "CFR-2024.zip check returned $($z.StatusCode)" }
} catch {
    Write-Host "CFR-2024.zip check failed: $_"
}
# Check for Title Number
$searchTitle = $x.SelectNodes('//TITLENUMBER')
Write-Host "Found TITLENUMBER nodes: $($searchTitle.Count)"
if ($searchTitle.Count -gt 0) {
    Write-Host "Value: $($searchTitle[0].InnerText)"
}

if ($x.CFRDOC.BODY) {
    Write-Host "`nBODY found."
    Write-Host 'BODY Children:'
    $x.CFRDOC.BODY.ChildNodes | Select-Object -First 10 | ForEach-Object { $_.Name }
} else {
    Write-Host "`nBODY NOT found via .CFRDOC.BODY"
}

# Check strictly via SelectSingleNode to see if casing/namespace is issue
$node = $x.SelectSingleNode("/*[local-name()='CFRDOC']/*[local-name()='BODY']")
if ($node) { Write-Host "`nBODY found via XPath local-name()." }

$meta = $x.CFRDOC.METADATA
if ($meta) {
    Write-Host "`nMetadata found."
    Write-Host "Title: $($meta.TITLE.TITLENUMBER)"
} else {
    Write-Host "`nMetadata NOT found via .CFRDOC.METADATA"
}
