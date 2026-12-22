"""Mezzi di terra: Ha-Go, Chi-Ha, camion Type 94, postazione contraerea, treno blindato (e i loro relitti)."""
import math
import numpy as np
from mezzi_kit import *

GIALLO, VERDE, BRUNO, CACHI = '#cfb257', '#5a6c3d', '#70513a', '#b09c62'
POLVERE = '#8d7a58'
# mimetiche dei carri per teatro: grigio-verde freddo al nord, verde scuro e bruno nella giungla
TEATRI = {
    'nord': dict(CACHI='#748478', VERDE='#405247', BRUNO='#505a60', GIALLO='#96a198', POLVERE='#9aa3a6'),
    'giungla': dict(CACHI='#73774e', VERDE='#344a2b', BRUNO='#5c432d', GIALLO='#958a54', POLVERE='#6f5c3e'),
}


def mimetica(w, h, seme, base=None, macchia=7.5, righe=True, ppu=12, giallo=None, soglia=.56):
    """mimetica dell'esercito giapponese: macchie verdi e brune su cachi, divise da nastri gialli"""
    base, giallo = base or CACHI, giallo or GIALLO
    t = Tela(w, h, ppu, base)
    a, b = t.n(macchia, seme, 2), t.n(macchia, seme + 5, 2)
    m = 1.2 / ppu / macchia * 2
    t.mesci(VERDE, sfuma(soglia - m, soglia + m, a)); t.mesci(BRUNO, sfuma(.66 - m, .66 + m, b) * sfuma(soglia + .04, soglia - .02, a))
    if righe:
        g = np.minimum(np.abs(a - soglia), 9); t.mesci(giallo, sfuma(.040, .020, g))
    t.scala(.90 + .2 * t.n(1.2, seme + 9))
    t.mesci(POLVERE, .35 * sfuma(.55, .9, t.n(5, seme + 11)))       # polvere
    return t


def cingolo(k, x, y0, y1, larg, passo=1.25, z=0, h=3.0):
    gomma = k.vernice('cing', '#4c4842', rough=.5, metal=.55, usura=.9, ruggine=.35, var=.1)
    scuro = k.vernice('cing_sotto', '#1f1d1b', usura=0, ruggine=.2)
    k.scatola((x, (y0 + y1) / 2, z), (larg * .86, (y1 - y0) - .8, h - .35), scuro, .5)
    n = int((y1 - y0) / passo)
    for i in range(n):
        y = y0 + (i + .5) * (y1 - y0) / n; e = min(i, n - 1 - i)
        dz = {0: -1.1, 1: -.3}.get(e, 0)
        k.scatola((x, y, z + h - .75 + dz), (larg, passo * .70, .75), gomma, .14)
        k.scatola((x, y, z + h - .1 + dz), (larg * .30, passo * .42, .32), gomma, .08)


def feritoie(k, x, y, z, w, l, n, mat, verso='x'):
    for i in range(n):
        q = (i + .5) / n - .5
        if verso == 'x': k.scatola((x, y + q * l, z), (w, l / n * .55, .35), mat, .08, rx=18)
        else: k.scatola((x + q * w, y, z), (w / n * .55, l, .35), mat, .08)


def bulloni(k, pts, z, mat, r=.17):
    for x, y in pts: k.cil((x, y, z), r, .16, mat, seg=8, bev=0)


def hago(k, ombra=True):
    """Type 95 Ha-Go, scafo: 16 x 24 unita"""
    f = mimetica(k.w, k.h, 21).salva('mim_hago')
    v = k.vernice('camo', CACHI, img=f, usura=.65, sporco=.7, ruggine=.10)
    sc = k.vernice('scuro', '#2b2c27', usura=.5); fe = k.vernice('ferro', '#5c5a52', metal=.5, rough=.45, usura=.8, ruggine=.3)
    for q in (-1, 1): cingolo(k, q * 6.35, -11.6, 11.8, 3.2)
    k.scatola((0, -.3, .8), (10.4, 20.6, 3.0), v, .5)                                    # vasca
    k.prisma([(-5.0, 9.8), (5.0, 9.8), (5.4, 6.0), (7.3, 4.2), (7.3, -5.2), (5.6, -7.2), (5.2, -10.6), (-5.2, -10.6), (-5.6, -7.2), (-7.3, -5.2), (-7.3, 4.2), (-5.4, 6.0)], 3.0, 4.6, v, .55)
    k.scatola((0, 8.6, 1.6), (9.6, 4.6, 2.0), v, .4, rx=-24)                             # piastra frontale
    k.scatola((0, 10.9, 1.2), (9.2, 1.4, 1.5), v, .5)
    k.scatola((-2.6, 5.7, 4.2), (4.0, 3.4, 1.7), v, .55, cima=.82)                         # gobba mitragliere
    k.tubo((-2.6, 7.2, 5.2), (-2.6, 9.6, 5.0), .36, sc, .28); k.palla((-2.6, 7.3, 5.2), .75, fe, 12)
    k.scatola((2.5, 5.9, 4.2), (3.5, 2.6, 1.3), v, .4, cima=.85); k.scatola((2.5, 7.15, 4.7), (2.3, .3, .45), sc, .05)
    k.scatola((1.6, -8.0, 4.5), (5.2, 3.8, .5), v, .2); feritoie(k, 1.6, -8.0, 4.9, 4.4, 3.2, 5, sc)   # griglie motore
    k.scatola((-3.2, -8.1, 4.5), (2.8, 3.2, .45), v, .18); k.scatola((-3.2, -8.1, 4.9), (.9, .3, .25), fe, .05)
    k.tubo((6.6, -4.6, 4.8), (6.6, -9.4, 4.8), .78, k.vernice('marm', '#75533b', ruggine=.7, usura=.3), .7, bev=.1)    # marmitta
    k.tubo((-6.4, 3.0, 5.0), (-6.4, -3.6, 5.0), .22, k.vernice('legno', '#8a6a43', ruggine=0)); k.scatola((-6.4, 3.2, 4.7), (.9, 1.3, .3), fe, .08)   # pala
    for q in (-1, 1):
        k.palla((q * 4.1, 10.2, 3.2), (.75, .6, .6), k.vernice('faro', '#cfd6d2', rough=.15, usura=0, ruggine=0), 12)
        bulloni(k, [(q * 6.7, y) for y in np.arange(-4.4, 4.0, 1.6)], 4.55, fe)
    bulloni(k, [(x, 9.0) for x in (-4, -2, 0, 2, 4)], 3.55, fe)
    k.anello((-.6, -1.2, 4.55), 4.6, .28, sc, 40)
    if ombra: k.solo_ombra(k.cil((-.6, -1.2, 4.8), 4.6, 2.6, sc))


def torretta_hago(k):
    """torretta: il perno e l'origine"""
    f = mimetica(k.w, k.h, 48, macchia=6.5).salva('mim_hago_t')
    v = k.vernice('camo', CACHI, img=f, usura=.75, sporco=.6, ruggine=.08)
    sc = k.vernice('scuro', '#34352f', usura=.7, metal=.4, rough=.4); fe = k.vernice('ferro', '#5c5a52', metal=.5, rough=.45, usura=.8)
    k.cil((0, 0, 0), 4.7, .5, sc, seg=40)
    k.cil((0, 0, .4), 4.75, 3.0, v, r2=4.2, seg=40, bev=.45, sy=1.03)
    k.scatola((0, 3.9, .7), (3.6, 1.9, 2.3), v, .4)                                       # scudo
    k.tubo((0, 4.4, 1.9), (0, 7.2, 1.9), .72, v, .64); k.tubo((0, 7, 1.9), (0, 12.6, 1.9), .46, sc, .40, bev=.05); k.tubo((0, 12.2, 1.9), (0, 13.2, 1.9), .60, sc, bev=.08)
    k.cil((-1.0, -.7, 3.3), 2.25, 1.0, v, r2=2.05, seg=28, bev=.3); k.cil((-1.0, -.7, 4.25), 1.7, .3, v, seg=28, bev=.12)
    k.scatola((-1.0, -.7, 4.5), (.18, 3.2, .18), sc, .04); k.scatola((-1.0, .7, 4.4), (1.0, .4, .5), fe, .08)
    k.cil((2.1, 1.0, 3.35), .55, .55, fe, seg=14)
    k.tubo((2.6, -3.2, 2.0), (4.4, -6.2, 2.0), .3, sc, .24); k.palla((2.6, -3.2, 2), .7, fe, 12)       # mitragliatrice posteriore
    bulloni(k, [(math.cos(a) * 3.75, math.sin(a) * 3.75) for a in np.arange(0, 6.2, .52)], 3.35, fe, .16)


def chiha(k):
    """Type 97 Chi-Ha, scafo: 20 x 30 unita, col telo di riconoscimento sul motore"""
    t = mimetica(k.w, k.h, 77, macchia=9, soglia=.64)
    f = t.salva('mim_chiha')
    v = k.vernice('camo', CACHI, img=f, usura=.65, sporco=.7, ruggine=.10)
    sc = k.vernice('scuro', '#2b2c27', usura=.5); fe = k.vernice('ferro', '#5c5a52', metal=.5, rough=.45, usura=.8, ruggine=.3)
    for q in (-1, 1): cingolo(k, q * 8.0, -14.6, 14.8, 3.9, 1.45, h=3.3)
    k.scatola((0, -.2, .8), (13.0, 26.6, 3.2), v, .5)
    k.prisma([(-6.0, 11.4), (6.0, 11.4), (6.3, 7.4), (9.4, 6.2), (9.4, -9.4), (6.6, -11.0), (6.2, -13.4), (-6.2, -13.4), (-6.6, -11.0), (-9.4, -9.4), (-9.4, 6.2), (-6.3, 7.4)], 3.3, 4.9, v, .5)
    k.scatola((0, 11.6, 1.8), (12.0, 5.4, 2.0), v, .4, rx=-22); k.scatola((0, 13.9, 1.4), (11.4, 1.5, 1.7), v, .55)
    k.scatola((2.9, 7.2, 4.6), (5.0, 3.6, 1.7), v, .55, cima=.84); k.scatola((2.9, 8.95, 5.1), (3.2, .3, .5), sc, .05)
    k.palla((-3.3, 8.2, 5.3), 1.0, fe, 14); k.tubo((-3.3, 8.6, 5.3), (-3.3, 11.4, 5.2), .4, sc, .3); k.scatola((-3.3, 6.8, 4.6), (3.6, 2.8, 1.4), v, .45, cima=.85)
    k.scatola((0, -9.6, 4.8), (9.0, 6.0, .55), v, .2)
    for q in (-1, 1):
        feritoie(k, q * 2.7, -9.6, 5.25, 3.4, 5.0, 7, sc)
        k.tubo((q * 8.4, -5.6, 5.2), (q * 8.4, -11.2, 5.0), .9, k.vernice('marm', '#75533b', ruggine=.7, usura=.3), .8, bev=.1)
        k.palla((q * 5.0, 12.8, 3.6), (.85, .7, .7), k.vernice('faro', '#cfd6d2', rough=.15, usura=0, ruggine=0), 12)
        bulloni(k, [(q * 8.8, y) for y in np.arange(-2.6, 6, 1.7)], 4.85, fe, .19)
    k.tubo((-8.2, 4.4, 5.3), (-8.2, -3.4, 5.3), .25, k.vernice('legno', '#8a6a43', ruggine=0)); k.scatola((8.2, 1.6, 4.85), (1.5, 3.8, 1.0), v, .25)
    k.anello((.4, .6, 4.85), 6.0, .3, sc, 44)
    k.solo_ombra(k.cil((.4, .2, 5.0), 5.9, 3.0, sc, sy=1.12))


def torretta_chiha(k):
    f = mimetica(k.w, k.h, 90, macchia=7.5).salva('mim_chiha_t')
    v = k.vernice('camo', CACHI, img=f, usura=.75, sporco=.6, ruggine=.08)
    sc = k.vernice('scuro', '#34352f', usura=.7, metal=.4, rough=.4); fe = k.vernice('ferro', '#6a675d', metal=.5, rough=.45, usura=.9)
    k.cil((0, 0, 0), 6.0, .5, sc, seg=44)
    k.prisma(liscia([(-4.4, 4.6), (0, 5.4), (4.4, 4.6), (6.0, .8), (5.2, -4.2), (3.0, -7.6), (-3.0, -7.6), (-5.2, -4.2), (-6.0, .8)], 5), .4, 3.6, v, .55)
    k.scatola((.6, 5.3, .8), (4.4, 2.2, 2.4), v, .45)
    k.tubo((.6, 6.2, 2.1), (.6, 9.2, 2.1), .85, v, .78); k.tubo((.6, 9, 2.1), (.6, 16.4, 2.1), .55, sc, .46, bev=.05); k.tubo((.6, 15.9, 2.1), (.6, 17.3, 2.1), .78, sc, bev=.1)
    k.cil((-1.9, -1.2, 3.5), 2.7, 1.1, v, r2=2.45, seg=30, bev=.3)
    for q in (-1, 1): k.scatola((-1.9 + q * 1.0, -1.2, 4.55), (1.8, 3.4, .28), v, .1)
    k.scatola((2.6, -.6, 3.5), (2.2, 2.6, .35), v, .12); k.cil((2.7, 2.2, 3.5), .6, .6, fe, seg=14)
    # antenna a ringhiera: la firma del Chi-Ha
    k.anello((0, -1.2, 5.3), 6.1, .26, fe, 60, a0=-62, a1=242)
    for a in (-50, -5, 40, 90, 140, 185, 230):
        r = math.radians(a); k.tubo((math.cos(r) * 5.2, -1.2 + math.sin(r) * 5.2, 3.2), (math.cos(r) * 6.1, -1.2 + math.sin(r) * 6.1, 5.3), .17, fe, seg=8)
    k.tubo((-2.2, -7.2, 2.2), (-3.0, -10.2, 2.2), .33, sc, .26); k.palla((-2.2, -7.2, 2.2), .8, fe, 12)
    k.scatola((2.2, -5.4, 3.5), (3.4, 2.6, .9), v, .3)


def telone(k, x0, x1, y0, y1, z, alt, mat, archi=6, ondul=.5, sbraco=.55):
    """telo cerato teso su centine: colmo tondo, cedimenti fra un arco e l'altro"""
    nx, ny = 26, 64; bm = bmesh.new(); g = []
    from mathutils import noise as nz
    for j in range(ny + 1):
        v = j / ny; r = []
        cad = abs(math.sin(v * math.pi * archi)) ** .7
        for i in range(nx + 1):
            u = i / nx * 2 - 1
            hh = alt * (1 - abs(u) ** 3.2)
            hh -= sbraco * cad * (1 - abs(u) ** 2) + ondul * .35 * nz.noise(Vector((u * 2.4, v * 11, 3))) * (1 - u * u * .5)
            fine = min(1, min(v, 1 - v) * 14); hh *= .55 + .45 * fine ** .5
            r.append(bm.verts.new((x0 + (x1 - x0) * (u + 1) / 2 * 1.0 + 0, y0 + (y1 - y0) * v, z + max(0, hh))))
        g.append(r)
    for j in range(ny):
        for i in range(nx): bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    for giro in ([g[0][i] for i in range(nx + 1)], [g[ny][i] for i in range(nx + 1)][::-1], [g[j][0] for j in range(ny + 1)][::-1], [g[j][nx] for j in range(ny + 1)]):
        bas = [bm.verts.new((q.co.x, q.co.y, z - 2.6)) for q in giro]
        for i in range(len(giro) - 1): bm.faces.new((giro[i + 1], giro[i], bas[i], bas[i + 1]))
    return k._ogg(bm, mat, ang=60)


def camion(k, relitto=False, carico='telo'):
    """Type 94 a sei ruote: 12 x 24 unita. Carico: telo (con la bandiera di riconoscimento), botte o aperto"""
    t = Tela(k.w, k.h, 12, '#a3966a')
    t.scala(.86 + .28 * t.n(3.5, 5)); t.scala(1 - .25 * sfuma(.55, .85, t.n((.8, 7), 8)))
    for x0 in (-1,):                                                                 # hinomaru dipinto sul telo
        t.mesci('#e9e4d6', t.rett(-3.3, -6.6, 3.3, -1.8) * (.82 + .18 * t.n(1.5, 3))); t.mesci('#b4302a', t.cerchio(0, -4.2, 1.75) * (.85 + .15 * t.n(1.5, 4)))
    ft = t.salva('telo')
    f = mimetica(k.w, k.h, 33, base='#8c8354', macchia=8, righe=False).salva('mim_camion')
    v = k.vernice('vern', '#7c7a4c', usura=.7, sporco=.6, ruggine=.15); te = k.vernice('telo', '#a3966a', img=ft, usura=0, ruggine=0, sporco=.6, rough=.9, bump=.25)
    sc = k.vernice('scuro', '#282823', usura=.4); go = k.vernice('gomma', '#2c2a28', usura=.35, ruggine=0, rough=.85); fe = k.vernice('ferro', '#66645a', metal=.5, rough=.45, usura=.8, ruggine=.3)
    ve = k.vernice('vetro', '#3c5a66', rough=.08, metal=.4, usura=0, ruggine=0, sporco=.2)
    for y in (7.4, -3.4, -8.4):                                                        # ruote
        for q in (-1, 1):
            if relitto and (y, q) in ((7.4, 1), (-8.4, -1)): continue
            k.tubo((q * 4.6, y, 1.7), (q * 6.0, y, 1.7), 1.75, go, seg=24, bev=.3)
    k.scatola((0, -.5, 1.4), (5, 22, 1.0), sc, .2)
    k.prisma([(-2.0, 11.0), (2.0, 11.0), (2.7, 9.8), (3.0, 5.2), (-3.0, 5.2), (-2.7, 9.8)], 1.8, 4.9, v, .7)     # cofano
    k.scatola((0, 11.1, 1.6), (3.6, .6, 2.7), fe, .15); k.scatola((0, 8.0, 4.85), (.3, 5.0, .22), fe, .06)
    for q in (-1, 1):
        feritoie(k, q * 2.75, 7.6, 3.7, .7, 3.6, 6, sc)
        k.prisma([(q * 2.6, 9.6), (q * 5.6, 9.2), (q * 6.0, 7.0), (q * 5.8, 4.6), (q * 2.8, 4.6)], 2.5, 3.6, v, .5)      # parafanghi
        k.palla((q * 3.4, 10.6, 3.5), (.75, .6, .7), k.vernice('faro', '#d6dcd6', rough=.12, usura=0, ruggine=0), 14)
    k.scatola((0, 11.75, 1.4), (9.6, .9, 1.0), fe, .2)
    for q in (-1, 1): k.scatola((q * 2.2, 11.0, 1.3), (.7, 2.0, .7), fe, .1)
    k.scatola((0, 3.3, 2.0), (9.4, 4.6, 3.0), v, .4)
    k.scatola((0, 5.2, 4.8), (8.2, .5, 1.8), ve, .06, rx=-28); k.scatola((0, 5.35, 4.7), (8.8, .35, .3), v, .08)
    if not relitto:
        k.scatola((0, 2.6, 5.2), (9.2, 4.4, 1.9), v, .7, cima=.9)
        k.scatola((0, 2.6, 7.0), (6.8, 3.2, .3), te if carico == 'telo' else v, .15)
    else:
        k.scatola((0, 1.2, 4.6), (9.0, .6, 2.0), v, .15); k.scatola((-2, 2.8, 4.6), (2.4, 2.0, .8), sc, .3); k.scatola((2, 2.8, 4.6), (2.4, 2.0, .8), sc, .3)
    k.scatola((0, -5.5, 2.6), (11.0, 13.0, 1.6), k.vernice('legno', '#7d6847', ruggine=0, usura=.4), .2)
    if carico != 'telo':
        (cisterna if carico == 'botte' else cassone)(k, relitto, v, fe, sc)
    elif not relitto:
        telone(k, -5.6, 5.6, -12.0, .6, 5.2, 4.6, te, 5, .8, 1.5)
        for y in np.linspace(-11.8, .4, 6): k.scatola((0, y, 5.2), (11.6, .28, .6), k.vernice('corda', '#d3c69a', usura=0, ruggine=0), .06)
    else:
        le = k.vernice('legno', '#7d6847')
        for i in range(9): k.scatola((-4.8 + i * 1.2, -5.5 + k.r.uniform(-.5, .5), 4.1), (1.0, 12.2 - k.r.uniform(0, 3), .3), le, .06, rot=k.r.uniform(-2, 2))
        for y in (-11.4, -7.2, -3.2, .2): 
            k.anello((0, y, 4.2), 5.2, .24, fe, 40, a0=0, a1=180) if False else k.tubo((-5.2, y + k.r.uniform(-.8, .8), 6.4), (5.2, y + k.r.uniform(-1.4, 1.4), 6.8), .26, fe, seg=8)
        telone(k, -5.6, -.6, -12.0, -7.0, 5.0, 1.8, te, 2, 1.5); [k.scatola((k.r.uniform(-3.5, 3.5), k.r.uniform(-9, -1), 4.3), (2.4, 1.8, 1.5), le, .15, rot=k.r.uniform(0, 90)) for _ in range(4)]


def cisterna(k, relitto, v, fe, sc):
    """autocisterna: botte d\'alluminio sporco con fasce, boccaporti e tubo di scarico"""
    al = k.vernice('botte', '#9aa29c', metal=.35, rough=.42, usura=.8, sporco=.65, ruggine=.3, strisce=.08)
    ro = k.vernice('fascia', '#9c3b30', usura=.8, ruggine=.3)
    k.tubo((0, -11.2, 6.3), (0, .2, 6.3), 4.5, al, seg=40, bev=1.3)
    for y in (-9.0, -5.6, -2.2): k.tubo((0, y, 6.3), (0, y + .55, 6.3), 4.68, fe, seg=40)
    k.tubo((0, -.9, 6.3), (0, -.2, 6.3), 4.62, ro, seg=40)
    k.scatola((0, -5.4, 10.6), (1.9, 9.8, .35), sc, .1)                               # passerella
    for y in (-7.4, -3.6): k.cil((0, y, 10.7), 1.45, .7, al, seg=22, bev=.2); k.cil((0, y, 11.4), .55, .3, sc, seg=12)
    for q in (-1, 1): k.tubo((q * 5.0, -10.6, 4.4), (q * 5.0, -.4, 4.4), .42, sc)
    if relitto:
        buco_nero(k, .3, -5.6, 10.9, 3.0, 3.6)


def cassone(k, relitto, v, fe, sc):
    """cassone scoperto: sponde di legno, fusti dietro la cabina e fanti seduti in coda"""
    le = k.vernice('sponda', '#8a724c', ruggine=0, usura=.7, sporco=.6)
    for q in (-1, 1): k.scatola((q * 5.35, -5.5, 4.0), (.6, 13.0, 2.0), le, .12)
    for y in (.75, -11.8): k.scatola((0, y, 4.0), (11.2, .6, 2.0), le, .12)
    for i in range(10): k.scatola((-4.7 + i * 1.045, -5.5, 4.15), (.16, 12.4, .12), sc, .02)
    ro = k.vernice('fusto', '#8c3f31', usura=.8, ruggine=.35); vr = k.vernice('fusto2', '#5f7048', usura=.8, ruggine=.3)
    for i, (x, y) in enumerate(((-3.2, -1.4), (0, -1.3), (3.2, -1.5), (-1.7, -4.3), (1.6, -4.2))):
        if relitto and i in (1, 3): continue
        m = ro if i in (0, 4) else vr
        k.cil((x, y, 4.2), 1.5, 3.0, m, seg=24, bev=.15); k.anello((x, y, 7.2), 1.3, .16, m, 24); k.cil((x + .6, y + .45, 7.2), .32, .18, fe, seg=10)
    if not relitto:
        di = k.vernice('divisa', '#a58d58', usura=0, ruggine=0, sporco=.5, rough=.9); el = k.vernice('elmo', '#5f6540', usura=.5, ruggine=0); pe = k.vernice('pelle', '#c89468', usura=0, ruggine=0)
        for q in (-1, 1):
            for y in (-7.0, -9.8): k.uomo(q * 2.9, y, 4.6, q * 90 + k.r.uniform(-12, 12), di, el, pe, 1.15)
        for q in (-1, 1): k.tubo((q * .5, -11.0, 5.6), (q * 1.3, -6.4, 6.0), .2, sc, seg=8)      # fucili appoggiati
    else:
        buco_nero(k, .4, -8.0, 4.4, 3.2, 2.8)


SACCHI = ('#b7a67c', '#a99a70', '#c2b28a', '#9d9069')


def piazzola(k, relitto=False):
    """postazione contraerea: anello di sacchi, tavolato, casse di munizioni. Il perno del pezzo e al centro"""
    ms = [k.vernice(f'sacco{i}', c, usura=0, ruggine=0, sporco=.75, rough=.95, var=.12, bump=.5, scala=1.2) for i, c in enumerate(SACCHI)]
    t = Tela(k.w, k.h, 12, '#8b7a58'); t.assi(1.55, 9, 3, .2, .5); t.scala(.8 + .35 * t.n(4, 7))
    t.mesci('#a08e66', .65 * sfuma(.5, .75, t.n(6, 8)))
    if relitto:
        d = np.hypot(t.X + 1, t.Y - 1) + 5 * (t.n(4, 9) - .5); t.mesci('#1c1815', .93 * sfuma(13, 4, d))
    f = t.salva('tavolato'); pi = k.vernice('piano', '#8b7a58', img=f, usura=0, ruggine=0, sporco=.8, rough=.9)
    k.cil((0, 0, 0), 12.6, .8, pi, seg=48)
    R = 13.6
    if not relitto:
        k.giro_sacchi(R, .1, ms, 3.7, [(-90, 14)], strati=3, w=2.3)
        for a in (-108, -72): k.sacco(math.cos(math.radians(a)) * 15, math.sin(math.radians(a)) * 14.6, .1, a, ms[0], 3.6, 2.2)
    else:
        for z in range(3):
            n = 22
            for i in range(n):
                a = i / n * 360 + z * 8
                if abs((a - 270 + 180) % 360 - 180) < 14 or (abs((a - 35 + 180) % 360 - 180) < 42 + z * 14): continue
                rr = R - z * .3 + k.r.uniform(-.7, .7); q = math.radians(a); k.sacco(math.cos(q) * rr, math.sin(q) * rr, .1 + z * .85, a + 90 + k.r.uniform(-16, 16), k.r.choice(ms), 3.7, 2.3)
        for _ in range(9):
            q = math.radians(k.r.uniform(-10, 85)); rr = k.r.uniform(9, 15); k.sacco(math.cos(q) * rr, math.sin(q) * rr, .3, k.r.uniform(0, 180), k.r.choice(ms), 3.3, 2.1, .8)
    ac = k.vernice('acciaio', '#565c55', metal=.4, rough=.45, usura=.8, ruggine=.25)
    k.cil((0, 0, .7), 5.6, .5, ac, seg=40); k.anello((0, 0, 1.1), 5.0, .3, ac, 44)
    le = k.vernice('cassa', '#7f8050', ruggine=0, usura=.7, sporco=.6); ot = k.vernice('ottone', '#d0a850', metal=.7, rough=.3, usura=0, ruggine=0)
    for a, n in ((200, 3), (-32, 2), (130, 2)):
        q = math.radians(a)
        for i in range(n):
            if relitto and i: continue
            x, y = math.cos(q + i * .28) * 9.0, math.sin(q + i * .28) * 9.0
            k.scatola((x, y, .7), (2.9, 1.7, 1.4), le, .15, rot=a + i * 16 + 90); k.scatola((x, y, 2.05), (.5, 1.75, .12), k.vernice('scuro', '#2b2c27'), .03, rot=a + i * 16 + 90)
    if not relitto:
        for i in range(12): k.tubo((8.0 + (i % 4) * .55, 5.4 - (i // 4) * .8, 1.0), (8.0 + (i % 4) * .55 + .1, 6.6 - (i // 4) * .8, 1.0), .2, ot, .1, seg=8)
    else:
        k.spingi(-.5, .5, 1.6, 24, 1, 9, 6); canne_25(k, crew=False, rotto=True); k.togli()


def canne_25(k, crew=True, rotto=False):
    """affusto triplo Type 96 da 25 mm: canne in su, perno all'origine"""
    ac = k.vernice('acc', '#68706a', metal=.35, rough=.42, usura=.85, ruggine=.12); sc = k.vernice('canna', '#3b3f40', metal=.65, rough=.35, usura=.9, ruggine=.05)
    ve = k.vernice('verde', '#5f6c4a', usura=.8, sporco=.5); cu = k.vernice('cuoio', '#7a5538', usura=0, ruggine=0)
    k.cil((0, 0, 0), 4.2, .7, ac, seg=36); k.cil((0, -.4, .6), 2.6, 1.4, ve, r2=2.0, seg=28)
    k.scatola((0, -1.4, 1.2), (7.6, 6.6, .55), ve, .3)
    for q in (-1, 1): k.prisma([(q * 3.0, 2.6), (q * 3.9, 1.8), (q * 3.9, -2.8), (q * 3.0, -3.2)], 1.4, 4.4, ve, .3)      # orecchioni
    k.tubo((-3.9, .4, 3.6), (3.9, .4, 3.6), .62, ac, bev=.1)
    for i, x in enumerate((-1.9, 0, 1.9)):
        if rotto and i == 2: continue
        y1 = 15.6 if not (rotto and i == 0) else 8.0
        k.scatola((x, -.5, 2.9), (1.25, 5.8, 1.5), sc, .25)
        k.tubo((x, 2.2, 3.7), (x, 5.4, 3.7), .60, sc, .50, bev=.05); k.tubo((x, 5.2, 3.7), (x, y1, 3.7), .40, sc, .33, bev=.03)
        for y in np.arange(5.8, min(y1, 10), .75): k.tubo((x, y, 3.7), (x, y + .34, 3.7), .52, sc, seg=12)             # alette di raffreddamento
        if y1 > 10: k.tubo((x, y1 - .3, 3.7), (x, y1 + 1.5, 3.7), .42, sc, .74, bev=.04)                                # tromboncino
        k.scatola((x, -.6, 4.3), (.9, 2.3, 1.7), ac, .18)                                                             # caricatori
    # scudo a V davanti ai serventi, mirino ad anello
    if not rotto:
        for q in (-1, 1): k.scatola((q * 4.7, 3.0, 1.6), (3.2, .5, 3.4), ve, .15, rot=-q * 16, rx=-14)
    k.tubo((-4.2, -1.0, 4.5), (-4.2, 1.4, 5.0), .2, ac, seg=8)
    if not rotto:
        k.spingi(-4.2, 1.6, 5.2); k.anello((0, 0, 0), .8, .14, ac, 20); k.tubo((-.7, 0, 0), (.7, 0, 0), .09, ac, seg=6); k.togli()
    for q in (-1, 1): k.scatola((q * 4.6, -2.8, 1.5), (2.0, 1.8, .5), cu, .25); k.scatola((q * 4.6, -4.0, 1.5), (2.0, .4, 1.5), cu, .15)
    if crew:
        di = k.vernice('divisa', '#a58d58', usura=0, ruggine=0, sporco=.5, rough=.9); el = k.vernice('elmo', '#6f7046', usura=.5, ruggine=0); pe = k.vernice('pelle', '#c89468', usura=0, ruggine=0)
        k.uomo(-4.6, -2.9, 2.0, -14, di, el, pe, 1.18); k.uomo(4.6, -2.9, 2.0, 14, di, el, pe, 1.18); k.uomo(0, -6.3, 1.0, 0, di, el, pe, 1.18)


def carro_dead(k):
    """Ha-Go distrutto: torretta sfilata, cingolo rotto, tutto bruciato"""
    hago(k, False)
    k.spingi(1.0, -1.8, 5.2, -38, 1, 7, -9); torretta_hago(k); k.togli()
    fe = k.vernice('ferro', '#5c5a52')
    for i in range(5): k.scatola((-9.6 + k.r.uniform(-1, 1), 10.5 + i * 1.1, .1), (3.0, .9, .5), k.vernice('cing', '#4c4842'), .12, rot=k.r.uniform(-30, 30) - 20)
    for _ in range(9): k.scatola((k.r.uniform(-11, 11), k.r.uniform(-13, 13), 0), (k.r.uniform(.6, 2), k.r.uniform(.5, 1.4), .4), fe, .1, rot=k.r.uniform(0, 180))


def carro_pesante_dead(k):
    """Chi-Ha distrutto: torretta saltata e girata, cingolo srotolato, lamiere attorno"""
    chiha(k)
    k.spingi(-2.6, -2.4, 5.0, 47, 1, -8, 10); torretta_chiha(k); k.togli()
    fe = k.vernice('ferro', '#5c5a52'); ci = k.vernice('cing', '#4c4842')
    for i in range(7): k.scatola((10.6 + k.r.uniform(-.8, .8) + i * .25, -11.5 - i * .9, .1), (3.6, .9, .5), ci, .12, rot=k.r.uniform(-25, 25) + 14)
    for _ in range(12): k.scatola((k.r.uniform(-13, 13), k.r.uniform(-16, 16), 0), (k.r.uniform(.6, 2.2), k.r.uniform(.5, 1.6), .4), fe, .1, rot=k.r.uniform(0, 180))


def buco_nero(k, x, y, z, rx, ry):
    """squarcio bruciato con le lamiere aperte a fiore"""
    ne = k.vernice('nero', '#0c0b0a', usura=0, ruggine=0, sporco=0); fe = k.vernice('lembo', '#4b443c', usura=.6, ruggine=.6)
    k.cil((x, y, z), 1, .12, ne, sx=rx, sy=ry, seg=18, bev=0)
    for a in range(0, 360, 36):
        r = math.radians(a + k.r.uniform(-12, 12)); k.scatola((x + math.cos(r) * rx, y + math.sin(r) * ry, z), (k.r.uniform(.9, 1.9), k.r.uniform(.8, 1.7), .22), fe, .05, rot=a, ry=-k.r.uniform(25, 60))


def vagone_dead(k):
    """carro dei fusti saltato in aria: assito sfondato, fusti rovesciati e scoppiati"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    t = Tela(k.w, k.h, 12, '#8f7b58'); t.assi(1.4, 14, 12, .18, .5, 'x')
    le = k.vernice('assito', '#8f7b58', img=t.salva('vagd'), ruggine=0, usura=0, sporco=.9); v = k.vernice('carro', '#5d6a55', usura=.8, ruggine=.4, sporco=.8); fe = k.vernice('ferro', '#6a685e')
    k.scatola((0, 0, 2.2), (12.6, 24.6, .8), le, .1); sponde(k, v, h=2.4)
    buco_nero(k, .4, 5.2, 3.0, 3.9, 4.4); buco_nero(k, -1.2, -6.6, 3.0, 2.7, 2.4)
    ro = k.vernice('fusto', '#8c3f31', usura=.8, ruggine=.5); vr = k.vernice('fusto2', '#6d7a50', usura=.8, ruggine=.5)
    for x, y, a, m in ((-4.2, 10.0, 25, ro), (4.4, 9.4, -50, vr), (4.6, .4, 80, ro), (-4.6, -.6, 12, vr), (3.4, -9.8, -20, ro), (8.9, 6.4, 65, vr), (-9.0, 3.0, 100, ro)):
        r = math.radians(a); d = (math.cos(r) * 1.6, math.sin(r) * 1.6); z = 1.4 if abs(x) > 7 else 4.4; k.tubo((x - d[0], y - d[1], z), (x + d[0], y + d[1], z), 1.3, m, 1.05, seg=22, bev=.12)
    for _ in range(14): k.scatola((k.r.uniform(-8, 8), k.r.uniform(-13, 13), 3.1), (k.r.uniform(.5, 1.2), k.r.uniform(1.5, 4.5), .3), le, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-20, 20))


def carro_flak_dead(k):
    """pianale contraereo distrutto: pezzo sbilenco, sacchi sparsi"""
    carro_flak(k)
    buco_nero(k, -2.4, 6.4, 4.8, 3.0, 2.6)
    k.spingi(.6, -1.0, 2.6, 58, 1, 12, -9); canne_25(k, False, True); k.togli()
    ms = [k.vernice(f'sacco{i}', c, usura=0, ruggine=0, sporco=.75, rough=.95, var=.12, bump=.5, scala=1.2) for i, c in enumerate(SACCHI)]
    for _ in range(9): k.sacco(k.r.uniform(-10, 10), k.r.uniform(-12, 12), .3 if k.r.random() < .5 else 4.4, k.r.uniform(0, 180), k.r.choice(ms), 3.2, 1.8)


def corazza_chiodata(k, x0, x1, y0, y1, z, passo, mat):
    pts = [(x, y0 + .45) for x in np.arange(x0 + .5, x1, passo)] + [(x, y1 - .45) for x in np.arange(x0 + .5, x1, passo)] + [(x0 + .45, y) for y in np.arange(y0 + .5, y1, passo)] + [(x1 - .45, y) for y in np.arange(y0 + .5, y1, passo)]
    bulloni(k, pts, z, mat, .2)


def ferrovia_telaio(k, y0=-13, y1=13, larg=10):
    sc = k.vernice('telaio', '#2e2f2d', usura=.6, ruggine=.4); fe = k.vernice('ferro', '#6a685e', metal=.5, rough=.45, usura=.8, ruggine=.35)
    k.scatola((0, (y0 + y1) / 2, 1.0), (larg, y1 - y0 - 1.0, 1.4), sc, .2)
    for y in (y0 + 3.4, y0 + 6.4, y1 - 6.4, y1 - 3.4):
        for q in (-1, 1): k.tubo((q * (larg / 2 - .4), y, 1.4), (q * (larg / 2 + .5), y, 1.4), 1.4, fe, seg=20, bev=.1)
    for y, d in ((y0, -1), (y1, 1)):
        k.scatola((0, y - d * .5, 1.2), (larg + 1.4, .9, 1.3), sc, .15)
        for q in (-1, 1): k.tubo((q * 3.4, y - d * .4, 1.9), (q * 3.4, y + d * .8, 1.9), .4, fe); k.tubo((q * 3.4, y + d * .7, 1.9), (q * 3.4, y + d * 1.05, 1.9), 1.0, fe, seg=18, bev=.08)
        k.tubo((0, y, 1.8), (0, y + d * 1.2, 1.8), .5, fe)


def locomotiva(k, relitto=False):
    """locomotiva a vapore blindata: 14 x 26 unita"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    v = k.vernice('blinda', '#6b7560', usura=.8, sporco=.65, ruggine=.22, strisce=.06); v2 = k.vernice('blinda2', '#59634f', usura=.8, sporco=.65, ruggine=.22)
    sc = k.vernice('scuro', '#2a2b29', usura=.7, metal=.3, rough=.45); fe = k.vernice('ferro', '#6a685e'); ot = k.vernice('ottone', '#c39a48', metal=.7, rough=.3, usura=0, ruggine=0)
    k.prisma([(-4.6, 12.6), (4.6, 12.6), (6.6, 9.8), (6.6, -12.0), (-6.6, -12.0), (-6.6, 9.8)], 2.2, 5.0, v2, .35)
    for q in (-1, 1):
        k.scatola((q * 5.5, 1.2, 4.8), (2.6, 14.8, 2.0), v, .4, cima=.8, cimay=.96); corazza_chiodata(k, q * 5.5 - 1.1, q * 5.5 + 1.1, -5.9, 8.3, 6.75, 1.5, fe)
        for y in (-3.0, 1.2, 5.4): k.scatola((q * 5.5, y, 6.75), (1.0, 2.2, .3), sc, .08)
    # caldaia
    k.tubo((0, -4.5, 6.6), (0, 10.4, 6.6), 3.15, sc, seg=40, bev=.4)
    for y in (-3.2, .2, 3.6, 7.0): k.tubo((0, y, 6.6), (0, y + .5, 6.6), 3.3, ot if y == 7.0 else fe, seg=40)
    k.tubo((0, 10.2, 6.6), (0, 11.2, 6.6), 2.75, sc, 2.4, seg=36, bev=.25); k.tubo((0, 11.1, 6.6), (0, 11.7, 6.6), .8, ot, bev=.15)
    k.palla((0, 12.0, 8.8), (1.0, .7, 1.0), k.vernice('faro', '#dfe3d8', rough=.1, usura=0, ruggine=0), 16)
    k.cil((0, 8.4, 9.0), 1.75, 2.4, sc, r2=2.05, seg=30, bev=.25); k.cil((0, 8.4, 11.35), 1.45, .12, k.vernice('nero', '#0c0b0a', usura=0, ruggine=0, sporco=0), seg=26, bev=0)
    k.palla((0, 4.6, 9.5), (1.5, 1.7, 1.2), v, 20); k.palla((0, .9, 9.6), (1.35, 1.35, 1.1), ot, 20); k.scatola((0, -2.0, 9.4), (1.6, 1.6, 1.0), v, .3)
    # cabina blindata
    k.scatola((0, -7.9, 4.8), (12.0, 7.6, 5.4), v, .5, cima=.94)
    k.scatola((0, -7.9, 10.1), (10.6, 6.6, .7), v2, .4); corazza_chiodata(k, -5.2, 5.2, -11.1, -4.7, 10.7, 1.6, fe)
    k.scatola((0, -7.9, 10.8), (4.6, 3.2, .45), v, .15); k.scatola((0, -7.9, 11.2), (.3, 3.2, .2), sc, .04); k.cil((3.9, -6.2, 10.8), .7, .6, sc, seg=16)
    if relitto:
        k.scatola((2.2, 3.2, 7.4), (3.4, 5.0, 3.0), k.vernice('nero', '#0c0b0a', usura=0, ruggine=0, sporco=0), .3, rot=18)
        for _ in range(8): k.tubo((k.r.uniform(-2, 4), k.r.uniform(-1, 6), 9.4), (k.r.uniform(-4, 7), k.r.uniform(-2, 9), 10.6), .3, fe, seg=8)
        for _ in range(7): k.scatola((k.r.uniform(-7, 7), k.r.uniform(-12, 12), 7), (k.r.uniform(.8, 2.6), k.r.uniform(.8, 2), .3), v, .1, rot=k.r.uniform(0, 180), rx=k.r.uniform(-30, 30))


def sponde(k, mat, x=6.2, y=12.2, z=2.4, h=3.2, s=.55):
    for q in (-1, 1): k.scatola((q * x, 0, z), (s, y * 2, h), mat, .12); k.scatola((0, q * y, z), (x * 2, s, h), mat, .12)


def vagone(k):
    """carro aperto con fusti di benzina, casse e un telo"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    t = Tela(k.w, k.h, 12, '#8f7b58'); t.assi(1.4, 14, 12, .18, .5, 'x'); f = t.salva('vag')
    le = k.vernice('assito', '#8f7b58', img=f, ruggine=0, usura=0, sporco=.8); v = k.vernice('carro', '#5d6a55', usura=.8, ruggine=.25, sporco=.6); fe = k.vernice('ferro', '#6a685e')
    k.scatola((0, 0, 2.2), (12.6, 24.6, .8), le, .1); sponde(k, v)
    for y in np.arange(-10, 11, 4.0):
        for q in (-1, 1): k.scatola((q * 6.5, y, 2.2), (.6, .7, 3.6), fe, .12)
    ro = k.vernice('fusto', '#8c3f31', usura=.8, ruggine=.3); vr = k.vernice('fusto2', '#6d7a50', usura=.8, ruggine=.25)
    for i in range(4):
        for j in range(3):
            x, y = -4.3 + i * 2.85, 9.9 - j * 2.9
            m = ro if (i + j * 2) % 5 in (0, 3) else vr
            k.cil((x, y, 3.0), 1.3, 3.0, m, seg=26, bev=.12); k.anello((x, y, 6.0), 1.15, .14, m, 26); k.cil((x + .55, y + .4, 6.0), .28, .15, fe, seg=10, bev=.03)
    ca = k.vernice('cassa', '#a5905f', ruggine=0, usura=.6, sporco=.6); sc = k.vernice('scuro', '#2b2c27')
    tt = Tela(k.w, k.h, 10, '#8f8a62'); tt.scala(.85 + .3 * tt.n(3, 4)); te = k.vernice('telo', '#8f8a62', img=tt.salva('telov'), usura=0, ruggine=0, rough=.9, bump=.25)
    telone(k, -5.6, 5.6, -11.6, -3.6, 5.2, 2.6, te, 3, 1.4, .7)
    for y in (-10.2, -7.6, -5.0): k.scatola((0, y, 5.0), (11.6, .26, .5), k.vernice('corda', '#d3c69a', usura=0, ruggine=0), .06)
    for x, y, r in ((-3.6, .2, 4), (0, .6, -5), (3.7, .3, 3), (-1.6, -2.2, 2), (2.4, -2.3, -6)):
        k.scatola((x, y, 3.0), (3.1, 2.2, 2.0), ca, .15, rot=r); k.scatola((x, y, 4.95), (.35, 2.25, .12), sc, .03, rot=r)


def carro_flak(k):
    """pianale con sacchi: il pezzo (aa_top) sta al centro"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    t = Tela(k.w, k.h, 12, '#8f7b58'); t.assi(1.4, 14, 15, .18, .5, 'x'); t.scala(.85 + .3 * t.n(4, 3)); le = k.vernice('assito', '#8f7b58', img=t.salva('fla'), ruggine=0, usura=0, sporco=.8)
    v = k.vernice('carro', '#5d6a55', usura=.8, ruggine=.25, sporco=.6); fe = k.vernice('ferro', '#6a685e'); ac = k.vernice('acciaio', '#565c55', metal=.4, rough=.45, usura=.8)
    k.scatola((0, 0, 2.2), (13.0, 24.8, .9), le, .1); sponde(k, v, 6.5, 12.4, 2.4, 1.5, .5)
    ms = [k.vernice(f'sacco{i}', c, usura=0, ruggine=0, sporco=.75, rough=.95, var=.12, bump=.5, scala=1.2) for i, c in enumerate(SACCHI)]
    for z in range(2):
        for q in (-1, 1):
            for i in range(7): k.sacco(q * (5.9 - z * .25), -9.8 + i * 3.25 + (z % 2) * 1.5, 3.0 + z * .85, 90, k.r.choice(ms), 3.5, 1.9)
            for i in range(4): k.sacco(-4.2 + i * 2.8 + (z % 2) * .7 - .3, q * (11.2 - z * .25), 3.0 + z * .85, 0, k.r.choice(ms), 3.3, 1.9)
    k.cil((0, 0, 3.0), 4.6, .5, ac, seg=36); k.anello((0, 0, 3.4), 4.2, .28, ac, 40)
    ca = k.vernice('cassa', '#7f8050', ruggine=0, usura=.7)
    for x, y in ((-3.2, 8.4), (0, 8.6), (3.2, -8.4), (-.2, -8.6)): k.scatola((x, y, 3.0), (2.8, 1.7, 1.4), ca, .15, rot=k.r.uniform(-8, 8))


def cisterna_fs(k, relitto=False):
    """vagone cisterna: botte scura con le testate bombate, fasce, duomo e scaletta"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    ne = k.vernice('botte', '#4d565a', metal=.4, rough=.38, usura=.85, sporco=.6, ruggine=.3, strisce=.1)
    fe = k.vernice('ferro', '#6a685e'); sc = k.vernice('scuro', '#2a2b29'); ot = k.vernice('fascia', '#c9a13e', usura=.8, ruggine=.3)
    for y in (-7.2, 7.2): k.scatola((0, y, 2.2), (11.4, 2.0, 2.8), sc, .3)          # selle
    k.tubo((0, -10.8, 6.6), (0, 10.8, 6.6), 5.3, ne, seg=48, bev=1.8)
    for y in (-8.0, -3.6, 3.1, 7.5): k.tubo((0, y, 6.6), (0, y + .55, 6.6), 5.48, fe, seg=48)
    for y in (-1.9, 1.3): k.tubo((0, y, 6.6), (0, y + .6, 6.6), 5.42, ot, seg=48)
    k.scatola((0, 0, 11.6), (2.0, 17.0, .35), sc, .1)
    k.cil((0, 0, 11.2), 2.5, 1.5, ne, r2=2.2, seg=28, bev=.35); k.cil((0, 0, 12.7), 1.2, .4, fe, seg=18, bev=.1)
    for y in (-6.0, 6.0): k.cil((0, y, 11.8), .7, .6, fe, seg=14)
    for q in (-1, 1):
        k.tubo((q * 6.3, -11.0, 4.0), (q * 6.3, 11.0, 4.0), .24, fe, seg=8)
        for y in (-10.6, -5.3, 0, 5.3, 10.6): k.tubo((q * 5.2, y, 3.0), (q * 6.3, y, 4.2), .2, fe, seg=8)
    if relitto:
        buco_nero(k, .5, 4.6, 11.9, 3.8, 4.4); buco_nero(k, -1.0, -6.4, 11.8, 2.6, 2.6)


def coperto_fs(k, relitto=False):
    """carro merci coperto in legno: tetto a due falde di tavole di traverso, passerella e catene"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    le = k.vernice('fianco', '#6e4630', ruggine=0, usura=.6, sporco=.6)
    t = Tela(k.w, k.h, 12, '#8d5b3f'); t.assi(1.9, 30, 31, .2, .55, 'x'); t.scala(.86 + .28 * t.n(4, 6))
    t.mesci('#a9957a', .5 * sfuma(.6, .85, t.n(3.5, 17)))                              # tavole stinte dal sole
    te = k.vernice('tetto', '#8d5b3f', img=t.salva('tetto'), usura=.3, ruggine=.08, sporco=.6, rough=.8)
    fe = k.vernice('ferro', '#6a685e'); sc = k.vernice('scuro', '#2a2b29'); pa = k.vernice('passerella', '#b9a37a', ruggine=0, usura=.6)
    k.scatola((0, 0, 1.8), (12.4, 24.4, 5.0), le, .15)
    for q in (-1, 1):
        k.scatola((q * 3.25, 0, 6.7), (6.7, 25.2, .6), te, .12, ry=q * 17)
        k.scatola((q * 6.55, 0, 5.3), (.35, 25.4, .7), sc, .08)                        # gronda
        for y in np.arange(-12.3, 13, 6.15): k.scatola((q * 3.25, y, 7.25), (6.7, .42, .25), sc, .06, ry=q * 17)
    k.scatola((0, 0, 7.6), (2.3, 24.6, .5), pa, .1)
    for y in np.arange(-10.5, 11, 3.0): k.scatola((0, y, 8.1), (2.3, .18, .12), sc, .02)
    k.cil((0, 10.0, 8.1), 1.1, .5, fe, seg=16); k.anello((0, 10.0, 8.6), .9, .18, sc, 20)        # volantino del freno
    if relitto:
        buco_nero(k, -1.8, 4.6, 8.3, 4.0, 4.6); buco_nero(k, 2.4, -7.2, 8.0, 2.8, 3.2)
        for _ in range(16): k.scatola((k.r.uniform(-8.5, 8.5), k.r.uniform(-12, 12), 8.6), (k.r.uniform(.6, 1.3), k.r.uniform(2, 5), .35), pa if k.r.random() < .4 else te, .08, rot=k.r.uniform(0, 180), rx=k.r.uniform(-25, 25))


def pianale_fs(k, relitto=False):
    """pianale con un carro armato legato sotto il telo (distrutto: il telo e bruciato e il carro e a nudo)"""
    ferrovia_telaio(k, -12.4, 12.4, 11)
    t = Tela(k.w, k.h, 12, '#8f7b58'); t.assi(1.4, 14, 41, .18, .5, 'x'); t.scala(.85 + .3 * t.n(4, 8))
    le = k.vernice('assito', '#8f7b58', img=t.salva('pia'), ruggine=0, usura=0, sporco=.8)
    fe = k.vernice('ferro', '#6a685e'); sc = k.vernice('scuro', '#2a2b29'); v = k.vernice('carro', '#5d6a55', usura=.8, ruggine=.25, sporco=.6)
    co = k.vernice('corda', '#d3c69a', usura=0, ruggine=0); gi = k.vernice('cing', '#4c4842', metal=.5, usura=.9, ruggine=.3)
    k.scatola((0, 0, 2.2), (13.0, 24.8, .9), le, .1)
    for q in (-1, 1):
        k.scatola((q * 6.45, 0, 2.4), (.55, 24.8, 1.1), v, .1)
        for y in (-11.6, -5.8, 0, 5.8, 11.6): k.scatola((q * 6.6, y, 2.4), (.7, .8, 2.0), fe, .1)
    if relitto:
        k.spingi(0, -.6, 2.6, 4, .8); hago(k, False); k.spingi(1.0, -1.6, 5.2, -34, 1, 6, -8); torretta_hago(k); k.togli(); k.togli()
        te = k.vernice('telo', '#6f7152', usura=0, ruggine=0, rough=.9, bump=.3)
        telone(k, -6.0, -1.0, -11.8, -5.5, 3.2, 1.6, te, 2, 1.6)
        return
    for q in (-1, 1): cingolo(k, q * 4.3, -9.4, 9.0, 2.6, z=3.0, h=2.4)
    tt = Tela(k.w, k.h, 10, '#7d8158'); tt.scala(.8 + .36 * tt.n(2.6, 9)); tt.scala(1 - .22 * sfuma(.55, .85, tt.n((7, .9), 10)))
    te = k.vernice('telo', '#7d8158', img=tt.salva('telop'), usura=0, ruggine=0, sporco=.7, rough=.9, bump=.3)
    telone(k, -4.5, 4.5, -10.0, 9.4, 3.4, 4.0, te, 3, 1.5, .9)
    k.palla((0, -.6, 7.0), (3.7, 4.6, 2.6), te, 20)                                    # la torretta sotto il telo
    k.tubo((0, 2.8, 8.0), (0, 8.6, 7.6), 1.0, te, .7); k.tubo((0, 8.4, 7.6), (0, 11.0, 7.4), .45, sc)
    for y, z in ((-7.6, 7.6), (4.6, 7.9)):
        k.tubo((-6.4, y - .6, 3.2), (0, y, z), .26, co, seg=8); k.tubo((0, y, z), (6.4, y - .6, 3.2), .26, co, seg=8)
    for q in (-1, 1):
        for y in (-10.4, 10.0): k.scatola((q * 4.3, y, 3.1), (2.8, 1.1, .9), k.vernice('zeppa', '#a5905f', ruggine=0), .1, cima=.6)


def teatro(fn, nome):
    """lo stesso mezzo con la mimetica di un altro teatro"""
    def cuoci(k):
        g = globals(); prima = {n: g[n] for n in TEATRI[nome]}
        g.update(TEATRI[nome])
        try: fn(k)
        finally: g.update(prima)
    return cuoci


B = .85
PEZZI = {   # nome: (w, h, funzione, opzioni del kit, opzioni dello scatto, nota)
    'tank_hull': (34, 34, hago, {}, {}, 'Type 95 Ha-Go, scafo circa 16x24. Perno torretta in (-0.6, 1.2)', {'pivot': (-.6, 1.2)}),
    'tank_turret': (34, 34, torretta_hago, {}, {}, 'torretta Ha-Go: perno al centro, canna in su, bocca a (0,-13)', {'muzzles': [(0, -13.2)]}),
    'tank_heavy_hull': (40, 40, chiha, {}, {}, 'Type 97 Chi-Ha, scafo circa 20x30. Perno torretta in (0.4, -0.6)', {'pivot': (.4, -.6)}),
    'tank_heavy_turret': (40, 40, torretta_chiha, {}, {}, 'torretta Chi-Ha: perno al centro, bocca a (0.6,-17)', {'muzzles': [(.6, -17.3)]}),
    'truck': (30, 30, camion, {}, {}, 'autocarro Type 94 col telo, circa 12x24'),
    'aa_base': (32, 32, piazzola, {}, {'margine': 1.06}, 'postazione di sacchi; aa_top va al centro, apertura dietro (in basso)'),
    'aa_top': (36, 36, canne_25, {}, {}, 'Type 96 triplo da 25 mm con serventi: perno al centro, bocche a y -17 (x -1.9, 0, 1.9)', {'muzzles': [(-1.9, -17.1), (0, -17.1), (1.9, -17.1)]}),
    'loco': (32, 32, locomotiva, {}, {}, 'locomotiva blindata, circa 14x27; fumaiolo in (0,-8.4)', {'smoke': (0, -8.4)}),
    'wagon': (30, 30, vagone, {}, {}, 'carro con fusti e casse, circa 14x27'),
    'flak_car': (30, 30, carro_flak, {}, {}, 'pianale coi sacchi: aa_top al centro'),
    'tank_dead': (34, 34, carro_dead, dict(bruciato=B, deforma=.35), {}, 'Ha-Go distrutto (scafo e torretta insieme)'),
    'truck_dead': (30, 30, lambda k: camion(k, True), dict(bruciato=B, deforma=.4), {}, 'camion bruciato'),
    'aa_dead': (32, 32, lambda k: piazzola(k, True), dict(bruciato=.55, deforma=.15), {'margine': 1.06}, 'postazione distrutta (base e pezzo insieme)'),
    'tank_heavy_dead': (40, 40, carro_pesante_dead, dict(bruciato=B, deforma=.35), {}, 'Chi-Ha distrutto (scafo e torretta insieme)'),
    'wagon_dead': (32, 32, vagone_dead, dict(bruciato=B, deforma=.45), {}, 'carro dei fusti distrutto'),
    'flak_car_dead': (32, 32, carro_flak_dead, dict(bruciato=.7, deforma=.3), {}, 'pianale contraereo distrutto (carro e pezzo insieme)'),
    'loco_dead': (32, 32, lambda k: locomotiva(k, True), dict(bruciato=B, deforma=.45), {}, 'locomotiva distrutta'),
    'wagon_tank': (30, 30, cisterna_fs, {}, {}, 'carro cisterna, circa 13x27'),
    'wagon_box': (30, 30, coperto_fs, {}, {}, 'carro merci coperto in legno, circa 14x27'),
    'wagon_flat': (30, 30, pianale_fs, {}, {}, 'pianale con un carro legato sotto il telo'),
    'wagon_tank_dead': (30, 30, lambda k: cisterna_fs(k, True), dict(bruciato=B, deforma=.45), {}, 'carro cisterna distrutto'),
    'wagon_box_dead': (30, 30, lambda k: coperto_fs(k, True), dict(bruciato=B, deforma=.45), {}, 'carro coperto distrutto'),
    'wagon_flat_dead': (30, 30, lambda k: pianale_fs(k, True), dict(bruciato=B, deforma=.35), {}, 'pianale distrutto col carro a nudo'),
    'truck_fuel': (30, 30, lambda k: camion(k, carico='botte'), {}, {}, 'autocisterna Type 94'),
    'truck_open': (30, 30, lambda k: camion(k, carico='aperto'), {}, {}, 'autocarro a cassone scoperto con fusti e fanti'),
    'truck_fuel_dead': (30, 30, lambda k: camion(k, True, 'botte'), dict(bruciato=B, deforma=.4), {}, 'autocisterna bruciata'),
    'truck_open_dead': (30, 30, lambda k: camion(k, True, 'aperto'), dict(bruciato=B, deforma=.4), {}, 'autocarro scoperto bruciato'),
}
# carri con la mimetica del teatro: stesse misure e stessi punti di quelli di base
for _n in ('tank_hull', 'tank_turret', 'tank_heavy_hull', 'tank_heavy_turret'):
    for _t in TEATRI:
        _p = PEZZI[_n]
        PEZZI[f'{_n}_{_t}'] = (*_p[:2], teatro(_p[2], _t), *_p[3:5], f'{_p[5]} (mimetica {_t})', *_p[6:])
