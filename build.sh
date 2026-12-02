#!/bin/bash
# Build, sign, and install Folder Peek (host app + Quick Look extension) without Xcode.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
BUILD="$ROOT/build"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
TARGET="arm64-apple-macos13.0"

# Ad-hoc by default (identity signing prompts for keychain access and can hang
# in non-interactive shells). Override with: SIGN_ID="Apple Development: ..." ./build.sh
SIGN_ID="${SIGN_ID:--}"
echo "==> Signing identity: $SIGN_ID"
SIGN_ARG=(--sign "$SIGN_ID")
if [ "$SIGN_ID" = "-" ]; then TS_ARG=(--timestamp=none); else TS_ARG=(--timestamp); fi

rm -rf "$BUILD"
mkdir -p "$BUILD"

echo "==> Compiling Quick Look extension"
swiftc \
  -sdk "$SDK" -target "$TARGET" \
  -module-name FolderPeekQL -parse-as-library -O \
  "$ROOT"/Sources/QL/*.swift "$ROOT"/Sources/Shared/*.swift \
  -o "$BUILD/FolderPeekQL" \
  -framework Quartz -framework AppKit -framework SwiftUI -framework Foundation \
  -Xlinker -e -Xlinker _NSExtensionMain

echo "==> Compiling host app"
swiftc \
  -sdk "$SDK" -target "$TARGET" \
  -module-name FolderPeek -parse-as-library -O \
  "$ROOT"/Sources/App/FolderPeekApp.swift "$ROOT"/Sources/Shared/*.swift \
  -o "$BUILD/FolderPeek" \
  -framework AppKit -framework SwiftUI

echo "==> Assembling bundles"
APP="$BUILD/FolderPeek.app"
EXT="$APP/Contents/PlugIns/FolderPeekQL.appex"
mkdir -p "$APP/Contents/MacOS" "$EXT/Contents/MacOS"
cp "$BUILD/FolderPeek"   "$APP/Contents/MacOS/FolderPeek"
cp "$BUILD/FolderPeekQL" "$EXT/Contents/MacOS/FolderPeekQL"
cp "$ROOT/Sources/App/App-Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Sources/QL/QL-Info.plist"   "$EXT/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp "$ROOT/tools/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

echo "==> Signing (extension first, then app)"
codesign --force "${TS_ARG[@]}" --options runtime \
  "${SIGN_ARG[@]}" --entitlements "$ROOT/Sources/QL/QL.entitlements" "$EXT"
codesign --force "${TS_ARG[@]}" --options runtime \
  "${SIGN_ARG[@]}" --entitlements "$ROOT/Sources/App/App.entitlements" "$APP"

echo "==> Verifying signatures"
codesign --verify --deep --strict --verbose=2 "$APP" || true

echo "==> Build complete: $APP"
