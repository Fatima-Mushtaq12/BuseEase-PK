import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 50,
              backgroundColor: AppTheme.primaryColor,
              child: Icon(Icons.person, size: 50, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Transit User',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Text(
              'transit.user@example.com',
              style: TextStyle(color: AppTheme.textLight),
            ),
            const SizedBox(height: 32),
            _buildProfileItem(Icons.history, 'Travel History'),
            _buildProfileItem(Icons.payment, 'Payment Methods'),
            _buildProfileItem(Icons.notifications_outlined, 'Notifications'),
            _buildProfileItem(Icons.privacy_tip_outlined, 'Privacy & Security'),
            _buildProfileItem(Icons.help_outline, 'Help & Support'),
            const Divider(height: 32),
            _buildProfileItem(Icons.logout, 'Logout', color: Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(IconData icon, String title, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppTheme.textDark),
      title: Text(
        title,
        style: TextStyle(color: color ?? AppTheme.textDark, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: () {},
    );
  }
}
