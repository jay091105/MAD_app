import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl;

  ApiService({required this.baseUrl});

  /// 🔐 Force-refresh Firebase ID token
  Future<String> _getFreshIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }
    return await user.getIdToken(true); // IMPORTANT FIX
  }

  Future<http.StreamedResponse> postOcrMultipart({
    required String imagePath,
  }) async {
    final idToken = await _getFreshIdToken();

    final uri = Uri.parse('$baseUrl/ocr');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $idToken';

    request.files.add(
      await http.MultipartFile.fromPath('image', imagePath),
    );

    return await request.send();
  }
}
