import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// User preferences: theme and alarm behaviour. Persisted locally on the device
/// (alarm settings are per-device on purpose — each phone has its own speaker/volume).
class SettingsService extends ChangeNotifier {
  SettingsService._(this._prefs);
  final SharedPreferences _prefs;

  static Future<SettingsService> load() async =>
      SettingsService._(await SharedPreferences.getInstance());

  ThemeMode get themeMode => ThemeMode.values.byName(_prefs.getString('themeMode') ?? 'system');
  set themeMode(ThemeMode v) => _set(() => _prefs.setString('themeMode', v.name));

  bool get monitoringEnabled => _prefs.getBool('monitoringEnabled') ?? true;
  set monitoringEnabled(bool v) => _set(() => _prefs.setBool('monitoringEnabled', v));

  String get soundId => AlarmSound.byId(_prefs.getString('soundId') ?? '').id;
  set soundId(String v) => _set(() => _prefs.setString('soundId', v));

  /// 0.0 – 1.0 of the device's maximum alarm volume.
  double get volume => _prefs.getDouble('volume') ?? 1.0;
  set volume(double v) => _set(() => _prefs.setDouble('volume', v.clamp(0.1, 1.0)));

  /// Minutes to ring before auto-silencing. 0 = ring until switched off.
  int get ringMinutes => _prefs.getInt('ringMinutes') ?? 0;
  set ringMinutes(int v) => _set(() => _prefs.setInt('ringMinutes', v));

  bool get vibrate => _prefs.getBool('vibrate') ?? true;
  set vibrate(bool v) => _set(() => _prefs.setBool('vibrate', v));

  /// Only react to notifications posted by GoodWe apps (recommended).
  bool get onlyGoodWe => _prefs.getBool('onlyGoodWe') ?? true;
  set onlyGoodWe(bool v) => _set(() => _prefs.setBool('onlyGoodWe', v));

  Map<String, Object> toNative() => {
        'enabled': monitoringEnabled,
        'sound': soundId,
        'volume': volume,
        'ringMinutes': ringMinutes,
        'vibrate': vibrate,
        'onlyGoodWe': onlyGoodWe,
        'title': AlarmText.title,
        'body': AlarmText.body,
      };

  void _set(Future<bool> Function() write) {
    write();
    notifyListeners();
  }
}
