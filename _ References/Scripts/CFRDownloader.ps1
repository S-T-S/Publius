Import-Module ./CFRDownloader -Force -Verbose

# Will prompt for API Key if not in $env:GOVINFO_API_KEY
Get-CFR -Year 2024 -OutputDir '.\CFR' -Verbose
