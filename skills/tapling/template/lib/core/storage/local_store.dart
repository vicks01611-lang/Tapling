import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main()` with the loaded instance (and in tests with a mock).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main() or the test.',
  ),
);

final localStoreProvider = Provider<LocalStore>(
  (ref) => LocalStore(ref.watch(sharedPreferencesProvider)),
);

/// Small key-value store on the device. Good for settings and for lists of up
/// to a few hundred records stored as JSON. When the app needs queries,
/// relations or thousands of rows, move that feature's repository to a real
/// database (see the skill's references/recipes.md) and keep this for settings.
///
/// Key convention: `<feature>.<name>` with a version suffix when the stored
/// shape may change, e.g. `notes.v1`.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  String? readString(String key) => _prefs.getString(key);

  Future<void> writeString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  bool? readBool(String key) => _prefs.getBool(key);

  Future<void> writeBool(String key, {required bool value}) async {
    await _prefs.setBool(key, value);
  }

  /// Decoded JSON, or null when missing or unreadable (never throws).
  Object? readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> writeJson(String key, Object value) =>
      writeString(key, jsonEncode(value));

  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  /// Deletes every saved value (Settings > Erase all data).
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}
