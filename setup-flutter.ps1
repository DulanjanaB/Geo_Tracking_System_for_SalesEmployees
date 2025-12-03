# PowerShell script to download and setup Flutter SDK
# Run as Administrator

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Flutter SDK Setup Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Configuration
$FlutterInstallPath = "C:\src\flutter"
$FlutterVersion = "3.16.0-stable"
$FlutterZipUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_$FlutterVersion.zip"
$FlutterZipFile = "$env:TEMP\flutter_windows.zip"

# Check if running as Administrator
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "ERROR: This script must be run as Administrator!" -ForegroundColor Red
    Write-Host "Please right-click PowerShell and select 'Run as Administrator'" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "Step 1: Checking existing Flutter installation..." -ForegroundColor Yellow

# Check if Flutter already installed
if (Test-Path "$FlutterInstallPath\bin\flutter.bat") {
    Write-Host "Flutter is already installed at: $FlutterInstallPath" -ForegroundColor Green
    $response = Read-Host "Do you want to reinstall? (y/N)"
    
    if ($response -ne "y" -and $response -ne "Y") {
        Write-Host "Skipping Flutter installation." -ForegroundColor Yellow
        & "$FlutterInstallPath\bin\flutter.bat" --version
        pause
        exit 0
    } else {
        Write-Host "Removing existing installation..." -ForegroundColor Yellow
        Remove-Item -Path $FlutterInstallPath -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "Step 2: Creating installation directory..." -ForegroundColor Yellow

# Create installation directory
$installDir = Split-Path -Parent $FlutterInstallPath
if (-not (Test-Path $installDir)) {
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
    Write-Host "Created directory: $installDir" -ForegroundColor Green
}

Write-Host ""
Write-Host "Step 3: Downloading Flutter SDK..." -ForegroundColor Yellow
Write-Host "URL: $FlutterZipUrl" -ForegroundColor Cyan
Write-Host "This may take several minutes..." -ForegroundColor Cyan

try {
    # Download Flutter SDK
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $FlutterZipUrl -OutFile $FlutterZipFile -UseBasicParsing
    $ProgressPreference = 'Continue'
    
    Write-Host "Download completed!" -ForegroundColor Green
} catch {
    Write-Host "ERROR: Failed to download Flutter SDK" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    pause
    exit 1
}

Write-Host ""
Write-Host "Step 4: Extracting Flutter SDK..." -ForegroundColor Yellow
Write-Host "Extracting to: $installDir" -ForegroundColor Cyan

try {
    # Extract ZIP file
    Expand-Archive -Path $FlutterZipFile -DestinationPath $installDir -Force
    Write-Host "Extraction completed!" -ForegroundColor Green
    
    # Clean up ZIP file
    Remove-Item -Path $FlutterZipFile -Force
} catch {
    Write-Host "ERROR: Failed to extract Flutter SDK" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    pause
    exit 1
}

Write-Host ""
Write-Host "Step 5: Adding Flutter to PATH..." -ForegroundColor Yellow

# Add to System PATH
$FlutterBinPath = "$FlutterInstallPath\bin"
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")

if ($currentPath -notlike "*$FlutterBinPath*") {
    $newPath = "$currentPath;$FlutterBinPath"
    [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
    $env:Path = $newPath
    Write-Host "Flutter added to system PATH" -ForegroundColor Green
} else {
    Write-Host "Flutter already in PATH" -ForegroundColor Green
}

Write-Host ""
Write-Host "Step 6: Verifying Flutter installation..." -ForegroundColor Yellow

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Run Flutter doctor
Write-Host ""
Write-Host "Running 'flutter doctor'..." -ForegroundColor Cyan
& "$FlutterBinPath\flutter.bat" doctor

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Flutter SDK Installation Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Installation Path: $FlutterInstallPath" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Close and reopen PowerShell/Command Prompt" -ForegroundColor White
Write-Host "2. Run 'flutter doctor' to check for additional requirements" -ForegroundColor White
Write-Host "3. Install Android Studio: https://developer.android.com/studio" -ForegroundColor White
Write-Host "4. Run 'flutter doctor --android-licenses' to accept licenses" -ForegroundColor White
Write-Host "5. Install VS Code Flutter extension" -ForegroundColor White
Write-Host ""
Write-Host "For detailed setup instructions, see FLUTTER_SETUP.md" -ForegroundColor Cyan
Write-Host ""

pause
