import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import 'journey_results_screen.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => FavouritesScreenState();
}

// Public state so HomeScreen can call reload() when this tab is selected.
class FavouritesScreenState extends State<FavouritesScreen>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> _favouriteJourneys = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Reload whenever the app comes back to foreground (user may have starred/unstarred)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  /// Called by HomeScreen whenever the user switches to the Favourites tab,
  /// so newly starred journeys appear immediately.
  void reload() => _load();

  Future<void> _load() async {
    final favs = await StorageService.getFavorites();
    if (mounted) {
      setState(() {
        _favouriteJourneys = favs;
        _isLoading = false;
      });
    }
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
            child: const Row(
              children: [
                SizedBox(width: 4),
                Icon(Icons.star, color: Colors.amber, size: 22),
                SizedBox(width: 10),
                Text(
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
                : _favouriteJourneys.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: AppTheme.primaryColor,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          itemCount: _favouriteJourneys.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 16, endIndent: 16),
                          itemBuilder: (_, i) =>
                              _buildJourneyTile(_favouriteJourneys[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star_border_outlined, size: 72, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No favourite journeys yet',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.grey[500]),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap ★ on any journey result to save it here.',
            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildJourneyTile(Map<String, dynamic> fav) {
    final originName = fav['originName']  as String? ?? '';
    final destName   = fav['destName']    as String? ?? '';
    final dur        = fav['durationMins'] as int?    ?? 0;
    final fare       = fav['fareRs']       as int?    ?? 0;

    return Dismissible(
      key: Key(fav['id'] as String),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red[400],
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      onDismissed: (_) async {
        // Re-use toggleFavoriteJourney to remove
        await StorageService.toggleFavoriteJourney(
          origin:      {'name': originName, 'lat': fav['originLat'] ?? 0, 'lng': fav['originLng'] ?? 0},
          destination: {'name': destName,   'lat': fav['destLat']   ?? 0, 'lng': fav['destLng']   ?? 0},
          durationMins: dur,
          fareRs:       fare,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Removed from Favourites'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () async {
                  await StorageService.toggleFavoriteJourney(
                    origin:      {'name': originName, 'lat': fav['originLat'] ?? 0, 'lng': fav['originLng'] ?? 0},
                    destination: {'name': destName,   'lat': fav['destLat']   ?? 0, 'lng': fav['destLng']   ?? 0},
                    durationMins: dur,
                    fareRs:       fare,
                  );
                  _load();
                },
              ),
            ),
          );
          _load();
        }
      },
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.route, color: AppTheme.primaryColor, size: 22),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                originName,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.arrow_forward, size: 14,
                  color: AppTheme.textLight),
            ),
            Expanded(
              child: Text(
                destName,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '$dur min  ·  Rs. $fare',
            style: const TextStyle(color: AppTheme.textLight, fontSize: 12),
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppTheme.textLight),
        onTap: () {
          // Re-plan this journey
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => JourneyResultsScreen(
                origin: {
                  'name': originName,
                  'lat':  (fav['originLat'] as num?)?.toDouble() ?? 0.0,
                  'lng':  (fav['originLng'] as num?)?.toDouble() ?? 0.0,
                },
                destination: {
                  'name': destName,
                  'lat':  (fav['destLat'] as num?)?.toDouble() ?? 0.0,
                  'lng':  (fav['destLng'] as num?)?.toDouble() ?? 0.0,
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
