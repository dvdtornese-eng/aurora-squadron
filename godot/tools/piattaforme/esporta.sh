#!/bin/bash
# Versioni da scaricare: tools/piattaforme/esporta.sh <cartella di arrivo> [Windows macOS Linux Android «Android Play» iOS]
# Senza altri nomi fa le prime quattro. Android vuole la chiave nelle variabili GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}
# e l'SDK in ANDROID_HOME. Non lanciarlo dentro il repository: Godot ci scriverebbe la sua cartella .godot (nel cloud non importa).
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"; shift
[ $# -gt 0 ] || set -- Windows macOS Linux Android
godot="${GODOT:-godot}"
declare -A nome=([Windows]=AuroraSquadron.exe [macOS]=AuroraSquadron-Mac.zip [Linux]=AuroraSquadron.x86_64
	[Android]=AuroraSquadron-Android.apk ["Android Play"]=AuroraSquadron-Play.aab [iOS]=ios/AuroraSquadron.ipa)

if [[ " $* " == *Android* ]]; then
	java="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
	cartella="${XDG_CONFIG_HOME:-$HOME/.config}/godot"; file="$cartella/editor_settings-4.8.tres"
	mkdir -p "$cartella"
	[ -f "$file" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$file"
	sed -i '/^export\/android\/\(android\|java\)_sdk_path/d' "$file"
	printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "${ANDROID_HOME:?SDK di Android}" "$java" >> "$file"
fi

"$godot" --headless --path "$qui" --import > "$out/importa.txt" 2>&1
! grep "SCRIPT ERROR" "$out/importa.txt" || exit 1
rm "$out/importa.txt"
risorse="$(cd "$qui" && find resources data -name '*.tres' | sort | sed 's#^#res://#')"
valori() { "$godot" --headless "$@" --script "$qui/tests/risorse_esportate.gd" -- $risorse 2>/dev/null | grep '^RISORSA'; }

for p in "$@"; do
	f="$out/${nome[$p]}"; mkdir -p "$(dirname "$f")"
	altro=()
	if [ "$p" = "Android Play" ] && [ ! -d "$qui/android/build" ]; then altro=(--install-android-build-template); fi
	rm -rf "$qui/.godot/exported"
	"$godot" --headless --path "$qui" "${altro[@]}" --export-release "$p" "$f" > "$out/registro.txt" 2>&1 || { tail -40 "$out/registro.txt"; exit 1; }
	if grep -E "^(ERROR|SCRIPT ERROR)" -A3 "$out/registro.txt"; then exit 1; fi
	rm "$out/registro.txt"
	if [ "$p" = Linux ]; then
		# Le risorse nel pacco devono avere gli stessi valori del progetto. È lo stesso pacco per tutti: basta guardarne uno.
		diff <(valori --path "$qui") <(cd "$out" && valori --main-pack "$f") || { echo "Il pacco ha perso dei valori" >&2; exit 1; }
	fi
	# Un .exe scaricato da solo viene spesso bloccato dal browser; in uno zip no. Lo zip conserva anche il permesso di avvio su Linux.
	case "$p" in
		Windows) (cd "$out" && zip -qm AuroraSquadron-Windows.zip AuroraSquadron.exe) ;;
		Linux) (cd "$out" && zip -qm AuroraSquadron-Linux.zip AuroraSquadron.x86_64) ;;
		Android) rm -f "$f.idsig" ;;
	esac
done
ls -l "$out"
