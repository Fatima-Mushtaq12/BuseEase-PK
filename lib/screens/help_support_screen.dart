import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const Color _primary = Color(0xFF003B36);
  static const Color _accent  = Color(0xFF4DB6AC);

  // ── Build ──────────────────────────────────────────────────────────────────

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
          'Help & Support',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Hero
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
                const Icon(Icons.support_agent, color: Colors.white70, size: 30),
                const SizedBox(height: 8),
                const Text(
                  'We\'re here to help',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Contact us or report an issue — we respond within 24 hours.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Contact us ────────────────────────────────────────────────────
          _sectionLabel('Contact Us'),
          _card([
            _contactTile(
              context,
              icon: Icons.email_outlined,
              color: const Color(0xFF1565C0),
              title: 'Email Support',
              subtitle: 'support@buseasepk.com',
              onTap: () => _copyToClipboard(context, 'support@buseasepk.com',
                  'Email copied to clipboard'),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _contactTile(
              context,
              icon: Icons.phone_outlined,
              color: const Color(0xFF2E7D32),
              title: 'Helpline',
              subtitle: '+92-42-111-222-333',
              onTap: () => _copyToClipboard(
                  context, '+92-42-111-222-333', 'Number copied to clipboard'),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _contactTile(
              context,
              icon: Icons.chat_bubble_outline,
              color: const Color(0xFF25D366),
              title: 'WhatsApp',
              subtitle: '+92-300-8888999',
              onTap: () => _copyToClipboard(
                  context, '+92-300-8888999', 'WhatsApp number copied'),
            ),
          ]),
          const SizedBox(height: 20),

          // ── App info ──────────────────────────────────────────────────────
          _sectionLabel('App Information'),
          _card([
            _infoTile('App Name',        'BusEasePK'),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _infoTile('Version',         '1.0.0 (Beta)'),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _infoTile('Coverage',        'Lahore, Punjab, Pakistan'),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _infoTile('Supported Modes', 'Metro Bus • Orange Line • Speedo • Chingchi'),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _infoTile('Data Source',     'Punjab Mass Transit Authority (PMTA)'),
          ]),
          const SizedBox(height: 20),

          // ── Tips ──────────────────────────────────────────────────────────
          _sectionLabel('Quick Tips'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _accent.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tip('💡', 'Slow sign-in? Switch to mobile data — your WiFi may block Google services.'),
                const SizedBox(height: 10),
                _tip('💡', 'Tap a route card to open the step-by-step journey timeline with a map.'),
                const SizedBox(height: 10),
                _tip('💡', 'Use the Explore tab to find stops near you and check live next departures.'),
                const SizedBox(height: 10),
                _tip('💡', 'Star (☆) any journey result to save it to Favourites for quick re-use.'),
                const SizedBox(height: 10),
                _tip('💡', 'Chingchi is available 24/7 for short last-mile trips after transit hours.'),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color(0xFF003B36),
            letterSpacing: 0.5,
          ),
        ),
      );

  Widget _card(List<Widget> children) => Container(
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
        child: Column(children: children),
      );

  Widget _contactTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        trailing: const Icon(Icons.copy, size: 16, color: Colors.grey),
        onTap: onTap,
      );

  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        trailing: const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
        onTap: onTap,
      );

  Widget _infoTile(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF1A1A1A),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  Widget _tip(String emoji, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF003B36), height: 1.4),
            ),
          ),
        ],
      );

  void _copyToClipboard(BuildContext ctx, String text, String msg) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: _primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showReportDialog(BuildContext context, String type) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(type,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: _primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Describe the issue and we\'ll look into it.',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'e.g. Route 42 fare shown as Rs. 50 but actual is Rs. 30…',
                hintStyle: const TextStyle(fontSize: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _primary, width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report submitted — thank you!'),
                  backgroundColor: _primary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Submit',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
