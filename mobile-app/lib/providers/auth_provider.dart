import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';
import '../models/models.dart';

class AuthProvider with ChangeNotifier {
  final ApiService apiService;
  final DatabaseHelper? databaseHelper;

  Employee? _currentEmployee;
  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({
    required this.apiService,
    this.databaseHelper,
  });

  // Getters
  Employee? get currentEmployee => _currentEmployee;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAdmin => _currentEmployee?.role == 'admin';
  bool get isManager => _currentEmployee?.role == 'manager';

  /// Check if user is already logged in
  Future<bool> checkLoginStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      String? token = await apiService.getToken();
      
      if (token != null) {
        // Try to get current user profile
        _currentEmployee = await apiService.getProfile();
        _isLoggedIn = true;
        _errorMessage = null;
        
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Error checking login status: $e');
      _isLoggedIn = false;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login with email and password
  Future<bool> login(
    String email,
    String password,
    double latitude,
    double longitude,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      Map<String, dynamic> response = await apiService.login(
        email,
        password,
        latitude,
        longitude,
      );

      // Extract employee data
      _currentEmployee = Employee.fromJson(response['employee']);
      _isLoggedIn = true;
      _errorMessage = null;

      debugPrint('Login successful: ${_currentEmployee!.name}');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Login error: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoggedIn = false;
      _currentEmployee = null;

      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Logout
  Future<bool> logout(double latitude, double longitude) async {
    _isLoading = true;
    notifyListeners();

    try {
      await apiService.logout(latitude, longitude);

      // Clear local data
      if (databaseHelper != null) {
        await databaseHelper!.clearAllData();
      }

      _currentEmployee = null;
      _isLoggedIn = false;
      _errorMessage = null;

      debugPrint('Logout successful');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Logout error: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');

      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Refresh token
  Future<bool> refreshToken() async {
    try {
      await apiService.refreshToken();
      return true;
    } catch (e) {
      debugPrint('Error refreshing token: $e');
      return false;
    }
  }

  /// Clock in
  Future<bool> clockIn(double latitude, double longitude) async {
    _isLoading = true;
    notifyListeners();

    try {
      await apiService.clockIn(latitude, longitude);
      
      debugPrint('Clock in successful');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Clock in error: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');

      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Clock out
  Future<bool> clockOut(double latitude, double longitude) async {
    _isLoading = true;
    notifyListeners();

    try {
      await apiService.clockOut(latitude, longitude);
      
      debugPrint('Clock out successful');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Clock out error: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');

      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Change password
  Future<bool> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await apiService.changePassword(currentPassword, newPassword);
      
      debugPrint('Password changed successfully');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Change password error: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');

      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update profile
  Future<bool> updateProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      _currentEmployee = await apiService.getProfile();
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');

      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
