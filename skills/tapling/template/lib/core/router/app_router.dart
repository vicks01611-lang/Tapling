import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/home_screen.dart';
import '../../features/settings/settings_screen.dart';
import 'app_shell.dart';

/// Every path in one place. Use `context.go(...)` to switch tabs and
/// `context.push(...)` for screens that slide over the current one.
abstract final class AppRoutes {
  static const home = '/';
  static const settings = '/settings';
}

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      // One branch per bottom tab; each keeps its own back stack.
      // Keep the order in sync with AppShell.destinations.
      //
      // A full-screen page (form, detail) goes inside a branch's GoRoute as a
      // child route with `parentNavigatorKey: rootNavigatorKey`, so it covers
      // the tab bar.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
