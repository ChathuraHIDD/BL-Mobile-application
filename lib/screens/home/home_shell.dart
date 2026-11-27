import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/alarm_service.dart';
import '../../services/auth_service.dart';
import '../../services/history_service.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'dashboard_screen.dart';

/// Main navigation. Bottom bar on phones, side rail on tablets / Mac.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final AlarmService _alarm = context.read<AlarmService>();
  bool _syncing = false;

  static const _destinations = [
    (Icons.shield_outlined, Icons.shield_rounded, 'Home'),
    (Icons.history_outlined, Icons.history_rounded, 'History'),
    (Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    _alarm.pendingTick.addListener(_syncHistory);
    _syncHistory();
  }

  /// Moves alarm events recorded by the native engine into the user's cloud history.
  Future<void> _syncHistory() async {
    if (_syncing) return;
    final uid = context.read<AuthService>().user?.uid;
    if (uid == null) return;
    _syncing = true;
    try {
      final events = await _alarm.takePendingEvents();
      if (events.isNotEmpty && mounted) {
        await context.read<HistoryService>().saveAll(uid, events);
      }
    } catch (_) {
      // Firestore queues writes offline; anything else is retried on next tick.
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _alarm.pendingTick.removeListener(_syncHistory);
    super.dispose();
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onOpenHistory: () => _go(1), onOpenSettings: () => _go(2)),
      const HistoryScreen(),
      const SettingsScreen(),
      const ProfileScreen(),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final body = IndexedStack(index: _index, children: pages);

    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: _go,
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Image.asset('assets/branding/splash_mark.png', width: 44),
            ),
            destinations: [
              for (final d in _destinations)
                NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
        ],
      ),
    );
  }
}
