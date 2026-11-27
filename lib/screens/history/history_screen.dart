import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/alert_event.dart';
import '../../services/auth_service.dart';
import '../../services/history_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _clearAll(BuildContext context, String uid) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear all history?'),
        content: const Text('This permanently deletes every alert in your history.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<HistoryService>().clearAll(uid);
      if (context.mounted) showSnack(context, 'History cleared');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthService>().user!.uid;
    final history = context.read<HistoryService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification history'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => _clearAll(context, uid),
            itemBuilder: (_) => const [PopupMenuItem(value: 'clear', child: Text('Clear all'))],
          ),
        ],
      ),
      body: StreamBuilder<List<AlertEvent>>(
        stream: history.watch(uid),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Couldn\'t load history. Check your connection.'));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          if (items.isEmpty) return const _Empty();

          // Group by day.
          final rows = <Object>[];
          String? lastDay;
          for (final e in items) {
            final day = _dayLabel(e.receivedAt);
            if (day != lastDay) {
              rows.add(day);
              lastDay = day;
            }
            rows.add(e);
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final r = rows[i];
              if (r is String) return ResponsiveBody(maxWidth: 720, child: SectionTitle(r));
              final e = r as AlertEvent;
              return ResponsiveBody(
                maxWidth: 720,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Dismissible(
                    key: ValueKey(e.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                    ),
                    onDismissed: (_) => history.delete(uid, e.id),
                    child: _AlertTile(event: e),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(d.year, d.month, d.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEEE, d MMMM yyyy').format(d);
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.event});
  final AlertEvent event;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final color = e.isTest ? Brand.amber : Brand.red;
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: .6);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: .14),
            child: Icon(e.isTest ? Icons.campaign_rounded : Icons.power_off_rounded, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                ),
                Text(DateFormat('h:mm a').format(e.receivedAt), style: TextStyle(color: muted, fontSize: 13)),
              ]),
              if (e.message.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(e.message, maxLines: 3, overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                _Chip(icon: Icons.apps_rounded, text: e.sourceLabel),
                if (e.acknowledgedAt != null)
                  _Chip(
                    icon: Icons.check_rounded,
                    text: 'Stopped ${DateFormat('h:mm a').format(e.acknowledgedAt!)}',
                    color: Brand.success,
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: .65);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: .10), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(fontSize: 12.5, color: c, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.wb_sunny_rounded, size: 64, color: Brand.amber.withValues(alpha: .8)),
            const SizedBox(height: 16),
            Text('No alerts yet', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Every grid outage alarm will be listed here.', textAlign: TextAlign.center),
          ]),
        ),
      );
}
