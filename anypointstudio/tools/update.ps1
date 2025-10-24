# Anypoint Studio Chocolatey Package Auto-Update Script
# This script checks for new versions and updates the package files accordingly

param(
    [switch]$WhatIf,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Anypoint Studio Package Auto-Updater" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Get current version from nuspec
$nuspecPath = Join-Path $PSScriptRoot "..\anypointstudio.nuspec"
[xml]$nuspec = Get-Content $nuspecPath
$currentVersion = $nuspec.package.metadata.version

Write-Host "Current package version: $currentVersion" -ForegroundColor Yellow

# Check for the latest version from MuleSoft's release notes page
Write-Host "Checking for latest version..." -ForegroundColor Cyan

try {
    $releaseNotesUrl = "https://docs.mulesoft.com/release-notes/studio/anypoint-studio"
    $webContent = Invoke-WebRequest -Uri $releaseNotesUrl -UseBasicParsing
    
    # Extract version using regex
    if ($webContent.Content -match 'Anypoint\s+Studio\s+v?(\d+\.\d+\.\d+)') {
        $latestVersion = $matches[1]
        Write-Host "Latest version found: $latestVersion" -ForegroundColor Green
    } else {
        Write-Host "Could not determine latest version from release notes" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "Error checking for updates: $_" -ForegroundColor Red
    exit 1
}

# Compare versions
if ($latestVersion -eq $currentVersion -and -not $Force) {
    Write-Host ""
    Write-Host "Package is already up-to-date!" -ForegroundColor Green
    exit 0
}

if ($latestVersion -ne $currentVersion) {
    Write-Host ""
    Write-Host "New version available: $currentVersion -> $latestVersion" -ForegroundColor Yellow
} elseif ($Force) {
    Write-Host ""
    Write-Host "Force update mode - updating package files..." -ForegroundColor Yellow
}

# Construct download URL for new version
$downloadUrl = "https://mule-studio.s3.amazonaws.com/$latestVersion-GA/AnypointStudio-$latestVersion-win64.zip"

Write-Host ""
Write-Host "Verifying download URL..." -ForegroundColor Cyan
Write-Host "URL: $downloadUrl" -ForegroundColor White

# Check if URL is accessible
try {
    $response = Invoke-WebRequest -Uri $downloadUrl -Method Head -UseBasicParsing
    $fileSize = [math]::Round($response.Headers.'Content-Length' / 1MB, 2)
    Write-Host "Download URL verified! File size: $fileSize MB" -ForegroundColor Green
} catch {
    Write-Host "Error: Download URL not accessible" -ForegroundColor Red
    Write-Host "URL: $downloadUrl" -ForegroundColor Yellow
    Write-Host "The new version may not be available yet." -ForegroundColor Yellow
    exit 1
}

if ($WhatIf) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host "WHATIF MODE - No changes will be made" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Would update package from $currentVersion to $latestVersion" -ForegroundColor Cyan
    Write-Host "Would update files:" -ForegroundColor Cyan
    Write-Host "  - anypointstudio.nuspec" -ForegroundColor White
    Write-Host "  - tools/chocolateyInstall.ps1" -ForegroundColor White
    Write-Host "Would calculate new SHA256 hash" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Run without -WhatIf to perform the update" -ForegroundColor Yellow
    exit 0
}

# Download the new version to calculate hash
Write-Host ""
Write-Host "Downloading new version to calculate hash..." -ForegroundColor Cyan
$tempDir = Join-Path $env:TEMP "anypoint-update-$(Get-Random)"
New-Item -ItemType Directory -Path $tempDir | Out-Null
$tempFile = Join-Path $tempDir "AnypointStudio-$latestVersion-win64.zip"

try {
    $webClient = New-Object System.Net.WebClient
    
    # Register progress event
    Register-ObjectEvent -InputObject $webClient -EventName DownloadProgressChanged -SourceIdentifier WebClient.DownloadProgressChanged -Action {
        $percent = $EventArgs.ProgressPercentage
        Write-Progress -Activity "Downloading Anypoint Studio $latestVersion" -Status "$percent% Complete" -PercentComplete $percent
    } | Out-Null
    
    # Start download
    $webClient.DownloadFile($downloadUrl, $tempFile)
    
    # Cleanup
    Unregister-Event -SourceIdentifier WebClient.DownloadProgressChanged -ErrorAction SilentlyContinue
    $webClient.Dispose()
    
    Write-Progress -Activity "Downloading" -Completed
    Write-Host "Download complete!" -ForegroundColor Green
} catch {
    Write-Host "Error downloading file: $_" -ForegroundColor Red
    Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

# Calculate SHA256 hash
Write-Host "Calculating SHA256 hash..." -ForegroundColor Cyan
$hash = Get-FileHash -Path $tempFile -Algorithm SHA256
$newChecksum = $hash.Hash.ToLower()
Write-Host "SHA256: $newChecksum" -ForegroundColor Green

# Cleanup downloaded file
Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue

# Update nuspec file
Write-Host ""
Write-Host "Updating anypointstudio.nuspec..." -ForegroundColor Cyan
$nuspec.package.metadata.version = $latestVersion
$nuspec.Save($nuspecPath)
Write-Host "Updated!" -ForegroundColor Green

# Update chocolateyInstall.ps1
Write-Host "Updating chocolateyInstall.ps1..." -ForegroundColor Cyan
$installScriptPath = Join-Path $PSScriptRoot "chocolateyInstall.ps1"
$installScript = Get-Content $installScriptPath -Raw

$installScript = $installScript -replace "\$version = '[^']*'", "`$version = '$latestVersion'"
$installScript = $installScript -replace "\$checksum = '[^']*'", "`$checksum = '$newChecksum'"

$installScript | Set-Content $installScriptPath -NoNewline
Write-Host "Updated!" -ForegroundColor Green

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "UPDATE COMPLETED SUCCESSFULLY!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Package updated to version: $latestVersion" -ForegroundColor Yellow
Write-Host "New SHA256 hash: $newChecksum" -ForegroundColor Yellow
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Review the changes" -ForegroundColor White
Write-Host "  2. Test the package: choco pack && choco install anypointstudio -s ." -ForegroundColor White
Write-Host "  3. Push to Chocolatey: choco push anypointstudio.$latestVersion.nupkg" -ForegroundColor White
Write-Host ""

