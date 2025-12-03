import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

// Top-level function to handle background messages
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling background message: ${message.messageId}');
  debugPrint('Title: ${message.notification?.title}');
  debugPrint('Body: ${message.notification?.body}');
}

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = 
      FlutterLocalNotificationsPlugin();
  
  String? _fcmToken;
  bool _initialized = false;

  // Getters
  String? get fcmToken => _fcmToken;
  bool get initialized => _initialized;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_initialized) {
      debugPrint('Notification service already initialized');
      return;
    }

    try {
      // Request permission (iOS)
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('User granted permission: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('User denied notification permission');
        return;
      }

      // Initialize local notifications
      await _initializeLocalNotifications();

      // Get FCM token
      _fcmToken = await _firebaseMessaging.getToken();
      debugPrint('FCM Token: $_fcmToken');

      // Listen to token refresh
      _firebaseMessaging.onTokenRefresh.listen((token) {
        _fcmToken = token;
        debugPrint('FCM Token refreshed: $token');
        // TODO: Send updated token to server
      });

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle background messages
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Handle notification tap when app is in background/terminated
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Check if app was opened from a notification
      RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      _initialized = true;
      debugPrint('Notification service initialized');
    } catch (e) {
      debugPrint('Error initializing notification service: $e');
      rethrow;
    }
  }

  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    debugPrint('Local notifications initialized');
  }

  /// Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Received foreground message: ${message.messageId}');
    
    // Show local notification
    _showLocalNotification(
      title: message.notification?.title ?? 'Notification',
      body: message.notification?.body ?? '',
      payload: message.data.toString(),
    );
  }

  /// Handle notification tap
  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('Notification tapped: ${message.messageId}');
    debugPrint('Data: ${message.data}');
    
    // Navigate to specific screen based on notification data
    // This will be handled by the app's navigation logic
  }

  /// Handle local notification tap
  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Local notification tapped: ${response.payload}');
    // Handle navigation based on payload
  }

  /// Show local notification
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'employee_tracking_channel',
      'Employee Tracking',
      channelDescription: 'Notifications for employee tracking app',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iOSDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecond, // Unique ID
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  /// Show custom local notification (without FCM)
  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _showLocalNotification(
      title: title,
      body: body,
      payload: payload,
    );
  }

  /// Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('Subscribed to topic: $topic');
    } catch (e) {
      debugPrint('Error subscribing to topic: $e');
    }
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('Unsubscribed from topic: $topic');
    } catch (e) {
      debugPrint('Error unsubscribing from topic: $e');
    }
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
    debugPrint('All notifications cancelled');
  }

  /// Cancel specific notification
  Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id);
    debugPrint('Notification $id cancelled');
  }

  /// Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _localNotifications.pendingNotificationRequests();
  }

  /// Notification types for different events
  Future<void> showRouteAssignmentNotification(String routeName) async {
    await showNotification(
      title: 'New Route Assigned',
      body: 'You have been assigned to route: $routeName',
      payload: 'route_assignment',
    );
  }

  Future<void> showShopCheckInNotification(String shopName) async {
    await showNotification(
      title: 'Checked In',
      body: 'Successfully checked in to $shopName',
      payload: 'shop_checkin',
    );
  }

  Future<void> showShopCheckOutNotification(String shopName, int durationMinutes) async {
    await showNotification(
      title: 'Checked Out',
      body: 'Checked out from $shopName. Duration: $durationMinutes minutes',
      payload: 'shop_checkout',
    );
  }

  Future<void> showRouteCompletedNotification(String routeName) async {
    await showNotification(
      title: 'Route Completed',
      body: 'You have completed route: $routeName',
      payload: 'route_completed',
    );
  }

  Future<void> showSyncCompletedNotification(int itemsSynced) async {
    await showNotification(
      title: 'Sync Completed',
      body: '$itemsSynced items synced successfully',
      payload: 'sync_completed',
    );
  }

  Future<void> showGeofenceEntryNotification(String shopName) async {
    await showNotification(
      title: 'Entering Shop Area',
      body: 'You are entering $shopName geofence area',
      payload: 'geofence_entry',
    );
  }

  Future<void> showGeofenceExitNotification(String shopName) async {
    await showNotification(
      title: 'Leaving Shop Area',
      body: 'You are leaving $shopName geofence area',
      payload: 'geofence_exit',
    );
  }

  Future<void> showLocationDisabledNotification() async {
    await showNotification(
      title: 'Location Disabled',
      body: 'Please enable location services to continue tracking',
      payload: 'location_disabled',
    );
  }

  Future<void> showOfflineModeNotification() async {
    await showNotification(
      title: 'Offline Mode',
      body: 'App is working offline. Data will sync when online.',
      payload: 'offline_mode',
    );
  }

  Future<void> showBatteryLowNotification() async {
    await showNotification(
      title: 'Battery Low',
      body: 'Battery is low. Location tracking may be affected.',
      payload: 'battery_low',
    );
  }

  /// Dispose resources
  void dispose() {
    // Firebase Messaging doesn't need explicit disposal
    debugPrint('Notification service disposed');
  }
}
