#!/usr/bin/env python3
"""Ferma l'esportazione web se uno script o una scena usa una parte di Godot che il motore ridotto non ha.

Nel motore completo quel codice funziona, nel browser lo script intero non si carica.
    python3 tools/controlla_motore_web.py        dalla cartella del progetto
"""
import json
import re
import sys
from pathlib import Path

radice = Path(__file__).resolve().parent.parent
righe = [r for r in (radice / "platforms/web/motore_mancanti.txt").read_text().splitlines() if r and r[0] != "#"]
proprieta = re.compile(r"\b(?:" + "|".join(r[1:] for r in righe if r[0] == ".") + r")\b")
classi = {r for r in righe if "." not in r}
classi.update(json.loads((radice / "platforms/web/motore.json").read_text())["disabled_classes"])
voci = re.compile(r"(?<![\w.])(?:" + "|".join(re.escape(r) for r in righe if "." in r[1:]) + r")\b")
errori = []
for cartella in ("scripts", "scenes", "resources", "data"):
    for f in sorted((radice / cartella).rglob("*")):
        if (radice / "scripts/native") in f.parents:      # fuori dal pacco web (export_presets.cfg): si prende solo per nome
            continue
        if f.suffix not in (".gd", ".tscn", ".tres"):
            continue
        for n, riga in enumerate(f.read_text().splitlines(), 1):
            if f.suffix == ".gd":
                riga = re.sub(r'"(?:[^"\\]|\\.)*"', '""', riga).split("#")[0]
                nomi = set(re.findall(r"(?<![\w.])[A-Z]\w+", riga))
            else:
                nomi = set(re.findall(r'type="(\w+)"', riga)) if riga.startswith("[") else set()
            usate = (nomi & classi) | set(voci.findall(riga)) | set(proprieta.findall(riga))
            errori += [f"{f.relative_to(radice)}:{n}: {v} non c'è nel motore web" for v in sorted(usate)]
print("\n".join(errori) or "Motore web: niente di mancante negli script e nelle scene")
sys.exit(1 if errori else 0)
