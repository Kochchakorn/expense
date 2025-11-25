import 'package:flutter/material.dart';

class MockUser {
  final String id;
  final String email;
  final String? displayName;
  final String? photoURL;

  MockUser({
    required this.id,
    required this.email,
    this.displayName,
    this.photoURL,
  });
}

class MockAuthProvider extends ChangeNotifier {
  MockUser? _user;
  bool _isLoading = false;

  MockUser? get user => _user;
  bool get isLoading => _isLoading;

  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    _user = MockUser(
      id: 'mock_user_001',
      email: email,
      displayName: 'ผู้ใช้ทดสอบ',
      photoURL: null,
    );

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signUp(String email, String password, String name) async {
    _isLoading = true;
    notifyListeners();

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));

    _user = MockUser(
      id: 'mock_user_new',
      email: email,
      displayName: name,
      photoURL: null,
    );

    _isLoading = false;
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async {
    await signUp(email, password, name);
  }

  Future<void> signOut() async {
    _user = null;
    notifyListeners();
  }
}