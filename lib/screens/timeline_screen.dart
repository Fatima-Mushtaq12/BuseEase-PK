import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/chingchi_suggestion.dart';
import '../services/routing_service.dart';

class TimelineScreen extends StatefulWidget {
  final List<dynamic> segments;
  final String originName;
  final String destinationName;
  final double originLat;
  final double originLng;
  final double destLat;
  final double destLng;
  final DateTime? departureTime;

  const TimelineScreen({
    super.key,
    required this.segments,
    required this.originName,
    required this.destinationName,
    this.originLat = 31.5204,
    this.originLng = 74.3587,
    this.destLat = 31.5204,
    this.destLng = 74.3587,
    this.departureTime,
  });

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  final Set<int> _expanded = {};
  bool _showMap = false;
  late final DateTime _departure;
  late final List<DateTime> _times;
  late final List<Map<String, dynamic>> _segs;

  final Completer<GoogleMapController> _mapController = Completer();

  // Road-following polyline points per segment index (from Directions API).
  // Null means we haven't fetched yet; empty list means fetch failed → fallback.
  final Map<int, List<LatLng>> _segPolylines = {};
  // Turn-by-turn steps per segment index.
  final Map<int, List<Map<String, dynamic>>> _segSteps = {};

  @override
  void initState() {
    super.initState();
    _segs = widget.segments
        .cast<Map<String, dynamic>>()
        .where((s) {
          final type = s['type'] as String;
          final dur  = (s['duration_mins'] as num?)?.toDouble() ?? 0.0;
          if ((type == 'Walking' || type == 'Transfer') && dur < 0.5) return false;
          return true;
        })
        .toList();

    _departure = widget.departureTime ?? DateTime.now();
    var t = _departure;
    _times = [t];
    for (final seg in _segs) {
      final mins = (seg['duration_mins'] as num?)?.toDouble() ?? 0.0;
      t = t.add(Duration(minutes: mins.round()));
      _times.add(t);
    }

    // Fetch road-following directions for walk/Chingchi segments asynchronously
    _fetchDirections();
  }

  /// Fetches road-following polylines + turn-by-turn steps from Google Directions
  /// API for every walking or Chingchi segment. Transit segments keep their
  /// intermediate-stop straight lines which are accurate enough.
  Future<void> _fetchDirections() async {
    for (int i = 0; i < _segs.length; i++) {
      final seg  = _segs[i];
      final type = seg['type'] as String;
      if (type != 'Walking' && type != 'Transfer' && type != 'Chingchi') continue;

      final fromNode = seg['from'];
      final toNode   = seg['to'];
      if (fromNode is! Map || toNode is! Map) continue;

      final oLat = (fromNode['lat'] as num?)?.toDouble();
      final oLng = (fromNode['lng'] as num?)?.toDouble();
      final dLat = (toNode['lat']  as num?)?.toDouble();
      final dLng = (toNode['lng']  as num?)?.toDouble();
      if (oLat == null || oLng == null || dLat == null || dLng == null) continue;

      // Chingchi ≈ driving; walking ≈ walking
      final travelMode =
          (type == 'Walking' || type == 'Transfer') ? 'walking' : 'driving';

      final result = await RoutingService.getDirections(
        originLat: oLat, originLng: oLng,
        destLat:   dLat, destLng:   dLng,
        mode: travelMode,
      );

      if (!mounted) return;

      if (result != null) {
        final raw = result['polyline'] as List<dynamic>?;
        if (raw != null && raw.isNotEmpty) {
          _segPolylines[i] = raw
              .map((p) => LatLng(
                    (p[0] as num).toDouble(),
                    (p[1] as num).toDouble(),
                  ))
              .toList();
        }
        final rawSteps = result['steps'] as List<dynamic>?;
        if (rawSteps != null) {
          _segSteps[i] = rawSteps
              .map((s) => Map<String, dynamic>.from(s as Map))
              .toList();
        }
        setState(() {}); // Refresh map / steps as each segment loads
      }
    }
  }

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final totalMins = _segs.fold<double>(
        0, (s, seg) => s + ((seg['duration_mins'] as num?)?.toDouble() ?? 0));
    final arrival = _times.last;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (Navigator.of(context).canPop()) Navigator.of(context).pop();
          },
        ),
        title: const Text(
          'Journey Details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // ── Journey / Map tab strip ──────────────────────────────────────
          Container(
            color: AppTheme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(child: GestureDetector(
                    onTap: () => setState(() => _showMap = false),
                    child: _tabPill('Journey', !_showMap),
                  )),
                  Expanded(child: GestureDetector(
                    onTap: () => setState(() => _showMap = true),
                    child: _tabPill('Map', _showMap),
                  )),
                ],
              ),
            ),
          ),
          // ── Time summary bar ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_fmt(_departure)} — ${_fmt(arrival)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${totalMins.round()} min',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          // ── Content ──────────────────────────────────────────────────────
          Expanded(
            child: _showMap ? _buildMapView() : _buildJourneyView(),
          ),
        ],
      ),
    );
  }

  // ── Journey view ──────────────────────────────────────────────────────────

  Widget _buildJourneyView() {
    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 40),
      children: _buildSteps(),
    );
  }

  List<Widget> _buildSteps() {
    final steps = <Widget>[];

    // Origin
    steps.add(_originDestRow(
        name: widget.originName, time: _fmt(_departure), isOrigin: true));

    for (int i = 0; i < _segs.length; i++) {
      final seg  = _segs[i];
      final type = seg['type'] as String;
      final dur  = (seg['duration_mins'] as num?)?.toDouble() ?? 0.0;
      final dist = (seg['distance_km'] as num?)?.toDouble() ?? 0.0;
      final from = _nodeName(seg['from']);
      final to   = _nodeName(seg['to']);
      final line = seg['line'] as String? ?? '';
      final intermediateStops =
          (seg['intermediateStops'] as List<dynamic>?) ?? const [];

      switch (type) {
        case 'Walking':
        case 'Transfer':
          steps.add(_walkStep(i, from, to, dur, dist));
          if (dur > 10) {
            steps.add(Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ChingchiSuggestion(
                walkingDurationMins: dur.round(),
                onBookTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Finding nearby Chingchi…')),
                ),
              ),
            ));
          }
        case 'Chingchi':
          steps.add(_chingchiStep(i, from, to, dur, dist));
        default:
          steps.add(_transitStep(i, seg, from, to, line, dur, intermediateStops));
      }
    }

    // Destination
    steps.add(_originDestRow(
        name: widget.destinationName, time: _fmt(_times.last), isOrigin: false));
    steps.add(const SizedBox(height: 32));
    return steps;
  }

  // ── Google Maps view ─────────────────────────────────────────────────────

  Widget _buildMapView() {
    final origin = LatLng(widget.originLat, widget.originLng);
    final dest   = LatLng(widget.destLat,   widget.destLng);
    final center = LatLng(
      (widget.originLat + widget.destLat) / 2,
      (widget.originLng + widget.destLng) / 2,
    );

    // Build per-segment colored polylines directly from each segment's own coords.
    // Each segment contributes: [from] → [intermediate stops] → [to]
    // Adjacent segments share endpoints so the full path is continuous.
    final polylines = <Polyline>{};
    LatLng prevPoint = origin;

    for (int i = 0; i < _segs.length; i++) {
      final seg          = _segs[i];
      final type         = seg['type'] as String;
      final line         = seg['line'] as String? ?? '';
      final intermediates =
          (seg['intermediateStops'] as List<dynamic>?) ?? const [];

      // ── Collect this segment's points ──────────────────────────────────────
      final segPoints = <LatLng>[prevPoint];

      // Board / from point
      final fromNode = seg['from'];
      if (fromNode is Map &&
          fromNode['lat'] != null &&
          fromNode['lng'] != null) {
        final pt = LatLng(
          (fromNode['lat'] as num).toDouble(),
          (fromNode['lng'] as num).toDouble(),
        );
        if (pt.latitude != prevPoint.latitude ||
            pt.longitude != prevPoint.longitude) {
          segPoints.add(pt);
        }
      }

      // Intermediate stops along the transit line
      for (final stop in intermediates) {
        if (stop is Map && stop['lat'] != null && stop['lng'] != null) {
          segPoints.add(LatLng(
            (stop['lat'] as num).toDouble(),
            (stop['lng'] as num).toDouble(),
          ));
        }
      }

      // Alight / to point
      final toNode = seg['to'];
      LatLng toPoint = prevPoint;
      if (toNode is Map && toNode['lat'] != null && toNode['lng'] != null) {
        toPoint = LatLng(
          (toNode['lat'] as num).toDouble(),
          (toNode['lng'] as num).toDouble(),
        );
        segPoints.add(toPoint);
      }

      // Last segment: connect to final destination
      if (i == _segs.length - 1) segPoints.add(dest);

      prevPoint = toPoint;

      // ── Colour and style ───────────────────────────────────────────────────
      Color segColor;
      List<PatternItem> patterns = [];
      int width = 5;
      if (type == 'Walking' || type == 'Transfer') {
        segColor = Colors.teal;
        patterns = [PatternItem.dash(12), PatternItem.gap(6)];
        width = 3;
      } else if (type == 'Chingchi') {
        segColor = Colors.amber[700]!;
        width = 5;
      } else {
        segColor = _lineColor(line);
      }

      // Prefer road-following polyline from Directions API; fall back to straight.
      final roadPoints = _segPolylines[i];
      final finalPoints = (roadPoints != null && roadPoints.length >= 2)
          ? roadPoints
          : segPoints;

      if (finalPoints.length >= 2) {
        polylines.add(Polyline(
          polylineId: PolylineId('seg_$i'),
          points: finalPoints,
          color: segColor,
          width: width,
          patterns: patterns,
        ));
      }
    }

    return GoogleMap(
      cloudMapId: '469ec1dc0a3a376b9696bcde',
      initialCameraPosition: CameraPosition(target: center, zoom: 12),
      onMapCreated: (c) => _mapController.complete(c),
      markers: {
        Marker(
          markerId: const MarkerId('origin'),
          position: origin,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(title: widget.originName),
        ),
        Marker(
          markerId: const MarkerId('dest'),
          position: dest,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(title: widget.destinationName),
        ),
      },
      polylines: polylines,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: true,
    );
  }

  // ── Origin / Destination row ──────────────────────────────────────────────

  Widget _originDestRow({
    required String name,
    required String time,
    required bool isOrigin,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              time,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600]),
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOrigin ? AppTheme.primaryColor : Colors.red,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: (isOrigin ? AppTheme.primaryColor : Colors.red)
                      .withValues(alpha: 0.4),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(name,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Transit step ──────────────────────────────────────────────────────────

  Widget _transitStep(
    int idx,
    Map<String, dynamic> seg,
    String from,
    String to,
    String line,
    double dur,
    List<dynamic> intermediateStops,
  ) {
    final color    = _lineColor(line);
    final open     = _expanded.contains(idx);
    final stopCount = intermediateStops.length + 2; // board + intermediates + alight
    final dest     = to.split(',').first.trim();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Left: timestamp + vertical line ─────────────────────────────
          SizedBox(
            width: 68,
            child: Padding(
              padding: const EdgeInsets.only(right: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 14, right: 14),
                    child: Text(
                      _fmt(_times[idx]),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[600]),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 4,
                        color: color,
                        margin: const EdgeInsets.only(right: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ── Dot on line ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: color, width: 2.5),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // ── Card ─────────────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8, right: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.hardEdge,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Colored header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      color: color,
                      child: Row(
                        children: [
                          Icon(_lineIcon(line), color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            _shortName(line),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward,
                              color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Towards $dest',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Board stop
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                      child: Row(
                        children: [
                          Icon(Icons.radio_button_checked,
                              size: 15, color: color),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              from,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Stop count + expand toggle
                    GestureDetector(
                      onTap: () => setState(() =>
                          open ? _expanded.remove(idx) : _expanded.add(idx)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 2,
                              height: 20,
                              color: color.withValues(alpha: 0.3),
                              margin: const EdgeInsets.only(left: 7, right: 14),
                            ),
                            Text(
                              stopCount > 2
                                  ? '$stopCount stops · ${dur.round()} min'
                                  : '${dur.round()} min',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey[600]),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Operated by ${_operator(line)}',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[400]),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Spacer(),
                            if (intermediateStops.isNotEmpty)
                              Icon(
                                open
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 16,
                                color: Colors.grey,
                              ),
                          ],
                        ),
                      ),
                    ),
                    // Intermediate stops (expanded)
                    if (open && intermediateStops.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(left: 35, right: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: intermediateStops.map((stop) {
                            final stopName = stop is Map
                                ? (stop['name'] as String? ?? '—')
                                : stop.toString();
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(children: [
                                Icon(Icons.circle,
                                    size: 7, color: color.withValues(alpha: 0.6)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    stopName,
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ),
                              ]),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    // Alight stop
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Row(
                        children: [
                          Icon(Icons.radio_button_unchecked,
                              size: 15, color: color),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              to,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Walking step ──────────────────────────────────────────────────────────

  Widget _walkStep(int idx, String from, String to, double dur, double dist) {
    final open    = _expanded.contains(idx);
    final distStr = dist >= 1
        ? '${dist.toStringAsFixed(1)} km'
        : dist > 0
            ? '${(dist * 1000).round()} m'
            : '';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left: timestamp + dotted line
          SizedBox(
            width: 68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 10, right: 14),
                  child: Text(
                    _fmt(_times[idx]),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[500]),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(right: 14, top: 4),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: Colors.teal[300]!,
                            width: 2,
                            style: BorderStyle.solid,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Dot
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: Colors.grey[400]!, width: 2),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Walk card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 6, right: 16),
              child: GestureDetector(
                onTap: () => setState(() =>
                    open ? _expanded.remove(idx) : _expanded.add(idx)),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.directions_walk,
                            size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 6),
                        Text(
                          'Walk ${dur.round()} min'
                          '${distStr.isNotEmpty ? '  ·  $distStr' : ''}',
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey[700]),
                        ),
                        const Spacer(),
                        Icon(
                          open
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 16,
                          color: Colors.grey[400],
                        ),
                      ]),
                      if (open) ...[
                        const SizedBox(height: 8),
                        // Show turn-by-turn steps if loaded from Directions API
                        if (_segSteps[idx] != null && _segSteps[idx]!.isNotEmpty)
                          ..._segSteps[idx]!.map((step) => _walkInstruction(
                                _maneuverIcon(step['maneuver'] as String? ?? ''),
                                step['instruction'] as String? ?? '',
                                sub: step['distance'] as String? ?? '',
                              ))
                        else ...[
                          // Fallback while steps load or if API unavailable
                          _walkInstruction(
                              Icons.arrow_forward, 'Walk towards $to'),
                          if (distStr.isNotEmpty)
                            _walkInstruction(
                                Icons.straighten, 'Distance: $distStr'),
                          if (dur > 1)
                            _walkInstruction(
                                Icons.timer_outlined,
                                'Approx. ${dur.round()} min on foot'),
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

  Widget _walkInstruction(IconData icon, String text, {String sub = ''}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 14, color: Colors.teal[500]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text,
                    style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                if (sub.isNotEmpty)
                  Text(sub,
                      style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Map a Google Directions maneuver string to a Material icon.
  IconData _maneuverIcon(String maneuver) {
    switch (maneuver) {
      case 'turn-left':
      case 'sharp-left':
      case 'slight-left':
        return Icons.turn_left;
      case 'turn-right':
      case 'sharp-right':
      case 'slight-right':
        return Icons.turn_right;
      case 'uturn-left':
      case 'uturn-right':
        return Icons.u_turn_left;
      case 'roundabout-left':
      case 'roundabout-right':
        return Icons.roundabout_left;
      case 'merge':
      case 'ramp-left':
      case 'ramp-right':
        return Icons.merge;
      case 'fork-left':
      case 'fork-right':
        return Icons.fork_right;
      case 'ferry':
        return Icons.directions_ferry;
      default:
        return Icons.straight;
    }
  }

  // ── Chingchi step ─────────────────────────────────────────────────────────

  Widget _chingchiStep(int idx, String from, String to, double dur, double dist) {
    final fare    = dist > 0 ? (dist * 10).round() : null;
    final open    = _expanded.contains(idx);
    final distStr = dist >= 1
        ? '${dist.toStringAsFixed(1)} km'
        : dist > 0
            ? '${(dist * 1000).round()} m'
            : '';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left: timestamp + colored line
          SizedBox(
            width: 68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 14, right: 14),
                  child: Text(
                    _fmt(_times[idx]),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600]),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 4,
                    color: Colors.amber[400],
                    margin: const EdgeInsets.only(right: 14, top: 2),
                  ),
                ),
              ],
            ),
          ),
          // Dot
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.amber[700],
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Chingchi card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8, right: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber[200]!),
                ),
                clipBehavior: Clip.hardEdge,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      color: Colors.amber[700],
                      child: const Row(children: [
                        Icon(Icons.electric_rickshaw,
                            color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text('Chingchi Rickshaw',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ]),
                    ),
                    GestureDetector(
                      onTap: () => setState(() =>
                          open ? _expanded.remove(idx) : _expanded.add(idx)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.radio_button_checked,
                                  size: 14, color: Colors.amber[700]),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(from,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ]),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      [
                                        '${dur.round()} min',
                                        if (distStr.isNotEmpty) distStr,
                                        if (fare != null) '~Rs. $fare',
                                      ].join('  ·  '),
                                      style: TextStyle(
                                          fontSize: 12, color: Colors.amber[900]),
                                    ),
                                  ),
                                  Icon(
                                    open
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
                                    size: 16,
                                    color: Colors.amber[700],
                                  ),
                                ],
                              ),
                            ),
                            // Turn-by-turn directions (expanded)
                            if (open) ...[
                              const Divider(height: 12),
                              if (_segSteps[idx] != null &&
                                  _segSteps[idx]!.isNotEmpty)
                                ..._segSteps[idx]!.map((step) =>
                                    _walkInstruction(
                                      _maneuverIcon(
                                          step['maneuver'] as String? ?? ''),
                                      step['instruction'] as String? ?? '',
                                      sub: step['distance'] as String? ?? '',
                                    ))
                              else
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    'Route directions loading…',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.amber[800]),
                                  ),
                                ),
                              const SizedBox(height: 4),
                            ],
                            Row(children: [
                              Icon(Icons.radio_button_unchecked,
                                  size: 14, color: Colors.amber[700]),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(to,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _tabPill(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: active ? AppTheme.primaryColor : Colors.white70,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  String _nodeName(dynamic node) {
    if (node == null) return widget.destinationName;
    if (node is Map) return node['name'] as String? ?? '—';
    return '—';
  }

  Color _lineColor(String line) {
    if (line.contains('Orange'))   return Colors.deepOrange;
    if (line.contains('Metro'))    return const Color(0xFF2E7D32);
    if (line.contains('Speedo'))   return const Color(0xFF1565C0);
    if (line.contains('Chingchi')) return Colors.amber[700]!;
    return Colors.grey[600]!;
  }

  IconData _lineIcon(String line) {
    if (line.contains('Orange')) return Icons.train;
    if (line.contains('Speedo')) return Icons.directions_bus_filled;
    return Icons.directions_bus;
  }

  String _shortName(String line) {
    if (line.contains('Metro'))      return 'Metro Bus';
    if (line.contains('Orange'))     return 'Orange Line';
    if (line.startsWith('Speedo '))  return line.substring(7);
    return line;
  }

  String _operator(String line) {
    if (line.contains('Orange')) return 'Punjab Metro Authority';
    if (line.contains('Metro'))  return 'Punjab Mass Transit Authority';
    if (line.contains('Speedo')) return 'PMTA Speedo Service';
    return 'BusEasePK Transit';
  }
}
