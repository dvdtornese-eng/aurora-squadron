"""Armi raccolte in volo: cassa di rifornimento e paracadute di ogni arma, e il razzo pesante. Tutto modellato e illuminato.

Cassa e calotta sono inclinate verso chi gioca: si vedono la cima e il fianco davanti, quindi hanno spessore.
Lettere e colori sono quelli di `Arsenal.LETTERS` e `Arsenal.COLORS` (scripts/combat/arsenal.gd). Le monta scripts/view/items_layer.gd.
    python cuoci.py armi
"""
import os

import bpy
import numpy as np
import forme as F
import kit as K
from cuoci import soggetto

QUI_ = 'effects/armory'
ARMI = {'laser': ('L', '#ff4f6d'), 'flame': ('F', '#ff8a1e'), 'tesla': ('T', '#35c4f0'), 'rockets': ('R', '#f2c01e'),
        'wings': ('W', '#4fcf58')}
CARATTERE = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'fonts', 'BarlowCondensed-Bold.ttf'))


def inclina(gradi):
    """Raccoglie quello che c'e' in scena sotto un vuoto inclinato: il fianco davanti viene a vista."""
    e = bpy.data.objects.new('inclina', None)
    bpy.context.collection.objects.link(e)
    for o in list(bpy.context.scene.objects):
        if o is not e and o.parent is None and o.type not in ('LIGHT', 'CAMERA') and o.name != 'perno':
            o.parent = e
    e.rotation_euler = (np.radians(gradi), 0, 0)


def lettera(testo, z, corpo, spessore, mat, orlo=0.0):
    c = bpy.data.curves.new('lettera', 'FONT')
    c.body, c.size, c.align_x, c.align_y = testo, corpo, 'CENTER', 'CENTER'
    c.font = bpy.data.fonts.load(CARATTERE, check_existing=True)
    c.extrude, c.bevel_depth, c.bevel_resolution, c.offset = spessore, .18, 3, orlo
    c.materials.append(mat)
    o = bpy.data.objects.new('lettera', c)
    bpy.context.collection.objects.link(o)
    o.location = (0, 0, z)
    return o


def cassa(k, segno, colore):
    """Contenitore da lancio: scocca d'acciaio scuro, cantonali e nervature del colore dell'arma, sul coperchio il disco con la lettera."""
    scocca = k.vernice('#3d4a44', usura=.8, sporco=.55, metallo=.55, scala=4, seme=3, spigoli=.5)
    tinta = k.vernice(colore, chiaro='#fff6e0', usura=.45, sporco=.35, metallo=.3, ruvido=.34, scala=5, seme=7, lustro=.4)
    acciaio = k.metallo('#b9c1c6', .26, .35, seme=9)
    bianco = k.acceso('#fff8e6', .72)
    nero = k.lucido('#131719', .35)
    # corpo e coperchio bombati dallo smusso largo
    F.scatola(0, 0, -7.0, 25.0, 22.0, 8.6, scocca, 3.2)
    F.scatola(0, 0, 1.0, 22.4, 19.4, 2.6, scocca, 1.6)
    for x in (-1, 1):
        for y in (-1, 1):
            F.scatola(x * 10.6, y * 9.1, -7.4, 5.6, 5.6, 11.4, tinta, 1.9)
            F.sfera(x * 10.9, y * 9.4, 4.0, .9, acciaio, seg=14)
    for x in (-1, 1):
        F.scatola(x * 12.6, 0, -4.6, 1.6, 9.0, 4.0, acciaio, .6)           # maniglie sui fianchi
    for x in (-5.2, 0, 5.2):
        F.scatola(x, -11.3, -5.6, 2.6, 1.2, 5.6, tinta if x == 0 else scocca, .45)
    # il disco: ghiera d'acciaio, fondo del colore, lettera in rilievo con l'orlo nero
    F.cilindro((0, 0, 3.0), (0, 0, 4.6), 9.6, acciaio, 8.8, 48)
    F.cilindro((0, 0, 4.0), (0, 0, 5.3), 8.2, tinta, 7.6, 48)
    lettera(segno, 5.5, 14.6, .35, nero, orlo=.55)
    lettera(segno, 6.3, 14.6, .7, bianco)
    inclina(-20)


def calotta(k, colore):
    """Paracadute: otto spicchi gonfi, uno del colore dell'arma e uno di tela chiara, con le cuciture e il foro in cima."""
    tinta = k.vernice(colore, usura=.0, sporco=.35, metallo=0, ruvido=.6, scala=6, seme=13, lustro=.08, spigoli=.1)
    tela = k.vernice('#e9dfc4', usura=.0, sporco=.4, metallo=0, ruvido=.65, scala=6, seme=17, lustro=.05, spigoli=.1)
    filo = k.pelle('#cdbd93', '#6d5f3c', grana=.3, umido=.05, seme=19)
    R, H, n, m = 20.0, 13.0, 14, 12
    for s in range(8):
        v, f = [], []
        for i in range(n + 1):
            t = i / n                                           # 0 in cima, 1 all'orlo
            for j in range(m + 1):
                u = j / m                                       # attraverso lo spicchio
                a = (s + u) * np.pi / 4 + np.pi / 8
                gonfio = np.sin(np.pi * u)
                r = R * np.sin(t * np.pi / 2) * (1 + .09 * gonfio * t)
                z = H * np.cos(t * np.pi / 2) * (1 + .12 * gonfio) + gonfio * t * 1.2 - (1 - gonfio) * t * t * .6
                v.append((r * np.cos(a), r * np.sin(a) * .9, z + (t ** 4) * gonfio * 2.2))
        for i in range(n):
            for j in range(m):
                p = i * (m + 1) + j
                f.append((p, p + m + 1, p + m + 2, p + 1))
        F._maglia('spicchio', v, f, tinta if s % 2 == 0 else tela)
        a = s * np.pi / 4 + np.pi / 8
        punti = []
        for i in range(n + 1):
            t = i / n
            r, z = R * np.sin(t * np.pi / 2), H * np.cos(t * np.pi / 2) - t * t * .6
            punti.append((r * np.cos(a), r * np.sin(a) * .9, z + .2))
        for p, q in zip(punti, punti[1:]):
            F.cilindro(p, q, .34, filo, lati=8, tappi=False)
    F.sfera(0, 0, H + .2, 2.2, filo, (1, .9, .35), seg=20)
    inclina(-34)


for _id, (_segno, _colore) in ARMI.items():
    soggetto('crate_' + _id, QUI_, 32, 32, pxu=6, verso=1, detriti=False)(lambda k, s=_segno, c=_colore: cassa(k, s, c))
    soggetto('chute_' + _id, QUI_, 46, 40, pxu=5, verso=1, detriti=False)(lambda k, c=_colore: calotta(k, c))


@soggetto('thunder', QUI_, 16, 34, pxu=6, verso=1, detriti=False)
def thunder(k):
    """Razzo pesante: ogiva rossa, corpo d'acciaio con due fasce gialle, quattro alette, ugello."""
    corpo = k.vernice('#5b666d', usura=.7, sporco=.4, metallo=.75, scala=3, seme=21, ruvido=.3, lustro=.4)
    rosso = k.vernice('#d8362a', usura=.4, sporco=.3, metallo=.35, scala=3, seme=23, ruvido=.3, lustro=.5)
    giallo = k.vernice('#f2c01e', usura=.4, sporco=.3, metallo=.3, scala=3, seme=25, ruvido=.3, lustro=.5)
    nero = k.lucido('#141618', .3)
    F.cilindro((0, -10, 0), (0, 6, 0), 3.5, corpo, lati=32)
    F.cilindro((0, 6, 0), (0, 11, 0), 3.7, rosso, 2.5, 32)
    F.cilindro((0, 11, 0), (0, 15.2, 0), 2.5, rosso, .25, 32)
    F.cilindro((0, 3.2, 0), (0, 5.2, 0), 3.75, giallo, lati=32)
    F.cilindro((0, -6.2, 0), (0, -4.6, 0), 3.7, giallo, lati=32)
    F.cilindro((0, -12.6, 0), (0, -10, 0), 2.9, nero, 3.3, 32)
    for q in (-1, 1):
        k.piastra([(q * 2.6, -3.0), (q * 7.0, -9.6), (q * 7.0, -13.0), (q * 2.6, -11.0)], -.6, .6, rosso, gonfio=.25)
    F.scatola(0, -8.6, 2.6, 1.3, 7.0, 3.4, rosso, .5)
