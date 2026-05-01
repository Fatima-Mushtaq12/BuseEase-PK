import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/chingchi_suggestion.dart';

class TimelineScreen extends StatefulWidget {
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
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  final Set<int> _expanded = {};
  bool _showMap = false;
  late final DateTime _departure;
  late final List<DateTime> _times;
  late final List<Map<String, dynamic>> _segs;

  @override
  void initState() {
    super.initState();
    // Filter out near-zero duration walking transfers (routing artefacts)
    _segs = widget.segments
        .cast<Map<String, dynamic>>()
        .where((s) {
          final type = s['type'] as String;
          final dur  = (s['duration_mins'] as num?)?.toDouble() ?? 0.0;
          if ((type == 'Walking' || type == 'Transfer') && dur < 0.5) {
            return false;
          }
          return true;
        })
        .toList();

    _departure = DateTime.now();
    var t = _departure;
    _times = [t];
    for (final seg in _segs) {
      final mins = (seg['duration_mins'] as num?)?.toDouble() ?? 0.0;
      t = t.add(Duration(minutes: mins.round()));
      _times.add(t);
    }
  }

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final totalMins = _segs.fold<double>(
        0, (s, seg) => s + ((seg['duration_mins'] as num?)?.toDouble() ?? 0));
    final arrival = _times.last;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF34495E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
        title: const Text(
          'Journey Details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // ── Journey / Map tab strip ───────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFF34495E),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showMap = false),
                      child: _tabPill('Journey', !_showMap),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showMap = true),
                      child: _tabPill('Map', _showMap),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ── Time summary bar ──────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_fmt(_departure)} — ${_fmt(arrival)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF34495E),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${totalMins.round()} min',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          // ── Content ───────────────────────────────────────────────────────
          Expanded(
            child: _showMap
                ? _buildMapPlaceholder()
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: _buildSteps(),
                  ),
          ),
        ],
      ),
    );
  }

  // ── Map placeholder (full width) ─────────────────────────────────────────

  Widget _buildMapPlaceholder() {
    return SizedBox.expand(
      child: Container(
        color: const Color(0xFFE8EFF0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 16),
                ],
              ),
              child: const Icon(Icons.map_outlined,
                  size: 40, color: Color(0xFF34495E)),
            ),
            const SizedBox(height: 20),
            const Text(
              'Map View',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF34495E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.originName} → ${widget.destinationName}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            const Text(
              'Interactive map coming soon',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build step list (Google Maps-style) ───────────────────────────────────

  List<Widget> _buildSteps() {
    final steps = <Widget>[];

    // Origin row
    steps.add(_originDestRow(
      name: widget.originName,
      time: _fmt(_departure),
      isOrigin: true,
    ));

    for (int i = 0; i < _segs.length; i++) {
      final seg  = _segs[i];
      final type = seg['type'] as String;
      final dur  = (seg['duration_mins'] as num?)?.toDouble() ?? 0.0;
      final dist = (seg['distance_km']   as num?)?.toDouble() ?? 0.0;
      final from = _nodeName(seg['from']);
      final to   = _nodeName(seg['to']);
      final line = seg['line'] as String? ?? '';

      switch (type) {
        case 'Walking':
        case 'Transfer':
          steps.add(_walkStep(i, from, to, dur, dist));
          if (dur > 10) {
            steps.add(Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ChingchiSuggestion(
                walkingDurationMins: dur.round(),
                onBookTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Finding nearby Chingchi…')),
                ),
              ),
            ));
          }
        case 'Chingchi':
          steps.add(_chingchiStep(i, from, to, dur, dist));
        default:
          steps.add(_transitStep(i, from, to, line, dur));
      }
    }

    // Destination row
    steps.add(_originDestRow(
      name: widget.destinationName,
      time: _fmt(_times.last),
      isOrigin: false,
    ));

    steps.add(const SizedBox(height: 32));
    return steps;
  }

  // ── Origin / Destination rows ─────────────────────────────────────────────

  Widget _originDestRow({
    required String name,
    required String time,
    required bool isOrigin,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              time,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOrigin ? AppTheme.primaryColor : Colors.red,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                    color: (isOrigin ? AppTheme.primaryColor : Colors.red)
                        .withValues(alpha: 0.4),
                    blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ── Transit step (Google Maps card style) ─────────────────────────────────

  Widget _transitStep(int idx, String from, String to, String line, double dur) {
    final color   = _lineColor(line);
    final open    = _expanded.contains(idx);
    final stops   = (dur / 2).ceil().clamp(1, 30);
    final dest    = to.split(',').first.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time column
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                _fmt(_times[idx]),
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Dot + vertical line
          Column(
            children: [
              const SizedBox(height: 14),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: color, width: 2.5),
                ),
              ),
              Container(width: 4, height: 60, color: color),
            ],
          ),
          const SizedBox(width: 14),
          // Card
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Colored header
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(11)),
                    ),
                    child: Row(
                      children: [
                        Icon(_lineIcon(line), color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          _shortName(line),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward,
                            color: Colors.white70, size: 14),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Towards $dest',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Body
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Board at
                        Row(
                          children: [
                            Icon(Icons.radio_button_checked,
                                size: 14, color: color),
                            const SizedBox(width: 6),
                            Text(from,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        // Stops count + expand
                        GestureDetector(
                          onTap: () => setState(() => open
                              ? _expanded.remove(idx)
                              : _expanded.add(idx)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 14,
                                  margin: const EdgeInsets.only(right: 6),
                                  child: Container(
                                    width: 2,
                                    height: 22,
                                    color: color.withValues(alpha: 0.3),
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                  ),
                                ),
                                Text(
                                  '$stops stops · ${dur.round()} min',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey[600]),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  open
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (open) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 20, bottom: 6),
                            child: Row(
                              children: [
                                Icon(Icons.circle_outlined,
                                    size: 12, color: Colors.grey[400]),
                                const SizedBox(width: 6),
                                Text(to,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600])),
                              ],
                            ),
                          ),
                        ],
                        // Alight at
                        Row(
                          children: [
                            Icon(Icons.radio_button_unchecked,
                                size: 14, color: color),
                            const SizedBox(width: 6),
                            Text(dest,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 2, left: 20),
                          child: Text(
                            'Operated by ${_operator(line)}',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Walking step ──────────────────────────────────────────────────────────

  Widget _walkStep(int idx, String from, String to, double dur, double dist) {
    final open = _expanded.contains(idx);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 52,
            child: Text(
              _fmt(_times[idx]),
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[500]),
            ),
          ),
          const SizedBox(width: 16),
          // Dotted line
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.grey[400]!, width: 2),
                ),
              ),
              _dottedSeg(Colors.teal[300]!, 32),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(
                  () => open ? _expanded.remove(idx) : _expanded.add(idx)),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.directions_walk,
                            size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 6),
                        Text(
                          'Walk ${dur.round()} min'
                          '${dist > 0 ? '  ·  ${dist.toStringAsFixed(2)} km' : ''}',
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey[700]),
                        ),
                        const Spacer(),
                        Icon(
                          open
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 16,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                    if (open)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 22),
                        child: Text(
                          'Walk towards $to',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Chingchi step ─────────────────────────────────────────────────────────

  Widget _chingchiStep(int idx, String from, String to, double dur, double dist) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                _fmt(_times[idx]),
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            children: [
              const SizedBox(height: 14),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.amber[700],
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
              Container(
                  width: 4, height: 50, color: Colors.amber[300]),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.amber[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.amber[700],
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(11)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.electric_rickshaw,
                            color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        const Text('Chingchi Rickshaw',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${dur.round()} min'
                      '${dist > 0 ? '  ·  ${dist.toStringAsFixed(1)} km  ·  ~Rs. ${(dist * 10).round()}' : ''}',
                      style: TextStyle(
                          fontSize: 13, color: Colors.amber[900]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Dotted segment line ───────────────────────────────────────────────────

  Widget _dottedSeg(Color color, double height) {
    final count = (height / 7).floor().clamp(1, 20);
    return SizedBox(
      height: height,
      width: 4,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(
          count,
          (_) => Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }

  Widget _tabPill(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF34495E) : Colors.white70,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _nodeName(dynamic node) {
    if (node == null) return widget.destinationName;
    if (node is Map) return node['name'] as String? ?? '—';
    return '—';
  }

  Color _lineColor(String line) {
    if (line.contains('Orange'))  return Colors.deepOrange;
    if (line.contains('Metro'))   return const Color(0xFF2E7D32);
    if (line.contains('Speedo'))  return const Color(0xFF1565C0);
    if (line.contains('Chingchi')) return Colors.amber[700]!;
    return Colors.grey[600]!;
  }

  IconData _lineIcon(String line) {
    if (line.contains('Orange')) return Icons.train;
    if (line.contains('Speedo')) return Icons.directions_bus_filled;
    return Icons.directions_bus;
  }

  String _shortName(String line) {
    if (line.contains('Metro'))    return 'Metro Bus';
    if (line.contains('Orange'))   return 'Orange Line';
    if (line.startsWith('Speedo ')) return line.substring(7);
    return line;
  }

  String _operator(String line) {
    if (line.contains('Orange')) return 'Punjab Metro Authority';
    if (line.contains('Metro'))  return 'Punjab Mass Transit Authority';
    if (line.contains('Speedo')) return 'PMTA Speedo Service';
    return 'BusEasePK Transit';
  }
}
