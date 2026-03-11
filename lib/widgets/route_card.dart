import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../theme/app_theme.dart';

class RouteCard extends StatelessWidget {
  final int durationMins;
  final int totalFarePk;
  final bool isFastest;
  final bool isCheapest;
  final List<Map<String, dynamic>> segments;
  final VoidCallback onTap;

  const RouteCard({
    super.key,
    required this.durationMins,
    required this.totalFarePk,
    required this.segments,
    required this.onTap,
    this.isFastest = false,
    this.isCheapest = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFastest
                ? AppTheme.accentColor.withOpacity(0.5)
                : isCheapest
                ? Colors.green.withOpacity(0.5)
                : AppTheme.borderLight,
            width: (isFastest || isCheapest) ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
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
      } else if (segment['type'] == 'Chingchi') {
        timelineWidgets.add(
          _buildTimelineIcon(Icons.electric_rickshaw, AppTheme.accentColor),
        );
      } else {
        IconData icon = Icons.directions_bus;
        if (segment['line']?.contains('Orange') ?? false) {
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
                  _getLineShortName(segment['line']),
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
        color: color.withOpacity(0.1),
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  String _getLineShortName(String line) {
    if (line.contains('Metro')) return 'MB';
    if (line.contains('Orange')) return 'OL';
    if (line.contains('Speedo')) return line.replaceAll('Speedo ', '');
    return line;
  }
}
