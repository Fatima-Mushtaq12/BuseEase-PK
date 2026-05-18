import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import 'journey_results_screen.dart';

class TravelHistoryScreen extends StatefulWidget {
  const TravelHistoryScreen({super.key});

  @override
  State<TravelHistoryScreen> createState() => _TravelHistoryScreenState();
}

class _TravelHistoryScreenState extends State<TravelHistoryScreen> {
  List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final h = await StorageService.getJourneyHistory();
    if (mounted) setState(() { _history = h; _isLoading = false; });
  }

  String _formatDate(String? isoStr) {
    if (isoStr == null) return '';
    try {
      final dt   = DateTime.parse(isoStr).toLocal();
      final now  = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inDays == 0) {
        return 'Today ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
      } else if (diff.inDays == 1) {
        return 'Yesterday ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
      } else {
        return '${dt.day}/${dt.month}/${dt.year}  '
            '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
      }
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Travel History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _history.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppTheme.primaryColor,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: _history.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (_, i) => _buildTile(_history[i]),
                  ),
                ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 72, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No travel history yet',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.grey[500]),
          ),
          const SizedBox(height: 8),
          Text(
            'Your journeys will appear here\nafter you view a route.',
            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTile(Map<String, dynamic> entry) {
    final origin   = entry['originName']   as String? ?? '';
    final dest     = entry['destName']     as String? ?? '';
    final dur      = entry['durationMins'] as int?    ?? 0;
    final fare     = entry['fareRs']       as int?    ?? 0;
    final dateStr  = _formatDate(entry['travelledAt'] as String?);
    final oLat     = (entry['originLat'] as num?)?.toDouble() ?? 0.0;
    final oLng     = (entry['originLng'] as num?)?.toDouble() ?? 0.0;
    final dLat     = (entry['destLat']   as num?)?.toDouble() ?? 0.0;
    final dLng     = (entry['destLng']   as num?)?.toDouble() ?? 0.0;

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onTap: (oLat != 0 && dLat != 0)
          ? () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => JourneyResultsScreen(
                    origin:      {'name': origin, 'lat': oLat, 'lng': oLng},
                    destination: {'name': dest,   'lat': dLat, 'lng': dLng},
                  ),
                ),
              )
          : null,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.directions_bus_outlined,
            color: AppTheme.primaryColor, size: 22),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              origin,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Icon(Icons.arrow_forward,
                size: 14, color: AppTheme.textLight),
          ),
          Expanded(
            child: Text(
              dest,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Text(
              '$dur min  ·  Rs. $fare',
              style: const TextStyle(
                  color: AppTheme.textLight, fontSize: 12),
            ),
            if (dateStr.isNotEmpty) ...[
              const SizedBox(width: 8),
              const Text('·',
                  style: TextStyle(
                      color: AppTheme.textLight, fontSize: 12)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dateStr,
                  style: const TextStyle(
                      color: AppTheme.textLight, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
