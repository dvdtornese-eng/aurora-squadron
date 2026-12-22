"""Portaerei giapponesi degli altri livelli: Shoho, Shokaku e Zuikaku (stesse sei basi per le torri dell'Akagi).

Una sola funzione (portaerei) costruisce scafo, ponte, basi, gallerie e danni; ogni nave e' una scheda con le sue
misure e le sue funzioni per segni, sovrastrutture e aerei. Coordinate del modello: x a destra (dritta), y verso prua.
"""
import math
import numpy as np
from mezzi_boss import *

Z = 14.                                                # quota del ponte di volo: la stessa dell'Akagi, per le torri
BIANCO, ROSSO = '#ece7d8', '#b92f27'


# ---------------------------------------------------------------- pezzi comuni
def specchia(meta):
    """sagoma simmetrica del ponte dalla meta' destra [(x, y), ...] da prua a poppa"""
    return [(-meta[0][0], meta[0][1])] + meta + [(-x, y) for x, y in reversed(meta[1:])]


def cancella_estremita(t, avanti, dietro, col='#76817f'):
    """estremita' del ponte in acciaio"""
    m = np.clip(t.rett(-45, avanti, 45, 125) + t.rett(-45, -125, 45, dietro), 0, 1)
    g = rgb(col)[None, None] * (.86 + .28 * t.n(5, 3))[..., None]; t.a = t.a * (1 - m[..., None]) + g * m[..., None]
    giunti(t, [avanti, dietro], -30, 30, f=.9)


def righe(t, x, y0, y1, passo, tratto, larg=.5, forza=.95):
    """linea bianca tratteggiata"""
    us = .80 + .2 * t.n(2.2, 9)
    for y in np.arange(y0, y1, passo): t.mesci(BIANCO, t.rett(x - larg, y, x + larg, y + tratto) * us * forza)


def cavi(t, ys, x):
    for y in ys: t.mesci('#4a443a', .8 * t.rett(-x, y - .18, x, y + .18)); t.mesci('#d8d8d0', .35 * t.rett(-x, y + .18, x, y + .38))


def strisce_poppa(t, n, x0, passo, y0, y1):
    us = .84 + .16 * t.n(2.2, 11)
    for q in (-1, 1):
        for i in range(n): t.mesci(ROSSO if i % 2 else BIANCO, t.rett(q * (x0 + i * passo), y0, q * (x0 + (i + 1) * passo), y1) * us)


def kana(t, x, y, tratti, larg=1.35):
    """lettera dipinta: tratti relativi al centro"""
    us = .84 + .16 * t.n(2.2, 13)
    for l in tratti: t.mesci(BIANCO, t.linea([(x + u, y + v) for u, v in l], larg) * us)


SHI = [[(-3.6, 4.6), (-1.2, 3.2)], [(-4.4, 1.2), (-2.0, -.2)], [(-4.0, -4.4), (-.8, -3.4), (2.0, -.8), (4.0, 3.6)]]                 # シ
SU = [[(-3.6, 4.2), (2.8, 4.2), (1.4, 1.2), (-1.0, -1.8), (-4.4, -4.6)], [(.2, -.5), (4.2, -4.4)]]                                    # ス


def fumaiolo_curvo(k, x, y, r):
    """fumaiolo che esce dal fianco di dritta e piega verso il mare; x = bordo del ponte, quote rispetto al ponte"""
    k.spingi(x, y, Z)
    k.palla((-.6, 0, -1.6), (2.8, r, r * .8), k.v, 28)
    k.tubo((-1.0, 0, -1.6), (3.4, 0, -2.4), r, k.v, r * .98, seg=36, bev=.2)
    k.tubo((3.0, 0, -2.2), (5.8, 0, -5.0), r * .98, k.v, r * .92, seg=36, bev=.2)
    k.tubo((5.4, 0, -4.6), (6.4, 0, -5.6), r * 1.02, k.sc, seg=36, bev=.15)
    for u in (.4, 2.0): k.tubo((u, 0, -1.9 - u * .18), (u + .35, 0, -1.97 - u * .18), r * 1.05, k.v2, seg=36)
    k.togli()


def contraerea127(k, x, y, verso):
    """piazzola sporgente con cannone binato da 127; verso = +1 a dritta, -1 a sinistra"""
    k.cil((x, y, Z - 5), 3.8, 2.2, k.v2, r2=4.3, seg=34, bev=.15); k.anello((x, y, Z - 2.8), 4.15, 0, k.v, 40, sq=(.4, 1.1))
    k.spingi(x, y, Z - 2.7, -verso * 80)
    k.cil((0, 0, 0), 2.0, .8, k.v2, seg=26); k.scatola((0, -.4, .8), (2.9, 2.8, 1.5), k.v, .45)
    for u in (-.6, .6): k.tubo((u, .6, 1.6), (u, 5.6, 1.9), .34, k.sc, .28, seg=10)
    k.togli()


def passerella(k, q, x, a, b):
    """camminamento con ringhiera lungo il bordo, da y=a a y=b"""
    k.scatola((q * (x + 1.0), (a + b) / 2, Z - 2.4), (2.4, a - b, .5), k.v2, .12)
    for y in np.arange(b + .8, a, 2.3): k.scatola((q * (x + 2.0), y, Z - 2.2), (.3, .3, 1.3), k.v, .05)
    k.scatola((q * (x + 2.1), (a + b) / 2, Z - 1.1), (.3, a - b, .28), k.v, .06)


def basi_torri(k, rotta, scafo_x):
    """le sei piazzole tonde, identiche a quelle dell'Akagi (raggio e quota), con la mensola fino allo scafo"""
    ta = Tela(90, 250, 6, '#66716f'); ta.scala(.84 + .3 * ta.n(3, 8))
    for x, y in TORRI_PORT:
        ta.mesci('#c9c6b4', .55 * (ta.cerchio(x, -y, 11.0) - ta.cerchio(x, -y, 10.4))); ta.mesci('#3f4748', .6 * (ta.cerchio(x, -y, 7.6) - ta.cerchio(x, -y, 7.1)))
        for i in range(24):
            a = i * math.tau / 24; ta.mesci('#475051', .6 * ta.linea([(x + math.cos(a) * 7.6, -y + math.sin(a) * 7.6), (x + math.cos(a) * 11.8, -y + math.sin(a) * 11.8)], .22))
        if rotta: ta.mesci('#1a1715', .75 * sfuma(9, 3, np.hypot(ta.X - x, ta.Y + y) + 5 * ta.n(3, 5)))
    ma = k.vernice('piazz', '#7b8688', img=ta.salva('cv_piazz'), usura=.3, ruggine=.12, sporco=.7, metal=.2, rough=.5)
    for x, y in TORRI_PORT:
        q = 1 if x > 0 else -1
        k.prisma([(q * (scafo_x - 5), -y + 11), (q * 22, -y + 8), (q * 22, -y - 8), (q * (scafo_x - 5), -y - 11)], Z - 8, Z - 5.8, k.v2, .3)
        k.cil((x, -y, Z - 6), 12.2, 3.6, k.v2, r2=12.6, seg=56, bev=.2); k.cil((x, -y, Z - 2.5), 12.2, .4, ma, seg=56, bev=0)
        k.anello((x, -y, Z - 2.4), 12.35, 0, k.v, 64, sq=(.6, 2.3)); k.cil((x, -y, Z - 2.2), 6.4, .7, k.v2, seg=44, bev=.2)
        for a in range(0, 360, 30):
            rr = math.radians(a); k.scatola((x + math.cos(rr) * 12.95, -y + math.sin(rr) * 12.95, Z - 3.2), (.8, .5, 2.6), k.v2, .1, rot=a)
        for a in (90 - q * 60, 90 + q * 60, -90):
            rr = math.radians(a); k.scatola((x + math.cos(rr) * 10.6, -y + math.sin(rr) * 10.6, Z - 2.1), (1.9, 1.1, .8), k.legno_b, .12, rot=a + 90)


def ancora(k, x, y, z, rot):
    k.spingi(x, y, z, rot)
    k.tubo((0, -2.4, .3), (0, 2.2, .3), .38, k.sc, seg=10); k.anello((0, 2.7, .3), .55, .2, k.sc, 16)
    for q in (-1, 1): k.tubo((0, -2.4, .3), (q * 1.8, -1.0, .3), .36, k.sc, .2, seg=10)
    k.togli()


def detriti(k, centri, semi_x):
    car = k.vernice('carbone', '#2a2623', usura=.7, ruggine=.6)
    for _ in range(46):
        x, y = k.r.choice(centri); a = k.r.uniform(0, math.tau); d = k.r.uniform(5, 13)
        X, Y = x + math.cos(a) * d, y + math.sin(a) * d
        if abs(X) < semi_x and all(math.hypot(X - u, Y + v) > 14 for u, v in TORRI_PORT): k.scatola((X, Y, Z), (k.r.uniform(.4, 1.7), k.r.uniform(.4, 1.3), .4), car, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-25, 25))


# ---------------------------------------------------------------- la portaerei parametrica
def portaerei(k, N, rotta=False):
    base_navale(k, *N.get('grigi', (GRIGIO, GRIGIO2)))
    S = scafo(N['scafo']); punta, coda = N['scafo'][0][0], N['scafo'][-1][0]; largo = max(x for _, x in N['scafo'])
    if N.get('bulbo'):                                                   # bulbo che affiora davanti al dritto di prua
        k.palla((0, punta - 3, 1.4), (2.7, 5.6, 1.8), k.v2, 24)
    k.prisma(S, 0, 6.5, k.v2, .5, .74); k.prisma(restringi(S, .2), 6.4, 7.2, k.v, .3)
    tb = Tela(90, 250, 6, N.get('prua', '#8f8b7d')); tb.assi(1.1, 14, 4, .15, .4); tb.scala(.85 + .25 * tb.n(8, 5))
    pr = k.vernice('prua', '#8f8b7d', img=tb.salva('cv_prua'), usura=0, ruggine=0, sporco=.8)
    k.prisma(restringi(S, 1.0), 7.1, 7.5, pr, .1); N['prua_f'](k)
    hangar = k.scatola((0, -10, 7), (2 * largo - 5, 192, 4.2), k.v2, .4)
    P = specchia(N['ponte'])
    t = ponte_volo(P, 90, 250, 8, N['seme'], N['legno'], N.get('asse', 1.15), 15, 'y')
    N['dipingi'](t)
    if rotta:
        for i, (x, y, r) in enumerate(N['colpi']): fuliggine(t, x, y, r * 1.35, N['seme'] + 30 + i * 7)
        t.scala(1 - .30 * sfuma(.45, .8, t.n(20, 77)))
    m = k.vernice('ponte', N['legno'], img=t.salva('cv_ponte'), usura=0, ruggine=0, sporco=.55, rough=.78, ao=2.2)
    volo = k.prisma(P, Z - 1.1, Z, m, .12)
    tagli = [k.cil((x, -y, Z - 6), 13.1, 12, k.nero, seg=56, bev=0) for x, y in TORRI_PORT]
    if rotta:
        cr = [cratere(k, volo, x, y, r, Z) for x, y, r in N['colpi']]
        tagli += [c[0] for c in cr]; k.buca(hangar, [c[1] for c in cr])
    k.buca(volo, tagli)
    for q, x, a, b in N['passerelle']: passerella(k, q, x, a, b)
    basi_torri(k, rotta, largo)
    for q, x, y in N['cannoni']: contraerea127(k, q * x, y, q)
    for q, x, y, c in N['mitragliere']: piazzola25(k, q * x, y, Z - 2.4, -90 * q, 2.6, c)
    N['sopra'](k, rotta)
    for x, y, l in N['scialuppe']: scialuppa(k, x, y, 8, 0, l, 2.5)
    if not rotta:
        for x, y, r, tp, al in N['aerei']: aereo(k, x, y, Z, r, tp, al, 1.0)
    else:
        for x, y, r, tp in N['rottami']: aereo_rotto(k, x, y, Z, r, tp)
        detriti(k, [(x, y) for x, y, _ in N['colpi']], N['ponte'][2][0])


# ---------------------------------------------------------------- SHOHO (Mar dei Coralli)
def shoho_prua(k):
    """prora scoperta, lunga: catene, argani, ancore e paraonde"""
    prora(k, 118.5, 7.5, 9, 18, 1.15)
    for q in (-1, 1):
        ancora(k, q * 5.6, 104.5, 7.5, q * 20)
        k.scatola((q * 5.3, 96.4, 7.4), (11.4, .6, 1.7), k.v, .12, rot=-q * 25)                  # paraonde a V
        k.cil((q * 7.4, 94.5, 7.5), 1.3, .9, k.v2, seg=20, bev=.2)


def shoho_dipingi(t):
    r = np.random.default_rng(5)
    for _ in range(34):                                                                           # tavole cambiate qua e la'
        x, y = r.uniform(-18, 18), r.uniform(-105, 84); w, h = r.uniform(1.2, 4), r.uniform(4, 12)
        t.mesci('#a2865c' if r.random() < .5 else '#4f3f2e', .42 * t.rett(x, y, x + w, y + h))
    t.scala(1 - .22 * sfuma(.55, .92, t.n((10, 26), 61))); t.scala(1 - .25 * sfuma(.7, .96, t.n(5, 62)))
    cancella_estremita(t, 85, -109, '#646e6d')
    giunti(t, [62, 36, 4, -26, -62, -86], -30, 30, '#33291d', .4, .65)
    cavi(t, np.arange(-90, -30, 9.5), 17)
    ascensore(t, 0, 31, 12.5, 13); ascensore(t, 0, -43, 12, 12)
    righe(t, 0, -106, 80, 10, 5.5, .55)
    for q in (-1, 1): t.mesci(BIANCO, t.linea([(q * 5.0, 83), (q * .7, 90)], .7) * .85)            # freccia di rotta a prua
    strisce_poppa(t, 4, 7.5, 2.6, -116, -109.5)
    hinomaru(t, 0, 49, 5.4, 2, .9)                                                                # [DA VERIFICARE] misura e posto del segno


def shoho_sopra(k, rotta):
    """niente isola: solo il piccolo fumaiolo curvo, la plancetta sotto il bordo e le antenne abbattibili"""
    k.scatola((17.5, 30, Z - 8), (7, 15, 6.0), k.v2, .6); fumaiolo_curvo(k, 20.6, 30, 3.4)
    for q in (-1, 1):
        k.scatola((q * 20.6, 46, Z - 3.4), (4.4, 7, 2.2), k.v2, .4); k.cil((q * 21.6, 46, Z - 1.2), 1.3, 1.2, k.v, seg=20)
        for y in (-40, -52): k.tubo((q * 19, y, Z - 1), (q * 26, y + 1, Z - .4), .28, k.sc, .16)


SHOHO = dict(
    seme=210, legno='#80684a', asse=1.05, prua='#77786f', grigi=('#848d8e', '#6b7476'),
    scafo=[(121, .3), (114, 4.0), (104, 7.6), (90, 11.5), (68, 15), (30, 17.5), (-50, 17.5), (-86, 15.5), (-108, 12.5), (-116, 9.5), (-120.5, 5)],
    ponte=[(12.5, 92), (17.5, 87), (19.5, 72), (19.5, -92), (17.5, -112), (13.5, -116.5)],
    prua_f=shoho_prua, dipingi=shoho_dipingi, sopra=shoho_sopra,
    passerelle=[(q, 19.0, a, b) for q in (-1, 1) for a, b in ((56, 40), (21, 2), (-27, -55), (-85, -100))],
    cannoni=[(q, 23.0, y) for q in (-1, 1) for y in (10, -34)],
    mitragliere=[(q, 22.4, y, 2) for q in (-1, 1) for y in (-92, -99)] + [(-1, 22.4, 53, 2)],
    scialuppe=[(-6, -115, 8.5), (0, -115.5, 8.5), (6, -115, 8.5)],
    aerei=[(0, 3, 0, 'zero', 'aperte'), (6.4, -48, -16, 'zero', 'aperte'), (0, -61, 0, 'zero', 'aperte'), (0, -73.5, 0, 'zero', 'aperte'),
           (-6.6, -92, 0, 'kate', 'chiuse'), (2.4, -96, 0, 'kate', 'chiuse'), (11.2, -92, 0, 'kate', 'chiuse'), (-13.6, -37, 20, 'zero', 'aperte')],
    rottami=[(-12, -38, 110, 'zero'), (5, -100, 30, 'kate'), (-3, 5, -40, 'zero')],
    colpi=[(2, 17, 5.2), (-6, -68, 5.0), (7, -94, 4.6), (-4, 45, 4.0)])


# ---------------------------------------------------------------- classe SHOKAKU
def shokaku_prua(k):
    prora(k, 114, 7.5, 9, 13.5, 1.05)
    for q in (-1, 1): ancora(k, q * 6.0, 102, 7.5, q * 24)


def shokaku_base(t, ascensori=(46, 16, -44)):
    """segni comuni alle due gemelle"""
    cancella_estremita(t, 90, -103)
    giunti(t, [70, 40, 8, -24, -58, -84], -30, 30, '#4b4436', .4, .55)
    cavi(t, np.arange(-86, -30, 8), 22)
    for y in ascensori: ascensore(t, 0, y, 13.5, 13.5)
    us = .80 + .2 * t.n(2.2, 9)
    for q in (-1, 1): t.mesci(BIANCO, t.linea([(q * 8.6, 88), (q * 8.6, -102)], .8) * us * .92)
    righe(t, 0, -100, 72, 9, 5.4)
    strisce_poppa(t, 5, 9.0, 1.9, -112, -103.6)


def isola(k):
    """isola compatta a dritta: tuga, plancia vetrata, telemetro e albero a tripode"""
    k.spingi(26.4, 40, Z, 0, 1.12)
    k.scatola((-.4, 0, -7), (7, 24, 6.6), k.v2, .6)
    k.prisma([(-3.6, 9), (-1.8, 12), (1.8, 12), (3.6, 9), (3.6, -9), (2.2, -11), (-2.2, -11), (-3.6, -9)], 0, 4.0, k.v, .45)
    k.prisma([(-3.2, 8), (-1.6, 10.6), (1.6, 10.6), (3.2, 8), (3.2, -1), (-3.2, -1)], 4.0, 7.4, k.v, .35)
    k.scatola((0, 4.6, 5.3), (6.6, 10.6, 1.1), k.vetro, .1)
    k.prisma([(-3.8, 8.4), (-1.8, 11.4), (1.8, 11.4), (3.8, 8.4), (3.8, -1.6), (-3.8, -1.6)], 7.4, 8.0, k.tetto, .15)
    k.cil((0, 6.4, 8), 1.6, 1.3, k.v2, seg=24); k.tubo((-3.2, 6.4, 9.6), (3.2, 6.4, 9.6), .6, k.sc, seg=14)
    k.cil((0, 1.4, 8), 1.2, 1.6, k.v, seg=20)
    k.scatola((0, -6.4, 4), (5, 5, .8), k.tetto, .25); k.cil((0, -6.6, 4.8), 1.5, 1.2, k.v2, seg=22); mitra25(k, 0, -6.6, 6.0, -60, .75)
    for d in ((0, -1), (-2.2, -4), (2.2, -4)): k.tubo((*d, 4), (0, -2.6, 14), .34, k.v2, .24)
    k.tubo((0, -2.6, 14), (0, -2.6, 19), .26, k.sc, .14); k.tubo((-3.4, -2.6, 15), (3.4, -2.6, 15), .17, k.sc, seg=8)
    k.togli()


def gemella_sopra(k, rotta):
    isola(k)
    k.scatola((22.6, 17, Z - 8), (7, 23, 5.6), k.v2, .6)
    for y in (22.6, 12): fumaiolo_curvo(k, 26.0, y, 4.3)
    for q in (-1, 1):
        for y in (-37, -50): k.tubo((q * 24, y, Z - 1), (q * 31, y + 1.5, Z - .4), .28, k.sc, .16)


GEMELLE = dict(
    bulbo=True, prua_f=shokaku_prua, sopra=gemella_sopra,
    scafo=[(117.5, .25), (110, 3.6), (101, 7.8), (90, 12.2), (70, 17), (36, 22), (-40, 22.5), (-80, 20), (-104, 15.5), (-113, 10.5), (-118, 5)],
    ponte=[(8, 97), (13.5, 94.5), (19.5, 85), (24, 66), (25.5, 40), (25.5, -70), (23.5, -96), (19.5, -110), (15, -113)],
    cannoni=[(-1, 28.2, y) for y in (50, 40, -33, -45)] + [(1, 28.2, y) for y in (-33, -45, -90, -97)],
    scialuppe=[(x, -113, 8.5) for x in (-10, -4, 4, 10)])


def shokaku_dipingi(t):
    shokaku_base(t)
    hinomaru(t, 0, 76, 6.4, 2, 1.0)
    kana(t, -17, -94, SHI)


SHOKAKU = dict(
    GEMELLE, seme=320, legno='#cda873', dipingi=shokaku_dipingi,
    passerelle=[(q, 25.0, a, b) for q in (-1, 1) for a, b in ((57, 2), (-27, -55))] + [(-1, 23.6, -84, -100)],
    mitragliere=[(-1, 28.4, y, 3) for y in (18, 10, -88, -96)] + [(-1, 27.6, 27, 2), (1, 28.4, -52, 3)],
    aerei=[(-13.8, 40, 24, 'zero', 'aperte'), (-13.5, 9, 18, 'zero', 'aperte'), (-13.8, -36, 14, 'val', 'aperte'), (13.8, -34, -14, 'val', 'aperte'),
           (0, -58, 0, 'val', 'aperte'), (0, -72, 0, 'val', 'aperte'), (-6, -89, 0, 'kate', 'chiuse'), (4, -88, 0, 'kate', 'chiuse'),
           (14.6, -92, 0, 'kate', 'chiuse'), (-4, -101, 0, 'kate', 'chiuse'), (8, -101, 0, 'kate', 'chiuse')],
    rottami=[(-13.5, 36, 60, 'zero'), (13.8, -44, 48, 'val'), (-12, -50, 100, 'val'), (-9, -100, 12, 'kate')],
    colpi=[(-4, 30, 6.4), (6, -40, 5.8), (-1, -84, 6.0), (1, 2, 3.6)])


def zuikaku_dipingi(t):
    """mimetismo a grandi strisce irregolari verde/grigio sul legno. [DA VERIFICARE] documentato dal 1944, non per l'ottobre 1942"""
    lum = t.a.mean(-1, keepdims=True); lum = lum / lum.mean()                                     # le assi restano leggibili sotto la vernice
    fase = (t.Y - .85 * t.X + 17 * t.n(30, 81) + 4 * t.n(7, 82)) / 62 % 1
    for col, a, b in (('#43583a', .0, .34), ('#7d8b8a', .50, .76)):
        m = (sfuma(a - .004, a + .004, fase) * (1 - sfuma(b - .004, b + .004, fase)))[..., None] * .94
        t.a = np.clip(t.a * (1 - m) + rgb(col)[None, None] * lum * m, 0, 1)
    shokaku_base(t)
    hinomaru(t, 0, 76, 6.6, 2, 2.3)
    kana(t, -16.5, -94, SU)


def zuikaku_sopra(k, rotta):
    for n, c in (('zero', '#35492c'), ('val', '#3d5233'), ('kate', '#2f4228')):                   # stesso nome di aereo(): ne cambia la tinta
        k.vernice('aer_' + n + 'jp', c, usura=.5, ruggine=0, sporco=.35, rough=.45)
    gemella_sopra(k, rotta)


ZUIKAKU = dict(
    GEMELLE, seme=430, legno='#b39a70', dipingi=zuikaku_dipingi, sopra=zuikaku_sopra,
    passerelle=[(q, 25.0, a, b) for q in (-1, 1) for a, b in ((57, 2), (-27, -55))] + [(1, 23.6, -84, -100)],
    mitragliere=[(1, 28.4, y, 3) for y in (-55, -103)] + [(-1, 28.4, y, 3) for y in (27, 18, 10, -52, -90)],
    # stormo schierato diverso: caccia in coppia a meta' nave, bombardieri a spina di pesce a poppa
    aerei=[(-13.8, 45, -30, 'kate', 'chiuse'), (-13.8, 33, -30, 'kate', 'chiuse'), (-13.8, 21, -30, 'kate', 'chiuse'),
           (-6.6, -36, 0, 'zero', 'aperte'), (6.6, -36, 0, 'zero', 'aperte'), (0, -49, 0, 'zero', 'aperte'),
           (-14, -90, -34, 'val', 'aperte'), (13.5, -90, 34, 'val', 'aperte'), (0, -82, 0, 'val', 'aperte'), (0, -100, 0, 'val', 'aperte')],
    rottami=[(-14, 40, -30, 'kate'), (12, -46, 70, 'zero'), (-13, -88, 130, 'val'), (8, -98, 20, 'val')],
    colpi=[(3, 45, 5.8), (-7, -38, 6.4), (6, -76, 5.6), (-3, -100, 4.4)])


# ---------------------------------------------------------------- voci
def voci(nome, N, nota):
    fuochi = [(x, -y) for x, y, _ in N['colpi'][:3]]
    return {
        nome: (90, 250, lambda k: portaerei(k, N), {}, {'ss': 2}, nota, {'turrets': TORRI_PORT}),
        nome + '_damaged': (90, 250, lambda k: portaerei(k, N, True), dict(bruciato=.12), {'ss': 2},
                            'stesso scafo colpito: da usare sotto il 45% di vita. fires = punti dove accendere fuoco e fumo', {'turrets': TORRI_PORT, 'fires': fuochi}),
    }


PEZZI = {
    **voci('carrier_shoho', SHOHO, 'Shoho (Mar dei Coralli, maggio 1942), prua in su: portaerei leggera senza isola, ponte stretto e prora scoperta. Torri boss_turret nei punti turrets'),
    **voci('carrier_shokaku', SHOKAKU, 'Shokaku (Salomone orientali, agosto 1942), prua in su: isola e due fumaioli a dritta, ponte chiaro. Torri boss_turret nei punti turrets'),
    **voci('carrier_zuikaku', ZUIKAKU, 'Zuikaku (Santa Cruz, ottobre 1942), prua in su: gemella della Shokaku con ponte mimetizzato. Torri boss_turret nei punti turrets'),
}
