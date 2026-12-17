[CmdletBinding()]
param(
    [string]$DbmlPath,
    [string]$LayoutPath,
    [string]$SubjectAreaPath,
    [string]$LogicalOutputPath,
    [string]$PhysicalOutputPath,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$designRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($DbmlPath)) {
    $DbmlPath = Join-Path $designRoot 'source\20_ER図\kenpoapp.dbml'
}
if ([string]::IsNullOrWhiteSpace($LayoutPath)) {
    $LayoutPath = Join-Path $designRoot 'source\20_ER図\kenpoapp.dbdiagram'
}
if ([string]::IsNullOrWhiteSpace($SubjectAreaPath)) {
    $SubjectAreaPath = Join-Path $designRoot 'source\19_サブジェクトエリア定義書\サブジェクトエリア定義書.md'
}
if ([string]::IsNullOrWhiteSpace($LogicalOutputPath)) {
    $LogicalOutputPath = Join-Path $designRoot '20_ER図\images\er_diagram_logic.svg'
}
if ([string]::IsNullOrWhiteSpace($PhysicalOutputPath)) {
    $PhysicalOutputPath = Join-Path $designRoot '20_ER図\images\er_diagram_physics.svg'
}

$DbmlPath = [System.IO.Path]::GetFullPath($DbmlPath)
$LayoutPath = [System.IO.Path]::GetFullPath($LayoutPath)
$SubjectAreaPath = [System.IO.Path]::GetFullPath($SubjectAreaPath)
$LogicalOutputPath = [System.IO.Path]::GetFullPath($LogicalOutputPath)
$PhysicalOutputPath = [System.IO.Path]::GetFullPath($PhysicalOutputPath)

foreach ($inputPath in @($DbmlPath, $LayoutPath, $SubjectAreaPath)) {
    if (-not (Test-Path -LiteralPath $inputPath -PathType Leaf)) {
        throw "Input file was not found: $inputPath"
    }
}
if ($LogicalOutputPath -eq $PhysicalOutputPath) {
    throw 'LogicalOutputPath and PhysicalOutputPath must differ.'
}
foreach ($outputPath in @($LogicalOutputPath, $PhysicalOutputPath)) {
    if ((Test-Path -LiteralPath $outputPath -PathType Leaf) -and -not $Force) {
        throw "Output already exists. Specify -Force to replace it: $outputPath"
    }
}

$python = Get-Command python -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $python) {
    throw 'Python 3 is required to render the system-wide ER diagrams.'
}
$renderer = Join-Path $PSScriptRoot 'render_dbdiagram_layout_svg.py'
if (-not (Test-Path -LiteralPath $renderer -PathType Leaf)) {
    throw "Renderer was not found: $renderer"
}

$arguments = @(
    $renderer,
    '--dbml', $DbmlPath,
    '--layout', $LayoutPath,
    '--subject-areas', $SubjectAreaPath,
    '--logical-output', $LogicalOutputPath,
    '--physical-output', $PhysicalOutputPath
)
& $python.Source $arguments
if ($LASTEXITCODE -ne 0) {
    throw 'System-wide ER diagram rendering failed.'
}

Write-Output "Created $LogicalOutputPath"
Write-Output "Created $PhysicalOutputPath"
