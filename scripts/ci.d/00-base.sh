#!/bin/sh
set -eu

fail() {
  echo "$1" >&2
  exit 1
}

for file in README.md AGENTS.md CLAUDE.md SECURITY.md CONTRIBUTING.md .gitignore .editorconfig \
  .github/CODEOWNERS .github/pull_request_template.md docs/architecture.md docs/development.md \
  docs/TODO.md docs/adr/index.md docs/adr/0000-template.md; do
  [ -f "$file" ] || fail "missing $file"
done

for rule in .claude/rules/*.md; do
  name="$(basename "$rule" .md)"
  grep -qs "@.claude/rules/$name.md" ".cursor/rules/$name.mdc" || fail "$rule has no pointer in .cursor/rules/$name.mdc"
done

for pointer in .cursor/rules/*.mdc; do
  name="$(basename "$pointer" .mdc)"
  grep -q "@AGENTS.md" "$pointer" && continue
  [ -f ".claude/rules/$name.md" ] || fail "$pointer has no rule in .claude/rules/$name.md"
done

for adr in docs/adr/[0-9]*.md; do
  grep -q "($(basename "$adr"))" docs/adr/index.md || fail "$adr is not listed in docs/adr/index.md"
done

# Third-party actions run with this repository's token: pin them to a commit.
unpinned="$(grep -rhE '^[[:space:]]*(-[[:space:]]+)?uses:' .github/workflows .github/actions |
  grep -vE 'uses:[[:space:]]+(\./|[^@[:space:]]+@[0-9a-f]{40}([[:space:]]|$))' || true)"
[ -z "$unpinned" ] || fail "pin these actions to a full commit SHA:
$unpinned"

if grep -rl '^```mermaid' docs >/dev/null 2>&1; then
  fail "draw diagrams in draw.io, not Mermaid: $(grep -rl '^```mermaid' docs | tr '\n' ' ')"
fi

find docs -name '*.drawio' | while read -r source; do
  [ -f "${source%.drawio}.svg" ] || fail "$source has no exported .svg"
done
