---
name: tapling
description: Turn a one-line app idea into a working iPhone app built with Flutter. Plans the app from the user's prompt, creates the project from a tested skeleton (Riverpod state, go_router tabs, on-device storage, light/dark Material 3 theme, tests), builds the real features, and checks them on the iOS Simulator. Use when someone asks to make, build, create or start an iOS / iPhone app or a Flutter mobile app from scratch ("make me an app for tracking my plants", "build an iPhone app that..."). Also use when adding features to an app that has an APP_SPEC.md made by this skill.
---

# Build an iPhone app from a one-line idea

The user gives a short prompt ("an app to track my daily water intake"). You turn it into a finished, runnable
Flutter iOS app, version 1: real screens, real data saved on the phone, no dead buttons, tests passing, and
seen working on the iOS Simulator.

Everything you need is in this skill folder (call it `SKILL_DIR`, the folder holding this file):

| Path | What it is |
|------|------------|
| `scripts/check_env.sh` | Checks Flutter, Xcode, Simulator, CocoaPods. |
| `scripts/new_app.sh` | Creates the project: `flutter create` + the skeleton + packages + placeholders filled + analyze + test. |
| `scripts/verify.sh` | Format, analyze, test, Simulator build. Ends with `Verification passed.` |
| `template/` | The skeleton the script copies (do not edit it while building an app). |
| `references/architecture.md` | How the code is organised and how to add a feature. Read before writing code. |
| `references/recipes.md` | Packages and iOS setup for camera, location, notifications, charts, network, database... |
| `references/ios-release.md` | Icons, signing, running on a real iPhone, TestFlight, App Store. |

## Workflow

### 1. Understand the idea (no code yet)
From the prompt, decide:
- **Name**: use theirs, or invent a short, friendly one (1 to 3 words).
- **Who and why**: the user, the problem, and the **core loop** (the action repeated every day).
- **Version 1 features**: 3 to 5, each one something a user can do end to end. Put the rest under "Not in version 1".
- **Screens**: 2 to 5 bottom tabs plus pushed screens (add/edit forms, details). Usually: a Home/Today dashboard,
  one tab per main thing, Settings last.
- **Data**: the entities and their fields.
- **Storage**: local device storage unless the idea needs a server, accounts or sync (sharing between people,
  data across devices); in that case, ask before adding one.
- **Device features**: camera, photos, location, notifications, Face ID, etc., each with its permission reason.
- **Brand colour**: one that fits the idea (e.g. blue for water, green for plants), as `0xFFRRGGBB`.

Ask questions **only** if the core purpose is unclear (e.g. "an app for my shop": what does it do?). Otherwise
choose sensible defaults, list them as assumptions, and carry on. Show the user a short plan (name, features,
tabs, data, assumptions) before step 3, in one message; continue unless they object.

### 2. Check the toolchain
```bash
"$SKILL_DIR/scripts/check_env.sh"
```
If something FAILs, show the user the exact fix the script printed and stop. Commands that need `sudo` or an
Apple ID are for the user to run.

### 3. Create the project
```bash
"$SKILL_DIR/scripts/new_app.sh" --name "Water Buddy" \
  --description "Drink enough water, one glass at a time." \
  --color 0xFF0EA5E9 --org com.example --dir "<parent folder>"
```
- `--dir`: where the user wants it, else the current folder. The app folder is the snake_case name.
- `--org`: the user's reverse-domain if known (`com.theirname`); otherwise `com.example` and tell them to change
  it before publishing.
- The script ends with analyze and test passing. If it fails, fix the cause; do not hand-create the project.

The new app already runs but is deliberately bare: a placeholder Home tab, Settings (light/dark, erase data,
about), on-device storage, shared widgets, and tests. Every real feature is yours to add.

### 4. Write the spec
Fill in `APP_SPEC.md` in the new project from step 1 (quote the user's original prompt exactly). This is the
contract for the build and for every later change.

### 5. Build the features
Read `references/architecture.md` first. Then, feature by feature:
1. For each entity, build the feature with the pattern in `references/architecture.md` ("Adding a feature"):
   model, repository, controller, screens, routes, test. Name everything after the real thing (`Drink`,
   `drinks_controller.dart`, storage key `drinks.v1`), never generic names like `Item`.
2. Rewrite `HomeScreen` as the app's real at-a-glance screen for the core loop (today's progress, the next
   action, one big primary button).
3. Add each tab to `AppShell.destinations` and as a branch in `app_router.dart`, in the same order. Settings
   stays last.
4. Keep Settings. "Erase all data" already resets every feature whose repository reads `localStoreProvider`.
5. Need a device feature or package? Follow `references/recipes.md`: `flutter pub add`, the Info.plist key with
   a clear reason, and the permission-denied path in the UI.
6. Write tests as you go: a controller test per feature (pattern in `architecture.md`) and extend
   `test/app_smoke_test.dart` to walk the real main journey.

Quality bar for every screen: real content, an empty state that offers the next action, loading and error
handled (`AsyncValueView`), works in dark mode, works with large text, icon buttons have tooltips, nothing
hard-coded that belongs in the theme.

### 6. Verify
```bash
"$SKILL_DIR/scripts/verify.sh" "<app folder>"
```
It must end with `Verification passed.` and prints the built app path
(`build/ios/Debug-iphonesimulator/Runner.app`), the bundle id and the Simulator it was built for.
Use `verify.sh` for builds, not `flutter build ios --simulator`: that command fails on Xcode 27 with
"Flutter.framework does not contain architectures" (a Flutter/Xcode bug, not the app's fault).

Then run it on the Simulator and look at every screen in light and dark:
- If an iOS Simulator tool is available to you (e.g. a `control` tool with attach / launch / screenshot), attach
  first, then launch the printed `Runner.app` and screenshot each tab and form. Wait for typed text to finish
  before tapping the next button.
- Otherwise use the `run it:` line `verify.sh` printed (`simctl boot` / `install` / `launch`), and
  `xcrun simctl io booted screenshot shot.png`; or `flutter run -d <simulator id>` in the background
  (`flutter devices` lists ids).

Fix anything that looks wrong (overflow stripes, clipped text, unreadable contrast) and verify again.

### 7. Hand over
Summarise for the user:
- The features built and the assumptions made.
- The project location and how to run it (`open -a Simulator && flutter run`).
- What was tested (analysis, tests, Simulator) and what was not (a physical iPhone, App Store submission).
- Next steps from `references/ios-release.md`: app icon, own bundle id, running on a device, TestFlight.

Commit only if the user asks (the script ran `git init` but committed nothing).

## Rules
- Never add a backend, login, analytics, ads or paid services unless the user asks for them.
- Never put API keys or passwords in the code. If a service needs a key, the user supplies it at build time
  (`--dart-define`) or it lives on a server; see `references/recipes.md`.
- Never sign, upload to App Store Connect or change Apple account settings for the user. Explain the steps;
  they click.
- Keep to the skeleton's choices (Riverpod without code generation, go_router, repositories). Do not swap state
  management or add code generation unless the user asks.
- Use `flutter pub add <package>` so pub picks a compatible version; never invent version numbers.
- When changing an existing app made with this skill, read its `APP_SPEC.md` and `CLAUDE.md` first and update
  `APP_SPEC.md` (features table, change log) in the same change.
