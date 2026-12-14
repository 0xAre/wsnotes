<#
.SYNOPSIS
    Install wsnotes (Windows x64) from GitHub Releases.
.DESCRIPTION
    Downloads the latest wsnotes Windows binary to %LOCALAPPDATA%\Programs\wsnotes\wsnotes.exe,
    verifies its SHA-256 checksum against SHA256SUMS when present, and registers the directory
    in User PATH without administrator privileges.
.EXAMPLE
    irm https://raw.githubusercontent.com/0xAre/wsnotes/main/install.ps1 | iex
#>

param(
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$repo       = "0xAre/wsnotes"
$assetName  = "wsnotes-x86_64-pc-windows-msvc.exe"
$installDir = if ($env:WSNOTES_INSTALL_DIR) { $env:WSNOTES_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "Programs\wsnotes" }
$binName    = if ($env:WSNOTES_BIN) { $env:WSNOTES_BIN } else { "wsnotes.exe" }
if (-not $binName.EndsWith(".exe")) { $binName = "$binName.exe" }

$basicParsing = if ($PSVersionTable.PSVersion.Major -lt 6) { @{ UseBasicParsing = $true } } else { @{} }

function Write-Step($msg) { Write-Host "  $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  $msg" -ForegroundColor Green }
function Write-Err($msg)  { Write-Host "  ERROR: $msg" -ForegroundColor Red; exit 1 }

Write-Host ""
Write-Host " wsnotes installer" -ForegroundColor White
Write-Host ""

$reqVer = if ($Version) { $Version } elseif ($env:WSNOTES_VERSION) { $env:WSNOTES_VERSION } else { "" }
if ($reqVer) {
    $verClean = $reqVer.TrimStart("v")
    Write-Step "Checking release v$verClean..."
    $apiUrl = "https://api.github.com/repos/$repo/releases/tags/v$verClean"
} else {
    Write-Step "Checking latest release..."
    $apiUrl = "https://api.github.com/repos/$repo/releases/latest"
}

$headers = @{
    "Accept"     = "application/vnd.github+json"
    "User-Agent" = "wsnotes-installer"
}

try {
    $release = Invoke-RestMethod -Uri $apiUrl -Headers $headers @basicParsing
} catch {
    Write-Err "Failed to query GitHub Releases: $_"
}

$tag = $release.tag_name
Write-Ok "Version: $tag"

$asset = $release.assets | Where-Object { $_.name -eq $assetName } | Select-Object -First 1
if (-not $asset) {
    Write-Err "Asset '$assetName' not found in release $tag."
}

New-Item -ItemType Directory -Force -Path $installDir | Out-Null
$destPath = Join-Path $installDir $binName
$tmpPath  = "$destPath.tmp"

$sizeMb = [math]::Round($asset.size / 1MB, 2)
Write-Step "Downloading $assetName ($sizeMb MB)..."
try {
    Invoke-WebRequest -Uri $asset.browser_download_url -Headers @{ "User-Agent" = "wsnotes-installer" } -OutFile $tmpPath @basicParsing
} catch {
    if (Test-Path $tmpPath) { Remove-Item -Force $tmpPath -ErrorAction SilentlyContinue }
    Write-Err "Download failed: $_"
}

$sumsAsset = $release.assets | Where-Object { $_.name -eq "SHA256SUMS" } | Select-Object -First 1
if ($sumsAsset) {
    Write-Step "Verifying SHA-256 checksum..."
    try {
        $sumsText = Invoke-RestMethod -Uri $sumsAsset.browser_download_url -Headers @{ "User-Agent" = "wsnotes-installer" } @basicParsing
        $expected = $null
        foreach ($line in ($sumsText -split "`r?`n")) {
            if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
                if ($matches[2].Trim() -eq $assetName) {
                    $expected = $matches[1].ToLowerInvariant()
                    break
                }
            }
        }
        if (-not $expected) {
            throw "Entry for '$assetName' missing from SHA256SUMS."
        }
        $actual = (Get-FileHash -Path $tmpPath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $expected) {
            throw "Checksum mismatch (expected $expected, got $actual)."
        }
        Write-Ok "SHA-256 verified."
    } catch {
        Remove-Item -Force $tmpPath -ErrorAction SilentlyContinue
        Write-Err "Checksum verification failed: $_"
    }
}

Move-Item -Force -Path $tmpPath -Destination $destPath
Write-Ok "Installed: $destPath"

if ($env:WSNOTES_NO_PATH -ne "1") {
    $userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    if (-not $userPath) { $userPath = "" }
    $entries = @($userPath -split ";" | Where-Object { $_ -ne "" })
    $exists = $entries | Where-Object { $_.TrimEnd("\") -ieq $installDir.TrimEnd("\") }
    if (-not $exists) {
        $entries += $installDir
        [Environment]::SetEnvironmentVariable("PATH", ($entries -join ";"), "User")
        Write-Ok "Added to User PATH: $installDir"
    } else {
        Write-Step "Already in User PATH."
    }
}

$cmdName = [System.IO.Path]::GetFileNameWithoutExtension($binName)
Write-Host ""
Write-Host " Done! Open a new terminal and run: $cmdName" -ForegroundColor Green
Write-Host ""
