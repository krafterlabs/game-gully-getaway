---
title: Releasing to Google Play
description: What the pipeline does and what only the owner can do.
updatedAt: 2026-12-24
---

# Releasing to Google Play

## Automatic

The `android` workflow tests the game and uploads a debug APK on every pull request. Download it from the run's artifacts.

## Only you can do

1. Create a Google Play developer account (one-time fee) and an AdMob account.
2. Put your AdMob app ID in `game/project.godot` and your ad unit IDs in `game/ads.cfg`.
3. Create a signing key once, and keep it safe and out of git:
   ```bash
   keytool -genkeypair -v -keystore gaddha-release.keystore -alias gaddha -keyalg RSA -keysize 2048 -validity 10000
   ```
4. Build the bundle Play wants:
   ```bash
   sh scripts/build-android.sh release
   ```
5. Host the [privacy policy](privacy-policy.md), fill in Play's data safety and content rating forms, and upload screenshots.
6. Create these one-time products in Play Console, with your prices. IDs must match exactly.

   | ID | Suggested price | Gives |
   | --- | --- | --- |
   | `remove_ads` | ₹149 | no ads |
   | `coins_1` | ₹49 | 1,000 coins |
   | `coins_2` | ₹199 | 5,500 coins, 3 shields |
   | `coins_3` | ₹499 | 16,000 coins, 10 shields |
   | `coins_4` | ₹1,999 | 75,000 coins, 50 shields, no ads |
   | `coins_5` | ₹9,999 | 450,000 coins, 200 shields, no ads, gold paint |
   | `vehicle_erickshaw`, `vehicle_car`, `vehicle_bike` | ₹29 to ₹199 | that vehicle |

7. Buy each product once with a licence tester account before going public.
8. New personal accounts must run a closed test before going public. Check Play Console for the current rule.

The package name `com.krafterlabs.gaddharush` cannot change after the first upload. Raise `version/code` in `game/export_presets.cfg` for each upload.
