import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class RouteProvider with ChangeNotifier {
  final ApiService apiService;

  List<RouteModel> _todayRoutes = [];
  List<ShopVisit> _visitedShops = [];
  RouteModel? _selectedRoute;
  bool _isLoading = false;
  String? _errorMessage;

  RouteProvider({required this.apiService});

  // Getters
  List<RouteModel> get todayRoutes => _todayRoutes;
  List<ShopVisit> get visitedShops => _visitedShops;
  RouteModel? get selectedRoute => _selectedRoute;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalShops => _todayRoutes.fold(0, (sum, route) => sum + route.shops.length);
  int get visitedShopsCount => _visitedShops.length;
  int get remainingShopsCount => totalShops - visitedShopsCount;
  
  double get completionPercentage {
    if (totalShops == 0) return 0.0;
    return (visitedShopsCount / totalShops) * 100;
  }

  bool get hasRoutes => _todayRoutes.isNotEmpty;

  /// Load today's routes
  Future<bool> loadTodayRoutes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _todayRoutes = await apiService.getTodayRoutes();
      
      if (_todayRoutes.isNotEmpty) {
        _selectedRoute = _todayRoutes.first;
      }

      debugPrint('Loaded ${_todayRoutes.length} routes for today');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error loading today routes: $e');
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Load visited shops
  Future<bool> loadVisitedShops() async {
    try {
      _visitedShops = await apiService.getTodayShopVisits();
      
      debugPrint('Loaded ${_visitedShops.length} visited shops');
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error loading visited shops: $e');
      return false;
    }
  }

  /// Refresh all route data
  Future<bool> refresh() async {
    bool routesLoaded = await loadTodayRoutes();
    bool visitsLoaded = await loadVisitedShops();
    
    return routesLoaded && visitsLoaded;
  }

  /// Select a route
  void selectRoute(RouteModel route) {
    _selectedRoute = route;
    notifyListeners();
  }

  /// Get shops for selected route
  List<Shop> getSelectedRouteShops() {
    return _selectedRoute?.shops ?? [];
  }

  /// Check if shop has been visited
  bool isShopVisited(int shopId) {
    return _visitedShops.any((visit) => visit.shopId == shopId);
  }

  /// Get visit for shop
  ShopVisit? getShopVisit(int shopId) {
    try {
      return _visitedShops.firstWhere((visit) => visit.shopId == shopId);
    } catch (e) {
      return null;
    }
  }

  /// Get next unvisited shop
  Shop? getNextUnvisitedShop() {
    if (_selectedRoute == null) return null;

    for (var shop in _selectedRoute!.shops) {
      if (!isShopVisited(shop.id)) {
        return shop;
      }
    }

    return null;
  }

  /// Get remaining shops
  List<Shop> getRemainingShops() {
    if (_selectedRoute == null) return [];

    return _selectedRoute!.shops
        .where((shop) => !isShopVisited(shop.id))
        .toList();
  }

  /// Get all shops from all routes
  List<Shop> getAllShops() {
    List<Shop> allShops = [];
    
    for (var route in _todayRoutes) {
      allShops.addAll(route.shops);
    }

    return allShops;
  }

  /// Check if all shops visited
  bool areAllShopsVisited() {
    return remainingShopsCount == 0 && totalShops > 0;
  }

  /// Get route by ID
  RouteModel? getRouteById(int routeId) {
    try {
      return _todayRoutes.firstWhere((route) => route.id == routeId);
    } catch (e) {
      return null;
    }
  }

  /// Get shop by ID
  Shop? getShopById(int shopId) {
    for (var route in _todayRoutes) {
      try {
        return route.shops.firstWhere((shop) => shop.id == shopId);
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Clear all data
  void clear() {
    _todayRoutes = [];
    _visitedShops = [];
    _selectedRoute = null;
    _errorMessage = null;
    notifyListeners();
  }
}
