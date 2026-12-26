---
title: Architecture
description: Domain model, high-level and low-level views, key sequences and folder layout.
updatedAt: 2026-12-25
---

# Architecture

One Godot app on the phone. It has no ads or purchases. Its only network use is the [update check](adr/0004-in-app-update.md) (`scripts/update.gd`), off in the Play build.

## Domain model

![Domain model](diagrams/architecture-domain-model.svg)

Edit: [`architecture-domain-model.drawio`](diagrams/architecture-domain-model.drawio)

## High-level design

![High-level design](diagrams/architecture-high-level-design.svg)

Edit: [`architecture-high-level-design.drawio`](diagrams/architecture-high-level-design.drawio)

## Low-level design

![Low-level design](diagrams/architecture-low-level-design.svg)

Edit: [`architecture-low-level-design.drawio`](diagrams/architecture-low-level-design.drawio)

See [game design](game-design.md) for the chase and vehicle rules.

## Graphics

- `scripts/progression.gd` holds the score, XP, perk and unlock numbers; `main.gd` spends and saves them.
- `scripts/stages.gd` says what each stage brings; `missions.gd` and `scores.gd` hold goals and boards. None of them touches the scene.
- `scripts/i18n.gd` holds the text in five languages; `hud.gd` draws the screens.
- Rules run on fixed 60 Hz physics ticks (`main.gd` `_physics_process`). Godot's physics interpolation draws between ticks; `world.gd` does the same for the road shader. A node that jumps calls `reset_physics_interpolation()`.
- `hills.gd`: the hill road behind the portal
- At load `main.gd` draws one of every material behind a cover, so no shader compiles mid-run. A new world material goes into `warm_up` in `world.gd` or `track.gd`; a test checks it.
- Target: 60 fps, capped, with vsync. Not measured on a phone yet.
- Frame budget: under 200 draw calls and 300k triangles on `tests/bench.gd` (189 and 254k on 2026-12-25; checked by hand, not by CI). Scenery casts no shadows, repeated boxes are one mesh, far towers are instanced, models have LODs.
- `quality.gd` watches the frame rate. After 4 s under 55 fps it lowers the 3D scale to 0.6; after 4 s more it turns shadows off. It never steps back up.
- Rendering is Godot's Compatibility renderer: 3D at 0.75 of the screen resolution with 2x multisampling, 2D screens at full resolution. It has no TAA or FXAA.
- `tools/make_logo.py` renders the logo hero into `tools/art_src/`; `tools/make_media.py` composes the icons and splash from it.
- `tools/make_models.py` builds every model in Blender (`modelkit.py` helpers, `vehicle_models.py`, `scenery_models.py`) and path-traces its ambient occlusion into `game/models/ao/`.
- `look.gd` merges each model's materials into vertex data at load: one matte and one paint draw call per mesh. The renderer has no clear coat, so `bend.gdshader` fakes the paint's reflection.
- Light is PBR: one shadowed sun plus sky and bounce ambient. There is no real-time ray tracing; the Compatibility renderer, chosen for speed, has none.
- Wheels, the driver's `torso` and `head` are separate nodes. `vehicles.gd` turns them and moves the body (sway, squash); `effects.gd` draws dust, wreckage and planks as CPU particles.
- Road, pavement and ground are CC0 photos from Poly Haven (`tools/fetch_textures.py`); the sky is a plain gradient.
- Towers behind the street scroll at a slower pace. The road bend stops at 110 m so they stay put.

## Sequences

![Sequences](diagrams/architecture-sequences.svg)

Edit: [`architecture-sequences.drawio`](diagrams/architecture-sequences.drawio)

## Folder tree layout

Keep it current.

```text
.
├── .claude/         agent rules and skills
├── .cursor/rules/   pointers to the same rules
├── .githooks/       pre-push checks
├── .github/         CI, release, PR checks
├── docs/            architecture, decisions, release, TODO
├── game/            the Godot project
│   ├── art/ audio/ fonts/ models/ shaders/
│   ├── scripts/       GDScript
│   └── tests/         headless tests, frame-cost bench and screenshots
├── graphify-out/    code map of the tools, scripts and docs
├── release/         size budget and pointers to build settings
├── scripts/         checks, setup, engine and Android build
└── tools/           model, media and diagram generators
```
