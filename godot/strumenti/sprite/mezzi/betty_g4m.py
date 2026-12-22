"""Mitsubishi G4M1 "Betty", bombardiere bimotore. Apertura 24,89 m, lunghezza 20 m: fusoliera a sigaro, muso e coda vetrati.
Due soggetti dalla stessa forma: 'titan' (nemico) e 'nightwing' (boss, piu' grande e con livrea piu' ricca); stato 'distrutto'."""
import numpy as np
import bpy
from PIL import ImageDraw
import forme as F
import aereo as A
import banco as B
from tela import Tela

XM, YM = 3.45, 4.90          # asse dei motori e labbro dei cofani [DA VERIFICARE l'interasse]
DY = .6                      # tutto il modello avanza di tanto: l'origine resta al centro dell'ingombro
_PUNTI = dict(eliche=[dict(x=s * XM, y=YM + .22 + DY, z=0, r=1.70, pale=3) for s in (-1, 1)],
              perni=[(-XM, YM - .9 + DY), (XM, YM - .9 + DY)],
              bocche=[(0, 9.45 + DY), (0, -3.6 + DY), (0, -11.75 + DY)], punte_ala=[(-12.4, -.1 + DY), (12.4, -.1 + DY)],
              fumo=[(-XM, 1.0 + DY), (XM, 1.0 + DY), (0, -3.0 + DY)])
META = dict(id='titan', cartella='enemies', nome='G4M BETTY', apertura_m=24.89, apertura_u=78, riquadro_u=(84, 75), verso=-1,
            virata=2, tonneau=False, stati=('distrutto',), tagli_u=dict(muso=.19), **_PUNTI)
META_BOSS = dict(META, id='nightwing', cartella='bosses', nome='BETTY BOMBER FORMATION', apertura_u=124, riquadro_u=(132, 117))

GRIGIO, VERDE, MARRONE, VENTRE = '#8e9488', '#3f5238', '#6b5a3c', '#a4a798'
BIANCO, NERO, CARBONE = '#e6e2d3', '#1c2126', '#16130f'
LIM = (-12.8, 12.8, -11.8, 9.4)
# squarci sull'ala sinistra e sul tronco (stato distrutto): centro x, y, raggio
SQUARCI = [(-7.3, -.35, 1.15), (-9.9, .10, .62), (-5.3, -1.30, .66), (.35, -5.0, .52)]


def _strappo(x, y, r, seme, n=19):
    """Contorno sfrangiato e irregolare di uno squarcio."""
    rng = np.random.default_rng(seme)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + rng.uniform(-.12, .12, n)
    q = r * rng.uniform(.55, 1.2, n) * (1 + .3 * np.cos(a - rng.uniform(0, 6)))
    return [(x + q[i] * np.cos(a[i]) * 1.15, y + q[i] * np.sin(a[i]) * .75) for i in range(n)]


def _brucia(t, forza=1.0):
    """Vernice carbonizzata a chiazze, fuliggine e, dove serve, lamiera nuda annerita."""
    t.macchie('#3a2a1e', 2.6, .46, .35, seme=71, alfa=.85 * forza)
    t.macchie(CARBONE, 2.2, .55, .12, seme=72, alfa=.95 * forza)
    t.macchie('#5c5750', .45, .80, .12, seme=73, alfa=.22 * forza)


def livrea(distrutto=False, ricca=False):
    lw = .075 if ricca else .06          # in piccolo i giunti sottili spariscono
    t = Tela(*LIM, 80, GRIGIO, seme=41)
    t.macchie(VERDE, 4.6, .36, .06, seme=411)
    t.macchie(MARRONE, 3.4, .60, .05, seme=412)
    t.macchie('#33422f', 1.7, .68, .08, seme=413, alfa=.8)

    def giunto(pts, forza=.42, chiuso=False):
        t.pannello(pts, chiuso, lw, forza)
    for s in (-1, 1):
        t.poligono([(s * 1.1, 2.45), (s * 2.6, 2.2), (s * 2.6, 1.85), (s * 1.1, 2.1)], '#c79a2c')       # bordo d'entrata giallo
        t.poligono([(s * 4.3, 1.92), (s * 7.6, 1.38), (s * 7.6, 1.05), (s * 4.3, 1.57)], '#c79a2c')
        t.hinomaru(s * 9.0, .05, 1.22, .14)
        giunto([(s * 1.1, 1.3), (s * 12.0, .15)])
        giunto([(s * 1.1, -.5), (s * 12.0, -.45)])
        for x in (2.2, 4.75, 6.1, 7.5, 10.6, 11.5):
            giunto([(s * x, 2.6), (s * x, -2.4)], .34)
        t.fessura([(s * 6.2, -1.55), (s * 6.2, -.95), (s * 11.3, -.55), (s * 11.8, -.9)], .1)     # alettoni
        t.fessura([(s * 1.15, -1.55), (s * 2.6, -1.45)], .08)
        t.fessura([(s * 4.35, -1.35), (s * 6.05, -1.25)], .08)
        t.graffi([(s * 4.3, 2.05), (s * 11.8, .85), (s * 11.8, .6), (s * 4.3, 1.6)], .3)
        t.graffi([(s * 1.05, 1.6), (s * 2.0, 1.6), (s * 2.0, -1.9), (s * 1.05, -1.9)], .36)
        # piani di coda
        t.fessura([(s * .4, -9.2), (s * 4.35, -9.55)], .09)
        giunto([(s * 2.0, -7.9), (s * 2.0, -10.3)])
        t.graffi([(s * .6, -7.7), (s * 4.4, -8.75), (s * 4.4, -9.0), (s * .6, -8.05)], .28)
        if ricca:
            for x in (3.0, 5.4, 6.8, 8.3, 9.8, 11.0):
                t.rivetti([(s * x, 2.0 - .11 * x), (s * x, -1.3)], .28, .035)
            for x, y in ((2.1, .35), (5.2, .3), (6.8, .1)):                       # bocchettoni del carburante
                t.cerchio(s * x, y, .19, '#2b302c')
                t.cerchio(s * x, y, .10, '#9a9c92')
            t.portello(s * 4.7, -.35, s * 5.9, .55, '#7d8272')
            t.portello(s * 7.8, -.35, s * 8.3, .3, '#565c48')
            t.linea([(s * 1.45, 2.2), (s * 1.45, -1.7)], .07, '#a8322a', .85)        # non calpestare
            t.linea([(s * 1.45, -1.7), (s * 2.6, -1.6)], .07, '#a8322a', .85)
            giunto([(s * .4, -8.6), (s * 4.5, -9.1)])
        # colature d'olio e fumo di scarico dietro i motori
        for dx, lun, lar, f in ((0, 6.0, .50, .8), (.55, 4.4, .15, .8), (-.45, 3.6, .11, .7)):
            t.fuliggine(s * (XM + dx), 2.9, lun, lar, f, '#1c140c')
        if ricca:
            t.fuliggine(s * (XM + .95), 1.6, 3.2, .09, .75, '#2a1d10')
            t.fuliggine(s * (XM - .9), 1.2, 2.6, .07, .7, '#2a1d10')
    for y in (7.7, 6.9, 3.6, 2.6, -2.9, -4.0, -7.0, -8.3, -9.4):
        giunto([(-1.05, y), (1.05, y)], .4)
    if ricca:
        for x in (-.55, .55):
            giunto([(x, 3.6), (x * .6, -9.4)], .3)
            t.rivetti([(x * 1.35, 3.2), (x * .5, -9)], .3, .035)
        t.portello(-.4, 1.0, .4, 1.9, '#7d8272')
        t.portello(-.35, -.9, .35, -.2)
        t.cerchio(0, 2.9, .22, '#20241f')
    t.rettangolo(-1.2, -7.35, 1.2, -6.6, BIANCO)                  # fascia di reparto
    for s in (-1, 1):
        t.rettangolo(s * XM - .85, 4.42, s * XM + .85, 5.4, NERO)     # anello anteriore dei cofani
        t.rettangolo(s * XM - .85, 3.0, s * XM + .85, 4.42, '#2b3129')
        t.pannello([(s * XM - .8, 3.0), (s * XM + .8, 3.0)], False, lw, .7)
        giunto([(s * XM, 3.0), (s * XM, -1.8)], .35)
    t.invecchia(1.0)
    g = Tela(*LIM, 40, VENTRE, seme=42)
    for s in (-1, 1):
        g.hinomaru(s * 9.0, .05, 1.22)
        for x in (2.2, 6.1, 10.6):
            g.pannello([(s * x, 2.6), (s * x, -2.4)], False, .08)
        g.fuliggine(s * XM, 3.2, 6, .45, .65)
        g.rettangolo(s * XM - .85, 4.42, s * XM + .85, 5.4, NERO)
    g.pannello([(-.6, 3.0), (-.6, -3.2), (.6, -3.2), (.6, 3.0)], True, .1)       # sportelloni delle bombe
    g.fessura([(0, 3.0), (0, -3.2)], .09)
    g.invecchia(1)
    l = Tela(-11.8, 9.4, -1.8, 4.2, 80, GRIGIO, seme=43)
    l.macchie(VERDE, 3.6, .36, .06, seme=431)
    l.macchie(MARRONE, 2.6, .60, .05, seme=432)
    l.rettangolo(-11.8, -1.8, 9.4, -.55, VENTRE, sfuma=.12)
    l.rettangolo(-7.35, -1.8, -6.6, 1.3, BIANCO)
    l.hinomaru(-5.75, -.02, .60, .08)
    for y in (6.9, 3.6, -2.9, -7.0, -8.3, -9.4):
        l.pannello([(y, -1.3), (y, 1.2)], False, lw)
    l.fessura([(-10.0, .8), (-10.0, 3.8)], .09)          # timone
    l.rettangolo(-11, 3.0, -8, 3.3, BIANCO)
    l.testo(-9.42, 2.1, 'K-310', .44)
    if ricca:
        for y in (5.0, 1.2, -1.0, -5.2):
            l.pannello([(y, -1.2), (y, 1.0)], False, lw, .3)
        l.portello(1.6, -.6, 2.8, .45)
        l.rivetti([(5, .55), (-8, .55)], .3, .035)
    l.invecchia(1.0)
    if distrutto:
        _brucia(t)
        _brucia(g, .8)
        _brucia(l)
        for s in (-1, 1):
            t.cerchio(s * XM, 4.2, 1.15, CARBONE, .93, .2, ry=1.7)
            t.fuliggine(s * XM, 4.0, 8.5, .85, .97, '#0b0908')
        t.fuliggine(.0, -2.6, 5.5, .8, .9, '#0b0908')
        for i, (x, y, r) in enumerate(SQUARCI):
            t.cerchio(x, y, r * 1.8, CARBONE, .85, .25)
            bordo = _strappo(x, y, r, 80 + i)
            t.poligono([(px - .05, py + .09) for px, py in bordo], '#83837d')     # lamiera nuda solo sul labbro davanti
            t.poligono(bordo, '#000000')
            ImageDraw.Draw(t.lucido).polygon(t.pp(bordo), fill=255)             # il buco non riflette
            ImageDraw.Draw(t.ril).polygon(t.pp(bordo), fill=40)
            for k in (-.4, .05, .45):                                           # centine a vista nel buco
                t.linea([(x + k * r, y - r * .45), (x + k * r + .06, y + r * .4)], .05, '#2a2b28')
            for px, py in bordo[2::6]:
                t.cerchio(px, py, .07, '#e06a1c', .85, .03)                     # braci sul bordo
    return t, g, l


def _lembi(M, x, y, r, z, seme):
    """Lembi di lamiera piegati in su attorno a uno squarcio."""
    rng = np.random.default_rng(seme)
    m = B.materiale('lembo', '#8f9290', .42, .85)
    for a in rng.uniform(0, 2 * np.pi, 3):
        c, s = np.cos(a), np.sin(a) * .8
        p = [(x + c * r - s * r * .22, y + s * r + c * r * .22), (x + c * r * .45, y + s * r * .45), (x + c * r + s * r * .22, y + s * r - c * r * .22)]
        F.cilindro((p[0][0], p[0][1], z), (p[1][0], p[1][1], z + r * rng.uniform(.2, .4)), .05, m, r2=.012, lati=4, nome='lembo')
        F.cilindro((p[2][0], p[2][1], z), (p[1][0], p[1][1], z + r * .22), .032, m, r2=.01, lati=4, nome='lembo')


def _costruisci(stato=None, ricca=False):
    rotto = stato == 'distrutto'
    M = A.Materiali()
    if rotto:
        M.vetro = B.vetro('vetro_nero', (.015, .012, .01), .82)
        M.acciaio = B.materiale('acciaio_arso', '#2a211b', .7, .5)
        M.alluminio = B.materiale('ogiva_arsa', '#3b322b', .6, .6)
    v = B.vernice('vernice', *livrea(rotto, ricca), lustro=0 if rotto else .14)
    tel = B.materiale('telaio', '#1c1a17' if rotto else '#6e7c66', .55)
    # fusoliera a sigaro
    F.fusoliera([(7.75, .90, .90, -.95, 2.0), (6.8, 1.00, 1.00, -1.12, 2.1), (5.0, 1.08, 1.08, -1.30, 2.1), (2.0, 1.11, 1.10, -1.38, 2.15), (-.5, 1.09, 1.10, -1.32, 2.15),
                 (-2.8, .99, 1.05, -1.10, 2.1), (-5.0, .81, .94, -.80, 2.0), (-7.2, .61, .82, -.45, 2.0), (-9.0, .45, .72, -.12, 2.0), (-10.15, .36, .66, .00, 2.0)], v)
    # muso vetrato con puntatore e mitragliatrice
    F.cilindro((0, 7.78, -.02), (0, 7.70, -.02), .88, M.scuro, nome='paratia')
    A.tettuccio(M, [(9.0, .08, .14, -.16, 2), (8.82, .40, .42, -.46, 2), (8.45, .66, .66, -.70, 2), (8.0, .84, .84, -.88, 2), (7.72, .90, .91, -.95, 2)],
                montanti=(8.82, 8.4, 7.98, 7.73), correnti=(30, 70, 110, 150, 198, 342), mat_telaio=tel, spessore=.085)
    F.scatola(0, 8.05, -.65, .8, .6, .12, M.interno, .03, nome='piano')
    F.sfera(0, 7.95, -.25, .25, M.tela_volo, nome='puntatore')
    F.cilindro((0, 8.7, -.05), (0, 9.45, -.05), .065, M.brunito)
    # cabina di pilotaggio
    A.abitacolo(M, 6.45, 4.25, .66, 1.12)
    for s in (-1, 1):
        A.pilota(M, 5.35, 1.36, x=s * .34, scala=.9, schienale=False)
    A.tettuccio(M, [(7.0, .20, 1.08, .72, 2.2), (6.45, .66, 1.52, .62, 2.3), (5.4, .76, 1.66, .62, 2.4), (4.4, .66, 1.52, .66, 2.3), (3.75, .24, 1.14, .80, 2)],
                montanti=(6.45, 5.85, 5.25, 4.65, 4.15), correnti=(52, 90, 128, 14, 166), mat_telaio=tel, spessore=.085)
    # cupola dorsale col mitragliere
    F.anello(0, -2.9, 1.06, .56, .08, tel)
    F.sfera(0, -2.9, 1.05, .56, M.vetro, (1, 1.25, .85), 'cupola')
    F.sfera(0, -2.75, 1.0, .2, M.cuoio, nome='mitragliere')
    for a in (-1, 0, 1):
        g = np.linspace(.12, np.pi - .12, 16)
        A._nastro([(a * .34 * np.sin(t), -2.9 + .70 * np.cos(t), 1.05 + .48 * np.sin(t) * (1 if a == 0 else .82)) for t in g], .06, tel)
    F.cilindro((0, -3.05, 1.42), (0, -4.1, 1.5), .05, M.brunito)
    # vetrature laterali a goccia
    for s in (-1, 1):
        F.sfera(s * .76, -4.25, .12, .46, M.vetro, (.95, 1.85, .95), 'goccia')
        A._nastro([(s * (.76 + .45 * np.sin(t)), -4.25 + .86 * np.cos(t), .12) for t in np.linspace(.1, np.pi - .1, 18)], .07, tel)
        F.cilindro((s * .98, -4.3, .2), (s * 1.62, -4.95, .25), .045, M.brunito)
    # torretta di coda col cannone da 20 mm
    A.tettuccio(M, [(-10.1, .37, .66, .00, 2), (-10.6, .33, .62, .03, 2), (-10.9, .26, .55, .10, 2), (-11.05, .10, .42, .22, 2)],
                montanti=(-10.15, -10.55, -10.92), correnti=(45, 90, 135, 0, 180), mat_telaio=tel, spessore=.075)
    F.cilindro((0, -10.3, .32), (0, -11.75, .32), .065, M.brunito)
    # ala media, raccordi, motori Kasei nelle gondole
    F.ala(F.pianta_trapezia(12.445, 4.95, 1.75, 2.60, freccia=2.05, diedro=4.0, z0=-.20, spess=(.17, .09), punta=.14), v)
    cof = B.materiale('cofano_arso', '#17110d', .75, .4) if rotto else v
    for s in (-1, 1):
        A.motore_radiale(M, YM, .76, 1.85, cof, x=s * XM, z=0, ogiva=(.28, .55), cilindri=14)
        F.fusoliera([(3.15, .73, .73, -.73, 2.0), (2.0, .70, .72, -.74, 2.1), (.6, .58, .62, -.66, 2.0), (-.9, .40, .48, -.46, 2.0), (-2.5, .03, .14, -.02, 2.0)],
                    v, x0=s * XM, nome='gondola')
        F.cilindro((s * (XM + .70), 3.5, -.3), (s * (XM + .80), 2.7, -.32), .11, M.bruciato)
        F.cilindro((s * (XM - .70), 3.5, -.3), (s * (XM - .80), 2.7, -.32), .11, M.bruciato)
        F.sfera(s * 12.3, .15, .65, .09, M.scuro if rotto else (M.rosso_luce if s < 0 else M.verde_luce), (1, 2, 1))
    # impennaggi
    F.ala(F.pianta_trapezia(4.75, 2.85, 1.25, -7.50, freccia=1.15, z0=.45, spess=(.11, .07), punta=.22), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.6, -6.3, -10.3), (1.3, -7.6, -10.6), (2.3, -8.55, -10.75), (3.1, -9.1, -10.7), (3.6, -9.55, -10.5), (3.85, -10.0, -10.25))],
          v, specchia=False, verticale=True, nome='deriva')
    F.cilindro((0, 2.9, .95), (0, 2.75, 2.35), .05, M.brunito, r2=.025)
    F.cilindro((-10.3, .9, .5), (-10.3, 1.9, .5), .035, M.brunito)
    if rotto:
        for i, (x, y, r) in enumerate(SQUARCI[:3]):
            z = -.20 + abs(x) * np.tan(np.radians(4)) + (4.95 - 3.2 * abs(x) / 12.445) * .06
            _lembi(M, x, y, r, z, 90 + i)
        _lembi(M, .35, -5.0, .48, .88, 95)
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        if o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
            o.location.y += DY


def costruisci(stato=None, **kw):
    _costruisci(stato)
    return dict(META)


def costruisci_boss(stato=None, **kw):
    _costruisci(stato, True)
    return dict(META_BOSS)


PEZZI = {'titan': (META, costruisci), 'nightwing': (META_BOSS, costruisci_boss)}
