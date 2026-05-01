import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'firestore_service.dart';

/// Loads and caches the bundled transit JSON assets for use in the map
/// explorer and other UI components.
class TransitDataService {
  static Map<String, dynamic> _metroData     = {};
  static Map<String, dynamic> _orangeLineData = {};
  static Map<String, dynamic> _speedoData    = {};

  static final FirestoreService _firestoreService = FirestoreService();

  static Future<void> loadAllData() async {
    try {
      final metroStr  = await rootBundle.loadString('assets/data/metro.json');
      _metroData      = json.decode(metroStr) as Map<String, dynamic>;

      final orangeStr = await rootBundle.loadString('assets/data/orange_line_train.json');
      _orangeLineData = json.decode(orangeStr) as Map<String, dynamic>;

      final speedoStr = await rootBundle.loadString('assets/data/speedo.json');
      _speedoData     = json.decode(speedoStr) as Map<String, dynamic>;
    } catch (e) {
      // ignore: avoid_print
      print('Error loading transit data: $e');
    }
  }

  static Future<void> seedFirestore() async {
    final allStops = getAllStops();
    await _firestoreService.uploadStops(allStops);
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

  static List<Map<String, dynamic>> getRoutePath(
      String mode, String startId, String endId) {
    final List<dynamic> stations = getStops(mode);
    final startIndex = stations
        .indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == startId);
    final endIndex = stations
        .indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == endId);

    if (startIndex == -1 || endIndex == -1) return [];

    if (startIndex <= endIndex) {
      return stations
          .sublist(startIndex, endIndex + 1)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } else {
      return stations
          .sublist(endIndex, startIndex + 1)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList()
          .reversed
          .toList();
    }
  }

  static String getDirection(String mode, String startId, String endId) {
    final List<dynamic> stations = getStops(mode);
    final startIndex = stations
        .indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == startId);
    final endIndex = stations
        .indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == endId);

    if (mode == 'Metro') {
      return startIndex <= endIndex ? 'Toward Gajjumata' : 'Toward Shahdara';
    } else if (mode == 'Orange') {
      return startIndex <= endIndex ? 'Toward Dera Gujran' : 'Toward Ali Town';
    } else {
      return endIndex >= 0 ? 'Toward ${stations[endIndex]['name']}' : 'Transit';
    }
  }

  static List<Map<String, dynamic>> getAllStops() {
    final List<Map<String, dynamic>> all = [];

    for (var s in (_metroData['stations'] as List? ?? [])) {
      all.add({...(s as Map<String, dynamic>), 'mode': 'Metro', 'color': Colors.green});
    }
    for (var s in (_orangeLineData['stations'] as List? ?? [])) {
      all.add({...(s as Map<String, dynamic>), 'mode': 'Orange', 'color': Colors.orange});
    }
    for (var s in getStops('Speedo')) {
      all.add({...(s as Map<String, dynamic>), 'mode': 'Speedo', 'color': Colors.blue});
    }

    return all;
  }

  static double calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295;
    final a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  static List<Map<String, dynamic>> getNearbyStops(double lat, double lng) {
    final all = getAllStops();
    for (final stop in all) {
      stop['distance'] = calculateDistance(
          lat, lng, stop['lat'] as double, stop['lng'] as double);
    }
    all.sort((a, b) =>
        (a['distance'] as double).compareTo(b['distance'] as double));
    return all;
  }

  /// Flat fare in PKR for the given mode.
  static int getFare(String mode) {
    switch (mode) {
      case 'Metro':
        return (_metroData['system_info']?['fare_pkr'] as num?)?.toInt() ?? 30;
      case 'Orange':
        return (_orangeLineData['system_info']?['fare_pkr'] as num?)?.toInt() ?? 40;
      case 'Speedo':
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
