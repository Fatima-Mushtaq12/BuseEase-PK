import 'dart:convert';
import 'package:http/http.dart' as http;

class RoutingService {
  // Assuming the Firebase emulator is running locally on 5001
  // If running on a physical Android device bridging to localhost, use 10.0.2.2
  // For Windows desktop, localhost is fine. We will use the standard loopback for emulator.
  static const String _baseUrl =
      'http://10.0.2.2:5001/busease-pk/us-central1/api/calculate-route';

  static Future<Map<String, dynamic>?> getRoutes(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'startLat': startLat,
          'startLng': startLng,
          'endLat': endLat,
          'endLng': endLng,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print(
          'Backend routing error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }
    } catch (e) {
      print('Network error fetching routes: $e');
      return null;
    }
  }
}
