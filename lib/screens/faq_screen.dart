import 'package:flutter/material.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  static const Color _primary = Color(0xFF003B36);
  static const Color _accent  = Color(0xFF4DB6AC);

  // ── FAQ data ────────────────────────────────────────────────────────────────

  final List<_FaqSection> _sections = [
    _FaqSection(
      title: '🚀 Getting Started',
      icon: Icons.play_circle_outline,
      items: [
        _FaqItem(
          q: 'How do I plan a journey?',
          a: '1. Tap the Journey tab at the bottom.\n'
             '2. Tap "From" and type or pick your starting location.\n'
             '3. Tap "To" and pick your destination.\n'
             '4. Choose "Leave Now" or "Leave After" and set a time.\n'
             '5. Tap "Plan Journey" to see all available routes.',
        ),
        _FaqItem(
          q: 'How do I use my current GPS location?',
          a: 'On the Journey tab, tap the 📍 location icon next to the "From" field. '
             'The app will use your GPS to auto-fill your current location. '
             'Make sure location permission is granted in phone Settings.',
        ),
        _FaqItem(
          q: 'What do the transport mode icons mean?',
          a: '🟢 Metro Bus — Lahore Metrobus (BRT corridor)\n'
             '🟠 Orange Line — Underground/elevated train\n'
             '🔵 Speedo — Feeder buses connecting to Metro\n'
             '🟡 Chingchi — Last-mile electric rickshaw',
        ),
        _FaqItem(
          q: 'How do I enable or disable a transport mode?',
          a: 'On the Journey tab, tap any of the four mode icons (Metro, Speedo, Orange, Chingchi) '
             'to toggle it on or off. Grey = disabled, coloured = enabled. '
             'At least one mode must stay enabled.',
        ),
      ],
    ),

    _FaqSection(
      title: '🕐 Route Timings',
      icon: Icons.access_time,
      items: [
        _FaqItem(
          q: 'What are Lahore Metro Bus operating hours?',
          a: 'Metro Bus runs every day:\n'
             '• First service: 06:00 AM\n'
             '• Last service: 10:00 PM\n'
             '• Frequency: every 5 minutes during peak hours',
        ),
        _FaqItem(
          q: 'What are Orange Line Train operating hours?',
          a: 'Orange Line Train runs every day:\n'
             '• First service: 06:00 AM\n'
             '• Last service: 10:00 PM\n'
             '• Frequency: every 10 minutes\n'
             '• Covers 26 stations from Ali Town to Dera Gujran',
        ),
        _FaqItem(
          q: 'What are Speedo Bus operating hours?',
          a: 'Speedo feeder buses run every day:\n'
             '• First service: 06:00 AM\n'
             '• Last service: 11:00 PM\n'
             '• Frequency: every 15 minutes\n'
             '• Routes connect outer areas to Metro/Orange Line stations',
        ),
        _FaqItem(
          q: 'What happens if I plan after 10 PM?',
          a: 'The app will show you a notice that Metro, Orange Line, or Speedo '
             'services are not running at that time. '
             'You can tap "Earlier" to shift your departure to the last available service, '
             'or Chingchi (available 24/7) will still be shown as an option.',
        ),
        _FaqItem(
          q: 'Are timings the same on weekends and holidays?',
          a: 'Yes. Metro Bus, Orange Line, and Speedo operate on the same schedule '
             'every day including weekends and public holidays. '
             'However, during heavy rain or special events, there may be delays '
             'not reflected in the app.',
        ),
      ],
    ),

    _FaqSection(
      title: '💰 Fares & Tickets',
      icon: Icons.payments_outlined,
      items: [
        _FaqItem(
          q: 'What is the Metro Bus fare?',
          a: 'Rs. 30 flat fare for any distance on the Metro Bus corridor. '
             'Pay at the token machine inside the station before boarding.',
        ),
        _FaqItem(
          q: 'What is the Orange Line Train fare?',
          a: 'Rs. 40 flat fare for any journey on the Orange Line, regardless of '
             'how many stations you travel. Purchase a token at the station counter.',
        ),
        _FaqItem(
          q: 'What is the Speedo Bus fare?',
          a: 'Rs. 30 flat fare per Speedo feeder bus trip. '
             'Pay the conductor on board when you board.',
        ),
        _FaqItem(
          q: 'How much does Chingchi cost?',
          a: 'Chingchi fares are distance-based:\n'
             '• Rs. 20 minimum (up to 1 km)\n'
             '• Rs. 10–15 per additional km\n'
             'Always agree on the fare before boarding. The app shows an estimated fare for your trip.',
        ),
        _FaqItem(
          q: 'Can I transfer between Metro and Orange Line for free?',
          a: 'No. Each mode requires a separate fare. If your journey involves '
             'Metro Bus + Orange Line, you will pay Rs. 30 + Rs. 40 = Rs. 70 total. '
             'The app shows the combined total fare for your route.',
        ),
        _FaqItem(
          q: 'Is there a monthly pass or student discount?',
          a: 'Punjab Saaf Pani Company (which operates Metro and Orange Line) '
             'offers a monthly smart card. Visit any Metro Bus station to get one. '
             'Student and senior citizen concessions may be available — '
             'check the official PMTA website for current schemes.',
        ),
      ],
    ),

    _FaqSection(
      title: '⭐ Favourites & History',
      icon: Icons.star_border,
      items: [
        _FaqItem(
          q: 'How do I save a favourite journey?',
          a: 'After planning a journey, tap the ☆ star icon in the top-right corner '
             'of the Journey Results screen. The route is saved to your Favourites tab. '
             'Tap it again to remove it.',
        ),
        _FaqItem(
          q: 'How do I re-run a past journey from history?',
          a: 'Go to Profile → Travel History. Tap any past journey to instantly '
             're-run that route and see current results.',
        ),
        _FaqItem(
          q: 'Why does the same route only appear once in Travel History?',
          a: 'Travel History deduplicates: if you travel the same origin→destination '
             'multiple times, only the most recent trip is stored. '
             'This keeps your history clean and easy to browse.',
        ),
      ],
    ),

    _FaqSection(
      title: '🗺️ Map & Explore',
      icon: Icons.map_outlined,
      items: [
        _FaqItem(
          q: 'What can I do on the Explore tab?',
          a: 'The Explore tab shows all transit lines on a map:\n'
             '• Tap Metro, Orange, Speedo, or Chingchi chips to switch lines\n'
             '• Tap any stop marker to see its timetable and next departures\n'
             '• Tap "Plan journey to this stop" to use that stop as your destination',
        ),
        _FaqItem(
          q: 'How do I plan a journey to a stop I see on the map?',
          a: '1. Go to the Explore tab.\n'
             '2. Tap any stop marker on the map.\n'
             '3. In the bottom sheet that appears, tap "Plan journey to this stop".\n'
             '4. The app switches to the Journey tab with that stop pre-filled as destination.\n'
             '5. Just enter your starting location and tap Plan Journey.',
        ),
      ],
    ),

    _FaqSection(
      title: '⚙️ Account & App',
      icon: Icons.manage_accounts_outlined,
      items: [
        _FaqItem(
          q: 'How do I change my display name?',
          a: 'Go to Profile tab → tap the ✏️ pencil icon next to your name → '
             'type the new name → tap Save. Your name updates everywhere immediately.',
        ),
        _FaqItem(
          q: 'How do I reset my password?',
          a: 'On the Sign In screen, tap "Forgot Password?" and enter your email. '
             'A reset link will be sent. Check your spam folder if you don\'t see it.',
        ),
        _FaqItem(
          q: 'Is my data private?',
          a: 'Yes. Your travel history and favourites are stored privately under your account. '
             'No other user can see your data. We do not share personal information with third parties.',
        ),
      ],
    ),
  ];

  // Track which items are expanded
  final Set<String> _expanded = {};

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F5),
      appBar: AppBar(
        backgroundColor: _primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'FAQs & Guide',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Hero banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF003B36), Color(0xFF005C54)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.help_outline, color: Colors.white70, size: 28),
                const SizedBox(height: 8),
                const Text(
                  'How can we help?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Find answers about routes, fares, timings and more.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Sections
          ..._sections.map((section) => _buildSection(section)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSection(_FaqSection section) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Icon(section.icon, color: _primary, size: 18),
              const SizedBox(width: 8),
              Text(
                section.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF003B36),
                ),
              ),
            ],
          ),
        ),
        // FAQ items
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: section.items.asMap().entries.map((entry) {
              final idx  = entry.key;
              final item = entry.value;
              final key  = '${section.title}_$idx';
              final isExpanded = _expanded.contains(key);
              final isLast     = idx == section.items.length - 1;

              return Column(
                children: [
                  InkWell(
                    onTap: () => setState(() {
                      if (isExpanded) {
                        _expanded.remove(key);
                      } else {
                        _expanded.add(key);
                      }
                    }),
                    borderRadius: BorderRadius.vertical(
                      top:    idx == 0 ? const Radius.circular(14) : Radius.zero,
                      bottom: isLast && !isExpanded
                          ? const Radius.circular(14)
                          : Radius.zero,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.q,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isExpanded
                                    ? _accent
                                    : const Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                          Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            color: _accent,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isExpanded)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      color: const Color(0xFFF7FBFB),
                      child: Text(
                        item.a,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                          height: 1.55,
                        ),
                      ),
                    ),
                  if (!isLast)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

// ── Data models ───────────────────────────────────────────────────────────────

class _FaqSection {
  final String   title;
  final IconData icon;
  final List<_FaqItem> items;
  const _FaqSection({required this.title, required this.icon, required this.items});
}

class _FaqItem {
  final String q;
  final String a;
  const _FaqItem({required this.q, required this.a});
}
