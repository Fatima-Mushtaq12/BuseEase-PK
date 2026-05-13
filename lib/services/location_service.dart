import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

// On web  → location_service_js_web.dart  (dart:js_interop / Google Maps JS SDK)
// On mobile/desktop → location_service_js_stub.dart (returns empty; REST used below)
import 'location_service_js_stub.dart'
    if (dart.library.html) 'location_service_js_web.dart';

class LocationService {
  static String get _autocompleteUrl =>
      '${AppConfig.apiBaseUrl}/location/autocomplete';
  static String get _placeDetailsUrl =>
      '${AppConfig.apiBaseUrl}/location/place-details';

  static Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      // Web: use the Google Maps JS SDK helper in index.html (no CORS issues)
      if (kIsWeb) return await webAutocomplete(query.trim());

      // Mobile/desktop: call the backend REST endpoint
      final uri = Uri.parse(_autocompleteUrl)
          .replace(queryParameters: {'query': query.trim()});
      final response =
          await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) return data.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      // ignore: avoid_print
      print('LocationService.getSuggestions: $e');
    }
    return [];
  }

  static Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    try {
      // Web: use the Google Maps JS SDK helper in index.html
      if (kIsWeb) return await webPlaceDetails(placeId);

      // Mobile/desktop: call the backend REST endpoint
      final uri = Uri.parse(_placeDetailsUrl)
          .replace(queryParameters: {'placeId': placeId});
      final response =
          await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map<String, dynamic>) return data;
      }
    } catch (e) {
      // ignore: avoid_print
      print('LocationService.getPlaceDetails: $e');
    }
    return null;
  }
}
