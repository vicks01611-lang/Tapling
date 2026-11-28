import 'package:flutter/painting.dart';

/// App-wide constants. The scaffold script fills these in; edit freely after.
abstract final class AppConfig {
  /// Name shown in the UI. The home-screen name is CFBundleDisplayName in
  /// ios/Runner/Info.plist.
  static const appName = '{{APP_NAME}}';

  /// One-line pitch, shown on Home and in Settings > About.
  static const tagline = '{{APP_DESCRIPTION}}';

  /// Brand colour. The whole light and dark colour scheme is derived from it.
  static const seedColor = Color({{SEED_COLOR}});
}
