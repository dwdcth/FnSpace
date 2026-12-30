#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
APP_DIR="/Applications/FnSpace.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICON_TOOL="/tmp/fnspace_make_icon"
ICONSET_DIR="/tmp/FnSpace.iconset"

pkill -x FnSpace 2>/dev/null || true
rm -rf "$APP_DIR" "$ICON_TOOL" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

/usr/bin/clang \
  -O2 \
  -Wall -Wextra \
  -arch arm64 \
  -mmacosx-version-min=14.0 \
  -framework ApplicationServices \
  -framework CoreFoundation \
  -framework CoreGraphics \
  "$SCRIPT_DIR/main.c" \
  -o "$MACOS_DIR/FnSpace"

/usr/bin/clang \
  -fobjc-arc \
  -O2 \
  -Wall -Wextra \
  -arch arm64 \
  -mmacosx-version-min=14.0 \
  -framework AppKit \
  "$SCRIPT_DIR/make_icon.m" \
  -o "$ICON_TOOL"

"$ICON_TOOL" "$ICONSET_DIR"
/usr/bin/iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
cp "$ICONSET_DIR/icon_256x256.png" /tmp/fnspace_icon_preview.png
rm -rf "$ICON_TOOL" "$ICONSET_DIR"

cp "$SCRIPT_DIR/Info.plist" "$CONTENTS_DIR/Info.plist"
printf 'APPL????' > "$CONTENTS_DIR/PkgInfo"

codesign --force --sign - --identifier local.fnspace.voicekey "$APP_DIR"
xattr -dr com.apple.quarantine "$APP_DIR" 2>/dev/null || true
codesign -v "$APP_DIR"
touch "$APP_DIR"
echo "Built and signed: $APP_DIR"
