# -----------------------------------------
# CFRDownloader PowerShell Module (Bulk Data Version - Sequential - GET Only)
# -----------------------------------------
# Switched to Bulk Data Repository to avoid API Key issues.
# https://www.govinfo.gov/bulkdata/CFR/{year}/title-{num}/CFR-{year}-title{num}-vol{vol}.xml

function Convert-CFRXmlToMarkdown {
    param(
        [Parameter(Mandatory)]
        [xml]$Xml
    )

    $sb = New-Object System.Text.StringBuilder

    # Schema-agnostic metadata extraction
    $title = 'Unknown'
    $part = 'Volume'
    $subject = $null

    # Try to find TITLENUMBER anywhere
    $titleNodes = $Xml.SelectNodes('//TITLENUMBER')
    if ($titleNodes.Count -gt 0) {
        $title = $titleNodes[0].InnerText.Trim()
    } else {
        # Fallback for ECFR or other schemas
        # Sometimes title is in a HEADER/TITLE or similar
        $titleNodes = $Xml.SelectNodes('//TITLE')
        if ($titleNodes.Count -gt 0) {
            $rawTitle = $titleNodes[0].InnerText.Trim()
            if ($rawTitle.Length -gt 50) { $rawTitle = $rawTitle.Substring(0, 50) + '...' }
            $title = $rawTitle
        }
    }

    # Try to find PARTNUMBER anywhere
    $partNodes = $Xml.SelectNodes('//PARTNUMBER')
    if ($partNodes.Count -gt 0) {
        $part = $partNodes[0].InnerText.Trim()
    }

    # Try to find SUBJECT anywhere
    $subjectNodes = $Xml.SelectNodes('//SUBJECT')
    if ($subjectNodes.Count -gt 0) {
        $subject = $subjectNodes[0].InnerText.Trim()
    }

    $null = $sb.AppendLine("# CFR Title $title")
    if ($subject) {
        $null = $sb.AppendLine()
        $null = $sb.AppendLine("## $subject")
    }
    $null = $sb.AppendLine()

    # Content extraction follows (recursive HEAD/P search)

    # Select ALL HEAD and P nodes in valid document order usually found in GovInfo XML
    # We use a union operator | in xpath
    $nodes = $Xml.SelectNodes('//HEAD | //P')

    # Safety limit for huge files
    $count = 0
    foreach ($node in $nodes) {
        if ($count -gt 50000) { break }
        $count++

        switch ($node.Name) {
            'HEAD' {
                if ($node.InnerText) {
                    $text = $node.InnerText.Trim()
                    if ($text) {
                        $null = $sb.AppendLine("### $text")
                        $null = $sb.AppendLine()
                    }
                }
            }
            'P' {
                if ($node.InnerText) {
                    $text = $node.InnerText.Trim()
                    if ($text) {
                        $null = $sb.AppendLine($text)
                        $null = $sb.AppendLine()
                    }
                }
            }
        }
    }

    $sb.ToString()
}

function Save-CFRMarkdown {
    param(
        [Parameter(Mandatory)][string]$OutputDir,
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string]$Part,
        [Parameter(Mandatory)][string]$Markdown
    )

    $titleDir = Join-Path $OutputDir ("Title $Title")
    if (-not (Test-Path $titleDir)) {
        New-Item -ItemType Directory -Path $titleDir -Force | Out-Null
    }

    # Clean filename
    $safePart = $Part -replace '[\\/:*?"<>|]', '_'
    $filePath = Join-Path $titleDir ("$safePart.md")
    Set-Content -Path $filePath -Value $Markdown -Encoding UTF8
    Write-Host "    Saved: $filePath"
}

function Get-CFR {
    [CmdletBinding()]
    param(
        [Parameter(HelpMessage = 'Ignored. Kept for compatibility.')]
        [string]$ApiKey,

        [string]$Year = '2024',

        [string]$OutputDir = 'CFR',

        [int]$ThrottleLimit = 8
    )

    # Ensure Output Directory exists
    if (-not (Test-Path $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
        Write-Host "Created output directory: $OutputDir"
    }

    Write-Host "Fetching CFR for $Year from Bulk Data (No API Key needed)..."
    Write-Host "Outputs will be saved to: $(Resolve-Path $OutputDir)"

    $userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) PowerShell/7.5 CFRDownloader'

    # Iterate sequentially 1..54
    for ($titleNum = 1; $titleNum -le 54; $titleNum++) {
        Write-Host "Checking Title $titleNum..."

        $foundAny = $false

        # Iterate volumes 1..20
        for ($vol = 1; $vol -le 20; $vol++) {
            $url = "https://www.govinfo.gov/bulkdata/CFR/$Year/title-$titleNum/CFR-$Year-title$titleNum-vol$vol.xml"

            try {
                $response = Invoke-WebRequest -Uri $url -Method Get -UserAgent $userAgent -ErrorAction Stop

                if ($response.StatusCode -eq 200 -and $response.Content) {
                    Write-Host "  Downloading Title $titleNum Volume $vol..."

                    [xml]$xml = $response.Content
                    $md = Convert-CFRXmlToMarkdown -Xml $xml
                    Save-CFRMarkdown -OutputDir $OutputDir -Title "$titleNum" -Part "Vol$vol" -Markdown $md

                    $foundAny = $true
                }
            } catch {
                # Check for 404 safely
                $statusCode = 0
                if ($_.Exception -and $_.Exception.Response) {
                    $statusCode = [int]$_.Exception.Response.StatusCode
                }

                if ($statusCode -eq 404) {
                    # 404 means file not found
                    if ($vol -eq 1) {
                        # Try single volume file pattern
                        try {
                            $urlNoVol = "https://www.govinfo.gov/bulkdata/CFR/$Year/title-$titleNum/CFR-$Year-title$titleNum.xml"
                            $response = Invoke-WebRequest -Uri $urlNoVol -Method Get -UserAgent $userAgent -ErrorAction Stop

                            if ($response.StatusCode -eq 200) {
                                Write-Host "  Downloading Title $titleNum (Single Volume)..."
                                [xml]$xml = $response.Content
                                $md = Convert-CFRXmlToMarkdown -Xml $xml
                                Save-CFRMarkdown -OutputDir $OutputDir -Title "$titleNum" -Part 'Single' -Markdown $md
                                $foundAny = $true
                            }
                        } catch {
                            # Not found single either
                        }
                    }

                    # If we encounter a 404, we assume no more volumes exist (sequential assumption)
                    break
                } else {
                    Write-Warning "  Failed accessing $url : $_"
                    break
                }
            }
        }

        if (-not $foundAny) {
            Write-Warning "  Could not find any files for Title $titleNum"
        }
    }

    Write-Host "`nDone! CFR downloaded into '$OutputDir'."
}

function Import-CFR {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [string]$Path,

        [string]$OutputDir = 'CFR'
    )

    process {
        if (-not (Test-Path $Path)) {
            Write-Error "Path not found: $Path"
            return
        }

        # Ensure Output Directory exists
        if (-not (Test-Path $OutputDir)) {
            New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
        }

        $itemsToProcess = @()
        $tempDir = $null

        if ((Get-Item $Path).Extension -eq '.zip') {
            Write-Host "Processing ZIP archive: $Path"
            $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
            New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

            Expand-Archive -Path $Path -DestinationPath $tempDir -Force
            $itemsToProcess += Get-ChildItem -Path $tempDir -Filter '*.xml' -Recurse
        } elseif ((Get-Item $Path).PSIsContainer) {
            Write-Host "Processing Directory: $Path"
            $itemsToProcess += Get-ChildItem -Path $Path -Filter '*.xml' -Recurse
        } else {
            if ((Get-Item $Path).Extension -eq '.xml') {
                $itemsToProcess += Get-Item $Path
            } else {
                Write-Warning "Skipping non-XML file: $Path"
            }
        }

        foreach ($file in $itemsToProcess) {
            Write-Host "  Importing: $($file.Name)..."
            try {
                [xml]$xml = Get-Content -Path $file.FullName -Raw -Encoding UTF8
                $md = Convert-CFRXmlToMarkdown -Xml $xml

                # Determine Title/Part from content or filename
                # Filenames often like ECFR-title42.xml

                # Try to extract from XML content first (robust parser)
                $titleNum = 'Unknown'
                if ($xml.CFRDOC.TITLE.TITLENUMBER) {
                    $titleNum = $xml.CFRDOC.TITLE.TITLENUMBER.InnerText -replace '[^0-9]', ''
                } elseif ($file.Name -match 'title-?(\d+)') {
                    $titleNum = $matches[1]
                }

                # Save
                # We use "Imported" as Part name if unknown to avoid overwriting or confusion
                Save-CFRMarkdown -OutputDir $OutputDir -Title "$titleNum" -Part "Imported_$(($file.BaseName))" -Markdown $md
            } catch {
                Write-Error "Failed to process $($file.Name): $_"
            }
        }

        # Cleanup temp
        if ($tempDir -and (Test-Path $tempDir)) {
            Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Export-ModuleMember -Function Get-CFR, Import-CFR
