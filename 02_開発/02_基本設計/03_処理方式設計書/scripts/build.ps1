param(
    [switch]$NoMermaid,
    [switch]$NoWord,
    [switch]$NoHtml,
    [switch]$Clean,
    [switch]$Help
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\utils.ps1"

if ($Help) {
    Write-Host "Design Document Build Script"
    exit 0
}

Write-Host ""
Write-Host "Design Document Build System" -ForegroundColor Blue
Write-Host ""

$RootDir = Split-Path -Parent $ScriptDir
$SourceDir = Join-Path $RootDir "source\処理方式設計書"
$DiagramDir = Join-Path $SourceDir "images"
$OutputDir = Join-Path $RootDir "_build"
$MermaidOutputDir = Join-Path $OutputDir "images"
$MetadataFile = Join-Path $SourceDir "document-metadata.json"
$metadata = Get-DocumentMetadata -MetadataFile $MetadataFile

$MergedMarkdown = Join-Path $OutputDir "architectture-design-doc.md"
$wordFileName = [string]$metadata.wordFileName
$OutputWord = Join-Path $RootDir $wordFileName

Ensure-Directory $OutputDir

if ($Clean) {
    Write-Info "Cleaning output directory..."
    Remove-Item -LiteralPath $OutputDir -Recurse -Force -ErrorAction Stop
    Ensure-Directory $OutputDir
    Write-Success "Clean completed"
}

Write-Host ""
Write-Host "Step 1: Merging Markdown files" -ForegroundColor Blue

$MergeScript = Join-Path $ScriptDir "merge-markdown.ps1"
& $MergeScript -SourceDir $SourceDir -OutputPath $MergedMarkdown
if ($LASTEXITCODE -ne 0) {
    Write-Error-Custom "Markdown merge failed"
    exit 1
}

Write-Host ""
Write-Host "Step 2: Converting Mermaid diagrams to images" -ForegroundColor Blue

$ConvertMermaidScript = Join-Path $ScriptDir "convert-mermaid.ps1"
& $ConvertMermaidScript -MarkdownFile $MergedMarkdown -ImageOutputDir $MermaidOutputDir
if ($LASTEXITCODE -ne 0) {
    Write-Error-Custom "Mermaid conversion failed; Word output was not generated"
    exit 1
}

if (!$NoWord) {
    Write-Host ""
    Write-Host "Step 3: Generating Word Document" -ForegroundColor Blue

    $WordScript = Join-Path $ScriptDir "generate-word.ps1"
    & $WordScript -MarkdownFile $MergedMarkdown -OutputPath $OutputWord -MetadataFile $MetadataFile
    if ($LASTEXITCODE -ne 0) {
        Write-Error-Custom "Word document generation failed"
        exit 1
    }
}
else {
    Write-Info "Word document generation skipped"
}

if (!$NoMermaid) {
    Write-Host ""
    Write-Host "Step 4: Exporting Draw.io diagrams" -ForegroundColor Blue

    $DiagramScript = Join-Path $ScriptDir "generate-diagrams.ps1"
    & $DiagramScript -DiagramDir $DiagramDir -Type drawio -Format png
    if ($LASTEXITCODE -ne 0) {
        Write-Warning-Custom "Diagram generation encountered issues"
    }
}
else {
    Write-Info "Draw.io diagram generation skipped"
}

Write-Host ""
Write-Host "Build Completed!" -ForegroundColor Green
Write-Host ""

if (Test-Path $MergedMarkdown) {
    Write-Host "Markdown: $MergedMarkdown" -ForegroundColor Green
}

if (Test-Path $OutputWord) {
    Write-Host "Word: $OutputWord" -ForegroundColor Green
}

Write-Host ""
Write-Host "Location: $OutputDir" -ForegroundColor Cyan
Write-Host ""

exit 0

