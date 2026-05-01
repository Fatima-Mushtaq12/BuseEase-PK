import 'dart:convert';
import 'package:flutter/services.dart';

/// Loads and caches the bundled transit JSON assets for use in the map
/// explorer and other UI components.
///
/// NOTE: The transit JSON files live in assests/data/ (note the typo in the
/// directory name — kept intentional to match pubspec.yaml asset declarations).
class TransitDataService {
  static Map<String, dynamic> _metroData     = {};
  static Map<String, dynamic> _orangeLineData = {};
  static Map<String, dynamic> _speedoData    = {};

  static Future<void> loadAllData() async {
    try {
      final metroStr  = await rootBundle.loadString('assests/data/metro.json');
      _metroData      = json.decode(metroStr) as Map<String, dynamic>;

      final orangeStr = await rootBundle.loadString('assests/data/orange_line_train.json');
      _orangeLineData = json.decode(orangeStr) as Map<String, dynamic>;

      final speedoStr = await rootBundle.loadString('assests/data/speedo.json');
      _speedoData     = json.decode(speedoStr) as Map<String, dynamic>;
    } catch (e) {
      // ignore: avoid_print
      print('Error loading transit data: $e');
    }
  }

  /// Returns the list of stops/stations for the given [mode].
  ///
  /// For Speedo, [routeNo] selects a specific feeder route (e.g. 'FRT03').
  /// When omitted the first available route's stops are returned.
  static List<dynamic> getStops(String mode, {String? routeNo}) {
    switch (mode) {
      case 'Metro':
        return (_metroData['stations'] as List? ?? []);

      case 'Orange':
        return (_orangeLineData['stations'] as List? ?? []);

      case 'Speedo':
        // speedo.json: { routes: [ { route_no, stops: [...] } ] }
        // routes is an Array, NOT a Map.
        final routesList = _speedoData['routes'] as List? ?? [];
        if (routesList.isEmpty) return [];

        if (routeNo != null) {
          final match = routesList.cast<Map<String, dynamic>>().firstWhere(
            (r) => r['route_no'] == routeNo,
            orElse: () => {},
          );
          return match['stops'] as List? ?? [];
        }

        // Default: return all stops from the first route
        final first = routesList.first as Map<String, dynamic>;
        return first['stops'] as List? ?? [];

      default:
        return [];
    }
  }

  /// Returns all Speedo route identifiers (e.g. ['FRT03', 'FRT11', ...]).
  static List<String> getSpeedoRouteNumbers() {
    final routesList = _speedoData['routes'] as List? ?? [];
    return routesList
        .cast<Map<String, dynamic>>()
        .map((r) => r['route_no'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
  }

  /// Flat fare in PKR for the given mode.
  static int getFare(String mode) {
    switch (mode) {
      case 'Metro':
        return (_metroData['system_info']?['fare_pkr'] as num?)?.toInt() ?? 30;
      case 'Orange':
        return (_orangeLineData['system_info']?['fare_pkr'] as num?)?.toInt() ?? 40;
      case 'Speedo':
        // Speedo fares are tiered; return the single-journey fare.
        return (_speedoData['system_info']?['fares']?['1_journey'] as num?)?.toInt() ?? 20;
      default:
        return 0;
    }
  }

  /// Returns a human-readable estimated next departure time (simulated).
  static String getNextDeparture(String mode) {
    final now     = DateTime.now();
    final nextMin = (now.minute + 3 + (now.second % 5)) % 60;
    final nextHour = nextMin < now.minute ? (now.hour + 1) % 24 : now.hour;
    return '${nextHour.toString().padLeft(2, '0')}:${nextMin.toString().padLeft(2, '0')}';
  }
}
