"""Navi piccole: cannoniera, motosilurante, cacciatorpediniere Fubuki, sommergibile classe I, torretta binata (e i relitti)."""
import math
import numpy as np
from mezzi_kit import *
from mezzi_boss import base_navale, mitra25, piazzola25, scialuppa, bitte, catena, fumaiolo_tondo, hinomaru, cratere, lofted


def coperta(k, nome, base, seme, assi=None, linoleum=None):
    t = Tela(k.w, k.h, 12, base); t.scala(.88 + .24 * t.n(9, seme)); t.scala(.93 + .14 * t.n(2, seme + 1))
    if assi: t.assi(assi, 9, seme + 2, .13, .38)
    t.scala(1 - .18 * sfuma(.55, .9, t.n((.9, 12), seme + 3))); t.scala(1 - .15 * sfuma(.68, .95, t.n(3, seme + 4)))
    return t


def ringhiera(k, pts, z, h=1.1):
    """candelieri e cavo lungo il bordo"""
    for a, b in zip(pts, pts[1:]):
        k.tubo((*a, z + h), (*b, z + h), .12, k.v, seg=6)
    for x, y in pts[::2]: k.tubo((x, y, z), (x, y, z + h), .13, k.v, seg=6)


def bordo(S, y0, y1, lato, passo=2):
    return [p for p in S if (p[0] > .4 if lato > 0 else p[0] < -.4) and y0 <= p[1] <= y1][::passo]


def torretta(k):
    """torre binata da 127 (tipo 3): corpo circa 8 x 10 unita, perno al centro"""
    v = k.vernice('tor', '#98a4a6', usura=.95, sporco=.55, ruggine=.08); v2 = k.vernice('tor2', '#6d7a7f', usura=.8); sc = k.vernice('canna', '#485154', metal=.55, rough=.35, usura=.9, ruggine=.04); fe = k.vernice('scuro', '#2f3436', usura=.5); te = k.vernice('telo', '#d8d1ba', usura=0, ruggine=0, rough=.95, bump=.2)
    k.cil((0, 0, 0), 4.4, .6, v2, seg=40, bev=.15)
    C = [(-2.9, 4.2), (2.9, 4.2), (4.0, 2.6), (4.2, -1.8), (3.4, -4.3), (-3.4, -4.3), (-4.2, -1.8), (-4.0, 2.6)]
    lofted(k, C, [(x * .84, y * .84) for x, y in C], .6, 3.6, v, .3)
    for q in (-1, 1):
        x = q * 1.55; k.scatola((x, 3.4, 1.1), (1.6, 1.9, 2.0), fe, .2); k.palla((x, 3.9, 2.1), (.95, 1.1, .85), te, 16)
        k.tubo((x, 4.4, 2.1), (x, 6.4, 2.1), .62, sc, .55, seg=16); k.tubo((x, 6.2, 2.1), (x, 10.1, 2.1), .48, sc, .40, seg=16); k.tubo((x, 9.8, 2.1), (x, 10.5, 2.1), .54, sc, seg=16, bev=.06)
        k.scatola((q * 1.7, .3, 3.55), (1.3, 1.7, .3), v2, .1); k.scatola((q * 3.6, -.4, 1.4), (.5, 1.6, 1.0), v2, .1)
    k.cil((0, -1.9, 3.55), 1.1, .7, v2, r2=.95, seg=20, bev=.15); k.scatola((0, -1.1, 3.8), (1.0, .3, .3), fe, .05)
    for q in (-.7, 0, .7): k.scatola((q, -3.3, 3.55), (.35, 1.0, .18), fe, .04)


def base_torretta(k, x, y, z):
    k.cil((x, y, z), 4.7, .55, k.v2, seg=40, bev=.12); k.anello((x, y, z + .5), 4.3, .2, k.sc, 36)


def pannello(k, x, y, z, w, h):
    """telo bianco col disco rosso: segno di riconoscimento dall'alto"""
    k.scatola((x, y, z), (w, h, .14), k.vernice('band_b', '#e6e1d2', usura=0, ruggine=0, sporco=.15), .03)
    k.cil((x, y, z + .14), h * .34, .06, k.vernice('band_r', '#b92f27', usura=0, ruggine=0, sporco=0), seg=28, bev=0)


def cannoniera(k):
    """cannoniera: 14 x 34 unita, due basi per small_turret"""
    base_navale(k, '#8b9798', '#6f7c80')
    S = scafo([(17.2, .2), (14, 3.2), (8, 5.9), (0, 7), (-8, 6.7), (-14, 4.9), (-17, 2.6)])
    k.prisma(S, 0, 3.6, k.v2, .3, .76); k.prisma(restringi(S, .1), 3.5, 4.3, k.v, .2)
    t = coperta(k, 'c', '#b39c78', 5, .85); t.scala(1 - .3 * (1 - t.poli(restringi(S, 1.3)))); m = k.vernice('coperta', '#b39c78', img=t.salva('can'), usura=0, ruggine=0, sporco=.7, rough=.8)
    k.prisma(restringi(S, .75), 4.2, 4.45, m, .05); Z = 4.45
    for q in (-1, 1): catena(k, [(q * .8, 15.6), (q * .9, 13.6)], Z)
    k.cil((0, 13.4, Z), .7, .7, k.v2, seg=16); bitte(k, [(-3.0, 11.6), (3.0, 11.6), (-3.0, -14.2), (3.0, -14.2)], Z)
    base_torretta(k, 0, 8.6, Z); base_torretta(k, 0, -10.6, Z)
    k.prisma([(-4.2, 3.4), (4.2, 3.4), (4.8, 2.2), (4.8, -4.8), (-4.8, -4.8), (-4.8, 2.2)], Z, Z + 2.6, k.v, .35)
    k.prisma([(-3.3, 3.0), (3.3, 3.0), (3.9, 1.6), (3.7, -.6), (-3.7, -.6), (-3.9, 1.6)], Z + 2.6, Z + 4.8, k.v, .3); k.prisma([(-3.36, 3.08), (3.36, 3.08), (3.96, 1.6), (-3.96, 1.6)], Z + 3.4, Z + 4.3, k.vetro, .02)
    k.prisma([(-3.6, 3.4), (3.6, 3.4), (4.2, 1.8), (4.0, -.9), (-4.0, -.9), (-4.2, 1.8)], Z + 4.8, Z + 5.15, k.tetto, .12); k.cil((1.9, .7, Z + 5.1), .75, .9, k.v2, seg=16); k.cil((1.9, .7, Z + 6), .6, .2, k.vetro, seg=16, bev=.05)
    k.tubo((-1.2, -1.0, Z + 5), (-1.2, -1.0, Z + 11), .22, k.sc, .12); k.tubo((-3.2, -1.0, Z + 9), (.8, -1.0, Z + 9), .13, k.sc, seg=6)
    fumaiolo_tondo(k, 0, -3.0, Z + 2.6, 1.7, 1.7, 4.0)
    for q in (-1, 1):
        scialuppa(k, q * 5.5, -2.0, Z + .4, 0, 6.4, 1.9, q > 0); mitra25(k, q * 4.7, 4.9, Z, -q * 40, .62); ringhiera(k, bordo(S, -16, 15, q), Z)
        k.cil((q * 3.6, -5.6, Z), .5, 1.0, k.v2, seg=12); k.palla((q * 3.6, -5.6, Z + 1.1), (.65, .65, .4), k.v2, 12)
    k.scatola((0, -15.4, Z), (3.0, 1.4, .9), k.v2, .15)
    pannello(k, -1.2, 1.5, Z + 5.15, 3.0, 2.3)


def motosilurante(k):
    """motosilurante: 9 x 28 unita, due siluri, mitragliera in caccia"""
    base_navale(k, '#7f8c84', '#5f6c68')
    S = scafo([(14.2, .15), (11.5, 2.0), (6.5, 3.8), (-1, 4.6), (-8, 4.5), (-13.6, 3.9)])
    k.prisma(S, 0, 2.6, k.v2, .25, .74); k.prisma(restringi(S, .08), 2.5, 3.1, k.v, .22)
    t = coperta(k, 'm', '#8c9a88', 8, .8); m = k.vernice('coperta', '#8c9a88', img=t.salva('mot'), usura=0, ruggine=0, sporco=.6); k.prisma(restringi(S, .55), 3.0, 3.25, m, .05); Z = 3.25
    k.scatola((0, 9.6, Z), (1.8, 2.2, .45), k.v2, .15); k.cil((0, 12.0, Z), .35, .6, k.sc, seg=12)
    k.cil((0, 6.2, Z), 1.75, .5, k.v2, seg=26); k.anello((0, 6.2, Z + .4), 1.6, 0, k.v, 26, sq=(.25, .7)); mitra25(k, 0, 6.2, Z + .3, 0, .85)
    k.prisma([(-1.7, 3.8), (1.7, 3.8), (2.4, 2.4), (2.4, -2.6), (-2.4, -2.6), (-2.4, 2.4)], Z, Z + 1.9, k.v, .35); k.scatola((0, 2.5, Z + 1.7), (3.6, .35, 1.0), k.vetro, .05, rx=-24)
    k.scatola((0, .6, Z + 1.75), (3.3, 2.6, .3), k.vernice('pozzo', '#2b2f2d', usura=0), .1); k.scatola((0, 1.5, Z + 1.9), (2.4, .5, .5), k.v2, .08)
    di = k.vernice('divisa', '#a39a78', usura=0, ruggine=0, sporco=.4, rough=.9); pe = k.vernice('pelle', '#c89468', usura=0, ruggine=0)
    be = k.vernice('berretto', '#4f5b58', usura=0, ruggine=0); k.uomo(-.8, .2, Z + 1.4, 0, di, be, pe, .58); k.uomo(.9, -.3, Z + 1.4, 10, di, be, pe, .58)
    k.tubo((0, -1.6, Z + 1.8), (0, -1.6, Z + 6.5), .18, k.sc, .1); k.tubo((-1.5, -1.6, Z + 5), (1.5, -1.6, Z + 5), .1, k.sc, seg=6)
    ott = k.vernice('siluro', '#4c5558', metal=.6, rough=.3, usura=.7, ruggine=.05); te = k.vernice('testa', '#b8863c', metal=.5, rough=.35, usura=.3, ruggine=0)
    for q in (-1, 1):
        x = q * 3.3
        k.tubo((x, -8.8, Z + 1.0), (x, 3.0, Z + 1.0), .68, ott, seg=20); k.tubo((x, 2.9, Z + 1.0), (x, 4.6, Z + 1.0), .68, te, .5, seg=20, bev=.15); k.tubo((x, -10.6, Z + 1.0), (x, -8.7, Z + 1.0), .2, ott, .68, seg=20)
        k.scatola((x, -10.4, Z + .4), (1.7, .25, 1.2), ott, .04)
        for y in (-7, -3, 1): k.scatola((x, y, Z), (1.8, .55, .75), k.v2, .1); k.tubo((x, y - .1, Z + 1.0), (x, y + .15, Z + 1.0), .75, k.v2, seg=20)
    k.scatola((0, -5.6, Z), (2.9, 4.2, .9), k.v, .25)
    for y in (-4.4, -5.6, -6.8): k.scatola((0, y, Z + .9), (2.2, .55, .22), k.sc, .06)
    k.cil((0, -10.2, Z), 1.4, .4, k.v2, seg=24); mitra25(k, 0, -10.2, Z + .3, 180, .75)
    for q in (-1, 1): k.tubo((q * 2.4, -13.6, 2), (q * 2.4, -14.3, 1.9), .5, k.sc, seg=14); k.cil((q * 2.9, -12.4, Z), .55, 1.1, k.v2, seg=14)


def fubuki(k, relitto=False):
    """cacciatorpediniere classe Fubuki: 14 x 86 unita; basi libere per small_turret a prua e a poppa, la terza torre e nel disegno"""
    base_navale(k, '#87949a', '#69767c')
    S = scafo([(43, .15), (39.5, 2.1), (33, 4.2), (24, 5.9), (10, 7), (-14, 7), (-28, 6.2), (-38, 4.4), (-42.6, 2.4)])
    k.prisma(S, 0, 3.8, k.v2, .3, .78); k.prisma(restringi(S, .08), 3.7, 4.5, k.v, .2)
    t = coperta(k, 'f', '#8d7a66', 11)                                                    # linoleum bruno smorto coi listelli d'ottone
    for y in np.arange(-40, 14, 2.4): t.mesci('#5a4d40', .5 * t.rett(-8, y - .1, 8, y + .1)); t.mesci('#c9ab6e', .28 * t.rett(-8, y + .1, 8, y + .24))
    for x in (-2.4, 2.4): t.mesci('#5a4d40', .35 * t.rett(x - .08, -40, x + .08, 13))
    t.mesci('#7f8b8d', t.poli(S + []) * 0 + t.rett(-9, 13.4, 9, 44) * (.92 + .08 * t.n(2, 3))); t.scala(.93 + .14 * t.n(3, 41))
    m = k.vernice('coperta', '#8d7a66', img=t.salva('fub'), usura=0, ruggine=0, sporco=.7, rough=.7)
    k.prisma(restringi(S, .6), 4.4, 4.7, m, .05); Z = 4.7
    C = [p for p in S if p[1] > 13.2]; C = [p for p in C if p[0] >= 0] + [(6.9, 13.2), (-6.9, 13.2)] + [p for p in C if p[0] < 0]
    k.prisma(C, 4.4, 6.6, k.v2, .15); k.prisma(restringi(C, .15), 6.5, 7.0, k.v, .15); k.prisma(restringi(C, .7), 6.9, 7.15, m, .04); ZC = 7.15          # castello rialzato
    for q in (-1, 1): catena(k, [(q * .7, 40.2), (q * 1.0, 37.2), (q * .6, 34.0)], ZC)
    k.cil((0, 33.4, ZC), .85, .7, k.v2, seg=18); bitte(k, [(-2.6, 34.8), (2.6, 34.8), (-4.2, 27.6 + 3), (4.2, 30.6)], ZC)
    k.prisma([(0, 32.2), (5.0, 29.6), (5.0, 29.2), (0, 31.6), (-5.0, 29.2), (-5.0, 29.6)], ZC, ZC + 1.1, k.v, .08)
    base_torretta(k, 0, 25, ZC)
    # plancia
    k.prisma([(-3.6, 19.4), (3.6, 19.4), (5.0, 17.4), (5.0, 9.6), (-5.0, 9.6), (-5.0, 17.4)], ZC, ZC + 2.4, k.v, .3)
    p = [(-2.8, 19.2), (2.8, 19.2), (4.2, 17.2), (4.0, 12.6), (-4.0, 12.6), (-4.2, 17.2)]; k.prisma(p, ZC + 2.4, ZC + 4.9, k.v, .25); k.prisma([(x * 1.015, y * 1.003) for x, y in p if y > 13], ZC + 3.4, ZC + 4.4, k.vetro, .02)
    k.prisma([(x * 1.06, (y - 16) * 1.06 + 16) for x, y in p], ZC + 4.9, ZC + 5.2, k.tela, .1)
    k.cil((0, 13.7, ZC + 5.2), 1.55, 1.5, k.v2, seg=24, bev=.2); pannello(k, 0, 17.0, ZC + 5.15, 3.9, 2.7); k.tubo((-2.4, 13.7, ZC + 6.2), (2.4, 13.7, ZC + 6.2), .42, k.sc, seg=14); [k.cil((q * 3.1, 15.6, ZC + 5.2), .55, .8, k.v2, seg=14) for q in (-1, 1)]
    for a, b in (((0, 9.4), (0, 11.2)), ((-3, 11.6), (0, 11.2)), ((3, 11.6), (0, 11.2))): k.tubo((*a, ZC + 1), (*b, ZC + 10), .3, k.v2, .2)
    k.tubo((0, 11.2, ZC + 9), (0, 11.2, ZC + 14), .2, k.sc, .12); k.tubo((-3.4, 11.2, ZC + 10.5), (3.4, 11.2, ZC + 10.5), .13, k.sc, seg=6)
    # tuga centrale, fumaioli con la fascia bianca, tubi lanciasiluri tripli
    k.prisma([(-3.4, 13), (3.4, 13), (3.4, -20.6), (-3.4, -20.6)], Z, Z + 1.7, k.v, .3); Z2 = Z + 1.7
    fb = k.vernice('fascia', '#e9e6da', usura=0, ruggine=0, sporco=.4)
    for y, rx, ry in ((6.2, 2.5, 3.2), (-6.4, 2.2, 2.7)):
        if relitto and y < 0: k.tubo((1.5, y, Z2 + 1.5), (9.0, y - 4, Z + .5), 2.2, k.v, 2.1, seg=30); k.tubo((8.7, y - 3.85, Z + .55), (9.3, y - 4.15, Z + .45), 1.9, k.nero, seg=24); continue
        fumaiolo_tondo(k, 0, y, Z2, rx, ry, 6.0); k.cil((0, y, Z2 + 3.0), 1, .8, fb, seg=40, bev=0, sx=rx * 1.02, sy=ry * 1.02)
        for q in (-1, 1): k.cil((q * 2.6, y - ry - .2, Z2), .7, 1.4, k.v2, seg=14); k.palla((q * 2.6, y - ry - .2, Z2 + 1.5), (.95, .95, .6), k.v2, 14)
    for y, r in ((-.2, 4), (-11.6, 176), (-17.0, -5)):
        k.spingi(0, y, Z2, r); k.cil((0, 0, 0), 2.0, .6, k.v2, seg=26, bev=.1)
        for x in (-1.45, 0, 1.45): k.tubo((x, -3.2, 1.3), (x, 3.0, 1.3), .66, k.v, seg=16, bev=.08); k.tubo((x, 2.9, 1.3), (x, 3.15, 1.3), .5, k.nero, seg=14); [k.tubo((x, v, 1.3), (x, v + .3, 1.3), .74, k.v2, seg=16) for v in (-2.2, 1.6)]
        k.prisma([(-2.2, .9), (2.2, .9), (2.2, -1.5), (-2.2, -1.5)], .6, 2.35, k.v, .3); k.cil((.9, -.4, 2.35), .55, .4, k.v2, seg=14); k.togli()
    for q in (-1, 1):
        scialuppa(k, q * 5.3, 7.2, Z + 1.0, 0, 6.6, 1.8, q > 0); scialuppa(k, q * 5.3, -3.2, Z + .8, 0, 5.8, 1.6, q < 0)
        ringhiera(k, bordo(S, -41, 12.5, q, 3), Z); ringhiera(k, bordo(S, 14, 41, q, 2), ZC)
        piazzola25(k, q * 4.9, 1.8, Z + 2.2, -q * 70, 1.6, 2, .6); piazzola25(k, q * 4.7, -21.4, Z + 1.6, -q * 110, 1.6, 2, .6)
        k.scatola((q * 5.2, -12.6, Z), (1.1, 5.4, 1.0), k.v2, .2)
    k.cil((0, -9.2 + .2, Z2), 1.0, 2.2, k.v2, seg=18) if False else None
    # tuga di poppa, proiettore, terza torre, bombe di profondita
    base_torretta(k, 0, -26, Z)
    if not relitto: k.spingi(0, -34.4, Z, 180); torretta(k); k.togli()
    else: k.spingi(.6, -34.2, Z, 150, 1, 6, 10); torretta(k); k.togli()
    for q in (-1, 1):
        k.scatola((q * 1.9, -40.8, Z), (.9, 3.2, .7), k.v2, .1)
        for i in range(3): k.tubo((q * 1.9 - .5, -39.8 - i * .95, Z + 1.0), (q * 1.9 + .5, -39.8 - i * .95, Z + 1.0), .42, k.sc, seg=14)


def sommergibile(k, sotto=False):
    """sommergibile giapponese classe I (B1): hangar e catapulta a prua, falsatorre, cannone a poppa"""
    base_navale(k, '#7f8b8b', '#5b6768'); n = k.vernice('scafo_s', '#5a6866', usura=.75, sporco=.5, ruggine=.22, strisce=.06, rough=.5)
    S = scafo([(27, .15), (24.5, 1.7), (18, 3.1), (6, 4.0), (-8, 4.0), (-18, 2.9), (-24, 1.5), (-27, .3)])
    lofted(k, [(x * .5, y * .97) for x, y in S], S, -3.4, -.4, n, .3); lofted(k, S, [(x * .62, y * .985) for x, y in S], -.4, 1.5, n, .35)
    D = scafo([(26.4, .3), (23, 1.35), (14, 2.0), (0, 2.15), (-14, 1.8), (-23, .9), (-26, .3)])
    t = Tela(k.w, k.h, 12, '#939d97'); t.scala(.86 + .28 * t.n(5, 2)); [t.mesci('#262c2d', .75 * t.rett(-1.7, y - .13, 1.7, y + .13)) for y in np.arange(-24, 25, .82)]; t.mesci('#939d97', .9 * t.rett(-.28, -26, .28, 26)); t.scala(1 - .25 * sfuma(.6, .9, t.n((.8, 8), 7)))
    m = k.vernice('coperta', '#6f7a78', img=t.salva('som'), usura=0, ruggine=0, sporco=.6); k.prisma(D, 1.3, 2.6, n, .2); k.prisma(restringi(D, .22), 2.55, 2.75, m, .04); Z = 2.75
    for q in (-1, 1):
        k.prisma([(q * .6, 23.6), (q * 3.0, 21.6), (q * 3.0, 20.8), (q * .8, 21.2)], .6, .95, n, .08); k.prisma([(q * .6, -20.5), (q * 3.6, -22.4), (q * 3.6, -23.4), (q * .6, -23.0)], .2, .5, n, .08)
        for y in np.arange(-15, 15, 2.2): k.scatola((q * 3.0, y, .65), (.7, 1.0, .25), k.nero, .05, ry=q * 38)
    # catapulta, hangar cilindrico, falsatorre
    for x in (-.55, .55): k.scatola((x, 15.6, Z), (.22, 13.4, .3), k.sc, .04)
    k.tubo((0, 4.6, Z + .9), (0, 9.4, Z + .9), 1.45, k.v, seg=28, bev=.2); k.palla((0, 9.3, Z + .9), (1.42, .9, 1.42), k.v2, 22); [k.tubo((0, y, Z + .9), (0, y + .25, Z + .9), 1.52, k.v2, seg=28) for y in (5.6, 7.2, 8.8)]
    p = liscia([(0, 5.4), (1.7, 3.6), (2.2, .4), (1.8, -3.0), (.7, -5.4), (-.7, -5.4), (-1.8, -3.0), (-2.2, .4), (-1.7, 3.6)], 5); k.prisma(p, Z - .4, Z + 3.6, k.v, .3); k.prisma(restringi(p, .42), Z + 3.5, Z + 3.7, k.vernice('pozzo', '#2b3233', usura=0), .02)
    k.anello((0, 2.9, Z + 3.6), 1.5, 0, k.v, 26, sq=(.22, .8), a0=10, a1=170); k.cil((0, .8, Z + 3.6), .5, 2.2, k.v2, seg=16); k.cil((0, -.6, Z + 3.6), .34, 3.4, k.sc, seg=12); k.cil((.7, 2.2, Z + 3.6), .42, .8, k.v2, seg=12)
    tl = k.vernice('band_b', '#e6e1d2', usura=0, ruggine=0, sporco=.15); k.scatola((0, -2.7, Z + 3.7), (2.5, 1.9, .16), tl, .03); k.cil((0, -2.7, Z + 3.85), .66, .06, k.vernice('band_r', '#b92f27', usura=0, ruggine=0, sporco=0), seg=24, bev=0)
    mitra25(k, 0, -4.6, Z + 3.2, 180, .55)
    k.cil((0, -9.6, Z), 1.35, .4, k.v2, seg=24); k.scatola((0, -9.4, Z + .4), (1.5, 1.7, .9), k.v, .2); k.tubo((0, -10.2, Z + 1.0), (0, -15.6, Z + 1.2), .38, k.sc, .28, seg=14)
    for y in (12.0, -18.5, 21.8): k.cil((0, y, Z), .55, .22, k.v2, seg=16)
    k.tubo((0, 25.8, Z), (0, 23, Z + 1.6), .1, k.sc, seg=6); k.tubo((0, 23, Z + 1.6), (0, 5.4, Z + 4.2), .07, k.sc, seg=6)


def immerso(a, z):
    """sagoma scura e sfocata vista attraverso l'acqua"""
    al = a[..., 3]; L = a[..., :3] @ np.array([.3, .59, .11]); f = a.shape[1] / 60
    A = gaussian_filter(al, .55 * f); Lp = gaussian_filter(L * al, .5 * f) / np.maximum(gaussian_filter(al, .5 * f), 1e-3)
    c = rgb('#0b2b3d') + (rgb('#2b6276') - rgb('#0b2b3d')) * np.clip((Lp - .15) * 1.5, 0, 1)[..., None]
    h = a.shape[0]; onda = rumore(a.shape[0], a.shape[1], (3 * f, 6 * f), 5, 3)
    return np.dstack([c, np.clip(A * (.62 + .16 * onda), 0, 1)])


def acqua(livello, fondo=7.):
    """la parte sotto il pelo dell'acqua sfuma nel mare; sul bagnasciuga un filo chiaro"""
    def f(a, z):
        d = np.where(a[..., 3] > .02, livello - z, 0); s = np.clip(d / fondo, 0, 1); c = a[..., :3]; mare = rgb('#1f5d78')
        m = np.where(d > 0, .45 + .5 * s, 0)[..., None]; c = c * (1 - m) + mare * m
        r = np.exp(-(np.where(a[..., 3] > .5, d, 9) / .35) ** 2)[..., None]; r = gaussian_filter(r, (1.2, 1.2, 0)); c = c * (1 - .55 * r) + np.array([.80, .90, .93]) * .55 * r
        return np.dstack([c, a[..., 3] * np.where(d > 0, 1 - .15 - .85 * s, 1)])
    return f


def frastaglia(k, y0, larg=9, amp=1.6):
    """morde a denti irregolari i pezzi lunghi attorno al punto di rottura"""
    x = np.linspace(-larg, larg, 17); r = k.r
    su = [(v, y0 + r.uniform(.3, amp) * (1.7 if i % 2 else .7)) for i, v in enumerate(x)]; giu = [(v, y0 - r.uniform(.3, amp) * (1.7 if i % 2 else .7)) for i, v in enumerate(x)]
    for o in list(k.ogg):
        ys = [v.co.y for v in o.data.vertices]
        if ys and min(ys) < y0 - 2.5 and max(ys) > y0 + 2.5 and max(ys) - min(ys) > 6:
            k.spingi(r.uniform(-.8, .8), r.uniform(-.6, .6)); u = k.prisma(giu + su[::-1], -8, 40, k.nero, 0); k.togli(); d = o.data; k.buca(o, [u])
            if len(o.data.polygons) < 4: o.data = d


def labbri(k, y0, M, lato, z, n, mat, larg=6.5):
    """lamiere strappate e piegate lungo lo squarcio"""
    k.T.append(M)
    for i in range(n):
        x = k.r.uniform(-larg, larg); k.scatola((x, y0 + lato * k.r.uniform(.4, 2.6), z + k.r.uniform(-1.6, .6)), (k.r.uniform(.6, 2.4), k.r.uniform(1.2, 3.6), .28), mat, .08, rot=k.r.uniform(-35, 35), rx=k.r.uniform(-50, 50), ry=k.r.uniform(-35, 35))
    for i in range(n // 2): k.tubo((k.r.uniform(-larg, larg), y0 + lato * 1.5, z - 1), (k.r.uniform(-larg, larg), y0 - lato * k.r.uniform(.4, 2.0), z - k.r.uniform(.4, 2.4)), .22, mat, seg=7)
    k.togli()


def spezza(k, y0, A, B, incl=.25):
    """taglia la nave in due a y0 e muove i due pezzi con le matrici A (prua) e B (poppa)"""
    cut = k.vernice('squarcio', '#1c1917', usura=.5, ruggine=.8)
    for o in list(k.ogg):
        me = o.data; ys = [v.co.y for v in me.vertices]; 
        if not ys: continue
        if min(ys) < y0 - .4 and max(ys) > y0 + .4 and max(ys) - min(ys) > 4:
            for lato, M in ((1, A), (-1, B)):
                bm = bmesh.new(); bm.from_mesh(me); g = bm.verts[:] + bm.edges[:] + bm.faces[:]
                r = bmesh.ops.bisect_plane(bm, geom=g, plane_co=(0, y0, 0), plane_no=(incl, lato, .15), clear_inner=True)
                ed = [e for e in r['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
                try: bmesh.ops.holes_fill(bm, edges=ed)
                except Exception: pass
                bm.transform(M); n = bpy.data.meshes.new('t'); bm.to_mesh(n); bm.free(); n.materials.append(me.materials[0]); n.set_sharp_from_angle(angle=math.radians(30))
                q = bpy.data.objects.new('t', n); k.scena.collection.objects.link(q); k.ogg.append(q)
            k.ogg.remove(o); bpy.data.objects.remove(o)
        else: me.transform(A if sum(ys) / len(ys) > y0 else B)


def schegge(k, x, y, z, r, n, mat):
    for _ in range(n):
        a = k.r.uniform(0, math.tau); d = r * k.r.random() ** .6
        k.scatola((x + math.cos(a) * d, y + math.sin(a) * d, z + k.r.uniform(-.6, .8)), (k.r.uniform(.4, 2.2), k.r.uniform(.4, 1.6), .3), mat, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-50, 50), ry=k.r.uniform(-40, 40))


def mossa(x, y, z, rot, rx, ry, cy=0):
    return Matrix.Translation((x, y + cy, z)) @ Matrix.Rotation(math.radians(rot), 4, 'Z') @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Translation((0, -cy, 0))


def fubuki_dead(k):
    fubuki(k, True); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
    schegge(k, 0, 9.4, 4, 5.5, 26, car); schegge(k, 0, -14, 5, 6, 14, car)
    A, B = mossa(-1.6, .4, -1.6, 9, -7, 13, 22), mossa(.9, -.6, -1.2, -4, 4.5, -10, -16)
    frastaglia(k, 9.2); spezza(k, 9.2, A, B); labbri(k, 9.2, A, 1, 5.4, 16, car); labbri(k, 9.2, B, -1, 5.0, 16, car)
    schegge(k, .5, 9, 1.4, 5, 10, car)


def cannoniera_dead(k):
    cannoniera(k); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6); schegge(k, 0, -1, 7, 5.5, 22, car); [k.spingi(.4, y, 4.8, r, .96, 8, 6) or torretta(k) or k.togli() for y, r in ((8.6, 32), (-10.6, 248))]
    M = mossa(0, 0, -2.4, 0, 7, 17)
    for o in k.ogg: o.data.transform(M)


def motosilurante_dead(k):
    motosilurante(k); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6); schegge(k, 0, -4, 4, 4, 18, car)
    A, B = mossa(-.6, .8, -1.2, 10, 8, -14, 5), mossa(.8, -.6, -1.8, -12, -9, 16, -9)
    frastaglia(k, -3.0, 6, 1.0); spezza(k, -3.0, A, B); labbri(k, -3.0, A, 1, 3, 8, car, 3.6); labbri(k, -3.0, B, -1, 3, 8, car, 3.6)


D = dict(bruciato=.72)
PEZZI = {
    'gunboat': (38, 38, cannoniera, {}, {}, 'cannoniera circa 14x34, prua in su; small_turret nei punti turrets', {'turrets': [(0, -8.6), (0, 10.6)]}),
    'torpedo_boat': (34, 34, motosilurante, {}, {}, 'motosilurante circa 9x28; siluri a (-3.3,-4) e (3.3,-4)', {'tubes': [(-3.3, -4), (3.3, -4)]}),
    'destroyer': (92, 92, fubuki, {}, {'ss': 2}, 'classe Fubuki circa 14x86; small_turret nei punti turrets (quella dietro guarda verso poppa), la terza torre e gia nel disegno', {'turrets': [(0, -25), (0, 26)]}),
    'small_turret': (22, 22, torretta, {}, {}, 'torre binata da 127: perno al centro, bocche a (-1.55,-10.5) e (1.55,-10.5)', {'muzzles': [(-1.55, -10.5), (1.55, -10.5)]}),
    'submarine': (60, 60, sommergibile, {}, {}, 'classe I in superficie, circa 8x54'),
    'submarine_under': (60, 60, sommergibile, {}, {'post': immerso, 'bordo': 0, 'nitido': 0, 'contrasto': 1, 'satura': 1}, 'lo stesso immerso: sagoma scura semitrasparente, da sfumare con submarine'),
    'gunboat_dead': (38, 38, cannoniera_dead, dict(bruciato=.72, deforma=.3), {'quota': True, 'post': acqua(1.2, 6)}, 'cannoniera bruciata e sbandata: la parte sotto acqua sfuma nel mare'),
    'torpedo_boat_dead': (34, 34, motosilurante_dead, dict(bruciato=.72, deforma=.25), {'quota': True, 'post': acqua(.6, 5)}, 'motosilurante spezzata'),
    'destroyer_dead': (92, 92, fubuki_dead, dict(bruciato=.66, deforma=.3), {'ss': 2, 'quota': True, 'post': acqua(1.0, 6)}, 'cacciatorpediniere spezzato in due che affonda', {'fires': [(0, -9), (1, 14)]}),
}
