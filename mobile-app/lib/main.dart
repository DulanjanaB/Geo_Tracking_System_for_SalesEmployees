import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'providers/auth_provider.dart';
import 'providers/location_provider.dart';
import 'providers/route_provider.dart';
import 'providers/sync_provider.dart';
import 'services/service_locator.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/profile_screen.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Setup service locator (dependency injection)
  await setupServiceLocator();
  
  runApp(const EmployeeTrackingApp());
}

class EmployeeTrackingApp extends StatelessWidget {
  const EmployeeTrackingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => getIt<AuthProvider>()),
        ChangeNotifierProvider(create: (_) => getIt<LocationProvider>()),
        ChangeNotifierProvider(create: (_) => getIt<RouteProvider>()),
        ChangeNotifierProvider(create: (_) => getIt<SyncProvider>()),
      ],
      child: MaterialApp(
        title: 'Employee Tracking',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/home': (context) => const HomeScreen(),
          '/map': (context) => const MapScreen(),
          '/profile': (context) => const ProfileScreen(),
        },
      ),
    );
  }
}
