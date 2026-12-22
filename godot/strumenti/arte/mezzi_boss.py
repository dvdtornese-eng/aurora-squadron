"""Boss navali: Akagi, Kirishima, la portaerei americana classe Yorktown e la torre binata dei boss."""
import math
import numpy as np
from mezzi_kit import *

TORRI_PORT = [(-20, -70), (20, -70), (-20, 12), (20, 12), (-20, 70), (20, 70)]     # coordinate del gioco: y verso il basso
TORRI_CORA = [(-20, -46), (20, -46), (-20, 6), (20, 6), (-20, 54), (20, 54)]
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


def prora(k, y0, z, larg=6, l=16, scala=1.):
    """ponte di prua: catene, cubie, argani, paraonde"""
    s = scala
    for q in (-1, 1):
        catena(k, [(q * 1.5 * s, y0 - l), (q * 1.9 * s, y0 - l * .45), (q * 1.2 * s, y0 - l * .12)], z)
        k.cil((q * 1.5 * s, y0 - l, z), 1.15 * s, 1.0, k.v2, seg=20, bev=.2); k.cil((q * 1.5 * s, y0 - l, z + 1), .6 * s, .5, k.sc, seg=16, bev=.1)
        k.cil((q * 1.2 * s, y0 - l * .10, z), .75 * s, .35, k.sc, seg=16, bev=.1)
        bitte(k, [(q * larg * .62, y0 - l * .72), (q * larg * .42, y0 - l * .34)], z)


def fumaiolo_tondo(k, x, y, z, rx, ry, h, fasce=True):
    k.cil((x, y, z), 1, h, k.v, seg=40, bev=.05, sx=rx, sy=ry)
    k.cil((x, y, z + h * .8), 1, h * .2 + .3, k.sc, seg=40, bev=.05, sx=rx * 1.05, sy=ry * 1.05)
    k.cil((x, y, z + h + .3), 1, .12, k.nero, seg=40, bev=0, sx=rx * .86, sy=ry * .88)
    for q in np.linspace(-.6, .6, 4): k.tubo((x - rx * .8 * math.sqrt(1 - q * q), y + q * ry, z + h + .5), (x + rx * .8 * math.sqrt(1 - q * q), y + q * ry, z + h + .5), .16, k.v2, seg=6)
    k.tubo((x, y - ry * .85, z + h + .5), (x, y + ry * .85, z + h + .5), .16, k.v2, seg=6)


def aereo(k, x, y, z, rot, tipo='zero', ali='aperte', s=1., naz='jp', guasto=False):
    """aereo parcheggiato, largo circa 12 unita a s=1"""
    k.spingi(x, y, z, rot, s)
    if naz == 'jp':
        c = {'zero': '#c3c6b4', 'val': '#b9bfae', 'kate': '#56683e'}[tipo]; sotto = c
    else: c = '#4d6f88' if tipo != 'sbd' else '#456379'
    p = k.vernice('aer_' + tipo + naz, c, usura=.5, ruggine=0, sporco=.35, rough=.45); mu = k.vernice('muso', '#23272a', usura=.3, ruggine=0); ve = k.vernice('cap', '#25404e', rough=.06, metal=.5, usura=0, ruggine=0, sporco=0)
    ro = k.vernice('rosso', '#c02a22', usura=0, ruggine=0, sporco=.2); bi = k.vernice('bianco', '#eceadf', usura=0, ruggine=0, sporco=.2); bl = k.vernice('blu', '#1c355e', usura=0, ruggine=0, sporco=.2)
    a = 6.; cor = 2.5
    k.palla((0, -.6, 1.6), (.72, 4.4, .75), p, 18); k.cil((0, 0, 0), .01, .01, p, seg=6, bev=0)
    k.tubo((0, 1.9, 1.6), (0, 3.6, 1.6), .82, mu, .72, seg=20, bev=.15); k.tubo((0, 3.6, 1.6), (0, 4.3, 1.6), .32, mu, .1, seg=12)
    k.scatola((0, 3.95, 1.55), (3.9, .22, .14), mu, .04, rot=k.r.uniform(-50, 50))
    k.palla((0, .1, 2.25), (.46, 1.25 if tipo == 'zero' else 1.9, .5), ve, 14)
    lim = a if ali == 'aperte' else a * .52
    P = [(0, cor * .62), (lim, cor * (.42 if ali == 'aperte' else .52)), (lim, -cor * (.10 if ali == 'aperte' else .3)), (0, -cor * .38)]
    if ali == 'aperte': P = [(0, cor * .62), (a * .9, cor * .40), (a, cor * .16), (a * .9, -cor * .10), (0, -cor * .38)]
    for q in (-1, 1):
        k.prisma([(q * u, v) for u, v in P], 1.05, 1.32, p, .1)
        k.prisma([(q * u, v - 4.4) for u, v in ((0, .55), (1.9, .3), (2.05, 0), (1.9, -.35), (0, -.45))], 1.65, 1.82, p, .06)
        k.scatola((q * lim * .5, -cor * .30, 1.3), (lim * .86, .1, .06), mu, 0)
        ry = lim * .68
        if naz == 'jp':
            if tipo == 'kate': k.cil((q * ry, cor * .14, 1.31), .92, .04, bi, seg=26, bev=0)
            k.cil((q * ry, cor * .14, 1.34), .76, .04, ro, seg=26, bev=0)
        else:
            k.cil((q * ry, cor * .14, 1.31), .86, .04, bl, seg=26, bev=0)
            st = [(math.sin(i * math.pi / 5) * (.78 if i % 2 == 0 else .32), math.cos(i * math.pi / 5) * (.78 if i % 2 == 0 else .32)) for i in range(10)]
            k.prisma([(q * ry + u, cor * .14 + v) for u, v in st], 1.34, 1.40, bi, 0)
        if ali != 'aperte': k.scatola((q * (lim - .1), cor * .12, 1.2), (.4, cor * .75, 1.4), p, .1)
    k.scatola((0, -4.6, 1.8), (.16, 1.2, 1.1), p, .05)
    k.togli()


def cratere(k, ponte, x, y, r, z, fondo=None, travi=6):
    """buco nel ponte: bordi strappati, lamiere piegate, travi annerite sotto. Ritorna il volume da togliere"""
    n = 15; pts = []
    for i in range(n):
        a = i / n * math.tau; rr = r * (.72 + .5 * k.r.random()) * (1.12 if i % 2 else .86); pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    vol = k.prisma(pts, z - 9, z + 3, k.nero, 0); vol2 = k.prisma([(x + (u - x) * 1.12, y + (v - y) * 1.12) for u, v in pts], z - 9.5, z + 3.2, k.nero, 0)
    car = k.vernice('carbone', '#2a2623', brucia=.0, usura=.7, ruggine=.6, sporco=.5)
    for i in range(n):                                                                  # schegge e labbri sollevati
        if k.r.random() < .75:
            a = i / n * math.tau + .1; u, v = pts[i]
            k.scatola((x + (u - x) * 1.04, y + (v - y) * 1.04, z - .1), (k.r.uniform(.8, 2.0), k.r.uniform(1.0, 2.6), .28), car, .08, rot=math.degrees(a) - 90 + k.r.uniform(-25, 25), rx=k.r.uniform(18, 55))
    for i in range(travi):
        o = (i + .5) / travi * 2 - 1; L = r * math.sqrt(max(.05, 1 - o * o)) * 1.25
        k.tubo((x + o * r, y - L, z - 3.2), (x + o * r + k.r.uniform(-.8, .8), y + L * k.r.uniform(.1, 1), z - 3.0), .32, car, seg=8)
    k.scatola((x, y, z - 6.6), (r * 1.9, r * 1.9, .4), k.vernice('brace', '#1a1411', usura=0, ruggine=.3, luce=('#ff6a1c', .30)), .1)
    return vol, vol2


def fuliggine(t, x, y, r, seme, vento=(-.25, -1), lung=2.4, forza=.94):
    """bruciatura attorno a un cratere, tirata dal vento verso poppa"""
    n1, n2 = t.n(4, seme), t.n(1.3, seme + 3)
    dx, dy = t.X - x, t.Y - y; L = math.hypot(*vento); u = (dx * vento[0] + dy * vento[1]) / L; v = np.abs(dx * -vento[1] + dy * vento[0]) / L
    du = np.where(u > 0, u / lung, u)
    d = np.hypot(du, v * (1 - .12 * np.clip(u / r, 0, 2))) / r + (n1 - .5) * .9 + (n2 - .5) * .25
    t.mesci('#8d8478', .55 * sfuma(2.6, 1.8, d)); t.mesci('#3a332d', .85 * sfuma(2.2, 1.3, d)); t.mesci('#171311', forza * sfuma(1.7, 1.0, d))
    r2 = np.random.default_rng(seme)                                                      # schizzi radiali
    m = np.zeros_like(t.X)
    for i in range(14):
        a = r2.random() * math.tau; l = r * (1.5 + r2.random() * 1.6); m = np.maximum(m, t.linea([(x + math.cos(a) * r, y + math.sin(a) * r), (x + math.cos(a) * l, y + math.sin(a) * l)], .5 + r2.random() * .6, .25))
    t.mesci('#1d1916', .8 * m)


def ponte_volo(sag, w, h, ppu, seme, colore, asse, lung, verso, larg_bordo=1.0):
    """tavolato del ponte di volo con macchie d'uso, tracce di gomma e olio"""
    t = Tela(w, h, ppu, colore)
    t.scala(.90 + .20 * t.n(26, seme)); t.scala(.93 + .14 * t.n(6, seme + 1))
    t.assi(asse, lung, seme + 2, .13, .34, verso)
    t.scala(1 - .16 * sfuma(.55, .9, t.n((2.2, 34), seme + 4)))                             # strisciate per il lungo
    t.scala(1 - .13 * sfuma(.72, .97, t.n(4, seme + 6)))                                   # olio
    return t


def hinomaru(t, x, y, r, seme=1, bordo=1.25):
    us = .84 + .16 * t.n(3, seme)
    t.mesci('#ece7d8', t.cerchio(x, y, r + bordo) * us); t.mesci('#b92f27', t.cerchio(x, y, r) * us)


def giunti(t, ys, x0, x1, col='#3a3a36', larg=.45, f=.75):
    for y in ys: t.mesci(col, f * t.rett(x0, y - larg / 2, x1, y + larg / 2))


def ascensore(t, x, y, w, h, taglio=1.6, tinta=None):
    p = [(x - w / 2 + taglio, y + h / 2), (x + w / 2 - taglio, y + h / 2), (x + w / 2, y + h / 2 - taglio), (x + w / 2, y - h / 2 + taglio), (x + w / 2 - taglio, y - h / 2), (x - w / 2 + taglio, y - h / 2), (x - w / 2, y - h / 2 + taglio), (x - w / 2, y + h / 2 - taglio)]
    m = t.poli(p); 
    if tinta: t.mesci(tinta, .5 * m)
    t.scala(1 - .10 * m); t.mesci('#24231f', .9 * t.linea(p + [p[0], p[1]], .75)); t.mesci('#e4dcc6', .35 * t.linea([(a[0] * 1 + .5, a[1] - .5) for a in p[4:8]], .3))


# ---------------------------------------------------------------- AKAGI
def akagi(k, rotta=False):
    """Akagi, giugno 1942: ponte di legno chiaro, hinomaru a prua, isola a sinistra, fumaiolo a dritta"""
    base_navale(k)
    k.w, k.h = 90, 250; Z = 14.                                                           # quota del ponte di volo
    # scafo
    S = scafo([(118, .3), (112, 4.6), (102, 9.5), (88, 14.5), (66, 19.5), (30, 23), (-40, 23), (-80, 20), (-104, 15), (-114, 9.5), (-118, 4)])
    k.prisma(S, 0, 6.5, k.v2, .5, .72); k.prisma(restringi(S, .2), 6.4, 7.2, k.v, .3)
    tb = Tela(90, 250, 6, '#9a8d72'); tb.assi(1.1, 14, 4, .15, .4); tb.scala(.85 + .25 * tb.n(8, 5)); fb = tb.salva('ak_prua')
    pr = k.vernice('prua', '#9a8d72', img=fb, usura=0, ruggine=0, sporco=.8)
    k.prisma(restringi(S, 1.0), 7.1, 7.5, pr, .1); prora(k, 115.5, 7.5, 9, 9.5, 1.15)
    k.scatola((0, 103.2, 7.4), (15, .6, 1.4), k.v, .15)
    hangar = k.scatola((0, -10, 7), (38, 196, 4.2), k.v2, .4)
    # sagoma del ponte di volo, con i tagli per le piazzole
    P = [(-11.5, 101), (11.5, 101), (14.5, 98), (24.5, 80), (25.5, 60), (25.5, -88), (22.5, -106), (19.5, -112), (-19.5, -112), (-22.5, -106), (-25.5, -88), (-25.5, 60), (-24.5, 80), (-14.5, 98)]
    t = ponte_volo(P, 90, 250, 8, 40, '#bba683', 1.15, 17, 'y')
    acc = t.poli([(-30, 101), (30, 101), (30, 91.5), (-30, 91.5)]) + t.poli([(-30, -104), (30, -104), (30, -113), (-30, -113)])     # estremita in acciaio
    gr = rgb('#76817f')[None, None] * (.86 + .28 * t.n(5, 3))[..., None]; t.a = t.a * (1 - acc[..., None]) + gr * acc[..., None]
    giunti(t, [91.5, -104], -30, 30, f=.9); giunti(t, [74, 44, 12, -28, -58, -82], -30, 30, '#4b4436', .4, .6)
    for y in np.arange(-88, -28, 8.5): t.mesci('#5b5347', .8 * t.rett(-22, y - .18, 22, y + .18)); t.mesci('#d8d8d0', .35 * t.rett(-22, y + .18, 22, y + .38))   # cavi d'arresto
    ascensore(t, 0, 52, 13, 14); ascensore(t, 0, 18, 12.5, 12.5); ascensore(t, 0, -46, 13.5, 14)
    bi = '#ece7d8'; us = .80 + .2 * t.n(2.2, 9)
    for q in (-1, 1): t.mesci(bi, t.linea([(q * 9.4, 91), (q * 9.4, -103.5)], .85) * us * .92)
    for y in np.arange(-101, 74, 9): t.mesci(bi, t.rett(-.5, y, .5, y + 5.4) * us * .95)
    for q in (-1, 1):                                                                    # strisce bianche e rosse a poppa
        for i in range(6): t.mesci('#b92f27' if i % 2 else bi, t.rett(q * (10.5 + i * 1.9), -112, q * (12.4 + i * 1.9), -104.8) * us)
    hinomaru(t, 0, 82.6, 7.3, 2, 1.1)
    # katakana «A» di Akagi, a sinistra verso poppa
    X, Y = -17.6, -93.5; A = [[(X - 4, Y + 4.6), (X + 4, Y + 4.6), (X + 1.0, Y + 1.0)], [(X + .1, Y + 2.0), (X - .3, Y - 1.4), (X - 3.0, Y - 4.8)]]
    for l in A: t.mesci(bi, t.linea(l, 1.35) * us)
    t.scala(1 - .5 * sfuma(3.5, 0, np.abs(np.abs(t.X) - 25)) * .35)
    if rotta:
        for i, (x, y, r) in enumerate(((3, 31, 7.2), (-7, -38, 6.6), (12, -92, 5.6), (-14, 52, 4.2))): fuliggine(t, x, y, r, 70 + i * 7)
        t.scala(1 - .30 * sfuma(.45, .8, t.n(20, 77)))
    fp = t.salva('ak_ponte')
    m = k.vernice('ponte', '#c3a878', img=fp, usura=0, ruggine=0, sporco=.55, rough=.78, ao=2.2)
    volo = k.prisma(P, Z - 1.1, Z, m, .12); tagli = []
    for x, y in TORRI_PORT: tagli.append(k.cil((x, -y, Z - 6), 13.1, 12, k.nero, seg=56, bev=0))
    if rotta:
        cr = [cratere(k, volo, x, y, r, Z) for x, y, r in ((3, 31, 5.4), (-7, -38, 5.2), (12, -92, 4.4))]
        tagli += [c[0] for c in cr]; k.buca(hangar, [c[1] for c in cr])
    k.buca(volo, tagli)
    # ringhiera/canale lungo il bordo
    for (a, b) in ((57, 1.5), (-25.5, -56.5), (-83.5, -101)):
        for q in (-1, 1):
            k.scatola((q * 26.6, (a + b) / 2, Z - 2.4), (2.6, a - b, .5), k.v2, .12)
            for y in np.arange(b + .8, a, 2.3): k.scatola((q * 27.7, y, Z - 2.2), (.3, .3, 1.3), k.v, .05)
            k.scatola((q * 27.8, (a + b) / 2, Z - 1.1), (.3, a - b, .28), k.v, .06)
    # sei piazzole per le torri (sprite a parte)
    ta = Tela(90, 250, 6, '#66716f'); ta.scala(.84 + .3 * ta.n(3, 8)); 
    for x, y in TORRI_PORT:
        ta.mesci('#c9c6b4', .55 * (ta.cerchio(x, -y, 11.0) - ta.cerchio(x, -y, 10.4))); ta.mesci('#3f4748', .6 * (ta.cerchio(x, -y, 7.6) - ta.cerchio(x, -y, 7.1)))
        for i in range(24):
            a = i * math.tau / 24; ta.mesci('#475051', .6 * ta.linea([(x + math.cos(a) * 7.6, -y + math.sin(a) * 7.6), (x + math.cos(a) * 11.8, -y + math.sin(a) * 11.8)], .22))
        if rotta: ta.mesci('#1a1715', .75 * sfuma(9, 3, np.hypot(ta.X - x, ta.Y + y) + 5 * ta.n(3, 5)))
    fa = ta.salva('ak_piazz'); ma = k.vernice('piazz', '#7b8688', img=fa, usura=.3, ruggine=.12, sporco=.7, metal=.2, rough=.5)
    for x, y in TORRI_PORT:
        q = 1 if x > 0 else -1
        k.cil((x, -y, Z - 6), 12.2, 3.6, k.v2, r2=12.6, seg=56, bev=.2); k.cil((x, -y, Z - 2.5), 12.2, .4, ma, seg=56, bev=0)
        k.anello((x, -y, Z - 2.4), 12.35, 0, k.v, 64, sq=(.6, 2.3)); k.cil((x, -y, Z - 2.2), 6.4, .7, k.v2, seg=44, bev=.2)
        for a in range(0, 360, 30):
            rr = math.radians(a); k.scatola((x + math.cos(rr) * 12.95, -y + math.sin(rr) * 12.95, Z - 3.2), (.8, .5, 2.6), k.v2, .1, rot=a)
        for a in (90 - q * 60, 90 + q * 60, -90): 
            rr = math.radians(a); k.scatola((x + math.cos(rr) * 10.6, -y + math.sin(rr) * 10.6, Z - 2.1), (1.9, 1.1, .8), k.legno_b, .12, rot=a + 90)
    # isola piccola a sinistra
    k.spingi(-25.8, 29, Z)
    k.cil((0, 0, -7), 1, 6.6, k.v2, seg=40, sx=5.6, sy=13.2, bev=.3)
    k.prisma(liscia([(0, 11.5), (3.6, 8.5), (3.9, 0), (3.6, -8), (0, -10.5), (-3.6, -8), (-4, 0), (-3.6, 8.5)], 5), 0, 3.6, k.v, .35)
    k.prisma(liscia([(0, 9.8), (3.3, 7.5), (3.4, 3), (0, 1.4), (-3.4, 3), (-3.3, 7.5)], 5), 3.6, 7.6, k.v, .35); k.anello((0, 6.0, 6.0), 3.45, 0, k.vetro, 40, sq=(.3, .8), a0=20, a1=160)
    k.prisma(liscia([(0, 9.2), (2.8, 7.3), (2.9, 3.2), (0, 2.0), (-2.9, 3.2), (-2.8, 7.3)], 5), 7.6, 8.0, k.tetto, .15)
    k.cil((0, 5.2, 8), 1.3, 1.6, k.v2, seg=22); k.tubo((-2.4, 5.2, 9.4), (2.4, 5.2, 9.4), .48, k.sc, seg=14)      # telemetro
    k.scatola((0, -2.0, 3.6), (4.8, 4.2, 1.2), k.tetto, .25); k.cil((0, -6.6, 3.6), 1.7, 1.6, k.v2, seg=24); mitra25(k, 0, -6.6, 5.0, 60, .8)
    k.tubo((0, .2, 4), (0, .2, 15), .32, k.sc, .2); k.tubo((-3, .2, 11.5), (3, .2, 11.5), .16, k.sc, seg=8)
    k.scatola((.2, -2.4, 4.8), (2.8, 1.9, .16), k.vernice('band_b', '#ece7d8', usura=0, ruggine=0, sporco=.1), .03); k.cil((.2, -2.4, 4.95), .62, .06, k.vernice('band_r', '#b92f27', usura=0, ruggine=0, sporco=0), seg=22, bev=0)
    k.togli()
    # fumaiolo grande a dritta, curvo verso il mare
    k.spingi(26.6, 33, Z)
    k.scatola((-.6, 0, -8), (6, 24, 7.0), k.v2, .6)
    for y, r in ((5.6, 4.3), (-5.2, 3.6)):
        k.tubo((-1.5, y, -1.6), (4.4, y, -3.4), r, k.v, r * .98, seg=36, bev=.2); k.tubo((3.9, y, -3.2), (5.4, y, -3.7), r * 1.05, k.sc, seg=36, bev=.15)
        k.palla((-1.8, y, -1.9), (2.6, r, r * .78), k.v, 28); k.anello((0, y, 0), .1, .05, k.sc, 8)
        for q in (-.5, .1, .7): k.tubo((q * 3 + 1, y, -2.35 - q), (q * 3 + 1.25, y, -2.45 - q), r * 1.03, k.v2, seg=36)
    k.togli()
    # gallerie laterali: mitragliere, scialuppe, antenne abbattute in fuori
    for q in (-1, 1):
        for y in (-32.5, -39.5, -46.5, -88.0, -94.5): piazzola25(k, q * 28.8, y, Z - 2.4, -90 * q, 2.8, 3 if y in (-39.5,) else 2)
        for y in (52.4,): piazzola25(k, q * 28.6, y, Z - 2.4, -90 * q, 2.7)
    for q, y in ((-1, 9.4), (1, 8.0), (1, 14.2)): piazzola25(k, q * 28.6, y, Z - 2.4, -90 * q, 2.7)
    for q, y in ((-1, -53), (1, -53)): k.tubo((q * 27, y, Z - 1), (q * 27.6, y + 24, Z - .4), .28, k.sc, .16); k.tubo((q * 26.2, y + 14, Z - .4), (q * 28.8, y + 14, Z - .4), .16, k.sc, seg=6)
    # poppa: scialuppe sotto il ponte che sporgono
    for x in (-9.5, -5, 5, 9.5): scialuppa(k, x, -112.5, 8, 0, 8.5, 2.6)
    # aerei
    if not rotta:
        for x, y, r, tp in ((-6.2, -62, 0, 'zero'), (6.4, -62.6, 0, 'zero'), (0, -72.5, 0, 'zero')): aereo(k, x * .0 if tp == 'x' else x, y, Z, r, tp, 'chiuse' if abs(x) > 1 else 'chiuse', 1.0)
        for x, y, r, tp in ((-13.5, -46.5, 14, 'val'), (13.8, -44.5, -12, 'val'), (-14, -33.5, 16, 'val'), (14.4, -32, -14, 'zero'), (6.6, -94.6, 0, 'kate'), (15.4, -93.6, 0, 'kate'), (-3.4, -95.6, 0, 'kate'), (0, 17.6, 0, 'zero'), (15.5, 47.8, -28, 'zero'), (-16.6, 49.5, 28, 'kate')):
            aereo(k, x, y, Z, r, tp, 'chiuse' if tp == 'kate' and y < 0 or (x, y) == (0, 17.6) else 'aperte', 1.0)
    else:
        for x, y, r, tp in ((13.8, -44.5, 48, 'val'), (-14.6, -26.5, 100, 'val'), (-10, -97, 12, 'kate'), (15.5, 47.8, -28, 'zero')): aereo_rotto(k, x, y, Z, r, tp)
        car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
        for _ in range(46):
            x, y = k.r.choice(((3, 31), (-7, -38), (12, -92))); a = k.r.uniform(0, math.tau); d = k.r.uniform(6, 15)
            X, Y = x + math.cos(a) * d, y + math.sin(a) * d
            if abs(X) < 24 and all(math.hypot(X - u, Y + v) > 14 for u, v in TORRI_PORT): k.scatola((X, Y, Z), (k.r.uniform(.4, 1.7), k.r.uniform(.4, 1.3), .4), car, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-25, 25))


def aereo_rotto(k, x, y, z, rot, tp):
    b = k.bruciato; k.bruciato = .8; mats = k.mats; k.mats = {n: v for n, v in mats.items() if not n.startswith('aer_') and n not in ('muso', 'rosso', 'bianco')}
    d = k.deforma; k.deforma = .5; aereo(k, x, y, z - .5, rot, tp, 'aperte', 1.0); k.deforma = d; k.bruciato = b; k.mats = mats


# ---------------------------------------------------------------- KIRISHIMA
def kirishima(k, rotta=False):
    """corazzata classe Kongo: ponte di legno, castello «pagoda», due fumaioli, idrovolanti a poppa; sei basi per le torri"""
    base_navale(k, '#7d888c', '#66727a'); Z = 7.
    S = scafo([(94, .3), (88, 4.6), (78, 9.6), (62, 16), (42, 21.5), (14, 24), (-28, 24), (-56, 20.8), (-76, 14.5), (-88, 8.2), (-94, 2.5)])
    corpo = k.prisma(S, 0, Z - .7, k.v2, .5, .74); orlo = k.prisma(restringi(S, .15), Z - .8, Z, k.v, .25)
    # murata a gradini, corazza di cintura
    for q in (-1, 1): k.prisma([(q * 21.4, 34), (q * 24.9, 26), (q * 25.4, 4), (q * 25.4, -26), (q * 24.4, -40), (q * 20.8, -46)], .5, 4.6, k.v2, .5)
    t = Tela(70, 200, 8, '#b7a383'); t.scala(.90 + .20 * t.n(20, 3)); t.assi(1.0, 13, 8, .13, .36); t.scala(1 - .16 * sfuma(.55, .9, t.n((1.6, 22), 5))); t.scala(1 - .16 * sfuma(.68, .95, t.n(4, 6)))
    fe = t.poli([(-30, 100), (30, 100), (30, 73), (0, 67), (-30, 73)]); g = rgb('#77827f')[None, None] * (.86 + .28 * t.n(4, 3))[..., None]; t.a = t.a * (1 - fe[..., None]) + g * fe[..., None]
    us = .82 + .18 * t.n(2, 9)
    t.mesci('#ece7d8', t.rett(-6.6, 57.4, 6.6, 66.2) * us); t.mesci('#b92f27', t.cerchio(0, 61.8, 3.3) * us)            # telo di riconoscimento steso in coperta
    for y in (57.9, 65.7): t.mesci('#8c8672', .6 * t.rett(-6.6, y - .12, 6.6, y + .12))
    for q in (-1, 1): t.mesci('#4a4f4e', .85 * t.linea([(q * 3.2, -60), (q * 3.2, -86)], .4)); t.mesci('#4a4f4e', .85 * t.linea([(q * 9.4, -62), (q * 7.0, -80)], .4))    # binari degli idrovolanti
    if rotta:
        for i, (x, y, r) in enumerate(((17, 28.4, 5.6), (-16.4, -36.4, 5.6), (3, -72, 5.0), (-6, 74, 4.2))): fuliggine(t, x, y, r, 30 + i * 7)
        t.scala(1 - .32 * sfuma(.42, .8, t.n(18, 77)))
    fp = t.salva('ki_ponte'); m = k.vernice('ponte', '#b7a383', img=fp, brucia=.18 if rotta else 0, usura=0, ruggine=0, sporco=.6, rough=.8, ao=2.4)
    ponte = k.prisma(restringi(S, 1.15), Z - .1, Z + .3, m, .05); Z += .3
    if rotta:
        cr = [cratere(k, ponte, x, y, r, Z, travi=5) for x, y, r in ((17, 28.4, 3.4), (-16.4, -36.4, 3.4), (3, -72, 4.0))]
        dop = []
        for c in cr: n = c[1].copy(); n.data = c[1].data.copy(); k.scena.collection.objects.link(n); k.ogg.append(n); dop.append(n)
        k.buca(ponte, [c[0] for c in cr]); k.buca(corpo, [c[1] for c in cr]); k.buca(orlo, dop)
    prora(k, 91, Z, 9, 14, 1.15)
    for q in (-1, 1): k.scatola((q * 5.6, 69.2, Z), (12, .55, 1.6), k.v, .12, rot=-q * 24)                            # paraonde
    bitte(k, [(q * x, y) for q in (-1, 1) for x, y in ((11.4, 66), (6.6, -82), (12.5, -68))], Z)
    for x, y in ((-3.5, 71.8), (3.5, 71.8), (0, 77)): k.scatola((x, y, Z), (1.9, 1.9, .5), k.v2, .15)
    for q in (-1, 1): k.cil((q * 9.6, 61.5, Z), .75, 1.3, k.v2, seg=16); k.palla((q * 9.6, 61.5, Z + 1.4), (.95, .95, .5), k.v2, 14)   # maniche a vento
    # sei piazzole a sporto
    ta = Tela(70, 200, 6, '#66716f'); ta.scala(.84 + .3 * ta.n(3, 8))
    for x, y in TORRI_CORA:
        ta.mesci('#c9c6b4', .55 * (ta.cerchio(x, -y, 10.6) - ta.cerchio(x, -y, 10.05)))
        for i in range(24):
            a = i * math.tau / 24; ta.mesci('#475051', .6 * ta.linea([(x + math.cos(a) * 7.6, -y + math.sin(a) * 7.6), (x + math.cos(a) * 11.4, -y + math.sin(a) * 11.4)], .22))
        if rotta: ta.mesci('#1a1715', .75 * sfuma(9, 3, np.hypot(ta.X - x, ta.Y + y) + 5 * ta.n(3, 5)))
    ma = k.vernice('piazz', '#66716f', img=ta.salva('ki_piazz'), usura=.3, ruggine=.12, sporco=.7, metal=.2, rough=.5)
    for x, y in TORRI_CORA:
        q = 1 if x > 0 else -1
        k.cil((x, -y, 1.5), 9.4, Z - .5, k.v2, r2=12.1, seg=56, bev=.2); k.cil((x, -y, Z + .4), 12.1, .8, ma, seg=56, bev=0)
        k.anello((x, -y, Z + .6), 12.1, 0, k.v, 64, sq=(.6, 2.0)); k.cil((x, -y, Z + 1.2), 6.4, .7, k.v2, seg=44, bev=.2)
        for a in range(0, 360, 30): rr = math.radians(a); k.scatola((x + math.cos(rr) * 12.6, -y + math.sin(rr) * 12.6, Z - 1.0), (.7, .5, 3.0), k.v2, .1, rot=a)
        for a in (90 - q * 60, 90 + q * 60, -90): rr = math.radians(a); k.scatola((x + math.cos(rr) * 10.3, -y + math.sin(rr) * 10.3, Z + 1.2), (1.9, 1.1, .8), k.legno_b, .12, rot=a + 90)
    # sovrastruttura centrale
    k.prisma([(-5.6, 52), (5.6, 52), (7.0, 49), (7.0, 34), (11, 31), (13.4, 25), (13.4, 13), (7.2, 8), (7.2, -20), (12.6, -23), (12.6, -36), (6.6, -42), (6.6, -58), (-6.6, -58), (-6.6, -42), (-12.6, -36), (-12.6, -23), (-7.2, -20), (-7.2, 8), (-13.4, 13), (-13.4, 25), (-11, 31), (-7.0, 34), (-7.0, 49)], Z, Z + 2.6, k.v, .35)
    Z2 = Z + 2.6
    for y in (48.6, 45.4): k.scatola((0, y, Z2), (3.4, 2.0, .6), k.v2, .2)
    for q in (-1, 1): k.cil((q * 4.6, 40.5, Z2), .7, 1.2, k.v2, seg=14); k.palla((q * 4.6, 40.5, Z2 + 1.3), (.9, .9, .5), k.v2, 14); mitra25(k, q * 4.4, 47, Z2, -q * 35, .85)
    # castello a pagoda
    k.spingi(0, 26, Z2, 0, 1, *( (3, 9) if rotta else (0, 0)))
    S1 = liscia([(0, 11.5), (6.4, 9.0), (8.8, 1.0), (7.4, -8.6), (-7.4, -8.6), (-8.8, 1.0), (-6.4, 9.0)], 4); k.prisma(S1, 0, 3.0, k.v, .35)
    def piano(p, z, h): k.prisma(p, z, z + h, k.v, .22); k.prisma([(x * 1.012, y * 1.008) for x, y in p if y > 2.6], z + h * .45, z + h * .8, k.vetro, .02)
    def aletta(y, z, w, d, m=None): k.prisma([(-w, y + d * .2), (-w * .7, y + d / 2), (w * .7, y + d / 2), (w, y + d * .2), (w, y - d / 2), (-w, y - d / 2)], z, z + .5, m or k.tetto, .12)
    def faro(x, y, z, r=1.35):
        k.cil((x, y, z), r * 1.35, .5, k.v2, seg=26, bev=.12); k.cil((x, y, z + .5), r * .82, 1.5, k.v, seg=22, bev=.12); k.cil((x, y, z + 1.95), r * .62, .16, k.vernice('luce', '#dfe6e2', rough=.1, usura=0, ruggine=0, sporco=0), seg=20, bev=.03)
    aletta(-4.4, 3.0, 9.4, 4.2); piano(liscia([(0, 10.0), (4.9, 7.8), (5.6, 2.0), (4.8, -5.4), (-4.8, -5.4), (-5.6, 2.0), (-4.9, 7.8)], 4), 3.0, 2.8)
    for q in (-1, 1): faro(q * 7.2, -4.4, 3.5); mitra25(k, q * 6.7, 5.4, 3.0, -q * 50, .8)
    aletta(4.6, 5.8, 7.2, 3.0); piano([(-3.4, 8.9), (3.4, 8.9), (4.3, 6.8), (4.1, -2.6), (-4.1, -2.6), (-4.3, 6.8)], 5.8, 2.5)
    for q in (-1, 1): k.tubo((q * 6.0, 4.0, 6.7), (q * 6.6, 5.8, 6.9), .55, k.vetro, seg=12); k.cil((q * 6.0, 4.4, 6.2), .75, .5, k.v2, seg=14)
    aletta(-1.2, 8.3, 6.6, 2.8)
    for q in (-1, 1): faro(q * 5.4, -1.2, 8.8, 1.1)
    piano([(-2.4, 7.4), (2.4, 7.4), (3.3, 5.6), (3.0, .2), (-3.0, .2), (-3.3, 5.6)], 8.3, 2.4); aletta(3.9, 10.7, 4.6, 5.6)
    z = 11.2
    if not rotta:
        k.cil((0, 3.9, z), 2.3, 1.7, k.v, r2=2.1, seg=30, bev=.25); k.tubo((-5.4, 4.4, z + 2.1), (5.4, 4.4, z + 2.1), .72, k.v2, seg=18, bev=.12); [k.tubo((q * 5.2, 4.4, z + 2.1), (q * 6.1, 4.4, z + 2.1), 1.0, k.v, seg=18, bev=.15) for q in (-1, 1)]
        k.cil((0, 3.4, z + 1.7), 1.35, 1.6, k.tetto, r2=1.1, seg=24, bev=.2)
    for q in (-1, 1): k.tubo((q * 2, -4.5, 8), (q * 6.4, -9.5, 0), .42, k.v2)
    k.tubo((0, -5, 9), (0, -5, 17), .3, k.sc, .18); k.tubo((-4.4, -5, 14.5), (4.4, -5, 14.5), .17, k.sc, seg=8)
    k.togli()
    # contraerea pesante, proiettori, scialuppe ai lati del castello
    for q in (-1, 1):
        for y in (20, -29.5):
            k.cil((q * 17.8, y, Z), 3.0, 2.0, k.v2, seg=28, bev=.2); k.spingi(q * 17.8, y, Z + 2, -90 * q + (20 * q if y > 0 else -20 * q))
            k.scatola((0, -.4, 0), (4.2, 3.6, 2.2), k.v, .45, cima=.85); [k.tubo((u, 1, 1.4), (u, 6.0, 1.7), .4, k.sc, .32, seg=12) for u in (-.85, .85)]; k.togli()
        for y in (13.6, 26.4, -22.4, -36.4): k.tubo((q * 23.6, y, 5), (q * 28.6, y + q * 0 + 1.2, 5.2), .55, k.sc, .42, seg=12); k.palla((q * 23.8, y, 5), (1.5, 1.6, 1.5), k.v, 14)
    # fumaioli
    for y, rx, ry in ((5.5, 4.4, 5.6), (-12.5, 4.0, 4.8)):
        k.scatola((0, y, Z2), (10.4, 13.0, 1.0), k.v2, .3)
        if rotta and y < 0:
            k.cil((0, y, Z2 + 1), 1, 2.4, k.v, seg=40, sx=rx, sy=ry); k.cil((0, y, Z2 + 3.4), 1, .1, k.nero, seg=36, bev=0, sx=rx * .9, sy=ry * .9)
            k.tubo((3, y - 3, Z2 + 3), (15, y - 11.5, Z2 + .5), 3.6, k.v, 3.4, seg=36, bev=.1); k.tubo((14.6, y - 11.2, Z2 + .6), (15.2, y - 11.65, Z2 + .45), 3.2, k.nero, seg=30)
        else: fumaiolo_tondo(k, 0, y, Z2 + 1, rx, ry, 9.5)
        for q in (-1, 1): k.cil((q * 5.9, y + 5.0, Z2), 1.15, 2.6, k.v2, seg=18); k.cil((q * 5.9, y + 5.0, Z2 + 2.6), 1.0, .5, k.vetro, seg=18, bev=.1)
    # torre poppiera, albero, passerelle
    k.prisma(liscia([(0, -24), (5.4, -26), (6, -31), (4.8, -37), (0, -39), (-4.8, -37), (-6, -31), (-5.4, -26)], 4), Z2, Z2 + 3.4, k.v, .35); k.prisma(liscia([(0, -28), (3.6, -29.4), (3.8, -33), (0, -35.6), (-3.8, -33), (-3.6, -29.4)], 4), Z2 + 3.4, Z2 + 6.2, k.v, .3)
    k.prisma(liscia([(0, -27.6), (4.2, -29.2), (4.4, -33.2), (0, -36), (-4.4, -33.2), (-4.2, -29.2)], 4), Z2 + 6.2, Z2 + 6.7, k.tetto, .15); k.cil((0, -32, Z2 + 6.7), 1.3, 1.0, k.v2, seg=20); k.tubo((-3.4, -32, Z2 + 7.8), (3.4, -32, Z2 + 7.8), .5, k.sc, seg=14)
    for a, b in (((0, -22), (0, -25)), ((-4.4, -21), (0, -25)), ((4.4, -21), (0, -25))): k.tubo((*a, Z2), (*b, Z2 + 12), .42, k.v2, .3)
    k.tubo((0, -25, Z2 + 11), (0, -25, Z2 + 17), .28, k.sc, .15); k.tubo((-4.6, -25, Z2 + 13), (4.6, -25, Z2 + 13), .17, k.sc, seg=8)
    k.tubo((0, -23.5, Z2 + 3), (9.5, -20.6, Z2 + 7), .38, k.v2, .25)
    for y in (-46, -50.5, -55): k.scatola((0, y, Z2), (4.6, 2.6, .8), k.v2, .25)
    for q in (-1, 1): mitra25(k, q * 4.6, -44, Z2, q * 150, .85); mitra25(k, q * 4.6, -53.5, Z2, q * 120, .85)
    for q, y in ((-1, 9.4), (1, 9.4)):
        if not (rotta and q > 0): scialuppa(k, q * 16.8, y + 3.6, Z, q * 4, 9, 2.7, q < 0)
    for q in (-1, 1): scialuppa(k, q * 9.2, -24.8, Z2, 0, 7.4, 2.2, q > 0)
    # poppa: catapulta, gru e idrovolanti
    k.cil((9.6, -70, Z), 1.9, 1.2, k.v2, seg=26); k.scatola((9.6, -70, Z + 1.2), (1.8, 17.5, .7), k.v2, .15, rot=14)
    for d in (-.8, .8): k.scatola((9.6 + d, -70, Z + 1.9), (.25, 17.0, .3), k.sc, .04, rot=14)
    if not rotta: idro(k, 9.6, -69.4, Z + 3.0, 14); idro(k, -6.2, -71.5, Z + 1.6, -10)
    else: idro(k, -8.5, -66.0, Z + .3, 65, True)
    k.tubo((-1.2, -87.5, Z), (-1.2, -87.5, Z + 4), .6, k.v2); k.tubo((-1.2, -87.5, Z + 4), (4.4, -78.5, Z + 5), .4, k.v2, .25)
    k.tubo((0, -91.5, Z), (0, -93.5, Z + 4), .14, k.sc, seg=8)
    for q in (-1, 1): k.scatola((q * 3.5, -89.3, Z), (1.6, 2.4, .8), k.v2, .15)
    if rotta:
        car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
        for _ in range(60):
            x, y = k.r.choice(((17, 28.4), (-16.4, -36.4), (3, -72), (0, -12))); a = k.r.uniform(0, math.tau); d = k.r.uniform(4, 13); X, Y = x + math.cos(a) * d, y + math.sin(a) * d
            if abs(X) < 21 and all(math.hypot(X - u, Y + v) > 13 for u, v in TORRI_CORA): k.scatola((X, Y, Z + (2.6 if abs(X) < 7 else 0)), (k.r.uniform(.4, 1.9), k.r.uniform(.4, 1.4), .4), car, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-25, 25))


def idro(k, x, y, z, rot, rotto=False):
    """idrovolante da ricognizione a galleggiante"""
    k.spingi(x, y, z, rot, 1.05); g = k.vernice('gall', '#8f9a8c', usura=.5, ruggine=0)
    k.palla((0, .2, -.3), (.5, 3.9, .6), g, 14); k.togli()
    (aereo_rotto if rotto else aereo)(k, x, y, z, rot, 'kate', *(() if rotto else ('aperte', 1.05)))


# ---------------------------------------------------------------- YORKTOWN
def yorktown(k):
    """portaerei americana classe Yorktown, 1942: ponte di legno tinto d'azzurro, isola a dritta"""
    base_navale(k, '#7b8fa0', '#61768a'); Z = 14.
    S = scafo([(118, .3), (113, 3.8), (104, 8.4), (90, 13), (66, 18.5), (30, 22), (-50, 22), (-84, 19.5), (-104, 15.5), (-114, 10), (-118, 4)])
    k.prisma(S, 0, 7, k.v2, .5, .72); k.prisma(restringi(S, .2), 6.9, 7.6, k.v, .3); prora(k, 116, 7.6, 8, 8, 1.0)
    k.scatola((0, -8, 7), (36, 198, 5.4), k.v2, .4)
    P = [(-17, 108.5), (17, 108.5), (20, 106), (22.5, 96), (25.5, 74), (25.8, 40), (25.8, -88), (24.4, -106), (21.5, -112), (-21.5, -112), (-24.4, -106), (-25.8, -88), (-25.8, 40), (-25.5, 74), (-22.5, 96), (-20, 106)]
    t = ponte_volo(P, 90, 250, 8, 140, '#74868d', 1.25, 13, 'x')
    acc = t.poli([(-30, 120), (30, 120), (30, 103), (-30, 103)]) + t.poli([(-30, -106), (30, -106), (30, -113), (-30, -113)]); gr = rgb('#5d6c78')[None, None] * (.86 + .28 * t.n(5, 3))[..., None]; t.a = t.a * (1 - acc[..., None]) + gr * acc[..., None]
    t.mesci('#a39678', .34 * sfuma(.62, .95, t.n((3, 30), 21)))                                    # legno che riaffiora
    for y in np.arange(-104, 102, 4.6): t.mesci('#33414c', .55 * t.rett(-26, y - .16, 26, y + .16))   # guide d'acciaio
    giunti(t, [103, 66, 22, -22, -64, -106], -30, 30, '#27323b', .55, .8)
    for y in np.arange(-98, -40, 9.2): t.mesci('#c9d2d6', .5 * t.rett(-22, y + .1, 22, y + .36)); t.mesci('#1f2930', .7 * t.rett(-22, y - .3, 22, y + .1))
    for y in (74, 6, -76): ascensore(t, 0, y, 15.5, 15.5, 1.2)
    bi = '#e8ebe6'; us = .78 + .22 * t.n(2.2, 9)
    for y in np.arange(-101, 100, 9): t.mesci(bi, t.rett(-.55, y, .55, y + 5.4) * us * .9)
    for q in (-1, 1): t.mesci(bi, t.linea([(q * 15.2, 101), (q * 15.2, -104)], .7) * us * .8)
    for i in range(7): t.mesci(bi, t.rett(-20 + i * 6.1, -111, -17 + i * 6.1, -107) * us * .85)
    fp = t.salva('yo_ponte'); m = k.vernice('ponte', '#74868d', img=fp, usura=0, ruggine=0, sporco=.55, rough=.75, ao=2.2)
    k.prisma(P, Z - 1.1, Z, m, .12)
    for q in (-1, 1):
        for a, b in ((92, 70), (50, 8) if q < 0 else (2, 0), (0, -66)):
            if a - b < 5: continue
            k.scatola((q * 27.0, (a + b) / 2, Z - 2.2), (2.6, a - b, .5), k.v2, .12); k.scatola((q * 28.2, (a + b) / 2, Z - .9), (.3, a - b, .28), k.v, .06)
            for y in np.arange(b + .8, a, 2.3): k.scatola((q * 28.1, y, Z - 2.0), (.3, .3, 1.3), k.v, .05)
        for y in (84, -78, -88) if q > 0 else (84, 74, -78, -88):                                       # cannoni da 127 agli angoli
            k.cil((q * 27.4, y, Z - 4), 4.4, 1.8, k.v2, r2=4.8, seg=34, bev=.15); k.anello((q * 27.4, y, Z - 2.2), 4.65, 0, k.v, 40, sq=(.4, 1.1))
            k.spingi(q * 27.4, y, Z - 2.1, -q * 78); k.cil((0, 0, 0), 2.0, .8, k.v2, seg=26); k.scatola((0, -.4, .8), (2.2, 3.0, 1.4), k.v, .35); k.tubo((0, .6, 1.6), (0, 6.6, 1.9), .52, k.sc, .4, seg=14); k.togli()
        for y in (60, 52, 34, 26, -8, -16, -34, -42, -58) if q < 0 else (60, -14, -22, -40, -48, -58): piazzola25(k, q * 28.6, y, Z - 2.0, -90 * q, 2.4, 2, .85)
    for q, y in ((-1, 43), (-1, 14), (1, -31), (-1, -25)): scialuppa(k, q * 29.4, y, Z - 3.0, 0, 7.6, 2.3, y < 20)
    # isola a dritta
    k.spingi(25.6, 26, Z)
    k.scatola((1.2, 0, -7), (10, 42, 6.6), k.v2, .6)
    k.prisma(liscia([(0, 21), (4.2, 17), (4.6, 4), (4.6, -14), (2.4, -20), (-2.4, -20), (-4.2, -14), (-4.2, 4), (-3.6, 17)], 5), 0, 4.2, k.v, .4)
    k.prisma(liscia([(0, 18.5), (3.8, 15.5), (4.0, 7), (0, 4.6), (-3.8, 7), (-3.6, 15.5)], 5), 4.2, 8.2, k.v, .4); k.anello((.1, 13.6, 6.4), 3.75, 0, k.vetro, 40, sq=(.3, .9), a0=15, a1=165)
    k.prisma(liscia([(0, 19.2), (4.4, 15.8), (4.6, 7.4), (0, 5), (-4.4, 7.4), (-4.2, 15.8)], 5), 8.2, 8.7, k.tetto, .15); k.prisma(liscia([(0, 16.0), (2.8, 14), (2.8, 9), (0, 7.6), (-2.8, 9), (-2.8, 14)], 4), 8.7, 11.0, k.v, .3)
    k.cil((0, 13.0, 11), 1.6, 1.5, k.v2, seg=22); k.tubo((-3.0, 13.0, 12.6), (3.0, 13.0, 12.6), .55, k.sc, seg=14)
    for d in ((0, 6.4), (-2.4, 2.4), (2.4, 2.4)): k.tubo((*d, 4), (0, 4.4, 14), .4, k.v2, .3)
    k.cil((0, 4.4, 14), 1.9, .5, k.v2, seg=22); k.tubo((0, 4.4, 14), (0, 4.4, 20), .3, k.sc, .16); k.scatola((0, 4.4, 17), (4.6, .35, 2.2), k.sc, .06, rot=35)
    fumaiolo_tondo(k, 0, -7.6, 4.2, 3.5, 8.4, 7.0); k.cil((0, -18.4, 4.2), 1.7, 2.0, k.v2, seg=22); mitra25(k, 0, 18.6, 4.2, 0, .9, 3)
    k.togli()
    mitra25(k, 25.6, 49.6, Z, 0, 1.2, 3); mitra25(k, 25.6, 3.4, Z, 180, 1.2, 3); [k.anello((25.6, y, Z), 2.7, 0, k.v, 36, sq=(.4, 1.2)) for y in (49.6, 3.4)]
    for q in (-1, 1): k.tubo((q * 27.2, 64, Z - 1), (q * 27.6, 40 if q < 0 else 54, Z - .4), .26, k.sc, .16)
    for x in (-11, -5.5, 5.5, 11): scialuppa(k, x, -113, 8, 0, 8, 2.5)
    # stormo pronto a poppa: la pista verso prua resta libera
    for x, y, r, tp, al in ((-9, -48, 0, 'f4f', 'aperte'), (6.5, -51.5, 0, 'f4f', 'aperte'), (-15.5, -57, 0, 'sbd', 'aperte'), (0, -61.5, 0, 'sbd', 'aperte'), (15, -62.5, 0, 'sbd', 'aperte'), (-9.5, -70, 0, 'sbd', 'aperte'), (6.8, -74, 0, 'sbd', 'aperte'),
                            (-18.5, -79.5, 0, 'tbd', 'chiuse'), (-10.6, -83, 0, 'tbd', 'chiuse'), (-2.6, -85.5, 0, 'tbd', 'chiuse'), (15.4, -84.5, 0, 'tbd', 'chiuse'), (-18.5, -93.5, 0, 'tbd', 'chiuse'), (-10.6, -96, 0, 'tbd', 'chiuse'), (6.4, -92, 0, 'tbd', 'chiuse'), (14.4, -98, 0, 'tbd', 'chiuse'),
                            (-19.6, 33, 60, 'f4f', 'chiuse'), (-19.6, 26, 60, 'f4f', 'chiuse'), (-19.6, 19, 60, 'f4f', 'chiuse')):
        aereo(k, x, y, Z, r, tp, al, 1.05, 'us')


# ---------------------------------------------------------------- torre dei boss
def torre_boss(k, morta=False):
    """torre binata pesante: corpo circa 24 x 26 unita, perno al centro, canne in su"""
    v = k.vernice('tor', '#8d999c', usura=.95, sporco=.6, ruggine=.10, strisce=.04); v2 = k.vernice('tor2', '#68757a', usura=.85, sporco=.6, ruggine=.15)
    sc = k.vernice('canna', '#4a5356', metal=.55, rough=.35, usura=.9, ruggine=.05); fe = k.vernice('scuro', '#2f3436', usura=.6, metal=.4, rough=.4); te = k.vernice('telo', '#d8d1ba', usura=0, ruggine=0, rough=.95, sporco=.6, bump=.3)
    k.cil((0, 0, 0), 11.3, 1.2, v2, seg=64, bev=.3); k.anello((0, 0, 1.0), 10.6, .35, fe, 60)
    if morta: k.spingi(.6, -.8, 0, -13, 1, 5, -7)
    C = [(-6.6, 9.6), (6.6, 9.6), (9.6, 5.2), (10.4, -2.2), (8.4, -9.6), (4.6, -12.0), (-4.6, -12.0), (-8.4, -9.6), (-10.4, -2.2), (-9.6, 5.2)]
    bm_tetto = [(x * .84, y * .86 - .3) for x, y in C]
    lofted(k, C, bm_tetto, 1.4, 6.4, v, .4)
    k.prisma([(x * .80, y * .82 - .3) for x, y in C], 6.3, 6.75, v, .2)
    # feritoie, soffietti di tela e canne
    for i, q in enumerate((-1, 1)):
        x = q * 3.7
        k.scatola((x, 7.4, 3.0), (3.4, 5.2, 4.2), fe, .4)
        if morta and i == 1:
            k.tubo((x, 7.5, 4.6), (x + 1.6, 13.4, 4.2), 1.35, sc, 1.2, bev=.1); [k.scatola((x + 1.5 + k.r.uniform(-1, 1), 13.4 + k.r.uniform(-.4, 1.2), 3.8), (.5, 2.0, .4), sc, .1, rot=k.r.uniform(-50, 50), rx=k.r.uniform(-30, 30)) for _ in range(5)]
            continue
        k.palla((x, 9.2, 4.6), (2.15, 2.3, 1.9), te, 24)
        for j in range(3): k.anello_y = None; k.tubo((x, 9.6 + j * .75, 4.6), (x, 9.95 + j * .75, 4.6), 1.98 - j * .16, te, 1.9 - j * .16, seg=26, bev=.1)
        dy = -1.5 if morta else 0
        k.tubo((x, 11, 4.6), (x, 15.4 + dy, 4.6), 1.42, sc, 1.30, seg=26, bev=.05); k.tubo((x, 15.2 + dy, 4.6), (x, 23.4 + dy, 4.6), 1.14, sc, .92, seg=26, bev=.05)
        k.tubo((x, 23.0 + dy, 4.6), (x, 24.6 + dy, 4.6), 1.16, sc, 1.2, seg=26, bev=.15); k.tubo((x, 24.5 + dy, 4.6), (x, 24.72 + dy, 4.6), .7, fe, seg=20)
        for y in (15.4, 19.2): k.tubo((x, y + dy, 4.6), (x, y + .5 + dy, 4.6), 1.4 if y < 16 else 1.2, sc, seg=26, bev=.08)
    # telemetro con le orecchie, portelli, fari
    k.tubo((-11.4, -5.6, 5.4), (11.4, -5.6, 5.4), 1.15, v2, seg=22, bev=.2)
    for q in (-1, 1):
        k.tubo((q * 11.0, -5.6, 5.4), (q * 12.4, -5.6, 5.4), 1.45, v, seg=22, bev=.25)
        k.scatola((q * 4.2, 2.2, 6.7), (3.0, 3.6, .55), v2, .2); k.scatola((q * 4.2, 2.2, 7.2), (.5, 1.8, .25), fe, .06)
        k.scatola((q * 9.3, 1.0, 2.6), (.7, 3.2, 2.0), v2, .15)
        for y in (-9.0, -7.7, -3.5): k.scatola((q * 8.6, y, 2.4), (.8, .3, 2.6), fe, .05)
    k.cil((0, -1.8, 6.7), 2.5, 1.3, v2, r2=2.2, seg=32, bev=.3); k.cil((0, -1.8, 7.95), 1.5, .35, v, seg=26, bev=.12); k.scatola((0, -.2, 7.2), (2.2, .5, .5), fe, .08)
    k.scatola((0, -8.8, 6.7), (4.6, 2.8, .6), v2, .2)
    for q in (-1.2, 0, 1.2): k.scatola((q, -8.8, 7.25), (.5, 2.0, .22), fe, .06)
    for x, y in [(sx * a, b) for sx in (-1, 1) for a, b in ((7.3, 3.6), (7.8, -.8), (7.6, -3.2), (6.4, -8.2), (3.4, -9.8), (1.6, 5.6), (6.2, 6.0))]: k.cil((x, y, 6.7), .26, .2, fe, seg=10, bev=0)
    if morta:
        k.togli(); nr = k.vernice('nero', '#0b0a09', usura=0, ruggine=0, sporco=0, brucia=0)
        for _ in range(14): k.scatola((k.r.uniform(-9, 9), k.r.uniform(-10, 8), 6.4), (k.r.uniform(.8, 3), k.r.uniform(.6, 2.2), .35), v, .1, rot=k.r.uniform(0, 180), rx=k.r.uniform(-40, 40), ry=k.r.uniform(-30, 30))


def lofted(k, basso, alto, z0, z1, mat, bev):
    bm = bmesh.new(); lo = [bm.verts.new((*p, z0)) for p in basso]; hi = [bm.verts.new((*p, z1)) for p in alto]; n = len(lo)
    bm.faces.new(hi); bm.faces.new(lo[::-1])
    for i in range(n): bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
    return k._ogg(bm, mat, bev)


def torre_morta(k):
    """la torre distrutta: tetto sfondato, una canna mozza"""
    torre_boss(k, True)


POST_T = [{'x': x, 'y': y} for x, y in TORRI_PORT]
PEZZI = {
    'carrier': (90, 250, akagi, {}, {'ss': 2}, 'Akagi, prua in su; ponte circa 51 di larghezza, 64 con le piazzole, 236 di lunghezza. Torri boss_turret nei punti turrets', {'turrets': TORRI_PORT}),
    'carrier_damaged': (90, 250, lambda k: akagi(k, True), dict(bruciato=.12), {'ss': 2}, 'stesso scafo colpito: da usare sotto il 45% di vita. fires = punti dove accendere fuoco e fumo', {'turrets': TORRI_PORT, 'fires': [(3, -31), (-7, 38), (12, 92)]}),
    'battleship': (70, 200, kirishima, {}, {'ss': 2}, 'Kirishima (classe Kongo), prua in su; scafo circa 50x188, 65 con le piazzole. boss_turret nei punti turrets', {'turrets': TORRI_CORA}),
    'battleship_damaged': (70, 200, lambda k: kirishima(k, True), dict(bruciato=.40), {'ss': 2}, 'stesso scafo colpito; fires = punti dove accendere fuoco e fumo', {'turrets': TORRI_CORA, 'fires': [(17, -28), (-16, 36), (3, 72), (0, 12)]}),
    'allied_carrier': (90, 250, yorktown, {}, {'ss': 2}, 'portaerei americana classe Yorktown, prua in su: pista libera dal centro verso prua (x tra -15 e 15, y da 40 a -108)'),
    'boss_turret': (52, 52, torre_boss, {}, {}, 'torre binata: perno al centro, corpo circa 23x26, bocche a (-3.7,-24.6) e (3.7,-24.6)', {'muzzles': [(-3.7, -24.6), (3.7, -24.6)]}),
    'boss_turret_dead': (52, 52, torre_morta, dict(bruciato=.72, deforma=.35), {}, 'torre distrutta, stesso perno'),
}
