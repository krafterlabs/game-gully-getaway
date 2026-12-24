# Gaddha Rush

The cross-tool guide. `CLAUDE.md` and `.cursor/rules/` point here.


## Rules

Written once in `.claude/rules/`, with a pointer of the same name in `.cursor/rules/`. CI fails if they drift.

- `engineering.md`: design, dependencies, tests
- `git.md`: branches, commits, merging
- `security.md`: no secrets, least privilege
- `documentation.md`: where docs and decisions live
- `diagrams.md`: draw.io, in `docs/diagrams/`
- `work-tracking.md`: every change has a ticket
- `pull-requests.md`: What, Why, Impact, Release notes
- `writing.md`: crisp writing

## Before you finish

Run `sh scripts/ci.sh`.
