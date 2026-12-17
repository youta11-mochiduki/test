param([switch]$Force)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\MarkdownTable.ps1')

function Get-Section {
    param([string]$Title)

    $pattern = '(?ms)^##[ \t]+' + [regex]::Escape($Title) + '[ \t]*\r?\n(.*?)(?=^#{1,2}[ \t]+|\z)'
    $matches = [regex]::Matches($markdown, $pattern)
    if ($matches.Count -eq 0) { return '' }
    if ($matches.Count -ne 1) { throw "Expected one '$Title' section: $markdownPath" }
    return $matches[0].Groups[1].Value.Trim()
}

function Read-Table {
    param([string]$Section, [string[]]$Required, [string[]]$Optional = @())

    $tables = [regex]::Matches($Section, '(?m)^([ \t]*\|[^\r\n]*\|[ \t]*)\r?\n[ \t]*\|[ :|\-]+\|[ \t]*\r?\n((?:[ \t]*\|[^\r\n]*\|[ \t]*(?:\r?\n|$))*)')
    if ($tables.Count -eq 0) { return @{ Records = @(); Tail = '' } }
    if ($tables.Count -ne 1) { throw "Expected one table with columns '$($Required -join ' | ')': $markdownPath" }
    $table = $tables[0]
    $headers = (ConvertFrom-MarkdownTableLines @($table.Groups[1].Value))[0]
    $rows = ConvertFrom-MarkdownTableLines ($table.Groups[2].Value -split '\r?\n')
    $nameHeaders = @()
    if ('論理名' -in $Required -and ($headers -match '^論理名(?:\d+)?$')) {
        $nameHeaders = @(Get-LogicalNameHeaders $headers $markdownPath)
        $Required = @($Required | Where-Object { $_ -ne '論理名' }) + $nameHeaders
    }
    if (@($headers | Select-Object -Unique).Count -ne $headers.Count -or
        @($headers | Where-Object { $_ -notin ($Required + $Optional) }).Count -or
        @($rows | Where-Object Count -gt $headers.Count).Count) {
        throw "Unexpected columns or row width in table '$($headers -join ' | ')': $markdownPath"
    }

    $records = @(foreach ($row in $rows) {
        $record = @{}
        for ($i = 0; $i -lt $row.Count; $i++) { $record[$headers[$i]] = $row[$i] }
        if ($nameHeaders.Count) { Set-LogicalNameRecord $record $nameHeaders $markdownPath }
        $record
    })
    return @{ Records = $records; Tail = $Section.Substring($table.Index + $table.Length).Trim() }
}

function Write-Example {
    param($Sheet, [int]$Row, [string]$Title, [string]$Section)

    $blocks = [regex]::Matches($Section, '(?ms)^```[^\r\n]*\r?\n(.*?)\r?\n^```[ \t]*\r?$')
    if ($blocks.Count -gt 1) { throw "Expected one fenced example: $markdownPath" }
    $text = if ($blocks.Count) { $blocks[0].Groups[1].Value.Replace("`r`n", "`n") }
    Set-Text $Sheet "A$Row" $text
    if (-not $text) { Set-MissingExcelContent $Sheet $markdownPath $Title @("A$Row") }
}

function Set-Text {
    param($Sheet, [string]$Address, [string]$Value, [switch]$PreserveLayout)

    $cell = $Sheet.Range($Address)
    if (-not $Value) {
        [void]$cell.MergeArea.ClearContents()
        return
    }
    $cell.NumberFormat = '@'
    $cell.Value2 = $Value
    if ($PreserveLayout) { return }
    $cell.WrapText = $true
    $area = $cell.MergeArea
    $size = [double]$cell.Font.Size
    $width = [Math]::Max(1, [double]$area.Width - 6)
    $lines = 0
    foreach ($line in ($Value -split "`n")) {
        $wide = [regex]::Matches($line, '[^\u0020-\u007e]').Count
        $lines += [Math]::Max(1, [Math]::Ceiling(($line.Length + $wide) * $size / (2 * $width)))
    }
    $height = $lines * ($size + 4) + 2
    if ($height -gt $area.Height) {
        $lastRow = $area.Rows.Item($area.Rows.Count)
        $rowHeight = $lastRow.RowHeight + $height - $area.Height
        if ($rowHeight -gt 409) { throw "Text exceeds the template cell height at $Address`: $markdownPath" }
        $lastRow.RowHeight = $rowHeight
    }
}

function Write-Table {
    param(
        $Sheet, [int]$Start, [int]$Capacity, $Columns, $Records, [hashtable]$UnmergedFields = @{},
        [switch]$RemoveUnusedRows, [string]$PreserveLayoutField, [string]$Title
    )

    # Work upward through the sheet so resizing a table does not move unprocessed anchors.
    $seed = $Start + $Capacity - 1
    $count = [Math]::Max(1, $Records.Count)
    $extra = $count - $Capacity
    if ($extra -gt 0) {
        $original = $seed + $extra
        [void]$Sheet.Rows.Item("${seed}:$($original - 1)").Insert(-4121)
        for ($row = $seed; $row -lt $original; $row++) {
            [void]$Sheet.Range("A${original}:BQ${original}").Copy($Sheet.Range("A${row}:BQ${row}"))
            $Sheet.Rows.Item($row).RowHeight = $Sheet.Rows.Item($original).RowHeight
        }
    } elseif ($RemoveUnusedRows -and $extra -lt 0) {
        [void]$Sheet.Rows.Item("$($Start + $count):$seed").Delete(-4162)
    }
    $blanks = @(for ($i = 0; $i -lt $count; $i++) {
        $row = $Start + $i
        $record = if ($Records.Count) { $Records[$i] } else { @{} }
        foreach ($column in $UnmergedFields.Keys) {
            $end = $UnmergedFields[$column]
            [void]$Sheet.Range("${column}${row}:${end}${row}").Merge()
        }
        foreach ($header in $Columns.Keys) {
            $address = "$($Columns[$header])$row"
            $depth = $record['__LogicalNamePath'].Count
            if ($header -eq '論理名' -and $depth) {
                $address = Set-ItemLogicalNameCell $Sheet $row $depth
            }
            Set-Text $Sheet $address $record[$header] -PreserveLayout:($header -eq $PreserveLayoutField -and $depth -le 1)
            if ($header -notin @('バイト数','既定値') -and [string]::IsNullOrWhiteSpace($record[$header])) {
                $address
            }
        }
    })
    if ($blanks.Count) { Set-MissingExcelContent $Sheet $markdownPath $Title $blanks }
    if (@($Records | Where-Object { $_['__LogicalNamePath'].Count -gt 1 }).Count) {
        $paths = @(foreach ($record in $Records) { ,$record['__LogicalNamePath'] })
        Set-LogicalNameBorders $Sheet $Start $paths 'L'
    }
}

function Write-BasicInfo {
    param($Sheet, [string]$Section, [int]$LastRow)

    $values = @{}
    foreach ($record in (Read-Table $Section @('項目', '値')).Records) {
        $key = $record['項目'] -replace '^\*\*(.+)\*\*$', '$1'
        if (-not $key) { continue }
        if ($values.ContainsKey($key)) { throw "Duplicate basic information '$key': $markdownPath" }
        $values[$key] = $record['値']
    }
    $blanks = @(for ($row = 9; $row -le $LastRow; $row++) {
        $key = [string]$Sheet.Range("A$row").Value2
        Set-Text $Sheet "J$row" $values[$key]
        if ($key -ne '備考' -and -not $values[$key]) { "J$row" }
        $values.Remove($key)
    })
    if ($blanks.Count) { Set-MissingExcelContent $Sheet $markdownPath '基本情報' $blanks }
    if ($values.Count) { throw "Unknown basic information '$($values.Keys -join ', ')': $markdownPath" }
}

function Format-ResponseField {
    param($Records, [string]$Field)

    if ($Records.Count -eq 0) { return '' }
    $values = @($Records | ForEach-Object { $_[$Field] } | Select-Object -Unique)
    if ($values.Count -eq 1) { return $values[0] }
    return (@(foreach ($record in $Records) {
        $value = if ($record[$Field]) { $record[$Field] } else { '（空欄）' }
        "$($record['ステータスコード']): $value"
    }) -join "`n")
}

function Get-ErrorResponseGroups {
    param($Responses, [bool]$CanValidateCodes)

    $pattern = '(?ms)^##[ \t]+レスポンス項目[ \t]*[（(]異常系[）)](?:[ \t]*[:：][ \t]*([^\r\n]*))?[ \t]*\r?\n(.*?)(?=^#{1,2}[ \t]+|\z)'
    $sections = [regex]::Matches($markdown, $pattern)
    if (-not $sections.Count) { return @{ Body = ''; Responses = @($Responses) } }

    $knownCodes = @($Responses | ForEach-Object { $_['ステータスコード'] })
    $claimed = @{}
    $common = $null
    $groups = @(foreach ($section in $sections) {
        $body = $section.Groups[2].Value.Trim()
        if (-not $section.Groups[1].Success) {
            if ($null -ne $common) { throw "Duplicate common error response section: $markdownPath" }
            $common = @{ Body = $body; Responses = @() }
            $common
            continue
        }

        $codes = $section.Groups[1].Value -split '[,、，]' | ForEach-Object { $_.Trim() }
        foreach ($code in $codes) {
            if ($code -notmatch '^\d{3}$' -or ($CanValidateCodes -and $code -notin $knownCodes)) {
                throw "Error response section refers to an unknown error status '$code': $markdownPath"
            }
            if ($claimed.ContainsKey($code)) { throw "Duplicate error status '$code' in response sections: $markdownPath" }
            $claimed[$code] = $true
        }
        @{ Body = $body; Responses = @($Responses | Where-Object { $_['ステータスコード'] -in $codes }) }
    })
    $remaining = @($Responses | Where-Object { $_['ステータスコード'] -and -not $claimed.ContainsKey($_['ステータスコード']) })
    if ($remaining.Count -and $null -eq $common) {
        $groups += @{ Body = ''; Responses = $remaining }
    }
    if ($null -ne $common) {
        if ($CanValidateCodes -and $groups.Count -gt 1 -and -not $remaining.Count) { throw "Unused common error response section: $markdownPath" }
        $common.Responses = $remaining
    }
    return $groups
}

function Write-ErrorResponseGroups {
    param($Sheet, $Groups, $Columns, $ItemFields, [string]$Note)

    # Copy the untouched error template block (including its spacer row) before filling any groups.
    $blockSize = 19
    for ($i = 1; $i -lt $Groups.Count; $i++) {
        $start = 55 + $i * $blockSize
        [void]$Sheet.Range('A55:BQ73').Copy($Sheet.Range("A${start}:BQ$($start + $blockSize - 1)"))
        for ($row = 0; $row -lt $blockSize; $row++) {
            $Sheet.Rows.Item($start + $row).RowHeight = $Sheet.Rows.Item(55 + $row).RowHeight
        }
    }
    for ($i = $Groups.Count - 1; $i -ge 0; $i--) {
        $offset = $i * $blockSize
        $group = $Groups[$i]
        $records = $group.Responses
        Write-Example $Sheet (67 + $offset) '異常レスポンス項目例' $group.Body
        if ($Note) { Set-Text $Sheet "A$(62 + $offset)" $Note }
        $condition = Format-ResponseField $records '発生条件'
        $contentType = Format-ResponseField $records 'Content-Type'
        Set-Text $Sheet "A$(57 + $offset)" $condition
        Set-Text $Sheet "J$(59 + $offset)" (($records | ForEach-Object { $_['ステータスコード'] }) -join "`n")
        Set-Text $Sheet "J$(60 + $offset)" $contentType
        Set-Text $Sheet "J$(61 + $offset)" (Format-ResponseField $records 'ファイル名')
        $blanks = @(
            if (-not $records.Count) { "J$(59 + $offset)" }
            if (-not $contentType) { "J$(60 + $offset)" }
            if (-not $condition) { "A$(57 + $offset)" }
        )
        if ($blanks.Count) { Set-MissingExcelContent $Sheet $markdownPath '異常レスポンスのステータス' $blanks }
        Write-Table $Sheet (65 + $offset) 1 $Columns (Read-Table $group.Body @($Columns.Keys)).Records $ItemFields -RemoveUnusedRows -Title '異常レスポンス項目'
    }
}

function Write-InterfaceSheet {
    param($Sheet, [string]$Kind)

    Set-Text $Sheet 'A5' (ConvertFrom-MarkdownCell (Get-Section '概要'))
    $length = "桁数/`n文字数"
    $min = "出現回数`n最小"
    $max = "出現回数`n最大"
    if ($Kind -eq 'ファイル') {
        $columns = @{
            '項番' = 'A'; '論理名' = 'C'; '論理型' = 'M'; 'グループ' = 'R'; '物理名' = 'V'; '物理型' = 'AF'
            $length = 'AK'; 'バイト数' = 'AO'; '固定長/可変長' = 'AS'; $min = 'AY'; $max = 'BA'; '既定値' = 'BC'; '説明' = 'BH'
        }
        $required = @($columns.Keys | Where-Object { $_ -ne 'バイト数' })
        Write-BasicInfo $Sheet (Get-Section 'フォーマット情報') 19
        Write-Example $Sheet 27 'データイメージ' (Get-Section 'データイメージ')
        Write-Table $Sheet 24 1 $columns (Read-Table (Get-Section 'データ項目') $required @('バイト数')).Records @{ AY = 'AZ'; BA = 'BB' } -PreserveLayoutField '論理名' -Title 'データ項目'
        return
    }

    $columns = @{
        '項番' = 'A'; '論理名' = 'C'; '論理型' = 'M'; '物理名' = 'R'; '物理型' = 'AB'
        $length = 'AG'; '固定長/可変長' = 'AK'; $min = 'AQ'; $max = 'AS'; '説明' = 'AU'
    }
    $itemFields = @{ C = 'L'; AQ = 'AR'; AS = 'AT' }
    $responses = Read-Table (Get-Section 'レスポンス一覧') @('No', '正常/異常', 'ステータスコード', '発生条件', 'Content-Type', 'ファイル名')
    if (@($responses.Records | Where-Object {
        ($_['正常/異常'] -and $_['正常/異常'] -notin @('正常', '異常')) -or
        ($_['ステータスコード'] -and $_['ステータスコード'] -notmatch '^\d{3}$')
    }).Count) { throw "Invalid response list: $markdownPath" }
    $normal = @($responses.Records | Where-Object { $_['正常/異常'] -eq '正常' -and $_['ステータスコード'] })
    $errors = @($responses.Records | Where-Object { $_['正常/異常'] -eq '異常' -and $_['ステータスコード'] })
    $incompleteResponses = $normal.Count + $errors.Count -lt $responses.Records.Count
    if ($incompleteResponses) {
        Write-Warning "入力不足: $markdownPath / レスポンス一覧の正常/異常またはステータスコード"
    }

    $canValidateCodes = $responses.Records.Count -gt 0 -and -not $incompleteResponses
    Write-ErrorResponseGroups $Sheet @(Get-ErrorResponseGroups $errors $canValidateCodes) $columns $itemFields $responses.Tail

    $normalSection = Get-Section 'レスポンス項目（正常系）'
    Write-Example $Sheet 48 '正常レスポンス項目例' $normalSection
    if ($responses.Tail) { Set-Text $Sheet 'A43' $responses.Tail }
    Set-Text $Sheet 'J40' (($normal | ForEach-Object { $_['ステータスコード'] }) -join "`n")
    $normalContentType = Format-ResponseField $normal 'Content-Type'
    Set-Text $Sheet 'J41' $normalContentType
    Set-Text $Sheet 'J42' (Format-ResponseField $normal 'ファイル名')
    $blanks = @(
        if (-not $normal.Count) { 'J40' }
        if (-not $normalContentType) { 'J41' }
    )
    if ($blanks.Count) { Set-MissingExcelContent $Sheet $markdownPath '正常レスポンスのステータス' $blanks }
    Write-Table $Sheet 46 1 $columns (Read-Table $normalSection @($columns.Keys)).Records $itemFields -Title '正常レスポンス項目'
    $condition = Format-ResponseField $normal '発生条件'
    if ($condition) {
        [void]$Sheet.Rows.Item(40).Insert(-4121)
        [void]$Sheet.Range('A41:BQ41').Copy($Sheet.Range('A40:BQ40'))
        $Sheet.Rows.Item(40).RowHeight = $Sheet.Rows.Item(41).RowHeight
        Set-Text $Sheet 'A40' '発生条件'
        Set-Text $Sheet 'J40' $condition
    }

    $request = Get-Section 'リクエスト項目'
    for ($row = 24; $row -le 26; $row++) {
        $key = [string]$Sheet.Range("A$row").Value2
        $values = [regex]::Matches($request, '(?m)^-[ \t]*' + [regex]::Escape($key) + '[ \t]*[:：][ \t]*([^\r\n]*)')
        if ($values.Count -gt 1) { throw "Expected one request field '$key': $markdownPath" }
        $value = if ($values.Count) { ConvertFrom-MarkdownCell $values[0].Groups[1].Value }
        Set-Text $Sheet "J$row" $value
        if (-not $value -and $key -ne 'ファイル名') { Set-MissingExcelContent $Sheet $markdownPath "リクエスト項目 / $key" @("J$row") }
    }
    Write-Example $Sheet 32 'リクエスト項目例' $request
    Write-Table $Sheet 30 1 $columns (Read-Table $request @($columns.Keys)).Records $itemFields -Title 'リクエスト項目'

    $headers = Get-Section 'リクエストヘッダ'
    $headerColumns = @{ '項番' = 'A'; '論理項目名' = 'C'; '物理項目名' = 'M'; '固定長/可変長' = 'W'; '必須' = 'AD'; '説明' = 'AF' }
    Write-Example $Sheet 20 'リクエストヘッダ例' $headers
    Write-Table $Sheet 18 1 $headerColumns (Read-Table $headers @($headerColumns.Keys)).Records -Title 'リクエストヘッダ'
    Write-BasicInfo $Sheet (Get-Section '送受信情報') 14
}

$folder = '18_外部インタフェース設計書'
$base = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $base "source\$folder"
$outputRoot = Join-Path $base $folder
$commonTemplate = Join-Path $PSScriptRoot 'templates\00_共通\共通.xlsx'
$config = Get-JsonFile (Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json')
$files = @(Get-ChildItem -LiteralPath $sourceRoot -Recurse -File -Filter '*.md' | Sort-Object FullName)
if (-not $files.Count) { throw "No external interface Markdown found: $sourceRoot" }

$outputs = @{}
$documents = @(foreach ($file in $files) {
    if ($file.BaseName -notmatch '_外部インタフェース設計書（(API|ファイル)）$') {
        throw "Expected a filename ending in '_外部インタフェース設計書（API）' or '（ファイル）': $($file.FullName)"
    }
    $kind = $Matches[1]
    $output = Join-Path $outputRoot ($file.BaseName + '.xlsx')
    if ($outputs.ContainsKey($output)) { throw "Duplicate output path: $output" }
    if ((Test-Path -LiteralPath $output) -and -not $Force) { throw "Output already exists. Specify -Force: $output" }
    $outputs[$output] = $true
    $template = Join-Path $PSScriptRoot "templates\$folder\インタフェースID_インタフェース名_外部インタフェース設計書（$kind）.xlsx"
    if (-not (Test-Path -LiteralPath $template -PathType Leaf)) { throw "Template not found: $template" }
    @{ File = $file; Kind = $kind; Output = $output; Template = $template }
})

$temp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
[void](New-Item -ItemType Directory -Path $temp)
$excel = $null
try {
    $excel = New-ExcelComApp
    foreach ($document in $documents) {
        $markdownPath = $document.File.FullName
        $markdown = Get-Content -LiteralPath $markdownPath -Raw -Encoding UTF8
        $heading = [regex]::Match($markdown, '(?m)^#[ \t]+外部インタフェース設計書[ \t]*（([^：\r\n]+)：(.+)）(?:[ \t]*サンプル)?[ \t]*\r?$')
        if (-not $heading.Success -and $markdown -match '(?m)^#[ \t]+') { throw "Malformed interface heading: $markdownPath" }
        $id = ConvertFrom-MarkdownCell $heading.Groups[1].Value
        $name = ConvertFrom-MarkdownCell $heading.Groups[2].Value
        if ($heading.Success -and (-not $id -or -not $name)) { throw "Empty interface ID or name: $markdownPath" }
        $markdown = $markdown -replace '(?m)^##[ \t]+レスポンス項目[ \t]*\(正常系\)', '## レスポンス項目（正常系）'
        $sheetName = if ($id) { "インターフェース設計書（$id）" } else { 'インターフェース設計書' }
        if ($sheetName.Length -gt 31 -or $id -match '[:\\/?*\[\]]') {
            throw "Interface ID cannot be used in the Excel sheet name '$sheetName': $markdownPath"
        }
        $metadata = Get-DocumentMetadata $document.File.DirectoryName
        $info = $metadata.Config
        $history = $metadata.RevisionHistory
        if (-not $history.Count) { throw "Missing revisionHistory: $($metadata.MetadataPath)" }
        $revisionRows = @(foreach ($revision in $history) {
            ,@(foreach ($field in $config.revisionHistoryColumnOrder) {
                if (-not $revision.PSObject.Properties[$field]) { throw "Missing revision field '$field': $($metadata.MetadataPath)" }
                [string]$revision.$field
            })
        })
        $band = @{
            '作成者' = [string]$history[0].author; '作成日' = [string]$history[0].date
            '更新者' = [string]$history[-1].author; '更新日' = [string]$history[-1].date
        }
        $workbookPath = Join-Path $temp ($document.File.BaseName + '.xlsx')
        Copy-Item -LiteralPath $commonTemplate -Destination $workbookPath
        $book = $excel.Workbooks.Open($workbookPath, 0)
        try {
            Set-PlaceholderTokens $book.Worksheets.Item('表紙') @{
                '{procurementTitle}' = [string]$info.procurementTitle
                '｛documentType}' = [string]$info.documentType
                '｛documentTitle｝' = [string]$info.documentTitle
                '｛documentSubtitle｝' = "（$id $name）"
                '｛version｝' = [string]$(if ($info.version) { $info.version } else { $history[-1].version })
                '｛date｝' = [string]$info.date
                '{organization}' = [string]$info.organization
            }
            $revisionSheet = $book.Worksheets.Item('改版履歴')
            Set-HeaderBandValues $revisionSheet $band -MaxScanRow 1
            $headers = @($config.revisionHistoryHeaders)
            $header = Find-HeaderRowNumber $revisionSheet $headers
            $map = Get-HeaderColumnMap $revisionSheet $header $headers
            Set-BodyTableData $revisionSheet (Get-DataStartRow $revisionSheet $header $map) $map $headers $revisionRows

            $templateBook = $excel.Workbooks.Open($document.Template, 0, $true)
            try {
                [void]$templateBook.Worksheets.Item(1).Copy([Type]::Missing, $revisionSheet)
                $sheet = $book.Worksheets.Item(3)
                $sheet.Name = $sheetName
                $band['インタフェースID'] = $id
                $band['インタフェース名'] = $name
                Set-HeaderBandValues $sheet $band -MaxScanRow 1
                if (-not $id) {
                    $used = $sheet.UsedRange
                    $blanks = @(for ($col = 1; $col -le $used.Columns.Count; $col++) {
                        if ([string]$sheet.Cells(1, $col).Value2 -in @('インタフェースID','インタフェース名')) {
                            $sheet.Cells(2, $col).Address()
                        }
                    })
                    Set-MissingExcelContent $sheet $markdownPath 'インタフェースID・インタフェース名' $blanks
                }
                Write-InterfaceSheet $sheet $document.Kind
            } finally { $templateBook.Close($false) }
            for ($i = $book.Names.Count; $i -ge 1; $i--) {
                $definedName = $book.Names.Item($i)
                if ($definedName.RefersTo -match '(?i)#REF!|\[(?:\d+|[^\]]+\.xls[xmb]?)\]') { [void]$definedName.Delete() }
            }
            foreach ($link in $book.LinkSources(1)) { [void]$book.BreakLink($link, 1) }
            if ($book.LinkSources(1)) { throw "External workbook links remain in '$($document.Output)'." }
            [void]$book.Worksheets.Item('表紙').Activate()
            $book.Save()
        } finally { $book.Close($false) }
    }

    [void](New-Item -ItemType Directory -Path $outputRoot -Force)
    foreach ($document in $documents) {
        $file = Join-Path $temp ($document.File.BaseName + '.xlsx')
        Move-Item -LiteralPath $file -Destination $document.Output -Force:$Force
        Write-Output "Created $($document.Output)"
    }
} finally {
    try { Close-ExcelComApp $excel } finally {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
}
