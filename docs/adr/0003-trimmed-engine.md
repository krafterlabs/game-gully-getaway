---
title: Trimmed Android engine
description: Why CI compiles its own Godot engine library, and what it leaves out.
updatedAt: 2026-12-25
---

# 0003. Trimmed Android engine

Status: Accepted

## Context

The official engine library is most of the APK and carries parts the game never uses, Vulkan among them.

## Decision

[`scripts/build-engine.sh`](../../scripts/build-engine.sh) compiles `libgodot_android.so` from the checksummed Godot source for both processor types and puts it inside the official release template. CI and releases run it; the result is cached until the script changes. Debug builds keep the official engine.

Left out, with no source patch:

- Vulkan and the Forward renderers (`rendering_device=no vulkan=no`): the game draws with GLES3.
- Physics, navigation, XR and advanced GUI controls.
- Every module except GDScript, the advanced text server (the Indian languages need it), FreeType, MSDF, SVG, WebP and mbedTLS (HTTPS for the [in-app update](0004-in-app-update.md)).
- Swappy frame pacing: Godot 4.8 uses it only with Vulkan.

Screen reader support (AccessKit) stays.

## Consequences

- The universal APK drops from 68.4 to 51.8 MiB.
- A build with an uncached engine takes much longer.
- Using something that was left out fails on the phone, not in the headless tests, which run on the full editor. Turn it on in the script in the same change.
- A new Godot version needs new checksums in the script.

## Alternatives considered

- `optimize=size`: smaller, but the frame rate matters more.
- Full LTO and a `build_profile`: left out to keep build time and breakage low.
- Gradle's `generateGodotTemplates`: rebuilds Java code that does not change.
