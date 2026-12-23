<#
    1つの本文シートのうち、メインテーブル部分（見出し行4 +、行5から始まるデータ
    テンプレート行）だけをリサイズし、右端を列 BQ（69）に揃えて、既に修正
    済みのヘッダ帯（1～2行目）と整合性を取る。1～2行目には一切手を付けない。
    フィールドごとの新セル数は呼び出し側が明示的に指定する（サンプルデータの
    文量に応じて決定）。

    DataRowCount の既定値は1：変換エンジンの Set-BodyTableData
    （lib/ExcelCom.ps1）は、ドキュメントのデータ行数がテンプレートの事前
    構築行数より多い場合は、最初のテンプレートデータ行の書式を必要な回数だけ
    コピーして行数を拡張するが、ドキュメントのデータ行数が少ない場合に事前
    構築の余分な行を削減するロジックは一切持たない。テンプレートに事前
    構築するデータ行を1行だけに絞ることで、どのドキュメントでも「余分な
    空白行」が残らない（どのドキュメントも最低1行はデータを持つ）。また、この
    スクリプト自身が行う Merge()/Borders の COM 呼び出し回数も最小化できる
    （DataRowCount を大きくすると、最初の何行かを超えたあたりから結合/罰線の
    書式が間歇的に適用されなくなる現象が確認されている - ロジックのバグで
    はなく COM の不安定性と思われる - 詳細はリポジトリメモリ参照）。

    OldMaxRow は、このスクリプトが行4からどこまで既存の内容/書式をクリアし、
    かつ新 DataRowCount を超えた余分な行を削除するかを制御する。既定値の30は、
    以前の DataRowCount=10 のレイアウト（行4～14）を余裕を持ってカバーする。
    それより多くの事前構築行を持つことが分かっているテンプレートでは増やすこと。
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Path,
    [Parameter(Mandatory = $true)]
    [int[]]$NewWidths,
    [int]$DataRowCount = 1,
    [int]$OldMaxRow = 30
)
$ErrorActionPreference = 'Stop'

function Get-RowFieldSpans {
    param($Worksheet, [int]$Row, [int]$MaxCol = 200)
    $spans = New-Object System.Collections.Generic.List[object]
    $c = 1
    while ($c -le $MaxCol) {
        $cell = $Worksheet.Cells($Row, $c)
        $v = $cell.Value2
        if ($null -eq $v -or [string]::IsNullOrWhiteSpace([string]$v)) { break }
        $endCol = $c
        if ($cell.MergeCells) {
            $area = $cell.MergeArea
            $endCol = $area.Column + $area.Columns.Count - 1
        }
        [void]$spans.Add([pscustomobject]@{ Text = [string]$v; StartCol = $c; EndCol = $endCol })
        $c = $endCol + 1
    }
    return $spans
}

function Set-StyledCell {
    param($Worksheet, [int]$Row, [int]$StartCol, [int]$EndCol, [string]$Text, [bool]$Bold, [int]$Interior, [int]$HAlign, [string]$NumberFormat)
    $range = $Worksheet.Range($Worksheet.Cells($Row, $StartCol), $Worksheet.Cells($Row, $EndCol))
    if ($range.MergeCells) { $range.UnMerge() }
    $range.ClearContents()
    $anchor = $Worksheet.Cells($Row, $StartCol)
    $anchor.NumberFormat = $NumberFormat
    $anchor.Value2 = $Text
    $anchor.Font.Bold = $Bold
    $anchor.Font.Size = 10
    $anchor.Interior.ColorIndex = $Interior
    $anchor.HorizontalAlignment = $HAlign
    $anchor.VerticalAlignment = -4108
    $range.WrapText = $true
    if ($EndCol -gt $StartCol) { $range.Merge() | Out-Null }
    $range.Borders.Item(7).LineStyle = 1
    $range.Borders.Item(8).LineStyle = 1
    $range.Borders.Item(9).LineStyle = 1
    $range.Borders.Item(10).LineStyle = 1
}

$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false
try {
    $wb = $excel.Workbooks.Open($Path)
    try {
        $body = $wb.Sheets.Item(3)

        $headerSpans = Get-RowFieldSpans -Worksheet $body -Row 4
        if ($headerSpans.Count -ne $NewWidths.Count) {
            throw "header field count ($($headerSpans.Count)) does not match NewWidths count ($($NewWidths.Count))"
        }
        $headerTexts = @($headerSpans | ForEach-Object { $_.Text })
        $oldLastCol = ($headerSpans | ForEach-Object { $_.EndCol } | Measure-Object -Maximum).Maximum
        $newLastCol = ($NewWidths | Measure-Object -Sum).Sum

        # 旧 row4..OldMaxRow の内容/結合を旧範囲全体でクリア（以前に何行構築
        # されていたかに関わらず、既存のデータ行をすべて消去）
        $clearLastCol = [Math]::Max($oldLastCol, $newLastCol)
        $clearRange = $body.Range($body.Cells(4, 1), $body.Cells($OldMaxRow, $clearLastCol))
        if ($clearRange.MergeCells) { $clearRange.UnMerge() }
        $clearRange.ClearContents()
        $clearRange.ClearFormats()

        $col = 1
        $starts = @()
        $ends = @()
        for ($i = 0; $i -lt $NewWidths.Count; $i++) {
            $startCol = $col
            $endCol = $col + $NewWidths[$i] - 1
            Set-StyledCell -Worksheet $body -Row 4 -StartCol $startCol -EndCol $endCol -Text $headerTexts[$i] -Bold $true -Interior 15 -HAlign -4108 -NumberFormat '@'
            $starts += $startCol
            $ends += $endCol
            $col = $endCol + 1
        }
        for ($r = 5; $r -lt (5 + $DataRowCount); $r++) {
            for ($i = 0; $i -lt $starts.Count; $i++) {
                Set-StyledCell -Worksheet $body -Row $r -StartCol $starts[$i] -EndCol $ends[$i] -Text '' -Bold $false -Interior -4142 -HAlign 1 -NumberFormat 'G/標準'
            }
        }

        $body.Rows(4).RowHeight = 30.8
        for ($r = 5; $r -lt (5 + $DataRowCount); $r++) { $body.Rows($r).RowHeight = 36 }

        # 新データ行ブロックを超えた余分な行（例：以前の大きい DataRowCount で
        # 作られた余分な事前構築行）は、単に書式をクリアするのではなく物理的に
        # 削除し、空の行オブジェクトが残って UsedRange を再び拡大させないようにする。
        $deleteFrom = 5 + $DataRowCount
        if ($deleteFrom -le $OldMaxRow) {
            $body.Rows("$deleteFrom`:$OldMaxRow").Delete() | Out-Null
        }

        Write-Host ("oldLastCol={0} newLastCol={1} (target 69)" -f $oldLastCol, $newLastCol)
        $wb.Save()
    } finally {
        $wb.Close($true)
    }
} finally {
    $excel.Quit()
}
