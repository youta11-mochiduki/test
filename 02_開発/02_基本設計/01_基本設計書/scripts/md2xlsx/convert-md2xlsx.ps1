<#
    .SYNOPSIS
    Compatibility entry point for the unified Excel document builder.

    .DESCRIPTION
    Excel workbooks are generated only by scripts\build-document.ps1.
    This legacy entry point forwards the previous Target and OverWrite options.
#>
param(
    [string[]]$Target,
    [switch]$OverWrite
)

$ErrorActionPreference = 'Stop'
if ($Target) {
    $Target = @($Target | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
}

$buildScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'build-document.ps1'
$parameters = @{}
if ($Target) { $parameters.DocumentName = $Target }
if ($OverWrite) { $parameters.Force = $true }

& $buildScript @parameters
