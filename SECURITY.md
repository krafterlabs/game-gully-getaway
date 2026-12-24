# Security

## Report a vulnerability

Tell the code owners (`.github/CODEOWNERS`) privately. Never open an issue for it: `krafterlabs/community` is public.

Include what is affected, how to reproduce it and the impact.

## Rules

- No secrets or personal tokens in the repository. Local values go in `.env`, which is ignored.
- Workflows declare the least `permissions` they need and use the built-in `GITHUB_TOKEN` only.
- Third-party actions are pinned to a full commit SHA; CI enforces it.
- A leaked secret is revoked first, then removed.
