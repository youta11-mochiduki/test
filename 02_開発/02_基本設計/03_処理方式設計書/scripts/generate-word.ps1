param(
    [Parameter(Mandatory=$true)]
    [string]$MarkdownFile,
    
    [Parameter(Mandatory=$true)]
    [string]$OutputPath,

    [string]$MetadataFile = $null
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\utils.ps1"

$documentFont = 'Yu Mincho'

function Set-WordZipEntryText {
    param(
        [System.IO.Compression.ZipArchive]$Archive,
        [string]$EntryName,
        [string]$Text
    )

    $entry = $Archive.GetEntry($EntryName)
    if ($entry) {
        $entry.Delete()
    }
    $entry = $Archive.CreateEntry($EntryName)
    $stream = $entry.Open()
    $writer = New-Object System.IO.StreamWriter($stream, [System.Text.UTF8Encoding]::new($false))
    $writer.Write($Text)
    $writer.Dispose()
    $stream.Dispose()
}

function Add-WordXmlNode {
    param(
        [System.Xml.XmlDocument]$Document,
        [System.Xml.XmlNode]$Parent,
        [string]$Name,
        [string]$Namespace,
        [hashtable]$Attributes = @{}
    )

    $node = $Document.CreateElement($Name, $Namespace)
    foreach ($key in $Attributes.Keys) {
        $node.SetAttribute($key, $Namespace, [string]$Attributes[$key]) | Out-Null
    }
    $Parent.AppendChild($node) | Out-Null
    return $node
}

function Remove-WordBlankLinesAtPageTop {
    param($Document, [double]$BlankLinePt)

    $targets = @(
        foreach ($image in $Document.InlineShapes) {
            $image.Range.Paragraphs.Item(1).Range.Duplicate
        }
        foreach ($table in $Document.Tables) {
            $caption = $Document.Range($table.Range.Start - 1, $table.Range.Start - 1).Paragraphs.Item(1).Range
            if ($caption.Text -match '^表\d+_\d+\s+') { $caption.Duplicate }
        }
        foreach ($paragraph in $Document.Paragraphs) {
            if ($paragraph.OutlineLevel -in (2..9)) { $paragraph.Range.Duplicate }
        }
    ) | Sort-Object Start

    $Document.Repaginate()
    foreach ($target in $targets) {
        $start = $target.Start
        $blank = $Document.Range($start - 1, $start - 1).Paragraphs.Item(1).Range
        if ($blank.Text -ne "`r" -or $blank.ParagraphFormat.LineSpacingRule -ne 4 -or
            $blank.ParagraphFormat.LineSpacing -ne $BlankLinePt -or $blank.Start -eq 0) { continue }
        $blankStart = $Document.Range($blank.Start, $blank.Start)
        $precedingEnd = $Document.Range($blank.Start - 1, $blank.Start - 1)
        if ($blankStart.Information(3) -eq $precedingEnd.Information(3)) { continue }

        # Preserve the page break so removing the spacer cannot pull the target back onto the previous page.
        $target.ParagraphFormat.PageBreakBefore = -1
        $blank.Delete() | Out-Null
        $Document.Repaginate()
    }
}

function Set-WordNumberColumnWidths {
    param($Document)

    $numberWidth = [Math]::Round(10 * 1440 / 25.4) / 20
    # Resolve percentage-based table widths before fixing their columns.
    $Document.Repaginate()
    foreach ($table in $Document.Tables) {
        if ($table.Cell(1, 1).Range.Text.TrimEnd("`r", [char]7).Trim() -cne 'No') { continue }

        $columns = $table.Columns
        $widths = @(for ($i = 1; $i -le $columns.Count; $i++) { [double]$columns.Item($i).Width })
        if ($columns.Count -eq 1) {
            $table.AllowAutoFit = $false
            $columns.Item(1).SetWidth($numberWidth, 0)
            continue
        }
        $otherWidth = ($widths[1..($widths.Count - 1)] | Measure-Object -Sum).Sum
        $scale = ($otherWidth + $widths[0] - $numberWidth) / $otherWidth
        $table.AllowAutoFit = $false
        $columns.Item(1).SetWidth($numberWidth, 0)
        for ($i = 2; $i -le $columns.Count; $i++) {
            $columns.Item($i).SetWidth($widths[$i - 1] * $scale, 0)
        }
    }
}

function Update-WordPagination {
    param([string]$DocxPath)

    $word = $null
    $document = $null
    try {
        $word = New-Object -ComObject Word.Application
        $word.Visible = $false
        $document = $word.Documents.Open((Resolve-Path $DocxPath).Path, $false, $false)
        $metadata = Get-Content -LiteralPath $MetadataFile -Raw -Encoding UTF8 | ConvertFrom-Json
        Set-WordNumberColumnWidths $document
        $tocFontSize = [double]$metadata.wordFormatting.tocFontSizePt
        $captionAllowance = 4 * [Math]::Max([double]$metadata.wordFormatting.bodyFontSizePt, [double]$metadata.wordFormatting.captionFontSizePt)
        foreach ($image in $document.InlineShapes) {
            $page = $image.Range.Sections.Item(1).PageSetup
            $maxHeight = $page.PageHeight - $page.TopMargin - $page.BottomMargin - $captionAllowance
            if ($image.Height -gt $maxHeight) {
                $image.LockAspectRatio = -1
                $image.Height = $maxHeight
            }
        }
        foreach ($level in 0..3) {
            $tocStyle = $document.Styles.Item(-267 - $level)
            Set-WordComFontFamily $tocStyle.Font $documentFont
            $format = $tocStyle.ParagraphFormat
            $format.SpaceBeforeAuto = 0
            $format.SpaceAfterAuto = 0
            $format.SpaceBefore = 0
            $format.SpaceAfter = 0
            $format.LineSpacingRule = 0
            $format.KeepWithNext = 0
            $format.KeepTogether = -1
            $tocStyle.ParagraphFormat = $format
        }
        foreach ($tableOfContents in @($document.TablesOfContents)) {
            $tableOfContents.Update()
            $font = $tableOfContents.Range.Font
            Set-WordComFontFamily $font $documentFont
            $font.Size = $tocFontSize
            $format = $tableOfContents.Range.ParagraphFormat
            $format.SpaceBeforeAuto = 0
            $format.SpaceAfterAuto = 0
            $format.SpaceBefore = 0
            $format.SpaceAfter = 0
            $format.LineSpacingRule = 0
        }
        Remove-WordBlankLinesAtPageTop -Document $document -BlankLinePt ([double]$metadata.wordFormatting.bodyFontSizePt)
        foreach ($tableOfContents in @($document.TablesOfContents)) {
            $tableOfContents.UpdatePageNumbers()
        }
        $document.Save()
    }
    finally {
        if ($document) {
            $document.Close(0)
            [void][Runtime.InteropServices.Marshal]::ReleaseComObject($document)
        }
        if ($word) {
            $word.Quit()
            [void][Runtime.InteropServices.Marshal]::ReleaseComObject($word)
        }
    }
}

function Set-WordComFontFamily {
    param($Font, [string]$Family)

    $Font.NameAscii = $Family
    $Font.NameFarEast = $Family
    $Font.NameOther = $Family
    $Font.NameBi = $Family
}

function Set-WordXmlFontFamily {
    param($RunProperties, [string]$Family, $Namespace)

    $wordNamespace = $Namespace.LookupNamespace('w')
    $fonts = $RunProperties.SelectSingleNode('./w:rFonts', $Namespace)
    if (!$fonts) {
        $fonts = $RunProperties.OwnerDocument.CreateElement('w:rFonts', $wordNamespace)
        $RunProperties.InsertAfter($fonts, $RunProperties.SelectSingleNode('./w:rStyle', $Namespace)) | Out-Null
    }
    foreach ($attribute in @($fonts.Attributes)) {
        if ($attribute.LocalName -like '*Theme') { $fonts.Attributes.Remove($attribute) | Out-Null }
    }
    foreach ($script in @('ascii', 'hAnsi', 'eastAsia', 'cs')) {
        $fonts.SetAttribute($script, $wordNamespace, $Family) | Out-Null
    }
}

function Set-WordLayoutProperty {
    param($Parent, [string]$Container, [string]$Name, [hashtable]$Attributes, $Namespace)

    $wordNamespace = $Namespace.LookupNamespace('w')
    $properties = $Parent.SelectSingleNode("./w:$Container", $Namespace)
    if (!$properties) {
        $properties = $Parent.OwnerDocument.CreateElement("w:$Container", $wordNamespace)
        $Parent.PrependChild($properties) | Out-Null
    }
    $node = $properties.SelectSingleNode("./w:$Name", $Namespace)
    if (!$node) {
        $node = $Parent.OwnerDocument.CreateElement("w:$Name", $wordNamespace)
        if ($Name -in @('keepNext', 'keepLines')) {
            $anchor = $properties.SelectSingleNode('./w:pStyle', $Namespace)
            if ($Name -eq 'keepLines') {
                $keepNext = $properties.SelectSingleNode('./w:keepNext', $Namespace)
                if ($keepNext) { $anchor = $keepNext }
            }
            $properties.InsertAfter($node, $anchor) | Out-Null
        } else {
            $properties.AppendChild($node) | Out-Null
        }
    }
    foreach ($key in $Attributes.Keys) {
        $node.SetAttribute($key, $wordNamespace, [string]$Attributes[$key]) | Out-Null
    }
}

function Update-WordDocumentFormatting {
    param([string]$DocxPath)

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::Open($DocxPath, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        $wordNamespace = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
        $relationshipNamespace = 'http://schemas.openxmlformats.org/package/2006/relationships'
        $metadata = Get-Content -LiteralPath $MetadataFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $formatting = $metadata.wordFormatting
        $bodySize = [int]([double]$formatting.bodyFontSizePt * 2)
        $tableSize = [int]([double]$formatting.tableFontSizePt * 2)
        $captionSize = [int]([double]$formatting.captionFontSizePt * 2)
        $tocSize = [int]([double]$formatting.tocFontSizePt * 2)
        $blankLine = $bodySize * 10
        $headingSizes = @{
            'Heading1' = [int]([double]$formatting.heading1FontSizePt * 2)
            'Heading2' = [int]([double]$formatting.heading2FontSizePt * 2)
            'Heading3' = [int]([double]$formatting.heading3FontSizePt * 2)
        }
        $documentEntry = $archive.GetEntry('word/document.xml')
        $reader = New-Object IO.StreamReader($documentEntry.Open())
        $documentXml = New-Object System.Xml.XmlDocument
        $documentXml.LoadXml($reader.ReadToEnd())
        $reader.Dispose()

        $namespace = New-Object System.Xml.XmlNamespaceManager($documentXml.NameTable)
        $namespace.AddNamespace('w', $wordNamespace)

        $stylesReader = [IO.StreamReader]::new($archive.GetEntry('word/styles.xml').Open())
        try {
            $stylesXml = [xml]$stylesReader.ReadToEnd()
        } finally {
            $stylesReader.Dispose()
        }
        $defaultRun = $stylesXml.SelectSingleNode('/w:styles/w:docDefaults/w:rPrDefault/w:rPr', $namespace)
        $coverFonts = $defaultRun.SelectSingleNode('./w:rFonts', $namespace).CloneNode($true)
        $defaultLanguage = $defaultRun.SelectSingleNode('./w:lang', $namespace)
        $coverLanguage = $defaultLanguage.CloneNode($true)
        $defaultLanguage.SetAttribute('eastAsia', $wordNamespace, 'ja-JP') | Out-Null
        foreach ($properties in $stylesXml.SelectNodes('//w:rPr', $namespace)) {
            Set-WordXmlFontFamily $properties $documentFont $namespace
        }
        Set-WordZipEntryText -Archive $archive -EntryName 'word/styles.xml' -Text $stylesXml.OuterXml

        $figures = [System.Collections.Generic.HashSet[System.Xml.XmlNode]]::new()
        $figureCaptions = [System.Collections.Generic.HashSet[System.Xml.XmlNode]]::new()
        $tableCaptions = [System.Collections.Generic.HashSet[System.Xml.XmlNode]]::new()
        $onCover = $true
        $allParagraphs = $documentXml.SelectNodes('//w:p', $namespace)
        foreach ($paragraph in $allParagraphs) {
            $style = $paragraph.SelectSingleNode('./w:pPr/w:pStyle', $namespace)
            $styleName = if ($style) { $style.GetAttribute('val', $wordNamespace) } else { '' }
            $fieldInstructions = ($paragraph.SelectNodes('.//w:instrText', $namespace) | ForEach-Object { $_.InnerText }) -join ' '
            $isToc = $fieldInstructions -match 'TOC|PAGEREF' -or $styleName -match 'TOC'
            $isRevisionTitle = $paragraph.InnerText.Trim() -eq $metadata.revisionTitle
            $isTocTitle = $paragraph.InnerText.Trim() -eq $metadata.tocTitle
            $isHeading = $styleName -match '^Heading[1-9]$'
            $isFigure = $null -ne $paragraph.SelectSingleNode('.//w:drawing', $namespace)
            $isFigureCaption = !$isFigure -and $paragraph.InnerText -match '^図\d+_\d+(?:\s|$)' -and
                $null -ne $paragraph.SelectSingleNode('preceding-sibling::*[1][self::w:p][.//w:drawing]', $namespace)
            $isTableCaption = $paragraph.InnerText -match '^表\d+_\d+\s+' -and
                $null -ne $paragraph.SelectSingleNode('following-sibling::*[1][self::w:tbl]', $namespace)
            if ($isFigure) { [void]$figures.Add($paragraph) }
            if ($isFigureCaption) { [void]$figureCaptions.Add($paragraph) }
            if ($isTableCaption) { [void]$tableCaptions.Add($paragraph) }
            $isCaption = $isFigureCaption -or $isTableCaption
            $isCover = !$isHeading -and $null -ne $paragraph.SelectSingleNode('./w:pPr/w:keepNext', $namespace)
            $normalizedParagraphText = $paragraph.InnerText -replace '\s', ''
            $normalizedProcurementTitle = ([string]$metadata.procurementTitle) -replace '\s', ''
            $normalizedDocumentTitle = ([string]$metadata.documentTitle) -replace '\s', ''
            $isProcurementTitle = $isCover -and $normalizedParagraphText -eq $normalizedProcurementTitle
            $isDocumentTitle = $isCover -and $normalizedParagraphText -eq $normalizedDocumentTitle
            $headingDepth = if ($isHeading -and $paragraph.InnerText -match '^(\d+(?:\.\d+)*)\.?\s+') {
                ($Matches[1] -split '\.').Count
            } else { 0 }
            $size = if ($isProcurementTitle -or $isDocumentTitle) { 36 } elseif ($isCover) { 28 } elseif ($isRevisionTitle) { 24 } elseif ($isTocTitle) { 24 } elseif ($headingSizes.ContainsKey("Heading$headingDepth")) { $headingSizes["Heading$headingDepth"] } elseif ($isCaption) { $captionSize } elseif ($isToc) { $tocSize } else { $bodySize }

            if ($isHeading -or $isFigure -or $isCaption) {
                Set-WordLayoutProperty $paragraph pPr spacing @{ before = 0; after = 0 } $namespace
                Set-WordLayoutProperty $paragraph pPr keepLines @{ val = 1 } $namespace
            }
            if ($isFigure -or $isCaption) {
                Set-WordLayoutProperty $paragraph pPr jc @{ val = 'center' } $namespace
            }
            if ($isHeading -or $isFigure -or $isTableCaption -or $isRevisionTitle) {
                Set-WordLayoutProperty $paragraph pPr keepNext @{ val = 1 } $namespace
            }

            if ($isRevisionTitle) {
                Set-WordLayoutProperty $paragraph pPr spacing @{ after = 0; afterAutospacing = 0 } $namespace
            }

            $isCoverVersionOrDate = $onCover -and $paragraph.InnerText.Trim() -cin @($metadata.version, $metadata.date)
            if ($onCover) {
                # Restore the original theme fonts for cover text and paragraph marks, including blank lines.
                $coverRunProperties = @($paragraph.SelectNodes('.//w:r/w:rPr', $namespace))
                $paragraphProperties = $paragraph.SelectSingleNode('./w:pPr', $namespace)
                if (!$paragraphProperties) {
                    $paragraphProperties = $documentXml.CreateElement('w:pPr', $wordNamespace)
                    $paragraph.PrependChild($paragraphProperties) | Out-Null
                }
                $paragraphMarkProperties = $documentXml.CreateElement('w:rPr', $wordNamespace)
                $paragraphProperties.AppendChild($paragraphMarkProperties) | Out-Null
                foreach ($properties in ($coverRunProperties + @($paragraphMarkProperties))) {
                    $properties.PrependChild($documentXml.ImportNode($coverFonts, $true)) | Out-Null
                    $properties.AppendChild($documentXml.ImportNode($coverLanguage, $true)) | Out-Null
                }
            }
            foreach ($run in $paragraph.SelectNodes('.//w:r', $namespace)) {
                $runProperties = $run.SelectSingleNode('./w:rPr', $namespace)
                if (!$runProperties) {
                    $runProperties = $documentXml.CreateElement('w:rPr', $wordNamespace)
                    $run.PrependChild($runProperties) | Out-Null
                }
                if (!$onCover -or $isCoverVersionOrDate) {
                    Set-WordXmlFontFamily $runProperties $documentFont $namespace
                }
                $fontSize = $runProperties.SelectSingleNode('./w:sz', $namespace)
                if (!$fontSize) {
                    $fontSize = $documentXml.CreateElement('w:sz', $wordNamespace)
                    $runProperties.AppendChild($fontSize) | Out-Null
                }
                $fontSize.SetAttribute('val', $wordNamespace, [string]$size) | Out-Null
                $fontSizeCs = $runProperties.SelectSingleNode('./w:szCs', $namespace)
                if (!$fontSizeCs) {
                    $fontSizeCs = $documentXml.CreateElement('w:szCs', $wordNamespace)
                    $runProperties.AppendChild($fontSizeCs) | Out-Null
                }
                $fontSizeCs.SetAttribute('val', $wordNamespace, [string]$size) | Out-Null
                if ($isHeading) {
                    $color = $runProperties.SelectSingleNode('./w:color', $namespace)
                    if (!$color) {
                        $color = $documentXml.CreateElement('w:color', $wordNamespace)
                        $runProperties.AppendChild($color) | Out-Null
                    }
                    $color.SetAttribute('val', $wordNamespace, '000000') | Out-Null
                }
                if ($isCaption) {
                    foreach ($plainTag in @('b', 'bCs', 'i', 'iCs')) {
                        $plainNode = $runProperties.SelectSingleNode("./w:$plainTag", $namespace)
                        if (!$plainNode) {
                            $plainNode = $documentXml.CreateElement("w:$plainTag", $wordNamespace)
                            $runProperties.AppendChild($plainNode) | Out-Null
                        }
                        $plainNode.SetAttribute('val', $wordNamespace, '0') | Out-Null
                    }
                }
                if ($isRevisionTitle) {
                    $bold = $runProperties.SelectSingleNode('./w:b', $namespace)
                    if ($bold) { $runProperties.RemoveChild($bold) | Out-Null }
                    $boldCs = $runProperties.SelectSingleNode('./w:bCs', $namespace)
                    if ($boldCs) { $runProperties.RemoveChild($boldCs) | Out-Null }
                }
                if ($isTocTitle) {
                    $bold = $runProperties.SelectSingleNode('./w:b', $namespace)
                    if ($bold) { $runProperties.RemoveChild($bold) | Out-Null }
                    $boldCs = $runProperties.SelectSingleNode('./w:bCs', $namespace)
                    if ($boldCs) { $runProperties.RemoveChild($boldCs) | Out-Null }
                }
            }
            if ($onCover -and $paragraph.SelectSingleNode('.//w:br[@w:type="page"]', $namespace)) {
                $onCover = $false
            }
        }

        $tables = $documentXml.SelectNodes('//w:tbl', $namespace)
        foreach ($table in $tables) {
            Set-WordLayoutProperty $table tblPr jc @{ val = 'center' } $namespace
            $preceding = $table.SelectSingleNode('preceding-sibling::*[1][self::w:p]', $namespace)
            $hasCaption = $preceding -and $preceding.InnerText -match '^表\d+_\d+\s+'
            $hasRevisionTitle = $preceding -and $preceding.InnerText.Trim() -eq $metadata.revisionTitle
            if (!$hasCaption -and !$hasRevisionTitle -and (!$preceding -or $preceding.SelectSingleNode('./w:pPr/w:spacing/@w:after', $namespace).Value -ne [string]$blankLine)) {
                $spaceBefore = $documentXml.CreateElement('w:p', $wordNamespace)
                Set-WordLayoutProperty $spaceBefore pPr spacing @{ before = 0; after = 0; line = $blankLine; lineRule = 'exact' } $namespace
                $table.ParentNode.InsertBefore($spaceBefore, $table) | Out-Null
            }
            $following = $table.SelectSingleNode('following-sibling::*[self::w:p or self::w:tbl][1]', $namespace)
            $followingStyle = if ($following) { $following.SelectSingleNode('./w:pPr/w:pStyle/@w:val', $namespace) }
            if ($followingStyle.Value -notmatch '^Heading[1-9]$' -and !$tableCaptions.Contains($following) -and !$figures.Contains($following)) {
                $spaceAfter = $documentXml.CreateElement('w:p', $wordNamespace)
                Set-WordLayoutProperty $spaceAfter pPr spacing @{ before = 0; after = 0; line = $blankLine; lineRule = 'exact' } $namespace
                $table.ParentNode.InsertAfter($spaceAfter, $table) | Out-Null
            }
            $rows = $table.SelectNodes('./w:tr', $namespace)
            for ($rowIndex = 0; $rowIndex -lt $rows.Count; $rowIndex++) {
                $row = $rows[$rowIndex]
                $keepWithNextRow = $rowIndex -lt ($rows.Count - 1) -and ($hasCaption -or $rowIndex -eq 0)
                $vertical = if ($rowIndex -eq 0) { 'center' } else { 'top' }
                if ($hasCaption -or $rowIndex -lt 2) {
                    Set-WordLayoutProperty $row trPr cantSplit @{ val = 1 } $namespace
                }
                foreach ($cell in $row.SelectNodes('./w:tc', $namespace)) {
                    Set-WordLayoutProperty $cell tcPr vAlign @{ val = $vertical } $namespace
                    foreach ($cellParagraph in $cell.SelectNodes('./w:p', $namespace)) {
                        if ($hasRevisionTitle -and $rowIndex -eq 0) {
                            Set-WordLayoutProperty $cellParagraph pPr spacing @{ before = 0; after = 0; beforeAutospacing = 0; afterAutospacing = 0 } $namespace
                        }
                        Set-WordLayoutProperty $cellParagraph pPr jc @{ val = 'left' } $namespace
                        if ($keepWithNextRow) {
                            Set-WordLayoutProperty $cellParagraph pPr keepNext @{ val = 1 } $namespace
                        }
                    }
                }
            }
            $properties = $table.SelectSingleNode('./w:tblPr', $namespace)
            if (!$properties) {
                $properties = $documentXml.CreateElement('w:tblPr', $wordNamespace)
                $table.PrependChild($properties) | Out-Null
            }
            $borders = $properties.SelectSingleNode('./w:tblBorders', $namespace)
            if (!$borders) {
                $borders = $documentXml.CreateElement('w:tblBorders', $wordNamespace)
                $properties.AppendChild($borders) | Out-Null
            }
            foreach ($edge in @('top', 'left', 'bottom', 'right', 'insideH', 'insideV')) {
                $border = $borders.SelectSingleNode("./w:$edge", $namespace)
                if (!$border) {
                    $border = $documentXml.CreateElement("w:$edge", $wordNamespace)
                    $borders.AppendChild($border) | Out-Null
                }
                $border.SetAttribute('val', $wordNamespace, 'single') | Out-Null
                $border.SetAttribute('sz', $wordNamespace, '4') | Out-Null
                $border.SetAttribute('color', $wordNamespace, '000000') | Out-Null
            }

            $headerRow = $table.SelectSingleNode('./w:tr[1]', $namespace)
            foreach ($tableRun in $table.SelectNodes('.//w:r', $namespace)) {
                $tableProperties = $tableRun.SelectSingleNode('./w:rPr', $namespace)
                if (!$tableProperties) {
                    $tableProperties = $documentXml.CreateElement('w:rPr', $wordNamespace)
                    $tableRun.PrependChild($tableProperties) | Out-Null
                }
                foreach ($tag in @('sz', 'szCs')) {
                    $tableSizeNode = $tableProperties.SelectSingleNode("./w:$tag", $namespace)
                    if (!$tableSizeNode) {
                        $tableSizeNode = $documentXml.CreateElement("w:$tag", $wordNamespace)
                        $tableProperties.AppendChild($tableSizeNode) | Out-Null
                    }
                    $tableSizeNode.SetAttribute('val', $wordNamespace, [string]$tableSize) | Out-Null
                }
            }
            if ($headerRow) {
                $isRevisionTable = $headerRow.InnerText -match [regex]::Escape([string]$metadata.revisionVersionLabel)
                $cells = $headerRow.SelectNodes('./w:tc', $namespace)
                foreach ($cell in $cells) {
                    $cellProperties = $cell.SelectSingleNode('./w:tcPr', $namespace)
                    if (!$cellProperties) {
                        $cellProperties = $documentXml.CreateElement('w:tcPr', $wordNamespace)
                        $cell.PrependChild($cellProperties) | Out-Null
                    }
                    $shading = $cellProperties.SelectSingleNode('./w:shd', $namespace)
                    if (!$shading) {
                        $shading = $documentXml.CreateElement('w:shd', $wordNamespace)
                        $cellProperties.InsertBefore($shading, $cellProperties.SelectSingleNode('./w:vAlign', $namespace)) | Out-Null
                    }
                    $shading.SetAttribute('val', $wordNamespace, 'clear') | Out-Null
                    $shading.SetAttribute('fill', $wordNamespace, 'D9F0F7') | Out-Null
                    if ($isRevisionTable) {
                        foreach ($headerRun in $cell.SelectNodes('.//w:r', $namespace)) {
                            $headerProperties = $headerRun.SelectSingleNode('./w:rPr', $namespace)
                            if ($headerProperties) {
                                foreach ($boldTag in @('b', 'bCs')) {
                                    $boldNode = $headerProperties.SelectSingleNode("./w:$boldTag", $namespace)
                                    if ($boldNode) { $headerProperties.RemoveChild($boldNode) | Out-Null }
                                }
                            }
                        }
                    }
                }
            }
        }

        $relationshipsEntry = $archive.GetEntry('word/_rels/document.xml.rels')
        $relationshipsReader = New-Object IO.StreamReader($relationshipsEntry.Open())
        $relationshipsXml = New-Object System.Xml.XmlDocument
        $relationshipsXml.LoadXml($relationshipsReader.ReadToEnd())
        $relationshipsReader.Dispose()
        $relationshipManager = New-Object System.Xml.XmlNamespaceManager($relationshipsXml.NameTable)
        $relationshipManager.AddNamespace('r', $relationshipNamespace)

        $footerId = 'rIdDesignDocFooter'
        $emptyFooterId = 'rIdDesignDocEmptyFooter'
        foreach ($id in @($footerId, $emptyFooterId)) {
            $oldRelationship = $relationshipsXml.SelectSingleNode("//r:Relationship[@Id='$id']", $relationshipManager)
            if ($oldRelationship) { $oldRelationship.ParentNode.RemoveChild($oldRelationship) | Out-Null }
        }
        foreach ($item in @(
            @{ Id = $footerId; Target = 'footer1.xml' },
            @{ Id = $emptyFooterId; Target = 'footer2.xml' }
        )) {
            $relationship = $relationshipsXml.CreateElement('Relationship', $relationshipNamespace)
            $relationship.SetAttribute('Id', $item.Id)
            $relationship.SetAttribute('Type', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer')
            $relationship.SetAttribute('Target', $item.Target)
            $relationshipsXml.DocumentElement.AppendChild($relationship) | Out-Null
        }

        $body = $documentXml.SelectSingleNode('//w:body', $namespace)
        $finalSection = $body.SelectSingleNode('./w:sectPr', $namespace)
        if (!$finalSection) {
            $finalSection = $documentXml.CreateElement('w:sectPr', $wordNamespace)
            $body.AppendChild($finalSection) | Out-Null
        }
        foreach ($reference in $finalSection.SelectNodes('./w:footerReference', $namespace)) {
            $finalSection.RemoveChild($reference) | Out-Null
        }
        $finalFooterReference = $documentXml.CreateElement('w:footerReference', $wordNamespace)
        $finalFooterReference.SetAttribute('type', $wordNamespace, 'default')
        $finalFooterReference.SetAttribute('id', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships', $footerId)
        $finalSection.PrependChild($finalFooterReference) | Out-Null
        $bodyParagraphs = $body.SelectNodes('./w:p', $namespace)
        $previousParagraph = $null
        $bodyStartSection = $null
        $bodyStartSectionParagraph = $null
        foreach ($paragraph in $bodyParagraphs) {
            $paragraphInstructions = ($paragraph.SelectNodes('.//w:instrText', $namespace) | ForEach-Object { $_.InnerText }) -join ' '
            if (!$paragraphInstructions -and $paragraph.InnerText -match '^\s*1\.\s+') {
                $sectionParagraph = if ($previousParagraph) { $previousParagraph } else { $paragraph }
                $properties = $sectionParagraph.SelectSingleNode('./w:pPr', $namespace)
                if (!$properties) {
                    $properties = $documentXml.CreateElement('w:pPr', $wordNamespace)
                    $sectionParagraph.PrependChild($properties) | Out-Null
                }
                $firstSection = $properties.SelectSingleNode('./w:sectPr', $namespace)
                if (!$firstSection) {
                    $firstSection = $documentXml.CreateElement('w:sectPr', $wordNamespace)
                    $sectionType = $documentXml.CreateElement('w:type', $wordNamespace)
                    $sectionType.SetAttribute('val', $wordNamespace, 'nextPage') | Out-Null
                    $firstSection.AppendChild($sectionType) | Out-Null
                    $properties.AppendChild($firstSection) | Out-Null
                }
                $bodyStartSection = $firstSection
                $bodyStartSectionParagraph = $sectionParagraph
                break
            }
            $previousParagraph = $paragraph
        }

        $allSections = $body.SelectNodes('.//w:sectPr', $namespace)
        $bodyStartSectionIndex = -1
        for ($sectionIndex = 0; $sectionIndex -lt $allSections.Count; $sectionIndex++) {
            if ($allSections[$sectionIndex] -eq $bodyStartSection) {
                $bodyStartSectionIndex = $sectionIndex + 1
                break
            }
        }
        for ($sectionIndex = 0; $sectionIndex -lt $allSections.Count; $sectionIndex++) {
            $section = $allSections[$sectionIndex]
            foreach ($reference in $section.SelectNodes('./w:footerReference', $namespace)) {
                $section.RemoveChild($reference) | Out-Null
            }
            $firstBodySectionIndex = if ($bodyStartSectionIndex -ge 0) { $bodyStartSectionIndex } else { -1 }
            $isBodySection = $firstBodySectionIndex -ge 0 -and $sectionIndex -ge $firstBodySectionIndex
            $referenceId = if ($isBodySection) { $footerId } else { $emptyFooterId }
            $sectionFooter = $documentXml.CreateElement('w:footerReference', $wordNamespace)
            $sectionFooter.SetAttribute('type', $wordNamespace, 'default')
            $sectionFooter.SetAttribute('id', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships', $referenceId)
            $section.PrependChild($sectionFooter) | Out-Null
            $sectionPageNumber = $section.SelectSingleNode('./w:pgNumType', $namespace)
            if ($sectionPageNumber) {
                $section.RemoveChild($sectionPageNumber) | Out-Null
            }
            if ($sectionIndex -eq $firstBodySectionIndex) {
                $sectionPageNumber = $documentXml.CreateElement('w:pgNumType', $wordNamespace)
                $sectionPageNumber.SetAttribute('start', $wordNamespace, '1') | Out-Null
                $section.AppendChild($sectionPageNumber) | Out-Null
            }
        }

        $pageNumberSize = [int]([double]$formatting.pageNumberFontSizePt * 2)
        $footerXml = "<w:ftr xmlns:w='$wordNamespace'><w:p><w:pPr><w:jc w:val='center'/></w:pPr><w:r><w:rPr><w:sz w:val='$pageNumberSize'/><w:szCs w:val='$pageNumberSize'/></w:rPr><w:fldChar w:fldCharType='begin'/></w:r><w:r><w:rPr><w:sz w:val='$pageNumberSize'/><w:szCs w:val='$pageNumberSize'/></w:rPr><w:instrText xml:space='preserve'> PAGE </w:instrText></w:r><w:r><w:rPr><w:sz w:val='$pageNumberSize'/><w:szCs w:val='$pageNumberSize'/></w:rPr><w:fldChar w:fldCharType='end'/></w:r></w:p></w:ftr>"
        $emptyFooterXml = "<w:ftr xmlns:w='$wordNamespace'><w:p/></w:ftr>"
        $previousBlock = $null
        $previousIsHeading = $false
        foreach ($block in $body.SelectNodes('./w:p | ./w:tbl', $namespace)) {
            $style = $block.SelectSingleNode('./w:pPr/w:pStyle/@w:val', $namespace)
            $isHeading = $style.Value -match '^Heading[1-9]$'
            $isChapterHeading = $style.Value -eq 'Heading1'
            $afterFigure = $figureCaptions.Contains($previousBlock)
            if ($afterFigure -or $tableCaptions.Contains($block) -or $figures.Contains($block) -or
                ($isHeading -and !$isChapterHeading -and !$previousIsHeading)) {
                # Word collapses adjoining paragraph margins; use one shared, non-heading blank line.
                $blank = $documentXml.CreateElement('w:p', $wordNamespace)
                if ($isChapterHeading) {
                    Set-WordLayoutProperty $previousBlock pPr keepNext @{ val = 1 } $namespace
                } else {
                    Set-WordLayoutProperty $blank pPr keepNext @{ val = 1 } $namespace
                }
                Set-WordLayoutProperty $blank pPr spacing @{ before = 0; after = 0; line = $blankLine; lineRule = 'exact' } $namespace
                $insertBefore = $block
                while ($isHeading -and $insertBefore.PreviousSibling.LocalName -eq 'bookmarkStart') {
                    $insertBefore = $insertBefore.PreviousSibling
                }
                $body.InsertBefore($blank, $insertBefore) | Out-Null
                if ($previousBlock -and $previousBlock.LocalName -eq 'p' -and $previousBlock -ne $bodyStartSectionParagraph) {
                    Set-WordLayoutProperty $previousBlock pPr spacing @{ after = 0; afterAutospacing = 0 } $namespace
                }
                if ($block.LocalName -eq 'p') {
                    Set-WordLayoutProperty $block pPr spacing @{ before = 0; beforeAutospacing = 0 } $namespace
                }
            }
            $previousBlock = $block
            $previousIsHeading = $isHeading
        }

        Set-WordZipEntryText -Archive $archive -EntryName 'word/document.xml' -Text ($documentXml.OuterXml)
        Set-WordZipEntryText -Archive $archive -EntryName 'word/_rels/document.xml.rels' -Text ($relationshipsXml.OuterXml)
        Set-WordZipEntryText -Archive $archive -EntryName 'word/footer1.xml' -Text $footerXml
        Set-WordZipEntryText -Archive $archive -EntryName 'word/footer2.xml' -Text $emptyFooterXml

        $contentTypesEntry = $archive.GetEntry('[Content_Types].xml')
        $contentTypesReader = New-Object IO.StreamReader($contentTypesEntry.Open())
        $contentTypesXml = New-Object System.Xml.XmlDocument
        $contentTypesXml.LoadXml($contentTypesReader.ReadToEnd())
        $contentTypesReader.Dispose()
        $contentTypesNamespace = 'http://schemas.openxmlformats.org/package/2006/content-types'
        $contentTypesManager = New-Object System.Xml.XmlNamespaceManager($contentTypesXml.NameTable)
        $contentTypesManager.AddNamespace('ct', $contentTypesNamespace)
        foreach ($partName in @('/word/footer1.xml', '/word/footer2.xml')) {
            if (!$contentTypesXml.SelectSingleNode("//ct:Override[@PartName='$partName']", $contentTypesManager)) {
                $override = $contentTypesXml.CreateElement('Override', $contentTypesNamespace)
                $override.SetAttribute('PartName', $partName)
                $override.SetAttribute('ContentType', 'application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml')
                $contentTypesXml.DocumentElement.AppendChild($override) | Out-Null
            }
        }
        Set-WordZipEntryText -Archive $archive -EntryName '[Content_Types].xml' -Text ($contentTypesXml.OuterXml)

        $settingsEntry = $archive.GetEntry('word/settings.xml')
        $settingsReader = New-Object IO.StreamReader($settingsEntry.Open())
        $settingsXml = New-Object System.Xml.XmlDocument
        $settingsXml.LoadXml($settingsReader.ReadToEnd())
        $settingsReader.Dispose()
        $settingsNamespace = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
        $settingsManager = New-Object System.Xml.XmlNamespaceManager($settingsXml.NameTable)
        $settingsManager.AddNamespace('w', $settingsNamespace)
        $updateFields = $settingsXml.SelectSingleNode('//w:updateFields', $settingsManager)
        if ($updateFields) {
            $updateFields.SetAttribute('val', $settingsNamespace, 'false') | Out-Null
        }
        Set-WordZipEntryText -Archive $archive -EntryName 'word/settings.xml' -Text ($settingsXml.OuterXml)
    }
    finally {
        $archive.Dispose()
    }
}

if (!(Test-Path $MarkdownFile)) {
    Write-Error-Custom "Markdown file not found: $MarkdownFile"
    exit 1
}

if (!(Get-Command pandoc -ErrorAction SilentlyContinue)) {
    Write-Error-Custom "pandoc is not installed or not in PATH"
    exit 1
}

Write-Info "Generating Word document..."
Write-Host "  Input:  $MarkdownFile"
Write-Host "  Output: $OutputPath"

# Read the markdown file and convert relative image paths to absolute paths
$markdownDir = Split-Path -Parent (Resolve-Path $MarkdownFile).Path
$projectRoot = Split-Path -Parent $markdownDir
$rootDir = Split-Path -Parent $ScriptDir
if (!$MetadataFile) {
    $MetadataFile = Join-Path $rootDir 'source\処理方式設計書\document-metadata.json'
}
$tempMarkdown = $null
$outputMarkdown = $null
$tempDirectory = $null

try {
    $outputInput = Convert-MarkdownForOutput -MarkdownFile $MarkdownFile -MetadataFile $MetadataFile -Format word
    $outputMarkdown = $outputInput.MarkdownFile
    $content = Get-Content -Path $outputMarkdown -Raw -Encoding UTF8
    $content = Convert-MarkdownCaptionsForOutput -Content $content -Format word
    $lines = $content -split "`n"
    $processedLines = New-Object System.Collections.Generic.List[string]
    
    foreach ($line in $lines) {
        # Process image paths - convert relative to absolute
        if ($line -match "!\[([^\]]*)\]\(([^)]+)\)") {
            $altText = $Matches[1]
            $imagePath = $Matches[2]
            
            # Process local file paths (not URLs or already absolute paths)
            if ($imagePath -notmatch "^https?://" -and $imagePath -notmatch "^<" -and $imagePath -notmatch "^[A-Z]:") {
                # Resolve to full path using markdown directory as base
                $combinedPath = [System.IO.Path]::Combine($markdownDir, $imagePath)
                $fullPath = [System.IO.Path]::GetFullPath($combinedPath)
                
                if (Test-Path $fullPath) {
                    # Convert backslashes to forward slashes and use angle brackets for pandoc
                    $absolutePath = $fullPath -replace '\\', '/'
                    $processedLines.Add(("![${altText}](<${absolutePath}>)"))
                } else {
                    $processedLines.Add($line)
                }
            } else {
                $processedLines.Add($line)
            }
        } else {
            $processedLines.Add($line)
        }
    }
    
    # Write the processed markdown to temp file
    $tempMarkdown = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), ('word-' + [guid]::NewGuid().ToString('N') + '.md'))
    [System.IO.File]::WriteAllLines($tempMarkdown, $processedLines, [System.Text.UTF8Encoding]::new($false))
    
    # Generate Word document using pandoc
    pandoc "$tempMarkdown" `
        -f markdown-implicit_figures+gfm_auto_identifiers `
        --lua-filter (Join-Path $ScriptDir 'word-section-links.lua') `
        -t docx `
        -o "$OutputPath" `
        --top-level-division=chapter `
        2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Update-WordDocumentFormatting -DocxPath $OutputPath
        Update-WordPagination -DocxPath $OutputPath
        Write-Success "Word document generated successfully"
        Write-Host "  Output: $OutputPath" -ForegroundColor Green
        exit 0
    }
    else {
        Write-Error-Custom "Word document generation failed (exit code: $LASTEXITCODE)"
        exit 1
    }
}
catch {
    Write-Error-Custom "Error during Word document generation: $_"
    exit 1
}
finally {
    # Clean up temporary markdown file
    if ($tempMarkdown -and (Test-Path $tempMarkdown)) {
        Remove-Item -Path $tempMarkdown -Force -ErrorAction SilentlyContinue
    }
    if ($outputMarkdown -and (Test-Path $outputMarkdown)) {
        Remove-Item -Path $outputMarkdown -Force -ErrorAction SilentlyContinue
    }
}

