import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_theme.dart';
import '../services/transit_data_service.dart';
import '../services/routing_service.dart';
import '../widgets/map_wrapper.dart';
import '../widgets/route_options_card.dart';
import 'search_location_screen.dart';
import 'journey_results_screen.dart';
import 'directions_screen.dart';

class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({super.key});

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  GoogleMapController? _mapController;
  Set<String> _selectedModes = {'Metro'};
  String _direction = 'Up';

  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  Map<String, dynamic>? _selectedDestination;
  List<Map<String, dynamic>> _routeOptions = [];

  Map<String, dynamic>? _selectedRoutePlan;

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
    if (_selectedModes.isEmpty) {
      setState(() {
        _markers = {};
      });
      return;
    }

    final Set<Marker> newMarkers = {};

    for (var mode in _selectedModes) {
      final stops = TransitDataService.getStops(mode, direction: _direction);
      
      double hue = BitmapDescriptor.hueRed;
      if (mode == 'Metro') hue = BitmapDescriptor.hueGreen;
      if (mode == 'Orange') hue = BitmapDescriptor.hueOrange;
      if (mode == 'Speedo') hue = BitmapDescriptor.hueBlue;

      for (var stop in stops) {
        if (stop['lat'] != null && stop['lng'] != null) {
          final String markerId = '${mode}_${stop['id']?.toString() ?? 'stop_${stop['name']}'}';
          newMarkers.add(
            Marker(
              markerId: MarkerId(markerId),
              position: LatLng(stop['lat'], stop['lng']),
              icon: BitmapDescriptor.defaultMarkerWithHue(hue),
              onTap: () {
                _onStopSelected(stop);
              },
              infoWindow: InfoWindow(
                title: stop['name'],
                snippet: 'Next departure: ${TransitDataService.getNextDeparture(mode)}',
              ),
            ),
          );
        }
      }
    }

    setState(() {
      _markers = newMarkers;
    });
  }

  void _onStopSelected(dynamic stop) {
    setState(() {
      _selectedDestination = {
        'name': stop['name'],
        'lat': stop['lat'],
        'lng': stop['lng'],
        'id': stop['id']?.toString() ?? 'speedo_${stop['name']}',
      };
      _updateRouteOptions();
    });
  }

  void _updateRouteOptions() {
    if (_selectedDestination == null) return;

    // Origin: Assume current location for demo (or use some stored location)
    // In a real app, this would come from LocationService or a global state
    final double originLat = 31.4700;
    final double originLng = 74.2700;
    
    final plans = TransitDataService.calculateDetailedPlans(
      originLat,
      originLng,
      _selectedDestination!,
    );

    setState(() {
      _routeOptions = plans;
      if (plans.isNotEmpty) {
        _selectRoute(plans.first);
      }
    });
  }

  void _selectRoute(Map<String, dynamic> plan) {
    Set<Polyline> polylines = {};
    int polyIndex = 0;

    for (var step in plan['steps']) {
      Color color = Colors.blue;
      bool dotted = false;

      if (step['mode'] == 'Metro') color = Colors.green;
      else if (step['mode'] == 'Orange') color = Colors.orange;
      else if (step['mode'] == 'Speedo') color = Colors.blue;
      else {
        color = Colors.blue;
        dotted = true;
      }

      final List<dynamic> points = step['points'];
      final List<LatLng> latLngPoints = points.map((p) => LatLng(p[0] as double, p[1] as double)).toList();

      polylines.add(
        Polyline(
          polylineId: PolylineId('step_$polyIndex'),
          points: latLngPoints,
          color: color,
          width: 5,
          patterns: dotted ? [PatternItem.dot, PatternItem.gap(10)] : [],
        ),
      );
      polyIndex++;
    }

    setState(() {
      _selectedRoutePlan = plan;
      _polylines = polylines;
    });

    _fitMapToRoute(polylines);
  }

  void _fitMapToRoute(Set<Polyline> polylines) {
    if (polylines.isEmpty) return;

    double? minLat, maxLat, minLng, maxLng;

    for (var poly in polylines) {
      for (var point in poly.points) {
        if (minLat == null || point.latitude < minLat) minLat = point.latitude;
        if (maxLat == null || point.latitude > maxLat) maxLat = point.latitude;
        if (minLng == null || point.longitude < minLng) minLng = point.longitude;
        if (maxLng == null || point.longitude > maxLng) maxLng = point.longitude;
      }
    }

    if (minLat != null && maxLat != null && minLng != null && maxLng != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          50.0, // Padding
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          MapWrapper(
            child: GoogleMap(
              initialCameraPosition: _initialPosition,
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: true,
              zoomControlsEnabled: false,
              onMapCreated: (controller) {
                _mapController = controller;
                _updateMarkers();
              },
              onTap: (latLng) {
                setState(() {
                  _selectedDestination = null;
                  _routeOptions = [];
                  _polylines = {};
                  _selectedRoutePlan = null;
                });
              },
            ),
          ),

          // Search Bar overlay
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(color: Colors.black12, blurRadius: 10),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: AppTheme.primaryColor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LocationSearchScreen(label: 'Destination'),
                              ),
                            );
                            if (result != null) {
                              final loc = result as Map<String, dynamic>;
                              setState(() {
                                _selectedDestination = loc;
                                _updateRouteOptions();
                                _mapController?.animateCamera(
                                  CameraUpdate.newLatLng(LatLng(loc['lat'], loc['lng'])),
                                );
                              });
                            }
                          },
                          child: Text(
                            _selectedDestination?['name'] ?? 'Where to?',
                            style: TextStyle(
                              color: _selectedDestination == null ? Colors.grey : AppTheme.textDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // TFI Bottom Card
          if (_selectedDestination != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: RouteOptionsCard(
                destination: _selectedDestination,
                options: _routeOptions,
                selectedPlan: _selectedRoutePlan,
                onSelect: (plan) {
                  _selectRoute(plan);
                },
                onDirectionsTap: () {
                  if (_selectedRoutePlan != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DirectionsScreen(
                          destination: _selectedDestination!['name'],
                          plan: _selectedRoutePlan!,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),

          // Mode Filter (Small chips at top)
          if (_selectedDestination == null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 85.0),
                child: SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _buildModeChip('Metro', Icons.directions_bus),
                      _buildModeChip('Speedo', Icons.directions_bus_filled),
                      _buildModeChip('Orange', Icons.train),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModeChip(String label, IconData icon) {
    final bool isSelected = _selectedModes.contains(label);
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label),
        avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : AppTheme.primaryColor),
        selected: isSelected,
        onSelected: (val) {
          setState(() {
            if (val) {
              _selectedModes.add(label);
            } else {
              _selectedModes.remove(label);
            }
            _updateMarkers();
          });

          if (_selectedModes.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select at least one transit mode to see stops.'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
        selectedColor: AppTheme.primaryColor,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textDark,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
