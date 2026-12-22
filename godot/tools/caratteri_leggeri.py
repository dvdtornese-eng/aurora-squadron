#!/usr/bin/env python3
"""Toglie dai caratteri di assets/fonts/ i segni e le istruzioni che il gioco non usa: restano le lingue europee in alfabeto latino.

    python3 tools/caratteri_leggeri.py        serve fonttools; da rilanciare solo se si aggiunge o si sostituisce un carattere

La forma dei segni non cambia. Godot non usa le istruzioni di hinting del file (l'importazione è «light», le calcola FreeType).
"""
from pathlib import Path

from fontTools import subset

FONTS = Path(__file__).resolve().parent.parent / "assets/fonts"
SEGNI = "U+0020-007E,U+00A0-017F,U+0218-021B,U+02C6-02DD,U+0300-0304,U+0306-030C,U+0327,U+0328,U+1E9E,U+2010-2026,U+2030," \
	"U+2039,U+203A,U+2044,U+20AC,U+2122,U+2190-2193,U+2212,U+2215,U+2248,U+2260,U+2264,U+2265,U+25CF"

for file in sorted(FONTS.glob("*.ttf")):
	prima = file.stat().st_size
	subset.main([str(file), "--unicodes=" + SEGNI, "--layout-features=kern,mark,mkmk,ccmp,locl,liga", "--no-hinting", "--desubroutinize",
			"--drop-tables+=DSIG", "--name-IDs=*", "--output-file=" + str(file)])
	print("%-36s da %d a %d kB" % (file.name, prima // 1000, file.stat().st_size // 1000))
