param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = 'Stop'
$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false
try {
    $wb = $excel.Workbooks.Open($Path)
    try {
        $hist = $wb.Sheets.Item(2)
        $used = $hist.UsedRange
        $firstCol = $used.Column
        $lastCol = $used.Column + $used.Columns.Count - 1
        $firstRow = $used.Row
        $lastRow = $used.Row + $used.Rows.Count - 1
        Write-Host "UsedRange rows $firstRow..$lastRow cols $firstCol..$lastCol"
        Write-Host ("Col1 ColumnWidth={0} Width(pt)={1}" -f $hist.Columns(1).ColumnWidth, $hist.Columns(1).Width)
        Write-Host ("Col $lastCol ColumnWidth={0} Width(pt)={1}" -f $hist.Columns($lastCol).ColumnWidth, $hist.Columns($lastCol).Width)
        for ($r = $firstRow; $r -le [Math]::Min($lastRow, $firstRow + 10); $r++) {
            for ($c = $firstCol; $c -le $lastCol; $c++) {
                $cell = $hist.Cells($r, $c)
                $v = $cell.Value2
                if ($null -eq $v -or [string]::IsNullOrWhiteSpace([string]$v)) { continue }
                $endCol = $c
                if ($cell.MergeCells) {
                    $area = $cell.MergeArea
                    if ($area.Row -ne $r -or $area.Column -ne $c) { continue }
                    $endCol = $c + $area.Columns.Count - 1
                }
                Write-Host ("  r{0} c{1}-{2}: {3}" -f $r, $c, $endCol, (([string]$v) -replace "`n", '|'))
            }
        }
    } finally {
        $wb.Close($false)
    }
} finally {
    $excel.Quit()
}
