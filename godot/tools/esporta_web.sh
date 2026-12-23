#!/bin/bash
# Versione web pronta per una cartella del sito: tools/esporta_web.sh <cartella di arrivo>
# Il pacco dei dati finisce in .bin perché il sito non serve file .pck; la pagina non contiene script (regole di sicurezza del sito).
# Pacchi e motore sono compressi (gzip, e xz per i due che si aspettano prima del menu) e divisi in pezzi da 1 MB: li scarica e li apre
# platforms/web/shell.js, che se la linea cade ripete solo il pezzo perso. Nel nome di ogni pezzo c'è l'impronta del contenuto: i browser li tengono, e dopo un aggiornamento
# si riscarica solo quello che è cambiato.
set -euo pipefail
qui="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
python3 "$qui/tools/controlla_motore_web.py"
rm -f "$out"/*.bin "$out"/*.pck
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
# Pesano quasi solo le immagini: sul web si mandano più leggere
"${PYTHON:-python3}" "$qui/tools/alleggerisci_web.py" "$out"
cp "$qui/platforms/web/shell.css" "$qui/platforms/web/shell.js" "$qui/platforms/web/musica.js" "$qui/platforms/web/xz.js" "$out/"
cp "$qui"/platforms/web/due.js "$qui"/platforms/web/due.css "$qui"/platforms/web/joy.* "$qui"/platforms/web/incontro.php "$out/"
mkdir -p "$out/avvio" && cp "$qui"/platforms/web/avvio/*.* "$out/avvio/"
rm -f "$out/index.png" "$out/index.icon.png" "$out"/*.import
python3 - "$out" "$qui" <<'PY'
import gzip, hashlib, json, lzma, os, re, subprocess, sys, time
out = sys.argv[1]
PART = 1_000_000
# Il dizionario non può superare i 4 MiB che apre tools/xz/apri.c
XZ = [{"id": lzma.FILTER_LZMA2, "preset": 9 | lzma.PRESET_EXTREME, "dict_size": 1 << 22, "pb": 0}]


def mark(data):
	return hashlib.sha256(data).hexdigest()[:10]


def read(name):
	with open(os.path.join(out, name), "rb") as f:
		return f.read()


ASKED = ("spitfire", "shinden", "warhawk", "flyingfish", "crescent", "pfeil", "sturmovik", "hurricane", "dewoitine",
	*("paint_" + n for n in "wildcat folgore dauntless lightning airacobra devastator spitfire shinden warhawk flyingfish crescent pfeil sturmovik hurricane dewoitine".split()))      # si scaricano solo se il gioco li chiede: ExtraPack.ON_DEMAND
packs, sizes = {}, {}      # nell'ordine in cui si scaricano
for name in ("index.wasm", "index.pck", "menu", "saga", "flight", "hangar", "music", "charts", "planes", "gallery", "chapter_1", "music_1",
		"chapter_2", "music_2", "chapter_3", "music_3", "chapter_4", "music_4", "zombies", "music_zombies", *ASKED):
	first = name.startswith("index.")
	file = name if first else name + ".pck"
	whole = read(file)
	os.remove(os.path.join(out, file))
	if first:
		sizes[name] = len(whole)
	small = lzma.compress(whole, check=lzma.CHECK_CRC32, filters=XZ) if first else gzip.compress(whole, 9, mtime=0)
	parts = []
	for i in range(0, len(small), PART):
		piece = small[i:i + PART]
		part = "%s-%02d-%s.bin" % (name.split(".")[-1], len(parts), mark(piece))
		with open(os.path.join(out, part), "wb") as f:
			f.write(piece)
		parts.append([part, len(piece)])
	packs[name] = {"size": len(small), "xz": first, "asked": name in ASKED, "parts": parts}
	print("%-11s %5.1f MB" % (name, len(small) / 1e6))
page = os.path.join(out, "index.html")
text = open(page, encoding="utf-8").read()
found = re.search(r'(<script type="application/json" id="config">)(.*?)(</script>)', text, re.S)
config = json.loads(found.group(2))
config["mainPack"] = "index.pck"
config["fileSizes"] = sizes
config["packs"] = packs
# La versione che il gioco mostra e che il telefono confronta con quella del sito (shell.js): data e sigla dell'ultimo commit
try:
	config["version"] = subprocess.run(["git", "-C", sys.argv[2], "log", "-1", "--format=%cd · %h", "--date=format:%d/%m %H:%M"],
		capture_output=True, text=True, check=True).stdout.strip()
except (OSError, subprocess.CalledProcessError):
	config["version"] = time.strftime("%d/%m %H:%M")
text = text[:found.start(2)] + json.dumps(config, separators=(",", ":")) + text[found.end(2):]
text = re.sub(r'<link[^>]*href="index\.icon\.png"[^>]*>\n?', "", text)    # icona doppia, da 700 kB
for name in ("index.js", "musica.js", "xz.js", "shell.js", "shell.css", "due.js", "due.css"):
	text, n = re.subn(r'(src|href)="%s"' % re.escape(name), r'\1="%s?v=%s"' % (name, mark(read(name))), text)
	assert n == 1, name
open(page, "w", encoding="utf-8").write(text)
# La pagina della levetta del secondo giocatore: stessa regola, l'impronta nel nome di ciò che carica.
joy = open(os.path.join(out, "joy.html"), encoding="utf-8").read()
for name in ("joy.js", "joy.css"):
	joy, n = re.subn(r'(src|href)="%s"' % re.escape(name), r'\1="%s?v=%s"' % (name, mark(read(name))), joy)
	assert n == 1, name
open(os.path.join(out, "joy.html"), "w", encoding="utf-8").write(joy)
print("Prima del menu si scaricano %.1f MB" % ((packs["index.wasm"]["size"] + packs["index.pck"]["size"]) / 1e6))
PY
