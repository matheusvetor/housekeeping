#!/usr/bin/env bash
# Builds the HousekeepingMac executable and assembles build/Housekeeping.app.
# Usage: ./scripts/build-app.sh [release|debug]
# Signing: ad-hoc by default; set HOUSEKEEPING_SIGN_IDENTITY to use a stable certificate.
set -euo pipefail

cd "$(dirname "$0")/.."

CONFIG="${1:-release}"
SIGN_IDENTITY="${HOUSEKEEPING_SIGN_IDENTITY:--}"
APP="build/Housekeeping.app"

swift build -c "$CONFIG" --product HousekeepingMac
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/HousekeepingMac" "$APP/Contents/MacOS/Housekeeping"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# SwiftPM resource bundles, if any; Bundle.module looks for them in Contents/Resources.
for bundle in "$BIN_DIR"/Housekeeping_*.bundle; do
  [ -e "$bundle" ] && cp -R "$bundle" "$APP/Contents/Resources/"
done
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

codesign --force --sign "$SIGN_IDENTITY" "$APP"

echo "Done: $APP"
