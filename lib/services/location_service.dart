import 'dart:convert';
import 'package:http/http.dart' as http;

class LocationService {
  static const String _apiKey = 'AIzaSyDqgg5W1Ka1oDux9VsD3oJP6BWp3vuma1g';
  // Restrict to Lahore roughly
  static const String _location = '31.5204,74.3587';
  static const String _radius = '50000'; // 50km radius

  static Future<List<Map<String, dynamic>>> getSuggestions(String query) async {
    if (query.isEmpty) {
      return [];
    }

    final String url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=$_apiKey&location=$_location&radius=$_radius&components=country:pk';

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
                'main_text': p['structured_formatting']['main_text'],
                'secondary_text': p['structured_formatting']['secondary_text'],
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
    final String url =
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_apiKey&fields=name,geometry';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final location = data['result']['geometry']['location'];
          return {
            'name': data['result']['name'],
            'lat': location['lat'],
            'lng': location['lng'],
          };
        }
      }
    } catch (e) {
      print('Error fetching place details: $e');
    }
    return null;
  }
}
