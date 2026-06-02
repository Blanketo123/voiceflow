#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-0.0.0-dev}"
APP_NAME="VoiceFlow"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"
DMG="$DIST/$APP_NAME-$VERSION.dmg"

test -d "$APP" || { echo "missing $APP — run make-app.sh first" >&2; exit 1; }

if ! command -v create-dmg >/dev/null 2>&1; then
    echo "create-dmg not found. Install with: brew install create-dmg" >&2
    exit 1
fi

rm -f "$DMG"

echo "==> create-dmg"
create-dmg \
    --volname "$APP_NAME" \
    --window-size 540 360 \
    --icon-size 96 \
    --icon "$APP_NAME.app" 140 170 \
    --app-drop-link 400 170 \
    --skip-jenkins \
    --no-internet-enable \
    "$DMG" \
    "$APP"

echo "==> built: $DMG"
