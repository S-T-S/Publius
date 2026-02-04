$key = '99YEYiCdEAfXmdk9DvfaEO15Jc7YkvMM3K0tQYqx'
$url = "https://api.govinfo.gov/collections/CFR/2024?api_key=$key"
Write-Host "Testing URL: $url"

try {
    $result = Invoke-RestMethod -Uri $url -ErrorAction Stop
    Write-Host "Success! Found $($result.count) items."
    Write-Host "First item: $($result.titles[0].titleNumber)"
} catch {
    Write-Error "Failed: $_"
    Write-Host "Response Spec: $($_.Exception.Response.StatusCode)"
}
