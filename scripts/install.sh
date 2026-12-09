#!/usr/bin/env bash
# Compila, instal·la Clipo a /Applications i l'obre.
# Una ruta estable fa que l'inici de sessió automàtic no es trenqui en recompilar.
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/build-app.sh release
pkill -x Clipo 2>/dev/null || true
sleep 0.5
rm -rf /Applications/Clipo.app
cp -R build/Clipo.app /Applications/Clipo.app
open /Applications/Clipo.app
echo "✓ Clipo instal·lat a /Applications i obert."
