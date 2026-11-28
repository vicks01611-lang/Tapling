# {{APP_NAME}}: notes for Claude

{{APP_DESCRIPTION}}

A Flutter app, iPhone first, made from the `tapling` skeleton. What the app does and why is in
`APP_SPEC.md`: read it before changing features, and update it in the same change.

## Commands
- Get packages: `flutter pub get`
- Check: `flutter analyze` (must report no issues) and `flutter test` (must pass)
- Build for the Simulator: `flutter build ios --simulator --debug`
- Run: `open -a Simulator`, then `flutter run`
- Add a package: `flutter pub add <name>` (never hand-edit versions)

## Layout
```
lib/
  main.dart                 loads storage, starts ProviderScope
  app.dart                  MaterialApp.router: theme, dark mode, router
  core/
    config/app_config.dart  name, tagline, brand colour
    theme/app_theme.dart    Material 3 theme + Gap spacing scale
    router/                 app_router.dart (all routes), app_shell.dart (tab bar)
    storage/local_store.dart  on-device key-value + JSON storage
    widgets/                shared widgets (AsyncValueView, EmptyState, confirm)
  features/<feature>/
    domain/                 plain immutable models with toJson / tryFromJson
    data/                   repository interface + implementation + provider
    application/            Riverpod controller (Notifier / AsyncNotifier)
    presentation/           screens and widgets
test/                       mirrors lib/; test_helpers.dart has makeContainer / pumpApp / storedString
```
The full code pattern for a new feature (model, repository, controller, screen, routes, test) is in the
`tapling` skill: `references/architecture.md`, section "Adding a feature".

## Rules
- State: Riverpod without code generation. Screens are `ConsumerWidget`s that `watch` a controller and call
  methods on `ref.read(provider.notifier)`. Screens never touch storage or the network directly.
- Controller pattern: update `state` first so the UI responds at once, then persist through the repository.
- Navigation: go_router only. Paths live in `AppRoutes`. `context.go` between tabs, `context.push` for
  screens that slide over. Tabs in `AppShell.destinations` must match the branches in `app_router.dart`.
- Look and feel: theme colours from `Theme.of(context).colorScheme`, spacing from `Gap`, never hard-coded
  colours or sizes. Prefer `.adaptive` widgets (`Switch.adaptive`, `CircularProgressIndicator.adaptive`,
  `showAdaptiveDialog`) so they look native on iPhone. Every list has an empty state that offers the next action.
- Accessibility: tooltips or semantic labels on icon-only buttons, no fixed heights around text (Dynamic Type),
  tap targets at least 44 pt.
- iOS permissions: any package that uses the camera, photos, location, microphone, contacts, Face ID or
  notifications needs its `NS...UsageDescription` key in `ios/Runner/Info.plist`, with a clear reason.
  A missing key crashes the app the moment the feature is used.
- No secrets (API keys, passwords) in the code or in git. No placeholder or dead buttons in a finished screen.
- Every new controller gets a unit test; the main journey is covered in `test/app_smoke_test.dart`.
- Finish every change with `flutter analyze` clean and `flutter test` passing, and look at the changed
  screens on the Simulator.
