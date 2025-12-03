import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';
import '../models/models.dart';

class SyncProvider with ChangeNotifier {
  final ApiService apiService;
  final DatabaseHelper databaseHelper;
  final NotificationService? notificationService;

  bool _isOnline = false;
  bool _isSyncing = false;
  int _pendingSyncCount = 0;
  DateTime? _lastSyncTime;
  String? _errorMessage;
  
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _autoSyncTimer;

  // Auto-sync interval (5 minutes)
  static const int autoSyncIntervalMinutes = 5;

  SyncProvider({
    required this.apiService,
    required this.databaseHelper,
    this.notificationService,
  }) {
    _initialize();
  }

  // Getters
  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  int get pendingSyncCount => _pendingSyncCount;
  DateTime? get lastSyncTime => _lastSyncTime;
  String? get errorMessage => _errorMessage;
  bool get hasPendingSync => _pendingSyncCount > 0;

  /// Initialize sync provider
  Future<void> _initialize() async {
    await _checkConnectivity();
    await _updatePendingSyncCount();
    _startConnectivityMonitoring();
    _startAutoSync();
  }

  /// Check connectivity
  Future<void> _checkConnectivity() async {
    try {
      var connectivityResult = await Connectivity().checkConnectivity();
      _isOnline = connectivityResult.first != ConnectivityResult.none;
      notifyListeners();
    } catch (e) {
      debugPrint('Error checking connectivity: $e');
      _isOnline = false;
    }
  }

  /// Start monitoring connectivity changes
  void _startConnectivityMonitoring() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) async {
      bool wasOnline = _isOnline;
      _isOnline = results.first != ConnectivityResult.none;
      
      debugPrint('Connectivity changed: $_isOnline');
      notifyListeners();

      // If just came online and have pending sync, trigger sync
      if (!wasOnline && _isOnline && _pendingSyncCount > 0) {
        debugPrint('Back online with pending sync, triggering sync...');
        await syncData();
      }
    });
  }

  /// Start auto-sync timer
  void _startAutoSync() {
    _autoSyncTimer = Timer.periodic(
      Duration(minutes: autoSyncIntervalMinutes),
      (timer) async {
        if (_isOnline && _pendingSyncCount > 0 && !_isSyncing) {
          debugPrint('Auto-sync triggered');
          await syncData();
        }
      },
    );
  }

  /// Update pending sync count
  Future<void> _updatePendingSyncCount() async {
    try {
      _pendingSyncCount = await databaseHelper.getUnsyncedCount();
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating pending sync count: $e');
    }
  }

  /// Sync all offline data
  Future<bool> syncData() async {
    if (_isSyncing) {
      debugPrint('Sync already in progress');
      return false;
    }

    if (!_isOnline) {
      debugPrint('Cannot sync: offline');
      _errorMessage = 'No internet connection';
      notifyListeners();
      return false;
    }

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      int totalSynced = 0;

      // Sync GPS logs
      List<GPSLog> unsyncedGPSLogs = await databaseHelper.getUnsyncedGPSLogs();
      if (unsyncedGPSLogs.isNotEmpty) {
        debugPrint('Syncing ${unsyncedGPSLogs.length} GPS logs...');
        
        // Batch sync (max 100 at a time)
        for (int i = 0; i < unsyncedGPSLogs.length; i += 100) {
          int end = (i + 100 < unsyncedGPSLogs.length) 
              ? i + 100 
              : unsyncedGPSLogs.length;
          List<GPSLog> batch = unsyncedGPSLogs.sublist(i, end);
          
          try {
            await apiService.logGPSBatch(batch);
            
            // Mark as synced
            List<int> ids = batch.map((log) => log.id).toList();
            await databaseHelper.markGPSLogsSynced(ids);
            
            totalSynced += batch.length;
            debugPrint('Synced ${batch.length} GPS logs');
          } catch (e) {
            debugPrint('Error syncing GPS batch: $e');
          }
        }
      }

      // Sync shop visits
      List<ShopVisit> unsyncedVisits = await databaseHelper.getUnsyncedShopVisits();
      if (unsyncedVisits.isNotEmpty) {
        debugPrint('Syncing ${unsyncedVisits.length} shop visits...');
        
        for (var visit in unsyncedVisits) {
          try {
            // Check in
            await apiService.shopCheckIn(
              visit.shopId,
              visit.checkInLatitude,
              visit.checkInLongitude,
              visit.notes,
            );

            // Check out if completed
            if (visit.checkOutTime != null) {
              await apiService.shopCheckOut(
                visit.shopId,
                visit.checkOutLatitude!,
                visit.checkOutLongitude!,
                visit.notes,
              );
            }

            // Mark as synced
            await databaseHelper.markShopVisitsSynced([visit.id]);
            totalSynced++;
            
            debugPrint('Synced shop visit ${visit.id}');
          } catch (e) {
            debugPrint('Error syncing shop visit: $e');
          }
        }
      }

      _lastSyncTime = DateTime.now();
      await _updatePendingSyncCount();

      // Show notification if synced items
      if (totalSynced > 0 && notificationService != null) {
        await notificationService!.showSyncCompletedNotification(totalSynced);
      }

      debugPrint('Sync completed: $totalSynced items synced');

      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error during sync: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  /// Force sync now
  Future<bool> forceSyncNow() async {
    await _checkConnectivity();
    return await syncData();
  }

  /// Clear all offline data
  Future<void> clearOfflineData() async {
    try {
      await databaseHelper.clearAllData();
      await _updatePendingSyncCount();
      _lastSyncTime = null;
      
      debugPrint('Offline data cleared');
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing offline data: $e');
    }
  }

  /// Get sync status message
  String getSyncStatusMessage() {
    if (_isSyncing) {
      return 'Syncing...';
    }

    if (!_isOnline) {
      return 'Offline';
    }

    if (_pendingSyncCount > 0) {
      return '$_pendingSyncCount items pending sync';
    }

    if (_lastSyncTime != null) {
      Duration diff = DateTime.now().difference(_lastSyncTime!);
      if (diff.inMinutes < 1) {
        return 'Synced just now';
      } else if (diff.inMinutes < 60) {
        return 'Synced ${diff.inMinutes}m ago';
      } else {
        return 'Synced ${diff.inHours}h ago';
      }
    }

    return 'All synced';
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Dispose
  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}
