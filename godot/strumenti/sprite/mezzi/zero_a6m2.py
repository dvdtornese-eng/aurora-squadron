"""Mitsubishi A6M2 Zero modello 21, imbarcato, 1942. Apertura 12,0 m, lunghezza 9,06 m."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='raptor', cartella='enemies', nome='A6M2 ZERO', apertura_m=12.0, apertura_u=36, riquadro_u=(40, 34), verso=-1, virata=3, tonneau=True,
            eliche=[dict(x=0, y=4.33, z=0, r=1.45, pale=3)],
            bocche=[(-2.3, 2.1), (2.3, 2.1), (-.22, 3.9), (.22, 3.9)], punte_ala=[(-5.95, .3), (5.95, .3)], fumo=[(0, 2.6)])

GRIGIO, NERO_BLU = '#a3a892', '#1c2126'


def livrea(base=GRIGIO, macchie=None, banda=None, codice='AI-155', cofano=NERO_BLU, ventre='#a9ab9c', bordo_hino=0.0):
    t = Tela(-6.1, 6.1, -5.2, 4.7, 120, base, seme=21)
    if macchie:
        macchie(t)
    # bordo d'entrata giallo di riconoscimento (interno), cofano, tettuccio
    for s in (-1, 1):
        t.poligono([(s * .55, 2.25), (s * 3.0, 2.02), (s * 3.0, 1.80), (s * .55, 2.0)], '#c79a2c')
        t.hinomaru(s * 4.05, .72, .62, bordo_hino)
        # ali: longheroni, centine, alettoni, ipersostentatori, sportelli dei cannoni
        t.pannello([(s * .5, 1.35), (s * 5.7, 1.0)])
        t.pannello([(s * .5, .45), (s * 5.75, .55)])
        for x in (1.25, 2.0, 2.75, 3.5, 4.3, 5.1):
            t.pannello([(s * x, 2.1), (s * x, -.3)], forza=.35)
            t.rivetti([(s * (x + .12), 1.9), (s * (x + .12), -.1)], .2)
        t.fessura([(s * 3.05, -.22), (s * 3.05, .28), (s * 5.55, .36), (s * 5.72, .12)])
        t.fessura([(s * .75, .05), (s * 2.95, .22)], .05)
        t.fessura([(s * 4.95, 2.0), (s * 4.95, -.2)], .05)       # punta ripiegabile per l'ascensore della portaerei
        t.portello(s * 2.05, .7, s * 2.6, 1.7, '#8f947f')
        t.linea([(s * .72, 1.9), (s * .72, -.1)], .04, '#9c2a22', .8)     # non calpestare
        t.linea([(s * .72, -.1), (s * 1.5, -.05)], .04, '#9c2a22', .8)
        # piano di coda
        t.fessura([(s * .25, -4.02), (s * 2.1, -3.92)], .06)
        t.pannello([(s * 1.1, -3.3), (s * 1.1, -4.3)], forza=.4)
        t.graffi([(s * .6, 2.3), (s * 5.6, 1.75), (s * 5.6, 1.55), (s * .6, 1.7)], .32)
        t.graffi([(s * .55, 1.6), (s * 1.3, 1.6), (s * 1.3, -.2), (s * .55, -.2)], .42)
    # fusoliera
    t.rettangolo(-.75, 2.92, .75, 4.7, cofano)
    for y in (2.92, 2.35, 1.55, -1.15, -1.9, -2.7, -3.4):
        t.pannello([(-.62, y), (.62, y)])
    t.pannello([(-.33, 2.9), (-.33, 1.6)])
    t.pannello([(.33, 2.9), (.33, 1.6)])
    t.rivetti([(-.2, -1.2), (-.12, -4)], .18)
    t.rivetti([(.2, -1.2), (.12, -4)], .18)
    t.linea([(-.13, 3.95), (-.13, 2.4)], .06, '#0a0c0d')
    t.linea([(.13, 3.95), (.13, 2.4)], .06, '#0a0c0d')
    if banda:
        for (y0, y1, col) in banda:
            t.rettangolo(-.6, y0, .6, y1, col)
    for s in (-1, 1):
        t.fuliggine(s * .62, 2.75, 2.6, .16, .75)
        t.fuliggine(s * 2.3, 1.9, 1.7, .07, .5)
    t.invecchia(1.0)
    g = Tela(-6.1, 6.1, -5.2, 4.7, 50, ventre, seme=22)
    for s in (-1, 1):
        g.hinomaru(s * 4.05, .72, .62)
        for x in (1.25, 2.75, 4.3):
            g.pannello([(s * x, 2.1), (s * x, -.3)])
    g.rettangolo(-.75, 2.92, .75, 4.7, cofano)
    g.cerchio(0, 1.0, .32, '#6f7468')
    g.invecchia(1.0)
    l = Tela(-5.2, 4.7, -1.2, 1.9, 110, base, seme=23)
    if macchie:
        macchie(l)
    l.rettangolo(-5.2, -1.2, 2.9, -.22, ventre, sfuma=.06)
    l.rettangolo(2.92, -1.2, 4.7, 1.9, cofano)
    l.hinomaru(-1.75, .05, .44, bordo_hino)
    for y in (2.35, 1.55, -1.15, -2.6, -3.4):
        l.pannello([(y, -.7), (y, .6)])
    if banda:
        for (y0, y1, col) in banda:
            l.rettangolo(y0, -1, y1, .55, col)
    l.fessura([(-4.05, .1), (-4.05, 1.5)])
    l.testo(-3.72, .95, codice, .24, '#a8261f')
    l.invecchia(1.0)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(**kw))
    # cofano e fusoliera
    A.motore_radiale(M, 4.20, .60, 1.22, v, ogiva=(.21, .42), mat_ogiva=B.materiale('ogiva', '#8d2b22', .4, 0, .3), cilindri=7)
    F.fusoliera([(3.0, .55, .56, -.56, 2.0), (2.4, .545, .57, -.60, 2.1), (1.6, .54, .55, -.66, 2.2), (.6, .53, .50, -.66, 2.2), (-.6, .47, .46, -.58, 2.1),
                 (-1.8, .36, .42, -.42, 2.0), (-3.0, .23, .36, -.22, 2.0), (-4.0, .11, .28, -.02, 2.0), (-4.75, .025, .16, .08, 2.0)], v)
    # raccordo ala-fusoliera e ala
    F.ala(F.pianta_trapezia(6.0, 2.62, 1.28, 2.22, freccia=.52, diedro=5.7, z0=-.42, spess=(.145, .09), punta=.20), v)
    F.fusoliera([(2.1, .50, -.30, -.52, 2.2), (1.2, .74, -.22, -.60, 2.2), (0, .72, -.22, -.58, 2.2), (-.9, .45, -.10, -.48, 2.0), (-1.7, .2, 0, -.3, 2)], v, nome='raccordo')
    # coda
    F.ala(F.pianta_trapezia(2.28, 1.30, .62, -3.18, freccia=.38, diedro=0, z0=.20, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.1, -2.9, -4.55), (.4, -3.2, -4.72), (.8, -3.5, -4.80), (1.15, -3.78, -4.78), (1.35, -4.0, -4.68), (1.43, -4.2, -4.5))],
          v, specchia=False, verticale=True, nome='deriva')
    # abitacolo
    A.abitacolo(M, 1.45, -.95, .36, .50)
    A.pilota(M, .35, .86)
    tel = B.materiale('telaio', '#8b947f', .5)
    A.tettuccio(M, [(1.75, .20, .52, .30, 2.2), (1.42, .34, .82, .25, 2.3), (.95, .385, 1.02, .2, 2.3), (.2, .39, 1.05, .2, 2.3), (-.5, .37, .96, .2, 2.2), (-1.1, .30, .74, .2, 2.1), (-1.6, .15, .52, .25, 2)],
                montanti=(1.42, .95, .55, .15, -.25, -.62, -.98), correnti=(90, 48, 132, 14, 166), mat_telaio=tel, spessore=.035)
    # armi, scarichi, antenna, pitot
    for s in (-1, 1):
        F.cilindro((s * 2.3, 1.9, -.20), (s * 2.3, 2.45, -.20), .045, M.brunito)
        F.cilindro((s * .56, 2.95, -.28), (s * .64, 2.62, -.30), .06, M.bruciato)
        F.sfera(s * 5.72, .95, .13, .05, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, -.95, .7), (0, -1.05, 1.5), .035, M.brunito, r2=.015)
    F.cilindro((-4.6, 1.5, .0), (-4.6, 2.15, .0), .02, M.brunito)
    return META
