"""Boss di Cape Esperance (ottobre 1942): incrociatore pesante giapponese ammiraglia del convoglio e piroscafo trasporto truppe.

L'incrociatore si ispira alle classi Aoba/Takao di fine anni Trenta: forme, disposizione e colori sono adattati al gioco
(sei torri nei punti TORRI_CORA), le misure non sono storiche [DA VERIFICARE].
"""
import math
import numpy as np
from mezzi_kit import *
from mezzi_boss import TORRI_CORA, base_navale, mitra25, piazzola25, scialuppa, bitte, prora, fumaiolo_tondo, cratere, fuliggine, idro, lofted
from mezzi_mare import acqua, frastaglia, labbri, spezza, schegge, mossa, ringhiera


def ovale(x, y, rx, ry, n=36):
    return [(x + rx * math.cos(i * math.tau / n), y + ry * math.sin(i * math.tau / n)) for i in range(n)]


def specchia(pts):
    """dalla meta di dritta (da prua a poppa) la sagoma intera"""
    return pts + [(-x, y) for x, y in reversed(pts)]


def fumaiolo_inclinato(k, y0, y1, z, rx, ry, h, fascia=None):
    """fumaiolo ovale piegato verso poppa: base in y0, bocca in y1"""
    at = lambda t, m=1.: ovale(0, y0 + (y1 - y0) * t, rx * m, ry * m)
    lofted(k, at(0, 1.08), at(.8), z, z + h * .8, k.v, .1)
    lofted(k, at(.8, 1.07), at(1, 1.07), z + h * .8, z + h, k.sc, .2)                    # cappa nera
    k.prisma(at(1, .84), z + h - .2, z + h + .15, k.nero, 0)
    for q in (-.45, 0, .45):
        k.tubo((-rx * .9 * math.sqrt(1 - q * q), y1 + q * ry, z + h + .35), (rx * .9 * math.sqrt(1 - q * q), y1 + q * ry, z + h + .35), .17, k.v2, seg=6)
    k.tubo((0, y1 - ry * .9, z + h + .4), (0, y1 + ry * .9, z + h + .4), .17, k.v2, seg=6)
    if fascia: lofted(k, at(.56, 1.035), at(.68, 1.035), z + h * .56, z + h * .68, fascia, .02)
    for q in (-1, 1):                                                                   # tubi di scarico lungo il fianco
        k.tubo((q * rx * 1.02, y0 + 1, z), (q * rx * 1.02, y1 + 1, z + h * .9), .3, k.v2, seg=10)


def treppiede(k, y, z, h, apertura=4.5, passo=-4.5, pennone=5.5):
    """albero a tre gambe con coffa, pennone e alberetto"""
    cima = (0, y, z + h)
    for p in ((0, y - passo, z), (-apertura, y + passo, z), (apertura, y + passo, z)): k.tubo(p, cima, .45, k.v2, .32)
    k.cil((0, y, z + h - .3), 1.5, .7, k.v, seg=18, bev=.12)
    k.tubo(cima, (0, y, z + h + 7), .28, k.sc, .14)
    k.tubo((-pennone, y, z + h + 2.6), (pennone, y, z + h + 2.6), .2, k.sc, seg=8)
    k.tubo((-pennone * .55, y, z + h + 5), (pennone * .55, y, z + h + 5), .15, k.sc, seg=8)


def lanciasiluri(k, x, y, z, rot):
    """impianto triplo in coperta"""
    k.spingi(x, y, z, rot)
    k.cil((0, 0, 0), 2.6, .6, k.v2, seg=28, bev=.12); k.anello((0, 0, .55), 2.3, .14, k.sc, 28)
    for u in (-1.45, 0, 1.45):
        k.tubo((u, -5.2, 1.6), (u, 5.0, 1.6), .7, k.v, seg=18, bev=.08); k.tubo((u, 4.9, 1.6), (u, 5.2, 1.6), .5, k.nero, seg=14)
        for v in (-4.0, 3.2): k.tubo((u, v, 1.6), (u, v + .4, 1.6), .8, k.v2, seg=18)
    k.scatola((0, -1.2, 1.4), (4.6, 2.8, 1.4), k.v, .4); k.cil((1.0, -1.2, 2.8), .6, .4, k.v2, seg=14)
    k.togli()


def cannoni127(k, x, y, z, rot):
    """contraerea binata da 127 con scudo"""
    k.cil((x, y, z), 3.0, 1.1, k.v2, seg=30, bev=.2); k.anello((x, y, z + 1.1), 2.8, 0, k.v, 30, sq=(.35, .7))
    k.spingi(x, y, z + 1.1, rot)
    k.scatola((0, -.3, 0), (3.6, 3.4, 2.0), k.v, .6, cima=.82)
    for u in (-.8, .8): k.tubo((u, 1.0, 1.2), (u, 5.6, 1.7), .42, k.sc, .3, seg=12)
    k.togli()


def direttore(k, y, z, r=2.2, braccio=5.2):
    """torretta di direzione del tiro con telemetro"""
    k.cil((0, y, z), r, 1.7, k.v, r2=r * .9, seg=28, bev=.25); k.tubo((-braccio, y, z + 2.2), (braccio, y, z + 2.2), .75, k.v2, seg=18, bev=.12)
    for q in (-1, 1): k.tubo((q * (braccio - .2), y, z + 2.2), (q * (braccio + .8), y, z + 2.2), 1.0, k.v, seg=18, bev=.15)
    k.cil((0, y - .4, z + 1.7), r * .62, 1.5, k.tetto, r2=r * .5, seg=22, bev=.2)


# ---------------------------------------------------------------- INCROCIATORE
def incrociatore(k, rotta=False):
    """incrociatore pesante: scafo slanciato, linoleum rosso-bruno con listelli d'ottone, torre di comando a blocco,
    due fumaioli ravvicinati (il primo grande e inclinato), catapulte al centro, siluri sui fianchi"""
    base_navale(k, '#77848c', '#5f6b73'); Z = 7.
    S = scafo([(97, .15), (90, 2.0), (80, 4.6), (66, 8.6), (50, 13.2), (32, 17), (10, 18.4), (-28, 18.2), (-50, 16.8), (-70, 13.6), (-86, 10), (-93, 7.6), (-96, 4.4)])
    corpo = k.prisma(S, 0, Z - .7, k.v2, .5, .7); orlo = k.prisma(restringi(S, .15), Z - .8, Z, k.v, .25)
    for q in (-1, 1):                                                                   # controcarene antisiluro
        k.prisma([(q * 16.5, 30), (q * 20.4, 18), (q * 20.8, -30), (q * 19.4, -46), (q * 15.6, -56)], .4, 3.8, k.v2, .9)

    # coperta: linoleum, listelli trasversali d'ottone, prua in lamiera
    t = Tela(70, 200, 8, '#6b4334'); t.scala(.90 + .20 * t.n(18, 3)); t.scala(.94 + .12 * t.n(3, 4))
    for x in np.arange(-18, 19, 4.5): t.mesci('#4a2d23', .45 * t.rett(x - .09, -100, x + .09, 100))
    for y in np.arange(-96, 76, 3.3):
        t.mesci('#3e251c', .65 * t.rett(-22, y - .34, 22, y - .08)); t.mesci('#d3a94f', .88 * t.rett(-22, y - .08, 22, y + .34) * (.8 + .2 * t.n(1.5, 12)))
    t.scala(1 - .18 * sfuma(.6, .92, t.n((2, 20), 5))); t.scala(1 - .15 * sfuma(.68, .95, t.n(4, 6)))
    fe = t.poli([(-30, 100), (30, 100), (30, 70), (0, 78), (-30, 70)]); g = rgb('#6f7b80')[None, None] * (.86 + .28 * t.n(4, 3))[..., None]; t.a = t.a * (1 - fe[..., None]) + g * fe[..., None]
    for q in (-1, 1): t.mesci('#3f4546', .8 * t.linea([(q * 5.5, -68), (q * 11.5, -40), (q * 11.5, -24)], .5))            # binari degli idrovolanti
    if rotta:
        for i, (x, y, r) in enumerate(((11, -31, 5.6), (-11, 19, 4.8), (1.5, -76.5, 4.4), (-3, 72, 3.8))): fuliggine(t, x, y, r, 50 + i * 7)
        t.scala(1 - .30 * sfuma(.42, .8, t.n(18, 77)))
    m = k.vernice('ponte', '#6b4334', img=t.salva('in_ponte'), brucia=.16 if rotta else 0, usura=0, ruggine=0, sporco=.6, rough=.72, ao=2.4)
    ponte = k.prisma(restringi(S, .9), Z - .1, Z + .3, m, .05); Z += .3
    if rotta:
        cr = [cratere(k, ponte, x, y, r, Z, travi=5) for x, y, r in ((11, -31, 3.8), (-11, 19, 3.2), (1.5, -76.5, 3.2))]
        dop = []
        for c in cr: n = c[1].copy(); n.data = c[1].data.copy(); k.scena.collection.objects.link(n); k.ogg.append(n); dop.append(n)
        k.buca(ponte, [c[0] for c in cr]); k.buca(corpo, [c[1] for c in cr]); k.buca(orlo, dop)

    # prua affilata: catene, argani, paraonde a V, crisantemo dorato
    prora(k, 92, Z, 6.5, 17, .85)
    for q in (-1, 1): k.scatola((q * 4.3, 67.4, Z), (10.4, .55, 1.7), k.v, .12, rot=-q * 30)
    k.cil((0, 94.6, Z - .2), .8, .6, k.vernice('oro', '#d9a93a', metal=.7, rough=.3, usura=.2, ruggine=0, sporco=.2), seg=20, bev=.12)
    bitte(k, [(q * x, y) for q in (-1, 1) for x, y in ((5.4, 66), (9.6, -73), (6.4, -86))], Z)
    for q in (-1, 1):
        pts = [p for p in restringi(S, .5) if p[0] * q > .4]
        ringhiera(k, [p for p in pts if p[1] > 61][::3], Z, .9); ringhiera(k, [p for p in pts if p[1] < -69][::3], Z, .9)
    for y in (60.5, 36.5): k.scatola((0, y, Z), (5.0, 3.0, .7), k.v2, .2)                                              # boccaporti e maniche a vento
    k.prisma(specchia([(3.4, 56), (5.4, 52), (5.4, 42), (3.6, 39)]), Z, Z + 2.2, k.v, .35)
    mitra25(k, 0, 51.5, Z + 2.2, 0, 1.05, 3); k.cil((0, 43.5, Z + 2.2), 1.5, 1.3, k.v2, seg=22); k.cil((0, 43.5, Z + 3.5), 1.1, .5, k.tetto, seg=20)
    for q in (-1, 1): k.cil((q * 2.8, 64, Z), .7, 1.3, k.v2, seg=14); k.palla((q * 2.8, 64, Z + 1.4), (.95, .95, .5), k.v2, 14)

    # sei piazzole tonde per le torri, a sporto (come sulla Kirishima)
    ta = Tela(70, 200, 6, '#616d72'); ta.scala(.84 + .3 * ta.n(3, 8))
    for x, y in TORRI_CORA:
        ta.mesci('#c9c6b4', .55 * (ta.cerchio(x, -y, 10.6) - ta.cerchio(x, -y, 10.05)))
        for i in range(24):
            a = i * math.tau / 24; ta.mesci('#444d50', .6 * ta.linea([(x + math.cos(a) * 7.6, -y + math.sin(a) * 7.6), (x + math.cos(a) * 11.4, -y + math.sin(a) * 11.4)], .22))
        if rotta: ta.mesci('#1a1715', .75 * sfuma(9, 3, np.hypot(ta.X - x, ta.Y + y) + 5 * ta.n(3, 5)))
    ma = k.vernice('piazz', '#616d72', img=ta.salva('in_piazz'), usura=.3, ruggine=.12, sporco=.7, metal=.2, rough=.5)
    for x, y in TORRI_CORA:
        q = 1 if x > 0 else -1
        k.cil((x - q * 1.5, -y, 1.5), 7.6, Z - .5, k.v2, r2=11.4, seg=56, bev=.2); k.cil((x, -y, Z + .4), 12.1, .8, ma, seg=56, bev=0)
        k.anello((x, -y, Z + .6), 12.1, 0, k.v, 64, sq=(.6, 2.0)); k.cil((x, -y, Z + 1.2), 6.4, .7, k.v2, seg=44, bev=.2)
        for a in range(0, 360, 30): rr = math.radians(a); k.scatola((x + math.cos(rr) * 12.6, -y + math.sin(rr) * 12.6, Z - 1.0), (.7, .5, 3.0), k.v2, .1, rot=a)
        for a in (90 - q * 60, 90 + q * 60, -90): rr = math.radians(a); k.scatola((x + math.cos(rr) * 10.3, -y + math.sin(rr) * 10.3, Z + 1.2), (1.9, 1.1, .8), k.legno_b, .12, rot=a + 90)

    # tughe centrali
    k.prisma(specchia([(5.0, 37), (9.6, 32), (9.6, 20), (7.0, 14), (6.8, -16), (4.6, -19)]), Z, Z + 2.6, k.v, .35)
    Z2 = Z + 2.6
    # torre di comando: blocco alto a piani squadrati
    k.spingi(0, 24.5, Z2, 0, 1, *((-4, 7) if rotta else (0, 0)))

    def piano(hw, su, giu, z, h, vetri=True):
        p = specchia([(hw * .55, su), (hw, su - 2.4), (hw, giu + 1.2), (hw - 1.2, giu)])
        k.prisma(p, z, z + h, k.v, .25)
        if vetri: k.prisma([(x * 1.07, v * 1.04) for x, v in p if v > su - 6], z + h * .55, z + h * .92, k.vetro, .02)
        k.prisma([(x * .96, v * .97) for x, v in p], z + h, z + h + .35, k.tetto, .1)

    piano(8.0, 11.0, -8.5, 0, 3.4, False)
    for q in (-1, 1):                                                                   # ali di plancia con binocoloni
        k.scatola((q * 9.0, 3.2, 3.6), (4.6, 4.0, .5), k.tetto, .12); k.anello((q * 10.0, 3.2, 4.1), 1.5, 0, k.v, 24, sq=(.25, .8))
        k.cil((q * 10.0, 3.2, 4.1), .55, 1.0, k.v2, seg=14); k.tubo((q * 10.0, 2.8, 5.3), (q * 10.5, 4.6, 5.4), .45, k.vetro, seg=12)
    for q in (-1, 1):                                                                   # proiettori sul primo piano
        k.cil((q * 6.4, -6.6, 3.75), 1.15, 1.3, k.v2, seg=18); k.cil((q * 6.4, -6.6, 5.05), .85, .2, k.vetro, seg=18, bev=.05)
    piano(6.6, 9.4, -7.0, 3.75, 3.4)
    for q in (-1, 1): mitra25(k, q * 5.6, -5.2, 7.5, q * 130, .75)
    piano(5.2, 8.2, -3.6, 7.5, 3.2)
    piano(3.9, 6.6, -2.2, 11.05, 2.6)
    if not rotta: direttore(k, 1.2, 14.0)
    k.togli()

    # due fumaioli ravvicinati
    bi = k.vernice('fascia', '#e4e0d2', usura=0, ruggine=0, sporco=.4)
    k.scatola((0, 2.0, Z2), (11.6, 17, 1.2), k.v2, .35)
    fumaiolo_inclinato(k, 9.0, -.5, Z2 + 1.2, 5.4, 5.6, 11.0, bi)
    if rotta:
        k.cil((0, -11.8, Z2), 1, 2.6, k.v, seg=40, sx=3.9, sy=4.3); k.cil((0, -11.8, Z2 + 2.6), 1, .12, k.nero, seg=36, bev=0, sx=3.5, sy=3.9)
        k.tubo((-2.5, -14.5, Z2 + 2), (-14.5, -21.5, Z + 1.6), 3.1, k.v, 2.9, seg=30, bev=.1); k.tubo((-14.1, -21.3, Z + 1.7), (-14.8, -21.7, Z + 1.55), 2.7, k.nero, seg=26)
    else: fumaiolo_inclinato(k, -11.0, -13.0, Z2, 3.9, 4.4, 9.6)
    for q in (-1, 1):
        k.cil((q * 6.0, -5.6, Z2), 1.0, 2.4, k.v2, seg=16); k.cil((q * 6.0, -5.6, Z2 + 2.4), 1.15, .5, k.v, seg=16, bev=.1)
        piazzola25(k, q * 6.4, 12.4, Z2 + 1.4, -q * 80, 2.3, 2, .8)
    treppiede(k, 13.0, Z2, 16.0, 6.0, -3.6, 6.4)

    # fianchi a proravia: contraerea pesante, scialuppe, siluri
    for q in (-1, 1):
        cannoni127(k, q * 14.2, 28.0, Z, -q * 62)
        if not (rotta and q < 0): lanciasiluri(k, q * 13.4, 13.5, Z, -q * 14)
        k.tubo((q * 16.0, 9.5, Z - 1), (q * 20.6, 9.0, Z - 1), .5, k.sc, seg=12)

    # catapulte e idrovolanti a centro nave
    for q in (-1, 1):
        x, y, a = q * 11.6, -31.0, -q * 38
        k.cil((x, y, Z), 2.4, 1.4, k.v2, seg=28, bev=.2); k.spingi(x, y, Z + 1.4, a)
        for u in (-1.1, 1.1): k.scatola((u, 0, 0), (.45, 18, .7), k.sc, .08)
        for v in np.arange(-8, 9, 2.0): k.scatola((0, v, .15), (2.6, .35, .35), k.v2, .06)
        k.togli()
        if not rotta: idro(k, x, y, Z + 3.4, a)
    if rotta: idro(k, -11.6, -31.0, Z + 3.4, 38); idro(k, 8.0, -25.0, Z + .5, 118, True)

    # torre poppiera, albero maestro con la gru degli aerei
    k.prisma(specchia([(3.6, -38), (6.4, -42), (6.4, -62), (4.4, -66)]), Z, Z + 2.8, k.v, .35)
    k.prisma(specchia([(2.6, -47), (4.4, -49.5), (4.4, -59), (2.8, -61)]), Z + 2.8, Z + 5.8, k.v, .3)
    k.prisma(specchia([(3.0, -47), (5.0, -49.5), (5.0, -59.5), (3.2, -61.5)]), Z + 5.8, Z + 6.3, k.tetto, .15)
    direttore(k, -55, Z + 6.3, 1.9, 4.2)
    treppiede(k, -41.5, Z + 2.8, 11.0, 4.4, 3.6, 5.0)
    k.tubo((0, -40.5, Z + 6), (-7.5, -30.5 if rotta else -26.5, Z + 8), .45, k.v, .28)
    k.cil((0, -40.0, Z + 2.8), 1.5, 2.0, k.v2, seg=20)
    for q in (-1, 1):
        mitra25(k, q * 4.5, -63.5, Z + 2.8, q * 130, .85); piazzola25(k, q * 13.2, -68.5, Z + 1.4, -q * 115, 2.4, 3, .85)
        if not (rotta and q > 0): scialuppa(k, q * 7.0, -74.5, Z + .5, -q * 5, 10.5, 3.0, q < 0)
    scialuppa(k, -2.4 if not rotta else -5.5, -74.0, Z + .5, 0, 8.0, 2.4, True)
    for q in (-1, 1): k.tubo((q * 17.4, -37, Z - 1), (q * 21.0, -37.6, Z - 1), .5, k.sc, seg=12)

    # poppa: tuga, mitragliera, paramine e bandiera
    k.scatola((0, -83.5, Z), (4.4, 4.0, 1.4), k.v, .35); mitra25(k, 0, -83.5, Z + 1.4, 180, 1.0, 3)
    for q in (-1, 1): k.scatola((q * 4.6, -90, Z), (1.4, 3.2, .8), k.v2, .15)
    k.tubo((0, -93, Z), (0, -95.5, Z + 4), .16, k.sc, seg=8)

    if rotta:
        car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
        for _ in range(60):
            x, y = k.r.choice(((11, -31), (-11, 19), (1.5, -76.5), (0, -10))); a = k.r.uniform(0, math.tau); d = k.r.uniform(3.5, 12); X, Y = x + math.cos(a) * d, y + math.sin(a) * d
            if abs(X) < 15 and all(math.hypot(X - u, Y + v) > 13 for u, v in TORRI_CORA): k.scatola((X, Y, Z + (2.6 if abs(X) < 6 and -66 < Y < 36 else 0)), (k.r.uniform(.4, 1.9), k.r.uniform(.4, 1.4), .4), car, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-25, 25))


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
    """piroscafo da trasporto truppe tipo «maru»: circa 24 x 96 unita, prua in su [DA VERIFICARE]"""
    base_navale(k, '#777d76', '#4a504e')
    S = scafo([(48, .2), (45, 3.0), (38, 7.4), (26, 11.0), (8, 12), (-24, 12), (-38, 10.4), (-45, 8), (-48, 4.0)])
    k.prisma(S, 0, 4.6, k.vernice('carena', '#3f4444', usura=.6, sporco=.6, ruggine=.45, strisce=.08), .35, .76); k.prisma(restringi(S, .08), 4.5, 5.3, k.v, .2)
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
    'cruiser': (70, 200, incrociatore, {}, {'ss': 2}, 'incrociatore pesante giapponese (tipo Aoba/Takao), prua in su; scafo circa 40x194, 65 con le piazzole. boss_turret nei punti turrets', {'turrets': TORRI_CORA}),
    'cruiser_damaged': (70, 200, lambda k: incrociatore(k, True), dict(bruciato=.40), {'ss': 2}, 'stesso scafo colpito; fires = punti dove accendere fuoco e fumo', {'turrets': TORRI_CORA, 'fires': [(11, 31), (-11, -19), (1.5, 76.5), (0, 12)]}),
    'transport': (34, 110, trasporto, {}, {'ss': 2}, 'piroscafo da trasporto truppe («maru») del convoglio, circa 24x96, prua in su; nave di scorta accanto al boss'),
    'transport_dead': (34, 110, trasporto_dead, dict(bruciato=.66, deforma=.3), {'ss': 2, 'quota': True, 'post': acqua(1.4, 6)}, 'trasporto spezzato e bruciato che affonda', {'fires': [(0, -12), (-1, 16)]}),
}
