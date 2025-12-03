import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/location_provider.dart';
import '../providers/route_provider.dart';
import '../models/models.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class_MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  Set<Circle> _circles = {};
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  void _startLocationUpdates() {
    _locationUpdateTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _updateMapElements(),
    );
  }

  Future<void> _updateMapElements() async {
    if (!mounted) return;
    
    final locationProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();

    await _buildMarkers(routeProvider, locationProvider);
    _buildPolylines(routeProvider, locationProvider);
    _buildGeofenceCircles(routeProvider);

    if (mounted) setState(() {});
  }

  Future<void> _buildMarkers(
    RouteProvider routeProvider,
    LocationProvider locationProvider,
  ) async {
    _markers.clear();

    // Current location marker
    if (locationProvider.currentPosition != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('current_location'),
          position: LatLng(
            locationProvider.currentLatitude!,
            locationProvider.currentLongitude!,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueBlue,
          ),
          infoWindow: const InfoWindow(
            title: 'Your Location',
          ),
        ),
      );
    }

    // Shop markers
    final shops = routeProvider.getAllShops();
    for (var shop in shops) {
      final isVisited = routeProvider.isShopVisited(shop.id);
      final visit = routeProvider.getShopVisit(shop.id);

      _markers.add(
        Marker(
          markerId: MarkerId('shop_${shop.id}'),
          position: LatLng(shop.latitude, shop.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            isVisited ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueRed,
          ),
          infoWindow: InfoWindow(
            title: shop.name,
            snippet: isVisited && visit != null
                ? 'Visited: ${_formatTime(visit.checkInTime)}'
                : 'Status: Pending',
          ),
          onTap: () => _showShopDetails(shop, isVisited, visit),
        ),
      );
    }
  }

  void _buildPolylines(
    RouteProvider routeProvider,
    LocationProvider locationProvider,
  ) {
    _polylines.clear();

    if (locationProvider.currentPosition == null) return;

    final selectedRoute = routeProvider.selectedRoute;
    if (selectedRoute == null) return;

    // Build route polyline
    List<LatLng> routePoints = [];
    
    // Start from current location
    routePoints.add(LatLng(
      locationProvider.currentLatitude!,
      locationProvider.currentLongitude!,
    ));

    // Add shop locations
    for (var shop in selectedRoute.shops) {
      routePoints.add(LatLng(shop.latitude, shop.longitude));
    }

    _polylines.add(
      Polyline(
        polylineId: PolylineId('route_${selectedRoute.id}'),
        points: routePoints,
        color: Colors.blue,
        width: 4,
        patterns: [PatternItem.dash(20), PatternItem.gap(10)],
      ),
    );
  }

  void _buildGeofenceCircles(RouteProvider routeProvider) {
    _circles.clear();

    final shops = routeProvider.getAllShops();
    for (var shop in shops) {
      final isVisited = routeProvider.isShopVisited(shop.id);

      _circles.add(
        Circle(
          circleId: CircleId('geofence_${shop.id}'),
          center: LatLng(shop.latitude, shop.longitude),
          radius: 100, // 100 meters geofence
          fillColor: (isVisited ? Colors.green : Colors.orange)
              .withOpacity(0.15),
          strokeColor: isVisited ? Colors.green : Colors.orange,
          strokeWidth: 2,
        ),
      );
    }
  }

  void _showShopDetails(Shop shop, bool isVisited, ShopVisit? visit) {
    final locationProvider = context.read<LocationProvider>();
    final distance = locationProvider.calculateDistance(
      shop.latitude,
      shop.longitude,
    );

    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isVisited ? Icons.check_circle : Icons.pending,
                  color: isVisited ? Colors.green : Colors.orange,
                  size: 32,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        shop.code,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: 32),
            _buildDetailRow(Icons.location_on, 'Address', shop.address),
            if (distance != null)
              _buildDetailRow(
                Icons.directions,
                'Distance',
                '${(distance / 1000).toStringAsFixed(2)} km',
              ),
            if (isVisited && visit != null) ...[
              _buildDetailRow(
                Icons.access_time,
                'Check-in',
                _formatDateTime(visit.checkInTime),
              ),
              if (visit.checkOutTime != null)
                _buildDetailRow(
                  Icons.logout,
                  'Check-out',
                  _formatDateTime(visit.checkOutTime!),
                ),
              _buildDetailRow(
                Icons.timer,
                'Duration',
                '${visit.durationMinutes ?? 0} minutes',
              ),
            ] else
              _buildDetailRow(
                Icons.info,
                'Status',
                'Pending Visit',
              ),
            SizedBox(height: 16),
            if (distance != null && distance < 100)
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on, color: Colors.green),
                    SizedBox(width: 8),
                    Text(
                      'You are within the geofence area',
                      style: TextStyle(color: Colors.green[900]),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _centerOnCurrentLocation() {
    final locationProvider = context.read<LocationProvider>();
    if (locationProvider.currentPosition != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(
            locationProvider.currentLatitude!,
            locationProvider.currentLongitude!,
          ),
          15,
        ),
      );
    }
  }

  void _showAllShops() {
    final routeProvider = context.read<RouteProvider>();
    final shops = routeProvider.getAllShops();
    
    if (shops.isEmpty || _mapController == null) return;

    // Calculate bounds
    double minLat = shops.first.latitude;
    double maxLat = shops.first.latitude;
    double minLng = shops.first.longitude;
    double maxLng = shops.first.longitude;

    for (var shop in shops) {
      if (shop.latitude < minLat) minLat = shop.latitude;
      if (shop.latitude > maxLat) maxLat = shop.latitude;
      if (shop.longitude < minLng) minLng = shop.longitude;
      if (shop.longitude > maxLng) maxLng = shop.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50, // padding
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${_formatTime(dateTime)}';
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = context.watch<LocationProvider>();

    if (locationProvider.currentPosition == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Map')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Getting your location...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Route Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _centerOnCurrentLocation,
            tooltip: 'Center on my location',
          ),
          IconButton(
            icon: const Icon(Icons.fit_screen),
            onPressed: _showAllShops,
            tooltip: 'Show all shops',
          ),
        ],
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(
            locationProvider.currentLatitude!,
            locationProvider.currentLongitude!,
          ),
          zoom: 14,
        ),
        onMapCreated: (controller) {
          _mapController = controller;
          _updateMapElements();
        },
        markers: _markers,
        polylines: _polylines,
        circles: _circles,
        myLocationEnabled: true,
        myLocationButtonEnabled: false,
        mapType: MapType.normal,
        zoomControlsEnabled: true,
        compassEnabled: true,
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'legend',
            mini: true,
            onPressed: () => _showLegend(),
            child: Icon(Icons.info_outline),
          ),
          SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'refresh',
            mini: true,
            onPressed: () => _updateMapElements(),
            child: Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }

  void _showLegend() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Map Legend'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLegendItem(
              Colors.blue,
              'Your Current Location',
            ),
            _buildLegendItem(
              Colors.red,
              'Pending Shop Visit',
            ),
            _buildLegendItem(
              Colors.green,
              'Completed Shop Visit',
            ),
            SizedBox(height: 16),
            Text(
              'Circles show 100m geofence radius around shops',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(Icons.location_on, color: color, size: 24),
          SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}
