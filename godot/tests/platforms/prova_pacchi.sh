#!/bin/bash
# Vola tutti i quadri con i soli pacchi della versione web (vedi prova_pacchi.gd): tests/platforms/prova_pacchi.sh
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"
pacchi="$(mktemp -d)"
trap 'rm -rf "$pacchi"' EXIT
godot="${GODOT:-godot}"
"$godot" --headless --path "$qui" --export-pack Web "$pacchi/index.pck" > "$pacchi/esporta.txt" 2>&1 || { tail -20 "$pacchi/esporta.txt"; exit 1; }
"$godot" --headless --path "$qui" --script res://tools/pacchi_web.gd -- "$pacchi"
(cd "$pacchi" && timeout 600 "$godot" --headless --main-pack index.pck --fixed-fps 60 --script "$qui/tests/platforms/prova_pacchi.gd" -- "$pacchi") > "$pacchi/esito.txt" 2>&1 || true
# Le musiche arrivano a volo iniziato: gli avvisi su quelle che mancano sono giusti (alla fine prova_pacchi.gd le conta tutte)
sed -i '/WARNING: Audio: manca \(il brano\|lo strato\)/d' "$pacchi/esito.txt"
if grep -q "ERROR\|WARNING" "$pacchi/esito.txt" || ! grep -q "^FINE" "$pacchi/esito.txt"; then
	grep -A3 "^quadro\|ERROR\|WARNING" "$pacchi/esito.txt" | head -60
	echo "ERRORI"
	exit 1
fi
echo "$(grep -c "^quadro" "$pacchi/esito.txt") quadri e $(grep -c "^volo" "$pacchi/esito.txt") voli con i soli pacchi scaricati"
echo "TUTTO BENE"
