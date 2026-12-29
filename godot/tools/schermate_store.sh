#!/usr/bin/env bash
# Scatta le schermate candidate per l'App Store: tools/schermate_store.sh <iphone|ipad> <cartella vuota>
# Partite vere, giocate dal giocatore simulato, con la disposizione del telefono: dito, tacca, niente comandi da computer.
# Lavora su una copia del progetto e non tocca il repository. Linux con xvfb-run; motore in GODOT (di serie ~/godot/godot). Circa dieci minuti.
# Alla fine si scelgono a occhio le otto da caricare.
set -euo pipefail
case "${1:-}" in
	iphone) misura=1206x2622; export FOTO_PUNTI=874,62,34 ;;      # altezza in punti, margine in alto, margine in basso
	ipad) misura=2064x2752; export FOTO_PUNTI=1376,24,20 ;;
	*) sed -n '2,5p' "$0"; exit 2 ;;
esac
dove=$(realpath -m "${2:?manca la cartella}")
[ -z "$(ls -A "$dove" 2>/dev/null)" ] || { echo "La cartella $dove non è vuota"; exit 2; }
mkdir -p "$dove"
qui=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-$HOME/godot/godot}
copia=$(mktemp -d)
trap 'rm -rf -- "$copia"' EXIT
cp -r "$qui/." "$copia/"
python3 - "$copia" <<'P'
import pathlib, sys
root = pathlib.Path(sys.argv[1]) / "scripts"
def change(name, old, new):
    file = root / name
    text = file.read_text()
    if text.count(old) != 1:
        sys.exit(f"{name}: non trovo più «{old}», aggiornare tools/schermate_store.sh")
    file.write_text(text.replace(old, new))
change("services/web_page.gd", 'return DisplayServer.window_get_size().y / maxf(1.0, DisplayServer.screen_get_scale()) if', 'return float(OS.get_environment("FOTO_PUNTI").get_slice(",", 0)) if')
change("ui/game_ui.gd", '\tif not OS.has_feature("mobile") or DisplayServer.get_name() == "headless":\n\t\treturn view\n',
       '\tvar foto := OS.get_environment("FOTO_PUNTI").split_floats(",")\n\tif foto.size() == 3:\n'
       '\t\treturn view.grow_individual(0.0, -view.size.y * foto[1] / foto[0], 0.0, -view.size.y * foto[2] / foto[0])\n')
for file in root.rglob("*.gd"):
    text = file.read_text()
    file.write_text(text.replace('OS.has_feature("mobile")', "true").replace('OS.has_feature("pc")', "false"))
P
cd "$copia"
"$godot" --headless --path . --import > "$dove/import.log" 2>&1
scatta() {      # scatta <nome> <script> <opzioni…>
	local nome=$1 script=$2; shift 2
	xvfb-run -a "$godot" --path . --audio-driver Dummy --fixed-fps 60 --script "res://tests/$script.gd" -- "misura=$misura" "cartella=$dove/$nome" "$@" > "$dove/$nome.log" 2>&1 || echo "$nome: uscita $?"
}
volo() { local nome=$1; shift; scatta "$nome" collaudo/partita_fotografata ogni=1.5 "$@"; }
volo volo sortita=11 pilota=marco dal=44 max=52 &
volo magnatoll sortita=42 pilota=mei dal=128 max=136 &
volo hive-mind sortita=113 pilota=vega dal=113 max=118 &
volo zombie quadro=20 ondata=6 pilota=greta dal=28 max=50 &
wait
scatta mossa-stella foto_poteri piloti=mei,sora grado=5 istanti=0.35,0.55,0.8 quadro=1 &
scatta menu ui/foto_schermate viste=workshop,sorties,hangar vinti=30 sortita=42 pilota=mei vernice=paint:crimson,pattern:flames carriera=60000 &
wait
grep -l "SCRIPT ERROR" "$dove"/*.log && exit 1
find "$dove" -name '*.jpg' | wc -l | sed 's/$/ foto/'
