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

  // --- Favorites (Routes) ---
  static Future<List<Map<String, dynamic>>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final String? favsJson = prefs.getString(_favoritesKey);
    if (favsJson == null) return [];
    return List<Map<String, dynamic>>.from(json.decode(favsJson));
  }

  static Future<bool> toggleFavorite(Map<String, dynamic> routeData, String uniqueId) async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> favs = await getFavorites();
    
    final int index = favs.indexWhere((item) => item['id'] == uniqueId);
    bool added = false;

    if (index >= 0) {
      favs.removeAt(index);
    } else {
      favs.add({
        'id': uniqueId,
        'destination': routeData['destination'],
        'plan': routeData['plan'],
        'addedAt': DateTime.now().toIso8601String(),
      });
      added = true;
    }
    
    await prefs.setString(_favoritesKey, json.encode(favs));
    return added;
  }

  static Future<bool> isFavorite(String uniqueId) async {
    final favs = await getFavorites();
    return favs.any((item) => item['id'] == uniqueId);
  }
}
