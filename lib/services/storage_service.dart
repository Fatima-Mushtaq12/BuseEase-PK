import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Persistent cloud storage backed by Firestore — no authentication required.
///
/// On first launch a random UUID is generated and stored locally as the
/// device key. All user data lives in Firestore under:
///
///   devices/{deviceId}
///     favourites:      List<Map>   — saved journey cards
///     recentSearches:  List<Map>   — last 5 searched locations
///
/// The same data is accessible as long as the app is not uninstalled (the UUID
/// survives force-stops, updates, and reboots). If the app is reinstalled a
/// new UUID is generated, which is the same behaviour as TFI Live.
class StorageService {
  static const String _deviceIdKey = 'device_id';
  static const String _devicesCol  = 'devices';

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  // ── Device ID ──────────────────────────────────────────────────────────────

  /// Returns this device's UUID, generating and persisting one on first call.
  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? id = prefs.getString(_deviceIdKey);
    if (id == null || id.isEmpty) {
      id = const Uuid().v4();
      await prefs.setString(_deviceIdKey, id);
    }
    return id;
  }

  static DocumentReference _doc(String deviceId) =>
      _db.collection(_devicesCol).doc(deviceId);

  // ── Recent Searches ────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getRecentSearches() async {
    try {
      final snap = await _doc(await getDeviceId()).get();
      if (!snap.exists) return [];
      final data = snap.data() as Map<String, dynamic>?;
      final list = data?['recentSearches'] as List<dynamic>? ?? [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveRecentSearch(Map<String, dynamic> location) async {
    try {
      final id      = await getDeviceId();
      final current = await getRecentSearches();

      current.removeWhere((item) => item['name'] == location['name']);
      current.insert(0, {
        'name': location['name'],
        'lat':  location['lat'],
        'lng':  location['lng'],
      });

      final trimmed = current.length > 5 ? current.sublist(0, 5) : current;

      await _doc(id).set(
        {'recentSearches': trimmed},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  // ── Favourite Journeys ─────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    try {
      final snap = await _doc(await getDeviceId()).get();
      if (!snap.exists) return [];
      final data = snap.data() as Map<String, dynamic>?;
      final list = data?['favourites'] as List<dynamic>? ?? [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Toggle a favourite journey. Returns true when added, false when removed.
  static Future<bool> toggleFavoriteJourney({
    required Map<String, dynamic> origin,
    required Map<String, dynamic> destination,
    required int durationMins,
    required int fareRs,
  }) async {
    try {
      final id        = await getDeviceId();
      final favs      = await getFavorites();
      final journeyId = '${origin['name']}__${destination['name']}';
      final idx       = favs.indexWhere((f) => f['id'] == journeyId);

      if (idx >= 0) {
        favs.removeAt(idx);
        await _doc(id).set({'favourites': favs}, SetOptions(merge: true));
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
        await _doc(id).set({'favourites': favs}, SetOptions(merge: true));
        return true; // added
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
      origin:      {'name': uniqueId, 'lat': 0, 'lng': 0},
      destination: {'name': routeData['destination'] ?? '', 'lat': 0, 'lng': 0},
      durationMins: 0,
      fareRs:       0,
    );
  }

  static Future<bool> isFavorite(String uniqueId) async {
    final favs = await getFavorites();
    return favs.any((f) => f['id'] == uniqueId);
  }
}
