import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/route_card.dart';
import '../widgets/advanced_options_sheet.dart';
import 'timeline_screen.dart';
import '../services/routing_service.dart';

class JourneyResultsScreen extends StatefulWidget {
  final Map<String, dynamic> origin;
  final Map<String, dynamic> destination;
  final bool chingchiEnabled;

  const JourneyResultsScreen({
    super.key,
    required this.origin,
    required this.destination,
    this.chingchiEnabled = true,
  });

  @override
  State<JourneyResultsScreen> createState() => _JourneyResultsScreenState();
}

class _JourneyResultsScreenState extends State<JourneyResultsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  Map<String, dynamic>? _fastest;
  Map<String, dynamic>? _shortest;
  Map<String, dynamic>? _cheapest;
  bool _isLoading = true;
  bool _isNetworkError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchRoutes();
  }

  Future<void> _fetchRoutes() async {
    final result = await RoutingService.getRoutes(
      (widget.origin['lat'] as num).toDouble(),
      (widget.origin['lng'] as num).toDouble(),
      (widget.destination['lat'] as num).toDouble(),
      (widget.destination['lng'] as num).toDouble(),
      chingchiEnabled: widget.chingchiEnabled,
    );

    if (!mounted) return;

    final data = result.data;
    if (data != null &&
        (data['fastest'] != null ||
            data['shortest'] != null ||
            data['cheapest'] != null)) {
      setState(() {
        _fastest  = data['fastest']  as Map<String, dynamic>?;
        _shortest = data['shortest'] as Map<String, dynamic>?;
        _cheapest = data['cheapest'] as Map<String, dynamic>?;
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

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAdvancedOptions() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AdvancedOptionsSheet(),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : _errorMessage != null
              ? _buildError()
              : Column(
                  children: [
                    _buildTabBar(),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildRouteTab(_fastest,  badge: 'FASTEST'),
                          _buildRouteTab(_shortest, badge: 'SHORTEST'),
                          _buildRouteTab(_cheapest, badge: 'CHEAPEST'),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  // ── AppBar ───────────────────────────────────────────────────────────────────

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.primaryColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Journey Results',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${widget.origin['name']} → ${widget.destination['name']}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.tune, color: Colors.white),
          onPressed: _showAdvancedOptions,
        ),
      ],
    );
  }

  // ── Tab bar ──────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Container(
      color: AppTheme.white,
      child: TabBar(
        controller: _tabController,
        labelColor: AppTheme.primaryColor,
        unselectedLabelColor: AppTheme.textLight,
        indicatorColor: AppTheme.accentColor,
        indicatorWeight: 3,
        tabs: const [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.flash_on, size: 16),
                SizedBox(width: 4),
                Text('Fastest',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.straighten, size: 16),
                SizedBox(width: 4),
                Text('Shortest',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.savings, size: 16),
                SizedBox(width: 4),
                Text('Cheapest',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Route tab ────────────────────────────────────────────────────────────────

  Widget _buildRouteTab(Map<String, dynamic>? route, {required String badge}) {
    if (route == null) {
      return const Center(child: Text('No route available for this option.'));
    }

    final rawSegments = route['segments'] as List<dynamic>;
    final uiSegments  = _toUiSegments(rawSegments);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        RouteCard(
          durationMins:    (route['duration_mins']     as num).round(),
          totalFarePkr:    (route['total_fare_pkr']    as num).round(),
          totalDistanceKm: (route['total_distance_km'] as num? ?? 0).toDouble(),
          badge:           badge,
          segments:        uiSegments,
          destName:        widget.destination['name'] as String,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TimelineScreen(
                  segments:        rawSegments,
                  originName:      widget.origin['name']      as String,
                  destinationName: widget.destination['name'] as String,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        _buildChingchiNote(rawSegments),
      ],
    );
  }

  List<Map<String, dynamic>> _toUiSegments(List<dynamic> raw) {
    return raw.map((seg) {
      final s    = seg as Map<String, dynamic>;
      final type = s['type']    as String;
      final line = s['line']    as String? ?? '';
      final dur  = (s['duration_mins'] as num?)?.toDouble() ?? 0.0;

      if (type == 'Walking' || type == 'Transfer') {
        return {'type': 'Walking', 'duration_mins': dur};
      }
      if (type == 'Chingchi') {
        return {'type': 'Chingchi', 'duration_mins': dur};
      }
      return {
        'type': 'Transit',
        'line': line,
        'color': _lineColor(line),
        'duration_mins': dur,
      };
    }).toList();
  }

  Color _lineColor(String line) {
    if (line.contains('Orange'))   return Colors.deepOrange;
    if (line.contains('Metro'))    return const Color(0xFF2E7D32);
    if (line.contains('Speedo'))   return const Color(0xFF1565C0);
    if (line.contains('Chingchi')) return Colors.amber[800]!;
    return AppTheme.primaryColor;
  }

  Widget _buildChingchiNote(List<dynamic> segments) {
    final hasChingchi =
        segments.any((s) => (s as Map<String, dynamic>)['type'] == 'Chingchi');
    if (!hasChingchi) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.electric_rickshaw, color: Colors.amber[800], size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'This route includes a Chingchi rickshaw for last-mile connectivity.',
              style: TextStyle(fontSize: 13, color: Colors.amber[900]),
            ),
          ),
        ],
      ),
    );
  }

  // ── Error state ──────────────────────────────────────────────────────────────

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
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _isNetworkError ? Colors.red[700] : AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppTheme.textLight),
            ),
            if (_isNetworkError) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: const Text(
                  'node functions/dev_server.js',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
              ),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                  _isNetworkError = false;
                });
                _fetchRoutes();
              },
            ),
          ],
        ),
      ),
    );
  }
}
