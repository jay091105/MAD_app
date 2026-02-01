import 'package:flutter/material.dart';

class UserProfile {
  final String name;
  final String email;

  UserProfile({required this.name, required this.email});
}

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  final ValueNotifier<UserProfile> profile = ValueNotifier<UserProfile>(
    UserProfile(name: "Alex Thompson", email: "alex.t@visiscan.ai"),
  );

  void updateProfile(String name, String email) {
    profile.value = UserProfile(name: name, email: email);
  }
}
