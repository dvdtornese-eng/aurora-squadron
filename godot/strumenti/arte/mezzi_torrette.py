"""Torrette dei boss navali: impianto binato da 127 mm (portaerei), torre binata da 203 mm (incrociatore) e da 356 mm (corazzata).

Disegni nostri, ispirati agli impianti Tipo 89, alle torri Tipo E e a quelle da 36 cm delle Kongo: forme e misure sono
adattate al gioco, non storiche [DA VERIFICARE].

In gioco la torre gira verso il giocatore, che sta in basso: l'immagine (canne in su) si vede quasi sempre ruotata di 180 gradi.
Per questo qui il sole viene da in basso a destra dell'immagine: sullo schermo torna in alto a sinistra, come per gli scafi.
"""
import math
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from mathutils import Vector
import mezzi_kit
from mezzi_kit import *
from mezzi_boss import lofted

_SOLE = mezzi_kit.SOLE.copy()
GIRATO = Vector((-1, 1, _SOLE.z))


def vernici(k):
    mezzi_kit.SOLE = GIRATO
    c = type('C', (), {})()
    c.v = k.vernice('tor', '#535c61', usura=.55, sporco=.75, ruggine=.16, strisce=.07, var=.13)
    c.v2 = k.vernice('tor2', '#3f484d', usura=.6, sporco=.7, ruggine=.22, strisce=.05)
    c.te = k.vernice('tetto_t', '#656e72', usura=.6, sporco=.8, ruggine=.14, var=.2, scala=1.4)
    c.sc = k.vernice('canna', '#41494d', metal=.5, rough=.36, usura=.75, ruggine=.06)
    c.fe = k.vernice('scuro', '#1d2123', usura=.35, metal=.3, rough=.5, ruggine=.08)
    c.nero = k.vernice('nero', '#08090a', usura=0, ruggine=0, sporco=0, brucia=0)
    c.tela = k.vernice('telo', '#8d8670', usura=0, ruggine=0, rough=.95, sporco=.7, bump=.35, var=.2)
    c.tavole = k.vernice('pagliolo', '#6e5f47', usura=.2, ruggine=0, sporco=.8, var=.3, scala=2.)
    c.ottone = k.vernice('ottone', '#b08c46', metal=.6, rough=.35, usura=.3, ruggine=0)
    return c


def bulloni(k, mat, pts, z, r=.24):
    for x, y in pts: k.cil((x, y, z), r, .2, mat, seg=8, bev=0)


def lungo(pts, passo):
    """punti a distanza costante lungo una spezzata"""
    out = []
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(math.dist(a, b) / passo))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    return out


def canna(k, c, x, z, y0, y1, r, morta=False, lato=0):
    """canna a gradini con volata ingrossata; y1 = bocca"""
    L = y1 - y0
    if morta and lato > 0:                                   # canna spezzata e piegata
        a = (x, y0, z); b = (x, y0 + L * .34, z); e = (x + r * 2.6, y0 + L * .66, z - .8)
        k.tubo(a, b, r * 1.25, c.sc, r * 1.1, seg=20); k.tubo(b, e, r * 1.05, c.sc, r * .9, seg=20)
        for _ in range(5): k.scatola((e[0] + k.r.uniform(-.7, .7), e[1] + k.r.uniform(-.3, .9), e[2] - .4), (r * .45, r * 1.8, .35), c.sc, .08, rot=k.r.uniform(-60, 20), rx=k.r.uniform(-30, 30))
        return
    m = y0 + L * .38
    k.tubo((x, y0, z), (x, m, z), r * 1.3, c.sc, r * 1.18, seg=24)
    k.tubo((x, m - .1, z), (x, y1 - 1.2, z), r * 1.02, c.sc, r * .84, seg=24)
    k.tubo((x, m - .3, z), (x, m + .4, z), r * 1.38, c.v, seg=24, bev=.08)
    k.tubo((x, y1 - 1.4, z), (x, y1, z), r * 1.08, c.sc, r * 1.12, seg=24, bev=.14)
    k.tubo((x, y1 - .1, z), (x, y1 + .12, z), r * .62, c.nero, seg=18)


def manicotto(k, c, x, y, z, r):
    """soffietto di tela alla base della canna: pieghe e fascetta"""
    k.palla((x, y, z), (r * 1.18, r * 1.2, r), c.tela, 24)
    for j in range(4):
        k.tubo((x, y + r * .55 + j * r * .34, z), (x, y + r * .55 + j * r * .34 + r * .25, z), r * (1.0 - j * .11), c.tela, r * (.9 - j * .11), seg=26, bev=.1)
    k.tubo((x, y + r * 1.9, z), (x, y + r * 2.15, z), r * .66, c.fe, seg=24)


def rovine(k, c, rx, ry, z, n=18):
    """tetto sfondato: squarcio nero, labbri di lamiera sollevati e rottami"""
    def poli(f, z0, z1, mat, cx, cy):
        pts = [(cx + math.cos(i / 13 * math.tau) * rx * f * k.r.uniform(.3, .55) * (1.2 if i % 2 else .8), cy + math.sin(i / 13 * math.tau) * ry * f * k.r.uniform(.3, .55)) for i in range(13)]
        k.prisma(pts, z0, z1, mat, 0)
        return pts
    pts = poli(1.15, z - .5, z + .45, c.nero, -rx * .18, -ry * .12)
    for i, (u, v) in enumerate(pts):
        if i % 4 != 3:
            a = i / 13 * 360
            k.scatola((u, v, z), (k.r.uniform(1.0, 2.6), k.r.uniform(1.2, 2.8), .32), c.v, .08, rot=a - 90 + k.r.uniform(-25, 25), rx=k.r.uniform(22, 55))
    for i in range(3): k.tubo((-rx * .55, -ry * .34 + i * ry * .2, z + .3), (rx * .1, -ry * .2 + i * ry * .2 + k.r.uniform(-1, 1), z + .35), .3, c.v2, seg=8)
    poli(.55, z - .3, z + .5, c.nero, rx * .42, ry * .3)
    for _ in range(n): k.scatola((k.r.uniform(-rx, rx), k.r.uniform(-ry, ry), z), (k.r.uniform(.5, 2.2), k.r.uniform(.4, 1.5), .35), c.v2 if k.r.random() < .5 else c.fe, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-35, 35), ry=k.r.uniform(-30, 30))


def servente(k, x, y, z, rot, divisa, berretto, brache):
    """marinaio visto dall'alto: gambe, spalle larghe, braccia avanti e berretto chiaro"""
    k.spingi(x, y, z, rot)
    for q in (-1, 1):
        k.tubo((q * .5, -.3, .9), (q * .7, -1.5, .2), .45, brache, seg=8)
        k.tubo((q * 1.25, .1, 1.7), (q * .65, 1.9, 1.5), .42, divisa, .34, seg=8)
    k.palla((0, 0, 1.6), (1.6, .9, .85), divisa, 16)
    k.palla((0, .25, 2.7), (.72, .72, .55), berretto, 14)
    k.togli()


# ---------------------------------------------------------------- 127 mm binato
def aa127(k, morta=False):
    """portaerei: piazzola con paraschegge, serventi, cassette di colpi e impianto binato con scudo"""
    c = vernici(k)
    k.cil((0, 0, 0), 15.6, .9, c.v2, seg=64, bev=.25)
    k.cil((0, 0, .8), 14.2, .25, k.vernice('piano', '#353d41', usura=0, ruggine=.2, sporco=.8, var=.3), seg=64, bev=0)
    for a in range(0, 360, 15):                                                       # grigliato a spicchi
        t = math.radians(a); k.tubo((math.cos(t) * 8.6, math.sin(t) * 8.6, 1.1), (math.cos(t) * 14.0, math.sin(t) * 14.0, 1.1), .16, c.v2, seg=6)
    for R in (10.4, 12.3): k.anello((0, 0, 1.0), R, .14, c.v2, 64)
    k.anello((0, 0, .9), 14.7, 0, c.v, 64, sq=(.85, 2.4), a0=126, a1=414)             # paraschegge aperto davanti
    k.anello((0, 0, 3.3), 14.7, 0, c.te, 64, sq=(.95, .3), a0=126, a1=414)
    for a in range(140, 410, 27):
        t = math.radians(a); k.scatola((math.cos(t) * 15.75, math.sin(t) * 15.75, .5), (.9, .55, 2.6), c.v2, .12, rot=a)
    # riservette con i colpi in vista
    for a in (158, 205, 335, 22):
        t = math.radians(a); k.spingi(math.cos(t) * 12.4, math.sin(t) * 12.4, 1.1, a + 90)
        k.scatola((0, 0, 0), (4.6, 2.1, 1.5), c.v, .25); k.scatola((0, 0, 1.45), (4.0, 1.5, .25), c.fe, .05)
        for u in (-1.35, -.45, .45, 1.35): k.palla((u, 0, 1.8), (.34, .66, .34), c.ottone, 10)
        k.togli()
    # basamento girevole
    k.cil((0, -.4, 1.0), 8.4, 1.0, c.v2, seg=48, bev=.25); k.anello((0, -.4, 1.9), 8.0, .2, c.fe, 48)
    bulloni(k, c.fe, [(math.cos(i / 24 * math.tau) * 7.4, -.4 + math.sin(i / 24 * math.tau) * 7.4) for i in range(24)], 2.0, .22)
    k.spingi(0, 0, 0, 0, 1.07)
    if morta: k.spingi(.5, -.6, 0, -16, 1, 6, -8)
    # culle e punterie ai lati dello scudo
    for q in (-1, 1):
        k.scatola((q * 7.3, -.6, 1.9), (2.0, 7.4, 2.2), c.v2, .4)
        k.anello((q * 8.5, -1.4, 3.6), 1.25, .2, c.sc, 20); k.scatola((q * 8.5, -1.4, 3.3), (.3, 2.3, .3), c.sc, .05)
        k.cil((q * 7.3, 2.2, 4.0), .85, 1.0, c.v, seg=16); k.cil((q * 7.3, 2.6, 4.6), .45, .5, c.fe, seg=12)
    # scudo: fronte smussato, fianchi inclinati, dorso tondo, aperto dietro
    S = [(-4.9, 7.2), (4.9, 7.2), (6.7, 4.4), (6.9, -2.2), (5.6, -5.4), (3.0, -6.4), (-3.0, -6.4), (-5.6, -5.4), (-6.9, -2.2), (-6.7, 4.4)]
    lofted(k, S, [(x * .80, y * .82 + .3) for x, y in S], 1.9, 6.8, c.v, .7)
    k.prisma([(x * .70, y * .72 + .3) for x, y in S], 6.7, 7.05, c.te, .25)
    for y in (3.6, -1.0): k.scatola((0, y, 6.95), (9.2, .28, .25), c.v2, .05)
    k.scatola((0, -4.6, 6.6), (6.6, 2.6, .6), c.fe, .2)                              # apertura posteriore
    for q in (-1.9, 0, 1.9): k.palla((q, -4.7, 7.2), (.6, .9, .5), c.sc, 10)
    k.cil((-3.0, 1.0, 7.0), 1.5, .9, c.v, r2=1.3, seg=20, bev=.25); k.cil((-3.0, 1.0, 7.9), .7, .2, c.v2, seg=14)
    k.scatola((3.0, 1.2, 7.0), (2.3, 2.8, .5), c.v2, .15); k.scatola((3.0, 1.2, 7.45), (.35, 1.6, .25), c.fe, .04)
    bulloni(k, c.fe, lungo([(-4.4, 5.6), (-4.8, -2.6), (-2.2, -3.4)], 1.6) + lungo([(4.4, 5.6), (4.8, -2.6), (2.2, -3.4)], 1.6), 7.05)
    for i, q in enumerate((-1, 1)):
        x = q * 2.5
        k.scatola((x, 6.6, 2.2), (2.7, 2.8, 3.9), c.fe, .3)
        manicotto(k, c, x, 7.3, 4.4, 1.55)
        canna(k, c, x, 4.4, 9.8, 23.6 - (0 if not morta else 1), 1.12, morta, i)
        k.tubo((x, 9.6, 5.7), (x, 13.4, 5.6), .36, c.v2, seg=10)                       # recuperatore
    if morta:
        rovine(k, c, 5.2, 5.6, 7.0, 12); k.togli()
    k.togli()
    if morta:
        for _ in range(16):
            t = k.r.uniform(0, math.tau); d = k.r.uniform(8, 14); k.scatola((math.cos(t) * d, math.sin(t) * d, 1.2), (k.r.uniform(.6, 2.6), k.r.uniform(.4, 1.2), .45), c.v, .1, rot=k.r.uniform(0, 180), rx=k.r.uniform(-30, 30))
    else:
        di = k.vernice('divisa', '#aea886', usura=0, ruggine=0, sporco=.35, rough=.9); ca = k.vernice('berretto', '#cfc9b4', usura=0, ruggine=0, sporco=.35); pa = k.vernice('brache', '#6d6a50', usura=0, ruggine=0, sporco=.4)
        for x, y, r in ((-10.6, 3.6, -62), (10.6, 4.0, 62), (-7.8, -9.4, -30), (7.4, -9.8, 34), (.4, -11.3, 4)): servente(k, x, y, 1.1, r, di, ca, pa)


# ---------------------------------------------------------------- 203 mm binato
def torre203(k, morta=False):
    """incrociatore: torre bassa e spigolosa, telemetro con le orecchie in coda"""
    c = vernici(k)
    k.cil((0, -1, 0), 12.6, 1.4, c.v2, seg=64, bev=.3); k.anello((0, -1, 1.2), 11.9, .4, c.fe, 64)
    bulloni(k, c.v, [(math.cos(i / 36 * math.tau) * 12.2, -1 + math.sin(i / 36 * math.tau) * 12.2) for i in range(36)], 1.4, .24)
    if morta: k.spingi(.6, -.8, 0, -12, 1, 5, -7)
    B = [(-6.4, 10.6), (6.4, 10.6), (11.3, 4.2), (11.6, -8.6), (8.4, -14.4), (-8.4, -14.4), (-11.6, -8.6), (-11.3, 4.2)]
    T = [(-5.0, 7.2), (5.0, 7.2), (8.6, 2.8), (8.9, -8.0), (6.8, -12.4), (-6.8, -12.4), (-8.9, -8.0), (-8.6, 2.8)]
    lofted(k, B, T, 1.5, 6.6, c.v, .22)
    k.prisma([(x * .97, y * .97) for x, y in T], 6.55, 6.85, c.te, .1)
    for i in range(8):                                                                # spigoli saldati
        k.tubo((*B[i], 1.7), (*T[i], 6.75), .17, c.v2, seg=6)
    for y in (2.6, -5.2): k.scatola((0, y, 6.8), (17.2, .26, .2), c.v2, .04)
    k.scatola((0, -1.2, 6.8), (.26, 15, .2), c.v2, .04)
    bulloni(k, c.fe, lungo([(p[0] * .9, p[1] * .9) for p in T] + [(T[0][0] * .9, T[0][1] * .9)], 1.7), 6.85)
    # telemetro che sporge dai fianchi
    k.tubo((-13.6, -8.2, 4.8), (13.6, -8.2, 4.8), 1.25, c.v2, seg=22, bev=.2)
    for q in (-1, 1):
        k.scatola((q * 12.8, -8.2, 3.2), (3.4, 4.2, 3.2), c.v, .45, cima=.82); k.scatola((q * 13.4, -6.1, 4.0), (1.7, .5, 1.3), c.nero, .1)
    # periscopi, portelli, ventole
    for q in (-1, 1):
        k.scatola((q * 5.6, 3.4, 6.8), (2.2, 2.4, 1.0), c.v, .35, cima=.75); k.scatola((q * 5.6, 4.55, 7.1), (1.2, .3, .5), c.nero, .05)
        k.scatola((q * 4.3, -3.0, 6.8), (3.4, 3.8, .45), c.v2, .2); k.scatola((q * 4.3, -3.0, 7.2), (.4, 2.0, .3), c.fe, .06)
        for y in (-10.2, -9.0, -7.8): k.tubo((q * 2.0, y, 6.95), (q * 5.4, y, 6.95), .2, c.fe, seg=6)
        for y in np.arange(-6.5, 1.5, 1.25): k.tubo((q * 9.9, y, 4.1), (q * 9.9, y + .8, 4.1), .2, c.fe, seg=6)     # scaletta
    k.cil((0, 1.4, 6.8), 1.5, .9, c.v, r2=1.3, seg=26, bev=.25); k.cil((0, 1.4, 7.7), .8, .2, c.v2, seg=18)
    k.scatola((0, -11.0, 6.8), (3.4, 1.8, .9), c.v2, .3)
    for i, q in enumerate((-1, 1)):
        x = q * 3.5
        k.scatola((x, 8.4, 2.4), (3.6, 4.4, 3.8), c.fe, .35)
        k.scatola((x, 8.1, 6.0), (3.9, 3.2, .5), c.v, .2)                               # cuffia sopra la feritoia
        manicotto(k, c, x, 9.9, 4.4, 1.8)
        canna(k, c, x, 4.4, 12.8, 25.2, 1.12, morta, i)
    if morta: rovine(k, c, 8, 9.5, 6.85); k.togli()


# ---------------------------------------------------------------- 356 mm binato
def torre356(k, morta=False):
    """corazzata: torre grande e massiccia, corazza a piastre, telemetro largo sul tetto e due mitragliere"""
    c = vernici(k)
    k.cil((0, -1, 0), 14.0, 1.5, c.v2, seg=72, bev=.35); k.anello((0, -1, 1.3), 13.1, .5, c.fe, 72)
    bulloni(k, c.v, [(math.cos(i / 40 * math.tau) * 13.6, -1 + math.sin(i / 40 * math.tau) * 13.6) for i in range(40)], 1.5, .28)
    if morta: k.spingi(.7, -.9, 0, -11, 1, 5, -6)
    B = [(-8.2, 11.6), (8.2, 11.6), (13.0, 5.4), (13.8, -5.0), (12.4, -11.6), (8.6, -15.0), (3.0, -16.4), (-3.0, -16.4), (-8.6, -15.0), (-12.4, -11.6), (-13.8, -5.0), (-13.0, 5.4)]
    T = [(x * .86, y * .87 - .4) for x, y in B]
    lofted(k, B, T, 1.6, 7.8, c.v, .45)
    k.prisma([(x * .97, y * .97) for x, y in T], 7.7, 8.1, c.te, .14)
    # piastre del tetto e file di bulloni
    for y in (4.2, -2.6, -9.4): k.scatola((0, y, 8.0), (22.4 if y > -9 else 19, .32, .24), c.v2, .05)
    for q in (-1, 1): k.scatola((q * 5.4, -1.6, 8.0), (.32, 20.4, .24), c.v2, .05)
    bulloni(k, c.fe, lungo([(p[0] * .92, p[1] * .92) for p in T] + [(T[0][0] * .92, T[0][1] * .92)], 1.55), 8.1, .28)
    # telemetro: tubo largo con le teste corazzate fuori dai fianchi
    k.tubo((-15.4, -7.2, 6.6), (15.4, -7.2, 6.6), 1.5, c.v2, seg=26, bev=.2)
    for q in (-1, 1):
        k.scatola((q * 14.6, -7.2, 4.4), (4.0, 5.4, 4.2), c.v, .55, cima=.8); k.scatola((q * 15.2, -4.5, 5.6), (2.0, .55, 1.7), c.nero, .12)
        k.scatola((q * 13.9, -7.2, 8.6), (1.8, 2.8, .35), c.v2, .1)
    k.scatola((0, -7.4, 7.9), (8.4, 4.4, 1.2), c.v, .5, cima=.86); k.scatola((0, -7.4, 9.05), (5.6, 2.4, .3), c.te, .1)
    # cupole dei puntatori, portelli, sfoghi
    for q in (-1, 1):
        k.cil((q * 8.0, 2.0, 8.0), 1.75, .9, c.v, r2=1.45, seg=24, bev=.3); k.cil((q * 8.0, 2.0, 8.9), .95, .25, c.v2, seg=18); k.scatola((q * 8.0, 3.35, 8.55), (1.4, .35, .5), c.nero, .05)
        k.cil((q * 8.6, -11.4, 8.0), 1.15, .55, c.v2, seg=20, bev=.15); k.cil((q * 8.6, -11.4, 8.55), .4, .25, c.fe, seg=12)
        k.scatola((q * 2.8, 1.2, 8.0), (3.4, 4.2, .5), c.v2, .25); k.scatola((q * 2.8, 1.2, 8.45), (.45, 2.2, .3), c.fe, .06)
        for y in np.arange(-12, -13.9, -.8): k.tubo((q * 1.0, y, 8.15), (q * 5.4, y, 8.15), .18, c.fe, seg=6)
        for y in np.arange(-2.5, 4.0, 1.3): k.tubo((q * 12.3, y, 4.4), (q * 12.15, y + .85, 4.4), .24, c.fe, seg=6)
        # mitragliera sul tetto, dietro
        if not morta:
            x, y = q * 3.4, -3.9
            k.cil((x, y, 8.0), 1.3, .5, c.v2, seg=18); k.scatola((x, y - .2, 8.4), (1.4, 1.4, .9), c.v, .2)
            for u in (-.4, .4): k.tubo((x + u, y + .2, 9.2), (x + u + q * .5, y + 3.6, 9.5), .22, c.fe, seg=8)
    for i, q in enumerate((-1, 1)):
        x = q * 4.6
        k.scatola((x, 9.2, 2.6), (4.8, 5.4, 4.8), c.fe, .45)
        k.scatola((x, 8.6, 7.1), (5.2, 3.8, .7), c.v, .3); bulloni(k, c.fe, [(x - 1.7, 9.6), (x, 9.6), (x + 1.7, 9.6)], 7.8)
        manicotto(k, c, x, 11.0, 4.9, 2.35)
        canna(k, c, x, 4.9, 15.0, 25.4, 1.5, morta, i)
    if morta: rovine(k, c, 10, 11.5, 8.1, 24); k.togli()


# ---------------------------------------------------------------- rifinitura
def rifinitura(file):
    """luce sul bordo dal lato del sole (che qui e in basso a destra) e un alone d'ombra che la stacca dal ponte"""
    mezzi_kit.SOLE = _SOLE
    a = np.asarray(Image.open(file).convert('RGBA'), float) / 255
    c, al = a[..., :3], a[..., 3]
    su = np.roll(np.roll(al, -2, 0), -2, 1); giu = np.roll(np.roll(al, 2, 0), 2, 1)
    lu = np.clip(al - su, 0, 1)[..., None]; om = np.clip(al - giu, 0, 1)[..., None]
    c = c + (1 - c) * lu * .24 * np.array([1, .96, .86]); c = c * (1 - om * .35)
    om = np.clip(gaussian_filter(al, 3.6) * 1.25, 0, 1) * .62                         # alone tutto attorno: regge la rotazione
    tot = al + om * (1 - al)
    ombra = np.array([8, 16, 26]) / 255
    c = (c * al[..., None] + ombra * (om * (1 - al))[..., None]) / np.maximum(tot, 1e-4)[..., None]
    Image.fromarray((np.clip(np.dstack([c, tot]), 0, 1) * 255 + .5).astype('uint8'), 'RGBA').save(file, optimize=True)


MORTA = dict(bruciato=.68, deforma=.3)


def pezzo(fn, morta, nota, extra=None):
    return (52, 52, (lambda k: fn(k, True)) if morta else fn, MORTA if morta else {}, {'bordo': 0}, nota, extra or {}, rifinitura)


PEZZI = {
    'turret_aa': pezzo(aa127, False, 'impianto binato da 127 mm delle portaerei: perno al centro', {'muzzles': [(-2.5, -23.6), (2.5, -23.6)]}),
    'turret_aa_dead': pezzo(aa127, True, 'impianto da 127 distrutto, stesso perno'),
    'turret_203': pezzo(torre203, False, 'torre binata da 203 mm dell\'incrociatore: perno al centro', {'muzzles': [(-3.5, -25.2), (3.5, -25.2)]}),
    'turret_203_dead': pezzo(torre203, True, 'torre da 203 distrutta, stesso perno'),
    'turret_356': pezzo(torre356, False, 'torre binata da 356 mm della corazzata: perno al centro', {'muzzles': [(-4.6, -25.4), (4.6, -25.4)]}),
    'turret_356_dead': pezzo(torre356, True, 'torre da 356 distrutta, stesso perno'),
}
