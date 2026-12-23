$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')

$excel = New-ExcelComApp
$book = $null
try {
    $commonDirectory = Get-ChildItem (Join-Path $PSScriptRoot 'templates') -Directory -Filter '00_*'
    $template = (Get-ChildItem -LiteralPath $commonDirectory.FullName -File -Filter '*.xlsx' | Where-Object Name -notlike '~$*').FullName
    $book = $excel.Workbooks.Open($template, 0, $true)
    $sheet = $book.Worksheets.Item(2)
    $config = Get-Content (Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $headers = @($config.revisionHistoryHeaders)
    $header = Find-HeaderRowNumber $sheet $headers
    $columns = Get-HeaderColumnMap $sheet $header $headers
    $start = Get-DataStartRow $sheet $header $columns
    $capacity = Get-TemplateRowCapacity $sheet $start $columns -MaxRows 15
    if ($capacity -ne 12) { throw "Expected 12 prepared revision rows, found $capacity." }
    $right = $columns[$headers[-1]].EndCol
    $sheet.PageSetup.PrintArea = $sheet.Range($sheet.Cells(1, 1), $sheet.Cells($start + $capacity - 1, $right)).Address()

    $column = $columns[$headers[3]].StartCol
    $first = $sheet.Cells($start, $column)
    $last = $sheet.Cells($start + $capacity - 1, $column)
    $first.HorizontalAlignment = -4108
    $first.VerticalAlignment = -4108
    $first.WrapText = $false
    $first.Interior.Color = 0xABCDEF
    $last.HorizontalAlignment = -4131
    $last.VerticalAlignment = -4160
    $last.WrapText = $true
    $last.Interior.Color = 0xFEDCBA
    $rows = @(for ($i = 1; $i -le 15; $i++) { ,@("v$i", '2026/12/23', '-', "Revision $i", 'Author', 'Approver') })
    Set-BodyTableData $sheet $start $columns $headers $rows
    for ($i = 12; $i -le 15; $i++) {
        $cell = $sheet.Cells($start + $i - 1, $column)
        $alignment = if ($i -eq 12) { -4131 } else { -4108 }
        $vertical = if ($i -eq 12) { -4160 } else { -4108 }
        $fill = if ($i -eq 12) { 0xFEDCBA } else { 0xABCDEF }
        if ($cell.Value2 -ne "Revision $i" -or $cell.HorizontalAlignment -ne $alignment -or
            $cell.VerticalAlignment -ne $vertical -or $cell.WrapText -ne ($i -eq 12) -or $cell.Interior.Color -ne $fill -or
            $cell.MergeArea.Columns.Count -ne ($columns[$headers[3]].EndCol - $column + 1)) {
            throw "Incorrect formatting or data on revision row $i."
        }
    }
    $area = $sheet.Range($sheet.PageSetup.PrintArea)
    if ($area.Row + $area.Rows.Count - 1 -lt $start + 14) { throw 'The added revision rows are outside the print area.' }

    $detail = $book.Worksheets.Add()
    $detail.Range('A5:D5').Merge()
    $detail.Range('A5').Value2 = 'Seed'
    $detail.Range('A5').WrapText = $true
    $detail.Rows(5).RowHeight = 24
    $detail.Range('A6').Value2 = 'Next section'
    Add-TemplateTableRows $detail 5 5 2 4
    foreach ($row in 5..7) {
        $cell = $detail.Range("A$row")
        if ($cell.Value2 -ne 'Seed' -or -not $cell.WrapText -or $cell.MergeArea.Columns.Count -ne 4 -or
            $detail.Rows($row).RowHeight -ne 24) { throw "The detail template was not copied to row $row." }
    }
    if ($detail.Range('A8').Value2 -ne 'Next section') { throw 'The following table section was not shifted.' }
    Write-Output 'Excel table expansion checks passed.'
} finally {
    if ($null -ne $book) { $book.Close($false) }
    Close-ExcelComApp $excel
}
