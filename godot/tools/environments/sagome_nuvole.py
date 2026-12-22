#!/usr/bin/env python3
"""Sagome delle otto nuvole di clouds.webp per SHAPES in scripts/environments/scenery_clouds.gd: da rilanciare se il foglio cambia.

Tre quarti di ogni riquadro sono vuoti, ma la scheda grafica li lavorerebbe lo stesso. Ogni sagoma è un poligono convesso di pochi
lati attorno a tutto quello che si vede, anche dove gli shader sfocano la nuvola (textureLod) e nella versione web, che ha il foglio a metà.
Uso: python3 tools/environments/sagome_nuvole.py    (servono numpy, scipy e Pillow)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial import ConvexHull

FOGLIO = Path(__file__).resolve().parents[2] / 'assets/environments/sky/clouds.webp'
LATO = 512
LATI = 9
# (livello di sfocatura, opacità su 255 sotto la quale non si vede nulla): nuvole basse; alte, qui e sul web; ombre, qui e sul web
SOGLIE = [(0, .5), (3, 1.5), (4, 1.5), (5, 9)]


def punti(cella):
    fuori = []
    for livello, soglia in SOGLIE:
        s = 2 ** livello
        media = cella.reshape(LATO // s, s, LATO // s, s).mean((1, 3))
        y, x = np.where(media > soglia)
        for dx in (-s, 2 * s):          # il filtro della texture arriva al punto accanto
            for dy in (-s, 2 * s):
                fuori.append(np.stack([x * s + dx, y * s + dy], 1))
    return np.concatenate(fuori).clip(0, LATO)


def croce(a, b):
    return a[0] * b[1] - a[1] * b[0]


def semplifica(p):
    """Toglie un lato per volta allungando i due vicini finché si incontrano: la sagoma cresce sempre e non taglia mai nulla."""
    p = [q.astype(float) for q in p]
    while len(p) > LATI:
        scelte = []
        for i in range(len(p)):
            a, b, c, d = (p[(i + k) % len(p)] for k in (-1, 0, 1, 2))
            u, v = b - a, c - d
            if abs(croce(u, v)) < 1e-6:
                continue
            q = a + u * croce(d - a, v) / croce(u, v)
            if np.dot(q - b, u) >= 0 and np.dot(q - c, v) >= 0 and q.min() >= 0 and q.max() <= LATO:
                scelte.append((abs(croce(b - q, c - q)), i, q))
        if not scelte:
            break
        _, i, q = min(scelte, key=lambda s: s[0])
        p[i] = q
        p.pop((i + 1) % len(p))
    return np.array(p)


def main():
    a = np.asarray(Image.open(FOGLIO).convert('RGBA'))[..., 3].astype(np.float32)
    for k in range(8):
        y, x = k // 4 * LATO, k % 4 * LATO
        p = punti(a[y:y + LATO, x:x + LATO])
        s = semplifica(p[ConvexHull(p).vertices])
        centro = s.mean(0)               # arrotonda verso fuori
        s = np.where(s > centro, np.ceil(s), np.floor(s)).astype(int)
        print('\t[%s],' % ', '.join(f'{v}' for v in s.ravel()))


if __name__ == '__main__':
    main()
