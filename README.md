# Tapling: an iPhone app from one sentence

A [Claude Code](https://claude.com/claude-code) skill plus a tested Flutter skeleton. Describe the app you want
in one line; Claude plans it, creates the project, builds the features, and checks it on the iOS Simulator.

```
You:    Make me an iPhone app to track my daily water intake.
Claude: plans name, features, screens and data  ->  creates the project from the skeleton
        ->  builds the features  ->  runs analysis, tests and a Simulator build  ->  shows you the app
```

## What you need
- A Mac with **Xcode** (from the App Store, opened once) and an iOS Simulator installed
- **Flutter** 3.32 or newer (`brew install --cask flutter`, then `flutter doctor`)
- **Claude Code**
- Optional: CocoaPods (`brew install cocoapods`), needed by some plugins

## Install
```bash
git clone <this repository> tapling
cd tapling
./install.sh
```
This copies the skill to `~/.claude/skills/tapling` so it works in every project, then checks your
toolchain. To install it for one project only: `./install.sh --project path/to/project`.

No git? Copy the `skills/tapling` folder into `~/.claude/skills/` yourself.

## Use
Open Claude Code in the folder where the app should be created and describe the app:

- "Make me an iPhone app to track my daily water intake."
- "Build an iOS app for my book club: books we've read, who suggested them, ratings."
- "I want a simple expense tracker app for my phone, with monthly totals and a chart."
- "Create a Flutter iPhone app that reminds me to stretch every hour, with a streak counter."

Claude shows a short plan (name, features, tabs, data, assumptions), then builds. You can say "use
com.yourname as the organisation" or "put it in ~/Apps" in the same message. Later, in the app's folder, ask
for changes ("add a dark blue theme", "add a weekly chart"); the app's `CLAUDE.md` and `APP_SPEC.md` keep Claude
on the same structure.

## What every app starts with
| | |
|---|---|
| Structure | `core/` (config, theme, router, storage, shared widgets) + one folder per feature (domain, data, application, presentation) |
| State | Riverpod 3 (no code generation) |
| Navigation | go_router: bottom tabs that keep their own history, full-screen forms |
| Storage | On the phone (shared_preferences behind a repository, easy to swap for a database or API) |
| Look | Material 3 from one brand colour, light/dark/auto, iOS transitions and native dialogs |
| Screens | A placeholder Home tab and Settings (appearance, erase all data, about); everything else is built from your prompt |
| Quality | Strict analysis, unit and widget tests, `verify.sh` (analyze + test + Simulator build) |
| Docs in the app | `APP_SPEC.md` (what and why), `CLAUDE.md` (rules for future changes), `README.md` (run, sign, publish) |

## Without Claude
The scripts work on their own:
```bash
skills/tapling/scripts/new_app.sh --name "Water Buddy" \
  --description "Drink enough water, one glass at a time." --color 0xFF0EA5E9 --org com.yourname
cd water_buddy
../skills/tapling/scripts/verify.sh
open -a Simulator && flutter run
```

## What's in this repository
```
install.sh                         installs the skill
skills/tapling/
  SKILL.md                         the instructions Claude follows
  scripts/check_env.sh             checks Flutter / Xcode / Simulator
  scripts/new_app.sh               creates an app from the skeleton
  scripts/verify.sh                analyze + test + Simulator build
  references/architecture.md       how the code is organised, how to add a feature
  references/recipes.md            camera, location, notifications, charts, network, database...
  references/ios-release.md        icon, signing, own iPhone, TestFlight, App Store
  template/                        the skeleton (lib/, test/, docs) copied into each new app
```

## Notes
- Tested with Flutter 3.44 and Xcode 27.2 on Apple silicon. Two workarounds for that combination are built in.
  The minimum iOS version is set to 15.0, because Xcode 27 rejects the 13.0 that `flutter create` writes.
  `verify.sh` builds for one specific Simulator, because `flutter build ios --simulator` fails on Xcode 27
  with "Flutter.framework does not contain architectures". `flutter run` is not affected.
- Package versions are pinned at the top of `scripts/new_app.sh`. When you update them, generate an app
  and run `verify.sh` before sharing.
- Sharing an app you generated: share it through git (or `git archive`). Once an app has been built, its
  folder holds local files with your computer's paths (`build/`, `.dart_tool/`, `ios/Flutter/Generated.xcconfig`);
  git ignores them, but a plain zip of the folder would include them.
- Publishing to the App Store needs a paid Apple Developer account; Claude explains the steps but leaves
  signing and uploading to you. See `references/ios-release.md`.
