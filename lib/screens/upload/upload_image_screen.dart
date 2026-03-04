import 'dart:io';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../services/ocr_api_service.dart';
import '../../services/image_picker_service.dart';
import '../../model/ocr_result_model.dart';

enum _ScanState { idle, loading, error, poorResult }

class UploadImageScreen extends StatefulWidget {
  const UploadImageScreen({super.key});
  @override
  State<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends State<UploadImageScreen> {
  _ScanState _state      = _ScanState.idle;
  String?    _errorMsg;
  String     _loadingStep = 'Uploading image\u2026';
  File?      _lastImage;
  final      _picker     = ImagePickerService();
  final      _ocr        = OcrApiService();

  // ── helpers ──────────────────────────────────────────────────────────────

  /// Returns true when OcrResult contains no useful structured data.
  bool _isPoorResult(OcrResult r) {
    final wordCount = r.rawText.trim().split(RegExp(r'\s+')).length;
    final hasStructured =
        r.phones.isNotEmpty ||
        (r.email != null && r.email!.isNotEmpty) ||
        (r.personName != null && r.personName!.isNotEmpty) ||
        (r.shopName != null && r.shopName!.isNotEmpty);
    return wordCount < 4 || !hasStructured;
  }

  // ── actions ───────────────────────────────────────────────────────────────

  Future<void> _pick(bool fromCamera) async {
    final file = fromCamera
        ? await _picker.pickImageFromCamera()
        : await _picker.pickImageFromGallery();
    if (file != null) {
      _lastImage = file;
      await _process(file);
    }
  }

  Future<void> _process(File image) async {
    setState(() {
      _state       = _ScanState.loading;
      _errorMsg    = null;
      _loadingStep = 'Uploading image\u2026';
    });

    try {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) setState(() => _loadingStep = 'Running OCR model\u2026');

      final apiResult = await _ocr.sendImage(image);
      if (!mounted) return;

      // ── Error from service ───────────────────────────────────
      if (OcrApiService.isError(apiResult)) {
        final isConn = OcrApiService.isConnError(apiResult);
        setState(() {
          _state   = _ScanState.error;
          _errorMsg = isConn
              ? 'Could not reach the server.\n'
                'Make sure the backend is running on your Wi-Fi network.'
              : OcrApiService.humanMessage(apiResult);
        });
        return;
      }

      // ── Parse & quality check ──────────────────────────────────
      if (mounted) setState(() => _loadingStep = 'Analysing extracted text…');
      await Future.delayed(const Duration(milliseconds: 200));

      final ocrData = apiResult as OcrApiResult;
      final OcrResult result = ocrData.parsed != null
          ? OcrResult.fromParsed(ocrData.text, ocrData.parsed!)
          : OcrResult.fromRawText(ocrData.text);
      if (!mounted) return;

      if (_isPoorResult(result)) {
        setState(() {
          _state   = _ScanState.poorResult;
          _errorMsg = 'Could not extract useful information.\n'
              'Try better lighting or a clearer, closer photo.';
        });
        return;
      }

      // ── Navigate to details for manual review/save ───────────
      if (mounted) {
        Navigator.pushReplacementNamed(context, Routes.card, arguments: {
          'shopName':  result.shopName,
          'personName': result.personName, // optional manual entry; usually null
          'phones':    result.phones,
          'email':     result.email ?? '',
          'address':   result.address ?? '',
          'other':     result.otherDetails,
          'rawText':   result.rawText,
          'imagePath': image.path,
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _state   = _ScanState.error;
          _errorMsg = 'Unexpected error: $e';
        });
      }
    }
  }

  void _showSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                  color: AppTheme.borderColor,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Text('Select source',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: _SourceTile(
                    icon: Icons.camera_alt_rounded,
                    label: 'Camera',
                    onTap: () { Navigator.pop(context); _pick(true); }),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SourceTile(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    onTap: () { Navigator.pop(context); _pick(false); }),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Scan Document'), leading: const BackButton()),
      body: Stack(children: [
        _buildBody(context, isDark),
        if (_state == _ScanState.loading) _buildLoadingOverlay(context, isDark),
      ]),
    );
  }

  Widget _buildBody(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Scan a Document',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text('Capture or select a clear image of a business card.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),
          Expanded(child: _buildCenterCard(context, isDark)),
          const SizedBox(height: 20),
          _buildActionRow(context),
        ],
      ),
    );
  }

  Widget _buildCenterCard(BuildContext context, bool isDark) {
    if (_state == _ScanState.error) {
      return _buildResultCard(
        context, isDark,
        icon: Icons.cloud_off_rounded,
        color: AppTheme.errorRed,
        title: 'Scan Failed',
        subtitle: _errorMsg ?? 'An unknown error occurred.',
      );
    }
    if (_state == _ScanState.poorResult) {
      return _buildResultCard(
        context, isDark,
        icon: Icons.image_search_rounded,
        color: AppTheme.warningAmber,
        title: 'Poor Image Quality',
        subtitle: _errorMsg ?? 'No useful data found in image.',
      );
    }
    return _buildIdleCard(context, isDark);
  }

  Widget _buildIdleCard(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: _showSourceSheet,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryEmerald.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.document_scanner_rounded,
                  color: AppTheme.primaryEmerald, size: 36),
            ),
            const SizedBox(height: 24),
            Text('Tap to scan',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Supports business cards and documents',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 6),
            Text('Tap anywhere on this area to choose source',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(
    BuildContext context,
    bool isDark, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : color.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: color, size: 36),
          ),
          const SizedBox(height: 20),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: color)),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
          ),
          if (_state == _ScanState.poorResult && _lastImage != null) ...[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _process(_lastImage!),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry same image'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: color, side: BorderSide(color: color)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionRow(BuildContext context) {
    if (_state == _ScanState.error || _state == _ScanState.poorResult) {
      return Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () { setState(() => _state = _ScanState.idle); _pick(false); },
            icon: const Icon(Icons.photo_library_rounded, size: 18),
            label: const Text('Upload image'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () { setState(() => _state = _ScanState.idle); _pick(true); },
            icon: const Icon(Icons.camera_alt_rounded, size: 18),
            label: const Text('Retake photo'),
          ),
        ),
      ]);
    }
    return ElevatedButton.icon(
      onPressed: _state == _ScanState.loading ? null : _showSourceSheet,
      icon: const Icon(Icons.add_a_photo_rounded, size: 18),
      label: const Text('Scan Document'),
    );
  }

  Widget _buildLoadingOverlay(BuildContext context, bool isDark) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                  color: AppTheme.primaryEmerald, strokeWidth: 3),
              const SizedBox(height: 20),
              const Text('Scanning\u2026',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 6),
              Text(_loadingStep,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Source tile widget ────────────────────────────────────────────────────────

class _SourceTile extends StatelessWidget {
  const _SourceTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData     icon;
  final String       label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkSurface : AppTheme.scaffoldBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? AppTheme.darkBorder : AppTheme.borderColor),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryEmerald, size: 32),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
