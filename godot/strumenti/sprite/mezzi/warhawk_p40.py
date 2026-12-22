"""Curtiss P-40E Warhawk di Mei Lin Zhao. Apertura 11,38 m, lunghezza 9,66 m: muso lungo Allison, radiatore sotto il mento."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='warhawk', cartella='aircraft', nome='P-40 WARHAWK', apertura_m=11.38, apertura_u=45, riquadro_u=(51, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=3.92, z=0, r=1.68, pale=3)],
            bocche=[(-2.0, 1.9), (2.0, 1.9), (-2.3, 1.85), (2.3, 1.85), (-2.6, 1.8), (2.6, 1.8)],
            punte_ala=[(-5.62, .45), (5.62, .45)], fumo=[(0, 2.5)])

OLIVA, SABBIA, VENTRE, GIADA, BIANCO = '#5d6844', '#9a8358', '#a9b6bc', '#4fdc8c', '#eceae2'
MOTORI = (2.0, 2.3, 2.6)      # armi, per semiala


def insegna(t, x, y, r):
    """I colori della Cina: stella d'oro su tondo rosso."""
    t.coccarda(x, y, r, [(1, '#f0c33c'), (.90, '#c42a20')])
    t.stella(x, y, r * .72, '#f6cf4a')


def mimetica(t, scala, soglia, seme):
    """Chiazze sabbia a bordo netto sul verde oliva."""
    t.macchie(SABBIA, scala, soglia, .02, seme=seme)


def bocca_lato(l):
    """Bocca di squalo sulla fiancata (x = y del mezzo, y = quota). Il muso e' a destra."""
    xs = [2.20, 2.70, 3.30, 3.80]
    alto, basso = [-.46, -.20, -.07, -.08], [-.50, -.72, -.86, -.90]
    profilo = list(zip(xs[::-1], alto[::-1])) + list(zip(xs[1:], basso[1:]))
    l.poligono(profilo, '#121314')
    l.poligono([(3.8, -.15), (3.3, -.14), (2.7, -.26), (2.34, -.48), (2.7, -.66), (3.3, -.79), (3.8, -.83)], '#b32a22')
    for i in range(7):                                   # denti sopra e sotto
        x = 3.72 - i * .20
        su = float(np.interp(x, xs, alto)) - .06
        giu = float(np.interp(x, xs, basso)) + .06
        h = .21 - i * .016
        l.poligono([(x + .09, su + .01), (x - .09, su), (x, su - h)], BIANCO)
        l.poligono([(x - .005, giu - .01), (x - .185, giu), (x - .095, giu + h)], BIANCO)
    l.linea(profilo + profilo[:1], .045, BIANCO)
    l.cerchio(2.64, .00, .16, BIANCO, ry=.115)            # l'occhio
    l.cerchio(2.69, .00, .08, '#b32a22')
    l.cerchio(2.71, .00, .04, '#121314')
    l.linea([(2.40, .05), (2.64, .15), (2.88, .06)], .05, '#121314')


def bocca_sopra(t):
    """Il poco della bocca che si vede dall'alto, ai lati del muso."""
    for s in (-1, 1):
        t.poligono([(s * .7, 3.75), (s * .25, 3.72), (s * .22, 3.2), (s * .28, 2.8), (s * .44, 2.3), (s * .7, 2.3)], '#121314')
        t.poligono([(s * .7, 3.66), (s * .29, 3.62), (s * .265, 3.2), (s * .32, 2.85), (s * .45, 2.45), (s * .7, 2.5)], '#b32a22')
        for i in range(5):
            y = 3.56 - i * .22
            x = float(np.interp(y, [2.68, 2.9, 3.2, 3.6], [.36, .29, .26, .275]))
            t.poligono([(s * x, y + .10), (s * x, y - .10), (s * (x + .17), y)], BIANCO)
        t.cerchio(s * .30, 2.50, .10, BIANCO, ry=.13)    # occhio
        t.cerchio(s * .30, 2.52, .05, '#121314')


def livrea():
    t = Tela(-6, 6, -5.6, 4.6, 120, OLIVA, seme=41)
    mimetica(t, 2.3, .56, 412)
    for s in (-1, 1):
        t.pannello([(s * .6, .95), (s * 5.5, .72)])
        t.pannello([(s * .6, .15), (s * 5.45, .18)])
        for x in (1.2, 1.75, 2.9, 3.55, 4.3, 5.05):
            t.pannello([(s * x, 1.55), (s * x, -.6)], forza=.28)
            t.rivetti([(s * (x + .1), 1.3), (s * (x + .1), -.4)], .2)
        t.fessura([(s * 2.95, -.55), (s * 2.95, -.02), (s * 5.15, .12), (s * 5.3, -.05)])   # alettone
        t.fessura([(s * .75, -.40), (s * 2.9, -.20)], .05)                                   # ipersostentatore
        for x in MOTORI:
            t.portello(s * (x - .11), .30, s * (x + .11), 1.05, '#77805a')
            t.fuliggine(s * x, 1.50, 1.5, .055, .6)
        t.rettangolo(s * .58, -.55, s * .92, 1.05, '#24281e', .7)                              # passerella
        t.graffi([(s * .6, 1.62), (s * 5.4, 1.2), (s * 5.4, 1.05), (s * .6, 1.3)], .32)
        t.graffi([(s * .55, 1.1), (s * 1.15, 1.1), (s * 1.15, -.5), (s * .55, -.5)], .38)
        t.fessura([(s * .2, -4.72), (s * 1.75, -4.62)], .055)                                # equilibratore
        t.pannello([(s * 1.0, -4.05), (s * 1.0, -4.9)], forza=.35)
        # punte d'ala nel colore del pilota
        t.poligono([(s * 4.86, 2), (s * 6, 2), (s * 6, -1.2), (s * 4.86, -1.2)], GIADA)
        t.poligono([(s * 4.72, 2), (s * 4.80, 2), (s * 4.80, -1.2), (s * 4.72, -1.2)], BIANCO)
    insegna(t, -3.78, .48, .68)
    insegna(t, 3.78, .48, .68)
    # muso: pannelli, portelli del motore, scarichi
    for y in (3.35, 2.25, 1.55, -1.25, -2.0, -2.75, -3.65):
        t.pannello([(-.7, y), (.7, y)])
    for s in (-1, 1):
        t.pannello([(s * .2, 3.6), (s * .24, 1.55)])
        t.fuliggine(s * .40, 1.9, 2.6, .10, .8)
    t.rivetti([(-.2, -1.3), (-.1, -3.8)], .18)
    t.rivetti([(.2, -1.3), (.1, -3.8)], .18)
    bocca_sopra(t)
    t.rettangolo(-.6, -3.44, .6, -2.96, BIANCO)                                             # fascia di coda
    t.rettangolo(-.6, -3.38, .6, -3.02, GIADA)
    t.invecchia(.9)

    g = Tela(-6, 6, -5.6, 4.6, 50, VENTRE, seme=42)
    for s in (-1, 1):
        for x in (1.2, 2.9, 4.3):
            g.pannello([(s * x, 1.5), (s * x, -.6)])
        g.poligono([(s * 4.86, 2), (s * 6, 2), (s * 6, -1.2), (s * 4.86, -1.2)], GIADA)
        insegna(g, s * 3.78, .48, .68)
        g.cerchio(s * 1.55, .55, .36, '#8b979d')                                             # ruote rientrate
    g.invecchia(1.0)

    l = Tela(-5.6, 4.6, -1.4, 1.8, 140, OLIVA, seme=43)
    mimetica(l, 1.5, .56, 431)
    onda = [(x, -.40 + .07 * np.sin(x * 2.3)) for x in np.linspace(-5.6, 4.6, 40)]
    l.poligono(onda + [(4.6, -1.4), (-5.6, -1.4)], VENTRE)
    for y in (3.35, 1.55, -1.25, -2.0, -3.65):
        l.pannello([(y, -.9), (y, .6)])
    l.pannello([(1.6, .12), (3.6, .12)])
    l.poligono([(3.0, .26), (.9, .10), (.9, .30)], '#241e18', .4, sfuma=.05)                  # fumo degli scarichi
    l.rettangolo(-3.44, -1.2, -2.96, .9, BIANCO)
    l.rettangolo(-3.38, -1.2, -3.02, .9, GIADA)
    insegna(l, -1.75, -.05, .42)
    l.testo(-.55, .12, '8', .42)
    l.fessura([(-4.72, .1), (-4.72, 1.5)])
    l.testo(-4.33, .93, '8', .22, GIADA)
    bocca_lato(l)
    l.invecchia(.8)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.16)
    giada = B.materiale('giada', GIADA, .36, .1, .3)
    # fusoliera: muso lungo e stretto, mento profondo del radiatore, dorso che scende dietro l'abitacolo
    F.fusoliera([(3.72, .37, .31, -.86, 2.2), (3.55, .46, .36, -.96, 2.4), (3.0, .51, .42, -.97, 2.5), (2.3, .52, .50, -.90, 2.4),
                 (1.5, .52, .55, -.80, 2.25), (.6, .54, .50, -.78, 2.2), (-.5, .52, .50, -.68, 2.2), (-1.3, .44, .62, -.55, 2.0),
                 (-2.4, .32, .48, -.36, 2.0), (-3.4, .21, .38, -.18, 2.0), (-4.4, .10, .30, 0, 2.0), (-5.05, .025, .18, .08, 2.0)], v)
    A.fai_ogiva(M, 0, 3.72, 0, .31, .66, giada)
    F.sfera(0, 3.72, -.58, .29, M.scuro, (1, .14, .95), 'presa')
    for x in (-.11, .11):
        F.scatola(x, 3.755, -.83, .025, .02, .50, M.acciaio, 0, nome='paratia')
    F.fusoliera([(2.95, .05, .46, .36, 2), (2.7, .11, .56, .36, 2.4), (1.95, .09, .58, .40, 2.2), (1.6, .03, .55, .45, 2)], v, nome='presa_carburatore')
    F.sfera(0, 2.93, .42, .07, M.scuro, (1.2, .3, .8), 'bocchetta')
    for s in (-1, 1):                                    # sei tubi di scarico per lato
        for i in range(6):
            y = 2.85 - i * .21
            F.cilindro((s * .40, y, .27), (s * .52, y - .15, .27), .048, M.bruciato, lati=12, nome='scarico')
    # ala bassa con diedro e raccordo
    F.ala(F.pianta_trapezia(5.69, 2.65, 1.30, 1.65, freccia=.42, diedro=6, z0=-.56, spess=(.145, .09), punta=.19), v)
    F.fusoliera([(1.8, .40, -.45, -.70, 2.2), (.9, .72, -.36, -.82, 2.2), (-.3, .68, -.36, -.76, 2.2), (-1.2, .42, -.22, -.6, 2.0), (-1.9, .16, -.1, -.4, 2)], v, nome='raccordo')
    # impennaggi
    F.ala(F.pianta_trapezia(1.95, 1.25, .66, -3.92, freccia=.34, z0=.20, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.15, -3.45, -5.10), (.42, -3.95, -5.25), (.75, -4.18, -5.31), (1.10, -4.36, -5.30), (1.35, -4.55, -5.18), (1.46, -4.82, -4.98))],
          v, specchia=False, verticale=True, nome='deriva')
    # abitacolo: parabrezza, cappottina scorrevole e finestrini posteriori
    A.abitacolo(M, 1.05, -.55, .34, .55)
    A.pilota(M, .12, .90, casco=B.materiale('casco', '#6b4a2c', .55), scala=.95)
    tel = B.materiale('telaio', '#838d68', .5)
    A.tettuccio(M, [(1.38, .14, .62, .42, 2.2), (1.02, .31, .93, .32, 2.3), (.60, .37, 1.09, .28, 2.4), (-.10, .37, 1.11, .28, 2.4), (-.62, .33, 1.01, .3, 2.3),
                    (-1.20, .22, .80, .35, 2.1), (-1.65, .07, .62, .42, 2)],
                montanti=(1.02, .62, -.38, -.72, -1.18), correnti=(62, 118, 14, 166), mat_telaio=tel, spessore=.05)
    # sei mitragliatrici alari, antenna, pitot, luci di via
    for s in (-1, 1):
        for x in MOTORI:
            z = -.56 + x * np.tan(np.radians(6))
            y = 1.65 - .42 * x / 5.69
            F.cilindro((s * x, y - .12, z), (s * x, y + .36, z), .048, M.brunito, lati=12)
        F.sfera(s * 5.58, .55, .03, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, -1.62, .55), (0, -1.70, 1.28), .032, M.brunito, r2=.014)
    F.cilindro((-4.85, 1.0, -.08), (-4.85, 1.75, -.08), .02, M.brunito)
    return dict(META)
