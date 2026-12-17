param(
    [string[]]$DocumentName,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'md2xlsx\lib\MarkdownTable.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')

function Set-MetadataPlaceholders {
    param(
        $Worksheet,
        [hashtable]$Values
    )

    $pattern = '[\{\uFF5B](?<key>[A-Za-z][A-Za-z0-9_]*)[\}\uFF5D]'
    $used = $Worksheet.UsedRange
    $firstRow = $used.Row
    $lastRow = $used.Row + $used.Rows.Count - 1
    $firstColumn = $used.Column
    $lastColumn = $used.Column + $used.Columns.Count - 1

    for ($row = $firstRow; $row -le $lastRow; $row++) {
        for ($column = $firstColumn; $column -le $lastColumn; $column++) {
            $cell = $Worksheet.Cells($row, $column)
            $value = $cell.Value2
            if ($null -eq $value) { continue }

            $text = [string]$value
            $matches = [regex]::Matches($text, $pattern)
            if ($matches.Count -eq 0) { continue }

            foreach ($match in $matches) {
                $key = $match.Groups['key'].Value
                if (-not $Values.ContainsKey($key)) {
                    throw "No metadata value is defined for cover placeholder '$key'."
                }
                $text = $text.Replace($match.Value, [string]$Values[$key])
            }

            $cell.NumberFormat = '@'
            $cell.Value2 = $text
        }
    }
}

function ConvertTo-RevisionRows {
    param(
        $RevisionHistory,
        [string[]]$ColumnOrder
    )

    $rows = New-Object 'System.Collections.Generic.List[object]'
    foreach ($revision in $RevisionHistory) {
        $row = New-Object 'System.Collections.Generic.List[string]'
        foreach ($field in $ColumnOrder) {
            if (-not $revision.PSObject.Properties[$field]) {
                throw "Revision history entry is missing the '$field' field."
            }
            [void]$row.Add([string]$revision.$field)
        }
        [void]$rows.Add($row.ToArray())
    }

    return ,$rows
}

$documentRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $documentRoot 'source'
$templateRoot = Join-Path $PSScriptRoot 'templates'
$conversionConfigPath = Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json'

if (-not (Test-Path -LiteralPath $conversionConfigPath -PathType Leaf)) {
    throw "Conversion configuration was not found: $conversionConfigPath"
}
if (-not (Test-Path -LiteralPath $templateRoot -PathType Container)) {
    throw "Template directory was not found: $templateRoot"
}

$conversionConfig = Get-Content -LiteralPath $conversionConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
$bodyTemplates = @(Get-ChildItem -LiteralPath $templateRoot -Filter '*.xlsx' -File -Recurse |
    Where-Object { $_.Directory.Name -notmatch '^00_' })

$candidates = New-Object 'System.Collections.Generic.List[object]'
foreach ($bodyTemplate in $bodyTemplates) {
    $definitions = @($conversionConfig.targets | Where-Object { $_.template -eq $bodyTemplate.Name })
    if ($definitions.Count -gt 1) {
        throw "Multiple document definitions use template '$($bodyTemplate.Name)'."
    }
    if ($definitions.Count -eq 0) { continue }

    $definition = $definitions[0]
    if ($DocumentName -and $DocumentName -notcontains [string]$definition.name) { continue }
    $sourceDirectoryName = Split-Path -Leaf ([string]$definition.sourceDir -replace '/', '\')
    $sourceDirectory = Join-Path $sourceRoot $sourceDirectoryName
    [void]$candidates.Add([pscustomobject]@{
        Definition    = $definition
        TemplatePath  = $bodyTemplate.FullName
        SourceDir     = $sourceDirectory
        SourceDirName = $sourceDirectoryName
    })
}

if ($candidates.Count -eq 0) {
    if ($DocumentName) {
        throw "No configured document template and source were found for '$DocumentName'."
    }
    throw "No configured document template and source were found under '$templateRoot'."
}
if ($candidates.Count -gt 1) {
    foreach ($candidateItem in $candidates) {
        & $PSCommandPath -DocumentName ([string]$candidateItem.Definition.name) -Force:$Force
    }
    return
}

$candidate = $candidates[0]
$definition = $candidate.Definition
$sourceDirectory = $candidate.SourceDir
$metadataPath = Join-Path $sourceDirectory 'document-metadata.json'
$markdownPath = Join-Path $sourceDirectory ([string]$definition.name + '.md')

if (-not (Test-Path -LiteralPath $sourceDirectory -PathType Container)) {
    throw "Source directory was not found: $sourceDirectory"
}
if (-not (Test-Path -LiteralPath $metadataPath -PathType Leaf)) {
    throw "Document metadata was not found: $metadataPath"
}
if (-not (Test-Path -LiteralPath $markdownPath -PathType Leaf)) {
    throw "Markdown source was not found: $markdownPath"
}

$metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ([string]$metadata.documentTitle -ne [string]$definition.name) {
    throw "Document title '$($metadata.documentTitle)' does not match configured target '$($definition.name)'."
}
if ([string]::IsNullOrWhiteSpace([string]$metadata.documentType)) {
    throw 'The documentType field is required in document-metadata.json.'
}
if ([string]::IsNullOrWhiteSpace([string]$metadata.documentTitle)) {
    throw 'The documentTitle field is required in document-metadata.json.'
}
if ([string]::IsNullOrWhiteSpace([string]$metadata.date)) {
    throw 'The date field is required in document-metadata.json.'
}

$revisionHistory = @($metadata.revisionHistory)
if ($revisionHistory.Count -eq 0) {
    throw 'At least one revisionHistory entry is required in document-metadata.json.'
}
$latestRevision = $revisionHistory[-1]
if ([string]::IsNullOrWhiteSpace([string]$latestRevision.version)) {
    throw 'The latest revisionHistory entry must include a version.'
}

$commonDirectories = @(Get-ChildItem -LiteralPath $templateRoot -Directory |
    Where-Object { $_.Name -match '^00_' })
if ($commonDirectories.Count -ne 1) {
    throw "Expected exactly one common template directory under '$templateRoot'; found $($commonDirectories.Count)."
}
$commonTemplates = @(Get-ChildItem -LiteralPath $commonDirectories[0].FullName -Filter '*.xlsx' -File -Recurse)
if ($commonTemplates.Count -ne 1) {
    throw "Expected exactly one common workbook under '$($commonDirectories[0].FullName)'; found $($commonTemplates.Count)."
}

$revisionColumnOrder = @($conversionConfig.revisionHistoryColumnOrder)
$revisionHistoryHeaders = @($conversionConfig.revisionHistoryHeaders)
if ($revisionColumnOrder.Count -eq 0 -or $revisionHistoryHeaders.Count -eq 0) {
    throw 'Revision history column configuration is incomplete.'
}
if ($revisionColumnOrder.Count -ne $revisionHistoryHeaders.Count) {
    throw 'Revision history column order and header counts do not match.'
}

$revisionRows = ConvertTo-RevisionRows -RevisionHistory $revisionHistory -ColumnOrder $revisionColumnOrder
$labelValueMap = @{}
foreach ($property in $conversionConfig.headerBandLabelFields.PSObject.Properties) {
    $field = [string]$property.Value
    if (-not $latestRevision.PSObject.Properties[$field]) {
        throw "Latest revision history entry is missing the '$field' field."
    }
    $labelValueMap[[string]$property.Name] = [string]$latestRevision.$field
}

$coverValues = @{}
foreach ($property in $metadata.PSObject.Properties) {
    if ($property.Name -eq 'revisionHistory') { continue }
    if ($null -eq $property.Value -or $property.Value -is [string] -or $property.Value.GetType().IsValueType) {
        $coverValues[$property.Name] = [string]$property.Value
    }
}
if (-not $coverValues.ContainsKey('documentSubtitle')) { $coverValues['documentSubtitle'] = '' }
if (-not $coverValues.ContainsKey('version')) { $coverValues['version'] = [string]$latestRevision.version }

$outputDirectory = Join-Path $documentRoot $candidate.SourceDirName
$outputPath = Join-Path $outputDirectory ([string]$metadata.documentTitle + '.xlsx')
if ((Test-Path -LiteralPath $outputPath -PathType Leaf) -and -not $Force) {
    throw "Output already exists. Specify -Force to replace it: $outputPath"
}
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null

$temporaryPath = Join-Path $outputDirectory ('.build-' + [guid]::NewGuid().ToString('N') + '.xlsx')
$excel = $null
$targetWorkbook = $null
$sourceWorkbook = $null
$coverSheet = $null
$revisionSheet = $null
$sourceBodySheet = $null
$afterSheet = $null
$bodySheet = $null
$completed = $false

try {
    Copy-Item -LiteralPath $commonTemplates[0].FullName -Destination $temporaryPath

    $excel = New-ExcelComApp
    $targetWorkbook = $excel.Workbooks.Open($temporaryPath)
    $excel.Calculation = -4135
    if ($targetWorkbook.Worksheets.Count -ne 2) {
        throw "The common workbook must contain exactly two worksheets; found $($targetWorkbook.Worksheets.Count)."
    }

    $sourceWorkbook = $excel.Workbooks.Open($candidate.TemplatePath, 0, $true)
    $sourceBodySheet = $sourceWorkbook.Worksheets.Item([string]$definition.name)
    $afterSheet = $targetWorkbook.Worksheets.Item($targetWorkbook.Worksheets.Count)
    $sourceBodySheet.Copy([System.Type]::Missing, $afterSheet)
    $bodySheet = $targetWorkbook.Worksheets.Item([string]$definition.name)
    if ($null -eq $bodySheet) {
        throw "Worksheet '$($definition.name)' was not copied into the output workbook."
    }

    $sourceWorkbook.Close($false)
    $sourceBodySheet = $null
    $sourceWorkbook = $null

    $coverSheet = $targetWorkbook.Worksheets.Item(1)
    $revisionSheet = $targetWorkbook.Worksheets.Item(2)
    Set-MetadataPlaceholders -Worksheet $coverSheet -Values $coverValues
    Set-HeaderBandValues -Worksheet $revisionSheet -LabelValueMap $labelValueMap

    $revisionHeaderRow = Find-HeaderRowNumber -Worksheet $revisionSheet -Headers $revisionHistoryHeaders
    $revisionColumnMap = Get-HeaderColumnMap -Worksheet $revisionSheet -HeaderRow $revisionHeaderRow -Headers $revisionHistoryHeaders
    $revisionDataStartRow = Get-DataStartRow -Worksheet $revisionSheet -HeaderRow $revisionHeaderRow -ColumnMap $revisionColumnMap
    Set-BodyTableData -Worksheet $revisionSheet -DataStartRow $revisionDataStartRow -ColumnMap $revisionColumnMap -Headers $revisionHistoryHeaders -Rows $revisionRows

    Set-HeaderBandValues -Worksheet $bodySheet -LabelValueMap $labelValueMap
    $table = Get-MarkdownTableData -Path $markdownPath -AllowMissingTable
    if ($candidate.SourceDirName -eq '02_業務一覧') {
        $table.Headers = @($table.Headers | ForEach-Object {
            if ($_ -eq '業務大分類') { '業務大分類名' } else { $_ }
        })
    }
    $headerRow = 4
    $used = $bodySheet.UsedRange
    $headers = @(for ($col = $used.Column; $col -lt $used.Column + $used.Columns.Count; $col++) {
        $text = [string]$bodySheet.Cells($headerRow, $col).Value2
        if ($text.Trim()) { $text }
    })
    if (-not $headers.Count) { throw "No table headers found on row $headerRow of '$($bodySheet.Name)'." }
    $sourceColumns = @{}
    for ($i = 0; $i -lt $table.Headers.Count; $i++) {
        $key = ConvertTo-NormalizedHeaderText $table.Headers[$i]
        if ($sourceColumns.ContainsKey($key)) { throw "Duplicate column '$key' in '$markdownPath'." }
        $sourceColumns[$key] = $i
    }
    $templateKeys = @($headers | ForEach-Object { ConvertTo-NormalizedHeaderText $_ })
    foreach ($key in $sourceColumns.Keys) {
        if ($key -notin $templateKeys) { throw "Unexpected column '$key' in '$markdownPath'." }
    }
    $columnMap = Get-HeaderColumnMap -Worksheet $bodySheet -HeaderRow $headerRow -Headers $headers
    $dataStartRow = Get-DataStartRow -Worksheet $bodySheet -HeaderRow $headerRow -ColumnMap $columnMap
    $rows = @(foreach ($record in $table.Rows) {
        if ($record.Count -gt $table.Headers.Count) { throw "Too many cells in a row in '$markdownPath'." }
        ,@(foreach ($key in $templateKeys) {
            if ($sourceColumns.ContainsKey($key) -and $sourceColumns[$key] -lt $record.Count) {
                [string]$record[$sourceColumns[$key]]
            } else { '' }
        })
    })
    if (-not $rows.Count) { $rows = ,(@('') * $headers.Count) }
    Set-BodyTableData -Worksheet $bodySheet -DataStartRow $dataStartRow -ColumnMap $columnMap -Headers $headers -Rows $rows
    $excluded = @($definition.verticalMergeExcludedHeaders)
    for ($i = 0; $i -lt $headers.Count; $i++) {
        $key = $templateKeys[$i]
        if ($key -in @('備考','最小値','最大値','デフォルト値')) { continue }
        $column = $columnMap[$headers[$i]].StartCol
        $blanks = @(for ($row = 0; $row -lt $rows.Count; $row++) {
            if ([string]::IsNullOrWhiteSpace($rows[$row][$i])) {
                $bodySheet.Cells($dataStartRow + $row, $column).Address()
            }
        })
        if ($blanks.Count) {
            $excluded += $headers[$i]
            Set-MissingExcelContent $bodySheet $markdownPath $key $blanks
        }
    }
    Merge-VerticalRepeatedCells -Worksheet $bodySheet -DataStartRow $dataStartRow -Headers $headers -ColumnMap $columnMap -Rows $rows -ExcludeHeaders $excluded
    if ($definition.printLastColumn) {
        Set-ListPrintArea -Worksheet $bodySheet -LastColumn $definition.printLastColumn -DataStartRow $dataStartRow -RowCount $rows.Count
    }

    $targetWorkbook.Save()
    $targetWorkbook.Close($false)
    $targetWorkbook = $null

    $afterSheet = $null
    $coverSheet = $null
    $revisionSheet = $null
    $bodySheet = $null
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()

    if ((Test-Path -LiteralPath $outputPath -PathType Leaf) -and -not $Force) {
        throw "Output appeared during the build. Specify -Force to replace it: $outputPath"
    }
    Move-Item -LiteralPath $temporaryPath -Destination $outputPath -Force
    $completed = $true
    Write-Output "Created $outputPath"
} finally {
    if ($sourceWorkbook) {
        $sourceWorkbook.Close($false)
        $sourceWorkbook = $null
    }
    if ($targetWorkbook) {
        $targetWorkbook.Close($false)
        $targetWorkbook = $null
    }

    $sourceBodySheet = $null
    $afterSheet = $null
    $coverSheet = $null
    $revisionSheet = $null
    $bodySheet = $null
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()

    if ($excel) { Close-ExcelComApp -Excel $excel }
    if (-not $completed -and (Test-Path -LiteralPath $temporaryPath -PathType Leaf)) {
        Remove-Item -LiteralPath $temporaryPath -Force
    }
}
