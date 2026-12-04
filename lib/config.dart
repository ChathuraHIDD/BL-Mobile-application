/// App-wide constants. Edit these to match your hosting and support details.
class AppConfig {
  static const appName = 'BatteryLab';
  static const tagline = 'Stationary Power Systems';

  /// Firebase Hosting site (see /hosting). Replace with your custom domain once connected.
  static const websiteUrl = 'https://batterylab-app.web.app';
  static const privacyPolicyUrl = '$websiteUrl/privacy.html';
  static const termsUrl = '$websiteUrl/terms.html';
  static const supportEmail = 'support@batterylab.lk';

  /// Phone numbers are stored as e.g. "p94771234567@phone.batterylab.app" so that
  /// phone users can sign in with a password. This address never receives mail.
  static const phoneEmailDomain = 'phone.batterylab.app';
  static const defaultCountryCode = '+94';

  /// Phone sign-up sends SMS codes, which needs Firebase's paid Blaze plan.
  /// Keep this false on the free Spark plan; set true after upgrading and enabling Phone sign-in.
  static const phoneSignInEnabled = false;
}

class AlarmText {
  static const title = 'Grid Power Outage Detected';
  static const headline = 'Your system is now running on battery backup';
  static const body =
      'Please switch off all non-essential appliances immediately — air conditioners, '
      'water heaters, irons, ovens, water pumps and washing machines — to preserve battery '
      'capacity for your essential loads until grid power is restored.';
}

class AlarmSound {
  final String id;
  final String label;
  final String description;
  const AlarmSound(this.id, this.label, this.description);

  String get assetPath => 'sounds/$id.wav';

  static const all = <AlarmSound>[
    AlarmSound('alarm_siren', 'Siren', 'Rising and falling emergency wail'),
    AlarmSound('alarm_emergency', 'Emergency', 'Fast two-tone hi-lo alert'),
    AlarmSound('alarm_beacon', 'Beacon', 'Urgent triple beep'),
    AlarmSound('alarm_klaxon', 'Klaxon', 'Harsh industrial horn'),
  ];

  static AlarmSound byId(String id) =>
      all.firstWhere((s) => s.id == id, orElse: () => all.first);
}
