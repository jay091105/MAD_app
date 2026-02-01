import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../config/constants.dart';

class AuthUser {
  final String name;
  final String email;
  final String? profilePic;
  final String? token;
  final String? phone;
  final String? bio;

  AuthUser({
    required this.name,
    required this.email,
    this.profilePic,
    this.token,
    this.phone,
    this.bio,
  });

  // Convert JSON to AuthUser
  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      profilePic: json['profile_pic'],
      token: json['token'],
      phone: json['phone'],
      bio: json['bio'],
    );
  }

  // Convert AuthUser to JSON for storage
  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'profile_pic': profilePic,
    'token': token,
    'phone': phone,
    'bio': bio,
  };
}


class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const _jwtKey = 'jwt_token';
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  AuthUser? _currentUser;
  bool _isLoading = false;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;

  // Key for local storage
  static const String _userKey = 'auth_user';

  /// Google Sign-In Integration
  Future<void> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();

    try {
      if (!_googleSignIn.supportsAuthenticate()) {
        throw "Google Sign-In is not supported on this platform via this method.";
      }

      final GoogleSignInAccount? googleUser = await _googleSignIn.authenticate();
      if (googleUser == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Prepare user data from Google
      final String name = googleUser.displayName ?? "Google User";
      final String email = googleUser.email;

      // Register/Login on backend to ensure profile exists
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/register"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': "google_auth_${googleUser.id}", // Random stable password for OAuth users
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      // If success or email exists, we treat as success
      if (response.statusCode == 200 || response.statusCode == 201 || (response.statusCode == 400 && data['message'] == 'Email already exists')) {
        _currentUser = AuthUser(
          name: name,
          email: email,
          token: "google-token-${googleUser.id}",
          profilePic: googleUser.photoUrl,
        );
        
        // Save session
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, jsonEncode(_currentUser!.toJson()));
        
        _isLoading = false;
        notifyListeners();
      } else {
        throw data['message'] ?? "Google Sign-In failed on backend";
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      throw "Google Sign-In failed: ${e.toString()}";
    }
  }

  /// Check for existing session on app launch
  Future<bool> checkSession() async {
    final token = await _secureStorage.read(key: _jwtKey);
    if (token != null) {
      try {
        final response = await http.get(
          Uri.parse("${AppConstants.baseApiUrl}/auth/me"),
          headers: {'Authorization': 'Bearer $token'},
        ).timeout(const Duration(seconds: 10));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          _currentUser = AuthUser(
            name: data['name'] ?? '',
            email: data['email'] ?? '',
            token: token,
            profilePic: null,
            phone: data['phone'],
            bio: data['bio'],
          );
          notifyListeners();
          return true;
        } else {
          await _secureStorage.delete(key: _jwtKey);
        }
      } catch (e) {
        await _secureStorage.delete(key: _jwtKey);
      }
    }
    return false;
  }

  /// REST-based Registration: POST /register
  Future<void> register(String name, String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/register"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15)); // 15-second timeout to prevent infinite loading

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Registration success
        _isLoading = false;
        notifyListeners();
      } else {
        // Handle validation or server errors (e.g., 400 Email already exists)
        throw data['message'] ?? "Registration failed (${response.statusCode})";
      }
    } on SocketException {
      throw "Network error: Cannot reach the server. Please check your connection.";
    } on http.ClientException {
      throw "A network error occurred. Please try again.";
    } on TimeoutException {
      throw "Request timed out. Please try again.";
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      if (e is String) rethrow;
      throw "An unexpected error occurred. Please try again.";
    }
  }

  /// REST-based Login Step 1: POST /login (Validates password & sends OTP)
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/login"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Step 1 success - OTP sent
        _isLoading = false;
        notifyListeners();
        return true; // Indicates OTP was sent
      } else {
        throw data['message'] ?? "Invalid email or password";
      }
    } on SocketException {
      throw "Network error: Cannot reach the server. Please check your connection.";
    } on TimeoutException {
      throw "Request timed out. Please try again.";
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      if (e is String) rethrow;
      throw "An unexpected error occurred. Please try again.";
    }
  }

  /// REST-based Login Step 2: POST /auth/verify-otp
  Future<void> verifyLoginOtp(String email, String otp) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/auth/verify-otp"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'otp': otp,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Parse user and token
        final token = data['accessToken'] ?? data['token'];
        if (token != null) {
          await _secureStorage.write(key: _jwtKey, value: token);
        }
        _currentUser = AuthUser.fromJson(data['user'] ?? data);
        _isLoading = false;
        notifyListeners();
      } else {
        throw data['message'] ?? "Invalid or expired OTP";
      }
    } on SocketException {
      throw "Network error: Cannot reach the server.";
    } on TimeoutException {
      throw "Request timed out.";
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      if (e is String) rethrow;
      throw "An unexpected error occurred.";
    }
  }

  /// REST-based Password Reset Step 1: POST /forgot-password
  Future<void> forgotPassword(String email) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/forgot-password"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw data['message'] ?? "Failed to send reset email";
      }
    } on SocketException {
      throw "Network error: Cannot reach the server.";
    } on TimeoutException {
      throw "Request timed out.";
    } catch (e) {
      if (e is String) rethrow;
      throw "An unexpected error occurred.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// REST-based Password Reset Step 2: POST /verify-reset-otp
  Future<void> verifyResetOtp(String email, String otp) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/verify-reset-otp"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email, 'otp': otp}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw data['message'] ?? "Invalid or expired OTP";
      }
    } on SocketException {
      throw "Network error: Cannot reach the server.";
    } on TimeoutException {
      throw "Request timed out.";
    } catch (e) {
      if (e is String) rethrow;
      throw "An unexpected error occurred.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// REST-based Password Reset Step 3: POST /reset-password
  Future<void> resetPassword(String email, String otp, String newPassword) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/reset-password"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'otp': otp,
          'new_password': newPassword,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw data['message'] ?? "Failed to reset password";
      }
    } on SocketException {
      throw "Network error: Cannot reach the server.";
    } on TimeoutException {
      throw "Request timed out.";
    } catch (e) {
      if (e is String) rethrow;
      throw "An unexpected error occurred.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Profile Management: GET /profile
  Future<void> fetchProfile() async {
    if (_currentUser == null) return;
    try {
      final headers = await getAuthHeaders();
      final response = await http.get(
        Uri.parse("${AppConstants.baseApiUrl}/profile"),
        headers: headers,
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _currentUser = AuthUser(
          name: data['name'],
          email: data['email'],
          token: _currentUser!.token,
          profilePic: _currentUser!.profilePic,
          phone: data['phone'],
          bio: data['bio'],
        );
        notifyListeners();
      }
    } catch (e) {
      print("Error fetching profile: $e");
    }
  }

  /// Profile Management: PUT /profile
  Future<void> updateProfile({required String name, String? phone, String? bio}) async {
    if (_currentUser == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      final headers = await getAuthHeaders();
      final response = await http.put(
        Uri.parse("${AppConstants.baseApiUrl}/profile"),
        headers: headers,
        body: jsonEncode({
          'name': name,
          'phone': phone,
          'bio': bio,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        _currentUser = AuthUser(
          name: name,
          email: _currentUser!.email,
          token: _currentUser!.token,
          profilePic: _currentUser!.profilePic,
          phone: phone,
          bio: bio,
        );
        _isLoading = false;
        notifyListeners();
      } else {
        final data = jsonDecode(response.body);
        throw data['message'] ?? "Update failed";
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  /// Change Password: POST /profile/change-password
  Future<void> requestPasswordChange() async {
    if (_currentUser == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/profile/change-password"),
        headers: headers,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw data['message'] ?? "Failed to send OTP";
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Verify Password OTP: POST /profile/verify-password-otp
  Future<void> verifyProfilePasswordOtp(String otp) async {
    if (_currentUser == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/profile/verify-password-otp"),
        headers: headers,
        body: jsonEncode({
          'otp': otp,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw data['message'] ?? "Verification failed";
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update Password: POST /profile/update-password
  Future<void> updateProfilePassword(String otp, String newPassword) async {
    if (_currentUser == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/profile/update-password"),
        headers: headers,
        body: jsonEncode({
          'otp': otp,
          'new_password': newPassword,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw data['message'] ?? "Password update failed";
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Logout: Clear session and redirect
  Future<void> logout() async {
    await _secureStorage.delete(key: _jwtKey);
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    _currentUser = null;
    notifyListeners();
  }

  /// Helper: Get JWT for API requests
  Future<String?> getToken() async {
    return await _secureStorage.read(key: _jwtKey);
  }

  /// Helper: Attach Authorization header to protected requests
  Future<Map<String, String>> getAuthHeaders({Map<String, String>? extra}) async {
    final token = await getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    if (extra != null) headers.addAll(extra);
    return headers;
  }
}
