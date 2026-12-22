#!/bin/bash
# Gioca tutti i quadri e i boss in Chromium, con il motore ridotto e i pacchi della versione web: tests/platforms/giro_browser.sh <cartella delle foto>
# Serve Playwright per Node. Senza scheda grafica dura una decina di minuti. Copia il gioco in una cartella di lavoro e ci aggiunge giro_browser.gd.
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"
foto="$(mkdir -p "$1" && cd "$1" && pwd)"
lavoro="$(mktemp -d)"
trap 'rm -rf "$lavoro"' EXIT
tar -C "$qui" --exclude=./build -cf - . | tar -C "$lavoro" -xf -
cp "$lavoro/tests/platforms/giro_browser.gd" "$lavoro/scripts/giro_browser.gd"
sed -i 's#^Game="\*res://scripts/core/game.gd"#&\nGiro="*res://scripts/giro_browser.gd"#' "$lavoro/project.godot"
"$lavoro/tools/esporta_web.sh" "$lavoro/sito" > "$lavoro/esporta.txt" 2>&1 || { tail -20 "$lavoro/esporta.txt"; exit 1; }
node "$qui/tests/platforms/giro_browser.cjs" "$lavoro/sito" "$foto"
