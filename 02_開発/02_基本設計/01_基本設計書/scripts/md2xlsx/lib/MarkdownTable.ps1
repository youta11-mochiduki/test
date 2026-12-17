function Get-LogicalNameHeaders {
    param([string[]]$Headers, [string]$Context)

    $numbered = @($Headers | Where-Object { $_ -match '^論理名[0-9]+$' })
    if ('論理名' -in $Headers -and -not $numbered.Count) { return '論理名' }
    $expected = @(1..$numbered.Count | ForEach-Object { "論理名$_" })
    if ('論理名' -in $Headers -or $numbered.Count -notin (1..5) -or
        @($expected | Where-Object { $_ -notin $numbered }).Count) {
        throw "Specify 論理名 or consecutive columns 論理名1 through 論理名5: $Context"
    }
    return $expected
}

function Set-LogicalNameRecord {
    param([hashtable]$Record, [string[]]$NameHeaders, [string]$Context)

    if ($NameHeaders[0] -eq '論理名') { return }
    $path = @(foreach ($header in $NameHeaders) { [string]$Record[$header] })
    $depth = $path.Count
    while ($depth -gt 0 -and ($path[$depth - 1] -in @('', '-'))) { $depth-- }
    if ($depth -eq 0) { return }
    if (@($path[0..($depth - 1)] | Where-Object { $_ -in @('', '-') }).Count) {
        throw "Each logical-name path must start at 論理名1 and have no gaps (項番 $($Record['項番'])): $Context"
    }
    $Record['論理名'] = $path[$depth - 1]
    $Record['__LogicalNamePath'] = @($path[0..($depth - 1)])
}

function ConvertFrom-MarkdownCell {
    param([string]$Value)
    return (($Value.Trim() -replace '<br\s*/?>', "`n") -replace '\\_', '_')
}

function ConvertFrom-MarkdownTableLines {
    param([string[]]$Lines)
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($line in $Lines) {
        if ($line -notmatch '^\s*\|.*\|\s*$') { continue }
        $cells = $line.Trim().Trim('|').Split('|') | ForEach-Object { ConvertFrom-MarkdownCell $_ }
        if (($cells -join '') -match '^[-: ]+$') { continue }
        [void]$rows.Add(@($cells))
    }
    # 単項カンマを付けているのは、パイプラインを通して返す際に PowerShell が
    # 単一行の結果をその中身の1つのセル配列に展開してしまうのを防ぐため。
    return ,$rows
}

function Get-JsonFile {
    param([string]$Path, [object]$DefaultValue)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $DefaultValue }
    return Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Get-DocumentMetadata {
    param([string]$Directory)
    $metadataPath = Join-Path $Directory 'document-metadata.json'
    $config = Get-JsonFile $metadataPath ([pscustomobject]@{})
    $revisionHistory = @()
    if ($config.revisionHistory) { $revisionHistory = @($config.revisionHistory) }
    return [pscustomobject]@{
        Config           = $config
        RevisionHistory  = $revisionHistory
        MetadataPath     = $metadataPath
    }
}

function Get-MarkdownTableData {
    <#
        ファイル内で最初に見つかった Markdown のパイプテーブル（見出し行の
        直後に "---" 区切り行が続くもの）を検索し、その見出しとデータ行を
        返す。
    #>
    param([string]$Path, [switch]$AllowMissingTable)
    $lines = @(Get-Content -LiteralPath $Path -Encoding UTF8)

    $headerIndex = -1
    for ($i = 0; $i -lt $lines.Count - 1; $i++) {
        if ($lines[$i] -match '^\s*\|.*\|\s*$' -and $lines[$i + 1] -match '^\s*\|[\s:\-|]+\|\s*$') {
            $headerIndex = $i
            break
        }
    }
    if ($headerIndex -lt 0) {
        if ($AllowMissingTable) { return [pscustomobject]@{ Headers = @(); Rows = @() } }
        throw "Markdown テーブルが見つかりません：$Path"
    }

    $headerCells = $lines[$headerIndex].Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() }

    $dataLines = New-Object System.Collections.Generic.List[string]
    for ($i = $headerIndex + 2; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\s*\|.*\|\s*$') {
            [void]$dataLines.Add($lines[$i])
        } else {
            break
        }
    }

    $rows = ConvertFrom-MarkdownTableLines $dataLines
    return [pscustomobject]@{
        Headers = @($headerCells)
        Rows    = $rows
    }
}
