---
title: Releasing to Google Play
description: What the pipeline does and what only the owner can do.
updatedAt: 2026-12-24
---

# Releasing to Google Play

## Automatic

The `android` workflow tests the game and uploads a debug APK on every pull request. Download it from the run's artifacts.

## GitHub release

Raise `config/version`, add its section to [CHANGELOG.md](../CHANGELOG.md), merge, then run the `release` workflow on `main` from the Actions tab. The APK is signed with a throwaway key, so it is a test build.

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
