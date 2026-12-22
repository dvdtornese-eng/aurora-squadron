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
for tipo in iPhone iPad; do
	id="$(xcrun simctl list devices available | grep -E "^ +$tipo" | tail -1 | grep -oE '[0-9A-F-]{36}')"
	xcrun simctl boot "$id" || true
	xcrun simctl bootstatus "$id" -b > /dev/null
	xcrun simctl install "$id" "$app"
	xcrun simctl launch --stdout="$foto/ios_$tipo.txt" --stderr="$foto/ios_$tipo.txt" "$id" "$pacco" --accessibility disabled --accessibility-driver dummy
	sleep "${ATTESA:-40}"
	xcrun simctl io "$id" screenshot "$foto/ios_$tipo.png"
	xcrun simctl spawn "$id" launchctl list | grep -q "$pacco" || { echo "Il gioco si è chiuso da solo su $tipo"; tail -20 "$foto/ios_$tipo.txt"; exit 1; }
	xcrun simctl shutdown "$id"
done
echo "TUTTO BENE"
