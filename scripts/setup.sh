#!/bin/bash
# Run once after cloning: turns on the git hooks.
set -euo pipefail
cd "$(dirname "$0")/.."

git config core.hooksPath .githooks
echo "Git hooks are on (.githooks)"
