"""Grumman F4F-4 Wildcat di Vega Moretti. Apertura 11,58 m, lunghezza 8,76 m: tozzo, ali quasi rettangolari."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='wildcat', cartella='aircraft', nome='F4F WILDCAT', apertura_m=11.58, apertura_u=46, riquadro_u=(52, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=4.12, z=0, r=1.49, pale=3)],
            bocche=[(-2.55, 2.0), (2.55, 2.0), (-2.95, 2.0), (2.95, 2.0)], punte_ala=[(-5.7, .7), (5.7, .7)], fumo=[(0, 2.4)])


def livrea(blu='#3f5f7a', grigio='#b4b8b4', accento='#d8402f'):
    t = Tela(-6, 6, -5, 4.6, 120, blu, seme=5)
    t.macchie('#4b6d88', 2.6, .5, .5, alfa=.55)
    for s in (-1, 1):
        t.pannello([(s * .7, 1.35), (s * 5.6, 1.3)])
        t.pannello([(s * .7, .45), (s * 5.6, .62)])
        for x in (1.35, 2.15, 3.3, 4.05, 4.75, 5.3):
            t.pannello([(s * x, 2.1), (s * x, -.3)], forza=.3)
            t.rivetti([(s * (x + .1), 1.9), (s * (x + .1), -.1)], .2)
        t.fessura([(s * 1.75, 2.2), (s * 1.75, -.4)], .055)                    # cerniera dell'ala ripiegabile
        t.fessura([(s * 3.4, -.3), (s * 3.4, .22), (s * 5.45, .42), (s * 5.55, .05)])
        t.fessura([(s * .8, .12), (s * 3.35, .18)], .05)
        for x in (2.55, 2.95, 3.7):
            t.portello(s * (x - .16), .78, s * (x + .16), 1.5, '#5b7a92')
        t.rettangolo(s * .68, -.35, s * 1.0, 1.8, '#1d2429', .75)               # passerella antiscivolo
        t.fessura([(s * .28, -3.62), (s * 1.95, -3.52)], .06)
        t.pannello([(s * 1.05, -2.95), (s * 1.05, -4.2)], forza=.35)
        t.graffi([(s * .7, 2.25), (s * 5.6, 2.0), (s * 5.6, 1.82), (s * .7, 1.85)], .34)
        t.graffi([(s * .66, 1.7), (s * 1.3, 1.7), (s * 1.3, -.3), (s * .66, -.3)], .40)
        for x in (2.55, 2.95):
            t.fuliggine(s * x, 1.85, 1.3, .06, .6)
        t.fuliggine(s * .42, 1.75, 2.8, .15, .7)
        # punte d'ala nel colore del pilota: si riconosce anche in mezzo al fuoco
        t.poligono([(s * 5.02, 2.4), (s * 6, 2.4), (s * 6, -.6), (s * 5.02, -.6)], accento)
        t.poligono([(s * 4.86, 2.4), (s * 4.96, 2.4), (s * 4.96, -.6), (s * 4.86, -.6)], '#eceae2')
    t.stella_usa(-3.95, 1.02, .80)
    t.stella_usa(3.95, 1.02, .80)
    t.rettangolo(-.9, 3.72, .9, 4.6, accento)                                  # labbro del cofano
    t.rettangolo(-.9, 3.62, .9, 3.72, '#eceae2')
    for y in (2.75, 2.2, 1.6, -.9, -1.7, -2.5):
        t.pannello([(-.75, y), (.75, y)])
    t.pannello([(-.4, 2.7), (-.4, 1.5)])
    t.pannello([(.4, 2.7), (.4, 1.5)])
    t.rettangolo(-.6, -3.02, .6, -2.62, '#eceae2')
    t.rettangolo(-.6, -2.98, .6, -2.66, accento)
    t.rivetti([(-.22, -1), (-.12, -3.6)], .18)
    t.rivetti([(.22, -1), (.12, -3.6)], .18)
    t.invecchia(.9)
    g = Tela(-6, 6, -5, 4.6, 50, grigio, seme=6)
    for s in (-1, 1):
        for x in (1.75, 3.3, 4.75):
            g.pannello([(s * x, 2.1), (s * x, -.3)])
        g.poligono([(s * 5.02, 2.4), (s * 6, 2.4), (s * 6, -.6), (s * 5.02, -.6)], accento)
    g.stella_usa(3.95, 1.02, .80)
    g.stella_usa(-3.95, 1.02, .80)
    for s in (-1, 1):
        g.cerchio(s * .45, 1.7, .34, '#2a2d2f')
    g.rettangolo(-.9, 3.62, .9, 4.6, accento)
    g.invecchia(1)
    l = Tela(-5, 4.6, -1.4, 2.1, 110, blu, seme=7)
    l.rettangolo(-5, -1.4, 4.6, -.30, grigio, sfuma=.09)
    l.rettangolo(3.72, -1.4, 4.6, 2, accento)
    l.rettangolo(3.62, -1.4, 3.72, 2, '#eceae2')
    l.stella_usa(-1.35, .02, .50)
    l.testo(-.35, .05, '7', .55)
    l.rettangolo(-3.02, -1, -2.62, .8, '#eceae2')
    l.rettangolo(-2.98, -1, -2.66, .8, accento)
    for y in (2.75, 2.2, 1.6, -.9, -2.0):
        l.pannello([(y, -.9), (y, .8)])
    l.fessura([(-3.85, .1), (-3.85, 1.7)])
    l.fuliggine(0, 0, .01, .01, 0)
    l.testo(-3.66, .92, 'VF-7', .24)
    l.invecchia(.9)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(**kw), lustro=.18)
    A.motore_radiale(M, 4.0, .70, 1.28, v, ogiva=(.17, .22), mat_ogiva=M.acciaio, cilindri=14)
    F.fusoliera([(2.75, .66, .68, -.70, 2.1), (2.1, .68, .68, -.80, 2.15), (1.4, .67, .62, -.82, 2.2), (.4, .62, .55, -.76, 2.2), (-.7, .52, .55, -.62, 2.1),
                 (-1.8, .38, .50, -.42, 2.0), (-2.9, .24, .42, -.20, 2.0), (-3.7, .13, .34, -.02, 2.0), (-4.45, .03, .2, .1, 2.0)], v)
    F.ala(F.pianta_trapezia(5.79, 2.42, 1.86, 2.18, freccia=.10, diedro=0, z0=-.04, ginocchio=(.30, 5), spess=(.15, .09), punta=.10), v)
    F.ala(F.pianta_trapezia(2.08, 1.42, .95, -2.88, freccia=.22, z0=.26, spess=(.10, .08), punta=.28), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.2, -2.3, -4.35), (.6, -2.95, -4.48), (1.0, -3.22, -4.52), (1.4, -3.45, -4.48), (1.6, -3.65, -4.38), (1.68, -3.9, -4.2))],
          v, specchia=False, verticale=True, nome='deriva')
    A.abitacolo(M, 1.35, -.35, .40, .60)
    A.pilota(M, .38, .98, casco=B.materiale('casco', '#6b4a2c', .55))
    tel = B.materiale('telaio', '#7c95a8', .5)
    A.tettuccio(M, [(1.62, .16, .68, .45, 2.2), (1.30, .36, .98, .35, 2.4), (.85, .42, 1.18, .3, 2.5), (.1, .42, 1.20, .3, 2.5), (-.45, .36, 1.02, .3, 2.3), (-.85, .2, .72, .4, 2)],
                montanti=(1.30, .85, .1, -.42), correnti=(62, 118, 14, 166), mat_telaio=tel, spessore=.05)
    for s in (-1, 1):
        for x in (2.55, 2.95, 3.7):
            F.cilindro((s * x, 1.95, .06), (s * x, 2.28, .06), .045, M.brunito)
        F.cilindro((s * .52, 2.75, -.42), (s * .60, 2.4, -.46), .07, M.bruciato)
        F.sfera(s * 5.66, 1.5, .28, .05, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
        F.cilindro((s * .34, 2.05, -.62), (s * .36, 1.3, -.62), .3, M.gomma)
    F.cilindro((.0, -.95, .5), (.0, -1.0, 1.35), .035, M.brunito, r2=.015)
    F.cilindro((-5.2, 2.0, .25), (-5.2, 2.55, .25), .02, M.brunito)
    return dict(META)
