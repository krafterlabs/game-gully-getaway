---
title: Releasing
description: What the pipeline does and what only the owner can do.
updatedAt: 2026-12-25
---

# Releasing

## Automatic

The `ci` workflow checks, tests and builds every pull request. It keeps no files and publishes nothing; only the `release` workflow does, run by hand.

## Engine

CI and releases compile a smaller engine before exporting ([ADR 0003](adr/0003-trimmed-engine.md)). To do the same on your machine, run this once before `build-android.sh` (long). Without it the APK is about 68 MiB and fails the size check:

```bash
sh scripts/build-engine.sh
```

It replaces the engine in your installed Godot 4.8 release template; delete `~/.local/share/godot/export_templates/4.8.stable` and run `setup-godot.sh` to get the official one back.

## GitHub release

Raise `config/version` and `version/code`, add the version's section to [CHANGELOG.md](../CHANGELOG.md), merge, then run the `release` workflow on the default branch from the Actions tab. It publishes one APK for every phone (`arm64` and `armv7` inside) with its SHA-256, and never overwrites a version. The APK (about 52 MiB) is signed with a throwaway key made for that build, so it is a test build: players must uninstall the old version first and lose their scores.

## Signing key

The game offers updates from inside the app ([ADR 0004](adr/0004-in-app-update.md)), and Android installs one only if it is signed with the same key as the installed version. The `release` workflow has no key, and [the security rule](../.claude/rules/security.md) forbids asking for a secret for CI. So to release with a kept key, do not run the workflow. On your machine:

1. Make the key once ([Only you can do](#only-you-can-do), step 2). Back it up: a lost key means every player reinstalls.
2. From a clean default branch, set the three `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables as under [itch.io](#itchio).
3. Run `setup-godot.sh`, `build-engine.sh`, `test.sh`, `build-android.sh apk`, `check-apk.sh build/gully-getaway.apk` and then `release.sh` (all in `scripts/`).

A release built this way, or from a private repository, has no GitHub build attestation. Players on a temporary-key version must uninstall one last time.

60 fps is the target. Before calling a release final, measure it on a real phone.

Check a download:

```bash
sha256sum -c gully-getaway-0.8.0.apk.sha256
```

```bash
gh attestation verify gully-getaway-0.8.0.apk --repo krafterlabs/game-gully-getaway
```

## itch.io

Upload by hand; CI holds no itch.io token.

1. Build with your own key, so that updates install over old versions:
   ```bash
   export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/gully-release.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=gully
   ```
   ```bash
   read -rs GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD && export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
   ```
   ```bash
   sh scripts/build-android.sh apk
   ```
2. On the project page choose kind "Downloadable", upload `build/gully-getaway.apk` and tick Android.
3. Use the screenshots in `docs/screenshots/` and the changelog text. itch.io's default limit is 1 GB a file.

## Limits CI checks

`scripts/check-apk.sh` fails a build that targets below API 36, lacks `arm64` or `armv7` libraries, has `arm64` libraries that are not 16 KB aligned, asks for any permission but `INTERNET` and `REQUEST_INSTALL_PACKAGES` (a Play bundle: any at all) or exceeds the size budget in [release/limits.sh](../release/limits.sh).

Google is bringing in developer verification for apps installed outside Play, first in a few countries from September 2026 and worldwide in 2027. Register in the Android Developer Console before then, or installs from itch.io and GitHub get harder.

## Only you can do

1. Create a Google Play developer account (one-time fee).
2. Create a signing key once, and keep it safe and out of git:
   ```bash
   keytool -genkeypair -v -keystore gully-release.keystore -alias gully -keyalg RSA -keysize 2048 -validity 10000
   ```
3. Build the bundle Play wants:
   ```bash
   sh scripts/build-android.sh release
   ```
4. Host the [privacy policy](privacy-policy.md), fill in Play's data safety (no data collected) and content rating forms, and upload screenshots.
5. New personal accounts must run a closed test before going public. Check Play Console for the current rule.

The game has no ads or purchases, so it earns nothing as built. Both were removed after version 0.1; see the history of `feat/1-first-playable` to bring them back.

The package name `com.krafterlabs.gullygetaway` cannot change after the first upload. Raise `version/code` in `game/export_presets.cfg` for each upload.
