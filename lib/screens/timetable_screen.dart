import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../theme/app_theme.dart';
import '../services/transit_data_service.dart';
import '../services/firestore_service.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  List<Map<String, dynamic>> _nearbyStops = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNearbyStops();
  }

  Future<void> _loadNearbyStops() async {
    try {
      // 1. Try last known position for "Instant" feel
      Position? position = await Geolocator.getLastKnownPosition();
      if (position != null) {
        final initialStops = await _firestoreService.getNearbyStops(position.latitude, position.longitude);
        setState(() {
          _nearbyStops = initialStops;
          _isLoading = false;
        });
      }

      // 2. Then get fresh position for precision
      position = await _determinePosition();
      final freshStops = await _firestoreService.getNearbyStops(position.latitude, position.longitude);
      
      setState(() {
        _nearbyStops = freshStops;
        _isLoading = false;
      });
    } catch (e) {
      // Fallback to a default Lahore position if GPS fails completely
      const double lahoreLat = 31.5204;
      const double lahoreLng = 74.3587;
      final stops = await _firestoreService.getNearbyStops(lahoreLat, lahoreLng);
      setState(() {
        _nearbyStops = stops;
        _isLoading = false;
        _error = "Using default Lahore location (GPS unavailable)";
      });
    }
  }

  Future<void> _seedData() async {
    setState(() => _isLoading = true);
    try {
      await TransitDataService.seedFirestore();
      await _loadNearbyStops();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firestore seeded successfully!')),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Seeding failed: $e')),
      );
    }
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Location services are disabled.');

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return Future.error('Location permissions are denied');
    }
    
    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permissions are permanently denied.');
    } 

    return await Geolocator.getCurrentPosition();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        title: const Text(
          'Timetables',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadNearbyStops();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : Column(
              children: [
                if (_error != null)
                  Container(
                    width: double.infinity,
                    color: Colors.orange.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ),
                if (_nearbyStops.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text('No stops found in Firestore.'),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _seedData,
                            icon: const Icon(Icons.upload),
                            label: const Text('Seed Firestore from JSON'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _nearbyStops.length,
                      itemBuilder: (context, index) {
                        final stop = _nearbyStops[index];
                        final String mode = stop['mode'] ?? 'Bus';
                        
                        Color modeColor = Colors.grey;
                        if (mode == 'Metro') modeColor = Colors.green;
                        if (mode == 'Orange') modeColor = Colors.orange;
                        if (mode == 'Speedo') modeColor = Colors.blue;
                        
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: modeColor.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                mode == 'Orange' ? Icons.train : Icons.directions_bus,
                                color: modeColor,
                              ),
                            ),
                            title: Text(
                              stop['name'] ?? 'Unknown Stop',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '$mode Line • ${stop['distance'].toStringAsFixed(1)} km away',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  TransitDataService.getNextDeparture(mode),
                                  style: TextStyle(
                                    color: modeColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const Text(
                                  'Scheduled',
                                  style: TextStyle(fontSize: 10, color: AppTheme.textLight),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}
