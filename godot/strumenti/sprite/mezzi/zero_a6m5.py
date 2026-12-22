"""Mitsubishi A6M5 Zero modello 52: verde scurissimo, scarichi singoli, ogiva grossa. Apertura 11,0 m, lunghezza 9,12 m."""
import aereo as A
import banco as B
from mezzi import zero_a6m2 as Z
from mezzi.zero_a6m3 import cellula

VERDE, ROSSO = '#2f4032', '#7c1c1a'

META = dict(id='reaper', cartella='enemies', nome='A6M5 ZERO', apertura_m=11.0, apertura_u=35, riquadro_u=(39, 35), verso=-1, virata=3, tonneau=True,
            eliche=[dict(x=0, y=4.36, z=0, r=1.53, pale=3)],
            bocche=[(-2.3, 2.15), (2.3, 2.15), (-.22, 3.9), (.22, 3.9)], punte_ala=[(-5.45, .55), (5.45, .55)], fumo=[(0, 2.6)],
            scarichi=[(-.66, 2.65), (.66, 2.65)])


def toni(t):
    """Lamiere appena diverse, per non avere un verde piatto."""
    t.macchie('#3a4f3b', 1.3, .60, .25, seme=521, alfa=.7)
    t.macchie('#26352a', .8, .66, .15, seme=522, alfa=.7)


def rosso(t, g, l):
    """Il segno del cacciatore: coda rosso cupo e doppio filetto in fusoliera."""
    for tl in (t, g):
        for s in (-1, 1):
            tl.poligono([(s * 1.55, -3.2), (s * 2.5, -3.2), (s * 2.5, -4.7), (s * 1.55, -4.7)], ROSSO)
            tl.linea([(s * 1.50, -3.2), (s * 1.50, -4.7)], .07, '#e3ddcc')
            tl.pannello([(s * 1.9, -3.4), (s * 1.9, -4.4)], forza=.35)
    for tl, y0, y1 in ((t, -.6, .6), (l, -1.2, .7)):
        if tl is t:
            tl.rettangolo(y0, -1.95, y1, -1.55, ROSSO)
            tl.rettangolo(y0, -2.2, y1, -2.08, ROSSO)
        else:
            tl.rettangolo(-1.95, y0, -1.55, y1, ROSSO)
            tl.rettangolo(-2.2, y0, -2.08, y1, ROSSO)
    l.rettangolo(-4.85, .95, -3.5, 1.6, ROSSO)      # punta della deriva


def costruisci(**kw):
    M = A.Materiali()
    t, g, l = Z.livrea(base=VERDE, macchie=toni, codice='', cofano='#15191d', ventre='#8f9488', bordo_hino=.11)
    rosso(t, g, l)
    l.testo(-4.22, .72, '653-107', .17, '#d9d3c2')
    for s in (-1, 1):
        # filo chiaro sui giunti principali: sul verde scuro il solo solco non si legge
        t.linea([(s * .6, 1.38), (s * 5.3, 1.06)], .025, '#6f8168', .55)
        t.linea([(s * 3.05, -.16), (s * 5.4, .42)], .03, '#728468', .6)
        t.poligono([(s * .55, 2.25), (s * 3.3, 2.0), (s * 3.3, 1.77), (s * .55, 1.99)], '#d9a72c')
        x0, x1 = sorted((s * 2.04, s * 2.61))
        t.rettangolo(x0, .69, x1, 1.71, '#31432f', .8)
        t.portello(s * 2.05, .7, s * 2.6, 1.7)
        for i in range(4):
            t.fuliggine(s * (.46 + .02 * i), 2.75 - .1 * i, 2.0, .07, .8)
    cellula(M, B.vernice('vernice', t, g, l), 'tonda', ogiva=(.30, .52), col_ogiva=ROSSO, singoli=True, presa=True)
    return META
