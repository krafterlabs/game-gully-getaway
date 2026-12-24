#!/bin/sh
# Publishes the per-processor APKs as a GitHub release, with its CHANGELOG.md section as the notes.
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
files=""
for abi in arm64 armv7; do
  name="gully-getaway-$version-$abi.apk"
  cp "build/gully-getaway-$abi.apk" "build/$name"
  (cd build && sha256sum "$name" >"$name.sha256")
  files="$files build/$name build/$name.sha256"
done
# fails rather than overwrite when this version is already released
# shellcheck disable=SC2086
gh release create "v$version" $files --target "$(git rev-parse HEAD)" \
  --title "Gully Getaway $version" --notes "$notes" --latest
