#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for script in scripts/ci.d/*.sh; do
  echo "==> $script"
  sh "$script"
done
