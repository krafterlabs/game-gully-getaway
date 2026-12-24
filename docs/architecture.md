---
title: Architecture
description: Domain model, high-level and low-level views, key sequences and folder layout.
updatedAt: 2026-12-24
---

# Architecture

One Godot app on the phone; the only outside service is AdMob.

## Domain model

![Domain model](diagrams/architecture-domain-model.svg)

Edit: [`architecture-domain-model.drawio`](diagrams/architecture-domain-model.drawio)

## High-level design

![High-level design](diagrams/architecture-high-level-design.svg)

Edit: [`architecture-high-level-design.drawio`](diagrams/architecture-high-level-design.drawio)

## Low-level design

![Low-level design](diagrams/architecture-low-level-design.svg)

Edit: [`architecture-low-level-design.drawio`](diagrams/architecture-low-level-design.drawio)

## Sequences

![Sequences](diagrams/architecture-sequences.svg)

Edit: [`architecture-sequences.drawio`](diagrams/architecture-sequences.drawio)

## Folder tree layout

Keep it current.

```text
.
├── .claude/rules/   agent rules
├── .cursor/rules/   pointers to the same rules
├── .githooks/       pre-push checks
├── .github/         CI, Android build, PR checks
├── docs/            architecture, decisions, release, TODO
├── game/            the Godot project
│   ├── addons/admob/  vendored ad plugin
│   ├── art/ audio/ fonts/ models/ shaders/
│   ├── scripts/       GDScript
│   └── tests/         headless tests and screenshots
├── scripts/         checks, setup and Android build
└── tools/           asset and diagram generators
```
