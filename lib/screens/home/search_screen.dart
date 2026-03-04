import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config/app_theme.dart';
import '../../services/scan_service.dart';
import '../../model/scan_model.dart';
import '../../model/ocr_result_model.dart';
import '../../config/routes.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _q   = '';

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final svc = context.read<ScanService>();
      if (svc.scans.isEmpty) svc.fetchScans();
    });
  }

  List<ScanModel> _filtered(List<ScanModel> all) {
    if (_q.isEmpty) return [];
    final q = _q.toLowerCase();
    return all.where((s) => s.title.toLowerCase().contains(q) || s.text.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final svc      = context.watch<ScanService>();
    final results  = _filtered(svc.scans);
    final isDark   = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: (v) => setState(() => _q = v),
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: 'Search documents...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _q.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () { _ctrl.clear(); setState(() => _q = ''); })
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              filled: true,
              fillColor: isDark ? AppTheme.darkSurface : AppTheme.surfaceColor,
            ),
          ),
        ),
      ),
      body: _q.isEmpty
          ? _buildPlaceholder(context, Icons.manage_search_rounded, 'Search by title or content')
          : results.isEmpty
              ? _buildPlaceholder(context, Icons.search_off_rounded, 'No results for "$_q"')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _SearchTile(scan: results[i], query: _q),
                ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 16),
          Text(msg, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _SearchTile extends StatelessWidget {
  const _SearchTile({required this.scan, required this.query});
  final ScanModel scan;
  final String query;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppTheme.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final nav = Navigator.of(context);
          final uid = FirebaseAuth.instance.currentUser?.uid;
          Map<String, dynamic>? data;
          if (uid != null) {
            try {
              final snap = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('scans')
                  .doc(scan.id)
                  .get();
              data = snap.data();
            } catch (_) {}
          }

          final fallback = OcrResult.fromRawText(scan.text);
          nav.pushNamed(Routes.card, arguments: {
            'scanId': scan.id,
            'shopName': data?['shopName'] as String? ?? fallback.shopName,
            'personName': data?['personName'] as String? ?? fallback.personName,
            'phones': (data?['phones'] as List?)?.cast<String>() ?? fallback.phones,
            'email': data?['email'] as String? ?? fallback.email ?? '',
            'address': data?['address'] as String? ?? fallback.address ?? '',
            'other': (data?['other'] as List?)?.cast<String>() ?? fallback.otherDetails,
            'rawText': data?['rawText'] as String? ?? data?['text'] as String? ?? fallback.rawText,
            'text': data?['text'] as String? ?? fallback.rawText,
          });
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primaryEmerald.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.description_rounded, color: AppTheme.primaryEmerald, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(scan.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    if (query.isNotEmpty && scan.text.toLowerCase().contains(query.toLowerCase()))
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(_snippet(scan.text, query), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  String _snippet(String text, String q) {
    final i = text.toLowerCase().indexOf(q.toLowerCase());
    if (i == -1) return '';
    final s = (i - 20).clamp(0, text.length);
    final e = (i + q.length + 30).clamp(0, text.length);
    var snippet = text.substring(s, e).replaceAll('\n', ' ');
    if (s > 0) snippet = '...$snippet';
    if (e < text.length) snippet = '$snippet...';
    return snippet;
  }
}
