import 'package:flutter/material.dart';

import '../model/scan_model.dart';
import 'firestore_service.dart';

class ScanService extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  List<ScanModel> _scans = [];
  bool _isLoading = false;

  List<ScanModel> get scans => List.unmodifiable(_scans);
  bool get isLoading => _isLoading;

  Future<void> fetchScans() async {
    _isLoading = true;
    notifyListeners();
    try {
      final stream = _firestoreService.getUserScans();
      // Listen once and cancel (for one-time fetch)
      final sub = stream.listen((scanList) {
        _scans = scanList.map((json) => ScanModel.fromJson(json)).toList();
        _isLoading = false;
        notifyListeners();
        sub.cancel();
      });
    } catch (e) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveScan(String title, String text) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _firestoreService.saveScan(title: title, text: text);
      await fetchScans();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteScan(String scanId) async {
    await _firestoreService.deleteScan(scanId);
    await fetchScans();
  }

  void clearScans() {
    _scans.clear();
    notifyListeners();
  }
}
