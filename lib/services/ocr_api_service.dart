// lib/services/ocr_api_service.dart
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../config/constants.dart';

/// Successful OCR response with both raw text and structured data.
class OcrApiResult {
  final String text;
  final Map<String, dynamic>? parsed;
  const OcrApiResult({required this.text, this.parsed});
}

/// Returns [OcrApiResult] on success, or a prefixed error string via
/// [OcrApiService.sendImage]:
///   TIMEOUT:   — server did not respond in time
///   UNAUTH:    — Firebase token missing / invalid
///   SERVER_ERR:— backend 4xx/5xx
///   CONN_ERR:  — network / socket error
///   EMPTY      — backend ran OK but found no text
class OcrApiService {
  /// Returns either a prefixed error string (use [isError] to check)
  /// or an [OcrApiResult] wrapped in a dynamic return.
  ///
  /// Callers should check `result is String && isError(result)` for errors,
  /// otherwise cast to [OcrApiResult].
  Future<dynamic> sendImage(File image) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return 'UNAUTH:User not authenticated';

      final idToken = await user.getIdToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConstants.baseApiUrl}${AppConstants.ocrEndpoint}'),
      );
      request.headers['Authorization'] = 'Bearer $idToken';
      request.files.add(await http.MultipartFile.fromPath('image', image.path));

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: AppConstants.apiTimeoutSeconds),
        onTimeout: () => throw TimeoutException(
            'No response after ${AppConstants.apiTimeoutSeconds}s'),
      );
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final text = (data['text'] as String? ?? '').trim();
        if (text.isEmpty) return 'EMPTY';
        final parsed = data['parsed'] as Map<String, dynamic>?;
        return OcrApiResult(text: text, parsed: parsed);
      }

      debugPrint('OCR HTTP ${response.statusCode}: ${response.body}');

      if (response.statusCode == 401) {
        return 'UNAUTH:Firebase session expired. Please sign out and back in.';
      }
      try {
        final d = json.decode(response.body) as Map<String, dynamic>;
        final msg = d['error'] ?? d['message'] ?? 'HTTP ${response.statusCode}';
        return 'SERVER_ERR:$msg';
      } catch (_) {
        return 'SERVER_ERR:HTTP ${response.statusCode}';
      }
    } on TimeoutException catch (e) {
      debugPrint('OCR timeout: $e');
      return 'TIMEOUT:The server took too long to respond. '
          'Ensure the backend is running on your Wi-Fi network.';
    } catch (e) {
      debugPrint('OCR connection error: $e');
      return 'CONN_ERR:$e';
    }
  }

  static bool isError(dynamic r) =>
      r is String &&
      (r.startsWith('TIMEOUT:') ||
          r.startsWith('UNAUTH:') ||
          r.startsWith('SERVER_ERR:') ||
          r.startsWith('CONN_ERR:') ||
          r == 'EMPTY');

  static bool isConnError(dynamic r) =>
      r is String &&
      (r.startsWith('TIMEOUT:') || r.startsWith('CONN_ERR:'));

  static String humanMessage(dynamic r) {
    if (r is! String) return 'Unknown error.';
    if (r == 'EMPTY') return 'No text was detected in the image.';
    for (final p in ['TIMEOUT:', 'UNAUTH:', 'SERVER_ERR:', 'CONN_ERR:']) {
      if (r.startsWith(p)) return r.substring(p.length);
    }
    return r;
  }
}
