param([Parameter(Mandatory=$true)][string]$Path, [int]$MaxRow = 6)
$ErrorActionPreference = 'Stop'
$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false
try {
    $wb = $excel.Workbooks.Open($Path)
    try {
        $body = $wb.Sheets.Item(3)
        $used = $body.UsedRange
        $lastCol = $used.Column + $used.Columns.Count - 1
        $lastRow = $used.Row + $used.Rows.Count - 1
        Write-Host "UsedRange cols $($used.Column)..$lastCol rows $($used.Row)..$lastRow"
        Write-Host ("col1 ColumnWidth={0} Width(pt)={1}" -f $body.Columns(1).ColumnWidth, $body.Columns(1).Width)
        Write-Host ("col$lastCol ColumnWidth={0} Width(pt)={1}" -f $body.Columns($lastCol).ColumnWidth, $body.Columns($lastCol).Width)
        for ($r = 1; $r -le $MaxRow; $r++) {
            $c = 1
            $line = ""
            while ($c -le $lastCol) {
                $cell = $body.Cells($r, $c)
                $v = $cell.Value2
                $endCol = $c
                if ($cell.MergeCells) {
                    $area = $cell.MergeArea
                    $endCol = $area.Column + $area.Columns.Count - 1
                }
                if ($null -ne $v -and -not [string]::IsNullOrWhiteSpace([string]$v)) {
                    $text = ([string]$v) -replace "`n", '|'
                    $line += "[c$c-${endCol}:$text]"
                }
                $c = $endCol + 1
            }
            Write-Host "r${r}: $line"
        }
    } finally {
        $wb.Close($false)
    }
} finally {
    $excel.Quit()
}
