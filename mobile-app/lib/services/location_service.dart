import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:background_location/background_location.dart';
import 'package:flutter/foundation.dart';
import 'api_service.dart';
import 'database_helper.dart';
import '../models/models.dart';

class LocationService {
  final ApiService _apiService;
  final DatabaseHelper _databaseHelper;
  
  StreamSubscription<Position>? _positionStreamSubscription;
  Timer? _locationLogTimer;
  Position? _currentPosition;
  bool _isTracking = false;
  bool _backgroundTrackingEnabled = false;

  // Location update interval (30 seconds)
  static const int locationUpdateInterval = 30;
  
  // Minimum distance change to log (meters)
  static const double minDistanceChange = 10.0;

  LocationService(this._apiService, this._databaseHelper);

  // Getters
  Position? get currentPosition => _currentPosition;
  bool get isTracking => _isTracking;
  bool get backgroundTrackingEnabled => _backgroundTrackingEnabled;

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Check location permission status
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Request location permission
  Future<LocationPermission> requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    
    if (permission == LocationPermission.deniedForever) {
      // User denied permission forever, cannot request again
      return permission;
    }

    // For background tracking, need always permission
    if (permission == LocationPermission.whileInUse) {
      // Try to upgrade to always allow
      permission = await Geolocator.requestPermission();
    }

    return permission;
  }

  /// Get current location once
  Future<Position?> getCurrentLocation() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied');
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      _currentPosition = position;
      return position;
    } catch (e) {
      debugPrint('Error getting current location: $e');
      return null;
    }
  }

  /// Start tracking location (foreground)
  Future<void> startTracking() async {
    if (_isTracking) {
      debugPrint('Location tracking already started');
      return;
    }

    try {
      // Check permissions first
      LocationPermission permission = await checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        permission = await requestPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          throw Exception('Location permission not granted');
        }
      }

      // Start listening to position stream
      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      );

      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          _currentPosition = position;
          debugPrint('Location updated: ${position.latitude}, ${position.longitude}');
        },
        onError: (error) {
          debugPrint('Error in position stream: $error');
        },
      );

      // Start periodic logging (every 30 seconds)
      _startPeriodicLogging();

      _isTracking = true;
      debugPrint('Location tracking started');
    } catch (e) {
      debugPrint('Error starting location tracking: $e');
      rethrow;
    }
  }

  /// Stop tracking location
  Future<void> stopTracking() async {
    if (!_isTracking) return;

    await _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;

    _locationLogTimer?.cancel();
    _locationLogTimer = null;

    _isTracking = false;
    debugPrint('Location tracking stopped');
  }

  /// Start background location tracking
  Future<void> startBackgroundTracking() async {
    if (_backgroundTrackingEnabled) {
      debugPrint('Background tracking already enabled');
      return;
    }

    try {
      // Check permissions
      LocationPermission permission = await checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        throw Exception('Background location permission not granted');
      }

      // Configure background location
      await BackgroundLocation.setAndroidNotification(
        title: 'Employee Tracking',
        message: 'Your location is being tracked',
        icon: '@mipmap/ic_launcher',
      );

      await BackgroundLocation.setAndroidConfiguration(1000 * 30); // 30 seconds

      // Start background tracking
      await BackgroundLocation.startLocationService(
        distanceFilter: 10.0,
      );

      // Listen to background location updates
      BackgroundLocation.getLocationUpdates((location) {
        debugPrint('Background location: ${location.latitude}, ${location.longitude}');
        
        // Update current position
        _currentPosition = Position(
          latitude: location.latitude ?? 0,
          longitude: location.longitude ?? 0,
          timestamp: DateTime.now(),
          accuracy: location.accuracy ?? 0,
          altitude: location.altitude ?? 0,
          heading: location.bearing ?? 0,
          speed: location.speed ?? 0,
          speedAccuracy: 0,
          headingAccuracy: 0.0,
          altitudeAccuracy: 0.0,
        );

        // Log location
        _logLocation(_currentPosition!);
      });

      _backgroundTrackingEnabled = true;
      debugPrint('Background location tracking started');
    } catch (e) {
      debugPrint('Error starting background tracking: $e');
      rethrow;
    }
  }

  /// Stop background location tracking
  Future<void> stopBackgroundTracking() async {
    if (!_backgroundTrackingEnabled) return;

    await BackgroundLocation.stopLocationService();
    _backgroundTrackingEnabled = false;
    debugPrint('Background location tracking stopped');
  }

  /// Periodic logging timer (every 30 seconds)
  void _startPeriodicLogging() {
    _locationLogTimer = Timer.periodic(
      const Duration(seconds: locationUpdateInterval),
      (timer) async {
        if (_currentPosition != null) {
          await _logLocation(_currentPosition!);
        }
      },
    );
  }

  /// Log location to server and local database
  Future<void> _logLocation(Position position) async {
    try {
      // Create GPS log object
      final gpsLog = GPSLog(
        id: 0, // Will be auto-generated
        employeeId: 0, // Will be set by API
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: DateTime.now(),
        batteryLevel: null, // Can be implemented with battery_plus package
        isSynced: false,
      );

      // Try to log to server
      try {
        await _apiService.logGPS(
          position.latitude,
          position.longitude,
          position.accuracy,
        );
        debugPrint('GPS logged to server successfully');
      } catch (e) {
        debugPrint('Failed to log GPS to server: $e');
        // Save to local database for later sync
        await _databaseHelper.insertGPSLog(gpsLog);
        debugPrint('GPS saved to local database for sync');
      }
    } catch (e) {
      debugPrint('Error logging location: $e');
    }
  }

  /// Manually log current location
  Future<bool> logCurrentLocation() async {
    if (_currentPosition == null) {
      _currentPosition = await getCurrentLocation();
    }

    if (_currentPosition != null) {
      await _logLocation(_currentPosition!);
      return true;
    }

    return false;
  }

  /// Calculate distance between two coordinates (Haversine formula)
  double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  /// Check if within geofence radius
  bool isWithinGeofence(
    double lat,
    double lon,
    double targetLat,
    double targetLon,
    double radiusMeters,
  ) {
    double distance = calculateDistance(lat, lon, targetLat, targetLon);
    return distance <= radiusMeters;
  }

  /// Open location settings
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  /// Open app settings
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  /// Cleanup and dispose
  void dispose() {
    stopTracking();
    stopBackgroundTracking();
  }
}
