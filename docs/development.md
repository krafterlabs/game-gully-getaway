---
title: Development strategy
description: Branching, commits, review, releases and versioning.
updatedAt: 2026-12-23
---

# Development strategy

Trunk based: the default branch is always releasable, branches live a few days at most.

![Development strategy](diagrams/development-development-strategy.svg)

Edit: [`development-development-strategy.drawio`](diagrams/development-development-strategy.drawio)

## Branches

`<type>/<ticket>-<short-slug>`, e.g. `fix/42-login-timeout`. Deleted on merge. The full rule is [`.claude/rules/git.md`](../.claude/rules/git.md).

## Commits

[Conventional Commits](https://www.conventionalcommits.org): `type(scope): summary`, e.g. `fix(auth): reject expired sessions`.

Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `ci`, `build`, `perf`, `revert`. Summary: imperative, at most 72 characters. The body says why; the footer is `Refs <ticket>` or `Closes #N`. Add `!` or `BREAKING CHANGE:` for a breaking change. One logical change per commit.

## Review and merge

- One code owner approval and green `ci` and `pr` checks.
- Squash only. PR title becomes the commit title, PR body the message.

## Releases and versioning

- [SemVer](https://semver.org) tags `vMAJOR.MINOR.PATCH`: breaking, feature, fix. Before 1.0, breaking bumps MINOR.
- Release from the default branch: `gh release create vX.Y.Z --generate-notes`.
- Copy each PR's "Release notes" line into the release when users need it.
