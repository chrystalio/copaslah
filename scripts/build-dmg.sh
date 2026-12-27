#!/usr/bin/env bash
# Build a Release CopasLah.app and package it as a drag-to-Applications DMG.
# Output: dist/CopasLah-<version>.dmg
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIGURATION="${CONFIGURATION:-Release}"
DIST_DIR="$ROOT/dist"
DERIVED_DATA="$DIST_DIR/build"
DEV_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

mkdir -p "$DIST_DIR"

DEVELOPER_DIR="$DEV_DIR" xcodebuild \
  -project CopasLah.xcodeproj \
  -scheme CopasLah \
  -configuration "$CONFIGURATION" \
  -destination 'platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  build

APP="$DERIVED_DATA/Build/Products/$CONFIGURATION/CopasLah.app"
[ -d "$APP" ] || { echo "error: built app not found at $APP" >&2; exit 1; }

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")"
DMG="$DIST_DIR/CopasLah-$VERSION.dmg"

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

cp -R "$APP" "$STAGING/CopasLah.app"
ln -s /Applications "$STAGING/Applications"

rm -f "$DMG"
if ! diskutil image create from --format UDZO --volumeName "CopasLah $VERSION" "$STAGING" "$DMG" >/dev/null 2>&1; then
  rm -f "$DMG"
  hdiutil create -volname "CopasLah $VERSION" -srcfolder "$STAGING" -ov -format UDZO "$DMG"
fi

echo "Created $DMG"
