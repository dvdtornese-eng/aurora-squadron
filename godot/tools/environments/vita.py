"""Cuoce le cose vive che stanno solo sullo sfondo delle battaglie (scripts/environments/living/living_battle*.gd):
balene, meduse, trabucchi, torri d'assedio, bestioni che camminano. Tutto modellato qui, niente di altri.

    python3 -m venv /tmp/spr/venv && /tmp/spr/venv/bin/pip install bpy numpy pillow scipy OpenEXR     # Python 3.13
    SPRITE_THREAD=4 /tmp/spr/venv/bin/python vita.py [nome...] [--prova]

Scrive assets/environments/living/<nome>.webp e il manifest.json con le misure in unita' di gioco (3 pixel per unita': si vedono piccoli).
`--prova` non tocca gli asset: li compone su un fondo in /tmp/vita/. Stesse convenzioni del bestiario: x a destra, +y verso il muso.
"""
import json
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(QUI, '..', '..', 'strumenti', 'bestiario'), os.path.join(QUI, '..', '..', 'strumenti', 'sprite')]
import numpy as np
from PIL import Image
import banco as B
import kit as K

DOVE = os.path.join(QUI, '..', '..', 'assets', 'environments', 'living')
PXU = 3
SOGGETTI = {}


def soggetto(w, h, pose=1):
    def reg(fn):
        SOGGETTI[fn.__name__] = dict(fn=fn, w=w, h=h, pose=pose)
        return fn
    return reg


@soggetto(30, 56, pose=3)
def whale(posa):
    """Una balena vista dall'alto: nuota (0, 1) e alza la coda per immergersi (2)."""
    dorso = K.pelle('#3f5968', '#152733', macchie='#5d7682', grana=1.6, umido=.9, seme=4, scala=9.0, bordo='#7d9aa6')
    ventre = K.pelle('#8a9aa0', '#4a5a62', grana=1.2, umido=.8, seme=5)
    scuro = K.pelle('#263b48', '#0d1a22', grana=1.4, umido=.9, seme=6)
    piega = (0.0, 1.6, -1.6)[posa]
    K.scafo([(21, .6, .6, -.6, 2.0), (18, 4.2, 2.6, -2.2, 2.2), (10, 6.6, 4.4, -3.4, 2.2), (0, 6.2, 4.6, -3.2, 2.2),
             (-9, 3.8, 3.0, -2.0, 2.0), (-16, 1.6, 1.6, -1.0, 2.0), (-19, .9, 1.0, -.6, 2.0)], dorso)
    # pettorali
    K.piastra([(5.0, 9), (9.5, 6.5), (13.0, 1.0 - piega), (10.5, 1.2 - piega), (5.6, 4.0)], -.6, .2, scuro, spec=True)
    K.palla(2.6, 15.5, 2.3, .55, ventre, spec=True)        # occhi e sfiatatoio
    K.palla(0, 12.5, 4.35, 1.0, scuro, scala=(.8, 1.3, .5))
    K.piastra([(-.7, -3), (.7, -3), (.2, -10), (-.2, -10)], 3.6, 5.0, scuro)      # pinna dorsale
    if posa < 2:
        K.piastra([(0, -18), (3.0, -20), (10.0 + piega, -25.5), (4.0, -24.4), (0, -22.5), (-4.0, -24.4), (-10.0 - piega, -25.5), (-3.0, -20)], -.3, .6, scuro)
    else:            # la coda fuori dall'acqua, di taglio verso chi guarda
        K.tubo([(0, -15, .6), (0, -19, 4.0), (0, -20.5, 8.5)], [1.7, 1.2, .9], dorso)
        K.piastra([(0, -18.5), (3.6, -20), (11.0, -17.4), (5.5, -23.4), (0, -22.0), (-5.5, -23.4), (-11.0, -17.4), (-3.6, -20)], 8.2, 9.2, scuro)
    for y in (16.0, 13.6, 8.0):
        K.palla(3.4 if y > 10 else 4.8, y, 2.6 if y > 10 else 3.4, .38, ventre, spec=True, seg=10)


@soggetto(26, 30, pose=2)
def jelly(posa):
    """Medusa: cupola traslucida e tentacoli che si chiudono e si aprono."""
    cupola = K.velo('#5a9ec0', alfa=.62, luce=.08)
    cuore = K.acceso('#6a3fc0', .7, cuore='#9a6ae0')
    punti_luce = K.acceso('#3f7fb0', .6)
    filo = K.lucido('#4d88b0', .25, bordo='#9ac8e0')
    r = (7.6, 6.6)[posa]
    K.palla(0, 3.5, 2.0, r, cupola, scala=(1, 1, .55))
    K.palla(0, 3.5, 2.0, r * .42, cuore, scala=(1, 1, .6))
    K.anello(0, 3.5, 1.4, r * .93, .55, filo)
    for i in range(10):
        a = i / 10 * 2 * np.pi + .3
        K.palla(np.cos(a) * r * .66, 3.5 + np.sin(a) * r * .66, 3.6, .5, punti_luce, seg=8)
    apre = (1.0, .6)[posa]
    for i in range(7):
        x = (i - 3) * 1.55
        punti = [(x * .9, -1.5 + abs(x) * .12, .6)]
        for k in range(1, 5):
            punti.append((x * (.9 + k * .16 * apre) + np.sin(k * 1.9 + i + posa * 1.3) * .8, -1.5 - k * 2.9 + (i % 2) * .6, .6 - k * .15))
        K.tubo(punti, [.55, .48, .36, .24, .1], filo)


@soggetto(34, 46, pose=2)
def trebuchet(posa):
    """Trabucco di legno visto dall'alto: braccio carico (0) e appena scattato (1). Lancia verso +y."""
    legno = K.vernice('#8a5a30', chiaro='#c99a62', usura=.7, sporco=.75, ruvido=.75, metallo=0.0, scala=3.0, seme=3, lustro=.02)
    scuro = K.vernice('#5a3a22', chiaro='#a5774a', usura=.6, ruvido=.8, metallo=0.0, scala=3.0, seme=9, lustro=0)
    ferro = K.metallo('#54585c', .5)
    pietra = K.vernice('#8d8a82', sporco=.7, ruvido=.95, metallo=0.0, scala=1.6, seme=12, lustro=0)
    corda = K.lucido('#bfa878', .8)
    for x in (-9.5, 9.5):
        K.scatola(x, -1, 1.6, 3.0, 34, 2.6, legno, .4)
        for y in (-13, 12):
            K.cil((x - 2.6, y, 1.4), (x + 2.6, y, 1.4), 3.2, scuro, lati=14)
            K.cil((x - 2.8, y, 1.4), (x + 2.8, y, 1.4), .8, ferro, lati=8)
        K.tubo([(x, -8, 2.5), (x * .55, 0, 10.0), (x, 8, 2.5)], 1.25, legno, morbido=False)
    for y in (-16, 14):
        K.scatola(0, y, 2.2, 22, 2.6, 2.2, scuro, .35)
    K.cil((-7.0, 0, 10.2), (7.0, 0, 10.2), 1.3, ferro, lati=14)
    if posa == 0:      # braccio tirato indietro, contrappeso in alto davanti, fionda con il masso a terra dietro
        K.tubo([(0, 9, 14.0), (0, 0, 10.6), (0, -15, 4.0)], [1.9, 1.7, .9], legno, morbido=False)
        K.scatola(0, 9, 12.0, 9.5, 8.0, 6.0, scuro, .9)
        K.tubo([(0, -15, 4.0), (0, -10, 1.6), (0, -6, 1.8)], .35, corda)
        K.palla(0, -5.5, 3.0, 3.0, pietra, seg=14)
    else:              # braccio in avanti, contrappeso caduto, fionda che vola
        K.tubo([(0, -6, 6.0), (0, 0, 11.0), (0, 14, 17.5)], [1.9, 1.7, .9], legno, morbido=False)
        K.scatola(0, -6, 4.8, 9.5, 8.0, 6.0, scuro, .9)
        K.tubo([(0, 14, 17.5), (1.6, 18, 15.0), (2.4, 21, 11.0)], .35, corda)
    for x in (-9.5, 9.5):
        for y in (-7, 0, 7):
            K.palla(x, y, 3.2, .6, ferro, seg=8)


@soggetto(32, 38)
def siege_tower(_posa):
    """Torre d'assedio: tavole, pelli sul tetto, ruote, scudi appesi e uno stendardo."""
    legno = K.vernice('#85592f', chiaro='#c39560', usura=.7, sporco=.75, ruvido=.8, metallo=0.0, scala=3.0, seme=4, lustro=0)
    scuro = K.vernice('#4c3020', chiaro='#93684a', usura=.5, ruvido=.85, metallo=0.0, scala=3.0, seme=8, lustro=0)
    pelle = K.pelle('#8a6a4c', '#4a3526', macchie='#a88a68', grana=1.4, umido=.1, seme=2)
    ferro = K.metallo('#4d5155', .5)
    rosso = K.pelle('#a32c24', '#5a120e', grana=2.0, umido=.1, seme=7)
    for x in (-10.5, 10.5):
        for y in (-10, 10):
            K.cil((x - 1.8, y, 3.2), (x + 1.8, y, 3.2), 4.6, scuro, lati=18)
            K.cil((x - 2.2, y, 3.2), (x + 2.2, y, 3.2), 1.1, ferro, lati=8)
    K.scatola(0, -1, 9, 19, 26, 12, legno, .8, stringi=(.9, .9))
    K.scatola(0, -1, 17.5, 15, 20, 5, scuro, .7)
    for i in range(6):      # tavole del tetto, ognuna un poco diversa
        K.scatola(-6.25 + i * 2.5, -1, 20.6 + (i % 2) * .25, 2.3, 19 - (i % 3) * .5, 1.0, legno if i % 2 else scuro, .3)
    K.piastra([(-8.5, 6), (8.5, 6), (10.0, 13.5), (-10.0, 13.5)], 17.0, 18.6, pelle)          # ponte levatoio davanti
    for x in (-8.0, -2.7, 2.7, 8.0):
        K.cil((x, -12.6, 17), (x, -12.6, 22.5), .8, scuro, lati=8)
        K.cil((x, 9.0, 18), (x, 9.0, 22.5), .8, scuro, lati=8)
    for x in (-9.6, 9.6):
        for y in (-8, -1, 6):
            K.palla(x, y, 13, 2.3, rosso, scala=(.45, 1, 1), seg=14)
            K.palla(x * 1.06, y, 13, .7, ferro, seg=8)
    K.cil((0, -7, 21), (0, -7, 30), .6, ferro, lati=8)
    K.tubo([(.4, -7, 28.5), (3.5, -8.5, 28.0), (7.0, -7.6, 27.2)], [2.0, 1.6, .3], rosso)


@soggetto(28, 44, pose=4)
def beast(posa):
    """Bestione peloso con le zanne, visto dall'alto, in quattro passi."""
    pelo = K.pelle('#7a5a42', '#2e2018', macchie='#96744f', grana=.9, umido=.05, seme=11, scala=3.0, bordo='#b59470')
    testa = K.pelle('#6b4c38', '#2a1c14', grana=1.0, umido=.1, seme=12)
    osso = K.lucido('#e3d8b8', .35)
    ciglia = K.pelle('#3a2a20', '#150d08', grana=1.0, umido=.1, seme=13)
    f = posa / 4 * 2 * np.pi
    for x, y, fase in ((6.4, 6.0, 0.0), (-6.4, 6.0, np.pi), (5.8, -9.0, np.pi), (-5.8, -9.0, 0.0)):
        K.tubo([(x * .7, y, 4.0), (x * 1.18, y + np.sin(f + fase) * 3.2, 1.0 + max(np.cos(f + fase), 0) * 1.2)], [2.7, 2.2], ciglia)
    K.carne([(0, -6, 6.5, 6.6), (0, 0, 7.6, 7.6), (0, 6, 8.6, 6.4), (0, -11, 5.4, 4.4)], pelo, passo=.55, rilievo=1.3, scala=1.8, seme=3)
    K.carne([(0, 12.0, 8.2, 4.4), (0, 15.0, 6.8, 2.8)], testa, passo=.5, rilievo=.5, scala=1.6, seme=5)
    K.tubo([(0, 15.5, 6.0), (np.sin(f) * .8, 18.0, 3.8), (np.sin(f) * 1.6, 19.2, 2.0)], [1.7, 1.1, .7], testa)
    K.tubo([(2.6, 13.5, 5.0), (5.6, 16.5, 3.8), (5.0, 19.0, 5.4), (3.0, 19.3, 7.0)], [1.1, .9, .6, .2], osso, spec=True)
    K.palla(3.6, 11.0, 9.6, 2.6, ciglia, scala=(.45, 1, .6), spec=True, seg=14)
    K.tubo([(0, -14, 6.0), (np.sin(f) * 1.5, -17.5, 4.2)], [1.2, .5], ciglia)


def scatta(nome, campioni=40):
    d = SOGGETTI[nome]
    foto = []
    for posa in range(d['pose']):
        B.nuovo(campioni)
        e = K.perno()
        d['fn'](posa)
        import bpy
        for o in list(bpy.context.scene.objects):
            if o is not e and o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
                o.parent = e
        B.luce(1)
        B.PXU = PXU
        im = B.nitido(B.scatta(d['w'], d['h'], 1.0, normali=False)[0], 60)
        a = np.asarray(im)[..., 3]
        if max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max()) > 40:
            print('ATTENZIONE', nome, 'tocca il bordo del riquadro')
        foto.append(B.sbordo(im))
    foglio = Image.new('RGBA', (foto[0].width * len(foto), foto[0].height))
    for i, f in enumerate(foto):
        foglio.paste(f, (i * f.width, 0))
    return foglio


def main():
    nomi = [a for a in sys.argv[1:] if not a.startswith('--')] or list(SOGGETTI)
    prova = '--prova' in sys.argv
    dove = '/tmp/vita' if prova else DOVE
    os.makedirs(dove, exist_ok=True)
    manifesto = os.path.join(DOVE, 'manifest.json')
    voci = json.load(open(manifesto)) if os.path.exists(manifesto) else {}
    for nome in nomi:
        d = SOGGETTI[nome]
        foglio = scatta(nome)
        if prova:
            fondo = Image.new('RGBA', foglio.size, (30, 84, 108, 255))
            fondo.alpha_composite(foglio)
            fondo.resize((foglio.width * 3, foglio.height * 3), Image.LANCZOS).save(os.path.join(dove, nome + '.png'))
        else:
            foglio.save(os.path.join(dove, nome + '.webp'), lossless=False, quality=90, alpha_quality=100, method=6)
            voci[nome] = dict(file=nome + '.webp', w=d['w'], h=d['h'], scale=PXU, frames=d['pose'])
        print('FATTO', nome, foglio.size, flush=True)
    if not prova:
        with open(manifesto, 'w') as f:
            json.dump(dict(sorted(voci.items())), f, indent=1)
            f.write('\n')


if __name__ == '__main__':
    main()
