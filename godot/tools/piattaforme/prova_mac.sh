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

avvia() { open -n -o "$foto/mac_fps_$1.txt" "$app" --args --print-fps; sleep "${ATTESA:-15}"; }
scatta() {
	pgrep -f "$app" >/dev/null || { echo "Il gioco si è chiuso da solo prima di «$1»"; cat "$dati/logs/godot.log"; exit 1; }
	n=$((n + 1)); screencapture -x -t jpg "$foto/mac_$(printf %02d $n)_$1.jpg"
	echo "foto $1  memoria $(($(ps -o rss= -p "$(pgrep -f "$app" | head -1)") / 1024)) MB"
}
tasto() { osascript -e "tell application \"System Events\" to key code $1"; }
INVIO=36; ESC=53; SPAZIO=49

avvia 1; scatta titolo
tasto $INVIO; sleep 4; scatta menu
tasto $INVIO; sleep 4; scatta hangar
tasto $INVIO; sleep 30; scatta volo
tasto $SPAZIO; sleep 8; scatta volo_comandi
tasto $ESC; sleep 3; scatta pausa
# «Esci» dal menu del Mac: Godot risponde «annullato» al sistema e poi si chiude da solo
osascript -e 'tell application id "com.strangeskies.aurorasquadron" to quit' 2>/dev/null || true
sleep 4; if pgrep -f "$app" >/dev/null; then echo "Il gioco non si chiude con «Esci»"; exit 1; fi
cp "$dati/logs/godot.log" "$foto/mac_1.log"
avvia 2; scatta secondo_avvio
pkill -f "$app"; sleep 2; cp "$dati/logs/godot.log" "$foto/mac_2.log"
{ grep -h "FPS" "$foto/mac_fps_1.txt" || echo "nessuna misura dei fotogrammi"; } | sort | uniq -c | sort -rn | head -5
if grep -nE "ERROR" "$foto"/mac_*.log | grep -vi "audio" | head -20 | grep .; then echo "Errori nel registro del gioco"; exit 1; fi
echo "TUTTO BENE"
