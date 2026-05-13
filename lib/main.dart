import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/transit_data_service.dart';
import 'firebase_options.dart';

void main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();

  // Keep the native splash visible while app initialises
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  // Lock to portrait
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await TransitDataService.loadAllData();
  } catch (e) {
    // ignore: avoid_print
    print('[main] Startup error: $e');
  } finally {
    // ALWAYS remove the splash and start the app, even if init failed
    FlutterNativeSplash.remove();
    runApp(const BusEasePKApp());
  }
}

class BusEasePKApp extends StatelessWidget {
  const BusEasePKApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BusEasePK',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
