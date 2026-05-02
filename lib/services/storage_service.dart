import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _historyKey = 'search_history';
  static const String _favoritesKey = 'favorite_routes';

  // --- Search History ---
  static Future<List<Map<String, dynamic>>> getRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final String? historyJson = prefs.getString(_historyKey);
    if (historyJson == null) return [];
    return List<Map<String, dynamic>>.from(json.decode(historyJson));
  }

  static Future<void> saveRecentSearch(Map<String, dynamic> location) async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> history = await getRecentSearches();
    
    // Remove if already exists (to move to top)
    history.removeWhere((item) => item['name'] == location['name']);
    
    // Add to top
    history.insert(0, {
      'name': location['name'],
      'lat': location['lat'],
      'lng': location['lng'],
    });
    
    // Keep only last 5
    if (history.length > 5) {
      history = history.sublist(0, 5);
    }
    
    await prefs.setString(_historyKey, json.encode(history));
  }

  // --- Favourite Journeys ---
  static Future<List<Map<String, dynamic>>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final String? favsJson = prefs.getString(_favoritesKey);
    if (favsJson == null) return [];
    return List<Map<String, dynamic>>.from(json.decode(favsJson));
  }

  /// Save / remove a favourite journey. Returns true when added, false when removed.
  static Future<bool> toggleFavoriteJourney({
    required Map<String, dynamic> origin,
    required Map<String, dynamic> destination,
    required int durationMins,
    required int fareRs,
  }) async {
    final prefs  = await SharedPreferences.getInstance();
    final favs   = await getFavorites();
    final String id = '${origin['name']}__${destination['name']}';
    final int idx = favs.indexWhere((f) => f['id'] == id);

    if (idx >= 0) {
      favs.removeAt(idx);
      await prefs.setString(_favoritesKey, json.encode(favs));
      return false; // removed
    } else {
      favs.insert(0, {
        'id':           id,
        'originName':   origin['name'],
        'originLat':    origin['lat'],
        'originLng':    origin['lng'],
        'destName':     destination['name'],
        'destLat':      destination['lat'],
        'destLng':      destination['lng'],
        'durationMins': durationMins,
        'fareRs':       fareRs,
        'addedAt':      DateTime.now().toIso8601String(),
      });
      await prefs.setString(_favoritesKey, json.encode(favs));
      return true; // added
    }
  }

  static Future<bool> isJourneyFavorite(
      String originName, String destName) async {
    final favs = await getFavorites();
    final id   = '${originName}__${destName}';
    return favs.any((f) => f['id'] == id);
  }

  // Legacy shim (keep so nothing else breaks)
  static Future<bool> toggleFavorite(
      Map<String, dynamic> routeData, String uniqueId) async {
    return toggleFavoriteJourney(
      origin:      {'name': uniqueId, 'lat': 0, 'lng': 0},
      destination: {'name': routeData['destination'] ?? '', 'lat': 0, 'lng': 0},
      durationMins: 0, fareRs: 0,
    );
  }

  static Future<bool> isFavorite(String uniqueId) async {
    final favs = await getFavorites();
    return favs.any((f) => f['id'] == uniqueId);
  }
}
