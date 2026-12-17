param(
    [string]$SourceDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'source'),
    [Parameter(Mandatory)]
    [string]$OutputDir,
    [Parameter(Mandatory)]
    [string[]]$DocumentPath,
    [switch]$NoClobber
)

$ErrorActionPreference = 'Stop'

function ConvertFrom-MarkdownCell {
    param([string]$Value)
    return (($Value.Trim() -replace '<br\s*/?>', "`n") -replace '\\_', '_')
}

function ConvertFrom-MarkdownTable {
    param([string[]]$Lines)
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($line in $Lines) {
        if ($line -notmatch '^\s*\|.*\|\s*$') { continue }
        $cells = $line.Trim().Trim('|').Split('|') | ForEach-Object { ConvertFrom-MarkdownCell $_ }
        if (($cells -join '') -match '^[-: ]+$') { continue }
        [void]$rows.Add(@($cells))
    }
    return $rows
}

function Get-JsonFile {
    param([string]$Path, [object]$DefaultValue)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $DefaultValue }
    return Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Get-DocumentConfig {
    param([string]$InputPath)
    $directory = Split-Path -Parent $InputPath
    $metadataPath = @('document_metadata.json', 'document-metadata.json') |
        ForEach-Object { Join-Path $directory $_ } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
        Select-Object -First 1
    if (-not $metadataPath) { throw "Document metadata was not found next to: $InputPath" }
    $sourceDirectory = Get-Item $directory
    while ($sourceDirectory -and $sourceDirectory.Name -ne 'source') {
        $sourceDirectory = $sourceDirectory.Parent
    }
    $commonConfigPath = if ($sourceDirectory) { Join-Path $sourceDirectory.FullName 'config\document-config.json' } else { $null }
    $config = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($config -isnot [pscustomobject]) { throw "Expected a metadata object in '$metadataPath'." }
    $commonConfig = if ($commonConfigPath) { Get-JsonFile $commonConfigPath ([pscustomobject]@{}) } else { [pscustomobject]@{} }
    foreach ($property in $commonConfig.psobject.Properties) {
        if ($property.Name -ne 'wordFormatting' -and -not $config.psobject.Properties[$property.Name]) {
            $config | Add-Member -NotePropertyName $property.Name -NotePropertyValue $property.Value
        }
    }
    $markdownBaseName = [System.IO.Path]::GetFileNameWithoutExtension($InputPath)
    $documentRevisionHistoryPath = Join-Path $directory ($markdownBaseName + '.revisionHistory.json')
    $revisionHistory = if (Test-Path -LiteralPath $documentRevisionHistoryPath -PathType Leaf) {
        Get-JsonFile $documentRevisionHistoryPath @()
    } else {
        Get-JsonFile (Join-Path $directory 'revisionHistory.json') @()
    }
    if ($config.revisionHistory) { $revisionHistory = $config.revisionHistory }
    return [pscustomobject]@{
        Config = $config
        RevisionHistory = @($revisionHistory)
        MetadataPath = $metadataPath
    }
}

function Get-MarkdownParts {
    param([string]$Path)
    $lines = @(Get-Content -LiteralPath $Path -Encoding UTF8)
    $documentMetadata = Get-DocumentConfig $Path
    $title = if ($documentMetadata.Config.documentTitle) { [string]$documentMetadata.Config.documentTitle } else { [System.IO.Path]::GetFileNameWithoutExtension($Path) }
    if (-not $documentMetadata.Config.documentTitle) {
        foreach ($line in $lines) {
            if ($line -match '^#\s+(.+?)\s*$') { $title = $Matches[1].Trim(); break }
        }
    }

    $revisionStart = -1
    $revisionEnd = $lines.Count
    $revisionHeadingTitles = @(
        -join ([char[]]@(0x6539, 0x7248, 0x5C65, 0x6B74)),
        -join ([char[]]@(0x6539, 0x8A02, 0x5C65, 0x6B74))
    )
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -match '^##\s+(.+?)\s*$') {
            if ($revisionHeadingTitles -contains $Matches[1].Trim()) { $revisionStart = $index; break }
        }
    }
    $revisionRows = New-Object System.Collections.Generic.List[object]
    $revisionFields = @('version', 'date', 'location', 'reason', 'author', 'approver')
    $revisions = $documentMetadata.RevisionHistory
    foreach ($revision in $revisions) {
        if ($revision -is [string]) { continue }
        foreach ($field in $revisionFields) {
            if (-not $revision -or -not $revision.PSObject.Properties[$field] -or $revision.$field -isnot [string]) {
                throw "revisionHistory entry $($revisionRows.Count + 1) must have a string '$field' in '$($documentMetadata.MetadataPath)'."
            }
        }
        if ([string]::IsNullOrWhiteSpace($revision.version) -or [string]::IsNullOrWhiteSpace($revision.date)) {
            throw "revisionHistory entry $($revisionRows.Count + 1) must have a version and date in '$($documentMetadata.MetadataPath)'."
        }
        [void]$revisionRows.Add(@($revisionFields | ForEach-Object { [string]$revision.$_ }))
    }
    if ($revisionStart -ge 0) {
        for ($index = $revisionStart + 1; $index -lt $lines.Count; $index++) {
            if ($lines[$index] -match '^##\s+') { $revisionEnd = $index; break }
        }
        $tableLines = @($lines[$revisionStart..($revisionEnd - 1)] | Where-Object { $_ -match '^\s*\|.*\|\s*$' })
        if ($revisionRows.Count -eq 0) {
            $parsedTableRows = @(ConvertFrom-MarkdownTable $tableLines)
            for ($rowIndex = 1; $rowIndex -lt $parsedTableRows.Count; $rowIndex++) {
                $row = @($parsedTableRows[$rowIndex])
                if ($row.Count -gt 0 -and (@($row | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }).Count -gt 0)) {
                    [void]$revisionRows.Add($row)
                }
            }
        }
    }

    $designLines = New-Object System.Collections.Generic.List[string]
    $headingNumber = 0
    $sectionNumber = 0
    $itemNumber = 0
    $fence = $null
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($index -eq 0 -and $lines[$index] -match '^#\s+') { continue }
        if ($revisionStart -ge 0 -and $index -ge $revisionStart -and $index -lt $revisionEnd) { continue }
        if ($lines[$index] -match '^\s{0,3}(`{3,}|~{3,})(.*)$') {
            $marker = $Matches[1]
            if (-not $fence) { $fence = $marker }
            elseif ($marker[0] -eq $fence[0] -and $marker.Length -ge $fence.Length -and [string]::IsNullOrWhiteSpace($Matches[2])) { $fence = $null }
            [void]$designLines.Add($lines[$index])
            continue
        }
        if ($fence) { [void]$designLines.Add($lines[$index]); continue }
        if ($lines[$index] -match '^##\s+(.+?)\s*$') {
            $headingNumber++
            $sectionNumber = 0
            $itemNumber = 0
            [void]$designLines.Add('## ' + $headingNumber + '. ' + $Matches[1].Trim())
        } elseif ($headingNumber -gt 0 -and $lines[$index] -match '^###\s+(.+?)\s*$') {
            $sectionNumber++
            $itemNumber = 0
            [void]$designLines.Add('### ' + $headingNumber + '.' + $sectionNumber + '. ' + $Matches[1].Trim())
        } elseif ($sectionNumber -gt 0 -and $lines[$index] -match '^####\s+(.+?)\s*$') {
            $itemNumber++
            [void]$designLines.Add('#### ' + $headingNumber + '.' + $sectionNumber + '.' + $itemNumber + '. ' + $Matches[1].Trim())
        } else {
            [void]$designLines.Add($lines[$index])
        }
    }
    $documentSubTitle = if ($documentMetadata.Config.documentSubTitle) { [string]$documentMetadata.Config.documentSubTitle } else { '' }
    $revisionVersion = if ($documentMetadata.Config.version) { ([string]$documentMetadata.Config.version).Trim() } else { '' }
    for ($rowIndex = $revisionRows.Count - 1; -not $revisionVersion -and $rowIndex -ge 0; $rowIndex--) {
        if (-not [string]::IsNullOrWhiteSpace([string]$revisionRows[$rowIndex][0])) {
            $revisionVersion = [string]$revisionRows[$rowIndex][0]
            break
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($revisionVersion)) {
        $revisionSuffix = [char]0x7248
        $revisionVersion = $revisionVersion.TrimEnd($revisionSuffix)
        $revisionVersion = [string]::Concat($revisionVersion, $revisionSuffix)
    }
    return [pscustomobject]@{
        Title = $title
        DocumentSubTitle = $documentSubTitle
        Config = $documentMetadata.Config
        RevisionRows = $revisionRows
        RevisionVersion = $revisionVersion
        DesignLines = $designLines
    }
}

function Resolve-WordFileName {
    param([object]$Config, [string]$DefaultBaseName, [string]$MarkdownFileName)
    $pattern = if ($Config.wordFileName) { [string]$Config.wordFileName } else { $DefaultBaseName + '.docx' }
    $markdownBaseName = [System.IO.Path]::GetFileNameWithoutExtension($MarkdownFileName)
    $pattern = $pattern.Replace('{markdownFileName}', $MarkdownFileName)
    $pattern = $pattern.Replace('{markdownBaseName}', $markdownBaseName)
    $documentType = if ($Config.documentTypeName) { [string]$Config.documentTypeName } elseif ($Config.documentType) { [string]$Config.documentType } else { '' }
    $replacements = @{
        '{documentTitle}' = [string]$Config.documentTitle
        '{documentType}' = $documentType
        '{documentTypeEn}' = [string]$Config.documentType
    }
    foreach ($token in $replacements.Keys) { $pattern = $pattern.Replace($token, $replacements[$token]) }
    $pattern = $pattern -replace '_{2,}', '_'
    $fileName = Split-Path -Leaf $pattern
    foreach ($invalidCharacter in [System.IO.Path]::GetInvalidFileNameChars()) { $fileName = $fileName.Replace([string]$invalidCharacter, '_') }
    if (-not $fileName.EndsWith('.docx', [System.StringComparison]::OrdinalIgnoreCase)) { $fileName += '.docx' }
    return $fileName
}

function ConvertTo-WordRevisionRow {
    param([string[]]$Values)
    $cells = foreach ($value in $Values) {
        $text = (($value -split '\r\n|\r|\n' | ForEach-Object {
            '<w:t xml:space="preserve">' + [System.Security.SecurityElement]::Escape($_) + '</w:t>'
        }) -join '<w:br/>')
        '<w:tc><w:p><w:r>' + $text + '</w:r></w:p></w:tc>'
    }
    '<w:tr>' + ($cells -join '') + '</w:tr>'
}

function New-WordMarkdownParts {
    param([object]$Parts)

    $coverLines = New-Object System.Collections.Generic.List[string]
    for ($index = 0; $index -lt 8; $index++) { [void]$coverLines.Add('') }
    if ($parts.Config.procurementTitle) { [void]$coverLines.Add(([string]$parts.Config.procurementTitle -replace "`r?`n", "  `n")); [void]$coverLines.Add('') }
    if ($parts.Config.documentTypeName) {
        $documentTypeName = ([string]$parts.Config.documentTypeName) -replace '^[\uFF1C<]+', '' -replace '[\uFF1E>]+$', ''
        $fullWidthOpenBracket = [char]0xFF1C
        $fullWidthCloseBracket = [char]0xFF1E
        [void]$coverLines.Add([string]::Concat($fullWidthOpenBracket, $documentTypeName, $fullWidthCloseBracket)); [void]$coverLines.Add('')
    }
    [void]$coverLines.Add($parts.Title)
    if ($parts.DocumentSubTitle) { [void]$coverLines.Add(''); [void]$coverLines.Add($parts.DocumentSubTitle); [void]$coverLines.Add('') }
    for ($index = 0; $index -lt 6; $index++) { [void]$coverLines.Add('') }
    [void]$coverLines.Add([string]$parts.RevisionVersion)
    [void]$coverLines.Add('')
    if ($parts.Config.date) { [void]$coverLines.Add([string]$parts.Config.date); [void]$coverLines.Add('') }
    if ($parts.Config.organization) { [void]$coverLines.Add([string]$parts.Config.organization) }
    [void]$coverLines.Add('')
    $revisionLines = New-Object System.Collections.Generic.List[string]
    $revisionTitle = -join ([char[]]@(0x6539, 0x7248, 0x5C65, 0x6B74))
    [void]$revisionLines.Add($revisionTitle)
    [void]$revisionLines.Add('')
    $labels = @(
        -join ([char[]]@(0x7248, 0x6570))
        -join ([char[]]@(0x5236, 0x6539, 0x8A02, 0x65E5, 0x4ED8))
        -join ([char[]]@(0x5909, 0x66F4, 0x7B87, 0x6240, 0x30FB, 0x5909, 0x66F4, 0x5185, 0x5BB9))
        -join ([char[]]@(0x5909, 0x66F4, 0x7406, 0x7531))
        -join ([char[]]@(0x5909, 0x66F4, 0x8005))
        -join ([char[]]@(0x627F, 0x8A8D, 0x8005))
    )
    [void]$revisionLines.Add('```{=openxml}')
    [void]$revisionLines.Add('<w:tbl><w:tblPr/><w:tblGrid/>')
    [void]$revisionLines.Add((ConvertTo-WordRevisionRow $labels))
    foreach ($row in $parts.RevisionRows) {
        [void]$revisionLines.Add((ConvertTo-WordRevisionRow $row))
    }
    if ($parts.RevisionRows.Count -eq 0) {
        [void]$revisionLines.Add((ConvertTo-WordRevisionRow @('', '', '', '', '', '')))
    }
    [void]$revisionLines.Add('</w:tbl>')
    [void]$revisionLines.Add('```')
    [void]$revisionLines.Add('')
    $designLines = New-Object System.Collections.Generic.List[string]
    foreach ($line in $parts.DesignLines) { [void]$designLines.Add($line) }

    return [pscustomobject]@{
        Title = $parts.Title
        DocumentSubTitle = $parts.DocumentSubTitle
        RevisionTitle = $revisionTitle
        RevisionVersion = $parts.RevisionVersion
        CoverLines = $coverLines
        RevisionLines = $revisionLines
        DesignLines = $designLines
    }
}

function Add-WordRunFontSize {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$RunProperties, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$Size)
    foreach ($tag in @('sz', 'szCs')) {
        $node = $RunProperties.SelectSingleNode("./w:$tag", $NamespaceManager)
        if (-not $node) {
            $node = $Document.CreateElement("w:$tag", $WordNamespace)
            $RunProperties.AppendChild($node) | Out-Null
        }
        $node.SetAttribute('val', $WordNamespace, $Size) | Out-Null
    }
}

function Set-ParagraphAlignment {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Paragraph, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$Alignment)
    $properties = $Paragraph.SelectSingleNode('./w:pPr', $NamespaceManager)
    if (-not $properties) {
        $properties = $Document.CreateElement('w:pPr', $WordNamespace)
        $Paragraph.PrependChild($properties) | Out-Null
    }
    $alignmentNode = $properties.SelectSingleNode('./w:jc', $NamespaceManager)
    if (-not $alignmentNode) {
        $alignmentNode = $Document.CreateElement('w:jc', $WordNamespace)
        $properties.AppendChild($alignmentNode) | Out-Null
    }
    $alignmentNode.SetAttribute('val', $WordNamespace, $Alignment) | Out-Null
}

function Set-ParagraphStyle {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Paragraph, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$StyleId)
    $properties = $Paragraph.SelectSingleNode('./w:pPr', $NamespaceManager)
    if (-not $properties) {
        $properties = $Document.CreateElement('w:pPr', $WordNamespace)
        $Paragraph.PrependChild($properties) | Out-Null
    }
    $style = $properties.SelectSingleNode('./w:pStyle', $NamespaceManager)
    if (-not $style) {
        $style = $Document.CreateElement('w:pStyle', $WordNamespace)
        $properties.PrependChild($style) | Out-Null
    }
    $style.SetAttribute('val', $WordNamespace, $StyleId) | Out-Null
}

function Set-ParagraphSpacingAfter {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Paragraph, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [double]$Points)
    $properties = $Paragraph.SelectSingleNode('./w:pPr', $NamespaceManager)
    if (-not $properties) {
        $properties = $Document.CreateElement('w:pPr', $WordNamespace)
        $Paragraph.PrependChild($properties) | Out-Null
    }
    $spacing = $properties.SelectSingleNode('./w:spacing', $NamespaceManager)
    if (-not $spacing) {
        $spacing = $Document.CreateElement('w:spacing', $WordNamespace)
        $properties.AppendChild($spacing) | Out-Null
    }
    $spacing.SetAttribute('after', $WordNamespace, [string][int][Math]::Round($Points * 20)) | Out-Null
}

function Set-PageSetup {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$WordNamespace, [double]$WidthMm, [double]$HeightMm)
    $widthTwips = [int][Math]::Round($WidthMm * 56.6929)
    $heightTwips = [int][Math]::Round($HeightMm * 56.6929)
    foreach ($sectionProperties in $Document.SelectNodes('//w:sectPr', $NamespaceManager)) {
        $pageSize = $sectionProperties.SelectSingleNode('./w:pgSz', $NamespaceManager)
        if (-not $pageSize) {
            $pageSize = $Document.CreateElement('w:pgSz', $WordNamespace)
            $anchor = $sectionProperties.SelectSingleNode('./w:pgNumType', $NamespaceManager)
            if (-not $anchor) { $anchor = $sectionProperties.SelectSingleNode('./w:cols', $NamespaceManager) }
            if (-not $anchor) { $anchor = $sectionProperties.SelectSingleNode('./w:docGrid', $NamespaceManager) }
            if ($anchor) { $sectionProperties.InsertBefore($pageSize, $anchor) | Out-Null } else { $sectionProperties.AppendChild($pageSize) | Out-Null }
        }
        $pageSize.SetAttribute('w', $WordNamespace, [string]$widthTwips) | Out-Null
        $pageSize.SetAttribute('h', $WordNamespace, [string]$heightTwips) | Out-Null
        $pageSize.SetAttribute('orient', $WordNamespace, 'landscape') | Out-Null

        $pageMargins = $sectionProperties.SelectSingleNode('./w:pgMar', $NamespaceManager)
        if (-not $pageMargins) {
            $pageMargins = $Document.CreateElement('w:pgMar', $WordNamespace)
            $sectionProperties.InsertAfter($pageMargins, $pageSize) | Out-Null
            foreach ($margin in @{ top = '1985'; right = '1701'; bottom = '1701'; left = '1701'; header = '851'; footer = '992'; gutter = '0' }.GetEnumerator()) {
                $pageMargins.SetAttribute($margin.Key, $WordNamespace, $margin.Value) | Out-Null
            }
        }
    }
}

function Set-ParagraphFontSize {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Paragraph, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$Size)
    foreach ($run in $Paragraph.SelectNodes('.//w:r', $NamespaceManager)) {
        $properties = $run.SelectSingleNode('./w:rPr', $NamespaceManager)
        if (-not $properties) {
            $properties = $Document.CreateElement('w:rPr', $WordNamespace)
            $run.PrependChild($properties) | Out-Null
        }
        Add-WordRunFontSize $Document $properties $WordNamespace $NamespaceManager $Size
    }
}

function New-EmptyParagraph {
    param([System.Xml.XmlDocument]$Document, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager)
    $paragraph = $Document.CreateElement('w:p', $WordNamespace)
    Set-ParagraphAlignment $Document $paragraph $WordNamespace $NamespaceManager 'center'
    return $paragraph
}

function Add-EmptyParagraphsBefore {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$ReferenceNode, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [int]$Count)
    for ($index = 0; $index -lt $Count; $index++) {
        $ReferenceNode.ParentNode.InsertBefore((New-EmptyParagraph $Document $WordNamespace $NamespaceManager), $ReferenceNode) | Out-Null
    }
}

function Add-BlankLinesBeforeHeadings {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode[]]$Paragraphs, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager)
    foreach ($paragraph in $Paragraphs) {
        $style = $paragraph.SelectSingleNode('./w:pPr/w:pStyle', $NamespaceManager)
        if (-not $style -or $style.GetAttribute('val', $WordNamespace) -notin @('1', '2', '3', '4', 'Heading1', 'Heading2', 'Heading3', 'Heading4')) { continue }
        $pageBreakBefore = $paragraph.SelectSingleNode('./w:pPr/w:pageBreakBefore', $NamespaceManager)
        if ($pageBreakBefore -and $pageBreakBefore.GetAttribute('val', $WordNamespace) -ne '0') { continue }

        $previous = $paragraph.PreviousSibling
        while ($previous -and $previous.LocalName -notin @('p', 'tbl')) { $previous = $previous.PreviousSibling }
        if ($previous -and $previous.LocalName -eq 'p') {
            if ($previous.SelectSingleNode('./w:pPr/w:sectPr', $NamespaceManager) -or $previous.SelectSingleNode('.//w:br[@w:type="page"]', $NamespaceManager)) { continue }
            if (-not $previous.SelectSingleNode('.//w:t | .//w:br | .//w:drawing | .//w:sectPr', $NamespaceManager)) { continue }
            $previousStyle = $previous.SelectSingleNode('./w:pPr/w:pStyle', $NamespaceManager)
            if ($previousStyle -and $previousStyle.GetAttribute('val', $WordNamespace) -in @('1', '2', '3', '4', 'Heading1', 'Heading2', 'Heading3', 'Heading4')) {
                Set-ParagraphSpacingAfter $Document $previous $WordNamespace $NamespaceManager 0
                $spacing = $paragraph.SelectSingleNode('./w:pPr/w:spacing', $NamespaceManager)
                if (-not $spacing) {
                    $spacing = $Document.CreateElement('w:spacing', $WordNamespace)
                    $paragraph.SelectSingleNode('./w:pPr', $NamespaceManager).AppendChild($spacing) | Out-Null
                }
                $spacing.SetAttribute('before', $WordNamespace, '0') | Out-Null
                $spacing.SetAttribute('beforeAutospacing', $WordNamespace, '0') | Out-Null
                continue
            }
        }

        $blank = New-EmptyParagraph $Document $WordNamespace $NamespaceManager
        Set-ParagraphSpacingAfter $Document $blank $WordNamespace $NamespaceManager 0
        $paragraph.ParentNode.InsertBefore($blank, $paragraph) | Out-Null
    }
}

function Add-EmptyParagraphsAfter {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$ReferenceNode, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [int]$Count)
    $reference = $ReferenceNode
    for ($index = 0; $index -lt $Count; $index++) {
        $empty = New-EmptyParagraph $Document $WordNamespace $NamespaceManager
        $reference.ParentNode.InsertAfter($empty, $reference) | Out-Null
        $reference = $empty
    }
}

function Set-PageBreakBefore {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Paragraph, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager)
    $properties = $Paragraph.SelectSingleNode('./w:pPr', $NamespaceManager)
    if (-not $properties) {
        $properties = $Document.CreateElement('w:pPr', $WordNamespace)
        $Paragraph.PrependChild($properties) | Out-Null
    }
    if (-not $properties.SelectSingleNode('./w:pageBreakBefore', $NamespaceManager)) {
        $properties.AppendChild($Document.CreateElement('w:pageBreakBefore', $WordNamespace)) | Out-Null
    }
}

function Set-ZipEntryText {
    param([System.IO.Compression.ZipArchive]$Archive, [string]$EntryName, [string]$Text)
    $entry = $Archive.GetEntry($EntryName)
    if ($entry) { $entry.Delete() }
    $entry = $Archive.CreateEntry($EntryName)
    $stream = $entry.Open()
    $writer = New-Object System.IO.StreamWriter($stream, [System.Text.UTF8Encoding]::new($false))
    $writer.Write($Text)
    $writer.Dispose()
    $stream.Dispose()
}

function Set-TableColumnWidths {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Table, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [double[]]$WidthsMm, [int]$AvailableWidthDxa)
    if (-not $WidthsMm -or $WidthsMm.Count -eq 0) { return }
    $total = ($WidthsMm | Measure-Object -Sum).Sum
    if ($total -le 0) { return }
    $widths = @($WidthsMm | ForEach-Object { [int][Math]::Round($AvailableWidthDxa * ($_ / $total)) })
    $difference = $AvailableWidthDxa - (($widths | Measure-Object -Sum).Sum)
    $widths[$widths.Count - 1] += $difference
    $grid = $Table.SelectSingleNode('./w:tblGrid', $NamespaceManager)
    if (-not $grid) {
        $grid = $Document.CreateElement('w:tblGrid', $WordNamespace)
        $Table.PrependChild($grid) | Out-Null
    }
    while ($grid.ChildNodes.Count -gt 0) { $grid.RemoveChild($grid.FirstChild) | Out-Null }
    foreach ($width in $widths) {
        $column = $Document.CreateElement('w:gridCol', $WordNamespace)
        $column.SetAttribute('w', $WordNamespace, [string]$width) | Out-Null
        $grid.AppendChild($column) | Out-Null
    }
    foreach ($row in $Table.SelectNodes('./w:tr', $NamespaceManager)) {
        $cells = @($row.SelectNodes('./w:tc', $NamespaceManager))
        $gridBefore = $row.SelectSingleNode('./w:trPr/w:gridBefore', $NamespaceManager)
        $column = if ($gridBefore) { [int]$gridBefore.GetAttribute('val', $WordNamespace) } else { 0 }
        foreach ($cell in $cells) {
            $properties = $cell.SelectSingleNode('./w:tcPr', $NamespaceManager)
            if (-not $properties) {
                $properties = $Document.CreateElement('w:tcPr', $WordNamespace)
                $cell.PrependChild($properties) | Out-Null
            }
            $spanNode = $properties.SelectSingleNode('./w:gridSpan', $NamespaceManager)
            $span = if ($spanNode) { [int]$spanNode.GetAttribute('val', $WordNamespace) } else { 1 }
            if ($span -lt 1 -or $column + $span -gt $widths.Count) { throw 'Table cell span exceeds the available columns.' }
            $cellWidthDxa = 0
            for ($offset = 0; $offset -lt $span; $offset++) { $cellWidthDxa += $widths[$column + $offset] }
            $cellWidth = $properties.SelectSingleNode('./w:tcW', $NamespaceManager)
            if (-not $cellWidth) {
                $cellWidth = $Document.CreateElement('w:tcW', $WordNamespace)
                $properties.PrependChild($cellWidth) | Out-Null
            }
            $cellWidth.SetAttribute('w', $WordNamespace, [string]$cellWidthDxa) | Out-Null
            $cellWidth.SetAttribute('type', $WordNamespace, 'dxa') | Out-Null
            foreach ($paragraph in $cell.SelectNodes('.//w:p', $NamespaceManager)) { Set-ParagraphAlignment $Document $paragraph $WordNamespace $NamespaceManager 'center' }
            $column += $span
        }
    }
}

function Set-FixedTableWidth {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Table, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [double[]]$Widths, [int]$WidthDxa)
    $properties = $Table.SelectSingleNode('./w:tblPr', $NamespaceManager)
    $tableWidth = $properties.SelectSingleNode('./w:tblW', $NamespaceManager)
    if (-not $tableWidth) {
        $tableWidth = $Document.CreateElement('w:tblW', $WordNamespace)
        $properties.PrependChild($tableWidth) | Out-Null
    }
    $tableWidth.SetAttribute('w', $WordNamespace, [string]$WidthDxa) | Out-Null
    $tableWidth.SetAttribute('type', $WordNamespace, 'dxa') | Out-Null
    $layout = $properties.SelectSingleNode('./w:tblLayout', $NamespaceManager)
    if (-not $layout) {
        $layout = $Document.CreateElement('w:tblLayout', $WordNamespace)
        $properties.AppendChild($layout) | Out-Null
    }
    $layout.SetAttribute('type', $WordNamespace, 'fixed') | Out-Null
    Set-TableColumnWidths $Document $Table $WordNamespace $NamespaceManager $Widths $WidthDxa
}

function Set-AdaptiveTableColumnWidths {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Table, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [int]$AvailableWidthDxa)
    $headerCell = $Table.SelectSingleNode('./w:tr[1]/w:tc[1]', $NamespaceManager)
    if (-not $headerCell) { return }
    $headerText = (($headerCell.SelectNodes('.//w:t', $NamespaceManager) | ForEach-Object { $_.InnerText }) -join '').Trim()
    $itemNumberHeader = -join ([char[]]@(0x9805, 0x756A))
    $hasNumberColumn = $headerText -in @('No', 'No.', $itemNumberHeader)

    $columnCount = @($Table.SelectNodes('./w:tblGrid/w:gridCol', $NamespaceManager)).Count
    if ($columnCount -eq 0) { throw 'Table has no column grid.' }
    $numberWidthDxa = [int][Math]::Round(12 * 1440 / 25.4)
    if ($hasNumberColumn -and $columnCount -eq 1) {
        Set-FixedTableWidth $Document $Table $WordNamespace $NamespaceManager @($numberWidthDxa) $numberWidthDxa
        return
    }

    $lineWidths = New-Object 'double[]' $columnCount
    foreach ($row in $Table.SelectNodes('./w:tr', $NamespaceManager)) {
        $gridBefore = $row.SelectSingleNode('./w:trPr/w:gridBefore', $NamespaceManager)
        $column = if ($gridBefore) { [int]$gridBefore.GetAttribute('val', $WordNamespace) } else { 0 }
        foreach ($cell in $row.SelectNodes('./w:tc', $NamespaceManager)) {
            $spanNode = $cell.SelectSingleNode('./w:tcPr/w:gridSpan', $NamespaceManager)
            $span = if ($spanNode) { [int]$spanNode.GetAttribute('val', $WordNamespace) } else { 1 }
            if ($span -lt 1 -or $column + $span -gt $columnCount) { throw 'Table cell span exceeds the available columns.' }
            if ($span -eq 1) {
                foreach ($paragraph in $cell.SelectNodes('./w:p', $NamespaceManager)) {
                    $lineWidth = 0.0
                    foreach ($node in $paragraph.SelectNodes('.//w:t | .//w:br | .//w:cr | .//w:tab', $NamespaceManager)) {
                        if ($node.LocalName -in @('br', 'cr')) {
                            $lineWidths[$column] = [Math]::Max($lineWidths[$column], $lineWidth)
                            $lineWidth = 0.0
                        } elseif ($node.LocalName -eq 'tab') {
                            $lineWidth += 2
                        } else {
                            foreach ($character in $node.InnerText.ToCharArray()) {
                                $code = [int]$character
                                $lineWidth += if ($code -lt 0x2E80 -or ($code -ge 0xFF61 -and $code -le 0xFF9F)) { 0.5 } else { 1.0 }
                            }
                        }
                    }
                    $lineWidths[$column] = [Math]::Max($lineWidths[$column], $lineWidth)
                }
            }
            $column += $span
        }
    }

    $firstFlexibleColumn = if ($hasNumberColumn) { 1 } else { 0 }
    $flexibleCount = $columnCount - $firstFlexibleColumn
    $flexibleWidthDxa = $AvailableWidthDxa - $(if ($hasNumberColumn) { $numberWidthDxa } else { 0 })
    if ($flexibleWidthDxa -lt $flexibleCount) { throw 'The available page width is too small for the table columns.' }
    $minimumWidthDxa = [Math]::Min($numberWidthDxa, [Math]::Floor($flexibleWidthDxa / $flexibleCount))
    $weights = New-Object 'double[]' $columnCount
    $totalWeight = 0.0
    for ($index = $firstFlexibleColumn; $index -lt $columnCount; $index++) {
        $weights[$index] = [Math]::Sqrt([Math]::Max(4, [Math]::Min(40, $lineWidths[$index])))
        $totalWeight += $weights[$index]
    }
    $extraWidthDxa = $flexibleWidthDxa - ($minimumWidthDxa * $flexibleCount)
    $widths = New-Object 'double[]' $columnCount
    if ($hasNumberColumn) { $widths[0] = $numberWidthDxa }
    for ($index = $firstFlexibleColumn; $index -lt $columnCount; $index++) {
        $widths[$index] = $minimumWidthDxa + ($extraWidthDxa * $weights[$index] / $totalWeight)
    }
    Set-FixedTableWidth $Document $Table $WordNamespace $NamespaceManager $widths $AvailableWidthDxa
}

function Set-TextColor {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$Paragraph, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$Color)
    foreach ($run in $Paragraph.SelectNodes('.//w:r', $NamespaceManager)) {
        $properties = $run.SelectSingleNode('./w:rPr', $NamespaceManager)
        if (-not $properties) {
            $properties = $Document.CreateElement('w:rPr', $WordNamespace)
            $run.PrependChild($properties) | Out-Null
        }
        $colorNode = $properties.SelectSingleNode('./w:color', $NamespaceManager)
        if (-not $colorNode) {
            $colorNode = $Document.CreateElement('w:color', $WordNamespace)
            $properties.AppendChild($colorNode) | Out-Null
        }
        $colorNode.SetAttribute('val', $WordNamespace, $Color) | Out-Null
    }
}

function Set-RunFontFamily {
    param([System.Xml.XmlDocument]$Document, [System.Xml.XmlNode]$RunProperties, [string]$WordNamespace, [System.Xml.XmlNamespaceManager]$NamespaceManager, [string]$FontName)
    $fonts = $RunProperties.SelectSingleNode('./w:rFonts', $NamespaceManager)
    if (-not $fonts) {
        $fonts = $Document.CreateElement('w:rFonts', $WordNamespace)
        $RunProperties.PrependChild($fonts) | Out-Null
    }
    foreach ($themeAttribute in @('asciiTheme', 'eastAsiaTheme', 'hAnsiTheme', 'cstheme')) {
        $fonts.RemoveAttribute($themeAttribute, $WordNamespace)
    }
    foreach ($fontAttribute in @('ascii', 'eastAsia', 'hAnsi', 'cs')) {
        $fonts.SetAttribute($fontAttribute, $WordNamespace, $FontName) | Out-Null
    }
}

function Update-WordDocumentFormatting {
    param([string]$DocxPath, [string]$RevisionTitle, [string]$RevisionVersion, [string]$TocTitle, [string]$DocumentTitle, [string]$DocumentSubTitle, [string]$ConfigProcurementTitle, [string]$ConfigDocumentTypeName, [string]$ConfigDate, [string]$ConfigOrganization, [object]$WordFormatting)
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::Open($DocxPath, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        $wordNamespace = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
        $relationshipNamespace = 'http://schemas.openxmlformats.org/package/2006/relationships'
        $documentEntry = $archive.GetEntry('word/document.xml')
        $reader = New-Object System.IO.StreamReader($documentEntry.Open())
        $document = New-Object System.Xml.XmlDocument
        $document.LoadXml($reader.ReadToEnd())
        $reader.Dispose()
        $namespace = New-Object System.Xml.XmlNamespaceManager($document.NameTable)
        $namespace.AddNamespace('w', $wordNamespace)
        $body = $document.SelectSingleNode('//w:body', $namespace)

        Set-PageSetup $document $namespace $wordNamespace 297 210

        $paragraphs = @($document.SelectNodes('//w:body/w:p', $namespace))
        $paragraphAfterPt = if ($WordFormatting.paragraphAfterPt) { [double]$WordFormatting.paragraphAfterPt } else { 6 }
        foreach ($paragraph in $document.SelectNodes('//w:body//w:p', $namespace)) {
            Set-ParagraphSpacingAfter $document $paragraph $wordNamespace $namespace $paragraphAfterPt
        }
        foreach ($paragraph in $document.SelectNodes('//w:body/w:p[w:pPr/w:numPr]', $namespace)) {
            Set-ParagraphSpacingAfter $document $paragraph $wordNamespace $namespace 0
            $spacing = $paragraph.SelectSingleNode('./w:pPr/w:spacing', $namespace)
            foreach ($attribute in @('before', 'beforeAutospacing', 'afterAutospacing')) {
                $spacing.SetAttribute($attribute, $wordNamespace, '0') | Out-Null
            }
            $content = @($paragraph.SelectNodes('.//w:r/*[not(self::w:rPr)]', $namespace))
            while ($content.Count -gt 0) {
                $last = $content[-1]
                if ($last.LocalName -ne 'br' -or $last.NamespaceURI -ne $wordNamespace -or
                    $last.GetAttribute('type', $wordNamespace) -notin @('', 'textWrapping')) { break }
                $last.ParentNode.RemoveChild($last) | Out-Null
                $content = @($paragraph.SelectNodes('.//w:r/*[not(self::w:rPr)]', $namespace))
            }
        }
        foreach ($paragraph in $document.SelectNodes('//w:body/w:p[w:pPr/w:pStyle[@w:val="3" or @w:val="Heading3"]]', $namespace)) {
            $properties = $paragraph.SelectSingleNode('./w:pPr', $namespace)
            $indent = $properties.SelectSingleNode('./w:ind', $namespace)
            if (-not $indent) {
                $indent = $document.CreateElement('w:ind', $wordNamespace)
                $properties.AppendChild($indent) | Out-Null
            }
            $indent.SetAttribute('left', $wordNamespace, '240') | Out-Null
        }
        $revisionHeadings = @(
            -join ([char[]]@(0x6539, 0x7248, 0x5C65, 0x6B74)),
            -join ([char[]]@(0x6539, 0x8A02, 0x5C65, 0x6B74))
        )
        $revisionParagraph = $paragraphs | Where-Object {
            $text = (($_.SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim()
            $text -eq $RevisionTitle -or $revisionHeadings -contains $text
        } | Select-Object -First 1
        if ($revisionParagraph) {
            Set-PageBreakBefore $document $revisionParagraph $wordNamespace $namespace
            Set-ParagraphStyle $document $revisionParagraph $wordNamespace $namespace 'Normal'
            Set-ParagraphSpacingAfter $document $revisionParagraph $wordNamespace $namespace 0
        }

        $tocParagraph = $document.SelectSingleNode('//w:sdt[w:sdtPr/w:docPartObj]/w:sdtContent/w:p[1]', $namespace)
        $tocContainer = $document.SelectSingleNode('//w:body/w:sdt[w:sdtPr/w:docPartObj]', $namespace)
        if (-not $tocParagraph) {
            $tocParagraph = $document.SelectSingleNode('//w:body/w:p[w:pPr/w:pStyle[@w:val="af0"]][1]', $namespace)
            $tocContainer = $tocParagraph
        }
        if ($tocParagraph -and $tocContainer) {
            $tocTitleNode = $tocParagraph.SelectSingleNode('.//w:t', $namespace)
            if ($tocTitleNode) { $tocTitleNode.InnerText = $TocTitle }
            Set-PageBreakBefore $document $tocParagraph $wordNamespace $namespace
            $tocFontSizePt = if ($WordFormatting.tocFontSizePt) { [double]$WordFormatting.tocFontSizePt } else { 10.5 }
            $tocTitleFontSizePt = if ($WordFormatting.tocTitleFontSizePt) { [double]$WordFormatting.tocTitleFontSizePt } else { 12 }
            Set-ParagraphFontSize $document $tocContainer $wordNamespace $namespace ([string][int][Math]::Round($tocFontSizePt * 2))
            Set-ParagraphFontSize $document $tocParagraph $wordNamespace $namespace ([string][int][Math]::Round($tocTitleFontSizePt * 2))
            Set-TextColor $document $tocParagraph $wordNamespace $namespace '000000'
        }

        $designParagraph = $null
        $tocIndex = if ($tocParagraph) { [array]::IndexOf($paragraphs, $tocParagraph) } else { -1 }
        $designSearchStart = if ($tocIndex -ge 0) { $tocIndex + 1 } else { 0 }
        for ($index = $designSearchStart; $index -lt $paragraphs.Count; $index++) {
            $paragraphText = (($paragraphs[$index].SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim()
            $paragraphStyle = $paragraphs[$index].SelectSingleNode('./w:pPr/w:pStyle', $namespace)
            if ($paragraphStyle -and $paragraphStyle.GetAttribute('val', $wordNamespace) -in @('1', '2', 'Heading1', 'Heading2') -and $paragraphText -match '^\d+\.') {
                if (-not $revisionParagraph -or $paragraphs[$index] -ne $revisionParagraph) {
                    $designParagraph = $paragraphs[$index]
                    break
                }
            }
        }

        $bodyFontSizePt = if ($WordFormatting.bodyFontSizePt) { [double]$WordFormatting.bodyFontSizePt } else { 10.5 }
        $tableFontSizePt = if ($WordFormatting.tableFontSizePt) { [double]$WordFormatting.tableFontSizePt } else { 10.5 }
        $coverEnd = if ($revisionParagraph) { [array]::IndexOf($paragraphs, $revisionParagraph) } else { $paragraphs.Count }
        for ($index = $coverEnd; $index -lt $paragraphs.Count; $index++) {
            Set-ParagraphFontSize $document $paragraphs[$index] $wordNamespace $namespace ([string][int][Math]::Round($bodyFontSizePt * 2))
        }
        $tablesForFontSizing = @($document.SelectNodes('//w:body//w:tbl', $namespace))
        for ($tableIndex = 0; $tableIndex -lt $tablesForFontSizing.Count; $tableIndex++) {
            $table = $tablesForFontSizing[$tableIndex]
            $size = if ($tableIndex -eq 0) { [double]$WordFormatting.revisionTableFontSizePt } else { $tableFontSizePt }
            Set-ParagraphFontSize $document $table $wordNamespace $namespace ([string][int][Math]::Round($size * 2))
        }
        $headingSizes = @{
            '1' = if ($WordFormatting.heading1FontSizePt) { [double]$WordFormatting.heading1FontSizePt } else { 16 }
            '2' = if ($WordFormatting.heading2FontSizePt) { [double]$WordFormatting.heading2FontSizePt } else { 14 }
            '3' = if ($WordFormatting.heading3FontSizePt) { [double]$WordFormatting.heading3FontSizePt } else { 12 }
        }
        foreach ($headingLevel in $headingSizes.Keys) {
            $headingSize = [string][int][Math]::Round($headingSizes[$headingLevel] * 2)
            foreach ($paragraph in $document.SelectNodes('//w:body/w:p', $namespace)) {
                $paragraphStyle = $paragraph.SelectSingleNode('./w:pPr/w:pStyle', $namespace)
                if ($paragraphStyle -and $paragraphStyle.GetAttribute('val', $wordNamespace) -in @($headingLevel, "Heading$headingLevel")) {
                    Set-ParagraphFontSize $document $paragraph $wordNamespace $namespace $headingSize
                }
            }
        }
        if ($revisionParagraph) {
            Set-ParagraphFontSize $document $revisionParagraph $wordNamespace $namespace ([string][int][Math]::Round($WordFormatting.revisionTitleFontSizePt * 2))
            Set-ParagraphAlignment $document $revisionParagraph $wordNamespace $namespace 'center'
        }

        $procurementTitlePlain = ($ConfigProcurementTitle -replace '\r?\n', '')
        for ($index = 0; $index -lt $coverEnd; $index++) {
            Set-ParagraphAlignment $document $paragraphs[$index] $wordNamespace $namespace 'center'
            $paragraphText = (($paragraphs[$index].SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim()
            $isProcurementParagraph = $paragraphText -eq $procurementTitlePlain
            foreach ($run in $paragraphs[$index].SelectNodes('.//w:r', $namespace)) {
                $text = (($run.SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim()
                if (-not $text) { continue }
                $size = if ($paragraphText -eq $RevisionVersion) { '28' } elseif ($isProcurementParagraph -or $paragraphText -eq $ConfigDocumentTypeName -or $paragraphText -eq $DocumentTitle) { '36' } elseif ($paragraphText -eq $DocumentSubTitle -or $paragraphText -eq $ConfigDate -or $paragraphText -eq $ConfigOrganization) { '28' } else { $null }
                if ($size) {
                    $properties = $run.SelectSingleNode('./w:rPr', $namespace)
                    if (-not $properties) {
                        $properties = $document.CreateElement('w:rPr', $wordNamespace)
                        $run.PrependChild($properties) | Out-Null
                    }
                    Add-WordRunFontSize $document $properties $wordNamespace $namespace $size
                }
            }
        }
        if ($coverEnd -gt 0) {
            $procurementParagraph = $paragraphs | Where-Object { ((($_.SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim() -eq $procurementTitlePlain) } | Select-Object -First 1
            $titleParagraph = $paragraphs | Where-Object { ((($_.SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim() -eq $DocumentTitle) } | Select-Object -First 1
            $subTitleParagraph = if ($DocumentSubTitle) { $paragraphs | Where-Object { ((($_.SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim() -eq $DocumentSubTitle) } | Select-Object -First 1 } else { $null }
            $coverTopBlankLines = 2
            $coverTitleBlankLines = 2
            if ($procurementParagraph) { Add-EmptyParagraphsBefore $document $procurementParagraph $wordNamespace $namespace $coverTopBlankLines; Add-EmptyParagraphsAfter $document $procurementParagraph $wordNamespace $namespace 1 }
            if ($titleParagraph) {
                if ($subTitleParagraph) { Add-EmptyParagraphsAfter $document $subTitleParagraph $wordNamespace $namespace $coverTitleBlankLines }
                else { Add-EmptyParagraphsAfter $document $titleParagraph $wordNamespace $namespace $coverTitleBlankLines }
            }
        }

        if ($tocContainer -and $designParagraph) {
            $body.InsertBefore($tocContainer, $designParagraph) | Out-Null
        }

        $sectionForWidth = $body.SelectSingleNode('./w:sectPr', $namespace)
        $pageSize = $sectionForWidth.SelectSingleNode('./w:pgSz', $namespace)
        $pageMargins = $sectionForWidth.SelectSingleNode('./w:pgMar', $namespace)
        $availableWidthDxa = if ($pageSize -and $pageMargins) { [int]$pageSize.GetAttribute('w', $wordNamespace) - [int]$pageMargins.GetAttribute('left', $wordNamespace) - [int]$pageMargins.GetAttribute('right', $wordNamespace) } else { 9000 }

        $tables = @($document.SelectNodes('//w:tbl', $namespace))
        for ($tableIndex = 0; $tableIndex -lt $tables.Count; $tableIndex++) {
            $table = $tables[$tableIndex]
            $properties = $table.SelectSingleNode('./w:tblPr', $namespace)
            if (-not $properties) {
                $properties = $document.CreateElement('w:tblPr', $wordNamespace)
                $table.PrependChild($properties) | Out-Null
            }
            $cellMargins = $properties.SelectSingleNode('./w:tblCellMar', $namespace)
            if (-not $cellMargins) {
                $cellMargins = $document.CreateElement('w:tblCellMar', $wordNamespace)
                $properties.AppendChild($cellMargins) | Out-Null
            }
            foreach ($edge in @('top', 'left', 'bottom', 'right')) {
                $margin = $cellMargins.SelectSingleNode("./w:$edge", $namespace)
                if (-not $margin) {
                    $margin = $document.CreateElement("w:$edge", $wordNamespace)
                    $cellMargins.AppendChild($margin) | Out-Null
                }
                $margin.SetAttribute('w', $wordNamespace, $(if ($edge -in @('top', 'bottom')) { '0' } else { '40' })) | Out-Null
                $margin.SetAttribute('type', $wordNamespace, 'dxa') | Out-Null
            }
            if ($tableIndex -eq 0) {
                $tableAlignment = $properties.SelectSingleNode('./w:jc', $namespace)
                if (-not $tableAlignment) {
                    $tableAlignment = $document.CreateElement('w:jc', $wordNamespace)
                    $tableWidth = $properties.SelectSingleNode('./w:tblW', $namespace)
                    if ($tableWidth) { $properties.InsertAfter($tableAlignment, $tableWidth) | Out-Null } else { $properties.PrependChild($tableAlignment) | Out-Null }
                }
                $tableAlignment.SetAttribute('val', $wordNamespace, 'center') | Out-Null
            }
            $borders = $properties.SelectSingleNode('./w:tblBorders', $namespace)
            if (-not $borders) {
                $borders = $document.CreateElement('w:tblBorders', $wordNamespace)
                $properties.AppendChild($borders) | Out-Null
            }
            foreach ($edge in @('top', 'left', 'bottom', 'right', 'insideH', 'insideV')) {
                $border = $borders.SelectSingleNode("./w:$edge", $namespace)
                if (-not $border) {
                    $border = $document.CreateElement("w:$edge", $wordNamespace)
                    $borders.AppendChild($border) | Out-Null
                }
                $border.SetAttribute('val', $wordNamespace, 'single') | Out-Null
                $border.SetAttribute('sz', $wordNamespace, '4') | Out-Null
                $border.SetAttribute('color', $wordNamespace, '000000') | Out-Null
            }
            $headerRow = $table.SelectSingleNode('./w:tr[1]', $namespace)
            if ($headerRow) {
                $rowProperties = $headerRow.SelectSingleNode('./w:trPr', $namespace)
                if (-not $rowProperties) {
                    $rowProperties = $document.CreateElement('w:trPr', $wordNamespace)
                    $headerRow.PrependChild($rowProperties) | Out-Null
                }
                if (-not $rowProperties.SelectSingleNode('./w:tblHeader', $namespace)) {
                    $rowProperties.AppendChild($document.CreateElement('w:tblHeader', $wordNamespace)) | Out-Null
                }
                foreach ($cell in $headerRow.SelectNodes('./w:tc', $namespace)) {
                    $cellProperties = $cell.SelectSingleNode('./w:tcPr', $namespace)
                    if (-not $cellProperties) {
                        $cellProperties = $document.CreateElement('w:tcPr', $wordNamespace)
                        $cell.PrependChild($cellProperties) | Out-Null
                    }
                    $shading = $cellProperties.SelectSingleNode('./w:shd', $namespace)
                    if (-not $shading) {
                        $shading = $document.CreateElement('w:shd', $wordNamespace)
                        $cellProperties.AppendChild($shading) | Out-Null
                    }
                    $shading.SetAttribute('val', $wordNamespace, 'clear') | Out-Null
                    $shading.SetAttribute('fill', $wordNamespace, 'D9F0F7') | Out-Null
                }
            }
            if ($tableIndex -gt 0) {
                $previous = $table.PreviousSibling
                while ($previous -and $previous.LocalName -ne 'p' -and $previous.LocalName -ne 'tbl') { $previous = $previous.PreviousSibling }
                if ($previous -and $previous.LocalName -eq 'p') {
                    $style = $previous.SelectSingleNode('./w:pPr/w:pStyle', $namespace)
                    if ($style -and $style.GetAttribute('val', $wordNamespace) -in @('1', '2', '3', '4', 'Heading1', 'Heading2', 'Heading3', 'Heading4')) {
                        $headingProperties = $previous.SelectSingleNode('./w:pPr', $namespace)
                        $keepNext = $headingProperties.SelectSingleNode('./w:keepNext', $namespace)
                        if (-not $keepNext) {
                            $keepNext = $document.CreateElement('w:keepNext', $wordNamespace)
                            $headingProperties.AppendChild($keepNext) | Out-Null
                        }
                        $keepNext.SetAttribute('val', $wordNamespace, '1') | Out-Null
                    }
                }
            }
            if ($tableIndex -eq 0) {
                $tableWidths = @($WordFormatting.revisionTableColumnWidthsMm)
                Set-FixedTableWidth $document $table $wordNamespace $namespace $tableWidths $availableWidthDxa
            } else {
                $firstHeader = (($headerRow.SelectSingleNode('./w:tc[1]', $namespace).SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim()
                $secondHeaderCell = $headerRow.SelectSingleNode('./w:tc[2]', $namespace)
                $secondHeader = if ($secondHeaderCell) { (($secondHeaderCell.SelectNodes('.//w:t', $namespace) | ForEach-Object { $_.InnerText }) -join '').Trim() } else { '' }
                $itemLabel = -join ([char[]]@(0x9805, 0x76EE))
                $contentLabel = -join ([char[]]@(0x5185, 0x5BB9))
                $basicInfoLabel = -join ([char[]]@(0x57FA, 0x672C, 0x60C5, 0x5831))
                $valueLabel = -join ([char[]]@(0x5024))
                if (@($headerRow.SelectNodes('./w:tc', $namespace)).Count -eq 2 -and
                    (($firstHeader -eq $itemLabel -and $secondHeader -eq $contentLabel) -or
                     ($firstHeader -eq $basicInfoLabel -and $secondHeader -eq $valueLabel))) {
                    Set-FixedTableWidth $document $table $wordNamespace $namespace @(35, 65) $availableWidthDxa
                } else {
                    Set-AdaptiveTableColumnWidths $document $table $wordNamespace $namespace $availableWidthDxa
                }
            }
            $rows = @($table.SelectNodes('./w:tr', $namespace))
            for ($rowIndex = 0; $rowIndex -lt $rows.Count; $rowIndex++) {
                $row = $rows[$rowIndex]
                if ($tableIndex -gt 0 -and $rowIndex -lt 2) {
                    $rowProperties = $row.SelectSingleNode('./w:trPr', $namespace)
                    if (-not $rowProperties) {
                        $rowProperties = $document.CreateElement('w:trPr', $wordNamespace)
                        $row.PrependChild($rowProperties) | Out-Null
                    }
                    if (-not $rowProperties.SelectSingleNode('./w:cantSplit', $namespace)) {
                        $rowProperties.AppendChild($document.CreateElement('w:cantSplit', $wordNamespace)) | Out-Null
                    }
                }
                foreach ($cell in $row.SelectNodes('./w:tc', $namespace)) {
                    $cellProperties = $cell.SelectSingleNode('./w:tcPr', $namespace)
                    $verticalAlignment = $cellProperties.SelectSingleNode('./w:vAlign', $namespace)
                    if (-not $verticalAlignment) {
                        $verticalAlignment = $document.CreateElement('w:vAlign', $wordNamespace)
                        $cellProperties.AppendChild($verticalAlignment) | Out-Null
                    }
                    $verticalAlignment.SetAttribute('val', $wordNamespace, $(if ($rowIndex -eq 0) { 'center' } else { 'top' })) | Out-Null
                    foreach ($paragraph in $cell.SelectNodes('./w:p', $namespace)) {
                        Set-ParagraphSpacingAfter $document $paragraph $wordNamespace $namespace 0
                        $paragraphProperties = $paragraph.SelectSingleNode('./w:pPr', $namespace)
                        $spacing = $paragraphProperties.SelectSingleNode('./w:spacing', $namespace)
                        $spacing.SetAttribute('before', $wordNamespace, '0') | Out-Null
                        $spacing.SetAttribute('beforeAutospacing', $wordNamespace, '0') | Out-Null
                        $spacing.SetAttribute('afterAutospacing', $wordNamespace, '0') | Out-Null
                        $indent = $paragraphProperties.SelectSingleNode('./w:ind', $namespace)
                        if (-not $indent) {
                            $indent = $document.CreateElement('w:ind', $wordNamespace)
                            $paragraphProperties.AppendChild($indent) | Out-Null
                        }
                        foreach ($attribute in @('left', 'right', 'firstLine')) { $indent.SetAttribute($attribute, $wordNamespace, '0') | Out-Null }
                        if ($tableIndex -gt 0 -and $rowIndex -eq 0 -and $rows.Count -gt 1 -and -not $paragraphProperties.SelectSingleNode('./w:keepNext', $namespace)) {
                            $paragraphProperties.AppendChild($document.CreateElement('w:keepNext', $wordNamespace)) | Out-Null
                        }
                    }
                }
            }
            if ($tableIndex -eq 0) {
                $rows = @($table.SelectNodes('./w:tr', $namespace))
                for ($rowIndex = 0; $rowIndex -lt $rows.Count; $rowIndex++) {
                    $cells = @($rows[$rowIndex].SelectNodes('./w:tc', $namespace))
                    for ($cellIndex = 0; $cellIndex -lt $cells.Count; $cellIndex++) {
                        $alignment = if ($rowIndex -gt 0 -and ($cellIndex -eq 2 -or $cellIndex -eq 3)) { 'left' } else { 'center' }
                        foreach ($paragraph in $cells[$cellIndex].SelectNodes('.//w:p', $namespace)) {
                            Set-ParagraphAlignment $document $paragraph $wordNamespace $namespace $alignment
                            Set-ParagraphSpacingAfter $document $paragraph $wordNamespace $namespace 0
                        }
                    }
                }
            } else {
                $rows = @($table.SelectNodes('./w:tr', $namespace))
                for ($rowIndex = 0; $rowIndex -lt $rows.Count; $rowIndex++) {
                    $cells = @($rows[$rowIndex].SelectNodes('./w:tc', $namespace))
                    for ($cellIndex = 0; $cellIndex -lt $cells.Count; $cellIndex++) {
                        foreach ($paragraph in $cells[$cellIndex].SelectNodes('.//w:p', $namespace)) { Set-ParagraphAlignment $document $paragraph $wordNamespace $namespace 'left' }
                    }
                }
            }
        }

        Add-BlankLinesBeforeHeadings $document $paragraphs $wordNamespace $namespace
        foreach ($paragraph in $document.SelectNodes('//w:body/w:p[w:pPr/w:pStyle]', $namespace)) { Set-TextColor $document $paragraph $wordNamespace $namespace '000000' }
        $fontName = -join ([char[]]@(0x6E38, 0x660E, 0x671D))
        foreach ($runProperties in $document.SelectNodes('//w:rPr', $namespace)) {
            Set-RunFontFamily $document $runProperties $wordNamespace $namespace $fontName
        }

        $relationshipsEntry = $archive.GetEntry('word/_rels/document.xml.rels')
        $relationshipsReader = New-Object System.IO.StreamReader($relationshipsEntry.Open())
        $relationships = New-Object System.Xml.XmlDocument
        $relationships.LoadXml($relationshipsReader.ReadToEnd())
        $relationshipsReader.Dispose()
        $relationshipManager = New-Object System.Xml.XmlNamespaceManager($relationships.NameTable)
        $relationshipManager.AddNamespace('r', $relationshipNamespace)
        $footerId = 'rIdDesignDocFooter'
        $old = $relationships.SelectSingleNode("//r:Relationship[@Id='$footerId']", $relationshipManager)
        if ($old) { $old.ParentNode.RemoveChild($old) | Out-Null }
        $relationship = $relationships.CreateElement('Relationship', $relationshipNamespace)
        $relationship.SetAttribute('Id', $footerId)
        $relationship.SetAttribute('Type', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer')
        $relationship.SetAttribute('Target', 'footer1.xml')
        $relationships.DocumentElement.AppendChild($relationship) | Out-Null

        $emptyFooterId = 'rIdFrontMatterFooter'
        $oldEmptyFooter = $relationships.SelectSingleNode("//r:Relationship[@Id='$emptyFooterId']", $relationshipManager)
        if ($oldEmptyFooter) { $oldEmptyFooter.ParentNode.RemoveChild($oldEmptyFooter) | Out-Null }
        $emptyFooterRelationship = $relationships.CreateElement('Relationship', $relationshipNamespace)
        $emptyFooterRelationship.SetAttribute('Id', $emptyFooterId)
        $emptyFooterRelationship.SetAttribute('Type', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer')
        $emptyFooterRelationship.SetAttribute('Target', 'footer2.xml')
        $relationships.DocumentElement.AppendChild($emptyFooterRelationship) | Out-Null

        $body = $document.SelectSingleNode('//w:body', $namespace)
        $section = $body.SelectSingleNode('./w:sectPr', $namespace)
        if (-not $section) {
            $section = $document.CreateElement('w:sectPr', $wordNamespace)
            $body.AppendChild($section) | Out-Null
        }
        if ($designParagraph) {
            $sectionBreakParagraph = $document.CreateElement('w:p', $wordNamespace)
            $sectionBreakProperties = $document.CreateElement('w:pPr', $wordNamespace)
            $sectionBreakParagraph.AppendChild($sectionBreakProperties) | Out-Null
            Set-ParagraphSpacingAfter $document $sectionBreakParagraph $wordNamespace $namespace $paragraphAfterPt
            $designSection = $section.CloneNode($true)
            $sectionType = $document.CreateElement('w:type', $wordNamespace)
            $sectionType.SetAttribute('val', $wordNamespace, 'nextPage') | Out-Null
            $designSection.PrependChild($sectionType) | Out-Null
            foreach ($reference in $designSection.SelectNodes('./w:footerReference', $namespace)) { $designSection.RemoveChild($reference) | Out-Null }
            foreach ($reference in $designSection.SelectNodes('./w:headerReference', $namespace)) { $designSection.RemoveChild($reference) | Out-Null }
            foreach ($pageNumber in $designSection.SelectNodes('./w:pgNumType', $namespace)) { $designSection.RemoveChild($pageNumber) | Out-Null }
            foreach ($footerType in @('default', 'first', 'even')) {
                $emptyFooterReference = $document.CreateElement('w:footerReference', $wordNamespace)
                $emptyFooterReference.SetAttribute('type', $wordNamespace, $footerType) | Out-Null
                $emptyFooterReference.SetAttribute('id', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships', $emptyFooterId) | Out-Null
                $designSection.PrependChild($emptyFooterReference) | Out-Null
            }
            $sectionBreakProperties.AppendChild($designSection) | Out-Null
            $body.InsertBefore($sectionBreakParagraph, $designParagraph) | Out-Null
        }

        foreach ($reference in $section.SelectNodes('./w:footerReference', $namespace)) { $section.RemoveChild($reference) | Out-Null }
        foreach ($pageNumberStart in $section.SelectNodes('./w:pgNumType', $namespace)) { $section.RemoveChild($pageNumberStart) | Out-Null }
        $footerReference = $document.CreateElement('w:footerReference', $wordNamespace)
        $footerReference.SetAttribute('type', $wordNamespace, 'default') | Out-Null
        $footerReference.SetAttribute('id', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships', $footerId) | Out-Null
        $section.PrependChild($footerReference) | Out-Null
        $pageNumberStart = $section.SelectSingleNode('./w:pgNumType', $namespace)
        if (-not $pageNumberStart) {
            $pageNumberStart = $document.CreateElement('w:pgNumType', $wordNamespace)
            $section.AppendChild($pageNumberStart) | Out-Null
        }
        $pageNumberStart.SetAttribute('start', $wordNamespace, '1') | Out-Null

        $footerXml = "<w:ftr xmlns:w='$wordNamespace'><w:p><w:pPr><w:jc w:val='center'/></w:pPr><w:r><w:fldChar w:fldCharType='begin'/></w:r><w:r><w:instrText xml:space='preserve'> PAGE </w:instrText></w:r><w:r><w:fldChar w:fldCharType='end'/></w:r></w:p></w:ftr>"
        $emptyFooterXml = "<w:ftr xmlns:w='$wordNamespace'><w:p><w:pPr><w:jc w:val='center'/></w:pPr></w:p></w:ftr>"
        Set-ZipEntryText $archive 'word/document.xml' $document.OuterXml
        Set-ZipEntryText $archive 'word/_rels/document.xml.rels' $relationships.OuterXml
        Set-ZipEntryText $archive 'word/footer1.xml' $footerXml
        Set-ZipEntryText $archive 'word/footer2.xml' $emptyFooterXml

        $contentTypesEntry = $archive.GetEntry('[Content_Types].xml')
        $contentTypesReader = New-Object System.IO.StreamReader($contentTypesEntry.Open())
        $contentTypes = New-Object System.Xml.XmlDocument
        $contentTypes.LoadXml($contentTypesReader.ReadToEnd())
        $contentTypesReader.Dispose()
        $contentTypesNamespace = 'http://schemas.openxmlformats.org/package/2006/content-types'
        $contentTypesManager = New-Object System.Xml.XmlNamespaceManager($contentTypes.NameTable)
        $contentTypesManager.AddNamespace('ct', $contentTypesNamespace)
        foreach ($footerPart in @('/word/footer1.xml', '/word/footer2.xml')) {
            if (-not $contentTypes.SelectSingleNode("//ct:Override[@PartName='$footerPart']", $contentTypesManager)) {
                $override = $contentTypes.CreateElement('Override', $contentTypesNamespace)
                $override.SetAttribute('PartName', $footerPart)
                $override.SetAttribute('ContentType', 'application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml')
                $contentTypes.DocumentElement.AppendChild($override) | Out-Null
            }
        }
        Set-ZipEntryText $archive '[Content_Types].xml' $contentTypes.OuterXml

        $stylesEntry = $archive.GetEntry('word/styles.xml')
        $stylesReader = New-Object System.IO.StreamReader($stylesEntry.Open())
        $stylesDocument = New-Object System.Xml.XmlDocument
        $stylesDocument.LoadXml($stylesReader.ReadToEnd())
        $stylesReader.Dispose()
        $stylesNamespace = New-Object System.Xml.XmlNamespaceManager($stylesDocument.NameTable)
        $stylesNamespace.AddNamespace('w', $wordNamespace)
        foreach ($runProperties in $stylesDocument.SelectNodes('//w:rPr', $stylesNamespace)) {
            Set-RunFontFamily $stylesDocument $runProperties $wordNamespace $stylesNamespace $fontName
        }
        $defaultRunProperties = $stylesDocument.SelectSingleNode('/w:styles/w:docDefaults/w:rPrDefault/w:rPr', $stylesNamespace)
        if ($defaultRunProperties) {
            Add-WordRunFontSize $stylesDocument $defaultRunProperties $wordNamespace $stylesNamespace '21'
        }
        Set-ZipEntryText $archive 'word/styles.xml' $stylesDocument.OuterXml
    }
    finally { $archive.Dispose() }
}

function Update-WordFields {
    param([string]$DocxPath, [double]$TocFontSizePt)
    $word = $null
    $document = $null
    try {
        $word = New-Object -ComObject Word.Application
        $word.Visible = $false
        $document = $word.Documents.Open((Resolve-Path $DocxPath).Path, $false, $false)
        if ($document.TablesOfContents.Count -ne 1) {
            throw 'Expected one table of contents.'
        }
        $document.Fields.Update() | Out-Null
        $toc = $document.TablesOfContents.Item(1)
        $toc.Update()
        $toc.Range.Font.Size = $TocFontSizePt
        $format = $toc.Range.ParagraphFormat
        $format.SpaceBeforeAuto = 0
        $format.SpaceAfterAuto = 0
        $format.SpaceBefore = 0
        $format.SpaceAfter = 0
        $format.LineSpacingRule = 0
        $document.Repaginate()
        $toc.UpdatePageNumbers()
        $document.Save()
    }
    catch {
        throw "Word could not finalize the table of contents in '$DocxPath': $($_.Exception.Message)"
    }
    finally {
        if ($document) { $document.Close(0); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($document) }
        if ($word) { $word.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($word) }
    }
}

function Get-WordFormatting {
    return [pscustomobject]@{
        paragraphAfterPt = 6
        tocFontSizePt = 10.5
        tocTitleFontSizePt = 12
        heading1FontSizePt = 16
        heading2FontSizePt = 14
        heading3FontSizePt = 12
        bodyFontSizePt = 10.5
        tableFontSizePt = 10.5
        revisionTitleFontSizePt = 12
        revisionTableFontSizePt = 10.5
        revisionTableColumnWidthsMm = @(14, 24, 38, 38, 24, 24)
    }
}

function New-WordDocument {
    param([string]$InputPath, [string]$OutputPath, [object]$MarkdownParts)
    if (-not (Get-Command pandoc -ErrorAction SilentlyContinue)) { throw 'Pandoc is required for Word conversion.' }
    $parts = New-WordMarkdownParts $MarkdownParts
    $config = $MarkdownParts.Config
    $wordFormatting = Get-WordFormatting
    $tempPath = Join-Path ([System.IO.Path]::GetTempPath()) ('office-markdown-' + (New-Guid).Guid + '.md')
    $resourcePath = Split-Path -Parent $InputPath
    $filterPath = Join-Path $PSScriptRoot "mermaid.lua"

    $puppetterConfigPath = Join-Path $PSScriptRoot "puppetter-config.json"
    $env:MERMAID_PUPPETTER_CONFIG = $puppetterConfigPath

    try {
        $merged = New-Object System.Collections.Generic.List[string]
        foreach ($partLines in @($parts.CoverLines, $parts.RevisionLines, $parts.DesignLines)) {
            foreach ($line in $partLines) { [void]$merged.Add($line) }
            [void]$merged.Add('')
        }
        [System.IO.File]::WriteAllLines($tempPath, $merged, [System.Text.UTF8Encoding]::new($false))
        New-Item -ItemType Directory -Path (Split-Path $OutputPath) -Force | Out-Null
        & pandoc $tempPath --resource-path=$resourcePath --lua-filter=$filterPath -f markdown -t docx -o $OutputPath --standalone --toc --toc-depth=3 2>&1
        if ($LASTEXITCODE -ne 0) { throw "Pandoc returned exit code $LASTEXITCODE." }
        $revisionTitle = $parts.RevisionTitle
        $tocTitle = if ($config.tocTitle) { [string]$config.tocTitle } else { -join ([char[]]@(0x76EE, 0x6B21)) }
        $documentTypeName = if ($config.documentTypeName) { ([string]$config.documentTypeName -replace '^[\uFF1C<]+', '' -replace '[\uFF1E>]+$', '') } else { '' }
        if ($documentTypeName) {
            $fullWidthOpenBracket = [char]0xFF1C
            $fullWidthCloseBracket = [char]0xFF1E
            $documentTypeName = [string]::Concat($fullWidthOpenBracket, $documentTypeName, $fullWidthCloseBracket)
        }
        Update-WordDocumentFormatting -DocxPath $OutputPath -RevisionTitle $revisionTitle -RevisionVersion $parts.RevisionVersion -TocTitle $tocTitle -DocumentTitle $parts.Title -DocumentSubTitle $parts.DocumentSubTitle -ConfigProcurementTitle ([string]$config.procurementTitle) -ConfigDocumentTypeName $documentTypeName -ConfigDate ([string]$config.date) -ConfigOrganization ([string]$config.organization) -WordFormatting $wordFormatting
        Update-WordFields -DocxPath $OutputPath -TocFontSizePt $wordFormatting.tocFontSizePt
    }
    finally {
        Remove-Item $tempPath -Force -ErrorAction SilentlyContinue
    }
}

if (-not (Test-Path -LiteralPath $SourceDir -PathType Container)) { throw "Source directory was not found: $SourceDir" }
$sourceRoot = (Resolve-Path -LiteralPath $SourceDir).Path.TrimEnd('\') + '\'
$OutputDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir)
$outputPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$documents = @(foreach ($path in $DocumentPath) {
    $fullPath = if ([System.IO.Path]::IsPathRooted($path)) { $path } else { Join-Path $sourceRoot $path }
    $file = Get-Item -LiteralPath $fullPath
    if ($file.PSIsContainer -or $file.Extension -ine '.md') {
        throw "Expected a Markdown file: $fullPath"
    }
    if (-not $file.FullName.StartsWith($sourceRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Markdown document is not under the source directory: $($file.FullName)"
    }
    $relative = $file.FullName.Substring($sourceRoot.Length) -split '\\'
    if (-not (($relative[0] -like '07_*' -and $relative.Count -eq 3) -or
              ($relative[0] -like '26_*' -and $relative.Count -eq 2))) {
        throw "Unsupported Word document source: $($file.FullName)"
    }
    $parts = Get-MarkdownParts $file.FullName
    $wordFileName = Resolve-WordFileName $parts.Config $file.BaseName $file.Name
    $wordPath = Join-Path (Join-Path $OutputDir $relative[0]) $wordFileName
    if (-not $outputPaths.Add($wordPath)) { throw "Multiple documents resolve to the same output: $wordPath" }
    if (Test-Path -LiteralPath $wordPath -PathType Container) { throw "A directory occupies the output path: $wordPath" }
    if ($NoClobber -and (Test-Path -LiteralPath $wordPath)) {
        throw "Output already exists. Use -Force to replace it: $wordPath"
    }
    [pscustomobject]@{ InputPath = $file.FullName; OutputPath = $wordPath; Parts = $parts }
})
foreach ($document in $documents) {
    $temporaryDocx = Join-Path (Split-Path -Parent $document.OutputPath) ((New-Guid).Guid + '.docx')
    try {
        New-WordDocument $document.InputPath $temporaryDocx $document.Parts
        if ($NoClobber) {
            [System.IO.File]::Move($temporaryDocx, $document.OutputPath)
        } else {
            Move-Item -LiteralPath $temporaryDocx -Destination $document.OutputPath -Force
        }
        Write-Host "Word: $($document.OutputPath)"
    } finally {
        if (Test-Path -LiteralPath $temporaryDocx) { Remove-Item -LiteralPath $temporaryDocx -Force }
    }
}
Write-Host "Conversion completed: $($documents.Count) file(s)"
