#!/bin/bash
# KHC AudioLink - make the macOS installer (.dmg), ad-hoc signed (no paid Apple account).
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# usage: khc/scripts/package-macos.sh [path to "KHC AudioLink.app"]
# Output: $KHC_BUILD_ROOT/dist/KHC_AudioLink-<version>-macOS.dmg (+ .sha256)
#
# "Ad-hoc" signing seals the app so any change after packaging is detected, but it does not prove
# who made it: macOS still shows "unidentified developer" the first time (right-click > Open).
# Removing that warning needs an Apple Developer ID (99 USD/year) - only with the Bishop's OK.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
ROOT="${KHC_BUILD_ROOT:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build}"
APP="${1:-$ROOT/app-release/SonoBus_artefacts/Release/Standalone/KHC AudioLink.app}"
VERSION="${KHC_VERSION:-1.0.0}"
NAME="KHC_AudioLink-$VERSION-macOS"
DIST="$ROOT/dist"; STAGE="$(mktemp -d "${TMPDIR:-/tmp}/khc-dmg.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
[ -d "$APP" ] || { echo "App not found: $APP (build it first with khc/scripts/build-macos.sh)"; exit 1; }
mkdir -p "$DIST"

# 1. copy + ad-hoc sign (deep: all nested code), then verify
ditto "$APP" "$STAGE/KHC AudioLink.app"
xattr -cr "$STAGE/KHC AudioLink.app"
codesign --force --deep --sign - --timestamp=none "$STAGE/KHC AudioLink.app"
codesign --verify --deep --strict --verbose=1 "$STAGE/KHC AudioLink.app"

# 2. what goes in the window
ln -s /Applications "$STAGE/Applications"
cp "$REPO/khc/installer/README-FIRST.txt" "$STAGE/READ ME FIRST.txt"
cp "$REPO/LICENSE" "$STAGE/LICENSE.txt"
mkdir -p "$STAGE/Licences and source"
cp "$REPO/NOTICE.md" "$REPO/THIRD_PARTY_LICENSES.md" "$REPO/CHANGES-KHC.md" "$STAGE/Licences and source/"
cp -R "$REPO/khc/licenses" "$STAGE/Licences and source/third-party licence texts"
# KHC branding: volume icon = KHC icon
if command -v sips >/dev/null && command -v iconutil >/dev/null; then
  IS="$STAGE/.icon.iconset"; mkdir -p "$IS"
  for s in 16 32 128 256 512; do
    sips -z $s $s "$REPO/images/khc_icon_1024.png" --out "$IS/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) "$REPO/images/khc_icon_1024.png" --out "$IS/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$IS" -o "$STAGE/.VolumeIcon.icns" && rm -rf "$IS"
fi

# 3. build the compressed disk image
rm -f "$DIST/$NAME.dmg"
hdiutil create -volname "KHC AudioLink $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -imagekey zlib-level=9 \
  -ov "$DIST/$NAME.dmg" >/dev/null
codesign --force --sign - "$DIST/$NAME.dmg"
( cd "$DIST" && shasum -a 256 "$NAME.dmg" > "$NAME.dmg.sha256" )
hdiutil verify "$DIST/$NAME.dmg" >/dev/null && echo "verified"
echo "Built: $DIST/$NAME.dmg"; cat "$DIST/$NAME.dmg.sha256"
