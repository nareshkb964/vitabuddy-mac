#!/bin/bash
# Checks formatting. Usage: scripts/lint.sh [--fix]
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" = "--fix" ]; then
    swift format --in-place --recursive Package.swift Sources Tests
fi
swift format lint --strict --recursive Package.swift Sources Tests
for script in scripts/*.sh .githooks/*; do
    bash -n "$script"
done
echo "Lint passed"
