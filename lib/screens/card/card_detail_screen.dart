import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/notification_service.dart';

class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen({super.key});

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  bool _initialized = false;
  bool _isEditing = false;
  bool _saving = false;
  String? _scanId;
  String? _imagePath;
  String? _rawText;

  late final TextEditingController _shopCtrl;
  late final TextEditingController _personCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _otherCtrl;
  final List<TextEditingController> _phoneCtrls = [];

  @override
  void dispose() {
    _shopCtrl.dispose();
    _personCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _otherCtrl.dispose();
    for (final c in _phoneCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final phones = (args?['phones'] as List?)?.cast<String>() ?? [];
    _scanId = args?['scanId'] as String?;
    _imagePath = args?['imagePath'] as String?;
    _rawText = (args?['rawText'] as String?) ?? (args?['text'] as String?) ?? '';

    // Accept both new keys (shopName/personName) and legacy ones (company/names).
    final argShop = (args?['shopName'] as String?) ?? (args?['company'] as String?);
    final argPerson = (args?['personName'] as String?) ??
        ((args?['names'] as List?)?.cast<String>().firstWhere((e) => e.trim().isNotEmpty, orElse: () => ''));
    final argEmail = args?['email'] as String?;

    _shopCtrl = TextEditingController(text: argShop ?? '');
    _personCtrl = TextEditingController(text: argPerson ?? '');
    _emailCtrl = TextEditingController(text: (argEmail == 'N/A') ? '' : (argEmail ?? ''));
    _addressCtrl = TextEditingController(text: args?['address'] as String? ?? '');
    _otherCtrl = TextEditingController(
      text: ((args?['other'] as List?)?.cast<String>() ?? []).join('\n'),
    );
    if (phones.isEmpty) {
      _phoneCtrls.add(TextEditingController());
    } else {
      for (final p in phones) {
        _phoneCtrls.add(TextEditingController(text: p));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _imagePath != null && _imagePath!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Details'),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close_rounded : Icons.edit_rounded),
            tooltip: _isEditing ? 'Cancel edit' : 'Edit',
            onPressed: _toggleEdit,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasImage) ...[
              _ImagePreview(path: _imagePath!),
              const SizedBox(height: 20),
            ],
            _SectionLabel('Shop Name'),
            _FieldCard(
              child: TextField(
                controller: _shopCtrl,
                readOnly: !_isEditing,
                decoration: const InputDecoration(
                  hintText: 'e.g., BRIGHT MART STORES',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SectionLabel('Person Name'),
            _FieldCard(
              child: TextField(
                controller: _personCtrl,
                readOnly: !_isEditing,
                decoration: const InputDecoration(
                  hintText: 'e.g., Anita Sharma',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SectionLabel('Phone Numbers'),
            ..._buildPhoneFields(),
            if (_isEditing)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addPhone,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add phone'),
                ),
              ),
            const SizedBox(height: 12),
            _SectionLabel('Email'),
            _FieldCard(
              child: TextField(
                controller: _emailCtrl,
                readOnly: !_isEditing,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'name@email.com',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SectionLabel('Address'),
            _FieldCard(
              child: TextField(
                controller: _addressCtrl,
                readOnly: !_isEditing,
                maxLines: null,
                decoration: const InputDecoration(
                  hintText: 'Street, Area, City, PIN',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SectionLabel('Other Details'),
            _FieldCard(
              child: TextField(
                controller: _otherCtrl,
                readOnly: !_isEditing,
                maxLines: null,
                decoration: const InputDecoration(
                  hintText: 'Notes, tags, website...',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: !_saving && _hasAnyData() ? _handleSave : null,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(_saving ? 'Saving...' : 'Save'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Edit toggles fields. Save is enabled when any key field has a value.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPhoneFields() {
    final widgets = <Widget>[];
    for (int i = 0; i < _phoneCtrls.length; i++) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _FieldCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _phoneCtrls[i],
                    readOnly: !_isEditing,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+91 98765 43210',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (_isEditing && _phoneCtrls.length > 1)
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
                    onPressed: () => _removePhone(i),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  void _addPhone() {
    setState(() => _phoneCtrls.add(TextEditingController()));
  }

  void _removePhone(int index) {
    setState(() {
      _phoneCtrls.removeAt(index).dispose();
      if (_phoneCtrls.isEmpty) {
        _phoneCtrls.add(TextEditingController());
      }
    });
  }

  void _toggleEdit() {
    setState(() => _isEditing = !_isEditing);
  }

  bool _hasAnyData() {
    final hasShop = _shopCtrl.text.trim().isNotEmpty;
    final hasPerson = _personCtrl.text.trim().isNotEmpty;
    final hasEmail = _emailCtrl.text.trim().isNotEmpty;
    final hasAddr = _addressCtrl.text.trim().isNotEmpty;
    final hasPhone = _phoneCtrls.any((c) => c.text.trim().isNotEmpty);
    return hasShop || hasPerson || hasEmail || hasAddr || hasPhone;
  }

  Future<void> _handleSave() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack('Please sign in to save.');
      return;
    }

    final phoneRe = RegExp(r'^(?:\+91[\s-]*|0091[\s-]*|0)?([6-9]\d{9})$');
    final emailRe = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

    // Validate phones
    final cleanedPhones = <String>[];
    for (final ctrl in _phoneCtrls) {
      final raw = ctrl.text.trim();
      if (raw.isEmpty) continue;
      final match = phoneRe.firstMatch(raw.replaceAll(' ', ''));
      if (match == null) {
        _showSnack('Invalid phone: "$raw". Use 10-digit Indian numbers.');
        return;
      }
      final digits = match.group(1)!;
      if (!cleanedPhones.contains(digits)) cleanedPhones.add(digits);
    }

    // Validate email
    final emailVal = _emailCtrl.text.trim();
    if (emailVal.isNotEmpty && !emailRe.hasMatch(emailVal)) {
      _showSnack('Invalid email address.');
      return;
    }

    setState(() => _saving = true);
    try {
      final data = {
        'shopName': _shopCtrl.text.trim(),
        'personName': _personCtrl.text.trim(),
        'phones': cleanedPhones,
        'email': emailVal,
        'address': _addressCtrl.text.trim(),
        'other': _otherCtrl.text
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'rawText': _rawText ?? '',
        'text': _rawText ?? '',
        'imagePath': _imagePath,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('scans');

      if (_scanId == null) {
        final doc = await col.add({
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
          'title': data['shopName'] as String? ?? data['personName'] as String? ?? 'Scanned Document',
        });
        _scanId = doc.id;
      } else {
        await col.doc(_scanId).set(data, SetOptions(merge: true));
      }

      setState(() => _isEditing = false);
      _showSnack('Saved successfully');
      await NotificationService.instance.showCardSavedNotification();
      await NotificationService.instance.scheduleReviewReminder();
    } catch (e) {
      _showSnack('Save failed: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.borderColor,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: child,
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.path});
  final String path;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxHeight: 220),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.scaffoldBackground,
          border: Border.all(
            color: isDark ? AppTheme.darkBorder : AppTheme.borderColor,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Image.file(
          File(path),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox(
            height: 80,
            child: Center(
              child: Icon(Icons.broken_image_rounded,
                  size: 40, color: Colors.grey),
            ),
          ),
        ),
      ),
    );
  }
}
