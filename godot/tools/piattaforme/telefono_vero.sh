#!/bin/bash
# Costruisce il gioco, lo firma e lo avvia su un iPhone o iPad vero collegato a questo Mac:
#   IOS_TEAM_ID=… tools/piattaforme/telefono_vero.sh <cartella> <UDID del telefono, da «xcrun devicectl list devices»> [argomenti per il gioco]
# Senza UDID compila soltanto, senza firma. Serve l'account Apple dentro Xcode. GODOT è l'eseguibile di Godot 4.8, coi modelli per iOS installati.
# Il pacco di prova ha un nome suo: quello vero resta libero per l'App Store. Il registro del gioco finisce in <cartella>/registro.txt.
set -euo pipefail
qui="$(cd "$(dirname "$0")" && pwd)"; out="$(mkdir -p "$1" && cd "$1" && pwd)"; telefono="${2:-}"; shift; [ $# -eq 0 ] || shift
pacco=it.tornil.aurorasquadron.prova
if [ -n "$telefono" ]; then
	firma=(DEVELOPMENT_TEAM="${IOS_TEAM_ID:?Team ID di Apple}" CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" PROVISIONING_PROFILE_SPECIFIER= -allowProvisioningUpdates -allowProvisioningDeviceRegistration)
	dest="id=$telefono"
else
	firma=(CODE_SIGNING_ALLOWED=NO); dest="generic/platform=iOS"
fi

rm -rf "$out/ios" "$out/AuroraSquadron-progetto-iOS.zip"
"$qui/esporta.sh" "$out" iOS
unzip -q "$out/AuroraSquadron-progetto-iOS.zip" -d "$out"
xcodebuild -project "$out/ios/AuroraSquadron.xcodeproj" -scheme AuroraSquadron -configuration Release -sdk iphoneos -destination "$dest" \
	-derivedDataPath "$out/xcode" PRODUCT_BUNDLE_IDENTIFIER=$pacco "${firma[@]}" build > "$out/xcode.log" 2>&1 \
	|| { grep -E "error:|FAILED" "$out/xcode.log" | cut -c1-300 | head -20; exit 1; }
app="$out/xcode/Build/Products/Release-iphoneos/AuroraSquadron.app"
echo "compilato: $(du -sm "$app" | cut -f1) MB"
[ -n "$telefono" ] || exit 0
xcrun devicectl device install app --device "$telefono" "$app"
xcrun devicectl device process launch --console --terminate-existing --device "$telefono" $pacco -- -- "$@" 2>&1 | tee "$out/registro.txt"
