#!/usr/bin/env bash
# Compila amb SwiftPM i empaqueta un Clipo.app executable (LSUIElement + firma ad-hoc).
# Ús: ./scripts/build-app.sh [release|debug]
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="${1:-release}"
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

APP="build/Clipo.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Clipo" "$APP/Contents/MacOS/Clipo"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# Firma ad-hoc: suficient per executar en local.
# Nota: cada recompilació canvia la identitat i macOS pot demanar de nou el permís d'Accessibilitat.
codesign --force --sign - "$APP" >/dev/null

echo "✓ $APP llest. Obre'l amb: open $APP"
