#!/usr/bin/env python3
"""Ricava da Barlow Condensed Bold il carattere dei contatori: cifre tutte della stessa larghezza e solo i segni latini di base.
Il motore ridotto della versione web non legge le funzioni OpenType («tnum»), quindi le cifre giuste vanno messe nel file.
    python3 tools/cifre_uguali.py        (serve fonttools)
Vuole il Barlow Condensed Bold originale (google/fonts): quello in assets/fonts/ è passato da caratteri_leggeri.py e non ha più le cifre pari.
Dopo, si rilancia caratteri_leggeri.py."""
import pathlib
from fontTools import subset
from fontTools.ttLib import TTFont

FONTS = pathlib.Path(__file__).resolve().parents[1] / "assets/fonts"
font = TTFont(FONTS / "BarlowCondensed-Bold.ttf")
for table in font["cmap"].tables:
	for digit, name in zip(range(0x30, 0x3A), "zero one two three four five six seven eight nine".split()):
		if digit in table.cmap:
			table.cmap[digit] = name + ".tf"
options = subset.Options(layout_features=["kern"], name_IDs=["*"])
small = subset.Subsetter(options)
small.populate(unicodes=[*range(0x20, 0x7F), 0xB7, 0xD7, 0x2013, 0x2014, 0x2019, 0x2212])
small.subset(font)
font.save(FONTS / "BarlowCondensed-Bold-Digits.ttf")
