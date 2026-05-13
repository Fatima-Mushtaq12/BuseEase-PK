// Web-only JS interop — calls the helper functions defined in web/index.html.
// This file is only compiled on web (dart.library.html available).

import 'dart:async';
import 'dart:js_interop';

@JS('buseasePlacesAutocomplete')
external void _jsAutocompleteFn(String input, JSFunction callback);

@JS('buseasePlaceDetails')
external void _jsPlaceDetailsFn(String placeId, JSFunction callback);

Future<List<Map<String, dynamic>>> webAutocomplete(String input) {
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
              'description':    m['description']?.toString()    ?? '',
              'placeId':        m['placeId']?.toString()        ?? '',
              'main_text':      m['main_text']?.toString()      ?? '',
              'secondary_text': m['secondary_text']?.toString() ?? '',
            };
          })
          .whereType<Map<String, dynamic>>()
          .toList();
      c.complete(list);
    } catch (_) {
      c.complete([]);
    }
  }

  _jsAutocompleteFn(input, onResults.toJS);
  return c.future.timeout(const Duration(seconds: 10), onTimeout: () => []);
}

Future<Map<String, dynamic>?> webPlaceDetails(String placeId) {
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
        'name': m['name']?.toString()           ?? '',
        'lat':  (m['lat'] as num?)?.toDouble()  ?? 0.0,
        'lng':  (m['lng'] as num?)?.toDouble()  ?? 0.0,
      });
    } catch (_) {
      c.complete(null);
    }
  }

  _jsPlaceDetailsFn(placeId, onResult.toJS);
  return c.future.timeout(const Duration(seconds: 10), onTimeout: () => null);
}
