"""Le immagini piccole della scelta del pilota: volti, bandiere e aerei fermi. Si vedono subito, mentre sul web arrivano quelle grandi.
    python3 strumenti/arte/ui_piloti.py            (serve solo Pillow)
Volti dai ritratti in assets/ui/art/portraits/, aerei dalla prima vista di assets/hangar/, bandiere disegnate qui.
"""
import json
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

RADICE = Path(__file__).resolve().parents[2]
ARTE = RADICE / 'assets/ui/art'
VOLTO = (224, 168)
BANDIERA = (72, 48)
AEREO = (320, 213)
Q = 8      # le bandiere si disegnano grandi e si rimpiccioliscono
# Centro del volto e larghezza del ritaglio, in parti del ritratto: solo per chi non sta al posto solito.
SOLITO = (.49, .37, .92)
RITAGLI = {}


def stella(d, x, y, r, colore, ang=0.0, punte=5, dentro=.382):
    d.polygon([(x + r * (1 if i % 2 == 0 else dentro) * math.sin(ang + i * math.pi / punte),
                y - r * (1 if i % 2 == 0 else dentro) * math.cos(ang + i * math.pi / punte)) for i in range(punte * 2)], fill=colore)


def fasce(d, w, h, colori, in_piedi=False):
    n = len(colori)
    for i, c in enumerate(colori):
        d.rectangle([w * i / n, 0, w * (i + 1) / n, h] if in_piedi else [0, h * i / n, w, h * (i + 1) / n], fill=c)


def unione(im, w, h):
    """La Union Jack nel riquadro in alto a sinistra largo w e alto h."""
    u = Image.new('RGB', (int(w), int(h)), '#1f3a7d')
    d = ImageDraw.Draw(u)
    for a, b in (((0, 0), (w, h)), ((0, h), (w, 0))):
        d.line([a, b], fill='#f2f2ee', width=int(h * .20))
        d.line([a, b], fill='#c8283a', width=int(h * .07))
    for s, c in ((.33, '#f2f2ee'), (.19, '#c8283a')):
        d.rectangle([w / 2 - h * s / 2, 0, w / 2 + h * s / 2, h], fill=c)
        d.rectangle([0, h / 2 - h * s / 2, w, h / 2 + h * s / 2], fill=c)
    im.paste(u, (0, 0))


def bandiera(sigla):
    w, h = BANDIERA[0] * Q, BANDIERA[1] * Q
    im = Image.new('RGB', (w, h), '#f2f2ee')
    d = ImageDraw.Draw(im)
    if sigla == 'us':
        fasce(d, w, h, ['#c23140' if i % 2 == 0 else '#f2f2ee' for i in range(13)])
        d.rectangle([0, 0, w * .44, h * 7 / 13], fill='#2b3f74')
        for r in range(5):
            for c in range(6 if r % 2 == 0 else 5):
                stella(d, w * (.04 + .072 * (c + (r % 2) * .5)), h * (.055 + .107 * r), h * .042, '#f2f2ee')
    elif sigla == 'it':
        fasce(d, w, h, ['#1d8a4b', '#f2f2ee', '#c93240'], True)
    elif sigla == 'fr':
        fasce(d, w, h, ['#24478f', '#f2f2ee', '#d8323f'], True)
    elif sigla == 'de':
        fasce(d, w, h, ['#1b1b1b', '#cf2a27', '#f3c62f'])
    elif sigla == 'ru':
        fasce(d, w, h, ['#f2f2ee', '#2a52a3', '#d03a2f'])
    elif sigla == 'in':
        fasce(d, w, h, ['#f5993b', '#f2f2ee', '#218a3c'])
        r = h * .135
        d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], outline='#23318a', width=int(h * .022))
        for i in range(12):
            a = i * math.pi / 12
            d.line([(w / 2 - r * math.cos(a), h / 2 - r * math.sin(a)), (w / 2 + r * math.cos(a), h / 2 + r * math.sin(a))],
                   fill='#23318a', width=int(h * .008))
    elif sigla == 'gb':
        unione(im, w, h)
    elif sigla == 'jp':
        r = h * .3
        d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], fill='#c8213c')
    elif sigla == 'cn':
        d.rectangle([0, 0, w, h], fill='#d8302a')
        stella(d, w * .17, h * .26, h * .16, '#f8d84a')
        for x, y in ((.335, .10), (.40, .21), (.40, .36), (.335, .47)):
            stella(d, w * x, h * y, h * .055, '#f8d84a', math.atan2(w * (.17 - x), -h * (.26 - y)))
    elif sigla == 'gh':
        fasce(d, w, h, ['#cc2f33', '#f5cc3c', '#1b7a48'])
        stella(d, w / 2, h / 2, h * .175, '#171717')
    elif sigla == 'br':
        d.rectangle([0, 0, w, h], fill='#1f9147')
        d.polygon([(w * .08, h / 2), (w / 2, h * .09), (w * .92, h / 2), (w / 2, h * .91)], fill='#f7d63b')
        r = h * .235
        d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], fill='#28407f')
        d.arc([w / 2 - r * 1.9, h / 2 - r * .28, w / 2 + r * 1.5, h / 2 + r * 3.1], 232, 322, fill='#f2f2ee', width=int(h * .04))
    elif sigla == 'au':
        d.rectangle([0, 0, w, h], fill='#233a80')
        unione(im, w / 2, h / 2)
        stella(d, w * .25, h * .76, h * .13, '#f2f2ee', punte=7, dentro=.5)
        for x, y, r in ((.75, .17, .075), (.75, .84, .075), (.63, .44, .075), (.87, .38, .075), (.80, .55, .045)):
            stella(d, w * x, h * y, h * r, '#f2f2ee', punte=7 if r > .05 else 5, dentro=.5)
    elif sigla == 'sea':
        d.rectangle([0, 0, w, h], fill='#0f4f5c')
        for i, c in enumerate(('#4dffcf', '#2aa79a', '#1c7f82')):
            punti = [(x, h * (.50 + .17 * i) + h * .055 * math.sin(x / w * math.tau * 2.5 + i * 1.1)) for x in range(0, w + 1, Q)]
            d.line(punti, fill=c, width=int(h * .06), joint='curve')
        r = h * .13
        d.ellipse([w * .5 - r, h * .12, w * .5 + r, h * .12 + 2 * r], fill='#ff9a6b')
    elif sigla == 'hive':
        d.rectangle([0, 0, w, h], fill='#2b1b4d')
        r = h * .34
        d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], fill='#ece6f5')
        d.ellipse([w / 2 - r * .78, h / 2 - r * 1.28, w / 2 + r * .78, h / 2 + r * .42], fill='#2b1b4d')
        r = h * .085
        d.ellipse([w / 2 - r, h * .36 - r, w / 2 + r, h * .36 + r], fill='#c77bff')
    else:
        raise SystemExit(f'Bandiera sconosciuta: {sigla}')
    return im.resize(BANDIERA, Image.LANCZOS)


def volto(pilota):
    im = Image.open(ARTE / 'portraits' / f'{pilota}.webp').convert('RGB')
    x, y, k = RITAGLI.get(pilota, SOLITO)
    w = im.width * k
    h = w * VOLTO[1] / VOLTO[0]
    r = [im.width * x - w / 2, im.height * y - h / 2]
    r = [max(0, min(r[0], im.width - w)), max(0, min(r[1], im.height - h))]
    return im.resize(VOLTO, Image.LANCZOS, (r[0], r[1], r[0] + w, r[1] + h)).filter(ImageFilter.UnsharpMask(1.0, 60, 2))


def aereo(sprite):
    m = json.loads((RADICE / 'assets/hangar/manifest.json').read_text())[sprite]
    im = Image.open(RADICE / 'assets/hangar' / m['files'][0]).convert('RGBA')
    return im.crop((0, 0, im.width // m['cols'], im.height // m['rows'])).resize(AEREO, Image.LANCZOS)


def scrivi(im, cartella, nome, **come):
    dest = ARTE / f'hangar_{cartella}' / f'{nome}.webp'
    dest.parent.mkdir(exist_ok=True)
    im.save(dest, 'WEBP', method=6, **come)
    return dest.stat().st_size


if __name__ == '__main__':
    peso = 0
    for f in sorted((RADICE / 'data/pilots').glob('*.tres')):
        campi = dict(re.findall(r'^(id|nation|sprite|pack) = &"(.*)"$', f.read_text(), flags=re.M))
        peso += scrivi(bandiera(campi['nation']), 'flags', campi['nation'], lossless=True)
        if (ARTE / 'portraits' / f'{campi["id"]}.webp').exists():
            peso += scrivi(volto(campi['id']), 'faces', campi['id'], quality=82)
        if campi.get('pack') == campi['sprite']:      # gli aerei con un pacco loro arrivano solo quando si scelgono
            peso += scrivi(aereo(campi['sprite']), 'planes', campi['sprite'], quality=70)
    print(f'{peso / 1000:.0f} kB in tutto')
