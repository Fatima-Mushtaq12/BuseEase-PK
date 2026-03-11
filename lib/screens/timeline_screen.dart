import 'package:flutter/material.dart';
import 'package:timeline_tile/timeline_tile.dart';
import '../theme/app_theme.dart';
import '../widgets/chingchi_suggestion.dart';

class TimelineScreen extends StatelessWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock Data for the Timeline
    final List<Map<String, dynamic>> routeSteps = [
      {
        'station': 'Liberty Chowk',
        'line': 'Speedo FRT11',
        'color': Colors.blue,
        'time': 'Due',
        'isFirst': true,
      },
      {
        'station': 'Mini Market',
        'line': 'Speedo FRT11',
        'color': Colors.blue,
        'time': 'in 2 mins',
      },
      {
        'station': 'Hafeez Center',
        'line': 'Speedo FRT11',
        'color': Colors.blue,
        'time': 'in 4 mins',
      },
      {
        'type': 'Walk',
        'duration': 12, // Long walk triggers chingchi suggestion!
      },
      {
        'station': 'Main Market',
        'line': 'Speedo FRT15',
        'color': Colors.blue,
        'time': 'in 15 mins',
      },
      {
        'station': 'Kalma Chowk',
        'line': 'Metro',
        'color': Colors.green,
        'time': 'in 20 mins',
        'isTransfer': true,
      },
      {
        'station': 'Qaddafi Stadium',
        'line': 'Metro',
        'color': Colors.green,
        'time': 'in 23 mins',
      },
      {
        'station': 'Canal',
        'line': 'Metro',
        'color': Colors.green,
        'time': 'in 26 mins',
        'isLast': true,
      },
    ];

    return Scaffold(
      backgroundColor: AppTheme.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Journey Timeline',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        itemCount: routeSteps.length,
        itemBuilder: (context, index) {
          final step = routeSteps[index];

          if (step['type'] == 'Walk') {
            return Column(
              children: [
                _buildWalkIndicator(step['duration']),
                if (step['duration'] > 10)
                  ChingchiSuggestion(
                    walkingDurationMins: step['duration'],
                    onBookTap: () {
                      // Implement booking logic
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Finding nearby Chingchi...'),
                        ),
                      );
                    },
                  ),
              ],
            );
          }

          return _buildStationTile(
            stationName: step['station'],
            lineName: step['line'],
            time: step['time'],
            color: step['color'],
            isFirst: step['isFirst'] ?? false,
            isLast: step['isLast'] ?? false,
            isTransfer: step['isTransfer'] ?? false,
          );
        },
      ),
    );
  }

  Widget _buildStationTile({
    required String stationName,
    required String lineName,
    required String time,
    required Color color,
    required bool isFirst,
    required bool isLast,
    required bool isTransfer,
  }) {
    return TimelineTile(
      alignment: TimelineAlign.manual,
      lineXY: 0.2,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: isTransfer ? 20 : 16,
        height: isTransfer ? 20 : 16,
        indicator: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.white, width: 3),
            boxShadow: [
              if (isTransfer)
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 4,
                  spreadRadius: 2,
                ),
            ],
          ),
        ),
      ),
      beforeLineStyle: LineStyle(color: color, thickness: 4),
      afterLineStyle: LineStyle(color: color, thickness: 4),
      startChild: _buildTimeIndicator(time, isFirst),
      endChild: _buildStationInfo(stationName, lineName, isFirst, isTransfer),
    );
  }

  Widget _buildTimeIndicator(String time, bool isFirst) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 16),
      child: Text(
        time,
        style: TextStyle(
          fontSize: 13,
          fontWeight: (isFirst || time == 'Due')
              ? FontWeight.bold
              : FontWeight.w500,
          color: (isFirst || time == 'Due')
              ? AppTheme.accentColor
              : AppTheme.textDark,
        ),
      ),
    );
  }

  Widget _buildStationInfo(
    String name,
    String line,
    bool isFirst,
    bool isTransfer,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 80),
      padding: const EdgeInsets.only(left: 16, top: 12, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isFirst ? FontWeight.bold : FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (isTransfer) ...[
                const Icon(
                  Icons.transfer_within_a_station,
                  size: 14,
                  color: AppTheme.textLight,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                line,
                style: const TextStyle(fontSize: 13, color: AppTheme.textLight),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWalkIndicator(int walkMins) {
    return TimelineTile(
      alignment: TimelineAlign.manual,
      lineXY: 0.2,
      indicatorStyle: IndicatorStyle(
        width: 16,
        height: 16,
        indicator: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey[400]!, width: 2),
          ),
          child: Icon(Icons.directions_walk, size: 10, color: Colors.grey[600]),
        ),
      ),
      beforeLineStyle: LineStyle(color: Colors.grey[300]!, thickness: 4),
      afterLineStyle: LineStyle(color: Colors.grey[300]!, thickness: 4),
      startChild: Container(), // Empty left side
      endChild: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.only(left: 16),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(Icons.directions_walk, color: Colors.grey[600], size: 18),
            const SizedBox(width: 8),
            Text(
              'Walk ($walkMins mins)',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
