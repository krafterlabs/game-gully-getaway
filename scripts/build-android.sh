#!/bin/sh
# Usage: sh scripts/build-android.sh debug|apk|release
# debug   -> build/gully-getaway.apk, signed with a throwaway key
# apk     -> build/gully-getaway.apk for every phone, optimised; signed with your key if the variables
#            below are set, else with a throwaway key (test builds)
# release -> build/gully-getaway.aab for Play, signed with your key from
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

# shown in Settings: what this build is and when it was made
printf '%s %s\n' "$(date -u +%Y-%m-%d)" "$(git rev-parse --short HEAD 2>/dev/null || echo local)" >game/build.txt

[ -d game/android/build ] || install_template=--install-android-build-template

case "$kind" in
  debug) "$godot" --headless --path game ${install_template:-} --export-debug Android ../build/gully-getaway.apk ;;
  apk)
    store="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$key}"
    user="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-androiddebugkey}"
    pass="${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-android}"
    GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$store" GODOT_ANDROID_KEYSTORE_RELEASE_USER="$user" \
      GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$pass" \
      "$godot" --headless --path game ${install_template:-} --export-release Android ../build/gully-getaway.apk

    ;;
  release)
    : "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?}"
    if grep -qE '\[(LEGAL NAME|CONTACT EMAIL)\]' game/legal.txt; then
      echo "Fill in your legal name and contact email in game/legal.txt and docs/legal/." >&2
      exit 1
    fi
    "$godot" --headless --path game ${install_template:-} --export-release "Android Play" ../build/gully-getaway.aab
    sh scripts/check-apk.sh build/gully-getaway.aab
    ;;
  *) echo "usage: sh scripts/build-android.sh debug|apk|release" >&2; exit 1 ;;
esac
