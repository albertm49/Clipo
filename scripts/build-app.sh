#!/usr/bin/env bash
# Compila amb SwiftPM i empaqueta un Clipo.app executable (LSUIElement + firma ad-hoc).
# Ús: ./scripts/build-app.sh [release|debug] [--universal]
#   --universal: binari per a Apple Silicon i Intel (per a les descàrregues).
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="${1:-release}"
ARCH_FLAGS=()
if [[ "${2:-}" == "--universal" ]]; then ARCH_FLAGS=(--arch arm64 --arch x86_64); fi
swift build -c "$CONFIG" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN_DIR="$(swift build -c "$CONFIG" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"} --show-bin-path)"

APP="build/Clipo.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Clipo" "$APP/Contents/MacOS/Clipo"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R Resources/*.lproj "$APP/Contents/Resources/"   # traduccions (ca, en, es)

# Firma ad-hoc: suficient per executar en local.
# Nota: cada recompilació canvia la identitat i macOS pot demanar de nou el permís d'Accessibilitat.
# --options runtime (hardened runtime): impedeix injectar codi dins de Clipo (DYLD_INSERT_LIBRARIES…),
# important perquè Clipo pot tenir el permís d'Accessibilitat.
codesign --force --options runtime --sign - "$APP" >/dev/null

echo "✓ $APP llest. Obre'l amb: open $APP"
