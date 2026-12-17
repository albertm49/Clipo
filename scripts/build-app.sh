#!/usr/bin/env bash
# Compila amb SwiftPM i empaqueta un Clipo.app executable (LSUIElement + firma).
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

# Firma. El permís d'Accessibilitat (cua d'enganxar, enganxar automàtic) va lligat a la firma:
# - amb un certificat (Apple Development / Developer ID) el permís es manté entre recompilacions;
# - amb firma ad-hoc ("-") macOS el lliga a l'empremta exacta del binari i cada recompilació el perd.
# CLIPO_SIGN_IDENTITY tria el certificat; "-" força ad-hoc. Si no es diu res, es busca un Apple Development.
IDENTITY="${CLIPO_SIGN_IDENTITY:-}"
if [[ -z "$IDENTITY" ]]; then
  IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null \
    | sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' | head -1)"
  IDENTITY="${IDENTITY:--}"
fi
# --options runtime (hardened runtime): impedeix injectar codi dins de Clipo (DYLD_INSERT_LIBRARIES…),
# important perquè Clipo pot tenir el permís d'Accessibilitat.
codesign --force --options runtime --sign "$IDENTITY" "$APP" >/dev/null
if [[ "$IDENTITY" == "-" ]]; then
  echo "• Firma ad-hoc: en recompilar caldrà tornar a donar el permís d'Accessibilitat."
else
  echo "• Firmat amb: $IDENTITY"
fi

echo "✓ $APP llest. Obre'l amb: open $APP"
