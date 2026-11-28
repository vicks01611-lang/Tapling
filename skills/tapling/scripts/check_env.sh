#!/usr/bin/env bash
# Checks this Mac can build Flutter iOS apps. Prints OK / WARN / FAIL lines
# and exits non-zero only when something blocking is missing.
set -uo pipefail

fail=0
ok()   { printf '  OK    %s\n' "$1"; }
warn() { printf '  WARN  %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; fail=1; }

echo "Checking the iOS + Flutter toolchain..."

if [[ "$(uname)" != "Darwin" ]]; then
  bad "iOS apps can only be built on macOS (this is $(uname))."
fi

if command -v flutter >/dev/null 2>&1; then
  version="$(flutter --version 2>/dev/null | head -1 | awk '{print $2}')"
  major="${version%%.*}"; rest="${version#*.}"; minor="${rest%%.*}"
  if [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ ]] && (( major > 3 || (major == 3 && minor >= 32) )); then
    ok "Flutter $version"
  else
    bad "Flutter $version is too old; need 3.32 or newer. Run: flutter upgrade"
  fi
else
  bad "Flutter not found. Install: https://docs.flutter.dev/get-started/install/macos (or: brew install --cask flutter)"
fi

if command -v xcodebuild >/dev/null 2>&1 && xcodebuild -version >/dev/null 2>&1; then
  ok "$(xcodebuild -version | head -1)"
else
  bad "Xcode not found or not selected. Install Xcode from the App Store, then run:
         sudo xcode-select -s /Applications/Xcode.app/Contents/Developer && sudo xcodebuild -runFirstLaunch"
fi

if command -v xcrun >/dev/null 2>&1; then
  runtime="$(xcrun simctl list runtimes 2>/dev/null | grep -E '^iOS' | tail -1 | cut -d' ' -f1-2)"
  if [[ -n "$runtime" ]]; then
    ok "Simulator runtime: $runtime"
  else
    bad "No iOS Simulator runtime. In Xcode: Settings > Components, install an iOS platform
         (or run: xcodebuild -downloadPlatform iOS)"
  fi
fi

if command -v pod >/dev/null 2>&1; then
  ok "CocoaPods $(pod --version 2>/dev/null)"
else
  warn "CocoaPods not found. Some plugins still need it: brew install cocoapods"
fi

if command -v git >/dev/null 2>&1; then ok "git"; else warn "git not found"; fi

if (( fail )); then
  echo "Fix the FAIL lines above, then run this check again."
  exit 1
fi
echo "Ready to build iOS apps."
