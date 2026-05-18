import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../theme/app_theme.dart';
import '../widgets/main_drawer.dart';
import '../widgets/app_demo_animation.dart';
import 'journey_results_screen.dart';
import 'search_location_screen.dart';
import 'favourites_screen.dart';
import 'map_explorer_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late PageController _pageController;
  int _currentIndex = 1;

  Map<String, dynamic>? _selectedOrigin;
  Map<String, dynamic>? _selectedDestination;

  // Transport mode toggles
  final Set<String> _enabledModes = {'metro', 'speedo', 'orange', 'chingchi'};

  // Departure time mode
  String _timeMode = 'now'; // 'now' | 'after' | 'by'
  TimeOfDay _selectedTime = TimeOfDay.now();

  final GlobalKey<ScaffoldState>      _scaffoldKey    = GlobalKey<ScaffoldState>();
  final GlobalKey<FavouritesScreenState> _favouritesKey = GlobalKey<FavouritesScreenState>();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex, keepPage: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(index,
        duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    // Refresh favourites list whenever the Favourites tab is opened so
    // newly-starred journeys appear immediately without a full page reload.
    if (index == 0) {
      Future.delayed(const Duration(milliseconds: 320), () {
        _favouritesKey.currentState?.reload();
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 10));
      setState(() {
        _selectedOrigin = {
          'name': 'My Location',
          'lat': pos.latitude,
          'lng': pos.longitude,
        };
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not get location: $e')),
        );
      }
    }
  }

  /// Called by MapExplorerScreen when the user taps "Plan journey to this stop".
  /// Pre-fills the destination, clears any stale origin, then switches to
  /// the Journey tab so the user can enter their starting point.
  void _handlePlanJourney(Map<String, dynamic> destination) {
    setState(() {
      _selectedDestination = destination;
      // Keep origin if already set, otherwise clear it so the user picks one
      // (don't clear: _selectedOrigin = null;)
    });
    _onTabTapped(1); // Journey tab is index 1
  }

  void _swapLocations() {
    setState(() {
      final tmp = _selectedOrigin;
      _selectedOrigin = _selectedDestination;
      _selectedDestination = tmp;
    });
  }

  void _toggleMode(String mode) {
    setState(() {
      if (_enabledModes.contains(mode)) {
        if (_enabledModes.length > 1) _enabledModes.remove(mode);
      } else {
        _enabledModes.add(mode);
      }
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.backgroundLight,
      drawer: MainDrawer(onProfileTap: () => _onTabTapped(3)),
      body: PageView(
        controller: _pageController,
        onPageChanged: (i) => setState(() => _currentIndex = i),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          FavouritesScreen(key: _favouritesKey),
          _buildPlanner(),
          MapExplorerScreen(onPlanJourney: _handlePlanJourney),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: AppTheme.textLight,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.star_border), label: 'Favourites'),
          BottomNavigationBarItem(
              icon: Icon(Icons.directions_bus_outlined), label: 'Journey'),
          BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined), label: 'Explore'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  // ── Journey Planner ──────────────────────────────────────────────────────────

  Widget _buildPlanner() {
    return Column(
      children: [
        // ── Dark header ───────────────────────────────────────────────────────
        Container(
          color: AppTheme.primaryColor,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            bottom: 12,
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.menu, color: Colors.white, size: 22),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Journey Planner',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        // ── Body ─────────────────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFromToFields(),
                const SizedBox(height: 14),
                _buildModeSelector(),
                const SizedBox(height: 14),
                _buildTimeModeSelector(),
                const SizedBox(height: 18),
                _buildPlanButton(),
                const SizedBox(height: 18),
                // ── Demo video ──────────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const AppDemoAnimation(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── From / To fields ─────────────────────────────────────────────────────────

  Widget _buildFromToFields() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _locationField(
            label: 'From:',
            hint: 'Starting location',
            value: _selectedOrigin?['name'] as String?,
            onTap: () async {
              final result = await Navigator.push<Map<String, dynamic>>(
                context,
                MaterialPageRoute(
                  builder: (_) => const LocationSearchScreen(label: 'Origin'),
                ),
              );
              if (result != null) setState(() => _selectedOrigin = result);
            },
            trailing: GestureDetector(
              onTap: _useCurrentLocation,
              child: const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.my_location,
                    color: AppTheme.accentColor, size: 20),
              ),
            ),
          ),
          // Divider + swap button
          Stack(
            alignment: Alignment.center,
            children: [
              const Divider(height: 1, color: AppTheme.borderLight),
              GestureDetector(
                onTap: _swapLocations,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.borderLight),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.swap_vert,
                      size: 18, color: AppTheme.primaryColor),
                ),
              ),
            ],
          ),
          _locationField(
            label: 'To:',
            hint: 'Destination',
            value: _selectedDestination?['name'] as String?,
            onTap: () async {
              final result = await Navigator.push<Map<String, dynamic>>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const LocationSearchScreen(label: 'Destination'),
                ),
              );
              if (result != null) setState(() => _selectedDestination = result);
            },
          ),
        ],
      ),
    );
  }

  Widget _locationField({
    required String label,
    required String hint,
    String? value,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 50, // ← fixed height so From == To
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasValue ? value : hint,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        hasValue ? FontWeight.bold : FontWeight.normal,
                    color: hasValue ? AppTheme.textDark : AppTheme.textLight,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      ),
    );
  }

  // ── Mode selector ────────────────────────────────────────────────────────────

  Widget _buildModeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transport Modes',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: AppTheme.textLight,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _modeIcon('metro', Icons.directions_bus, 'Metro Bus'),
            _modeIcon('speedo', Icons.directions_bus_filled, 'Speedo'),
            _modeIcon('orange', Icons.train, 'Orange Line'),
            _modeIcon('chingchi', Icons.electric_rickshaw, 'Chingchi'),
          ],
        ),
      ],
    );
  }

  Widget _modeIcon(String key, IconData icon, String label) {
    final selected = _enabledModes.contains(key);
    return GestureDetector(
      onTap: () => _toggleMode(key),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? AppTheme.primaryColor
                  : Colors.white,
              border: Border.all(
                color: selected
                    ? AppTheme.primaryColor
                    : AppTheme.borderLight,
                width: 2,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected ? Colors.white : AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: selected ? AppTheme.primaryColor : AppTheme.textLight,
            ),
          ),
        ],
      ),
    );
  }

  // ── Time mode selector ───────────────────────────────────────────────────────

  Widget _buildTimeModeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _timeRadio('now', 'Leave Now'),
            const SizedBox(width: 8),
            _timeRadio('after', 'Leave After'),
          ],
        ),
        if (_timeMode != 'now') ...[
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _pickTime,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.access_time,
                      color: AppTheme.accentColor, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _selectedTime.format(context),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_drop_down,
                      color: AppTheme.accentColor, size: 18),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _timeRadio(String value, String label) {
    final selected = _timeMode == value;
    return GestureDetector(
      onTap: () => setState(() => _timeMode = value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppTheme.accentColor, width: 2),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.accentColor,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: selected ? AppTheme.primaryColor : AppTheme.textLight,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // ── Plan Journey button ──────────────────────────────────────────────────────

  Widget _buildPlanButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E7A4E), // TFI green
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 2,
        ),
        onPressed: () {
          if (_selectedOrigin == null || _selectedDestination == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'Please select both origin and destination first.'),
              ),
            );
            return;
          }
          final now = DateTime.now();
          final depTime = _timeMode == 'now'
              ? now
              : DateTime(now.year, now.month, now.day,
                  _selectedTime.hour, _selectedTime.minute);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => JourneyResultsScreen(
                origin: _selectedOrigin!,
                destination: _selectedDestination!,
                chingchiEnabled: _enabledModes.contains('chingchi'),
                enabledModes: Set<String>.from(_enabledModes),
                departureTime: depTime,
                timeMode: _timeMode,
              ),
            ),
          );
        },
        child: const Text(
          'Plan Journey',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
