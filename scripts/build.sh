#!/bin/bash
# Builds build/<config>/VitaBuddy.app.
# Usage: scripts/build.sh [--debug | --universal] [--run]
# --universal builds build/universal/VitaBuddy.app, for Apple and Intel Macs.
set -euo pipefail
cd "$(dirname "$0")/.."

config=release
folder=
archs=()
run=false
for arg in "$@"; do
    case "$arg" in
        --debug) config=debug ;;
        --universal) folder=universal; archs=(--arch arm64 --arch x86_64) ;;
        --run) run=true ;;
        *) echo "Usage: scripts/build.sh [--debug | --universal] [--run]" >&2; exit 2 ;;
    esac
done

if [ "$config" = debug ] && [ -n "$folder" ]; then
    echo "Choose --debug or --universal, not both" >&2
    exit 2
fi

# The odd form keeps an empty list from being an error in the bash of macOS.
options=(--configuration "$config" ${archs[@]+"${archs[@]}"})
swift build "${options[@]}" --product VitaBuddy
binary="$(swift build "${options[@]}" --show-bin-path)/VitaBuddy"

app="build/${folder:-$config}/VitaBuddy.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp -R assets/characters "$app/Contents/Resources/Characters"
if [ -f Resources/AppIcon.icns ]; then cp Resources/AppIcon.icns "$app/Contents/Resources/"; fi
cp "$binary" "$app/Contents/MacOS/VitaBuddy"

# macOS ties calendar access to the signature. With a certificate it stays the
# same; without one ("-") the app has to ask again after every build. Neither is
# enough to give the app to other people. Debug builds never need access.
identity=-
if [ "$config" = release ]; then
    found="$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID Application/ { print $2; exit }')"
    identity="${found:--}"
fi
xattr -cr "$app"
codesign --force --sign "$identity" "$app"
echo "Built $app"

if $run; then
    open -n "$app"
fi
