# Release settings

| Setting | Where |
| --- | --- |
| Size budget and target API | [limits.sh](limits.sh) |
| What is packed, permissions, version | [game/export_presets.cfg](../game/export_presets.cfg) (Godot needs it there) |
| Renderer, resolution, texture compression | [game/project.godot](../game/project.godot) |
| Which engine parts are compiled | [scripts/build-engine.sh](../scripts/build-engine.sh) |
| One APK for every phone | [scripts/build-android.sh](../scripts/build-android.sh) |

How to release: [docs/release.md](../docs/release.md).
