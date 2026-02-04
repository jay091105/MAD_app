import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../services/firestore_service.dart';

class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen({super.key});

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  bool _isSaving = false;
  bool _isExisting = false;
  String? _docId;

  @override
  void initState() {
    super.initState();
    // Optionally, check if scan exists in Firestore and set _isExisting/_docId
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final String rawText = args['rawText'] ?? "";
    final String? company = args['company'];
    final List<String> names = List<String>.from(args['names'] ?? []);
    final List<String> phones = List<String>.from(args['phones'] ?? []);
    final String email = args['email'] ?? "N/A";
    final String? address = args['address'];
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Analysis"),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_rounded, size: 22),
            tooltip: "Profile",
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
          IconButton(
            icon: const Icon(Icons.copy_all_rounded, size: 20),
            tooltip: "Copy all as text",
            onPressed: () {
              final String fullContent = """
${company != null ? "Company: $company" : ""}
Names: ${names.join(", ")}
Email: $email
Phones: ${phones.join(", ")}

Raw Text:
$rawText
""";
              Clipboard.setData(ClipboardData(text: fullContent));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("All information copied to clipboard")),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Extracted Information",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Review the data captured from the document.",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 15),
            ),
            const SizedBox(height: 40),

            if (names.isNotEmpty && names.first != "Unknown")
              _buildActionCard(context, Icons.person_rounded, "Name", names.first, null),
            if (phones.isNotEmpty)
              ...phones.map((phone) => _buildActionCard(context, Icons.phone_rounded, "Phone", phone, () async {
                final uri = Uri(scheme: 'tel', path: phone);
                if (await canLaunchUrl(uri)) await launchUrl(uri);
              })),
            if (email != "N/A" && email.isNotEmpty)
              _buildActionCard(context, Icons.email_rounded, "Email", email, () async {
                final uri = Uri(scheme: 'mailto', path: email);
                if (await canLaunchUrl(uri)) await launchUrl(uri);
              }),
            if (company != null && company.isNotEmpty)
              _buildActionCard(context, Icons.business_rounded, "Company", company, null),
            if (address != null && address.isNotEmpty)
              _buildActionCard(context, Icons.location_on_rounded, "Address", address, null),

            const SizedBox(height: 24),
            Divider(color: Theme.of(context).colorScheme.outline.withOpacity(0.3)),
            const SizedBox(height: 32),

            Text(
              "RAW EXTRACTED TEXT",
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.3)),
              ),
              child: SelectableText(
                rawText,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: 40),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _isExisting
                  ? ElevatedButton.icon(
                      onPressed: _isSaving ? null : () async {
                        setState(() => _isSaving = true);
                        // Update logic here
                        setState(() => _isSaving = false);
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Text("Update"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: _isSaving ? null : () async {
                        setState(() => _isSaving = true);
                        // Save logic here
                        setState(() => _isSaving = false);
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Text("Save"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryEmerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                if (_isExisting)
                  IconButton(
                    icon: const Icon(Icons.delete_rounded, color: AppTheme.errorRed),
                    tooltip: "Delete",
                    onPressed: _isSaving ? null : () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete Contact'),
                          content: const Text('Are you sure you want to delete this contact? This action cannot be undone.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.delete_rounded),
                              label: const Text('Delete'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.errorRed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.pop(context, true),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        setState(() => _isSaving = true);
                        // Delete logic here
                        setState(() => _isSaving = false);
                        Navigator.pop(context);
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, IconData icon, String label, String value, VoidCallback? onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBlue.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryBlue, size: 22),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            IconButton(
              icon: Icon(icon == Icons.phone_rounded ? Icons.call : icon == Icons.email_rounded ? Icons.email : Icons.edit, color: AppTheme.primaryEmerald, size: 20),
              tooltip: label == "Phone" ? "Call" : label == "Email" ? "Email" : "Edit",
              onPressed: onTap,
            ),
        ],
      ),
    );
  }
}
