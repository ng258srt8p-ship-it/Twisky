#!/bin/bash
set -euo pipefail

APP_BUNDLE="$1"
APP_NAME="$2"
BUNDLE_ID="$3"
VERSION="$4"
BUILD_NUMBER="$5"

BIN_DIR="$APP_BUNDLE/Contents/MacOS"
RES_DIR="$APP_BUNDLE/Contents/Resources"

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$BUILD_NUMBER</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>exe</string>
                <string>msi</string>
                <string>bat</string>
            </array>
            <key>CFBundleTypeName</key>
            <string>Windows Executable</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Owner</string>
        </dict>
    </array>
    <key>NSAppleEventsUsageDescription</key>
    <string>Twisky needs to control other processes to manage Windows applications.</string>
    <key>NSCameraUsageDescription</key>
    <string>Twisky needs camera access for Windows applications that use a camera.</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>Twisky needs microphone access for Windows applications that use a microphone.</string>
    <key>SUFeedURL</key>
    <string>https://data.twisky.app/appcast.xml</string>
    <key>SUPublicEDKey</key>
    <string></string>
</dict>
</plist>
EOF

# Copy app icon if available
ICON_SRC="Sources/Twisky/Resources/AppIcon.icns"
if [ -f "$ICON_SRC" ]; then
    cp "$ICON_SRC" "$RES_DIR/AppIcon.icns"
    echo "✅ Icon copied to $RES_DIR/AppIcon.icns"
fi

echo -n "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

echo "✅ Info.plist created at $APP_BUNDLE/Contents/Info.plist"
echo "✅ .app bundle assembled at $APP_BUNDLE"
