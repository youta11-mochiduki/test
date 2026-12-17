param(
    [string]$SourceDir = (Join-Path $PSScriptRoot '..\source\処理方式設計書'),
    [string]$OutputPath = (Join-Path $PSScriptRoot '..\_build\architectture-design-doc.md'),
    [string]$DiagramDir = (Join-Path $SourceDir 'images\mermaid')
)

. "$PSScriptRoot\utils.ps1"

Write-Info "Merging markdown files..."
Write-Info "Source directory: $SourceDir"
Write-Info "Output path: $OutputPath"

if (!(Test-Path $SourceDir)) {
    Write-Error-Custom "Source directory not found: $SourceDir"
    exit 1
}

Ensure-Directory (Split-Path $OutputPath)

$markdownFiles = Get-SourceFiles -SourceDir $SourceDir

if ($markdownFiles.Count -eq 0) {
    Write-Error-Custom "No markdown files found"
    exit 1
}

Write-Info "Found files: $($markdownFiles.Count)"
$markdownFiles | ForEach-Object {
    Write-Info "  - $($_.Name)"
}

$filePaths = $markdownFiles | ForEach-Object { $_.FullName }
$success = Join-MarkdownFiles -FilePaths $filePaths -OutputPath $OutputPath

# Note: ADR and CHANGELOG are excluded from output
# They are maintained in separate adr/ and CHANGELOG.md files
# and not included in the built documentation
if ($success) {
    # ADR files are excluded from built documentation
    # $rootDir = Split-Path (Resolve-Path $SourceDir).Path -Parent
    # $adrDir = Join-Path $rootDir "adr"
    # ... ADR inclusion code removed ...
    
    # CHANGELOG is excluded from built documentation
    # $changelog = Join-Path $rootDir "CHANGELOG.md"
    # ... CHANGELOG inclusion code removed ...
}

if ($success -and (Test-Path $DiagramDir)) {
    $mermaidFiles = Get-MermaidFiles -MermaidDir $DiagramDir | Sort-Object Name
    if ($mermaidFiles.Count -gt 0) {
        Add-Content -Path $OutputPath -Value "`n`n# Mermaid図`n" -Encoding UTF8
        $fence = '```'
        foreach ($diagram in $mermaidFiles) {
            $diagramContent = Get-Content -Path $diagram.FullName -Raw -Encoding UTF8
            Add-Content -Path $OutputPath -Value ("`n## $($diagram.BaseName)`n`n$fence`mermaid`n$diagramContent`n$fence`n") -Encoding UTF8
        }
        Write-Info "Embedded Mermaid files: $($mermaidFiles.Count)"
    }
}

if ($success) {
    Write-Success "Merge completed"
    exit 0
}

Write-Error-Custom "Merge failed"
exit 1

