#!/usr/bin/env bash
# Full check of an app made from the skeleton: placeholders, format, analyze,
# tests, and a debug build for the iOS Simulator. Run from the app folder or
# pass it as the first argument.
#
#   verify.sh [app folder] [--no-build] [--device <simulator name or UDID>]
#
# Prints the built Runner.app path and the simulator UDID it was built for,
# ready for `xcrun simctl install <udid> <app>`.
set -euo pipefail

APP_DIR="." BUILD=1 DEVICE=""
while (($#)); do
  case "$1" in
    --no-build) BUILD=0; shift ;;
    --device) DEVICE="${2:-}"; shift 2 ;;
    *) APP_DIR="$1"; shift ;;
  esac
done
cd "$APP_DIR"
[[ -f pubspec.yaml && -d ios ]] || { echo "error: $(pwd) is not a Flutter iOS app" >&2; exit 1; }

step() { printf '\n==> %s\n' "$1"; }

step "Placeholders"
if grep -rn '{{[A-Z_]*}}' lib test ./*.md 2>/dev/null; then
  echo "error: unfilled {{PLACEHOLDERS}} above" >&2; exit 1
fi
echo "none left"

step "Format"
if ! dart format --set-exit-if-changed lib test >/dev/null; then
  echo "reformatted some files (dart format); review the diff"
else
  echo "already formatted"
fi

step "Analyze"
flutter analyze

step "Tests"
flutter test

if ((BUILD)); then
  step "iOS Simulator build"
  # Pick a simulator: the one asked for, else a booted iPhone, else the newest
  # available iPhone.
  if [[ -z "$DEVICE" ]]; then
    DEVICE="$(xcrun simctl list devices booted | grep -E 'iPhone' | head -1 | grep -oE '[0-9A-F-]{36}' || true)"
  fi
  if [[ -z "$DEVICE" ]]; then
    DEVICE="$(xcrun simctl list devices available | grep -E '^\s+iPhone' | tail -1 | grep -oE '[0-9A-F-]{36}' || true)"
  fi
  if [[ ! "$DEVICE" =~ ^[0-9A-F-]{36}$ ]]; then
    name="$DEVICE"
    DEVICE="$(xcrun simctl list devices available | grep -F "    $name (" | head -1 | grep -oE '[0-9A-F-]{36}' || true)"
    [[ -n "$DEVICE" ]] || { echo "error: no simulator called '$name'" >&2; exit 1; }
  fi
  [[ -n "$DEVICE" ]] || { echo "error: no iPhone simulator; install one in Xcode > Settings > Components" >&2; exit 1; }
  echo "simulator: $(xcrun simctl list devices | grep "$DEVICE" | sed -E 's/^ +//')"

  # Build for one specific simulator rather than with
  # `flutter build ios --simulator`. That command builds for "any simulator"
  # (arm64 + x86_64), which fails on Xcode 27 with Flutter 3.44 ("Flutter.framework
  # does not contain architectures"). `flutter run -d <id>` is not affected.
  flutter build ios --simulator --debug --config-only >/dev/null
  container=(-workspace ios/Runner.xcworkspace)
  [[ -d ios/Runner.xcworkspace ]] || container=(-project ios/Runner.xcodeproj)
  log="build/ios/verify-xcodebuild.log"
  mkdir -p build/ios
  if ! xcodebuild "${container[@]}" -scheme Runner -configuration Debug \
      -destination "id=$DEVICE" BUILD_DIR="$(pwd)/build/ios" build >"$log" 2>&1; then
    grep -E 'error:|\*\* BUILD FAILED' "$log" | head -20 >&2 || true
    echo "error: Xcode build failed; full log: $(pwd)/$log" >&2
    exit 1
  fi
  APP="$(pwd)/build/ios/Debug-iphonesimulator/Runner.app"
  BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Info.plist")"
  echo "app:       $APP"
  echo "bundle id: $BUNDLE_ID"
  echo "run it:    xcrun simctl boot $DEVICE 2>/dev/null; open -a Simulator; xcrun simctl install $DEVICE \"$APP\" && xcrun simctl launch $DEVICE $BUNDLE_ID"
fi

printf '\nVerification passed.\n'
