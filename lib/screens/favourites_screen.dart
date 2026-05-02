import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  List<Map<String, dynamic>> _favouriteJourneys = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final favs = await StorageService.getFavorites();
    setState(() {
      _favouriteJourneys = favs;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Dark header
          Container(
            color: AppTheme.primaryColor,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              bottom: 14,
            ),
            child: Row(
              children: [
                GestureDetector(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.menu,
                        color: Colors.white, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Favourites',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          // Body
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primaryColor))
                : ListView(
                    children: [
                      _section(
                        title: 'Favourite Stops',
                        icon: Icons.location_on_outlined,
                        emptyIcon: Icons.location_on_outlined,
                        emptyLabel: 'Saved stops will appear here',
                        items: const [], // not implemented yet
                        itemBuilder: (_) => const SizedBox.shrink(),
                      ),
                      _divider(),
                      _section(
                        title: 'Favourite Timetables',
                        icon: Icons.schedule_outlined,
                        emptyIcon: Icons.access_time_outlined,
                        emptyLabel: 'Saved timetables will appear here',
                        items: const [],
                        itemBuilder: (_) => const SizedBox.shrink(),
                      ),
                      _divider(),
                      _section(
                        title: 'Favourite Journeys',
                        icon: Icons.directions_outlined,
                        emptyIcon: Icons.route_outlined,
                        emptyLabel: 'Saved journeys will appear here',
                        items: _favouriteJourneys,
                        itemBuilder: _buildJourneyTile,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _section<T>({
    required String title,
    required IconData icon,
    required IconData emptyIcon,
    required String emptyLabel,
    required List<T> items,
    required Widget Function(T) itemBuilder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
        ),
        if (items.isEmpty)
          _emptyState(emptyIcon, emptyLabel)
        else
          ...items.map(itemBuilder),
      ],
    );
  }

  Widget _emptyState(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 52, color: Colors.grey[350]),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                  fontSize: 14, color: Colors.grey[400]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJourneyTile(Map<String, dynamic> fav) {
    final plan = fav['plan'] as Map<String, dynamic>?;
    final dest = fav['destination'] as String? ?? '';
    final mode = plan?['mode'] as String? ?? 'Transit';
    final fare = plan?['totalFare'];

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.route, color: AppTheme.primaryColor, size: 20),
      ),
      title: Text(
        'To $dest',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
      subtitle: Text(
        '$mode • Rs. $fare',
        style: const TextStyle(color: AppTheme.textLight, fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppTheme.textLight),
      onTap: () {},
    );
  }

  Widget _divider() => const Divider(height: 1, color: Color(0xFFE5E5E5));
}
