import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/constants.dart';

class OcrApiService {
  Future<String> sendImage(File image) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("${AppConstants.baseApiUrl}${AppConstants.ocrEndpoint}"),
      );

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
      } else {
        try {
          final data = json.decode(response.body);
          return "Error: ${data['message'] ?? response.statusCode}";
        } catch (_) {
          return "Server Error: ${response.statusCode}";
        }
      }
    } catch (e) {
      return "Connection Error: $e";
    }
  }
}
