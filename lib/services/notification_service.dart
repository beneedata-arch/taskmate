import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../utils/ui.dart';

/// Push notifications with Firebase Cloud Messaging.
///
/// The app asks for notification permission, stores the device's FCM token in
/// `users/{uid}.fcmTokens` and shows messages that arrive while the app is open.
/// Messages are *sent* by the optional Cloud Function in `functions/` (or from
/// the Firebase console for testing) - Firebase does not send due-date
/// reminders on its own.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  StreamSubscription<String>? _refreshSub;
  StreamSubscription<RemoteMessage>? _messageSub;

  Future<void> init() async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();

      final token = await messaging.getToken();
      if (token != null) unawaited(_saveToken(token));

      _refreshSub ??= messaging.onTokenRefresh.listen(
        (newToken) => unawaited(_saveToken(newToken)),
      );
      _messageSub ??= FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification != null) {
          showMessage(
            '${notification.title ?? 'TaskMate'}: ${notification.body ?? ''}',
          );
        }
      });
    } catch (e) {
      // e.g. emulator without Google Play services - the app still works.
      debugPrint('Push notifications unavailable: $e');
    }
  }

  Future<void> _saveToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Could not save FCM token: $e');
    }
  }
}
