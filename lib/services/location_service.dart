import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// On web  → location_service_js_web.dart  (dart:js_interop / Google Maps JS SDK)
// On mobile/desktop → location_service_js_stub.dart (returns empty; REST used below)
import 'location_service_js_stub.dart'
    if (dart.library.html) 'location_service_js_web.dart';

class LocationService {
  // Injected at build time via --dart-define=MAPS_API_KEY=...
  // Never hardcoded in source — key lives only in android/local.properties
  static const _apiKey = String.fromEnvironment('MAPS_API_KEY');

  // Lahore centre — biases results toward Lahore
  static const _lahoreLat = 31.5204;
  static const _lahoreLng = 74.3587;

  static Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      // Web: use the Google Maps JS SDK helper (no CORS issues)
      if (kIsWeb) return await webAutocomplete(query.trim());

      // Mobile: call Google Places Autocomplete REST API directly.
      // Android headers are required because the API key is restricted to
      // Android apps — without them the key returns REQUEST_DENIED.
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
      ).replace(queryParameters: {
        'input':      query.trim(),
        'key':        _apiKey,
        'components': 'country:pk',
        'location':   '$_lahoreLat,$_lahoreLng',
        'radius':     '50000',
        'language':   'en',
      });

      final response = await http.get(uri, headers: {
        'X-Android-Package': 'com.buseasepk.app',
        'X-Android-Cert':    'F76531DD67AD0C9BEAC3414B4C2AC2174EF586A9',
      }).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final predictions = data['predictions'] as List<dynamic>? ?? [];
        return predictions.map((p) {
          final terms     = p['terms'] as List<dynamic>? ?? [];
          final mainText  = p['structured_formatting']?['main_text']
              ?? (terms.isNotEmpty ? terms[0]['value'] : p['description']);
          final secText   = p['structured_formatting']?['secondary_text']
              ?? (terms.length > 1 ? terms[1]['value'] : '');
          return {
            'placeId':        p['place_id'],
            'description':    p['description'],
            'main_text':      mainText,
            'secondary_text': secText,
          };
        }).toList().cast<Map<String, dynamic>>();
      }
    } catch (e) {
      // ignore: avoid_print
      print('LocationService.getSuggestions: $e');
    }
    return [];
  }

  static Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    try {
      // Web: use the Google Maps JS SDK helper
      if (kIsWeb) return await webPlaceDetails(placeId);

      // Mobile: call Google Places Details REST API directly
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json',
      ).replace(queryParameters: {
        'place_id': placeId,
        'fields':   'name,formatted_address,geometry',
        'key':      _apiKey,
        'language': 'en',
      });

      final response = await http.get(uri, headers: {
        'X-Android-Package': 'com.buseasepk.app',
        'X-Android-Cert':    'F76531DD67AD0C9BEAC3414B4C2AC2174EF586A9',
      }).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data   = json.decode(response.body) as Map<String, dynamic>;
        final result = data['result'] as Map<String, dynamic>?;
        if (result != null) {
          final loc = result['geometry']?['location'];
          return {
            'name': result['name'] ?? result['formatted_address'] ?? '',
            'lat':  (loc?['lat'] as num?)?.toDouble() ?? 0.0,
            'lng':  (loc?['lng'] as num?)?.toDouble() ?? 0.0,
          };
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('LocationService.getPlaceDetails: $e');
    }
    return null;
  }
}
