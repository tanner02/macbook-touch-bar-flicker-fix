#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
clang -fobjc-arc -Wall -Wextra -framework Foundation probe.m -o "$tmp/probe"
"$tmp/probe"
