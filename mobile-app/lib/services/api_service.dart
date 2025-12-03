import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/models.dart';

class ApiService {
  static const String baseUrl = 'http://YOUR_SERVER_IP:8000/api';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Get auth token
  Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  // Save auth token
  Future<void> saveToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  // Clear auth token
  Future<void> clearToken() async {
    await _storage.delete(key: 'auth_token');
  }

  // Get headers with auth token
  Future<Map<String, String>> getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // LOGIN
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String? deviceToken,
    double? latitude,
    double? longitude,
    String? deviceInfo,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: await getHeaders(),
        body: jsonEncode({
          'email': email,
          'password': password,
          'device_token': deviceToken,
          'latitude': latitude,
          'longitude': longitude,
          'device_info': deviceInfo,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        if (data['data']['token'] != null) {
          await saveToken(data['data']['token']);
        }
        return data;
      } else {
        throw Exception(data['message'] ?? 'Login failed');
      }
    } catch (e) {
      throw Exception('Login error: $e');
    }
  }

  // LOGOUT
  Future<void> logout({double? latitude, double? longitude}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: await getHeaders(),
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
        }),
      );

      await clearToken();

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Logout failed');
      }
    } catch (e) {
      await clearToken(); // Clear token anyway
      throw Exception('Logout error: $e');
    }
  }

  // GET CURRENT USER
  Future<Employee> getCurrentUser() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: await getHeaders(),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return Employee.fromJson(data['data']['employee']);
      } else {
        throw Exception(data['message'] ?? 'Failed to get user info');
      }
    } catch (e) {
      throw Exception('Get user error: $e');
    }
  }

  // LOG GPS LOCATION
  Future<void> logGPS(GPSLog gpsLog) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/gps/log'),
        headers: await getHeaders(),
        body: jsonEncode(gpsLog.toJson()),
      );

      if (response.statusCode != 201) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'GPS log failed');
      }
    } catch (e) {
      throw Exception('GPS log error: $e');
    }
  }

  // BATCH LOG GPS (for offline sync)
  Future<void> logGPSBatch(List<GPSLog> logs) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/gps/log-batch'),
        headers: await getHeaders(),
        body: jsonEncode({
          'locations': logs.map((log) => log.toJson()).toList(),
        }),
      );

      if (response.statusCode != 201) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'GPS batch log failed');
      }
    } catch (e) {
      throw Exception('GPS batch log error: $e');
    }
  }

  // GET TODAY'S ROUTES
  Future<List<EmployeeRoute>> getTodayRoutes(int employeeId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/routes/employee/$employeeId/today'),
        headers: await getHeaders(),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return (data['data'] as List)
            .map((route) => EmployeeRoute.fromJson(route))
            .toList();
      } else {
        throw Exception(data['message'] ?? 'Failed to get routes');
      }
    } catch (e) {
      throw Exception('Get routes error: $e');
    }
  }

  // CHECK GEOFENCE
  Future<Map<String, dynamic>> checkGeofence({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/geofence/check'),
        headers: await getHeaders(),
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return data['data'];
      } else {
        throw Exception(data['message'] ?? 'Geofence check failed');
      }
    } catch (e) {
      throw Exception('Geofence check error: $e');
    }
  }

  // SHOP CHECK-IN
  Future<ShopVisit> shopCheckIn({
    required int shopId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/geofence/entry'),
        headers: await getHeaders(),
        body: jsonEncode({
          'shop_id': shopId,
          'latitude': latitude,
          'longitude': longitude,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success']) {
        return ShopVisit.fromJson(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Check-in failed');
      }
    } catch (e) {
      throw Exception('Check-in error: $e');
    }
  }

  // SHOP CHECK-OUT
  Future<ShopVisit> shopCheckOut({
    required int shopId,
    required double latitude,
    required double longitude,
    String? notes,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/geofence/exit'),
        headers: await getHeaders(),
        body: jsonEncode({
          'shop_id': shopId,
          'latitude': latitude,
          'longitude': longitude,
          'notes': notes,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return ShopVisit.fromJson(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Check-out failed');
      }
    } catch (e) {
      throw Exception('Check-out error: $e');
    }
  }

  // BULK SYNC
  Future<void> bulkSync({
    required List<GPSLog> gpsLogs,
    required List<ShopVisit> shopVisits,
    DateTime? lastSyncTimestamp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/sync/bulk'),
        headers: await getHeaders(),
        body: jsonEncode({
          'gps_logs': gpsLogs.map((log) => log.toJson()).toList(),
          'shop_visits': shopVisits.map((visit) => visit.toJson()).toList(),
          'last_sync_timestamp': lastSyncTimestamp?.toIso8601String(),
        }),
      );

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Sync failed');
      }
    } catch (e) {
      throw Exception('Sync error: $e');
    }
  }

  // GET NOTIFICATIONS
  Future<List<dynamic>> getNotifications({int page = 1, int perPage = 15}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications?page=$page&per_page=$perPage'),
        headers: await getHeaders(),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return data['data'];
      } else {
        throw Exception(data['message'] ?? 'Failed to get notifications');
      }
    } catch (e) {
      throw Exception('Get notifications error: $e');
    }
  }

  // UPDATE DEVICE TOKEN
  Future<void> updateDeviceToken(String deviceToken) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/update-device-token'),
        headers: await getHeaders(),
        body: jsonEncode({'device_token': deviceToken}),
      );

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Failed to update device token');
      }
    } catch (e) {
      throw Exception('Update device token error: $e');
    }
  }
}
