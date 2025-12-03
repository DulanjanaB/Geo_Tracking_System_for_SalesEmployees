import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'api_service.dart';
import 'database_helper.dart';
import 'location_service.dart';
import '../models/models.dart';

class GeofenceService {
  final ApiService _apiService;
  final DatabaseHelper _databaseHelper;
  final LocationService _locationService;
  
  Timer? _geofenceCheckTimer;
  List<Shop> _assignedShops = [];
  Map<int, ShopVisit> _activeVisits = {}; // shopId -> ShopVisit
  Map<int, DateTime> _lastCheckInTime = {}; // shopId -> timestamp
  bool _isMonitoring = false;

  // Geofence radius (meters)
  static const double geofenceRadius = 100.0;
  
  // Minimum time at shop before considering it a valid visit (seconds)
  static const int minTimeAtShop = 300; // 5 minutes
  
  // Geofence check interval (seconds)
  static const int checkInterval = 15;

  GeofenceService(
    this._apiService,
    this._databaseHelper,
    this._locationService,
  );

  // Getters
  bool get isMonitoring => _isMonitoring;
  List<Shop> get assignedShops => _assignedShops;
  Map<int, ShopVisit> get activeVisits => _activeVisits;

  /// Load assigned shops from today's routes
  Future<void> loadAssignedShops(List<RouteModel> routes) async {
    try {
      _assignedShops.clear();
      
      for (var route in routes) {
        _assignedShops.addAll(route.shops);
      }

      debugPrint('Loaded ${_assignedShops.length} assigned shops for geofencing');
    } catch (e) {
      debugPrint('Error loading assigned shops: $e');
    }
  }

  /// Start monitoring geofences
  Future<void> startMonitoring() async {
    if (_isMonitoring) {
      debugPrint('Geofence monitoring already started');
      return;
    }

    if (_assignedShops.isEmpty) {
      debugPrint('No shops to monitor');
      return;
    }

    // Start periodic geofence checks
    _geofenceCheckTimer = Timer.periodic(
      const Duration(seconds: checkInterval),
      (timer) async {
        await _checkGeofences();
      },
    );

    _isMonitoring = true;
    debugPrint('Geofence monitoring started');
  }

  /// Stop monitoring geofences
  void stopMonitoring() {
    _geofenceCheckTimer?.cancel();
    _geofenceCheckTimer = null;
    _isMonitoring = false;
    debugPrint('Geofence monitoring stopped');
  }

  /// Check all geofences
  Future<void> _checkGeofences() async {
    try {
      Position? currentPosition = _locationService.currentPosition;
      
      if (currentPosition == null) {
        debugPrint('Current position not available for geofence check');
        return;
      }

      for (var shop in _assignedShops) {
        await _checkShopGeofence(shop, currentPosition);
      }
    } catch (e) {
      debugPrint('Error checking geofences: $e');
    }
  }

  /// Check geofence for a specific shop
  Future<void> _checkShopGeofence(Shop shop, Position currentPosition) async {
    try {
      double distance = _locationService.calculateDistance(
        currentPosition.latitude,
        currentPosition.longitude,
        shop.latitude,
        shop.longitude,
      );

      bool isWithinGeofence = distance <= geofenceRadius;
      bool hasActiveVisit = _activeVisits.containsKey(shop.id);

      if (isWithinGeofence && !hasActiveVisit) {
        // Entered geofence
        await _handleGeofenceEntry(shop, currentPosition);
      } else if (!isWithinGeofence && hasActiveVisit) {
        // Exited geofence
        await _handleGeofenceExit(shop, currentPosition);
      } else if (isWithinGeofence && hasActiveVisit) {
        // Still inside geofence
        debugPrint('Still at ${shop.name}, distance: ${distance.toStringAsFixed(1)}m');
      }
    } catch (e) {
      debugPrint('Error checking shop geofence: $e');
    }
  }

  /// Handle geofence entry (automatic check-in)
  Future<void> _handleGeofenceEntry(Shop shop, Position position) async {
    try {
      // Record the first time we detected entry
      if (!_lastCheckInTime.containsKey(shop.id)) {
        _lastCheckInTime[shop.id] = DateTime.now();
        debugPrint('First detection at ${shop.name}, waiting ${minTimeAtShop}s to confirm...');
        return;
      }

      // Check if we've been here long enough
      DateTime firstDetection = _lastCheckInTime[shop.id]!;
      int secondsAtShop = DateTime.now().difference(firstDetection).inSeconds;

      if (secondsAtShop < minTimeAtShop) {
        debugPrint('At ${shop.name} for $secondsAtShop seconds, need ${minTimeAtShop}s');
        return;
      }

      debugPrint('Entered geofence: ${shop.name} (${shop.id})');
      debugPrint('Distance: ${_locationService.calculateDistance(position.latitude, position.longitude, shop.latitude, shop.longitude).toStringAsFixed(1)}m');

      // Create shop visit
      final shopVisit = ShopVisit(
        id: 0,
        employeeId: 0, // Will be set by API
        shopId: shop.id,
        routeId: 0, // Will be set by API
        checkInTime: DateTime.now(),
        checkInLatitude: position.latitude,
        checkInLongitude: position.longitude,
        checkOutTime: null,
        checkOutLatitude: null,
        checkOutLongitude: null,
        notes: 'Auto check-in via geofence',
        isSynced: false,
      );

      // Try to check in via API
      try {
        await _apiService.shopCheckIn(
          shop.id,
          position.latitude,
          position.longitude,
          'Auto check-in via geofence',
        );
        
        debugPrint('Successfully checked in to ${shop.name}');
        
        // Store active visit
        _activeVisits[shop.id] = shopVisit;
      } catch (e) {
        debugPrint('Failed to check in to server: $e');
        
        // Save to local database for later sync
        await _databaseHelper.insertShopVisit(shopVisit);
        _activeVisits[shop.id] = shopVisit;
        
        debugPrint('Check-in saved locally for sync');
      }

      // Clear the first detection time
      _lastCheckInTime.remove(shop.id);
    } catch (e) {
      debugPrint('Error handling geofence entry: $e');
    }
  }

  /// Handle geofence exit (automatic check-out)
  Future<void> _handleGeofenceExit(Shop shop, Position position) async {
    try {
      debugPrint('Exited geofence: ${shop.name} (${shop.id})');

      ShopVisit? activeVisit = _activeVisits[shop.id];
      
      if (activeVisit == null) {
        debugPrint('No active visit found for ${shop.name}');
        return;
      }

      // Calculate duration
      int durationMinutes = DateTime.now().difference(activeVisit.checkInTime).inMinutes;
      debugPrint('Visit duration: $durationMinutes minutes');

      // Update shop visit with check-out info
      final updatedVisit = ShopVisit(
        id: activeVisit.id,
        employeeId: activeVisit.employeeId,
        shopId: activeVisit.shopId,
        routeId: activeVisit.routeId,
        checkInTime: activeVisit.checkInTime,
        checkInLatitude: activeVisit.checkInLatitude,
        checkInLongitude: activeVisit.checkInLongitude,
        checkOutTime: DateTime.now(),
        checkOutLatitude: position.latitude,
        checkOutLongitude: position.longitude,
        notes: activeVisit.notes,
        isSynced: false,
      );

      // Try to check out via API
      try {
        await _apiService.shopCheckOut(
          shop.id,
          position.latitude,
          position.longitude,
          null,
        );
        
        debugPrint('Successfully checked out from ${shop.name}');
        
        // Remove from active visits
        _activeVisits.remove(shop.id);
      } catch (e) {
        debugPrint('Failed to check out from server: $e');
        
        // Update local database for later sync
        await _databaseHelper.updateShopVisit(updatedVisit);
        _activeVisits.remove(shop.id);
        
        debugPrint('Check-out saved locally for sync');
      }

      // Clear last check-in time
      _lastCheckInTime.remove(shop.id);
    } catch (e) {
      debugPrint('Error handling geofence exit: $e');
    }
  }

  /// Manually check in to a shop
  Future<bool> manualCheckIn(Shop shop, String? notes) async {
    try {
      Position? position = _locationService.currentPosition;
      
      if (position == null) {
        debugPrint('Cannot check in: current position not available');
        return false;
      }

      // Check if within geofence
      double distance = _locationService.calculateDistance(
        position.latitude,
        position.longitude,
        shop.latitude,
        shop.longitude,
      );

      if (distance > geofenceRadius) {
        debugPrint('Cannot check in: too far from shop (${distance.toStringAsFixed(1)}m)');
        return false;
      }

      // Check if already checked in
      if (_activeVisits.containsKey(shop.id)) {
        debugPrint('Already checked in to ${shop.name}');
        return false;
      }

      debugPrint('Manual check-in to ${shop.name}');

      // Create shop visit
      final shopVisit = ShopVisit(
        id: 0,
        employeeId: 0,
        shopId: shop.id,
        routeId: 0,
        checkInTime: DateTime.now(),
        checkInLatitude: position.latitude,
        checkInLongitude: position.longitude,
        checkOutTime: null,
        checkOutLatitude: null,
        checkOutLongitude: null,
        notes: notes ?? 'Manual check-in',
        isSynced: false,
      );

      // Try to check in via API
      try {
        await _apiService.shopCheckIn(
          shop.id,
          position.latitude,
          position.longitude,
          notes ?? 'Manual check-in',
        );
        
        _activeVisits[shop.id] = shopVisit;
        return true;
      } catch (e) {
        debugPrint('Failed to check in to server: $e');
        
        // Save to local database
        await _databaseHelper.insertShopVisit(shopVisit);
        _activeVisits[shop.id] = shopVisit;
        
        return true;
      }
    } catch (e) {
      debugPrint('Error in manual check-in: $e');
      return false;
    }
  }

  /// Manually check out from a shop
  Future<bool> manualCheckOut(Shop shop, String? notes) async {
    try {
      Position? position = _locationService.currentPosition;
      
      if (position == null) {
        debugPrint('Cannot check out: current position not available');
        return false;
      }

      // Check if there's an active visit
      if (!_activeVisits.containsKey(shop.id)) {
        debugPrint('No active visit to ${shop.name}');
        return false;
      }

      debugPrint('Manual check-out from ${shop.name}');

      // Try to check out via API
      try {
        await _apiService.shopCheckOut(
          shop.id,
          position.latitude,
          position.longitude,
          notes,
        );
        
        _activeVisits.remove(shop.id);
        return true;
      } catch (e) {
        debugPrint('Failed to check out from server: $e');
        
        // Update local database
        ShopVisit activeVisit = _activeVisits[shop.id]!;
        final updatedVisit = ShopVisit(
          id: activeVisit.id,
          employeeId: activeVisit.employeeId,
          shopId: activeVisit.shopId,
          routeId: activeVisit.routeId,
          checkInTime: activeVisit.checkInTime,
          checkInLatitude: activeVisit.checkInLatitude,
          checkInLongitude: activeVisit.checkInLongitude,
          checkOutTime: DateTime.now(),
          checkOutLatitude: position.latitude,
          checkOutLongitude: position.longitude,
          notes: notes ?? activeVisit.notes,
          isSynced: false,
        );
        
        await _databaseHelper.updateShopVisit(updatedVisit);
        _activeVisits.remove(shop.id);
        
        return true;
      }
    } catch (e) {
      debugPrint('Error in manual check-out: $e');
      return false;
    }
  }

  /// Get nearest shop from current location
  Shop? getNearestShop() {
    Position? position = _locationService.currentPosition;
    
    if (position == null || _assignedShops.isEmpty) {
      return null;
    }

    Shop? nearestShop;
    double minDistance = double.infinity;

    for (var shop in _assignedShops) {
      double distance = _locationService.calculateDistance(
        position.latitude,
        position.longitude,
        shop.latitude,
        shop.longitude,
      );

      if (distance < minDistance) {
        minDistance = distance;
        nearestShop = shop;
      }
    }

    return nearestShop;
  }

  /// Get distance to shop
  double? getDistanceToShop(Shop shop) {
    Position? position = _locationService.currentPosition;
    
    if (position == null) {
      return null;
    }

    return _locationService.calculateDistance(
      position.latitude,
      position.longitude,
      shop.latitude,
      shop.longitude,
    );
  }

  /// Check if currently at any shop
  bool isAtAnyShop() {
    return _activeVisits.isNotEmpty;
  }

  /// Get current shop (if checked in)
  Shop? getCurrentShop() {
    if (_activeVisits.isEmpty) {
      return null;
    }

    int currentShopId = _activeVisits.keys.first;
    return _assignedShops.firstWhere(
      (shop) => shop.id == currentShopId,
      orElse: () => _assignedShops.first,
    );
  }

  /// Cleanup and dispose
  void dispose() {
    stopMonitoring();
    _assignedShops.clear();
    _activeVisits.clear();
    _lastCheckInTime.clear();
  }
}
