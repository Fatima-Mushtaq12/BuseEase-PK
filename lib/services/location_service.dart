import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'js_stubs/js_util_stub.dart' if (dart.library.js_util) 'dart:js_util' as js_util;

class LocationService {
  static const String _apiKey = 'AIzaSyDqgg5W1Ka1oDux9VsD3oJP6BWp3vuma1g';
  
  // Lahore coordinates
  static const double _lahoreLat = 31.5204;
  static const double _lahoreLng = 74.3587;
  static const int _radius = 50000; // 50km radius

  static Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.isEmpty) return [];

    if (kIsWeb) {
      try {
        final promise = js_util.callMethod(
          js_util.globalThis, 
          'getPlacesSuggestions', 
          [query, _lahoreLat, _lahoreLng, _radius]
        );
        final List predictions = await js_util.promiseToFuture(promise);
        
        return predictions.map((p) {
          final pMap = js_util.dartify(p) as Map;
          return {
            'description': pMap['description'],
            'placeId': pMap['place_id'],
            'main_text': pMap['structured_formatting']?['main_text'],
            'secondary_text': pMap['structured_formatting']?['secondary_text'],
          };
        }).toList();
      } catch (e) {
        print('JS Autocomplete Error: $e');
        // Fallback to REST if JS fails (might still fail due to CORS)
      }
    }

    // Default/Fallback REST implementation
    final String url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=$query'
        '&location=$_lahoreLat,$_lahoreLng'
        '&radius=$_radius'
        '&strictbounds=true'
        '&components=country:pk'
        '&key=$_apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          return List<Map<String, dynamic>>.from(
            data['predictions'].map(
              (p) => {
                'description': p['description'],
                'placeId': p['place_id'],
                'main_text': p['structured_formatting']?['main_text'],
                'secondary_text': p['structured_formatting']?['secondary_text'],
              },
            ),
          );
        }
      }
    } catch (e) {
      print('Error fetching autocomplete: $e');
    }
    return [];
  }

  static Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    if (kIsWeb) {
      try {
        final promise = js_util.callMethod(
          js_util.globalThis, 
          'getPlaceByIDDetails', 
          [placeId]
        );
        final Map? details = js_util.dartify(await js_util.promiseToFuture(promise)) as Map?;
        if (details != null) {
          return {
            'name': details['name'],
            'lat': details['lat'],
            'lng': details['lng'],
          };
        }
      } catch (e) {
        print('JS Details Error: $e');
      }
    }

    final String url =
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId'
        '&fields=name,geometry'
        '&key=$_apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final result = data['result'];
          final location = result['geometry']?['location'];
          return {
            'name': result['name'],
            'lat': location?['lat'],
            'lng': location?['lng'],
          };
        }
      }
    } catch (e) {
      print('Error fetching place details: $e');
    }
    return null;
  }
}
