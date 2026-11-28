# Recipes: adding capabilities

Always add packages with `flutter pub add <name>` (pub picks a version that fits). After adding a plugin, run
`flutter build ios --simulator --debug` once; that also installs any native pods.

**iOS permissions:** any key in the "Info.plist" column goes into `ios/Runner/Info.plist` inside the top
`<dict>`. The text is shown to the user in the permission prompt, so write a specific, accurate reason
("Used to take a photo of your plant"). A missing key crashes the app when the feature is first used, and
App Review rejects vague reasons. Every feature that asks permission needs a UI path for "denied" (explain and
offer a button that opens Settings via `permission_handler`'s `openAppSettings()` or `url_launcher` with
`app-settings:`).

```xml
<key>NSCameraUsageDescription</key>
<string>Used to take a photo of your plant.</string>
```

## Quick table
| Need | Package(s) | Info.plist key(s) | Notes |
|------|-----------|-------------------|-------|
| Dates and numbers formatted | `intl` | | `DateFormat.yMMMd().format(d)`, `NumberFormat.currency()` |
| Charts | `fl_chart` | | Line, bar, pie. Colours from `colorScheme` |
| Pick photo / take photo | `image_picker` | `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription` | Copy the picked file into the app folder (below); picker paths are temporary |
| App files folder | `path_provider` | | `getApplicationDocumentsDirectory()` for files the user keeps |
| Location | `geolocator` | `NSLocationWhenInUseUsageDescription` | Ask only when the feature is used |
| Maps | `flutter_map` + `latlong2` (free, OpenStreetMap) or `apple_maps_flutter` | | OSM tiles need attribution |
| Local notifications / reminders | `flutter_local_notifications`, `timezone`, `flutter_timezone` | | Ask permission via the plugin's `IOSFlutterLocalNotificationsPlugin.requestPermissions` |
| Open links, email, phone | `url_launcher` | `LSApplicationQueriesSchemes` (only for `canLaunchUrl` on custom schemes) | |
| Share sheet | `share_plus` | | `SharePlus.instance.share(ShareParams(text: ...))` |
| App version in Settings | `package_info_plus` | | |
| Secure storage (tokens) | `flutter_secure_storage` | | Keychain. Never use it for big data |
| Face ID / Touch ID | `local_auth` | `NSFaceIDUsageDescription` | |
| Microphone / recording | `record` | `NSMicrophoneUsageDescription` | |
| Play audio | `just_audio` or `audioplayers` | | Background audio needs `UIBackgroundModes` `audio` |
| Video playback | `video_player` | | |
| Contacts | `flutter_contacts` | `NSContactsUsageDescription` | |
| Calendar | `device_calendar` | `NSCalendarsFullAccessUsageDescription` | |
| Health data | `health` | `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription` | Also the HealthKit capability in Xcode (user does it) |
| Scan QR / barcodes | `mobile_scanner` | `NSCameraUsageDescription` | |
| Permission status + open Settings | `permission_handler` | (keys of the permissions used) | Needs Podfile macros for the permissions used; see its README |
| Networking (REST) | `dio` or `http` | | See below |
| Local database | `drift` + `drift_flutter` (SQL, typed) or `sqflite` | | See below |
| Cloud sync / accounts | Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`) or Supabase (`supabase_flutter`) | | Only when the user wants accounts or sharing; they create the project |
| In-app purchases | `in_app_purchase` | | Paid Developer account + products in App Store Connect |
| Translations | `flutter_localizations` + `intl`, `flutter: generate: true`, `l10n.yaml` | `CFBundleLocalizations` | `flutter gen-l10n`; strings in `lib/l10n/app_en.arb` |
| App icon | `flutter_launcher_icons` (dev dependency) | | See `ios-release.md` |
| Splash screen | `flutter_native_splash` (dev dependency) | | |

## Saving a picked photo
```dart
final picked = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2000);
if (picked == null) return; // user cancelled
final dir = await getApplicationDocumentsDirectory();
final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
await File(picked.path).copy('${dir.path}/$name');
// Store only `name` in the model; rebuild the full path at runtime because the
// documents folder path changes between installs.
```

## Networking
Keep it behind the feature's repository: add `RemoteXRepository implements XRepository` and switch the
provider. Screens do not change.

```dart
final dioProvider = Provider<Dio>((ref) => Dio(BaseOptions(
  baseUrl: const String.fromEnvironment('SERVER_URL', defaultValue: 'https://api.example.com'),
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
)));

class RemoteNoteRepository implements NoteRepository {
  RemoteNoteRepository(this._dio);
  final Dio _dio;

  @override
  Future<List<Note>> fetchAll() async {
    final res = await _dio.get<List<Object?>>('/notes');
    return (res.data ?? []).map(Note.tryFromJson).whereType<Note>().toList();
  }
  // ...
}
```
- Config and keys at build time: `flutter run --dart-define=SERVER_URL=https://...`. Never commit secrets.
  A key shipped inside an app can be extracted; anything truly secret belongs on a server.
- Plain `http://` URLs are blocked by iOS (App Transport Security). Use HTTPS. For a local dev server only, add
  `NSAppTransportSecurity` > `NSAllowsLocalNetworking` = true.
- Offline: keep the local repository as a cache so screens still have data without a connection.
- Errors reach the UI through `AsyncValue.error`; `AsyncValueView` shows them with a retry.

## Local database (drift)
```bash
flutter pub add drift drift_flutter path_provider
flutter pub add dev:drift_dev dev:build_runner
```
Define tables in `lib/core/db/app_database.dart`, run `dart run build_runner build`, expose
`appDatabaseProvider`, and implement `DriftNoteRepository implements NoteRepository`. This is the one place the
skeleton accepts code generation; tell the user the extra command. `sqflite` avoids code generation if you
prefer raw SQL.

## Notifications (daily reminder)
```bash
flutter pub add flutter_local_notifications timezone flutter_timezone
```
Initialise once in `main()` before `runApp` (`FlutterLocalNotificationsPlugin().initialize(...)` with
`DarwinInitializationSettings`), set the local time zone with `flutter_timezone`, request notification
permission from the screen where the user enables the feature, and schedule with `zonedSchedule(..., matchDateTimeComponents:
DateTimeComponents.time)`. Store the reminder time in `LocalStore`. Notifications fire on the Simulator, but
test the final behaviour on a real iPhone.

## Firebase (only when asked)
The user creates the Firebase project and runs `dart pub global activate flutterfire_cli` then
`flutterfire configure` (signs in with their Google account). Then `flutter pub add firebase_core ...` and
`await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` in `main()`. Generated
`firebase_options.dart` and `GoogleService-Info.plist` are not secret but are project-specific.
