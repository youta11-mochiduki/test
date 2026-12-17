param(
    [ValidateNotNullOrEmpty()]
    [ValidateSet('07', '26')]
    [string[]]$DocumentNumber = @('07', '26'),
    [string]$OutputDir = (Split-Path -Parent $PSScriptRoot),
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$documentRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $documentRoot 'source'
$converterPath = Join-Path $PSScriptRoot 'convert-office.ps1'
$sampleSuffix = '_' + (-join ([char[]]@(0x30B5, 0x30F3, 0x30D7, 0x30EB)))

if (-not (Test-Path -LiteralPath $converterPath -PathType Leaf)) {
    throw "Word converter was not found: $converterPath"
}

$documents = foreach ($number in ($DocumentNumber | Select-Object -Unique)) {
    $targetPrefix = $number + '_'
    $matchingDirectories = @(Get-ChildItem -LiteralPath $sourceRoot -Directory | Where-Object { $_.Name.StartsWith($targetPrefix, [System.StringComparison]::Ordinal) })
    if ($matchingDirectories.Count -ne 1) {
        throw "Expected exactly one source directory starting with '$targetPrefix'; found $($matchingDirectories.Count)."
    }
    $sourceDirectory = $matchingDirectories[0].FullName

    if ($number -eq '07') {
        $documentDirectories = @(Get-ChildItem -LiteralPath $sourceDirectory -Directory)
        if ($documentDirectories.Count -eq 0) {
            throw "At least one document directory is required under '$sourceDirectory'."
        }
        if (@(Get-ChildItem -LiteralPath $sourceDirectory -Filter '*.md' -File).Count -gt 0) {
            throw "Markdown must be inside an ID/name directory under '$sourceDirectory'."
        }
        $markdownFiles = foreach ($documentDirectory in $documentDirectories) {
            $documentMarkdownFiles = @(Get-ChildItem -LiteralPath $documentDirectory.FullName -Filter '*.md' -File -Recurse)
            if ($documentMarkdownFiles.Count -ne 1 -or $documentMarkdownFiles[0].Directory.FullName -ne $documentDirectory.FullName) {
                throw "Expected exactly one Markdown file directly inside document directory '$($documentDirectory.FullName)'."
            }
            $documentMarkdownFiles[0]
        }
    } else {
        $markdownFiles = @(Get-ChildItem -LiteralPath $sourceDirectory -Filter '*.md' -File -Recurse)
        if ($markdownFiles.Count -ne 1 -or $markdownFiles[0].Directory.FullName -ne $sourceDirectory) {
            throw "Expected exactly one Markdown file directly inside '$sourceDirectory'."
        }
    }

    foreach ($markdownFile in ($markdownFiles | Where-Object { -not $_.BaseName.EndsWith($sampleSuffix, [System.StringComparison]::OrdinalIgnoreCase) })) {
        $markdownFile.FullName
    }
}

if (@($documents).Count -eq 0) { throw 'No eligible Markdown documents were found.' }

& $converterPath -SourceDir $sourceRoot -OutputDir $OutputDir -DocumentPath $documents -NoClobber:(-not $Force)
