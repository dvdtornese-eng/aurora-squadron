#!/bin/bash
# Scarica Godot 4.8 ufficiale per Linux e controlla l'impronta: tools/installa_godot.sh <cartella> [modelli di esportazione da tenere]
# Esempio: tools/installa_godot.sh ~/godot web_nothreads_release.zip   → poi il comando è <cartella>/godot
set -euo pipefail
dove="$(mkdir -p "$1" && cd "$1" && pwd)"; shift
base=https://github.com/godotengine/godot/releases/download/4.8-stable
modelli="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"

prendi() { # file, impronta SHA512 ufficiale
	curl -fsSL --retry 4 -o "$dove/$1" "$base/$1"
	echo "$2  $dove/$1" | sha512sum -c --quiet
}

if [ ! -x "$dove/godot" ]; then
	prendi Godot_v4.8-stable_linux.x86_64.zip 3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
	unzip -oq "$dove/Godot_v4.8-stable_linux.x86_64.zip" -d "$dove"
	mv "$dove/Godot_v4.8-stable_linux.x86_64" "$dove/godot"
	rm "$dove/Godot_v4.8-stable_linux.x86_64.zip"
fi
mancano=()
for f in "$@"; do [ -e "$modelli/$f" ] || mancano+=("templates/$f"); done
if [ ${#mancano[@]} -gt 0 ]; then
	prendi Godot_v4.8-stable_export_templates.tpz 1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307
	mkdir -p "$modelli"
	unzip -oqj "$dove/Godot_v4.8-stable_export_templates.tpz" templates/version.txt "${mancano[@]}" -d "$modelli"
	rm "$dove/Godot_v4.8-stable_export_templates.tpz"
fi
"$dove/godot" --version
