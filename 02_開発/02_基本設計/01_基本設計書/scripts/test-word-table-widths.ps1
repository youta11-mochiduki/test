$ErrorActionPreference = 'Stop'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'convert-office.ps1'), [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw $errors[0] }
$functions = @('Set-ParagraphAlignment', 'Set-TableColumnWidths', 'Set-FixedTableWidth', 'Set-AdaptiveTableColumnWidths')
foreach ($name in $functions) {
    $definition = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) | Where-Object Name -eq $name
    if (@($definition).Count -ne 1) { throw "Missing or duplicate function: $name" }
    Invoke-Expression $definition.Extent.Text
}

$ns = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
function New-TestTable([string]$rows, [int]$count) {
    $grid = '<w:gridCol w:w="1000"/>' * $count
    $xml = [xml]("<w:document xmlns:w=`"$ns`"><w:body><w:tbl><w:tblPr/><w:tblGrid>$grid</w:tblGrid>$rows</w:tbl></w:body></w:document>")
    return ,$xml
}
function Get-TestNamespace($xml) {
    $manager = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
    $manager.AddNamespace('w', $ns)
    return ,$manager
}
function Get-TestWidths($xml, $manager) {
    return @($xml.SelectNodes('//w:gridCol', $manager) | ForEach-Object { [int]$_.GetAttribute('w', $ns) })
}
$cell = { param($text) "<w:tc><w:tcPr/><w:p><w:r><w:t>$text</w:t></w:r></w:p></w:tc>" }
$header = '<w:tr>' + (& $cell 'No.') + (& $cell 'Short') + (& $cell 'Description') + '</w:tr>'
$long = 'abcdefghij' * 10
$row = '<w:tr>' + (& $cell '1') + (& $cell $long) + "<w:tc><w:tcPr/><w:p><w:r><w:t>abcd</w:t>$('<w:br/><w:t>abcd</w:t>' * 9)</w:r></w:p></w:tc></w:tr>"
$xml = New-TestTable ($header + $row) 3
$manager = Get-TestNamespace $xml
Set-AdaptiveTableColumnWidths $xml $xml.SelectSingleNode('//w:tbl', $manager) $ns $manager 12000
$widths = @(Get-TestWidths $xml $manager)
if ($widths[0] -ne 680 -or ($widths | Measure-Object -Sum).Sum -ne 12000 -or $widths[1] -le $widths[2] -or $widths[2] -lt 680) { throw "Numbered / line-break allocation failed: $widths" }

$merged = '<w:tr><w:tc><w:tcPr><w:gridSpan w:val="2"/></w:tcPr><w:p><w:r><w:t>merged</w:t></w:r></w:p></w:tc>' + (& $cell 'tail') + '</w:tr>'
$offset = '<w:tr><w:trPr><w:gridBefore w:val="1"/></w:trPr>' + (& $cell 'middle') + (& $cell 'end') + '</w:tr>'
$xml = New-TestTable ($header + $merged + $offset) 3
$manager = Get-TestNamespace $xml
Set-AdaptiveTableColumnWidths $xml $xml.SelectSingleNode('//w:tbl', $manager) $ns $manager 12000
$widths = @(Get-TestWidths $xml $manager)
$mergedWidth = [int]$xml.SelectSingleNode('(//w:tr)[2]/w:tc[1]/w:tcPr/w:tcW', $manager).GetAttribute('w', $ns)
$tailWidth = [int]$xml.SelectSingleNode('(//w:tr)[2]/w:tc[2]/w:tcPr/w:tcW', $manager).GetAttribute('w', $ns)
$offsetWidth = [int]$xml.SelectSingleNode('(//w:tr)[3]/w:tc[1]/w:tcPr/w:tcW', $manager).GetAttribute('w', $ns)
if ($mergedWidth -ne ($widths[0] + $widths[1]) -or $tailWidth -ne $widths[2] -or $offsetWidth -ne $widths[1]) { throw 'Merged or offset cell widths are incorrect.' }

$xml = New-TestTable ('<w:tr>' + (& $cell 'Title') + '</w:tr><w:tr>' + (& $cell '') + '</w:tr>') 1
$manager = Get-TestNamespace $xml
Set-AdaptiveTableColumnWidths $xml $xml.SelectSingleNode('//w:tbl', $manager) $ns $manager 12000
if (@(Get-TestWidths $xml $manager)[0] -ne 12000) { throw 'Single-column table is not full width.' }

$xml = New-TestTable ('<w:tr>' + (& $cell 'Title') + (& $cell '') + '</w:tr>') 2
$manager = Get-TestNamespace $xml
Set-AdaptiveTableColumnWidths $xml $xml.SelectSingleNode('//w:tbl', $manager) $ns $manager 12000
$widths = @(Get-TestWidths $xml $manager)
if (($widths | Measure-Object -Sum).Sum -ne 12000 -or $widths[1] -le 0) { throw 'Empty column allocation failed.' }
Write-Output 'Adaptive width fixture tests passed.'
