import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:{{APP_PACKAGE}}/core/config/app_config.dart';
import 'package:{{APP_PACKAGE}}/features/settings/theme_mode_controller.dart';

import 'test_helpers.dart';

/// Walks the app through the real UI. Extend it as features are added: it is
/// the quickest proof the app still works.
void main() {
  testWidgets('app starts on Home with the tab bar', (tester) async {
    await pumpApp(tester);

    expect(find.text(AppConfig.appName), findsWidgets);
    expect(byType<NavigationBar>(), findsOneWidget);
  });

  testWidgets('tabs switch between Home and Settings', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('APPEARANCE'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
  });

  testWidgets('dark mode is applied and saved', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('APPEARANCE'))).brightness,
      Brightness.dark,
    );
    expect(await storedString(ThemeModeController.storageKey), 'dark');
  });

  testWidgets('Erase all data resets saved settings', (tester) async {
    await pumpApp(
      tester,
      stored: {ThemeModeController.storageKey: 'dark'},
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('APPEARANCE'))).brightness,
      Brightness.light,
    );
    expect(await storedString(ThemeModeController.storageKey), isNull);
  });
}
