import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_theme.dart';
import '../services/transit_data_service.dart';
import '../services/routing_service.dart';

class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({super.key});

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  GoogleMapController? _mapController;
  String _selectedMode = 'Metro';

  // For Speedo, keep track of which route number is selected
  String? _selectedSpeedoRoute;

  Set<Marker> _markers = {};
  String? _chinchiFareDisplay;

  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(31.5204, 74.3587),
    zoom: 12.0,
  );

  @override
  void initState() {
    super.initState();
    _updateMarkers();
  }

  void _updateMarkers() {
    final stops = TransitDataService.getStops(
      _selectedMode,
      routeNo: _selectedMode == 'Speedo' ? _selectedSpeedoRoute : null,
    );

    final Set<Marker> newMarkers = {};

    double hue = BitmapDescriptor.hueRed;
    if (_selectedMode == 'Metro')  hue = BitmapDescriptor.hueGreen;
    if (_selectedMode == 'Orange') hue = BitmapDescriptor.hueOrange;
    if (_selectedMode == 'Speedo') hue = BitmapDescriptor.hueBlue;

    for (int i = 0; i < stops.length; i++) {
      final stop = stops[i] as Map<String, dynamic>;
      final lat = stop['lat'];
      final lng = stop['lng'];
      if (lat == null || lng == null) continue;

      // Speedo stops have no 'id' field — fall back to index-based ID
      final rawId = stop['id']?.toString() ?? '${_selectedMode}_$i';

      newMarkers.add(
        Marker(
          markerId: MarkerId(rawId),
          position: LatLng((lat as num).toDouble(), (lng as num).toDouble()),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
          infoWindow: InfoWindow(
            title: stop['name'] as String? ?? 'Stop $i',
            snippet: 'Next: ${TransitDataService.getNextDeparture(_selectedMode)}',
          ),
        ),
      );
    }

    setState(() => _markers = newMarkers);

    if (newMarkers.isNotEmpty && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(newMarkers.first.position),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Map layer ──────────────────────────────────────────────────────
          GoogleMap(
            initialCameraPosition: _initialPosition,
            markers: _markers,
            myLocationEnabled: true,
            zoomControlsEnabled: false,
            onMapCreated: (controller) {
              _mapController = controller;
              _updateMarkers();
            },
          ),

          // ── Search bar overlay ─────────────────────────────────────────────
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSearchField(
                        icon: Icons.my_location,
                        iconColor: AppTheme.primaryColor,
                        text: 'From: Where are you?',
                        onTap: () {},
                      ),
                      const Divider(height: 1, thickness: 1, color: AppTheme.borderLight),
                      _buildSearchField(
                        icon: Icons.location_on,
                        iconColor: AppTheme.textLight,
                        text: 'To: Where to?',
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Back button ────────────────────────────────────────────────────
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 130, left: 16),
                child: FloatingActionButton.small(
                  backgroundColor: Colors.white,
                  onPressed: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back, color: AppTheme.primaryColor),
                ),
              ),
            ),
          ),

          // ── Bottom options sheet ───────────────────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Transit Options',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildModeChip('Metro', Icons.directions_bus),
                            const SizedBox(width: 10),
                            _buildModeChip('Speedo', Icons.directions_bus_filled),
                            const SizedBox(width: 10),
                            _buildModeChip('Orange', Icons.train),
                            const SizedBox(width: 10),
                            _buildModeChip('Chinchi', Icons.electric_rickshaw),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Route selector for Speedo
                      if (_selectedMode == 'Speedo') ...[
                        _buildSpeedoRouteSelector(),
                        const SizedBox(height: 12),
                      ],

                      // Fare display for transit modes
                      if (_selectedMode != 'Chinchi') ...[
                        Text(
                          'Fare: Rs. ${TransitDataService.getFare(_selectedMode)}',
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],

                      // Chingchi fare calculator
                      if (_selectedMode == 'Chinchi') ...[
                        const Text(
                          'Fare calculated dynamically — Rs. 10/km (min Rs. 30)',
                          style: TextStyle(color: AppTheme.accentColor, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _testChinchiFare,
                          icon: const Icon(Icons.calculate, color: Colors.white, size: 18),
                          label: const Text(
                            'Test 5 km Fare',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        if (_chinchiFareDisplay != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _chinchiFareDisplay!,
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Speedo route picker ────────────────────────────────────────────────────

  Widget _buildSpeedoRouteSelector() {
    final routes = TransitDataService.getSpeedoRouteNumbers();
    if (routes.isEmpty) return const SizedBox.shrink();

    return Row(
      children: [
        const Text('Route:', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: routes.map((routeNo) {
                final selected = _selectedSpeedoRoute == routeNo ||
                    (_selectedSpeedoRoute == null && routeNo == routes.first);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(routeNo),
                    selected: selected,
                    selectedColor: AppTheme.accentColor.withValues(alpha: 0.2),
                    onSelected: (_) {
                      setState(() => _selectedSpeedoRoute = routeNo);
                      _updateMarkers();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // ── Mode chip ──────────────────────────────────────────────────────────────

  Widget _buildModeChip(String modeLabel, IconData icon) {
    final isSelected = _selectedMode == modeLabel;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedMode = modeLabel);
        _updateMarkers();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? AppTheme.primaryColor : Colors.grey[200],
            ),
            child: Icon(icon, color: isSelected ? Colors.white : Colors.grey[600]),
          ),
          const SizedBox(height: 4),
          Text(
            modeLabel,
            style: TextStyle(
              color: isSelected ? AppTheme.primaryColor : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ── Search field helper ────────────────────────────────────────────────────

  Widget _buildSearchField({
    required IconData icon,
    required Color iconColor,
    required String text,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 16, color: AppTheme.textDark)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Chingchi fare test ─────────────────────────────────────────────────────

  Future<void> _testChinchiFare() async {
    setState(() => _chinchiFareDisplay = 'Calculating…');

    final result = await RoutingService.getChinchiFare(
      {'lat': 31.5000, 'lng': 74.3000},
      {'lat': 31.5451, 'lng': 74.3000}, // ~5 km north
    );

    if (!mounted) return;
    if (result != null) {
      final dist = (result['distanceKm'] as num).toStringAsFixed(1);
      final fare = result['fare'];
      setState(() => _chinchiFareDisplay = '$dist km → Rs. $fare');
    } else {
      setState(() => _chinchiFareDisplay = 'Calculation failed. Is the emulator running?');
    }
  }
}
