#!/bin/bash
# Installa il gioco su un telefono (o emulatore) Android collegato, lo comanda con il dito e il tasto indietro e fotografa lo schermo.
# tools/piattaforme/prova_android.sh <AuroraSquadron.apk> <cartella delle foto>
set -euo pipefail
apk="$1"; foto="$2"; pacco=com.strangeskies.aurorasquadron; n=0
mkdir -p "$foto"
if type -P timeout >/dev/null; then adb() { timeout "${LIMITE:-60}" "$(type -P adb)" "$@"; }; fi      # un comando appeso ferma la prova (sul Mac timeout manca)
passo() { echo "$(date +%T) $1"; }
# Un telefono simulato disegna con il processore: a metà risoluzione il gioco risponde ai comandi in tempi ragionevoli
[ -z "${SCHERMO:-}" ] || { adb shell wm size "$SCHERMO"; adb shell wm density "${DENSITA:-210}"; sleep 3; }
read -r L A < <(adb shell wm size | tail -1 | sed 's/.*: //; s/x/ /')
echo "schermo ${L}x$A, Android $(adb shell getprop ro.build.version.release | tr -d '\r')"

vivo() { adb get-state >/dev/null 2>&1 || { echo "Il telefono non risponde più prima di «$1»"; tail -5 "$foto/tutto.log"; exit 1; }
	adb shell pidof $pacco >/dev/null || { echo "Il gioco si è chiuso da solo prima di «$1»"; adb logcat -d -b crash | tail -40; exit 1; }; }
scatta() {
	vivo "$1"; n=$((n + 1))
	adb exec-out screencap -p > "$foto/and_$(printf %02d $n)_$1.png"
	passo "foto $1  memoria $(adb shell dumpsys meminfo $pacco | awk '/TOTAL PSS/ {print int($3 / 1024)}') MB"
}
tocca() { adb shell input tap $((L * $1 / 1000)) $((A - L * $2 / 1000)); }   # millesimi della larghezza, da sinistra e dal basso
apri() { adb shell monkey -p $pacco -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
avvia() {      # un telefono simulato può metterci da 15 a 60 secondi: si aspetta che Android dica «disegnato»
	local prima; prima=$(grep -c "Fully drawn $pacco" "$foto/tutto.log" || true); apri
	for _ in $(seq 60); do [ "$(grep -c "Fully drawn $pacco" "$foto/tutto.log" || true)" -gt "$prima" ] && break; sleep 2; done
	sleep 8
}

passo "installazione"; LIMITE=300 adb install -r "$apk"
adb shell settings put secure immersive_mode_confirmations confirmed      # senza, il primo avvio è coperto dall'avviso «schermo intero» di Android
adb logcat -c
LIMITE=3000 adb logcat -v time > "$foto/tutto.log" 2>/dev/null &      # resta anche se il telefono si spegne a metà
avvia; scatta titolo
tocca 500 900; sleep 6; scatta menu
tocca 500 400; sleep 8; scatta hangar
tocca 500 110; sleep 75; scatta volo
adb shell input swipe $((L / 2)) $((A * 3 / 5)) $((L / 5)) $((A / 2)) 1500; sleep 8; scatta volo_comandi
adb shell input keyevent KEYCODE_BACK; sleep 4; scatta pausa
adb shell input keyevent KEYCODE_HOME; sleep 5
adb shell am send-trim-memory $pacco MODERATE || true
apri; sleep 10; scatta ritorno
adb logcat -d -s godot:V AndroidRuntime:E DEBUG:F > "$foto/android.log"
adb shell am force-stop $pacco
avvia; scatta secondo_avvio
# Il telefono simulato non rilegge dalla memoria gli shader delle particelle già compilati e li ricompila: Godot lo segna come errore, non lo è.
if grep -nE " E godot|FATAL|SCRIPT ERROR" "$foto/android.log" | grep -vE "Failed to load cached shader, recompiling|at: _load_from_cache" | head -20 | grep .; then echo "Errori nel registro del gioco"; exit 1; fi
echo "TUTTO BENE"
