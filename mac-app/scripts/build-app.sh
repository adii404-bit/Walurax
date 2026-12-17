#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Walurax"
BUILD_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
ZIP_PATH="$BUILD_DIR/$APP_NAME-macOS.zip"

cd "$ROOT_DIR"

echo "Building $APP_NAME (release)..."
mkdir -p "$BUILD_DIR" /tmp/aurawall-module-cache
BIN_PATH="$BUILD_DIR/$APP_NAME-bin"
if [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ]; then
  SDK_PATH="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
else
  SDK_PATH="$(xcrun --show-sdk-path)"
fi

swiftc \
  -O \
  -parse-as-library \
  -swift-version 6 \
  -target arm64-apple-macosx14.0 \
  -sdk "$SDK_PATH" \
  -plugin-path /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins \
  -module-cache-path /tmp/aurawall-module-cache \
  -framework AppKit \
  -framework AVFoundation \
  -framework WebKit \
  -framework SwiftUI \
  -framework IOKit \
  -framework ServiceManagement \
  -framework CoreImage \
  -framework ScreenCaptureKit \
  -framework Accelerate \
  -framework CoreMedia \
  -o "$BIN_PATH" \
  "$ROOT_DIR"/Sources/Walurax/*.swift

echo "Generating macOS AppIcon.icns..."
ICON_TMP="/tmp/aurawall-icon-build"
rm -rf "$ICON_TMP"
mkdir -p "$ICON_TMP"

swiftc -sdk "$SDK_PATH" -module-cache-path /tmp/aurawall-module-cache "$ROOT_DIR/scripts/generate-icon.swift" -o "$ICON_TMP/gen-icon"
"$ICON_TMP/gen-icon" "$BUILD_DIR/AppIcon.icns"

echo "Packaging $APP_BUNDLE..."
rm -rf "$APP_BUNDLE" "$ZIP_PATH"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$BUILD_DIR/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
if [ -d "$ROOT_DIR/Resources/Wallpapers" ]; then
  mkdir -p "$APP_BUNDLE/Contents/Resources/Wallpapers"
  cp -R "$ROOT_DIR/Resources/Wallpapers/." "$APP_BUNDLE/Contents/Resources/Wallpapers/"
fi

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>Walurax</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.walurax.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Walurax</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>Walurax uses Apple Events to display and control currently playing tracks in Spotify and Apple Music.</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>Walurax can use your microphone as an audio source for real-time music visualizers.</string>
    <key>NSAudioCaptureUsageDescription</key>
    <string>Walurax captures system audio to animate real-time music visualizers on your desktop.</string>
</dict>
</plist>
EOF

# Ad-hoc sign so macOS lets it launch cleanly locally
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

# Create distributable zip for the website download button
mkdir -p "$ROOT_DIR/../website/downloads"
ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"
cp "$ZIP_PATH" "$ROOT_DIR/../website/downloads/$APP_NAME-macOS.zip"

echo "Done! App bundle: $APP_BUNDLE"
echo "Website download archive: $ROOT_DIR/../website/downloads/$APP_NAME-macOS.zip"
