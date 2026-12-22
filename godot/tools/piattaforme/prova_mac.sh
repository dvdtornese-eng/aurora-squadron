#!/bin/bash
# Avvia il gioco su un Mac, lo comanda da tastiera e fotografa lo schermo: tools/piattaforme/prova_mac.sh <AuroraSquadron-Mac.zip> <cartella foto>
# Il Terminale deve avere i permessi «Accessibilità» e «Registrazione schermo» (sui computer di GitHub ci sono già).
set -euo pipefail
zip="$1"; mkdir -p "$2"; foto="$(cd "$2" && pwd)"; n=0
dove="$(mktemp -d)"; dati="$HOME/Library/Application Support/AuroraSquadron"
ditto -x -k "$zip" "$dove"
app="$dove/Aurora Squadron.app"
codesign --verify --deep --strict "$app"
echo "firma valida, processori: $(lipo -archs "$app/Contents/MacOS/Aurora Squadron")"

avvia() { open -n "$app" --args --print-fps; sleep "${ATTESA:-15}"; }
scatta() {
	pgrep -f "$app" >/dev/null || { echo "Il gioco si è chiuso da solo prima di «$1»"; cat "$dati/logs/godot.log"; exit 1; }
	n=$((n + 1)); screencapture -x -t jpg "$foto/mac_$(printf %02d $n)_$1.jpg"
	echo "foto $1  memoria $(($(ps -o rss= -p "$(pgrep -f "$app" | head -1)") / 1024)) MB"
}
tasto() { osascript -e "tell application \"System Events\" to key code $1"; }
INVIO=36; ESC=53; SPAZIO=49

avvia; scatta titolo
tasto $INVIO; sleep 4; scatta menu
tasto $INVIO; sleep 4; scatta hangar
tasto $INVIO; sleep 15; scatta volo
tasto $SPAZIO; sleep 8; scatta volo_comandi
tasto $ESC; sleep 3; scatta pausa
osascript -e 'tell application id "it.tornil.aurorasquadron" to quit' || pkill -f "$app"
sleep 4; cp "$dati/logs/godot.log" "$foto/mac_1.log"
avvia; scatta secondo_avvio
pkill -f "$app"; sleep 2; cp "$dati/logs/godot.log" "$foto/mac_2.log"
grep -h "FPS" "$foto/mac_1.log" | sort | uniq -c | sort -rn | head -5
if grep -nE "ERROR" "$foto"/mac_*.log | grep -vi "audio" | head -20 | grep .; then echo "Errori nel registro del gioco"; exit 1; fi
echo "TUTTO BENE"
