param(
    [string]$DiagramDir = (Join-Path $PSScriptRoot '..\source\処理方式設計書\images'),
    [string]$Format = "png",
    [ValidateSet("mermaid", "drawio", "all")]
    [string]$Type = "mermaid"
)

. "$PSScriptRoot\utils.ps1"

Write-Info "Generating diagrams..."
Write-Info "Format: $Format"
Write-Info "Type: $Type"

if ($Format -notin @("png", "svg")) {
    Write-Error-Custom "Invalid format: $Format (use png or svg)"
    exit 1
}

if ($Type -in @("mermaid", "all")) {
    Write-Info "Processing Mermaid files..."

    $mermaidDir = Join-Path $DiagramDir "mermaid"
    $imageOutputDir = Join-Path $DiagramDir "png"

    if (!(Test-Path $mermaidDir)) {
        Write-Warning-Custom "Mermaid directory not found: $mermaidDir"
    }
    else {
        Ensure-Directory $imageOutputDir

        if (!(Test-MermaidCliAvailable)) {
            Write-Warning-Custom "Mermaid CLI is not available. Skipping Mermaid rendering."
        }
        else {
            $mermaidFiles = Get-MermaidFiles -MermaidDir $mermaidDir
            if ($mermaidFiles.Count -eq 0) {
                Write-Info "No Mermaid files found"
            }
            else {
                $successCount = 0
                foreach ($file in $mermaidFiles) {
                    $outputFile = Join-Path $imageOutputDir "$($file.BaseName).$Format"
                    if (Convert-MermaidToPng -MermaidFile $file.FullName -OutputPath $outputFile) {
                        $successCount++
                    }
                }
                Write-Success "Mermaid generated: $successCount / $($mermaidFiles.Count)"
            }
        }
    }
}

if ($Type -in @("drawio", "all")) {
    Write-Info "Processing Draw.io files..."

    $drawioDir = Join-Path $DiagramDir "drawio"
    if (!(Test-Path $drawioDir)) {
        Write-Warning-Custom "Draw.io directory not found: $drawioDir"
    }
    else {
        $drawioFiles = Get-ChildItem -Path $drawioDir -Filter "*.drawio" -File
        if ($drawioFiles.Count -eq 0) {
            Write-Info "No Draw.io files found"
        }
        else {
            Write-Info "Draw.io files found: $($drawioFiles.Count)"
            Write-Warning-Custom "Draw.io export is manual unless draw.io is installed."
            Write-Info "Export PNG files into: $drawioDir"
            foreach ($file in $drawioFiles) {
                Write-Info "  - $($file.Name)"
            }
        }
    }
}

Write-Success "Diagram generation completed"
exit 0
