"""Il piroscafo del convoglio amico, da scortare nelle missioni: intero e affondato."""
import math
import numpy as np
from mezzi_kit import *
from mezzi_coperta import base_navale, mitra25, scialuppa, bitte, fumaiolo_tondo
from mezzi_mare import acqua, frastaglia, labbri, spezza, schegge, mossa, ringhiera


def specchia(pts):
    """dalla meta di dritta (da prua a poppa) la sagoma intera"""
    return pts + [(-x, y) for x, y in reversed(pts)]


# ---------------------------------------------------------------- TRASPORTO TRUPPE
def telo(k, x, y, z, w, l, mat):
    """boccaporto col suo telo e le traverse di legno"""
    k.scatola((x, y, z), (w + .8, l + .8, .7), k.v2, .15)
    k.scatola((x, y, z + .6), (w, l, .7), mat, .3, cima=.9)
    for v in (-.3, 0, .3): k.scatola((x, y + v * l, z + 1.2), (w * .92, .28, .16), k.sc, .04)


def daihatsu(k, x, y, z, rot):
    """mezzo da sbarco Daihatsu: scafo aperto con rampa a prua"""
    k.spingi(x, y, z, rot)
    s = k.vernice('lancia', '#7d8468', usura=.7, sporco=.6, ruggine=.2)
    p = specchia([(1.3, 6.0), (1.75, 3.6), (1.8, -4.2), (1.2, -5.6)])
    k.prisma(p, 0, 1.6, s, .25, .8); k.prisma(restringi(p, .42), 1.4, 1.7, k.vernice('pozzo', '#343a30', usura=0, ruggine=.2), .04)
    k.scatola((0, 5.9, .5), (2.5, .5, 1.5), k.v2, .1, rx=-20)
    k.scatola((0, -3.9, 1.6), (2.4, 1.6, .7), s, .2)
    for v in (-1.4, 1.0, 3.0): k.scatola((0, v, 1.65), (2.6, .3, .2), k.legno_b, .05)
    k.togli()


def autocarro(k, x, y, z, rot):
    k.spingi(x, y, z, rot)
    c = k.vernice('camion', '#6f6a45', usura=.6, sporco=.6, ruggine=.15); tl = k.vernice('telone', '#9a8f68', usura=0, ruggine=0, rough=.9, bump=.3)
    for q in (-1, 1):
        for v in (-1.9, -.6, 1.9): k.tubo((q * .8, v, .55), (q * 1.3, v, .55), .55, k.nero, seg=14)
    k.scatola((0, 1.7, .7), (2.2, 1.7, 1.5), c, .4, cima=.85); k.scatola((0, 2.3, 1.5), (1.8, .3, .6), k.vetro, .05); k.scatola((0, 2.9, .6), (1.6, .9, .9), c, .25)
    k.scatola((0, -1.1, .9), (2.4, 3.6, .7), c, .15); k.scatola((0, -1.1, 1.6), (2.2, 3.4, .9), tl, .6, cima=.8)
    k.togli()


def trasporto(k, relitto=False):
    """piroscafo da trasporto: circa 24 x 96 unita, prua in su"""
    base_navale(k, '#777d76', '#4a504e')
    S = scafo([(48, .2), (45, 3.0), (38, 7.4), (26, 11.0), (8, 12), (-24, 12), (-38, 10.4), (-45, 8), (-48, 4.0)])
    k.prisma(S, 0, 4.6, k.vernice('carena', '#3f4444', usura=.6, sporco=.6, ruggine=.45, strisce=.08), .35, .76); k.prisma(restringi(S, .08), 4.5, 5.3, k.v, .2); k.cordone(restringi(S, .9), 4.9, 1.0, k.v)
    t = Tela(k.w, k.h, 12, '#8f7458'); t.scala(.86 + .28 * t.n(9, 3)); t.assi(.95, 9, 5, .14, .38)
    t.scala(1 - .2 * sfuma(.55, .9, t.n((1, 12), 7))); t.scala(1 - .2 * sfuma(.65, .95, t.n(3, 8)))
    m = k.vernice('coperta', '#8f7458', img=t.salva('tra'), usura=0, ruggine=0, sporco=.7, rough=.8)
    k.prisma(restringi(S, .9), 5.2, 5.5, m, .05); Z = 5.5
    tl = k.vernice('telo_v', '#8b8a68', usura=0, ruggine=0, sporco=.6, rough=.95, bump=.35); tl2 = k.vernice('telo_g', '#a39b84', usura=0, ruggine=0, sporco=.6, rough=.95, bump=.35)

    # castello di prua
    C = [p for p in restringi(S, .5) if p[1] > 35]; C = [p for p in C if p[0] >= 0] + [(8, 34.5), (-8, 34.5)] + [p for p in C if p[0] < 0]
    k.prisma(C, Z - .2, Z + 1.8, k.v, .25); ZC = Z + 1.8
    for q in (-1, 1): k.tubo((q * .9, 43.5, ZC + .1), (q * 1.8, 38.5, ZC + .1), .22, k.sc, seg=8)
    k.scatola((0, 37.4, ZC), (4.4, 1.8, .9), k.v2, .2); bitte(k, [(-4.6, 38), (4.6, 38), (-8.6, -41), (8.6, -41)], Z + .1)
    for q in (-1, 1): k.cil((q * 3.2, 41, ZC), .55, 1.0, k.v2, seg=12)

    # stive di prua: mezzo da sbarco sul boccaporto, autocarri ai lati
    telo(k, 0, 28.0, Z, 9.0, 9.5, tl); telo(k, 0, 11.6, Z, 9.6, 10.0, tl2)
    daihatsu(k, -1.2, 28.0, Z + 1.3, 6)
    for x, y, r in ((7.6, 28.5, 2), (-8.4, 14.5, 0), (-8.4, 7.8, 178), (8.5, 12.0, -3)): autocarro(k, x, y, Z, r)

    # albero di carico: colonna, bighi e verricelli
    def carico(y, dove):
        k.tubo((0, y, Z), (0, y, Z + 15), .62, k.v2, .34); k.tubo((-4.6, y, Z + 10.5), (4.6, y, Z + 10.5), .24, k.v2, seg=8)
        for p in dove: k.tubo((0, y, Z + 3), (*p, Z + 4.2), .36, k.legno_b, .24, seg=10); k.tubo((0, y, Z + 14.5), (*p, Z + 4.2), .09, k.sc, seg=6)
        for q in (-1, 1): k.scatola((q * 2.4, y, Z), (1.8, 1.3, 1.0), k.v2, .2); k.tubo((q * 1.7, y, Z + 1.3), (q * 3.1, y, Z + 1.3), .5, k.sc, seg=12)

    carico(19.8, ((-4.6, 30.5), (3.6, 10.0))); carico(-27.0, ((4.0, -15.0), (-4.0, -36.0)))

    # ponte centrale: plancia, fumaiolo a bande, scialuppe, maniche a vento
    bianco = k.vernice('sovra', '#b5b2a0', usura=.6, sporco=.7, ruggine=.3, strisce=.05)
    k.prisma(specchia([(8.6, 4.2), (10.6, 1.8), (10.6, -14.6), (9.0, -15.8)]), Z, Z + 3.0, bianco, .25); Z2 = Z + 3.0
    k.prisma(specchia([(5.0, 3.6), (8.0, 1.6), (8.0, -2.4)]), Z2, Z2 + 2.8, bianco, .25)
    k.prisma(specchia([(5.04, 3.66), (8.06, 1.62), (8.06, 0)]), Z2 + 1.2, Z2 + 2.1, k.vetro, .02)
    k.prisma(specchia([(5.5, 4.2), (8.8, 2.0), (8.8, -2.8)]), Z2 + 2.8, Z2 + 3.15, k.tetto, .1)
    k.cil((0, -.6, Z2 + 3.1), 1.0, 1.0, k.v2, seg=18); mitra25(k, -5.0, -.6, Z2 + 3.15, -30, .6)
    k.scatola((0, -10.0, Z2), (8.0, 9.0, .9), k.v2, .25)
    fy, fz = -9.6, Z2 + .9
    if relitto:
        k.tubo((1.0, fy - 1, fz + 1), (7.5, fy - 9.5, Z + 3), 2.6, k.v2, 2.5, seg=30, bev=.1); k.tubo((7.3, fy - 9.3, Z + 3.1), (7.8, fy - 9.9, Z + 2.9), 2.3, k.nero, seg=24)
        k.cil((0, fy, fz), 1, 1.4, k.v2, seg=36, sx=3.0, sy=3.4); k.cil((0, fy, fz + 1.4), 1, .1, k.nero, seg=36, bev=0, sx=2.6, sy=3.0)
    else:
        fumaiolo_tondo(k, 0, fy, fz, 3.1, 3.6, 8.0)
        for h0, col in ((2.6, k.vernice('banda_b', '#e8e4d6', usura=0, ruggine=0, sporco=.35)), (4.2, k.vernice('banda_r', '#a8342a', usura=0, ruggine=.1, sporco=.35))):
            k.cil((0, fy, fz + h0), 1, 1.3, col, seg=40, bev=0, sx=3.17, sy=3.67)
    for q in (-1, 1):
        for y in (-5.4, -13.0):
            if not (relitto and q > 0): scialuppa(k, q * 7.4, y, Z2 + .2, 0, 6.6, 2.2, (y < -8) == (q > 0))
        k.cil((q * 4.6, -3.8, Z2), .5, 1.6, k.v2, seg=12); k.palla((q * 4.6, -3.6, Z2 + 1.8), (.85, .85, .6), k.v, 14)

    # stive di poppa: secondo mezzo da sbarco di traverso, autocarri, soldati
    telo(k, 0, -20.4, Z, 9.0, 7.0, tl2); telo(k, 0, -33.0, Z, 8.6, 7.4, tl)
    daihatsu(k, .3, -33.0, Z + 1.3, 184)
    autocarro(k, -1.6, -20.4, Z + 1.3, 93); autocarro(k, 8.4, -22.5, Z, 180); autocarro(k, -8.4, -34.0, Z, 2)
    di = k.vernice('divisa', '#a39a6e', usura=0, ruggine=0, sporco=.4, rough=.9); pe = k.vernice('pelle', '#c89468', usura=0, ruggine=0); el = k.vernice('elmetto', '#5c5c3c', usura=.4, ruggine=0)
    if not relitto:
        for x0, y0, nx, ny in ((-9.4, -21, 2, 4), (6.6, -35, 2, 3), (-8.0, 23, 2, 3)):
            for i in range(nx):
                for j in range(ny): k.uomo(x0 + i * 1.7 + k.r.uniform(-.2, .2), y0 + j * 1.6 + k.r.uniform(-.2, .2), Z, k.r.uniform(-30, 30), di, el, pe, .52, False)

    # poppa: tuga e pezzo di difesa
    k.prisma(specchia([(6.0, -39), (6.6, -41), (5.4, -45), (3.0, -46.4)]), Z, Z + 1.6, k.v, .25)
    k.cil((0, -42.4, Z + 1.6), 2.6, .5, k.v2, seg=28, bev=.1); k.scatola((0, -42.2, Z + 2.1), (2.4, 1.8, 1.4), k.v, .4)
    k.tubo((0, -42.6, Z + 3.0), (0, -47.6, Z + 3.3), .42, k.sc, .3, seg=12)
    for q in (-1, 1): ringhiera(k, [p for p in restringi(S, .4) if p[0] * q > .4 and -46 < p[1] < 34][::3], Z, 1.0)


def trasporto_dead(k):
    """spezzato a meta nave, bruciato e sbandato"""
    trasporto(k, True); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
    schegge(k, 0, 4, 7, 9, 30, car); schegge(k, 0, -24, 6.5, 8, 16, car); schegge(k, -2, 26, 7, 6, 10, car)
    A, B = mossa(-1.2, 2.0, -1.6, 5.5, -6, 9, 26), mossa(.9, -2.0, -1.4, -4, 4.5, -8, -22)
    frastaglia(k, 3.6, 13); spezza(k, 3.6, A, B); labbri(k, 3.6, A, 1, 5.6, 22, car, 9.5); labbri(k, 3.6, B, -1, 5.2, 22, car, 9.5)
    schegge(k, .5, 3.4, 1.8, 8, 16, car)


PEZZI = {
    'transport': (34, 110, trasporto, {}, {'ss': 2}, 'piroscafo da trasporto del convoglio, circa 24x96, prua in su; nave di scorta accanto al boss'),
    'transport_dead': (34, 110, trasporto_dead, dict(bruciato=.66, deforma=.3), {'ss': 2, 'quota': True, 'post': acqua(1.4, 6)}, 'trasporto spezzato e bruciato che affonda', {'fires': [(0, -12), (-1, 16)]}),
}
