#!/usr/bin/env bash
# Desfà el truc del README: les captures (⌘⇧3 / ⌘⇧4) tornen a guardar-se com a fitxer
# (a l'Escriptori, el comportament per defecte de macOS) en lloc d'anar al porta-retalls.
set -euo pipefail
defaults delete com.apple.screencapture target 2>/dev/null || true
killall SystemUIServer
echo "✓ Les captures tornen a guardar-se com a fitxer a l'Escriptori."
