import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

// Declare the JS helper functions defined in web/index.html
@JS('buseasePlacesAutocomplete')
external void _jsAutocompleteFn(String input, JSFunction callback);

@JS('buseasePlaceDetails')
external void _jsPlaceDetailsFn(String placeId, JSFunction callback);

class LocationService {
  static String get _autocompleteUrl =>
      '${AppConfig.apiBaseUrl}/location/autocomplete';
  static String get _placeDetailsUrl =>
      '${AppConfig.apiBaseUrl}/location/place-details';

  static Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      if (kIsWeb) return await _webAutocomplete(query.trim());

      final uri = Uri.parse(_autocompleteUrl)
          .replace(queryParameters: {'query': query});
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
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
      if (kIsWeb) return await _webPlaceDetails(placeId);

      final uri = Uri.parse(_placeDetailsUrl)
          .replace(queryParameters: {'placeId': placeId});
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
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

  // ── Web: call Maps JS SDK helpers defined in index.html ───────────────────

  static Future<List<Map<String, dynamic>>> _webAutocomplete(String input) {
    final c = Completer<List<Map<String, dynamic>>>();

    void onResults(JSAny? results) {
      try {
        if (results == null || !results.isA<JSArray>()) {
          c.complete([]);
          return;
        }
        final raw = (results as JSArray).toDart;
        final list = raw
            .whereType<JSObject>()
            .map((obj) {
              final m = obj.dartify();
              if (m is! Map) return null;
              return <String, dynamic>{
                'description': m['description']?.toString() ?? '',
                'placeId': m['placeId']?.toString() ?? '',
                'main_text': m['main_text']?.toString() ?? '',
                'secondary_text': m['secondary_text']?.toString() ?? '',
              };
            })
            .whereType<Map<String, dynamic>>()
            .toList();
        c.complete(list);
      } catch (e) {
        c.complete([]);
      }
    }

    _jsAutocompleteFn(input, onResults.toJS);
    return c.future.timeout(const Duration(seconds: 10), onTimeout: () => []);
  }

  static Future<Map<String, dynamic>?> _webPlaceDetails(String placeId) {
    final c = Completer<Map<String, dynamic>?>();

    void onResult(JSAny? result) {
      try {
        if (result == null || !result.isA<JSObject>()) {
          c.complete(null);
          return;
        }
        final m = (result as JSObject).dartify();
        if (m is! Map) {
          c.complete(null);
          return;
        }
        c.complete({
          'name': m['name']?.toString() ?? '',
          'lat': (m['lat'] as num?)?.toDouble() ?? 0.0,
          'lng': (m['lng'] as num?)?.toDouble() ?? 0.0,
        });
      } catch (e) {
        c.complete(null);
      }
    }

    _jsPlaceDetailsFn(placeId, onResult.toJS);
    return c.future.timeout(const Duration(seconds: 10), onTimeout: () => null);
  }
}
