#!/bin/bash
# Armi raccolte, mosse speciali e tonfi nel browser vero, registrando ciò che esce: tests/web/prova_armi.sh [cartella delle registrazioni]
# Copia il gioco in una cartella di lavoro, ci aggiunge armi_browser.gd, lo esporta e lo ascolta con prova_armi.cjs (serve Playwright per Node). Sei minuti.
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"
lavoro="$(mktemp -d)"
trap 'rm -rf "$lavoro"' EXIT
mkdir "$lavoro/gioco" "$lavoro/sito"
tar -C "$qui" --exclude=./build -cf - . | tar -C "$lavoro/gioco" -xf -
cp "$qui/tests/web/armi_browser.gd" "$lavoro/gioco/scripts/armi_browser.gd"
sed -i 's#^Game="\*res://scripts/core/game.gd"#&\nArmi="*res://scripts/armi_browser.gd"#' "$lavoro/gioco/project.godot"
"$lavoro/gioco/tools/esporta_web.sh" "$lavoro/sito" > "$lavoro/esporta.txt" 2>&1 || { tail -20 "$lavoro/esporta.txt"; exit 1; }
node "$qui/tests/web/prova_armi.cjs" "$lavoro/sito" "$@"
