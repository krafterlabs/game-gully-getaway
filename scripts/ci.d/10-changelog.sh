#!/bin/sh
# The version being built must be described in CHANGELOG.md, or it cannot be released.
sh scripts/release.sh --notes-only >/dev/null
