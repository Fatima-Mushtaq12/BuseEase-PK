import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_theme.dart';
import '../services/transit_data_service.dart';
import '../services/routing_service.dart';

// ── Top-level helpers ────────────────────────────────────────────────────────

const _frequencyMins = {'Metro': 5, 'Orange': 10, 'Speedo': 15};
const _closeHour     = {'Metro': 22, 'Orange': 22, 'Speedo': 23};

List<String> _nextDepartures(String mode, {int count = 4}) {
  final now  = DateTime.now();
  final freq = _frequencyMins[mode] ?? 10;
  final close = _closeHour[mode] ?? 22;

  DateTime t = DateTime(now.year, now.month, now.day, 6, 0);
  while (t.isBefore(now)) {
    t = t.add(Duration(minutes: freq));
  }

  final result = <String>[];
  for (int i = 0; i < count; i++) {
    if (t.hour >= close) break;
    result.add(
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
    t = t.add(Duration(minutes: freq));
  }
  return result;
}

Color _modeColor(String mode) {
  switch (mode) {
    case 'Metro':  return const Color(0xFF2E7D32);
    case 'Orange': return Colors.deepOrange;
    case 'Speedo': return const Color(0xFF1565C0);
    default:       return const Color(0xFFF57F17);
  }
}

IconData _modeIcon(String mode) {
  switch (mode) {
    case 'Metro':  return Icons.directions_bus;
    case 'Orange': return Icons.train;
    case 'Speedo': return Icons.directions_bus_filled;
    default:       return Icons.electric_rickshaw;
  }
}

// ── Screen ───────────────────────────────────────────────────────────────────

class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({super.key});

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  GoogleMapController? _mapController;
  String  _selectedMode        = 'Metro';
  String? _selectedSpeedoRoute;

  Set<Marker>   _markers   = {};
  Set<Polyline> _polylines = {};
  String? _chinchiFareDisplay;

  static const CameraPosition _initial = CameraPosition(
    target: LatLng(31.5204, 74.3587),
    zoom: 11.5,
  );

  @override
  void initState() {
    super.initState();
    _updateMap();
  }

  // ── Map refresh ────────────────────────────────────────────────────────────

  void _updateMap() {
    _buildMarkers();
    _buildPolylines();
  }

  void _buildMarkers() {
    if (_selectedMode == 'Chinchi') {
      setState(() => _markers = {});
      return;
    }

    final stops = TransitDataService.getStops(
      _selectedMode,
      routeNo: _selectedMode == 'Speedo' ? _selectedSpeedoRoute : null,
    );

    final double hue;
    switch (_selectedMode) {
      case 'Metro':  hue = BitmapDescriptor.hueGreen;  break;
      case 'Orange': hue = BitmapDescriptor.hueOrange; break;
      default:       hue = BitmapDescriptor.hueBlue;
    }

    final newMarkers = <Marker>{};
    for (int i = 0; i < stops.length; i++) {
      final stop = stops[i] as Map<String, dynamic>;
      final lat = stop['lat'];
      final lng = stop['lng'];
      if (lat == null || lng == null) continue;

      final id = stop['id']?.toString() ?? '${_selectedMode}_$i';
      newMarkers.add(Marker(
        markerId: MarkerId(id),
        position:
            LatLng((lat as num).toDouble(), (lng as num).toDouble()),
        icon: BitmapDescriptor.defaultMarkerWithHue(hue),
        onTap: () => _showStopSheet(stop, _selectedMode),
      ));
    }

    setState(() => _markers = newMarkers);

    if (newMarkers.isNotEmpty && _mapController != null) {
      _mapController!.animateCamera(
          CameraUpdate.newLatLng(newMarkers.first.position));
    }
  }

  void _buildPolylines() {
    if (_selectedMode == 'Chinchi') {
      setState(() => _polylines = {});
      return;
    }

    final stops = TransitDataService.getStops(
      _selectedMode,
      routeNo: _selectedMode == 'Speedo' ? _selectedSpeedoRoute : null,
    );

    final points = stops
        .cast<Map<String, dynamic>>()
        .where((s) => s['lat'] != null && s['lng'] != null)
        .map((s) => LatLng(
            (s['lat'] as num).toDouble(), (s['lng'] as num).toDouble()))
        .toList();

    final color = _modeColor(_selectedMode);
    final polyline = Polyline(
      polylineId: PolylineId('line_$_selectedMode'),
      points: points,
      color: color,
      width: 5,
      patterns: _selectedMode == 'Speedo'
          ? [PatternItem.dash(20), PatternItem.gap(10)]
          : [],
      jointType: JointType.round,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
    );

    setState(() => _polylines = {polyline});
  }

  // ── Stop timetable sheet ───────────────────────────────────────────────────

  void _showStopSheet(Map<String, dynamic> stop, String mode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _StopSheet(stop: stop, mode: mode),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Map ────────────────────────────────────────────────────────────
          GoogleMap(
            cloudMapId: '469ec1dc0a3a376b9696bcde',
            initialCameraPosition: _initial,
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            zoomControlsEnabled: false,
            onMapCreated: (c) {
              _mapController = c;
              _updateMap();
            },
          ),

          // ── Search bar ─────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: GestureDetector(
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Use the Plan tab to plan your journey.'),
                    duration: Duration(seconds: 2),
                  ),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: AppTheme.primaryColor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Search stops or areas…',
                          style: TextStyle(fontSize: 15, color: Colors.grey[500]),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'MAP',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Bottom panel ───────────────────────────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 14,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          const Text(
                            'Transit Lines',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          if (_selectedMode != 'Chinchi')
                            Text(
                              '${_markers.length} stops',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.textLight),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Mode chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _chip('Metro',  Icons.directions_bus,       const Color(0xFF2E7D32)),
                            const SizedBox(width: 8),
                            _chip('Orange', Icons.train,                Colors.deepOrange),
                            const SizedBox(width: 8),
                            _chip('Speedo', Icons.directions_bus_filled, const Color(0xFF1565C0)),
                            const SizedBox(width: 8),
                            _chip('Chinchi', Icons.electric_rickshaw,   const Color(0xFFF57F17)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Speedo route selector
                      if (_selectedMode == 'Speedo') ...[
                        _speedoSelector(),
                        const SizedBox(height: 10),
                      ],

                      // Info row — transit modes
                      if (_selectedMode != 'Chinchi')
                        _infoRow()
                      else
                        _chinchiPanel(),

                      // Tap hint
                      if (_selectedMode != 'Chinchi') ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.touch_app,
                                size: 13, color: AppTheme.textLight),
                            const SizedBox(width: 4),
                            const Text(
                              'Tap a stop marker to see timetable',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textLight),
                            ),
                          ],
                        ),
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

  // ── Panel widgets ──────────────────────────────────────────────────────────

  Widget _chip(String label, IconData icon, Color color) {
    final sel = _selectedMode == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMode = label;
          _selectedSpeedoRoute = null;
        });
        _updateMap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sel ? color : Colors.grey[100],
              border: Border.all(
                color: sel ? color : Colors.grey[300]!,
                width: sel ? 2 : 1,
              ),
            ),
            child: Icon(icon,
                color: sel ? Colors.white : Colors.grey[500], size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: sel ? color : Colors.grey[500],
              fontWeight: sel ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _speedoSelector() {
    final routes = TransitDataService.getSpeedoRouteNumbers();
    if (routes.isEmpty) return const SizedBox.shrink();
    final effective = _selectedSpeedoRoute ?? routes.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Feeder route:',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: routes.map((r) {
              final sel = effective == r;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(r, style: const TextStyle(fontSize: 11)),
                  selected: sel,
                  selectedColor:
                      const Color(0xFF1565C0).withValues(alpha: 0.15),
                  labelStyle: TextStyle(
                    color: sel
                        ? const Color(0xFF1565C0)
                        : Colors.grey[600],
                    fontWeight:
                        sel ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedSpeedoRoute = r);
                    _updateMap();
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _infoRow() {
    final color = _modeColor(_selectedMode);
    final freq  = _frequencyMins[_selectedMode] ?? 10;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(_modeIcon(_selectedMode), size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            'Rs. ${TransitDataService.getFare(_selectedMode)}',
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 12),
          Text(
            'Every ${freq}min',
            style: TextStyle(
                color: color.withValues(alpha: 0.75), fontSize: 12),
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Next',
                style: TextStyle(
                    fontSize: 10,
                    color: color.withValues(alpha: 0.6)),
              ),
              Text(
                TransitDataService.getNextDeparture(_selectedMode),
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chinchiPanel() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chingchi runs on-demand — no fixed stops.',
            style: TextStyle(
                color: AppTheme.textLight, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _testChinchi,
                icon: const Icon(Icons.calculate,
                    size: 15, color: Colors.white),
                label: const Text('Test 5 km fare',
                    style: TextStyle(color: Colors.white, fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF57F17),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
              if (_chinchiFareDisplay != null) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    _chinchiFareDisplay!,
                    style: const TextStyle(
                        color: Color(0xFFE65100),
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _testChinchi() async {
    setState(() => _chinchiFareDisplay = 'Calculating…');
    final r = await RoutingService.getChinchiFare(
      {'lat': 31.5000, 'lng': 74.3000},
      {'lat': 31.5451, 'lng': 74.3000},
    );
    if (!mounted) return;
    if (r != null) {
      final dist = (r['distanceKm'] as num).toStringAsFixed(1);
      setState(() => _chinchiFareDisplay = '$dist km → Rs. ${r['fare']}');
    } else {
      setState(
          () => _chinchiFareDisplay = 'Failed — is emulator running?');
    }
  }
}

// ── Stop timetable bottom sheet ──────────────────────────────────────────────

class _StopSheet extends StatelessWidget {
  final Map<String, dynamic> stop;
  final String mode;

  const _StopSheet({required this.stop, required this.mode});

  @override
  Widget build(BuildContext context) {
    final color      = _modeColor(mode);
    final icon       = _modeIcon(mode);
    final departures = _nextDepartures(mode);
    final freq       = _frequencyMins[mode] ?? 10;

    final String modeName;
    switch (mode) {
      case 'Metro':  modeName = 'Lahore Metrobus'; break;
      case 'Orange': modeName = 'Orange Line Train'; break;
      case 'Speedo': modeName = 'Speedo Feeder'; break;
      default:       modeName = mode;
    }

    final interchange = stop['interchange'] as List?;
    final area        = stop['area'] as String?;

    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Stop header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stop['name'] as String? ?? 'Stop',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              modeName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (area != null) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                area,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textLight),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Interchange chips
            if (interchange != null && interchange.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: interchange
                    .map((i) => Chip(
                          label: Text(i.toString(),
                              style: const TextStyle(fontSize: 11)),
                          backgroundColor: Colors.blue[50],
                          labelStyle:
                              const TextStyle(color: Color(0xFF1565C0)),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ))
                    .toList(),
              ),
            ],

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Departures
            Row(
              children: [
                const Text(
                  'NEXT DEPARTURES',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                Text(
                  'Every $freq min',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textLight),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (departures.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Service has ended for today. Resumes at 06:00.',
                        style: TextStyle(
                            color: Colors.orange, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
            else
              Row(
                children: departures
                    .map((time) => Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: color.withValues(alpha: 0.35)),
                            ),
                            child: Text(
                              time,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),

            const SizedBox(height: 16),

            // Fare row
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payments_outlined,
                      size: 16, color: AppTheme.textLight),
                  const SizedBox(width: 8),
                  Text(
                    'Rs. ${TransitDataService.getFare(mode)}  ·  flat fare',
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.textDark),
                  ),
                  const Spacer(),
                  Icon(Icons.access_time, size: 14, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text(
                    '06:00 – ${_closeHour[mode] ?? 22}:00',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textLight),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Plan journey button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Go to Plan tab and set "${stop['name']}" as destination.'),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                },
                icon: const Icon(Icons.directions, color: Colors.white),
                label: const Text(
                  'Plan journey to this stop',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
