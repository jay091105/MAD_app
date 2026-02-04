import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
    final scanService = context.watch<ScanService>();
    final name = auth.currentUser?.name.split(' ').first ?? "User";

    return Scaffold(
      appBar: AppBar(title: const Text("VisiScan")),
      body: RefreshIndicator(
        onRefresh: scanService.fetchScans,
        color: AppTheme.primaryEmerald,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text("Hello, $name",
                style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 24),

            _buildStats(scanService.scans.length),
            const SizedBox(height: 32),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Recent Activity"),
                TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, Routes.saved),
                  child: const Text("View All"),
                ),
              ],
            ),

            if (scanService.isLoading && scanService.scans.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (scanService.scans.isEmpty)
              const Text("No scans yet")
            else
              ...scanService.scans
                  .take(5)
                  .map((scan) => _buildRecentItem(context, scan)),
          ],
        ),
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
