import 'package:get_it/get_it.dart';
import 'api_service.dart';
import 'database_helper.dart';
import 'location_service.dart';
import 'geofence_service.dart';
import 'notification_service.dart';
import '../providers/auth_provider.dart';
import '../providers/location_provider.dart';
import '../providers/route_provider.dart';
import '../providers/sync_provider.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  // Register core services first
  getIt.registerLazySingleton(() => ApiService());
  getIt.registerLazySingleton(() => DatabaseHelper());
  
  // Register services that depend on core services
  getIt.registerLazySingleton(
    () => LocationService(getIt<ApiService>(), getIt<DatabaseHelper>())
  );
  
  getIt.registerLazySingleton(() => NotificationService());
  
  getIt.registerLazySingleton(
    () => GeofenceService(
      getIt<ApiService>(),
      getIt<DatabaseHelper>(),
      getIt<LocationService>(),
    )
  );

  // Initialize database
  await getIt<DatabaseHelper>().database;
  
  // Initialize notification service
  await getIt<NotificationService>().initialize();

  // Register providers as factories (new instance each time)
  getIt.registerFactory(
    () => AuthProvider(
      apiService: getIt<ApiService>(),
    )
  );
  
  getIt.registerFactory(
    () => LocationProvider(
      locationService: getIt<LocationService>(),
      databaseHelper: getIt<DatabaseHelper>(),
    )
  );
  
  getIt.registerFactory(
    () => RouteProvider(
      apiService: getIt<ApiService>(),
    )
  );
  
  getIt.registerFactory(
    () => SyncProvider(
      apiService: getIt<ApiService>(),
      databaseHelper: getIt<DatabaseHelper>(),
    )
  );
}
