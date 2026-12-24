---
title: Architecture
description: Domain model, high-level and low-level views, key sequences and folder layout.
updatedAt: 2026-12-23
---

# Architecture

Replace the example names in each diagram with the real ones.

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
├── .github/         CI, PR checks, code owners
├── docs/            architecture, decisions, TODO
└── scripts/         checks and settings
```
