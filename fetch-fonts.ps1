#Requires -Version 5.1
<#
    Downloads the webfonts this page uses and writes fonts\fonts.css pointing at
    local copies, so the published page makes no request to Google.

    Run once, before the first deploy, then commit the fonts\ directory.

        .\fetch-fonts.ps1

    If the execution policy blocks it:

        powershell -ExecutionPolicy Bypass -File .\fetch-fonts.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Windows PowerShell 5.1 renders a progress bar per byte, which makes
# Invoke-WebRequest downloads roughly an order of magnitude slower.
$ProgressPreference = 'SilentlyContinue'

# Older 5.1 hosts still default to TLS 1.0, which Google refuses.
try {
    [Net.ServicePointManager]::SecurityProtocol =
        [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch { }

$fontDir = Join-Path $PSScriptRoot 'fonts'
New-Item -ItemType Directory -Force -Path $fontDir | Out-Null

$api = 'https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,400..800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap'

# A modern browser UA is required, otherwise Google serves ttf instead of woff2.
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36'

Write-Host 'fetching @font-face css'
$css = (Invoke-WebRequest -Uri $api -Headers @{ 'User-Agent' = $ua } -UseBasicParsing).Content

Write-Host 'downloading woff2 files'
$urls = [regex]::Matches($css, 'https://fonts\.gstatic\.com/[^)]+\.woff2') |
        ForEach-Object { $_.Value } |
        Sort-Object -Unique

foreach ($url in $urls) {
    $name = $url.Substring($url.LastIndexOf('/') + 1)
    $dest = Join-Path $fontDir $name
    if (-not (Test-Path -LiteralPath $dest)) {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
        Write-Host "  $name"
    }
}

Write-Host 'rewriting urls to local paths'
$css = [regex]::Replace($css, 'https://fonts\.gstatic\.com/[^)]*/([^/)]+\.woff2)', '$1')

# UTF-8 without BOM — a BOM ahead of @font-face breaks the first rule in some parsers.
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $fontDir 'fonts.css'), $css, $utf8NoBom)

$count = @(Get-ChildItem -LiteralPath $fontDir -Filter *.woff2).Count
Write-Host "done - $count font files in fonts\, css rewritten"
Write-Host 'commit the fonts\ directory so the deploy includes them.'
