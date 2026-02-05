import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../services/scan_service.dart';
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
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.inventory_2_rounded, color: AppTheme.primaryEmerald, size: 28),
            const SizedBox(width: 10),
            const Text("Archive", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: user == null
          ? Center(child: Text("User not authenticated", style: TextStyle(color: AppTheme.errorRed)))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('scans')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.primaryEmerald),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState();
                }
                final docs = snapshot.data!.docs;
                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final data = docs[index].data();
                    final scan = ScanModel(
                      id: docs[index].id,
                      title: data['title'] ?? 'Untitled',
                      text: data['text'] ?? '',
                      createdAt: data['createdAt'] is Timestamp
                          ? (data['createdAt'] as Timestamp).toDate()
                          : DateTime.tryParse(data['createdAt']?.toString() ?? '') ?? DateTime.now(),
                    );
                    return _buildScanCard(context, scan);
                  },
                );
              },
            ),
      bottomNavigationBar: const BottomNavBar(),
    );
  }

  Widget _buildScanCard(BuildContext context, ScanModel scan) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Map<String, dynamic>? docData;
    try {
      if (scan is dynamic && scan.id != null) {
        docData = (scan as dynamic).docData as Map<String, dynamic>?;
      }
    } catch (_) {}
    docData ??= {};
    String? name = (docData['name'] as String?)?.trim();
    String? company = (docData['company'] as String?)?.trim();
    List<String> phones = (docData['phones'] is List)
        ? List<String>.from(docData['phones'] as List)
        : <String>[];
    OcrResult? ocr;
    // Extract emails as a list if available
    List<String> emails = [];
    if (docData['emails'] is List) {
      emails = List<String>.from(docData['emails'] as List);
    } else if (docData['email'] is String && (docData['email'] as String).isNotEmpty) {
      emails = [(docData['email'] as String).trim()];
    }
    final needsOcr = (name == null || name.isEmpty) || (company == null || company.isEmpty) || phones.isEmpty || (emails.isEmpty);
    if (needsOcr) {
      try {
        ocr = OcrResult.fromRawText(scan.text);
      } catch (_) {
        ocr = null;
      }
      if ((name == null || name.isEmpty) && ocr?.name != null) name = ocr!.name;
      if ((company == null || company.isEmpty) && ocr?.company != null) company = ocr!.company;
      if (phones.isEmpty && ocr?.phones != null) phones = ocr!.phones;
      if (emails.isEmpty && ocr?.email != null && ocr!.email!.isNotEmpty) emails = [ocr!.email!];
    }
    return AnimatedCard(
      child: Card(
        elevation: 3,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.primaryEmerald, width: 1.2),
        ),
        color: isDark ? AppTheme.primaryEmerald.withOpacity(0.04) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (name != null && name.trim().isNotEmpty)
                          Text(
                            name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: AppTheme.primaryEmeraldDark,
                            ),
                          ),
                        if (company != null && company.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2, bottom: 8),
                            child: Text(
                              company,
                              style: TextStyle(
                                fontSize: 15,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_rounded, color: AppTheme.primaryEmerald),
                        tooltip: 'Edit',
                        onPressed: () => _showEditDialog(context, scan, ocr ?? OcrResult(rawText: scan.text)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_rounded, color: AppTheme.errorRed),
                        tooltip: 'Delete',
                        onPressed: () => _showDeleteDialog(context, scan),
                      ),
                    ],
                  ),
                ],
              ),
              Align(
                alignment: Alignment.topRight,
                child: Text(
                  _formatDate(scan.createdAt),
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              // Show phone numbers with corresponding name (if available)
              if (phones.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < phones.length; i++)
                        Row(
                          children: [
                            Container(
                              margin: const EdgeInsets.only(bottom: 6, right: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryEmerald.withOpacity(0.10),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.primaryEmerald, width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.phone_rounded, color: AppTheme.primaryEmerald, size: 18),
                                  const SizedBox(width: 6),
                                  Text(phones[i], style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primaryEmerald)),
                                ],
                              ),
                            ),
                            // Show name next to phone if available
                            if (name != null && name.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text(
                                  name,
                                  style: TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              // Show emails separated
              if (emails.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final email in emails)
                        GestureDetector(
                          onTap: () async {
                            final uri = Uri(scheme: 'mailto', path: email);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri);
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryEmerald.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.primaryEmerald, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.email_rounded, color: AppTheme.primaryEmerald, size: 18),
                                const SizedBox(width: 6),
                                Text(email, style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primaryEmerald)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if ((name == null || name.trim().isEmpty) && scan.title.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: Text(
                    scan.title,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary),
                  ),
                ),
              Align(
                alignment: Alignment.bottomRight,
                child: TextButton.icon(
                  onPressed: () {
                    debugPrint('Navigating to Scan Analysis with arguments:');
                    debugPrint('company: $company');
                    debugPrint('names: ${[name ?? "Unknown"]}');
                    debugPrint('phones: $phones');
                    debugPrint('emails: $emails');
                    debugPrint('rawText: ${scan.text}');
                    Navigator.pushNamed(context, Routes.card, arguments: {
                      'company': company,
                      'names': [name ?? "Unknown"],
                      'phones': phones,
                      'emails': emails,
                      'rawText': scan.text,
                    });
                  },
                  icon: const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.primaryEmerald),
                  label: const Text("Details", style: TextStyle(color: AppTheme.primaryEmerald, fontWeight: FontWeight.w600)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryEmerald,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.primaryEmerald.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.inventory_2_rounded, size: 64, color: AppTheme.primaryEmerald),
          ),
          const SizedBox(height: 20),
          Text("No documents saved yet!", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryEmerald)),
          const SizedBox(height: 10),
          Text("Scan and save your important documents for instant access.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[700])),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, Routes.upload),
            icon: const Icon(Icons.add_a_photo_rounded, size: 20),
            label: const Text("Start Scanning", style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryEmerald,
              foregroundColor: Colors.white,
              minimumSize: const Size(180, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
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

  void _showEditDialog(BuildContext context, ScanModel scan, OcrResult ocr) {
    final nameController = TextEditingController(text: ocr.name ?? '');
    final companyController = TextEditingController(text: ocr.company ?? '');
    final phoneController = TextEditingController(text: ocr.phones.isNotEmpty ? ocr.phones.first : '');
    final emailController = TextEditingController(text: ocr.email ?? '');
    final titleController = TextEditingController(text: scan.title);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Edit Contact', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: companyController,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    prefixIcon: Icon(Icons.business_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    prefixIcon: Icon(Icons.phone_rounded),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_rounded),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Save Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryEmerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      final updatedData = {
                        'title': titleController.text.trim(),
                        'name': nameController.text.trim(),
                        'company': companyController.text.trim(),
                        'phones': phoneController.text.trim().isNotEmpty ? [phoneController.text.trim()] : [],
                        'email': emailController.text.trim(),
                      };
                      await FirestoreService().updateScan(scan.id, updatedData);
                      setState(() {}); // Refresh UI after edit
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeleteDialog(BuildContext context, ScanModel scan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contact'),
        content: const Text('Are you sure you want to delete this contact? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.delete_rounded),
            label: const Text('Delete'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await FirestoreService().deleteScan(scan.id);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

// AnimatedCard widget for card animation
class AnimatedCard extends StatefulWidget {
  final Widget child;
  const AnimatedCard({required this.child});
  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard> {
  double _scale = 1.0;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _scale = 1.025),
      onExit: (_) => setState(() => _scale = 1.0),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _scale = 0.97),
        onTapUp: (_) => setState(() => _scale = 1.025),
        onTapCancel: () => setState(() => _scale = 1.0),
        child: AnimatedScale(
          scale: _scale,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
