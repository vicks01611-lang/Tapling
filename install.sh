#!/usr/bin/env bash
# Installs the Tapling skill for Claude Code.
#
#   ./install.sh                     for you, in every project (~/.claude/skills)
#   ./install.sh --project <folder>  for one project only (<folder>/.claude/skills)
#   ./install.sh --link              symlink instead of copy (for people editing the skill)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/skills/tapling"
TARGET_ROOT="$HOME/.claude/skills"
LINK=0

while (($#)); do
  case "$1" in
    --project) TARGET_ROOT="$(cd "${2:?folder required}" && pwd)/.claude/skills"; shift 2 ;;
    --link) LINK=1; shift ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

DEST="$TARGET_ROOT/tapling"
mkdir -p "$TARGET_ROOT"
if [[ -e "$DEST" || -L "$DEST" ]]; then
  backup="$DEST.backup-$(date +%Y%m%d-%H%M%S)"
  mv "$DEST" "$backup"
  echo "Moved the previous version to $backup"
fi

if ((LINK)); then
  ln -s "$SRC" "$DEST"
else
  cp -R "$SRC" "$DEST"
fi
chmod +x "$DEST"/scripts/*.sh

echo "Installed Tapling skill at $DEST"
echo
"$DEST/scripts/check_env.sh" || true
echo
echo 'Now open Claude Code in the folder where the app should live and say, for example:'
echo '  "Make me an iPhone app to track my daily water intake"'
