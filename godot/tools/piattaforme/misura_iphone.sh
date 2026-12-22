#!/bin/bash
# Su un Mac con Apple Silicon compila il progetto esportato per iPhone e iPad veri; su un Mac Intel lo avvia in un iPhone e in un iPad simulati.
# Serve Xcode 26, nessun account Apple. tools/piattaforme/prova_iphone.sh <cartella con AuroraSquadron.xcodeproj> <cartella foto>
# I modelli di Godot 4.8 per il simulatore sono solo per processori Intel: SIMULATORE=1 lo prova anche su Apple Silicon.
set -euo pipefail
progetto="$(cd "$1" && pwd)"; mkdir -p "$2"; foto="$(cd "$2" && pwd)"; pacco=it.tornil.aurorasquadron; lavoro="$(mktemp -d)"
xcodebuild -version; xcrun simctl list runtimes | grep iOS || true
compila() { # <nome> <sdk> <destinazione> <processore> [altre opzioni]
	local nome="$1" sdk="$2" dest="$3" cpu="$4"; shift 4
	xcodebuild -project "$progetto/AuroraSquadron.xcodeproj" -scheme AuroraSquadron -configuration Release -sdk "$sdk" -destination "$dest" \
		-derivedDataPath "$lavoro/$nome" ARCHS="$cpu" ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO "$@" build > "$foto/xcode_$nome.log" 2>&1 \
		|| { grep -E "error:|Undefined|referenced from|FAILED" "$foto/xcode_$nome.log" | grep -v "ld: warning" | cut -c1-300 | head -30; exit 1; }
	app="$(find "$lavoro/$nome/Build/Products" -name '*.app' -maxdepth 2 | head -1)"
	echo "$nome: compilato, $(lipo -archs "$app/AuroraSquadron"), $(du -sm "$app" | cut -f1) MB"
}
if [ "$(uname -m)" != x86_64 ] && [ "${SIMULATORE:-}" != 1 ]; then
	compila dispositivo iphoneos "generic/platform=iOS" arm64
	echo "TUTTO BENE (solo compilazione)"; exit 0
fi

# Godot distribuisce AccessKit, la libreria per i lettori di schermo, solo per i simulatori arm64: qui la sostituiscono funzioni vuote.
# Riguarda soltanto questa prova, e il gioco parte con l'accessibilità spenta.
libreria="$(find "$progetto/AuroraSquadron.xcframework" -path '*simulator*' -name libgodot.a)"
nm -u "$libreria" 2>/dev/null | grep -oE '_accesskit_[a-z0-9_]+' | sort -u | sed 's/^_\(.*\)/long \1(void) { return 0; }/' > "$lavoro/vuote.c"
xcrun --sdk iphonesimulator clang -target x86_64-apple-ios15.0-simulator -c "$lavoro/vuote.c" -o "$lavoro/vuote.o"
compila simulatore iphonesimulator "generic/platform=iOS Simulator" x86_64 OTHER_LDFLAGS="$lavoro/vuote.o"
INVIO=36; ESC=53
tasto() { osascript -e 'tell application "Simulator" to activate' -e "tell application \"System Events\" to key code $1" || true; sleep "$2"; }
scatta() { xcrun simctl io "$id" screenshot "$foto/${nome}_$1.png" 2>/dev/null || true; echo "$(date +%T) foto $nome $1, $(grep -c '^@@' "$reg") righe, ultima: $(grep '^@@' "$reg" | tail -1)"; }
prova() { # <nome> <minuti al massimo per decollare> [impostazioni]
	nome="$1"; reg="$foto/$nome.txt"; : > "$reg"
	if [ -n "${3:-}" ]; then
		dati="$(xcrun simctl get_app_container "$id" $pacco data)"; find "$dati" -name '*.cfg' -o -name '*.log' | head
		cartella="$(dirname "$(find "$dati" -name '*.cfg' | head -1)")"; printf '[settings]\n\n%s\n' "$3" > "$cartella/settings.cfg"; ls -la "$cartella"
	fi
	xcrun simctl launch --terminate-running-process --stdout="$reg" --stderr="$reg" "$id" "$pacco" --accessibility disabled --accessibility-driver dummy
	sleep 75; scatta 1_titolo
	tasto $INVIO 15; scatta 2_menu
	tasto $INVIO 15; scatta 3_hangar
	tasto $INVIO 30; scatta 4_attesa
	local fine=$((SECONDS + $2 * 60)) k=0
	while [ $SECONDS -lt $fine ] && ! grep -q "stato PLAY" "$reg"; do sleep 20; k=$((k+1)); [ $((k % 4)) != 0 ] || scatta "4_attesa_$k"; done
	if grep -q "stato PLAY" "$reg"; then for v in a b c; do sleep 15; scatta "5_volo_$v"; done; tasto $ESC 20; scatta 6_pausa; else echo "$nome: mai decollato"; fi
	echo "== $nome"; grep '^@@' "$reg" | grep -E "caricato|aperta|passo|stato (PLAY|PAUSE)|vista true" | head -90 | cut -c1-130
	xcrun simctl terminate "$id" $pacco || true
}
accendi() { xcrun simctl boot "$id" || true; xcrun simctl bootstatus "$id" -b > /dev/null; open -a Simulator --args -CurrentDeviceUDID "$id"; xcrun simctl install "$id" "$app"; }
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool true
giro="$(xcrun simctl list runtimes | grep -oE 'com.apple.CoreSimulator.SimRuntime.iOS-26[0-9-]*' | tail -1)"
id="$(xcrun simctl create piccolo com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation "$giro")"
accendi
prova piccolo 9
prova piccolo_leggero 6 $'quality=1'
xcrun simctl shutdown "$id"
id="$(xcrun simctl list devices available | grep -E "^ +iPhone 1[0-9] Pro " | tail -1 | grep -oE '[0-9A-F-]{36}')"
accendi
prova grande 14
echo FINE
