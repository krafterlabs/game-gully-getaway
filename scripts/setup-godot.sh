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
  curl -sfL "$base/SHA512-SUMS.txt" | grep -E " ($editor|$templates)\$" >"$work/sums"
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
