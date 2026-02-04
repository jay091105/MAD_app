import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('User not authenticated');
    return uid;
  }

  // ----------------------------
  // USER PROFILE
  // ----------------------------
  Future<void> saveUserProfile({
    required String name,
    required String email,
  }) async {
    await _db.collection('users').doc(_uid).set({
      'uid': _uid,
      'name': name,
      'email': email,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfile() {
    return _db.collection('users').doc(_uid).snapshots();
  }

  // ----------------------------
  // OCR SCANS (User Subcollection)
  // ----------------------------
  Future<void> saveScan({
    required String title,
    required String text,
  }) async {
    final scanRef = _db.collection('users').doc(_uid).collection('scans').doc();
    await scanRef.set({
      'title': title,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> getUserScans() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('scans')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              return {
                'id': doc.id,
                ...doc.data(),
              };
            }).toList());
  }

  Future<void> updateScan(String scanId, Map<String, dynamic> data) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('scans')
        .doc(scanId)
        .update({
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> deleteScan(String scanId) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('scans')
        .doc(scanId)
        .delete();
  }
}
