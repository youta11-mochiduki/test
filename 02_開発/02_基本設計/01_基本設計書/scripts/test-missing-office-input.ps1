$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Read-OfficeXml {
    param($Archive, [string]$Name)

    $reader = [IO.StreamReader]::new($Archive.GetEntry($Name).Open())
    try { return [xml]$reader.ReadToEnd() } finally { $reader.Dispose() }
}

function Assert-ExcelHighlights {
    param([string]$Path, [int]$Sheet, [string[]]$Heading, [string[]]$Blanks)

    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $styles = Read-OfficeXml $archive 'xl/styles.xml'
        $worksheet = Read-OfficeXml $archive "xl/worksheets/sheet$Sheet.xml"
        if ($worksheet.worksheet.sheetPr.tabColor.rgb -ne 'FFFFFF00') {
            throw "Expected yellow tab for sheet $Sheet in $Path"
        }
        $strings = Read-OfficeXml $archive 'xl/sharedStrings.xml'
        $cells = @{}
        foreach ($cell in $worksheet.SelectNodes('//*[local-name()="c" and @r]')) { $cells[$cell.r] = $cell }
        foreach ($address in $Heading) {
            $format = $styles.styleSheet.cellXfs.xf[[int]$cells[$address].s]
            if ($styles.styleSheet.fonts.font[[int]$format.fontId].color.rgb -eq 'FFFF0000') {
                throw "Unexpected red heading at $address in $Path"
            }
        }
        foreach ($address in $Blanks) {
            $cell = $cells[$address]
            $format = $styles.styleSheet.cellXfs.xf[[int]$cell.s]
            $value = if ($cell.t -eq 's') { $strings.sst.si[[int]$cell.v].InnerText } else { [string]$cell.v }
            if ($value -or $styles.styleSheet.fills.fill[[int]$format.fillId].patternFill.fgColor.rgb -ne 'FFFFFF00') {
                throw "Expected yellow blank at $address in $Path"
            }
        }
    } finally { $archive.Dispose() }
}

function Assert-InputWarning {
    param($Log, [string]$Section)

    if (-not ($Log | Where-Object { ([string]$_) -match "入力不足.+$Section" })) {
        throw "Missing warning for '$Section'."
    }
}

$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'md2xlsx\lib\Diagram.ps1')
if ((Test-DiagramInput ('```mermaid' + "`r`n `r`n" + '```')) -or
    (Test-DiagramInput ('```dot' + "`n" + '```') -AllowDot) -or
    -not (Test-DiagramInput ('```mermaid' + "`n" + 'invalid but provided')) -or
    -not (Test-DiagramInput ('```dot' + "`n" + 'digraph { A -> B }' + "`n" + '```') -AllowDot)) {
    throw 'Diagram presence detection did not distinguish empty input from content requiring rendering.'
}

$temp = Join-Path ([IO.Path]::GetTempPath()) ('kenpo-missing-office-test-' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path "$temp\scripts\templates", "$temp\source" -Force)
try {
    foreach ($file in @('build-screen-design-documents.ps1','build-document.ps1','build-landscape-word-documents.ps1','convert-office.ps1','puppetter-config.json','mermaid.lua')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination "$temp\scripts"
    }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'md2xlsx') -Destination "$temp\scripts" -Recurse
    Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'templates') -Directory |
        Where-Object Name -match '^(00|12|23)_' | Copy-Item -Destination "$temp\scripts\templates" -Recurse
    Get-ChildItem -LiteralPath (Join-Path $root 'source') -Directory |
        Where-Object Name -match '^(12|23|26)_' | Copy-Item -Destination "$temp\source" -Recurse

    $screen = Get-ChildItem -Path "$temp\source\12_*\*\*_画面設計書.md" | Select-Object -First 1
    $text = [IO.File]::ReadAllText($screen.FullName)
    $statePattern = '(?ms)^##[ \t]+画面状態[ \t]*\r?\n.*?(?=^#{1,2}[ \t]+|\z)'
    if ($text -notmatch $statePattern) { throw 'The screen sample must include the screen state section.' }
    [IO.File]::WriteAllText($screen.FullName, [regex]::Replace($text, $statePattern, ''))
    $log = @(& "$temp\scripts\build-screen-design-documents.ps1" 3>&1)
    if ($log | Where-Object { [string]$_ -match '入力不足.+(?:画面状態|状態遷移図)' }) {
        throw 'Unexpected screen state warning when the section is absent.'
    }
    $output = Get-ChildItem -Path "$temp\12_*\$($screen.BaseName).xlsx"
    $archive = [IO.Compression.ZipFile]::OpenRead($output.FullName)
    try {
        $book = Read-OfficeXml $archive 'xl/workbook.xml'
        if (($book.workbook.sheets.sheet.name -join ',') -ne '表紙,改版履歴,レイアウト,画面項目,クライアント処理詳細,入力チェック') {
            throw 'Expected the workbook to omit only the screen state sheet.'
        }
    } finally { $archive.Dispose() }

    [IO.File]::WriteAllText($screen.FullName, [regex]::Replace($text, $statePattern, "## 画面状態`r`n"))
    $log = @(& "$temp\scripts\build-screen-design-documents.ps1" -Force 3>&1)
    Assert-InputWarning $log '画面状態表'
    $archive = [IO.Compression.ZipFile]::OpenRead($output.FullName)
    try {
        $book = Read-OfficeXml $archive 'xl/workbook.xml'
        if ($book.workbook.sheets.sheet[6].name -ne '画面状態') {
            throw 'Expected the screen state sheet when only its heading is present.'
        }
    } finally { $archive.Dispose() }
    Assert-ExcelHighlights $output.FullName 7 @('A1','A4','A41','A55') @('A5','A42','A65','C65')

    $domain = Get-ChildItem -Path "$temp\source\23_*\ドメイン定義書.md"
    $text = [regex]::Replace([IO.File]::ReadAllText($domain.FullName), '(?m)^([ \t]*\|[^|\r\n]*\|)[^|\r\n]*\|', '$1')
    [IO.File]::WriteAllText($domain.FullName, $text)
    $log = @(& "$temp\scripts\build-document.ps1" -DocumentName 'ドメイン定義書' 3>&1)
    Assert-InputWarning $log '分類'
    $output = Get-ChildItem -Path "$temp\23_*\ドメイン定義書.xlsx"
    Assert-ExcelHighlights $output.FullName 3 @('C4') @('C6','C13','C18')

    $word = Get-ChildItem -Path "$temp\source\26_*\モバイルアプリ共通設計書.md"
    $text = [regex]::Replace([IO.File]::ReadAllText($word.FullName), '(?ms)^##[ \t]+端末内データ一覧[ \t]*\r?\n.*?(?=^#{1,2}[ \t]+|\z)', '')
    [IO.File]::WriteAllText($word.FullName, $text)
    $log = @(& "$temp\scripts\build-landscape-word-documents.ps1" -DocumentNumber '26' 3>&1)
    if ($log | Where-Object { [string]$_ -match '入力不足:' }) { throw 'Unexpected Word input warning.' }
    $output = Get-ChildItem -Path "$temp\26_*\*.docx"
    $archive = [IO.Compression.ZipFile]::OpenRead($output.FullName)
    try {
        $doc = Read-OfficeXml $archive 'word/document.xml'
        $ns = [Xml.XmlNamespaceManager]::new($doc.NameTable)
        $ns.AddNamespace('w', 'http://schemas.openxmlformats.org/wordprocessingml/2006/main')
        $heading = $doc.SelectNodes('//w:body/w:p', $ns) | Where-Object InnerText -match '端末内データ一覧' | Select-Object -First 1
        if ($heading -or $doc.SelectSingleNode('//w:body//w:color[@w:val="FF0000"] | //w:body//w:shd[@w:fill="FFFF00"] | //w:body//w:highlight[@w:val="yellow"]', $ns)) {
            throw 'Word unexpectedly added a missing chapter or warning formatting.'
        }
    } finally { $archive.Dispose() }
    Write-Output 'Excel warnings and highlights verified; Word leaves missing content unmarked.'
} finally {
    Remove-Item -LiteralPath $temp -Recurse -Force
}
