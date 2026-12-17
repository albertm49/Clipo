#!/usr/bin/env bash
# Genera build/Clipo.zip (app universal) llest per pujar a una Release de GitHub.
# Ús: ./scripts/release.sh
set -euo pipefail
cd "$(dirname "$0")/.."

# Per publicar, només un Developer ID (o ad-hoc): un certificat Apple Development no és per distribuir
# i a més hi aniria el teu correu dins de la firma.
if [[ -z "${CLIPO_SIGN_IDENTITY:-}" ]]; then
  CLIPO_SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null \
    | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -1)"
  export CLIPO_SIGN_IDENTITY="${CLIPO_SIGN_IDENTITY:--}"
fi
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
