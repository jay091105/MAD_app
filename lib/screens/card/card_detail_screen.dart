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
  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
    debugPrint('CardDetailScreen received arguments: ' + args.toString());
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (args == null) {
      return Scaffold(
        appBar: AppBar(title: Text("Saved Details")),
        body: Center(child: Text("No scan data provided.")),
      );
    }
    final String? scanId = args['scanId'] as String?;
    if (scanId != null && scanId.isNotEmpty) {
      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).collection('scans').doc(scanId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              appBar: AppBar(title: Text("Saved Details")),
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final data = snapshot.data?.data();
          if (data == null) {
            return Scaffold(
              appBar: AppBar(title: Text("Saved Details")),
              body: Center(child: Text("No scan details found in Firestore.")),
            );
          }
          final String rawText = data['rawText'] ?? data['text'] ?? "";
          final String? company = data['company'] ?? data['title'];
          final List<String> names = data['names'] != null ? List<String>.from(data['names']) : <String>[];
          final List<String> phones = data['phones'] != null ? List<String>.from(data['phones']) : <String>[];
          final String email = data['email'] ?? "N/A";
          final String? address = data['address'];
          return _buildDetailScaffold(context, rawText, company, names, phones, email, address, isDark);
        },
      );
    }
    // Fallback to OCR arguments
    final String rawText = args['rawText'] ?? "";
    final String? company = args['company'];
    final List<String> names = List<String>.from(args['names'] ?? []);
    final List<String> phones = List<String>.from(args['phones'] ?? []);
    final String email = args['email'] ?? "N/A";
    final String? address = args['address'];
    if (rawText.isEmpty && (company == null || company.isEmpty) && names.isEmpty && phones.isEmpty && (email == "N/A" || email.isEmpty)) {
      return Scaffold(
        appBar: AppBar(title: Text("Saved Details")),
        body: Center(child: Text("No scan details available.")),
      );
    }
    return _buildDetailScaffold(context, rawText, company, names, phones, email, address, isDark);
  }

  Widget _buildDetailScaffold(BuildContext context, String rawText, String? company, List<String> names, List<String> phones, String email, String? address, bool isDark) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Saved Details"),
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
              final String fullContent =
                  (company != null && company.isNotEmpty ? "Company: $company\n" : "") +
                  "Names: ${names.join(", ")}\n" +
                  "Email: $email\n" +
                  "Phones: ${phones.join(", ")}\n\n" +
                  "Raw Text:\n$rawText";
              Clipboard.setData(ClipboardData(text: fullContent));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("All information copied to clipboard")),
              );
            },
          ),
          SizedBox(width: 8),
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
            SizedBox(height: 8),
            Text(
              "Review the data captured from the document.",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 15),
            ),
            SizedBox(height: 40),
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
            SizedBox(height: 24),
            Divider(color: Theme.of(context).colorScheme.outline.withOpacity(0.3)),
            SizedBox(height: 32),
            Text(
              "RAW EXTRACTED TEXT",
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.3)),
              ),
              child: SelectableText(
                rawText,
                style: TextStyle(fontSize: 15, color: Theme.of(context).colorScheme.onSurface),
              ),
            ),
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
            color: AppTheme.primaryEmerald.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryEmerald, size: 22),
          SizedBox(width: 18),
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
                SizedBox(height: 4),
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
