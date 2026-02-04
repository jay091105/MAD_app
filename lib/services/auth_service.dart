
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

    // ===============================
    // MISSING METHODS FOR APP SCREENS
    // ===============================

    // Login (for login_screen.dart)
    Future<bool> login(String emailOrPhone, String passwordOrOtp) async {
      // Example: login with email/password
      try {
        await loginWithEmail(emailOrPhone, passwordOrOtp);
        notifyListeners();
        return true;
      } catch (e) {
        return false;
      }
    }

    // Register (for register_screen.dart)
    Future<bool> register(String name, String email, String password) async {
      try {
        UserCredential cred = await signUpWithEmail(email, password);
        await cred.user?.updateDisplayName(name);
        notifyListeners();
        return true;
      } catch (e) {
        return false;
      }
    }

    // Forgot Password (for forgot_password_screen.dart)
    Future<void> forgotPassword(String email) async {
      await _auth.sendPasswordResetEmail(email: email);
    }

    // Resend Reset OTP (for otp_verification_screen.dart)
    Future<void> resendResetOtp(String email) async {
      await forgotPassword(email);
    }

    // Verify Login OTP (for otp_verification_screen.dart)
    Future<bool> verifyLoginOtp(String email, String otp) async {
      // Implement OTP verification logic here
      // Placeholder: always returns true
      return true;
    }

    // Verify Reset OTP (for otp_verification_screen.dart)
    Future<bool> verifyResetOtp(String email, String otp) async {
      // Implement OTP verification logic here
      // Placeholder: always returns true
      return true;
    }

    // Verify Profile Password OTP (for otp_verification_screen.dart)
    Future<bool> verifyProfilePasswordOtp(String otp) async {
      // Implement OTP verification logic here
      // Placeholder: always returns true
      return true;
    }

    // Update Profile Password (for otp_verification_screen.dart)
    Future<void> updateProfilePassword(String otp, String newPassword) async {
      // You may want to verify OTP before updating password
      await _auth.currentUser?.updatePassword(newPassword);
    }

    // Request Password Change (for otp_verification_screen.dart, settings_screen.dart)
    Future<void> requestPasswordChange() async {
      // Example: send password reset email
      if (_auth.currentUser?.email != null) {
        await forgotPassword(_auth.currentUser!.email!);
      }
    }

    // Reset Password (for reset_password_screen.dart)
    Future<void> resetPassword(String email, String otp, String newPassword) async {
      // You may want to verify OTP before updating password
      await updateProfilePassword(otp, newPassword);
    }

    // Fetch Profile (for profile_screen.dart)
    Future<User?> fetchProfile() async {
      return _auth.currentUser;
    }

    // Update Profile (for edit_profile_screen.dart)
    Future<void> updateProfile({String? name, String? phone, String? bio}) async {
      // Firebase User only supports displayName and phoneNumber
      if (name != null) {
        await _auth.currentUser?.updateDisplayName(name);
      }
      if (phone != null) {
        await _auth.currentUser?.updatePhoneNumber(PhoneAuthProvider.credential(
          verificationId: '', // You need to handle verificationId
          smsCode: '', // You need to handle smsCode
        ));
      }
      // bio is not supported by Firebase User, store in Firestore if needed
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
  // EMAIL / PASSWORD AUTH
  // ===============================

  Future<UserCredential> signUpWithEmail(
      String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> loginWithEmail(
      String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // ===============================
  // PHONE OTP AUTH
  // ===============================

  Future<void> sendOtp({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto verification (Android)
        await _auth.signInWithCredential(credential);
        notifyListeners();
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'OTP verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<UserCredential> verifyOtp(
      String verificationId, String otp) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: otp,
    );
    final result = await _auth.signInWithCredential(credential);
    notifyListeners();
    return result;
  }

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
