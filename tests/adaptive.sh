#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
clang -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -framework AppKit -framework Foundation -framework IOKit tests/adaptive.m -o "$tmp/test"
TBKEEP_DIR="$tmp" "$tmp/test"
