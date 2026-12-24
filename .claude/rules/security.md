# Security

- Never commit secrets or personal tokens, and never ask anyone to create one for CI.
- Workflows declare `permissions` explicitly, least first.
- Pin actions by full commit SHA with the version in a comment.
- Never put untrusted values (titles, bodies, branch names) inside `run:`; pass them through `env`.
- Report vulnerabilities as `SECURITY.md` says, never in a public issue.
