import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'firestore_service.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Get current user
  static User? get currentUser => _auth.currentUser;
  
  // Auth state changes stream
  static Stream<User?> authStateChanges() => _auth.authStateChanges();
  
  // Sign in with email and password
  static Future<User?> signIn(String email, String password) async {
    try {
      print('Attempting to sign in with email: $email');
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      print('Sign in successful for user: ${result.user?.email}');
      
      // Create user profile and default data if first time
      if (result.user != null) {
        print('Creating user profile and default data...');
        await FirestoreService.createUserProfile(result.user!);
        await FirestoreService.updateLastLogin();
        print('User profile and default data created successfully');
      }
      
      return result.user;
    } catch (e) {
      print('Sign in error: $e');
      throw _getErrorMessage(e);
    }
  }
  
  // Register with email and password
  static Future<User?> register(String name, String email, String password) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      // Update display name
      await result.user?.updateDisplayName(name);
      await result.user?.reload();
      
      // Create user profile and default data
      if (result.user != null) {
        await FirestoreService.createUserProfile(result.user!);
      }
      
      return _auth.currentUser;
    } catch (e) {
      throw _getErrorMessage(e);
    }
  }
  
  // Sign out
  static Future<void> signOut() async {
    await _auth.signOut();
  }
  
  // Reset password
  static Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw _getErrorMessage(e);
    }
  }
  
  // Get user-friendly error message
  static String _getErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'ไม่พบผู้ใช้งานนี้ในระบบ';
        case 'wrong-password':
          return 'รหัสผ่านไม่ถูกต้อง';
        case 'email-already-in-use':
          return 'อีเมลนี้ถูกใช้งานแล้ว';
        case 'weak-password':
          return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
        case 'invalid-email':
          return 'รูปแบบอีเมลไม่ถูกต้อง';
        case 'user-disabled':
          return 'บัญชีผู้ใช้นี้ถูกปิดใช้งาน';
        case 'too-many-requests':
          return 'คำขอมากเกินไป กรุณาลองใหม่ในภายหลัง';
        case 'operation-not-allowed':
          return 'การดำเนินการนี้ไม่ได้รับอนุญาต';
        default:
          return 'เกิดข้อผิดพลาด: ${error.message}';
      }
    }
    return 'เกิดข้อผิดพลาดไม่ทราบสาเหตุ';
  }
}

// Auth Provider for state management
class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  
  AuthProvider() {
    // Listen to auth state changes
    AuthService.authStateChanges().listen((User? user) {
      _user = user;
      notifyListeners();
    });
  }
  
  // Sign in
  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      await AuthService.signIn(email, password);
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }
  
  // Register
  Future<void> register(String name, String email, String password) async {
    _setLoading(true);
    try {
      await AuthService.register(name, email, password);
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }
  
  // Sign out
  Future<void> signOut() async {
    _setLoading(true);
    try {
      await AuthService.signOut();
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }
  
  // Reset password
  Future<void> resetPassword(String email) async {
    _setLoading(true);
    try {
      await AuthService.resetPassword(email);
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }
  
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}