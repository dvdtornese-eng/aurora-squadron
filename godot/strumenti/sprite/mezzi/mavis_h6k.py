"""Kawanishi H6K "Mavis", grande idrovolante a scafo. Apertura 40 m, lunghezza 25,6 m: ala a parasole, quattro motori, due derive."""
import numpy as np
import bpy
import forme as F
import aereo as A
import banco as B
from tela import Tela

MOTORI = (-7.1, -3.0, 3.0, 7.1)          # assi dei Kinsei [DA VERIFICARE]
YM = 4.7                                 # labbro dei cofani
XF = 12.6                                # galleggianti
XD = 3.4                                 # derive
DY = 1.2                                 # il modello avanza di tanto: l'origine resta al centro dell'ingombro
META = dict(id='ghost', cartella='enemies', nome='H6K MAVIS', apertura_m=40.0, apertura_u=50, riquadro_u=(55, 40), verso=-1, virata=2, tonneau=False,
            eliche=[dict(x=x, y=YM + .2 + DY, z=2.45, r=1.6, pale=3) for x in MOTORI],
            perni=[(x, YM - 1 + DY) for x in MOTORI],
            bocche=[(0, 11.6 + DY), (0, -4.2 + DY), (0, -14.9 + DY)], punte_ala=[(-19.9, .4 + DY), (19.9, .4 + DY)],
            fumo=[(-7.1, 1.5 + DY), (-3.0, 1.5 + DY), (3.0, 1.5 + DY), (7.1, 1.5 + DY)])

CHIARO, NERO, BIANCO, ROSSO = '#9aa08c', '#1c2126', '#e9e4d6', '#a8322a'
LIM = (-20.4, 20.4, -15, 11.6)


def livrea():
    t = Tela(*LIM, 55, CHIARO, seme=51)
    t.macchie('#8d947f', 5.0, .5, .5, alfa=.6)
    t.macchie('#a9ad99', 3.0, .62, .4, alfa=.55)
    for s in (-1, 1):
        t.hinomaru(s * 15.3, .55, 1.72, .17)
        t.pannello([(s * 1.0, 1.7), (s * 19, .7)], False, .11)
        t.pannello([(s * 1.0, -.4), (s * 19, -.3)], False, .11)
        for x in (1.6, 5.0, 9.1, 11.4, 13.4, 17.9):
            t.pannello([(s * x, 2.9), (s * x, -2.2)], False, .1, .38)
        t.fessura([(s * 9.3, -1.55), (s * 9.3, -.85), (s * 18.2, -.3), (s * 19.0, -.7)], .17)      # alettoni
        t.fessura([(s * 1.4, -1.6), (s * 9.0, -1.25)], .13)
        t.graffi([(s * 1.2, 2.85), (s * 19, 1.6), (s * 19, 1.25), (s * 1.2, 2.35)], .26, .16)
        t.linea([(s * 1.55, 2.3), (s * 1.55, -1.6)], .12, ROSSO, .85)
        # piani di coda
        t.fessura([(s * .6, -12.45), (s * 5.0, -12.3)], .14)
        t.pannello([(s * 2.0, -10.7), (s * 2.0, -13.1)], False, .1)
    for x in MOTORI:
        t.rettangolo(x - .8, 3.15, x + .8, 5.2, NERO)                             # cofani
        t.rettangolo(x - .62, -.2, x + .62, 3.15, '#777d6c', .7, .08)             # dorso delle gondole
        t.pannello([(x - .7, 3.15), (x + .7, 3.15)], False, .12, .7)
        t.fuliggine(x + .5, 2.6, 4.6, .34, .8)
        t.fuliggine(x - .5, 2.2, 3.0, .20, .65)
    for y in (10.0, 8.2, -3.0, -5.2, -7.6, -9.6):
        t.pannello([(-1.2, y), (1.2, y)], False, .1, .5)
    t.poligono([(-.5, 10.5), (.5, 10.5), (.75, 8.1), (-.75, 8.1)], '#2a302a')       # antiriflesso davanti alla cabina
    t.invecchia(.85)
    g = Tela(*LIM, 28, '#a9ada0', seme=52)
    for s in (-1, 1):
        g.hinomaru(s * 15.3, .55, 1.72)
        for x in (5.0, 11.4, 17.9):
            g.pannello([(s * x, 2.9), (s * x, -2.2)], False, .14)
    for x in MOTORI:
        g.rettangolo(x - .8, 3.15, x + .8, 5.2, NERO)
        g.fuliggine(x, 2.8, 4.5, .4, .55)
    g.invecchia(1)
    l = Tela(-15, 11.6, -2.6, 5.2, 55, CHIARO, seme=53)
    l.macchie('#8d947f', 3.0, .5, .5, alfa=.6)
    l.rettangolo(-15, -2.6, 11.6, -.95, '#4a4f47', sfuma=.1)                        # carena
    l.linea([(-5, -.9), (11, -.9)], .14, '#2c302b')
    l.hinomaru(-8.1, .38, .66, .09)
    for y in (8.2, 5.0, 1.0, -3.0, -5.2, -9.6):
        l.pannello([(y, -2), (y, 1.4)], False, .1, .45)
    for x in np.arange(-2.6, 6, 1.35):
        l.cerchio(x, .35, .17, '#1e2a30')                                           # oblò
    l.rettangolo(-15, 3.6, -10, 4.05, ROSSO)                                        # banda sulle derive
    l.testo(-12.2, 2.75, 'O-45', .62, NERO)
    l.fessura([(-12.75, .6), (-12.75, 4.6)], .15)
    l.invecchia(.85)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.14)
    tel = B.materiale('telaio', '#747d6e', .55)
    montante = B.materiale('montante', '#6f766a', .45, .3)
    scarpone = B.materiale('scarpone', '#a4aa97', .45, .2)
    # scafo: largo, con la carena a spigolo e la coda che risale
    F.fusoliera([(11.3, .10, .55, .25, 2), (10.7, .68, .82, -.55, 2.2), (9.6, 1.02, 1.04, -1.15, 2.4), (7.4, 1.22, 1.22, -1.65, 2.8), (3.5, 1.32, 1.28, -1.95, 3.0),
                 (-1.5, 1.24, 1.24, -1.90, 3.0), (-3.8, 1.08, 1.18, -1.30, 2.6), (-7.0, .78, 1.18, -.40, 2.3), (-10.0, .54, 1.38, .40, 2.1), (-12.6, .40, 1.62, .82, 2),
                 (-14.0, .32, 1.68, 1.05, 2)], v)
    # torretta di prua, cabina, cupola dorsale, gocce laterali, torretta di coda
    A.tettuccio(M, [(11.0, .12, .74, .50, 2), (10.6, .50, 1.20, .45, 2.2), (9.8, .66, 1.52, .55, 2.3), (9.1, .55, 1.42, .65, 2.2), (8.7, .2, 1.15, .8, 2)],
                montanti=(10.6, 9.9, 9.2), correnti=(50, 90, 130, 12, 168), mat_telaio=tel, spessore=.13)
    A.abitacolo(M, 7.7, 5.3, .72, 1.30)
    for s in (-1, 1):
        A.pilota(M, 6.6, 1.55, x=s * .38, schienale=False)
    A.tettuccio(M, [(8.3, .25, 1.24, .9, 2.3), (7.7, .80, 1.78, .8, 2.6), (6.4, .90, 1.92, .8, 2.8), (5.0, .84, 1.82, .8, 2.6), (4.2, .4, 1.35, .9, 2)],
                montanti=(7.7, 7.0, 6.3, 5.6, 5.0), correnti=(58, 90, 122, 18, 162), mat_telaio=tel, spessore=.13)
    F.anello(0, -3.7, 1.18, .70, .10, tel)
    F.sfera(0, -3.7, 1.15, .70, M.vetro, (1, 1.2, .8), 'cupola')
    F.cilindro((0, -3.9, 1.6), (0, -5.4, 1.75), .09, M.brunito)
    for s in (-1, 1):
        F.sfera(s * .88, -5.9, .35, .52, M.vetro, (.95, 1.8, .9), 'goccia')
        A._nastro([(s * (.88 + .5 * np.sin(a)), -5.9 + .94 * np.cos(a), .35) for a in np.linspace(.1, np.pi - .1, 16)], .11, tel)
    A.tettuccio(M, [(-13.9, .34, 1.70, 1.03, 2), (-14.4, .32, 1.66, 1.06, 2), (-14.8, .12, 1.48, 1.22, 2)],
                montanti=(-13.95, -14.45), correnti=(45, 90, 135, 0, 180), mat_telaio=tel, spessore=.11)
    F.cilindro((0, -14.6, 1.35), (0, -15.3, 1.35), .09, M.brunito)
    F.cilindro((0, 10.7, .9), (0, 11.9, .9), .08, M.brunito)
    # ala a parasole
    za = 2.35
    F.ala(F.pianta_trapezia(20.0, 5.5, 2.7, 3.1, freccia=1.35, diedro=1.6, z0=za, spess=(.15, .09), punta=.12), v)
    for x in MOTORI:
        z = za + abs(x) * np.tan(np.radians(1.6)) + .05
        A.motore_radiale(M, YM, .72, 1.45, v, x=x, z=z, ogiva=(.24, .42), cilindri=14)
        F.fusoliera([(3.3, .68, z + .68, z - .68, 2), (2.0, .62, z + .66, z - .66, 2), (.4, .40, z + .52, z - .40, 2), (-1.1, .03, z + .30, z + .16, 2)],
                    v, x0=x, nome='gondola')
    # castello centrale e montanti di forza fino allo scafo
    for s in (-1, 1):
        for y0, y1 in ((2.4, 2.2), (-.6, -.4)):
            F.cilindro((s * .75, y0, 1.05), (s * 1.5, y1, za), .13, montante)
        F.cilindro((s * 1.2, 1.7, -.9), (s * 7.2, 1.8, za), .17, montante)
        F.cilindro((s * 1.2, -.6, -.9), (s * 7.2, -.5, za), .17, montante)
        # galleggianti con le loro gambe
        A.galleggiante(M, s * XF, 5.0, -.4, -1.25, .60, 1.05, scarpone)
        for y in (2.6, .5):
            F.cilindro((s * XF, y, -.9), (s * (XF - .6), y, za + .2), .13, montante)
            F.cilindro((s * XF, y, -.9), (s * (XF + 1.3), y, za + .2), .10, montante)
        F.sfera(s * 19.8, .8, za + .6, .15, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    # impennaggi: piano alto con due derive
    F.ala(F.pianta_trapezia(5.6, 2.75, 1.60, -10.5, freccia=.55, z0=1.75, spess=(.11, .08), punta=.22), v, camber=0)
    for s in (-1, 1):
        F.ala([(z, le, te, s * XD, .13) for z, le, te in ((1.35, -11.1, -13.4), (2.4, -11.35, -13.6), (3.5, -11.75, -13.65), (4.3, -12.15, -13.5), (4.65, -12.6, -13.25))],
              v, specchia=False, verticale=True, nome='deriva')
    # albero dell'antenna
    F.cilindro((0, 4.0, 1.3), (0, 3.9, 2.0), .08, M.brunito)
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        if o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
            o.location.y += DY
    return dict(META)
