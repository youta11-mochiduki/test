param(
    [ValidateSet('01', '05', '09', '14', '25')]
    [string[]]$DocumentNumber = @('01', '05', '09', '14', '25'),
    [string]$OutputDir = (Split-Path -Parent $PSScriptRoot),
    [switch]$Force,
    [ValidateNotNullOrEmpty()]
    [string]$FeatureDirectory
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\MarkdownTable.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\Diagram.ps1')

function Read-Sections {
    param([string]$Markdown)

    $sections = @{}
    # Consume fenced blocks before recognising headings, including headings in sample data.
    $matches = [regex]::Matches($Markdown, '(?ms)^ {0,3}```[^\r\n]*\r?\n.*?^ {0,3}```[ \t]*\r?$|^(?<heading>#{2,3})[ \t]+(?<title>[^\r\n]+)')
    $headings = @($matches | Where-Object { $_.Groups['heading'].Success })
    for ($i = 0; $i -lt $headings.Count; $i++) {
        $heading = $headings[$i]
        if ($heading.Groups['heading'].Value -eq '###' -and $heading.Groups['title'].Value.Trim() -ne '凡例') { continue }
        $title = $heading.Groups['title'].Value.Trim()
        if ($sections.ContainsKey($title)) { throw "Duplicate heading '$title' in '$markdownPath'." }
        $start = $heading.Index + $heading.Length
        $end = $Markdown.Length
        for ($j = $i + 1; $j -lt $headings.Count; $j++) {
            if ($headings[$j].Groups['heading'].Value -eq '##' -or
                $headings[$j].Groups['title'].Value.Trim() -eq '凡例') {
                $end = $headings[$j].Index
                break
            }
        }
        $sections[$title] = $Markdown.Substring($start, $end - $start).Trim()
    }
    return $sections
}

function Get-Section {
    param([string]$Name)
    if ($sections.ContainsKey($Name)) { return $sections[$Name] }
    return ''
}

function Read-Records {
    param([string]$Name, [string[]]$Columns)

    $text = Get-Section $Name
    if (-not $text) { return }
    $lines = $text -split '\r?\n'
    if ($lines.Count -lt 2 -or $lines[1] -notmatch '^\s*\|[\s:\-|]+\|\s*$' -or
        @($lines | Where-Object { $_ -notmatch '^\s*\|.*\|\s*$' }).Count) {
        throw "Expected one Markdown table in '$Name': $markdownPath"
    }
    $table = ConvertFrom-MarkdownTableLines $lines
    $headers = $table[0]
    $nameHeaders = @()
    if ('論理名' -in $Columns -and ($headers -match '^論理名(?:\d+)?$')) {
        $nameHeaders = @(Get-LogicalNameHeaders $headers "$markdownPath / $Name")
        $Columns = @($Columns | Where-Object { $_ -ne '論理名' }) + $nameHeaders
    }
    if (@($headers | Where-Object { $_ -notin $Columns }).Count -or @($headers | Select-Object -Unique).Count -ne $headers.Count) {
        throw "Unexpected columns in '$Name': $markdownPath (expected $($Columns -join ', '))"
    }
    for ($r = 1; $r -lt $table.Count; $r++) {
        if ($table[$r].Count -gt $headers.Count) { throw "Incorrect row width in '$Name': $markdownPath" }
        $record = @{}
        for ($c = 0; $c -lt $table[$r].Count; $c++) { $record[$headers[$c]] = $table[$r][$c] }
        if ($nameHeaders.Count) { Set-LogicalNameRecord $record $nameHeaders "$markdownPath / $Name" }
        $record
    }
}

function Set-DesignSectionText {
    param($Sheet, [string]$Title, [string]$Address)

    $value = ConvertFrom-MarkdownCell (Get-Section $Title)
    Set-DesignText $Sheet $Address $value
    if (-not $value) { Set-MissingExcelContent $Sheet $markdownPath $Title @($Address) }
}

function Set-DesignText {
    param($Sheet, [string]$Address, [string]$Text, [switch]$PreserveHeight, [switch]$PreserveLayout)

    $cell = $Sheet.Range($Address)
    $cell.NumberFormat = '@'
    $cell.Value2 = $Text
    if ($PreserveLayout) { return }
    $cell.WrapText = $true
    if ($PreserveHeight -or -not $Text) { return }
    $area = $cell.MergeArea
    $needed = Get-DesignTextHeight $area $cell.Font.Size $Text
    if ($needed -gt $area.Height) {
        $lastRow = $area.Rows.Item($area.Rows.Count)
        $height = $lastRow.RowHeight + $needed - $area.Height
        if ($height -gt 409) { throw "Text exceeds the template cell height at $Address`: $markdownPath" }
        $lastRow.RowHeight = $height
    }
}

function Set-DesignTable {
    param($Sheet, [int]$Start, [int]$Capacity, $Columns, $Records, [string]$Title, [string[]]$OptionalColumns = @())

    $extra = [Math]::Max(0, $Records.Count - $Capacity)
    if ($extra) {
        $seed = $Start + $Capacity - 1
        [void]$Sheet.Rows.Item("${seed}:$($seed + $extra - 1)").Insert(-4121)
        $original = $seed + $extra
        for ($row = $seed; $row -lt $original; $row++) {
            [void]$Sheet.Range("A${original}:BQ${original}").Copy($Sheet.Range("A${row}:BQ${row}"))
            $Sheet.Rows.Item($row).RowHeight = $Sheet.Rows.Item($original).RowHeight
        }
    }
    $blanks = @(for ($i = 0; $i -lt [Math]::Max($Records.Count, $Capacity); $i++) {
        $row = $Start + $i
        foreach ($key in $Columns.Keys) {
            $value = if ($i -lt $Records.Count) { $Records[$i][$key] } else { '' }
            $address = "$($Columns[$key])$row"
            if ($key -eq '論理名' -and $i -lt $Records.Count -and $Records[$i]['__LogicalNamePath']) {
                $address = Set-ItemLogicalNameCell $Sheet $row $Records[$i]['__LogicalNamePath'].Count
            }
            Set-DesignText $Sheet $address $value -PreserveLayout:($key -eq '論理名' -and -not $Sheet.Range($address).MergeCells)
            if ($key -notin $OptionalColumns -and (
                ($i -eq 0 -and $Records.Count -eq 0) -or
                ($i -lt $Records.Count -and [string]::IsNullOrWhiteSpace($value)))) {
                $address
            }
        }
    })
    if ($blanks.Count) { Set-MissingExcelContent $Sheet $markdownPath $Title $blanks }
    if (@($Records | Where-Object { $_['__LogicalNamePath'].Count -gt 1 }).Count) {
        $paths = @(foreach ($record in $Records) { ,$record['__LogicalNamePath'] })
        Set-LogicalNameBorders $Sheet $Start $paths 'L'
    }
    return $extra
}

function Write-FileDesign {
    param($Sheet)

    $columns = [ordered]@{
        '項番' = 'A'; '論理名' = 'C'; '論理型' = 'M'; 'グループ' = 'R'; '物理名' = 'V'; '物理型' = 'AF'
        "桁数/`n文字数" = 'AK'; 'バイト数' = 'AO'; '固定長/可変長' = 'AS'
        "出現回数`n最小" = 'AY'; "出現回数`n最大" = 'BA'; '既定値' = 'BC'; '説明' = 'BH'
    }
    $rows = @(Read-Records 'データ項目' @($columns.Keys))
    $extra = Set-DesignTable $Sheet 21 1 $columns $rows 'データ項目' @('既定値')
    $example = [regex]::Match((Get-Section 'データイメージ'), '(?s)^```[^\r\n]*\r?\n(.*?)\r?\n```$')
    Set-DesignText $Sheet "A$(24 + $extra)" ($example.Groups[1].Value -replace '\r\n?', "`n")
    if (-not $example.Success) { Set-MissingExcelContent $Sheet $markdownPath 'データイメージ' @("A$(24 + $extra)") }
    Set-DesignSectionText $Sheet '概要' 'A5'
    $labels = @('ファイル名', '拡張子（フォーマット）', 'デリミタ', '囲い文字の有無', '文字セット', 'エンコーディング', '改行コード', '備考')
    Write-KeyValues $Sheet '基本情報' '項目' $labels @(9..16 | ForEach-Object { "J$_" })
    $Sheet.PageSetup.PrintArea = "`$A`$1:`$BQ`$$($extra + 29)"
}

function Write-KeyValues {
    param($Sheet, [string]$Section, [string]$KeyColumn, [string[]]$Labels, [string[]]$Addresses)

    $values = @{}
    foreach ($record in (Read-Records $Section @($KeyColumn, '値'))) {
        $label = $record[$KeyColumn] -replace '^\*\*(.+)\*\*$', '$1'
        if (-not $label) { continue }
        if ($label -notin $Labels -or $values.ContainsKey($label)) {
            throw "Unknown or duplicate item '$label' in '$Section': $markdownPath"
        }
        $values[$label] = $record['値']
    }
    $blanks = @(for ($i = 0; $i -lt $Labels.Count; $i++) {
        Set-DesignText $Sheet $Addresses[$i] $values[$Labels[$i]]
        if ($Labels[$i] -ne '備考' -and -not $values[$Labels[$i]]) { $Addresses[$i] }
    })
    if ($blanks.Count) { Set-MissingExcelContent $Sheet $markdownPath $Section $blanks }
}

function Write-DigitCodes {
    param($Sheet, [string]$Id, [string]$Name)

    Set-DesignText $Sheet 'L4' $Id
    Set-DesignText $Sheet 'L5' $Name
    Set-DesignSectionText $Sheet '対象コード説明' 'L6'
    $layout = (Get-Section '構成') -split '\r?\n'
    $length = if ($layout[0]) { ($layout[0].Trim().Trim('|') -split '\|').Count } else { 0 }
    if ($length -gt 29) { throw "The template supports up to 29 code positions: $markdownPath" }
    $positions = @(if ($length) { Read-Records '構成' @(1..$length | ForEach-Object { "X$_" }) })
    if ($positions.Count -gt 1) { throw "Expected one composition row in '$markdownPath'." }
    $blanks = @(for ($i = 1; $i -le [Math]::Max(1, $length); $i++) {
        $address = $Sheet.Cells.Item(8, 10 + 2 * $i).Address()
        $value = if ($positions.Count) { $positions[0]["X$i"] }
        Set-DesignText $Sheet $address $value
        if (-not $value) { $address }
    })
    if ($blanks.Count) {
        Set-MissingExcelContent $Sheet $markdownPath '構成' $blanks
    }
    $columns = [ordered]@{ 'No' = 'A'; '内容' = 'C'; '英' = 'H'; '数' = 'I'; 'カナ' = 'J'; '全' = 'K'; '桁数' = 'L'; '桁説明およびコード値' = 'N' }
    $rows = @(Read-Records '桁別コード定義' @('No', '内容', '文字種別', '桁数', '桁説明およびコード値'))
    foreach ($row in $rows) {
        foreach ($type in ($row['文字種別'] -split '[・／/、,\s]+' | Where-Object { $_ })) {
            $key = $type.Normalize([Text.NormalizationForm]::FormKC)
            if ($key -notin @('英', '数', 'カナ', '全')) { throw "Unknown character type '$type' in '$markdownPath'." }
            $row[$key] = '○'
        }
    }
    $extra = Set-DesignTable $Sheet 12 1 $columns $rows '桁別コード定義' @('英','数','カナ','全')
    $Sheet.PageSetup.PrintArea = "`$A`$1:`$BQ`$$($extra + 12)"
}

function Read-FeatureFlowSteps {
    param([string]$Text, [switch]$AllowBulletSteps)

    $itemPattern = '^[ \t]*(?<marker>\d+\.|[-+*])(?<space>[ \t]+)(?<text>[^\r\n]*)'
    $markers = if ($AllowBulletSteps) { '\d+\.|[-+*]' } else { '\d+\.' }
    $first = [regex]::Match($Text, "(?m)^(?<indent>[ \t]*)(?:$markers)[ \t]+")
    if (-not $first.Success) {
        if ($AllowBulletSteps -and $Text.Trim()) {
            @{ Action = ConvertFrom-MarkdownCell $Text }
        }
        return
    }

    $indent = [regex]::Escape($first.Groups['indent'].Value)
    $steps = [regex]::Matches($Text, "(?ms)^$indent(?<marker>$markers)(?<space>[ \t]+)(?<action>[^\r\n]*)(?<body>.*?)(?=^$indent(?:$markers)[ \t]+|\z)")
    foreach ($step in $steps) {
        $marker = $step.Groups['marker'].Value
        $no = if ($marker.EndsWith('.')) { $marker.TrimEnd('.') }
        $action = $step.Groups['action'].Value
        if (-not $no) { $action = "・$action" }
        $actionLines = [System.Collections.Generic.List[string]]::new()
        if ($step.Index -eq $first.Index -and $Text.Substring(0, $first.Index).Trim()) {
            $actionLines.Add($Text.Substring(0, $first.Index).Trim())
        }
        $actionLines.Add($action)
        $remarks = [System.Collections.Generic.List[string]]::new()
        $stepContentIndent = (($first.Groups['indent'].Value + $marker + $step.Groups['space'].Value) -replace "`t", '    ').Length
        $childContentIndent = 0
        $remarkIndex = -1
        $body = $step.Groups['body'].Value -replace '^\r?\n', ''
        foreach ($line in ($body -split '\r?\n')) {
            $item = [regex]::Match($line, $itemPattern)
            $leading = ([regex]::Match($line, '^[ \t]*').Value -replace "`t", '    ').Length
            if ($item.Success) {
                $remarkIndex = -1
                if ($leading -lt $stepContentIndent) { $childContentIndent = 0 }
                if ($leading -ge $stepContentIndent -and $leading -lt $stepContentIndent + 4 -and
                    (-not $childContentIndent -or $leading -lt $childContentIndent)) {
                    $childContentIndent = $leading + $item.Groups['marker'].Length + ($item.Groups['space'].Value -replace "`t", '    ').Length
                    if ($no -and $item.Groups['marker'].Value -in @('-', '+', '*')) {
                        $remarkIndex = $remarks.Count
                        $remarks.Add($item.Groups['text'].Value.Trim())
                        continue
                    }
                }
            } elseif (-not $item.Success -and $line.Trim() -and $remarkIndex -ge 0 -and $leading -ge $childContentIndent) {
                $remarks[$remarkIndex] += ' ' + $line.Trim()
                continue
            } elseif ($line.Trim()) {
                if ($leading -lt $stepContentIndent) { $childContentIndent = 0 }
                $remarkIndex = -1
            }
            $actionLines.Add($line)
        }
        @{
            No = $no
            Action = ConvertFrom-MarkdownCell ($actionLines -join "`n")
            Remarks = ConvertFrom-MarkdownCell ($remarks -join "`n")
        }
    }
}

function Write-FeatureFlowCases {
    param($Sheet, [int]$Start, [string]$SectionName, $Columns)

    $text = Get-Section $SectionName
    $cases = [regex]::Matches($text, '(?ms)^[-+*][ \t]+(?<title>[^\r\n]+)(?<body>.*?)(?=^[-+*][ \t]+|\z)')
    $blockRows = 3
    $lastTemplateRow = $Start + $blockRows - 1
    if (-not $cases.Count) {
        if ($text -and $text -notin @('なし','-')) { throw "Expected a case list in '$SectionName': $markdownPath" }
        Set-DesignText $Sheet "A$Start" $text -PreserveHeight
        if (-not $text) { Set-MissingExcelContent $Sheet $markdownPath $SectionName @("A$Start", "C$($Start + 2)") }
        return 0
    }
    if ($cases[0].Index -ne 0) { throw "Unexpected text before the first case in '$SectionName': $markdownPath" }

    $extra = ($cases.Count - 1) * $blockRows
    if ($extra) {
        $insertAt = $lastTemplateRow + 1
        [void]$Sheet.Rows.Item("${insertAt}:$($lastTemplateRow + $extra)").Insert(-4121)
        for ($i = 1; $i -lt $cases.Count; $i++) {
            $row = $Start + $i * $blockRows
            [void]$Sheet.Range("A${Start}:BQ$lastTemplateRow").Copy($Sheet.Range("A${row}:BQ$($row + $blockRows - 1)"))
        }
    }
    # Process from the bottom so inserting steps does not invalidate the remaining case anchors.
    for ($i = $cases.Count - 1; $i -ge 0; $i--) {
        $titleRow = $Start + $i * $blockRows
        $case = $cases[$i]
        $steps = @(Read-FeatureFlowSteps $case.Groups['body'].Value -AllowBulletSteps)
        Set-DesignText $Sheet "A$titleRow" (ConvertFrom-MarkdownCell $case.Groups['title'].Value) -PreserveHeight
        $extra += Set-DesignTable $Sheet ($titleRow + 2) 1 $Columns $steps $SectionName @('No', 'Remarks')
    }
    return $extra
}

function Write-Feature {
    param($Sheet)

    $featureFlowColumns = [ordered]@{ No = 'A'; Action = 'C'; Remarks = 'AM' }
    $steps = @(Read-FeatureFlowSteps (Get-Section '基本フロー'))
    if (-not $steps.Count -and (Get-Section '基本フロー')) { throw "Expected a numbered basic flow in '$markdownPath'." }
    $extra = Set-DesignTable $Sheet 19 5 $featureFlowColumns $steps '基本フロー' @('Remarks')
    $extra += Write-FeatureFlowCases $Sheet (26 + $extra) '代替フロー' $featureFlowColumns
    $extra += Write-FeatureFlowCases $Sheet (31 + $extra) '例外フロー' $featureFlowColumns
    Set-DesignText $Sheet "A$(36 + $extra)" (ConvertFrom-MarkdownCell (Get-Section '備考'))
    Set-DesignSectionText $Sheet '概要' 'A5'
    Set-DesignSectionText $Sheet '事前条件' 'K10'
    Set-DesignSectionText $Sheet '事後条件' 'K15'
    Write-KeyValues $Sheet '基本情報' '基本情報' @('アクター', 'バウンダリ', 'エンティティ', '補助アクター向けバウンダリ', '補助アクター') @('K9', 'K11', 'K12', 'K13', 'K14')

    $Sheet.PageSetup.PrintArea = "`$A`$1:`$BQ`$$(38 + $extra)"
}

function Set-CommonSheets {
    param($Workbook, $Metadata, [hashtable]$Header)

    $history = @($Metadata.revisionHistory)
    if (-not $Metadata.revisionHistory -or -not $history[-1].version) { throw "Missing revision history or version: $markdownPath" }
    foreach ($field in @('procurementTitle', 'documentType', 'documentTitle', 'date', 'organization')) {
        if ([string]::IsNullOrWhiteSpace([string]$Metadata.$field)) { throw "Missing metadata '$field': $markdownPath" }
    }
    $version = if ($Metadata.version) { $Metadata.version } else { $history[-1].version }
    Set-PlaceholderTokens $Workbook.Worksheets.Item('表紙') @{
        '{procurementTitle}' = $Metadata.procurementTitle; '｛documentType}' = $Metadata.documentType
        '｛documentTitle｝' = $Metadata.documentTitle; '｛documentSubtitle｝' = $Metadata.documentSubtitle
        '｛version｝' = $version; '｛date｝' = $Metadata.date; '{organization}' = $Metadata.organization
    }
    $rows = @(foreach ($revision in $history) {
        ,@(foreach ($field in $config.revisionHistoryColumnOrder) {
            if (-not $revision.PSObject.Properties[$field]) { throw "Missing revision field '$field': $markdownPath" }
            [string]$revision.$field
        })
    })
    $Header['作成者'] = [string]$history[0].author
    $Header['作成日'] = [string]$history[0].date
    $Header['更新者'] = [string]$history[-1].author
    $Header['更新日'] = [string]$history[-1].date
    $sheet = $Workbook.Worksheets.Item('改版履歴')
    Set-HeaderBandValues $sheet $Header
    $columns = @($config.revisionHistoryHeaders)
    $row = Find-HeaderRowNumber $sheet $columns
    $map = Get-HeaderColumnMap $sheet $row $columns
    Set-BodyTableData $sheet (Get-DataStartRow $sheet $row $map) $map $columns $rows
}

$definitions = @{
    '01' = @{ Name = '概要業務フロー図'; Section = '業務フロー図'; Sheet = '概要業務フロー図' }
    '05' = @{ Name = 'ステートチャート図'; Prefix = '業務ID_99（業務内連番2桁）_ステートチャート名称'; Id = '(?:業務ID_99（業務内連番2桁）|.+?_\d{2})'; IdLabel = 'ステートチャートID'; NameLabel = 'ステートチャート名'; Section = 'ステートチャート'; Sheet = 'ステートチャート図（ステートチャートID）' }
    '09' = @{ Name = '機能定義書'; Prefix = '機能ID_機能名'; Id = '(?:[^_]+_\d+|[^_]+)'; IdLabel = '機能ID'; NameLabel = '機能名'; Sheet = '機能定義書（機能ID)' }
    '14' = @{ Name = 'ファイル設計書'; Prefix = 'ファイルID_ファイル名称'; Id = '(?:FL_[^_]+_[^_]+|[^_]+)'; IdLabel = 'ファイルID'; NameLabel = 'ファイル名'; Sheet = 'ファイル設計書（ファイルID）' }
    '25' = @{ Name = '桁別コード定義書'; Prefix = 'ドメインID_ドメイン名'; Id = '(?:DOM_[^_]+|[^_]+)'; IdLabel = 'ドメインID'; NameLabel = 'ドメイン名'; Sheet = '桁別コード定義書（ドメインID）' }
}
$documentRoot = Split-Path -Parent $PSScriptRoot
$outputRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir)
$templateRoot = Join-Path $PSScriptRoot 'templates'
$commonTemplate = Join-Path $templateRoot '00_共通\共通.xlsx'
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if ($FeatureDirectory -and ($DocumentNumber.Count -ne 1 -or $DocumentNumber[0] -ne '09')) {
    throw 'Specify -DocumentNumber 09 with -FeatureDirectory.'
}
$inputs = @(foreach ($number in ($DocumentNumber | Select-Object -Unique)) {
    $definition = $definitions[$number]
    $folder = "${number}_$($definition.Name)"
    $source = Join-Path $documentRoot "source\$folder"
    $templateName = if ($number -in @('01', '09')) { "$($definition.Name).xlsx" } else { "$($definition.Prefix)_$($definition.Name).xlsx" }
    $templatePath = Join-Path $templateRoot "$folder\$templateName"
    if (-not (Test-Path -LiteralPath $templatePath -PathType Leaf)) {
        throw "Template not found: $folder\$templateName"
    }
    $directories = if ($definition.Prefix) { Get-ChildItem -LiteralPath $source -Directory | Sort-Object Name } else { Get-Item -LiteralPath $source }
    if ($FeatureDirectory) {
        $directories = @($directories | Where-Object { $_.Name -eq $FeatureDirectory })
        if (-not $directories.Count) { throw "Feature directory '$FeatureDirectory' not found under '$source'." }
    }
    if (-not $directories) { throw "No source directories found under '$source'." }
    foreach ($directory in $directories) {
        $baseName = $definition.Name
        $id = $name = ''
        $outputFolder = Join-Path $outputRoot $folder
        if ($definition.Prefix) {
            if ($directory.Name -notmatch "^($($definition.Id))_(.+)$") { throw "Expected an ID and name: $($directory.FullName)" }
            $id = $Matches[1]
            $name = $Matches[2]
            $baseName = "$($directory.Name)_$baseName"
            if ($number -eq '09') { $outputFolder = Join-Path $outputFolder $directory.Name }
        }
        $output = Join-Path $outputFolder "$baseName.xlsx"
        if ((Test-Path -LiteralPath $output) -and -not $Force) { throw "Output already exists. Specify -Force to replace it: $output" }
        [pscustomobject]@{
            Number = $number; Definition = $definition; Directory = $directory.FullName; Id = $id; Name = $name
            Markdown = Join-Path $directory.FullName "$baseName.md"; Template = $templatePath; Output = $output
        }
    }
})

$excel = New-ExcelComApp
try {
    foreach ($inputItem in $inputs) {
        $markdownPath = $inputItem.Markdown
        $sections = Read-Sections (Get-Content -LiteralPath $markdownPath -Raw -Encoding UTF8)
        $metadata = Get-Content -LiteralPath (Join-Path $inputItem.Directory 'document-metadata.json') -Raw -Encoding UTF8 | ConvertFrom-Json
        $definition = $inputItem.Definition
        $header = @{}
        $outputDirectory = Split-Path -Parent $inputItem.Output
        $temp = Join-Path $outputDirectory ('.build-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $temp | Out-Null
        $template = $workbook = $null
        try {
            $workbookPath = Join-Path $temp 'workbook.xlsx'
            Copy-Item -LiteralPath $commonTemplate -Destination $workbookPath
            $workbook = $excel.Workbooks.Open($workbookPath, 0)
            Set-CommonSheets $workbook $metadata $header
            if ($definition.Prefix) {
                $header[$definition.IdLabel] = $inputItem.Id
                $header[$definition.NameLabel] = $inputItem.Name
            }
            $template = $excel.Workbooks.Open($inputItem.Template, 0, $true)
            if ($definition.Section) {
                $mermaid = (Get-Command mmdc.cmd).Source
                $puppeteer = Join-Path $PSScriptRoot 'puppetter-config.json'
                $mermaidConfig = Join-Path $temp 'mermaid.json'
                New-DiagramRenderConfig $mermaidConfig
            }
            foreach ($sheetName in @($definition.Sheet)) {
                [void]$template.Worksheets.Item($sheetName).Copy([Type]::Missing, $workbook.Worksheets.Item($workbook.Worksheets.Count))
                $sheet = $workbook.Worksheets.Item($workbook.Worksheets.Count)
                Set-HeaderBandValues $sheet $header -MaxScanRow 1
                if ($definition.Section) {
                    $sheet.Name = $definition.Name
                    $legendAnchor, $remarksAnchor = if ($inputItem.Number -eq '01') { 'A37', 'A47' } else { 'A40', 'A49' }
                    Set-DesignText $sheet $remarksAnchor (ConvertFrom-MarkdownCell (Get-Section '備考'))
                    $figures = @(
                        @{ Section = $definition.Section; Anchor = 'A5'; Png = $false }
                        @{ Section = '凡例'; Anchor = $legendAnchor; Png = $true }
                    )
                    [void]$sheet.Activate()
                    $excel.ActiveWindow.View = 1
                    $excel.ActiveWindow.DisplayGridlines = $false
                    $sheet.PageSetup.PrintGridlines = $false
                    foreach ($figure in $figures) {
                        $diagram = Get-Section $figure.Section
                        if (-not (Test-DiagramInput $diagram -AllowDot)) {
                            Set-MissingExcelContent $sheet $markdownPath $figure.Section @($figure.Anchor)
                            continue
                        }
                        if ($figure.Png) {
                            $picture = Join-Path $temp ($figure.Section + '.png')
                            $ratio = ConvertTo-DiagramPng $diagram $markdownPath $picture $mermaid $puppeteer $mermaidConfig
                        } else {
                            $picture = Join-Path $temp ($figure.Section + '.svg')
                            $render = if ($inputItem.Number -eq '05') { 'ConvertTo-TransitionDiagramSvg' } else { 'ConvertTo-DiagramSvg' }
                            $ratio = & $render $diagram $markdownPath $picture $mermaid $puppeteer $mermaidConfig
                        }
                        Add-DiagramPicture $sheet $picture $ratio $figure.Anchor -FixedPosition:$figure.Png
                    }
                    Set-DiagramPrintScale $sheet
                    if ($inputItem.Number -eq '05') {
                        $excel.ActiveWindow.View = 2 # xlPageBreakPreview
                    }
                } else {
                    switch ($inputItem.Number) {
                        '09' { Write-Feature $sheet }
                        '14' { Write-FileDesign $sheet }
                        '25' { Write-DigitCodes $sheet $inputItem.Id $inputItem.Name }
                    }
                }
            }
            $workbook.Save()
            $workbook.Close($false)
            $workbook = $null
            Move-Item -LiteralPath $workbookPath -Destination $inputItem.Output -Force:$Force
            Write-Output "Created $($inputItem.Output)"
        } finally {
            if ($null -ne $workbook) { $workbook.Close($false) }
            if ($null -ne $template) { $template.Close($false) }
            Remove-Item -LiteralPath $temp -Recurse -Force
        }
    }
} finally {
    Close-ExcelComApp $excel
}
