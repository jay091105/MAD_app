import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ImagePickerService {
  final ImagePicker _picker = ImagePicker();

  /// Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    return _pick(ImageSource.gallery);
  }

  /// Pick image from camera
  Future<File?> pickImageFromCamera() async {
    return _pick(ImageSource.camera);
  }

  Future<File?> _pick(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (pickedFile == null) return null;
      return File(pickedFile.path);
    } catch (e) {
      debugPrint("Image Picker Error: $e");
      return null;
    }
  }
}
