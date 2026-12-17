[CmdletBinding()]
param(
    [string]$DbmlPath,
    [switch]$Force,
    [switch]$SkipTableDefinitions,
    [switch]$TableDefinitionsOnly,
    [switch]$ErDiagramsOnly,
    [switch]$TableListOnly
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'md2xlsx\lib\ExcelCom.ps1')
. (Join-Path $PSScriptRoot 'md2xlsx\lib\MarkdownTable.ps1')

function Get-SourceDirectory {
    param([string]$Prefix)

    $matches = @(Get-ChildItem -LiteralPath $sourceRoot -Directory |
        Where-Object { $_.Name.StartsWith($Prefix, [System.StringComparison]::Ordinal) })
    if ($matches.Count -ne 1) {
        throw "Expected exactly one source directory starting with '$Prefix'; found $($matches.Count)."
    }
    return $matches[0]
}

function Read-SubjectAreas {
    param([System.IO.DirectoryInfo]$Directory)

    $areas = New-Object 'System.Collections.Generic.List[object]'
    foreach ($file in Get-ChildItem -LiteralPath $Directory.FullName -File -Filter '*.md') {
        foreach ($line in Get-Content -LiteralPath $file.FullName -Encoding UTF8) {
            $cells = @($line.Split('|') | ForEach-Object { $_.Trim() })
            if ($cells.Count -ge 5 -and $cells[2] -match '^SA_\d{2}$' -and
                -not [string]::IsNullOrWhiteSpace($cells[3])) {
                [void]$areas.Add([pscustomobject]@{
                    Id = $cells[2]
                    Name = $cells[3]
                })
            }
        }
    }

    if ($areas.Count -eq 0) {
        throw "No subject areas were found in '$($Directory.FullName)'."
    }
    $duplicates = @($areas | Group-Object Id | Where-Object Count -gt 1)
    if ($duplicates.Count -gt 0) {
        throw "Subject-area IDs must be unique in '$($Directory.FullName)': $($duplicates.Name -join ', ')."
    }
    return ,@($areas | Sort-Object Id)
}

function Read-DomainDefinitions {
    param([System.IO.DirectoryInfo]$Directory)

    $domains = @{}
    $files = @(Get-ChildItem -LiteralPath $Directory.FullName -File -Filter '*.md')
    if ($files.Count -eq 0) {
        throw "No domain definition Markdown files were found in '$($Directory.FullName)'."
    }

    foreach ($file in $files) {
        $table = Get-MarkdownTableData -Path $file.FullName
        $domainIdIndex = [Array]::IndexOf($table.Headers, 'ドメインID')
        $logicalNameIndex = [Array]::IndexOf($table.Headers, '論理名')
        if ($domainIdIndex -lt 0 -or $logicalNameIndex -lt 0) {
            throw "The domain definition table in '$($file.FullName)' must include ドメインID and 論理名 columns."
        }

        foreach ($row in $table.Rows) {
            if ($row.Count -le [Math]::Max($domainIdIndex, $logicalNameIndex)) {
                throw "A domain definition row in '$($file.FullName)' has fewer cells than its header."
            }
            $domainId = [string]$row[$domainIdIndex]
            $logicalName = [string]$row[$logicalNameIndex]
            if ([string]::IsNullOrWhiteSpace($domainId)) { continue }
            if ([string]::IsNullOrWhiteSpace($logicalName)) {
                throw "Domain '$domainId' in '$($file.FullName)' has no logical name."
            }
            if ($domains.ContainsKey($domainId)) {
                throw "Domain ID '$domainId' is duplicated in the domain definition sources."
            }
            $domains[$domainId] = $logicalName
        }
    }

    return $domains
}

function Read-DocumentMetadata {
    param(
        [System.IO.DirectoryInfo]$Directory,
        [string]$ExpectedTitle
    )

    $path = Join-Path $Directory.FullName 'document-metadata.json'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Document metadata was not found: $path"
    }

    $metadata = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
    if ([string]$metadata.documentTitle -ne $ExpectedTitle) {
        throw "Expected documentTitle '$ExpectedTitle' in '$path'."
    }
    foreach ($field in @('documentType', 'documentTitle', 'date', 'organization')) {
        if ([string]::IsNullOrWhiteSpace([string]$metadata.$field)) {
            throw "The '$field' field is required in '$path'."
        }
    }
    if (@($metadata.revisionHistory).Count -eq 0) {
        throw "At least one revisionHistory entry is required in '$path'."
    }

    return $metadata
}

function ConvertFrom-DbmlIdentifier {
    param([string]$Value)

    $identifier = $Value.Trim()
    if (($identifier.StartsWith('"') -and $identifier.EndsWith('"')) -or
        ($identifier.StartsWith('`') -and $identifier.EndsWith('`'))) {
        $identifier = $identifier.Substring(1, $identifier.Length - 2)
    }
    return $identifier
}

function ConvertFrom-DbmlString {
    param([string]$Value)

    return $Value.Replace("\'", "'").Replace('\\', '\')
}

function ConvertFrom-DbmlNote {
    param([string]$Value)

    $fields = [ordered]@{}
    foreach ($match in [regex]::Matches($Value, '(?<key>[A-Za-z][A-Za-z0-9_]*)=(?<value>.*?)(?:;\s*|$)')) {
        $fields[$match.Groups['key'].Value] = ConvertFrom-DbmlString $match.Groups['value'].Value
    }
    return $fields
}

function ConvertFrom-DbmlProperties {
    param([string]$Text)

    $properties = [ordered]@{}
    $pattern = "(?m)^\s*(?<key>[A-Za-z_][A-Za-z0-9_]*)\s*:\s*(?<value>'(?:\\.|[^'])*'|[^,\r\n]+)\s*,?\s*$"
    foreach ($match in [regex]::Matches($Text, $pattern)) {
        $value = $match.Groups['value'].Value.Trim()
        if ($value.StartsWith("'") -and $value.EndsWith("'")) {
            $value = ConvertFrom-DbmlString $value.Substring(1, $value.Length - 2)
        }
        $properties[$match.Groups['key'].Value] = $value
    }
    return $properties
}

function ConvertFrom-DbmlMetadata {
    param([string]$Text)

    $metadata = [ordered]@{}
    $note = Get-DbmlNote -Text $Text
    foreach ($key in $note.Keys) {
        $metadata[$key] = [string]$note[$key]
    }
    $properties = ConvertFrom-DbmlProperties -Text $Text
    foreach ($key in $properties.Keys) {
        $metadata[$key] = [string]$properties[$key]
    }
    return $metadata
}

function Get-DbmlNote {
    param([string]$Text)

    $match = [regex]::Match($Text, "(?i)\bnote:\s*'(?<value>(?:\\.|[^'])*)'")
    if (-not $match.Success) { return [ordered]@{} }
    return ConvertFrom-DbmlNote (ConvertFrom-DbmlString $match.Groups['value'].Value)
}

function Get-DbmlBooleanSetting {
    param(
        [string]$Settings,
        [string]$Name
    )

    return [regex]::IsMatch($Settings, "(?i)(?:^|,)\s*$([regex]::Escape($Name))\s*(?:,|$)")
}

function ConvertFrom-Dbml {
    param([string]$Path)

    $text = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    $tables = New-Object 'System.Collections.Generic.List[object]'
    $referenceDefinitions = New-Object 'System.Collections.Generic.List[object]'
    $inlineRefSetting = '(?i)''(?:\\.|[^''])*''|`[^`]*`|(?:^|,)\s*ref\s*:\s*(?<reference>[^,]*)'
    $identifier = '"[^"]+"|`[^`]+`|[A-Za-z_][A-Za-z0-9_]*'
    $inlineRefTarget = "^\s*(?<direction>[<>-])\s*(?<targetTable>$identifier)\.(?<targetColumn>$identifier)\s*$"
    $springBatchMetadataTableNames = @(
        'batch_job_instance',
        'batch_job_execution',
        'batch_job_execution_params',
        'batch_job_execution_context',
        'batch_step_execution',
        'batch_step_execution_context'
    )
    $tablePattern = '(?ms)^\s*Table\s+(?<name>[^\s\[{]+)\s*(?:\[(?<properties>.*?)\]\s*)?\{(?<body>.*?)^\s*\}'
    foreach ($tableMatch in [regex]::Matches($text, $tablePattern)) {
        $tableName = ConvertFrom-DbmlIdentifier $tableMatch.Groups['name'].Value
        $body = $tableMatch.Groups['body'].Value
        $tableNote = ConvertFrom-DbmlProperties -Text $tableMatch.Groups['properties'].Value
        $tableNoteMatch = [regex]::Match($body, "(?im)^\s*Note:\s*'(?<value>(?:\\.|[^'])*)'")
        if ($tableNoteMatch.Success) {
            $legacyTableNote = ConvertFrom-DbmlNote (
                ConvertFrom-DbmlString $tableNoteMatch.Groups['value'].Value
            )
            foreach ($key in $legacyTableNote.Keys) {
                if (-not $tableNote.Contains($key)) {
                    $tableNote[$key] = [string]$legacyTableNote[$key]
                }
            }
        }
        $columns = New-Object 'System.Collections.Generic.List[object]'
        $columnPattern = '^\s*(?<name>"[^"]+"|`[^`]+`|[A-Za-z_][A-Za-z0-9_]*)\s+(?<type>"[^"]+"|[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?)(?<tail>.*)$'
        $bodyLines = @($body -split "`r?`n")
        for ($lineIndex = 0; $lineIndex -lt $bodyLines.Count; $lineIndex++) {
            $columnMatch = [regex]::Match($bodyLines[$lineIndex], $columnPattern)
            if (-not $columnMatch.Success) { continue }

            $tail = [string]$columnMatch.Groups['tail'].Value
            $settingsBuilder = $null
            $settings = ''
            $settingsStart = $tail.IndexOf('[')
            if ($settingsStart -ge 0) {
                $settingsBuilder = New-Object System.Text.StringBuilder
                [void]$settingsBuilder.Append($tail.Substring($settingsStart + 1))
                while ($settingsBuilder.ToString() -notmatch '\]') {
                    $lineIndex++
                    if ($lineIndex -ge $bodyLines.Count) {
                        throw "Column '$($columnMatch.Groups['name'].Value)' in '$tableName' has an incomplete attribute block."
                    }
                    [void]$settingsBuilder.AppendLine()
                    [void]$settingsBuilder.Append($bodyLines[$lineIndex])
                }
                $settings = [regex]::Replace($settingsBuilder.ToString(), '\].*$', '')
            }

            $columnNote = ConvertFrom-DbmlMetadata -Text $settings
            $isUnique = Get-DbmlBooleanSetting -Settings $settings -Name 'unique'
            if ($columnNote.Contains('unique')) {
                $isUnique = ([string]$columnNote['unique'] -eq 'true')
            }
            $defaultMatch = [regex]::Match($settings, "(?i)\bdefault:\s*(?:'(?<quoted>(?:\\.|[^'])*)'|(?<plain>[^,\]]+))")
            $defaultValue = ''
            if ($defaultMatch.Success) {
                $defaultValue = if ($defaultMatch.Groups['quoted'].Success) {
                    ConvertFrom-DbmlString $defaultMatch.Groups['quoted'].Value
                } else {
                    $defaultMatch.Groups['plain'].Value.Trim()
                }
            }

            $columnName = ConvertFrom-DbmlIdentifier $columnMatch.Groups['name'].Value
            foreach ($settingMatch in [regex]::Matches($settings, $inlineRefSetting)) {
                if (-not $settingMatch.Groups['reference'].Success) { continue }
                $reference = $settingMatch.Groups['reference'].Value
                $targetMatch = [regex]::Match($reference, $inlineRefTarget)
                if (-not $targetMatch.Success) {
                    throw "Invalid inline reference on '$tableName.$columnName': ref: $reference"
                }
                [void]$referenceDefinitions.Add([pscustomobject]@{
                    SourceTable  = $tableName
                    SourceColumn = $columnName
                    Direction    = $targetMatch.Groups['direction'].Value
                    TargetTable  = ConvertFrom-DbmlIdentifier $targetMatch.Groups['targetTable'].Value
                    TargetColumn = ConvertFrom-DbmlIdentifier $targetMatch.Groups['targetColumn'].Value
                })
            }

            [void]$columns.Add([pscustomobject]@{
                Name          = $columnName
                Type          = ConvertFrom-DbmlIdentifier $columnMatch.Groups['type'].Value
                Settings      = $settings
                Note          = $columnNote
                IsPrimaryKey  = (Get-DbmlBooleanSetting -Settings $settings -Name 'pk') -or
                    [regex]::IsMatch($settings, '(?i)(?:^|,)\s*primary\s+key\s*(?:,|$)')
                IsUnique      = $isUnique
                IsNotNull     = [regex]::IsMatch($settings, '(?i)(?:^|,)\s*not\s+null\s*(?:,|$)')
                DefaultValue  = $defaultValue
                IsForeignKey  = $false
            })
        }

        if ($columns.Count -eq 0) {
            throw "No columns were parsed for DBML table '$tableName'."
        }
        if (-not $tableNote.Contains('tableId') -and
            -not $tableNote.Contains('table_id')) {
            throw "Table '$tableName' must include tableId in its Note."
        }
        if (-not $tableNote.Contains('subjectAreaId') -and
            -not $tableNote.Contains('subject_area_id')) {
            throw "Table '$tableName' must include subjectAreaId in its Note."
        }
        $tableType = Get-NoteValue $tableNote 'tableType' (
            Get-NoteValue $tableNote 'table_type' ''
        )
        $expectedPrefix = switch ($tableType) {
            'リソース系' { 'm_' }
            'イベント系' { 't_' }
            default { throw "Table '$tableName' has unsupported tableType '$tableType'." }
        }
        $isSpringBatchMetadataTable = $tableName -in $springBatchMetadataTableNames -and
            $tableType -eq 'イベント系' -and (
                Get-NoteValue $tableNote 'subjectAreaId' (
                    Get-NoteValue $tableNote 'subject_area_id' ''
                )
            ) -eq 'SA_99'
        if (-not $isSpringBatchMetadataTable -and
            -not $tableName.StartsWith($expectedPrefix, [System.StringComparison]::Ordinal)) {
            throw "Table '$tableName' must use the '$expectedPrefix' prefix for tableType '$tableType', except for framework-defined Spring Batch metadata tables."
        }
        [void]$tables.Add([pscustomobject]@{
            Name    = $tableName
            Note    = $tableNote
            Columns = $columns
        })
    }

    if ($tables.Count -eq 0) {
        throw "No DBML tables were found in '$Path'."
    }

    $tableByName = @{}
    foreach ($table in $tables) { $tableByName[$table.Name] = $table }
    $references = New-Object 'System.Collections.Generic.List[object]'
    $referencePattern = '(?m)^\s*Ref:\s*(?<sourceTable>[^.\s]+)\.(?<sourceColumn>[^\s<>]+)\s*(?<direction>[<>-]+)\s*(?<targetTable>[^.\s]+)\.(?<targetColumn>[^\s]+)'
    foreach ($referenceMatch in [regex]::Matches($text, $referencePattern)) {
        [void]$referenceDefinitions.Add([pscustomobject]@{
            SourceTable  = ConvertFrom-DbmlIdentifier $referenceMatch.Groups['sourceTable'].Value
            SourceColumn = ConvertFrom-DbmlIdentifier $referenceMatch.Groups['sourceColumn'].Value
            Direction    = $referenceMatch.Groups['direction'].Value
            TargetTable  = ConvertFrom-DbmlIdentifier $referenceMatch.Groups['targetTable'].Value
            TargetColumn = ConvertFrom-DbmlIdentifier $referenceMatch.Groups['targetColumn'].Value
        })
    }
    foreach ($definition in $referenceDefinitions) {
        $sourceTable = $definition.SourceTable
        $sourceColumn = $definition.SourceColumn
        $targetTable = $definition.TargetTable
        $targetColumn = $definition.TargetColumn
        if ($definition.Direction -eq '<') {
            $swapTable = $sourceTable; $swapColumn = $sourceColumn
            $sourceTable = $targetTable; $sourceColumn = $targetColumn
            $targetTable = $swapTable; $targetColumn = $swapColumn
        }
        if (-not $tableByName.ContainsKey($sourceTable) -or -not $tableByName.ContainsKey($targetTable)) {
            throw "Reference '$sourceTable.$sourceColumn -> $targetTable.$targetColumn' points to an undefined table."
        }
        $sourceField = @($tableByName[$sourceTable].Columns | Where-Object Name -eq $sourceColumn)
        $targetField = @($tableByName[$targetTable].Columns | Where-Object Name -eq $targetColumn)
        if ($sourceField.Count -ne 1 -or $targetField.Count -ne 1) {
            throw "Reference '$sourceTable.$sourceColumn -> $targetTable.$targetColumn' points to an undefined column."
        }
        $sourceField[0].IsForeignKey = $true
        [void]$references.Add([pscustomobject]@{
            SourceTable  = $sourceTable
            SourceColumn = $sourceColumn
            TargetTable  = $targetTable
            TargetColumn = $targetColumn
        })
    }

    return [pscustomobject]@{ Tables = $tables; References = $references }
}

function Get-NoteValue {
    param(
        $Note,
        [string]$Key,
        [string]$Default = ''
    )

    if ($Note.Contains($Key) -and -not [string]::IsNullOrWhiteSpace([string]$Note[$Key])) {
        return [string]$Note[$Key]
    }
    return $Default
}

function Get-ModelValue {
    param(
        $Metadata,
        [string]$CamelCaseKey,
        [string]$SnakeCaseKey,
        [string]$Default = ''
    )

    $value = Get-NoteValue -Note $Metadata -Key $CamelCaseKey -Default ''
    if (-not [string]::IsNullOrWhiteSpace($value)) {
        return $value
    }
    return Get-NoteValue -Note $Metadata -Key $SnakeCaseKey -Default $Default
}

function ConvertTo-LogicalType {
    param([string]$PhysicalType)

    $baseType = ($PhysicalType -replace '\(.*\)$', '').ToLowerInvariant()
    switch -Regex ($baseType) {
        '^(varchar|char|text|string|uuid)$' { return '文字列' }
        '^(smallint|integer|int|bigint|numeric|decimal|number|serial|bigserial)$' { return '数値' }
        '^(boolean|bool)$' { return '真偽値' }
        '^(date)$' { return '日付' }
        '^(timestamp|datetime|timestamptz)$' { return '日時' }
        default { return $PhysicalType }
    }
}

function Get-ColumnLength {
    param([string]$PhysicalType)

    $match = [regex]::Match($PhysicalType, '\((?<length>[^)]+)\)')
    if ($match.Success) { return $match.Groups['length'].Value }
    return '-'
}

function Get-FieldValue {
    param(
        $Column,
        [string]$Key,
        [string]$Fallback
    )

    return Get-NoteValue -Note $Column.Note -Key $Key -Default $Fallback
}

function ConvertTo-TableListRow {
    param(
        $Table,
        [int]$Number
    )

    return ,([string[]]@(
        [string]$Number,
        (Get-ModelValue $Table.Note 'subjectAreaId' 'subject_area_id' 'TBD'),
        (Get-ModelValue $Table.Note 'tableId' 'table_id' 'TBD'),
        (Get-ModelValue $Table.Note 'logicalName' 'logical_name' ''),
        $Table.Name,
        (Get-ModelValue $Table.Note 'tableType' 'table_type' '未定'),
        (Get-NoteValue $Table.Note 'description' ''),
        (Get-ModelValue $Table.Note 'initialRecord' 'initial_record' ''),
        (Get-ModelValue $Table.Note 'retention' 'retention_period' ''),
        (Get-ModelValue $Table.Note 'deleteCondition' 'deletion_condition' '')
    ))
}

function ConvertTo-RevisionRows {
    param(
        $RevisionHistory,
        [string[]]$ColumnOrder
    )

    $rows = New-Object 'System.Collections.Generic.List[object]'
    foreach ($revision in $RevisionHistory) {
        $row = New-Object 'System.Collections.Generic.List[string]'
        foreach ($field in $ColumnOrder) {
            if (-not $revision.PSObject.Properties[$field]) {
                throw "Revision history entry is missing the '$field' field."
            }
            [void]$row.Add([string]$revision.$field)
        }
        [void]$rows.Add($row.ToArray())
    }
    return ,$rows
}

function Set-CoverMetadata {
    param(
        $Worksheet,
        $Metadata,
        [string]$Subtitle
    )

    $latestRevision = @($Metadata.revisionHistory)[-1]
    $values = @{}
    foreach ($property in $Metadata.PSObject.Properties) {
        if ($property.Name -eq 'revisionHistory') { continue }
        if ($null -eq $property.Value -or $property.Value -is [string] -or $property.Value.GetType().IsValueType) {
            $values[$property.Name] = [string]$property.Value
        }
    }
    $values['documentSubtitle'] = $Subtitle
    $values['documentSubTitle'] = $Subtitle
    $values['version'] = [string]$latestRevision.version

    $pattern = '[\{\uFF5B](?<key>[A-Za-z][A-Za-z0-9_]*)[\}\uFF5D]'
    $used = $Worksheet.UsedRange
    $lastRow = $used.Row + $used.Rows.Count - 1
    $lastColumn = $used.Column + $used.Columns.Count - 1
    for ($row = $used.Row; $row -le $lastRow; $row++) {
        for ($column = $used.Column; $column -le $lastColumn; $column++) {
            $cell = $Worksheet.Cells($row, $column)
            if ($null -eq $cell.Value2) { continue }
            $text = [string]$cell.Value2
            foreach ($match in [regex]::Matches($text, $pattern)) {
                $key = $match.Groups['key'].Value
                if (-not $values.ContainsKey($key)) {
                    throw "No metadata value is defined for cover placeholder '$key'."
                }
                $text = $text.Replace($match.Value, [string]$values[$key])
            }
            $cell.NumberFormat = '@'
            $cell.Value2 = $text
        }
    }
}

function Set-WorkbookMetadata {
    param(
        $Workbook,
        $Metadata,
        [string]$Subtitle
    )

    if ($Workbook.Worksheets.Count -lt 2) {
        throw 'The common workbook must include cover and revision-history worksheets.'
    }
    $revisionHistory = @($Metadata.revisionHistory)
    $latestRevision = $revisionHistory[-1]
    $headerBandLabels = @{
        '作成者' = [string]$latestRevision.author
        '作成日' = [string]$Metadata.date
        '更新者' = [string]$latestRevision.author
        '更新日' = [string]$Metadata.date
    }
    $revisionConfig = Get-Content -LiteralPath $conversionConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $revisionRows = ConvertTo-RevisionRows -RevisionHistory $revisionHistory -ColumnOrder @($revisionConfig.revisionHistoryColumnOrder)
    $cover = $Workbook.Worksheets.Item(1)
    $revisionSheet = $Workbook.Worksheets.Item(2)
    Set-CoverMetadata -Worksheet $cover -Metadata $Metadata -Subtitle $Subtitle
    Set-HeaderBandValues -Worksheet $revisionSheet -LabelValueMap $headerBandLabels
    $historyHeaders = @($revisionConfig.revisionHistoryHeaders)
    $historyHeaderRow = Find-HeaderRowNumber -Worksheet $revisionSheet -Headers $historyHeaders
    $historyColumnMap = Get-HeaderColumnMap -Worksheet $revisionSheet -HeaderRow $historyHeaderRow -Headers $historyHeaders
    $historyStartRow = Get-DataStartRow -Worksheet $revisionSheet -HeaderRow $historyHeaderRow -ColumnMap $historyColumnMap
    Set-BodyTableData -Worksheet $revisionSheet -DataStartRow $historyStartRow -ColumnMap $historyColumnMap -Headers $historyHeaders -Rows $revisionRows
}

function Open-CommonWorkbook {
    param(
        $Excel,
        $Metadata,
        [string]$Subtitle,
        [string]$TemporaryPath
    )

    Copy-Item -LiteralPath $commonWorkbookPath -Destination $TemporaryPath | Out-Null
    if (-not (Test-Path -LiteralPath $TemporaryPath -PathType Leaf)) {
        throw "The common workbook copy was not created: $TemporaryPath"
    }
    $workbook = $Excel.Workbooks.Open($TemporaryPath, 0, $false)
    if ($null -eq $workbook) {
        throw "Excel did not open the common workbook copy: $TemporaryPath"
    }
    Set-WorkbookMetadata -Workbook $workbook -Metadata $Metadata -Subtitle $Subtitle | Out-Null
    return ,$workbook
}

function Get-WorksheetByName {
    param(
        $Workbook,
        [string]$Name
    )

    if ($null -eq $Workbook) { throw "Workbook is null while looking for worksheet '$Name'." }
    if ([string]::IsNullOrWhiteSpace($Name)) { throw 'Worksheet name cannot be empty.' }
    for ($index = 1; $index -le $Workbook.Worksheets.Count; $index++) {
        $worksheet = $Workbook.Worksheets.Item($index)
        if ([string]$worksheet.Name -eq $Name) { return ,$worksheet }
    }
    throw "Worksheet '$Name' was not found in workbook '$($Workbook.Name)'."
}

function New-TableListWorkbook {
    param(
        $Excel,
        $Model,
        $Metadata,
        [string]$TemplatePath,
        [string]$TemporaryPath,
        [string]$OutputPath
    )

    $workbook = $null
    $sourceWorkbook = $null
    try {
        Write-Verbose 'Opening common ER workbook.'
        $workbook = Open-CommonWorkbook -Excel $Excel -Metadata $Metadata -Subtitle ([string]$Metadata.documentSubtitle) -TemporaryPath $TemporaryPath
        Write-Verbose "Opening ER template '$TemplatePath'."
        $sourceWorkbook = $Excel.Workbooks.Open($TemplatePath, 0, $true)
        $templateSheet = Get-WorksheetByName -Workbook $sourceWorkbook -Name ([string]$Metadata.documentTitle)
        $afterSheet = $workbook.Worksheets.Item($workbook.Worksheets.Count)
        $templateSheet.Copy([System.Type]::Missing, $afterSheet)
        $bodySheet = Get-WorksheetByName -Workbook $workbook -Name ([string]$Metadata.documentTitle)
        $sourceWorkbook.Close($false)
        $sourceWorkbook = $null

        $revision = @($Metadata.revisionHistory)[-1]
        Set-HeaderBandValues -Worksheet $bodySheet -LabelValueMap @{
            '作成者' = [string]$revision.author
            '作成日' = [string]$Metadata.date
            '更新者' = [string]$revision.author
            '更新日' = [string]$Metadata.date
        }
        $headers = @('No', 'サブジェクトエリアID', 'テーブルID', 'テーブル論理名', 'テーブル物理名', '種別', '説明', '初期レコード有無', '保存期間', 'データ削除条件')
        $headerRow = Find-HeaderRowNumber -Worksheet $bodySheet -Headers $headers
        $columnMap = Get-HeaderColumnMap -Worksheet $bodySheet -HeaderRow $headerRow -Headers $headers
        $dataStartRow = Get-DataStartRow -Worksheet $bodySheet -HeaderRow $headerRow -ColumnMap $columnMap
        $listTables = @($Model.Tables | Sort-Object {
            Get-ModelValue $_.Note 'tableId' 'table_id' $_.Name
        })
        $rows = New-Object 'System.Collections.Generic.List[object]'
        for ($index = 0; $index -lt $listTables.Count; $index++) {
            [void]$rows.Add((ConvertTo-TableListRow -Table $listTables[$index] -Number ($index + 1)))
        }
        Set-BodyTableData -Worksheet $bodySheet -DataStartRow $dataStartRow -ColumnMap $columnMap -Headers $headers -Rows $rows
        $exclude = @(for ($field = 0; $field -lt $headers.Count; $field++) {
            $col = $columnMap[$headers[$field]].StartCol
            $blanks = @(for ($index = 0; $index -lt $rows.Count; $index++) {
                if (-not $rows[$index][$field]) { $bodySheet.Cells($dataStartRow + $index, $col).Address() }
            })
            if ($blanks.Count) {
                Set-MissingExcelContent $bodySheet $DbmlPath $headers[$field] $blanks
                $headers[$field]
            }
        })
        Merge-VerticalRepeatedCells -Worksheet $bodySheet -DataStartRow $dataStartRow -Headers $headers -ColumnMap $columnMap -Rows $rows -ExcludeHeaders $exclude
        Set-ListPrintArea -Worksheet $bodySheet -LastColumn 'BQ' -DataStartRow $dataStartRow -RowCount $rows.Count
        $workbook.Save()
        $workbook.Close($false)
        $workbook = $null
        Move-Item -LiteralPath $TemporaryPath -Destination $OutputPath -Force
    } finally {
        if ($sourceWorkbook) { $sourceWorkbook.Close($false) }
        if ($workbook) { $workbook.Close($false) }
    }
}

function New-ErWorkbook {
    param(
        $Excel,
        $Metadata,
        [string]$TemplatePath,
        [string]$TemporaryPath,
        [string]$OutputPath,
        [string]$LogicalDiagramPath,
        [string]$PhysicalDiagramPath
    )

    $workbook = $null
    $sourceWorkbook = $null
    try {
        $workbook = Open-CommonWorkbook -Excel $Excel -Metadata $Metadata -Subtitle ([string]$Metadata.documentSubtitle) -TemporaryPath $TemporaryPath
        $sourceWorkbook = $Excel.Workbooks.Open($TemplatePath, 0, $true)
        $revision = @($Metadata.revisionHistory)[-1]
        foreach ($diagram in @(
            [pscustomobject]@{
                TemplateName = 'ER図（論理）'
                OutputName = 'ER図（論理）'
                Path = $LogicalDiagramPath
            },
            [pscustomobject]@{
                TemplateName = 'ER図（物理）'
                OutputName = 'ER図（物理）'
                Path = $PhysicalDiagramPath
            }
        )) {
            Write-Verbose "Adding ER sheet '$($diagram.OutputName)'."
            $templateSheet = Get-WorksheetByName -Workbook $sourceWorkbook -Name $diagram.TemplateName
            $lastSheet = $workbook.Worksheets.Item($workbook.Worksheets.Count)
            [void]$templateSheet.Copy([System.Type]::Missing, $lastSheet)
            $sheet = $workbook.Worksheets.Item($workbook.Worksheets.Count)
            $sheet.Name = $diagram.OutputName
            Write-Verbose "Setting header values on '$($diagram.OutputName)'."
            Set-HeaderBandValues -Worksheet $sheet -LabelValueMap @{
                '作成者' = [string]$revision.author
                '作成日' = [string]$Metadata.date
                '更新者' = [string]$revision.author
                '更新日' = [string]$Metadata.date
            }
            $printAreaAddress = $sheet.PageSetup.PrintArea
            if ([string]::IsNullOrWhiteSpace($printAreaAddress)) {
                throw "Print area is missing from the ER template sheet '$($diagram.TemplateName)'."
            }
            $printArea = $sheet.Range($printAreaAddress)
            if ($printArea.Areas.Count -ne 1 -or $printArea.Row -ne 1 -or $printArea.Column -ne 1 -or $printArea.Rows.Count -lt 7) {
                throw "The ER template sheet '$($diagram.TemplateName)' needs one print area starting at A1 and extending through at least row 7."
            }
            $frame = $sheet.Range('A7').MergeArea
            $frameRows = $frame.Rows.Count
            $frameColumns = $frame.Columns.Count
            if ($frameRows -lt 3 -or $frameColumns -lt 3 -or
                ($frame.Row + $frameRows - 1) -gt $printArea.Rows.Count -or
                ($frame.Column + $frameColumns - 1) -gt $printArea.Columns.Count) {
                throw "The merged ER frame containing A7 must fit inside the print area and allow a one-cell margin on '$($diagram.TemplateName)'."
            }
            $firstCell = $frame.Cells.Item(2, 2).Address()
            $lastCell = $frame.Cells.Item($frameRows - 1, $frameColumns - 1).Address()
            $imageArea = $sheet.Range("${firstCell}:$lastCell")
            $imageLeft = [double]$imageArea.Left
            $imageTop = [double]$imageArea.Top
            $imageWidth = [double]$imageArea.Width
            $imageHeight = [double]$imageArea.Height
            $svg = [xml](Get-Content -LiteralPath $diagram.Path -Raw -Encoding UTF8)
            $svgWidth = [double]::Parse($svg.DocumentElement.GetAttribute('width'), [Globalization.CultureInfo]::InvariantCulture)
            $svgHeight = [double]::Parse($svg.DocumentElement.GetAttribute('height'), [Globalization.CultureInfo]::InvariantCulture)
            if ($svgWidth -le 0 -or $svgHeight -le 0) {
                throw "Invalid SVG dimensions: $($diagram.Path)"
            }
            $imageRatio = $svgWidth / $svgHeight
            $targetRatio = $imageWidth / $imageHeight
            if ($imageRatio -gt $targetRatio) {
                $targetWidth = $imageWidth
                $targetHeight = $imageWidth / $imageRatio
            } else {
                $targetHeight = $imageHeight
                $targetWidth = $imageHeight * $imageRatio
            }
            $targetLeft = $imageLeft + (($imageWidth - $targetWidth) / 2)
            $targetTop = $imageTop + (($imageHeight - $targetHeight) / 2)
            $sheet.Shapes.AddPicture(
                $diagram.Path,
                0,
                -1,
                $targetLeft,
                $targetTop,
                $targetWidth,
                $targetHeight
            ) | Out-Null
            Write-Verbose "Picture added to '$($diagram.OutputName)'."
        }
        Write-Verbose 'Saving ER workbook.'
        $sourceWorkbook.Close($false)
        $sourceWorkbook = $null
        $workbook.Save()
        $workbook.Close($false)
        $workbook = $null
        Move-Item -LiteralPath $TemporaryPath -Destination $OutputPath -Force
    } catch {
        $buildError = $_
        if ($null -ne $sourceWorkbook) {
            try {
                $sourceWorkbook.Close($false)
            } catch {
                Write-Warning "Failed to close the ER template workbook after an error: $($_.Exception.Message)"
            }
        }
        if ($null -ne $workbook) {
            try {
                $workbook.Close($false)
            } catch {
                Write-Warning "Failed to close the ER workbook after an error: $($_.Exception.Message)"
            }
        }
        throw $buildError
    } finally {
        if ($sourceWorkbook) { $sourceWorkbook.Close($false) }
    }
}

function Set-TemplateRowValues {
    param(
        $Worksheet,
        [int]$RowNumber,
        [int[]]$ColumnIndexes,
        $Values
    )

    $matrix = [System.Array]::CreateInstance([object], @(1, 93))
    for ($column = 0; $column -lt 93; $column++) {
        $matrix.SetValue('', 0, $column)
    }
    for ($index = 0; $index -lt $ColumnIndexes.Count; $index++) {
        $matrix.SetValue([string]$Values[$index], 0, $ColumnIndexes[$index] - 1)
    }
    $rowRange = $Worksheet.Range($Worksheet.Cells($RowNumber, 1), $Worksheet.Cells($RowNumber, 93))
    $rowRange.NumberFormat = '@'
    $arguments = [object[]]::new(1)
    $arguments[0] = $matrix
    $rowRange.GetType().InvokeMember(
        'Value2',
        [System.Reflection.BindingFlags]::SetProperty,
        [type]$null,
        $rowRange,
        $arguments
    ) | Out-Null
}

function Set-MergedRowHeight {
    param(
        $Worksheet,
        [int]$RowNumber,
        [int[]]$AnchorColumns,
        [double]$MinimumHeight = 30
    )

    $mergedRanges = New-Object 'System.Collections.Generic.List[object]'
    $savedWidths = @{}
    foreach ($anchorColumn in $AnchorColumns) {
        $cell = $Worksheet.Cells($RowNumber, $anchorColumn)
        $area = $cell.MergeArea
        $startColumn = [int]$area.Column
        $endColumn = $startColumn + [int]$area.Columns.Count - 1
        $totalWidth = 0
        for ($column = $startColumn; $column -le $endColumn; $column++) {
            $totalWidth += [double]$Worksheet.Columns($column).ColumnWidth
        }
        [void]$mergedRanges.Add([pscustomobject]@{
            StartColumn = $startColumn
            EndColumn = $endColumn
            EndRow = [int]$area.Row + [int]$area.Rows.Count - 1
        })
        if ($endColumn -gt $startColumn) {
            if (-not $savedWidths.ContainsKey($startColumn)) {
                $savedWidths[$startColumn] = [double]$Worksheet.Columns($startColumn).ColumnWidth
            }
            $area.UnMerge()
            $Worksheet.Columns($startColumn).ColumnWidth = $totalWidth
        }
        $Worksheet.Cells($RowNumber, $startColumn).WrapText = $true
    }

    $rowHeight = $MinimumHeight
    try {
        $fitRange = $Worksheet.Range(
            $Worksheet.Cells($RowNumber, 1),
            $Worksheet.Cells($RowNumber, 93)
        )
        $fitRange.Rows.AutoFit() | Out-Null
        $remainingHeight = 0
        $lastMergedRow = ($mergedRanges | Measure-Object -Property EndRow -Maximum).Maximum
        for ($row = $RowNumber + 1; $row -le $lastMergedRow; $row++) {
            $remainingHeight += [double]$Worksheet.Rows($row).RowHeight
        }
        $rowHeight = [Math]::Max([double]$Worksheet.Rows($RowNumber).RowHeight - $remainingHeight, $MinimumHeight)
    } finally {
        foreach ($startColumn in $savedWidths.Keys) {
            $Worksheet.Columns([int]$startColumn).ColumnWidth = $savedWidths[$startColumn]
        }
        foreach ($range in $mergedRanges) {
            if ($range.EndColumn -gt $range.StartColumn) {
                $Worksheet.Range(
                    $Worksheet.Cells($RowNumber, $range.StartColumn),
                    $Worksheet.Cells($range.EndRow, $range.EndColumn)
                ).Merge() | Out-Null
            }
        }
    }
    $Worksheet.Rows($RowNumber).RowHeight = $rowHeight
}

function New-TableDefinitionIndexWorksheet {
    param(
        $Workbook,
        $Tables,
        $TemplateSheet,
        $Metadata
    )

    $revisionSheet = $Workbook.Worksheets.Item(2)
    [void]$TemplateSheet.Copy([System.Type]::Missing, $revisionSheet)
    $sheet = Get-WorksheetByName -Workbook $Workbook -Name $TemplateSheet.Name
    $revision = @($Metadata.revisionHistory)[-1]
    Set-HeaderBandValues -Worksheet $sheet -LabelValueMap @{
        '作成者' = [string]$revision.author
        '作成日' = [string]$Metadata.date
        '更新者' = [string]$revision.author
        '更新日' = [string]$Metadata.date
    }
    $headers = @('No', 'サブジェクトエリアID', 'テーブルID', 'テーブル論理名', 'テーブル物理名')
    $headerRow = Find-HeaderRowNumber -Worksheet $sheet -Headers $headers
    $columnMap = Get-HeaderColumnMap -Worksheet $sheet -HeaderRow $headerRow -Headers $headers
    $dataStartRow = Get-DataStartRow -Worksheet $sheet -HeaderRow $headerRow -ColumnMap $columnMap
    $rows = New-Object 'System.Collections.Generic.List[object]'
    for ($index = 0; $index -lt $Tables.Count; $index++) {
        $table = $Tables[$index]
        [void]$rows.Add([string[]]@(
            [string]($index + 1),
            (Get-ModelValue $table.Note 'subjectAreaId' 'subject_area_id' 'TBD'),
            (Get-ModelValue $table.Note 'tableId' 'table_id' 'TBD'),
            (Get-ModelValue $table.Note 'logicalName' 'logical_name' ''),
            $table.Name
        ))
    }
    Set-BodyTableData -Worksheet $sheet -DataStartRow $dataStartRow -ColumnMap $columnMap -Headers $headers -Rows $rows
    $logicalColumn = $columnMap['テーブル論理名'].StartCol
    $blanks = @(for ($index = 0; $index -lt $rows.Count; $index++) {
        if (-not $rows[$index][3]) { $sheet.Cells($dataStartRow + $index, $logicalColumn).Address() }
    })
    if ($blanks.Count) {
        Set-MissingExcelContent $sheet $DbmlPath 'テーブル論理名' $blanks
    }

    $tableIdColumn = $columnMap['テーブルID'].StartCol
    for ($index = 0; $index -lt $rows.Count; $index++) {
        $cell = $sheet.Cells($dataStartRow + $index, $tableIdColumn)
        $tableId = [string]$cell.Value2
        $fontSize = $cell.Font.Size
        $sheet.Hyperlinks.Add(
            $cell,
            '',
            ("'{0}'!AI1" -f $tableId),
            '',
            $tableId
        ) | Out-Null
        $cell.Font.Size = $fontSize
    }
}

function Add-TableDefinitionWorksheet {
    param(
        $Workbook,
        $TemplateSheet,
        $Model,
        $Table,
        $Metadata,
        $SubjectAreas,
        $DomainNames
    )

    $tableId = Get-ModelValue $Table.Note 'tableId' 'table_id' 'TBD'
    if ($tableId -notmatch '^[A-Za-z0-9_]{1,31}$') {
        throw "Table '$($Table.Name)' has an invalid Excel worksheet name '$tableId'."
    }
    $lastSheet = $Workbook.Worksheets.Item($Workbook.Worksheets.Count)
    [void]$TemplateSheet.Copy([System.Type]::Missing, $lastSheet)
    $sheet = $Workbook.Worksheets.Item($Workbook.Worksheets.Count)
    $sheet.Name = $tableId
    $revision = @($Metadata.revisionHistory)[-1]
    Set-HeaderBandValues -Worksheet $sheet -LabelValueMap @{
        '作成者' = [string]$revision.author
        '作成日' = [string]$Metadata.date
        '更新者' = [string]$revision.author
        '更新日' = [string]$Metadata.date
    }
    $subjectAreaId = Get-ModelValue $Table.Note 'subjectAreaId' 'subject_area_id' 'TBD'
    $subjectArea = @($SubjectAreas | Where-Object Id -eq $subjectAreaId)
    if ($subjectArea.Count -ne 1) {
        throw "Table '$($Table.Name)' refers to unknown subject area '$subjectAreaId'."
    }
    $sheet.Range('K4').Value2 = $tableId
    $sheet.Range('K5').Value2 = $subjectAreaId
    $sheet.Range('K6').Value2 = [string]$subjectArea[0].Name
    $sheet.Range('K7').Value2 = Get-ModelValue $Table.Note 'tableType' 'table_type' '未定'
    $tableLogicalName = Get-ModelValue $Table.Note 'logicalName' 'logical_name' ''
    $sheet.Range('K8').Value2 = $tableLogicalName
    $sheet.Range('K9').Value2 = $Table.Name
    $tableDescription = Get-NoteValue $Table.Note 'description' ''
    $sheet.Range('K10').Value2 = $tableDescription
    if (-not $tableLogicalName) { Set-MissingExcelContent $sheet $DbmlPath "$tableId / テーブル論理名" @('K8') }
    if (-not $tableDescription) { Set-MissingExcelContent $sheet $DbmlPath "$tableId / 説明" @('K10') }
    if ($tableDescription.Length -gt 100) {
        Set-MergedRowHeight -Worksheet $sheet -RowNumber 10 -AnchorColumns @(11) -MinimumHeight 13.5
    }

    $itemHeader = $sheet.Range('A12').MergeArea
    $firstDataRow = $itemHeader.Row + $itemHeader.Rows.Count
    $templateRow = $sheet.Range($sheet.Cells($firstDataRow, 1), $sheet.Cells($firstDataRow, 93))
    for ($rowNumber = $firstDataRow + 1; $rowNumber -lt $firstDataRow + $Table.Columns.Count; $rowNumber++) {
        $destinationRow = $sheet.Range($sheet.Cells($rowNumber, 1), $sheet.Cells($rowNumber, 93))
        [void]$templateRow.Copy($destinationRow)
    }
    $columns = @(1, 3, 11, 19, 21, 23, 25, 31, 37, 43, 49, 52, 55, 58, 61, 66, 71, 76, 78, 80, 85)
    for ($index = 0; $index -lt $Table.Columns.Count; $index++) {
        $column = $Table.Columns[$index]
        $rowNumber = $firstDataRow + $index

        $references = @($Model.References | Where-Object {
            $_.SourceTable -eq $Table.Name -and $_.SourceColumn -eq $column.Name
        })
        if ($references.Count -gt 1) {
            throw "Column '$($Table.Name).$($column.Name)' has multiple references that cannot be represented in the table-definition template."
        }
        $parentLogicalTable = '-'
        $parentPhysicalTable = '-'
        $parentLogicalColumn = '-'
        $parentPhysicalColumn = '-'
        if ($references.Count -eq 1) {
            $reference = $references[0]
            $parentTable = @($Model.Tables | Where-Object Name -eq $reference.TargetTable)[0]
            $parentColumn = @($parentTable.Columns | Where-Object Name -eq $reference.TargetColumn)[0]
            $parentLogicalTable = Get-ModelValue $parentTable.Note 'logicalName' 'logical_name' $parentTable.Name
            $parentPhysicalTable = $parentTable.Name
            $parentLogicalColumn = Get-FieldValue $parentColumn 'logicalName' (
                Get-FieldValue $parentColumn 'logical_name' $parentColumn.Name
            )
            $parentPhysicalColumn = $parentColumn.Name
        }

        $domainId = Get-FieldValue $column 'domainId' (Get-FieldValue $column 'domain_id' '')
        $domainName = if ([string]::IsNullOrWhiteSpace($domainId)) {
            '-'
        } elseif ($DomainNames.ContainsKey($domainId)) {
            [string]$DomainNames[$domainId]
        } else {
            'ドメイン定義書で未定義'
        }
        $remarks = Get-FieldValue $column 'remarks' ''
        $description = Get-FieldValue $column 'description' ''
        $operation = Get-FieldValue $column 'operation' '-'
        if (-not [string]::IsNullOrWhiteSpace($remarks)) {
            $description = if ([string]::IsNullOrWhiteSpace($description)) {
                '備考：' + $remarks
            } else {
                $description + "`r`n備考：" + $remarks
            }
        }
        $values = @(
            [string]($index + 1),
            (Get-FieldValue $column 'logicalName' (Get-FieldValue $column 'logical_name' '')),
            $column.Name,
            $(if ($column.IsPrimaryKey) { '〇' } else { '-' }),
            $(if ((Get-FieldValue $column 'alternateKey' '') -eq 'true') { '〇' } else { '-' }),
            $(if ($column.IsForeignKey) { '〇' } else { '-' }),
            $parentLogicalTable,
            $parentPhysicalTable,
            $parentLogicalColumn,
            $parentPhysicalColumn,
            (Get-FieldValue $column 'logicalType' (Get-FieldValue $column 'logical_type' (ConvertTo-LogicalType $column.Type))),
            (Get-FieldValue $column 'length' (Get-ColumnLength $column.Type)),
            ($column.Type -replace '\([^)]*\)$', ''),
            (Get-FieldValue $column 'physical_length' (Get-ColumnLength $column.Type)),
            $domainId,
            $domainName,
            $(if ($column.DefaultValue) { $column.DefaultValue } else { '-' }),
            $(if ($column.IsUnique) { '〇' } else { '-' }),
            $(if ($column.IsNotNull) { '〇' } else { '-' }),
            $operation,
            $description
        )
        Set-TemplateRowValues -Worksheet $sheet -RowNumber $rowNumber -ColumnIndexes $columns -Values $values
        if (-not $values[1]) { Set-MissingExcelContent $sheet $DbmlPath "$tableId / $($column.Name) / 論理名" @("C$rowNumber") }
        if (-not $description) {
            $address = $sheet.Cells($rowNumber, 85).Address()
            Set-MissingExcelContent $sheet $DbmlPath "$tableId / $($column.Name) / 説明" @($address)
        }
        $wrapColumns = @(
            if ($operation -ne '-') { 80 }
            if ($description.Length -gt 60) { 85 }
        )
        if ($wrapColumns.Count -gt 0) {
            Set-MergedRowHeight -Worksheet $sheet -RowNumber $rowNumber -AnchorColumns $wrapColumns
        } else {
            $sheet.Rows($rowNumber).RowHeight = [Math]::Max([double]$sheet.Rows($rowNumber).RowHeight, 30)
        }
    }

    $lastDataRow = $firstDataRow + $Table.Columns.Count - 1
    $usedLastRow = $sheet.UsedRange.Row + $sheet.UsedRange.Rows.Count - 1
    if ($lastDataRow -lt $usedLastRow) {
        $sheet.Rows("$($lastDataRow + 1):$usedLastRow").Delete() | Out-Null
    }
}

function New-TableDefinitionWorkbook {
    param(
        $Excel,
        $Model,
        $Metadata,
        $SubjectAreas,
        $DomainNames,
        [string]$TemplatePath,
        [string]$TemporaryPath,
        [string]$OutputPath
    )

    $workbook = $null
    $sourceWorkbook = $null
    try {
        $workbook = Open-CommonWorkbook -Excel $Excel -Metadata $Metadata -Subtitle '' -TemporaryPath $TemporaryPath
        $sourceWorkbook = $Excel.Workbooks.Open($TemplatePath, 0, $true)
        $templateSheet = Get-WorksheetByName -Workbook $sourceWorkbook -Name 'テーブル定義書（ENT_XX_999）'
        $indexTemplateSheet = Get-WorksheetByName -Workbook $sourceWorkbook -Name '目次'
        $definitionTables = @($Model.Tables | Sort-Object {
            Get-ModelValue $_.Note 'tableId' 'table_id' $_.Name
        })
        for ($index = 0; $index -lt $definitionTables.Count; $index++) {
            $table = $definitionTables[$index]
            $tableId = Get-ModelValue $table.Note 'tableId' 'table_id' $table.Name
            Write-Verbose "Building table-definition sheet $($index + 1)/$($definitionTables.Count): $tableId"
            Add-TableDefinitionWorksheet -Workbook $workbook -TemplateSheet $templateSheet -Model $Model -Table $table -Metadata $Metadata -SubjectAreas $SubjectAreas -DomainNames $DomainNames
        }
        New-TableDefinitionIndexWorksheet -Workbook $workbook -Tables $definitionTables -TemplateSheet $indexTemplateSheet -Metadata $Metadata
        $sourceWorkbook.Close($false)
        $sourceWorkbook = $null
        $workbook.Save()
        $workbook.Close($false)
        $workbook = $null
        Move-Item -LiteralPath $TemporaryPath -Destination $OutputPath -Force
    } finally {
        if ($sourceWorkbook) { $sourceWorkbook.Close($false) }
        if ($workbook) { $workbook.Close($false) }
    }
}

$documentRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $documentRoot 'source'
$templateRoot = Join-Path $PSScriptRoot 'templates'
$commonWorkbookPath = Join-Path $templateRoot '00_共通\共通.xlsx'
$erDiagramTemplatePath = Join-Path $templateRoot '20_ER図\ER図.xlsx'
$tableListTemplatePath = Join-Path $templateRoot '21_テーブル一覧\テーブル一覧.xlsx'
$tableDefinitionTemplatePath = Join-Path $templateRoot '22_テーブル定義書\テーブル定義書.xlsx'
$conversionConfigPath = Join-Path $PSScriptRoot 'md2xlsx\config\document-targets.json'
$subjectAreaDirectory = Get-SourceDirectory '19_'
$domainDirectory = Get-SourceDirectory '23_'
$erDirectory = Get-SourceDirectory '20_'
$tableListDirectory = Get-SourceDirectory '21_'
$tableDefinitionDirectory = Get-SourceDirectory '22_'

if ($TableDefinitionsOnly -and $SkipTableDefinitions) {
    throw 'TableDefinitionsOnly cannot be combined with SkipTableDefinitions.'
}
if ($ErDiagramsOnly -and ($TableDefinitionsOnly -or $SkipTableDefinitions)) {
    throw 'ErDiagramsOnly cannot be combined with TableDefinitionsOnly or SkipTableDefinitions.'
}
if ($TableListOnly -and ($ErDiagramsOnly -or $TableDefinitionsOnly -or $SkipTableDefinitions)) {
    throw 'TableListOnly cannot be combined with other output selection switches.'
}
$buildErDiagrams = -not ($TableDefinitionsOnly -or $TableListOnly)
$buildTableList = -not $TableDefinitionsOnly -and -not $ErDiagramsOnly
$buildTableDefinitions = -not ($ErDiagramsOnly -or $TableListOnly -or $SkipTableDefinitions)
if ([string]::IsNullOrWhiteSpace($DbmlPath)) {
    $DbmlPath = Join-Path $erDirectory.FullName 'kenpoapp.dbml'
}
if (-not (Test-Path -LiteralPath $DbmlPath -PathType Leaf)) { throw "DBML source was not found: $DbmlPath" }
$requiredPaths = @()
if ($buildErDiagrams) { $requiredPaths += @($commonWorkbookPath, $erDiagramTemplatePath) }
if ($buildTableList) { $requiredPaths += @($commonWorkbookPath, $tableListTemplatePath) }
if ($buildTableDefinitions) { $requiredPaths += @($commonWorkbookPath, $tableDefinitionTemplatePath, $conversionConfigPath) }
foreach ($requiredPath in $requiredPaths) {
    if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) { throw "Required build input was not found: $requiredPath" }
}

$areas = Read-SubjectAreas -Directory $subjectAreaDirectory
$domainNames = @{}
$metadata20 = $null
$metadata21 = $null
$metadata22 = $null
if ($buildTableDefinitions) { $domainNames = Read-DomainDefinitions -Directory $domainDirectory }
$model = ConvertFrom-Dbml -Path $DbmlPath
if ($buildErDiagrams) {
    $metadata20 = Read-DocumentMetadata -Directory $erDirectory -ExpectedTitle 'ER図'
}
if ($buildTableList) {
    $metadata21 = Read-DocumentMetadata -Directory $tableListDirectory -ExpectedTitle 'テーブル一覧'
}
if ($buildTableDefinitions) {
    $metadata22 = Read-DocumentMetadata -Directory $tableDefinitionDirectory -ExpectedTitle 'テーブル定義書'
}
$areaIds = @($areas | ForEach-Object { $_.Id })
$unlistedAreas = @($model.Tables | Where-Object {
    $areaId = Get-ModelValue $_.Note 'subjectAreaId' 'subject_area_id' 'TBD'
    $areaIds -notcontains $areaId
})
if ($unlistedAreas.Count -gt 0) {
    $unlistedIds = @($unlistedAreas | ForEach-Object {
        Get-ModelValue $_.Note 'subjectAreaId' 'subject_area_id' 'TBD'
    } | Sort-Object -Unique)
    throw "DBML contains subject areas not defined in '$($subjectAreaDirectory.FullName)': $($unlistedIds -join ', ')."
}

$outputDirectory20 = Join-Path $documentRoot $erDirectory.Name
$outputDirectory21 = Join-Path $documentRoot $tableListDirectory.Name
$outputDirectory22 = Join-Path $documentRoot $tableDefinitionDirectory.Name
$erWorkbookOutput = Join-Path $outputDirectory20 'ER図.xlsx'
$tableListOutput = Join-Path $outputDirectory21 'テーブル一覧.xlsx'
$tableDefinitionWorkbookOutput = Join-Path $outputDirectory22 'テーブル定義書.xlsx'
$imageDirectory20 = Join-Path $outputDirectory20 'images'
$temporaryRoot = Join-Path $env:TEMP ('kenpo-dbml-build-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temporaryRoot | Out-Null
$excel = $null
$buildCompleted = $false
$pendingOutputs = New-Object 'System.Collections.Generic.List[object]'
try {
    $excel = New-ExcelComApp
    if ($buildErDiagrams) {
        $systemDiagramRenderer = Join-Path $PSScriptRoot 'render-dbdiagram-layout-svg.ps1'
        $systemLogicalDiagram = Join-Path $temporaryRoot 'er_diagram_logic.svg'
        $systemPhysicalDiagram = Join-Path $temporaryRoot 'er_diagram_physics.svg'
        foreach ($diagramPath in @($systemLogicalDiagram, $systemPhysicalDiagram)) {
            $outputPath = Join-Path $imageDirectory20 (Split-Path -Leaf $diagramPath)
            if ((Test-Path -LiteralPath $outputPath -PathType Leaf) -and -not $Force) {
                throw "Output already exists. Specify -Force to replace it: $outputPath"
            }
            [void]$pendingOutputs.Add([pscustomobject]@{ TemporaryPath = $diagramPath; OutputPath = $outputPath })
        }
        & $systemDiagramRenderer `
            -DbmlPath $DbmlPath `
            -LayoutPath (Join-Path $erDirectory.FullName 'kenpoapp.dbdiagram') `
            -SubjectAreaPath (Join-Path $subjectAreaDirectory.FullName 'サブジェクトエリア定義書.md') `
            -LogicalOutputPath $systemLogicalDiagram `
            -PhysicalOutputPath $systemPhysicalDiagram | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw 'System-wide logical/physical SVG rendering failed.'
        }
        if ((Test-Path -LiteralPath $erWorkbookOutput -PathType Leaf) -and -not $Force) {
            throw "Output already exists. Specify -Force to replace it: $erWorkbookOutput"
        }
        $temporaryErWorkbook = Join-Path $temporaryRoot 'common-er.xlsx'
        $builtErWorkbook = Join-Path $temporaryRoot 'output-er.xlsx'
        New-ErWorkbook -Excel $excel -Metadata $metadata20 -TemplatePath $erDiagramTemplatePath -TemporaryPath $temporaryErWorkbook -OutputPath $builtErWorkbook -LogicalDiagramPath $systemLogicalDiagram -PhysicalDiagramPath $systemPhysicalDiagram
        [void]$pendingOutputs.Add([pscustomobject]@{ TemporaryPath = $builtErWorkbook; OutputPath = $erWorkbookOutput })
    }

    if ($buildTableList) {
        if ((Test-Path -LiteralPath $tableListOutput -PathType Leaf) -and -not $Force) {
            throw "Output already exists. Specify -Force to replace it: $tableListOutput"
        }
        $temporaryTableList = Join-Path $temporaryRoot 'common-table-list.xlsx'
        New-TableListWorkbook -Excel $excel -Model $model -Metadata $metadata21 -TemplatePath $tableListTemplatePath -TemporaryPath $temporaryTableList -OutputPath (Join-Path $temporaryRoot 'output-table-list.xlsx')
        [void]$pendingOutputs.Add([pscustomobject]@{ TemporaryPath = (Join-Path $temporaryRoot 'output-table-list.xlsx'); OutputPath = $tableListOutput })
    }

    if ($buildTableDefinitions) {
        if ((Test-Path -LiteralPath $tableDefinitionWorkbookOutput -PathType Leaf) -and -not $Force) {
            throw "Output already exists. Specify -Force to replace it: $tableDefinitionWorkbookOutput"
        }
        $temporaryTableDefinitions = Join-Path $temporaryRoot 'common-table-definitions.xlsx'
        $builtTableDefinitions = Join-Path $temporaryRoot 'output-table-definitions.xlsx'
        New-TableDefinitionWorkbook -Excel $excel -Model $model -Metadata $metadata22 -SubjectAreas $areas -DomainNames $domainNames -TemplatePath $tableDefinitionTemplatePath -TemporaryPath $temporaryTableDefinitions -OutputPath $builtTableDefinitions
        [void]$pendingOutputs.Add([pscustomobject]@{ TemporaryPath = $builtTableDefinitions; OutputPath = $tableDefinitionWorkbookOutput })
    }
    $buildCompleted = $true
} finally {
    if ($excel) { Close-ExcelComApp -Excel $excel }
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    if (-not $buildCompleted -and (Test-Path -LiteralPath $temporaryRoot -PathType Container)) {
        Remove-Item -LiteralPath $temporaryRoot -Recurse -Force
    }
}

try {
    foreach ($output in $pendingOutputs) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $output.OutputPath) -Force | Out-Null
        Move-Item -LiteralPath $output.TemporaryPath -Destination $output.OutputPath -Force:$Force
        Write-Output "Created $($output.OutputPath)"
    }
} finally {
    if (Test-Path -LiteralPath $temporaryRoot -PathType Container) {
        Remove-Item -LiteralPath $temporaryRoot -Recurse -Force
    }
}
