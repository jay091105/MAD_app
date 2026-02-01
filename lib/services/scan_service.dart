import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';
import '../model/scan_model.dart';
import 'auth_service.dart';
import 'ocr_api_service.dart';

class ScanService extends ChangeNotifier {
  static final ScanService _instance = ScanService._internal();
  factory ScanService() => _instance;
  ScanService._internal();

  final AuthService _authService = AuthService();
  final OcrApiService _ocrApiService = OcrApiService();
  
  static const String _scansCacheKey = 'cached_scans';
  
  List<ScanModel> _scans = [];
  ScanModel? _latestScan;
  bool _isLoading = false;

  List<ScanModel> get scans => _scans;
  ScanModel? get latestScan => _latestScan;
  bool get isLoading => _isLoading;

  /// Load cached scans on initialization
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(_scansCacheKey);
    if (cachedData != null) {
      try {
        final List<dynamic> data = jsonDecode(cachedData);
        _scans = data.map((json) => ScanModel.fromJson(json)).toList();
        notifyListeners();
      } catch (e) {
        print("Error loading cached scans: $e");
      }
    }
  }

  Future<void> fetchScans() async {
    if (_authService.currentUser == null) return;
    
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse("${AppConstants.baseApiUrl}/scans?email=${_authService.currentUser!.email}"),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _scans = data.map((json) => ScanModel.fromJson(json)).toList();
        
        // Update cache
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_scansCacheKey, response.body);
      }
    } on SocketException {
      print("Offline: Using cached scans");
    } catch (e) {
      print("Error fetching scans: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> processImageOCR(File image) async {
    _isLoading = true;
    _latestScan = null;
    notifyListeners();

    try {
      final text = await _ocrApiService.sendImage(image);
      
      if (text.startsWith("Error") || text.startsWith("Connection") || text == "No text detected") {
        return text;
      }

      // Auto-save scan
      final fileName = image.path.split('/').last;
      _latestScan = await saveScan(fileName, text);
      
      return null; // Success
    } catch (e) {
      return "OCR Processing failed: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ScanModel?> saveScan(String title, String text) async {
    if (_authService.currentUser == null) return null;

    try {
      final response = await http.post(
        Uri.parse("${AppConstants.baseApiUrl}/scans"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _authService.currentUser!.email,
          'title': title,
          'text': text,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 201) {
        final newScan = ScanModel.fromJson(jsonDecode(response.body));
        _scans.insert(0, newScan);
        return newScan;
      }
    } catch (e) {
      print("Error saving scan: $e");
    }
    return null;
  }
}
