import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

/// Reads and writes the signed-in student's profile, academic details,
/// notification preferences, and read alert state in Firestore (`users/{uid}`).
class UserService {
  UserService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  User? get _user => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  Stream<UserProfile> watchProfile() {
    final user = _user;
    if (user == null) {
      return Stream<UserProfile>.value(const UserProfile(uid: '', name: '', email: ''));
    }
    return _doc(user.uid).snapshots().map(
          (snap) => UserProfile.fromMap(snap.data(), authUser: _auth.currentUser ?? user),
        );
  }

  Future<void> ensureProfileExists() async {
    final user = _user;
    if (user == null) return;
    final ref = _doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'name': user.displayName?.trim() ?? '',
        'email': user.email ?? '',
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
    } else {
      await ref.set({
        if ((snap.data()?['email']?.toString().isEmpty ?? true) &&
            (user.email?.isNotEmpty ?? false))
          'email': user.email,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<void> updateProfile({
    required String name,
    required String program,
    required String academicTrack,
    required String classYear,
    required String semester,
  }) async {
    final user = _user;
    if (user == null) throw StateError('Not signed in.');

    final cleanName = name.trim();
    if (cleanName.isNotEmpty && cleanName != user.displayName) {
      await user.updateDisplayName(cleanName);
    }

    await _doc(user.uid).set({
      'name': cleanName,
      'email': user.email ?? '',
      'program': program.trim(),
      'academicTrack': academicTrack.trim(),
      'classYear': classYear.trim(),
      'semester': semester.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateNotificationPreferences({
    required bool pushNotifications,
    required bool emailWarnings,
  }) async {
    final user = _user;
    if (user == null) throw StateError('Not signed in.');

    await _doc(user.uid).set({
      'pushNotifications': pushNotifications,
      'emailWarnings': emailWarnings,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markAlertRead(String alertId) async {
    final user = _user;
    if (user == null || alertId.isEmpty) return;
    await _doc(user.uid).set({
      'readAlertIds': FieldValue.arrayUnion([alertId]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markAllAlertsRead(Iterable<String> alertIds) async {
    final user = _user;
    final list = alertIds.where((id) => id.isNotEmpty).toList();
    if (user == null || list.isEmpty) return;
    await _doc(user.uid).set({
      'readAlertIds': FieldValue.arrayUnion(list),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
