import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Persistent cloud storage backed by Firestore — no authentication required.
///
/// All reads use an in-memory cache so the UI responds instantly.
/// Firestore writes happen in the background — the user never waits.
class StorageService {
  static const String _deviceIdKey = 'device_id';
  static const String _devicesCol  = 'devices';

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  // ── In-memory cache ────────────────────────────────────────────────────────
  static String?                       _cachedDeviceId;
  static List<Map<String, dynamic>>?   _cachedFavourites;
  static List<Map<String, dynamic>>?   _cachedRecent;

  // ── Device ID ──────────────────────────────────────────────────────────────

  static Future<String> getDeviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;
    final prefs = await SharedPreferences.getInstance();
    String? id = prefs.getString(_deviceIdKey);
    if (id == null || id.isEmpty) {
      id = const Uuid().v4();
      await prefs.setString(_deviceIdKey, id);
    }
    _cachedDeviceId = id;
    return id;
  }

  static DocumentReference _doc(String deviceId) =>
      _db.collection(_devicesCol).doc(deviceId);

  // ── Internal: write to Firestore in background (fire-and-forget) ───────────

  static void _syncFavourites(
      String deviceId, List<Map<String, dynamic>> favs) {
    _doc(deviceId)
        .set({'favourites': favs}, SetOptions(merge: true))
        .catchError((_) {}); // silent — cache is source of truth
  }

  static void _syncRecent(
      String deviceId, List<Map<String, dynamic>> recent) {
    _doc(deviceId)
        .set({'recentSearches': recent}, SetOptions(merge: true))
        .catchError((_) {});
  }

  // ── Recent Searches ────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getRecentSearches() async {
    // Return cache instantly if available
    if (_cachedRecent != null) return List.from(_cachedRecent!);
    try {
      final snap = await _doc(await getDeviceId()).get();
      if (!snap.exists) {
        _cachedRecent = [];
        return [];
      }
      final data = snap.data() as Map<String, dynamic>?;
      final list = data?['recentSearches'] as List<dynamic>? ?? [];
      _cachedRecent =
          list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      return List.from(_cachedRecent!);
    } catch (_) {
      _cachedRecent = [];
      return [];
    }
  }

  static Future<void> saveRecentSearch(Map<String, dynamic> location) async {
    try {
      final id      = await getDeviceId();
      final current = await getRecentSearches(); // hits cache

      current.removeWhere((item) => item['name'] == location['name']);
      current.insert(0, {
        'name': location['name'],
        'lat':  location['lat'],
        'lng':  location['lng'],
      });

      _cachedRecent = current.length > 5 ? current.sublist(0, 5) : current;

      // Write to Firestore silently in background
      _syncRecent(id, _cachedRecent!);
    } catch (_) {}
  }

  // ── Favourite Journeys ─────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    // Return cache instantly if available
    if (_cachedFavourites != null) return List.from(_cachedFavourites!);
    try {
      final snap = await _doc(await getDeviceId()).get();
      if (!snap.exists) {
        _cachedFavourites = [];
        return [];
      }
      final data = snap.data() as Map<String, dynamic>?;
      final list = data?['favourites'] as List<dynamic>? ?? [];
      _cachedFavourites =
          list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      return List.from(_cachedFavourites!);
    } catch (_) {
      _cachedFavourites = [];
      return [];
    }
  }

  /// Toggle a favourite journey. Returns true when added, false when removed.
  /// Updates cache instantly — Firestore sync happens in the background.
  static Future<bool> toggleFavoriteJourney({
    required Map<String, dynamic> origin,
    required Map<String, dynamic> destination,
    required int durationMins,
    required int fareRs,
  }) async {
    try {
      final id        = await getDeviceId();
      final favs      = await getFavorites(); // instant from cache
      final journeyId = '${origin['name']}__${destination['name']}';
      final idx       = favs.indexWhere((f) => f['id'] == journeyId);

      if (idx >= 0) {
        favs.removeAt(idx);
        _cachedFavourites = favs;
        _syncFavourites(id, favs); // background
        return false; // removed
      } else {
        favs.insert(0, {
          'id':           journeyId,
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
        _cachedFavourites = favs;
        _syncFavourites(id, favs); // background
        return true; // added
      }
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isJourneyFavorite(
      String originName, String destName) async {
    final favs = await getFavorites(); // instant from cache
    return favs.any((f) => f['id'] == '${originName}__${destName}');
  }

  // ── Legacy shims ───────────────────────────────────────────────────────────

  static Future<bool> toggleFavorite(
      Map<String, dynamic> routeData, String uniqueId) async {
    return toggleFavoriteJourney(
      origin:       {'name': uniqueId, 'lat': 0, 'lng': 0},
      destination:  {'name': routeData['destination'] ?? '', 'lat': 0, 'lng': 0},
      durationMins: 0,
      fareRs:       0,
    );
  }

  static Future<bool> isFavorite(String uniqueId) async {
    final favs = await getFavorites(); // instant from cache
    return favs.any((f) => f['id'] == uniqueId);
  }
}
