---
paths:
  - "docs/**"
  - "README.md"
---

# Documentation

- Docs live in `docs/`. Each page has frontmatter with `title`, `description` and `updatedAt` (`YYYY-MM-DD`).
- Every doc set (the root docs, and the docs of each app or package that has its own) shows its folder tree layout. Update the tree when folders change.
- `docs/architecture.md` holds the domain model, high-level, low-level and sequence diagrams.
- A decision that is costly to reverse gets an ADR in `docs/adr/`, copied from `0000-template.md`. Accepted ADRs are superseded, not rewritten.
- Open work goes in `docs/TODO.md`.
- Update the docs in the same pull request as the behaviour they describe.
