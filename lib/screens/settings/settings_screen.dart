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
    final theme = Provider.of<ThemeService>(context);
    final auth  = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), leading: const BackButton()),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          SwitchListTile.adaptive(
            value: theme.isDarkMode,
            onChanged: theme.toggleTheme,
            secondary: Icon(theme.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: AppTheme.primaryEmerald),
            title: const Text('Dark mode', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('Switch between light and dark theme'),
          ),
          const _Divider(),
          const _SectionHeader('Account'),
          _Tile(icon: Icons.person_outline_rounded, title: 'Edit profile',
              onTap: () => Navigator.pushNamed(context, Routes.editProfile)),
          _Tile(
            icon: Icons.lock_outline_rounded,
            title: 'Change password',
            onTap: () async {
              try {
                final email = auth.currentUser?.email;
                if (email == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No email found for current user.')));
                  return;
                }
                await auth.forgotPassword(email);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password reset email sent!')));
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
          ),
          const _Divider(),
          const _SectionHeader('General'),
          _Tile(icon: Icons.notifications_none_rounded, title: 'Notifications', onTap: () {}),
          _Tile(icon: Icons.language_rounded, title: 'Language',
              trailing: const Text('English', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)), onTap: () {}),
          const _Divider(),
          const _SectionHeader('Danger zone'),
          _Tile(
            icon: Icons.logout_rounded,
            title: 'Sign out',
            titleColor: AppTheme.errorRed,
            iconColor: AppTheme.errorRed,
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Sign out'),
                  content: const Text('Are you sure you want to sign out?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await auth.logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false);
              }
            },
          ),
          const SizedBox(height: 48),
          Center(child: Text('VisiScan v1.0.0',
              style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12))),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
    child: Text(title.toUpperCase(), style: const TextStyle(
        fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryEmerald, letterSpacing: 1.2)),
  );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => const Divider(indent: 20, endIndent: 20, height: 1);
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.onTap,
    this.trailing, this.titleColor, this.iconColor});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;
  final Color? titleColor, iconColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: (iconColor ?? AppTheme.primaryEmerald).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: iconColor ?? AppTheme.primaryEmerald),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: titleColor)),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textSecondary),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
    );
  }
}
