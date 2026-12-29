#!/usr/bin/env python3
"""Gli aerei visti da lontano nelle scene (assets/ui/saga/wing_*): i disegni di volo del menu, rimpiccioliti.

    python3 strumenti/arte/ui_compagni.py        serve Pillow; dopo, `godot --import` (le mipmap sono accese nel file .import)
"""
from pathlib import Path

from PIL import Image

UI = Path(__file__).resolve().parents[2] / "assets/ui"
LARGO = 400

for disegno in sorted((UI / "art/flight").glob("*.webp")):
    img = Image.open(disegno).convert("RGBa")      # colore pesato con la trasparenza: niente aloni sui bordi
    piccolo = img.resize((LARGO, round(img.height * LARGO / img.width)), Image.LANCZOS).convert("RGBA")
    piccolo.save(UI / "saga" / ("wing_" + disegno.name), quality=80, alpha_quality=80, method=6)
