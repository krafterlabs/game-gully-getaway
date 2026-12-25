#!/bin/sh
# Installs the pinned Godot, its export templates and the Android packages. For Linux CI and fresh machines.
set -eu
version="4.8-stable"
godot="$HOME/.local/bin/godot"
dir="$HOME/.local/share/godot/export_templates/$(echo "$version" | tr - .)"

# already there when CI restored its cache
if [ ! -x "$godot" ] || [ ! -f "$dir/version.txt" ]; then
  work="$(mktemp -d)"
  base="https://github.com/godotengine/godot/releases/download/$version"
  editor="Godot_v${version}_linux.x86_64.zip"
  templates="Godot_v${version}_export_templates.tpz"

  curl -sfL -o "$work/$editor" "$base/$editor"
  curl -sfL -o "$work/$templates" "$base/$templates"
  # pinned here, not fetched beside the files, so a swapped download cannot bring its own checksum
  printf '%s  %s\n' \
    3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b "$editor" \
    1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307 "$templates" >"$work/sums"
  (cd "$work" && sha512sum -c sums)

  mkdir -p "$HOME/.local/bin" "$dir"
  unzip -oq "$work/$editor" -d "$work/editor"
  install -m 755 "$work"/editor/Godot_v* "$godot"
  unzip -oqj "$work/$templates" 'templates/android_*' templates/version.txt -d "$dir"
  rm -rf "$work"
fi
[ -z "${GITHUB_PATH:-}" ] || echo "$HOME/.local/bin" >>"$GITHUB_PATH"

sdk="${ANDROID_HOME:?set ANDROID_HOME to an Android SDK}"
manager="$sdk/cmdline-tools/latest/bin/sdkmanager"
yes | "$manager" --licenses >/dev/null || true
"$manager" "platform-tools" "build-tools;36.1.0" "platforms;android-36" >/dev/null
