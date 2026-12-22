"""Supermarine Spitfire Mk VB di Archie Whitlock. Apertura 11,23 m, lunghezza 9,12 m: l'ala a ellisse si riconosce da lontano."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='spitfire', cartella='aircraft', nome='SPITFIRE MK V', apertura_m=11.23, apertura_u=45, riquadro_u=(51, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=3.72, z=0, r=1.62, pale=3)],
            bocche=[(-2.05, 2.55), (2.05, 2.55), (-2.75, 1.5), (2.75, 1.5), (-3.5, 1.4), (3.5, 1.4)],
            punte_ala=[(-5.5, .35), (5.5, .35)], fumo=[(0, 2.3)])

VERDE, GRIGIO, VENTRE, PERVINCA, BIANCO = '#4f5b40', '#6d7a80', '#a6b1ae', '#8ea6ff', '#eceae2'
RAF = [(1, '#d9a92c'), (.86, '#23386b'), (.56, BIANCO), (.38, '#b3221f')]


def pianta(semi=5.615, y0=.52, davanti=.92, dietro=1.62, passi=44):
    """Due mezze ellissi con l'asse maggiore in comune: quella dietro è più panciuta."""
    out = []
    for t in np.concatenate([np.linspace(0, .8, passi // 2, endpoint=False), np.sin(np.linspace(np.arcsin(.8), np.pi / 2, passi // 2))]):
        q = np.sqrt(max(0, 1 - t * t))
        x = t * semi
        out.append((x, y0 + davanti * q, y0 - dietro * q, -.52 + max(0, x - .9) * np.tan(np.radians(6)), .135 - .055 * t))
    return out


def livrea():
    def mimetica(t, scala, seme):
        t.macchie(GRIGIO, scala, .50, .02, seme=seme, allunga=(.8, 1.3))
    t = Tela(-5.9, 5.9, -5.5, 4.5, 120, VERDE, seme=61)
    mimetica(t, 2.6, 613)
    for s in (-1, 1):
        t.pannello([(s * .6, .95), (s * 5.2, .72)])
        t.pannello([(s * .6, -.15), (s * 5.1, .05)])
        for x in (1.15, 1.75, 2.45, 3.15, 3.9, 4.6):
            t.pannello([(s * x, 1.4), (s * x, -.95)], forza=.28)
            t.rivetti([(s * (x + .1), 1.2), (s * (x + .1), -.7)], .2)
        t.fessura([(s * 3.15, -.80), (s * 3.15, -.28), (s * 4.9, -.02), (s * 5.05, -.16)])     # alettone
        t.fessura([(s * .8, -.62), (s * 3.05, -.50)], .05)                                       # ipersostentatore
        t.poligono([(s * 1.84, .95), (s * 2.26, .95), (s * 2.2, -.1), (s * 1.9, -.1)], '#5b6664', .5)   # gobba del cannone
        t.pannello([(s * 1.84, .95), (s * 2.26, .95), (s * 2.2, -.1), (s * 1.9, -.1)], True)
        t.fuliggine(s * 2.05, 1.35, 1.7, .08, .6)
        for x in (2.75, 3.5):
            t.rettangolo(s * x - .10, 1.12, s * x + .10, 1.46, '#a8322a', .85)                   # tela rossa sulle armi
        t.rettangolo(s * .60, -.7, s * .92, .95, '#262b24', .6)
        t.graffi([(s * .6, 1.44), (s * 4.6, 1.05), (s * 4.6, .9), (s * .6, 1.2)], .30)
        t.graffi([(s * .55, 1.1), (s * 1.15, 1.1), (s * 1.15, -.5), (s * .55, -.5)], .38)
        t.fessura([(s * .2, -4.62), (s * 1.6, -4.5)], .055)
        t.pannello([(s * .95, -3.9), (s * .95, -4.7)], forza=.35)
        t.coccarda(s * 3.95, .42, .74, RAF[1:])
        t.poligono([(s * 4.96, 2), (s * 6, 2), (s * 6, -1.4), (s * 4.96, -1.4)], PERVINCA)
        t.poligono([(s * 4.82, 2), (s * 4.90, 2), (s * 4.90, -1.4), (s * 4.82, -1.4)], BIANCO)
    for y in (3.1, 2.2, 1.5, -1.3, -2.0, -2.8, -3.6):
        t.pannello([(-.6, y), (.6, y)])
    for s in (-1, 1):
        t.pannello([(s * .22, 3.4), (s * .26, 1.5)])
        t.fuliggine(s * .42, 2.0, 2.4, .10, .8)
    t.rivetti([(-.2, -1.4), (-.1, -3.8)], .18)
    t.rivetti([(.2, -1.4), (.1, -3.8)], .18)
    t.rettangolo(-.6, -3.30, .6, -2.86, BIANCO)
    t.rettangolo(-.6, -3.25, .6, -2.91, PERVINCA)
    t.invecchia(.9)

    g = Tela(-5.9, 5.9, -5.5, 4.5, 50, VENTRE, seme=62)
    for s in (-1, 1):
        for x in (1.2, 2.5, 3.9):
            g.pannello([(s * x, 1.4), (s * x, -.9)])
        g.poligono([(s * 4.96, 2), (s * 6, 2), (s * 6, -1.4), (s * 4.96, -1.4)], PERVINCA)
        g.coccarda(s * 3.95, .42, .74, RAF[1:])
        g.cerchio(s * 2.0, .25, .36, '#87928f')
    g.invecchia(1.0)

    l = Tela(-5.5, 4.5, -1.4, 1.8, 140, VERDE, seme=63)
    mimetica(l, 1.7, 631)
    l.rettangolo(-5.5, -1.4, 4.5, -.42, VENTRE, sfuma=.03)
    for y in (3.1, 1.5, -1.3, -2.0, -3.6):
        l.pannello([(y, -.9), (y, .6)])
    l.pannello([(1.6, .10), (3.4, .10)])
    l.poligono([(2.9, .20), (.9, .02), (.9, .26)], '#241e18', .45, sfuma=.05)
    l.coccarda(-1.62, .0, .46, RAF)
    l.testo(-.62, .02, 'A', .46, '#c9d3d0')
    l.testo(-2.38, .04, 'W', .40, '#c9d3d0')
    l.rettangolo(-3.30, -1.2, -2.86, .9, BIANCO)
    l.rettangolo(-3.25, -1.2, -2.91, .9, PERVINCA)
    for i, c in enumerate(('#b3221f', BIANCO, '#23386b')):          # fascia di deriva
        l.rettangolo(-4.02 - i * .17, .48, -3.85 - i * .17, 1.02, c)
    l.fessura([(-4.62, .1), (-4.62, 1.5)])
    l.invecchia(.8)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.16)
    F.fusoliera([(3.52, .33, .33, -.36, 2.0), (3.35, .39, .38, -.46, 2.1), (2.8, .43, .43, -.62, 2.2), (2.0, .46, .49, -.72, 2.3),
                 (1.3, .48, .53, -.72, 2.2), (.5, .48, .50, -.70, 2.2), (-.5, .46, .52, -.64, 2.1), (-1.2, .40, .66, -.55, 2.0),
                 (-2.3, .30, .48, -.36, 2.0), (-3.3, .20, .36, -.18, 2.0), (-4.3, .10, .28, -.02, 2.0), (-5.0, .025, .18, .06, 2.0)], v)
    A.fai_ogiva(M, 0, 3.52, 0, .33, .62, B.materiale('ogiva', PERVINCA, .34, .1, .3))
    for s in (-1, 1):
        for i in range(3):                                                  # tre scarichi a coda di pesce
            y = 2.75 - i * .30
            F.cilindro((s * .40, y, .22), (s * .54, y - .20, .20), .06, M.bruciato, lati=12, nome='scarico')
    F.ala(pianta(), v)
    F.fusoliera([(1.55, .38, -.42, -.66, 2.2), (.8, .70, -.34, -.74, 2.2), (-.4, .74, -.34, -.70, 2.2), (-1.3, .44, -.2, -.56, 2.0), (-2.0, .16, -.1, -.38, 2)], v, nome='raccordo')
    F.ala([(x, le, te, .18, .09 - .02 * x / 1.6) for x, le, te in ((0, -3.55, -4.98), (.5, -3.66, -4.98), (1.0, -3.86, -4.92), (1.35, -4.08, -4.80), (1.54, -4.30, -4.64), (1.6, -4.44, -4.5))], v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.15, -3.35, -5.02), (.45, -3.86, -5.16), (.8, -4.12, -5.20), (1.12, -4.32, -5.14), (1.34, -4.52, -5.0), (1.43, -4.72, -4.86))],
          v, specchia=False, verticale=True, nome='deriva')
    A.abitacolo(M, .95, -.45, .32, .54)
    A.pilota(M, .16, .90, casco=B.materiale('casco', '#6b4a2c', .55), scala=.95)
    A.tettuccio(M, [(1.18, .13, .62, .42, 2.2), (.86, .29, .94, .32, 2.2), (.48, .35, 1.12, .28, 2.2), (-.05, .36, 1.16, .28, 2.2), (-.48, .33, 1.06, .3, 2.2),
                    (-.95, .22, .82, .35, 2.1), (-1.25, .08, .68, .42, 2)],
                montanti=(.86, .50, -.46, -.92), correnti=(60, 120, 14, 166), mat_telaio=B.materiale('telaio', '#6f7b66', .5), spessore=.05)
    for s in (-1, 1):
        z = -.52 + (2.05 - .9) * np.tan(np.radians(6))
        F.cilindro((s * 2.05, 1.2, z), (s * 2.05, 2.0, z), .085, M.brunito, r2=.06, lati=16)          # cannoni da 20 mm
        F.cilindro((s * 2.05, 1.9, z), (s * 2.05, 2.5, z), .042, M.brunito, lati=12)
        for x in (2.75, 3.5):
            z = -.52 + (x - .9) * np.tan(np.radians(6))
            F.cilindro((s * x, 1.2, z), (s * x, 1.46, z), .035, M.brunito, lati=12)
        F.sfera(s * 5.45, .5, .0, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
        F.scatola(s * 1.55, -.28, -.86, .62, 1.0, .28, v, .06, nome='radiatore')
    F.cilindro((0, -1.35, .6), (0, -1.40, 1.30), .034, M.brunito, r2=.014)
    F.scatola(0, .88, 1.02, .10, .14, .10, M.brunito, .02, nome='specchietto')
    F.cilindro((-4.4, .9, -.24), (-4.4, 1.55, -.24), .02, M.brunito)
    return dict(META)
