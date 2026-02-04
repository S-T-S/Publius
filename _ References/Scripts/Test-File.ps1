$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) PowerShell/7.5 CFRDownloader'
$url = 'https://www.govinfo.gov/bulkdata/CFR/2024/title-1/CFR-2024-title1-vol1.xml'
Write-Host "Testing File URL: $url"

try {
    $r = Invoke-WebRequest -Uri $url -Method Head -UserAgent $ua -ErrorAction Stop
    Write-Host "HEAD Success: $($r.StatusCode)"
} catch {
    Write-Error "HEAD Failed: $_"
}

try {
    $r = Invoke-WebRequest -Uri $url -Method Get -UserAgent $ua -ErrorAction Stop
    Write-Host "GET Success. Length: $($r.Content.Length)"
} catch {
    Write-Error "GET Failed: $_"
}
