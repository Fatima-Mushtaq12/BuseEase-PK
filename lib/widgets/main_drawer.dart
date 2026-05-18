import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../screens/auth_screen.dart';
import '../screens/help_support_screen.dart';

class MainDrawer extends StatelessWidget {
  /// Called when user taps the Profile item — lets the parent navigate to the
  /// Profile tab without the drawer needing to know about the PageController.
  final VoidCallback? onProfileTap;

  const MainDrawer({super.key, this.onProfileTap});

  Future<void> _logout(BuildContext context) async {
    Navigator.pop(context); // close drawer first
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

  @override
  Widget build(BuildContext context) {
    // userChanges() fires on login, logout, displayName updates, etc.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, authSnap) {
        final user  = authSnap.data ?? FirebaseAuth.instance.currentUser;
        final email = user?.email ?? '';

        // If displayName is already set, use it directly.
        // Otherwise fall back to the Firestore-stored name.
        final displayName = user?.displayName?.isNotEmpty == true
            ? user!.displayName!
            : null;

        return FutureBuilder<String?>(
          future: displayName != null
              ? Future.value(displayName)
              : StorageService.getUserName(),
          builder: (context, nameSnap) {
            // Best name: auth displayName → Firestore name → email prefix → 'User'
            String name = nameSnap.data?.isNotEmpty == true
                ? nameSnap.data!
                : (displayName ?? '');
            if (name.isEmpty && email.contains('@')) {
              final part = email.split('@').first;
              name = part.isNotEmpty
                  ? part[0].toUpperCase() + part.substring(1)
                  : 'User';
            }
            if (name.isEmpty) name = 'User';

            return Drawer(
              child: Column(
                children: [
                  UserAccountsDrawerHeader(
                    decoration: const BoxDecoration(color: AppTheme.primaryColor),
                    accountName: Text(
                      name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    accountEmail: Text(email),
                  ),

                  ListTile(
                    leading: const Icon(Icons.person_outline,
                        color: AppTheme.primaryColor),
                    title: const Text('Profile'),
                    onTap: () {
                      Navigator.pop(context); // close drawer
                      onProfileTap?.call();
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined,
                        color: AppTheme.primaryColor),
                    title: const Text('Help & Support'),
                    onTap: () {
                      Navigator.pop(context); // close drawer
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HelpSupportScreen(),
                        ),
                      );
                    },
                  ),
                  const Spacer(),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.redAccent),
                    title: const Text(
                      'Logout',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    onTap: () => _logout(context),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
