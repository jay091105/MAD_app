import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../services/auth_service.dart';
import '../../widgets/bottom_nav_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profileData;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _profileData = null;
        _loading = false;
      });
      return;
    }
    FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((doc) {
      final data = doc.data();
      setState(() {
        _profileData = data ?? {};
        _loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Profile")),
        body: const Center(child: Text("User not authenticated")),
      );
    }
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text("Profile")),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    // Fallback to FirebaseAuth fields if Firestore fields missing
    final data = _profileData ?? {};
    final displayName = (data['name'] as String?)?.trim().isNotEmpty == true
        ? (data['name'] as String?)?.trim()
        : (user.displayName ?? "N/A");
    final displayEmail = (data['email'] as String?)?.trim().isNotEmpty == true
        ? (data['email'] as String?)?.trim()
        : (user.email ?? "N/A");
    final phone = (data['phone'] as String?)?.trim();
    final bio = (data['bio'] as String?)?.trim();
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.person_rounded, color: AppTheme.primaryEmerald, size: 28),
            const SizedBox(width: 10),
            const Text("Profile", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.pushNamed(context, Routes.editProfile);
              _fetchProfile();
            },
            icon: const Icon(Icons.edit_rounded, color: AppTheme.primaryEmerald),
            tooltip: "Edit Profile",
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, Routes.settings),
            icon: const Icon(Icons.settings_outlined, color: AppTheme.primaryEmerald),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            _buildProfileHeader(displayName, displayEmail),
            const SizedBox(height: 36),
            _buildInfoSection(context, phone, bio),
            const SizedBox(height: 32),
            _buildLogoutButton(context),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildProfileHeader(String? displayName, String? displayEmail) {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.primaryEmerald, width: 2),
            ),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: AppTheme.primaryEmerald.withOpacity(0.08),
              child: Text(
                (displayName != null && displayName != "N/A" && displayName.isNotEmpty)
                    ? displayName.substring(0, 1).toUpperCase()
                    : "?",
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryEmerald,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            displayName ?? "N/A",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryEmerald),
          ),
          const SizedBox(height: 4),
          Text(
            displayEmail ?? "N/A",
            style: TextStyle(color: Colors.grey[700]),
          ),
          if (displayName == null || displayName == "N/A" || displayEmail == null || displayEmail == "N/A")
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text("Profile data missing. Please update your profile.", style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context, String? phone, String? bio) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Personal Information"),
        const SizedBox(height: 12),
        _buildInfoTile(context, Icons.phone_iphone_rounded, "Phone", (phone != null && phone.isNotEmpty) ? phone : "Not provided"),
        _buildInfoTile(context, Icons.info_outline_rounded, "Bio", (bio != null && bio.isNotEmpty) ? bio : "No bio added yet"),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppTheme.primaryEmerald,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildInfoTile(BuildContext context, IconData icon, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Theme.of(context).cardTheme.color,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: AppTheme.primaryEmerald),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
                  Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () async {
        await FirebaseAuth.instance.signOut();
        if (!context.mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, Routes.login, (route) => false);
      },
      icon: const Icon(Icons.logout_rounded, size: 20),
      label: const Text("Sign Out", style: TextStyle(fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.errorRed,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
