#!/bin/sh
# Builds a smaller Android engine (GLES3 only, unused modules left out) and puts it in the installed
# export template, so the next release export packs it. Run scripts/setup-godot.sh first.
# Usage: ANDROID_HOME=... sh scripts/build-engine.sh
set -eu
cd "$(dirname "$0")/.."
root="$PWD"
templates="$HOME/.local/share/godot/export_templates/4.8.stable"
libs="$root/build/engine"
sdk="${ANDROID_HOME:?set ANDROID_HOME to an Android SDK}"

# A part the game starts to use must be turned back on here: see docs/adr/0003-trimmed-engine.md.
flags="target=template_release lto=thin rendering_device=no vulkan=no swappy=no
  disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes
  disable_xr=yes disable_advanced_gui=yes modules_enabled_by_default=no
  module_gdscript_enabled=yes module_text_server_adv_enabled=yes module_freetype_enabled=yes
  module_msdfgen_enabled=yes module_svg_enabled=yes module_webp_enabled=yes
  module_mbedtls_enabled=yes"

# $1 url, $2 file, $3 checksum tool, $4 checksum
fetch() {
  curl -sfL -o "$2" "$1"
  echo "$4  $2" | "$3" -c -
}

# CI caches $libs under a key made from this file, so a compiled engine is reused until it changes
if [ ! -f "$libs/arm64-v8a.so" ] || [ ! -f "$libs/armeabi-v7a.so" ]; then
  work="$(mktemp -d)"
  fetch https://github.com/godotengine/godot/releases/download/4.8-stable/godot-4.8-stable.tar.xz "$work/godot.tar.xz" \
    sha512sum 759ffe8910d93e2c06f32019ae88ccaf71992e06cd6da8dbad331b7213533e99e91309a8e4954850a0b56bef052ce74a6758e7ee1fe9ceae02947a77c404938f
  # screen reader support; without it the build only warns and leaves it out
  fetch https://github.com/godotengine/godot-accesskit-c-static/releases/download/0.23.1/accesskit-c-0.23.1.zip \
    "$work/accesskit.zip" sha256sum b9b42ccf2443c880afdb69057347c0d359e10865e29c35bff92ef7a4981ec3f7
  tar -xJf "$work/godot.tar.xz" -C "$work"
  src="$work/godot-4.8-stable"
  mkdir -p "$src/bin/build_deps"
  unzip -q "$work/accesskit.zip" -d "$src/bin/build_deps"
  mv "$src/bin/build_deps/accesskit-c-0.23.1" "$src/bin/build_deps/accesskit"
  echo 0.23.1 >"$src/bin/build_deps/accesskit/version"

  python3 -m venv "$work/venv"
  # zstandard packs a header during the engine build; hashes are for Python 3.12 to 3.14 on x86_64 Linux
  cat >"$work/requirements.txt" <<REQUIREMENTS
scons==4.11.1 --hash=sha256:454cef364348053422696e3d2ecb4fa593c96a624f955842eaaea64f95c8d11d
zstandard==0.26.0 --hash=sha256:9ee8f2c780ebbb80bc8e801f27a75d47a9472a278fc2135cca7cec4656e53b34 --hash=sha256:11a4300b83d33dc531e33f2680750ed336af385c0b8a28152aa8b05cdfd92e82 --hash=sha256:a09cc4fdc5551e8bd28a560f74f294ec484b42c2d26de9dd14c9ae5782ab207c
REQUIREMENTS
  "$work/venv/bin/pip" install -q --require-hashes -r "$work/requirements.txt"

  mkdir -p "$libs"
  for arch in arm64:arm64-v8a arm32:armeabi-v7a; do
    # shellcheck disable=SC2086 # one word per option
    (cd "$src" && "$work/venv/bin/scons" platform=android arch="${arch%:*}" $flags -j"$(nproc)")
    lib="$src/platform/android/java/lib/libs/release/${arch#*:}/libgodot_android.so"
    grep -q accesskit_android_adapter_new "$lib" || { echo "built without screen reader support" >&2; exit 1; }
    "$sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" --strip-unneeded \
      -o "$libs/${arch#*:}.so" "$lib"
    rm -rf "$src/bin/obj" # 2 GB per processor type
  done
  rm -rf "$work"
fi

# swap only the engine library inside the official release AAR; its Java code is the same version
work="$(mktemp -d)"
aar=libs/release/godot-lib.template_release.aar
for abi in arm64-v8a armeabi-v7a; do
  mkdir -p "$work/jni/$abi"
  cp "$libs/$abi.so" "$work/jni/$abi/libgodot_android.so"
done
(cd "$work" && unzip -q "$templates/android_source.zip" "$aar" && zip -q "$aar" jni/*/libgodot_android.so &&
  zip -q "$templates/android_source.zip" "$aar")
rm -rf "$work"
# the export unpacks the template only when this folder is missing
rm -rf game/android/build
echo "trimmed engine installed in $templates/android_source.zip"
