// File: lib/providers/auth_provider.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/employee_model.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Employee? _currentEmployee;
  bool _isLoading = false;
  bool _googleInitialized = false;

  Employee? get currentEmployee => _currentEmployee;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentEmployee != null;

  Future<Employee> _ensureUserProfile({
    required User user,
    required String defaultName,
    required String defaultRole,
  }) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await docRef.get();

    if (snapshot.exists && snapshot.data() != null) {
      return Employee.fromMap(snapshot.data()!, documentId: user.uid);
    }

    final newEmployee = Employee(
      uid: user.uid,
      name: (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : defaultName,
      email: user.email ?? '',
      role: defaultRole,
    );
    await docRef.set(newEmployee.toMap());
    return newEmployee;
  }

  /// Login Email & Password (otomatis mendaftarkan akun demo jika belum ada di Firebase)
  Future<bool> loginWithEmail({
    required String email,
    required String password,
    String? demoName,
    String? demoRole,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      UserCredential credential;
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if ((e.code == 'user-not-found' || e.code == 'invalid-credential') &&
            demoRole != null) {
          credential = await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } else {
          rethrow;
        }
      }

      final user = credential.user;
      if (user == null) return false;

      _currentEmployee = await _ensureUserProfile(
        user: user,
        defaultName: demoName ?? email.split('@').first,
        defaultRole: demoRole ?? 'kasir',
      );
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login dengan Akun Google + Pilihan Role jika akun baru pertama kali masuk
  Future<bool> loginWithGoogle({required String selectedRoleForNewUser}) async {
    _isLoading = true;
    notifyListeners();
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleInitialized = true;
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final oauthCredential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(oauthCredential);
      final user = userCredential.user;
      if (user == null) return false;

      _currentEmployee = await _ensureUserProfile(
        user: user,
        defaultName: user.displayName ?? 'Pengguna Google',
        defaultRole: selectedRoleForNewUser,
      );
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    _currentEmployee = null;
    notifyListeners();
  }
}