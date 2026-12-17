param([switch]$Force)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\Diagram.ps1')

function Get-MarkdownSection {
    param([string]$Markdown, [string]$Heading, [string]$Path)

    $sections = [regex]::Matches($Markdown, '(?ms)^##[ \t]+' + [regex]::Escape($Heading) +
        '[ \t]*\r?\n(.*?)(?=^#{1,2}[ \t]+|\z)')
    if ($sections.Count -eq 0) { return '' }
    if ($sections.Count -gt 1) {
        throw "Expected one '## $Heading' section in '$Path'."
    }
    return $sections[0].Groups[1].Value
}

$documentRoot = Split-Path -Parent $PSScriptRoot
$folderName = '11_画面遷移図'
$sourceRoot = Join-Path $documentRoot "source\$folderName"
$outputRoot = Join-Path $documentRoot $folderName
$commonTemplate = Join-Path $PSScriptRoot 'templates\00_共通\共通.xlsx'
$diagramTemplate = Join-Path $PSScriptRoot "templates\$folderName\業務ID_業務名_画面遷移図.xlsx"
$legendPath = Join-Path $sourceRoot '凡例\凡例.md'
$puppeteerConfig = Join-Path $PSScriptRoot 'puppetter-config.json'
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$mermaid = (Get-Command mmdc.cmd).Source

$businesses = @(Get-ChildItem -LiteralPath $sourceRoot -Directory | Where-Object Name -ne '凡例' | Sort-Object Name)
if ($businesses.Count -eq 0) { throw "No business directories found under '$sourceRoot'." }
$inputs = foreach ($business in $businesses) {
    if ($business.Name -notmatch '^(?<id>[^_]+)_(?<name>.+)$') {
        throw "Expected an '業務ID_業務名' directory: $($business.FullName)"
    }
    $id = $Matches.id
    $name = $Matches.name
    $baseName = $business.Name + '_画面遷移図'
    $outputPath = Join-Path $outputRoot ($baseName + '.xlsx')
    if ((Test-Path -LiteralPath $outputPath) -and -not $Force) {
        throw "Output already exists. Specify -Force to replace it: $outputPath"
    }
    $markdownPath = Join-Path $business.FullName ($baseName + '.md')
    $markdown = Get-Content -LiteralPath $markdownPath -Raw -Encoding UTF8
    $metadataPath = Join-Path $business.FullName 'document_metadata.json'
    $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($field in @('procurementTitle', 'documentType', 'documentTitle', 'date', 'organization')) {
        if ([string]::IsNullOrWhiteSpace([string]$metadata.$field)) {
            throw "Required metadata field '$field' is missing in '$metadataPath'."
        }
    }
    $history = @($metadata.revisionHistory)
    if (-not $metadata.revisionHistory) { throw "At least one revisionHistory entry is required in '$metadataPath'." }
    $revisionRows = @(foreach ($revision in $history) {
        ,@(foreach ($field in $config.revisionHistoryColumnOrder) {
            if (-not $revision.PSObject.Properties[$field]) {
                throw "Revision history entry is missing '$field' in '$metadataPath'."
            }
            [string]$revision.$field
        })
    })
    [pscustomobject]@{
        OutputPath = $outputPath
        MarkdownPath = $markdownPath
        Diagram = Get-MarkdownSection $markdown '画面遷移図' $markdownPath
        Remarks = (Get-MarkdownSection $markdown '備考' $markdownPath).Trim() -replace '\r\n?', "`n" -replace '<br\s*/?>', "`n"
        Metadata = $metadata
        History = $history
        RevisionRows = $revisionRows
        Id = $id
        Name = $name
    }
}

$temp = Join-Path $outputRoot ('.build-' + [guid]::NewGuid().ToString('N'))
$excel = $null
$template = $null
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    $mermaidConfig = Join-Path $temp 'mermaid.json'
    New-DiagramRenderConfig $mermaidConfig
    $legendConfig = Join-Path $temp 'legend.json'
    New-DiagramRenderConfig $legendConfig -AdditionalCss @'
.edgeLabel .label[data-id="transitionExample"] { translate: 0 -24px; }
.edgeLabel .label[data-id="branchExample1"] { translate: 0 -13px; }
.edgeLabel .label[data-id="branchExample2"] { translate: 0 13px; }
'@
    $legendPng = Join-Path $temp 'legend.png'
    $legend = if (Test-Path -LiteralPath $legendPath -PathType Leaf) { Get-Content -LiteralPath $legendPath -Raw -Encoding UTF8 }
    $hasLegend = Test-DiagramInput $legend
    if ($hasLegend) { $legendRatio = ConvertTo-DiagramPng $legend $legendPath $legendPng $mermaid $puppeteerConfig $legendConfig }
    $excel = New-ExcelComApp
    $template = $excel.Workbooks.Open($diagramTemplate, 0, $true)
    $diagramSheetName = $template.Worksheets.Item(1).Name
    if ($diagramSheetName -notin @('画面遷移図', '画面遷移図（業務ID）')) {
        throw "Unexpected diagram worksheet '$diagramSheetName': $diagramTemplate"
    }
    $diagramSvg = Join-Path $temp 'transition.svg'
    $workbookPath = Join-Path $temp 'workbook.xlsx'

    foreach ($inputItem in $inputs) {
        $hasDiagram = Test-DiagramInput $inputItem.Diagram -AllowDot
        if ($hasDiagram) {
            $diagramRatio = ConvertTo-TransitionDiagramSvg $inputItem.Diagram $inputItem.MarkdownPath $diagramSvg $mermaid $puppeteerConfig $mermaidConfig
        }
        Copy-Item -LiteralPath $commonTemplate -Destination $workbookPath
        $workbook = $excel.Workbooks.Open($workbookPath)
        try {
            $metadata = $inputItem.Metadata
            $firstRevision = $inputItem.History[0]
            $latestRevision = $inputItem.History[-1]
            $version = if ($metadata.version) { $metadata.version } else { $latestRevision.version }
            Set-PlaceholderTokens $workbook.Worksheets.Item('表紙') @{
                '{procurementTitle}' = [string]$metadata.procurementTitle
                '｛documentType}' = [string]$metadata.documentType
                '｛documentTitle｝' = [string]$metadata.documentTitle
                '｛documentSubtitle｝' = [string]$metadata.documentSubtitle
                '｛version｝' = [string]$version
                '｛date｝' = [string]$metadata.date
                '{organization}' = [string]$metadata.organization
            }
            $header = @{
                '作成者' = [string]$firstRevision.author
                '作成日' = [string]$firstRevision.date
                '更新者' = [string]$latestRevision.author
                '更新日' = [string]$latestRevision.date
            }
            $revisionSheet = $workbook.Worksheets.Item('改版履歴')
            Set-HeaderBandValues $revisionSheet $header
            $columns = @($config.revisionHistoryHeaders)
            $row = Find-HeaderRowNumber $revisionSheet $columns
            $map = Get-HeaderColumnMap $revisionSheet $row $columns
            $start = Get-DataStartRow $revisionSheet $row $map
            Set-BodyTableData $revisionSheet $start $map $columns $inputItem.RevisionRows

            $header['業務ID'] = $inputItem.Id
            $header['業務名'] = $inputItem.Name
            [void]$template.Worksheets.Item($diagramSheetName).Copy([System.Type]::Missing, $workbook.Worksheets.Item($workbook.Worksheets.Count))
            $sheet = $workbook.Worksheets.Item($diagramSheetName)
            Set-HeaderBandValues $sheet $header -MaxScanRow 1
            [void]$sheet.Activate()
            $excel.ActiveWindow.View = 1 # xlNormalView
            $excel.ActiveWindow.DisplayGridlines = $false
            $sheet.PageSetup.PrintGridlines = $false
            $sheet.Name = '画面遷移図'
            if ($hasDiagram) {
                Add-DiagramPicture $sheet $diagramSvg $diagramRatio 'A5'
            } else {
                Set-MissingExcelContent $sheet $inputItem.MarkdownPath '画面遷移図' @('A5')
            }
            if ($hasLegend) {
                Add-DiagramPicture $sheet $legendPng $legendRatio 'A40' -FixedPosition
            } else {
                Set-MissingExcelContent $sheet $legendPath '凡例' @('A40')
            }
            $remarks = $sheet.Range('A49')
            $remarks.NumberFormat = '@'
            $remarks.WrapText = $true
            $remarks.Value2 = $inputItem.Remarks
            Set-DiagramPrintScale $sheet
            $excel.ActiveWindow.View = 2 # xlPageBreakPreview
            $workbook.Save()
        } finally {
            $workbook.Close($false)
        }
        if ($hasDiagram) { Remove-Item -LiteralPath $diagramSvg }
        Move-Item -LiteralPath $workbookPath -Destination $inputItem.OutputPath -Force:$Force
        Write-Output "Created $($inputItem.OutputPath)"
    }
} finally {
    try {
        if ($null -ne $template) { $template.Close($false) }
    } finally {
        Close-ExcelComApp $excel
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
}
