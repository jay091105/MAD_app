import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../services/auth_service.dart';
import '../../services/scan_service.dart';
import '../../model/scan_model.dart';
import '../../model/ocr_result_model.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScanService>().fetchScans();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final name = auth.currentUser?.name.split(' ').first ?? "User";
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("VisiScan")),
      body: user == null
          ? const Center(child: Text("User not authenticated"))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('scans')
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                final docs = snapshot.hasData ? snapshot.data!.docs : [];
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text("Hello, $name",
                        style: Theme.of(context).textTheme.headlineLarge),
                    const SizedBox(height: 24),
                    _buildStats(count),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Recent Activity"),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(context, Routes.saved),
                          child: const Text("View All"),
                        ),
                      ],
                    ),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (count == 0)
                      const Text("No scans yet")
                    else
                      ...docs.take(5).map((doc) {
                        final data = doc.data();
                        final scan = ScanModel(
                          id: doc.id,
                          title: data['title'] ?? 'Untitled',
                          text: data['text'] ?? '',
                          createdAt: data['createdAt'] is Timestamp
                              ? (data['createdAt'] as Timestamp).toDate()
                              : DateTime.tryParse(data['createdAt']?.toString() ?? '') ?? DateTime.now(),
                        );
                        return _buildRecentItem(context, scan);
                      }),
                  ],
                );
              },
            ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildStats(int count) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.primaryEmerald,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        "$count documents processed",
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  Widget _buildRecentItem(BuildContext context, ScanModel scan) {
    return ListTile(
      title: Text(scan.title),
      subtitle: Text(_formatTime(scan.createdAt)),
      onTap: () {
        final ocr = OcrResult.fromRawText(scan.text);
        Navigator.pushNamed(context, Routes.card, arguments: {
          'company': ocr.company,
          'names': [ocr.name ?? "Unknown"],
          'phones': ocr.phones,
          'email': ocr.email ?? "N/A",
          'rawText': ocr.rawText,
        });
      },
    );
  }

  String _formatTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${date.day}/${date.month}/${date.year}";
  }
}
