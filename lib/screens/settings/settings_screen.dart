import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/theme_service.dart';
import '../../services/auth_service.dart';
import '../../config/routes.dart';
import '../../config/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.settings_rounded, color: AppTheme.primaryEmerald, size: 28),
            const SizedBox(width: 10),
            Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: ListView(
        children: [
          _buildSectionHeader(context, 'Appearance'),
          SwitchListTile(
            title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Enable dark theme across the app'),
            value: themeService.isDarkMode,
            onChanged: (value) {
              themeService.toggleTheme(value);
            },
            secondary: Icon(
              themeService.isDarkMode ? Icons.dark_mode : Icons.light_mode,
              color: AppTheme.primaryEmerald,
            ),
          ),
          const Divider(),
          _buildSectionHeader(context, 'Account'),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person_outline, color: AppTheme.primaryEmerald),
            ),
            title: Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.chevron_right, color: AppTheme.primaryEmerald),
            onTap: () => Navigator.pushNamed(context, Routes.editProfile),
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_outline, color: AppTheme.primaryEmerald),
            ),
            title: Text('Change Password', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.chevron_right, color: AppTheme.primaryEmerald),
            onTap: () async {
              try {
                final email = authService.currentUser?.email;
                if (email == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No email found for current user.')),
                  );
                  return;
                }
                await authService.forgotPassword(email);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password reset email sent! Please check your inbox.')),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString())),
                );
              }
            },
          ),
          const Divider(),
          _buildSectionHeader(context, 'General'),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.notifications_none, color: AppTheme.primaryEmerald),
            ),
            title: Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.chevron_right, color: AppTheme.primaryEmerald),
            onTap: () {},
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.language, color: AppTheme.primaryEmerald),
            ),
            title: Text('Language', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: Text('English (US)', style: TextStyle(color: AppTheme.primaryEmerald)),
            onTap: () {},
          ),
          const Divider(),
          _buildSectionHeader(context, 'Danger Zone'),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.logout, color: Colors.red),
            ),
            title: Text('Logout', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to log out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Logout', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );

              if (confirmed == true) {
                authService.logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(context, Routes.login, (route) => false);
              }
            },
          ),
          const SizedBox(height: 40),
          Center(
            child: Text(
              'VisiScan v1.0.0',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryEmerald,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
