"""Kirishima (classe Kongo), ottobre 1942: la corazzata boss, intera e colpita.

Forme e vernici nostre. Castello «a pagoda», due fumaioli, casematte sui fianchi, catapulta e idrovolanti a poppa:
disposizione e misure sono adattate al gioco (sei torri nei punti TORRI_CORA), non storiche [DA VERIFICARE].
"""
import math
import numpy as np
from mezzi_kit import *
from mezzi_boss import TORRI_CORA, base_navale, mitra25, piazzola25, scialuppa, bitte, prora, fumaiolo_tondo, cratere, fuliggine, idro, lofted
from mezzi_incrociatore import cannoni127, direttore, specchia
from mezzi_mare import ringhiera

SAGOMA = [(94, .3), (88, 4.6), (78, 9.6), (62, 16), (42, 21.5), (14, 24), (-28, 24), (-56, 20.8), (-76, 14.5), (-88, 8.2), (-94, 2.5)]
# tuga centrale (meta di dritta, da prua a poppa): si allarga dove non ci sono le torri
TUGA = [(5.6, 52), (7.0, 49), (7.0, 36), (11.5, 33), (14.2, 27), (14.2, 17), (8.0, 10), (7.6, -18), (13.2, -22), (13.2, -35), (7.0, -41), (6.6, -58)]


def larghezza(y):
    """mezza larghezza dello scafo alla quota y"""
    ys = [q[0] for q in SAGOMA][::-1]; xs = [q[1] for q in SAGOMA][::-1]
    return float(np.interp(y, ys, xs))


def colature(t, k, n, x_di, y0, y1, dentro, col, forza, larg=.3):
    """strisce di ruggine e sporco che scendono dal bordo"""
    for _ in range(n):
        y = k.r.uniform(y0, y1); q = k.r.choice((-1, 1)); x = x_di(y)
        L = k.r.uniform(dentro * .4, dentro)
        t.mesci(col, forza * k.r.uniform(.5, 1) * t.linea([(q * (x + .2), y), (q * (x - L), y - k.r.uniform(-.2, 1.2))], larg * k.r.uniform(.7, 1.7), .12))


def ancora(k, x, y, z, rot):
    k.spingi(x, y, z, rot)
    k.tubo((0, 1.8, .3), (0, -1.6, .3), .42, k.sc, seg=10); k.tubo((-1.1, 1.3, .35), (1.1, 1.3, .35), .24, k.sc, seg=8)
    for q in (-1, 1): k.tubo((0, -1.6, .3), (q * 1.6, -.5, .3), .45, k.sc, .2, seg=10)
    k.anello((0, 2.2, .2), .55, .18, k.sc, 14)
    k.togli()


def casamatta(k, y, q):
    """cannone da 152 in casamatta: sporgenza ottagonale e canna fuori dal fianco"""
    x = larghezza(y) - 1.2
    k.prisma([(q * (x - 2.6), y + 3.0), (q * (x + .9), y + 2.4), (q * (x + 2.3), y + .9), (q * (x + 2.3), y - .9), (q * (x + .9), y - 2.4), (q * (x - 2.6), y - 3.0)], 3.0, 7.9, k.v, .35)
    k.cil((q * (x - .2), y, 7.8), 1.7, .5, k.v2, seg=20, bev=.15); k.cil((q * (x - .2), y, 8.3), .7, .3, k.sc, seg=12)
    k.palla((q * (x + 2.2), y, 6.6), (1.0, 1.15, 1.0), k.tela, 14)
    k.tubo((q * (x + 2.6), y, 6.6), (q * (x + 7.4), y + 1.3, 6.8), .55, k.sc, .38, seg=14)


def galleria(k, pts, z, lino, rot=True):
    """piattaforma della pagoda: soletta, pagliolo in linoleum, ringhiera chiara tutt'attorno"""
    k.prisma(pts, z, z + .55, k.v, .14); k.prisma(restringi(pts, .65), z + .5, z + .66, lino, .02)
    anello = pts + pts[:1]
    for a, b in zip(anello, anello[1:]): k.tubo((*a, z + 1.35), (*b, z + 1.35), .17, k.tetto, seg=6)
    for x, y in pts: k.tubo((x, y, z + .5), (x, y, z + 1.4), .17, k.tetto, seg=6)


def otto(cx, cy, w, h, s=.42):
    """ottagono allungato"""
    return [(cx - w * s, cy + h), (cx + w * s, cy + h), (cx + w, cy + h * s), (cx + w, cy - h * s), (cx + w * s, cy - h), (cx - w * s, cy - h), (cx - w, cy - h * s), (cx - w, cy + h * s)]


def binocolo(k, x, y, z, rot):
    k.spingi(x, y, z, rot); k.cil((0, 0, 0), .55, 1.0, k.v2, seg=10); k.tubo((-.4, -.3, 1.2), (-.4, .9, 1.3), .34, k.sc, seg=8); k.tubo((.4, -.3, 1.2), (.4, .9, 1.3), .34, k.sc, seg=8); k.togli()


def faro(k, x, y, z, r, rot):
    """proiettore col vetro inclinato in fuori"""
    k.cil((x, y, z), r * 1.15, .5, k.v2, seg=22, bev=.12)
    k.spingi(x, y, z + .5, rot)
    k.cil((0, 0, 0), r * .9, 1.6, k.v, seg=22, bev=.2); k.cil((0, .15, 1.55), r * .72, .2, k.sc, seg=20, bev=.05); k.cil((0, .15, 1.72), r * .58, .12, k.luce, seg=20, bev=.03)
    k.togli()


def pagoda(k, z0, lino, rotta):
    """il castello alto di prora: piani sovrapposti, ognuno col suo ballatoio"""
    k.prisma(liscia([(0, 12.0), (6.8, 9.4), (9.2, 1.0), (7.8, -9.0), (-7.8, -9.0), (-9.2, 1.0), (-6.8, 9.4)], 4), z0, z0 + 2.8, k.v, .35)

    def piano(p, z, h):
        k.prisma(p, z, z + h, k.v, .22)
        alti = [(x * 1.02, y * 1.012 + .1) for x, y in p if y > 1.5]
        k.prisma(alti, z + h * .42, z + h * .86, k.vetro, .02)
        for x, y in alti: k.tubo((x * 1.01, y, z + h * .4), (x * 1.01, y, z + h * .9), .16, k.v, seg=6)

    galleria(k, otto(0, -1.6, 10.4, 7.6), z0 + 2.8, lino)
    for q in (-1, 1):
        faro(k, q * 7.9, -5.6, z0 + 3.4, 1.45, q * 40); mitra25(k, q * 7.6, 1.8, z0 + 3.4, -q * 65, .75); binocolo(k, q * 9.3, -1.6, z0 + 3.4, -q * 90)
    piano([(-3.9, 9.6), (3.9, 9.6), (5.6, 6.6), (5.4, -5.0), (-5.4, -5.0), (-5.6, 6.6)], z0 + 3.3, 2.9)
    galleria(k, otto(0, 3.0, 7.8, 6.6), z0 + 6.2, lino)
    for q in (-1, 1):
        for y in (-1.4, 2.2, 5.6): binocolo(k, q * 6.5, y, z0 + 6.8, -q * 75)
    piano([(-2.9, 8.6), (2.9, 8.6), (4.4, 6.2), (4.2, -2.4), (-4.2, -2.4), (-4.4, 6.2)], z0 + 6.7, 2.7)
    galleria(k, otto(0, 1.6, 6.3, 5.0), z0 + 9.4, lino)
    for q in (-1, 1): faro(k, q * 4.9, -1.6, z0 + 10.0, 1.05, q * 70); k.tubo((q * 5.4, 4.2, z0 + 10.6), (q * 8.2, 6.0, z0 + 10.9), .5, k.sc, seg=12)
    piano([(-2.0, 7.2), (2.0, 7.2), (3.4, 5.0), (3.2, -.6), (-3.2, -.6), (-3.4, 5.0)], z0 + 9.9, 2.5)
    galleria(k, otto(0, 3.6, 4.6, 4.2), z0 + 12.4, lino)
    z = z0 + 13.0
    if not rotta:
        k.cil((0, 3.6, z), 2.6, 1.8, k.v, r2=2.3, seg=30, bev=.25)
        k.tubo((-7.4, 3.9, z + 2.2), (7.4, 3.9, z + 2.2), .75, k.v2, seg=18, bev=.12)
        for q in (-1, 1): k.scatola((q * 7.6, 3.9, z + 1.3), (1.9, 2.3, 1.9), k.v, .3, cima=.85); k.scatola((q * 7.7, 5.1, z + 1.9), (.9, .3, .8), k.nero, .05)
        k.cil((0, 3.0, z + 1.8), 1.7, 1.7, k.tetto, r2=1.35, seg=24, bev=.25); k.scatola((0, 4.3, z + 2.9), (2.0, .4, .5), k.nero, .05); k.cil((0, 2.6, z + 3.5), .7, .5, k.v2, seg=14)
    else:
        k.cil((0, 3.6, z - .2), 2.8, .5, k.nero, seg=14, bev=0)
        for _ in range(12): k.scatola((k.r.uniform(-4, 4), k.r.uniform(0, 7), z), (k.r.uniform(.6, 2.6), k.r.uniform(.5, 1.6), .4), k.v2, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-40, 40))
        k.tubo((-1, 3, z), (10, 8.5, z - 4), .75, k.v2, seg=14)
    for q in (-1, 1): k.tubo((q * 2.2, -4.4, z0 + 9), (q * 7.0, -10.0, z0), .45, k.v2)
    k.tubo((0, -4.8, z0 + 9), (0, -4.8, z0 + 19), .34, k.sc, .18); k.tubo((-5.6, -4.8, z0 + 16), (5.6, -4.8, z0 + 16), .2, k.sc, seg=8); k.tubo((-3, -4.8, z0 + 18), (3, -4.8, z0 + 18), .16, k.sc, seg=8)


def kirishima(k, rotta=False):
    base_navale(k, '#667076', '#525c62'); Z = 7.
    k.tetto = k.vernice('tetto_k', '#7d868a', usura=.7, sporco=.7, ruggine=.14)
    k.luce = k.vernice('luce', '#b9c6c8', rough=.08, metal=.3, usura=0, ruggine=0, sporco=.15)
    S = scafo(SAGOMA)
    # fianco: si allarga verso l'acqua, cosi dall'alto si vede la murata con la fascia nera e le colature
    B = [(x + 1.7 * min(1, abs(x) / 3) * (1 if x > 0 else -1), y) for x, y in S]
    tf = Tela(70, 200, 8, '#5b656b'); tf.scala(.85 + .3 * tf.n(5, 2))
    colature(tf, k, 170, lambda y: larghezza(y) + 1.7, -90, 88, 2.4, '#8a5231', .9)
    colature(tf, k, 90, lambda y: larghezza(y) + 1.7, -90, 88, 2.2, '#24282a', .7)
    fuori = tf.poli(B) - tf.poli([(x - .55 * (1 if x > 0 else -1), y) for x, y in S if abs(x) > .6] or S)
    tf.mesci('#17191b', .9 * np.clip(tf.poli(B) - tf.poli([(x + .75 * min(1, abs(x) / 3) * (1 if x > 0 else -1), y) for x, y in S]), 0, 1))
    mf = k.vernice('murata', '#5b656b', img=tf.salva('ki_fianco'), usura=0, ruggine=0, sporco=.6)
    corpo = lofted(k, B, S, 1.2, Z - .6, mf, .15)
    orlo = k.prisma(restringi(S, .12), Z - .7, Z, k.v, .3)

    # coperta: teak a doghe, controtavola scura sul bordo, lamiera a prua, attorno alle torri e in punta a poppa
    t = Tela(70, 200, 8, '#a58d64'); t.scala(.90 + .20 * t.n(20, 3)); t.assi(1.05, 8.5, 8, .24, .46)
    t.mesci('#cdb88c', .45 * sfuma(.66, .86, t.n((1.1, 14), 15))); t.mesci('#6b573d', .45 * sfuma(.66, .88, t.n((1.1, 17), 25)))
    t.mesci('#8d8a80', .22 * sfuma(.45, .9, t.n(9, 41)))                                  # legno dilavato dal mare
    t.scala(1 - .16 * sfuma(.55, .9, t.n((1.6, 22), 5))); t.scala(1 - .2 * sfuma(.68, .95, t.n(4, 6)))
    bordo_ = np.clip(t.poli(S) - t.poli(restringi(S, 2.3)), 0, 1); t.mesci('#5a4a35', .85 * bordo_)
    tu = specchia(TUGA); t.mesci('#4a3c2b', .8 * t.linea([(x * 1.14, y) for x, y in tu + tu[:1]], 1.3, .2))
    g = rgb('#646e72')[None, None] * (.84 + .32 * t.n(4, 3))[..., None]
    fe = t.poli([(-30, 100), (30, 100), (30, 75), (0, 68), (-30, 75)]) + t.poli([(-30, -100), (30, -100), (30, -86), (-30, -86)])
    for x, y in TORRI_CORA: fe = fe + t.cerchio(x, -y, 13.6)
    fe = np.clip(fe, 0, 1); t.a = t.a * (1 - fe[..., None]) + g * fe[..., None]
    for y in (80, 86, -89): t.mesci('#373f42', .7 * t.rett(-20, y - .14, 20, y + .14))
    for y in (-66, 66.6):
        for x in np.arange(-10, 11, 5): t.mesci('#3c3527', .7 * t.rett(x - .1, y - 1.6, x + .1, y + 1.6))
    colature(t, k, 70, larghezza, -86, 86, 2.6, '#6e3f24', .55, .25)
    us = .80 + .2 * t.n(2, 9)
    t.mesci('#e6e1d0', t.rett(-6.6, 57.0, 6.6, 66.4) * us); t.mesci('#b12c25', t.cerchio(0, 61.7, 3.5) * us)     # telo di riconoscimento
    for y in (57.6, 65.8): t.mesci('#857e68', .7 * t.rett(-6.6, y - .12, 6.6, y + .12))
    for q in (-1, 1):
        for a, b in (((3.4, -60), (3.4, -86)), ((9.8, -61), (6.8, -81))):
            for d in (-.45, .45): t.mesci('#3a4040', .9 * t.linea([(q * a[0] + d, a[1]), (q * b[0] + d, b[1])], .3))
    if rotta:
        for i, (x, y, r) in enumerate(((17, 28.4, 6.4), (-16.4, -36.4, 6.6), (3, -72, 6.0), (-6, 74, 4.4), (-5, 33, 7.0), (6, -12, 6.0))): fuliggine(t, x, y, r, 30 + i * 7)
        t.scala(1 - .34 * sfuma(.42, .8, t.n(18, 77)))
    m = k.vernice('ponte', '#a58d64', img=t.salva('ki_ponte'), brucia=.16 if rotta else 0, usura=0, ruggine=0, sporco=.65, rough=.8, ao=2.6)
    ponte = k.prisma(restringi(S, 1.15), Z - .1, Z + .3, m, .05); Z += .3
    if rotta:
        cr = [cratere(k, ponte, x, y, r, Z, travi=5) for x, y, r in ((17, 28.4, 4.2), (-16.4, -36.4, 4.4), (3, -72, 4.8), (-4, 74, 2.8))]
        dop = []
        for c in cr: n = c[1].copy(); n.data = c[1].data.copy(); k.scena.collection.objects.link(n); k.ogg.append(n); dop.append(n)
        k.buca(ponte, [c[0] for c in cr]); k.buca(corpo, [c[1] for c in cr]); k.buca(orlo, dop)

    # prua: catene, argani, ancore alle cubie, crisantemo, paraonde
    prora(k, 91, Z, 9, 15, 1.2)
    for q in (-1, 1):
        ancora(k, q * (larghezza(79) - 1.7), 79, Z, q * 22); k.cil((q * 2.1, 79.5, Z), 1.3, .3, k.nero, seg=18, bev=0); k.anello((q * 2.1, 79.5, Z + .2), 1.35, .3, k.v2, 20)
        k.scatola((q * 5.8, 69.4, Z), (12.6, .65, 1.9), k.v, .12, rot=-q * 24)
        for x, y in ((4.0, 71.6), (8.2, 69.8)): k.scatola((q * x, y + .9 - x * .02, Z), (.4, 1.4, 1.2), k.v2, .05, rot=-q * 24)
    oro = k.vernice('oro', '#c99c38', metal=.7, rough=.32, usura=.2, ruggine=0, sporco=.25)
    k.cil((0, 92.4, Z - .1), 1.0, .6, oro, seg=20, bev=.12)
    bitte(k, [(q * x, y) for q in (-1, 1) for x, y in ((11.4, 66.5), (6.4, 84), (6.6, -83), (12.5, -68))], Z)
    for x, y in ((-3.6, 72.6), (3.6, 72.6), (0, 76.5), (-9.8, 68), (9.8, 68)): k.scatola((x, y, Z), (2.1, 2.1, .6), k.v2, .15); k.scatola((x, y, Z + .55), (1.4, 1.4, .2), k.tetto, .05)
    for q in (-1, 1):
        k.cil((q * 9.4, 62.5, Z), .8, 1.4, k.v2, seg=16); k.palla((q * 9.4, 62.5, Z + 1.5), (1.05, 1.05, .55), k.v, 14); k.cil((q * 9.4, 62.9, Z + 1.7), .5, .3, k.nero, seg=12)
        pts = [p for p in restringi(S, .45) if p[0] * q > .4]
        ringhiera(k, [p for p in pts if p[1] > 68][::3], Z, 1.0); ringhiera(k, [p for p in pts if p[1] < -60][::3], Z, 1.0)

    # sei piazzole a sporto per le torri
    ta = Tela(70, 200, 6, '#596367'); ta.scala(.84 + .3 * ta.n(3, 8))
    for x, y in TORRI_CORA:
        ta.mesci('#b9b6a6', .5 * (ta.cerchio(x, -y, 10.9) - ta.cerchio(x, -y, 10.35)))
        for i in range(24):
            a = i * math.tau / 24; ta.mesci('#3a4246', .65 * ta.linea([(x + math.cos(a) * 7.6, -y + math.sin(a) * 7.6), (x + math.cos(a) * 11.4, -y + math.sin(a) * 11.4)], .22))
        if rotta: ta.mesci('#141210', .8 * sfuma(10, 3, np.hypot(ta.X - x, ta.Y + y) + 5 * ta.n(3, 5)))
    ma = k.vernice('piazz', '#596367', img=ta.salva('ki_piazz'), usura=.3, ruggine=.12, sporco=.7, metal=.2, rough=.5)
    for x, y in TORRI_CORA:
        q = 1 if x > 0 else -1
        k.cil((x, -y, 1.5), 9.4, Z - .5, k.v2, r2=12.1, seg=56, bev=.2); k.cil((x, -y, Z + .4), 12.1, .8, ma, seg=56, bev=0)
        k.anello((x, -y, Z + .6), 12.1, 0, k.v, 64, sq=(.6, 2.0)); k.cil((x, -y, Z + 1.2), 6.4, .7, k.v2, seg=44, bev=.2)
        for a in range(0, 360, 30): rr = math.radians(a); k.scatola((x + math.cos(rr) * 12.6, -y + math.sin(rr) * 12.6, Z - 1.0), (.7, .5, 3.0), k.v2, .1, rot=a)
        for a in (90 - q * 60, 90 + q * 60, -90): rr = math.radians(a); k.scatola((x + math.cos(rr) * 10.4, -y + math.sin(rr) * 10.4, Z + 1.2), (2.1, 1.2, .9), k.legno_b, .12, rot=a + 90)

    for q in (-1, 1):
        for y in (30.5, 10.5, -22.0, -37.0): casamatta(k, y, q)

    # tuga centrale col ponte in linoleum e listelli d'ottone
    T = specchia(TUGA)
    k.prisma(T, Z, Z + 2.6, k.v, .35); Z2 = Z + 2.6
    tl = Tela(70, 200, 8, '#5d4a3d'); tl.scala(.85 + .3 * tl.n(6, 14))
    for y in np.arange(-60, 53, 2.9): tl.mesci('#2f241d', .6 * tl.rett(-20, y - .3, 20, y - .06)); tl.mesci('#bd9648', .85 * tl.rett(-20, y - .06, 20, y + .24))
    if rotta:
        for i, (x, y, r) in enumerate(((-5, 33, 7.0), (6, -12, 7.0), (-10, -30, 5))): fuliggine(tl, x, y, r, 90 + i * 7)
    lino = k.vernice('lino', '#5d4a3d', img=tl.salva('ki_lino'), brucia=.2 if rotta else 0, usura=0, ruggine=0, sporco=.7, rough=.7)
    k.prisma(restringi(T, .9), Z2 - .05, Z2 + .14, lino, .02); Z2 += .14
    for q in (-1, 1):
        for y in np.arange(-56, -43, 4.4): k.scatola((q * 6.75, y, Z + .6), (.3, 1.2, 1.4), k.nero, .05)

    # prora della tuga: torre di comando corazzata, tromba d'aria, mitragliere
    k.cil((0, 44.0, Z2), 3.5, 2.6, k.v, r2=3.2, seg=8, bev=.4); k.cil((0, 44.0, Z2 + 2.6), 2.4, .7, k.tetto, r2=2.0, seg=24, bev=.25)
    k.anello((0, 44.0, Z2 + 1.7), 3.3, 0, k.nero, 32, sq=(.12, .4), a0=20, a1=160); k.tubo((-3.8, 43.4, Z2 + 3.6), (3.8, 43.4, Z2 + 3.6), .55, k.sc, seg=14)
    for q in (-1, 1):
        mitra25(k, q * 4.2, 49.2, Z2, -q * 35, .85, 3); k.cil((q * 4.7, 39.0, Z2), .7, 1.2, k.v2, seg=14); k.palla((q * 4.7, 39.0, Z2 + 1.3), (.95, .95, .5), k.v, 14)
        k.scatola((q * 2.9, 37.8, Z2), (2.6, 1.8, .7), k.v2, .2)

    k.spingi(0, 24, Z2, 0, 1.08, *((3, 8) if rotta else (0, 0)))
    pagoda(k, 0, k.vernice('grigliato', '#41494e', usura=.2, ruggine=.15, sporco=.7, var=.25), rotta)
    if rotta:                                                        # ballatoi sfondati, lamiere strappate e brace sul castello
        br = k.vernice('brace_v', '#1a1411', usura=0, ruggine=.3, luce=('#ff6a1c', .9))
        for x, y, z, r in ((-5.6, 1.0, 13.4, 3.0), (5.0, -5.0, 7.4, 2.6), (1.5, 6.0, 13.8, 2.0)):
            pts = [(x + math.cos(i / 11 * math.tau) * r * k.r.uniform(.6, 1.3), y + math.sin(i / 11 * math.tau) * r * k.r.uniform(.6, 1.3)) for i in range(11)]
            k.prisma(pts, z - .6, z, k.nero, 0)
            for i, (u, v) in enumerate(pts[::2]): k.scatola((u, v, z - .2), (k.r.uniform(.8, 2.0), k.r.uniform(1.0, 2.4), .3), k.v2, .08, rot=i * 65, rx=k.r.uniform(25, 55))
            for _ in range(7): k.scatola((x + k.r.uniform(-.7, .7) * r, y + k.r.uniform(-.7, .7) * r, z), (k.r.uniform(.3, 1.2), k.r.uniform(.3, .9), .25), br, .05, rot=k.r.uniform(0, 180))
    k.togli()

    # due fumaioli con griglia, fasce, tubi del vapore e palco dei proiettori
    for i, (y, rx, ry, h) in enumerate(((6.0, 4.8, 5.9, 11.0), (-12.5, 4.2, 5.0, 9.6))):
        k.scatola((0, y, Z2), (12.0, 13.6, 1.0), k.v2, .3); k.prisma(otto(0, y, rx + 1.3, ry + 1.3), Z2 + 1, Z2 + 1.7, k.v, .2)
        if rotta and i == 1:
            k.cil((0, y, Z2 + 1), 1, 2.6, k.v, seg=40, sx=rx, sy=ry); k.cil((0, y, Z2 + 3.6), 1, .1, k.nero, seg=36, bev=0, sx=rx * .9, sy=ry * .9)
            for a in range(0, 360, 40):
                u, v = math.cos(math.radians(a)) * rx * .95, math.sin(math.radians(a)) * ry * .95
                k.scatola((u, y + v, Z2 + 3.2), (1.6, .35, k.r.uniform(.8, 2.6)), k.v2, .08, rot=a + 90, rx=k.r.uniform(-35, 35))
            k.tubo((2.5, y - 3, Z2 + 3), (15.5, y - 9.5, Z2 + 1.2), 3.7, k.v, 3.4, seg=36, bev=.1); k.tubo((15.0, y - 9.25, Z2 + 1.3), (15.8, y - 9.65, Z2 + 1.15), 3.2, k.nero, seg=30)
            for f in (.45, .72): k.tubo((2.5 + 13 * f, y - 3 - 6.5 * f, Z2 + 3 - 1.8 * f), (3.0 + 13 * f, y - 3.25 - 6.5 * f, Z2 + 2.93 - 1.8 * f), 3.85, k.sc, seg=36)
        else:
            fumaiolo_tondo(k, 0, y, Z2 + 1, rx, ry, h)
            k.cil((0, y, Z2 + 1 + h * .5), 1, .6, k.v2, seg=40, bev=0, sx=rx * 1.05, sy=ry * 1.05)
            for q in (-1, 1): k.tubo((q * rx * .55, y + ry * .98, Z2 + 1), (q * rx * .55, y + ry * .98, Z2 + h + 2.2), .35, k.sc, seg=10)
        for q in (-1, 1):
            k.cil((q * 6.0, y + 6.2, Z2), 1.15, 2.6, k.v2, seg=18); k.cil((q * 6.0, y + 6.2, Z2 + 2.6), 1.25, .5, k.v, seg=18, bev=.15); k.cil((q * 6.0, y + 6.5, Z2 + 3.1), .6, .15, k.nero, seg=12, bev=0)
    for q in (-1, 1):
        for y in (-3.4, -18.6):
            k.tubo((q * 4.4, y, Z2 + 4), (q * 7.6, y, Z2 + 5), .35, k.v2, seg=8); k.prisma(otto(q * 7.8, y, 2.2, 2.2), Z2 + 4.8, Z2 + 5.3, k.v, .1); faro(k, q * 7.9, y, Z2 + 5.3, 1.35, -q * 70)
        mitra25(k, q * 5.0, -3.6, Z2, -q * 90, .75, 3)

    # contraerea da 127 ai fianchi, col paraschegge
    for q in (-1, 1):
        for y, a in ((20.5, 68), (-28.5, 112)):
            cannoni127(k, q * 15.4 if y > 0 else q * 14.6, y, Z2, -q * a)
            k.anello((q * 15.4 if y > 0 else q * 14.6, y, Z2), 3.9, 0, k.v, 36, sq=(.45, 1.5))
        k.tubo((q * 15.0, 28.0, Z2), (q * 15.0, 31.5, Z2), .5, k.v2, seg=8)

    # torre di direzione poppiera, albero maestro a treppiede e gru delle lance
    k.prisma(liscia([(0, -23), (5.8, -25.4), (6.4, -31), (5.0, -37.4), (0, -39.6), (-5.0, -37.4), (-6.4, -31), (-5.8, -25.4)], 4), Z2, Z2 + 3.4, k.v, .35)
    galleria(k, otto(0, -31.5, 6.0, 6.6), Z2 + 3.4, k.vernice('grigliato', '#41494e'))
    k.prisma(otto(0, -32, 3.6, 3.8), Z2 + 3.9, Z2 + 6.6, k.v, .3); k.prisma(otto(0, -32, 4.2, 4.4), Z2 + 6.6, Z2 + 7.1, k.tetto, .15)
    for q in (-1, 1): mitra25(k, q * 4.6, -35.0, Z2 + 3.9, q * 130, .7); binocolo(k, q * 4.6, -28.4, Z2 + 3.9, -q * 60)
    direttore(k, -32.5, Z2 + 7.1, 1.9, 4.4)
    for a in ((0, -21), (-4.8, -30), (4.8, -30)): k.tubo((*a, Z2), (0, -25.6, Z2 + 15), .5, k.v2, .34)
    k.cil((0, -25.6, Z2 + 14.6), 1.7, .7, k.v, seg=18, bev=.12)
    k.tubo((0, -25.6, Z2 + 15), (0, -25.6, Z2 + 22), .3, k.sc, .15); k.tubo((-5.6, -25.6, Z2 + 17), (5.6, -25.6, Z2 + 17), .2, k.sc, seg=8)
    if not (rotta): k.tubo((0, -24, Z2 + 4), (10.5, -19.6, Z2 + 8), .48, k.v, .3); k.tubo((0, -25.6, Z2 + 15), (10.5, -19.6, Z2 + 8), .09, k.sc, seg=6)
    else: k.tubo((0, -24, Z2 + 4), (12.5, -30, Z2 + 1), .48, k.v, .3)

    # lance sulle selle a poppavia, boccaporti e mitragliere
    for q in (-1, 1):
        if not (rotta and q > 0):
            for d in (-2.8, 2.8): k.scatola((q * 3.1, -50.0 + d, Z2), (4.0, .8, .9), k.v2, .1)
            scialuppa(k, q * 3.1, -50.0, Z2 + .8, q * 3, 11.0, 3.2, q < 0)
        mitra25(k, q * 4.6, -43.0, Z2, q * 140, .72, 2)
    for y in (-57.0,):
        k.scatola((0, y, Z2), (4.8, 2.4, .8), k.v2, .25); k.scatola((0, y, Z2 + .75), (3.8, 1.6, .2), k.tetto, .06)

    # poppa: catapulta girevole, carrelli, gru e due idrovolanti
    cx, cy = 9.6, -70.0
    k.cil((cx, cy, Z), 2.6, 1.3, k.v2, seg=28, bev=.2); k.spingi(cx, cy, Z + 1.3, 14)
    for u in (-1.1, 1.1): k.scatola((u, 0, 0), (.45, 19, .8), k.sc, .08)
    for v in np.arange(-9, 10, 2.0): k.scatola((0, v, .2), (2.6, .35, .4), k.v, .06)
    k.togli()
    if not rotta: idro(k, cx, cy + .6, Z + 3.0, 14); idro(k, -7.4, -70.5, Z + 1.6, -12)
    else: idro(k, -8.5, -65.0, Z + .3, 65, True)
    k.cil((-1.0, -84.5, Z), 1.6, 1.4, k.v2, seg=20); k.tubo((-1.0, -84.5, Z), (-1.0, -84.5, Z + 6), .65, k.v2)
    k.tubo((-1.0, -84.5, Z + 3), (5.0, -76.5, Z + 6), .45, k.v, .28); k.tubo((-1.0, -84.5, Z + 6), (5.0, -76.5, Z + 6), .09, k.sc, seg=6)
    for q in (-1, 1): k.scatola((q * 4.4, -88.6, Z), (1.8, 2.6, .9), k.v2, .15); k.cil((q * 3.0, -80.0, Z), .8, .7, k.sc, seg=14)
    k.tubo((0, -91.5, Z), (0, -94.0, Z + 4), .16, k.sc, seg=8)
    pe = k.vernice('pennone', '#e8e3d3', usura=0, ruggine=0, sporco=.3); ro = k.vernice('rosso_b', '#b12c25', usura=0, ruggine=0, sporco=.2)
    k.scatola((0, -94.6, Z + 3.6), (4.4, 2.8, .18), pe, .03); k.cil((0, -94.6, Z + 3.8), .95, .08, ro, seg=20, bev=0)

    # marinai in coperta
    if not rotta:
        di = k.vernice('divisa', '#d8d3bd', usura=0, ruggine=0, sporco=.35, rough=.9); el = k.vernice('berretto', '#ece7d6', usura=0, ruggine=0); pl = k.vernice('pelle', '#b98660', usura=0, ruggine=0)
        for x, y in ((-6.4, 80.5), (5.6, 75.0), (-10.2, 65.4), (11.0, -62.5), (2.0, -78.5), (-4.4, -80.2), (13.0, -66.0)): k.uomo(x, y, Z, k.r.uniform(0, 360), di, el, pl, .55, False)
    else:
        car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
        for _ in range(90):
            x, y = k.r.choice(((17, 28.4), (-16.4, -36.4), (3, -72), (0, -12), (-3, 30))); a = k.r.uniform(0, math.tau); d = k.r.uniform(3, 12); X, Y = x + math.cos(a) * d, y + math.sin(a) * d
            if abs(X) < larghezza(Y) - 2 and all(math.hypot(X - u, Y + v) > 13 for u, v in TORRI_CORA): k.scatola((X, Y, Z + (2.8 if abs(X) < 7 else 0)), (k.r.uniform(.4, 2.1), k.r.uniform(.4, 1.5), .45), car, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-30, 30))
        fiamma = k.vernice('brace_v', '#1a1411')
        for x, y in ((-4.5, 30.5), (3.5, 21.0), (5.0, -10.0)):
            for _ in range(9): k.scatola((x + k.r.uniform(-2.4, 2.4), y + k.r.uniform(-2.4, 2.4), Z2 + 3.2), (k.r.uniform(.4, 1.3), k.r.uniform(.3, 1.0), .3), fiamma, .06, rot=k.r.uniform(0, 180))


PEZZI = {
    'battleship': (70, 200, kirishima, {}, {'ss': 2}, 'Kirishima (classe Kongo), prua in su; scafo circa 52x188, 65 con le piazzole. turret_356 nei punti turrets', {'turrets': TORRI_CORA}),
    'battleship_damaged': (70, 200, lambda k: kirishima(k, True), dict(bruciato=.36), {'ss': 2}, 'stesso scafo colpito; fires = punti dove accendere fuoco e fumo', {'turrets': TORRI_CORA, 'fires': [(17, -28), (-16, 36), (3, 72), (0, 12), (-3, -28)]}),
}
