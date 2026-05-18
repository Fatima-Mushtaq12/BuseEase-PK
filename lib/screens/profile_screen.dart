import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import 'auth_screen.dart';
import 'travel_history_screen.dart';
import 'faq_screen.dart';
import 'help_support_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _primary = Color(0xFF003B36);

  // ── Derive best display name ───────────────────────────────────────────────
  /// Returns displayName → Firestore name → part before @ in email → 'User'
  String _resolveName(String? displayName, String? firestoreName, String email) {
    if (displayName != null && displayName.isNotEmpty) return displayName;
    if (firestoreName != null && firestoreName.isNotEmpty) return firestoreName;
    if (email.contains('@')) {
      final part = email.split('@').first;
      // Capitalise first letter
      return part.isNotEmpty
          ? part[0].toUpperCase() + part.substring(1)
          : 'User';
    }
    return 'User';
  }

  // ── Edit-name dialog ───────────────────────────────────────────────────────
  Future<void> _editName(BuildContext context, String currentName) async {
    final ctrl = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Name',
            style: TextStyle(fontWeight: FontWeight.bold, color: _primary)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Your name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _primary, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && context.mounted) {
      // Save to Firestore + Firebase Auth displayName
      await StorageService.saveUserName(newName);
      final user = FirebaseAuth.instance.currentUser;
      await user?.updateDisplayName(newName);
      await user?.reload();
      // Force StreamBuilder to re-emit
      setState(() {});
    }
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out',
            style: TextStyle(fontWeight: FontWeight.bold, color: _primary)),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Sign Out',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      StorageService.clearCache();
      await AuthService.signOut();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder:        (_, __, ___) => const AuthScreen(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 400),
          ),
          (_) => false,
        );
      }
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, authSnap) {
        final user  = authSnap.data ?? FirebaseAuth.instance.currentUser;
        final email = user?.email ?? '';
        final authName = user?.displayName?.isNotEmpty == true
            ? user!.displayName
            : null;

        return FutureBuilder<String?>(
          future: authName != null
              ? Future.value(authName)
              : StorageService.getUserName(),
          builder: (context, nameSnap) {
            final name = _resolveName(authName, nameSnap.data, email);

            return Scaffold(
              backgroundColor: AppTheme.backgroundLight,
              appBar: AppBar(
                backgroundColor: _primary,
                elevation: 0,
                title: const Text('Profile',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    // ── Header ─────────────────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 36),
                      decoration: const BoxDecoration(
                        color: _primary,
                        borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(28)),
                      ),
                      child: Column(
                        children: [
                          // Name row with edit icon
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 0.3),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _editName(context, name),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.edit,
                                      color: Colors.white70, size: 14),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            email,
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withOpacity(0.7)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ── Menu items ─────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(children: [
                        _card([
                          _item(
                            context,
                            Icons.history,
                            'Travel History',
                            subtitle: 'Your recent journeys',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const TravelHistoryScreen()),
                            ),
                          ),
                          _item(
                            context,
                            Icons.quiz_outlined,
                            'FAQs & Guide',
                            subtitle: 'Timings, fares, how to use the app',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const FaqScreen()),
                            ),
                          ),
                          _item(
                            context,
                            Icons.support_agent_outlined,
                            'Help & Support',
                            subtitle: 'Contact us & report issues',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const HelpSupportScreen()),
                            ),
                          ),
                        ]),

                        const SizedBox(height: 12),

                        // Logout button
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _logout(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 16),
                              child: Row(children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.red[50],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.logout,
                                      color: Colors.red, size: 20),
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'Sign Out',
                                  style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15),
                                ),
                                const Spacer(),
                                const Icon(Icons.chevron_right,
                                    color: Colors.red, size: 20),
                              ]),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),
                      ]),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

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

  Widget _item(BuildContext context, IconData icon, String title,
      {String? subtitle, VoidCallback? onTap}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5F4),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: _primary, size: 20),
      ),
      title: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.w500, fontSize: 14)),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: TextStyle(color: Colors.grey[500], fontSize: 12))
          : null,
      trailing: const Icon(Icons.chevron_right,
          size: 18, color: Colors.grey),
      onTap: onTap ?? () {},
    );
  }
}
