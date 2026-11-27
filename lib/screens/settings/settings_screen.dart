import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config.dart';
import '../../services/alarm_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final alarm = context.watch<AlarmService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        ResponsiveBody(
          maxWidth: 720,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Appearance'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded)),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_rounded)),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_rounded)),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) => s.themeMode = v.first,
                ),
              ),
            ),

            const SectionTitle('Outage alarm'),
            if (!AlarmService.isSupported)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('Detection runs on Android'),
                    subtitle: const Text(
                        'Apple doesn\'t let apps read other apps\' notifications, so automatic GoodWe outage '
                        'detection is available on Android devices. You can still preview sounds here.'),
                  ),
                ),
              ),
            Card(
              child: Column(children: [
                if (AlarmService.isSupported) ...[
                  SwitchListTile(
                    value: s.monitoringEnabled,
                    onChanged: (v) => s.monitoringEnabled = v,
                    title: const Text('Grid outage alarm', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Ring when GoodWe reports "Fault – Grid Power Outage"'),
                  ),
                  const Divider(height: 1),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Row(children: [
                    const Icon(Icons.volume_up_rounded),
                    const SizedBox(width: 12),
                    const Text('Alarm volume', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('${(s.volume * 100).round()}%'),
                  ]),
                ),
                Slider(
                  value: s.volume,
                  min: 0.1,
                  max: 1.0,
                  divisions: 9,
                  label: '${(s.volume * 100).round()}%',
                  onChanged: (v) => s.volume = v,
                  onChangeEnd: (_) => alarm.previewSound(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    'The alarm plays on your phone\'s alarm channel, so it sounds even in silent mode.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const Divider(height: 1),
                RadioGroup<String>(
                  groupValue: s.soundId,
                  onChanged: (v) {
                    if (v == null) return;
                    s.soundId = v;
                    alarm.previewSound(v);
                  },
                  child: Column(children: [
                    for (final snd in AlarmSound.all)
                      RadioListTile<String>(
                        value: snd.id,
                        title: Text(snd.label),
                        subtitle: Text(snd.description),
                        secondary: IconButton(
                          tooltip: 'Preview',
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          onPressed: () => alarm.previewSound(snd.id),
                        ),
                      ),
                  ]),
                ),
                if (alarm.previewing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextButton.icon(
                      onPressed: alarm.stopPreview,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop preview'),
                    ),
                  ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Ring for'),
                  trailing: DropdownButton<int>(
                    value: s.ringMinutes,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Until I stop it')),
                      DropdownMenuItem(value: 1, child: Text('1 minute')),
                      DropdownMenuItem(value: 3, child: Text('3 minutes')),
                      DropdownMenuItem(value: 5, child: Text('5 minutes')),
                      DropdownMenuItem(value: 10, child: Text('10 minutes')),
                    ],
                    onChanged: (v) => s.ringMinutes = v ?? 0,
                  ),
                ),
                if (AlarmService.isSupported) ...[
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.vibration_rounded),
                    value: s.vibrate,
                    onChanged: (v) => s.vibrate = v,
                    title: const Text('Vibrate'),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.filter_alt_outlined),
                    value: s.onlyGoodWe,
                    onChanged: (v) => s.onlyGoodWe = v,
                    title: const Text('Only GoodWe apps'),
                    subtitle: const Text('Ignore outage messages from other apps'),
                  ),
                ],
              ]),
            ),
            if (AlarmService.isSupported) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Brand.red),
                icon: const Icon(Icons.campaign_rounded),
                label: const Text('Test alarm now'),
                onPressed: () => alarm.testAlarm(),
              ),
            ],

            const SectionTitle('About'),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy policy'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(Uri.parse(AppConfig.privacyPolicyUrl)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of use'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.support_agent_rounded),
                  title: const Text('Contact support'),
                  subtitle: const Text(AppConfig.supportEmail),
                  onTap: () => launchUrl(Uri.parse('mailto:${AppConfig.supportEmail}')),
                ),
                const Divider(height: 1),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (_, snap) => ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('Version'),
                    trailing: Text(snap.hasData ? '${snap.data!.version} (${snap.data!.buildNumber})' : ''),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
