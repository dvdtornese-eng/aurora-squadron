"""Pezzi delle mosse speciali dei piloti (docs/POTERI.md): il drago di Mei, il ghiaccio di Misha, il petalo di Colette.
Li monta scripts/view/wonders_view.gd. Il drago è testa, un pezzo di corpo che si ripete sovrapposto, e coda: muso verso l'alto.
    python cuoci.py poteri
"""
import numpy as np
import forme as F
import kit as K
from cuoci import soggetto

QUI_ = 'effects/armory'
GIADA, GIADA_SCURA, ORO = '#2fae78', '#0a4a3a', '#e9b23c'


def _drago(k):
    pelle = k.pelle(GIADA, GIADA_SCURA, macchie='#57d79a', scaglie=1.9, grana=1.2, umido=.75, seme=4, bordo='#c9ffd9')
    oro = k.metallo(ORO, .24, .3, seme=6)
    cresta = k.pelle('#f0c04a', '#a4481a', grana=.9, umido=.4, seme=8, bordo='#fff2b0')
    return pelle, oro, cresta


@soggetto('dragon_body', QUI_, 44, 34, pxu=5, verso=1, detriti=False)
def dragon_body(k):
    """Un anello del corpo: schiena tonda a scaglie, due placche d'oro sui fianchi, la cresta in mezzo."""
    pelle, oro, cresta = _drago(k)
    F.sfera(0, 0, 0, 13.2, pelle, (1, .98, .8), seg=48)
    for q in (-1, 1):
        k.piastra([(q * 11.0, 6.0), (q * 18.6, -1.0), (q * 16.8, -7.5), (q * 10.0, -5.0)], 1.5, 4.5, oro, gonfio=.8)
        k.spina(q * 13.0, -2.0, 4.0, 8.0, 1.5, cresta, (q * .8, -1, .3))
    k.piastra([(0, 9.0), (3.0, 1.0), (2.2, -7.0), (0, -13.5), (-2.2, -7.0), (-3.0, 1.0)], 9.4, 12.6, cresta, gonfio=1.0)


@soggetto('dragon_tail', QUI_, 44, 58, pxu=5, verso=1, detriti=False)
def dragon_tail(k):
    """La coda: si assottiglia e finisce in un ciuffo di fiamma."""
    pelle, oro, cresta = _drago(k)
    k.tubo([(0, 22, 0), (0, 10, 0), (1.2, -2, 0), (0, -10, 0)], [10.0, 7.6, 5.0, 3.2], pelle)
    for x, y, r in ((0, 13, 1.0), (.6, 5, .8), (.8, -3, .65)):
        k.piastra([(x, y + 5 * r), (x + 2.6 * r, y), (x, y - 6 * r), (x - 2.6 * r, y)], 7.5 * r, 10.0 * r, cresta, gonfio=.8)
    for a, lunga in ((-46, 13), (-24, 17), (0, 20), (24, 17), (46, 13)):
        s, c = np.sin(np.radians(a)), np.cos(np.radians(a))
        k.tubo([(0, -8, 1), (s * lunga * .55, -8 - c * lunga * .5, 2.4), (s * lunga * .8, -8 - c * lunga, 1)], [2.6, 2.2, .15], cresta)
    F.sfera(0, -8.5, 1.5, 3.6, oro, (1, .8, .8), seg=24)


@soggetto('dragon_head', QUI_, 76, 84, pxu=5, verso=1, detriti=False)
def dragon_head(k):
    """Testa di drago orientale vista dall'alto: muso largo, corna a ramo, criniera, baffi, occhi accesi."""
    pelle, oro, cresta = _drago(k)
    bianco = k.lucido('#fff4d8', .3)
    occhio = k.acceso('#ffd23a', 2.6, cuore='#fffbe0')
    nero = k.lucido('#10130f', .2)
    # criniera dietro, a fiamme
    for a, lunga, r in ((-78, 21, 3.2), (-60, 26, 3.6), (-42, 28, 3.8), (-24, 28, 3.8), (-8, 27, 3.6), (8, 27, 3.6), (24, 28, 3.8), (42, 28, 3.8), (60, 26, 3.6), (78, 21, 3.2)):
        s, c = np.sin(np.radians(a)), np.cos(np.radians(a))
        k.tubo([(s * 5, -5 - c * 3, 0), (s * lunga * .66, -6 - c * lunga * .55, 3.0), (s * lunga * .92 + np.sign(s) * 2, -6 - c * lunga, .5)], [r, r * .85, .2], cresta)
    k.carne([(0, -6, 2, 11.5), (0, 5, 2.5, 9.6), (7, 1, 3, 6.0), (5.0, 15, 1.5, 6.4), (0, 20, 1.0, 6.6), (3.6, 25, 1.0, 4.6)], pelle, passo=.55, rilievo=.5, scala=2.0, spec=True, seme=3)
    for q in (-1, 1):
        k.tubo([(q * 5, -5, 9), (q * 10, -14, 14), (q * 13, -26, 15), (q * 11, -34, 14)], [2.3, 1.9, 1.3, .2], oro)
        k.tubo([(q * 11, -18, 14.5), (q * 17, -22, 16), (q * 20.5, -28, 15)], [1.5, 1.1, .2], oro)
        k.tubo([(q * 5.5, 25, 3), (q * 15, 30, 5), (q * 23, 22, 5), (q * 27, 8, 3), (q * 32, 2, 2)], [1.0, .85, .7, .5, .12], oro)
        F.sfera(q * 8.2, 5.5, 9.2, 2.9, nero, (1, 1.15, .7), seg=28)
        F.sfera(q * 8.4, 5.9, 10.2, 2.2, occhio, (1, 1.15, .7), seg=28)
        k.piastra([(q * 4.0, 5.0), (q * 7.0, 11.5), (q * 12.5, 11.0), (q * 14.5, 4.0), (q * 9.0, 9.0)], 10.0, 12.4, cresta, gonfio=.8)
        F.sfera(q * 3.6, 27.2, 5.4, 1.6, nero, (1, .8, .6), seg=20)
        k.spina(q * 7.4, 23.0, 1.5, 6.0, 1.3, bianco, (q * .7, 1, -.1))
        k.spina(q * 9.2, 17.0, 1.2, 4.6, 1.1, bianco, (q * 1, .5, -.1))
    k.piastra([(0, 24), (2.6, 14), (3.4, 4), (0, -12), (-3.4, 4), (-2.6, 14)], 9.5, 12.0, oro, gonfio=.9)
    F.sfera(0, 1.5, 14.0, 2.6, k.acceso('#8dffcf', 1.6, cuore='#ffffff'), (1, 1.2, .7), seg=28)


@soggetto('ice_block', QUI_, 52, 52, pxu=5, verso=1, detriti=False)
def ice_block(k):
    """Il ghiaccio che chiude un nemico: corona di cristalli puntuti e una lastra sottile in mezzo, da cui si vede dentro."""
    vivo = k.lucido('#7fc8ee', .08, bordo='#f4fdff')
    scuro = k.lucido('#3d8fc4', .12, bordo='#c9f0ff')
    r = np.random.default_rng(5)
    F.sfera(0, 0, -6, 17.5, k.velo('#a9e2ff', .34, .12, vene=('#ffffff', 7.0)), (1, 1, .42), seg=64)
    for i in range(22):
        a = 2 * np.pi * i / 22 + r.uniform(-.1, .1)
        dentro, lunga = r.uniform(12.5, 15.0), r.uniform(6.0, 10.6)
        s, c = np.sin(a), np.cos(a)
        F.cilindro((s * dentro, c * dentro, r.uniform(-3, 1)), (s * (dentro + lunga), c * (dentro + lunga), r.uniform(3, 9)), r.uniform(2.0, 3.5), vivo if i % 3 else scuro, .12, 6)
    for i in range(9):
        a = r.uniform(0, 2 * np.pi)
        d = r.uniform(11.0, 15.0)
        F.cilindro((np.sin(a) * d, np.cos(a) * d, 0), (np.sin(a) * d * .82, np.cos(a) * d * .82, r.uniform(7, 11)), r.uniform(1.6, 2.6), vivo, .1, 6)


@soggetto('petal', QUI_, 18, 22, pxu=8, verso=1, detriti=False)
def petal(k):
    """Un petalo ricurvo, chiaro all'orlo e blu nel cuore."""
    mat = k.pelle('#a69dff', '#6d5cf0', grana=1.4, umido=.5, seme=12, bordo='#f3efff')
    n, m = 22, 18
    v, f = [], []
    for i in range(n + 1):
        t = i / n
        larga = 7.2 * np.sin(np.pi * (.012 + .94 * t) ** .8) ** .8 * (1 - .12 * np.exp(-((t - 1) / .06) ** 2))
        for j in range(m + 1):
            u = j / m * 2 - 1
            v.append((u * larga, -9.0 + 18.0 * t - 1.6 * (1 - abs(u)) * (t > .97), 5.4 * u * u + 4.2 * np.sin(np.pi * t) * (1 - .5 * u * u) + .35 * np.cos(u * 14)))
    for i in range(n):
        for j in range(m):
            p = i * (m + 1) + j
            f.append((p, p + 1, p + m + 2, p + m + 1))
    F._maglia('petalo', v, f, mat)
