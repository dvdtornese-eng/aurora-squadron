"""Misura quanto e' piatto ogni nemico e lo scrive nel manifest (ART-BIBLE, «Volume»):  python rilievo.py [modulo...]

`piatto` = parte del contorno che guarda ancora dritta verso chi gioca. Il cartone ha la faccia piatta fino al taglio
(0,4-0,8); un corpo con spessore e bordo tondo gira via dalla parte dell'orlo (0,1-0,3). Lo misura la geometria (normali),
non il colore: le livree non lo ingannano. Gli aerei zombie hanno gia' la mappa delle normali accanto al foglio, e si leggono
da li' (senza Blender). La prova tests/collaudo/prova_volume.gd rifiuta chi non ha la misura o supera il tetto.
    python rilievo.py --prova modulo id      # stampa soltanto
"""
import importlib
import json
import os
import sys
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI, os.path.join(QUI, '..', 'sprite')]
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

MODULI = ('pezzi', 'marea', 'mutazione', 'macchine', 'invasione', 'octopus', 'prigionieri', 'stracci', 'pirati')
RADICE = os.path.abspath(os.path.join(QUI, '..', '..', 'assets'))


def piatto(normali, alfa):
    """normali = immagine RGB (z nel blu), alfa = maschera della stessa misura. Guarda i 3 pixel lungo il contorno."""
    z = np.asarray(normali.convert('RGB'), np.float32)[..., 2] / 127.5 - 1
    dentro = np.asarray(alfa) > 24        # anche le membrane trasparenti contano per intero
    orlo = dentro & (distance_transform_edt(dentro) <= 3)
    return round(float((z[orlo] > .9).mean()), 3) if orlo.any() else 0.0


def del_soggetto(d):
    import cuoci as C
    B = C.B
    import kit as K
    import bpy
    B.nuovo(1)
    e = K.perno()
    d['fn'](K)
    for o in list(bpy.context.scene.objects):
        if o is not e and o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
            o.parent = e
    prima, B.PXU = B.PXU, d.get('pxu', 4)
    foto, normali = B.scatta(d['w'], d['h'], 1.0, d.get('centro', (0, 0)), ss=1, normali=True)
    B.PXU = prima
    return piatto(normali, foto.getchannel('A'))


def scrivi(cartella, id, valore):
    p = os.path.join(RADICE, cartella, 'manifest.json')
    m = json.load(open(p))
    if id in m:
        m[id]['piatto'] = valore
        with open(p, 'w') as f:
            json.dump(m, f, ensure_ascii=False, indent=1)
            f.write('\n')


def zombie():
    p = os.path.join(RADICE, 'zombies', 'manifest.json')
    for id, d in json.load(open(p)).items():
        if 'normal' not in d:
            continue
        foto = Image.open(os.path.join(RADICE, 'zombies', d['file'])).convert('RGBA')
        n = Image.open(os.path.join(RADICE, 'zombies', d['normal']))
        v = piatto(n, foto.getchannel('A').resize(n.size))
        scrivi('zombies', id, v)
        print('zombie', id, v, flush=True)


if __name__ == '__main__':
    import cuoci as C
    sys.modules['cuoci'] = C
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    prova = '--prova' in sys.argv
    moduli = arg[:1] or MODULI
    for m in moduli:
        importlib.import_module(m)
    solo = arg[1:]
    for id, d in list(C.REGISTRO.items()):
        if d['tipo'] != 'corpo' or (solo and id not in solo):
            continue
        v = del_soggetto(d)
        print(d['fn'].__module__, id, v, flush=True)
        if not prova:
            scrivi(d['cartella'], id, v)
    if not arg:
        zombie()
