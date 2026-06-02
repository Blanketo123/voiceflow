#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-0.0.0-dev}"
APP_NAME="VoiceFlow"
BUNDLE_ID="com.blankenagelallgemein.voiceflow"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> swift build -c release --arch arm64"
swift build -c release --arch arm64

BUILT_BIN="$(swift build -c release --arch arm64 --show-bin-path)/$APP_NAME"
test -f "$BUILT_BIN"

DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BUILT_BIN" "$APP/Contents/MacOS/$APP_NAME"

sed "s/__VERSION__/$VERSION/g" Resources/Info.plist > "$APP/Contents/Info.plist"

echo "==> ad-hoc deep codesign"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

echo "==> built: $APP"
