import 'package:flutter/foundation.dart';

/// Central environment configuration for BusEasePK.
///
/// Override any value at build / run time with --dart-define:
///
///   # Android emulator (default debug)
///   flutter run
///
///   # Physical Android device on same Wi-Fi (replace with your machine's LAN IP)
///   flutter run --dart-define=EMULATOR_HOST=192.168.1.42
///
///   # Production Firebase deployment
///   flutter run --dart-define=BACKEND_ENV=production \
///               --dart-define=FIREBASE_PROJECT_ID=busease-pk-prod \
///               --dart-define=FIREBASE_REGION=us-central1
///
///   # Force emulator even in release build (e.g. staging)
///   flutter run --release --dart-define=BACKEND_ENV=emulator
class AppConfig {
  AppConfig._();

  // ── Compile-time knobs ────────────────────────────────────────────────────

  /// 'emulator' | 'production' | '' (auto-detect from kReleaseMode)
  static const String _backendEnv = String.fromEnvironment(
    'BACKEND_ENV',
    defaultValue: '',
  );

  /// Firebase project ID used in the emulator URL and production URL.
  static const String firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'buseasepk',
  );

  static const String firebaseRegion = String.fromEnvironment(
    'FIREBASE_REGION',
    defaultValue: 'us-central1',
  );

  /// Host that the backend dev server is reachable at.
  ///
  /// Android emulator (Genymotion/stock)  → 10.0.2.2
  /// Physical device on same Wi-Fi        → your laptop's LAN IP
  ///
  /// Override at run time:
  ///   flutter run --dart-define=EMULATOR_HOST=192.168.1.42
  ///
  /// Default is set to the current development machine's LAN IP (192.168.1.13).
  /// Update this if your laptop's IP changes.
  static const String emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '192.168.1.13',
  );

  static const int emulatorPort = int.fromEnvironment(
    'EMULATOR_PORT',
    defaultValue: 5001,
  );

  // ── Runtime resolution ────────────────────────────────────────────────────

  static bool get isProduction =>
      _backendEnv == 'production' ||
      (_backendEnv.isEmpty && kReleaseMode);

  /// Full base URL for all API calls, e.g.:
  ///   http://10.0.2.2:5001/demo-no-project/us-central1/api   (emulator)
  ///   https://api-vdpe7bdl6a-uc.a.run.app                    (production – Cloud Run 2nd Gen)
  static String get apiBaseUrl {
    if (isProduction) {
      return 'https://api-vdpe7bdl6a-uc.a.run.app';
    }
    // Web browsers reach the host machine via 'localhost' directly.
    // Android emulator uses 10.0.2.2 (alias for host loopback).
    // Physical devices need the host LAN IP via --dart-define=EMULATOR_HOST=192.168.x.x
    final host = kIsWeb ? 'localhost' : emulatorHost;
    return 'http://$host:$emulatorPort/$firebaseProjectId/$firebaseRegion/api';
  }
}
