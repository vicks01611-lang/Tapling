import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:{{APP_PACKAGE}}/app.dart';
import 'package:{{APP_PACKAGE}}/core/storage/local_store.dart';

/// A ProviderContainer backed by fresh in-memory storage. Use it to test
/// controllers and repositories without any UI.
Future<ProviderContainer> makeContainer({
  Map<String, Object> stored = const {},
}) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

/// Pumps the whole app on fresh in-memory storage.
Future<void> pumpApp(
  WidgetTester tester, {
  Map<String, Object> stored = const {},
}) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

/// What is currently saved under [key] in the in-memory storage.
Future<String?> storedString(String key) async =>
    (await SharedPreferences.getInstance()).getString(key);

/// Finds a widget by its type while it is on screen.
Finder byType<T extends Widget>() => find.byType(T);
