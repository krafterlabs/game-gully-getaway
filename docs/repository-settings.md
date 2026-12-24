---
title: Repository settings
description: GitHub settings, and what GitHub Free cannot enforce.
updatedAt: 2026-12-23
---

# Repository settings

Run once, as a repository admin logged in with `gh`:

```bash
sh scripts/apply-repo-settings.sh   # --template only for the template repository
```

It sets squash-only merging (PR title and body as the commit), delete branch on merge and the description from the README. It also creates the `needs-triage` and `epic` labels the issue forms use.

Also by hand:

- [ ] Give `@krafterlabs/developers` and each code owner write access, or CODEOWNERS ignores them
- [ ] Turn on Dependabot alerts

## GitHub Free, private repositories

**Branch rulesets, branch protection, required checks and required code owner review are not enforced.** Anyone with write access can merge a red PR or push to the default branch.

Instead:

| Guard | Covers | Limit |
| --- | --- | --- |
| `.githooks/pre-push` | blocks direct pushes, runs checks | per clone, can be skipped |
| `ci` and `pr` workflows | show failures on every PR | do not block merge |
| Team agreement | review and green before merge | manual |

A private repository's Actions minutes are limited on Free.
