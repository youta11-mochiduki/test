<#
.SYNOPSIS
    java-docx 配下の .docx ファイルを Markdown (.md) 形式に変換します。

.DESCRIPTION
    pandoc を使用して SourceDir (既定: <reference>/java-docx) 配下の .docx ファイルを再帰的に検索し、
    OutputDir (既定: <reference>/_generated/java_md) に同じ相対ディレクトリ構成で Markdown ファイルを出力します。
    出力する .md のファイル名は、元の .docx のファイル名が
    「ソフトウェアフレームワーク機能設計書_<機能ID>_<機能名>」形式の場合、
    「<機能ID>_<機能名>_ソフトウェアフレームワーク機能設計書」の順に並び替えたものになります
    (機能ID・機能名を抽出できない場合は元のファイル名をそのまま使用します)。
    文書内に画像が含まれる場合は、pandoc によって一旦 "<ファイル名>.files\media" に抽出された後、
    "OutputDir\images\<機能ID>\" 直下にフラット化して移動され (元の .files フォルダおよび
    media サブフォルダは削除されます)、Markdown 内の画像参照パスもこの場所を指すように
    書き換えられます。また、pandoc が raw HTML の <img> タグ (style/alt 属性付き) として
    出力した画像参照は、GFM の画像記法 "![](path)" に変換されます (alt・style 等の属性は
    破棄されます)。
    また、docx 内のフローティング図形 (テキストボックス) の中身を pandoc が
    1行ずつの独立した段落として分断出力してしまう箇所のうち、先頭が単独の "{" のみの
    行で始まるもの (JSON 等のコードサンプル) は、対応する "}" までを1つの
    フェンス付きコードブロック (```) に集約します。さらに、図形が段落の途中に
    挿入されたことで「用語　…　説明」形式の箇条書き項目の説明文が地の文として
    分断出力されてしまう場合は、直前の同形式の箇条書き項目と同じインデントの
    箇条書き項目として復元し、コードブロックより前 (直前の箇条書き項目の直後) に
    並べ替えます (この際に生じる空の箇条書き項目も除去します)。
    また、docx 内で正式な Word のリスト機能を使わず手動インデントのみで字下げされた
    段落を、pandoc が Markdown の引用 (行頭の "> ") として誤って出力してしまう箇所は、
    引用マーカーを除去して通常の段落に戻します (この文書群に意図的な引用表現は
    存在しないため)。
    変換後、表紙・改版履歴・目次 (「# 目次」見出しから本文の最初の見出しまでの範囲) を
    自動的に除去します。

    さらに、ファイル名から抽出した機能ID・機能名を用いて
    「ソフトウェアフレームワーク機能設計書（機能ID：機能名）」形式のH1見出しを先頭に追加し、
    それ以外の既存の見出し（本文中の # ～ ######...）は全て1レベル下げます
    (例: 元のH1「# 機能概要」はH2「## 機能概要」になります)。

    また、結合セル (rowspan/colspan) を含む表など、pandoc が raw HTML の <table> として
    出力した表についても、結合セルの代表値を被結合セル全体に複製した上で
    Markdown (GFM) のパイプテーブルに変換します。変換できない複雑な表は元の HTML
    のまま残し、警告を出力します。

    さらに、全てのパイプテーブルのヘッダ区切り行 (pandoc がネイティブに出力したものと、
    上記の HTML 表変換によるものの両方) は、位置揃え指定 (:---:, ---:, :--- 等) を持たない
    「| --- | --- | ... |」形式に統一されます。

    なお、pandoc に渡す前に .docx (一時コピー) の word/document.xml を次のとおり加工します。
    (1) セルが1つだけの表 (本文直下の表で、画像・図形・入れ子の表を含まないもの) の中身を、
        インデント (行頭の空白・タブ) を保ったままフェンス付きコードブロック (```) として出力します。
        (pandoc はセル内段落の行頭空白を落としてしまうため、表をプレースホルダー段落に置換して
         pandoc に渡し、変換後の Markdown でコードブロックに差し戻します)
    (2) フローティング表 (w:tblpPr) で、基準段落からの縦オフセット (tblpY) が大きいものは、
        Word 上では後続の数段落の下に表示されるため、後続の「...例」で終わる段落の直後へ
        移動してから pandoc に渡します (XML 上の順序で出力すると表示順とずれるため)。

    既に変換済みで .docx より .md が新しい場合はスキップします
    (-Force を指定すると常に再変換します)。

.PARAMETER SourceDir
    変換対象の .docx ファイルが格納されているディレクトリ。既定値は <reference>/java-docx。
    (<reference> = 02_開発\03_詳細設計\03_ソフトウェアフレームワーク機能設計書\source\reference)

.PARAMETER OutputDir
    変換後の Markdown ファイルを出力するディレクトリ。既定値は <reference>/_generated/java_md。

.PARAMETER Force
    既に変換済みの場合でも再変換します。

.EXAMPLE
    pwsh -File _scripts\docx2md\docx2md.ps1

.EXAMPLE
    pwsh -File _scripts\docx2md\docx2md.ps1 -Force

.NOTES
    事前に pandoc (https://pandoc.org/) がインストールされ、PATH に通っている必要があります。
#>

[CmdletBinding()]
param(
    [string]$SourceDir,
    [string]$OutputDir,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

# [CmdletBinding()] を指定した状態で $PSScriptRoot をパラメーターの既定値式に直接
# 使用すると、環境によっては既定値評価時点で $PSScriptRoot が空になる場合があるため、
# スクリプト本体側で既定値を補完する。
if ([string]::IsNullOrEmpty($SourceDir)) {
    $SourceDir = Join-Path $PSScriptRoot "..\..\java-docx"
}
if ([string]::IsNullOrEmpty($OutputDir)) {
    $OutputDir = Join-Path $PSScriptRoot "..\..\_generated\java_md"
}

# pandoc の存在確認
if (-not (Get-Command pandoc -ErrorAction SilentlyContinue)) {
    Write-Error "pandoc が見つかりません。https://pandoc.org/installing.html からインストールしてください。"
    exit 1
}

if (-not (Test-Path $SourceDir)) {
    Write-Error "変換元ディレクトリが見つかりません: $SourceDir"
    exit 1
}
$SourceDir = (Resolve-Path $SourceDir).Path

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}
$OutputDir = (Resolve-Path $OutputDir).Path

function Remove-CoverAndToc {
    <#
    表紙・改版履歴・目次を Markdown 本文の先頭から除去する。
    "# 目次" 見出しを探し、その後に現れる最初の (空ではない) 見出し行を本文の先頭とみなして
    それより前の内容を削除する。該当する見出しが見つからない場合は何もしない。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $lines = $text -split "`r`n"

    $tocIndex = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^#\s*目次\s*$') {
            $tocIndex = $i
            break
        }
    }
    if ($tocIndex -lt 0) {
        Write-Warning "  目次見出しが見つからないため、表紙等の除去をスキップしました: $(Split-Path -Leaf $Path)"
        return
    }

    $contentIndex = -1
    for ($i = $tocIndex + 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^#+\s+\S') {
            $contentIndex = $i
            break
        }
    }
    if ($contentIndex -lt 0) {
        Write-Warning "  目次以降に本文見出しが見つからないため、表紙等の除去をスキップしました: $(Split-Path -Leaf $Path)"
        return
    }

    $newText = ($lines[$contentIndex..($lines.Count - 1)] -join "`r`n")
    [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
}

function Get-FeatureIdAndName {
    <#
    docx のベースファイル名 (拡張子なし) から機能IDと機能名を抽出する。
    ファイル名は "ソフトウェアフレームワーク機能設計書_<機能ID>_<機能名>" の形式で、
    機能IDは "FW_<区分>_<カテゴリ>_<連番>" (例: FW_J_BATCH_01, FW_S_CLIENT_10) の4トークン構成。
    抽出に失敗した場合は $null を返す。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$BaseName
    )

    if ($BaseName -match '^ソフトウェアフレームワーク機能設計書_(?<id>FW_[^_]+_[^_]+_\d+)_(?<name>.+)$') {
        return [pscustomobject]@{
            Id   = $Matches['id']
            Name = $Matches['name']
        }
    }
    return $null
}

function Add-DocumentTitleHeading {
    <#
    本文中の既存の見出し (# ～) を全て1レベル下げたうえで、ファイル名から抽出した
    機能ID・機能名による「ソフトウェアフレームワーク機能設計書（機能ID：機能名）」形式の
    H1見出しを先頭に追加する。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path,
        [Parameter(Mandatory)]
        [string]$FeatureId,
        [Parameter(Mandatory)]
        [string]$FeatureName
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $lines = $text -split "`r`n"

    $shiftedLines = foreach ($line in $lines) {
        if ($line -match '^(#+)(\s+\S.*)$') {
            '#' + $line
        }
        else {
            $line
        }
    }

    $titleLine = "# ソフトウェアフレームワーク機能設計書（$FeatureId：$FeatureName）"
    $newLines = @($titleLine, '') + $shiftedLines

    $newText = ($newLines -join "`r`n")
    [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
}

function Get-RelativeImagesPath {
    <#
    Markdown ファイルの配置ディレクトリ (OutputDir からの相対パス $RelDir) から見た、
    画像ディレクトリ "OutputDir\images\<ImageKey>" への相対パス (スラッシュ区切り) を返す。
    #>
    param(
        [string]$RelDir,
        [Parameter(Mandatory)]
        [string]$ImageKey
    )

    if ([string]::IsNullOrEmpty($RelDir)) {
        return "images/$ImageKey"
    }

    $depth = @($RelDir -split '[\\/]' | Where-Object { $_ -ne '' }).Count
    $prefix = '../' * $depth
    return "$prefix" + "images/$ImageKey"
}

function Move-ExtractedMediaToImagesDir {
    <#
    pandoc の --extract-media により生成された "<MediaDirPath>\media\*" の画像ファイルを
    "<ImagesDir>" 直下にフラット化して移動し (media サブフォルダ階層は除去)、
    元の MediaDirPath フォルダを削除する。あわせて、Markdown 内の画像参照パスのプレフィックス
    "<MediaDirName>/media/" を "<RelativeImagesPath>/" に書き換える。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$MdPath,
        [Parameter(Mandatory)]
        [string]$MediaDirPath,
        [Parameter(Mandatory)]
        [string]$MediaDirName,
        [Parameter(Mandatory)]
        [string]$ImagesDir,
        [Parameter(Mandatory)]
        [string]$RelativeImagesPath
    )

    if (Test-Path $ImagesDir) {
        Remove-Item -Path $ImagesDir -Recurse -Force
    }

    $extractedMediaPath = Join-Path $MediaDirPath "media"
    if (Test-Path $extractedMediaPath) {
        New-Item -ItemType Directory -Path $ImagesDir -Force | Out-Null
        Get-ChildItem -Path $extractedMediaPath -File | ForEach-Object {
            Move-Item -Path $_.FullName -Destination (Join-Path $ImagesDir $_.Name) -Force
        }
    }

    if (Test-Path $MediaDirPath) {
        Remove-Item -Path $MediaDirPath -Recurse -Force
    }

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($MdPath, $utf8NoBom)
    $searchPrefix = "$MediaDirName/media/"
    if ($text.Contains($searchPrefix)) {
        $newText = $text.Replace($searchPrefix, "$RelativeImagesPath/")
        [System.IO.File]::WriteAllText($MdPath, $newText, $utf8NoBom)
    }
}

function Convert-HtmlImagesToMarkdown {
    <#
    Markdown ファイル内の pandoc が raw HTML として出力した <img> タグ (style/alt 属性付き)
    を、GFM の画像記法 "![](path)" に変換する。alt・style 等の属性は破棄され、
    src 属性の値のみが画像パスとして引き継がれる。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)

    $pattern = '<img\b[^>]*?\bsrc="(?<src>[^"]*)"[^>]*?/?>'
    $newText = [System.Text.RegularExpressions.Regex]::Replace($text, $pattern, '![](${src})')

    if ($newText -ne $text) {
        [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
    }
}

function Convert-ShapeExtractedCodeBlocksToFenced {
    <#
    docx 内のフローティング図形 (テキストボックス) の中身は、pandoc によって
    1行ずつの独立した段落 (空行区切り) として展開されてしまうことがある。
    このうち、先頭が単独の "{" のみの行で始まるもの (JSON 等のコードサンプル) を検出し、
    対応する "}" で波カッコの深さが 0 に戻るまで (または、コードらしくない行が
    現れるまで) を1つのコードブロックとして集約し、Markdown のフェンス付き
    コードブロック (```) に変換する。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $lines = $text -split "`r`n"

    $codeSignalPattern = '[{}\[\]":,“”]'
    $resultLines = New-Object System.Collections.Generic.List[string]
    $i = 0
    $changed = $false
    $maxBlockLines = 200

    while ($i -lt $lines.Count) {
        $line = $lines[$i]
        if ($line.Trim() -ne '{') {
            $resultLines.Add($line)
            $i++
            continue
        }

        $blockLines = New-Object System.Collections.Generic.List[string]
        $depth = 0
        $j = $i

        while ($j -lt $lines.Count -and $blockLines.Count -lt $maxBlockLines) {
            $candidate = $lines[$j]
            $trimmedCandidate = $candidate.Trim()

            if ($trimmedCandidate -eq '') {
                $j++
                continue
            }

            $hasCodeSignal = ($trimmedCandidate -eq '…') -or ($trimmedCandidate -eq '...') `
                -or [System.Text.RegularExpressions.Regex]::IsMatch($candidate, $codeSignalPattern)

            if ($depth -gt 0 -and -not $hasCodeSignal) {
                break
            }

            $blockLines.Add($candidate)
            $openCount = ([regex]::Matches($candidate, '\{')).Count
            $closeCount = ([regex]::Matches($candidate, '\}')).Count
            $depth += ($openCount - $closeCount)
            $j++

            if ($depth -le 0) {
                break
            }
        }

        if ($blockLines.Count -le 1) {
            # 単独の "{" 行の後に何も続かない場合は変換しない
            $resultLines.Add($line)
            $i++
            continue
        }

        $resultLines.Add('```')
        foreach ($bl in $blockLines) {
            $resultLines.Add($bl)
        }
        $resultLines.Add('```')
        $changed = $true
        $i = $j
    }

    if ($changed) {
        $newText = [string]::Join("`r`n", $resultLines)
        [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
    }
}

function Repair-OrphanedListContinuationText {
    <#
    docx 内でフローティング図形 (テキストボックス) が段落の途中 (箇条書き項目の説明文の
    途中) に差し込まれている場合、pandoc はその段落を「図形の内容」と「後続のテキスト」に
    分断して出力してしまい、本来は箇条書きの1項目であるはずの後続テキストが、単なる
    地の文の段落として出力されてしまうことがある。
    「用語　…　説明」形式 (全角スペース+三点リーダ+全角スペースの区切り) の箇条書きを
    使用している場合に限り、Convert-ShapeExtractedCodeBlocksToFenced で生成された
    コードブロックの直後にある同形式の地の文を、コードブロックの直前にある同形式の
    箇条書き項目と同じインデントの箇条書き項目として復元する。
    フローティング図形は本来、箇条書き項目の補足説明 (JSON例など) であり、箇条書き
    項目自体の途中に割り込むべきものではないため、復元した箇条書き項目はコード
    ブロックの「前」(直前の箇条書き項目の直後) に並べ替え、コードブロックはその
    下に続ける形にする。また、その際に生じる空の箇条書き項目 ("- " のみの行) も
    合わせて除去する。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $lines = $text -split "`r`n"

    $termPattern = '^(?<indent>\s*)-\s+(?<term>\S+)　…　(?<desc>.+)$'
    $plainTermPattern = '^(?<term>\S+)　…　(?<desc>.+)$'
    $emptyBulletPattern = '^\s*-\s*$'

    $insertBeforeFence = @{}
    $skipIndices = New-Object System.Collections.Generic.HashSet[int]
    $inFence = $false
    $openIdx = -1

    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim() -ne '```') { continue }

        if (-not $inFence) {
            $inFence = $true
            $openIdx = $i
            continue
        }

        $inFence = $false
        $closeIdx = $i

        $afterIdx = $closeIdx + 1
        while ($afterIdx -lt $lines.Count -and $lines[$afterIdx].Trim() -eq '') { $afterIdx++ }
        if ($afterIdx -ge $lines.Count) { continue }

        $m = [regex]::Match($lines[$afterIdx], $plainTermPattern)
        if (-not $m.Success) { continue }

        $beforeIdx = $openIdx - 1
        while ($beforeIdx -ge 0 -and $lines[$beforeIdx].Trim() -eq '') { $beforeIdx-- }
        if ($beforeIdx -lt 0) { continue }

        $prevMatch = [regex]::Match($lines[$beforeIdx], $termPattern)
        if (-not $prevMatch.Success) { continue }

        $indent = $prevMatch.Groups['indent'].Value
        $insertBeforeFence[$openIdx] = "$indent- $($m.Groups['term'].Value)　…　$($m.Groups['desc'].Value)"
        [void]$skipIndices.Add($afterIdx)

        $strayIdx = $afterIdx + 1
        while ($strayIdx -lt $lines.Count -and $lines[$strayIdx].Trim() -eq '') { $strayIdx++ }
        if ($strayIdx -lt $lines.Count -and $lines[$strayIdx] -match $emptyBulletPattern) {
            [void]$skipIndices.Add($strayIdx)
        }
    }

    if ($insertBeforeFence.Count -eq 0) { return }

    $resultLines = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($insertBeforeFence.ContainsKey($i)) {
            $resultLines.Add($insertBeforeFence[$i])
            $resultLines.Add('')
        }
        if ($skipIndices.Contains($i)) { continue }
        $resultLines.Add($lines[$i])
    }

    # 行の削除により生じた連続する空行を1行に集約する
    $collapsedLines = New-Object System.Collections.Generic.List[string]
    $previousWasBlank = $false
    foreach ($resultLine in $resultLines) {
        $isBlank = ($resultLine.Trim() -eq '')
        if ($isBlank -and $previousWasBlank) { continue }
        $collapsedLines.Add($resultLine)
        $previousWasBlank = $isBlank
    }

    $newText = [string]::Join("`r`n", $collapsedLines)
    [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
}

function Remove-FalseBlockquotes {
    <#
    docx 内で番号付きリスト等の正式な Word のリスト機能 (w:numPr) を使わず、手動インデント
    (w:ind) のみで字下げされた段落 (箇条書きの合間に挿入された見出し的な文言など) を、
    pandoc が Markdown の引用 (blockquote, 行頭に "> ") として誤って出力してしまうことが
    ある。この文書群に意図的な引用表現は存在しないため、フェンス付きコードブロックの
    外側にある行頭の "> " (引用内の空行を表す単独の ">" も含む) を除去し、通常の段落に
    戻す。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $lines = $text -split "`r`n"

    $blockquotePattern = '^>(?: (?<rest>.*))?$'
    $resultLines = New-Object System.Collections.Generic.List[string]
    $inFence = $false
    $changed = $false

    foreach ($line in $lines) {
        if ($line.Trim() -eq '```') {
            $inFence = -not $inFence
            $resultLines.Add($line)
            continue
        }

        if (-not $inFence) {
            $m = [regex]::Match($line, $blockquotePattern)
            if ($m.Success) {
                $resultLines.Add($m.Groups['rest'].Value)
                $changed = $true
                continue
            }
        }

        $resultLines.Add($line)
    }

    if ($changed) {
        $newText = [string]::Join("`r`n", $resultLines)
        [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
    }
}

function Get-NodeInlineText {
    <#
    要素ノードの内容を1行のインラインHTML文字列として取得する。
    子要素が単一の <p> のみの場合は、その <p> の中身を返す (余計な <p> タグを除去する)。
    #>
    param(
        [Parameter(Mandatory)]
        [System.Xml.XmlElement]$Node
    )

    $elementChildren = @($Node.ChildNodes | Where-Object { $_.NodeType -eq [System.Xml.XmlNodeType]::Element })
    if ($elementChildren.Count -eq 1 -and $elementChildren[0].LocalName -eq 'p') {
        $inner = $elementChildren[0].InnerXml
    }
    else {
        $inner = $Node.InnerXml
    }
    return ($inner -replace '[\r\n]+', ' ').Trim()
}

function Protect-PipeTableText {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return "" }
    return ($Text -replace '\|', '\|')
}

function Get-CellContent {
    <#
    <th>/<td> 要素の内容を、パイプテーブルの1セルに収まる1行のテキストに変換する。
    複数の <p> は <br> で連結し、<ul>/<ol> は各 <li> を <br> 区切りのテキストに平坦化する。
    #>
    param(
        [Parameter(Mandatory)]
        [System.Xml.XmlElement]$Node
    )

    $elementChildren = @($Node.ChildNodes | Where-Object { $_.NodeType -eq [System.Xml.XmlNodeType]::Element })

    if ($elementChildren.Count -eq 0) {
        $text = ($Node.InnerXml -replace '[\r\n]+', ' ').Trim()
        return (Protect-PipeTableText -Text $text)
    }

    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($child in $elementChildren) {
        if ($child.LocalName -in @('ul', 'ol')) {
            $items = @($child.ChildNodes | Where-Object { $_.LocalName -eq 'li' })
            foreach ($li in $items) {
                $parts.Add((Get-NodeInlineText -Node $li))
            }
        }
        else {
            $parts.Add((Get-NodeInlineText -Node $child))
        }
    }

    $joined = ($parts -join '<br>')
    return (Protect-PipeTableText -Text $joined)
}

function ConvertTo-PipeTableMarkdown {
    <#
    raw HTML の <table> ブロック文字列を受け取り、結合セル (rowspan/colspan) を展開した
    GFM パイプテーブルの文字列を返す。変換できない場合は例外を投げる。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Html
    )

    [xml]$doc = $Html
    $tableNode = $doc.table
    if ($null -eq $tableNode) {
        throw "table 要素が見つかりません。"
    }

    $trNodes = New-Object System.Collections.Generic.List[System.Xml.XmlElement]
    foreach ($section in @('thead', 'tbody', 'tfoot')) {
        $sectionNode = $tableNode[$section]
        if ($null -ne $sectionNode) {
            foreach ($tr in @($sectionNode.ChildNodes | Where-Object { $_.LocalName -eq 'tr' })) {
                $trNodes.Add($tr)
            }
        }
    }
    if ($trNodes.Count -eq 0) {
        throw "表に行 (tr) が見つかりません。"
    }

    # 結合セルを展開したグリッドを構築する。
    # $grid: "行,列" -> セルのテキスト。 $pending: 列 -> 上の行からの rowspan 残り情報。
    $grid = @{}
    $pending = @{}
    $maxCol = -1
    $rowIndex = 0

    foreach ($tr in $trNodes) {
        $cellNodes = @($tr.ChildNodes | Where-Object { $_.LocalName -eq 'th' -or $_.LocalName -eq 'td' })
        $col = 0
        $cellQueueIndex = 0

        while ($true) {
            if ($pending.ContainsKey($col) -and $pending[$col].RowsLeft -gt 0) {
                $grid["$rowIndex,$col"] = $pending[$col].Content
                $pending[$col].RowsLeft--
                if ($pending[$col].RowsLeft -le 0) { $pending.Remove($col) }
                if ($col -gt $maxCol) { $maxCol = $col }
                $col++
                continue
            }

            if ($cellQueueIndex -ge $cellNodes.Count) { break }

            $cell = $cellNodes[$cellQueueIndex]
            $cellQueueIndex++

            $rowSpan = 1
            $colSpan = 1
            if ($cell.GetAttribute('rowspan')) { $rowSpan = [int]$cell.GetAttribute('rowspan') }
            if ($cell.GetAttribute('colspan')) { $colSpan = [int]$cell.GetAttribute('colspan') }

            $content = Get-CellContent -Node $cell

            for ($c = $col; $c -lt ($col + $colSpan); $c++) {
                $grid["$rowIndex,$c"] = $content
                if ($rowSpan -gt 1) {
                    $pending[$c] = [pscustomobject]@{ Content = $content; RowsLeft = ($rowSpan - 1) }
                }
                if ($c -gt $maxCol) { $maxCol = $c }
            }
            $col += $colSpan
        }
        $rowIndex++
    }

    $rowCount = $rowIndex
    $colCount = $maxCol + 1
    if ($rowCount -eq 0 -or $colCount -eq 0) {
        throw "有効なセルが見つかりません。"
    }

    $sb = New-Object System.Text.StringBuilder
    for ($r = 0; $r -lt $rowCount; $r++) {
        $rowCells = for ($c = 0; $c -lt $colCount; $c++) {
            $v = $grid["$r,$c"]
            if ($null -eq $v) { "" } else { $v }
        }
        [void]$sb.Append('| ' + ($rowCells -join ' | ') + " |`r`n")

        if ($r -eq 0) {
            $seps = @('---') * $colCount
            [void]$sb.Append('| ' + ($seps -join ' | ') + " |`r`n")
        }
    }

    return $sb.ToString().TrimEnd("`r", "`n")
}

function Convert-HtmlTablesToPipeTables {
    <#
    Markdown ファイル内の raw HTML の <table> ブロックを検索し、GFM パイプテーブルに変換する。
    変換に失敗した表は、元の HTML のまま残し警告を出力する。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)

    $pattern = '(?s)<table\b[^>]*>.*?</table>'
    $evaluator = [System.Text.RegularExpressions.MatchEvaluator]{
        param($match)
        try {
            return (ConvertTo-PipeTableMarkdown -Html $match.Value)
        }
        catch {
            Write-Warning "  HTML表のMD変換に失敗したため、元のHTMLのまま残します: $(Split-Path -Leaf $Path) - $($_.Exception.Message)"
            return $match.Value
        }
    }
    $newText = [System.Text.RegularExpressions.Regex]::Replace($text, $pattern, $evaluator)

    if ($newText -ne $text) {
        [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
    }
}

function Format-TableSeparators {
    <#
    Markdown 内のパイプテーブルのヘッダ区切り行 (例: "| :---: | ---: | :--- |" や
    "|----|----|") を、位置揃え指定を持たない "| --- | --- | ... |" 形式に統一する。
    pandoc がネイティブに出力したテーブル・Convert-HtmlTablesToPipeTables が変換した
    テーブルのいずれの区切り行も対象となる。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $lines = $text -split "`r`n"

    $separatorPattern = '^\s*\|(?:\s*:?-+:?\s*\|)+\s*$'
    $newLines = foreach ($line in $lines) {
        if ($line -match $separatorPattern) {
            $colCount = @($line.Trim().Trim('|') -split '\|').Count
            '| ' + (@('---') * $colCount -join ' | ') + ' |'
        }
        else {
            $line
        }
    }

    $newText = ($newLines -join "`r`n")
    if ($newText -ne $text) {
        [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
    }
}

Write-Host "変換元: $SourceDir"
Write-Host "出力先: $OutputDir"
Write-Host ""

# フローティング表の縦オフセット (tblpY, 単位: twip) がこの値以上の表を「後続段落の下に表示される表」とみなす
$script:FloatingTableOffsetThreshold = 1000

function Get-ParagraphIndentSpaces {
    <#
    段落書式 (w:pPr/w:ind) の字下げ量 (左インデント + 最初の行 - ぶら下げ) を、半角スペース数に換算して返す。
    *Chars 属性 (1/100 文字単位。1文字 = 全角1文字 = 半角スペース2つ) があればそれを優先し、
    なければ twip 値を、段落の文字サイズ (w:sz, 半角スペース幅 = サイズの半分) で割って換算する。
    #>
    param(
        [Parameter(Mandatory)]
        $Paragraph,
        [Parameter(Mandatory)]
        $NamespaceManager,
        [Parameter(Mandatory)]
        [string]$WordNamespace
    )

    $ind = $Paragraph.SelectSingleNode('w:pPr/w:ind', $NamespaceManager)
    if ($null -eq $ind) { return 0 }

    $szNode = $Paragraph.SelectSingleNode('(.//w:r/w:rPr/w:sz)[1]', $NamespaceManager)
    if ($null -eq $szNode) { $szNode = $Paragraph.SelectSingleNode('w:pPr/w:rPr/w:sz', $NamespaceManager) }
    $halfPoints = 21
    if ($null -ne $szNode) {
        $parsedSize = 0
        if ([int]::TryParse($szNode.GetAttribute('val', $WordNamespace), [ref]$parsedSize) -and $parsedSize -gt 0) {
            $halfPoints = $parsedSize
        }
    }
    $twipsPerSpace = $halfPoints * 5.0

    $getValue = {
        param([string[]]$CharsNames, [string[]]$TwipNames)
        foreach ($name in $CharsNames) {
            $raw = $ind.GetAttribute($name, $WordNamespace)
            $parsed = 0.0
            if ($raw -ne '' -and [double]::TryParse($raw, [ref]$parsed)) { return $parsed / 100.0 * 2.0 }
        }
        foreach ($name in $TwipNames) {
            $raw = $ind.GetAttribute($name, $WordNamespace)
            $parsed = 0.0
            if ($raw -ne '' -and [double]::TryParse($raw, [ref]$parsed)) { return $parsed / $twipsPerSpace }
        }
        return 0.0
    }

    $left = & $getValue @('startChars', 'leftChars') @('start', 'left')
    $firstLine = & $getValue @('firstLineChars') @('firstLine')
    $hanging = & $getValue @('hangingChars') @('hanging')

    $total = [Math]::Round($left + $firstLine - $hanging)
    if ($total -lt 0) { return 0 }
    return [int]$total
}

function New-PreprocessedDocx {
    <#
    .docx を一時ディレクトリへコピーし、word/document.xml を次のとおり加工する。
      1. 縦オフセットの大きいフローティング表を、後続の「...例」で終わる段落の直後へ移動する。
      2. セルが1つだけの本文直下の表をプレースホルダー段落 (@@DOCX2MD-CODE-n@@) に置換し、
         元のテキスト (インデント保持) を CodeBlocks に保存する。
    戻り値: @{ Path = pandoc に渡す .docx のパス; CodeBlocks = List[string]; IsTemporary = bool }
    加工が不要な場合は元のパスをそのまま返す。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$DocxPath,
        [Parameter(Mandatory)]
        [string]$TempDir
    )

    $codeBlocks = New-Object 'System.Collections.Generic.List[string]'
    $result = @{ Path = $DocxPath; CodeBlocks = $codeBlocks; IsTemporary = $false }

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $wNs = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
    $tmpPath = Join-Path $TempDir ([guid]::NewGuid().ToString('N') + '.docx')

    # Word で開いているファイルも読めるよう、共有読み取りで開いてコピーする
    $srcStream = [System.IO.File]::Open($DocxPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try {
        $dstStream = [System.IO.File]::Create($tmpPath)
        try { $srcStream.CopyTo($dstStream) } finally { $dstStream.Dispose() }
    }
    finally { $srcStream.Dispose() }

    $modified = $false
    $zip = [System.IO.Compression.ZipFile]::Open($tmpPath, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        $entry = $zip.GetEntry('word/document.xml')
        if ($null -ne $entry) {
            $xml = New-Object System.Xml.XmlDocument
            $xml.PreserveWhitespace = $true
            $entryStream = $entry.Open()
            try { $xml.Load($entryStream) } finally { $entryStream.Dispose() }

            $nsm = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
            $nsm.AddNamespace('w', $wNs)
            $body = $xml.SelectSingleNode('/w:document/w:body', $nsm)

            if ($null -ne $body) {
                # 1. 縦オフセットの大きいフローティング表の並べ替え
                foreach ($tbl in @($body.SelectNodes('w:tbl', $nsm))) {
                    $pr = $tbl.SelectSingleNode('w:tblPr/w:tblpPr', $nsm)
                    if ($null -eq $pr) { continue }
                    $offset = 0
                    if (-not [int]::TryParse($pr.GetAttribute('tblpY', $wNs), [ref]$offset)) { continue }
                    if ($offset -lt $script:FloatingTableOffsetThreshold) { continue }

                    $target = $null
                    $scanned = 0
                    $node = $tbl.NextSibling
                    while ($null -ne $node -and $scanned -lt 40) {
                        if ($node.NodeType -eq [System.Xml.XmlNodeType]::Element) {
                            $scanned++
                            if ($node.LocalName -eq 'p') {
                                $paraText = (@($node.SelectNodes('.//w:r/w:t', $nsm) | ForEach-Object { $_.InnerText }) -join '').Trim()
                                if ($paraText -match '例[：:]?$') { $target = $node; break }
                            }
                        }
                        $node = $node.NextSibling
                    }

                    if ($null -eq $target) {
                        Write-Warning "  縦オフセットの大きいフローティング表の移動先 (「...例」で終わる後続段落) が見つからないため、位置を変更しません (tblpY=$offset)"
                        continue
                    }
                    [void]$body.InsertAfter($tbl, $target)
                    $modified = $true
                }

                # 2. セルが1つだけの表をプレースホルダー段落に置換
                foreach ($tbl in @($body.SelectNodes('w:tbl', $nsm))) {
                    if ($tbl.SelectNodes('.//w:tc', $nsm).Count -ne 1) { continue }
                    if ($tbl.SelectNodes('.//w:tbl | .//w:drawing | .//w:pict | .//w:object', $nsm).Count -gt 0) { continue }

                    $codeLines = New-Object 'System.Collections.Generic.List[string]'
                    foreach ($para in $tbl.SelectNodes('.//w:tc/w:p', $nsm)) {
                        $sb = New-Object System.Text.StringBuilder
                        foreach ($n in $para.SelectNodes('.//w:r/w:t | .//w:r/w:tab | .//w:r/w:br | .//w:r/w:cr | .//w:r/w:noBreakHyphen', $nsm)) {
                            switch ($n.LocalName) {
                                't' { [void]$sb.Append($n.InnerText) }
                                'tab' { [void]$sb.Append("`t") }
                                'noBreakHyphen' { [void]$sb.Append('-') }
                                'cr' { [void]$sb.Append("`n") }
                                'br' { if ($n.GetAttribute('type', $wNs) -ne 'page') { [void]$sb.Append("`n") } }
                            }
                        }
                        $paraLines = @($sb.ToString() -split "`n")

                        # 段落書式 (w:ind) による字下げは、半角スペースへ換算して先頭行へ付与する
                        $indentSpaces = Get-ParagraphIndentSpaces -Paragraph $para -NamespaceManager $nsm -WordNamespace $wNs
                        if ($indentSpaces -gt 0 -and $paraLines[0].Trim() -ne '') {
                            $paraLines[0] = (' ' * $indentSpaces) + $paraLines[0]
                        }

                        foreach ($l in $paraLines) {
                            $codeLines.Add($l.TrimEnd())
                        }
                    }
                    while ($codeLines.Count -gt 0 -and $codeLines[0] -eq '') { $codeLines.RemoveAt(0) }
                    while ($codeLines.Count -gt 0 -and $codeLines[$codeLines.Count - 1] -eq '') { $codeLines.RemoveAt($codeLines.Count - 1) }
                    if ($codeLines.Count -eq 0) { continue }

                    $placeholder = "@@DOCX2MD-CODE-$($codeBlocks.Count)@@"
                    $codeBlocks.Add([string]::Join("`n", $codeLines))

                    $newP = $xml.CreateElement('w', 'p', $wNs)
                    $newR = $xml.CreateElement('w', 'r', $wNs)
                    $newT = $xml.CreateElement('w', 't', $wNs)
                    $newT.InnerText = $placeholder
                    [void]$newR.AppendChild($newT)
                    [void]$newP.AppendChild($newR)
                    [void]$body.ReplaceChild($newP, $tbl)
                    $modified = $true
                }
            }

            if ($modified) {
                $settings = New-Object System.Xml.XmlWriterSettings
                $settings.Encoding = New-Object System.Text.UTF8Encoding($false)
                $ms = New-Object System.IO.MemoryStream
                $writer = [System.Xml.XmlWriter]::Create($ms, $settings)
                $xml.Save($writer)
                $writer.Close()

                $entry.Delete()
                $newEntry = $zip.CreateEntry('word/document.xml')
                $outStream = $newEntry.Open()
                try {
                    $bytes = $ms.ToArray()
                    $outStream.Write($bytes, 0, $bytes.Length)
                }
                finally { $outStream.Dispose() }
            }
        }
    }
    finally {
        $zip.Dispose()
    }

    if ($modified) {
        $result.Path = $tmpPath
        $result.IsTemporary = $true
    }
    else {
        Remove-Item -Path $tmpPath -Force -ErrorAction SilentlyContinue
    }
    return $result
}

function Restore-CodeBlockPlaceholders {
    <#
    New-PreprocessedDocx が挿入したプレースホルダー行 (@@DOCX2MD-CODE-n@@) を、保存しておいた
    テキスト (インデント保持) のフェンス付きコードブロックへ置換する。
    他の後処理 (見出しのレベルシフトや引用マーカー除去等) の影響を受けないよう、最後に実行する。
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path,
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.List[string]]$CodeBlocks
    )

    if ($CodeBlocks.Count -eq 0) { return }

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $text = [System.IO.File]::ReadAllText($Path, $utf8NoBom)
    $newline = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }

    $pattern = '(?m)^(?<indent>[ \t]*)@@DOCX2MD-CODE-(?<idx>\d+)@@[ \t]*(?=\r?$)'
    $evaluator = {
        param($m)
        $indent = $m.Groups['indent'].Value
        $code = $CodeBlocks[[int]$m.Groups['idx'].Value]
        $maxTicks = 0
        foreach ($tm in [regex]::Matches($code, '`+')) {
            if ($tm.Length -gt $maxTicks) { $maxTicks = $tm.Length }
        }
        $fence = '`' * [Math]::Max(3, $maxTicks + 1)
        $outLines = New-Object 'System.Collections.Generic.List[string]'
        $outLines.Add($indent + $fence)
        foreach ($l in ($code -split "`n")) {
            $outLines.Add($(if ($l -eq '') { '' } else { $indent + $l }))
        }
        $outLines.Add($indent + $fence)
        return [string]::Join($newline, $outLines)
    }.GetNewClosure()

    $newText = [System.Text.RegularExpressions.Regex]::Replace($text, $pattern, $evaluator)
    if ($newText -ne $text) {
        [System.IO.File]::WriteAllText($Path, $newText, $utf8NoBom)
    }
}

# 一時ディレクトリ (加工済み .docx の置き場所)
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('docx2md_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

# Word のロックファイル (~$で始まる) を除外して .docx を再帰的に取得
$docxFiles = Get-ChildItem -Path $SourceDir -Filter "*.docx" -Recurse -File |
    Where-Object { $_.Name -notlike "~`$*" } |
    Sort-Object FullName

if ($docxFiles.Count -eq 0) {
    Write-Warning "変換対象の .docx ファイルが見つかりませんでした。"
    exit 0
}

$successCount = 0
$skipCount = 0
$failCount = 0

foreach ($file in $docxFiles) {
    $relativePath = $file.FullName.Substring($SourceDir.Length).TrimStart('\', '/')
    $relDir = Split-Path -Path $relativePath -Parent
    $targetDir = if ([string]::IsNullOrEmpty($relDir)) { $OutputDir } else { Join-Path $OutputDir $relDir }

    if (-not (Test-Path $targetDir)) {
        New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    }

    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
    $mediaDirName = "$baseName.files"

    $feature = Get-FeatureIdAndName -BaseName $baseName
    if ($null -eq $feature) {
        Write-Warning "  ファイル名から機能ID・機能名を抽出できなかったため、タイトル見出しの追加・ファイル名の並び替え・画像フォルダの機能ID化をスキップし、ファイル名をキーとして扱います: $baseName"
    }

    # 出力する .md のファイル名は、元のファイル名の並び (ソフトウェアフレームワーク機能設計書_<機能ID>_<機能名>)
    # を "<機能ID>_<機能名>_ソフトウェアフレームワーク機能設計書" の順に並び替えたものとする。
    # 機能ID・機能名を抽出できなかった場合は元のファイル名をそのまま使用する。
    $outputBaseName = if ($null -ne $feature) { "$($feature.Id)_$($feature.Name)_ソフトウェアフレームワーク機能設計書" } else { $baseName }
    $mdPath = Join-Path $targetDir "$outputBaseName.md"

    if (-not $Force -and (Test-Path $mdPath) -and ((Get-Item $mdPath).LastWriteTime -ge $file.LastWriteTime)) {
        Write-Host "スキップ (変換済み): $relativePath"
        $skipCount++
        continue
    }

    Write-Host "変換中: $relativePath"

    $imageKey = if ($null -ne $feature) { $feature.Id } else { $baseName }
    $imagesDir = Join-Path $OutputDir (Join-Path "images" $imageKey)
    $relativeImagesPath = Get-RelativeImagesPath -RelDir $relDir -ImageKey $imageKey

    Push-Location $targetDir
    $pre = $null
    try {
        $mediaDirPath = Join-Path $targetDir $mediaDirName
        if (Test-Path $mediaDirPath) {
            Remove-Item -Path $mediaDirPath -Recurse -Force
        }

        try {
            $pre = New-PreprocessedDocx -DocxPath $file.FullName -TempDir $tempRoot
        }
        catch {
            Write-Warning "  docx の前処理 (表の並べ替え・コードブロック化) に失敗したため、元の .docx をそのまま変換します: $($_.Exception.Message)"
            $pre = @{ Path = $file.FullName; CodeBlocks = (New-Object 'System.Collections.Generic.List[string]'); IsTemporary = $false }
        }

        & pandoc "$($pre.Path)" `
            -f docx `
            -t gfm `
            --wrap=none `
            --markdown-headings=atx `
            "--extract-media=$mediaDirName" `
            -o "$outputBaseName.md"

        if ($LASTEXITCODE -ne 0) {
            throw "pandoc がエラーコード $LASTEXITCODE で終了しました。"
        }

        Remove-CoverAndToc -Path $mdPath

        Move-ExtractedMediaToImagesDir -MdPath $mdPath -MediaDirPath $mediaDirPath -MediaDirName $mediaDirName `
            -ImagesDir $imagesDir -RelativeImagesPath $relativeImagesPath

        Convert-HtmlImagesToMarkdown -Path $mdPath

        Convert-ShapeExtractedCodeBlocksToFenced -Path $mdPath
        Repair-OrphanedListContinuationText -Path $mdPath
        Remove-FalseBlockquotes -Path $mdPath

        if ($null -ne $feature) {
            Add-DocumentTitleHeading -Path $mdPath -FeatureId $feature.Id -FeatureName $feature.Name
        }

        Convert-HtmlTablesToPipeTables -Path $mdPath
        Format-TableSeparators -Path $mdPath
        Restore-CodeBlockPlaceholders -Path $mdPath -CodeBlocks $pre.CodeBlocks
        $successCount++
    }
    catch {
        Write-Warning "変換失敗: $relativePath - $($_.Exception.Message)"
        $failCount++
    }
    finally {
        Pop-Location
        if ($null -ne $pre -and $pre.IsTemporary) {
            Remove-Item -Path $pre.Path -Force -ErrorAction SilentlyContinue
        }
    }
}

Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "変換完了: 成功 $successCount 件 / スキップ $skipCount 件 / 失敗 $failCount 件"

if ($failCount -gt 0) {
    exit 1
}
