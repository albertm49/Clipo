#!/usr/bin/env bash
# Compila, instal·la Clipo a /Applications i l'obre.
# Una ruta estable fa que l'inici de sessió automàtic no es trenqui en recompilar.
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/build-app.sh release
# Si la firma ha canviat, el permís d'Accessibilitat que hi ha a Configuració és d'un binari
# que ja no existeix: surt activat però no serveix. L'esborrem perquè Clipo el torni a demanar net.
OLD_REQ="$(codesign -d -r- /Applications/Clipo.app 2>/dev/null | grep designated || true)"
NEW_REQ="$(codesign -d -r- build/Clipo.app 2>/dev/null | grep designated || true)"
pkill -x Clipo 2>/dev/null || true
sleep 0.5
rm -rf /Applications/Clipo.app
cp -R build/Clipo.app /Applications/Clipo.app
if [[ -n "$OLD_REQ" && "$OLD_REQ" != "$NEW_REQ" ]]; then
  tccutil reset Accessibility app.clipo.Clipo >/dev/null 2>&1 || true
  echo "• La firma ha canviat: s'ha esborrat el permís d'Accessibilitat antic (Clipo el tornarà a demanar)."
fi
open /Applications/Clipo.app
echo "✓ Clipo instal·lat a /Applications i obert."
