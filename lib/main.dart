import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/alarm_service.dart';
import 'services/auth_service.dart';
import 'services/history_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsService.load();

  // The alarm engine works even if Firebase isn't configured or reachable.
  final alarm = AlarmService(settings);
  await alarm.init();

  Object? firebaseError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    firebaseError = e;
  }

  if (firebaseError != null) {
    runApp(FirebaseSetupNeeded(error: firebaseError));
    return;
  }

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: alarm),
      ChangeNotifierProvider(create: (_) => AuthService()),
      Provider(create: (_) => HistoryService()),
    ],
    child: const BatteryLabApp(),
  ));
}

/// Shown only during development, before `flutterfire configure` has been run.
class FirebaseSetupNeeded extends StatelessWidget {
  const FirebaseSetupNeeded({super.key, required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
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
        ),
      );
}
