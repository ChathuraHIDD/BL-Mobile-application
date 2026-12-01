import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/alarm_service.dart';
import 'services/auth_service.dart';
import 'services/history_service.dart';
import 'services/settings_service.dart';

/// Development only: `flutter run --dart-define=USE_EMULATOR=true` connects to the
/// local Firebase emulators (`npx firebase-tools emulators:start`) with an offline
/// "demo-" project, so the whole app works without a real Firebase project.
const useEmulator = bool.fromEnvironment('USE_EMULATOR');

Future<void> _startWithLocalEmulators() async {
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'demo-api-key',
      appId: '1:1234567890:android:0000000000000000',
      messagingSenderId: '1234567890',
      projectId: 'demo-batterylab',
    ),
  );
  // The Android emulator reaches the Mac's localhost at 10.0.2.2.
  final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : 'localhost';
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsService.load();

  // The alarm engine works even if Firebase isn't configured or reachable.
  final alarm = AlarmService(settings);
  await alarm.init();

  Object? firebaseError;
  try {
    if (useEmulator) {
      await _startWithLocalEmulators();
    } else {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
  } catch (e) {
    firebaseError = e;
  }
  final ready = firebaseError == null;

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: alarm),
      if (ready) ChangeNotifierProvider(create: (_) => AuthService()),
      if (ready) Provider(create: (_) => HistoryService()),
    ],
    child: BatteryLabApp(
      home: ready ? null : FirebaseSetupNeeded(error: firebaseError),
    ),
  ));
}

/// Shown only during development, before `flutterfire configure` has been run.
/// The outage alarm still works on this screen.
class FirebaseSetupNeeded extends StatelessWidget {
  const FirebaseSetupNeeded({super.key, required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text(
              'Firebase is not configured yet.\n\nRun `flutterfire configure` '
              '(see README.md), then restart the app.\n\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
