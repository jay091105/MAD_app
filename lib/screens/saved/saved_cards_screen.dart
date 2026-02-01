import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../services/scan_service.dart';
import '../../model/ocr_result_model.dart';

class SavedCardsScreen extends StatefulWidget {
  const SavedCardsScreen({super.key});

  @override
  State<SavedCardsScreen> createState() => _SavedCardsScreenState();
}

class _SavedCardsScreenState extends State<SavedCardsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScanService>().fetchScans();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Intelligent Archive"),
      ),
      body: Consumer<ScanService>(
        builder: (context, scanService, child) {
          if (scanService.isLoading && scanService.scans.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryEmerald));
          }

          if (scanService.scans.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () => scanService.fetchScans(),
            color: AppTheme.primaryEmerald,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              itemCount: scanService.scans.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final scan = scanService.scans[index];
                return _buildScanCard(context, scan);
              },
            ),
          );
        },
      ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildScanCard(BuildContext context, dynamic scan) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryEmerald.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.description_rounded, color: AppTheme.primaryEmerald, size: 22),
        ),
        title: Text(
          scan.title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Text(
          _formatTimestamp(scan.timestamp),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: isDark ? AppTheme.darkTextSecondary : AppTheme.textSecondary),
        onTap: () {
          final ocrResult = OcrResult.fromRawText(scan.text);
          Navigator.pushNamed(context, Routes.card, arguments: {
            'company': ocrResult.company,
            'names': [ocrResult.name ?? "Unknown"],
            'phones': ocrResult.phones,
            'email': ocrResult.email ?? "N/A",
            'rawText': ocrResult.rawText,
          });
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 24),
            Text(
              "Your archive is empty",
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              "Scanned documents will appear here.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, Routes.upload),
              style: ElevatedButton.styleFrom(minimumSize: const Size(200, 50)),
              child: const Text("Start Scanning"),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays == 0) return "Today";
    if (difference.inDays == 1) return "Yesterday";
    return "${timestamp.day}/${timestamp.month}/${timestamp.year}";
  }
}
