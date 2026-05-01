import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class RouteCard extends StatelessWidget {
  final int durationMins;
  final int totalFarePkr;
  final double totalDistanceKm;
  final String badge; // 'FASTEST' | 'SHORTEST' | 'CHEAPEST'
  final List<Map<String, dynamic>> segments;
  final String destName;
  final VoidCallback onTap;

  const RouteCard({
    super.key,
    required this.durationMins,
    required this.totalFarePkr,
    required this.segments,
    required this.onTap,
    this.badge = '',
    this.totalDistanceKm = 0,
    this.destName = '',
  });

  @override
  Widget build(BuildContext context) {
    final Color badgeColor = _badgeColor();
    // Avoid firstWhere — DDC runtime rejects the orElse callback type at runtime.
    String mode = 'Walk';
    for (final seg in segments) {
      if (seg['type'] == 'Transit') {
        mode = seg['line'] as String? ?? 'Walk';
        break;
      }
    }
    final String uniqueId =
        'route_${mode}_${totalFarePkr}_${durationMins}_${destName.hashCode}';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: badge.isNotEmpty ? badgeColor.withValues(alpha: 0.4) : AppTheme.borderLight,
            width: badge.isNotEmpty ? 2 : 1,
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
            // Header row: duration + fare + badge + favorite
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Duration + distance
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$durationMins',
                      style: const TextStyle(
                        fontSize: 32,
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
                    if (totalDistanceKm > 0) ...[
                      const SizedBox(width: 10),
                      Text(
                        '${totalDistanceKm.toStringAsFixed(1)} km',
                        style: const TextStyle(fontSize: 13, color: AppTheme.textLight),
                      ),
                    ],
                  ],
                ),
                // Fare + badge + favorite button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Rs. $totalFarePkr',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        if (badge.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: badgeColor,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    // Favorites heart button
                    StatefulBuilder(
                      builder: (context, setCardState) {
                        return FutureBuilder<bool>(
                          future: StorageService.isFavorite(uniqueId),
                          builder: (context, snapshot) {
                            final isFav = snapshot.data ?? false;
                            return IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                isFav ? Icons.favorite : Icons.favorite_border,
                                color: isFav ? Colors.red : AppTheme.textLight,
                                size: 22,
                              ),
                              onPressed: () async {
                                await StorageService.toggleFavorite(
                                  {
                                    'destination': destName,
                                    'plan': {
                                      'mode': mode,
                                      'totalFare': totalFarePkr,
                                    },
                                  },
                                  uniqueId,
                                );
                                setCardState(() {});
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            _buildTransitStrip(),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'View step-by-step',
                  style: TextStyle(fontSize: 12, color: AppTheme.accentColor),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 16, color: AppTheme.accentColor),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _badgeColor() {
    switch (badge) {
      case 'FASTEST':
        return AppTheme.accentColor;
      case 'CHEAPEST':
        return Colors.green[700]!;
      case 'SHORTEST':
        return Colors.indigo;
      default:
        return AppTheme.primaryColor;
    }
  }

  Widget _buildTransitStrip() {
    final List<Widget> items = [];

    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final type = seg['type'] as String;

      if (type == 'Walking' || type == 'Transfer') {
        items.add(_pillWalk(seg['duration_mins'] as double));
      } else if (type == 'Chingchi') {
        items.add(_pillChingchi(seg['duration_mins'] as double));
      } else {
        items.add(_pillTransit(
          line: seg['line'] as String,
          color: seg['color'] as Color? ?? AppTheme.primaryColor,
        ));
      }

      if (i < segments.length - 1) {
        items.add(const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Icon(Icons.chevron_right, size: 14, color: AppTheme.borderLight),
        ));
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: items),
    );
  }

  Widget _pillTransit({required String line, required Color color}) {
    final icon = line.contains('Orange') ? Icons.train : Icons.directions_bus;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 4),
          Text(
            _shortName(line),
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _pillWalk(double durationMins) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[200]),
          child: Icon(Icons.directions_walk, color: Colors.grey[600], size: 14),
        ),
        if (durationMins >= 5)
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Text(
              '${durationMins.round()}m',
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ),
      ],
    );
  }

  Widget _pillChingchi(double durationMins) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.amber[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber[400]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.electric_rickshaw, color: Colors.amber[800], size: 13),
          const SizedBox(width: 4),
          Text(
            '${durationMins.round()}m',
            style: TextStyle(
                color: Colors.amber[900], fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _shortName(String line) {
    if (line.contains('Metro')) return 'Metro';
    if (line.contains('Orange')) return 'OL';
    if (line.startsWith('Speedo ')) return line.substring(7);
    return line;
  }
}
