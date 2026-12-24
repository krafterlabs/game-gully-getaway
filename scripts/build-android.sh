#!/bin/sh
# Usage: sh scripts/build-android.sh debug|release
# debug   -> build/gaddha-rush.apk, signed with a throwaway key
# release -> build/gaddha-rush.aab for Play, signed with your key from
#            GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD
set -eu
cd "$(dirname "$0")/.."
kind="${1:-debug}"
godot="${GODOT:-godot}"
sdk="${ANDROID_HOME:?set ANDROID_HOME to an Android SDK}"
java_home="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"
mkdir -p build

key="$PWD/build/debug.keystore"
[ -f "$key" ] || keytool -genkeypair -keystore "$key" -storepass android -keypass android \
  -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"

# own settings folder: a plain Godot run leaves a settings file without the SDK paths
export XDG_CONFIG_HOME="$PWD/build/config"
mkdir -p "$XDG_CONFIG_HOME/godot"
cat >"$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$sdk"
export/android/java_sdk_path = "$java_home"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
SETTINGS

[ -d game/android/build ] || install_template=--install-android-build-template

case "$kind" in
  debug) "$godot" --headless --path game ${install_template:-} --export-debug Android ../build/gaddha-rush.apk ;;
  release)
    : "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?}"
    if grep -q 'ca-app-pub-3940256099942544' game/ads.cfg game/project.godot; then
      echo "Test ad IDs are still in place. Put your own in game/ads.cfg and game/project.godot." >&2
      exit 1
    fi
    if grep -qE '\[(LEGAL NAME|CONTACT EMAIL)\]' game/legal.txt; then
      echo "Fill in your legal name and contact email in game/legal.txt and docs/legal/." >&2
      exit 1
    fi
    "$godot" --headless --path game ${install_template:-} --export-release "Android Play" ../build/gaddha-rush.aab
    ;;
  *) echo "usage: sh scripts/build-android.sh debug|release" >&2; exit 1 ;;
esac
