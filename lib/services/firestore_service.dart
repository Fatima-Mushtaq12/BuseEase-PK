import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collectionName = 'stops';

  Future<void> uploadStops(List<Map<String, dynamic>> stops) async {
    final batch = _firestore.batch();
    for (var stop in stops) {
      final docRef = _firestore.collection(_collectionName).doc();
      batch.set(docRef, {
        ...stop,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<List<Map<String, dynamic>>> getNearbyStops(double lat, double lng, {int limit = 10}) async {
    try {
      final snapshot = await _firestore.collection(_collectionName).get();
      List<Map<String, dynamic>> stops = snapshot.docs.map((doc) => {
        ...doc.data(),
        'id': doc.id,
      }).toList();

      // Sort by distance locally
      for (var stop in stops) {
        stop['distance'] = _calculateDistance(lat, lng, stop['lat'], stop['lng']);
      }
      
      stops.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));
      
      return stops.take(limit).toList();
    } catch (e) {
      print('Firestore Error: $e');
      return [];
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    var p = 0.017453292519943295;
    var a = 0.5 - cos((lat2 - lat1) * p) / 2 +
          cos(lat1 * p) * cos(lat2 * p) *
          (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }
}
