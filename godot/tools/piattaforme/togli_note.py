#!/usr/bin/env python3
"""Le note di lavoro restano nel progetto e non finiscono nel gioco installato: tools/piattaforme/togli_note.py <progetto> <cartella vuota>
Toglie le voci «note» dagli elenchi delle immagini e i commenti dalla pagina del secondo telefono. Mette prima gli originali nella cartella:
chi chiama li rimette a posto (esporta.sh). I commenti degli script li toglie già Godot."""
import json, pathlib, re, shutil, sys

qui, salvati = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2])


def senza_note(cosa):
	if isinstance(cosa, dict): return {k: senza_note(v) for k, v in cosa.items() if k != "note"}
	return [senza_note(v) for v in cosa] if isinstance(cosa, list) else cosa


def pulito(file, testo):
	if file.suffix == ".json": return json.dumps(senza_note(json.loads(testo)), ensure_ascii=False) if '"note"' in testo else testo
	if file.suffix == ".html": return re.sub(r"<!--.*?-->\n?", "", testo, flags=re.S)
	testo = re.sub(r"[ \t]*/\*.*?\*/", "", testo, flags=re.S)
	if file.suffix == ".js": testo = re.sub(r"(?m)^[ \t]*//.*\n|[ \t]{2,}//.*$", "", testo)
	return testo


for file in [*qui.glob("assets/**/*.json"), *qui.glob("data/joy/*.html"), *qui.glob("data/joy/*.css"), *qui.glob("data/joy/*.js")]:
	prima = file.read_text(encoding="utf-8")
	dopo = pulito(file, prima)
	if dopo != prima:
		copia = salvati / file.relative_to(qui)
		copia.parent.mkdir(parents=True, exist_ok=True)
		shutil.copy2(file, copia)
		file.write_text(dopo, encoding="utf-8")
