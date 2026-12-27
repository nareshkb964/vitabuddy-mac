#!/bin/bash
# Makes build/VitaBuddy-<version>.dmg, for Apple and Intel Macs, and checks it.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build.sh --universal
version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
dmg="build/VitaBuddy-$version.dmg"

work="$(mktemp -d)"
mounted=false
cleanup() {
    if $mounted; then hdiutil detach -quiet "$work/mount" || return; fi
    rm -rf "$work"
}
trap cleanup EXIT

# The user drags the app onto the link beside it.
mkdir "$work/content" "$work/mount"
ditto build/universal/VitaBuddy.app "$work/content/VitaBuddy.app"
ln -s /Applications "$work/content/Applications"
hdiutil create -quiet -ov -fs HFS+ -format UDZO -volname VitaBuddy -srcfolder "$work/content" "$dmg"

# What the user gets must be whole and still signed.
hdiutil verify -quiet "$dmg"
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$work/mount" "$dmg"
mounted=true
codesign --verify --deep --strict "$work/mount/VitaBuddy.app"
for arch in arm64 x86_64; do
    lipo "$work/mount/VitaBuddy.app/Contents/MacOS/VitaBuddy" -verify_arch "$arch"
done
[ -L "$work/mount/Applications" ]
echo "Made $dmg"
