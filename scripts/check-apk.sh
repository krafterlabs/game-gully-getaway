#!/bin/sh
# Fails when a build would break a Google Play limit or gain a permission.
# Usage: ANDROID_HOME=... sh scripts/check-apk.sh build/gully-getaway.apk
set -eu
apk="$1"
# Play's floor for new apps and updates, and its largest compressed download
min_target=36
max_bytes=$((200 * 1024 * 1024))

fail() {
  echo "$apk: $1" >&2
  exit 1
}

aapt="$(find "${ANDROID_HOME:?}/build-tools" -name aapt -type f | sort -V | tail -1)"
badging="$("$aapt" dump badging "$apk")"
target="$(echo "$badging" | sed -n "s/^targetSdkVersion:'\([0-9]*\)'.*/\1/p")"
[ "$target" -ge "$min_target" ] || fail "targets API $target, Play needs $min_target"
echo "$badging" | grep -q "^native-code:.*'arm64-v8a'" || fail "no 64-bit libraries"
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
echo "$apk: target API $target, 64-bit, 16 KB aligned, no permissions, within size"
