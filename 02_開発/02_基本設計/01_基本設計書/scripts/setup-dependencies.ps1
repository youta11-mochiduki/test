[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [switch]$SkipMermaid
)

$ErrorActionPreference = 'Stop'

function Get-CommandPath {
    param([string]$Name)

    $command = Get-Command $Name -ErrorAction SilentlyContinue
    if ($null -ne $command) {
        return $command.Source
    }

    return $null
}

function Write-Result {
    param(
        [string]$Name,
        [string]$Message,
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )

    Write-Host ('[{0}] {1}' -f $Name, $Message) -ForegroundColor $Color
}

function Install-Dependency {
    param(
        [string]$Name,
        [string]$WingetId,
        [string]$ChocolateyId
    )

    if ($CheckOnly) {
        Write-Result $Name 'check only: installation skipped' Yellow
        return
    }

    $winget = Get-CommandPath 'winget'
    if ($null -ne $winget) {
        Write-Host ('Installing {0} with winget...' -f $Name)
        & $winget install --id $WingetId --exact --source winget --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -eq 0) {
            return
        }
        Write-Result $Name 'winget installation failed; trying Chocolatey' Yellow
    }

    $choco = Get-CommandPath 'choco'
    if ($null -ne $choco) {
        Write-Host ('Installing {0} with Chocolatey...' -f $Name)
        & $choco install $ChocolateyId --yes --no-progress
        if ($LASTEXITCODE -eq 0) {
            return
        }
    }

    throw ('Could not install {0}. Install winget or Chocolatey, then run this script again.' -f $Name)
}

function Test-Available {
    param(
        [string]$Name,
        [string]$CommandName,
        [switch]$Required
    )

    $path = Get-CommandPath $CommandName
    if ($null -ne $path) {
        Write-Result $Name ('available: {0}' -f $path) Green
        return $true
    }

    $message = 'not found'
    if ($Required) {
        Write-Result $Name $message Red
    }
    else {
        Write-Result $Name $message Yellow
    }
    return $false
}

Write-Host 'Checking document conversion dependencies...'

$hasPandoc = Test-Available 'Pandoc' 'pandoc' -Required
$hasNode = Test-Available 'Node.js' 'node' -Required
$hasNpm = Test-Available 'npm' 'npm' -Required

if (-not $hasPandoc) {
    Install-Dependency 'Pandoc' 'JohnMacFarlane.Pandoc' 'pandoc'
}

if (-not $hasNode) {
    Install-Dependency 'Node.js LTS' 'OpenJS.NodeJS.LTS' 'nodejs-lts'
}

if (-not $hasNpm) {
    Write-Result 'npm' 'npm is normally installed with Node.js; restart PowerShell after installing Node.js' Yellow
}

if (-not $SkipMermaid) {
    $mmdc = Get-CommandPath 'mmdc'
    if ($null -eq $mmdc -and -not $CheckOnly) {
        $npm = Get-CommandPath 'npm'
        if ($null -eq $npm) {
            throw 'npm is required to install Mermaid CLI. Restart PowerShell so the Node.js path is available, then run this script again.'
        }

        Write-Host 'Installing Mermaid CLI with npm...'
        & $npm install --global '@mermaid-js/mermaid-cli'
        if ($LASTEXITCODE -ne 0) {
            throw 'Mermaid CLI installation failed.'
        }
    }
    elseif ($null -eq $mmdc) {
        Write-Result 'Mermaid CLI' 'check only: installation skipped' Yellow
    }
}
else {
    Write-Result 'Mermaid CLI' 'installation skipped by -SkipMermaid' Yellow
}

$browserPaths = @(
    (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
    (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe')
)
$hasBrowser = ($null -ne (Get-CommandPath 'chrome')) -or ($null -ne (Get-CommandPath 'msedge'))
if (-not $hasBrowser) {
    $hasBrowser = $browserPaths | Where-Object { $null -ne $_ -and (Test-Path $_) } | Select-Object -First 1
}
if ($hasBrowser) {
    Write-Result 'Chrome/Edge' 'available' Green
}
else {
    Write-Result 'Chrome/Edge' 'not found; Mermaid CLI rendering may not work' Yellow
}

$wordPaths = @(
    (Join-Path $env:ProgramFiles 'Microsoft Office\root\Office16\WINWORD.EXE'),
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Office\root\Office16\WINWORD.EXE'),
    (Join-Path $env:ProgramFiles 'Microsoft Office\Office16\WINWORD.EXE'),
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Office\Office16\WINWORD.EXE')
)
$hasWord = ($null -ne (Get-CommandPath 'winword')) -or (($wordPaths | Where-Object { $null -ne $_ -and (Test-Path $_) } | Select-Object -First 1) -ne $null)
if ($hasWord) {
    Write-Result 'Microsoft Word' 'available for field and TOC updates' Green
}
else {
    Write-Result 'Microsoft Word' 'not found; Word is required to generate finalized DOCX files' Yellow
}

Write-Host ''
Write-Host 'Final dependency status:'
$finalPandoc = Test-Available 'Pandoc' 'pandoc' -Required
$finalNode = Test-Available 'Node.js' 'node' -Required
$finalNpm = Test-Available 'npm' 'npm' -Required
if (-not $SkipMermaid) {
    $finalMmdc = Test-Available 'Mermaid CLI' 'mmdc' -Required
}

if (-not $finalPandoc -or -not $finalNode -or -not $finalNpm -or ((-not $SkipMermaid) -and -not $finalMmdc)) {
    throw 'One or more required dependencies are missing. Restart PowerShell after installation and run this script again.'
}

Write-Result 'Setup' 'completed' Green
