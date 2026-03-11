import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/route_card.dart';
import '../widgets/advanced_options_sheet.dart';
import 'timeline_screen.dart';

import '../services/routing_service.dart';

class JourneyResultsScreen extends StatefulWidget {
  final Map<String, dynamic> origin;
  final Map<String, dynamic> destination;

  const JourneyResultsScreen({
    super.key,
    required this.origin,
    required this.destination,
  });

  @override
  State<JourneyResultsScreen> createState() => _JourneyResultsScreenState();
}

class _JourneyResultsScreenState extends State<JourneyResultsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _routes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchRoutes();
  }

  Future<void> _fetchRoutes() async {
    final originLat = widget.origin['lat'];
    final originLng = widget.origin['lng'];
    final destLat = widget.destination['lat'];
    final destLng = widget.destination['lng'];

    final result = await RoutingService.getRoutes(
      originLat,
      originLng,
      destLat,
      destLng,
    );

    if (mounted) {
      if (result != null && result['routes'] != null) {
        setState(() {
          _routes = result['routes'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not find a route between these locations.'),
          ),
        );
      }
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
      builder: (context) => const AdvancedOptionsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : Column(
              children: [
                _buildTabBar(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [_buildFastestRoutes(), _buildCheapestRoutes()],
                  ),
                ),
              ],
            ),
    );
  }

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
          const SizedBox(height: 4),
          Text(
            '${widget.origin['name']} → ${widget.destination['name']}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 13,
            ),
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
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flash_on, size: 18),
                SizedBox(width: 8),
                Text('Fastest', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.savings, size: 18),
                SizedBox(width: 8),
                Text('Cheapest', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFastestRoutes() {
    if (_routes.isEmpty) {
      return const Center(child: Text('No route options found.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _routes.length,
      itemBuilder: (context, index) {
        final route = _routes[index];
        final isFastest = index == 0;

        List<Map<String, dynamic>> uiSegments = [];
        for (var segment in route['segments']) {
          if (segment['type'] == 'Walking' || segment['type'] == 'Chingchi') {
            uiSegments.add({
              'type': segment['type'],
              'duration_mins': segment['duration'].toDouble(),
            });
          } else {
            // Determine color based on line type
            Color dotColor = Colors.blue;
            if (segment['line'] == 'Metro') dotColor = Colors.green;
            if (segment['line'] == 'Orange Line') dotColor = Colors.orange;

            uiSegments.add({
              'type': 'Transit',
              'line': segment['line'],
              'color': dotColor,
            });
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: RouteCard(
            durationMins: route['totalDurationMins'].round(),
            totalFarePk: route['totalFare'],
            isFastest: isFastest,
            segments: uiSegments,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TimelineScreen()),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCheapestRoutes() {
    if (_routes.isEmpty) {
      return const Center(child: Text('No route options found.'));
    }

    // Sort by fare for cheapest tab
    final sortedRoutes = List.from(
      _routes,
    )..sort((a, b) => (a['totalFare'] as int).compareTo(b['totalFare'] as int));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedRoutes.length,
      itemBuilder: (context, index) {
        final route = sortedRoutes[index];
        final isCheapest = index == 0;

        List<Map<String, dynamic>> uiSegments = [];
        for (var segment in route['segments']) {
          if (segment['type'] == 'Walking' || segment['type'] == 'Chingchi') {
            uiSegments.add({
              'type': segment['type'],
              'duration_mins': segment['duration'].toDouble(),
            });
          } else {
            // Determine color based on line type
            Color dotColor = Colors.blue;
            if (segment['line'] == 'Metro') dotColor = Colors.green;
            if (segment['line'] == 'Orange Line') dotColor = Colors.orange;

            uiSegments.add({
              'type': 'Transit',
              'line': segment['line'],
              'color': dotColor,
            });
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: RouteCard(
            durationMins: route['totalDurationMins'].round(),
            totalFarePk: route['totalFare'],
            isCheapest: isCheapest,
            segments: uiSegments,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TimelineScreen()),
              );
            },
          ),
        );
      },
    );
  }
}
