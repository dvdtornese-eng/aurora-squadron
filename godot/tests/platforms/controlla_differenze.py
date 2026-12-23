#!/usr/bin/env python3
"""Computer e telefono devono avere lo stesso gioco: ogni punto del codice che riconosce il telefono nel browser deve stare, con il suo
motivo, nella tabella «Browser: computer e telefono» di docs/PIATTAFORME.md. Si lancia da solo, dura un attimo."""
import pathlib
import re
import sys

QUI = pathlib.Path(__file__).resolve().parents[2]
# «mobile» non c'è: per Godot vale solo nelle app installate, nel browser è falso anche sul telefono
SEGNI = re.compile(r"web_ios|web_android|phone_browser|is_touchscreen_available|audioSession|vibrat|userAgent|maxTouchPoints"
	r"|ontouchstart|navigator\.platform|pointer:\s*coarse|hover:\s*none")
CARTELLE = {"scripts": (".gd",), "scenes": (".gd", ".tscn"), "platforms/web": (".js", ".css", ".html")}


def nel_codice() -> set[tuple[str, str]]:
	trovati = set()
	for cartella, tipi in CARTELLE.items():
		for file in sorted((QUI / cartella).rglob("*")):
			if file.suffix not in tipi:
				continue
			for riga in file.read_text(encoding="utf-8").splitlines():
				if not riga.lstrip().startswith(("#", "//")):
					trovati |= {(file.relative_to(QUI).as_posix(), segno) for segno in SEGNI.findall(riga)}
	return trovati


def nella_tabella() -> set[tuple[str, str]]:
	testo = (QUI / "docs/PIATTAFORME.md").read_text(encoding="utf-8")
	parte = testo.split("## Browser: computer e telefono\n", 1)[1].split("\n## ", 1)[0]
	return set(re.findall(r"^\| `([^`]+)` \| `([^`]+)` \| [^|]*\w[^|]* \| [^|]*\w[^|]* \|$", parte, re.M))


codice, tabella = nel_codice(), nella_tabella()
for file, segno in sorted(codice - tabella):
	print(f"DIFETTO {file}: «{segno}» fa una differenza fra computer e telefono che docs/PIATTAFORME.md non spiega")
for file, segno in sorted(tabella - codice):
	print(f"DIFETTO docs/PIATTAFORME.md: «{segno}» in {file} non c'è più, togliere la riga")
if codice != tabella:
	sys.exit(1)
print(f"TUTTO BENE: {len(codice)} differenze fra computer e telefono, tutte spiegate")
