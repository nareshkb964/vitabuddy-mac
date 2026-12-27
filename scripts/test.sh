#!/bin/bash
# Usage: scripts/test.sh [unit|e2e|all]   (default: all)
# Builds once, then runs the suites side by side.
set -euo pipefail
cd "$(dirname "$0")/.."

suite="${1:-all}"
case "$suite" in
    unit | e2e | all) ;;
    *) echo "Usage: scripts/test.sh [unit|e2e|all]" >&2; exit 2 ;;
esac

swift build --build-tests

pids=()
if [ "$suite" != e2e ]; then
    swift test --skip-build --filter VitaBuddyCoreTests &
    pids+=($!)
fi
# The character really walks across the screen while these run.
if [ "$suite" != unit ]; then
    scripts/build.sh --debug
    VITABUDDY_APP="$PWD/build/debug/VitaBuddy.app" \
        swift test --skip-build --parallel --filter VitaBuddyE2ETests &
    pids+=($!)
fi

status=0
for pid in "${pids[@]}"; do
    wait "$pid" || status=1
done
[ "$status" = 0 ] && echo "Tests passed ($suite)" || echo "Tests FAILED ($suite)" >&2
exit "$status"
