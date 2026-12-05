import 'package:firebase_auth/firebase_auth.dart';

/// Authenticated student's profile and preferences stored in `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.program = '',
    this.academicTrack = '',
    this.classYear = '',
    this.semester = '',
    this.pushNotifications = true,
    this.emailWarnings = true,
    this.readAlertIds = const <String>{},
  });

  final String uid;
  final String name;
  final String email;
  final String program;
  final String academicTrack;
  final String classYear;
  final String semester;
  final bool pushNotifications;
  final bool emailWarnings;
  final Set<String> readAlertIds;

  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (email.contains('@')) return email.split('@').first;
    return 'Student';
  }

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'S';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  factory UserProfile.fromMap(
    Map<String, dynamic>? data, {
    User? authUser,
  }) {
    final map = data ?? const <String, dynamic>{};
    final rawRead = map['readAlertIds'];
    final readIds = rawRead is Iterable
        ? rawRead.map((e) => e.toString()).toSet()
        : <String>{};

    final storedName = map['name']?.toString().trim() ?? '';
    final authName = authUser?.displayName?.trim() ?? '';
    final storedEmail = map['email']?.toString().trim() ?? '';
    final authEmail = authUser?.email?.trim() ?? '';

    return UserProfile(
      uid: authUser?.uid ?? map['uid']?.toString() ?? '',
      name: storedName.isNotEmpty ? storedName : authName,
      email: storedEmail.isNotEmpty ? storedEmail : authEmail,
      program: map['program']?.toString().trim() ?? '',
      academicTrack: map['academicTrack']?.toString().trim() ?? '',
      classYear: map['classYear']?.toString().trim() ?? '',
      semester: map['semester']?.toString().trim() ?? '',
      pushNotifications: map['pushNotifications'] is bool
          ? map['pushNotifications'] as bool
          : true,
      emailWarnings:
          map['emailWarnings'] is bool ? map['emailWarnings'] as bool : true,
      readAlertIds: readIds,
    );
  }
}
