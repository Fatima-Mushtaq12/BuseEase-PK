import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../theme/app_theme.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';

class LocationSearchScreen extends StatefulWidget {
  final String label;

  const LocationSearchScreen({super.key, required this.label});

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _predictions = [];
  List<Map<String, dynamic>> _recentSearches = [];
  bool _isSearching = false;   // top progress bar while fetching suggestions
  bool _isSelecting = false;   // full overlay while fetching place details
  bool _isRecent = true;

  Timer? _debounce;
  int _searchSeq = 0; // increments on each search; stale responses are ignored

  @override
  void initState() {
    super.initState();
    _loadRecentSearches();
  }

  Future<void> _loadRecentSearches() async {
    final recent = await StorageService.getRecentSearches();
    if (mounted) setState(() => _recentSearches = recent);
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() { _predictions = []; _isRecent = true; _isSearching = false; });
      _loadRecentSearches();
      return;
    }
    setState(() { _isSearching = true; _isRecent = false; });
    _debounce = Timer(const Duration(milliseconds: 350), () => _fetchSuggestions(query));
  }

  Future<void> _fetchSuggestions(String query) async {
    final seq = ++_searchSeq;
    final results = await LocationService.getSuggestions(query);
    if (!mounted || seq != _searchSeq) return; // stale response — discard
    setState(() {
      _predictions = results;
      _isSearching = false;
    });
  }

  Future<void> _onPlaceSelected(String placeId, String description) async {
    _debounce?.cancel();
    setState(() => _isSelecting = true);

    final details = await LocationService.getPlaceDetails(placeId);

    if (!mounted) return;
    if (details != null) {
      await StorageService.saveRecentSearch(details);
      if (mounted) Navigator.pop(context, details);
    } else {
      setState(() => _isSelecting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load location details.')),
      );
    }
  }

  void _onRecentSelected(Map<String, dynamic> location) async {
    // Already has lat/lng, just return
    Navigator.pop(context, location);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: AppTheme.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppTheme.textDark),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Select ${widget.label}',
              style: const TextStyle(color: AppTheme.textDark, fontSize: 18),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearchChanged,
                  onSubmitted: (value) {
                    if (_predictions.isNotEmpty) {
                      _onPlaceSelected(
                        _predictions.first['placeId'],
                        _predictions.first['description'],
                      );
                    } else if (value.trim().isNotEmpty) {
                      _onSearchChanged(value.trim());
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'Search for area, street, or landmark...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppTheme.primaryColor,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              if (_isSearching)
                const LinearProgressIndicator(color: AppTheme.primaryColor),

              _buildUseMyLocationTile(),

              Expanded(
                child: _isRecent && _recentSearches.isNotEmpty
                    ? _buildRecentList()
                    : _buildPredictionList(),
              ),
            ],
          ),
        ),

        // Full-screen overlay while fetching place details
        if (_isSelecting)
          Container(
            color: Colors.black38,
            child: const Center(
              child: Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(14))),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppTheme.primaryColor),
                      SizedBox(height: 14),
                      Text('Loading location…',
                          style: TextStyle(
                              fontSize: 14, color: AppTheme.textDark)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUseMyLocationTile() {
    return InkWell(
      onTap: () async {
        try {
          LocationPermission perm = await Geolocator.checkPermission();
          if (perm == LocationPermission.denied) {
            perm = await Geolocator.requestPermission();
          }
          if (!mounted) return;
          if (perm == LocationPermission.denied ||
              perm == LocationPermission.deniedForever) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permission denied.')),
            );
            return;
          }
          setState(() => _isSelecting = true);
          final pos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
          ).timeout(const Duration(seconds: 10));
          if (!mounted) return;
          final result = {
            'name': 'My Location',
            'lat': pos.latitude,
            'lng': pos.longitude,
          };
          Navigator.pop(context, result);
        } catch (e) {
          if (mounted) {
            setState(() => _isSelecting = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not get location: $e')),
            );
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.my_location,
                  color: AppTheme.accentColor, size: 18),
            ),
            const SizedBox(width: 14),
            const Text(
              'Use my current location',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Text(
            'RECENT SEARCHES',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
              letterSpacing: 1,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _recentSearches.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final recent = _recentSearches[index];
              return ListTile(
                leading: const Icon(Icons.history, color: AppTheme.textLight),
                title: Text(recent['name'] ?? ''),
                onTap: () => _onRecentSelected(recent),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPredictionList() {
    return ListView.separated(
      itemCount: _predictions.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final prediction = _predictions[index];
        return ListTile(
          leading: const Icon(
            Icons.location_on,
            color: AppTheme.textLight,
          ),
          title: Text(
            prediction['main_text'] ?? '',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            prediction['secondary_text'] ?? prediction['description'],
            style: const TextStyle(fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => _onPlaceSelected(
            prediction['placeId'],
            prediction['description'],
          ),
        );
      },
    );
  }
}
