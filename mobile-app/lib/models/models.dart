class Employee {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String status;
  final DateTime? lastLogin;
  final DateTime? lastLogout;

  Employee({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    required this.status,
    this.lastLogin,
    this.lastLogout,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      role: json['role'],
      status: json['status'],
      lastLogin: json['last_login'] != null 
          ? DateTime.parse(json['last_login']) 
          : null,
      lastLogout: json['last_logout'] != null 
          ? DateTime.parse(json['last_logout']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
      'last_login': lastLogin?.toIso8601String(),
      'last_logout': lastLogout?.toIso8601String(),
    };
  }
}

class Shop {
  final int id;
  final String name;
  final String code;
  final double latitude;
  final double longitude;
  final String? address;
  final String? city;
  final int geofenceRadius;
  final String status;

  Shop({
    required this.id,
    required this.name,
    required this.code,
    required this.latitude,
    required this.longitude,
    this.address,
    this.city,
    required this.geofenceRadius,
    required this.status,
  });

  factory Shop.fromJson(Map<String, dynamic> json) {
    return Shop(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      latitude: double.parse(json['latitude'].toString()),
      longitude: double.parse(json['longitude'].toString()),
      address: json['address'],
      city: json['city'],
      geofenceRadius: json['geofence_radius'] ?? 100,
      status: json['status'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'city': city,
      'geofence_radius': geofenceRadius,
      'status': status,
    };
  }
}

class RouteModel {
  final int id;
  final String name;
  final String code;
  final String? description;
  final int? estimatedDuration;
  final String status;
  final List<Shop> shops;

  RouteModel({
    required this.id,
    required this.name,
    required this.code,
    this.description,
    this.estimatedDuration,
    required this.status,
    required this.shops,
  });

  factory RouteModel.fromJson(Map<String, dynamic> json) {
    return RouteModel(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      description: json['description'],
      estimatedDuration: json['estimated_duration'],
      status: json['status'],
      shops: json['shops'] != null
          ? (json['shops'] as List).map((s) => Shop.fromJson(s)).toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'description': description,
      'estimated_duration': estimatedDuration,
      'status': status,
      'shops': shops.map((s) => s.toJson()).toList(),
    };
  }
}

class EmployeeRoute {
  final int id;
  final int employeeId;
  final int routeId;
  final DateTime assignedDate;
  final String status;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final RouteModel? route;
  final int? progress;

  EmployeeRoute({
    required this.id,
    required this.employeeId,
    required this.routeId,
    required this.assignedDate,
    required this.status,
    this.startedAt,
    this.completedAt,
    this.route,
    this.progress,
  });

  factory EmployeeRoute.fromJson(Map<String, dynamic> json) {
    return EmployeeRoute(
      id: json['id'],
      employeeId: json['employee_id'],
      routeId: json['route_id'],
      assignedDate: DateTime.parse(json['assigned_date']),
      status: json['status'],
      startedAt: json['started_at'] != null 
          ? DateTime.parse(json['started_at']) 
          : null,
      completedAt: json['completed_at'] != null 
          ? DateTime.parse(json['completed_at']) 
          : null,
      route: json['route'] != null 
          ? RouteModel.fromJson(json['route']) 
          : null,
      progress: json['progress'],
    );
  }
}

class GPSLog {
  final int? id;
  final int employeeId;
  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? altitude;
  final double? speed;
  final double? bearing;
  final DateTime timestamp;
  final bool isSynced;

  GPSLog({
    this.id,
    required this.employeeId,
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.altitude,
    this.speed,
    this.bearing,
    required this.timestamp,
    this.isSynced = false,
  });

  factory GPSLog.fromJson(Map<String, dynamic> json) {
    return GPSLog(
      id: json['id'],
      employeeId: json['employee_id'],
      latitude: double.parse(json['latitude'].toString()),
      longitude: double.parse(json['longitude'].toString()),
      accuracy: json['accuracy'] != null ? double.parse(json['accuracy'].toString()) : null,
      altitude: json['altitude'] != null ? double.parse(json['altitude'].toString()) : null,
      speed: json['speed'] != null ? double.parse(json['speed'].toString()) : null,
      bearing: json['bearing'] != null ? double.parse(json['bearing'].toString()) : null,
      timestamp: DateTime.parse(json['timestamp']),
      isSynced: json['is_synced'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'bearing': bearing,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employee_id': employeeId,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'bearing': bearing,
      'timestamp': timestamp.toIso8601String(),
      'is_synced': isSynced ? 1 : 0,
    };
  }

  factory GPSLog.fromMap(Map<String, dynamic> map) {
    return GPSLog(
      id: map['id'],
      employeeId: map['employee_id'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      accuracy: map['accuracy'],
      altitude: map['altitude'],
      speed: map['speed'],
      bearing: map['bearing'],
      timestamp: DateTime.parse(map['timestamp']),
      isSynced: map['is_synced'] == 1,
    );
  }
}

class ShopVisit {
  final int? id;
  final int employeeId;
  final int shopId;
  final int? routeId;
  final int? employeeRouteId;
  final DateTime arrivalTime;
  final DateTime? departureTime;
  final double? arrivalLatitude;
  final double? arrivalLongitude;
  final double? departureLatitude;
  final double? departureLongitude;
  final String visitType;
  final String status;
  final String? notes;
  final bool isSynced;
  final Shop? shop;

  ShopVisit({
    this.id,
    required this.employeeId,
    required this.shopId,
    this.routeId,
    this.employeeRouteId,
    required this.arrivalTime,
    this.departureTime,
    this.arrivalLatitude,
    this.arrivalLongitude,
    this.departureLatitude,
    this.departureLongitude,
    this.visitType = 'scheduled',
    this.status = 'checked_in',
    this.notes,
    this.isSynced = false,
    this.shop,
  });

  factory ShopVisit.fromJson(Map<String, dynamic> json) {
    return ShopVisit(
      id: json['id'],
      employeeId: json['employee_id'],
      shopId: json['shop_id'],
      routeId: json['route_id'],
      employeeRouteId: json['employee_route_id'],
      arrivalTime: DateTime.parse(json['arrival_time']),
      departureTime: json['departure_time'] != null 
          ? DateTime.parse(json['departure_time']) 
          : null,
      arrivalLatitude: json['arrival_latitude'] != null 
          ? double.parse(json['arrival_latitude'].toString()) 
          : null,
      arrivalLongitude: json['arrival_longitude'] != null 
          ? double.parse(json['arrival_longitude'].toString()) 
          : null,
      departureLatitude: json['departure_latitude'] != null 
          ? double.parse(json['departure_latitude'].toString()) 
          : null,
      departureLongitude: json['departure_longitude'] != null 
          ? double.parse(json['departure_longitude'].toString()) 
          : null,
      visitType: json['visit_type'] ?? 'scheduled',
      status: json['status'] ?? 'checked_in',
      notes: json['notes'],
      isSynced: json['is_synced'] ?? true,
      shop: json['shop'] != null ? Shop.fromJson(json['shop']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'shop_id': shopId,
      'route_id': routeId,
      'employee_route_id': employeeRouteId,
      'arrival_time': arrivalTime.toIso8601String(),
      'departure_time': departureTime?.toIso8601String(),
      'arrival_latitude': arrivalLatitude,
      'arrival_longitude': arrivalLongitude,
      'departure_latitude': departureLatitude,
      'departure_longitude': departureLongitude,
      'visit_type': visitType,
      'status': status,
      'notes': notes,
    };
  }

  int? get durationMinutes {
    if (departureTime != null) {
      return departureTime!.difference(arrivalTime).inMinutes;
    }
    return null;
  }
}
