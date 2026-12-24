#!/bin/sh
# Publishes build/gully-getaway.apk as a GitHub pre-release, with its CHANGELOG.md section as the notes.
# Usage: sh scripts/release.sh [--notes-only]
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
notes=$(awk -v v="## [$version]" 'index($0, v) == 1 {on = 1; next} /^## / {on = 0} on' CHANGELOG.md)
[ -n "$notes" ] || { echo "CHANGELOG.md has no section for $version" >&2; exit 1; }
if [ "${1:-}" = --notes-only ]; then
  printf '%s\n' "$notes"
  exit
fi
apk="build/gully-getaway-$version.apk"
cp build/gully-getaway.apk "$apk"
(cd build && sha256sum "$(basename "$apk")" >"$(basename "$apk").sha256")
# fails rather than overwrite when this version is already released
gh release create "v$version" "$apk" "$apk.sha256" --target "$(git rev-parse HEAD)" \
  --title "Gully Getaway $version" --notes "$notes" --prerelease
