import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'timeline_screen.dart';
import '../services/routing_service.dart';
import '../services/storage_service.dart';

class JourneyResultsScreen extends StatefulWidget {
  final Map<String, dynamic> origin;
  final Map<String, dynamic> destination;
  final bool chingchiEnabled;
  final Set<String> enabledModes;
  final DateTime departureTime;
  final String timeMode; // 'now' | 'after' | 'by'

  const JourneyResultsScreen({
    super.key,
    required this.origin,
    required this.destination,
    this.chingchiEnabled = true,
    this.enabledModes = const {'metro', 'speedo', 'orange', 'chingchi'},
    DateTime? departureTime,
    this.timeMode = 'now',
  }) : departureTime = departureTime ?? const _NowPlaceholder();

  @override
  State<JourneyResultsScreen> createState() => _JourneyResultsScreenState();
}

// Trick: const-friendly "use DateTime.now() at runtime"
class _NowPlaceholder implements DateTime {
  const _NowPlaceholder();
  @override dynamic noSuchMethod(Invocation i) => DateTime.now();
}

class _JourneyResultsScreenState extends State<JourneyResultsScreen> {
  List<_RouteOption> _allRoutes = [];
  bool _isLoading = true;
  bool _isNetworkError = false;
  String? _errorMessage;

  // Favourite state
  bool _isFav = false;

  // Closed-modes notice from backend (e.g. ["Metro","Orange Line"])
  List<String> _closedModes = [];

  // Filter state
  int _maxWalkMins = 999;
  bool _noWalking = false;
  late Set<String> _filterModes;

  // Time offset applied to the base departure time (Earlier/Later)
  int _timeOffsetMins = 0;

  late DateTime _baseTime;

  @override
  void initState() {
    super.initState();
    _filterModes = Set<String>.from(widget.enabledModes);
    _baseTime = widget.departureTime is _NowPlaceholder
        ? DateTime.now()
        : widget.departureTime;
    _fetchRoutes();
    _loadFavState();
  }

  Future<void> _loadFavState() async {
    final fav = await StorageService.isJourneyFavorite(
      widget.origin['name'] as String,
      widget.destination['name'] as String,
    );
    if (mounted) setState(() => _isFav = fav);
  }

  Future<void> _toggleFav() async {
    // Pick the first (best) route for duration/fare display in favourites
    final firstRoute = _allRoutes.isNotEmpty ? _allRoutes.first.data : null;
    final dur  = (firstRoute?['duration_mins'] as num?)?.round() ?? 0;
    final fare = (firstRoute?['total_fare_pkr'] as num?)?.round() ?? 0;

    final added = await StorageService.toggleFavoriteJourney(
      origin:       widget.origin,
      destination:  widget.destination,
      durationMins: dur,
      fareRs:       fare,
    );
    if (mounted) {
      setState(() => _isFav = added);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(added
            ? '★ Journey saved to Favourites'
            : 'Removed from Favourites'),
        duration: const Duration(seconds: 2),
      ));
    }
  }

  DateTime get _effectiveDepTime =>
      _baseTime.add(Duration(minutes: _timeOffsetMins));

  bool get _canGoEarlier =>
      // Can't go before the user's selected departure when mode is 'after'
      !(widget.timeMode == 'after' && _timeOffsetMins <= 0);

  Future<void> _fetchRoutes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isNetworkError = false;
      _closedModes = []; // clear stale warning from previous fetch
    });

    // If Chingchi is selected with any walk limit, tell backend to replace
    // all walks with Chingchi (noWalking=true covers both "No walking" checkbox
    // AND any < X min walk limit when Chingchi is available).
    final effectiveNoWalking = _noWalking ||
        (_maxWalkMins < 999 && _filterModes.contains('chingchi'));

    final result = await RoutingService.getRoutes(
      (widget.origin['lat'] as num).toDouble(),
      (widget.origin['lng'] as num).toDouble(),
      (widget.destination['lat'] as num).toDouble(),
      (widget.destination['lng'] as num).toDouble(),
      enabledModes: _filterModes,
      noWalking: effectiveNoWalking,
      departureTime: _effectiveDepTime,
    );

    if (!mounted) return;

    final data = result.data;
    if (data != null && data.values.any((v) => v is Map<String, dynamic>)) {
      // Read every key the backend returns (fastest/shortest/cheapest +
      // per-mode diversity keys like mode_Metro, mode_Orange_Line, etc.)
      final raw = <_RouteOption>[];
      data.forEach((_, value) {
        if (value is Map<String, dynamic>) {
          raw.add(_RouteOption(value));
        }
      });
      // Deduplicate: keep only routes with distinct segment signatures
      final seen = <String>{};
      final unique = <_RouteOption>[];
      for (final r in raw) {
        final sig = _routeSignature(r.data);
        if (seen.add(sig)) unique.add(r);
      }
      // Extract closed-modes notice
      final closed = (data['_closedModes'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      setState(() {
        _allRoutes = unique;
        _closedModes = closed;
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
        _isNetworkError = result.isNetworkError;
        _errorMessage = result.error ??
            'No route found between these locations.\n'
            'Try selecting points closer to transit stops.';
      });
    }
  }

  /// Signature = duration + fare + ordered segment types/lines.
  /// Two routes are considered duplicates only if ALL three match.
  String _routeSignature(Map<String, dynamic> route) {
    final segs = route['segments'] as List<dynamic>;
    final dur  = route['duration_mins'];
    final fare = route['total_fare_pkr'];
    final segStr = segs.map((s) {
      final seg = s as Map<String, dynamic>;
      return '${seg['type']}_${(seg['line'] ?? '')}';
    }).join('|');
    return '$dur|$fare|$segStr';
  }

  List<_RouteOption> get _filteredRoutes {
    return _allRoutes.where((r) {
      final segs = r.data['segments'] as List<dynamic>;
      final chingchiInModes = _filterModes.contains('chingchi');

      // No-walking filter: when Chingchi is enabled the backend already replaced
      // walking with Chingchi, so only hard-reject if Chingchi is also off.
      if (_noWalking && !chingchiInModes) {
        final hasWalk = segs.any((s) {
          final type = (s as Map<String, dynamic>)['type'] as String;
          return type == 'Walking' || type == 'Transfer';
        });
        if (hasWalk) return false;
      }

      // Max walk filter: skip entirely when Chingchi is selected —
      // backend replaces walks with Chingchi so the walk limit is irrelevant.
      if (_maxWalkMins < 999 && !chingchiInModes) {
        final walkMins = segs
            .where((s) =>
                (s as Map<String, dynamic>)['type'] == 'Walking' ||
                s['type'] == 'Transfer')
            .fold<double>(
                0,
                (sum, s) =>
                    sum + ((s['duration_mins'] as num?)?.toDouble() ?? 0));
        if (walkMins > _maxWalkMins) return false;
      }

      // Mode filter — routes containing a disabled mode are rejected
      for (final seg in segs) {
        final s    = seg as Map<String, dynamic>;
        final type = s['type'] as String;
        final line = s['line'] as String? ?? '';
        if (type == 'Transit') {
          if (line.contains('Metro')  && !_filterModes.contains('metro'))   return false;
          if (line.contains('Speedo') && !_filterModes.contains('speedo'))  return false;
          if (line.contains('Orange') && !_filterModes.contains('orange'))  return false;
        }
        if (type == 'Chingchi' && !chingchiInModes) return false;
      }
      return true;
    }).toList();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        maxWalkMins: _maxWalkMins,
        noWalking: _noWalking,
        filterModes: Set<String>.from(_filterModes),
        onApply: (walkMins, noWalk, modes) {
          final modesChanged = !modes.containsAll(_filterModes) ||
              !_filterModes.containsAll(modes);
          final walkingChanged = noWalk != _noWalking || walkMins != _maxWalkMins;
          // Atomically update filters + set loading=true so we never
          // show a flash of "no routes match" from stale results.
          setState(() {
            _maxWalkMins = walkMins;
            _noWalking   = noWalk;
            _filterModes = modes;
            if (modesChanged || walkingChanged) {
              _isLoading    = true;
              _allRoutes    = [];
              _errorMessage = null;
            }
          });
          if (modesChanged || walkingChanged) _fetchRoutes();
        },
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(
                    color: AppTheme.primaryColor))
                : _errorMessage != null
                    ? _buildError()
                    : _buildRouteList(),
          ),
        ],
      ),
      floatingActionButton: (!_isLoading && _errorMessage == null)
          ? FloatingActionButton.small(
              backgroundColor: AppTheme.primaryColor,
              onPressed: _showFilterSheet,
              tooltip: 'Filter',
              child: const Icon(Icons.tune, color: Colors.white),
            )
          : null,
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final dep = _effectiveDepTime;
    final timeStr =
        '${dep.hour.toString().padLeft(2, '0')}:${dep.minute.toString().padLeft(2, '0')}';

    return Container(
      color: AppTheme.primaryColor,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 4,
        left: 8,
        right: 16,
        bottom: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const Text('Journey Results',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(
                icon: Icon(
                  _isFav ? Icons.star : Icons.star_border,
                  color: _isFav ? Colors.amber[300] : Colors.white,
                ),
                tooltip: _isFav ? 'Remove from Favourites' : 'Save to Favourites',
                onPressed: _toggleFav,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('From: ${widget.origin['name']}',
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontStyle: FontStyle.italic),
                    overflow: TextOverflow.ellipsis),
                Text('To: ${widget.destination['name']}',
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontStyle: FontStyle.italic),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('Today at $timeStr',
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Route list ─────────────────────────────────────────────────────────────

  Widget _buildRouteList() {
    final filtered = _filteredRoutes;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Earlier button
        _timeshiftBtn(
          icon: Icons.keyboard_arrow_up,
          label: 'Earlier',
          enabled: _canGoEarlier,
          onTap: () {
            if (_canGoEarlier) {
              setState(() => _timeOffsetMins -= 30);
              _fetchRoutes();
            }
          },
        ),

        // Closed-modes notice
        if (_closedModes.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              border: Border.all(color: Colors.orange[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.orange[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_closedModes.join(' & ')} ${_closedModes.length == 1 ? 'is' : 'are'} '
                    'not running at this time (services operate 6:00 AM – 10:00 PM / 11:00 PM).',
                    style: TextStyle(fontSize: 12, color: Colors.orange[800]),
                  ),
                ),
              ],
            ),
          ),

        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No routes available at this time.\nAll selected transit services are closed.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textLight),
              ),
            ),
          )
        else
          ...filtered.map((r) => _buildRouteCard(r)),

        // Later button
        _timeshiftBtn(
          icon: Icons.keyboard_arrow_down,
          label: 'Later',
          enabled: true,
          onTap: () {
            setState(() => _timeOffsetMins += 30);
            _fetchRoutes();
          },
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _timeshiftBtn({
    required IconData icon,
    required String label,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        color: Colors.grey[100],
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 18,
                color: enabled ? AppTheme.textLight : Colors.grey[300]),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: enabled ? AppTheme.textLight : Colors.grey[300],
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteCard(_RouteOption route) {
    final dur  = (route.data['duration_mins'] as num).round();
    final fare = (route.data['total_fare_pkr'] as num).round();
    final segs = route.data['segments'] as List<dynamic>;
    final dep  = _effectiveDepTime;
    final arr  = dep.add(Duration(minutes: dur));
    final fmt  = (DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return GestureDetector(
      onTap: () {
        // Record this journey in travel history (deduplicates same origin→dest)
        StorageService.saveJourneyToHistory(
          originName:   widget.origin['name']      as String,
          destName:     widget.destination['name'] as String,
          durationMins: dur,
          fareRs:       fare,
          originLat: (widget.origin['lat']      as num).toDouble(),
          originLng: (widget.origin['lng']      as num).toDouble(),
          destLat:   (widget.destination['lat'] as num).toDouble(),
          destLng:   (widget.destination['lng'] as num).toDouble(),
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TimelineScreen(
              segments:        segs,
              originName:      widget.origin['name']      as String,
              destinationName: widget.destination['name'] as String,
              originLat: (widget.origin['lat']      as num).toDouble(),
              originLng: (widget.origin['lng']      as num).toDouble(),
              destLat:   (widget.destination['lat'] as num).toDouble(),
              destLng:   (widget.destination['lng'] as num).toDouble(),
              departureTime: dep,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Time row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${fmt(dep)} – ${fmt(arr)}',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark)),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('$dur min',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right,
                          color: AppTheme.textLight, size: 22),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildTransitStrip(segs),
              const SizedBox(height: 8),
              Text('Rs. $fare',
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransitStrip(List<dynamic> segs) {
    final items = <Widget>[];
    items.add(_stripDot(AppTheme.primaryColor, filled: false));

    for (final seg in segs) {
      final s    = seg as Map<String, dynamic>;
      final type = s['type'] as String;
      final dur  = (s['duration_mins'] as num?)?.toDouble() ?? 0.0;
      final line = s['line'] as String? ?? '';

      items.add(_stripDots());

      if (type == 'Walking' || type == 'Transfer') {
        items.add(_stripSegment(
            icon: Icons.directions_walk,
            label: '${dur.round()} min',
            color: Colors.grey[600]!,
            bgColor: Colors.grey[100]!));
      } else if (type == 'Chingchi') {
        items.add(_stripSegment(
            icon: Icons.electric_rickshaw,
            label: '${dur.round()} min',
            color: Colors.amber[800]!,
            bgColor: Colors.amber[100]!));
      } else {
        items.add(_stripBadge(line, dur));
      }
      items.add(_stripDots());
    }
    items.add(_stripDot(Colors.red, filled: true));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.center, children: items),
    );
  }

  Widget _stripDot(Color color, {required bool filled}) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? color : Colors.white,
            border: Border.all(color: color, width: 2)),
      );

  Widget _stripDots() => Row(
        children: List.generate(
          3,
          (_) => Container(
            width: 4,
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: Colors.grey[300]),
          ),
        ),
      );

  Widget _stripSegment(
      {required IconData icon,
      required String label,
      required Color color,
      required Color bgColor}) =>
      Column(children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
      ]);

  Widget _stripBadge(String line, double dur) {
    final color = _lineColor(line);
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(5)),
        child: Text(_shortName(line),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 2),
      Text('${dur.round()} min',
          style: TextStyle(fontSize: 10, color: Colors.grey[600])),
    ]);
  }

  // ── Error ──────────────────────────────────────────────────────────────────

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isNetworkError ? Icons.cloud_off_outlined : Icons.route_outlined,
              size: 64,
              color: (_isNetworkError ? Colors.red : AppTheme.textLight)
                  .withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              _isNetworkError ? 'Backend Not Reachable' : 'No Route Found',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _isNetworkError ? Colors.red[700] : AppTheme.textDark),
            ),
            const SizedBox(height: 8),
            Text(_errorMessage ?? 'Something went wrong.',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 14, color: AppTheme.textLight)),
            if (_isNetworkError) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!)),
                child: const Text('node functions/dev_server.js',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 13)),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Retry',
                  style: TextStyle(color: Colors.white)),
              onPressed: _fetchRoutes,
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Color _lineColor(String line) {
    if (line.contains('Orange'))  return Colors.deepOrange;
    if (line.contains('Metro'))   return const Color(0xFF2E7D32);
    if (line.contains('Speedo'))  return const Color(0xFF1565C0);
    return AppTheme.primaryColor;
  }

  String _shortName(String line) {
    if (line.contains('Metro'))    return 'Metro';
    if (line.contains('Orange'))   return 'OL';
    if (line.startsWith('Speedo ')) return line.substring(7);
    return line;
  }
}

// ── Data ───────────────────────────────────────────────────────────────────────

class _RouteOption {
  final Map<String, dynamic> data;
  const _RouteOption(this.data);
}

// ── Filter sheet ──────────────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final int maxWalkMins;
  final bool noWalking;
  final Set<String> filterModes;
  final void Function(int walkMins, bool noWalk, Set<String> modes) onApply;

  const _FilterSheet({
    required this.maxWalkMins,
    required this.noWalking,
    required this.filterModes,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late int _walkMins;
  late bool _noWalking;
  late Set<String> _modes;

  @override
  void initState() {
    super.initState();
    _walkMins  = widget.maxWalkMins;
    _noWalking = widget.noWalking;
    _modes     = Set<String>.from(widget.filterModes);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Filter Results',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context)),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          const Text('Walking',
              style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          // No walking toggle
          GestureDetector(
            onTap: () => setState(() {
              _noWalking = !_noWalking;
              if (_noWalking) _walkMins = 999;
            }),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: _noWalking
                        ? AppTheme.primaryColor
                        : Colors.white,
                    border: Border.all(
                        color: AppTheme.primaryColor, width: 2),
                  ),
                  child: _noWalking
                      ? const Icon(Icons.check,
                          color: Colors.white, size: 14)
                      : null,
                ),
                const SizedBox(width: 10),
                const Text('No walking',
                    style: TextStyle(fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (!_noWalking)
            Wrap(
              spacing: 8,
              children: [
                _walkChip('Any', 999),
                _walkChip('< 5 min', 5),
                _walkChip('< 10 min', 10),
                _walkChip('< 20 min', 20),
              ],
            ),
          const SizedBox(height: 20),
          const Text('Transport Modes',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _modeChip('metro',    Icons.directions_bus,        'Metro Bus'),
              _modeChip('speedo',   Icons.directions_bus_filled,  'Speedo'),
              _modeChip('orange',   Icons.train,                  'Orange Line'),
              _modeChip('chingchi', Icons.electric_rickshaw,      'Chingchi'),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                widget.onApply(_walkMins, _noWalking, _modes);
                Navigator.pop(context);
              },
              child: const Text('Apply Filters',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ),
          SizedBox(
              height: MediaQuery.of(context).viewInsets.bottom + 16),
        ],
      ),
    );
  }

  Widget _walkChip(String label, int mins) {
    final selected = _walkMins == mins;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.primaryColor,
      labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.textDark,
          fontSize: 13),
      onSelected: (_) => setState(() => _walkMins = mins),
    );
  }

  Widget _modeChip(String key, IconData icon, String label) {
    final selected = _modes.contains(key);
    return FilterChip(
      avatar: Icon(icon,
          size: 16,
          color: selected ? Colors.white : AppTheme.textDark),
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.primaryColor,
      labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.textDark,
          fontSize: 13),
      onSelected: (v) => setState(() {
        if (v) {
          _modes.add(key);
        } else if (_modes.length > 1) {
          _modes.remove(key);
        }
      }),
    );
  }
}
