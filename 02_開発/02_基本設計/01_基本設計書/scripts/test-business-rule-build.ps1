$ErrorActionPreference = 'Stop'
$root = Join-Path ([System.IO.Path]::GetTempPath()) ('word-rule-test-' + [guid]::NewGuid().ToString())
try {
    $selectionRoot = Join-Path $root 'selection'
    $selectionScripts = Join-Path $selectionRoot 'scripts'
    New-Item -ItemType Directory -Path $selectionScripts -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'build-landscape-word-documents.ps1') -Destination $selectionScripts
    [System.IO.File]::WriteAllText((Join-Path $selectionScripts 'convert-office.ps1'), @'
param($SourceDir, $OutputDir, $DocumentPath, $NoClobber)
$DocumentPath
'@)
    foreach ($number in @('07', '26', '99')) {
        $directory = Join-Path $selectionRoot "source\${number}_test"
        if ($number -eq '07') { $directory = Join-Path $directory 'item' }
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $directory 'document-metadata.json'), '{}')
        [System.IO.File]::WriteAllText((Join-Path $directory 'test.md'), '# Test')
    }
    $selectionBuild = Join-Path $selectionScripts 'build-landscape-word-documents.ps1'
    $selected = @(& $selectionBuild)
    if ($selected.Count -ne 2) { throw 'Default Word selection must contain exactly two documents.' }
    foreach ($number in @('07', '26')) {
        if (@($selected | Where-Object { $_ -like "*\${number}_test\*" }).Count -ne 1) {
            throw "Default Word selection is missing document type $number."
        }
    }
    $failed = $false
    try { & $selectionBuild -DocumentNumber '99' } catch {
        if ($_.FullyQualifiedErrorId -notlike '*ParameterArgumentValidationError*') { throw }
        $failed = $true
    }
    if (-not $failed) { throw 'Unsupported document type was selectable for Word output.' }
    $unsupported = Join-Path $selectionRoot 'source\99_test\test.md'
    $unsupportedOutput = Join-Path $root 'unsupported-output'
    $failed = $false
    try {
        & (Join-Path $PSScriptRoot 'convert-office.ps1') -SourceDir (Join-Path $selectionRoot 'source') -OutputDir $unsupportedOutput -DocumentPath $unsupported
    } catch {
        if ($_.Exception.Message -notlike 'Unsupported Word document source:*') { throw }
        $failed = $true
    }
    if (-not $failed -or (Test-Path -LiteralPath $unsupportedOutput)) { throw 'Unsupported source was not rejected before conversion.' }

    $scripts = Join-Path $root 'scripts'
    $source = Join-Path $root 'source\07_rules'
    $output = Join-Path $root 'output'
    New-Item -ItemType Directory -Path $scripts, $source | Out-Null
    foreach ($name in @('build-landscape-word-documents.ps1', 'convert-office.ps1', 'mermaid.lua', 'puppetter-config.json')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $scripts
    }
    foreach ($item in @(@('rule-one', 'alpha'), @('rule-two', 'beta'))) {
        $directory = Join-Path $source $item[0]
        New-Item -ItemType Directory -Path $directory | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $directory 'document-metadata.json'), '{}')
        [System.IO.File]::WriteAllText((Join-Path $directory ($item[1] + '.md')), "# Rule`n`n## Details`n`n### First`n`n1. Numbered one<br/>continued  `n2. Numbered two  `n`n- Bullet one  `n- Bullet two  `n`n#### Item`n`nText.`n`n#### Another item`n`nText.`n`n### Second`n`n#### Reset item`n`nText.`n`n## Next`n`n### Third`n`n#### New chapter item`n`nText.")
    }
    $mobile = Join-Path $root 'source\26_mobile'
    New-Item -ItemType Directory -Path $mobile | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $mobile 'document-metadata.json'), '{}')
    [System.IO.File]::WriteAllText((Join-Path $mobile 'mobile.md'), "# Mobile`n`n## Details`n`n### Section`n`n1. Numbered one<br/>continued  `n2. Numbered two  `n`n- Bullet one  `n- Bullet two  `n`n#### Item`n`n~~~text`n## Not a heading`n### Not a section`n#### Not an item`n~~~")
    $build = Join-Path $scripts 'build-landscape-word-documents.ps1'
    & $build -OutputDir $output
    $alpha = Join-Path $output '07_rules\alpha.docx'
    $beta = Join-Path $output '07_rules\beta.docx'
    $mobileDocx = Join-Path $output '26_mobile\mobile.docx'
    if (-not (Test-Path -LiteralPath $mobileDocx -PathType Leaf)) {
        throw 'Mobile common design document was not generated.'
    }
    if (-not (Test-Path -LiteralPath $alpha -PathType Leaf) -or -not (Test-Path -LiteralPath $beta -PathType Leaf)) {
        throw 'Business-rule documents were not written directly to the output directory.'
    }
    if (@(Get-ChildItem -LiteralPath (Join-Path $output '07_rules') -Directory).Count -ne 0) {
        throw 'Unexpected ID/name directory in business-rule output.'
    }
    $word = New-Object -ComObject Word.Application
    $word.Visible = $false
    $word.DisplayAlerts = 0
    try {
        $document = $word.Documents.Open($alpha, $false, $true)
        try {
            $toc = $document.TablesOfContents.Item(1).Range.Text
            foreach ($item in @(@('1. Details', 2), @('1.1. First', 3), @('1.2. Second', 3), @('2. Next', 2), @('2.1. Third', 3), @('1.1.1. Item', 4), @('1.1.2. Another item', 4), @('1.2.1. Reset item', 4), @('2.1.1. New chapter item', 4))) {
                if ($item[1] -le 3 -and -not $toc.Contains($item[0])) { throw "Heading missing from TOC: $($item[0])" }
                $matching = @($document.Paragraphs | Where-Object { $_.Range.Text.Trim() -eq $item[0] -and $_.OutlineLevel -eq $item[1] })
                if ($matching.Count -ne 1) { throw "Heading is missing or has an incorrect level: $($item[0])" }
            }
            $heading = @($document.Paragraphs | Where-Object { $_.Range.Text.Trim() -eq '1.1. First' -and $_.OutlineLevel -eq 3 })
            if ($heading.Count -ne 1 -or $heading[0].LeftIndent -ne 12) { throw 'Business-rule level 3 heading must have a 12 pt left indent.' }
        } finally { $document.Close(0); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($document) }
        $document = $word.Documents.Open($mobileDocx, $false, $true)
        try {
            $toc = $document.TablesOfContents.Item(1).Range.Text
            foreach ($item in @(@('1. Details', 2), @('1.1. Section', 3), @('1.1.1. Item', 4))) {
                if ($item[1] -le 3 -and -not $toc.Contains($item[0])) { throw "Mobile heading missing from TOC: $($item[0])" }
                if (@($document.Paragraphs | Where-Object { $_.Range.Text.Trim() -eq $item[0] -and $_.OutlineLevel -eq $item[1] }).Count -ne 1) {
                    throw "Mobile heading is missing or has an incorrect level: $($item[0])"
                }
            }
            if (-not $document.Content.Text.Contains('## Not a heading') -or $document.Content.Text.Contains('2. Not a heading')) {
                throw 'Code block was changed by heading numbering.'
            }
            $heading = @($document.Paragraphs | Where-Object { $_.Range.Text.Trim() -eq '1.1. Section' -and $_.OutlineLevel -eq 3 })
            if ($heading.Count -ne 1 -or $heading[0].LeftIndent -ne 12) { throw 'Mobile level 3 heading must have a 12 pt left indent.' }
        } finally { $document.Close(0); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($document) }
        foreach ($path in @($alpha, $mobileDocx)) {
            $document = $word.Documents.Open($path, $false, $true)
            try {
                foreach ($item in @(@("Numbered one$([char]11)continued", 0), @('Numbered two', 1), @('Bullet one', 1), @('Bullet two', 1))) {
                    $matching = @($document.Paragraphs | Where-Object { $_.Range.Text.Trim() -eq $item[0] })
                    if ($matching.Count -ne 1 -or $matching[0].Range.ListFormat.ListType -eq 0 -or
                        $matching[0].SpaceBefore -ne 0 -or $matching[0].SpaceAfter -ne 0 -or
                        $matching[0].SpaceBeforeAuto -ne 0 -or $matching[0].SpaceAfterAuto -ne 0) {
                        throw "Unexpected list formatting in '$path': $($item[0])"
                    }
                    if ($item[1] -eq 1 -and ($matching[0].Range.Text.Contains([string][char]11) -or $matching[0].Range.ComputeStatistics(1) -ne 1)) {
                        throw "Unexpected rendered line in '$path': $($item[0])"
                    }
                }
            } finally { $document.Close(0); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($document) }
        }
    } finally { $word.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($word) }
    $hashes = @((Get-FileHash -LiteralPath $alpha).Hash, (Get-FileHash -LiteralPath $beta).Hash)
    $failed = $false
    try { & $build -DocumentNumber '07' -OutputDir $output } catch {
        if ($_.Exception.Message -notlike '*Output already exists*') { throw }
        $failed = $true
    }
    if (-not $failed) { throw 'Existing outputs were not protected.' }

    $duplicate = Join-Path $source 'rule-three'
    New-Item -ItemType Directory -Path $duplicate | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $duplicate 'document-metadata.json'), '{}')
    [System.IO.File]::WriteAllText((Join-Path $duplicate 'alpha.md'), "# Duplicate`n`n## Details")
    $failed = $false
    try { & $build -DocumentNumber '07' -OutputDir $output -Force } catch {
        if ($_.Exception.Message -notlike '*Multiple documents resolve to the same output*') { throw }
        $failed = $true
    }
    if (-not $failed) { throw 'Duplicate output names were not rejected.' }
    if ((Get-FileHash -LiteralPath $alpha).Hash -ne $hashes[0] -or (Get-FileHash -LiteralPath $beta).Hash -ne $hashes[1]) {
        throw 'Existing documents changed despite the duplicate output error.'
    }
    Write-Output 'Business-rule build tests passed.'
} finally {
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
}
