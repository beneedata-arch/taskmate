import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'user_service.dart';

/// Email/password authentication through Firebase Authentication.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({
    required String email,
    required String password,
    bool keepSynced = true,
  }) async {
    if (kIsWeb) {
      try {
        await _auth.setPersistence(
          keepSynced ? Persistence.LOCAL : Persistence.SESSION,
        );
      } catch (_) {}
    }

    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await UserService(firestore: _db, auth: _auth).ensureProfileExists();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) return;

    final displayName = name.trim();
    if (displayName.isNotEmpty) {
      await user.updateDisplayName(displayName);
      await user.reload();
    }

    await _db.collection('users').doc(user.uid).set({
      'name': displayName,
      'email': user.email ?? email.trim(),
      'program': '',
      'academicTrack': '',
      'classYear': '',
      'semester': '',
      'pushNotifications': true,
      'emailWarnings': true,
      'readAlertIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() => _auth.signOut();

  /// Converts Firebase error codes into short, readable messages.
  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'That email address is not valid.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'network-request-failed':
          return 'No internet connection. Please try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        default:
          return error.message ?? 'Authentication failed (${error.code}).';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
