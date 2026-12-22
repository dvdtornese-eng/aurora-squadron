#!/bin/bash
# Compila il progetto Xcode esportato e avvia il gioco in un iPhone e in un iPad simulati: serve un Mac con Xcode, nessun account Apple.
# tools/piattaforme/prova_iphone.sh <cartella con AuroraSquadron.xcodeproj> <cartella foto>
set -euo pipefail
progetto="$(cd "$1" && pwd)"; mkdir -p "$2"; foto="$(cd "$2" && pwd)"; pacco=it.tornil.aurorasquadron; lavoro="$(mktemp -d)"
xcodebuild -version
xcodebuild -project "$progetto/AuroraSquadron.xcodeproj" -scheme AuroraSquadron -configuration Release -sdk iphonesimulator \
	-destination "generic/platform=iOS Simulator" -derivedDataPath "$lavoro" ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build \
	> "$foto/xcode.log" 2>&1 || { grep -E "error|FAILED" "$foto/xcode.log" | head -30; exit 1; }
app="$(find "$lavoro/Build/Products" -name '*.app' -maxdepth 2 | head -1)"
for tipo in iPhone iPad; do
	id="$(xcrun simctl list devices available | grep -E "^ +$tipo" | tail -1 | grep -oE '[0-9A-F-]{36}')"
	xcrun simctl boot "$id" || true
	xcrun simctl bootstatus "$id" -b > /dev/null
	xcrun simctl install "$id" "$app"
	xcrun simctl launch "$id" "$pacco"
	sleep "${ATTESA:-40}"
	xcrun simctl io "$id" screenshot "$foto/ios_$tipo.png"
	xcrun simctl spawn "$id" launchctl list | grep -q "$pacco" || { echo "Il gioco si è chiuso da solo su $tipo"; exit 1; }
	xcrun simctl shutdown "$id"
done
echo "TUTTO BENE"
