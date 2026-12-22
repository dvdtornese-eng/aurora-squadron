#!/usr/bin/env python3
"""Rumore ripetibile 256x256 per scie e affondamenti (assets/enemies/sea/wake_noise.png).
R: nuvole larghe (deformazione), G: grana fine, B: merletto di schiuma (celle di Worley)."""
import pathlib
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(1943)
yy, xx = np.mgrid[0:N, 0:N] / N


def valori(periodo):
    """Rumore a valori ripetibile con `periodo` celle per lato."""
    g = rng.random((periodo, periodo))
    x, y = xx * periodo, yy * periodo
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = g[iy % periodo, ix % periodo], g[iy % periodo, (ix + 1) % periodo]
    c, d = g[(iy + 1) % periodo, ix % periodo], g[(iy + 1) % periodo, (ix + 1) % periodo]
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def nuvole(periodi):
    out, peso, tot = 0.0, 1.0, 0.0
    for p in periodi:
        out, tot, peso = out + valori(p) * peso, tot + peso, peso * 0.55
    return out / tot


def stira(a):
    lo, hi = np.percentile(a, [1, 99])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def celle(periodo, wx, wy):
    """Bordi delle celle: chiaro sulle pareti, scuro nei buchi."""
    punti = rng.random((periodo, periodo, 2))
    x, y = (xx + wx) * periodo, (yy + wy) * periodo
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    f1 = np.full(x.shape, 9.0)
    f2 = np.full(x.shape, 9.0)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            p = punti[(iy + dy) % periodo, (ix + dx) % periodo]
            d = np.hypot(ix + dx + p[..., 0] - x, iy + dy + p[..., 1] - y)
            f2 = np.where(d < f1, f1, np.minimum(f2, d))
            f1 = np.minimum(f1, d)
    return 1.0 - np.clip((f2 - f1) * 1.6, 0, 1)


r = stira(nuvole([5, 10, 20, 40]))
g = stira(nuvole([24, 48, 96]))
wx, wy = (nuvole([8, 16, 32]) - 0.5) * 0.09, (nuvole([8, 16, 32]) - 0.5) * 0.09
b = stira(celle(11, wx, wy) * 0.55 + celle(23, wy, wx) * 0.45 + (nuvole([16, 32, 64]) - 0.5) * 0.7)
img = (np.dstack([r, g, b]) * 255 + 0.5).astype(np.uint8)
dest = pathlib.Path(__file__).resolve().parent.parent / "assets/enemies/sea/wake_noise.png"
Image.fromarray(img, "RGB").save(dest, optimize=True)
print(dest, dest.stat().st_size)
