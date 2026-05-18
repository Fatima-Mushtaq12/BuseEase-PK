import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  static String?                     _cachedUserName;
  static List<Map<String, dynamic>>? _cachedJourneyHistory;

  /// Call on logout to flush in-memory cache.
  /// SharedPreferences history is keyed per user-UID so it stays on device
  /// but won't leak to a different user's session.
  static void clearCache() {
    _cachedFavourites     = null;
    _cachedRecent         = null;
    _cachedUserName       = null;
    _cachedJourneyHistory = null;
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

  // ── User Profile Name ─────────────────────────────────────────────────────

  /// Persist the user's display name to Firestore (fallback when Firebase Auth
  /// displayName is null e.g. immediately after signup).
  static Future<void> saveUserName(String name) async {
    _cachedUserName = name;
    _userDoc?.set({'profileName': name}, SetOptions(merge: true))
        .catchError((_) {});
  }

  /// Returns the stored name, or null if not saved.
  static Future<String?> getUserName() async {
    if (_cachedUserName != null) return _cachedUserName;
    if (_userDoc == null) return null;
    try {
      final snap = await _userDoc!.get();
      if (!snap.exists) return null;
      final data = snap.data() as Map<String, dynamic>?;
      _cachedUserName = data?['profileName'] as String?;
      return _cachedUserName;
    } catch (_) {
      return null;
    }
  }

  // ── Journey History ────────────────────────────────────────────────────────
  // Primary store: SharedPreferences (local, works without internet).
  // Secondary store: Firestore (background sync, best-effort only).

  static String _historyKey() =>
      'journeyHistory_${_uid ?? 'guest'}';

  /// Load history: memory cache → SharedPreferences → Firestore (fallback).
  static Future<List<Map<String, dynamic>>> getJourneyHistory() async {
    // 1. Memory cache
    if (_cachedJourneyHistory != null) return List.from(_cachedJourneyHistory!);

    // 2. SharedPreferences (local, always available)
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw   = prefs.getString(_historyKey());
      if (raw != null && raw.isNotEmpty) {
        final list = (jsonDecode(raw) as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _cachedJourneyHistory = list;
        return List.from(list);
      }
    } catch (_) {}

    // 3. Firestore fallback (may fail on blocked WiFi)
    if (_userDoc != null) {
      try {
        final snap = await _userDoc!.get();
        if (snap.exists) {
          final data = snap.data() as Map<String, dynamic>?;
          final list = data?['journeyHistory'] as List<dynamic>? ?? [];
          _cachedJourneyHistory = list
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          // Back-fill local store so future reads are instant
          _saveHistoryLocally(_cachedJourneyHistory!);
          return List.from(_cachedJourneyHistory!);
        }
      } catch (_) {}
    }

    _cachedJourneyHistory = [];
    return [];
  }

  /// Persist the history list to SharedPreferences.
  static Future<void> _saveHistoryLocally(
      List<Map<String, dynamic>> history) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_historyKey(), jsonEncode(history));
    } catch (_) {}
  }

  /// Saves a journey to the user's travel history (max 30 entries).
  /// Always writes to SharedPreferences first (instant, no internet needed).
  /// Also syncs to Firestore in the background (best-effort).
  static Future<void> saveJourneyToHistory({
    required String originName,
    required String destName,
    required int durationMins,
    required int fareRs,
    double originLat = 0,
    double originLng = 0,
    double destLat = 0,
    double destLng = 0,
  }) async {
    try {
      final history = await getJourneyHistory();
      // Remove any existing entry for the same origin → destination pair
      history.removeWhere(
        (e) => e['originName'] == originName && e['destName'] == destName,
      );
      history.insert(0, {
        'originName':   originName,
        'destName':     destName,
        'durationMins': durationMins,
        'fareRs':       fareRs,
        'originLat':    originLat,
        'originLng':    originLng,
        'destLat':      destLat,
        'destLng':      destLng,
        'travelledAt':  DateTime.now().toIso8601String(),
      });
      final trimmed = history.length > 30 ? history.sublist(0, 30) : history;
      _cachedJourneyHistory = trimmed;

      // ① Local write — always succeeds, no network needed
      await _saveHistoryLocally(trimmed);

      // ② Firestore sync — fire-and-forget, silently ignored if offline
      _userDoc?.set({'journeyHistory': trimmed}, SetOptions(merge: true))
          .catchError((_) {});
    } catch (_) {}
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
