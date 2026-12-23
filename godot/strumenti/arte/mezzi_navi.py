"""Navi minori, secondo giro: cacciasommergibili, peschereccio armato, cacciatorpediniere mimetico, motosilurante verde.

Forme e vernici nostre, della Marea Nera: nessuna nave vera.
I relitti nascono dallo stesso modello, bruciato e spezzato.
"""
import math
import numpy as np
from mezzi_kit import *
from mezzi_coperta import base_navale, mitra25, piazzola25, scialuppa, bitte, catena, fumaiolo_tondo
from mezzi_mare import (coperta, ringhiera, bordo, torretta, base_torretta, pannello, motosilurante, acqua, schegge, spezza, labbri,
                        frastaglia, mossa)


def marinaio(k, x, y, z, rot=0, elmetto=False):
    di = k.vernice('divisa', '#c9c3ad', usura=0, ruggine=0, sporco=.35, rough=.9)
    pe = k.vernice('pelle', '#c89468', usura=0, ruggine=0)
    be = k.vernice('elmetto', '#5b6246', usura=.3, ruggine=0) if elmetto else k.vernice('berretto', '#e8e4d6', usura=0, ruggine=0)
    k.uomo(x, y, z, rot, di, be, pe, .58)


def cannone(k, morto=False):
    """pezzo singolo da 80 con scudo aperto dietro: si vedono culatta e serventi; perno al centro"""
    v = k.vernice('tor', '#98a4a6', usura=.95, sporco=.55, ruggine=.08); v2 = k.vernice('tor2', '#6d7a7f', usura=.8)
    sc = k.vernice('canna', '#485154', metal=.55, rough=.35, usura=.9, ruggine=.04); ot = k.vernice('ottone', '#b08a45', metal=.6, rough=.35, usura=.3, ruggine=0)
    k.cil((0, 0, 0), 2.7, .4, v2, seg=36, bev=.12); k.anello((0, 0, .2), 2.6, .5, v, 40); k.cil((0, 0, .4), 1.5, .9, v2, seg=28, bev=.15)
    for q in (-1, 1): k.scatola((q * .95, .1, 1.0), (.4, 2.4, 1.6), v, .12)                         # orecchioniere
    k.tubo((0, -2.4, 2.1), (0, 1.6, 2.1), .62, sc, .55, seg=18, bev=.08); k.scatola((0, -2.3, 1.6), (1.1, 1.0, 1.1), sc, .15)
    if morto: k.tubo((0, 1.5, 2.1), (.6, 4.0, 1.7), .42, sc, .34, seg=14)
    else: k.tubo((0, 1.5, 2.1), (0, 7.4, 2.1), .42, sc, .30, seg=16); k.tubo((0, 7.1, 2.1), (0, 7.7, 2.1), .40, sc, seg=16, bev=.06)
    # scudo: piastra inclinata davanti e due fianchi piegati, con la feritoia al centro
    for q in (-1, 1):
        k.scatola((q * 1.45, 1.75, .8), (1.75, .3, 2.6), v, .08, rx=16)
        k.scatola((q * 2.5, .65, .8), (.3, 2.3, 2.4), v, .08, rot=q * 14, ry=q * -8)
    k.scatola((0, 1.35, 3.1), (4.9, 1.5, .25), v, .08, rx=5)                                           # tettuccio corto
    if not morto:
        marinaio(k, -1.35, -1.2, .4, -8, True); marinaio(k, 1.4, -1.7, .4, 12, True)
        for i in range(3): k.tubo((-2.0 + i * .42, -2.5, .55), (-2.0 + i * .42, -1.9, .55), .17, ot, seg=8)


def zattera(k, x, y, z, rot, l=3.6, w=2.0):
    """zattera di salvataggio ovale di sughero e tela"""
    k.spingi(x, y, z, rot); te = k.vernice('zattera', '#b9ad8a', usura=.2, ruggine=0, rough=.95)
    p = liscia([(0, l / 2), (w / 2, l * .28), (w / 2, -l * .28), (0, -l / 2), (-w / 2, -l * .28), (-w / 2, l * .28)], 5)
    k.prisma(p, 0, .7, te, .28); k.prisma(restringi(p, .5), .55, .74, k.vernice('fondo_z', '#4d4a3f', usura=0), .02)
    k.togli()


def tromba(k, x, y, z, s=1.):
    """manica a vento"""
    k.cil((x, y, z), .5 * s, 1.2 * s, k.v2, seg=14); k.palla((x, y + .1 * s, z + 1.4 * s), (.78 * s, .78 * s, .6 * s), k.v, 14)
    k.cil((x, y + .45 * s, z + 1.35 * s), .42 * s, .5 * s, k.nero, seg=12, bev=0)


def bombe(k, x, y, z, n, passo=.95):
    """rotaia con le bombe di profondita"""
    k.scatola((x, y - (n - 1) * passo / 2, z), (1.3, n * passo + .6, .35), k.v2, .08)
    for i in range(n): k.tubo((x - .55, y - i * passo, z + .72), (x + .55, y - i * passo, z + .72), .42, k.sc, seg=14, bev=.06)


def caccia_som(k):
    """cacciasommergibili: 11 x 35 unita, un pezzo a prua e uno a poppa (small_gun), plancia scoperta"""
    base_navale(k, '#8f9b9c', '#6a777c')
    S = scafo([(18.0, .12), (15.6, 1.75), (11.5, 3.6), (5.5, 5.0), (-1, 5.5), (-8, 5.25), (-13.5, 4.2), (-17.0, 2.7)])
    k.prisma(S, 0, 3.4, k.v2, .3, .74); k.prisma(restringi(S, .08), 3.3, 4.0, k.v, .18); k.cordone(restringi(S, .65), 3.6, .72, k.v)
    t = coperta(k, 'cs', '#8a6f58', 21); [t.mesci('#cbb07a', .30 * t.rett(-7, y, 7, y + .13)) for y in np.arange(-17, 6, 1.7)]
    t.mesci('#7d898b', t.rett(-7, 5.2, 7, 19) * (.9 + .1 * t.n(2, 4))); t.scala(.92 + .16 * t.n(2.2, 25))
    m = k.vernice('coperta', '#8a6f58', img=t.salva('csom'), usura=0, ruggine=0, sporco=.75, rough=.75); k.prisma(restringi(S, .6), 3.95, 4.15, m, .05); Z = 4.15
    # castello di prua rialzato
    C = [p for p in S if p[1] > 5.2]; C = [p for p in C if p[0] >= 0] + [(5.02, 5.2), (-5.02, 5.2)] + [p for p in C if p[0] < 0]
    k.prisma(C, 3.9, 5.6, k.v2, .12); k.prisma(restringi(C, .1), 5.5, 5.95, k.v, .12); k.prisma(restringi(C, .6), 5.9, 6.1, m, .03); ZC = 6.1
    for q in (-1, 1): catena(k, [(q * .55, 16.4), (q * .75, 14.4)], ZC)
    k.cil((0, 14.1, ZC), .6, .6, k.v2, seg=16); bitte(k, [(-1.9, 13.4), (1.9, 13.4)], ZC); bitte(k, [(-3.1, -14.0), (3.1, -14.0)], Z)
    k.cil((0, 9.4, ZC), 3.1, .35, k.v2, seg=36, bev=.1)
    # plancia scoperta con parabrezza, bussola, vedette
    p = [(-2.6, 5.0), (2.6, 5.0), (3.5, 3.8), (3.5, -.4), (-3.5, -.4), (-3.5, 3.8)]
    k.prisma(p, Z, Z + 4.0, k.v, .28); k.prisma([(x * 1.02, y * 1.004) for x, y in p if y > 3] + [(3.56, 1.6), (-3.56, 1.6)], Z + 2.5, Z + 3.4, k.vetro, .02)
    k.prisma(restringi(p, .35), Z + 3.95, Z + 4.12, k.vernice('pozzo', '#54483a', usura=0, ruggine=0), .02)
    for a, b in zip(p, p[1:] + p[:1]):
        c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); k.scatola((*c, Z + 4.0), (math.dist(a, b), .28, 1.0), k.v, .06, rot=math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])))
    marinaio(k, -1.6, 2.6, Z + 4.1, 20); marinaio(k, 1.3, 3.0, Z + 4.1, -12); marinaio(k, .2, .9, Z + 4.1, 0)
    k.cil((0, 3.5, Z + 4.1), .45, 1.1, k.sc, seg=14); k.tubo((-2.7, 1.2, Z + 5), (-2.7, 2.6, Z + 5.3), .28, k.sc, seg=10)
    for a in ((-1.6, -1.1), (1.6, -1.1), (0, .1)): k.tubo((*a, Z + 1), (0, -.7, Z + 11), .22, k.v2, .14)
    k.tubo((0, -.7, Z + 10), (0, -.7, Z + 14), .14, k.sc, .08); k.tubo((-2.6, -.7, Z + 11), (2.6, -.7, Z + 11), .12, k.sc, seg=6)
    # tuga, fumaiolo, osteriggio, telo col disco
    k.prisma([(-2.5, -.6), (2.5, -.6), (2.5, -8.0), (-2.5, -8.0)], Z, Z + 1.5, k.v, .25); fumaiolo_tondo(k, 0, -3.0, Z + 1.5, 1.35, 1.75, 4.2)
    pannello(k, 0, -6.6, Z + 1.5, 3.2, 2.2)
    for q in (-1, 1): tromba(k, q * 1.9, -1.3, Z + 1.5, .8); ringhiera(k, bordo(S, -16.5, 4.6, q), Z); ringhiera(k, bordo(S, 6, 17, q), ZC, .9)
    scialuppa(k, -3.95, -4.0, Z + .5, 0, 5.4, 1.6, True); zattera(k, 3.9, -2.6, Z + .3, 0); zattera(k, 3.9, -6.4, Z + .3, 2)
    k.cil((0, -10.6, Z), 3.05, .9, k.v2, seg=36, bev=.12)
    for q in (-1, 1): bombe(k, q * 1.35, -14.3, Z, 3, .85)
    marinaio(k, 3.0, 1.6, Z, 160); marinaio(k, -3.6, -9.6, Z, 200)


def peschereccio(k):
    """peschereccio requisito e armato: 12 x 34 unita, un pezzo sul castello, reti e fusti in coperta"""
    base_navale(k, '#7b7f78', '#3f4644'); sca = k.vernice('scafo_p', '#39423f', usura=.7, ruggine=.5, sporco=.6)
    S = scafo([(17.4, .2), (15.2, 2.5), (11, 4.7), (4.5, 5.9), (-4, 6.1), (-11, 5.4), (-15.4, 3.6), (-16.8, 1.9)])
    k.prisma(S, 0, 4.4, sca, .35, .74); k.prisma(restringi(S, .05), 4.3, 5.0, k.vernice('falchetta', '#8a7350', usura=.6, ruggine=.05), .15); k.cordone(restringi(S, .75), 4.6, .85, k.vernice('capodibanda', '#8a7350', usura=.6, ruggine=.05))
    t = coperta(k, 'pp', '#a98a60', 31, .8); t.scala(1 - .28 * sfuma(.5, .85, t.n((1.4, 5), 9))); t.mesci('#6a5238', .30 * sfuma(.55, .8, t.n(4, 12)))
    m = k.vernice('coperta', '#a98a60', img=t.salva('pes'), usura=0, ruggine=0, sporco=.8, rough=.85); k.prisma(restringi(S, .7), 4.2, 4.5, m, .04); Z = 4.5
    C = [p for p in S if p[1] > 7.6]; C = [p for p in C if p[0] >= 0] + [(5.4, 7.6), (-5.4, 7.6)] + [p for p in C if p[0] < 0]
    k.prisma(C, 4.4, 6.3, sca, .15); k.prisma(restringi(C, .3), 6.2, 6.5, m, .05); ZC = 6.5
    k.cil((0, 10.4, ZC), 3.0, .5, k.v2, seg=36, bev=.12); bitte(k, [(-1.6, 14.4), (1.6, 14.4)], ZC); k.anello((0, 16.0, ZC), .5, .16, k.sc, 14)
    # stiva: boccaporto coperto da un telo legato, reti, fusti, casse
    k.scatola((0, 3.6, Z), (5.2, 4.6, 1.0), k.v2, .15); k.scatola((0, 3.6, Z + .9), (5.4, 4.8, .4), k.vernice('telo_v', '#6f7350', usura=0, ruggine=0, rough=.95, bump=.5), .2)
    for y in (2.2, 3.6, 5.0): k.tubo((-2.8, y, Z + 1.32), (2.8, y, Z + 1.32), .10, k.tela, seg=6)
    ret = k.vernice('rete', '#4c6a5c', usura=0, ruggine=0, rough=1, bump=.9)
    for i in range(16): k.palla((-4.1 + k.r.uniform(-.8, .7), 1.6 + k.r.uniform(-2.4, 2.2), Z + .3), (k.r.uniform(.6, 1.0), k.r.uniform(.6, 1.2), .6), ret, 10, rot=k.r.uniform(0, 180))
    gal = k.vernice('sughero', '#c98a3d', usura=0, ruggine=0)
    for i in range(9): k.palla((-4.0 + k.r.uniform(-.8, .8), 1.6 + k.r.uniform(-2.3, 2.2), Z + .95), .26, gal, 8)
    fu = k.vernice('fusto', '#5f6a48', usura=.7, ruggine=.4)
    for x, y in ((4.2, 5.2), (4.4, 4.0), (4.4, 2.8), (3.5, 4.6)): k.cil((x, y, Z), .56, 1.5, fu, seg=16, bev=.08)
    k.scatola((4.1, .9, Z), (1.5, 1.8, 1.1), k.legno_b, .06, rot=8)
    # albero di carico coi bighi
    k.tubo((0, .3, Z), (0, .3, Z + 13), .36, k.legno_b, .22)
    for q in (-1, 1): k.tubo((q * .3, .5, Z + 2.4), (q * 2.2, 6.6, Z + 4.4), .2, k.legno_b, .13); k.tubo((q * 2.2, 6.6, Z + 4.4), (0, .3, Z + 11), .06, k.sc, seg=6)
    # timoneria, tuga e fumaiolo a poppa del centro
    bi = k.vernice('bianco_s', '#c4bda6', usura=.7, ruggine=.3, sporco=.7); k.prisma([(-3.3, -1.6), (3.3, -1.6), (3.7, -2.6), (3.7, -11.2), (-3.7, -11.2), (-3.7, -2.6)], Z, Z + 2.4, bi, .25)
    p = [(-2.4, -1.4), (2.4, -1.4), (2.9, -2.3), (2.9, -5.6), (-2.9, -5.6), (-2.9, -2.3)]; k.prisma(p, Z + 2.4, Z + 4.7, bi, .22); k.prisma([(x * 1.02, y + .04) for x, y in p[:2]] + [(2.96, -3.8), (-2.96, -3.8)], Z + 3.2, Z + 4.2, k.vetro, .02)
    k.prisma([(x * 1.1, (y + 3.5) * 1.1 - 3.5) for x, y in p], Z + 4.7, Z + 5.0, k.vernice('tetto_p', '#6f7a72', usura=.8, ruggine=.25), .1); pannello(k, 0, -3.5, Z + 5.0, 3.6, 2.6)
    fumaiolo_tondo(k, 0, -8.0, Z + 2.4, 1.25, 1.45, 3.8)
    for q in (-1, 1): tromba(k, q * 2.4, -6.7, Z + 2.4, .85)
    scialuppa(k, 4.75, -6.6, Z + .8, 0, 5.8, 1.7, False); zattera(k, -4.7, -6.2, Z + .4, 0, 4.2)
    k.cil((0, -13.0, Z), 1.9, .6, k.v2, seg=28); mitra25(k, 0, -13.0, Z + .5, 180, .95)
    marinaio(k, 1.9, -13.0, Z, 200, True); marinaio(k, -3.8, 5.6, Z, 30); marinaio(k, 3.0, .2, Z, 210)
    # pneumatici e parabordi sui fianchi, colature di ruggine gia nella vernice
    for q in (-1, 1):
        for y in (6.0, 0, -6.0, -10.5):
            x = q * float(np.interp(-y, [-11, -4.5, 4, 11], [4.7, 5.9, 6.1, 5.4])); k.anello((x, y, 4.0), .62, .24, k.nero, 16)


def mimetica(k, seme, base, macchie):
    """tela con macchie dai bordi netti, larghe quanto la nave"""
    t = Tela(k.w, k.h, 12, base)
    for i, (c, cella, soglia) in enumerate(macchie):
        n = t.n(cella, seme + i * 7, 3); t.mesci(c, sfuma(soglia - .012, soglia + .012, n))
    t.scala(.90 + .2 * t.n(6, seme + 50)); t.scala(1 - .16 * sfuma(.6, .92, t.n((.7, 9), seme + 51)))
    return t


VERDE = [('#5f7361', (8, 13), .53), ('#3c5144', (6, 9), .70)]
VERDE_COP = [('#4d6150', (8, 13), .53), ('#2f4237', (6, 9), .70)]


def akizuki(k, relitto=False):
    """cacciatorpediniere contraereo mimetico: 13 x 88 unita, quattro torri binate (small_turret), un solo fumaiolo grande"""
    t = mimetica(k, 64, '#a8aca2', VERDE); f = t.salva('aki_mim')
    base_navale(k, '#8c9990', '#58685d')
    mim = lambda n, us: k.vernice(n, '#8c9990', img=f, usura=us, sporco=.6, ruggine=.10, rough=.6)
    k.v = mim('mim_v', .75); k.tetto = k.v
    S = scafo([(44, .12), (40.5, 1.9), (34, 3.9), (25, 5.6), (10, 6.6), (-14, 6.6), (-28, 5.9), (-38, 4.2), (-43.4, 2.3)])
    k.prisma(S, 0, 3.8, k.v2, .3, .78); k.prisma(restringi(S, .08), 3.7, 4.5, k.v, .2); k.cordone(restringi(S, .7), 4.1, .8, k.v)
    d = mimetica(k, 64, '#8c9189', VERDE_COP)
    for y in np.arange(-41, 13, 2.4): d.mesci('#2c372f', .35 * d.rett(-8, y - .09, 8, y + .09))
    m = k.vernice('coperta', '#7f8c83', img=d.salva('aki_cop'), usura=0, ruggine=0, sporco=.75, rough=.75); k.prisma(restringi(S, .6), 4.4, 4.7, m, .05); Z = 4.7
    C = [p for p in S if p[1] > 9.8]; C = [p for p in C if p[0] >= 0] + [(6.6, 9.8), (-6.6, 9.8)] + [p for p in C if p[0] < 0]
    k.prisma(C, 4.4, 6.5, k.v2, .15); k.prisma(restringi(C, .12), 6.4, 6.9, k.v, .15); k.prisma(restringi(C, .7), 6.8, 7.05, m, .04); ZC = 7.05
    for q in (-1, 1): catena(k, [(q * .6, 41.4), (q * .9, 38.8), (q * .55, 36.6)], ZC)
    k.cil((0, 36.6, ZC), .8, .7, k.v2, seg=18); bitte(k, [(-2.2, 37.4), (2.2, 37.4)], ZC)
    k.prisma([(0, 35.4), (4.3, 33.0), (4.3, 32.6), (0, 34.8), (-4.3, 32.6), (-4.3, 33.0)], ZC, ZC + 1.0, k.v, .08)
    base_torretta(k, 0, 28.6, ZC)
    k.prisma([(-3.9, 24.6), (3.9, 24.6), (4.8, 22.6), (4.8, 15.0), (-4.8, 15.0), (-4.8, 22.6)], ZC, ZC + 2.6, k.v, .3); base_torretta(k, 0, 20.2, ZC + 2.6)
    # plancia, direttore di tiro, radar, albero a traliccio
    p = [(-2.7, 15.8), (2.7, 15.8), (4.0, 14.0), (4.0, 8.2), (-4.0, 8.2), (-4.0, 14.0)]
    k.prisma([(x * 1.12, y) for x, y in p], ZC, ZC + 2.6, k.v, .28); k.prisma(p, ZC + 2.6, ZC + 5.4, k.v, .25); k.prisma([(x * 1.015, y * 1.003) for x, y in p if y > 13] + [(4.06, 11.4), (-4.06, 11.4)], ZC + 3.8, ZC + 4.9, k.vetro, .02)
    k.prisma([(x * 1.06, (y - 12) * 1.05 + 12) for x, y in p], ZC + 5.4, ZC + 5.7, k.v, .1); pannello(k, 0, 13.7, ZC + 5.7, 3.4, 2.3)
    k.cil((0, 10.3, ZC + 5.7), 1.75, 1.9, k.v, seg=28, bev=.3); k.tubo((-2.6, 10.3, ZC + 6.9), (2.6, 10.3, ZC + 6.9), .42, k.sc, seg=14)
    for a in ((-2.4, 6.4), (2.4, 6.4), (0, 8.4)): k.tubo((*a, ZC), (0, 7.0, ZC + 13), .26, k.v2, .16)
    k.scatola((0, 7.0, ZC + 10), (3.6, .5, 1.5), k.sc, .08); k.tubo((-3.4, 7.0, ZC + 12), (3.4, 7.0, ZC + 12), .13, k.sc, seg=6)
    # tuga centrale, fumaiolo unico piegato, lanciasiluri quadruplo col suo scudo, riserva siluri
    k.prisma([(-3.3, 9.6), (3.3, 9.6), (3.3, -14.4), (-3.3, -14.4)], Z, Z + 1.8, k.v, .3); Z2 = Z + 1.8
    if relitto: k.tubo((1.2, 1.0, Z2 + 1.5), (9.4, -3.4, Z + .4), 2.5, k.v, 2.3, seg=30); k.tubo((9.1, -3.24, Z + .45), (9.7, -3.56, Z + .35), 2.0, k.nero, seg=24)
    else:
        fumaiolo_tondo(k, 0, 1.6, Z2, 2.6, 4.1, 6.4)
        for q in (-1, 1): tromba(k, q * 2.7, 6.6, Z2, 1.05); tromba(k, q * 2.6, -3.4, Z2, .95)
    k.spingi(0, -8.6, Z2, 8 if not relitto else -34); k.cil((0, 0, 0), 2.6, .6, k.v2, seg=30, bev=.1)
    for x in (-2.0, -.68, .68, 2.0): k.tubo((x, -3.9, 1.3), (x, 3.7, 1.3), .62, k.v, seg=16, bev=.08); k.tubo((x, 3.6, 1.3), (x, 3.85, 1.3), .47, k.nero, seg=14); [k.tubo((x, v, 1.3), (x, v + .3, 1.3), .70, k.v2, seg=16) for v in (-2.8, 2.2)]
    k.prisma([(-2.7, 1.1), (2.7, 1.1), (2.7, -1.7), (-2.7, -1.7)], .6, 2.5, k.v, .35); k.togli()
    # tuga di poppa con le due torri, secondo direttore
    k.prisma([(-3.0, -14.6), (3.0, -14.6), (4.2, -16.4), (4.2, -25.0), (-4.2, -25.0), (-4.2, -16.4)], Z, Z + 2.6, k.v, .3)
    k.cil((0, -15.9, Z + 2.6), 1.5, 1.5, k.v, seg=24, bev=.25); k.tubo((-2.1, -15.9, Z + 3.6), (2.1, -15.9, Z + 3.6), .36, k.sc, seg=14)
    base_torretta(k, 0, -21.6, Z + 2.6); base_torretta(k, 0, -30.4, Z)
    for q in (-1, 1):
        scialuppa(k, q * 4.95, 5.2, Z + 1.0, 0, 6.4, 1.7, q > 0); zattera(k, q * 4.7, -11.6, Z + .3, 0)
        ringhiera(k, bordo(S, -42, 9.2, q, 3), Z); ringhiera(k, bordo(S, 11, 42, q, 2), ZC)
        piazzola25(k, q * 4.6, .2, Z + 2.2, -q * 70, 1.75, 3, .6); piazzola25(k, q * 4.6, -5.0, Z + 2.2, -q * 95, 1.75, 3, .6); piazzola25(k, q * 4.9, 11.6, ZC + 1.6, -q * 55, 1.6, 2, .55)
        bombe(k, q * 1.5, -37.4, Z, 4, .95); marinaio(k, q * 3.6, -35.0, Z, 90 * q)
    k.cil((0, -35.4, Z), .8, .8, k.v2, seg=16)


def akizuki_dead(k):
    akizuki(k, True); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
    for x, y, z, r, a, b in ((.3, 28.6, 7.6, 24, 4, 6), (-.4, 20.2, 10.2, -38, 9, -6), (.2, -21.6, 7.8, 205, -6, 8), (-.3, -30.4, 5.2, 168, 5, 5)): k.spingi(x, y, z, r, 1, a, b); torretta(k, '#7c887a', '#4f5c50'); k.togli()
    schegge(k, 0, 2, 4, 5.5, 26, car); schegge(k, 0, -12, 5, 6, 14, car)
    A, B = mossa(1.5, .4, -1.7, -8, -7, -12, 20), mossa(-.9, -.6, -1.2, 5, 4.5, 11, -18)
    frastaglia(k, -2.0); spezza(k, -2.0, A, B); labbri(k, -2.0, A, 1, 5.4, 16, car); labbri(k, -2.0, B, -1, 5.0, 16, car); schegge(k, -.4, -2, 1.4, 5, 10, car)


def affonda(modello, cannoni, rotta, taglio=None):
    """relitto di una nave piccola: bruciata, sbandata o spezzata a 'taglio'"""
    def f(k):
        modello(k); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6); schegge(k, 0, -1, 6, 5, 22, car)
        for y, z, r in cannoni: k.spingi(k.r.uniform(-.5, .5), y, z, r, 1, 8, 6); cannone(k, True); k.togli()
        if taglio is None:
            for o in k.ogg: o.data.transform(rotta)
        else:
            A, B = rotta; frastaglia(k, taglio, 7, 1.1); spezza(k, taglio, A, B); labbri(k, taglio, A, 1, 4, 10, car, 4.6); labbri(k, taglio, B, -1, 4, 10, car, 4.6)
    return f


caccia_dead = affonda(caccia_som, ((9.4, 6.4, 34), (-10.6, 5.0, 230)), (mossa(-.8, .7, -1.6, 9, 7, -13, 8), mossa(.7, -.6, -1.5, -8, -7, 14, -9)), -1.4)
pesca_dead = affonda(peschereccio, ((10.4, 7.0, -40),), mossa(0, 0, -2.6, 0, -6, -18))


def moto_verde(k): motosilurante(k, '#6f7f63', '#46543f', '#66765a')


def moto_verde_dead(k):
    moto_verde(k); car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6); schegge(k, 0, 2, 4, 4, 18, car)
    A, B = mossa(.7, .8, -1.4, -11, 8, 15, 7), mossa(-.8, -.6, -1.6, 10, -8, -15, -7)
    frastaglia(k, .6, 6, 1.0); spezza(k, .6, A, B); labbri(k, .6, A, 1, 3, 8, car, 3.6); labbri(k, .6, B, -1, 3, 8, car, 3.6)


R = dict(bruciato=.70, deforma=.28)
PEZZI = {
    'gunboat': (38, 38, caccia_som, {}, {}, 'cacciasommergibili circa 11x35, prua in su; la torretta indicata nei punti turrets', {'turret': 'small_gun', 'turrets': [(0, -9.4), (0, 10.6)]}),
    'gunboat_dead': (38, 38, caccia_dead, R, {'quota': True, 'post': acqua(1.0, 6)}, 'cacciasommergibili spezzato in due'),
    'gunboat_trawler': (38, 38, peschereccio, {}, {}, 'peschereccio armato circa 12x34: stesso nemico, altro aspetto', {'turret': 'small_gun', 'turrets': [(0, -10.4)]}),
    'gunboat_trawler_dead': (38, 38, pesca_dead, R, {'quota': True, 'post': acqua(1.2, 6)}, 'peschereccio bruciato e sbandato'),
    'torpedo_boat_verde': (34, 34, moto_verde, {}, {}, 'motosilurante in verde, stesse misure', {'tubes': [(-3.3, -4), (3.3, -4)]}),
    'torpedo_boat_verde_dead': (34, 34, moto_verde_dead, dict(bruciato=.72, deforma=.25), {'quota': True, 'post': acqua(.6, 5)}, 'motosilurante verde spezzata'),
    'destroyer_akizuki': (92, 92, akizuki, {}, {'ss': 2}, 'cacciatorpediniere mimetico circa 13x88: quattro torrette, le piu alte per ultime', {'turret': 'small_turret_verde', 'turrets': [(0, -28.6), (0, -20.2), (0, 30.4), (0, 21.6)]}),
    'destroyer_akizuki_dead': (92, 92, akizuki_dead, dict(bruciato=.62, deforma=.3), {'ss': 2, 'quota': True, 'post': acqua(1.0, 6)}, 'lo stesso, spezzato in due che affonda', {'fires': [(0, 2), (1, -14)]}),
    'small_turret_verde': (22, 22, lambda k: torretta(k, '#7c887a', '#4f5c50'), {}, {}, 'torre binata da 127 in verde', {'muzzles': [(-1.55, -10.5), (1.55, -10.5)]}),
    'small_gun': (22, 22, cannone, {}, {}, 'pezzo singolo con scudo e serventi: perno al centro, bocca a (0,-7.7)', {'muzzles': [(0, -7.7)]}),
}
