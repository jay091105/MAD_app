// lib/services/ocr_api_service.dart
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

import '../config/constants.dart';

class OcrApiService {
  Future<String> sendImage(File image) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return "User not authenticated";
      }

      // ✅ Get Firebase ID token
      final idToken = await user.getIdToken();

      final request = http.MultipartRequest(
        'POST',
        Uri.parse("${AppConstants.baseApiUrl}${AppConstants.ocrEndpoint}"),
      );

      // ✅ REQUIRED HEADER
      request.headers['Authorization'] = 'Bearer $idToken';

      // ✅ Image field must be named exactly "image"
      request.files.add(
        await http.MultipartFile.fromPath('image', image.path),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: AppConstants.apiTimeoutSeconds),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final String text = data['text'] ?? "";
        return text.trim().isEmpty ? "No text detected" : text;
      }

      // Log error response body for debugging
      print("OCR API error ${response.statusCode}: ${response.body}");

      if (response.statusCode == 401) {
        return "Unauthorized: Firebase session expired";
      }

      try {
        final data = json.decode(response.body);
        return "Error: ${data['error'] ?? data['message'] ?? response.statusCode}";
      } catch (_) {
        return "Server Error: ${response.statusCode}";
      }
    } catch (e) {
      print("OCR API connection error: $e");
      return "Connection Error: $e";
    }
  }
}
