[CmdletBinding()]
param(
    [switch]$SkipBrowser,
    [switch]$UseChocolatey
)

$ErrorActionPreference = 'Stop'

function Write-Status {
    param(
        [string]$Name,
        [string]$Status,
        [string]$Detail = ''
    )

    $suffix = if ($Detail) { " - $Detail" } else { '' }
    Write-Host ("[{0}] {1}{2}" -f $Status, $Name, $suffix)
}

function Test-CommandAvailable {
    param([string]$Name)
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Install-WithPackageManager {
    param(
        [string]$WingetId,
        [string]$ChocolateyId,
        [string]$DisplayName
    )

    if (Test-CommandAvailable 'winget' -and !$UseChocolatey) {
        Write-Host "Installing $DisplayName with winget..."
        & winget install --id $WingetId --exact --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -eq 0) { return }
        Write-Warning "winget failed for $DisplayName. Trying Chocolatey if available."
    }

    if (Test-CommandAvailable 'choco') {
        Write-Host "Installing $DisplayName with Chocolatey..."
        & choco install $ChocolateyId -y --no-progress
        if ($LASTEXITCODE -eq 0) { return }
    }

    throw "Unable to install $DisplayName. Install it manually or install winget/Chocolatey first."
}

Write-Host 'Architecture design document dependency setup'
Write-Host ''

if (!(Test-CommandAvailable 'pandoc')) {
    Install-WithPackageManager -WingetId 'JohnMacFarlane.Pandoc' -ChocolateyId 'pandoc' -DisplayName 'Pandoc'
}
else {
    Write-Status 'Pandoc' 'OK' (& pandoc --version | Select-Object -First 1)
}

if (!(Test-CommandAvailable 'node')) {
    Install-WithPackageManager -WingetId 'OpenJS.NodeJS.LTS' -ChocolateyId 'nodejs-lts' -DisplayName 'Node.js LTS'
}
else {
    Write-Status 'Node.js' 'OK' (& node --version)
}

if (!(Test-CommandAvailable 'mmdc')) {
    if (!(Test-CommandAvailable 'npm')) {
        throw 'npm is not available. Restart PowerShell after installing Node.js, then run this script again.'
    }
    Write-Host 'Installing Mermaid CLI...'
    & npm install --global @mermaid-js/mermaid-cli
    if ($LASTEXITCODE -ne 0) { throw 'Mermaid CLI installation failed.' }
}
else {
    Write-Status 'Mermaid CLI' 'OK' (& mmdc --version)
}

if (!$SkipBrowser) {
    $browserPaths = @(
        (Join-Path ${env:ProgramFiles} 'Google\Chrome\Application\chrome.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
        (Join-Path ${env:ProgramFiles} 'Microsoft\Edge\Application\msedge.exe'),
        (Join-Path ${env:LocalAppData} 'Google\Chrome\Application\chrome.exe')
    )
    if (@($browserPaths | Where-Object { Test-Path $_ }).Count -eq 0) {
        Install-WithPackageManager -WingetId 'Google.Chrome' -ChocolateyId 'googlechrome' -DisplayName 'Google Chrome'
    }
    else {
        Write-Status 'Chrome or Edge' 'OK'
    }
}
else {
    Write-Status 'Chrome or Edge' 'SKIP'
}

Write-Host ''
Write-Host 'Microsoft Word is required for DOCX generation and must be installed separately.'
Write-Host 'Restart PowerShell before running build.ps1 if Node.js or another PATH dependency was newly installed.'
Write-Host 'Dependency setup completed.'
