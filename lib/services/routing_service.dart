import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// Result wrapper separating routing failures from network/server errors.
class RouteResult {
  final Map<String, dynamic>? data;
  final String? error;
  final bool isNetworkError;

  const RouteResult({this.data, this.error, this.isNetworkError = false});
}

class RoutingService {
  static String get _baseUrl => '${AppConfig.apiBaseUrl}/calculate-route';
  static String get _chinchiFareUrl => '${AppConfig.apiBaseUrl}/chinchi/calculate-fare';

  /// Returns a [RouteResult] with data (keys: fastest/shortest/cheapest) on
  /// success, or an error message on failure.
  static Future<RouteResult> getRoutes(
    double startLat,
    double startLng,
    double endLat,
    double endLng, {
    Set<String> enabledModes = const {'metro', 'speedo', 'orange', 'chingchi'},
    bool noWalking = false,
    DateTime? departureTime,
  }) async {
    try {
      final dep = (departureTime ?? DateTime.now()).toUtc().toIso8601String();
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'startLocation': {'lat': startLat, 'lng': startLng},
              'endLocation': {'lat': endLat, 'lng': endLng},
              'chingchiEnabled': enabledModes.contains('chingchi'),
              'enabledModes': enabledModes.toList(),
              'noWalking': noWalking,
              'departureTime': dep,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return RouteResult(data: data);
      } else {
        // ignore: avoid_print
        print('Backend routing error: ${response.statusCode} – ${response.body}');
        return RouteResult(
          error: 'Server error (${response.statusCode}). Check the backend is running.',
          isNetworkError: false,
        );
      }
    } catch (e) {
      // ignore: avoid_print
      print('Network error fetching routes: $e');
      return RouteResult(
        error: 'Cannot connect to backend. Make sure the dev server is running:\n'
            '  node functions/dev_server.js',
        isNetworkError: true,
      );
    }
  }

  /// Returns road-following polyline points + turn-by-turn steps for a segment.
  /// [mode] is 'driving' (Chingchi) or 'walking'.
  /// Returns null on any error (caller should fall back to straight-line).
  static Future<Map<String, dynamic>?> getDirections({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    String mode = 'driving',
  }) async {
    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/directions').replace(
        queryParameters: {
          'originLat': originLat.toString(),
          'originLng': originLng.toString(),
          'destLat':   destLat.toString(),
          'destLng':   destLng.toString(),
          'mode':      mode,
        },
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching directions: $e');
      return null;
    }
  }

  /// Returns { distanceKm, fare } for a Chingchi ride.
  static Future<Map<String, dynamic>?> getChinchiFare(
    Map<String, double> origin,
    Map<String, double> destination,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse(_chinchiFareUrl),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'origin': origin, 'destination': destination}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching Chingchi fare: $e');
      return null;
    }
  }
}
