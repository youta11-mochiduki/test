function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}
function Write-Success {
    param([string]$Message)
    Write-Host "[OK]   $Message" -ForegroundColor Green
}

function Write-Error-Custom {
    param([string]$Message)
    Write-Host "[ERR]  $Message" -ForegroundColor Red
}

function Write-Warning-Custom {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Test-Command {
    param([string]$Command)
    $null = Get-Command $Command -ErrorAction SilentlyContinue
    return $?
}

function Ensure-Directory {
    param([string]$Path)
    if (!(Test-Path $Path)) {
        New-Item -ItemType Directory -Force -Path $Path | Out-Null
        Write-Info "Created directory: $Path"
    }
}

function Get-SourceFiles {
    param([string]$SourceDir)
    return Get-ChildItem -Path $SourceDir -Filter "*.md" -File -Recurse |
        Sort-Object `
            @{ Expression = { $directoryName = Split-Path $_.DirectoryName -Leaf; if ($directoryName -match '^([0-9]+)[_＿-]') { [int]$Matches[1] } else { [int]::MaxValue } } },
            @{ Expression = { if ($_.BaseName -match '^[0-9]+[_＿-]([0-9]+)[_＿-]') { [int]$Matches[1] } elseif ($_.BaseName -match '^([0-9]+)[_＿-]') { [int]$Matches[1] } else { [int]::MaxValue } } },
            FullName
}

function Get-MermaidFiles {
    param([string]$MermaidDir)
    return Get-ChildItem -Path $MermaidDir -Filter "*.mmd" -File
}

function Test-PandocAvailable {
    if (!(Test-Command pandoc)) {
        Write-Error-Custom "pandoc not found"
        Write-Info "Install: choco install pandoc"
        return $false
    }
    return $true
}

function Test-MermaidCliAvailable {
    if (!(Test-Command mmdc)) {
        Write-Warning-Custom "mermaid-cli not found"
        Write-Info "Install: npm install -g @mermaid-js/mermaid-cli"
        return $false
    }
    return $true
}

function Convert-MermaidToPng {
    param([string]$MermaidFile, [string]$OutputPath)
    if (!(Test-Command mmdc)) { return $false }
    try {
        mmdc -i $MermaidFile -o $OutputPath -w 1600 -H 900
        Write-Success "Generated Mermaid image: $(Split-Path $OutputPath -Leaf)"
        return $true
    }
    catch {
        Write-Error-Custom "Failed Mermaid conversion: $MermaidFile"
        Write-Error-Custom $_.Exception.Message
        return $false
    }
}

function Join-MarkdownFiles {
    param([string[]]$FilePaths, [string]$OutputPath)
    try {
        $content = @()
        $lastDirectory = $null
        foreach ($file in $FilePaths) {
            if (Test-Path $file) {
                $directory = Split-Path $file -Parent
                if ($directory -ne $lastDirectory) {
                    $directoryName = Split-Path $directory -Leaf
                    if ($directoryName -match '^([0-9]+)[_＿-](.+)$') { $content += "# $($Matches[1]). $($Matches[2])"; $content += "" }
                    $lastDirectory = $directory
                }
                $fileName = [System.IO.Path]::GetFileNameWithoutExtension($file)
                $chapterNumber = $null
                if ($fileName -match '^([0-9]+)[_＿-]([0-9]+)[_＿-]') { $chapterNumber = "{0}_{1}" -f $Matches[1], $Matches[2] }
                elseif ($fileName -match '^([0-9]+)[_＿-]') { $chapterNumber = $Matches[1] }
                $fileContent = Get-Content -Path $file -Raw -Encoding UTF8
                $fileDir = Split-Path -Parent $file
                $outputDir = Split-Path -Parent $OutputPath
                $fileLines = $fileContent -split "`n"
                $processedLines = foreach ($fileLine in $fileLines) {
                    if ($fileLine -match '!\[([^\]]*)\]\(([^)]+)\)') {
                        $altText = $Matches[1]
                        $imagePath = $Matches[2]
                        if ($imagePath -notmatch '^https?://' -and $imagePath -notmatch '^<.*>$' -and $imagePath -notmatch '^[A-Z]:') {
                            $fullPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($fileDir, $imagePath))
                            if (Test-Path $fullPath) {
                                $fullPathParts = ([System.IO.Path]::GetFullPath($fullPath) -split '\\')
                                $outputPathParts = ([System.IO.Path]::GetFullPath($outputDir) -split '\\')
                                $commonLength = 0
                                for ($partIndex = 0; $partIndex -lt [Math]::Min($fullPathParts.Count, $outputPathParts.Count); $partIndex++) {
                                    if ($fullPathParts[$partIndex] -ieq $outputPathParts[$partIndex]) {
                                        $commonLength = $partIndex + 1
                                    }
                                    else {
                                        break
                                    }
                                }
                                $relativeParts = @()
                                for ($partIndex = $commonLength; $partIndex -lt $outputPathParts.Count; $partIndex++) {
                                    $relativeParts += '..'
                                }
                                for ($partIndex = $commonLength; $partIndex -lt $fullPathParts.Count; $partIndex++) {
                                    $relativeParts += $fullPathParts[$partIndex]
                                }
                                $relativePath = $relativeParts -join '/'
                                "![${altText}]($relativePath)"
                            }
                            else {
                                $fileLine
                            }
                        }
                        else {
                            $fileLine
                        }
                    }
                    else {
                        $fileLine
                    }
                }
                $fileContent = $processedLines -join "`n"
                $content += Add-MarkdownHeadingNumbers -Content $fileContent -ChapterNumber $chapterNumber -HeadingLevelOffset 1
                $content += ""
            }
        }
        $mergedContent = Add-MarkdownTableNumbers -Content ($content -join "`n")
        Set-Content -Path $OutputPath -Value $mergedContent -Encoding UTF8
        Write-Success "Merged markdown: $OutputPath"
        return $true
    }
    catch {
        Write-Error-Custom "Failed to merge markdown"
        Write-Error-Custom $_.Exception.Message
        return $false
    }
}

function Add-MarkdownHeadingNumbers {
    param([string]$Content, [string]$ChapterNumber = $null, [int]$HeadingLevelOffset = 0)
    $chapter = if ($ChapterNumber) { $ChapterNumber } else { "1" }
    $markdownChapter = $chapter -replace '_', '.'
    $section = 0; $item = 0; $subItem = 0; $inFence = $false
    $numbered = foreach ($line in ($Content -split "`r?`n")) {
        if ($line -match '^\s*```') { $inFence = !$inFence; $line; continue }
        if ($inFence) { $line; continue }
        if ($line -match '^# ([^#].*)$') { $section = 0; $item = 0; $subItem = 0; "## $markdownChapter $(Get-MarkdownHeadingTitle $line)"; continue }
        if ($line -match '^## ([^#].*)$') { $section++; $item = 0; $subItem = 0; "### {0}.{1} {2}" -f $markdownChapter, $section, (Get-MarkdownHeadingTitle $line); continue }
        if ($line -match '^### ([^#].*)$') { $item++; $subItem = 0; "#### {0}.{1}.{2} {3}" -f $markdownChapter, $section, $item, (Get-MarkdownHeadingTitle $line); continue }
        if ($line -match '^#### ([^#].*)$') { $subItem++; "##### {0}.{1}.{2}.{3} {4}" -f $markdownChapter, $section, $item, $subItem, (Get-MarkdownHeadingTitle $line); continue }
        $line
    }
    return ($numbered -join "`n")
}

function Get-MarkdownHeadingTitle {
    param([string]$Heading)

    return ($Heading -replace '^\s*#{1,6}\s+', '' -replace '^(?:\d+(?:[._]\d+)+\.?\s+|\d+\.?\s+(?=\D))', '').Trim()
}

function Get-MarkdownCaptionDirective {
    param([string]$Line)

    if ($Line -match '^\s*<!--\s*(figure|table)\s*:\s*(.+?)\s*-->\s*$') {
        return [pscustomobject]@{
            Type = $Matches[1]
            Caption = $Matches[2].Trim()
        }
    }

    return $null
}

function Get-MarkdownChapterNumber {
    param([string]$Line)

    if ($Line -match '^#\s+(\d+)\.\s+\S') { return [int]$Matches[1] }
}

function Add-MarkdownTableNumbers {
    param([string]$Content)

    $chapter = 0
    $tableNumber = 0
    $heading = $null
    $pendingTitle = $null
    $inFence = $false
    $lines = $Content -split "`r?`n"
    $numbered = for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($line -match '^\s*```') { $inFence = !$inFence }
        if (!$inFence) {
            $chapterNumber = Get-MarkdownChapterNumber $line
            if ($chapterNumber) {
                $chapter = $chapterNumber
                $tableNumber = 0
            }
            if ($line -match '^#{1,6}\s+\S') {
                $heading = Get-MarkdownHeadingTitle $line
            }
            $directive = Get-MarkdownCaptionDirective $line
            if ($directive -and $directive.Type -eq 'table') {
                $pendingTitle = $directive.Caption -replace '^表\s*\d+(?:_\d+)?\s+', ''
                continue
            }
            if ($line -match '^\s*\|.+\|\s*$' -and $i + 1 -lt $lines.Count -and
                $lines[$i + 1] -match '^\s*\|(?:\s*:?-+:?\s*\|)+\s*$') {
                if (!$chapter) { throw "Table is outside a numbered chapter: $line" }
                $title = if ($pendingTitle) { $pendingTitle } else { $heading }
                $tableNumber++
                "<!-- table: 表${chapter}_$tableNumber $title -->"
                $pendingTitle = $null
            } elseif ($pendingTitle -and $line.Trim()) {
                throw "Table caption must immediately precede a Markdown table: $pendingTitle"
            }
        }
        $line
    }
    if ($pendingTitle) { throw "Table caption has no Markdown table: $pendingTitle" }

    return ($numbered -join "`n")
}

function Get-DocumentMetadata {
    param(
        [string]$MetadataFile
    )

    if (!(Test-Path $MetadataFile)) {
        throw "Document metadata file not found: $MetadataFile"
    }

    try {
        $metadata = Get-Content -Path $MetadataFile -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        throw "Invalid document metadata JSON: $MetadataFile ($($_.Exception.Message))"
    }

    foreach ($property in @('procurementTitle', 'documentTitle', 'version', 'date', 'organization')) {
        if ([string]::IsNullOrWhiteSpace([string]$metadata.$property)) {
            throw "Document metadata property is required: $property"
        }
    }

    return $metadata
}

function New-WordRawParagraph {
    param(
        [string]$Text,
        [int]$FontSize = 22,
        [switch]$Bold,
        [switch]$Cover,
        [ValidateSet('left', 'center')]
        [string]$Align = 'center'
    )

    $escapedText = [System.Security.SecurityElement]::Escape($Text) -replace "`r?`n", '</w:t><w:br/><w:t>'
    $boldXml = if ($Bold) { '<w:b/>' } else { '' }
    $coverXml = if ($Cover) { '<w:keepNext/>' } else { '' }
    return @(
        '```{=openxml}',
        "<w:p><w:pPr><w:jc w:val='$Align'/>$coverXml<w:spacing w:after='260'/></w:pPr><w:r><w:rPr>$boldXml<w:sz w:val='$FontSize'/><w:szCs w:val='$FontSize'/></w:rPr><w:t>$escapedText</w:t></w:r></w:p>",
        '```',
        ''
    )
}

function New-WordTocField {
    $wordNamespace = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
    $document = New-Object System.Xml.XmlDocument
    $paragraph = $document.CreateElement('w:p', $wordNamespace)
    $beginRun = $document.CreateElement('w:r', $wordNamespace)
    $beginField = $document.CreateElement('w:fldChar', $wordNamespace)
    $beginField.SetAttribute('fldCharType', $wordNamespace, 'begin') | Out-Null
    $beginRun.AppendChild($beginField) | Out-Null
    $paragraph.AppendChild($beginRun) | Out-Null
    $instructionRun = $document.CreateElement('w:r', $wordNamespace)
    $instruction = $document.CreateElement('w:instrText', $wordNamespace)
    $xmlSpace = $document.CreateAttribute('xml', 'space', 'http://www.w3.org/XML/1998/namespace')
    $xmlSpace.Value = 'preserve'
    $instruction.Attributes.Append($xmlSpace) | Out-Null
    $instruction.InnerText = ' TOC \o "1-4" \h \z \u '
    $instructionRun.AppendChild($instruction) | Out-Null
    $paragraph.AppendChild($instructionRun) | Out-Null
    $separateRun = $document.CreateElement('w:r', $wordNamespace)
    $separateField = $document.CreateElement('w:fldChar', $wordNamespace)
    $separateField.SetAttribute('fldCharType', $wordNamespace, 'separate') | Out-Null
    $separateRun.AppendChild($separateField) | Out-Null
    $placeholder = $document.CreateElement('w:t', $wordNamespace)
    $placeholder.InnerText = '目次を生成しています...'
    $separateRun.AppendChild($placeholder) | Out-Null
    $paragraph.AppendChild($separateRun) | Out-Null
    $endRun = $document.CreateElement('w:r', $wordNamespace)
    $endField = $document.CreateElement('w:fldChar', $wordNamespace)
    $endField.SetAttribute('fldCharType', $wordNamespace, 'end') | Out-Null
    $endRun.AppendChild($endField) | Out-Null
    $paragraph.AppendChild($endRun) | Out-Null
    return @('```{=openxml}', $paragraph.OuterXml, '```', '')
}

function New-WordBlankParagraph {
    return @(
        '```{=openxml}',
        '<w:p><w:pPr><w:jc w:val="center"/><w:spacing w:after="120"/></w:pPr></w:p>',
        '```',
        ''
    )
}

function New-WordRevisionTable {
    param(
        [object]$Metadata
    )

    $widths = @($Metadata.wordFormatting.revisionTableColumnWidthsMm | ForEach-Object { [int]([double]$_ * 56.7) })
    $fontSize = [int]([double]$Metadata.wordFormatting.revisionTableFontSizePt * 2)
    $rows = New-Object System.Collections.Generic.List[string]
    $headers = @($Metadata.revisionVersionLabel, $Metadata.revisionDateLabel, $Metadata.revisionReasonLabel, $Metadata.revisionLocationLabel, $Metadata.revisionAuthorLabel, $Metadata.revisionApproverLabel)
    $rows.Add('<w:tr>')
    for ($index = 0; $index -lt $headers.Count; $index++) {
        $header = $headers[$index]
        $text = [System.Security.SecurityElement]::Escape([string]$header)
        $rows.Add("<w:tc><w:tcPr><w:tcW w:w='$($widths[$index])' w:type='dxa'/><w:shd w:fill='D9F0F7'/></w:tcPr><w:p><w:pPr><w:jc w:val='center'/></w:pPr><w:r><w:rPr><w:sz w:val='$fontSize'/><w:szCs w:val='$fontSize'/></w:rPr><w:t>$text</w:t></w:r></w:p></w:tc>")
    }
    $rows.Add('</w:tr>')
    foreach ($revision in @($Metadata.revisionHistory)) {
        $values = @($revision.version, $revision.date, $revision.reason, $revision.location, $revision.author, $revision.approver)
        $rows.Add('<w:tr>')
        for ($index = 0; $index -lt $values.Count; $index++) {
            $value = $values[$index]
            $text = [System.Security.SecurityElement]::Escape([string]$value)
            $align = if ($index -in @(2, 3)) { 'left' } else { 'center' }
            $rows.Add("<w:tc><w:tcPr><w:tcW w:w='$($widths[$index])' w:type='dxa'/></w:tcPr><w:p><w:pPr><w:jc w:val='$align'/></w:pPr><w:r><w:rPr><w:sz w:val='$fontSize'/><w:szCs w:val='$fontSize'/></w:rPr><w:t>$text</w:t></w:r></w:p></w:tc>")
        }
        $rows.Add('</w:tr>')
    }
    $grid = ($widths | ForEach-Object { "<w:gridCol w:w='$_'/>" }) -join ''
    return @(
        '```{=openxml}',
        "<w:tbl><w:tblPr><w:jc w:val='center'/><w:tblLayout w:type='fixed'/></w:tblPr><w:tblGrid>$grid</w:tblGrid>$($rows -join '')</w:tbl>",
        '```',
        ''
    )
}

function New-WordPageBreak {
    return @(
        '```{=openxml}',
        '<w:p><w:r><w:br w:type="page"/></w:r></w:p>',
        '```',
        ''
    )
}

function Convert-MarkdownForOutput {
    param(
        [string]$MarkdownFile,
        [string]$MetadataFile,
        [ValidateSet('word')]
        [string]$Format
    )

    $metadata = Get-DocumentMetadata -MetadataFile $MetadataFile
    $source = Get-Content -Path $MarkdownFile -Raw -Encoding UTF8
    $markdownDirectory = Split-Path -Parent (Resolve-Path $MarkdownFile).Path
    $source = [regex]::Replace($source, "!\[([^\]]*)\]\(([^)]+)\)", {
        param($match)
        $imagePath = $match.Groups[2].Value
        if ($imagePath -match '^https?://' -or $imagePath -match '^<' -or $imagePath -match '^[A-Z]:') {
            return $match.Value
        }
        $fullPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($markdownDirectory, $imagePath))
        if (Test-Path $fullPath) {
            return "![{0}](<{1}>)" -f $match.Groups[1].Value, ($fullPath -replace '\\', '/')
        }
        return $match.Value
    })

    $cover = @()
    for ($index = 0; $index -lt 8; $index++) {
            $cover += New-WordBlankParagraph
        }
        $cover += New-WordRawParagraph -Text $metadata.procurementTitle -FontSize 36 -Cover
        $cover += New-WordBlankParagraph
        $cover += New-WordRawParagraph -Text $metadata.documentTitle -FontSize 36 -Cover
        for ($index = 0; $index -lt 6; $index++) {
            $cover += New-WordBlankParagraph
        }
        $cover += New-WordRawParagraph -Text $metadata.version -FontSize 28 -Cover
        $cover += New-WordRawParagraph -Text $metadata.date -FontSize 28 -Cover
        $cover += New-WordRawParagraph -Text $metadata.organization -FontSize 28 -Cover
        $cover += New-WordPageBreak
        $cover += New-WordRawParagraph -Text $metadata.revisionTitle -FontSize 24 -Align center
        $cover += New-WordRevisionTable -Metadata $metadata
        $cover += @('', '')
        $cover += New-WordPageBreak
        $cover += New-WordRawParagraph -Text $metadata.tocTitle -FontSize 28 -Bold -Align left
    $cover += New-WordTocField

    $tempMarkdown = Join-Path ([System.IO.Path]::GetTempPath()) ("design-doc-$Format-" + [guid]::NewGuid().ToString('N') + '.md')
    [System.IO.File]::WriteAllLines($tempMarkdown, ($cover + $source), [System.Text.UTF8Encoding]::new($false))
    return [pscustomobject]@{
        MarkdownFile = $tempMarkdown
        Metadata = $metadata
    }
}

function Convert-MarkdownCaptionsForOutput {
    param(
        [string]$Content,
        [ValidateSet('word')]
        [string]$Format
    )

    $tablePattern = '(?m)(?<table>(?:^[ \t]*\|.*\|[ \t]*\r?\n)+)\r?\nTable:[ \t]*(?<caption>[^\r\n]+)'
    $Content = [regex]::Replace($Content, $tablePattern, {
        param($match)
        "$($match.Groups['caption'].Value.Trim())`n`n$($match.Groups['table'].Value.TrimEnd())`n"
    })

    $lines = $Content -split "`r?`n"
    $spacedLines = New-Object System.Collections.Generic.List[string]
    $inFence = $false
    $inTable = $false
    $pendingFigureCaption = $null
    $pendingTableCaption = $null
    for ($index = 0; $index -lt $lines.Count; $index++) {
        $line = $lines[$index]
        if ($line -match '^\s*```') {
            $inFence = !$inFence
        }
        if (!$inFence) {
            $directive = Get-MarkdownCaptionDirective $line
            if ($directive -and $directive.Type -eq 'figure') {
                $pendingFigureCaption = $directive.Caption
                continue
            }
            if ($directive -and $directive.Type -eq 'table') {
                $pendingTableCaption = $directive.Caption
                continue
            }
        }
        $isHeading = !$inFence -and $line -match '^\s*#{1,6}\s+'
        $isImage = !$inFence -and $line -match '^\s*!\['
        $isTable = !$inFence -and $line -match '^\s*\|.*\|\s*$'
        if (!$inFence -and ($isHeading -or $isImage -or ($isTable -and !$inTable))) {
            if ($spacedLines.Count -gt 0 -and $spacedLines[$spacedLines.Count - 1] -ne '') {
                $spacedLines.Add('')
            }
        }
        if ($isTable -and !$inTable -and $pendingTableCaption) {
            $spacedLines.Add($pendingTableCaption)
            $spacedLines.Add('')
            $pendingTableCaption = $null
        }
        $spacedLines.Add($line)
        if ($isImage -and $pendingFigureCaption) {
            $spacedLines.Add('')
            $spacedLines.Add($pendingFigureCaption)
            $pendingFigureCaption = $null
        }
        if ($isTable) {
            $inTable = $true
        }
        elseif ($inTable) {
            if ($spacedLines[$spacedLines.Count - 1] -ne '') {
                $spacedLines.Add('')
            }
            $inTable = $false
        }
        if (($isHeading -or $isImage) -and $index + 1 -lt $lines.Count -and $lines[$index + 1].Trim() -ne '') {
            $spacedLines.Add('')
        }
    }
    $Content = $spacedLines -join "`n"

    return $Content
}

function Add-MarkdownTableCaptions {
    param([string[]]$Lines)

    $output = New-Object System.Collections.Generic.List[string]
    $pendingCaption = $null
    $inTable = $false
    $tableCaption = $null

    foreach ($line in $Lines) {
        $directive = Get-MarkdownCaptionDirective $line
        if ($directive -and $directive.Type -eq 'table') {
            $pendingCaption = $directive.Caption
            continue
        }

        $isTableLine = $line -match '^\s*\|.*\|\s*$'
        if ($isTableLine) {
            if (!$inTable -and $pendingCaption) {
                $tableCaption = $pendingCaption
                $pendingCaption = $null
            }
            $inTable = $true
            $output.Add($line)
            continue
        }

        if ($inTable) {
            if ($tableCaption) {
                $output.Add('')
                $output.Add(('Table: {0}' -f $tableCaption))
            }
            $inTable = $false
            $tableCaption = $null
        }

        if ($pendingCaption) {
            $output.Add(('<!-- table: {0} -->' -f $pendingCaption))
            $pendingCaption = $null
        }
        $output.Add($line)
    }

    if ($inTable -and $tableCaption) {
        $output.Add('')
        $output.Add(('Table: {0}' -f $tableCaption))
    }

    return $output.ToArray()
}

function Convert-MarkdownToHtml {
    param(
        [string]$MarkdownFile,
        [string]$OutputPath,
        [string]$CssFile = $null
    )

    if (!(Test-PandocAvailable)) {
        return $false
    }

    try {
        $pandocArgs = @(
            $MarkdownFile,
            "-o", $OutputPath,
            "-f", "markdown",
            "-t", "html5",
            "-s",
            "-c", "style.css"
        )

        if ($CssFile -and (Test-Path $CssFile)) {
            $pandocArgs[-1] = $CssFile
        }

        & pandoc @pandocArgs
        Write-Success "Generated HTML: $(Split-Path $OutputPath -Leaf)"
        return $true
    }
    catch {
        Write-Error-Custom "Failed to generate HTML"
        Write-Error-Custom $_.Exception.Message
        return $false
    }
}
