param([switch]$Force)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\MarkdownTable.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\Diagram.ps1')

Add-Type -AssemblyName System.Drawing

function Get-Section {
    param([string]$Text, [int]$Level, [string]$Title, [switch]$NullIfMissing)

    $pattern = '(?ms)^#{' + $Level + '}[ \t]+' + [regex]::Escape($Title) +
        '[ \t]*(?:\r?\n|\z)(.*?)(?=^#{1,' + $Level + '}[ \t]+|\z)'
    $matches = [regex]::Matches($Text, $pattern)
    if ($matches.Count -eq 0) {
        if ($NullIfMissing) { return $null }
        return ''
    }
    if ($matches.Count -gt 1) { throw "Expected one '$Title' section in '$markdownPath'." }
    return $matches[0].Groups[1].Value.Trim()
}

function Set-MissingScreenContent {
    param($Sheet, [string]$Title, [string[]]$Blanks)

    Set-MissingExcelContent $Sheet $markdownPath $Title $Blanks
}

function Get-ScreenIdentity {
    param([string]$Markdown, [string]$FolderName, [string]$Path)

    $title = [regex]::Match($Markdown, '(?m)^#[ \t]+画面設計書[ \t]*（([^：\r\n]+)：([^\r\n]+)')
    if (-not $title.Success -and $Markdown -notmatch '(?m)^#[ \t]+') { return @{ Id = ''; Name = '' } }
    $id = ConvertFrom-MarkdownCell ($title.Groups[1].Value)
    $prefix = "${id}_"
    if ($id -and $FolderName.StartsWith($prefix, [StringComparison]::Ordinal)) {
        $name = $FolderName.Substring($prefix.Length)
        $headingTail = ConvertFrom-MarkdownCell ($title.Groups[2].Value)
        if ($name -and $headingTail.StartsWith("$name）", [StringComparison]::Ordinal)) {
            return @{ Id = $id; Name = $name }
        }
    }
    throw "Expected '# 画面設計書（画面ID：画面名）' matching '$FolderName' in '$Path'."
}

function Read-Table {
    param([string]$Text, [string[]]$ExpectedHeaders, [string]$OptionalLastHeader)

    $table = [regex]::Match($Text, '(?m)^([ \t]*\|[^\r\n]*\|[ \t]*\r?\n)([ \t]*\|[\s:|\-]+\|[ \t]*\r?\n)((?:[ \t]*\|[^\r\n]*\|[ \t]*(?:\r?\n|$))*)')
    if (-not $table.Success) { return [pscustomobject]@{ Headers = @(); Rows = @(); MissingColumns = @() } }
    $headers = (ConvertFrom-MarkdownTableLines @($table.Groups[1].Value.Trim()))[0]
    $rows = ConvertFrom-MarkdownTableLines ($table.Groups[3].Value -split '\r?\n')
    $positional = -not $ExpectedHeaders
    if ($positional) { $ExpectedHeaders = $headers }
    if ($OptionalLastHeader -and $OptionalLastHeader -in $headers) {
        $ExpectedHeaders += $OptionalLastHeader
    }
    if ((-not $positional -and @($headers | Select-Object -Unique).Count -ne $headers.Count) -or
        @($headers | Where-Object { $_ -notin $ExpectedHeaders }).Count -or
        @($rows | Where-Object Count -gt $headers.Count).Count) {
        throw "Unexpected columns in table '$($headers -join ' | ')' in '$markdownPath'."
    }
    $indexes = if ($positional) { @(0..($headers.Count - 1)) } else {
        @(foreach ($header in $ExpectedHeaders) { [array]::IndexOf($headers, $header) })
    }
    return [pscustomobject]@{
        Headers = $headers
        MissingColumns = @(for ($i = 0; $i -lt $indexes.Count; $i++) { if ($indexes[$i] -lt 0) { $i } })
        Rows = @(foreach ($record in $rows) {
            ,@(foreach ($i in $indexes) { if ($i -ge 0 -and $i -lt $record.Count) { $record[$i] } else { '' } })
        })
    }
}

function Set-CellText {
    param($Cell, [string]$Text)

    $Cell.NumberFormat = '@'
    $Cell.Value2 = $Text
}

function Set-TableRow {
    param($Sheet, [int]$Row, [string[]]$Columns, [string[]]$Values)

    $height = [double]$Sheet.Rows.Item($Row).RowHeight
    for ($i = 0; $i -lt $Columns.Count; $i++) {
        $cell = $Sheet.Range("$($Columns[$i])$Row")
        Set-CellText $cell $Values[$i]
        $cell.WrapText = $true
        $size = [double]$cell.Font.Size
        $width = [Math]::Max(1, [double]$cell.MergeArea.Width - 6)
        $lines = 0
        foreach ($line in ($Values[$i] -split "`n")) {
            # Use full-em widths for Japanese text and half-em widths for Latin text.
            $wide = [regex]::Matches($line, '[^\u0020-\u007e]').Count
            $lines += [Math]::Max(1, [Math]::Ceiling(($line.Length + $wide) * $size / (2 * $width)))
        }
        $height = [Math]::Max($height, [Math]::Min(409, $lines * ($size + 4) + 2))
    }
    $Sheet.Rows.Item($Row).RowHeight = $height
}

function Write-TemplateTable {
    param($Sheet, [int]$Start, [int]$Capacity, [string]$EndColumn, [string[]]$Columns, $Rows, [switch]$LogicalName, [int[]]$LogicalLevels, [string]$Title, [string[]]$RequiredColumns = @())

    $count = [Math]::Max(1, $Rows.Count)
    $difference = $count - $Capacity
    if ($difference -gt 0) {
        $seed = $Start + $Capacity - 1
        $end = $seed + $difference - 1
        [void]$Sheet.Rows.Item("${seed}:$end").Insert(-4121)
        for ($row = $seed; $row -le $end; $row++) {
            $original = $end + 1
            [void]$Sheet.Range("A${original}:${EndColumn}${original}").Copy($Sheet.Range("A${row}:${EndColumn}${row}"))
        }
    } elseif ($difference -lt 0) {
        $firstUnused = $Start + $count
        $lastUnused = $Start + $Capacity - 1
        [void]$Sheet.Rows.Item("${firstUnused}:$lastUnused").Delete(-4162)
    }
    $blanks = @(for ($offset = 0; $offset -lt $count; $offset++) {
        $row = $Start + $offset
        $rowColumns = $Columns
        if ($LogicalName -or $LogicalLevels) {
            $anchor = if ($LogicalLevels) { @('C','D','E')[$LogicalLevels[$offset]] } else { 'C' }
            $range = $Sheet.Range("C${row}:N${row}")
            $range.UnMerge()
            $Sheet.Range("${anchor}${row}:N${row}").Merge()
            if ($LogicalLevels) {
                $rowColumns = @($Columns)
                $rowColumns[1] = $anchor
            }
        }
        $values = if ($offset -lt $Rows.Count) { $Rows[$offset] } else { @('') * $Columns.Count }
        Set-TableRow $Sheet $row $rowColumns $values
        for ($i = 0; $i -lt $rowColumns.Count; $i++) {
            if (($Rows.Count -eq 0 -or $Columns[$i] -in $RequiredColumns) -and [string]::IsNullOrWhiteSpace($values[$i])) {
                "$($rowColumns[$i])$row"
            }
        }
    })
    if ($blanks.Count) {
        Set-MissingScreenContent $Sheet $Title $blanks
    }
}

function Get-LogicalNameAliases {
    param($Rows)

    $keys = @{}
    foreach ($record in $Rows) {
        $parts = @($record[1..3] | Where-Object { $_ -and $_ -ne '-' } | ForEach-Object { $_ -replace '\(\*\d+\)$', '' })
        if (-not $parts.Count) { continue }
        $full = $parts -join '.'
        foreach ($key in @($parts -join '_'; $parts[-1])) {
            if (-not $keys.ContainsKey($key)) { $keys[$key] = $full }
            elseif ($keys[$key] -ne $full) { $keys[$key] = $null }
        }
    }
    return $keys
}

function Convert-LogicalNameColumn {
    param($Rows, [int]$Column, [hashtable]$Aliases)

    foreach ($record in $Rows) {
        $fragments = [regex]::Split($record[$Column], '([、，,\n])')
        for ($i = 0; $i -lt $fragments.Count; $i += 2) {
            $key = $fragments[$i].Trim()
            if ($Aliases[$key]) { $fragments[$i] = $fragments[$i].Replace($key, $Aliases[$key]) }
        }
        $record[$Column] = $fragments -join ''
    }
}

function Set-ScreenPrintPages {
    param($Sheet, [int]$MaxScale = 76, [int[]]$SectionStarts = @(), [int]$KeepTogetherThrough = 0)

    [void]$Sheet.Activate()
    $excel.ActiveWindow.View = 2 # xlPageBreakPreview
    $setup = $Sheet.PageSetup
    $area = $Sheet.Range($setup.PrintArea)
    $titles = $Sheet.Range($setup.PrintTitleRows)
    # A4 landscape in points, with headroom for printer-dependent rounding at the page edge.
    $scale = [int][Math]::Min($MaxScale, [Math]::Floor(100 * (842 - $setup.LeftMargin - $setup.RightMargin - 8) / $area.Width))
    if ($KeepTogetherThrough -gt 0) {
        $starts = @(1) + @($SectionStarts | Where-Object { $_ -le $KeepTogetherThrough })
        $ends = @($starts | Select-Object -Skip 1 | ForEach-Object { $_ - 1 }) + @($KeepTogetherThrough)
        $heightLimit = 595 - $setup.TopMargin - $setup.BottomMargin - 8
        for ($i = 0; $i -lt $starts.Count; $i++) {
            $height = $Sheet.Rows.Item("$($starts[$i]):$($ends[$i])").Height
            if ($i -gt 0) { $height += $titles.Height }
            $scale = [int][Math]::Min($scale, [Math]::Floor(100 * $heightLimit / $height))
        }
    }

    $Sheet.ResetAllPageBreaks()
    foreach ($row in $SectionStarts) { $Sheet.Rows.Item($row).PageBreak = -4135 } # xlPageBreakManual
    $setup.FitToPagesWide = $false
    $setup.FitToPagesTall = $false
    while ($scale -ge 10) {
        $setup.Zoom = $scale
        # Refresh the cached boundaries before reading them through COM.
        $Sheet.DisplayPageBreaks = $false
        $excel.ActiveWindow.View = 1
        $Sheet.DisplayPageBreaks = $true
        $excel.ActiveWindow.View = 2
        $automatic = @($Sheet.HPageBreaks | Where-Object Type -eq -4105 | ForEach-Object { $_.Location.Row })
        if ($Sheet.VPageBreaks.Count -eq 0 -and -not ($automatic | Where-Object { $_ -le $KeepTogetherThrough })) { break }
        $scale--
    }
    if ($scale -lt 10) { throw "Unable to fit the print layout on '$($Sheet.Name)'." }

    # Long tables may flow across pages; save their row boundaries as explicit breaks.
    foreach ($row in $automatic) { $Sheet.Rows.Item($row).PageBreak = -4135 }
    if ($Sheet.HPageBreaks | Where-Object Type -eq -4105) {
        throw "Unexpected automatic page breaks remain on '$($Sheet.Name)'."
    }
}

function Write-ClientDetails {
    param($Sheet, [string]$Text)

    $details = [regex]::Matches($Text, '(?ms)^####[ \t]+([^:\r\n]+?)[ \t]*[:：][ \t]*([^\r\n]+)\r?\n(.*?)(?=^####[ \t]+|\z)')
    $body = $Sheet.Range('A6:BQ22')
    $body.UnMerge()
    [void]$body.Clear()
    $Sheet.Range('J5:BQ5').Merge()
    if ($details.Count -eq 0) {
        Set-TableRow $Sheet 5 @('A','J') @('','')
        Set-MissingScreenContent $Sheet 'クライアント処理詳細' @('A5','J5')
        $Sheet.PageSetup.PrintArea = '$A$1:$BQ$6'
        return
    }
    $row = 5
    $tableSeparator = '^[ \t]*\|[ \t:|\-]+\|[ \t]*$'
    foreach ($detail in $details) {
        if ($row -ne 5) {
            $row++
            [void]$Sheet.Range('A5:BQ5').Copy($Sheet.Range("A${row}:BQ${row}"))
        }
        Set-TableRow $Sheet $row @('A','J') @(
            (ConvertFrom-MarkdownCell $detail.Groups[1].Value), (ConvertFrom-MarkdownCell $detail.Groups[2].Value))
        $row++
        $detailStartRow = $row
        $previousWasTable = $false
        $previousWasTableCaption = $false
        $lines = $detail.Groups[3].Value -split '\r?\n'
        for ($index = 0; $index -lt $lines.Count; $index++) {
            $line = $lines[$index]
            if ([string]::IsNullOrWhiteSpace($line) -or $line -match $tableSeparator) { continue }
            if ($line -match '^\s*\|') {
                $isHeader = ($index + 1 -lt $lines.Count -and $lines[$index + 1] -match $tableSeparator)
                if (($isHeader -or -not $previousWasTable) -and -not $previousWasTableCaption) { $row++ }
                $fields = (ConvertFrom-MarkdownTableLines @($line))[0]
                if ($fields.Count -ne 5) { throw "Expected 5 columns in client detail table: $markdownPath" }
                foreach ($span in @('B:C','D:U','V:AA','AB:AS','AT:BP')) {
                    $left, $right = $span.Split(':')
                    $range = $Sheet.Range("${left}${row}:${right}${row}")
                    $range.Merge()
                    $range.Borders.LineStyle = 1
                }
                if ($isHeader) {
                    $Sheet.Range("B${row}:BP${row}").Interior.Color = 0xBFBFBF
                }
                Set-TableRow $Sheet $row @('B','D','V','AB','AT') $fields
                $previousWasTable = $true
                $previousWasTableCaption = $false
            } else {
                $heading = $line -match '^#{5,6}[ \t]+'
                if ($heading -or $previousWasTable) { $row++ }
                $cell = $Sheet.Range("B$row")
                Set-CellText $cell (ConvertFrom-MarkdownCell ($line -replace '^#{5,6}[ \t]+', '' -replace '^-\s+', '・'))
                $cell.WrapText = $false
                $cell.Font.Bold = $heading
                $previousWasTable = $false
                $previousWasTableCaption = $line -match '^#{5,6}[ \t]+(?:引数|戻り値)[ \t]*$'
            }
            $row++
        }
        $frame = $Sheet.Range("A${detailStartRow}:BQ${row}")
        foreach ($edge in 7, 8, 9, 10) {
            $border = $frame.Borders.Item($edge)
            $border.LineStyle = 1 # xlContinuous
            $border.Weight = 2 # xlThin
            $border.Color = 0
        }
    }
    $Sheet.PageSetup.PrintArea = "`$A`$1:`$BQ`$$row"
    [void]$Sheet.Activate()
    $excel.ActiveWindow.DisplayGridlines = $false
}

function Set-ScreenWorkbook {
    param($Book, [string]$ScreenId, [string]$ScreenName, [string]$Markdown)

    $layout = $Book.Worksheets.Item('レイアウト')
    $itemSheet = $Book.Worksheets.Item('画面項目')
    $detailSheet = $Book.Worksheets.Item('クライアント処理詳細')
    $checkSheet = $Book.Worksheets.Item('入力チェック')
    $stateSheet = $Book.Worksheets.Item('画面状態')
    $state = Get-Section $Markdown 2 '画面状態' -NullIfMissing
    $sheets = @($layout, $itemSheet, $detailSheet, $checkSheet)
    if ($null -eq $state) {
        [void]$stateSheet.Delete()
    } else {
        $sheets += $stateSheet
    }
    foreach ($sheet in $sheets) {
        Set-TableRow $sheet 2 @('R','W','AH','AQ','AZ','BI') @(
            $ScreenId, $ScreenName, $history[0].author, $history[0].date, $history[-1].author, $history[-1].date)
        [void]$sheet.Activate()
        $excel.ActiveWindow.View = 1
        $sheet.DisplayPageBreaks = $false
        $excel.ActiveWindow.Zoom = 100
        if (-not $ScreenId) { Set-MissingScreenContent $sheet '画面ID・画面名' @('R2','W2') }
    }

    $overview = $layout.Range('A5')
    $overviewText = ConvertFrom-MarkdownCell (Get-Section $Markdown 2 '概要')
    Set-CellText $overview $overviewText
    $overview.WrapText = $true
    if (-not $overviewText) { Set-MissingScreenContent $layout '概要' @('A5') }
    $images = [regex]::Matches((Get-Section $Markdown 2 'レイアウト'), '(?i)<img\s+[^>]*?\bsrc="([^"]+)"[^>]*>|!\[[^\]]*\]\(([^)]+)\)')
    $firstHeading = 8
    $sectionRows = 1 + $layout.Range('A9').MergeArea.Rows.Count
    $secondHeading = $firstHeading + $sectionRows
    $secondLast = $secondHeading + $sectionRows - 1
    for ($i = 2; $i -lt $images.Count; $i++) {
        $heading = $firstHeading + $sectionRows * $i
        $end = $heading + $sectionRows - 1
        [void]$layout.Range("A${secondHeading}:BQ${secondLast}").Copy($layout.Range("A${heading}:BQ${end}"))
        $layout.Rows.Item("${heading}:${end}").RowHeight = $layout.Rows.Item($secondHeading + 1).RowHeight
        $layout.Rows.Item($heading).RowHeight = $layout.Rows.Item($secondHeading).RowHeight
    }
    for ($i = 0; $i -lt $images.Count; $i++) {
        $match = $images[$i]
        $relative = ($match.Groups[1].Value + $match.Groups[2].Value).Trim('<','>').Replace('/', '\')
        $path = Join-Path (Split-Path -Parent $markdownPath) $relative
        $heading = $firstHeading + $sectionRows * $i
        Set-CellText $layout.Range("A$heading") "画面構成（$($i + 1)/$($images.Count)）"
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Set-MissingScreenContent $layout "レイアウト / $relative" @("A$($heading + 1)")
            continue
        }
        $image = [Drawing.Image]::FromFile($path)
        try {
            Add-DiagramPicture $layout $path ($image.Width / $image.Height) "A$($heading + 1)" -FixedPosition
        } finally { $image.Dispose() }
    }
    if ($images.Count -eq 0) { Set-MissingScreenContent $layout 'レイアウト' @('A9') }
    $lastLayoutRow = $firstHeading + $sectionRows * [Math]::Max(1, $images.Count) - 1
    $layout.PageSetup.PrintArea = "`$A`$1:`$BQ`$$lastLayoutRow"
    $layoutStarts = @(for ($i = 1; $i -lt $images.Count; $i++) { $firstHeading + $sectionRows * $i })

    $items = Read-Table (Get-Section $Markdown 2 '画面項目') @('項番','論理項目名1','論理項目名2','論理項目名3','論理項目種別','固定/可変','I/O','表示桁数','UI規約区分','半角／全角','表示フォーマット','表示条件（活性/非活性）','導出元') '備考'
    $client = Get-Section $Markdown 2 'クライアント処理'
    $processes = Read-Table (Get-Section $client 3 'クライアント処理一覧') @('No','処理ID','処理名','イベント発生元（論理項目名）','イベント','クライアント','サーバ','遷移先画面ID','概要')
    $aliases = Get-LogicalNameAliases $items.Rows
    Convert-LogicalNameColumn $processes.Rows 3 $aliases
    if ($itemSheet.AutoFilterMode) { $itemSheet.AutoFilterMode = $false }
    $processColumns = @('A','C','J','W','AI','AP','AT','AX','BC')
    $processRequired = @('A','C','J','AI','BC') + @(foreach ($i in $processes.MissingColumns) { $processColumns[$i] })
    Write-TemplateTable $itemSheet 19 10 BZ $processColumns $processes.Rows -Title 'クライアント処理一覧' -RequiredColumns $processRequired
    $levels = @(foreach ($record in $items.Rows) {
        if ($record[3] -and $record[3] -ne '-') { 2 }
        elseif ($record[2] -and $record[2] -ne '-') { 1 }
        else { 0 }
    })
    $itemRows = @(for ($i = 0; $i -lt $items.Rows.Count; $i++) {
        $record = $items.Rows[$i]
        $remark = if ($record.Count -gt 13) { $record[13] } else { '' }
        ,(@($record[0], $record[1 + $levels[$i]]) + $record[4..12] + $remark)
    })
    $itemColumns = @('A','C','O','V','Z','AB','AF','AN','AS','AY','BH','BO')
    $itemRequired = @('A','C','O','Z') + @(foreach ($i in $items.MissingColumns) { if ($i -ge 4) { $itemColumns[$i - 2] } })
    Write-TemplateTable $itemSheet 6 10 BZ $itemColumns $itemRows -LogicalLevels $levels -Title '画面項目' -RequiredColumns $itemRequired
    $paths = @(for ($i = 0; $i -lt $items.Rows.Count; $i++) { ,$items.Rows[$i][1..(1 + $levels[$i])] })
    Set-LogicalNameBorders $itemSheet 6 $paths 'N'
    $clientTitleRow = 7 + [Math]::Max(1, $itemRows.Count)
    $lastClientRow = $clientTitleRow + 1 + [Math]::Max(1, $processes.Rows.Count)
    $itemSheet.PageSetup.PrintArea = "`$A`$1:`$BZ`$$lastClientRow"
    Write-ClientDetails $detailSheet (Get-Section $client 3 'クライアント処理詳細')

    $checks = Get-Section $Markdown 2 '入力チェック'
    $single = Read-Table (Get-Section $checks 3 '単項目チェック') @('No','論理項目名','チェックルール','条件','メッセージキー','メッセージ','置換文字列','チェックタイミング')
    $cross = Read-Table (Get-Section $checks 3 '相関チェック') @('No','論理項目名','チェック内容','メッセージキー','メッセージ','置換文字列','チェックタイミング')
    Convert-LogicalNameColumn $single.Rows 1 $aliases
    Convert-LogicalNameColumn $cross.Rows 1 $aliases
    $crossColumns = @('A','C','Q','AQ','AY','BR','CD')
    $singleColumns = @('A','C','Q','W','AQ','AY','BR','CD')
    $crossRequired = @('A','C','Q','AQ','AY','CD') + @(foreach ($i in $cross.MissingColumns) { if ($crossColumns[$i] -ne 'BR') { $crossColumns[$i] } })
    $singleRequired = @('A','C','Q','AQ','AY','CD') + @(foreach ($i in $single.MissingColumns) { if ($singleColumns[$i] -ne 'BR') { $singleColumns[$i] } })
    Write-TemplateTable $checkSheet 10 1 CO $crossColumns $cross.Rows -Title '相関チェック' -RequiredColumns $crossRequired
    Write-TemplateTable $checkSheet 6 1 CO $singleColumns $single.Rows -Title '単項目チェック' -RequiredColumns $singleRequired
    $checkSheet.PageSetup.PrintArea = "`$A`$1:`$CO`$$(8 + [Math]::Max(1,$single.Rows.Count) + [Math]::Max(1,$cross.Rows.Count))"

    Set-ScreenPrintPages $layout -SectionStarts $layoutStarts -KeepTogetherThrough $lastLayoutRow
    Set-ScreenPrintPages $itemSheet -SectionStarts @($clientTitleRow)
    Set-ScreenPrintPages $detailSheet
    Set-ScreenPrintPages $checkSheet -MaxScale 57
    if ($null -ne $state) { Write-ScreenState $stateSheet $state $aliases }
}

function Write-ScreenState {
    param($stateSheet, [string]$Text, [hashtable]$Aliases)

    $legendFrame = $stateSheet.Range('A42').MergeArea
    $stateTableTitle = $legendFrame.Row + $legendFrame.Rows.Count + 1
    $stateSubheader = $stateTableTitle + 2
    $stateHeader = $stateSheet.Range("A$($stateTableTitle + 1)").MergeArea
    $stateStart = $stateHeader.Row + $stateHeader.Rows.Count
    $diagram = Get-Section $Text 3 '状態遷移図'
    $legend = Get-Section $diagram 4 '凡例'
    $diagram = ($diagram -split '(?m)^####[ \t]+凡例[ \t]*\r?$')[0]
    foreach ($figure in @(@{Body=$diagram; Name='state'; Anchor='A5'; Title='状態遷移図'}, @{Body=$legend; Name='legend'; Anchor='A42'; Title='状態遷移図 / 凡例'})) {
        if (-not (Test-DiagramInput $figure.Body)) {
            Set-MissingScreenContent $stateSheet $figure.Title @($figure.Anchor)
            continue
        }
        $svg = Join-Path $temp ($figure.Name + '.svg')
        $ratio = ConvertTo-DiagramSvg $figure.Body $markdownPath $svg $mermaid $puppeteer $renderConfig
        Add-DiagramPicture $stateSheet $svg $ratio $figure.Anchor -FixedPosition
        Remove-Item -LiteralPath $svg
    }
    $stateTable = Get-Section $Text 3 '画面状態'
    $headerLine = ($stateTable -split '\r?\n')[0]
    $stateColumns = 12
    if ($headerLine -match '^\s*\|') {
        $stateColumns = (ConvertFrom-MarkdownTableLines @($headerLine))[0].Count
        if ($stateColumns -gt 12) { throw "Expected at most 7 states after the three actor columns: $markdownPath" }
    }
    $states = Read-Table $stateTable
    if ($stateColumns -lt 6) {
        $stateColumns = 6
        Set-MissingScreenContent $stateSheet '画面状態表 / 状態列' @("U$stateSubheader")
    }
    Convert-LogicalNameColumn $states.Rows 1 $Aliases
    $anchors = @('A','C','O','Q','S','U','AB','AI','AP','AW','BD','BK')
    $stateValues = @('A','C')
    $missingStateHeadings = @(for ($i = 2; $i -lt $states.Headers.Count; $i++) {
        $cell = $stateSheet.Range("$($anchors[$i])$stateSubheader")
        Set-CellText $cell $states.Headers[$i]
        $cell.WrapText = $true
        $cell.Orientation = 0
        if ($i -ge 5) {
            $stateValues += $anchors[$i]
            if (-not $states.Headers[$i]) { $cell.Address() }
        }
    })
    if ($missingStateHeadings.Count) {
        Set-MissingScreenContent $stateSheet '画面状態表 / 状態名' $missingStateHeadings
    }
    Write-TemplateTable $stateSheet $stateStart 10 BQ ($anchors[0..($stateColumns - 1)]) $states.Rows -LogicalName -Title '画面状態表' -RequiredColumns $stateValues
    $lastStateRow = $stateStart - 1 + [Math]::Max(1, $states.Rows.Count)
    $stateSheet.PageSetup.PrintArea = "`$A`$1:`$BQ`$$lastStateRow"

    Set-ScreenPrintPages $stateSheet -SectionStarts @($stateTableTitle) -KeepTogetherThrough ($stateTableTitle - 1)
}

$root = Split-Path -Parent $PSScriptRoot
$folder = '12_画面設計書'
$sourceRoot = Join-Path $root "source\$folder"
$outputRoot = Join-Path $root $folder
$commonTemplate = Join-Path $PSScriptRoot 'templates\00_共通\共通.xlsx'
$screenTemplate = Join-Path $PSScriptRoot "templates\$folder\画面ID_画面名_画面設計書.xlsx"
$puppeteer = Join-Path $PSScriptRoot 'puppetter-config.json'
$mermaid = (Get-Command mmdc.cmd).Source
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$screens = @(Get-ChildItem -LiteralPath $sourceRoot -Directory | Where-Object Name -ne 'images' | Sort-Object Name)
if ($screens.Count -eq 0) { throw "No screen directories found under '$sourceRoot'." }

$temp = Join-Path $outputRoot ('.build-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
$excel = $null
$template = $null
try {
    $renderConfig = Join-Path $temp 'mermaid.json'
    New-DiagramRenderConfig $renderConfig
    $excel = New-ExcelComApp
    $template = $excel.Workbooks.Open($screenTemplate, 0, $true)
    $workbookPath = Join-Path $temp 'workbook.xlsx'
    foreach ($screen in $screens) {
        $file = $screen.Name + '_画面設計書'
        $output = Join-Path $outputRoot ($file + '.xlsx')
        if ((Test-Path -LiteralPath $output) -and -not $Force) { throw "Output already exists. Specify -Force: $output" }
        $markdownPath = Join-Path $screen.FullName ($file + '.md')
        $markdown = Get-Content -LiteralPath $markdownPath -Raw -Encoding UTF8
        $identity = Get-ScreenIdentity $markdown $screen.Name $markdownPath
        $metadataPath = Join-Path $screen.FullName 'document-metadata.json'
        $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if (-not $metadata.revisionHistory) { throw "Missing revisionHistory: $metadataPath" }
        $history = @($metadata.revisionHistory)
        $revisionRows = @(foreach ($revision in $history) {
            ,@(foreach ($field in $config.revisionHistoryColumnOrder) {
                if (-not $revision.PSObject.Properties[$field]) { throw "Missing revision field '$field': $metadataPath" }
                [string]$revision.$field
            })
        })
        Copy-Item -LiteralPath $commonTemplate -Destination $workbookPath
        $book = $excel.Workbooks.Open($workbookPath, 0)
        try {
            Set-PlaceholderTokens $book.Worksheets.Item('表紙') @{
                '{procurementTitle}' = [string]$metadata.procurementTitle
                '｛documentType}' = [string]$metadata.documentType
                '｛documentTitle｝' = [string]$metadata.documentTitle
                '｛documentSubtitle｝' = [string]$metadata.documentSubtitle
                '｛version｝' = [string]$(if ($metadata.version) { $metadata.version } else { $history[-1].version })
                '｛date｝' = [string]$metadata.date
                '{organization}' = [string]$metadata.organization
            }
            $revisionSheet = $book.Worksheets.Item('改版履歴')
            Set-HeaderBandValues $revisionSheet @{
                '作成者' = [string]$history[0].author; '作成日' = [string]$history[0].date
                '更新者' = [string]$history[-1].author; '更新日' = [string]$history[-1].date
            } -MaxScanRow 1
            $headers = @($config.revisionHistoryHeaders)
            $header = Find-HeaderRowNumber $revisionSheet $headers
            $map = Get-HeaderColumnMap $revisionSheet $header $headers
            Set-BodyTableData $revisionSheet (Get-DataStartRow $revisionSheet $header $map) $map $headers $revisionRows
            foreach ($sheet in $template.Worksheets) {
                [void]$sheet.Copy([Type]::Missing, $book.Worksheets.Item($book.Worksheets.Count))
            }
            Set-ScreenWorkbook $book $identity.Id $identity.Name $markdown
            # Copied template names can retain a link even after their worksheet cells have been filled.
            for ($i = $book.Names.Count; $i -ge 1; $i--) {
                $definedName = $book.Names.Item($i)
                if ($definedName.RefersTo -match '(?i)#REF!|\[(?:\d+|[^\]]+\.xls[xmb]?)\]') { [void]$definedName.Delete() }
            }
            $links = $book.LinkSources(1)
            foreach ($link in $links) { [void]$book.BreakLink($link, 1) }
            if ($book.LinkSources(1)) { throw "External workbook links remain in '$output'." }
            [void]$book.Worksheets.Item('表紙').Activate()
            $book.Save()
        } finally { $book.Close($false) }
        Move-Item -LiteralPath $workbookPath -Destination $output -Force:$Force
        Write-Output "Created $output"
    }
} finally {
    try { if ($null -ne $template) { $template.Close($false) } } finally {
        Close-ExcelComApp $excel
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
}
