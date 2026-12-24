---
paths:
  - "**/*.md"
  - "**/*.drawio"
---

# Diagrams

- Architecture diagrams are draw.io files in `docs/diagrams/`: `name.drawio` (source) and `name.svg` (export). Pages show the SVG and link the source.
- Never Mermaid, ASCII art or a screenshot. A folder tree is a `text` block, not a diagram.
- To draw or change one, follow the `architecture-docs` skill in `.claude/skills/architecture-docs/`.
- CI fails on a Mermaid block in `docs/` and on a `.drawio` file without its `.svg`.
