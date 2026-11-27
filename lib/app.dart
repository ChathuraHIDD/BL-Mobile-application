import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'models/alert_event.dart';
import 'screens/alarm/alarm_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_shell.dart';
import 'screens/splash_screen.dart';
import 'services/alarm_service.dart';
import 'services/auth_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

class BatteryLabApp extends StatefulWidget {
  const BatteryLabApp({super.key, this.home});

  /// Overrides the normal splash → login flow (used when Firebase isn't configured).
  final Widget? home;

  @override
  State<BatteryLabApp> createState() => _BatteryLabAppState();
}

class _BatteryLabAppState extends State<BatteryLabApp> {
  StreamSubscription<AlertEvent>? _alarmSub;
  bool _alarmScreenOpen = false;

  @override
  void initState() {
    super.initState();
    final alarm = context.read<AlarmService>();
    _alarmSub = alarm.alarms.listen(_showAlarm);
    if (alarm.activeAlarm != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showAlarm(alarm.activeAlarm!));
    }
  }

  /// The alarm screen goes on top of everything, signed in or not.
  Future<void> _showAlarm(AlertEvent e) async {
    if (_alarmScreenOpen) return;
    final nav = navigatorKey.currentState;
    if (nav == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showAlarm(e));
      return;
    }
    _alarmScreenOpen = true;
    await nav.push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => AlarmScreen(event: e)));
    _alarmScreenOpen = false;
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsService, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      title: AppConfig.appName,
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: widget.home ?? const SplashScreen(next: AuthGate()),
    );
  }
}

/// Shows the login flow or the main app depending on auth state.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.initialised) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.user == null ? const LoginScreen() : const HomeShell();
  }
}
