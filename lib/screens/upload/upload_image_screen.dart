import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../services/ocr_api_service.dart';
import '../../services/image_picker_service.dart';
import '../../services/scan_service.dart';
import '../../model/ocr_result_model.dart';

class UploadImageScreen extends StatefulWidget {
  const UploadImageScreen({super.key});

  @override
  State<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends State<UploadImageScreen> {
  bool _loading = false;
  final ImagePickerService _pickerService = ImagePickerService();
  final OcrApiService _ocrService = OcrApiService();

  Future<void> _pickImage(bool fromCamera) async {
    final File? picked = fromCamera 
      ? await _pickerService.pickImageFromCamera()
      : await _pickerService.pickImageFromGallery();

    if (picked != null) {
      _processImage(picked);
    }
  }

  Future<void> _processImage(File image) async {
    setState(() => _loading = true);

    try {
      final text = await _ocrService.sendImage(image);
      
      if (mounted) {
        if (text.startsWith("Error") || text == "No text detected") {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(text), backgroundColor: AppTheme.errorRed),
          );
        } else {
          final ocrResult = OcrResult.fromRawText(text);
          final suggestedTitle = ocrResult.suggestedTitle;
          
          // Auto-save to scan history with smart title
          await context.read<ScanService>().saveScan(suggestedTitle ?? "Untitled Scan", text);

          if (mounted) {
            Navigator.pushReplacementNamed(context, Routes.card, arguments: {
              'company': ocrResult.company,
              'names': [ocrResult.name ?? "Unknown"],
              'phones': ocrResult.phones,
              'email': ocrResult.email ?? "N/A",
              'rawText': ocrResult.rawText,
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to process image"), backgroundColor: AppTheme.errorRed),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Document"),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              children: [
                const SizedBox(height: 20),
                _buildCaptureArea(isDark),
              ],
            ),
          ),
          if (_loading) _buildLoadingOverlay(isDark),
        ],
      ),
    );
  }

  Widget _buildCaptureArea(bool isDark) {
    return Center(
      child: GestureDetector(
        onTap: _loading ? null : () => _showPickOptions(),
        child: Container(
          height: 400,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: isDark ? AppTheme.darkBorder : AppTheme.borderColor,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.primaryEmerald.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.document_scanner_rounded, size: 48, color: AppTheme.primaryEmerald),
              ),
              const SizedBox(height: 32),
              Text(
                "Instant Scan",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  "Capture or upload a document to automatically extract text using AI.",
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _loading ? null : () => _showPickOptions(),
                icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                label: const Text("Select Document"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(220, 56),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay(bool isDark) {
    return Container(
      color: Colors.black.withOpacity(0.5),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 3, color: AppTheme.primaryEmerald),
              SizedBox(height: 24),
              Text(
                "Processing with AI...",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPickOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Import Document",
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSourceButton(Icons.camera_alt_rounded, "Camera", () {
                  Navigator.pop(context);
                  _pickImage(true);
                }),
                _buildSourceButton(Icons.photo_library_rounded, "Gallery", () {
                  Navigator.pop(context);
                  _pickImage(false);
                }),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.primaryEmerald.withOpacity(0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, color: AppTheme.primaryEmerald, size: 32),
          ),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
