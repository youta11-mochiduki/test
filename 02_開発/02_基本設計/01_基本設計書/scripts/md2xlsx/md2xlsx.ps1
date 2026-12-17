<#
    .SYNOPSIS
    Compatibility entry point for scripts\build-document.ps1.
#>
& (Join-Path $PSScriptRoot 'convert-md2xlsx.ps1') @args
