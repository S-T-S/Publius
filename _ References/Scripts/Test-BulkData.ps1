$url = 'https://www.govinfo.gov/bulkdata/CFR/2024/title-1'
Write-Host "Fetching $url..."

# Use BasicParsing for speed/compatibility if IE engine is missing, though on modern PS it use HttpClient
$response = Invoke-WebRequest -Uri $url -UseBasicParsing

Write-Host "Content Length: $($response.Content.Length)"
Write-Host "First 500 chars:`n$($response.Content.Substring(0, [math]::Min(500, $response.Content.Length)))"

Write-Host "`nAll Links (First 20):"
$response.Links | Select-Object -First 20 | Format-Table innerText, href

Write-Host 'Links found:'
# Look for links that might be titles
$response.Links | Where-Object { $_.href -like '*title-*' } | Select-Object -First 10 | Format-Table innerText, href

# Let's try to follow one link to see if it leads to XMLs
$firstTitle = $response.Links | Where-Object { $_.href -like '*/title-*' } | Select-Object -First 1
if ($firstTitle) {
    $titleUrl = $firstTitle.href
    if ($titleUrl -notmatch '^http') {
        $titleUrl = 'https://www.govinfo.gov' + $titleUrl
    }
    Write-Host "`nChecking Title URL: $titleUrl"
    $titleResponse = Invoke-WebRequest -Uri $titleUrl -UseBasicParsing
    $titleResponse.Links | Where-Object { $_.href -like '*.xml' } | Select-Object -First 5 | Format-Table innerText, href
}
