"""Prova veloce: python prova.py nome [gradi...]  ->  un'immagine con le pose chieste, su fondo mare."""
import importlib
import os
import sys
import time
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI]
import numpy as np
from PIL import Image
import banco as B

nome = sys.argv[1]
ang = [float(a) for a in sys.argv[2:]] or [0, 30, -45, 180]
t = time.time()
B.nuovo(int(os.environ.get('CAMP', 24)))
m = importlib.import_module('mezzi.' + nome)
meta = m.costruisci()
B.luce(meta.get('verso', 1))
e = B.perno()
mpu = meta['apertura_m'] / meta['apertura_u']
foto = []
for a in ang:
    e.rotation_euler = (0, np.radians(a), 0)
    c, n = B.scatta(*meta['riquadro_u'], mpu, meta.get('centro_u', (0, 0)))
    foto += [B.nitido(c)] + ([n.convert('RGBA')] if a == ang[0] else [])
Z = int(os.environ.get('ZOOM', 3))
w, h = foto[0].size
f = Image.new('RGBA', (len(foto) * w * Z, h * Z), (38, 96, 128, 255))
for i, c in enumerate(foto):
    if meta.get('verso', 1) < 0 and os.environ.get('GIRA'):
        c = c.rotate(180)
    f.alpha_composite(c.resize((w * Z, h * Z), Image.LANCZOS), (i * w * Z, 0))
out = os.environ.get('OUT', f'/tmp/sprite-tmp/{nome}.png')
f.convert('RGB').save(out)
print(out, f.size, round(time.time() - t, 1), 's')
