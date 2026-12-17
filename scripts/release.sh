#!/usr/bin/env bash
# Genera build/Clipo.zip (app universal) llest per pujar a una Release de GitHub.
# Ús: ./scripts/release.sh
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/build-app.sh release --universal
rm -f build/Clipo.zip
# ditto conserva la firma i els atributs de l'app (zip normal la pot trencar).
ditto -c -k --keepParent build/Clipo.app build/Clipo.zip

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
echo "✓ build/Clipo.zip (versió $VERSION) — $(du -h build/Clipo.zip | cut -f1)"
lipo -info build/Clipo.app/Contents/MacOS/Clipo
codesign --verify --deep --strict build/Clipo.app && echo "✓ Firma correcta"
codesign -dv build/Clipo.app 2>&1 | grep -q "runtime" && echo "✓ Hardened runtime actiu"
# Empremta per publicar a les notes de la Release: qui baixa el zip pot comprovar que és l'original.
shasum -a 256 build/Clipo.zip | tee build/Clipo.zip.sha256
