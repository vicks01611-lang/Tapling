import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/local_store.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

/// Light / dark / follow the phone, remembered between launches.
/// A synchronous setting: the template for any simple saved preference.
class ThemeModeController extends Notifier<ThemeMode> {
  static const storageKey = 'settings.themeMode';

  @override
  ThemeMode build() {
    final saved = ref.watch(localStoreProvider).readString(storageKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(localStoreProvider).writeString(storageKey, mode.name);
  }
}
