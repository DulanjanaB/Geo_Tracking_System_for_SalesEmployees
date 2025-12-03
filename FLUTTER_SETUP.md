# Flutter Development Environment Setup Guide

## Prerequisites
- Windows 10/11 (64-bit)
- At least 2.5 GB of disk space
- Git for Windows
- PowerShell 5.0 or newer

## Step 1: Download and Install Flutter SDK

### Option A: Manual Download
1. Download Flutter SDK from: https://docs.flutter.dev/get-started/install/windows
   - Direct link: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.16.0-stable.zip

2. Extract to a location (e.g., `C:\src\flutter`)
   - **DO NOT** install in `C:\Program Files\` or any directory requiring elevated privileges

3. Add Flutter to PATH:
   ```powershell
   # Open PowerShell as Administrator
   $FlutterPath = "C:\src\flutter\bin"
   [Environment]::SetEnvironmentVariable("Path", $env:Path + ";$FlutterPath", "Machine")
   ```

### Option B: Using PowerShell (Automated)
```powershell
# Run in PowerShell as Administrator
cd C:\
mkdir src
cd src

# Download Flutter SDK
$FlutterZip = "flutter_windows_stable.zip"
$FlutterUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.16.0-stable.zip"
Invoke-WebRequest -Uri $FlutterUrl -OutFile $FlutterZip

# Extract
Expand-Archive -Path $FlutterZip -DestinationPath C:\src
Remove-Item $FlutterZip

# Add to PATH
$FlutterPath = "C:\src\flutter\bin"
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";$FlutterPath", "Machine")

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine")

# Verify installation
flutter --version
```

## Step 2: Install Required Dependencies

### Install Git
```powershell
# Using winget (Windows Package Manager)
winget install --id Git.Git -e --source winget

# Or download from: https://git-scm.com/download/win
```

### Install Android Studio
1. Download: https://developer.android.com/studio
2. Install with default options
3. During installation, ensure these components are selected:
   - Android SDK
   - Android SDK Platform
   - Android Virtual Device

### Install Visual Studio Code
```powershell
# Using winget
winget install -e --id Microsoft.VisualStudioCode

# Or download from: https://code.visualstudio.com/
```

## Step 3: Run Flutter Doctor

```powershell
# Run Flutter doctor to check setup
flutter doctor

# Accept Android licenses
flutter doctor --android-licenses
```

Expected output issues and fixes:

### ✗ Android toolchain
**Solution:**
```powershell
# Open Android Studio
# Go to: Tools > SDK Manager > SDK Tools
# Install:
# - Android SDK Command-line Tools
# - Android SDK Build-Tools
# - Android SDK Platform-Tools
```

### ✗ Chrome
**Solution:**
```powershell
# Install Chrome for web development
winget install -e --id Google.Chrome
```

### ✗ Visual Studio
**Solution (for Windows desktop apps - optional):**
```powershell
# Install Visual Studio 2022 Community
winget install -e --id Microsoft.VisualStudio.2022.Community

# Or skip if only building for Android/iOS/Web
```

## Step 4: Install Flutter Extensions in VS Code

```powershell
# Open VS Code
code .

# Install extensions via command line
code --install-extension Dart-Code.dart-code
code --install-extension Dart-Code.flutter
```

**Or manually in VS Code:**
1. Open Extensions (Ctrl+Shift+X)
2. Search and install:
   - Flutter
   - Dart
   - Awesome Flutter Snippets
   - Flutter Widget Snippets

## Step 5: Setup Android Emulator

### Create Virtual Device
```powershell
# List available system images
flutter emulators

# Or create via Android Studio:
# Tools > Device Manager > Create Device
# - Select: Pixel 5
# - System Image: Android 13 (API 33)
# - AVD Name: flutter_emulator
```

### Start Emulator
```powershell
# Start default emulator
flutter emulators --launch flutter_emulator

# Or from Android Studio:
# Tools > Device Manager > Play button
```

## Step 6: Configure Flutter Project

```powershell
cd "d:\System Development\Employee Tracking System\mobile-app"

# Get dependencies
flutter pub get

# Check for issues
flutter doctor -v

# Check connected devices
flutter devices
```

## Step 7: Install Required Packages

The project requires these packages (already in pubspec.yaml):

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  provider: ^6.1.1
  get_it: ^7.6.4
  
  # HTTP & API
  http: ^1.1.2
  
  # Storage
  flutter_secure_storage: ^9.0.0
  sqflite: ^2.3.0
  
  # Location
  geolocator: ^10.1.0
  background_location: ^0.13.0
  geocoding: ^2.1.1
  
  # Maps
  google_maps_flutter: ^2.5.0
  
  # Geofencing
  geofence_service: ^5.2.2
  
  # Firebase
  firebase_core: ^2.24.2
  firebase_messaging: ^14.7.9
  
  # Notifications
  flutter_local_notifications: ^16.3.0
  
  # Connectivity
  connectivity_plus: ^5.0.2
  
  # Permissions
  permission_handler: ^11.1.0
```

## Step 8: Configure Google Maps API

### Get API Key
1. Go to: https://console.cloud.google.com/
2. Create new project: "Employee Tracking"
3. Enable APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Geolocation API
4. Create credentials (API Key)
5. Restrict API key to your package name

### Add to Android
Edit: `android/app/src/main/AndroidManifest.xml`
```xml
<application>
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="YOUR_GOOGLE_MAPS_API_KEY"/>
</application>
```

## Step 9: Configure Firebase

### Setup Firebase Project
1. Go to: https://console.firebase.google.com/
2. Create new project: "Employee Tracking"
3. Add Android app
4. Download `google-services.json`
5. Place in: `android/app/google-services.json`

### Update build.gradle
`android/build.gradle`:
```gradle
dependencies {
    classpath 'com.google.gms:google-services:4.4.0'
}
```

`android/app/build.gradle`:
```gradle
apply plugin: 'com.google.gms.google-services'
```

## Step 10: Build and Run

```powershell
cd "d:\System Development\Employee Tracking System\mobile-app"

# Check everything is ready
flutter doctor

# Build debug APK
flutter build apk --debug

# Run on connected device/emulator
flutter run

# Run with hot reload
flutter run --hot

# Build release APK
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

## Common Issues and Solutions

### Issue: Flutter command not found
**Solution:**
```powershell
# Add to PATH manually
$env:Path += ";C:\src\flutter\bin"

# Permanently add
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\src\flutter\bin", "User")
```

### Issue: Android SDK not found
**Solution:**
```powershell
# Set ANDROID_HOME
$AndroidHome = "$env:LOCALAPPDATA\Android\Sdk"
[Environment]::SetEnvironmentVariable("ANDROID_HOME", $AndroidHome, "User")
```

### Issue: Gradle build fails
**Solution:**
```powershell
cd android
.\gradlew clean
.\gradlew build
cd ..
flutter clean
flutter pub get
flutter run
```

### Issue: Package compatibility issues
**Solution:**
```powershell
flutter clean
flutter pub cache repair
flutter pub get
```

### Issue: Emulator not starting
**Solution:**
```powershell
# Check HAXM installation (Intel CPUs)
# Or enable Hyper-V (AMD CPUs)

# Enable virtualization in BIOS
# Check Windows features:
# - Hyper-V
# - Windows Hypervisor Platform
```

## Verify Complete Setup

```powershell
# All checks should pass
flutter doctor -v

# Should show:
# [✓] Flutter (Channel stable)
# [✓] Android toolchain
# [✓] Chrome - develop for the web
# [✓] Visual Studio Code
# [✓] Connected device
```

## Quick Start Commands

```powershell
# Navigate to project
cd "d:\System Development\Employee Tracking System\mobile-app"

# Install dependencies
flutter pub get

# Run code generator (if using freezed/json_serializable)
flutter pub run build_runner build --delete-conflicting-outputs

# Check for updates
flutter pub outdated

# Update packages
flutter pub upgrade

# Run on emulator
flutter run

# Run with specific device
flutter run -d emulator-5554

# Build release APK
flutter build apk --release

# Build app bundle for Play Store
flutter build appbundle --release

# Run tests
flutter test

# Generate coverage
flutter test --coverage
```

## Development Workflow

1. **Start Emulator:**
   ```powershell
   flutter emulators --launch flutter_emulator
   ```

2. **Run App:**
   ```powershell
   flutter run
   ```

3. **Hot Reload:** Press `r` in terminal
4. **Hot Restart:** Press `R` in terminal
5. **Quit:** Press `q` in terminal

## Performance Tips

- Enable multidex if app exceeds 64K methods
- Use `--release` mode for performance testing
- Profile with: `flutter run --profile`
- Analyze bundle size: `flutter build apk --analyze-size`

## Next Steps

1. Review `mobile-app/README.md` for app-specific setup
2. Configure API base URL in `lib/services/api_service.dart`
3. Test on physical device for GPS accuracy
4. Setup Firebase Cloud Messaging
5. Configure app signing for release

## Resources

- Flutter Docs: https://docs.flutter.dev/
- Dart Docs: https://dart.dev/guides
- Flutter Packages: https://pub.dev/
- Android Studio: https://developer.android.com/studio
- VS Code Flutter: https://flutter.dev/docs/development/tools/vs-code
