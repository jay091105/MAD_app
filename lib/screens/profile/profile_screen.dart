import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../widgets/bottom_nav_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { setState(() { _data = null; _loading = false; }); return; }
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (mounted) setState(() { _data = doc.data() ?? {}; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(appBar: AppBar(title: const Text('Profile')),
          body: const Center(child: Text('Not authenticated')));
    }
    if (_loading) {
      return Scaffold(appBar: AppBar(title: const Text('Profile')),
          body: const Center(child: CircularProgressIndicator()));
    }

    final d            = _data ?? {};
    final displayName  = _notEmpty(d['name'] as String?)  ?? user.displayName ?? 'N/A';
    final displayEmail = _notEmpty(d['email'] as String?) ?? user.email ?? 'N/A';
    final phone        = _notEmpty(d['phone'] as String?);
    final bio          = _notEmpty(d['bio'] as String?);
    final isDark       = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Edit',
            onPressed: () async { await Navigator.pushNamed(context, Routes.editProfile); _fetch(); },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.pushNamed(context, Routes.settings),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          children: [
            _buildAvatar(displayName, isDark),
            const SizedBox(height: 16),
            Text(displayName, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(displayEmail, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 36),
            _Section(title: 'Personal Information', children: [
              _InfoRow(icon: Icons.phone_iphone_rounded, label: 'Phone',
                  value: phone ?? 'Not provided'),
              const SizedBox(height: 10),
              _InfoRow(icon: Icons.info_outline_rounded, label: 'Bio',
                  value: bio ?? 'No bio added'),
            ]),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () async {
                final nav = Navigator.of(context);
                await FirebaseAuth.instance.signOut();
                if (mounted) nav.pushNamedAndRemoveUntil(Routes.login, (_) => false);
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign out'),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildAvatar(String name, bool isDark) {
    final initial = name.isNotEmpty && name != 'N/A' ? name[0].toUpperCase() : '?';
    return Container(
      width: 88, height: 88,
      decoration: BoxDecoration(
        color: AppTheme.primaryEmerald.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.primaryEmerald, width: 2),
      ),
      child: Center(child: Text(initial,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: AppTheme.primaryEmerald))),
    );
  }

  String? _notEmpty(String? s) => (s != null && s.trim().isNotEmpty) ? s.trim() : null;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryEmerald, letterSpacing: 1.2)),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryEmerald.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primaryEmerald, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11, fontWeight: FontWeight.w600)),
                Text(value, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
