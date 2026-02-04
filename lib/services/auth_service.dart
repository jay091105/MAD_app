
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Extension to add custom fields to Firebase User
extension UserProfileExtension on User {
  String get name => displayName ?? '';
  String get phone => phoneNumber ?? '';
  String get bio => '';
}

/// Optional lightweight user model
class AuthUser {
  final String uid;
  final String? email;
  final String? phone;

  AuthUser({
    required this.uid,
    this.email,
    this.phone,
  });

  factory AuthUser.fromFirebase(User user) {
    return AuthUser(
      uid: user.uid,
      email: user.email,
      phone: user.phoneNumber,
    );
  }
}

/// Firebase Authentication Service
class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

    // Login with email and password
    Future<bool> loginWithEmail(String email, String password) async {
      try {
        await _auth.signInWithEmailAndPassword(email: email, password: password);
        notifyListeners();
        return true;
      } catch (e) {
        return false;
      }
    }

    // Register with email and password
    Future<bool> signUpWithEmail(String name, String email, String password) async {
      try {
        UserCredential cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
        await cred.user?.updateDisplayName(name);
        notifyListeners();
        return true;
      } catch (e) {
        return false;
      }
    }

    // Forgot Password (send reset email)
    Future<void> forgotPassword(String email) async {
      await _auth.sendPasswordResetEmail(email: email);
    }

    // Fetch Profile (for profile_screen.dart)
    Future<User?> fetchProfile() async {
      return _auth.currentUser;
    }

    // Update Profile (for edit_profile_screen.dart)
    Future<void> updateProfile({String? name}) async {
      // Firebase User only supports displayName
      if (name != null) {
        await _auth.currentUser?.updateDisplayName(name);
      }
      notifyListeners();
    }
  // ===============================
  // AUTH STATE
  // ===============================

  /// Listen to auth state (login / logout)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Current Firebase user
  User? get currentUser => _auth.currentUser;

  // ===============================
  // FIREBASE ID TOKEN (FOR API CALLS)
  // ===============================

  Future<String?> getIdToken() async {
    return await _auth.currentUser?.getIdToken();
  }

  // ===============================
  // LOGOUT
  // ===============================

  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }
}
