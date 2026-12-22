"""Pezzi di coperta comuni alle navi: base, mitragliere, scialuppe, bitte, catene, fumaiolo."""
import math
import numpy as np
from mezzi_kit import *

GRIGIO, GRIGIO2, SCURO = '#7f8b90', '#6a767c', '#2c3133'


def base_navale(k, g=GRIGIO, g2=GRIGIO2):
    k.v = k.vernice('grigio', g, usura=.75, sporco=.6, ruggine=.12, strisce=.03)
    k.v2 = k.vernice('grigio2', g2, usura=.7, sporco=.65, ruggine=.18, strisce=.04)
    k.sc = k.vernice('scuro', SCURO, usura=.6, metal=.4, rough=.4, ruggine=.1)
    k.nero = k.vernice('nero', '#0b0c0d', usura=0, ruggine=0, sporco=0)
    k.legno_b = k.vernice('barca_l', '#a58658', usura=.3, ruggine=0); k.tela = k.vernice('tela', '#c9c2ab', usura=0, ruggine=0, rough=.9, bump=.2)
    k.vetro = k.vernice('vetro', '#2f4b58', rough=.08, metal=.4, usura=0, ruggine=0, sporco=.2)
    k.tetto = k.vernice('tetto', '#8f9a9b', usura=.8, sporco=.6, ruggine=.08)


# ---- pezzi navali
def mitra25(k, x, y, z, rot, s=1., canne=2):
    k.spingi(x, y, z, rot, s)
    k.cil((0, 0, 0), 1.5, .5, k.v2, seg=20, bev=.1); k.scatola((0, -.3, .4), (1.9, 2.0, 1.0), k.v, .2)
    for q in ((-.5, .5) if canne == 2 else (-.75, 0, .75)): k.tubo((q, .5, 1.3), (q, 3.9, 1.5), .27, k.sc, seg=8)
    k.togli()


def piazzola25(k, x, y, z, rot, r=2.9, canne=2, s=1.):
    """balconcino con parapetto e mitragliera"""
    k.cil((x, y, z - 1.2), r, 1.2, k.v2, r2=r, seg=30, bev=.15); k.anello((x, y, z), r - .15, 0, k.v, 30, sq=(.45, 1.1))
    mitra25(k, x, y, z, rot, s, canne)


def scialuppa(k, x, y, z, rot, l=7., w=2.1, telo=True):
    k.spingi(x, y, z, rot)
    p = liscia([(0, l / 2), (w / 2 * .75, l * .28), (w / 2, 0), (w / 2 * .85, -l * .34), (w * .28, -l / 2), (-w * .28, -l / 2), (-w / 2 * .85, -l * .34), (-w / 2, 0), (-w / 2 * .75, l * .28)], 4)
    k.prisma(p, 0, 1.1, k.v, .2, .8)
    k.prisma(restringi(p, .32), .9, 1.25, k.tela if telo else k.legno_b, .12)
    if telo: k.scatola((0, 0, 1.2), (.22, l * .8, .25), k.tela, .1)
    else:
        for q in (-.22, .05, .3): k.scatola((0, q * l, 1.2), (w * .8, .5, .2), k.v2, .05)
    k.togli()


def bitte(k, pts, z):
    for x, y in pts:
        for d in (-.55, .55): k.cil((x, y + d, z), .36, .7, k.sc, seg=10, bev=.08)


def catena(k, pts, z):
    for a, b in zip(pts, pts[1:]):
        L = math.dist(a, b); n = max(1, int(L / .95))
        for i in range(n):
            t = (i + .5) / n; k.scatola((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z), (.62, .72, .3) if i % 2 else (.36, .8, .5), k.sc, .1, rot=math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) - 90)


def fumaiolo_tondo(k, x, y, z, rx, ry, h, fasce=True):
    k.cil((x, y, z), 1, h, k.v, seg=40, bev=.05, sx=rx, sy=ry)
    k.cil((x, y, z + h * .8), 1, h * .2 + .3, k.sc, seg=40, bev=.05, sx=rx * 1.05, sy=ry * 1.05)
    k.cil((x, y, z + h + .3), 1, .12, k.nero, seg=40, bev=0, sx=rx * .86, sy=ry * .88)
    for q in np.linspace(-.6, .6, 4): k.tubo((x - rx * .8 * math.sqrt(1 - q * q), y + q * ry, z + h + .5), (x + rx * .8 * math.sqrt(1 - q * q), y + q * ry, z + h + .5), .16, k.v2, seg=6)
    k.tubo((x, y - ry * .85, z + h + .5), (x, y + ry * .85, z + h + .5), .16, k.v2, seg=6)


def lofted(k, basso, alto, z0, z1, mat, bev):
    bm = bmesh.new(); lo = [bm.verts.new((*p, z0)) for p in basso]; hi = [bm.verts.new((*p, z1)) for p in alto]; n = len(lo)
    bm.faces.new(hi); bm.faces.new(lo[::-1])
    for i in range(n): bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
    return k._ogg(bm, mat, bev)
