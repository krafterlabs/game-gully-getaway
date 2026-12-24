# Gully Getaway

[![ci](https://github.com/krafterlabs/game-pothole-escaper/actions/workflows/ci.yml/badge.svg)](https://github.com/krafterlabs/game-pothole-escaper/actions/workflows/ci.yml)
[![Conventional Commits](https://img.shields.io/badge/commits-conventional-blue)](docs/development.md)
[![SemVer](https://img.shields.io/badge/versioning-SemVer-blue)](docs/development.md)

<!-- description -->
A 2.5D pothole-dodging runner for Android, built with Godot.


## Play

Download the APK from [Releases](../../releases). What changed: [CHANGELOG.md](CHANGELOG.md).

Swipe left or right to steer, up to hop, down to brake (or to slam down mid-air). Drive up car carriers to ride their decks.

## Build

```bash
godot --headless --path game -s tests/test.gd
```

```bash
sh scripts/build-android.sh debug
```

Needs Godot 4.8, JDK 17 or newer and an Android SDK (`sh scripts/setup-godot.sh` installs Godot and the SDK packages). Releasing: [docs/release.md](docs/release.md).

## Work on it

```bash
git config core.hooksPath .githooks   # once per clone
sh scripts/ci.sh
```

## Where things are

| Path | Holds |
| --- | --- |
| `AGENTS.md` | guide for people and coding agents |
| `.claude/rules/`, `.cursor/rules/` | agent rules |
| `docs/` | [game design](docs/game-design.md), [architecture](docs/architecture.md), [development](docs/development.md), [decisions](docs/adr/index.md), [TODO](docs/TODO.md), [settings](docs/repository-settings.md) |
| `.github/` | CI, PR checks and template, code owners, Dependabot |
| `scripts/` | checks and repository settings |

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)
