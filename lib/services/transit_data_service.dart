import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'firestore_service.dart';

class TransitDataService {
  static Map<String, dynamic> _metroData = {};
  static Map<String, dynamic> _orangeLineData = {};
  static Map<String, dynamic> _speedoData = {};

  static final FirestoreService _firestoreService = FirestoreService();

  static Future<void> loadAllData() async {
    try {
      final metroStr = await rootBundle.loadString('assets/data/metro.json');
      _metroData = json.decode(metroStr);

      final orangeStr =
          await rootBundle.loadString('assets/data/orange_line_train.json');
      _orangeLineData = json.decode(orangeStr);

      final speedoStr = await rootBundle.loadString('assets/data/speedo.json');
      _speedoData = json.decode(speedoStr);
    } catch (e) {
      print('Error loading transit data: $e');
    }
  }

  static Future<void> seedFirestore() async {
    final allStops = getAllStops();
    await _firestoreService.uploadStops(allStops);
  }

  static List<dynamic> getStops(String mode, {String? direction}) {
    if (mode == 'Metro') {
      return _metroData['stations'] ?? [];
    } else if (mode == 'Orange') {
      return _orangeLineData['stations'] ?? [];
    } else if (mode == 'Speedo') {
      List<dynamic> allSpeedoStops = [];
      if (_speedoData['routes'] != null) {
        final List<dynamic> routes = _speedoData['routes'];
        Set<String> uniqueNames = {};
        for (var route in routes) {
          final stops = route['stops'] as List<dynamic>?;
          if (stops != null) {
            for (var stop in stops) {
              if (!uniqueNames.contains(stop['name'])) {
                uniqueNames.add(stop['name']);
                allSpeedoStops.add({
                  ...stop,
                  'id': 'speedo_${stop['name']}',
                });
              }
            }
          }
        }
      }
      return allSpeedoStops;
    }
    return [];
  }

  static List<Map<String, dynamic>> getRoutePath(String mode, String startId, String endId) {
    final List<dynamic> stations = getStops(mode);
    int startIndex = stations.indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == startId);
    int endIndex = stations.indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == endId);

    if (startIndex == -1 || endIndex == -1) return [];

    if (startIndex <= endIndex) {
      return stations.sublist(startIndex, endIndex + 1).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } else {
      return stations.sublist(endIndex, startIndex + 1).map((e) => Map<String, dynamic>.from(e as Map)).toList().reversed.toList();
    }
  }

  static String getDirection(String mode, String startId, String endId) {
    final List<dynamic> stations = getStops(mode);
    int startIndex = stations.indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == startId);
    int endIndex = stations.indexWhere((s) => (s['id']?.toString() ?? 'speedo_${s['name']}') == endId);

    if (mode == 'Metro') {
      return startIndex <= endIndex ? 'Toward Gajjumata' : 'Toward Shahdara';
    } else if (mode == 'Orange') {
      return startIndex <= endIndex ? 'Toward Dera Gujran' : 'Toward Ali Town';
    } else {
      // For Speedo, use the last station in the sequence as 'Toward'
      return endIndex >= 0 ? 'Toward ${stations[endIndex]['name']}' : 'Transit';
    }
  }

  static List<Map<String, dynamic>> getAllStops() {
    List<Map<String, dynamic>> all = [];
    
    // Metro
    for (var s in (_metroData['stations'] ?? [])) {
      all.add({...s, 'mode': 'Metro', 'color': Colors.green});
    }
    // Orange
    for (var s in (_orangeLineData['stations'] ?? [])) {
      all.add({...s, 'mode': 'Orange', 'color': Colors.orange});
    }
    // Speedo
    final speedoStops = getStops('Speedo');
    for (var s in speedoStops) {
      all.add({...s, 'mode': 'Speedo', 'color': Colors.blue});
    }
    
    return all;
  }

  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    var p = 0.017453292519943295;
    var a = 0.5 - cos((lat2 - lat1) * p) / 2 +
          cos(lat1 * p) * cos(lat2 * p) *
          (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  static List<Map<String, dynamic>> getNearbyStops(double lat, double lng) {
    final all = getAllStops();
    for (var stop in all) {
      stop['distance'] = calculateDistance(lat, lng, stop['lat'], stop['lng']);
    }
    all.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));
    return all;
  }

  static int getFare(String mode) {
    if (mode == 'Metro') return _metroData['system_info']?['fare_pkr'] ?? 30;
    if (mode == 'Orange') return _orangeLineData['system_info']?['fare_pkr'] ?? 40;
    if (mode == 'Speedo') return 15;
    return 0;
  }

  static String getNextDeparture(String mode) {
    final now = DateTime.now();
    final nextMin = (now.minute + 3 + (now.second % 5)) % 60;
    final nextHour = nextMin < now.minute ? (now.hour + 1) % 24 : now.hour;
    return '${nextHour.toString().padLeft(2, '0')}:${nextMin.toString().padLeft(2, '0')}';
  }
  static List<Map<String, dynamic>> calculateDetailedPlans(double originLat, double originLng, Map<String, dynamic> destination) {
    final nearbyOrigin = getNearbyStops(originLat, originLng);
    final nearbyDest = getNearbyStops(destination['lat'], destination['lng']);

    List<Map<String, dynamic>> plans = [];
    DateTime currentTime = DateTime.now();

    // Formatting helper
    String formatTime(DateTime dt) {
      int hour = dt.hour % 12;
      if (hour == 0) hour = 12;
      String ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return "$hour:${dt.minute.toString().padLeft(2, '0')} $ampm";
    }

    // Check if we have nearby stops at all, if not, or if destination is far, do full Chinchi
    bool noTransitNearby = nearbyOrigin.isEmpty || nearbyDest.isEmpty;
    double distToNearestTransit = nearbyDest.isNotEmpty ? nearbyDest.first['distance'] : 100.0;

    if (noTransitNearby || distToNearestTransit > 3.0) {
      final double totalDist = calculateDistance(originLat, originLng, destination['lat'], destination['lng']);
      int totalDuration = (totalDist * 12).round();
      int totalFare = (totalDist * 10).round().clamp(50, 500);

      List<Map<String, dynamic>> steps = [];
      
      // Step 1: Walk to Road
      steps.add({
        'time': formatTime(currentTime),
        'instruction': 'Walk to the nearest main road',
        'details': ['Head towards the busiest intersection', 'Look for a yellow/green Chinchi'],
        'mode': 'Walk',
        'duration': 2,
      });
      currentTime = currentTime.add(const Duration(minutes: 2));

      // Step 2: Board Chinchi
      steps.add({
        'time': formatTime(currentTime),
        'instruction': 'Board Chinchi towards ${destination['name']}',
        'details': ['Tell the driver you are going to ${destination['name']}'],
        'mode': 'Chinchi',
        'duration': 1,
      });
      currentTime = currentTime.add(const Duration(minutes: 1));

      // Step 3: Ride
      int rideDuration = totalDuration - 5;
      steps.add({
        'time': formatTime(currentTime),
        'instruction': 'Ride Chinchi for ${(totalDist * 1000).round()}m',
        'details': ['Estimated Fare: Rs. $totalFare (\$10/km)', 'Enjoy the local hustle!'],
        'mode': 'Chinchi',
        'duration': rideDuration,
        'points': [[originLat, originLng], [destination['lat'] as double, destination['lng'] as double]],
      });
      currentTime = currentTime.add(Duration(minutes: rideDuration));

      // Step 4: Arrive
      steps.add({
        'time': formatTime(currentTime),
        'instruction': 'Arrive at ${destination['name']}',
        'details': ['Pay Rs. $totalFare to the driver', 'Welcome!'],
        'mode': 'Walk',
        'duration': 2,
      });

      plans.add({
        'mode': 'Chinchi',
        'isFallback': true,
        'totalFare': totalFare,
        'totalDurationMins': totalDuration,
        'color': const Color(0xFFFFC107),
        'steps': steps,
        'segments': [{'type': 'Chinchi', 'duration': totalDuration}],
      });
    } else {
      for (var mode in ['Metro', 'Orange', 'Speedo']) {
        final startStop = nearbyOrigin.firstWhere((s) => s['mode'] == mode, orElse: () => {});
        final endStop = nearbyDest.firstWhere((s) => s['mode'] == mode, orElse: () => {});

        if (startStop.isNotEmpty && endStop.isNotEmpty) {
          final List<Map<String, dynamic>> path = getRoutePath(
            mode, 
            startStop['id']?.toString() ?? 'speedo_${startStop['name']}', 
            endStop['id']?.toString() ?? 'speedo_${endStop['name']}'
          );

          if (path.length >= 2) {
            double walk1 = startStop['distance'];
            double walk2 = endStop['distance'];
            int duration1 = (walk1 * 12).round();
            int duration2 = (walk2 * 12).round();
            int transitDuration = path.length * 4;
            
            DateTime planTime = DateTime.now();
            List<Map<String, dynamic>> steps = [];

            // Step 1: Pre-transit (Walk/Chinchi)
            steps.add({
              'time': formatTime(planTime),
              'instruction': walk1 > 0.5 ? 'Take Chinchi to ${startStop['name']}' : 'Walk towards ${startStop['name']}',
              'details': [
                walk1 > 0.5 ? 'Ride ${(walk1 * 1000).round()}m' : 'Standard walking pace',
                'Head North-West towards the station entrance',
              ],
              'mode': walk1 > 0.5 ? 'Chinchi' : 'Walk',
              'duration': duration1,
              'points': [[originLat, originLng], [startStop['lat'], startStop['lng']]],
            });
            planTime = planTime.add(Duration(minutes: duration1));

            // Step 2: Transit
            steps.add({
              'time': formatTime(planTime),
              'instruction': 'Board $mode Line',
              'details': ['${path.length - 1} stops until exit'],
              'mode': mode,
              'duration': transitDuration,
              'platform': _getPlatformName(mode, endStop['id']?.toString() ?? ''),
              'stopCount': path.length - 1,
              'exitAt': endStop['name'],
              'points': path.map((s) => [s['lat'] as double, s['lng'] as double]).toList(),
            });
            planTime = planTime.add(Duration(minutes: transitDuration));

            // Step 3: Post-transit
            steps.add({
              'time': formatTime(planTime),
              'instruction': walk2 > 0.5 ? 'Final leg via Chinchi' : 'Walk to destination',
              'details': [
                'Exit at ${endStop['name']}',
                'Remaining: ${(walk2 * 1000).round()}m',
              ],
              'mode': walk2 > 0.5 ? 'Chinchi' : 'Walk',
              'duration': duration2,
              'points': [[endStop['lat'], endStop['lng']], [destination['lat'], destination['lng']]],
            });

            plans.add({
              'mode': mode,
              'totalFare': getFare(mode) + (walk1 > 0.5 ? (walk1 * 10).round() : 0) + (walk2 > 0.5 ? (walk2 * 10).round() : 0),
              'totalDurationMins': duration1 + transitDuration + duration2,
              'color': mode == 'Metro' ? Colors.green : (mode == 'Orange' ? Colors.orange : Colors.blue),
              'steps': steps,
            });
          }
        }
      }
    }
    return plans;
  }

  static String _getPlatformName(String mode, String destId) {
    if (mode == 'Metro') {
      return destId.toLowerCase().contains('shahdara') ? 'Toward Shahdara' : 'Toward Gajjumatta';
    } else if (mode == 'Orange') {
      return destId.toLowerCase().contains('gujran') ? 'Toward Dera Gujran' : 'Toward Ali Town';
    } else if (mode == 'Speedo') {
      return 'Toward Destination'; // Speedo usually circular or direct
    }
    return '';
  }
}
