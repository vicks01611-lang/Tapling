# From Simulator to iPhone to App Store

Steps marked **(user)** need the user's Apple ID, payment or a click in Xcode / App Store Connect. Explain them;
do not do them.

## 1. Identity
- **Display name** (under the icon): `CFBundleDisplayName` in `ios/Runner/Info.plist` (the script sets it).
- **Bundle identifier**: unique worldwide, reverse-domain, e.g. `com.yourname.waterbuddy`. Set in Xcode >
  Runner target > Signing & Capabilities, or replace `PRODUCT_BUNDLE_IDENTIFIER` in
  `ios/Runner.xcodeproj/project.pbxproj` (three build configurations; leave the `.RunnerTests` ones matching).
  `com.example.*` cannot be published.
- **Version**: `version: 1.0.0+1` in `pubspec.yaml` = marketing version 1.0.0, build number 1. Every upload
  needs a higher build number.
- **Minimum iOS**: 15.0, set by `new_app.sh` (`IPHONEOS_DEPLOYMENT_TARGET`, and `platform :ios` in
  `ios/Podfile` if present). Xcode 27 rejects lower values. Raise only if a package requires it.

## 2. App icon
1. Make a 1024 x 1024 PNG, no transparency, no rounded corners: `assets/icon/icon.png`.
2. `flutter pub add dev:flutter_launcher_icons`
3. Add to `pubspec.yaml`:
   ```yaml
   flutter_launcher_icons:
     ios: true
     android: false
     image_path: assets/icon/icon.png
     remove_alpha_ios: true
   ```
4. `dart run flutter_launcher_icons`, then rebuild.

## 3. Run on the user's own iPhone (free)
1. **(user)** Xcode > Settings > Accounts: add their Apple ID.
2. **(user)** `open ios/Runner.xcworkspace`; Runner target > Signing & Capabilities > Automatically manage
   signing, Team = their Personal Team. Change the bundle id if Xcode says it is taken.
3. **(user)** Connect the iPhone, trust the Mac, turn on Developer Mode (Settings > Privacy & Security), and on
   first launch trust the developer (Settings > General > VPN & Device Management).
4. `flutter run --release -d <device id>` (`flutter devices` lists it), or Run in Xcode.
Free-team apps stop opening after 7 days; run again to renew.

## 4. TestFlight and the App Store (paid Apple Developer Program)
1. **(user)** Join the Apple Developer Program.
2. **(user)** App Store Connect > My Apps > + New App: name, bundle id, SKU, primary language.
3. Choose the paid team in Signing & Capabilities.
4. Build: `flutter build ipa --release` produces `build/ios/ipa/*.ipa` and an archive in
   `build/ios/archive/Runner.xcarchive`.
5. **(user)** Upload: open the archive in Xcode Organizer > Distribute App > App Store Connect, or drag the
   `.ipa` into the Transporter app.
6. **(user)** TestFlight: add testers once the build finishes processing.
7. **(user)** Submit for review with screenshots, description, keywords, support URL, privacy policy URL,
   privacy "nutrition label" answers, age rating.

## 5. Before submitting (review checklist)
- Every `NS...UsageDescription` explains the specific reason; no unused permission keys.
- No placeholder text, broken buttons, "beta" or "test" wording; works offline or explains why not.
- If the app has accounts: sign in with Apple when offering other social logins, and in-app account deletion.
- Privacy manifest: Flutter and most plugins ship their own `PrivacyInfo.xcprivacy`. If the app's own code uses
  "required reason" APIs (e.g. `UserDefaults` via shared_preferences is covered by the plugin), check Xcode's
  privacy report (Organizer > archive > Generate Privacy Report).
- Screenshots: 6.9" iPhone size is required (take them on an iPhone 16/17 Pro Max Simulator:
  `xcrun simctl io booted screenshot shot.png`). iPad screenshots only if iPad is supported.
- iPhone only? In Xcode > Runner > General > Supported Destinations, remove iPad, or set
  `TARGETED_DEVICE_FAMILY = 1` in the project; otherwise the app must also look right on iPad.
- Export compliance: if the app only uses HTTPS, add `ITSAppUsesNonExemptEncryption` = false to Info.plist to
  skip the question on every upload.
