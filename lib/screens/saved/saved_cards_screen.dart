import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../services/scan_service.dart';
import '../../model/scan_model.dart';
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
      appBar: AppBar(title: const Text("Intelligent Archive")),
      body: Consumer<ScanService>(
        builder: (context, scanService, child) {
          if (scanService.isLoading && scanService.scans.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryEmerald,
              ),
            );
          }

          if (scanService.scans.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: scanService.fetchScans,
            color: AppTheme.primaryEmerald,
            child: ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: scanService.scans.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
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

  Widget _buildScanCard(BuildContext context, ScanModel scan) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.borderColor,
        ),
      ),
      child: ListTile(
        leading: const Icon(Icons.description_rounded,
            color: AppTheme.primaryEmerald),
        title: Text(scan.title,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(_formatDate(scan.createdAt)),
        trailing: const Icon(Icons.chevron_right_rounded),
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
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 64),
          const SizedBox(height: 16),
          const Text("Your archive is empty"),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, Routes.upload),
            child: const Text("Start Scanning"),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) return "Today";
    if (diff.inDays == 1) return "Yesterday";
    return "${date.day}/${date.month}/${date.year}";
  }
}
