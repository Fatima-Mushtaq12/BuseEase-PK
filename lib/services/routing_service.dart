import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class RoutingService {
  static String get _baseUrl => '${AppConfig.apiBaseUrl}/calculate-route';
  static String get _chinchiFareUrl => '${AppConfig.apiBaseUrl}/chinchi/calculate-fare';

  /// Returns a map with keys "fastest", "shortest", "cheapest", each containing
  /// { duration_mins, total_fare_pkr, total_distance_km, segments[] }.
  /// Returns null on network or server error.
  static Future<Map<String, dynamic>?> getRoutes(
    double startLat,
    double startLng,
    double endLat,
    double endLng, {
    bool chingchiEnabled = true,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'startLocation': {'lat': startLat, 'lng': startLng},
              'endLocation': {'lat': endLat, 'lng': endLng},
              'chingchiEnabled': chingchiEnabled,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        // ignore: avoid_print
        print('Backend routing error: ${response.statusCode} – ${response.body}');
        return null;
      }
    } catch (e) {
      // ignore: avoid_print
      print('Network error fetching routes: $e');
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
