#!/usr/bin/env python3
"""I massi che cadono nei quadri bonus (assets/enemies/rocks/): un sasso che rotola in 16 pose, con la luce sempre in alto a sinistra.
uso: python rocce.py [lava ice moon space]      (numpy, scipy, Pillow; circa 10 secondi l'uno)

La forma è un poliedro irregolare con la superficie mossa: per ogni direzione si sa quanto è lontana dal centro. La si guarda dall'alto
punto per punto. Niente risorse esterne."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bestiario"))
from rilievo import piatto

FUORI = Path(__file__).resolve().parents[2] / "assets/enemies/rocks"
POSE, LATO, FINE = 16, 176, 2          # pose, pixel per posa, sovracampionamento
UNITA = 58.0                           # lato della posa in unità di gioco, per il masso grande
VISTA = 1.22                           # mezzo lato inquadrato, in raggi del sasso
LUCE = np.array([-0.50, -0.56, 0.66]) / np.linalg.norm([-0.50, -0.56, 0.66])
ASSE = np.array([0.55, 0.30, 0.78]) / np.linalg.norm([0.55, 0.30, 0.78])
GRIGLIA = (256, 512)                   # colatitudine, longitudine


def rumore(caso, d, scala, ottave=4):
    """Rumore dolce sulla sfera delle direzioni, circa da -1 a 1."""
    tot, peso = np.zeros(d.shape[:-1]), 0.0
    for o in range(ottave):
        dado = gaussian_filter(caso.standard_normal((40, 40, 40)), 1.0, mode="wrap")
        dado /= dado.std()
        tot += map_coordinates(dado, np.moveaxis(d * scala * 2 ** o + 20.0, -1, 0), order=1, mode="wrap") * 0.5 ** o
        peso += 0.5 ** o
    return tot / peso / 1.5


def direzioni():
    a, b = np.meshgrid(np.linspace(0, np.pi, GRIGLIA[0]), np.linspace(0, 2 * np.pi, GRIGLIA[1]), indexing="ij")
    return np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1)


def leggi(mappa, d):
    a = np.arccos(np.clip(d[..., 2], -1, 1)) / np.pi * (GRIGLIA[0] - 1)
    b = np.mod(np.arctan2(d[..., 1], d[..., 0]), 2 * np.pi) / (2 * np.pi) * (GRIGLIA[1] - 1)
    if mappa.ndim == 2:
        return map_coordinates(mappa, [a, b], order=1)
    return np.stack([map_coordinates(mappa[..., i], [a, b], order=1) for i in range(mappa.shape[2])], -1)


def poliedro(caso, d, facce, bordo):
    n = caso.standard_normal((facce, 3))
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    h = caso.uniform(0.80, 1.0, facce)
    k = np.maximum(d @ n.T, 1e-3) / h                   # 1 / distanza di ogni faccia lungo la direzione
    return 1.0 / (np.log(np.exp(k * bordo).sum(-1)) / bordo)


def materiale(quale, d):
    """Raggio, colore, luce propria e lucidità per ogni direzione."""
    caso = np.random.default_rng({"lava": 7, "ice": 21, "moon": 5, "space": 33}[quale])
    luce, lucido = np.zeros(d.shape), 0.0
    grana = rumore(caso, d, 5.0)
    if quale == "ice":
        r = poliedro(caso, d, 16, 48.0) * (0.55 + 0.45 * poliedro(caso, d, 70, 40.0))       # schegge grandi scheggiate a loro volta
        vene = np.clip(1.0 - np.abs(rumore(caso, d, 1.7)) * 7.0, 0, 1)
        r -= 0.045 * vene                                                                   # le vene sono crepe: fanno ombra
        colore = np.array([0.17, 0.40, 0.64]) + 0.17 * grana[..., None] + vene[..., None] * np.array([0.42, 0.30, 0.16])
        colore = colore + np.clip(rumore(caso, d, 3.2, 2) * 2.0 - 0.7, 0, 1)[..., None] * np.array([0.30, 0.24, 0.16])   # brina
        luce = np.ones(d.shape) * np.array([0.0, 0.025, 0.06])
        lucido = 0.75
    elif quale == "moon":
        r = poliedro(caso, d, 40, 16.0) * (1.0 + 0.035 * rumore(caso, d, 2.2))
        colore = np.ones(d.shape) * np.array([0.36, 0.35, 0.335]) * (1.0 + 0.4 * grana[..., None])
        for _ in range(16):
            c = caso.standard_normal(3)
            c /= np.linalg.norm(c)
            q = np.arccos(np.clip(d @ c, -1, 1)) / caso.uniform(0.14, 0.46)
            r += 0.028 * np.exp(-((q - 1.0) / 0.2) ** 2) - 0.085 * np.clip(1 - q ** 2, 0, 1)
            colore *= 1.0 - 0.35 * np.clip(1.0 - q, 0, 1)[..., None]
    elif quale == "lava":
        r = poliedro(caso, d, 26, 22.0) * (1.0 + 0.05 * rumore(caso, d, 2.4))
        crepa = np.clip(1.0 - np.abs(rumore(caso, d, 2.3, 3)) * 7.0, 0, 1)
        r -= 0.05 * crepa
        colore = np.ones(d.shape) * np.array([0.20, 0.165, 0.155]) * (1.0 + 0.45 * grana[..., None])
        luce = crepa[..., None] ** 1.6 * np.array([2.1, 0.62, 0.10]) + crepa[..., None] ** 5 * np.array([0.6, 0.9, 0.35])
    else:
        r = poliedro(caso, d, 18, 34.0) * (0.6 + 0.4 * poliedro(caso, d, 60, 30.0)) * (1.0 + 0.04 * rumore(caso, d, 6.0, 3))
        colore = np.ones(d.shape) * np.array([0.21, 0.165, 0.26]) * (1.0 + 0.55 * grana[..., None])
        for _ in range(11):                                                                 # butterature col bordo rialzato
            c = caso.standard_normal(3)
            c /= np.linalg.norm(c)
            q = np.arccos(np.clip(d @ c, -1, 1)) / caso.uniform(0.12, 0.34)
            r += 0.022 * np.exp(-((q - 1.0) / 0.22) ** 2) - 0.075 * np.clip(1 - q ** 2, 0, 1)
            colore *= 1.0 - 0.4 * np.clip(1.0 - q, 0, 1)[..., None]
        vena = np.clip(1.0 - np.abs(rumore(caso, d, 1.9, 3)) * 9.0, 0, 1)                 # filoni di cristallo in fondo alle crepe
        r -= 0.045 * vena
        luce = vena[..., None] ** 1.5 * np.array([0.02, 1.4, 1.6]) * (0.75 + 0.5 * grana[..., None])
        lucido = 0.3
    # Una punta sola non deve rimpicciolire tutto il sasso.
    tetto = 1.28 * np.median(r)
    r = np.minimum(r, tetto)
    r *= 1.14 / r.max()
    return r, np.clip(colore, 0.02, 1.0), np.clip(luce, 0, None), lucido


def gira(angolo):
    x, y, z = ASSE
    K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(angolo) * K + (1 - np.cos(angolo)) * K @ K


def posa(mappe, angolo, normali=False):
    raggio, colore, luce, lucido = mappe
    n = LATO * FINE
    v = (np.arange(n) + 0.5) / n * 2 * VISTA - VISTA
    x, y = np.meshgrid(v, v)
    R = gira(angolo)

    def fuori(p):
        l = np.linalg.norm(p, axis=-1)
        return l - leggi(raggio, (p / np.maximum(l, 1e-6)[..., None]) @ R)

    # Si scende verso il sasso a piccoli passi finché non lo si tocca, poi si affina.
    alto = np.full(x.shape, np.nan)
    passo = 0.07
    for z in np.arange(VISTA, -VISTA, -passo):
        libero = np.isnan(alto)
        if not libero.any():
            break
        p = np.stack([x[libero], y[libero], np.full(libero.sum(), z)], -1)
        tocca = fuori(p) < 0
        idx = np.flatnonzero(libero)[tocca]
        alto.flat[idx] = z
    pieno = ~np.isnan(alto)
    xs, ys, dentro = x[pieno], y[pieno], alto[pieno]
    sopra = dentro + passo
    for _ in range(7):
        m = (dentro + sopra) / 2
        sotto = fuori(np.stack([xs, ys, m], -1)) < 0
        dentro, sopra = np.where(sotto, m, dentro), np.where(sotto, sopra, m)
    p = np.stack([xs, ys, dentro], -1)
    e = 0.012
    g = np.stack([fuori(p + e * np.eye(3)[i]) - fuori(p - e * np.eye(3)[i]) for i in range(3)], -1)
    g /= np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)
    if normali:                                        # per la misura del volume (bestiario/rilievo.py)
        im = np.zeros((n, n, 4), np.uint8)
        im[pieno, :3] = (g * 127.5 + 127.5).astype(np.uint8)
        im[pieno, 3] = 255
        return Image.fromarray(im)
    d = (p / np.linalg.norm(p, axis=-1, keepdims=True)) @ R
    sole = np.clip(g @ LUCE, 0, 1)[..., None]
    cielo = (0.5 + 0.5 * g[..., 2:3]) * np.array([0.34, 0.40, 0.48])
    c = leggi(colore, d) * (sole * np.array([1.75, 1.62, 1.42]) + cielo)
    mezzo = LUCE + np.array([0, 0, 1.0])
    c += lucido * np.clip(g @ (mezzo / np.linalg.norm(mezzo)), 0, 1)[..., None] ** 26
    # Un filo chiaro dal lato del sole stacca la sagoma dallo sfondo.
    c += 0.30 * (1 - np.clip(g[..., 2:3], 0, 1)) ** 2.5 * np.clip(-(g[..., :1] + g[..., 1:2]) * 0.7, 0, 1)
    c += leggi(luce, d)
    c = np.clip(1.0 - np.exp(-c * 1.25), 0, 1) ** (1 / 1.6)
    im = np.zeros((n, n, 4), np.float32)
    im[pieno, :3] = c
    im[pieno, 3] = 1
    im = im.reshape(LATO, FINE, LATO, FINE, 4).mean((1, 3))
    im[..., :3] /= np.maximum(im[..., 3:], 1e-6)
    return (im * 255 + 0.5).astype(np.uint8)


def cuoci(quale):
    mappe = materiale(quale, direzioni())
    foglio = np.concatenate([posa(mappe, 2 * np.pi * i / POSE) for i in range(POSE)], 1)
    FUORI.mkdir(parents=True, exist_ok=True)
    Image.fromarray(foglio).save(FUORI / f"rock_{quale}.webp", quality=90, method=6, alpha_quality=95)
    print(quale, foglio.shape, (FUORI / f"rock_{quale}.webp").stat().st_size // 1024, "KB")


def volume(quale):
    n = posa(materiale(quale, direzioni()), 0.0, normali=True)
    return piatto(n, n.getchannel("A"))


if __name__ == "__main__":
    tutti = ["lava", "ice", "moon", "space"]
    for quale in sys.argv[1:] or tutti:
        cuoci(quale)
    voci = {f"rock_{q}": {"file": f"rock_{q}.webp", "w": UNITA, "h": UNITA, "scale": round(LATO / UNITA, 3), "frames": POSE, "piatto": volume(q),
                          "note": "masso dei quadri bonus: 16 pose di un giro completo"} for q in tutti}
    (FUORI / "manifest.json").write_text(json.dumps(voci, indent="\t", ensure_ascii=False) + "\n")
