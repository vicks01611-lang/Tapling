#!/usr/bin/env bash
# Creates a new, runnable Flutter iOS app from the skeleton in ../template.
#
#   new_app.sh --name "Water Buddy" [--description "Drink enough water every day"]
#              [--org com.yourname] [--color 0xFF0EA5E9] [--package water_buddy]
#              [--dir <parent folder>] [--no-git] [--skip-checks]
#
# Result: <parent folder>/<package>/ with iOS project, skeleton code, packages
# installed, placeholders filled, and `flutter analyze` + `flutter test` run.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$(cd "$SCRIPT_DIR/../template" && pwd)"

# Versions the skeleton is tested against. Bump together with the template.
PACKAGES=(
  "flutter_riverpod:^3.5.0"
  "go_router:^18.1.4"
  "shared_preferences:^2.5.6"
)

# Lowest iOS version the app supports (Xcode 27 accepts 15.0 and up).
export MIN_IOS="15.0"

die() { echo "error: $*" >&2; exit 1; }
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

NAME="" DESCRIPTION="" ORG="com.example" COLOR="0xFF4F46E5" PACKAGE="" PARENT="$PWD"
USE_GIT=1 CHECKS=1
while (($#)); do
  case "$1" in
    --name) NAME="${2:-}"; shift 2 ;;
    --description) DESCRIPTION="${2:-}"; shift 2 ;;
    --org) ORG="${2:-}"; shift 2 ;;
    --color) COLOR="${2:-}"; shift 2 ;;
    --package) PACKAGE="${2:-}"; shift 2 ;;
    --dir) PARENT="${2:-}"; shift 2 ;;
    --no-git) USE_GIT=0; shift ;;
    --skip-checks) CHECKS=0; shift ;;
    -h|--help) usage 0 ;;
    *) echo "unknown option: $1" >&2; usage 1 ;;
  esac
done

[[ -n "$NAME" ]] || { echo "--name is required" >&2; usage 1; }
[[ -n "$DESCRIPTION" ]] || DESCRIPTION="$NAME for iPhone."

# Dart package name: lowercase words joined by underscores.
if [[ -z "$PACKAGE" ]]; then
  PACKAGE="$(printf '%s' "$NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g; s/^_+//; s/_+$//')"
  [[ "$PACKAGE" =~ ^[0-9] ]] && PACKAGE="app_$PACKAGE"
fi
[[ "$PACKAGE" =~ ^[a-z][a-z0-9_]*$ ]] || die "package name '$PACKAGE' is not valid (use lowercase letters, digits, _)"
case "$PACKAGE" in
  flutter|test|app|dart|async|core|io|math|collection) die "package name '$PACKAGE' clashes with a Dart/Flutter name; pass --package" ;;
esac
[[ "$ORG" =~ ^[a-zA-Z][a-zA-Z0-9-]*(\.[a-zA-Z][a-zA-Z0-9-]*)+$ ]] || die "--org must be reverse-domain, e.g. com.yourname"
[[ "$COLOR" =~ ^0x[0-9A-Fa-f]{8}$ ]] || die "--color must look like 0xFF4F46E5 (alpha + RGB)"

mkdir -p "$PARENT"
DEST="$(cd "$PARENT" && pwd)/$PACKAGE"
[[ -e "$DEST" ]] && die "$DEST already exists; pick another --name/--package or --dir"

if ((CHECKS)); then "$SCRIPT_DIR/check_env.sh" || die "toolchain check failed"; fi

echo "==> Creating iOS project $PACKAGE in $DEST"
flutter create --org "$ORG" --project-name "$PACKAGE" --platforms ios \
  --description "$DESCRIPTION" --empty "$DEST" >/dev/null

echo "==> Copying the skeleton"
rm -rf "$DEST/lib" "$DEST/test"
cp -R "$TEMPLATE_DIR/." "$DEST/"

BUNDLE_ID="$(grep -m1 'PRODUCT_BUNDLE_IDENTIFIER = ' "$DEST/ios/Runner.xcodeproj/project.pbxproj" \
  | sed -E 's/.*= ([^;]+);.*/\1/')"

echo "==> Filling in placeholders"
export APP_NAME="$NAME" APP_DESCRIPTION="$DESCRIPTION" APP_PACKAGE="$PACKAGE" \
       SEED_COLOR="$COLOR" BUNDLE_ID
# Inside Dart '...' strings: escape backslash, single quote and $.
dart_escape() { V="$1" perl -e '$_ = $ENV{V}; s/\\/\\\\/g; s/\x27/\\\x27/g; s/\$/\\\$/g; print'; }
APP_NAME_DART="$(dart_escape "$NAME")"
APP_DESCRIPTION_DART="$(dart_escape "$DESCRIPTION")"
export APP_NAME_DART APP_DESCRIPTION_DART
(cd "$TEMPLATE_DIR" && find . -type f) | while IFS= read -r rel; do
  file="$DEST/${rel#./}"
  if [[ "$file" == *.dart ]]; then
    perl -pi -e 's/\{\{APP_NAME\}\}/$ENV{APP_NAME_DART}/g; s/\{\{APP_DESCRIPTION\}\}/$ENV{APP_DESCRIPTION_DART}/g' "$file"
  fi
  perl -pi -e 's/\{\{APP_NAME\}\}/$ENV{APP_NAME}/g; s/\{\{APP_DESCRIPTION\}\}/$ENV{APP_DESCRIPTION}/g; s/\{\{APP_PACKAGE\}\}/$ENV{APP_PACKAGE}/g; s/\{\{SEED_COLOR\}\}/$ENV{SEED_COLOR}/g; s/\{\{BUNDLE_ID\}\}/$ENV{BUNDLE_ID}/g' "$file"
done
if grep -rn '{{[A-Z_]*}}' "$DEST/lib" "$DEST/test" "$DEST"/*.md >/dev/null 2>&1; then
  die "unfilled placeholders remain: $(grep -rln '{{[A-Z_]*}}' "$DEST/lib" "$DEST/test" "$DEST"/*.md)"
fi

echo "==> Setting the home-screen name"
plutil -replace CFBundleDisplayName -string "$NAME" "$DEST/ios/Runner/Info.plist"

echo "==> Setting minimum iOS to $MIN_IOS"
# flutter create may write 13.0; Xcode 27 rejects anything below 15.0.
perl -pi -e 's/(IPHONEOS_DEPLOYMENT_TARGET = )(\d+)\.\d+;/$2 < $ENV{MIN_IOS} ? "$1$ENV{MIN_IOS};" : $&/e' \
  "$DEST/ios/Runner.xcodeproj/project.pbxproj"
[[ -f "$DEST/ios/Podfile" ]] && perl -pi -e "s/^#?\s*platform :ios, '[^']*'/platform :ios, '$MIN_IOS'/" "$DEST/ios/Podfile"

echo "==> Installing packages"
(cd "$DEST" && flutter pub add "${PACKAGES[@]}" >/dev/null && flutter pub get >/dev/null)

echo "==> Checking the new app"
(cd "$DEST" && dart format lib test >/dev/null && flutter analyze && flutter test)

if ((USE_GIT)) && command -v git >/dev/null 2>&1; then
  if git -C "$PARENT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "==> Inside an existing git repository; not running git init"
  else
    git -C "$DEST" init -q && echo "==> git repository initialised (nothing committed)"
  fi
fi

cat <<EOF

Created $NAME
  folder:    $DEST
  package:   $PACKAGE
  bundle id: $BUNDLE_ID

Next:
  cd "$DEST"
  open -a Simulator && flutter run
EOF
