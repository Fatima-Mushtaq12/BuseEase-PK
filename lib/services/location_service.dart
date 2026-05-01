import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// All Google Places calls are proxied through the backend so the API key
/// never ships in the client binary.
///
/// Backend endpoints (see functions/src/app.js):
///   GET /location/autocomplete?query=[text]
///   GET /location/place-details?placeId=[id]
class LocationService {
  static String get _autocompleteUrl =>
      '${AppConfig.apiBaseUrl}/location/autocomplete';
  static String get _placeDetailsUrl =>
      '${AppConfig.apiBaseUrl}/location/place-details';

  static Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      final uri = Uri.parse(_autocompleteUrl)
          .replace(queryParameters: {'query': query});

      final response =
          await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching autocomplete: $e');
    }
    return [];
  }

  static Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    try {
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
      print('Error fetching place details: $e');
    }
    return null;
  }
}
