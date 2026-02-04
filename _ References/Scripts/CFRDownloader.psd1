@{
    RootModule        = 'CFRDownloader.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'c1b2d3e4-f5a6-7890-b1c2-d3e4f5a67890'
    Author            = 'You'
    CompanyName       = 'N/A'
    Description       = 'Downloads the CFR from GovInfo, converts to Markdown, and organizes by Title/Part with parallel downloads.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @('Get-CFR', 'Import-CFR')
}
