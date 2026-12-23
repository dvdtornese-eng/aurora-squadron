#!/bin/bash
# Prepara la cartella della prova a due: tools/due/prepara.sh <cartella> [esportazione web già fatta]
# Dentro: il gioco esportato, la pagina della levetta, il server e «Avvia.command» per il Mac.
set -euo pipefail
qui="$(cd "$(dirname "$0")" && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
if [ $# -gt 1 ]; then
	mkdir -p "$out/gioco" && cp -r "$2"/. "$out/gioco/"
else
	"$qui/../esporta_web.sh" "$out/gioco"
fi
mkdir -p "$out/due"
cp "$qui"/gioco.js "$qui"/gioco.css "$qui"/telefono.html "$qui"/telefono.js "$qui"/telefono.css "$out/due/"
cp "$qui/server.py" "$qui/Avvia.command" "$out/"
chmod +x "$out/Avvia.command"
