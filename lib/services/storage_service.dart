import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Persistent cloud storage backed by Firestore.
/// Data is stored per authenticated user under  users/{uid}.
/// All reads use an in-memory cache so the UI responds instantly.
/// Firestore writes happen fire-and-forget in the background.
class StorageService {
  static FirebaseFirestore get _db  => FirebaseFirestore.instance;
  static String?           get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ── In-memory cache ────────────────────────────────────────────────────────
  static List<Map<String, dynamic>>? _cachedFavourites;
  static List<Map<String, dynamic>>? _cachedRecent;

  /// Call on logout / login to flush stale cache.
  static void clearCache() {
    _cachedFavourites = null;
    _cachedRecent     = null;
  }

  // ── Firestore document reference ───────────────────────────────────────────
  static DocumentReference? get _userDoc {
    final uid = _uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid);
  }

  // ── Internal: fire-and-forget writes ──────────────────────────────────────
  static void _syncFavourites(List<Map<String, dynamic>> favs) {
    _userDoc?.set({'favourites': favs}, SetOptions(merge: true))
        .catchError((_) {});
  }

  static void _syncRecent(List<Map<String, dynamic>> recent) {
    _userDoc?.set({'recentSearches': recent}, SetOptions(merge: true))
        .catchError((_) {});
  }

  // ── Recent Searches ────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getRecentSearches() async {
    if (_cachedRecent != null) return List.from(_cachedRecent!);
    if (_userDoc == null) return [];
    try {
      final snap = await _userDoc!.get();
      if (!snap.exists) { _cachedRecent = []; return []; }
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
    if (_userDoc == null) return;
    try {
      final current = await getRecentSearches();
      current.removeWhere((item) => item['name'] == location['name']);
      current.insert(0, {
        'name': location['name'],
        'lat':  location['lat'],
        'lng':  location['lng'],
      });
      _cachedRecent = current.length > 5 ? current.sublist(0, 5) : current;
      _syncRecent(_cachedRecent!);
    } catch (_) {}
  }

  // ── Favourite Journeys ─────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    if (_cachedFavourites != null) return List.from(_cachedFavourites!);
    if (_userDoc == null) return [];
    try {
      final snap = await _userDoc!.get();
      if (!snap.exists) { _cachedFavourites = []; return []; }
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

  static Future<bool> toggleFavoriteJourney({
    required Map<String, dynamic> origin,
    required Map<String, dynamic> destination,
    required int durationMins,
    required int fareRs,
  }) async {
    if (_userDoc == null) return false;
    try {
      final favs      = await getFavorites();
      final journeyId = '${origin['name']}__${destination['name']}';
      final idx       = favs.indexWhere((f) => f['id'] == journeyId);

      if (idx >= 0) {
        favs.removeAt(idx);
        _cachedFavourites = favs;
        _syncFavourites(favs);
        return false;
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
        _syncFavourites(favs);
        return true;
      }
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isJourneyFavorite(
      String originName, String destName) async {
    final favs = await getFavorites();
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
    final favs = await getFavorites();
    return favs.any((f) => f['id'] == uniqueId);
  }
}
