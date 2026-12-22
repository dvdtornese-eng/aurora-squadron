"""Bell P-39D Airacobra di Aiko Kato. Apertura 10,36 m, lunghezza 9,2 m: motore dietro il pilota, muso affilato."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='airacobra', cartella='aircraft', nome='P-39 AIRACOBRA', apertura_m=10.36, apertura_u=43, riquadro_u=(48, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=4.02, z=0, r=1.58, pale=3)],
            bocche=[(0, 5.0), (-.13, 3.8), (.13, 3.8), (-2.25, 2.0), (2.25, 2.0), (-2.6, 1.96), (2.6, 1.96)],
            punte_ala=[(-5.1, .95), (5.1, .95)], fumo=[(0, -.9)])

OLIVA, MEDIO, GRIGIO, CELESTE, BIANCO = '#4a5637', '#627843', '#a3a9a8', '#73dfff', '#eceae2'


def insegna(t, x, y, r):
    """La coccarda australiana del Pacifico: azzurro e bianco, senza rosso."""
    t.coccarda(x, y, r, [(1, '#eceae2'), (.94, '#24508f'), (.50, '#eceae2')])


def rett(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def livrea():
    t = Tela(-5.4, 5.4, -5, 4.8, 120, OLIVA, seme=51)
    t.macchie('#556040', 2.2, .5, .5, alfa=.6)
    for s in (-1, 1):
        # bordi sfumati di verde medio su ali e piani di coda
        t.spruzzi(MEDIO, 260, (.07, .2), zona=[(s * .5, 2.05), (s * 5.3, 1.75), (s * 5.3, 1.3), (s * 3.4, 1.55), (s * .5, 1.6)], alfa=.9)
        t.spruzzi(MEDIO, 260, (.07, .2), zona=[(s * .5, -.3), (s * 2.5, -.05), (s * 5.3, .65), (s * 5.3, .1), (s * .5, -.9)], alfa=.9)
        t.spruzzi(MEDIO, 90, (.06, .14), zona=rett(s * 1.45, -4.55, s * 2.1, -3.2), alfa=.9)
        t.pannello([(s * .5, 1.15), (s * 4.95, 1.2)])
        t.pannello([(s * .5, .4), (s * 4.95, .78)])
        for x in (1.05, 1.9, 2.8, 3.55, 4.3):
            t.pannello([(s * x, 1.85), (s * x, -.2)], forza=.35)
            t.rivetti([(s * (x + .1), 1.65), (s * (x + .1), .05)], .2)
        t.fessura([(s * 2.75, -.25), (s * 2.75, .2), (s * 4.7, .68), (s * 4.9, .42)])
        t.fessura([(s * .6, -.22), (s * 2.65, .02)], .05)
        t.portello(s * 1.3, .55, s * 1.75, 1.2, '#69754c')
        for x in (2.25, 2.6):
            t.portello(s * (x - .12), .75, s * (x + .12), 1.6, '#69754c')
        t.linea([(s * .55, 1.99), (s * 1.3, 1.95)], .13, '#14181a')              # presa dei radiatori
        t.fessura([(s * .2, -3.95), (s * 1.85, -3.92)], .055)
        t.pannello([(s * 1.0, -3.25), (s * 1.0, -4.3)], forza=.35)
        t.graffi([(s * .5, 2.05), (s * 5.0, 1.65), (s * 5.0, 1.45), (s * .5, 1.75)], .34)
        t.graffi([(s * .46, 1.4), (s * .95, 1.4), (s * .95, -.5), (s * .46, -.5)], .42)
        t.fuliggine(s * .44, -.3, 2.4, .14, .85)
        t.fuliggine(s * 2.25, 1.7, 1.2, .06, .5)
        # punte d'ala celesti con filetto bianco
        t.poligono(rett(s * 4.5, -.5, s * 5.4, 2.4), CELESTE)
        t.poligono(rett(s * 4.36, -.5, s * 4.45, 2.4), BIANCO)
        insegna(t, s * 3.45, .92, .68)
    for y in (3.55, 2.75, 1.95, -.35, -1.5, -2.2, -3.4):
        t.pannello([(-.55, y), (.55, y)])
    t.pannello([(-.27, 3.5), (-.22, 1.95)])
    t.pannello([(.27, 3.5), (.22, 1.95)])
    for s in (-1, 1):
        t.linea([(s * .13, 3.5), (s * .13, 2.7)], .05, '#0d100c')
        t.rivetti([(s * .3, -.6), (s * .12, -3.5)], .18)
    for i in range(6):                                                          # sfoghi del motore sul dorso
        t.linea([(-.2, -1.15 - .14 * i), (.2, -1.15 - .14 * i)], .045, '#1d2318')
    t.rettangolo(-.5, -3.02, .5, -2.55, BIANCO)
    t.invecchia(.9)
    g = Tela(-5.4, 5.4, -5, 4.8, 50, GRIGIO, seme=52)
    for s in (-1, 1):
        for x in (1.05, 2.8, 4.3):
            g.pannello([(s * x, 1.85), (s * x, -.2)])
        g.poligono(rett(s * 4.5, -.5, s * 5.4, 2.4), CELESTE)
        insegna(g, s * 3.45, .92, .68)
    g.rettangolo(-.5, -3.02, .5, -2.55, BIANCO)
    g.fuliggine(0, -.5, 2.6, .3, .6)
    g.invecchia(1)
    l = Tela(-5, 4.8, -1.4, 2.0, 120, OLIVA, seme=53)
    l.rettangolo(-5, -1.4, 4.8, -.28, GRIGIO, sfuma=.07)
    for y in (3.55, 2.75, 1.95, -.35, -1.5, -2.2, -3.4):
        l.pannello([(y, -.8), (y, .75)])
    l.fuliggine(0, 0, .01, .01, 0)
    for i in range(3):
        l.linea([(-.4 - .3 * i, .2), (-1.8 - .3 * i, .12 - .05 * i)], .07, '#22201a', .55)
    # la portiera da automobile, celeste
    porta = [(.2, -.3), (1.3, -.3), (1.36, .25), (1.22, .55), (.34, .55), (.2, .3)]
    l.poligono(porta, CELESTE)
    l.pannello(porta, True, .035, .9)
    l.linea([(.28, -.06), (.42, -.06)], .045, '#20282a')                       # maniglia
    l.poligono([(.82, .46), (1.08, .13), (.82, -.2), (.56, .13)], BIANCO)          # rombo di Aiko (simmetrico: si legge dai due lati)
    l.poligono([(.82, .3), (.95, .13), (.82, -.04), (.69, .13)], '#14323c')
    l.rettangolo(-3.02, -1, -2.55, 1.0, BIANCO)
    insegna(l, -1.85, .02, .42)
    l.fessura([(-4.05, .1), (-4.05, 1.45)])
    l.invecchia(.8)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.16)
    celeste = B.materiale('celeste', CELESTE, .35, .1, .3)
    F.fusoliera([(3.95, .29, .29, -.30, 2), (3.3, .39, .36, -.46, 2.1), (2.4, .46, .46, -.66, 2.2), (1.4, .50, .54, -.76, 2.3), (.3, .51, .58, -.76, 2.3),
                 (-.6, .49, .66, -.66, 2.2), (-1.4, .40, .58, -.52, 2.1), (-2.4, .28, .42, -.34, 2), (-3.4, .16, .32, -.14, 2), (-4.45, .03, .2, .08, 2)], v)
    A.fai_ogiva(M, 0, 3.94, 0, .31, .62, celeste)
    F.anello(0, 3.93, 0, .30, .016, M.brunito, 'y')
    F.cilindro((0, 4.45, 0), (0, 4.74, 0), .075, M.acciaio)          # cannone da 37 mm nel mozzo
    F.cilindro((0, 4.7, 0), (0, 5.02, 0), .052, M.brunito)
    F.ala(F.pianta_trapezia(5.18, 2.62, 1.18, 1.95, freccia=.33, diedro=4, z0=-.45, spess=(.145, .09), punta=.19), v)
    F.fusoliera([(2.2, .3, -.3, -.6, 2.2), (1.3, .68, -.28, -.70, 2.3), (0, .66, -.3, -.68, 2.3), (-1.0, .4, -.2, -.55, 2)], v, nome='raccordo')
    # coda: piano tondo e deriva
    F.ala(F.pianta_trapezia(1.98, 1.18, .64, -3.2, freccia=.25, z0=.14, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.15, -2.85, -4.5), (.45, -3.2, -4.66), (.85, -3.48, -4.7), (1.2, -3.72, -4.66), (1.45, -3.95, -4.55), (1.55, -4.2, -4.4))],
          v, specchia=False, verticale=True, nome='deriva')
    # abitacolo avanzato, tettuccio a goccia
    A.abitacolo(M, 1.55, .05, .34, .56)
    A.pilota(M, .72, .90, scala=.95)
    tel = B.materiale('telaio', '#7d8a6a', .5)
    A.tettuccio(M, [(1.85, .14, .60, .42, 2.2), (1.45, .32, .95, .34, 2.3), (1.0, .39, 1.15, .3, 2.4), (.45, .39, 1.16, .3, 2.4), (-.05, .31, .97, .3, 2.2), (-.5, .15, .72, .4, 2)],
                montanti=(1.45, .98, .25), correnti=(68, 112, 12, 168), mat_telaio=tel, spessore=.05)
    # presa d'aria del motore dietro il tettuccio
    F.fusoliera([(-.52, .14, .84, .52, 2.6), (-.72, .17, .86, .50, 2.6), (-1.15, .11, .70, .45, 2.2), (-1.5, .02, .55, .45, 2)], v, nome='presa')
    F.scatola(0, -.505, .66, .21, .05, .13, M.scuro, .02, nome='bocca_presa')
    for s in (-1, 1):
        for i in range(6):
            y = -.28 - .2 * i
            F.cilindro((s * .44, y, .14), (s * .60, y - .14, .15), .058, M.bruciato)
            F.sfera(s * .605, y - .147, .15, .038, M.scuro)
        F.cilindro((s * .13, 3.0, .31), (s * .13, 3.78, .31), .034, M.brunito)
        for x in (2.25, 2.6):
            z = -.45 + x * np.tan(np.radians(4))
            F.cilindro((s * x, 1.7, z), (s * x, 2.1 - (x - 2.25) * .1, z), .038, M.brunito)
        F.sfera(s * 5.08, 1.12, -.09, .05, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, -1.6, .5), (0, -1.68, 1.3), .03, M.brunito, r2=.013)
    F.cilindro((-4.0, 1.5, -.18), (-4.0, 2.1, -.18), .02, M.brunito)
    return dict(META)
