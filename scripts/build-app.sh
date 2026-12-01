#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
APP_DIR="$PROJECT_DIR/dist/Glori.app"
CONTENTS_DIR="$APP_DIR/Contents"
GLORI_MODULE_CACHE="$PROJECT_DIR/.build/glori-module-cache"

export CLANG_MODULE_CACHE_PATH="$GLORI_MODULE_CACHE/clang"
export SWIFTPM_MODULECACHE_OVERRIDE="$GLORI_MODULE_CACHE/swiftpm"

cd "$PROJECT_DIR"
swift build --disable-sandbox -c release --product Glori
BIN_DIR="$(swift build --disable-sandbox -c release --show-bin-path)"

mkdir -p "$CONTENTS_DIR/MacOS" "$CONTENTS_DIR/Resources"
cp "$BIN_DIR/Glori" "$CONTENTS_DIR/MacOS/Glori"
cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

codesign --force --deep --sign - "$APP_DIR"

echo "$APP_DIR"
