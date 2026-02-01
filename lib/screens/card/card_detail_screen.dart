import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';

class CardDetailScreen extends StatelessWidget {
  const CardDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final String rawText = args['rawText'] ?? "";
    final String? company = args['company'];
    final List<String> names = List<String>.from(args['names'] ?? []);
    final List<String> phones = List<String>.from(args['phones'] ?? []);
    final String email = args['email'] ?? "N/A";

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Analysis"),
        actions: [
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

            if (company != null && company.isNotEmpty)
              _buildDataSection(context, Icons.business_rounded, "Company Name", company),

            if (names.isNotEmpty && names.first != "Unknown")
              _buildDataSection(context, Icons.person_rounded, "Person Name", names.first),
            
            if (email != "N/A" && email.isNotEmpty)
              _buildDataSection(context, Icons.email_rounded, "Email Address", email),
            
            if (phones.isNotEmpty)
              _buildDataSection(context, Icons.phone_rounded, "Phone Number(s)", phones.join(", ")),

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
            
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Done"),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDataSection(BuildContext context, IconData icon, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.primaryEmerald.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryEmerald, size: 22),
          const SizedBox(width: 20),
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
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 18, color: AppTheme.primaryEmerald),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("$label copied to clipboard")),
              );
            },
          ),
        ],
      ),
    );
  }
}
