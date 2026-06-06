#!/bin/bash
set -euo pipefail

VERSION="${1:-0.1.0}"
BUILD_NUMBER="${2:-1}"
APP_NAME="Twisky"
IDENTITY="${3:--}"

APP_BUNDLE=".build/$APP_NAME.app"
ZIP_PATH=".build/$APP_NAME-$VERSION.zip"
DMG_PATH=".build/$APP_NAME-$VERSION.dmg"

echo "Building release $VERSION (build $BUILD_NUMBER)..."

make sign IDENTITY="$IDENTITY"

echo "Creating ZIP archive..."
ditto -c -k --keepParent "$APP_BUNDLE" "$ZIP_PATH"

echo "Creating DMG..."
mkdir -p .build/dmg
cp -R "$APP_BUNDLE" .build/dmg/
ln -s /Applications .build/dmg/Applications
hdiutil create -volname "$APP_NAME" \
    -srcfolder .build/dmg \
    -ov -format UDZO \
    "$DMG_PATH"
rm -rf .build/dmg

echo "✅ Release artifacts:"
echo "   ZIP: $ZIP_PATH"
echo "   DMG: $DMG_PATH"
