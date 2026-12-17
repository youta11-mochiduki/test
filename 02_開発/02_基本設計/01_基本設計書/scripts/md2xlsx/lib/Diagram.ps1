function New-DiagramRenderConfig {
    param([string]$Path, [string]$AdditionalCss)

    $options = @{
        htmlLabels = $false
        fontFamily = 'Meiryo, sans-serif'
        themeCSS = '.edgeLabel rect { fill: #ffffff !important; opacity: 1 !important; }' + $AdditionalCss
    }
    [IO.File]::WriteAllText($Path, ($options | ConvertTo-Json))
}

function Test-DiagramInput {
    param([string]$Markdown, [switch]$AllowDot)

    $language = if ($AllowDot) { '(?:mermaid|dot)' } else { 'mermaid' }
    $opening = '^ {0,3}```' + $language + '[ \t]*\r?$'
    $openings = [regex]::Matches($Markdown, '(?m)' + $opening)
    if ($openings.Count -eq 0) { return $false }
    if ($openings.Count -ne 1) { return $true }
    $emptyFence = $opening + '\n[ \t\r\n]*^ {0,3}```[ \t]*\r?$'
    return $Markdown -notmatch ('(?m)' + $emptyFence)
}

function Invoke-MermaidRender {
    param(
        [string]$Markdown, [string]$SourcePath, [string]$OutputPath,
        [string]$Mermaid, [string]$PuppeteerConfig, [string]$MermaidConfig,
        [string[]]$RenderOptions = @()
    )

    $blocks = [regex]::Matches($Markdown, '(?ms)^ {0,3}```mermaid[ \t]*\r?\n(.*?)^ {0,3}```[ \t]*\r?$')
    if ($blocks.Count -ne 1 -or [string]::IsNullOrWhiteSpace($blocks[0].Groups[1].Value)) {
        throw "Expected one non-empty Mermaid block in '$SourcePath'."
    }
    $inputPath = [IO.Path]::ChangeExtension($OutputPath, '.mmd')
    [IO.File]::WriteAllText($inputPath, $blocks[0].Groups[1].Value)
    & $Mermaid -p $PuppeteerConfig -c $MermaidConfig -i $inputPath -o $OutputPath @RenderOptions | Out-Host
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $OutputPath -PathType Leaf)) {
        throw "Mermaid failed to render '$SourcePath' (exit code: $LASTEXITCODE)."
    }
}

function ConvertTo-DiagramPng {
    param(
        [string]$Markdown, [string]$SourcePath, [string]$PngPath,
        [string]$Mermaid, [string]$PuppeteerConfig, [string]$MermaidConfig
    )

    Invoke-MermaidRender $Markdown $SourcePath $PngPath $Mermaid $PuppeteerConfig $MermaidConfig -RenderOptions @('-b', '#ffffff', '-s', '4')
    Add-Type -AssemblyName System.Drawing
    $image = [System.Drawing.Image]::FromFile($PngPath)
    try {
        return $image.Width / [double]$image.Height
    } finally {
        $image.Dispose()
    }
}

function ConvertTo-DiagramSvg {
    param(
        [string]$Markdown, [string]$SourcePath, [string]$SvgPath,
        [string]$Mermaid, [string]$PuppeteerConfig, [string]$MermaidConfig
    )

    Invoke-MermaidRender $Markdown $SourcePath $SvgPath $Mermaid $PuppeteerConfig $MermaidConfig
    return (Set-DiagramSvgDimensions $SvgPath $SourcePath)
}

function ConvertTo-TransitionDiagramSvg {
    param(
        [string]$Markdown, [string]$SourcePath, [string]$SvgPath,
        [string]$Mermaid, [string]$PuppeteerConfig, [string]$MermaidConfig
    )

    $blocks = [regex]::Matches($Markdown, '(?ms)^ {0,3}```dot[ \t]*\r?\n(.*?)^ {0,3}```[ \t]*\r?$')
    if ($blocks.Count -eq 0) {
        return (ConvertTo-DiagramSvg $Markdown $SourcePath $SvgPath $Mermaid $PuppeteerConfig $MermaidConfig)
    }
    if ($blocks.Count -ne 1 -or -not $blocks[0].Groups[1].Value.Trim() -or $Markdown -match '(?m)^ {0,3}```mermaid\b') {
        throw "Expected one non-empty DOT or Mermaid block in '$SourcePath'."
    }
    $dot = (Get-Command dot.exe -CommandType Application).Source
    $inputPath = [IO.Path]::ChangeExtension($SvgPath, '.dot')
    [IO.File]::WriteAllText($inputPath, $blocks[0].Groups[1].Value)
    & $dot '-Tsvg' $inputPath '-o' $SvgPath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $SvgPath -PathType Leaf)) {
        throw "Graphviz failed to render '$SourcePath' (exit code: $LASTEXITCODE)."
    }
    return (Set-DiagramSvgDimensions $SvgPath $SourcePath)
}

function Set-DiagramSvgDimensions {
    param([string]$SvgPath, [string]$SourcePath)

    $svg = [xml](Get-Content -LiteralPath $SvgPath -Raw -Encoding UTF8)
    $root = $svg.DocumentElement
    $viewBox = @($root.GetAttribute('viewBox').Trim() -split '[,\s]+')
    if ($root.LocalName -ne 'svg' -or $viewBox.Count -ne 4 -or $svg.SelectSingleNode('//*[local-name()="foreignObject"]')) {
        throw "Expected a native SVG with a viewBox for '$SourcePath'. Do not enable Mermaid HTML labels."
    }
    $width = [double]::Parse($viewBox[2], [Globalization.CultureInfo]::InvariantCulture)
    $height = [double]::Parse($viewBox[3], [Globalization.CultureInfo]::InvariantCulture)
    if ($width -le 0 -or $height -le 0) { throw "Invalid SVG dimensions for '$SourcePath'." }

    # Excel needs intrinsic dimensions rather than percentage widths.
    $root.SetAttribute('width', $viewBox[2])
    $root.SetAttribute('height', $viewBox[3])
    $root.RemoveAttribute('style')
    $svg.Save($SvgPath)
    return $width / $height
}

function Add-DiagramPicture {
    param($Worksheet, [string]$Path, [double]$Ratio, [string]$Anchor = 'A5', [switch]$FixedPosition)

    $frame = $Worksheet.Range($Anchor).MergeArea
    if ($frame.Rows.Count -lt 3 -or $frame.Columns.Count -lt 3) {
        throw "The diagram frame on '$($Worksheet.Name)' must allow a one-cell margin."
    }
    $first = $frame.Cells.Item(2, 2).Address()
    $last = $frame.Cells.Item(($frame.Rows.Count - 1), ($frame.Columns.Count - 1)).Address()
    $area = $Worksheet.Range("${first}:$last")
    $width = [Math]::Min([double]$area.Width, $area.Height * $Ratio)
    $height = $width / $Ratio
    $left = $area.Left + ($area.Width - $width) / 2
    $top = $area.Top + ($area.Height - $height) / 2
    $shape = $Worksheet.Shapes.AddPicture($Path, 0, -1, $left, $top, $width, $height)
    if ($FixedPosition) {
        # AddPicture can scale raster images on import. Reapply Excel's point coordinates after insertion.
        $shape.LockAspectRatio = 0
        $shape.Placement = 3 # xlFreeFloating
        $shape.Width = $width
        $shape.Height = $height
        $shape.Left = $left
        $shape.Top = $top
    }
    $shape.LockAspectRatio = -1
}

function Set-DiagramPrintScale {
    param($Worksheet, [double]$PageContentHeight = 0)

    $setup = $Worksheet.PageSetup
    $area = $Worksheet.Range($setup.PrintArea)
    if ($PageContentHeight -eq 0) { $PageContentHeight = $area.Height }
    # A4 landscape in points, with headroom for printer-dependent rounding.
    $maxHeight = 595 - $setup.TopMargin - $setup.BottomMargin - 8
    $maxWidth = 842 - $setup.LeftMargin - $setup.RightMargin - 8
    $scale = [int][Math]::Floor(100 * [Math]::Min($maxHeight / $PageContentHeight, $maxWidth / $area.Width))
    if ($scale -lt 10) { throw "Unable to fit the print layout on '$($Worksheet.Name)'." }
    if ($setup.Zoom) { $scale = [Math]::Min([int]$setup.Zoom, $scale) }
    $setup.Zoom = [Math]::Min(100, $scale)
}
