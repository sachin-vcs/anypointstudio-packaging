$ErrorActionPreference = 'Stop'

$packageName = 'anypointstudio'
$version = '7.22.0'
$url = "https://mule-studio.s3.amazonaws.com/$version-GA/AnypointStudio-$version-win64.zip"
$checksum = '3e74a41401ebbd177a0579c71c76c8b6034311c8d54ee66d2a3da8e705f6d612'
$checksumType = 'sha256'

# Use Chocolatey's tools location for installation
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
$installLocation = Get-ToolsLocation
$installDir = Join-Path $installLocation 'AnypointStudio'

$packageArgs = @{
    packageName    = $packageName
    unzipLocation  = $installLocation
    url            = $url
    checksum       = $checksum
    checksumType   = $checksumType
}

Write-Host "Installing Anypoint Studio to: $installDir" -ForegroundColor Cyan

# Install the ZIP package
Install-ChocolateyZipPackage @packageArgs

# Find the AnypointStudio.exe
$exePath = Join-Path $installDir 'AnypointStudio.exe'

if (Test-Path $exePath) {
    Write-Host "Anypoint Studio installed successfully!" -ForegroundColor Green
    
    # Create Start Menu shortcut
    $startMenuPath = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
    $shortcutPath = Join-Path $startMenuPath 'Anypoint Studio.lnk'
    
    Install-ChocolateyShortcut `
        -ShortcutFilePath $shortcutPath `
        -TargetPath $exePath `
        -WorkingDirectory $installDir `
        -Description "MuleSoft Anypoint Studio - Integration Development Environment"
    
    Write-Host "Start Menu shortcut created" -ForegroundColor Green
    
    # Create Desktop shortcut (optional, commented out by default)
    # Uncomment the following lines if you want a desktop shortcut
    # $desktopPath = [Environment]::GetFolderPath("CommonDesktopDirectory")
    # $desktopShortcut = Join-Path $desktopPath 'Anypoint Studio.lnk'
    # Install-ChocolateyShortcut `
    #     -ShortcutFilePath $desktopShortcut `
    #     -TargetPath $exePath `
    #     -WorkingDirectory $installDir `
    #     -Description "MuleSoft Anypoint Studio - Integration Development Environment"
    
    # Add to PATH
    Install-ChocolateyPath -PathToInstall $installDir -PathType 'Machine'
    
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Anypoint Studio $version installed successfully!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Installation Directory: $installDir" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "IMPORTANT NOTES:" -ForegroundColor Yellow
    Write-Host "  - Java JDK 8 or 11 is required to run Anypoint Studio" -ForegroundColor White
    Write-Host "  - The first launch may take several minutes" -ForegroundColor White
    Write-Host "  - Default workspace: %USERPROFILE%\AnypointStudio\workspace" -ForegroundColor White
    Write-Host ""
    Write-Host "Launch Anypoint Studio from:" -ForegroundColor Cyan
    Write-Host "  - Start Menu: Anypoint Studio" -ForegroundColor White
    Write-Host "  - Command Line: AnypointStudio.exe" -ForegroundColor White
    Write-Host ""
    Write-Host "Documentation: https://docs.mulesoft.com/studio/" -ForegroundColor Cyan
    Write-Host ""
} else {
    Write-Host "Error: AnypointStudio.exe not found at expected location: $exePath" -ForegroundColor Red
    throw "Installation verification failed"
}

