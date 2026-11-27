# BatteryLab — Grid Outage Alarm

Flutter app (Android, iPhone, iPad, Mac) that turns the GoodWe SEMS
**"Fault – Grid Power Outage"** notification into a loud, full-screen alarm, so
people can switch off heavy appliances before the battery runs down.

| Feature | Android | iPhone / iPad / Mac |
|---|---|---|
| Automatic outage detection + alarm | ✅ | ❌ (Apple doesn't let apps read other apps' notifications) |
| Sign up / sign in (email or phone + password) | ✅ | ✅ (phone sign-*up* needs iPhone/iPad, not Mac) |
| Notification history (cloud-synced) | ✅ | ✅ |
| Profile, change password, delete account, logout | ✅ | ✅ |
| Light / dark / system theme, branded splash + icon | ✅ | ✅ |

## How the alarm works (Android)

`android/app/src/main/kotlin/com/batterylab/power_alert/alarm/`

1. **OutageListenerService**: a `NotificationListenerService` that reads incoming
   notifications. If a notification comes from a GoodWe app (package name contains
   `goodwe`, `sems` or `solargo`) and contains an outage phrase ("grid power outage",
   "utility loss", "grid lost"…), the alarm starts. Messages that say the power is
   restored, recovered or cleared are ignored.
2. **AlarmPlayer**: loops the chosen sound on the **alarm audio stream**, so it plays
   in silent mode. It sets the alarm volume to the user's level (and restores it
   afterwards), vibrates, and holds a wake lock.
3. **AlarmNotification / AlarmForegroundService**: a full-screen notification that
   wakes the screen, opens the alarm screen over the lock screen, and has a STOP button.
4. **AlarmStore**: saves every event on the phone until the app uploads it to the
   user's history, so nothing is lost if the alarm fires while the app is closed or offline.

The app keeps ringing until someone presses STOP, unless "Ring for" is set to a time limit.

**Testing on a device:** Home tab → *Test alarm (rings in 5 seconds)*, then lock the phone.

> ⚠️ Check the GoodWe package name on a real phone with the SEMS app:
> `adb shell cmd notification list | grep -i -E "goodwe|sems"`. If it doesn't
> contain `goodwe`, `sems` or `solargo`, add it to `OutageMatcher.goodWePackages`.

### Phone settings users must allow
The Home tab shows a checklist with an **Allow** button for each:
- **Notification access**: lets the app read GoodWe notifications.
- **Notifications**: Android 13+.
- **Full-screen alerts**: Android 14+.
- **Unrestricted battery**: stops the phone putting the app to sleep.

Xiaomi, Oppo, Vivo, Huawei and Samsung phones may also need "Autostart" turned on.

## Project layout

```
lib/
  config.dart              URLs, support email, alarm text, sound list
  theme/app_theme.dart     brand colours, light + dark themes
  services/                auth, alarm bridge, history (Firestore), settings
  screens/                 splash, auth/, home/, history/, settings/, profile/, alarm/
assets/branding/           logos, app icon, splash images (+ source_logo.jpg)
assets/sounds/             alarm tones (also copied to android/.../res/raw)
tool/                      scripts that regenerate the icons, logos and sounds
hosting/public/            website: home page, privacy, terms, delete-account
firestore.rules            each user can only read and write their own data
```

## 1. One-time setup

```bash
# Flutter is installed via Homebrew. Finish Xcode setup for iOS / Mac builds:
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch

flutter pub get
npm install -g firebase-tools
dart pub global activate flutterfire_cli
```

## 2. Firebase (sign-in, history, hosting)

1. Create a project at https://console.firebase.google.com (e.g. `batterylab-app`).
2. In **Authentication › Sign-in method**, enable **Email/Password** and **Phone**.
   Phone sign-up sends SMS codes, which requires the Blaze (pay-as-you-go) plan.
3. Create a **Firestore Database** in production mode, in a region near your users
   (e.g. `asia-south1`).
4. Connect the app. This creates `lib/firebase_options.dart`, which replaces the placeholder:
   ```bash
   firebase login
   flutterfire configure --project=<your-project-id> --platforms=android,ios,macos
   ```
5. **Phone sign-up on Android**: add your SHA-1 and SHA-256 fingerprints in
   Project settings › Android app (`cd android && ./gradlew signingReport`). Add the
   **Play App Signing** fingerprints as well after your first Play upload.
6. **Phone sign-up on iOS**: upload an APNs key in Project settings › Cloud Messaging.
   Then add the `REVERSED_CLIENT_ID` from `ios/Runner/GoogleService-Info.plist` as a
   URL scheme in Xcode (Runner › Info › URL Types).
7. Deploy the database rules and the website:
   ```bash
   firebase use <your-project-id>
   firebase deploy --only firestore:rules,hosting
   ```
   If your site address isn't `https://batterylab-app.web.app`, update `websiteUrl`
   and `supportEmail` in `lib/config.dart`.

## 3. Run

```bash
flutter run                # connected phone / emulator
flutter run -d macos       # Mac
```

## 4. Release to Google Play

```bash
keytool -genkey -v -keystore ~/batterylab-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Create `android/key.properties`. It is gitignored; never commit it.
```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/Users/<you>/batterylab-upload.jks
```
```bash
flutter build appbundle --release   # → build/app/outputs/bundle/release/app-release.aab
```
In Play Console:
- **App content › Permissions declarations**:
  - *Full-screen intent*: choose "Alarm".
  - *Foreground service (media playback)*: "Plays the outage alarm sound".
  - *Battery optimisation exemption*: say the alarm must fire immediately.
- **Data safety**: name, email, phone, and app activity (alert history), all stored
  with Firebase, not shared, deletable.
- **Account deletion URL**: `https://<your-site>/delete-account`.
- **Privacy policy URL**: `https://<your-site>/privacy`.
- In the description, explain that notification access is used only to detect
  GoodWe grid-outage alerts.

## 5. Release to the App Store (iPhone, iPad, Mac)

1. Open `ios/Runner.xcworkspace` in Xcode → Runner → Signing & Capabilities → choose
   your Team. Bundle ID: `com.batterylab.powerAlert`.
2. For Mac, do the same in `macos/Runner.xcworkspace`. Keychain Sharing is already in
   the entitlements; Firebase Auth needs it.
3. Build and upload:
   ```bash
   flutter build ipa --release
   flutter build macos --release
   ```
   Upload with Xcode › Organizer or Transporter.
4. App Store review notes: explain that outage detection is Android-only and that on
   Apple devices the app gives account access and the synced alert history. Provide a
   demo login for the reviewer.

## Regenerating assets

```bash
python3 tool/generate_brand_logos.py assets/branding/source_logo.jpg assets/branding
python3 tool/generate_brand_icons.py assets/branding/source_logo.jpg assets/branding
python3 tool/generate_alarm_sounds.py
dart run flutter_launcher_icons && dart run flutter_native_splash:create
```

## Possible next step: iPhone outage alerts

iPhones can't read GoodWe notifications. The way to support them is a Cloud Function
that checks each user's GoodWe SEMS account every minute or so. On an outage it sends
a push notification with a custom alarm sound. To break through silent mode, that push
needs Apple's **Critical Alerts** entitlement, which you have to apply for.
