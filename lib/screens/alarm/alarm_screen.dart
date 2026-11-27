import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../models/alert_event.dart';
import '../../services/alarm_service.dart';
import '../../theme/app_theme.dart';

/// Full-screen, unmissable outage alarm. Can only be left by stopping the alarm.
class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key, required this.event});
  final AlertEvent event;
  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> with SingleTickerProviderStateMixin {
  late final _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  late final AlarmService _alarm = context.read<AlarmService>();

  @override
  void initState() {
    super.initState();
    _alarm.addListener(_closeIfStoppedElsewhere);
  }

  /// Alarm stopped from the notification's Stop button or auto-timeout.
  void _closeIfStoppedElsewhere() {
    if (_alarm.activeAlarm == null && mounted) Navigator.of(context).maybePop();
  }

  Future<void> _stop() async {
    HapticFeedback.heavyImpact();
    _alarm.removeListener(_closeIfStoppedElsewhere);
    await _alarm.stopAlarm();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _alarm.removeListener(_closeIfStoppedElsewhere);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return PopScope(
      canPop: _alarm.activeAlarm == null,
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(const Color(0xFFB71C1C), Brand.red, _pulse.value)!,
                  Color.lerp(Brand.orange, const Color(0xFFD84315), _pulse.value)!,
                ],
              ),
            ),
            child: child,
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  child: Column(children: [
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        e.isTest ? 'TEST ALARM' : 'URGENT • ${DateFormat('h:mm a').format(e.receivedAt)}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1.6),
                      ),
                    ),
                    const Spacer(),
                    ScaleTransition(
                      scale: Tween(begin: .92, end: 1.08).animate(_pulse),
                      child: Container(
                        padding: const EdgeInsets.all(26),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.power_off_rounded, size: 84, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      AlarmText.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, height: 1.15),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      AlarmText.headline,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        AlarmText.body,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 16, height: 1.45),
                      ),
                    ),
                    if (e.message.isNotEmpty && !e.isTest) ...[
                      const SizedBox(height: 12),
                      Text('${e.sourceLabel}: ${e.message}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 13)),
                    ],
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 68,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Brand.red,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1),
                        ),
                        icon: const Icon(Icons.alarm_off_rounded, size: 28),
                        label: const Text('STOP ALARM'),
                        onPressed: _stop,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
