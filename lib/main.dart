import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/transit_data_service.dart';
import 'firebase_options.dart';

void main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  // Step 1 — Firebase core init.
  // On hot-restart the native SDK already exists, so we guard with apps.isEmpty.
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    // ignore: avoid_print
    print('[main] Firebase init error: $e');
  }

  // App Check is disabled — Play Integrity only works reliably for apps
  // distributed via Play Store. Re-enable once published to Play Store.

  // Step 3 — Crashlytics (release only — no-op in debug so hot-reload stays fast)
  try {
    if (!kDebugMode) {
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(true);
      // Route all Flutter framework errors to Crashlytics
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      // Route all Dart async errors to Crashlytics
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  } catch (e) {
    // ignore: avoid_print
    print('[main] Crashlytics init error: $e');
  }

  // Transit data — always loads from bundled assets; works offline
  try {
    await TransitDataService.loadAllData();
  } catch (e) {
    // ignore: avoid_print
    print('[main] Data load error: $e');
  }

  // Native splash is removed from SplashScreen.initState() — not here —
  // so it stays visible until Flutter's first frame is actually painted.
  runApp(const BusEasePKApp());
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
