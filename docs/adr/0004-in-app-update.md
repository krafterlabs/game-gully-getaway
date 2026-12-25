---
title: In-app update
description: Why the side-loaded APK checks GitHub and installs updates itself.
updatedAt: 2026-12-25
---

# 0004. In-app update

Status: Accepted

## Context

The game is one APK on GitHub releases. Players learn of a new version only by looking there. Until now the game had no permissions and no network access.

## Decision

[`scripts/update.gd`](../../game/scripts/update.gd) asks GitHub for the latest release once per launch, without a token or any player data. A newer version shows a button on the home screen. A tap downloads the APK into the app's private files, checks it against the SHA-256 digest GitHub lists for the asset, deletes it on a mismatch, and hands a match to Android's installer through Godot's `FileProvider`.

- The APK preset asks for `INTERNET` and `REQUEST_INSTALL_PACKAGES`, and has the `selfupdate` feature that switches the check on.
- The Play bundle has neither: Google Play forbids an app that updates itself. `scripts/check-apk.sh` holds both to this.
- The trimmed engine keeps the `mbedtls` module for HTTPS, adding to the list in [0003](0003-trimmed-engine.md).

## Consequences

- Android installs an update only when it is signed with the same key as the installed app. Until releases use a [kept key](../release.md#signing-key), the installer refuses every update.
- The digest comes from the same place as the file. It catches a broken or swapped download, not a taken-over GitHub account; only the signing key guards against that.
- GitHub sees the player's IP address. `legal.txt` says so.
- The first install asks the player to allow installs from this app.
- A release asset without a digest is not offered.

## Alternatives considered

- Open the release page in the browser: no install permission, but no SHA check in the app.
- Read the `.sha256` file: a second request for the value the digest already gives.
