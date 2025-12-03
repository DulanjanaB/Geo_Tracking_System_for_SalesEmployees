# Flutter Mobile App - Employee Tracking

## Overview

A cross-platform mobile application built with Flutter for real-time employee tracking with GPS, geofencing, offline support, and automatic shop check-in/check-out.

## Features

- ✅ Employee authentication with JWT
- ✅ Real-time GPS tracking
- ✅ Background location tracking
- ✅ Automatic geofencing (check-in/check-out at shops)
- ✅ Offline mode with SQLite storage
- ✅ Automatic data synchronization
- ✅ Google Maps route visualization
- ✅ Push notifications (Firebase FCM)
- ✅ Today's route dashboard
- ✅ Shop visit history

## Project Structure

```
mobile-app/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── models/
│   │   └── models.dart              # Data models
│   ├── services/
│   │   ├── api_service.dart         # REST API client
│   │   ├── database_helper.dart     # SQLite database
│   │   ├── location_service.dart    # GPS tracking
│   │   ├── geofence_service.dart    # Geofencing logic
│   │   ├── notification_service.dart # Push notifications
│   │   └── service_locator.dart     # Dependency injection
│   ├── providers/
│   │   ├── auth_provider.dart       # Authentication state
│   │   ├── location_provider.dart   # Location state
│   │   ├── route_provider.dart      # Route state
│   │   └── sync_provider.dart       # Sync state
│   ├── screens/
│   │   ├── splash_screen.dart       # Splash screen
│   │   ├── login_screen.dart        # Login screen
│   │   ├── home_screen.dart         # Dashboard
│   │   ├── map_screen.dart          # Google Maps view
│   │   └── profile_screen.dart      # User profile
│   ├── widgets/
│   │   └── ...                      # Reusable widgets
│   └── utils/
│       ├── app_theme.dart           # Theme configuration
│       ├── constants.dart           # App constants
│       └── helpers.dart             # Helper functions
├── android/                         # Android configuration
├── ios/                             # iOS configuration
├── assets/                          # Images, icons
└── pubspec.yaml                     # Dependencies
```

## Prerequisites

- Flutter SDK 3.0+
- Dart 3.0+
- Android Studio / Xcode
- Google Maps API Key
- Firebase Project (for FCM)

## Setup Instructions

### 1. Install Flutter

Follow the official guide: https://flutter.dev/docs/get-started/install

### 2. Clone and Setup

```bash
cd mobile-app
flutter pub get
```

### 3. Configure API Base URL

Edit `lib/services/api_service.dart`:

```dart
static const String baseUrl = 'http://YOUR_SERVER_IP:8000/api';
```

### 4. Configure Google Maps API

#### Android

Add API key to `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest>
  <application>
    <meta-data
      android:name="com.google.android.geo.API_KEY"
      android:value="YOUR_GOOGLE_MAPS_API_KEY"/>
  </application>
</manifest>
```

#### iOS

Add API key to `ios/Runner/AppDelegate.swift`:

```swift
GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY")
```

### 5. Configure Firebase

#### Android

1. Download `google-services.json` from Firebase Console
2. Place in `android/app/` directory

#### iOS

1. Download `GoogleService-Info.plist` from Firebase Console
2. Place in `ios/Runner/` directory

### 6. Configure Permissions

#### Android (`android/app/src/main/AndroidManifest.xml`)

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

#### iOS (`ios/Runner/Info.plist`)

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to track your route</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>We need your location to track your route in the background</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>We need your location to track your route</string>
<key>UIBackgroundModes</key>
<array>
  <string>location</string>
  <string>fetch</string>
</array>
```

## Running the App

### Development

```bash
# Run on connected device/emulator
flutter run

# Run with specific device
flutter devices
flutter run -d device_id

# Hot reload: Press 'r' in terminal
# Hot restart: Press 'R' in terminal
```

### Build for Release

#### Android APK

```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

#### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

#### iOS

```bash
flutter build ios --release
# Open Xcode to archive and submit
```

## Key Features Explanation

### Background Location Tracking

The app continuously tracks employee location even when minimized using:

```dart
// lib/services/location_service.dart
class LocationService {
  // Uses background_location package
  // Configures tracking interval (30 seconds)
  // Filters based on accuracy
  // Stores locally if offline
}
```

### Geofencing (Auto Check-in/out)

Automatic detection when employee enters/exits shop geofence:

```dart
// lib/services/geofence_service.dart
class GeofenceService {
  // Monitors GPS updates
  // Calculates distance to assigned shops
  // Triggers check-in when within 100m
  // Triggers check-out when leaving geofence
}
```

### Offline Mode

All data is stored locally in SQLite when offline:

```dart
// lib/services/database_helper.dart
// Tables:
// - gps_logs (stores location updates)
// - shop_visits (stores check-in/out events)
// - routes_cache (caches today's routes)
// - shops_cache (caches shop data)
```

### Automatic Synchronization

Syncs offline data when connectivity is restored:

```dart
// lib/providers/sync_provider.dart
class SyncProvider {
  // Monitors connectivity
  // Batches offline data
  // Uploads to server
  // Handles conflicts (server wins)
}
```

## State Management

Uses Provider pattern for reactive state:

```dart
// Authentication
context.read<AuthProvider>().login(email, password);

// Location tracking
context.watch<LocationProvider>().currentLocation;

// Routes
context.read<RouteProvider>().loadTodayRoutes();

// Sync
context.watch<SyncProvider>().pendingSyncCount;
```

## Screens

### Login Screen
- Email/password authentication
- Location permission check
- Blocks login if location disabled
- Saves JWT token securely

### Home Screen (Dashboard)
- Today's route summary
- Visited vs remaining shops
- Quick navigation buttons
- Offline indicator
- Sync status

### Map Screen
- Google Maps integration
- Current location marker
- Route polyline
- Shop markers (color-coded)
- Shop details on tap

### Profile Screen
- Employee information
- Logout button
- App settings
- About section

## Testing

```bash
# Run unit tests
flutter test

# Run integration tests
flutter drive --target=test_driver/app.dart

# Code coverage
flutter test --coverage
```

## Debugging

```bash
# Enable Flutter DevTools
flutter pub global activate devtools
flutter pub global run devtools

# View logs
flutter logs

# Inspect app
flutter run --observatory-port=8888
```

## Common Issues

### Issue: Location not updating
**Solution:** 
- Check location permissions
- Ensure GPS is enabled
- Verify background location permission (Android 10+)

### Issue: Google Maps not showing
**Solution:**
- Verify API key is correct
- Enable Maps SDK in Google Cloud Console
- Check AndroidManifest.xml / Info.plist

### Issue: Offline data not syncing
**Solution:**
- Check internet connectivity
- Verify API server is reachable
- Check sync logs in app

### Issue: Firebase notifications not working
**Solution:**
- Verify google-services.json / GoogleService-Info.plist
- Check FCM server key in backend
- Test with Firebase Console

## Performance Optimization

- GPS updates: Every 30 seconds (configurable)
- Battery optimization: Uses geolocation accuracy filtering
- Network optimization: Batches offline sync (100 records max)
- Memory optimization: Cleans old GPS logs (30+ days)

## Security

- JWT tokens stored in Flutter Secure Storage
- HTTPS for API communication
- API token included in all authenticated requests
- Automatic token refresh on expiry

## Deployment

### Android (Google Play Store)

1. Generate signed APK/AAB
2. Configure app signing
3. Upload to Play Console
4. Submit for review

### iOS (App Store)

1. Configure signing in Xcode
2. Archive app
3. Upload to App Store Connect
4. Submit for review

## Production Checklist

- [ ] Update API base URL to production server
- [ ] Configure proper Firebase project
- [ ] Set up proper Google Maps API key (with restrictions)
- [ ] Test on physical devices (Android & iOS)
- [ ] Test offline mode thoroughly
- [ ] Test background tracking for extended periods
- [ ] Configure app signing (Android & iOS)
- [ ] Prepare app icons and splash screens
- [ ] Test push notifications
- [ ] Verify geofencing accuracy
- [ ] Review privacy policy
- [ ] Test on various Android versions
- [ ] Test on various iOS versions
- [ ] Performance profiling
- [ ] Battery consumption testing

## Support & Maintenance

### Logs Location

- Android: `/data/data/com.yourapp.employee_tracking/app_flutter/`
- iOS: Use Xcode console

### Crash Reporting

Integrate Firebase Crashlytics:

```yaml
# pubspec.yaml
dependencies:
  firebase_crashlytics: ^3.4.8
```

### Analytics

Integrate Firebase Analytics:

```yaml
# pubspec.yaml
dependencies:
  firebase_analytics: ^10.7.4
```

## Version History

- **v1.0.0** - Initial release
  - Login/logout functionality
  - GPS tracking
  - Geofencing
  - Offline mode
  - Route visualization

## License

Proprietary - All rights reserved

## Contact

For technical support, contact your system administrator.
