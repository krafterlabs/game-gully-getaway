#!/bin/sh
# tools/make_diagrams.py must write exactly the committed diagrams, or running it would undo them.
set -eu
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
python3 tools/make_diagrams.py "$out"
# the development diagram is drawn by hand
for kept in docs/diagrams/architecture-*.drawio; do
  cmp -s "$out/$(basename "$kept")" "$kept" || {
    echo "tools/make_diagrams.py does not reproduce $kept" >&2
    exit 1
  }
done
