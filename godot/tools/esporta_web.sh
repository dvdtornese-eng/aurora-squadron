#!/bin/bash
# Versione web pronta per una cartella del sito: tools/esporta_web.sh <cartella di arrivo>
# Il pacco dei dati finisce in .bin perché il sito non serve file .pck; la pagina non contiene script (regole di sicurezza del sito).
# Pacchi e motore sono compressi (gzip) e divisi in pezzi da 1 MB: li scarica e li apre platforms/web/shell.js, che se la linea cade
# ripete solo il pezzo perso. Nel nome di ogni pezzo c'è l'impronta del contenuto: i browser li tengono, e dopo un aggiornamento
# si riscarica solo quello che è cambiato.
set -euo pipefail
qui="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
python3 "$qui/tools/controlla_motore_web.py"
rm -f "$out"/*.bin "$out"/*.pck
# Il motore ridotto non ha le funzioni superate di Godot: nell'editor vanno, sul web il volo non si aprirebbe
if grep -rnE "Image\.create\(" "$qui/scripts"; then
	echo "Sul web Image.create non c'è: usare Image.create_empty" >&2
	exit 1
fi
rm -rf "$qui/.godot/exported"      # le risorse convertite in passato non si aggiornano se cambia uno script
"${GODOT:-godot}" --headless --path "$qui" --export-release Web "$out/index.html"
# Le risorse nel pacco devono avere gli stessi valori del progetto
risorse="$(cd "$qui" && find resources data -name '*.tres' | sort | sed 's#^#res://#')"
valori() { "${GODOT:-godot}" --headless "$@" --script "$qui/tests/risorse_esportate.gd" -- $risorse 2>/dev/null | grep '^RISORSA'; }
if ! diff <(valori --path "$qui") <(cd "$out" && valori --main-pack "$out/index.pck"); then
	echo "Il pacco esportato ha perso dei valori: vedi le righe qui sopra" >&2
	exit 1
fi
# Quello che serve solo dopo il menu sta in altri pacchi, scaricati a gioco avviato (vedi scripts/services/extra_pack.gd)
"${GODOT:-godot}" --headless --path "$qui" --script res://tools/pacchi_web.gd -- "$out"
cp "$qui/platforms/web/shell.css" "$qui/platforms/web/shell.js" "$out/"
mkdir -p "$out/avvio" && cp "$qui"/platforms/web/avvio/*.* "$out/avvio/"
rm -f "$out/index.png" "$out/index.icon.png" "$out"/*.import
python3 - "$out" <<'PY'
import gzip, hashlib, json, os, re, sys
out = sys.argv[1]
PART = 1_000_000


def mark(data):
	return hashlib.sha256(data).hexdigest()[:10]


def read(name):
	with open(os.path.join(out, name), "rb") as f:
		return f.read()


packs, sizes = {}, {}      # nell'ordine in cui si scaricano
for file, name in (("index.wasm", "index.wasm"), ("index.pck", "index.pck"), ("hangar.pck", "hangar"),
		("flight.pck", "flight"), ("charts.pck", "charts"), ("front.pck", "front"), ("far_front.pck", "far_front")):
	whole = read(file)
	os.remove(os.path.join(out, file))
	if name == file:
		sizes[name] = len(whole)
	small = gzip.compress(whole, 9, mtime=0)
	parts = []
	for i in range(0, len(small), PART):
		piece = small[i:i + PART]
		part = "%s-%02d-%s.bin" % (name.split(".")[-1], len(parts), mark(piece))
		with open(os.path.join(out, part), "wb") as f:
			f.write(piece)
		parts.append([part, len(piece)])
	packs[name] = {"size": len(small), "parts": parts}
	print("%-11s %5.1f MB" % (name, len(small) / 1e6))
page = os.path.join(out, "index.html")
text = open(page, encoding="utf-8").read()
found = re.search(r'(<script type="application/json" id="config">)(.*?)(</script>)', text, re.S)
config = json.loads(found.group(2))
config["mainPack"] = "index.pck"
config["fileSizes"] = sizes
config["packs"] = packs
text = text[:found.start(2)] + json.dumps(config, separators=(",", ":")) + text[found.end(2):]
text = re.sub(r'<link[^>]*href="index\.icon\.png"[^>]*>\n?', "", text)    # icona doppia, da 700 kB
for name in ("index.js", "shell.js", "shell.css"):
	text, n = re.subn(r'(src|href)="%s"' % re.escape(name), r'\1="%s?v=%s"' % (name, mark(read(name))), text)
	assert n == 1, name
open(page, "w", encoding="utf-8").write(text)
print("Prima del menu si scaricano %.1f MB" % ((packs["index.wasm"]["size"] + packs["index.pck"]["size"]) / 1e6))
PY
