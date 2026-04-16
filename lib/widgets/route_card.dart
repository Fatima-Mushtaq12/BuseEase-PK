import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class RouteCard extends StatelessWidget {
  final int durationMins;
  final int totalFarePk;
  final bool isFastest;
  final bool isCheapest;
  final List<Map<String, dynamic>> segments;
  final String destName;
  final VoidCallback onTap;

  const RouteCard({
    super.key,
    required this.durationMins,
    required this.totalFarePk,
    required this.segments,
    required this.destName,
    required this.onTap,
    this.isFastest = false,
    this.isCheapest = false,
  });

  @override
  Widget build(BuildContext context) {
    final String mode = segments.firstWhere((s) => s['type'] == 'Transit', orElse: () => segments[0])['mode'] ?? 'Walk';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFastest
                ? AppTheme.accentColor.withValues(alpha: 0.5)
                : isCheapest
                ? Colors.green.withValues(alpha: 0.5)
                : AppTheme.borderLight,
            width: (isFastest || isCheapest) ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$durationMins',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'min',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.textLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Rs. $totalFarePk',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        if (isFastest || isCheapest)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isFastest
                                  ? AppTheme.accentColor.withOpacity(0.1)
                                  : Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isFastest ? 'FASTEST' : 'CHEAPEST',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isFastest
                                    ? AppTheme.accentColor
                                    : Colors.green[700],
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    StatefulBuilder(
                      builder: (context, setCardState) {
                        // Generate a unique ID for this specific route option
                        final String uniqueId = 'route_${mode}_${totalFarePk}_${durationMins}_${destName.hashCode}';
                        
                        return FutureBuilder<bool>(
                          future: StorageService.isFavorite(uniqueId),
                          builder: (context, snapshot) {
                            bool isFav = snapshot.data ?? false;
                            return IconButton(
                              icon: Icon(
                                isFav ? Icons.favorite : Icons.favorite_border,
                                color: isFav ? Colors.red : AppTheme.textLight,
                              ),
                              onPressed: () async {
                                final bool added = await StorageService.toggleFavorite(
                                  {
                                    'destination': destName,
                                    'plan': {
                                      'totalFare': totalFarePk,
                                      'duration': durationMins,
                                      'mode': mode,
                                      'segments': segments,
                                    }
                                  },
                                  uniqueId
                                );
                                setCardState(() {});
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(added ? 'Route added to favorites' : 'Route removed from favorites'),
                                      duration: const Duration(seconds: 1),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                            );
                          }
                        );
                      }
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            _buildTimeline(),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline() {
    List<Widget> timelineWidgets = [];

    for (int i = 0; i < segments.length; i++) {
      final segment = segments[i];

      if (segment['type'] == 'Walking') {
        timelineWidgets.add(
          _buildTimelineIcon(Icons.directions_walk, Colors.grey[600]!),
        );
        if (segment['duration_mins'] != null && segment['duration_mins'] > 5) {
          // If walk is long, optionally hint it
          timelineWidgets.add(
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                '${segment['duration_mins']}m',
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
            ),
          );
        }
      } else if (segment['type'] == 'Chinchi' || segment['type'] == 'Chingchi') {
        timelineWidgets.add(
          _buildTimelineIcon(Icons.electric_rickshaw, AppTheme.accentColor),
        );
      } else {
        IconData icon = Icons.directions_bus;
        final String? line = segment['line'];
        if (line != null && line.contains('Orange')) {
          icon = Icons.train;
        }
        timelineWidgets.add(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: segment['color'] ?? AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 14),
                const SizedBox(width: 4),
                Text(
                  _getLineShortName(line),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (i < segments.length - 1) {
        timelineWidgets.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.chevron_right,
              size: 16,
              color: AppTheme.borderLight,
            ),
          ),
        );
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: timelineWidgets,
      ),
    );
  }

  Widget _buildTimelineIcon(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.1),
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  String _getLineShortName(String? line) {
    if (line == null) return 'TR';
    if (line.contains('Metro')) return 'MB';
    if (line.contains('Orange')) return 'OL';
    if (line.contains('Speedo')) return line.replaceAll('Speedo ', '');
    return line;
  }
}
