[CmdletBinding()]
param([switch]$Force)

$ErrorActionPreference = 'Stop'
$documentRoot = Split-Path -Parent $PSScriptRoot
$basicScripts = Join-Path $documentRoot '..\01_基本設計書\scripts'
. (Join-Path $basicScripts 'md2xlsx\lib\MarkdownTable.ps1')
. (Join-Path $basicScripts 'md2xlsx\lib\ExcelCom.ps1')

$title = 'ソフトウェアフレームワーク機能一覧'
$annexName = "別紙_$title"
$sourceRoot = Join-Path $documentRoot "source\$annexName"
$fileName = "$annexName.xlsx"
$outputPath = Join-Path $documentRoot $fileName
if ((Test-Path -LiteralPath $outputPath) -and -not $Force) {
    throw "Output already exists. Specify -Force to replace it: $outputPath"
}

$metadata = Get-Content -LiteralPath (Join-Path $sourceRoot 'document-metadata.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$config = Get-Content -LiteralPath (Join-Path $basicScripts 'md2xlsx\config\document-targets.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$revisions = @($metadata.revisionHistory)
if ($revisions.Count -eq 0 -or -not $revisions[0]) { throw 'Revision history is required.' }
$revisionRows = [System.Collections.Generic.List[object]]::new()
foreach ($revision in $revisions) {
    $values = foreach ($field in $config.revisionHistoryColumnOrder) {
        if ([string]::IsNullOrWhiteSpace($revision.$field)) { throw "Missing revision history field: $field" }
        [string]$revision.$field
    }
    $revisionRows.Add(@($values))
}
$coverValues = @{}
foreach ($field in 'procurementTitle', 'documentType', 'documentTitle', 'date', 'organization') {
    if ([string]::IsNullOrWhiteSpace($metadata.$field)) { throw "Missing document metadata field: $field" }
    $coverValues[$field] = [string]$metadata.$field
}
$coverValues['documentSubtitle'] = [string]$metadata.documentSubtitle
$coverValues['version'] = [string]$revisions[-1].version
$tokens = @{}
foreach ($field in $coverValues.Keys) {
    foreach ($open in '{', '｛') {
        foreach ($close in '}', '｝') { $tokens["$open$field$close"] = $coverValues[$field] }
    }
}
$labels = @{}
foreach ($label in $config.headerBandLabelFields.PSObject.Properties) {
    $labels[$label.Name] = [string]$revisions[-1].($label.Value)
}

$markdownPath = Join-Path $sourceRoot "$title.md"
$groups = [ordered]@{}
$headers = @()
$languageColumn = -1
$lineNumber = 0
foreach ($line in Get-Content -LiteralPath $markdownPath -Encoding UTF8) {
    $lineNumber++
    if (-not $line.TrimStart().StartsWith('|')) { continue }
    if ($line -notmatch '^\s*\|(.*)\|\s*$') { throw "Invalid table row at line $lineNumber in $markdownPath" }
    $cells = @($Matches[1] -split '(?<!\\)\|' | ForEach-Object { ConvertFrom-MarkdownCell ($_ -replace '\\\|', '|') })
    if ($cells.Count -ne 8) { throw "Expected eight columns at line $lineNumber in $markdownPath" }
    if ($cells[0] -eq 'No' -and $cells[1] -eq '分類') {
        if ($headers.Count -gt 0 -and ($headers -join '|') -cne ($cells -join '|')) {
            throw "Inconsistent table headers at line $lineNumber in $markdownPath"
        }
        $headers = $cells
        $languageColumn = [array]::IndexOf($headers, '開発言語')
        if ($languageColumn -lt 0) { throw "Missing 開発言語 header at line $lineNumber in $markdownPath" }
        continue
    }
    if ($line -match '^\s*\|(?:\s*:?-{3,}:?\s*\|)+\s*$') { continue }
    $category = $cells[1]
    if ($headers.Count -eq 0 -or $cells[0] -notmatch '^\d+$' -or -not $category -or -not $cells[2]) {
        throw "Invalid feature row at line $lineNumber in $markdownPath"
    }
    $sheetName = $category
    if ($category -eq 'フレームワーク（バックエンド）') {
        $language = $cells[$languageColumn]
        if (-not $language) { throw "Missing backend development language at line $lineNumber in $markdownPath" }
        $sheetName = "フレームワーク（バックエンド・${language}）"
    }
    if ($sheetName.Length -gt 31 -or $sheetName -match '[:\\/?*\[\]\x00-\x1f]|^''|''$|^(表紙|改版履歴|History)$') {
        throw "Invalid worksheet name '$sheetName' at line $lineNumber in $markdownPath"
    }
    if (-not $groups.Contains($sheetName)) { $groups[$sheetName] = [System.Collections.Generic.List[object]]::new() }
    $cells[0] = [double]($groups[$sheetName].Count + 1)
    $groups[$sheetName].Add($cells)
}
if ($groups.Count -eq 0) { throw "No feature rows found in $markdownPath" }

function Write-FeatureTable {
    param($Sheet, [string[]]$Headers, $Columns, [int]$StartRow, $Rows)

    $endRow = $startRow + $Rows.Count - 1
    $firstCol = $columns[$Headers[0]].StartCol
    $lastCol = $columns[$Headers[-1]].EndCol
    $sample = $Sheet.Range($Sheet.Cells($startRow, $firstCol), $Sheet.Cells($startRow, $lastCol))
    $table = $Sheet.Range($sample.Cells.Item(1, 1), $Sheet.Cells($endRow, $lastCol))
    $sample.UnMerge()
    if ($Rows.Count -gt 1) { $table.FillDown() | Out-Null }

    $widths = @{}
    for ($i = 0; $i -lt $Headers.Count; $i++) {
        $column = $columns[$Headers[$i]]
        $anchor = $Sheet.Range($Sheet.Cells($startRow, $column.StartCol), $Sheet.Cells($endRow, $column.StartCol))
        $anchor.NumberFormat = if ($Headers[$i] -eq 'No') { '0' } else { '@' }
        $anchor.WrapText = $true
        $values = [object[,]]::new($Rows.Count, 1)
        for ($r = 0; $r -lt $Rows.Count; $r++) { $values[$r, 0] = $Rows[$r][$i] }
        $anchor.GetType().InvokeMember('Value2', [Reflection.BindingFlags]::SetProperty, $null, $anchor, [object[]](,$values)) | Out-Null

        # Fit the text at the field's full width before restoring the horizontal merges.
        if ($column.EndCol -gt $column.StartCol) {
            $anchorColumn = $anchor.EntireColumn
            $widths[$i] = $anchorColumn.ColumnWidth
            $width = 0
            for ($c = $column.StartCol; $c -le $column.EndCol; $c++) { $width += $Sheet.Columns($c).ColumnWidth }
            $anchorColumn.ColumnWidth = $width
        }
    }
    $table.Rows.AutoFit() | Out-Null
    $heights = @(for ($row = $startRow; $row -le $endRow; $row++) { $Sheet.Rows($row).RowHeight })
    foreach ($i in $widths.Keys) {
        $column = $columns[$Headers[$i]]
        $Sheet.Columns($column.StartCol).ColumnWidth = $widths[$i]
        $field = $Sheet.Range($Sheet.Cells($startRow, $column.StartCol), $Sheet.Cells($endRow, $column.EndCol))
        $field.Merge($true)
    }
    for ($r = 0; $r -lt $Rows.Count; $r++) { $Sheet.Rows($startRow + $r).RowHeight = $heights[$r] }
}

$bodyTemplate = Join-Path $PSScriptRoot "template\$annexName\$fileName"
$commonTemplate = Join-Path $basicScripts 'templates\00_共通\共通.xlsx'
$temporaryPath = Join-Path $documentRoot ('.build-' + [guid]::NewGuid().ToString('N') + '.xlsx')
$excel = $null
$workbook = $null
$template = $null
try {
    Copy-Item -LiteralPath $commonTemplate -Destination $temporaryPath
    $excel = New-ExcelComApp
    $workbook = $excel.Workbooks.Open($temporaryPath)
    $excel.Calculation = -4135
    $cover = $workbook.Worksheets.Item('表紙')
    Write-Verbose 'Filling cover and revision history'
    Set-PlaceholderTokens -Worksheet $cover -Replacements $tokens
    $history = $workbook.Worksheets.Item('改版履歴')
    Set-HeaderBandValues -Worksheet $history -LabelValueMap $labels
    $historyHeader = Find-HeaderRowNumber -Worksheet $history -Headers $config.revisionHistoryHeaders
    $historyColumns = Get-HeaderColumnMap -Worksheet $history -HeaderRow $historyHeader -Headers $config.revisionHistoryHeaders
    $historyStart = Get-DataStartRow -Worksheet $history -HeaderRow $historyHeader -ColumnMap $historyColumns
    Set-BodyTableData -Worksheet $history -DataStartRow $historyStart -ColumnMap $historyColumns -Headers $config.revisionHistoryHeaders -Rows $revisionRows

    $template = $excel.Workbooks.Open($bodyTemplate, 0, $true)
    $body = $template.Worksheets.Item('分類')
    Set-HeaderBandValues -Worksheet $body -LabelValueMap $labels
    $headerRow = Find-HeaderRowNumber -Worksheet $body -Headers $headers
    $columns = Get-HeaderColumnMap -Worksheet $body -HeaderRow $headerRow -Headers $headers
    $startRow = Get-DataStartRow -Worksheet $body -HeaderRow $headerRow -ColumnMap $columns
    foreach ($sheetName in $groups.Keys) {
        Write-Verbose "Filling $sheetName"
        $body.Copy([System.Type]::Missing, $workbook.Worksheets.Item($workbook.Worksheets.Count))
        $sheet = $workbook.Worksheets.Item($workbook.Worksheets.Count)
        $sheet.Name = $sheetName
        Write-FeatureTable -Sheet $sheet -Headers $headers -Columns $columns -StartRow $startRow -Rows $groups[$sheetName]
    }
    $cover.Activate()
    $excel.Calculation = -4105
    $workbook.Save()
    $workbook.Close($false)
    $workbook = $null

    Move-Item -LiteralPath $temporaryPath -Destination $outputPath -Force:$Force
    Write-Output "Created $outputPath"
} finally {
    try {
        if ($template) { $template.Close($false) }
        if ($workbook) { $workbook.Close($false) }
    } finally {
        $body = $sheet = $cover = $history = $template = $workbook = $null
        try {
            if ($excel) { Close-ExcelComApp -Excel $excel }
        } finally {
            if (Test-Path -LiteralPath $temporaryPath) { Remove-Item -LiteralPath $temporaryPath -Force }
        }
    }
}
