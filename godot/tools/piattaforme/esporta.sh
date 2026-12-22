#!/bin/bash
# Versioni da scaricare: tools/piattaforme/esporta.sh <cartella di arrivo> [Windows macOS Linux Android «Android Play» iOS]
# Senza altri nomi fa le prime quattro. Android vuole la chiave nelle variabili GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}
# e l'SDK in ANDROID_HOME. Non lanciarlo dentro il repository: Godot ci scriverebbe la sua cartella .godot (nel cloud non importa).
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"; shift
[ $# -gt 0 ] || set -- Windows macOS Linux Android
godot="${GODOT:-godot}"
nome() { # il bash del Mac è vecchio: niente elenchi con nome
	case "$1" in
		Windows) echo AuroraSquadron.exe ;; macOS) echo AuroraSquadron-Mac.zip ;; Linux) echo AuroraSquadron.x86_64 ;;
		Android) echo AuroraSquadron-Android.apk ;; "Android Play") echo AuroraSquadron-Play.aab ;; iOS) echo ios/AuroraSquadron.ipa ;;
		*) echo "Versione sconosciuta: $1" >&2; exit 1 ;;
	esac
}

if [[ " $* " == *Android* ]]; then
	java="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
	cartella="${XDG_CONFIG_HOME:-$HOME/.config}/godot"; file="$cartella/editor_settings-4.8.tres"
	mkdir -p "$cartella"
	[ -f "$file" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$file"
	sed -i '/^export\/android\/\(android\|java\)_sdk_path/d' "$file"
	printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "${ANDROID_HOME:?SDK di Android}" "$java" >> "$file"
fi

if [[ " $* " == *" iOS "* ]]; then
	# Godot non esporta per iPhone senza un Team ID di Apple. Quello finto basta per il simulatore; quello vero si passa in IOS_TEAM_ID.
	cp "$qui/export_presets.cfg" "$out/profili.cfg"
	trap 'mv "$out/profili.cfg" "$qui/export_presets.cfg"' EXIT
	riga="application/app_store_team_id=\"${IOS_TEAM_ID:-ABCDE12345}\""
	awk -v riga="$riga" '{print} /^application\/targeted_device_family/ {print riga}' "$out/profili.cfg" > "$qui/export_presets.cfg"
fi

"$godot" --headless --path "$qui" --import > "$out/importa.txt" 2>&1
! grep "SCRIPT ERROR" "$out/importa.txt" || exit 1
rm "$out/importa.txt"
risorse="$(cd "$qui" && find resources data -name '*.tres' | sort | sed 's#^#res://#')"
valori() { "$godot" --headless "$@" --script "$qui/tests/risorse_esportate.gd" -- $risorse 2>/dev/null | grep '^RISORSA'; }

for p in "$@"; do
	f="$out/$(nome "$p")"; mkdir -p "$(dirname "$f")"
	altro=""      # Google Play vuole un pacco costruito con Gradle, dai sorgenti Android di Godot
	if [ "$p" = "Android Play" ] && [ ! -d "$qui/android/build" ]; then altro=--install-android-build-template; fi
	rm -rf "$qui/.godot/exported"
	"$godot" --headless --path "$qui" $altro --export-release "$p" "$f" > "$out/registro.txt" 2>&1 || { tail -40 "$out/registro.txt"; exit 1; }
	# L'unico errore innocuo: Godot che cerca un'impostazione dell'editor quando l'editor è già chiuso
	if grep -E "^(ERROR|SCRIPT ERROR)" -A3 "$out/registro.txt" | grep -vE "EditorSettings not instantiated|_EDITOR_GET" | grep -E "ERROR" -A3; then exit 1; fi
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
		iOS) (cd "$out" && zip -qrmy AuroraSquadron-progetto-iOS.zip ios) ;;      # progetto da aprire con Xcode
	esac
done
ls -l "$out"
