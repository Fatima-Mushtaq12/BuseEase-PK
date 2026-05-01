import 'package:flutter/material.dart';
import 'package:timeline_tile/timeline_tile.dart';
import '../theme/app_theme.dart';
import '../widgets/chingchi_suggestion.dart';

class TimelineScreen extends StatelessWidget {
  final List<dynamic> segments;
  final String originName;
  final String destinationName;

  const TimelineScreen({
    super.key,
    required this.segments,
    required this.originName,
    required this.destinationName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Journey Details',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '$originName → $destinationName',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 11,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Builder(
        builder: (innerCtx) {
          final tiles = _buildTiles(innerCtx);
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            itemCount: tiles.length,
            itemBuilder: (_, i) => tiles[i],
          );
        },
      ),
    );
  }

  // ── Tile builder ──────────────────────────────────────────────────────────

  List<Widget> _buildTiles(BuildContext context) {
    final tiles = <Widget>[];

    for (int i = 0; i < segments.length; i++) {
      final seg  = segments[i] as Map<String, dynamic>;
      final type = seg['type'] as String;
      final isFirst = i == 0;
      final isLast  = i == segments.length - 1;
      final dur  = (seg['duration_mins'] as num?)?.toDouble() ?? 0.0;
      final dist = (seg['distance_km']   as num?)?.toDouble() ?? 0.0;
      final from = _nodeName(seg['from']);
      final to   = _nodeName(seg['to']);
      final line = seg['line'] as String? ?? '';

      switch (type) {
        case 'Walking':
        case 'Transfer':
          tiles.add(_walkTile(
            dur: dur, dist: dist, from: from, to: to,
            isFirst: isFirst, isLast: isLast,
          ));
          if (dur > 10) {
            tiles.add(ChingchiSuggestion(
              walkingDurationMins: dur.round(),
              onBookTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Finding nearby Chingchi…')),
              ),
            ));
          }

        case 'Chingchi':
          tiles.add(_chingchiTile(
            dur: dur, dist: dist, from: from, to: to,
            isFirst: isFirst, isLast: isLast,
          ));

        default: // Transit
          tiles.add(_transitTile(
            line: line, from: from, to: to, dur: dur, dist: dist,
            isFirst: isFirst, isLast: isLast,
          ));
      }
    }

    return tiles;
  }

  // ── Transit tile ──────────────────────────────────────────────────────────

  Widget _transitTile({
    required String line,
    required String from,
    required String to,
    required double dur,
    required double dist,
    required bool isFirst,
    required bool isLast,
  }) {
    final color = _lineColor(line);
    final icon  = _lineIcon(line);
    final label = _shortLineName(line);

    return TimelineTile(
      alignment: TimelineAlign.manual,
      lineXY: 0.18,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: 36,
        height: 36,
        indicator: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
      beforeLineStyle: LineStyle(color: color, thickness: 4),
      afterLineStyle:  LineStyle(color: color, thickness: 4),
      startChild: _durationLabel(dur),
      endChild: Padding(
        padding: const EdgeInsets.only(left: 14, top: 14, bottom: 14, right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Board at $from',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Alight at $to',
              style: const TextStyle(fontSize: 13, color: AppTheme.textLight),
            ),
            const SizedBox(height: 4),
            Text(
              '${dur.round()} min  ·  ${dist.toStringAsFixed(1)} km',
              style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
            ),
          ],
        ),
      ),
    );
  }

  // ── Walking tile ──────────────────────────────────────────────────────────

  Widget _walkTile({
    required double dur,
    required double dist,
    required String from,
    required String to,
    required bool isFirst,
    required bool isLast,
  }) {
    return TimelineTile(
      alignment: TimelineAlign.manual,
      lineXY: 0.18,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: 30,
        height: 30,
        indicator: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey[400]!, width: 2),
          ),
          child: Icon(Icons.directions_walk, size: 16, color: Colors.grey[600]),
        ),
      ),
      beforeLineStyle: LineStyle(color: Colors.grey[300]!, thickness: 3),
      afterLineStyle:  LineStyle(color: Colors.grey[300]!, thickness: 3),
      startChild: _durationLabel(dur),
      endChild: Padding(
        padding: const EdgeInsets.only(left: 14, top: 10, bottom: 10, right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(Icons.directions_walk, size: 15, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Walk  ·  ${dur.round()} min  ·  ${dist.toStringAsFixed(2)} km',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            if (from.isNotEmpty && to.isNotEmpty && from != '—') ...[
              const SizedBox(height: 2),
              Text(
                '$from → $to',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Chingchi tile ─────────────────────────────────────────────────────────

  Widget _chingchiTile({
    required double dur,
    required double dist,
    required String from,
    required String to,
    required bool isFirst,
    required bool isLast,
  }) {
    return TimelineTile(
      alignment: TimelineAlign.manual,
      lineXY: 0.18,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: 36,
        height: 36,
        indicator: Container(
          decoration: BoxDecoration(
            color: Colors.amber[700],
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withValues(alpha: 0.4),
                blurRadius: 6,
              ),
            ],
          ),
          child: const Icon(Icons.electric_rickshaw, color: Colors.white, size: 18),
        ),
      ),
      beforeLineStyle: LineStyle(color: Colors.amber[300]!, thickness: 4),
      afterLineStyle:  LineStyle(color: Colors.amber[300]!, thickness: 4),
      startChild: _durationLabel(dur),
      endChild: Padding(
        padding: const EdgeInsets.only(left: 14, top: 14, bottom: 14, right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.amber[700],
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Chingchi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              from,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text('to $to',
                style: const TextStyle(fontSize: 13, color: AppTheme.textLight)),
            const SizedBox(height: 4),
            Text(
              '${dur.round()} min  ·  ${dist.toStringAsFixed(1)} km'
              '  ·  ~Rs. ${(dist * 10).round()}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _durationLabel(double dur) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 10),
      child: Text(
        '${dur.round()}m',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.textLight,
        ),
      ),
    );
  }

  String _nodeName(dynamic node) {
    if (node == null) return '—';
    if (node is Map) return node['name'] as String? ?? '—';
    return '—';
  }

  Color _lineColor(String line) {
    if (line.contains('Orange'))  return Colors.deepOrange;
    if (line.contains('Metro'))   return const Color(0xFF2E7D32);
    if (line.contains('Speedo'))  return const Color(0xFF1565C0);
    if (line.contains('Chingchi')) return Colors.amber[800]!;
    return Colors.grey[600]!;
  }

  IconData _lineIcon(String line) {
    if (line.contains('Orange')) return Icons.train;
    if (line.contains('Speedo')) return Icons.directions_bus_filled;
    return Icons.directions_bus;
  }

  String _shortLineName(String line) {
    if (line.contains('Metro'))  return 'Metro Bus';
    if (line.contains('Orange')) return 'Orange Line';
    if (line.startsWith('Speedo ')) return 'Speedo ${line.substring(7)}';
    return line;
  }
}
