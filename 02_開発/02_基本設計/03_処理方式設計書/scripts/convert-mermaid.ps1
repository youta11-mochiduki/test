param(
    [Parameter(Mandatory=$true)]
    [string]$MarkdownFile,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputMarkdown,
    
    [Parameter(Mandatory=$false)]
    [string]$ImageOutputDir
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptDir\utils.ps1"

if (!(Test-Path $MarkdownFile)) {
    Write-Error-Custom "Markdown file not found: $MarkdownFile"
    exit 1
}

if (!(Get-Command mmdc -ErrorAction SilentlyContinue)) {
    Write-Error-Custom "mermaid-cli (mmdc) is required to render Mermaid diagrams for Word output"
    exit 1
}

# ブラウザパスの検出
$browserPath = $null
$browserCandidates = @(
    (Join-Path ${env:ProgramFiles} 'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path ${env:LocalAppData} 'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles} 'Microsoft\Edge\Application\msedge.exe')
)

foreach ($candidate in $browserCandidates) {
    if (Test-Path $candidate) {
        $browserPath = $candidate
        break
    }
}

if (!$browserPath) {
    Write-Error-Custom "No Chrome or Edge browser found - Mermaid conversion cannot continue"
    Write-Info "Install Chrome or Edge to enable Mermaid diagram conversion"
    exit 1
}

# デフォルト値の設定
if (!$OutputMarkdown) {
    $OutputMarkdown = $MarkdownFile
}

if (!$ImageOutputDir) {
    $markdownDir = Split-Path -Parent (Resolve-Path $MarkdownFile).Path
    $ImageOutputDir = Join-Path $markdownDir "_mermaid-images"
}

Ensure-Directory $ImageOutputDir
$ImageOutputDir = (Resolve-Path -LiteralPath $ImageOutputDir).ProviderPath
$outputMarkdownPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputMarkdown)
$outputMarkdownUri = [Uri]::new($outputMarkdownPath)

Write-Info "Converting Mermaid diagrams in Markdown..."
Write-Host "  Input:  $MarkdownFile"
Write-Host "  Output: $OutputMarkdown"
Write-Host "  Images: $ImageOutputDir"
Write-Host "  Browser: $browserPath"

$puppeteerConfig = Join-Path ([System.IO.Path]::GetTempPath()) ('mermaid-puppeteer-' + [guid]::NewGuid().ToString('N') + '.json')
try {
    $config = @{
        executablePath = $browserPath
        headless = $true
        args = @('--no-sandbox', '--disable-setuid-sandbox')
    } | ConvertTo-Json -Compress
    [System.IO.File]::WriteAllText($puppeteerConfig, $config, [System.Text.UTF8Encoding]::new($false))

    $content = Get-Content -Path $MarkdownFile -Raw -Encoding UTF8
    $lines = $content -split "`n"
    $outputLines = New-Object System.Collections.Generic.List[string]
    $inMermaid = $false
    $mermaidLines = New-Object System.Collections.Generic.List[string]
    $diagramNumber = 0
    $figureNumber = 0
    $chapter = 0
    $inOtherFence = $false
    $successCount = 0
    $lastHeadingTitle = $null
    $pendingFigureCaption = $null
    
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]

        if (!$inMermaid -and ($inOtherFence -or ($line -match '^\s*```' -and $line -notmatch '^\s*```mermaid\s*$'))) {
            if ($line -match '^\s*```') { $inOtherFence = !$inOtherFence }
            $outputLines.Add($line)
            continue
        }
        if (!$inMermaid) {
            $chapterNumber = Get-MarkdownChapterNumber $line
            if ($chapterNumber) {
                $chapter = $chapterNumber
                $figureNumber = 0
            }
            $directive = Get-MarkdownCaptionDirective $line
            if ($directive -and $directive.Type -eq 'figure') {
                $pendingFigureCaption = $directive.Caption -replace '^図\s*\d+(?:_\d+)?\s+', ''
                continue
            }
        }

        if (!$inMermaid -and $line -match '^\s*#{1,6}\s+(.+?)\s*$') {
            $lastHeadingTitle = Get-MarkdownHeadingTitle $line
        }
        
        # Mermaid ブロック開始
        if (!$inMermaid -and $line -match '^\s*```mermaid\s*$') {
            $inMermaid = $true
            $mermaidLines.Clear()
            continue
        }
        
        # Mermaid ブロック終了
        if ($inMermaid -and $line -match '^\s*```\s*$') {
            if (!$chapter) { throw 'Mermaid diagram is outside a numbered chapter' }
            $diagramNumber++
            $diagramName = 'diagram-{0:D3}' -f $diagramNumber
            $mermaidFile = Join-Path $ImageOutputDir ($diagramName + '.mmd')
            $imageFile = Join-Path $ImageOutputDir ($diagramName + '.png')
            
            # Mermaid ファイルを保存
            [System.IO.File]::WriteAllLines($mermaidFile, $mermaidLines, [System.Text.UTF8Encoding]::new($false))
            
            # PNG に変換
            Write-Info "Converting Mermaid diagram $diagramNumber..."
            
            try {
                & mmdc -p $puppeteerConfig -i $mermaidFile -o $imageFile -w 1600 -H 900 2>&1 | Out-Null
                
                if ($LASTEXITCODE -eq 0 -and (Test-Path $imageFile)) {
                    $imageUri = [Uri]::new($imageFile)
                    $relPath = [Uri]::UnescapeDataString($outputMarkdownUri.MakeRelativeUri($imageUri).ToString())
                    $figureTitle = if ($pendingFigureCaption) { $pendingFigureCaption }
                        elseif ($lastHeadingTitle -and ($mermaidLines -match '^\s*sequenceDiagram\s*$')) { "${lastHeadingTitle}のシーケンス図" }
                        elseif ($lastHeadingTitle) { $lastHeadingTitle }
                        else { Write-Warning-Custom "No title specified for Mermaid diagram $diagramNumber"; 'Mermaid' }
                    $figureNumber++
                    $outputLines.Add("![$figureTitle]($relPath)")
                    $outputLines.Add("図${chapter}_$figureNumber $figureTitle")
                    Write-Success "Converted diagram $diagramNumber"
                    $successCount++
                    $pendingFigureCaption = $null
                } else {
                    Write-Warning-Custom "Failed to convert diagram $diagramNumber, keeping as code block"
                    $outputLines.Add('```mermaid')
                    $outputLines.AddRange($mermaidLines)
                    $outputLines.Add('```')
                }
            }
            catch {
                Write-Warning-Custom "Error converting diagram $diagramNumber"
                Write-Info $_.Exception.Message
                $outputLines.Add('```mermaid')
                $outputLines.AddRange($mermaidLines)
                $outputLines.Add('```')
            }
            
            if ($outputLines.Count -eq 0 -or $outputLines[$outputLines.Count - 1] -ne '') {
                $outputLines.Add('')
            }
            $inMermaid = $false
            continue
        }
        
        if ($inMermaid) {
            $mermaidLines.Add($line)
        } else {
            if ($line -match '^\s*!\[(?<title>[^\]]*)\]\((?<path>[^)]+)\)\s*$') {
                if (!$chapter) { throw "Image is outside a numbered chapter: $line" }
                $figureTitle = if ($pendingFigureCaption) { $pendingFigureCaption } elseif ($Matches['title']) { $Matches['title'] } else { $lastHeadingTitle }
                if (!$figureTitle) { Write-Warning-Custom "No title specified for image $($Matches['path'])" }
                $figureNumber++
                $outputLines.Add("![$($Matches['title'])]($($Matches['path']))")
                $outputLines.Add("図${chapter}_$figureNumber $figureTitle".TrimEnd())
                $pendingFigureCaption = $null
                continue
            }
            $outputLines.Add($line)
        }
    }
    
    # 連続する空行を1行へそろえて出力する
    $normalizedLines = New-Object System.Collections.Generic.List[string]
    foreach ($outputLine in $outputLines) {
        if ($outputLine.Trim() -eq '' -and $normalizedLines.Count -gt 0 -and $normalizedLines[$normalizedLines.Count - 1].Trim() -eq '') {
            continue
        }
        $normalizedLines.Add($outputLine)
    }

    $spacedLines = New-Object System.Collections.Generic.List[string]
    for ($lineIndex = 0; $lineIndex -lt $normalizedLines.Count; $lineIndex++) {
        $normalizedLine = $normalizedLines[$lineIndex]
        $spacedLines.Add($normalizedLine)
        $needsFollowingBlank = $normalizedLine -match '^\s*#{1,6}\s+' -or
            $normalizedLine -match '^\s*!\[' -or
            $normalizedLine -match '^\s*図\d+_\d+(?:\s|$)'
        $hasFollowingContent = $lineIndex + 1 -lt $normalizedLines.Count -and $normalizedLines[$lineIndex + 1].Trim() -ne ''
        if ($needsFollowingBlank -and $hasFollowingContent) {
            $spacedLines.Add('')
        }
    }

    # 出力 Markdown を保存
    [System.IO.File]::WriteAllLines($OutputMarkdown, $spacedLines, [System.Text.UTF8Encoding]::new($false))
    
    Write-Success "Mermaid conversion completed"
    Write-Info "Converted $successCount of $diagramNumber diagrams"
    if ($successCount -ne $diagramNumber) {
        Write-Error-Custom "Mermaid conversion incomplete: $successCount of $diagramNumber diagrams rendered"
        exit 1
    }
    exit 0
}
catch {
    Write-Error-Custom "Error during Mermaid conversion"
    Write-Info $_.Exception.Message
    exit 1
}
finally {
    if (Test-Path -LiteralPath $puppeteerConfig -PathType Leaf) {
        Remove-Item -LiteralPath $puppeteerConfig -ErrorAction Stop
    }
}
