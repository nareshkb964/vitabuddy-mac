#!/bin/bash
# Draws Resources/AppIcon.icns again. Needed only when the character changes.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build.sh --debug
iconset="build/AppIcon.iconset"
rm -rf "$iconset"
mkdir -p "$iconset"
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --icon "$iconset"
iconutil --convert icns --output Resources/AppIcon.icns "$iconset"
echo "Wrote Resources/AppIcon.icns"
