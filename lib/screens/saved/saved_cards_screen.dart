import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../services/firestore_service.dart';
import '../../model/scan_model.dart';
import '../../model/ocr_result_model.dart';

class SavedCardsScreen extends StatefulWidget {
  const SavedCardsScreen({super.key});
  @override
  State<SavedCardsScreen> createState() => _SavedCardsScreenState();
}

class _SavedCardsScreenState extends State<SavedCardsScreen> {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Archive')),
      body: user == null
          ? const Center(child: Text('User not authenticated'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users').doc(user.uid).collection('scans')
                  .orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppTheme.primaryEmerald));
                }
                if (!snap.hasData || snap.data!.docs.isEmpty) { return _buildEmpty(context); }
                final docs = snap.data!.docs;
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final scan = ScanModel(
                      id: docs[i].id,
                      title: d['title'] ?? 'Untitled',
                      text: d['text'] ?? '',
                      createdAt: d['createdAt'] is Timestamp
                          ? (d['createdAt'] as Timestamp).toDate()
                          : DateTime.tryParse(d['createdAt']?.toString() ?? '') ?? DateTime.now(),
                    );
                    return _ScanCard(
                      scan: scan,
                      data: d,
                      onEdit: () => _showEditDialog(scan, d),
                      onDelete: () => _showDeleteDialog(scan),
                    );
                  },
                );
              },
            ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryEmerald.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: const Icon(Icons.inventory_2_outlined, size: 40, color: AppTheme.primaryEmerald),
          ),
          const SizedBox(height: 16),
          Text('No documents saved', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text('Scan a document to get started.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, Routes.upload),
            icon: const Icon(Icons.add_a_photo_rounded, size: 18),
            label: const Text('Start scanning'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(180, 48)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(ScanModel scan, Map<String, dynamic> data) {
    final storedName = data['personName'] as String? ?? data['name'] as String?;
    final storedComp = data['shopName'] as String? ?? data['company'] as String?;
    final storedPhones = (data['phones'] as List?)?.cast<String>() ?? const [];
    final storedEmail = data['email'] as String?;
    final storedAddr = data['address'] as String? ?? '';
    final storedOther = (data['other'] as List?)?.cast<String>() ??
        (data['otherDetails'] as List?)?.cast<String>() ?? const [];
    final storedRaw = data['rawText'] as String? ?? data['text'] as String? ?? scan.text;

    final nameCtrl   = TextEditingController(text: storedName ?? '');
    final compCtrl   = TextEditingController(text: storedComp ?? '');
    final phoneCtrl  = TextEditingController(text: storedPhones.isNotEmpty ? storedPhones.first : '');
    final emailCtrl  = TextEditingController(text: storedEmail ?? '');
    final titleCtrl  = TextEditingController(text: scan.title);
    final addrCtrl   = TextEditingController(text: storedAddr);
    final otherCtrl  = TextEditingController(text: storedOther.join('\n'));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 24, right: 24, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(color: AppTheme.borderColor, borderRadius: BorderRadius.circular(2))),
              Text('Edit Contact', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              _editField(nameCtrl,  'Name',    Icons.person_outline_rounded),
              const SizedBox(height: 12),
              _editField(compCtrl,  'Company', Icons.business_outlined),
              const SizedBox(height: 12),
              _editField(phoneCtrl, 'Phone',   Icons.phone_outlined, type: TextInputType.phone),
              const SizedBox(height: 12),
              _editField(emailCtrl, 'Email',   Icons.email_outlined,  type: TextInputType.emailAddress),
              const SizedBox(height: 12),
              _editField(titleCtrl, 'Title',   Icons.title_rounded),
              const SizedBox(height: 12),
              _editField(addrCtrl, 'Address', Icons.location_on_outlined),
              const SizedBox(height: 12),
              _editField(otherCtrl, 'Other details (one per line)', Icons.notes_rounded, type: TextInputType.multiline),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.save_rounded, size: 18),
                label: const Text('Save changes'),
                onPressed: () async {
                  final cleanedPhones = phoneCtrl.text.trim().isNotEmpty ? [phoneCtrl.text.trim()] : <String>[];
                  final cleanedOther = otherCtrl.text
                      .split('\n')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();
                  await FirestoreService().updateScan(scan.id, {
                    'title': titleCtrl.text.trim(),
                    'shopName': compCtrl.text.trim(),
                    'personName': nameCtrl.text.trim(),
                    'phones': cleanedPhones,
                    'email': emailCtrl.text.trim(),
                    'address': addrCtrl.text.trim(),
                    'other': cleanedOther,
                    'rawText': storedRaw,
                    'text': storedRaw,
                  });
                  if (mounted && ctx.mounted) { setState(() {}); Navigator.pop(ctx); }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _editField(TextEditingController ctrl, String hint, IconData icon, {TextInputType? type}) =>
      TextField(controller: ctrl, keyboardType: type,
          decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, size: 18)));

  void _showDeleteDialog(ScanModel scan) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete contact'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () async {
              await FirestoreService().deleteScan(scan.id);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.scan, required this.data, required this.onEdit, required this.onDelete});
  final ScanModel scan;
  final Map<String, dynamic> data;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final name    = (data['personName'] as String?) ?? (data['name'] as String?);
    final company = (data['shopName'] as String?) ?? (data['company'] as String?);
    final phones  = (data['phones'] as List?)?.cast<String>() ?? OcrResult.fromRawText(scan.text).phones;
    final email   = (data['email'] as String?) ?? OcrResult.fromRawText(scan.text).email;
    final address = data['address'] as String?;
    final other   = (data['other'] as List?)?.cast<String>() ?? const [];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, Routes.card, arguments: {
          'scanId': scan.id,
          'shopName': company,
          'personName': name,
          'phones': phones,
          'email': email ?? '',
          'address': address ?? '',
          'other': other,
          'rawText': data['rawText'] as String? ?? scan.text,
          'text': data['text'] as String? ?? scan.text,
        }),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryEmerald.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.contact_page_rounded, color: AppTheme.primaryEmerald, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name ?? scan.title, style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (company != null)
                          Text(company, style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 18),
                    onSelected: (v) { if (v == 'edit') { onEdit(); } else { onDelete(); } },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppTheme.errorRed))),
                    ],
                  ),
                ],
              ),
              if (phones.isNotEmpty || email != null) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    if (phones.isNotEmpty)
                      _Chip(icon: Icons.phone_rounded, label: phones.first,
                          onTap: () async { final u = Uri(scheme: 'tel', path: phones.first); if (await canLaunchUrl(u)) launchUrl(u); }),
                    if (email != null)
                      _Chip(icon: Icons.email_rounded, label: email,
                          onTap: () async { final u = Uri(scheme: 'mailto', path: email); if (await canLaunchUrl(u)) launchUrl(u); }),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(_fmt(scan.createdAt), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    return '${d.day}/${d.month}/${d.year}';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.primaryEmerald.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.primaryEmerald.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppTheme.primaryEmerald),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.primaryEmerald)),
          ],
        ),
      ),
    );
  }
}
