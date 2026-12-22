"""Kyushu J7W Shinden di Sora Tanigawa. Apertura 11,11 m, lunghezza 9,66 m: vola «al contrario», con le alette davanti e l'elica dietro."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='shinden', cartella='aircraft', nome='J7W SHINDEN', apertura_m=11.11, apertura_u=46, riquadro_u=(52, 46), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=-4.02, z=0, r=1.62, pale=6)],
            bocche=[(-.16, 4.9), (.16, 4.9), (-.26, 4.6), (.26, 4.6)],
            punte_ala=[(-5.45, -2.0), (5.45, -2.0)], fumo=[(0, -2.6)], tagli_u=dict(ala=6.0, muso=.30, coda=.80))

VERDE, VENTRE, CILIEGIO, BIANCO, GIALLO = '#33513f', '#b3b7aa', '#ff8fb3', '#eceae2', '#d3a02e'


def fiore(t, x, y, r):
    """Fior di ciliegio a cinque petali."""
    for i in range(5):
        a = np.pi / 2 + i * 2 * np.pi / 5
        t.cerchio(x + .55 * r * np.cos(a), y + .55 * r * np.sin(a), .46 * r, CILIEGIO)
    t.cerchio(x, y, .24 * r, '#c2325e')


def livrea():
    t = Tela(-5.8, 5.8, -5.2, 5.2, 118, VERDE, seme=81)
    t.macchie('#2b4536', 1.2, .55, .12, alfa=.6)
    for s in (-1, 1):
        # l'ala va indietro: il bordo d'entrata parte da (.5, .35) e arriva a (5.5, -1.75)
        le = lambda x: .55 - .42 * x
        te = lambda x: -2.05 - .165 * x
        t.pannello([(s * .6, le(.6) - .55), (s * 5.2, le(5.2) - .35)])
        t.pannello([(s * .6, te(.6) + .75), (s * 5.2, te(5.2) + .45)])
        for x in (1.2, 1.9, 3.3, 4.0, 4.7):
            t.pannello([(s * x, le(x)), (s * x, te(x))], forza=.3)
            t.rivetti([(s * (x + .1), le(x) - .1), (s * (x + .1), te(x) + .2)], .2)
        t.fessura([(s * 2.95, te(2.95)), (s * 2.95, te(2.95) + .55), (s * 5.0, te(5.0) + .42), (s * 5.1, te(5.1))])
        t.fessura([(s * .8, te(.8) + .45), (s * 2.3, te(2.3) + .42)], .05)
        t.poligono([(s * .75, le(.75) + .05), (s * 2.3, le(2.3) + .05), (s * 2.3, le(2.3) - .2), (s * .75, le(.75) - .2)], GIALLO)      # bordo giallo di riconoscimento
        t.graffi([(s * .6, le(.6)), (s * 5, le(5)), (s * 5, le(5) - .2), (s * .6, le(.6) - .25)], .32)
        t.graffi([(s * .55, .1), (s * 1.2, -.1), (s * 1.2, -1.8), (s * .55, -1.8)], .36)
        t.hinomaru(s * 3.65, -1.78, .62, .09)
        t.poligono([(s * 4.72, 1), (s * 6, 1), (s * 6, -4), (s * 4.72, -4)], CILIEGIO)
        t.poligono([(s * 4.58, 1), (s * 4.66, 1), (s * 4.66, -4), (s * 4.58, -4)], BIANCO)
        # alette davanti
        t.poligono([(s * 1.42, 5), (s * 2.3, 5), (s * 2.3, 2.6), (s * 1.42, 2.6)], CILIEGIO)
        t.poligono([(s * 1.32, 5), (s * 1.38, 5), (s * 1.38, 2.6), (s * 1.32, 2.6)], BIANCO)
        t.fessura([(s * .35, 3.32), (s * 1.9, 3.24)], .05)
        t.fuliggine(s * .20, 4.35, 1.6, .06, .7)
        fiore(t, s * 1.55, -.95, .34)
    for y in (4.2, 3.0, 2.2, 1.5, -1.0, -1.8, -2.6, -3.3):
        t.pannello([(-.62, y), (.62, y)])
    t.rivetti([(-.24, -1.1), (-.24, -3.2)], .18)
    t.rivetti([(.24, -1.1), (.24, -3.2)], .18)
    t.rettangolo(-.7, 2.42, .7, 2.86, BIANCO)
    t.rettangolo(-.7, 2.47, .7, 2.81, CILIEGIO)
    for i in range(4):                                                       # griglie del motore, sul dorso
        t.rettangolo(-.22, -2.05 - i * .18, .22, -1.96 - i * .18, '#101312')
    t.invecchia(.9)

    g = Tela(-5.8, 5.8, -5.2, 5.2, 50, VENTRE, seme=82)
    for s in (-1, 1):
        g.poligono([(s * 4.72, 1), (s * 6, 1), (s * 6, -4), (s * 4.72, -4)], CILIEGIO)
        g.poligono([(s * 1.42, 5), (s * 2.3, 5), (s * 2.3, 2.6), (s * 1.42, 2.6)], CILIEGIO)
        g.hinomaru(s * 3.65, -1.78, .62)
        for x in (1.2, 1.9, 3.3):
            g.pannello([(s * x, 0), (s * x, -2.6)])
        g.cerchio(s * 1.9, -1.2, .34, '#8c9184')
    g.invecchia(1.0)

    l = Tela(-5.2, 5.2, -1.4, 1.9, 130, VERDE, seme=83)
    l.rettangolo(-5.2, -1.4, 5.2, -.32, VENTRE, sfuma=.06)
    for y in (4.2, 3.0, 1.5, -1.0, -1.8, -2.6, -3.3):
        l.pannello([(y, -.8), (y, .7)])
    l.rettangolo(2.42, -1.2, 2.86, .9, BIANCO)
    l.rettangolo(2.47, -1.2, 2.81, .9, CILIEGIO)
    l.testo(2.02, .02, '3', .42)
    l.rettangolo(-3.7, .72, -1.4, 1.9, CILIEGIO)                              # cima delle derive
    l.rettangolo(-3.7, .64, -1.4, .72, BIANCO)
    l.invecchia(.8)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.18)
    # fusoliera: sottile davanti, piena attorno al motore in coda
    F.fusoliera([(4.62, .04, .06, -.10, 2.0), (4.45, .20, .18, -.26, 2.1), (3.9, .34, .30, -.42, 2.3), (3.0, .43, .42, -.54, 2.3), (2.0, .50, .54, -.62, 2.2),
                 (1.0, .55, .60, -.66, 2.2), (0, .58, .64, -.68, 2.1), (-1.2, .62, .74, -.70, 2.0), (-2.4, .62, .70, -.66, 2.0),
                 (-3.2, .52, .55, -.55, 2.0), (-3.75, .40, .40, -.42, 2.0), (-3.92, .36, .36, -.38, 2.0)], v)
    F.cilindro((0, -3.90, 0), (0, -3.96, 0), .37, M.scuro)
    og = B.materiale('ogiva', CILIEGIO, .36, .05, .3)
    q = np.linspace(0, 1, 9)                                               # ogiva rivolta indietro
    F.fusoliera([(-3.95 - .72 * t, .34 * np.sqrt(max(1e-4, 1 - t * t)), .34 * np.sqrt(max(1e-4, 1 - t * t)), -.34 * np.sqrt(max(1e-4, 1 - t * t)), 2) for t in q], og, nome='ogiva', passi=20)
    # ala a freccia e raccordo
    F.ala(F.pianta_trapezia(5.55, 2.62, 1.22, .55, freccia=2.30, diedro=2.5, z0=-.30, spess=(.13, .09), punta=.12), v)
    F.fusoliera([(.9, .42, -.20, -.44, 2.2), (0, .78, -.12, -.54, 2.2), (-1.4, .80, -.10, -.52, 2.2), (-2.6, .55, -.05, -.42, 2.0), (-3.3, .3, 0, -.3, 2)], v, nome='raccordo')
    # alette davanti
    F.ala(F.pianta_trapezia(1.92, .92, .60, 3.92, freccia=.14, z0=.02, spess=(.11, .08), punta=.24), v, camber=.01)
    # due derive a meta' ala, che sporgono dietro
    for s in (-1, 1):
        d = F.ala([(h, a, b, 0, .09) for h, a, b in ((-.60, -2.10, -3.05), (-.42, -1.55, -3.30), (-.12, -1.10, -3.42), (.2, -1.35, -3.50), (.62, -1.80, -3.55), (.98, -2.25, -3.52))],
                  v, specchia=False, verticale=True, nome='deriva')[0]
        d.location.x = s * 2.62
    A.abitacolo(M, 1.62, .28, .34, .60)
    A.pilota(M, .88, .98, casco=B.materiale('casco', '#5a3a22', .55), scala=.95)
    A.tettuccio(M, [(1.90, .14, .68, .48, 2.2), (1.55, .30, 1.02, .36, 2.2), (1.15, .36, 1.18, .32, 2.2), (.60, .37, 1.20, .32, 2.2), (.10, .33, 1.08, .36, 2.1), (-.45, .20, .88, .44, 2), (-.75, .08, .78, .5, 2)],
                montanti=(1.55, 1.12, .62, .12), correnti=(60, 120, 14, 166), mat_telaio=B.materiale('telaio', '#4c6a56', .5), spessore=.05)
    for x, y, z in ((-.16, 4.05, .12), (.16, 4.05, .12), (-.26, 3.8, -.10), (.26, 3.8, -.10)):         # quattro cannoni da 30 mm nel muso
        F.cilindro((x, y, z), (x, y + .75, z), .06, M.brunito, lati=14)
        F.cilindro((x, y + .70, z), (x, y + .85, z), .075, M.acciaio, lati=14)
    for s in (-1, 1):
        F.sfera(s * 5.42, -1.95, -.04, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
        F.fusoliera([(-.55, .06, .20, .02, 2), (-.8, .16, .30, -.14, 2.2), (-1.7, .15, .28, -.12, 2.2), (-2.5, .04, .2, .0, 2)], v, x0=s * .66, nome='presa')   # prese d'aria ai lati
        F.sfera(s * .66, -.60, .08, .13, M.scuro, (1, .3, 1), 'bocca_presa')
    F.cilindro((0, 4.55, -.05), (0, 5.05, -.05), .022, M.brunito)
    return dict(META)
