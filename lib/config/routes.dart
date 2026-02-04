import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/otp_verification_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/home/dashboard_screen.dart';
import '../screens/home/search_screen.dart';
import '../screens/upload/upload_image_screen.dart';
import '../screens/card/card_detail_screen.dart';
import '../screens/saved/saved_cards_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/settings/settings_screen.dart';

class Routes {
    static const resetPassword = '/reset-password';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const otp = '/otp';
  static const dashboard = '/dashboard';
  static const search = '/search';
  static const upload = '/upload';
  static const card = '/card';
  static const saved = '/saved';
  static const profile = '/profile';
  static const editProfile = '/edit-profile';
  static const settings = '/settings';

  static Map<String, WidgetBuilder> routes = {
    login: (context) => const LoginScreen(),
    register: (context) => const RegisterScreen(),
    forgotPassword: (context) => const ForgotPasswordScreen(),
    otp: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      return OtpVerificationScreen(
        email: args['email'],
        type: args['type'],
      );
    },
    resetPassword: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      return ResetPasswordScreen(
        email: args['email'],
        otp: args['otp'],
      );
    },
    dashboard: (context) => const DashboardScreen(),
    search: (context) => const SearchScreen(),
    upload: (context) => const UploadImageScreen(),
    card: (context) => const CardDetailScreen(),
    saved: (context) => const SavedCardsScreen(),
    profile: (context) => const ProfileScreen(),
    editProfile: (context) => const EditProfileScreen(),
    settings: (context) => const SettingsScreen(),
  };
}
