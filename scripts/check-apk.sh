#!/bin/sh
# Fails when a build would break a Google Play limit, outgrow our size budget or gain a permission.
# Usage: ANDROID_HOME=... sh scripts/check-apk.sh build/gully-getaway.apk
set -eu
apk="$1"
. "$(dirname "$0")/../release/limits.sh"

fail() {
  echo "$apk: $1" >&2
  exit 1
}

aapt="$(find "${ANDROID_HOME:?}/build-tools" -name aapt -type f | sort -V | tail -1)"
badging="$("$aapt" dump badging "$apk")"
target="$(echo "$badging" | sed -n "s/^targetSdkVersion:'\([0-9]*\)'.*/\1/p")"
[ "$target" -ge "$min_target" ] || fail "targets API $target, Play needs $min_target"
# one APK for every phone: 64-bit, and 32-bit for old ones
for abi in arm64-v8a armeabi-v7a; do
  echo "$badging" | grep -q "^native-code:.*'$abi'" || fail "no $abi libraries"
done
! echo "$badging" | grep -q '^uses-permission' || fail "asks for a permission"
[ "$(wc -c <"$apk")" -le "$max_bytes" ] || fail "larger than $max_bytes bytes"

# 64-bit libraries must load on phones with 16 KB memory pages
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
unzip -q "$apk" 'lib/arm64-v8a/*' -d "$work"
for lib in "$work"/lib/arm64-v8a/*.so; do
  for align in $(readelf -lW "$lib" | awk '$1 == "LOAD" {print $NF}'); do
    [ $((align)) -ge 16384 ] || fail "$(basename "$lib") is not 16 KB aligned"
  done
done
echo "$apk: target API $target, arm64 + armv7, 16 KB aligned, no permissions, within size"
