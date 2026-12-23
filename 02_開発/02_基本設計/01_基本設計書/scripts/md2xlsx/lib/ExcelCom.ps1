# scripts/md2xlsx 用の Excel COM 自動化ヘルパー。
# Excel PIA/interop アセンブリの参照なしで動作させるため、
# Microsoft.Office.Interop.Excel の列挙名ではなく数値リテラルを使用している：
#   xlCenter = -4108, xlShiftDown = -4121

function New-ExcelComApp {
    $excel = New-Object -ComObject Excel.Application
    try {
        $excel.Visible = $false
        $excel.DisplayAlerts = $false
        $excel.ScreenUpdating = $false
        $excel.EnableEvents = $false
    } catch {
        # 注意：プロパティ設定の途中で例外が起きた場合でも、ここで
        # 確実に後始末しておかないと EXCEL.EXE プロセスが残留してしまう
        # （過去に実機で確認済み）。
        Close-ExcelComApp -Excel $excel
        throw
    }
    return $excel
}

function Close-ExcelComApp {
    param($Excel)
    if ($null -eq $Excel) { return }
    try { $Excel.Quit() } catch { }
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($Excel) | Out-Null
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
}

function Get-DesignTextHeight {
    param($Area, [double]$FontSize, [string]$Text)

    $width = [Math]::Max(1, [double]$Area.Width - 6)
    $lines = 0
    foreach ($line in ($Text -split "`n")) {
        $wide = [regex]::Matches($line, '[^\u0020-\u007e]').Count
        $lines += [Math]::Max(1, [Math]::Ceiling(($line.Length + $wide) * $FontSize / (2 * $width)))
    }
    return $lines * ($FontSize + 4) + 2
}

function ConvertTo-NormalizedHeaderText {
    <#
        すべての空白文字（折り返されたテンプレートセル内に含まれる改行や
        全角スペースを含む）を取り除くことで、見出しテキストの比較が
        xlsx に埋め込まれた偶発的な改行/空白の影響を受けないようにする。
    #>
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    return ($Text -replace '[\s\u3000]+', '')
}

function Find-HeaderRowNumber {
    <#
        ワークシートの使用済み範囲（先頭N行）を走査し、指定されたテーブル見出しに
        セルのテキスト値が最もよく一致する行番号を返す。
    #>
    param($Worksheet, [string[]]$Headers, [int]$MaxScanRow = 30)

    $used = $Worksheet.UsedRange
    $firstRow = $used.Row
    $lastRow = [Math]::Min($used.Row + $used.Rows.Count - 1, $firstRow + $MaxScanRow - 1)
    $firstCol = $used.Column
    $lastCol = $used.Column + $used.Columns.Count - 1

    $normHeaders = @($Headers | ForEach-Object { ConvertTo-NormalizedHeaderText $_ })

    $bestRow = -1
    $bestScore = -1
    for ($r = $firstRow; $r -le $lastRow; $r++) {
        $texts = New-Object System.Collections.Generic.HashSet[string]
        for ($c = $firstCol; $c -le $lastCol; $c++) {
            $v = $Worksheet.Cells($r, $c).Value2
            if ($null -ne $v -and -not [string]::IsNullOrWhiteSpace([string]$v)) {
                [void]$texts.Add((ConvertTo-NormalizedHeaderText ([string]$v)))
            }
        }
        $score = 0
        foreach ($h in $normHeaders) { if ($texts.Contains($h)) { $score++ } }
        if ($score -gt $bestScore) { $bestScore = $score; $bestRow = $r }
    }

    if ($bestRow -lt 0 -or $bestScore -lt $Headers.Count) {
        throw "見出し行を確実に特定できませんでした（最良一致：$bestRow 行目で $bestScore / $($Headers.Count) 個一致）。"
    }
    return $bestRow
}

function Get-HeaderColumnMap {
    <#
        各見出しについて、テンプレートの見出し行上で一致するセルを特定し
        （空白正規化後に照合するため、折り返されたテンプレートセル内の改行で
        一致判定が崩れることはない）、その列幅（結合されている場合は既存の
        結合範囲をフィールド幅として使用し、結合されていない場合は幅1）を
        記録する。
        戻り値は順序付きハッシュテーブル：headerText -> @{ StartCol; EndCol }
    #>
    param($Worksheet, [int]$HeaderRow, [string[]]$Headers)

    $used = $Worksheet.UsedRange
    $firstCol = $used.Column
    $lastCol = $used.Column + $used.Columns.Count - 1

    $normToOriginal = [ordered]@{}
    foreach ($h in $Headers) { $normToOriginal[(ConvertTo-NormalizedHeaderText $h)] = $h }

    $map = [ordered]@{}
    for ($col = $firstCol; $col -le $lastCol; $col++) {
        $v = $Worksheet.Cells($HeaderRow, $col).Value2
        if ($null -eq $v) { continue }
        $normText = ConvertTo-NormalizedHeaderText ([string]$v)
        if ([string]::IsNullOrWhiteSpace($normText)) { continue }
        if ($normToOriginal.Contains($normText)) {
            $originalHeader = $normToOriginal[$normText]
            if (-not $map.Contains($originalHeader)) {
                $cell = $Worksheet.Cells($HeaderRow, $col)
                $width = 1
                if ($cell.MergeCells) { $width = $cell.MergeArea.Columns.Count }
                $map[$originalHeader] = [pscustomobject]@{ StartCol = $col; EndCol = ($col + $width - 1) }
            }
        }
    }

    $missing = $Headers | Where-Object { -not $map.Contains($_) }
    if ($missing.Count -gt 0) {
        Write-Warning "テンプレート上で見つからなかった見出し列があります：$($missing -join ', ')"
    }
    return $map
}

function Get-DataStartRow {
    <#
        見出しの直下にある最初のデータ行を決定する。単純な単一行見出し
        （データは HeaderRow + 1 から開始）と、一部/全部の列が見出し行＋
        1行以上の補助ラベル/ヒント行（例：「yyyy/mm/dd」形式のヒントが
        下に結合されたラベル行）にまたがって縦結合されている複数行見出しの
        両方に対応する - データは、マッピングされた全列の中で最も深い
        見出し結合範囲の直後から開始する。
    #>
    param($Worksheet, [int]$HeaderRow, $ColumnMap)

    $maxBottom = $HeaderRow
    foreach ($key in $ColumnMap.Keys) {
        $info = $ColumnMap[$key]
        $cell = $Worksheet.Cells($HeaderRow, $info.StartCol)
        $bottom = $HeaderRow
        if ($cell.MergeCells) {
            $area = $cell.MergeArea
            $bottom = $area.Row + $area.Rows.Count - 1
        }
        if ($bottom -gt $maxBottom) { $maxBottom = $bottom }
    }
    return $maxBottom + 1
}

function Get-TemplateRowCapacity {
    <#
        見出し行の下にある連続した行のうち、見出しと同じ結合列レイアウトを
        既に持っている行数（＝テンプレートがあらかじめ用意している空の
        データ行）を数える。一致しない最初の行で数え上げを止める。
    #>
    param($Worksheet, [int]$DataStartRow, $ColumnMap, [int]$MaxRows = 500)

    $capacity = 0
    for ($i = 0; $i -lt $MaxRows; $i++) {
        $r = $DataStartRow + $i
        $allMatch = $true
        foreach ($key in $ColumnMap.Keys) {
            $info = $ColumnMap[$key]
            $expectedWidth = $info.EndCol - $info.StartCol + 1
            if ($expectedWidth -le 1) { continue }
            $cell = $Worksheet.Cells($r, $info.StartCol)
            $actualWidth = 1
            if ($cell.MergeCells) { $actualWidth = $cell.MergeArea.Columns.Count }
            if ($actualWidth -ne $expectedWidth) { $allMatch = $false; break }
        }
        if (-not $allMatch) { break }
        $capacity++
    }
    return $capacity
}

function Add-TemplateTableRows {
    param($Worksheet, [int]$DataStartRow, [int]$InsertAt, [int]$Count, [int]$LastColumn, [switch]$FormatsOnly)

    $lastNewRow = $InsertAt + $Count - 1
    $printAreaAddress = $Worksheet.PageSetup.PrintArea
    $printStart = $null
    if ($printAreaAddress) {
        $printArea = $Worksheet.Range($printAreaAddress)
        if ($printArea.Areas.Count -eq 1 -and ($printArea.Row + $printArea.Rows.Count -eq $InsertAt) -and
            $printArea.Row -le $DataStartRow) {
            $printStart = $printArea.Cells.Item(1, 1).Address()
            $printLastCol = $printArea.Column + $printArea.Columns.Count - 1
        }
    }
    [void]$Worksheet.Rows("${InsertAt}:$lastNewRow").Insert(-4121)
    $sampleRow = if ($InsertAt -eq $DataStartRow) { $DataStartRow + $Count } else { $DataStartRow }
    $sample = $Worksheet.Range($Worksheet.Cells($sampleRow, 1), $Worksheet.Cells($sampleRow, $LastColumn))
    $height = $sample.EntireRow.RowHeight
    for ($row = $InsertAt; $row -le $lastNewRow; $row++) {
        $target = $Worksheet.Range($Worksheet.Cells($row, 1), $Worksheet.Cells($row, $LastColumn))
        if ($FormatsOnly) {
            [void]$sample.Copy()
            [void]$target.PasteSpecial(-4122)
        } else {
            [void]$sample.Copy($target)
        }
        $target.EntireRow.RowHeight = $height
    }
    if ($FormatsOnly) { $Worksheet.Application.CutCopyMode = 0 }
    if ($printStart) {
        $Worksheet.PageSetup.PrintArea = $Worksheet.Range($Worksheet.Range($printStart), $Worksheet.Cells($lastNewRow, $printLastCol)).Address()
    }
}

function Set-BodyTableData {
    <#
        Markdownテーブルの各行を、DataStartRow から開始してワークシートに
        書き込む。各見出しフィールドについて、データセルに既存の結合が
        あれば解除し、値を左端のセルに書き込んだうえで、（今は結合解除
        された）内容に合わせて行の高さをオートフィットしてから、見出しの
        列幅に合わせてセルを再度横方向に結合する（行をまたぐ縦方向の結合は
        この関数の戻り後に Merge-VerticalRepeatedCells が別途処理する）。
        テンプレートがあらかじめ用意している行数より多くの行が必要な場合は、
        最初のテンプレート行の書式を使って容量を拡張する。

        行高さオートフィットに関する注意点：
          - Excel の Rows.AutoFit() は、結合セルを含む行については正しい
            高さを計算できない（Excel の昔からの制限で、結合セルの内容を
            完全に無視してしまう）。これを回避するため、複数列にまたがる
            各フィールドの左端（「アンカー」）列を一時的にフィールドの
            結合後の幅いっぱいまで広げ（AutoFit が値の折り返し先と同じ
            実効幅を認識できるようにする）、データ行範囲全体に対して
            AutoFit を1回実行してから、列幅を元に戻している。
          - 別件として、WrapText セルを再結合する（Range.Merge()）と、
            Excel がその行の高さを誤った（極端に大きい）推定値で黙って
            再計算/上書きしてしまうことがある - これは上記の容量拡張用
            Copy()/Insert() で作成された行で特に発生することが確認されて
            おり、テンプレート本来のデータ行では発生しない。これを無条件に
            防ぐため、AutoFit 直後に計算された高さを取得しておき、すべての
            結合処理が完了した後の最終補正ステップとして再適用している。
    #>
    param($Worksheet, [int]$DataStartRow, $ColumnMap, [string[]]$Headers, $Rows)

    $needed = $Rows.Count
    $capacity = Get-TemplateRowCapacity -Worksheet $Worksheet -DataStartRow $DataStartRow -ColumnMap $ColumnMap -MaxRows $needed
    if ($needed -gt $capacity -and $capacity -gt 0) {
        $used = $Worksheet.UsedRange
        Add-TemplateTableRows $Worksheet $DataStartRow ($DataStartRow + $capacity) ($needed - $capacity) ($used.Column + $used.Columns.Count - 1) -FormatsOnly
    }

    $wrapSettings = @{}
    # --- パス1：各フィールドのアンカーセルに値を書き込む（この時点ではまだ結合解除のまま） ---
    for ($r = 0; $r -lt $Rows.Count; $r++) {
        $targetRow = $DataStartRow + $r
        $values = $Rows[$r]
        for ($h = 0; $h -lt $Headers.Count; $h++) {
            $headerName = $Headers[$h]
            if (-not $ColumnMap.Contains($headerName)) { continue }
            $info = $ColumnMap[$headerName]
            $range = $Worksheet.Range($Worksheet.Cells($targetRow, $info.StartCol), $Worksheet.Cells($targetRow, $info.EndCol))
            $anchorCell = $Worksheet.Cells($targetRow, $info.StartCol)
            $wrapSettings["$targetRow,$h"] = $anchorCell.WrapText
            if ($range.MergeCells) { $range.UnMerge() }
            $range.ClearContents()
            $value = if ($h -lt $values.Count) { [string]$values[$h] } else { '' }
            $anchorCell.NumberFormat = '@'
            $anchorCell.Value2 = $value
            $anchorCell.WrapText = $wrapSettings["$targetRow,$h"]
        }
    }

    # --- パス2：アンカー列を一時的に広げたうえで、内容に合わせて行の高さをオートフィット ---
    $rowHeights = @{}
    if ($Rows.Count -gt 0) {
        $topRow = $DataStartRow
        $bottomRow = $DataStartRow + $Rows.Count - 1

        $savedWidths = @{}
        foreach ($headerName in $Headers) {
            if (-not $ColumnMap.Contains($headerName)) { continue }
            $info = $ColumnMap[$headerName]
            if ($info.EndCol -le $info.StartCol) { continue }
            $totalWidth = 0
            for ($c = $info.StartCol; $c -le $info.EndCol; $c++) {
                $totalWidth += $Worksheet.Columns($c).ColumnWidth
            }
            if (-not $savedWidths.Contains($info.StartCol)) {
                $savedWidths[$info.StartCol] = $Worksheet.Columns($info.StartCol).ColumnWidth
            }
            $Worksheet.Columns($info.StartCol).ColumnWidth = $totalWidth
        }

        $Worksheet.Range($Worksheet.Cells($topRow, 1), $Worksheet.Cells($bottomRow, 1)).EntireRow.AutoFit() | Out-Null
        for ($rr = $topRow; $rr -le $bottomRow; $rr++) {
            $rowHeights[$rr] = $Worksheet.Rows($rr).RowHeight
        }

        foreach ($col in $savedWidths.Keys) {
            $Worksheet.Columns([int]$col).ColumnWidth = $savedWidths[$col]
        }
    }

    # --- パス3：見出しの列幅に合わせて各フィールドを再結合 ---
    for ($r = 0; $r -lt $Rows.Count; $r++) {
        $targetRow = $DataStartRow + $r
        for ($h = 0; $h -lt $Headers.Count; $h++) {
            $headerName = $Headers[$h]
            if (-not $ColumnMap.Contains($headerName)) { continue }
            $info = $ColumnMap[$headerName]
            if ($info.EndCol -gt $info.StartCol) {
                $range = $Worksheet.Range($Worksheet.Cells($targetRow, $info.StartCol), $Worksheet.Cells($targetRow, $info.EndCol))
                $range.Merge() | Out-Null
            }
            $Worksheet.Cells($targetRow, $info.StartCol).WrapText = $wrapSettings["$targetRow,$h"]
        }
    }

    # --- パス4：上記の結合処理によって Excel が高さを黙って再計算/上書き
    #     してしまった場合に備え、AutoFit で計算済みの高さを再適用する ---
    foreach ($targetRow in $rowHeights.Keys) {
        $Worksheet.Rows([int]$targetRow).RowHeight = $rowHeights[$targetRow]
    }
}

function Set-ItemLogicalNameCell {
    param($Worksheet, [int]$Row, [int]$Depth)

    $anchor = @('C','D','E','F','G')[$Depth - 1]
    if ($Depth -gt 1) {
        [void]$Worksheet.Range("C${Row}:L${Row}").UnMerge()
        [void]$Worksheet.Range("${anchor}${Row}:L${Row}").Merge()
    }
    return "$anchor$Row"
}

function Set-LogicalNameBorders {
    param($Worksheet, [int]$Start, $Paths, [string]$EndColumn)

    if (-not $Paths.Count) { return }
    $anchors = @('C','D','E','F','G')
    $last = $Start + $Paths.Count - 1
    $block = $Worksheet.Range("C${Start}:${EndColumn}${last}")
    $block.Borders.Item(12).LineStyle = -4142 # xlInsideHorizontal
    $block.Borders.Item(11).LineStyle = -4142 # xlInsideVertical
    for ($i = 0; $i -lt $Paths.Count; $i++) {
        $row = $Start + $i
        $depth = $Paths[$i].Count - 1
        $indent = 0
        if ($i -gt 0) {
            # Start the horizontal rule after the common parent columns.
            while ($indent -lt $depth -and $indent -lt $Paths[$i - 1].Count -and
                $Paths[$i][$indent] -eq $Paths[$i - 1][$indent]) {
                $indent++
            }
        }
        $Worksheet.Range("$($anchors[$indent])${row}:${EndColumn}${row}").Borders.Item(8).LineStyle = 1 # xlEdgeTop
        for ($level = 1; $level -le $depth; $level++) {
            $Worksheet.Range("$($anchors[$level])$row").Borders.Item(7).LineStyle = 1 # xlEdgeLeft
        }
    }
    foreach ($edge in 7, 9, 10) { $block.Borders.Item($edge).LineStyle = 1 }
}

function Set-ListPrintArea {
    param($Worksheet, [string]$LastColumn, [int]$DataStartRow, [int]$RowCount)

    $lastRow = $DataStartRow + $RowCount - 1
    $pageSetup = $Worksheet.PageSetup
    $pageSetup.PrintArea = '$A$1:${0}${1}' -f $LastColumn, $lastRow
    $pageSetup.PrintTitleRows = '$1:${0}' -f ($DataStartRow - 1)
    $pageSetup.Zoom = $false
    $pageSetup.FitToPagesWide = 1
    $pageSetup.FitToPagesTall = $false
}

function Merge-VerticalRepeatedCells {
    <#
        同じ列内で連続するデータ行のセルを、以下の条件がすべて成り立つ場合に
        縦方向に結合する（「先頭のキー列でグループ化された一覧」の
        ドキュメントを人手でExcel上に整形する際の挙動を再現している）：
          - そのセルの値が、直上のセルの値と等しい、かつ
          - それより左側のすべての列（先頭の「No」/「項番」列を除く）も、
            同じ行において直上の値と等しい値を持つ。
        先頭の「No」/「項番」列自体は結合の対象にも左側チェックの対象にも
        ならない（各行で一意であることが前提のため）。
        この関数は、Set-BodyTableData が DataStartRow から Rows を書き込んだ
        後に呼び出す必要がある（グループ化の判定には同じ Rows データを使用
        し、シートからセルの値を読み直すことはしない）。
    #>
    param($Worksheet, [int]$DataStartRow, [string[]]$Headers, $ColumnMap, $Rows, [string[]]$ExcludeHeaders)

    $rowCount = $Rows.Count
    if ($rowCount -lt 2) { return }
    if ($Headers.Count -lt 2) { return }

    $startIdx = 0
    if ($Headers[0] -eq 'No' -or $Headers[0] -eq '項番') { $startIdx = 1 }

    for ($i = $startIdx; $i -lt $Headers.Count; $i++) {
        $header = $Headers[$i]
        if ($header -in $ExcludeHeaders) { continue }
        if (-not $ColumnMap.Contains($header)) { continue }
        $info = $ColumnMap[$header]

        $continuesAbove = New-Object bool[] $rowCount
        for ($r = 1; $r -lt $rowCount; $r++) {
            $curRow = $Rows[$r]
            $prevRow = $Rows[$r - 1]
            $curVal = if ($i -lt $curRow.Count) { [string]$curRow[$i] } else { '' }
            $prevVal = if ($i -lt $prevRow.Count) { [string]$prevRow[$i] } else { '' }
            $sameAbove = ($curVal -eq $prevVal)
            $leftOk = $true
            for ($k = $startIdx; $k -lt $i; $k++) {
                $curLeft = if ($k -lt $curRow.Count) { [string]$curRow[$k] } else { '' }
                $prevLeft = if ($k -lt $prevRow.Count) { [string]$prevRow[$k] } else { '' }
                if ($curLeft -ne $prevLeft) { $leftOk = $false; break }
            }
            $continuesAbove[$r] = $sameAbove -and $leftOk
        }

        $r = 0
        while ($r -lt $rowCount) {
            $groupStart = $r
            $r2 = $r + 1
            while ($r2 -lt $rowCount -and $continuesAbove[$r2]) { $r2++ }
            if ($r2 - $groupStart -ge 2) {
                $topRow = $DataStartRow + $groupStart
                $bottomRow = $DataStartRow + $r2 - 1
                $range = $Worksheet.Range($Worksheet.Cells($topRow, $info.StartCol), $Worksheet.Cells($bottomRow, $info.EndCol))
                # 注意：範囲が複数の異なる既存の結合領域（例：単一行で結合
                # された見出し/データセルが複数ある状態）にまたがる場合、
                # MergeCells は単純な $false ではなく非boolean型の「混在
                # 状態」の値を返す。PowerShell の真偽判定ではこれを truthy
                # とみなしてしまい、誤って結合処理をスキップしてしまうため、
                # 現在の MergeCells 状態でガードせず、常に（再）結合する。
                $range.Merge() | Out-Null
            }
            $r = $r2
        }
    }
}

function Get-RevisionHeaderValues {
    param([Parameter(Mandatory)][object[]]$RevisionHistory)

    $first = $RevisionHistory[0]
    $last = $RevisionHistory[-1]
    foreach ($revision in @($first, $last)) {
        foreach ($field in 'author', 'date') {
            if ($null -eq $revision -or -not $revision.PSObject.Properties[$field]) {
                throw "The first and last revision history entries must include '$field'."
            }
        }
    }
    return @{
        '作成者' = [string]$first.author
        '作成日' = [string]$first.date
        '更新者' = [string]$last.author
        '更新日' = [string]$last.date
    }
}

function Set-HeaderBandValues {
    <#
        ワークシートの先頭付近の行を走査し、テキストが LabelValueMap の
        キーに一致するラベルセルを探し、そのラベルの直下（同じ列）の
        セルに対応する値を書き込む - テンプレートのラベル行/値行の
        レイアウト（例：1行目＝「作成者」ラベル、2行目＝値）に対応する。
    #>
    param($Worksheet, [hashtable]$LabelValueMap, [int]$MaxScanRow = 5)

    $used = $Worksheet.UsedRange
    $firstRow = $used.Row
    $lastRow = [Math]::Min($used.Row + $used.Rows.Count - 1, $firstRow + $MaxScanRow - 1)
    $firstCol = $used.Column
    $lastCol = $used.Column + $used.Columns.Count - 1

    for ($r = $firstRow; $r -le $lastRow; $r++) {
        for ($col = $firstCol; $col -le $lastCol; $col++) {
            $v = $Worksheet.Cells($r, $col).Value2
            if ($null -eq $v) { continue }
            $text = ([string]$v).Trim()
            if ([string]::IsNullOrWhiteSpace($text)) { continue }
            if ($LabelValueMap.Contains($text)) {
                $valueCell = $Worksheet.Cells($r + 1, $col)
                $valueCell.NumberFormat = '@'
                $valueCell.Value2 = $LabelValueMap[$text]
            }
        }
    }
}

function Set-PlaceholderTokens {
    <#
        ワークシート上の使用済みセルをすべて走査し、指定されたプレース
        ホルダトークン（例：表紙シートの固定/可変レイアウトトークン
        「｛version｝」/「｛date｝」）のいずれかをテキストに含むセルに
        ついて、同じセル内の周囲のリテラルテキストを保持したままトークンを
        その場で置き換える（例：「｛version｝版」-> 「1.0版」）。一致する
        トークンがないセルは完全に手を付けないため、ユーザーがデザインした
        テンプレートの書式/固定テキストが上書きされることはない。
    #>
    param($Worksheet, [hashtable]$Replacements)

    $used = $Worksheet.UsedRange
    $firstRow = $used.Row
    $lastRow = $used.Row + $used.Rows.Count - 1
    $firstCol = $used.Column
    $lastCol = $used.Column + $used.Columns.Count - 1

    for ($r = $firstRow; $r -le $lastRow; $r++) {
        for ($c = $firstCol; $c -le $lastCol; $c++) {
            $cell = $Worksheet.Cells($r, $c)
            $v = $cell.Value2
            if ($null -eq $v) { continue }
            $text = [string]$v
            $changed = $false
            foreach ($token in $Replacements.Keys) {
                if ($text.Contains($token)) {
                    $text = $text.Replace($token, [string]$Replacements[$token])
                    $changed = $true
                }
            }
            if ($changed) {
                $cell.NumberFormat = '@'
                $cell.Value2 = $text
            }
        }
    }
}
function Set-MissingExcelContent {
    param($Sheet, [string]$Path, [string]$Title, [string[]]$Blanks)

    Write-Warning "入力不足: $Path / $Title"
    $Sheet.Tab.Color = 0x00FFFF
    foreach ($address in $Blanks) {
        $Sheet.Range($address).MergeArea.Interior.Color = 0x00FFFF
    }
}
