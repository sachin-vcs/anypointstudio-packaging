$ErrorActionPreference = 'Stop'

$packageName = 'anypointstudio'

# Get the installation directory
$installLocation = Get-ToolsLocation
$installDir = Join-Path $installLocation 'AnypointStudio'

Write-Host "Uninstalling Anypoint Studio..." -ForegroundColor Cyan

# Remove Start Menu shortcut
$startMenuPath = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
$shortcutPath = Join-Path $startMenuPath 'Anypoint Studio.lnk'

if (Test-Path $shortcutPath) {
    Write-Host "Removing Start Menu shortcut..." -ForegroundColor Yellow
    Remove-Item $shortcutPath -Force -ErrorAction SilentlyContinue
}

# Remove Desktop shortcut if it exists
$desktopPath = [Environment]::GetFolderPath("CommonDesktopDirectory")
$desktopShortcut = Join-Path $desktopPath 'Anypoint Studio.lnk'

if (Test-Path $desktopShortcut) {
    Write-Host "Removing Desktop shortcut..." -ForegroundColor Yellow
    Remove-Item $desktopShortcut -Force -ErrorAction SilentlyContinue
}

# Remove from PATH
$pathToRemove = $installDir
$pathType = 'Machine'
$envPath = [Environment]::GetEnvironmentVariable('Path', $pathType)
if ($envPath -like "*$pathToRemove*") {
    Write-Host "Removing from system PATH..." -ForegroundColor Yellow
    $newPath = $envPath.Split(';') | Where-Object { $_ -ne $pathToRemove }
    [Environment]::SetEnvironmentVariable('Path', $($newPath -join ';'), $pathType)
}

# Remove installation directory
if (Test-Path $installDir) {
    Write-Host "Removing installation directory: $installDir" -ForegroundColor Yellow
    Write-Host "This may take a moment..." -ForegroundColor Cyan
    
    try {
        Remove-Item $installDir -Recurse -Force -ErrorAction Stop
        Write-Host "Installation directory removed successfully" -ForegroundColor Green
    } catch {
        Write-Warning "Could not fully remove installation directory. Some files may be in use."
        Write-Warning "You may need to manually delete: $installDir"
    }
} else {
    Write-Host "Installation directory not found (already removed?)" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Anypoint Studio uninstalled successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "NOTE: User workspaces and settings were preserved." -ForegroundColor Yellow
Write-Host "Location: %USERPROFILE%\AnypointStudio\" -ForegroundColor Yellow
Write-Host "You can manually delete this folder if desired." -ForegroundColor Yellow
Write-Host ""

