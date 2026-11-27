import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../config.dart';
import '../models/alert_event.dart';
import 'settings_service.dart';

/// Status of the Android permissions the outage alarm depends on.
class AlarmReadiness {
  final bool notificationAccess;
  final bool notificationsAllowed;
  final bool fullScreenAllowed;
  final bool batteryUnrestricted;

  const AlarmReadiness({
    this.notificationAccess = false,
    this.notificationsAllowed = false,
    this.fullScreenAllowed = false,
    this.batteryUnrestricted = false,
  });

  bool get allGood =>
      notificationAccess && notificationsAllowed && fullScreenAllowed && batteryUnrestricted;
}

/// Bridge to the native Android alarm engine (see android/.../alarm/).
///
/// On Android a NotificationListenerService watches for GoodWe "Grid Power Outage"
/// notifications and rings a looping alarm on the ALARM audio stream, with a
/// full-screen notification that wakes the screen and shows over the lock screen.
/// On iOS/macOS reading other apps' notifications is not permitted by Apple, so
/// detection is unavailable there (history and account features still work).
class AlarmService extends ChangeNotifier with WidgetsBindingObserver {
  AlarmService(this._settings);

  static const _channel = MethodChannel('com.batterylab/alarm');
  final SettingsService _settings;
  final AudioPlayer _preview = AudioPlayer();

  final _alarmController = StreamController<AlertEvent>.broadcast();
  final _seenAlarmIds = <String>{};

  AlarmReadiness readiness = const AlarmReadiness();
  AlertEvent? activeAlarm;
  bool previewing = false;

  /// Fires when an alarm starts ringing (or the app is opened by one).
  Stream<AlertEvent> get alarms => _alarmController.stream;

  /// Fires when new history entries are waiting to be saved.
  final ValueNotifier<int> pendingTick = ValueNotifier(0);

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_pushSettings);
    if (!isSupported) return;
    _channel.setMethodCallHandler(_onNativeCall);
    await _pushSettings();
    await refreshReadiness();
    final active = await _channel.invokeMethod<Map>('getActiveAlarm');
    if (active != null) _handleAlarm(AlertEvent.fromNative(active));
  }

  Future<dynamic> _onNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onAlarm':
        _handleAlarm(AlertEvent.fromNative(call.arguments as Map));
      case 'onAlarmStopped':
        activeAlarm = null;
        notifyListeners();
        pendingTick.value++;
    }
  }

  void _handleAlarm(AlertEvent e) {
    pendingTick.value++;
    if (_seenAlarmIds.contains(e.id) && activeAlarm?.id == e.id) return;
    _seenAlarmIds.add(e.id);
    activeAlarm = e;
    notifyListeners();
    _alarmController.add(e);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && isSupported) {
      refreshReadiness();
      pendingTick.value++;
      _channel.invokeMethod<Map>('getActiveAlarm').then((m) {
        if (m != null) {
          _handleAlarm(AlertEvent.fromNative(m));
        } else if (activeAlarm != null) {
          activeAlarm = null;
          notifyListeners();
        }
      });
    }
  }

  Future<void> _pushSettings() async {
    if (!isSupported) return;
    await _channel.invokeMethod('updateSettings', _settings.toNative());
  }

  Future<void> refreshReadiness() async {
    if (!isSupported) return;
    final m = await _channel.invokeMapMethod<String, dynamic>('getReadiness') ?? {};
    readiness = AlarmReadiness(
      notificationAccess: m['notificationAccess'] == true,
      notificationsAllowed: m['notificationsAllowed'] == true,
      fullScreenAllowed: m['fullScreenAllowed'] == true,
      batteryUnrestricted: m['batteryUnrestricted'] == true,
    );
    notifyListeners();
  }

  Future<void> openNotificationAccess() => _channel.invokeMethod('openNotificationAccess');
  Future<void> requestNotifications() => _channel.invokeMethod('requestNotifications');
  Future<void> openFullScreenSettings() => _channel.invokeMethod('openFullScreenSettings');
  Future<void> requestBatteryUnrestricted() => _channel.invokeMethod('requestBatteryUnrestricted');

  /// Rings the real alarm exactly as an outage would (marked as a test in history).
  Future<void> testAlarm({Duration delay = Duration.zero}) =>
      _channel.invokeMethod('testAlarm', {'delayMs': delay.inMilliseconds});

  Future<void> stopAlarm() async {
    if (isSupported) await _channel.invokeMethod('stopAlarm');
    activeAlarm = null;
    notifyListeners();
    pendingTick.value++;
  }

  /// Returns and clears alarm events recorded natively (they may have fired while
  /// the app was closed). Callers persist them to Firestore.
  Future<List<AlertEvent>> takePendingEvents() async {
    if (!isSupported) return const [];
    final list = await _channel.invokeListMethod<Map>('takePendingEvents') ?? const [];
    return list.map(AlertEvent.fromNative).toList();
  }

  /// Plays the selected tone at the selected volume for a few seconds.
  Future<void> previewSound([String? soundId]) async {
    await _preview.stop();
    previewing = true;
    notifyListeners();
    await _preview.play(
      AssetSource(AlarmSound.byId(soundId ?? _settings.soundId).assetPath),
      volume: _settings.volume,
    );
    Future.delayed(const Duration(seconds: 4), stopPreview);
  }

  Future<void> stopPreview() async {
    await _preview.stop();
    previewing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_pushSettings);
    _preview.dispose();
    _alarmController.close();
    super.dispose();
  }
}
