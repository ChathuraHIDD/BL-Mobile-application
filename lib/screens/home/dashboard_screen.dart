import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/alert_event.dart';
import '../../services/alarm_service.dart';
import '../../services/auth_service.dart';
import '../../services/history_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenHistory, required this.onOpenSettings});
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final alarm = context.watch<AlarmService>();
    final settings = context.watch<SettingsService>();
    final name = auth.profile?.displayName.split(' ').first ?? '';
    final hour = DateTime.now().hour;
    final greet = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: const BrandLogo(width: 150),
      ),
      body: RefreshIndicator(
        onRefresh: alarm.refreshReadiness,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            ResponsiveBody(
              maxWidth: 720,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 4),
                Text(name.isEmpty ? greet : '$greet, $name',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                _StatusCard(alarm: alarm, settings: settings),
                if (AlarmService.isSupported) ...[
                  const SectionTitle('Alarm setup'),
                  _SetupChecklist(alarm: alarm),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.campaign_outlined),
                    label: const Text('Test alarm (rings in 5 seconds)'),
                    onPressed: () {
                      alarm.testAlarm(delay: const Duration(seconds: 5));
                      showSnack(context, 'Test alarm in 5 seconds — lock your phone to try it.');
                    },
                  ),
                ],
                const SectionTitle('Latest alert'),
                _LatestAlert(uid: auth.user!.uid, onOpenHistory: onOpenHistory),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.alarm, required this.settings});
  final AlarmService alarm;
  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    final String title;
    final String subtitle;
    final Gradient gradient;
    final IconData icon;

    if (!AlarmService.isSupported) {
      title = 'Alert history';
      subtitle = 'Automatic outage detection runs on Android phones and tablets. '
          'Your alert history syncs here across all your devices.';
      gradient = const LinearGradient(colors: [Color(0xFF3A3F4B), Color(0xFF22252C)]);
      icon = Icons.devices_rounded;
    } else if (!settings.monitoringEnabled) {
      title = 'Alarm paused';
      subtitle = 'You won\'t be alerted about grid outages. Turn monitoring on in Settings.';
      gradient = const LinearGradient(colors: [Color(0xFF6B7280), Color(0xFF4B5563)]);
      icon = Icons.notifications_paused_rounded;
    } else if (!alarm.readiness.allGood) {
      title = 'Action needed';
      subtitle = 'Finish the setup below so the alarm can wake you when the grid fails.';
      gradient = const LinearGradient(colors: [Brand.orange, Brand.red]);
      icon = Icons.warning_amber_rounded;
    } else {
      title = 'Outage alarm armed';
      subtitle = 'Watching GoodWe notifications. You\'ll hear a loud alarm the moment grid power fails.';
      gradient = const LinearGradient(colors: [Color(0xFF2E9E5B), Color(0xFF1F7A45)]);
      icon = Icons.verified_user_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 34),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: .92), height: 1.35)),
          ]),
        ),
      ]),
    );
  }
}

class _SetupChecklist extends StatelessWidget {
  const _SetupChecklist({required this.alarm});
  final AlarmService alarm;

  @override
  Widget build(BuildContext context) {
    final r = alarm.readiness;
    return Card(
      child: Column(children: [
        _CheckTile(
          done: r.notificationAccess,
          title: 'Read GoodWe notifications',
          subtitle: 'Lets BatteryLab spot "Grid Power Outage" alerts from the GoodWe SEMS app.',
          action: alarm.openNotificationAccess,
        ),
        const Divider(height: 1),
        _CheckTile(
          done: r.notificationsAllowed,
          title: 'Allow notifications',
          subtitle: 'Needed to show the alarm.',
          action: alarm.requestNotifications,
        ),
        const Divider(height: 1),
        _CheckTile(
          done: r.fullScreenAllowed,
          title: 'Full-screen alerts',
          subtitle: 'Wakes the screen and shows the alarm over the lock screen.',
          action: alarm.openFullScreenSettings,
        ),
        const Divider(height: 1),
        _CheckTile(
          done: r.batteryUnrestricted,
          title: 'Run in background',
          subtitle: 'Stops the phone from putting the alarm to sleep.',
          action: alarm.requestBatteryUnrestricted,
        ),
      ]),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({required this.done, required this.title, required this.subtitle, required this.action});
  final bool done;
  final String title;
  final String subtitle;
  final Future<void> Function() action;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: done ? Brand.success : Brand.orange, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: done
            ? null
            : FilledButton.tonal(
                // The theme's buttons are full-width, which can't be laid out inside a ListTile.
                style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
                onPressed: action,
                child: const Text('Allow'),
              ),
      );
}

class _LatestAlert extends StatelessWidget {
  const _LatestAlert({required this.uid, required this.onOpenHistory});
  final String uid;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<AlertEvent>>(
        stream: context.read<HistoryService>().watch(uid, limit: 1),
        builder: (context, snap) {
          final e = (snap.data ?? const []).firstOrNull;
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: (e == null ? Brand.success : Brand.red).withValues(alpha: .14),
                child: Icon(e == null ? Icons.wb_sunny_rounded : Icons.power_off_rounded,
                    color: e == null ? Brand.success : Brand.red),
              ),
              title: Text(e == null ? 'No outages recorded' : e.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(e == null
                  ? 'Alerts will appear here.'
                  : DateFormat('EEE, d MMM yyyy • h:mm a').format(e.receivedAt)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: onOpenHistory,
            ),
          );
        },
      );
}
