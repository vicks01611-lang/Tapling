# {{APP_NAME}}

{{APP_DESCRIPTION}}

An iPhone app built with Flutter. See `APP_SPEC.md` for what it does.

## Run it

You need a Mac with Xcode and Flutter installed (`flutter doctor` should show no problems for iOS).

```bash
flutter pub get
open -a Simulator
flutter run
```

## Check it

```bash
flutter analyze
flutter test
flutter build ios --simulator --debug
```

## Put it on your own iPhone

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select **Runner** > **Signing & Capabilities**, tick **Automatically manage signing**, choose your Team
   (a free Apple ID works for your own phone; apps signed that way expire after 7 days).
3. Plug in the iPhone, pick it as the run destination, and press Run. Or, from the terminal:
   `flutter run --release`.

Bundle identifier: `{{BUNDLE_ID}}`. Change it in Xcode before publishing if you need a different one.

## Publish to the App Store

Build an archive with `flutter build ipa`, then upload it with Xcode's Organizer or the Transporter app. You
need a paid Apple Developer Program membership. Add an app icon first (see `flutter_launcher_icons`).
