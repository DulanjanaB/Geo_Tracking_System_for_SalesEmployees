import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';

class LocationProvider with ChangeNotifier {
  final LocationService locationService;
  final DatabaseHelper? databaseHelper;

  Position? _currentPosition;
  bool _isTracking = false;
  bool _backgroundTrackingEnabled = false;
  bool _hasLocationPermission = false;
  bool _isLocationServiceEnabled = false;
  String? _errorMessage;

  LocationProvider({
    required this.locationService,
    this.databaseHelper,
  });

  // Getters
  Position? get currentPosition => _currentPosition;
  bool get isTracking => _isTracking;
  bool get backgroundTrackingEnabled => _backgroundTrackingEnabled;
  bool get hasLocationPermission => _hasLocationPermission;
  bool get isLocationServiceEnabled => _isLocationServiceEnabled;
  String? get errorMessage => _errorMessage;

  double? get currentLatitude => _currentPosition?.latitude;
  double? get currentLongitude => _currentPosition?.longitude;
  double? get currentAccuracy => _currentPosition?.accuracy;
  DateTime? get lastUpdateTime => _currentPosition?.timestamp;

  /// Initialize location tracking
  Future<void> initialize() async {
    await checkLocationPermission();
    await checkLocationService();
    
    // Update current position from location service
    _currentPosition = locationService.currentPosition;
    notifyListeners();
  }

  /// Check location service status
  Future<bool> checkLocationService() async {
    try {
      _isLocationServiceEnabled = await locationService.isLocationServiceEnabled();
      notifyListeners();
      return _isLocationServiceEnabled;
    } catch (e) {
      debugPrint('Error checking location service: $e');
      return false;
    }
  }

  /// Check location permission
  Future<bool> checkLocationPermission() async {
    try {
      LocationPermission permission = await locationService.checkPermission();
      _hasLocationPermission = permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      notifyListeners();
      return _hasLocationPermission;
    } catch (e) {
      debugPrint('Error checking location permission: $e');
      return false;
    }
  }

  /// Request location permission
  Future<bool> requestLocationPermission() async {
    try {
      LocationPermission permission = await locationService.requestPermission();
      _hasLocationPermission = permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      
      if (!_hasLocationPermission) {
        if (permission == LocationPermission.deniedForever) {
          _errorMessage = 'Location permission denied permanently. Please enable in settings.';
        } else {
          _errorMessage = 'Location permission denied. Please grant permission.';
        }
      } else {
        _errorMessage = null;
      }

      notifyListeners();
      return _hasLocationPermission;
    } catch (e) {
      debugPrint('Error requesting location permission: $e');
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Get current location
  Future<bool> getCurrentLocation() async {
    try {
      _currentPosition = await locationService.getCurrentLocation();
      
      if (_currentPosition != null) {
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Unable to get current location';
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint('Error getting current location: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Start location tracking
  Future<bool> startTracking() async {
    try {
      // Check prerequisites
      if (!_isLocationServiceEnabled) {
        await checkLocationService();
        if (!_isLocationServiceEnabled) {
          _errorMessage = 'Location service is disabled. Please enable it.';
          notifyListeners();
          return false;
        }
      }

      if (!_hasLocationPermission) {
        bool granted = await requestLocationPermission();
        if (!granted) {
          return false;
        }
      }

      // Start tracking
      await locationService.startTracking();
      _isTracking = true;
      _errorMessage = null;

      // Update position periodically
      _startPositionUpdates();

      debugPrint('Location tracking started');
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error starting location tracking: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isTracking = false;
      notifyListeners();
      return false;
    }
  }

  /// Stop location tracking
  Future<void> stopTracking() async {
    try {
      await locationService.stopTracking();
      _isTracking = false;
      
      debugPrint('Location tracking stopped');
      notifyListeners();
    } catch (e) {
      debugPrint('Error stopping location tracking: $e');
    }
  }

  /// Start background tracking
  Future<bool> startBackgroundTracking() async {
    try {
      // Check prerequisites
      if (!_hasLocationPermission) {
        bool granted = await requestLocationPermission();
        if (!granted) {
          _errorMessage = 'Background tracking requires location permission';
          notifyListeners();
          return false;
        }
      }

      await locationService.startBackgroundTracking();
      _backgroundTrackingEnabled = true;
      _errorMessage = null;

      debugPrint('Background tracking started');
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error starting background tracking: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _backgroundTrackingEnabled = false;
      notifyListeners();
      return false;
    }
  }

  /// Stop background tracking
  Future<void> stopBackgroundTracking() async {
    try {
      await locationService.stopBackgroundTracking();
      _backgroundTrackingEnabled = false;

      debugPrint('Background tracking stopped');
      notifyListeners();
    } catch (e) {
      debugPrint('Error stopping background tracking: $e');
    }
  }

  /// Update position from location service
  void _startPositionUpdates() {
    // Poll for position updates every 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (_isTracking) {
        _currentPosition = locationService.currentPosition;
        notifyListeners();
        _startPositionUpdates();
      }
    });
  }

  /// Log current location manually
  Future<bool> logCurrentLocation() async {
    try {
      bool success = await locationService.logCurrentLocation();
      
      if (success) {
        _currentPosition = locationService.currentPosition;
        notifyListeners();
      }
      
      return success;
    } catch (e) {
      debugPrint('Error logging current location: $e');
      return false;
    }
  }

  /// Calculate distance to coordinates
  double? calculateDistance(double latitude, double longitude) {
    if (_currentPosition == null) return null;

    return locationService.calculateDistance(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      latitude,
      longitude,
    );
  }

  /// Check if within geofence
  bool isWithinGeofence(
    double targetLat,
    double targetLon,
    double radiusMeters,
  ) {
    if (_currentPosition == null) return false;

    return locationService.isWithinGeofence(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      targetLat,
      targetLon,
      radiusMeters,
    );
  }

  /// Open location settings
  Future<void> openLocationSettings() async {
    await locationService.openLocationSettings();
  }

  /// Open app settings
  Future<void> openAppSettings() async {
    await locationService.openAppSettings();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Dispose
  @override
  void dispose() {
    locationService.dispose();
    super.dispose();
  }
}
