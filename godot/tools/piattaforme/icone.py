#!/usr/bin/env python3
"""Icone per ogni piattaforma, dall'illustrazione assets/ui/icons/icon_1024.png: python3 tools/piattaforme/icone.py
Rilanciare se cambia l'illustrazione. Scrive in platforms/icone (che Godot non importa: la legge solo chi esporta)."""
import json
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

QUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
DOVE = os.path.join(QUI, "platforms", "icone")
arte = Image.open(os.path.join(QUI, "assets/ui/icons/icon_1024.png")).convert("RGB")


def salva(im, nome):
	im.save(os.path.join(DOVE, nome), optimize=True)
	print(nome, im.size)


def lamiera(lato, raggio):
	"""Quadrato con gli angoli tondi, disegnato grande e rimpicciolito per avere il bordo liscio."""
	mask = Image.new("L", (lato * 4, lato * 4), 0)
	ImageDraw.Draw(mask).rounded_rectangle((0, 0, lato * 4 - 1, lato * 4 - 1), raggio * 4, fill=255)
	return mask.resize((lato, lato), Image.LANCZOS)


# macOS: non ritaglia da solo le icone. Misure di Apple: 824 su 1024, con un'ombra leggera sotto.
lato, bordo = 824, 100
forma = Image.new("L", (1024, 1024), 0)
forma.paste(lamiera(lato, 185), (bordo, bordo))
ombra = ImageChops.offset(forma, 0, 10).filter(ImageFilter.GaussianBlur(10)).point(lambda v: v * 0.3)
mac = Image.merge("RGBA", [Image.new("L", (1024, 1024), 0)] * 3 + [ombra])
piena = Image.new("RGB", (1024, 1024))
piena.paste(arte.resize((lato, lato), Image.LANCZOS), (bordo, bordo))
mac = Image.alpha_composite(mac, Image.merge("RGBA", [*piena.split(), forma]))
salva(mac, "macos_1024.png")

# Android: il telefono mostra solo i 72 punti centrali su 108, tagliati a cerchio o a quadrato. L'illustrazione riempie quella
# parte; fuori continua a specchio, perché alcuni telefoni fanno scorrere un poco lo sfondo.
largo = Image.new("RGB", (1536, 1536))
for i in range(-1, 2):
	for j in range(-1, 2):
		pezzo = arte
		if i:
			pezzo = pezzo.transpose(Image.FLIP_LEFT_RIGHT)
		if j:
			pezzo = pezzo.transpose(Image.FLIP_TOP_BOTTOM)
		largo.paste(pezzo, (256 + i * 1024, 256 + j * 1024))
salva(largo.resize((432, 432), Image.LANCZOS), "android_sfondo_432.png")
salva(Image.new("RGBA", (432, 432), (0, 0, 0, 0)), "android_primo_piano_432.png")
salva(arte.resize((192, 192), Image.LANCZOS), "android_192.png")
# Icona a un colore per i temi di Android 13 e dopo: la sagoma dell'aereo visto dall'alto.
info = json.load(open(os.path.join(QUI, "assets/aircraft/manifest.json")))["wildcat"]
foglio = Image.open(os.path.join(QUI, "assets/aircraft", info["file"])).convert("RGBA")
w = foglio.width // info["frames"]
aereo = foglio.crop((w * info["level"], 0, w * (info["level"] + 1), foglio.height))
sagoma = aereo.getchannel("A")
sagoma = sagoma.resize((sagoma.width * 6, sagoma.height * 6), Image.BICUBIC).filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 120 else 0)
sagoma = sagoma.crop(sagoma.getbbox())
k = 236 / max(sagoma.size)
sagoma = sagoma.resize((round(sagoma.width * k), round(sagoma.height * k)), Image.LANCZOS)
uno = Image.new("L", (432, 432), 0)
uno.paste(sagoma, ((432 - sagoma.width) // 2, (432 - sagoma.height) // 2))
salva(Image.merge("RGBA", [Image.new("L", (432, 432), 255)] * 3 + [uno]), "android_un_colore_432.png")

# Prima schermata su iPhone e iPad, mentre il gioco si carica: il titolo su fondo scuro (il colore lo mette l'esportazione).
for volte in (2, 3):
	riga = Image.new("RGBA", (330 * volte, 130 * volte), (0, 0, 0, 0))
	penna = ImageDraw.Draw(riga)
	for testo, corpo, y, colore in (("AURORA", 76, 44, "#f4e7c6"), ("SQUADRON", 40, 104, "#f8bd3d")):
		penna.text((165 * volte, y * volte), testo, fill=colore, anchor="mm",
			font=ImageFont.truetype(os.path.join(QUI, "assets/fonts/SairaStencilOne-Regular.ttf"), corpo * volte))
	salva(riga, "ios_titolo@%dx.png" % volte)
