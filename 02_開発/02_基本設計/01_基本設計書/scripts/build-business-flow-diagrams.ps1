param(
    [string[]]$BusinessCategory,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\Diagram.ps1')

Add-Type -AssemblyName System.Drawing

$documentRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $documentRoot 'source\04_業務フロー図'
$templateRoot = Join-Path $PSScriptRoot 'templates'
$commonTemplatePath = Join-Path $templateRoot '00_共通\共通.xlsx'
$flowTemplatePath = Join-Path $templateRoot '04_業務フロー図\業務フロー図_Z_XXX.xlsx'
$conversionConfigPath = Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json'
$outputDirectory = Join-Path $documentRoot '04_業務フロー図'

function Get-MetadataPath {
    param([string]$Directory)

    foreach ($fileName in @('document_metadata.json', 'document-metadata.json')) {
        $path = Join-Path $Directory $fileName
        if (Test-Path -LiteralPath $path -PathType Leaf) { return $path }
    }
    throw "Document metadata was not found under '$Directory'."
}

function ConvertFrom-MarkdownText {
    param([string[]]$Lines)

    $values = foreach ($line in $Lines) {
        $text = [regex]::Replace($line.Trim(), '^(\*|-|\+)\s+', '・')
        $text = $text -replace '<br\s*/?>', "`n"
        if ([string]::IsNullOrWhiteSpace($text)) { continue }
        if ($text -match '^(-{3,}|\*{3,}|_{3,})$') { continue }
        $text
    }
    return ($values -join "`n").Trim()
}

function Get-MarkdownSection {
    param(
        [string[]]$Lines,
        [string]$Heading,
        [int]$StartIndex = 0,
        [int]$HeadingLevel = 3
    )

    $prefix = '^#{' + $HeadingLevel + '}\s+' + [regex]::Escape($Heading) + '\s*$'
    $headingIndex = -1
    for ($index = $StartIndex; $index -lt $Lines.Count; $index++) {
        if ($Lines[$index] -match $prefix) {
            $headingIndex = $index
            break
        }
    }
    if ($headingIndex -lt 0) { return [string]::Empty }

    $body = New-Object 'System.Collections.Generic.List[string]'
    for ($index = $headingIndex + 1; $index -lt $Lines.Count; $index++) {
        if ($Lines[$index] -match ('^#{1,' + $HeadingLevel + '}\s+')) { break }
        [void]$body.Add($Lines[$index])
    }
    return ConvertFrom-MarkdownText -Lines $body
}

function Get-FlowImagePaths {
    param(
        [string]$MarkdownPath,
        [string[]]$Lines,
        [int]$StartIndex,
        [int]$EndIndex
    )

    $flowHeadingIndex = -1
    for ($index = $StartIndex; $index -lt $EndIndex; $index++) {
        if ($Lines[$index] -match '^###\s+業務フロー図\s*$') {
            $flowHeadingIndex = $index
            break
        }
    }
    if ($flowHeadingIndex -lt 0) { return @() }

    $paths = New-Object 'System.Collections.Generic.List[string]'
    for ($index = $flowHeadingIndex + 1; $index -lt $EndIndex; $index++) {
        if ($Lines[$index] -match '^#{1,3}\s+') { break }
        $matches = [regex]::Matches($Lines[$index], '!\[[^\]]*\]\((?<path>[^)]+)\)')
        foreach ($match in $matches) {
            $relativePath = $match.Groups['path'].Value.Trim()
            if ($relativePath.StartsWith('<') -and $relativePath.EndsWith('>')) {
                $relativePath = $relativePath.Substring(1, $relativePath.Length - 2)
            }
            $relativePath = [Uri]::UnescapeDataString($relativePath)
            $imagePath = [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $MarkdownPath) $relativePath))
            if (-not $imagePath.EndsWith('.drawio.png', [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Flow image must use the '.drawio.png' extension: $imagePath"
            }
            [void]$paths.Add($imagePath)
        }
    }
    return $paths.ToArray()
}

function Get-BusinessFlowInput {
    param([System.IO.DirectoryInfo]$Directory)

    $metadataPath = Get-MetadataPath -Directory $Directory.FullName
    $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($requiredField in @('documentType', 'documentTitle', 'date', 'revisionHistory')) {
        if (-not $metadata.PSObject.Properties[$requiredField]) {
            throw "Required metadata field '$requiredField' is missing in '$metadataPath'."
        }
    }
    if ([string]$metadata.documentTitle -ne '業務フロー図') {
        throw "documentTitle must be '業務フロー図' in '$metadataPath'."
    }
    $revisionHistory = @($metadata.revisionHistory)
    if ($revisionHistory.Count -eq 0) {
        throw "At least one revisionHistory entry is required in '$metadataPath'."
    }

    $markdownFiles = @(Get-ChildItem -LiteralPath $Directory.FullName -Filter '*.md' -File)
    if ($markdownFiles.Count -ne 1) {
        throw "Expected exactly one Markdown file in '$($Directory.FullName)'; found $($markdownFiles.Count)."
    }
    $lines = @(Get-Content -LiteralPath $markdownFiles[0].FullName -Encoding UTF8)
    $categoryMatch = [regex]::Match($Directory.Name, '^(?<id>[^_]+)_(?<name>.+)$')
    if (-not $categoryMatch.Success) {
        throw "Business category directory must use the '業務大分類ID_業務大分類名' format: $($Directory.FullName)"
    }
    $categoryId = $categoryMatch.Groups['id'].Value
    $categoryName = $categoryMatch.Groups['name'].Value

    $processMatches = New-Object 'System.Collections.Generic.List[object]'
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -match '^##\s+(?<id>[^:\s]+)\s*:\s*(?<name>.+?)\s*$') {
            [void]$processMatches.Add([pscustomobject]@{
                Index = $index
                Id = $Matches['id']
                Name = $Matches['name']
            })
        }
    }
    if ($processMatches.Count -eq 0) {
        [void]$processMatches.Add([pscustomobject]@{ Index = 0; Id = ''; Name = '' })
    }

    $processes = New-Object 'System.Collections.Generic.List[object]'
    for ($processIndex = 0; $processIndex -lt $processMatches.Count; $processIndex++) {
        $startIndex = $processMatches[$processIndex].Index
        $endIndex = if ($processIndex + 1 -lt $processMatches.Count) {
            $processMatches[$processIndex + 1].Index
        } else {
            $lines.Count
        }
        $sectionEndIndex = $endIndex - 1
        $processLines = if ($lines.Count) { @($lines[$startIndex..$sectionEndIndex]) } else { @() }
        $imagePaths = @(Get-FlowImagePaths -MarkdownPath $markdownFiles[0].FullName -Lines $lines -StartIndex $startIndex -EndIndex $endIndex)
        [void]$processes.Add([pscustomobject]@{
            MarkdownPath = $markdownFiles[0].FullName
            Id = $processMatches[$processIndex].Id
            Name = $processMatches[$processIndex].Name
            Overview = Get-MarkdownSection -Lines $processLines -Heading '概要'
            InstanceUnit = Get-MarkdownSection -Lines $processLines -Heading 'ビジネスプロセスインスタンスの単位'
            StartCondition = Get-MarkdownSection -Lines $processLines -Heading '開始条件'
            EndCondition = Get-MarkdownSection -Lines $processLines -Heading '終了条件'
            Remarks = Get-MarkdownSection -Lines $processLines -Heading '備考'
            ImagePaths = $imagePaths
        })
    }

    return [pscustomobject]@{
        Directory = $Directory.FullName
        DirectoryName = $Directory.Name
        CategoryId = $categoryId
        CategoryName = $categoryName
        MetadataPath = $metadataPath
        Metadata = $metadata
        RevisionHistory = $revisionHistory
        Processes = $processes.ToArray()
    }
}

function ConvertTo-RevisionRows {
    param($RevisionHistory, [string[]]$ColumnOrder)

    $rows = New-Object 'System.Collections.Generic.List[object]'
    foreach ($revision in $RevisionHistory) {
        $row = foreach ($field in $ColumnOrder) {
            if (-not $revision.PSObject.Properties[$field]) {
                throw "Revision history entry is missing the '$field' field."
            }
            [string]$revision.$field
        }
        [void]$rows.Add($row)
    }
    return ,$rows
}

function Set-WorkbookMetadata {
    param($Worksheet, [hashtable]$Values)

    $pattern = '[\{\uFF5B](?<key>[A-Za-z][A-Za-z0-9_]*)[\}\uFF5D]'
    $used = $Worksheet.UsedRange
    for ($row = $used.Row; $row -lt $used.Row + $used.Rows.Count; $row++) {
        for ($column = $used.Column; $column -lt $used.Column + $used.Columns.Count; $column++) {
            $cell = $Worksheet.Cells.Item($row, $column)
            $text = [string]$cell.Value2
            if ([string]::IsNullOrEmpty($text)) { continue }
            $matches = [regex]::Matches($text, $pattern)
            if ($matches.Count -eq 0) { continue }
            foreach ($match in $matches) {
                $key = $match.Groups['key'].Value
                if (-not $Values.ContainsKey($key)) {
                    throw "No metadata value is defined for cover placeholder '$key'."
                }
                $text = $text.Replace($match.Value, [string]$Values[$key])
            }
            $cell.NumberFormat = '@'
            $cell.Value2 = $text
        }
    }
}

function Get-SafeWorksheetName {
    param([string]$PreferredName, [System.Collections.Generic.HashSet[string]]$UsedNames)

    $baseName = [regex]::Replace($PreferredName, '[\[\]\*:/\\?]', '_').Trim()
    if ([string]::IsNullOrWhiteSpace($baseName)) { $baseName = '業務フロー図' }
    if ($baseName.Length -gt 31) { $baseName = $baseName.Substring(0, 31) }
    $candidate = $baseName
    $suffix = 2
    while ($UsedNames.Contains($candidate)) {
        $suffixText = "_$suffix"
        $maxLength = 31 - $suffixText.Length
        $candidate = $baseName.Substring(0, [Math]::Min($maxLength, $baseName.Length)) + $suffixText
        $suffix++
    }
    $UsedNames.Add($candidate) | Out-Null
    return $candidate
}

function Expand-FlowSheet {
    param($Worksheet, [int]$PageCount, [int]$FirstFrameRow)

    $firstTitleRow = $FirstFrameRow - 1
    $firstEnd = $FirstFrameRow + $Worksheet.Range("A$FirstFrameRow").MergeArea.Rows.Count - 1
    $secondStart = $firstEnd + 1
    $secondFrameRow = $secondStart + 1
    $continuation = $Worksheet.Range("A$secondFrameRow").MergeArea.Rows.Count + 1
    $secondEnd = $firstEnd + $continuation
    $Worksheet.ResetAllPageBreaks()

    if ($PageCount -eq 1) {
        [void]$Worksheet.Rows.Item("${secondStart}:$secondEnd").Delete(-4162)
    } else {
        $rowHeight = $Worksheet.Rows.Item("${secondStart}:$secondEnd").RowHeight
        for ($page = 3; $page -le $PageCount; $page++) {
            $start = $secondStart + ($page - 2) * $continuation
            $end = $start + $continuation - 1
            [void]$Worksheet.Range("A${secondStart}:BQ$secondEnd").Copy($Worksheet.Range("A${start}:BQ$end"))
            if ($null -ne $rowHeight) {
                $Worksheet.Rows.Item("${start}:$end").RowHeight = $rowHeight
            } else {
                for ($offset = 0; $offset -lt $continuation; $offset++) {
                    $Worksheet.Rows.Item($start + $offset).RowHeight = $Worksheet.Rows.Item($secondStart + $offset).RowHeight
                }
            }
        }
    }

    $setup = $Worksheet.PageSetup
    $lastRow = $firstEnd + ($PageCount - 1) * $continuation
    $setup.PrintArea = '$A$1:$BQ$' + $lastRow
    $setup.PrintTitleRows = '$1:$3'
    $headerHeight = $Worksheet.Range($setup.PrintTitleRows).Height
    $height = [Math]::Max(
        $Worksheet.Rows.Item("1:$($firstTitleRow - 1)").Height,
        ($Worksheet.Rows.Item("${firstTitleRow}:$firstEnd").Height + $headerHeight)
    )
    if ($PageCount -gt 1) {
        $height = [Math]::Max($height, $Worksheet.Rows.Item("${secondStart}:$secondEnd").Height + $headerHeight)
    }
    Set-DiagramPrintScale $Worksheet $height
    for ($page = 1; $page -le $PageCount; $page++) {
        $titleRow = if ($page -eq 1) { $firstTitleRow } else { $secondStart + ($page - 2) * $continuation }
        $Worksheet.Cells.Item($titleRow, 1).Value2 = "業務フロー図（$page/$PageCount）"
        $Worksheet.Rows.Item($titleRow).PageBreak = -4135
    }
    return @(for ($page = 1; $page -le $PageCount; $page++) {
        if ($page -eq 1) { $FirstFrameRow } else { $secondFrameRow + ($page - 2) * $continuation }
    })
}

function Add-FlowImage {
    param(
        $Worksheet,
        [string]$ImagePath,
        $TargetRange,
        [int]$Index
    )

    $image = [System.Drawing.Image]::FromFile($ImagePath)
    try {
        $ratio = $image.Width / [double]$image.Height
    } finally {
        $image.Dispose()
    }

    $padding = 12
    $availableWidth = [Math]::Max(1, $TargetRange.Width - ($padding * 2))
    $availableHeight = [Math]::Max(1, $TargetRange.Height - ($padding * 2))
    $width = $availableWidth
    $height = $width / $ratio
    if ($height -gt $availableHeight) {
        $height = $availableHeight
        $width = $height * $ratio
    }
    $left = $TargetRange.Left + (($TargetRange.Width - $width) / 2)
    $top = $TargetRange.Top + (($TargetRange.Height - $height) / 2)
    $shape = $Worksheet.Shapes.AddPicture($ImagePath, $false, $true, $left, $top, $width, $height)
    $shape.Name = "FlowDiagram_$Index"
    $shape.Placement = 1
}

function Set-FlowSheet {
    param(
        $Worksheet,
        $Process,
        [hashtable]$HeaderValues
    )

    Set-HeaderBandValues -Worksheet $Worksheet -LabelValueMap $HeaderValues
    $Worksheet.Range('R2').NumberFormat = '@'
    $Worksheet.Range('R2').Value2 = [string]$Process.Id
    $values = [ordered]@{
        V2 = $Process.Name
        N5 = $Process.Overview
        N6 = $Process.InstanceUnit
        N7 = $Process.StartCondition
        N8 = $Process.EndCondition
        N9 = $Process.Remarks
    }
    foreach ($address in $values.Keys) {
        $cell = $Worksheet.Range($address)
        $text = [string]$values[$address]
        $cell.Value2 = $text
        $cell.WrapText = $true
        if (-not $text) { continue }
        $area = $cell.MergeArea
        $extraHeight = (Get-DesignTextHeight $area $cell.Font.Size $text) - $area.Height
        if ($extraHeight -gt 0) {
            $lastRow = $area.Rows.Item($area.Rows.Count)
            $height = $lastRow.RowHeight + $extraHeight
            if ($height -gt 409) { throw "Text exceeds the template cell height at ${address}: $($Process.MarkdownPath)" }
            $lastRow.RowHeight = $height
        }
    }
    foreach ($field in @(
        @{ Name = '業務ID'; Value = $Process.Id; Blanks = @('R2') }
        @{ Name = '業務名'; Value = $Process.Name; Blanks = @('V2') }
        @{ Name = '概要'; Value = $Process.Overview; Blanks = @('N5') }
        @{ Name = 'ビジネスプロセスインスタンスの単位'; Value = $Process.InstanceUnit; Blanks = @('N6') }
        @{ Name = '開始条件'; Value = $Process.StartCondition; Blanks = @('N7') }
        @{ Name = '終了条件'; Value = $Process.EndCondition; Blanks = @('N8') }
    )) {
        if (-not $field.Value) {
            Set-MissingExcelContent $Worksheet $Process.MarkdownPath $field.Name $field.Blanks
        }
    }

    $pageCount = [Math]::Max(1, @($Process.ImagePaths).Count)
    $frameRows = @(Expand-FlowSheet -Worksheet $Worksheet -PageCount $pageCount -FirstFrameRow 11)
    if (-not $Process.ImagePaths.Count) {
        Set-MissingExcelContent $Worksheet $Process.MarkdownPath '業務フロー図' @("A$($frameRows[0])")
    }
    for ($index = 0; $index -lt @($Process.ImagePaths).Count; $index++) {
        $page = $index + 1
        $firstRow = $frameRows[$index]
        $targetRange = $Worksheet.Range("A$firstRow").MergeArea
        $imagePath = [string]$Process.ImagePaths[$index]
        if (Test-Path -LiteralPath $imagePath -PathType Leaf) {
            Add-FlowImage -Worksheet $Worksheet -ImagePath $imagePath -TargetRange $targetRange -Index $page
        } else {
            Set-MissingExcelContent $Worksheet $Process.MarkdownPath "業務フロー図 / $imagePath" @("A$firstRow")
        }
    }
}

foreach ($requiredPath in @($commonTemplatePath, $flowTemplatePath, $conversionConfigPath, $sourceRoot)) {
    if (-not (Test-Path -LiteralPath $requiredPath)) {
        throw "Required input was not found: $requiredPath"
    }
}

$conversionConfig = Get-Content -LiteralPath $conversionConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
$revisionColumnOrder = @($conversionConfig.revisionHistoryColumnOrder)
$revisionHistoryHeaders = @($conversionConfig.revisionHistoryHeaders)

$categoryDirectories = New-Object 'System.Collections.Generic.List[System.IO.DirectoryInfo]'
foreach ($directory in @(Get-ChildItem -LiteralPath $sourceRoot -Directory)) {
    if ($directory.Name -notmatch '^[^_]+_.+$') { continue }

    $metadataExists = $false
    foreach ($metadataName in @('document_metadata.json', 'document-metadata.json')) {
        if (Test-Path -LiteralPath (Join-Path $directory.FullName $metadataName) -PathType Leaf) {
            $metadataExists = $true
            break
        }
    }
    $markdownCount = @(Get-ChildItem -LiteralPath $directory.FullName -Filter '*.md' -File).Count
    if (-not $metadataExists -or $markdownCount -ne 1) { continue }

    $selected = (-not $BusinessCategory)
    if (-not $selected) {
        foreach ($selector in $BusinessCategory) {
            if ($directory.Name -eq $selector -or $directory.Name.StartsWith($selector + '_', [System.StringComparison]::Ordinal)) {
                $selected = $true
                break
            }
        }
    }
    if ($selected) { [void]$categoryDirectories.Add($directory) }
}
if ($categoryDirectories.Count -eq 0) {
    $selection = if ($BusinessCategory) { ($BusinessCategory -join ', ') } else { '(all)' }
    throw "No business category directories were found for selection '$selection'."
}

$inputs = @($categoryDirectories | ForEach-Object { Get-BusinessFlowInput -Directory $_ })
foreach ($inputItem in $inputs) {
    $outputPath = Join-Path $outputDirectory ($inputItem.DirectoryName + '_業務フロー図.xlsx')
    if ((Test-Path -LiteralPath $outputPath -PathType Leaf) -and -not $Force) {
        throw "Output already exists. Specify -Force to replace it: $outputPath"
    }
}
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null

$excel = $null
$flowTemplateWorkbook = $null
try {
    $excel = New-ExcelComApp
    $flowTemplateWorkbook = $excel.Workbooks.Open($flowTemplatePath, 0, $true)
    $excel.Calculation = -4135
    $legendTemplateSheet = $flowTemplateWorkbook.Worksheets.Item('凡例')
    $flowTemplateSheet = $flowTemplateWorkbook.Worksheets.Item('業務フロー図（Z99_XXX）')

    foreach ($inputItem in $inputs) {
        $outputPath = Join-Path $outputDirectory ($inputItem.DirectoryName + '_業務フロー図.xlsx')
        $temporaryPath = Join-Path $outputDirectory ('.build-' + [guid]::NewGuid().ToString('N') + '.xlsx')
        $targetWorkbook = $null
        $completed = $false
        try {
            Copy-Item -LiteralPath $commonTemplatePath -Destination $temporaryPath
            $targetWorkbook = $excel.Workbooks.Open($temporaryPath)
            $excel.Calculation = -4135
            if ($targetWorkbook.Worksheets.Count -ne 2) {
                throw "The common workbook must contain exactly two worksheets; found $($targetWorkbook.Worksheets.Count)."
            }

            $latestRevision = $inputItem.RevisionHistory[-1]
            $headerValues = @{}
            foreach ($property in $conversionConfig.headerBandLabelFields.PSObject.Properties) {
                $field = [string]$property.Value
                if (-not $latestRevision.PSObject.Properties[$field]) {
                    throw "Latest revision history entry is missing the '$field' field."
                }
                $headerValues[[string]$property.Name] = [string]$latestRevision.$field
            }

            $coverValues = @{}
            foreach ($property in $inputItem.Metadata.PSObject.Properties) {
                if ($property.Name -eq 'revisionHistory') { continue }
                if ($null -eq $property.Value -or $property.Value -is [string] -or $property.Value.GetType().IsValueType) {
                    $coverValues[$property.Name] = [string]$property.Value
                }
            }
            $coverValues['documentSubtitle'] = "（$($inputItem.CategoryId) $($inputItem.CategoryName)）"
            $coverValues['documentSubTitle'] = $coverValues['documentSubtitle']
            if (-not $coverValues.ContainsKey('version')) {
                $coverValues['version'] = [string]$latestRevision.version
            }

            Set-WorkbookMetadata -Worksheet $targetWorkbook.Worksheets.Item(1) -Values $coverValues
            $revisionSheet = $targetWorkbook.Worksheets.Item(2)
            Set-HeaderBandValues -Worksheet $revisionSheet -LabelValueMap $headerValues
            $revisionHeaderRow = Find-HeaderRowNumber -Worksheet $revisionSheet -Headers $revisionHistoryHeaders
            $revisionColumnMap = Get-HeaderColumnMap -Worksheet $revisionSheet -HeaderRow $revisionHeaderRow -Headers $revisionHistoryHeaders
            $revisionDataStartRow = Get-DataStartRow -Worksheet $revisionSheet -HeaderRow $revisionHeaderRow -ColumnMap $revisionColumnMap
            Set-BodyTableData -Worksheet $revisionSheet -DataStartRow $revisionDataStartRow -ColumnMap $revisionColumnMap -Headers $revisionHistoryHeaders -Rows (ConvertTo-RevisionRows -RevisionHistory $inputItem.RevisionHistory -ColumnOrder $revisionColumnOrder)

            $usedNames = New-Object 'System.Collections.Generic.HashSet[string]'
            $legendTemplateSheet.Copy([System.Type]::Missing, $revisionSheet) | Out-Null
            $legendSheet = $targetWorkbook.Worksheets.Item('凡例')
            $legendSheet.Name = Get-SafeWorksheetName -PreferredName '凡例' -UsedNames $usedNames
            Set-HeaderBandValues -Worksheet $legendSheet -LabelValueMap $headerValues
            $legendSheet.PageSetup.Orientation = 2
            $legendSheet.PageSetup.PaperSize = 9
            $legendSheet.PageSetup.FitToPagesWide = 1
            $legendSheet.PageSetup.FitToPagesTall = 1
            $legendSheet.PageSetup.PrintArea = '$A$1:$BQ$50'
            Set-DiagramPrintScale $legendSheet
            $legendDirectory = Join-Path $sourceRoot '凡例'
            $legendCandidateNames = @('業務フロー図_凡例.drawio.png', '凡例.drawio.png')
            $legendImagePath = $null
            foreach ($legendCandidateName in $legendCandidateNames) {
                $candidatePath = Join-Path $legendDirectory $legendCandidateName
                if (Test-Path -LiteralPath $candidatePath -PathType Leaf) {
                    $legendImagePath = $candidatePath
                    break
                }
            }
            if ($legendImagePath) {
                $legendRange = $legendSheet.Range('A5').MergeArea
                Add-FlowImage -Worksheet $legendSheet -ImagePath $legendImagePath -TargetRange $legendRange -Index 0
            } else {
                Set-MissingExcelContent $legendSheet $legendDirectory '業務フロー図 / 凡例' @('A5')
            }

            foreach ($process in $inputItem.Processes) {
                $flowTemplateSheet.Copy([System.Type]::Missing, $targetWorkbook.Worksheets.Item($targetWorkbook.Worksheets.Count)) | Out-Null
                $flowSheet = $targetWorkbook.Worksheets.Item($targetWorkbook.Worksheets.Count)
                $preferredName = if ($process.Id) { "$($process.Id)_$($process.Name)" } else { '業務フロー図' }
                $flowSheet.Name = Get-SafeWorksheetName -PreferredName $preferredName -UsedNames $usedNames
                Set-FlowSheet -Worksheet $flowSheet -Process $process -HeaderValues $headerValues
            }

            $targetWorkbook.Save()
            $targetWorkbook.Close($false)
            $targetWorkbook = $null
            [System.GC]::Collect()
            [System.GC]::WaitForPendingFinalizers()
            if (Test-Path -LiteralPath $outputPath -PathType Leaf) {
                try {
                    Remove-Item -LiteralPath $outputPath -Force
                } catch {
                    throw "The output Excel file is open or locked. Close '$outputPath' in Microsoft Excel and rerun the command with -Force."
                }
            }
            Move-Item -LiteralPath $temporaryPath -Destination $outputPath
            $completed = $true
            Write-Output "Created $outputPath"
        } finally {
            if ($targetWorkbook) {
                $targetWorkbook.Close($false)
                $targetWorkbook = $null
            }
            if (-not $completed -and (Test-Path -LiteralPath $temporaryPath -PathType Leaf)) {
                Remove-Item -LiteralPath $temporaryPath -Force
            }
        }
    }
} finally {
    if ($flowTemplateWorkbook) {
        $flowTemplateWorkbook.Close($false)
        $flowTemplateWorkbook = $null
    }
    $flowTemplateSheet = $null
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    if ($excel) { Close-ExcelComApp -Excel $excel }
}
