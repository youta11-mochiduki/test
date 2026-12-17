<#
.SYNOPSIS
    AsciiDoc (go_adoc/*.adoc) を Markdown (_generated/go_md/*.md) へ変換する。

.DESCRIPTION
    Pandoc を使って AsciiDoc を GFM へ変換する。Pandoc 単体では次の問題があるため、
    変換前後に PowerShell で前処理/後処理を行い、整形は Lua フィルタ(adoc2md.lua)で行う。

    [前処理]  (Pandoc に渡す前の adoc を加工)
      - ``` フェンスコードブロックを [source,lang] + ---- 形式へ変換
      - サイドバー区切り(*** / ****)を除去 (サイドバー内のコードブロックで Pandoc がハングするため)
      - 属性行(:sectnums: 等)を除去
      - [[id]] を +++<a id="id"></a>+++ へ変換
      - テーブルのキャプション(.title)/属性行([cols=..]等)を |=== の直前に集約
      - [cols = "1,7"] の "=" 前後の空白を除去
      - rowspan (.N+|) を含むテーブルを展開 (Pandoc がハングするため)
        スパンされたセルの値を各行へ繰り返してフラット化する

    [Pandoc]  -f asciidoc -t gfm --wrap=none --shift-heading-level-by=1 --lua-filter adoc2md.lua

    [Lua フィルタ]
      - NOTE/WARNING 等 -> "NOTE: 内容" 形式
      - テーブルキャプション -> テーブル直前の太字行
      - テーブルセルを GFM パイプテーブル化 (セル内改行は <br>)
      - 言語付きコードブロックの言語名維持 / 相互参照リンクの整形 / アンカー出力

    [後処理]
      - 1行目に H1 を出力:  # ソフトウェアフレームワーク機能設計書（{機能ID}：{機能名}）
      - 強制改行の "\" を行末スペース2つへ変換
      - リスト分断用の <!-- --> を除去、連続空行を圧縮

    出力ファイル名は java_md と同じ規則 "{機能ID}_{機能名}_ソフトウェアフレームワーク機能設計書.md" とする
    (機能ID・機能名は adoc のタイトル行から取得。ファイル名に使えない文字は "-" に置換。取得できない場合は adoc のファイル名を使う)。

    go_adoc/images/* は OutputDir/images へコピーする。

    既に変換済みで .adoc より .md が新しい場合はスキップする (-Force を指定すると常に再変換する)。

.PARAMETER SourceDir
    adoc の入力ディレクトリ。既定: <reference>/go_adoc
    (<reference> = 02_開発\03_詳細設計\03_ソフトウェアフレームワーク機能設計書\source\reference)

.PARAMETER OutputDir
    Markdown の出力ディレクトリ。既定: <reference>/_generated/go_md

.PARAMETER Force
    既に変換済みの場合でも再変換する。

.PARAMETER Filter
    対象 adoc のファイル名フィルタ(ワイルドカード)。既定: *.adoc
    例: -Filter 'FW_G_COMMON_19*.adoc'

.PARAMETER PandocPath
    pandoc.exe のパス。未指定時は PATH / %LOCALAPPDATA%\Pandoc から探す。

.PARAMETER TimeoutSec
    1ファイルあたりの Pandoc 実行タイムアウト秒数。既定: 60

.PARAMETER KeepTemp
    前処理後の adoc / Pandoc 生出力を残す(調査用)。

.PARAMETER SkipImages
    go_adoc/images のコピーを行わない。

.EXAMPLE
    powershell -NoProfile -File _scripts\adoc2md\adoc2md.ps1

.EXAMPLE
    powershell -NoProfile -File _scripts\adoc2md\adoc2md.ps1 -Filter 'FW_G_COMMON_19*.adoc' -KeepTemp
#>
[CmdletBinding()]
param(
    [string]$SourceDir = '',
    [string]$OutputDir = '',
    [string]$Filter = '*.adoc',
    [string]$PandocPath = '',
    [int]$TimeoutSec = 60,
    [switch]$KeepTemp,
    [switch]$SkipImages,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

# $PSScriptRoot は param の既定値式では空になることがあるため、本体で解決する
$referenceRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
if ([string]::IsNullOrEmpty($SourceDir)) { $SourceDir = Join-Path $referenceRoot 'go_adoc' }
if ([string]::IsNullOrEmpty($OutputDir)) { $OutputDir = Join-Path $referenceRoot '_generated\go_md' }
$SourceDir = [System.IO.Path]::GetFullPath($SourceDir)
$OutputDir = [System.IO.Path]::GetFullPath($OutputDir)
$luaFilter = Join-Path $PSScriptRoot 'adoc2md.lua'

$TitlePrefix = 'ソフトウェアフレームワーク機能設計書'
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$ListingDelimiter = '------------'

# ---------------------------------------------------------------------------
# 共通
# ---------------------------------------------------------------------------
function Resolve-Pandoc {
    param([string]$Path)

    if (-not [string]::IsNullOrEmpty($Path)) {
        if (-not (Test-Path -LiteralPath $Path)) { throw "pandoc が見つかりません: $Path" }
        return (Resolve-Path -LiteralPath $Path).Path
    }
    $cmd = Get-Command pandoc -ErrorAction SilentlyContinue
    if ($null -ne $cmd) { return $cmd.Source }
    $local = Join-Path $env:LOCALAPPDATA 'Pandoc\pandoc.exe'
    if (Test-Path -LiteralPath $local) { return $local }
    throw 'pandoc が見つかりません。scripts\setup-dependencies.ps1 などでインストールしてください。'
}

function Test-ListingDelimiter {
    param([string]$Line)
    return ($Line -match '^(-{4,}|\.{4,})\s*$')
}

# ---------------------------------------------------------------------------
# 前処理 1: 行単位の変換
# ---------------------------------------------------------------------------
function ConvertTo-PandocAdocLines {
    param([string[]]$Lines)

    $out = New-Object 'System.Collections.Generic.List[string]'
    $title = $null
    $inFence = $false
    $listing = $null

    foreach ($raw in $Lines) {
        # --- listing(----) / literal(....) ブロック内はそのまま ---
        if ($null -ne $listing) {
            $out.Add($raw)
            if ($raw.TrimEnd() -eq $listing) { $listing = $null }
            continue
        }

        # --- ``` フェンス内 ---
        if ($inFence) {
            if ($raw -match '^\s*```\s*$') {
                $out.Add($ListingDelimiter)
                $out.Add('')
                $inFence = $false
            }
            else {
                $out.Add($raw)
            }
            continue
        }

        $line = $raw.TrimEnd()

        if ($line -match '^\s*```(?<lang>[^\s`]*)\s*$') {
            if ($out.Count -gt 0 -and $out[$out.Count - 1] -ne '') { $out.Add('') }
            if ($Matches['lang'] -ne '') { $out.Add('[source,' + $Matches['lang'] + ']') }
            $out.Add($ListingDelimiter)
            $inFence = $true
            continue
        }

        if (Test-ListingDelimiter $line) {
            $listing = $line
            $out.Add($line)
            continue
        }

        # ドキュメントタイトル(最初の "= ...")
        if ($null -eq $title -and $line -match '^=\s+(?<t>\S.*)$') {
            $title = $Matches['t']
            $out.Add($line)
            continue
        }

        # 属性エントリ(:sectnums: 等)
        if ($line -match '^:[A-Za-z0-9_-]+!?:') { continue }

        # サイドバー区切り(*** / ****)
        if ($line -match '^\*{3,}$') { $out.Add(''); continue }

        # アンカー [[id]]
        if ($line -match '^\[\[(?<id>[^\],\s]+)(?:,[^\]]*)?\]\]$') {
            $out.Add('')
            $out.Add('+++<a id="' + $Matches['id'] + '"></a>+++')
            $out.Add('')
            continue
        }

        $out.Add($line)
    }

    return [pscustomobject]@{ Title = $title; Lines = $out }
}

# ---------------------------------------------------------------------------
# 前処理 2: テーブル
# ---------------------------------------------------------------------------
$TableDelimiterPattern = '^\|===+\s*$'
# セル区切り: "|" ("\|" は除く)。直前が行頭/空白の場合は、スパン(.N+) と書式(^ < > a)を前置できる
$CellPattern = [regex]'(?m)(?<!\\)(?:(?<=^|\s)(?:(?<cs>\d+)?(?:\.(?<rs>\d+))?\+)?(?<fmt>(?:[<^>])?(?:\.[<^>])?[a-z]?))?\|'

function Pop-TablePreamble {
    # $Res の末尾にある title(.xxx) / 属性行([xxx]) / 空行 の並びを取り出して削除する
    param([System.Collections.Generic.List[string]]$Res)

    $k = $Res.Count - 1
    while ($k -ge 0) {
        $l = $Res[$k]
        if ($l -eq '' -or $l -match '^\.[^\s.|]' -or $l -match '^\[[^\[].*\]$') { $k-- } else { break }
    }
    $start = $k + 1
    while ($start -lt $Res.Count -and $Res[$start] -eq '') { $start++ }

    $titles = New-Object 'System.Collections.Generic.List[string]'
    $attrs = New-Object 'System.Collections.Generic.List[string]'
    for ($m = $start; $m -lt $Res.Count; $m++) {
        $l = $Res[$m]
        if ($l -eq '') { continue }
        if ($l.StartsWith('.')) { $titles.Add($l) }
        else { $attrs.Add(($l -replace '^\[(\w+)\s*=\s*', '[$1=')) }
    }
    if ($start -lt $Res.Count) { $Res.RemoveRange($start, $Res.Count - $start) }
    if ($Res.Count -gt 0 -and $Res[$Res.Count - 1] -ne '') { $Res.Add('') }

    return [pscustomobject]@{ Titles = $titles; Attrs = $attrs }
}

function ConvertTo-FlatTableLines {
    # rowspan を含むテーブル本体を、rowspan の無いテーブル本体(1セル1行)へ展開する
    param(
        [string[]]$BodyLines,
        [string[]]$Attrs,
        [ref]$HasHeader,
        [ref]$ColCount
    )

    # 先頭の空行を除く
    $first = 0
    while ($first -lt $BodyLines.Count -and $BodyLines[$first] -eq '') { $first++ }
    $lines = @($BodyLines[$first..($BodyLines.Count - 1)])

    # ヘッダ判定: options="header" / %header、または先頭行の直後が空行(暗黙ヘッダ)
    $header = $false
    foreach ($a in $Attrs) { if ($a -match 'options\s*=\s*"[^"]*header|%header') { $header = $true } }
    if (-not $header -and $lines.Count -ge 2 -and $lines[1] -eq '') { $header = $true }
    $HasHeader.Value = $header

    $text = ($lines -join "`n")
    $matches_ = $CellPattern.Matches($text)
    if ($matches_.Count -eq 0) { throw 'テーブルのセルを検出できません。' }

    # 列数
    $ncols = 0
    foreach ($a in $Attrs) {
        if ($a -match 'cols\s*=\s*"(?<c>[^"]*)"') { $ncols = ($Matches['c'] -split ',').Count }
    }
    if ($ncols -eq 0) {
        $firstLineEnd = $text.IndexOf("`n")
        if ($firstLineEnd -lt 0) { $firstLineEnd = $text.Length }
        foreach ($m in $matches_) { if ($m.Index -lt $firstLineEnd) { $ncols++ } }
    }
    $ColCount.Value = $ncols

    # セル列
    $cells = New-Object 'System.Collections.Generic.List[object]'
    for ($n = 0; $n -lt $matches_.Count; $n++) {
        $m = $matches_[$n]
        $contentStart = $m.Index + $m.Length
        $contentEnd = if ($n + 1 -lt $matches_.Count) { $matches_[$n + 1].Index } else { $text.Length }
        $rs = 1
        if ($m.Groups['rs'].Success) { $rs = [int]$m.Groups['rs'].Value }
        if ($m.Groups['cs'].Success -and [int]$m.Groups['cs'].Value -gt 1) {
            throw 'colspan(N+|) は未対応です。'
        }
        $cells.Add([pscustomobject]@{
                Fmt     = $m.Groups['fmt'].Value
                RowSpan = $rs
                Content = $text.Substring($contentStart, $contentEnd - $contentStart).Trim()
            })
    }

    # 行の組み立て(rowspan は各行へ値を繰り返す)
    $rows = New-Object 'System.Collections.Generic.List[object]'
    $carry = @{}
    $row = New-Object 'object[]' $ncols

    $startRow = {
        $r = New-Object 'object[]' $ncols
        for ($c = 0; $c -lt $ncols; $c++) {
            if ($carry.ContainsKey($c)) {
                $r[$c] = [pscustomobject]@{ Fmt = $carry[$c].Fmt; Content = $carry[$c].Content; Carried = $true }
                $carry[$c].Remain--
                if ($carry[$c].Remain -le 0) { $carry.Remove($c) }
            }
        }
        return , $r
    }
    $nextFree = {
        param($r)
        for ($c = 0; $c -lt $ncols; $c++) { if ($null -eq $r[$c]) { return $c } }
        return -1
    }

    $row = & $startRow
    foreach ($cell in $cells) {
        $col = & $nextFree $row
        while ($col -lt 0) {
            $rows.Add($row)
            $row = & $startRow
            $col = & $nextFree $row
        }
        $row[$col] = [pscustomobject]@{ Fmt = $cell.Fmt; Content = $cell.Content; Carried = $false }
        if ($cell.RowSpan -gt 1) {
            $carry[$col] = [pscustomobject]@{ Fmt = $cell.Fmt; Content = $cell.Content; Remain = $cell.RowSpan - 1 }
        }
    }
    # 最終行
    $filled = 0
    for ($c = 0; $c -lt $ncols; $c++) { if ($null -ne $row[$c]) { $filled++ } }
    if ($filled -gt 0) {
        $hasContent = $false
        for ($c = 0; $c -lt $ncols; $c++) {
            if ($null -ne $row[$c] -and -not $row[$c].Carried -and $row[$c].Content -ne '') { $hasContent = $true }
        }
        if ($filled -lt $ncols -and -not $hasContent) {
            # 行末の余分な"|"で生じた空セル(AsciiDocでも破棄される不完全行)は破棄する
            Write-Warning "テーブル末尾の空セルのみの不完全行を破棄しました($filled/$ncols)。"
        }
        else {
            if ($filled -lt $ncols) {
                Write-Warning "テーブルの最終行のセル数が不足しています($filled/$ncols)。空セルで補完します。"
                for ($c = 0; $c -lt $ncols; $c++) {
                    if ($null -eq $row[$c]) { $row[$c] = [pscustomobject]@{ Fmt = ''; Content = ''; Carried = $false } }
                }
            }
            $rows.Add($row)
        }
    }

    # 出力(1セル1行、行間は空行)
    $result = New-Object 'System.Collections.Generic.List[string]'
    $rowIndex = 0
    foreach ($r in $rows) {
        if ($rowIndex -gt 0) { $result.Add('') }
        foreach ($c in $r) {
            $result.Add($c.Fmt + '|' + $c.Content)
        }
        $rowIndex++
    }
    return , $result
}

function Convert-AdocTables {
    param([System.Collections.Generic.List[string]]$Lines)

    $res = New-Object 'System.Collections.Generic.List[string]'
    $listing = $null
    $i = 0
    while ($i -lt $Lines.Count) {
        $line = $Lines[$i]

        if ($null -ne $listing) {
            $res.Add($line)
            if ($line.TrimEnd() -eq $listing) { $listing = $null }
            $i++
            continue
        }
        if (Test-ListingDelimiter $line) {
            $listing = $line.TrimEnd()
            $res.Add($line)
            $i++
            continue
        }

        if ($line -match $TableDelimiterPattern) {
            $j = $i + 1
            while ($j -lt $Lines.Count -and $Lines[$j] -notmatch $TableDelimiterPattern) { $j++ }
            if ($j -ge $Lines.Count) { throw "テーブルの終端(|===)が見つかりません(行 $($i + 1))。" }

            $body = @()
            if ($j - $i - 1 -gt 0) { $body = @($Lines.GetRange($i + 1, $j - $i - 1)) }

            $pre = Pop-TablePreamble $res
            $attrs = New-Object 'System.Collections.Generic.List[string]'
            $attrs.AddRange($pre.Attrs)

            $hasSpan = $false
            foreach ($b in $body) { if ($b -match '(?<=^|\s)\.\d+\+\|') { $hasSpan = $true; break } }

            foreach ($t in $pre.Titles) { $res.Add($t) }

            if ($hasSpan) {
                $hdr = $false
                $tblCols = 0
                $flat = ConvertTo-FlatTableLines -BodyLines $body -Attrs $attrs.ToArray() -HasHeader ([ref]$hdr) -ColCount ([ref]$tblCols)
                $hasHeaderAttr = $false
                $hasColsAttr = $false
                foreach ($a in $attrs) {
                    if ($a -match 'options\s*=\s*"[^"]*header') { $hasHeaderAttr = $true }
                    if ($a -match 'cols\s*=') { $hasColsAttr = $true }
                }
                # 1セル1行に展開するため、列数を明示しないと Pandoc が1列と誤認する
                if (-not $hasColsAttr) { $attrs.Add('[cols="' + ((1..$tblCols | ForEach-Object { '1' }) -join ',') + '"]') }
                if ($hdr -and -not $hasHeaderAttr) { $attrs.Add('[options="header"]') }
                foreach ($a in $attrs) { $res.Add($a) }
                $res.Add('|===')
                $res.AddRange($flat)
                $res.Add('|===')
            }
            else {
                foreach ($a in $attrs) { $res.Add($a) }
                $res.Add('|===')
                foreach ($b in $body) { $res.Add($b) }
                $res.Add('|===')
            }
            $i = $j + 1
            continue
        }

        $res.Add($line)
        $i++
    }
    return , $res
}

# ---------------------------------------------------------------------------
# Pandoc 実行
# ---------------------------------------------------------------------------
function Invoke-Pandoc {
    param(
        [string]$Pandoc,
        [string]$InFile,
        [string]$OutFile,
        [int]$TimeoutSec
    )

    $argList = @(
        ('"{0}"' -f $InFile),
        '-f', 'asciidoc',
        '-t', 'gfm',
        '--wrap=none',
        '--shift-heading-level-by=1',
        '--lua-filter', ('"{0}"' -f $luaFilter),
        '-o', ('"{0}"' -f $OutFile)
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Pandoc
    $psi.Arguments = ($argList -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardError = $true
    $psi.RedirectStandardOutput = $true

    $proc = [System.Diagnostics.Process]::Start($psi)
    $errTask = $proc.StandardError.ReadToEndAsync()
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
        try { $proc.Kill() } catch { }
        throw "pandoc がタイムアウトしました(${TimeoutSec}秒)。"
    }
    $proc.WaitForExit()
    $stderr = $errTask.Result
    if ($proc.ExitCode -ne 0) { throw "pandoc が失敗しました(exit=$($proc.ExitCode)): $stderr" }
    if (-not [string]::IsNullOrWhiteSpace($stderr)) { Write-Warning $stderr.Trim() }
}

# ---------------------------------------------------------------------------
# 後処理
# ---------------------------------------------------------------------------
function Convert-PandocMarkdown {
    param(
        [string]$Markdown,
        [string]$Title,
        [string]$FallbackName
    )

    $h1 = $null
    if ($Title -match '^(?<id>\S+)\s+(?<name>.+)$') {
        $h1 = '# {0}（{1}：{2}）' -f $TitlePrefix, $Matches['id'], $Matches['name'].Trim()
    }
    else {
        Write-Warning "タイトルから機能IDと機能名を取得できません: '$Title'"
        $h1 = '# {0}（{1}）' -f $TitlePrefix, $FallbackName
    }

    $out = New-Object 'System.Collections.Generic.List[string]'
    $out.Add($h1)
    $out.Add('')

    $inCode = $false
    $fence = ''
    $expectLang = $false
    $blank = 0
    foreach ($line in ($Markdown -split "`r?`n")) {
        if ($inCode) {
            # Lua フィルタが埋め込んだ言語マーカーをフェンスの言語指定へ戻す
            if ($expectLang) {
                $expectLang = $false
                if ($line -match '^\s*@@adoc2md-lang:(?<lang>[^@]*)@@\s*$') {
                    $out[$out.Count - 1] = $out[$out.Count - 1].TrimEnd() + $Matches['lang']
                    continue
                }
            }
            $out.Add($line)
            if ($line -match '^\s*(?<f>`{3,})\s*$' -and $Matches['f'].Length -ge $fence.Length) { $inCode = $false }
            continue
        }
        if ($line -match '^\s*(?<f>`{3,})') {
            $inCode = $true
            $expectLang = $true
            $fence = $Matches['f']
            $blank = 0
            $out.Add($line)
            continue
        }

        if ($line.Trim() -eq '<!-- -->') { continue }
        # 強制改行 "\" -> 行末スペース2つ
        $line = $line -replace '(?<!\\)\\$', '  '
        # テーブルセルが "-" のみの場合の不要なエスケープ(\-)を戻す
        if ($line.StartsWith('|')) { $line = $line -replace '(?<=\|\s)\\-(?=\s\|)', '-' }
        # 行末に残った改行指示(" +")は後続が無く不要なので除去(見出し・段落末・セル末尾)
        $line = $line -replace '\s\+\s*$', ''
        # セル末尾の改行指示(" +")は後続が無く不要なので除去
        if ($line.StartsWith('|')) { $line = $line -replace '\s\+(?=\s\|(?:\s|$))', '' }
        # テーブルのヘッダ区切り行を "| --- | --- |" 形式に統一
        if ($line -match '^\|(\s*:?-{3,}:?\s*\|)+\s*$') {
            $colCount = ($line.Trim().Trim('|') -split '\|').Count
            $line = '| ' + ((1..$colCount | ForEach-Object { '---' }) -join ' | ') + ' |'
        }

        if ($line.Trim() -eq '') {
            $blank++
            if ($blank -gt 1) { continue }
            $out.Add('')
        }
        else {
            $blank = 0
            $out.Add($line)
        }
    }

    while ($out.Count -gt 0 -and $out[$out.Count - 1] -eq '') { $out.RemoveAt($out.Count - 1) }
    return (($out -join "`n") + "`n")
}

# ---------------------------------------------------------------------------
# 出力ファイル名
# ---------------------------------------------------------------------------
function Get-OutputBaseName {
    # adoc のタイトル("= {機能ID} {機能名}")から "{機能ID}_{機能名}_ソフトウェアフレームワーク機能設計書" を作る。
    # タイトルから取得できない場合は adoc のファイル名(拡張子なし)を使う。
    param(
        [string]$Title,
        [string]$FallbackName
    )

    if ($Title -match '^(?<id>\S+)\s+(?<name>.+)$') {
        $name = ($Matches['name'].Trim() -replace '[\\/:*?"<>|]', '-')
        return ('{0}_{1}_{2}' -f $Matches['id'], $name, $TitlePrefix)
    }
    return $FallbackName
}

# ---------------------------------------------------------------------------
# メイン
# ---------------------------------------------------------------------------
$pandoc = Resolve-Pandoc $PandocPath
if (-not (Test-Path -LiteralPath $SourceDir)) { throw "入力ディレクトリが存在しません: $SourceDir" }
if (-not (Test-Path -LiteralPath $luaFilter)) { throw "Lua フィルタが存在しません: $luaFilter" }

$adocFiles = @(Get-ChildItem -LiteralPath $SourceDir -Filter $Filter -File | Sort-Object Name)
Write-Host ('pandoc : {0}' -f $pandoc)
Write-Host ('入力   : {0}' -f $SourceDir)
Write-Host ('出力   : {0}' -f $OutputDir)
Write-Host ('変換対象: {0} 件' -f $adocFiles.Count)

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

if (-not $SkipImages) {
    $srcImages = Join-Path $SourceDir 'images'
    if (Test-Path -LiteralPath $srcImages) {
        $dstImages = Join-Path $OutputDir 'images'
        New-Item -ItemType Directory -Force -Path $dstImages | Out-Null
        Copy-Item -Path (Join-Path $srcImages '*') -Destination $dstImages -Recurse -Force
        Write-Host ('画像コピー: {0} -> {1}' -f $srcImages, $dstImages)
    }
}

$tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ('adoc2md_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

$ok = 0
$ng = 0
$skip = 0
$seq = 0
try {
    foreach ($file in $adocFiles) {
        $seq++
        try {
            $lines = [System.IO.File]::ReadAllLines($file.FullName, [System.Text.Encoding]::UTF8)

            $pre = ConvertTo-PandocAdocLines -Lines $lines

            $outPath = Join-Path $OutputDir ((Get-OutputBaseName -Title $pre.Title -FallbackName $file.BaseName) + '.md')
            if (-not $Force -and (Test-Path -LiteralPath $outPath) -and ((Get-Item -LiteralPath $outPath).LastWriteTime -ge $file.LastWriteTime)) {
                Write-Host ('スキップ (変換済み): {0}' -f ([System.IO.Path]::GetFileName($outPath)))
                $skip++
                continue
            }

            $tableLines = Convert-AdocTables -Lines $pre.Lines

            $tmpAdoc = Join-Path $tempDir ('{0:000}.adoc' -f $seq)
            $tmpMd = Join-Path $tempDir ('{0:000}.md' -f $seq)
            [System.IO.File]::WriteAllText($tmpAdoc, (($tableLines -join "`n") + "`n"), $Utf8NoBom)

            Invoke-Pandoc -Pandoc $pandoc -InFile $tmpAdoc -OutFile $tmpMd -TimeoutSec $TimeoutSec

            $md = [System.IO.File]::ReadAllText($tmpMd, [System.Text.Encoding]::UTF8)
            $final = Convert-PandocMarkdown -Markdown $md -Title $pre.Title -FallbackName $file.BaseName

            # 出力は CRLF 改行
            $final = $final -replace "`r?`n", "`r`n"
            [System.IO.File]::WriteAllText($outPath, $final, $Utf8NoBom)
            Write-Host ('変換完了: {0}' -f ([System.IO.Path]::GetFileName($outPath)))
            $ok++
        }
        catch {
            Write-Host ('変換失敗: {0} : {1}' -f $file.Name, $_.Exception.Message) -ForegroundColor Red
            $ng++
        }
    }
}
finally {
    if ($KeepTemp) { Write-Host ('作業ファイル: {0}' -f $tempDir) }
    else { Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue }
}

Write-Host ('結果: 成功 {0} / スキップ {1} / 失敗 {2}' -f $ok, $skip, $ng)
if ($ng -gt 0) { exit 1 }
