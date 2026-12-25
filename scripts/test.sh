#!/bin/sh
# The game tests. Godot exits 0 after a script error, so the log is checked too.
set -eu
cd "$(dirname "$0")/.."
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
status=0
"${GODOT:-godot}" --headless --path game -s tests/test.gd >"$log" 2>&1 || status=$?
cat "$log"
if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then
  echo "a script error: the tests did not all run" >&2
  exit 1
fi
exit "$status"
