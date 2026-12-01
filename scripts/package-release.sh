#!/bin/zsh
# Builds dist/Glori.app and zips it as dist/Glori-<version>.zip for a GitHub release.
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
cd "$PROJECT_DIR"

./scripts/build-app.sh >/dev/null

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
ZIP="dist/Glori-$VERSION.zip"

rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent dist/Glori.app "$ZIP"
shasum -a 256 "$ZIP" | tee "$ZIP.sha256"
echo "$ZIP"
