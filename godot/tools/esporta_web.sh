#!/bin/bash
# Versione web pronta per una cartella del sito: tools/esporta_web.sh <cartella di arrivo>
# Il pacco dei dati finisce in .bin perché il sito non serve file .pck; la pagina non contiene script (regole di sicurezza del sito).
# Pacco e motore si scaricano compressi (gzip) e li apre shell.js: il sito non comprime da solo i file .bin, e il motore
# passa da 32 a 10 MB. Nel nome c'è l'impronta del contenuto: dopo un aggiornamento nessun browser mescola vecchio e nuovo.
set -euo pipefail
qui="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
rm -f "$out"/data-*.bin "$out"/engine-*.bin "$out"/extra-*.bin
rm -rf "$qui/.godot/exported"      # le risorse convertite in passato non si aggiornano se cambia uno script
"${GODOT:-godot}" --headless --path "$qui" --export-release Web "$out/index.html"
# Le risorse nel pacco devono avere gli stessi valori del progetto
risorse="$(cd "$qui" && find resources data -name '*.tres' | sort | sed 's#^#res://#')"
valori() { "${GODOT:-godot}" --headless "$@" --script "$qui/tests/risorse_esportate.gd" -- $risorse 2>/dev/null | grep '^RISORSA'; }
if ! diff <(valori --path "$qui") <(cd "$out" && valori --main-pack "$out/index.pck"); then
	echo "Il pacco esportato ha perso dei valori: vedi le righe qui sopra" >&2
	exit 1
fi
# I quadri dal 2 in poi stanno in un secondo pacco, che il gioco scarica mentre si vola (vedi scripts/services/extra_pack.gd)
"${GODOT:-godot}" --headless --path "$qui" --script res://tools/secondo_pacco.gd -- "$out/extra.pck"
cp "$qui/platforms/web/shell.css" "$qui/platforms/web/shell.js" "$out/"
rm -f "$out/index.png" "$out/index.icon.png" "$out"/*.import
python3 - "$out" <<'PY'
import gzip, hashlib, json, os, re, sys
out = sys.argv[1]


def mark(name):
	return hashlib.sha256(open(os.path.join(out, name), "rb").read()).hexdigest()[:10]


packed, sizes = {}, {}
for name, label in (("index.pck", "data"), ("index.wasm", "engine"), ("extra.pck", "extra")):
	path = os.path.join(out, name)
	packed[name] = "%s-%s.bin" % (label, mark(name))
	sizes[name] = os.path.getsize(path)
	with open(path, "rb") as whole, open(os.path.join(out, packed[name]), "wb") as small:
		small.write(gzip.compress(whole.read(), 9, mtime=0))
	os.remove(path)
page = os.path.join(out, "index.html")
text = open(page, encoding="utf-8").read()
found = re.search(r'(<script type="application/json" id="config">)(.*?)(</script>)', text, re.S)
config = json.loads(found.group(2))
config["mainPack"] = "index.pck"
config["fileSizes"] = sizes
config["extra"] = {"file": packed["extra.pck"], "size": os.path.getsize(os.path.join(out, packed.pop("extra.pck")))}
sizes.pop("extra.pck")
config["packed"] = packed
text = text[:found.start(2)] + json.dumps(config, separators=(",", ":")) + text[found.end(2):]
text = re.sub(r'<link[^>]*href="index\.icon\.png"[^>]*>\n?', "", text)    # icona doppia, da 700 kB
for name in ("index.js", "shell.js", "shell.css"):
	text, n = re.subn(r'(src|href)="%s"' % re.escape(name), r'\1="%s?v=%s"' % (name, mark(name)), text)
	assert n == 1, name
open(page, "w", encoding="utf-8").write(text)
print("Pronto:", out, "MB", round(sum(os.path.getsize(os.path.join(out, f)) for f in os.listdir(out)) / 1e6, 1))
PY
