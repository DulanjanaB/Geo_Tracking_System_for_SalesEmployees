import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'employee_tracking.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // GPS Logs table
    await db.execute('''
      CREATE TABLE gps_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        accuracy REAL,
        altitude REAL,
        speed REAL,
        bearing REAL,
        timestamp TEXT NOT NULL,
        is_synced INTEGER DEFAULT 0
      )
    ''');

    // Shop Visits table
    await db.execute('''
      CREATE TABLE shop_visits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL,
        shop_id INTEGER NOT NULL,
        route_id INTEGER,
        employee_route_id INTEGER,
        arrival_time TEXT NOT NULL,
        departure_time TEXT,
        arrival_latitude REAL,
        arrival_longitude REAL,
        departure_latitude REAL,
        departure_longitude REAL,
        visit_type TEXT DEFAULT 'scheduled',
        status TEXT DEFAULT 'checked_in',
        notes TEXT,
        is_synced INTEGER DEFAULT 0
      )
    ''');

    // Routes cache table
    await db.execute('''
      CREATE TABLE routes_cache (
        id INTEGER PRIMARY KEY,
        data TEXT NOT NULL,
        cached_at TEXT NOT NULL
      )
    ''');

    // Shops cache table
    await db.execute('''
      CREATE TABLE shops_cache (
        id INTEGER PRIMARY KEY,
        data TEXT NOT NULL,
        cached_at TEXT NOT NULL
      )
    ''');

    // Create indexes
    await db.execute('CREATE INDEX idx_gps_logs_employee ON gps_logs(employee_id)');
    await db.execute('CREATE INDEX idx_gps_logs_synced ON gps_logs(is_synced)');
    await db.execute('CREATE INDEX idx_shop_visits_employee ON shop_visits(employee_id)');
    await db.execute('CREATE INDEX idx_shop_visits_synced ON shop_visits(is_synced)');
  }

  // ==================== GPS LOGS ====================

  Future<int> insertGPSLog(GPSLog log) async {
    final db = await database;
    return await db.insert('gps_logs', log.toMap());
  }

  Future<List<GPSLog>> getUnsyncedGPSLogs() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'gps_logs',
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'timestamp ASC',
    );
    return List.generate(maps.length, (i) => GPSLog.fromMap(maps[i]));
  }

  Future<void> markGPSLogsSynced(List<int> ids) async {
    final db = await database;
    await db.update(
      'gps_logs',
      {'is_synced': 1},
      where: 'id IN (${ids.join(',')})',
    );
  }

  Future<void> deleteOldGPSLogs(DateTime beforeDate) async {
    final db = await database;
    await db.delete(
      'gps_logs',
      where: 'timestamp < ? AND is_synced = ?',
      whereArgs: [beforeDate.toIso8601String(), 1],
    );
  }

  Future<List<GPSLog>> getGPSLogsByDateRange(
    int employeeId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'gps_logs',
      where: 'employee_id = ? AND timestamp >= ? AND timestamp <= ?',
      whereArgs: [
        employeeId,
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      ],
      orderBy: 'timestamp ASC',
    );
    return List.generate(maps.length, (i) => GPSLog.fromMap(maps[i]));
  }

  // ==================== SHOP VISITS ====================

  Future<int> insertShopVisit(ShopVisit visit) async {
    final db = await database;
    return await db.insert('shop_visits', {
      'employee_id': visit.employeeId,
      'shop_id': visit.shopId,
      'route_id': visit.routeId,
      'employee_route_id': visit.employeeRouteId,
      'arrival_time': visit.arrivalTime.toIso8601String(),
      'departure_time': visit.departureTime?.toIso8601String(),
      'arrival_latitude': visit.arrivalLatitude,
      'arrival_longitude': visit.arrivalLongitude,
      'departure_latitude': visit.departureLatitude,
      'departure_longitude': visit.departureLongitude,
      'visit_type': visit.visitType,
      'status': visit.status,
      'notes': visit.notes,
      'is_synced': visit.isSynced ? 1 : 0,
    });
  }

  Future<void> updateShopVisit(int id, Map<String, dynamic> updates) async {
    final db = await database;
    updates['is_synced'] = 0; // Mark as unsynced when updated
    await db.update(
      'shop_visits',
      updates,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getUnsyncedShopVisits() async {
    final db = await database;
    return await db.query(
      'shop_visits',
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'arrival_time ASC',
    );
  }

  Future<void> markShopVisitsSynced(List<int> ids) async {
    final db = await database;
    await db.update(
      'shop_visits',
      {'is_synced': 1},
      where: 'id IN (${ids.join(',')})',
    );
  }

  Future<List<Map<String, dynamic>>> getTodayShopVisits(int employeeId) async {
    final db = await database;
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return await db.query(
      'shop_visits',
      where: 'employee_id = ? AND arrival_time >= ? AND arrival_time < ?',
      whereArgs: [
        employeeId,
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
      ],
      orderBy: 'arrival_time DESC',
    );
  }

  Future<Map<String, dynamic>?> getActiveShopVisit(
    int employeeId,
    int shopId,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> results = await db.query(
      'shop_visits',
      where: 'employee_id = ? AND shop_id = ? AND status = ? AND departure_time IS NULL',
      whereArgs: [employeeId, shopId, 'checked_in'],
      orderBy: 'arrival_time DESC',
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  // ==================== CACHE ====================

  Future<void> cacheRoutes(List<RouteModel> routes) async {
    final db = await database;
    final batch = db.batch();
    
    // Clear old cache
    batch.delete('routes_cache');
    
    // Insert new cache
    for (var route in routes) {
      batch.insert('routes_cache', {
        'id': route.id,
        'data': route.toJson().toString(),
        'cached_at': DateTime.now().toIso8601String(),
      });
    }
    
    await batch.commit();
  }

  Future<void> cacheShops(List<Shop> shops) async {
    final db = await database;
    final batch = db.batch();
    
    // Clear old cache
    batch.delete('shops_cache');
    
    // Insert new cache
    for (var shop in shops) {
      batch.insert('shops_cache', {
        'id': shop.id,
        'data': shop.toJson().toString(),
        'cached_at': DateTime.now().toIso8601String(),
      });
    }
    
    await batch.commit();
  }

  // ==================== UTILITY ====================

  Future<int> getUnsyncedCount() async {
    final db = await database;
    final gpsCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM gps_logs WHERE is_synced = 0'),
    ) ?? 0;
    final visitsCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM shop_visits WHERE is_synced = 0'),
    ) ?? 0;
    return gpsCount + visitsCount;
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('gps_logs');
    await db.delete('shop_visits');
    await db.delete('routes_cache');
    await db.delete('shops_cache');
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
