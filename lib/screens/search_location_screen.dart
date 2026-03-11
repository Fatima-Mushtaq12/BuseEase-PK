import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/location_service.dart';

class LocationSearchScreen extends StatefulWidget {
  final String label;

  const LocationSearchScreen({super.key, required this.label});

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _predictions = [];
  bool _isLoading = false;

  void _onSearchChanged(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _predictions = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final results = await LocationService.getSuggestions(query);

    // Only update if the user hasn't cleared the field while fetching
    if (_searchController.text.trim().isNotEmpty) {
      setState(() {
        _predictions = results;
        _isLoading = false;
      });
    } else {
      setState(() {
        _predictions = [];
        _isLoading = false;
      });
    }
  }

  void _onPlaceSelected(String placeId, String description) async {
    // Show loading
    setState(() {
      _isLoading = true;
    });

    // Fetch actual coordinates
    final details = await LocationService.getPlaceDetails(placeId);

    if (details != null && mounted) {
      // Return the full details map (name, lat, lng) back to the caller
      Navigator.pop(context, details);
    } else {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load location details.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              onChanged: _onSearchChanged,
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
          if (_isLoading)
            const LinearProgressIndicator(color: AppTheme.primaryColor),

          Expanded(
            child: ListView.separated(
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
            ),
          ),
        ],
      ),
    );
  }
}
