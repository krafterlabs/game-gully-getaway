# Contributing

1. Find or open an issue in [krafterlabs/community](https://github.com/krafterlabs/community/issues/new/choose). It is public: put private detail in an issue in the private repository.
2. `git config core.hooksPath .githooks` (once per clone).
3. Branch from the default branch: `<type>/<ticket>-<short-slug>` ([rules](.claude/rules/git.md)).
4. Change code, tests and docs together. Run `sh scripts/ci.sh`.
5. Open a pull request with a [Conventional Commits](docs/development.md#commits) title and the template filled in.
6. Get a code owner review, wait for green CI, squash merge.
