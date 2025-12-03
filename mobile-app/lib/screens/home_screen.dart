import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/location_provider.dart';
import '../providers/route_provider.dart';
import '../providers/sync_provider.dart';
import '../services/geofence_service.dart';
import '../services/service_locator.dart';
import 'map_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final locationProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();
    final syncProvider = context.read<SyncProvider>();
    final geofenceService = getIt<GeofenceService>();

    // Start location tracking
    await locationProvider.startTracking();
    await locationProvider.startBackgroundTracking();

    // Load today's routes
    await routeProvider.loadTodayRoutes();
    await routeProvider.loadVisitedShops();

    // Setup geofencing
    await geofenceService.loadAssignedShops(routeProvider.todayRoutes);
    await geofenceService.startMonitoring();

    // Sync offline data if online
    if (syncProvider.isOnline && syncProvider.hasPendingSync) {
      syncProvider.syncData();
    }

    setState(() => _isInitialized = true);
  }

  Future<void> _refresh() async {
    final routeProvider = context.read<RouteProvider>();
    final syncProvider = context.read<SyncProvider>();
    
    await syncProvider.forceSyncNow();
    await routeProvider.refresh();
    
    final geofenceService = getIt<GeofenceService>();
    await geofenceService.loadAssignedShops(routeProvider.todayRoutes);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final authProvider = context.read<AuthProvider>();
    final locationProvider = context.read<LocationProvider>();
    final geofenceService = getIt<GeofenceService>();

    // Stop tracking
    await locationProvider.stopTracking();
    await locationProvider.stopBackgroundTracking();
    geofenceService.stopMonitoring();

    // Logout
    bool success = await authProvider.logout(
      locationProvider.currentLatitude ?? 0,
      locationProvider.currentLongitude ?? 0,
    );

    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Initializing...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          Consumer<SyncProvider>(
            builder: (context, syncProvider, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: Icon(
                      syncProvider.isOnline 
                          ? Icons.cloud_done 
                          : Icons.cloud_off,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(syncProvider.getSyncStatusMessage()),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  if (syncProvider.hasPendingSync)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${syncProvider.pendingSyncCount}',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildEmployeeCard(),
              SizedBox(height: 16),
              _buildProgressCard(),
              SizedBox(height: 16),
              _buildRoutesList(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MapScreen()),
          );
        },
        icon: const Icon(Icons.map),
        label: const Text('View Map'),
      ),
    );
  }

  Widget _buildEmployeeCard() {
    return Consumer2<AuthProvider, LocationProvider>(
      builder: (context, authProvider, locationProvider, _) {
        final employee = authProvider.currentEmployee;
        
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      child: Text(
                        employee?.name.substring(0, 1).toUpperCase() ?? 'E',
                        style: TextStyle(fontSize: 24),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            employee?.name ?? 'Employee',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            employee?.email ?? '',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                locationProvider.isTracking
                                    ? Icons.gps_fixed
                                    : Icons.gps_off,
                                size: 16,
                                color: locationProvider.isTracking
                                    ? Colors.green
                                    : Colors.red,
                              ),
                              SizedBox(width: 4),
                              Text(
                                locationProvider.isTracking
                                    ? 'Tracking Active'
                                    : 'Tracking Inactive',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: locationProvider.isTracking
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressCard() {
    return Consumer<RouteProvider>(
      builder: (context, routeProvider, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today\'s Progress',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                LinearProgressIndicator(
                  value: routeProvider.completionPercentage / 100,
                  minHeight: 10,
                  backgroundColor: Colors.grey[300],
                ),
                SizedBox(height: 8),
                Text(
                  '${routeProvider.completionPercentage.toStringAsFixed(0)}% Complete',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(
                      icon: Icons.store,
                      label: 'Total Shops',
                      value: routeProvider.totalShops.toString(),
                      color: Colors.blue,
                    ),
                    _buildStatItem(
                      icon: Icons.check_circle,
                      label: 'Visited',
                      value: routeProvider.visitedShopsCount.toString(),
                      color: Colors.green,
                    ),
                    _buildStatItem(
                      icon: Icons.pending,
                      label: 'Remaining',
                      value: routeProvider.remainingShopsCount.toString(),
                      color: Colors.orange,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildRoutesList() {
    return Consumer<RouteProvider>(
      builder: (context, routeProvider, _) {
        if (!routeProvider.hasRoutes) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.route, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No routes assigned for today',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today\'s Routes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            ...routeProvider.todayRoutes.map((route) {
              return Card(
                margin: EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  leading: Icon(Icons.route, color: Theme.of(context).primaryColor),
                  title: Text(route.name),
                  subtitle: Text('${route.shops.length} shops'),
                  children: route.shops.map((shop) {
                    final isVisited = routeProvider.isShopVisited(shop.id);
                    final visit = routeProvider.getShopVisit(shop.id);
                    final distance = context.watch<LocationProvider>()
                        .calculateDistance(shop.latitude, shop.longitude);

                    return ListTile(
                      leading: Icon(
                        isVisited ? Icons.check_circle : Icons.pending,
                        color: isVisited ? Colors.green : Colors.orange,
                      ),
                      title: Text(shop.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shop.address),
                          if (distance != null)
                            Text(
                              'Distance: ${(distance / 1000).toStringAsFixed(1)} km',
                              style: TextStyle(fontSize: 12),
                            ),
                          if (isVisited && visit != null)
                            Text(
                              'Visited: ${_formatTime(visit.checkInTime)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green,
                              ),
                            )
                          else
                            Text(
                              'Status: Pending',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.orange,
                              ),
                            ),
                        ],
                      ),
                      trailing: distance != null && distance < 100
                          ? Chip(
                              label: Text('Nearby'),
                              backgroundColor: Colors.green[100],
                            )
                          : null,
                    );
                  }).toList(),
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
