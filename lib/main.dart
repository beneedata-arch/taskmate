import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/theme.dart';
import 'utils/ui.dart';

/// Runs when a push notification arrives while the app is in the background.
/// Must be a top-level function. The system tray shows the notification itself.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Offline support: keep a local cache of Firestore data and sync later.
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    } catch (_) {}
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
    runApp(const TaskMateApp());
  } catch (e) {
    runApp(SetupErrorApp(message: e.toString()));
  }
}

class TaskMateApp extends StatefulWidget {
  const TaskMateApp({super.key});

  @override
  State<TaskMateApp> createState() => _TaskMateAppState();
}

class _TaskMateAppState extends State<TaskMateApp> {
  bool _splashFinished = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskMate',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: TaskMateTheme.lightTheme,
      home: _splashFinished
          ? const AuthGate()
          : SplashScreen(
              onFinished: () {
                setState(() => _splashFinished = true);
              },
            ),
    );
  }
}

/// Shows the dashboard for signed-in users and the login screen otherwise.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: TaskMateColors.background,
            body: Center(
              child: CircularProgressIndicator(color: TaskMateColors.primary),
            ),
          );
        }
        if (snapshot.hasData) {
          return const MainShellScreen();
        }
        return const LoginScreen();
      },
    );
  }
}

/// Displayed instead of crashing when Firebase has not been configured yet.
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: TaskMateTheme.lightTheme,
      home: Scaffold(
        backgroundColor: TaskMateColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.settings_suggest_rounded,
                  size: 56,
                  color: TaskMateColors.primary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Firebase Not Configured',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Run flutterfire configure to set up your Firebase project options.\n\nError: $message',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TaskMateColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
