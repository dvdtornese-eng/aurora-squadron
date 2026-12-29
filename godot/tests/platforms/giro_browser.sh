#!/bin/bash
# Gioca tutti i quadri e i boss nel browser vero, con il motore ridotto e i pacchi della versione web.
#     tests/platforms/giro_browser.sh <cartella delle foto>                 prepara il sito di prova e lo gioca in Chromium (serve Playwright per Node)
#     tests/platforms/giro_browser.sh prepara <cartella del sito>           solo il sito di prova: lo gioca Safari, da computer e da telefono, in .github/workflows/aurora-2d-safari.yml
# Senza scheda grafica dura una decina di minuti. Copia il gioco in una cartella di lavoro e ci aggiunge giro_browser.gd.
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"
lavoro="$(mktemp -d)"
trap 'rm -rf "$lavoro"' EXIT
if [ "$1" = prepara ]; then sito="$2"; else sito="$lavoro/sito"; foto="$1"; fi
mkdir -p "$sito"
tar -C "$qui" --exclude=./build -cf - . | tar -C "$lavoro" -xf -
cp "$lavoro/tests/platforms/giro_browser.gd" "$lavoro/scripts/giro_browser.gd"
sed -i 's#^Game="\*res://scripts/core/game.gd"#&\nGiro="*res://scripts/giro_browser.gd"#' "$lavoro/project.godot"
"$lavoro/tools/esporta_web.sh" "$sito" > "$lavoro/esporta.txt" 2>&1 || { tail -20 "$lavoro/esporta.txt"; exit 1; }
[ "$1" = prepara ] || node "$qui/tests/platforms/giro_browser.cjs" "$sito" "$foto" chromium
