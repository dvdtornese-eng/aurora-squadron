"""Lockheed P-38F Lightning di Jack "Zeke" Mori. Apertura 15,85 m, lunghezza 11,53 m: doppia trave e gondola."""
import numpy as np
from PIL import Image, ImageDraw
import forme as F
import aereo as A
import banco as B
from tela import Tela

XB = 2.44     # asse dei motori e delle travi
META = dict(id='lightning', cartella='aircraft', nome='P-38 LIGHTNING', apertura_m=15.85, apertura_u=56, riquadro_u=(60, 46), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=-XB, y=4.72, z=0, r=1.75, pale=3), dict(x=XB, y=4.72, z=0, r=1.75, pale=3)],
            bocche=[(-.2, 5.78), (-.09, 5.9), (0, 6.0), (.09, 5.9), (.2, 5.78)],
            punte_ala=[(-7.85, 2.0), (7.85, 2.0)], fumo=[(-XB, 3.0), (XB, 3.0)],
            tagli_u=dict(ala=12.5, muso=.25, coda=.70), extra=dict(eliche_senso=[-1, 1]))

METALLO, OLIVA, CIANO = '#b9bdbd', '#2c3124', '#2c8cb4'


def opaco(t, pts, colore):
    """Vernice opaca sopra il metallo nudo: colore, e via il riflesso."""
    t.poligono(pts, colore)
    ImageDraw.Draw(t.met).polygon(t.pp(pts), fill=0)
    ImageDraw.Draw(t.lucido).polygon(t.pp(pts), fill=185)


def metallo(xmin, xmax, ymin, ymax, ppm, seme, base=METALLO):
    t = Tela(xmin, xmax, ymin, ymax, ppm, base, seme=seme)
    t.met = Image.new('L', t.col.size, 120)
    t.lucido = Image.new('L', t.col.size, 100)
    return t


def rett(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def livrea():
    t = metallo(-8.2, 8.2, -6.4, 6.2, 100, 31)
    rng = np.random.default_rng(38)
    # lamiere di tono diverso: ali, gondola, travi, coda
    toni = ('#cfd3d2', '#9ea4a6', '#d6d8d4', '#a9adaa', '#8f969a')
    for s in (-1, 1):
        for x0, x1 in ((.55, 1.95), (2.95, 3.9), (3.9, 4.9), (4.9, 6.1), (6.1, 7.3)):
            for y0, y1 in ((.2, 1.0), (1.0, 1.85), (1.85, 3.2)):
                if rng.random() < .62:
                    t.rettangolo(min(s * x0, s * x1), y0, max(s * x0, s * x1), y1, toni[rng.integers(5)], .55)
        for y0, y1 in ((-1.6, -.5), (-3.9, -2.9)):
            t.rettangolo(s * XB - .5, y0, s * XB + .5, y1, toni[rng.integers(5)], .6)
    t.rettangolo(-.7, .5, .7, 1.6, '#9ea4a6', .6)
    for s in (-1, 1):
        t.pannello([(s * .55, 2.35), (s * 7.4, 1.95)])
        t.pannello([(s * .55, 1.15), (s * 7.6, 1.6)])
        for x in (1.2, 3.1, 3.9, 4.9, 6.1, 7.0):
            t.pannello([(s * x, 3.1), (s * x, .4)], forza=.32)
            t.rivetti([(s * (x + .1), 2.9), (s * (x + .1), .7)], .2)
        t.fessura([(s * 4.55, .80), (s * 4.55, 1.33), (s * 7.25, 1.77), (s * 7.4, 1.45)], .06)   # alettoni
        t.fessura([(s * 2.95, .42), (s * 2.95, .9), (s * 4.45, 1.05), (s * 4.45, .66)], .055)      # ipersostentatori
        t.fessura([(s * .65, .62), (s * 1.95, .70)], .055)
        for x in (1.0, 1.55):
            t.portello(s * (x - .2), 1.2, s * (x + .2), 2.0, '#9aa0a2')
        # prese degli intercooler sul bordo d'entrata
        t.linea([(s * 3.05, 3.02), (s * 4.3, 2.89)], .11, '#1b1f22')
        t.graffi([(s * .6, .95), (s * 1.6, .95), (s * 1.6, .45), (s * .6, .45)], .3)
        # punte d'ala ciano con filetto
        t.poligono(rett(s * 7.0, -.2, s * 8.2, 3.6), CIANO)
        t.poligono(rett(s * 6.82, -.2, s * 6.92, 3.6), '#22343a')
        # travi: antiriflesso sul lato interno del motore
        x = s * XB
        xi, xe = x - s * .60, x - s * .06
        opaco(t, [(xi, 4.6), (xe, 4.6), (xe, 3.2), (x - s * .2, 1.4), (x - s * .30, .3), (xi, .6)], OLIVA)
        for y in (4.05, 3.3, 2.4, 1.3, -.1, -1.3, -2.0, -3.3, -4.2, -4.9):
            t.pannello([(x - .46, y), (x + .46, y)], forza=.4)
        t.pannello([(x + s * .2, 4.3), (x + s * .2, -4.8)], forza=.28)
        # turbocompressore: piastra brunita e calore
        t.rettangolo(x - .30, -1.05, x + .30, .15, '#5d5048', .85, sfuma=.04)
        t.fuliggine(x, -.55, 2.3, .20, .7)
        t.fuliggine(x + s * .36, 2.2, 1.8, .07, .5)
        # coda: derive e punte del piano ciano
        t.rettangolo(x - .14, -6.2, x + .14, -4.75, CIANO)
        t.rettangolo(s * 2.95 - .28, -6.2, s * 2.95 + .55 * s + .28, -4.3, CIANO)
        t.fessura([(s * .12, -5.45), (s * 2.25, -5.45)], .055)                  # equilibratore
        t.pannello([(s * 1.2, -4.6), (s * 1.2, -5.95)], forza=.4)
        t.stella_usa(s * 5.15, 1.82, .76)
    # gondola: antiriflesso davanti all'abitacolo
    opaco(t, [(-.2, 5.55), (.2, 5.55), (.38, 4.8), (.46, 3.9), (.52, 3.05), (-.52, 3.05), (-.46, 3.9), (-.38, 4.8)], OLIVA)
    for y in (5.0, 4.35, 3.7, .9, .2, -.5):
        t.pannello([(-.55, y), (.55, y)])
    for s in (-1, 1):
        t.portello(s * .06, 4.15, s * .27, 4.85)
        t.rivetti([(s * .42, 1.0), (s * .15, -1.0)], .18)
    t.invecchia(.55, .7)
    g = metallo(-8.2, 8.2, -6.4, 6.2, 50, 32, '#aeb3b4')
    for s in (-1, 1):
        for x in (1.2, 3.9, 6.1):
            g.pannello([(s * x, 3.1), (s * x, .4)])
        g.poligono(rett(s * 7.0, -.2, s * 8.2, 3.6), CIANO)
        g.rettangolo(s * XB - .14, -6.2, s * XB + .14, -4.75, CIANO)
        g.rettangolo(s * 2.95 - .28, -6.2, s * 2.95 + .55 * s + .28, -4.3, CIANO)
        g.stella_usa(s * 5.15, 1.82, .76)
        g.fuliggine(s * XB, 1.0, 3.0, .2, .5)
    g.invecchia(.7)
    l = metallo(-6.4, 6.2, -1.4, 2.0, 100, 33)
    l.rettangolo(-6.4, -1.4, 6.2, -.35, '#9aa0a2', .7, sfuma=.08)
    for y in (4.05, 3.3, 2.4, 1.3, -.1, -1.3, -2.0, -3.3, -4.2):
        l.pannello([(y, -.8), (y, .7)])
    l.pannello([(4.3, -.15), (-4.6, .0)], forza=.35)
    l.fuliggine(0, 0, .01, .01, 0)
    l.rettangolo(-6.4, -1.4, -4.78, 2.0, CIANO)
    l.rettangolo(-4.78, -1.4, -4.68, 2.0, '#22343a')
    l.fessura([(-5.55, -.5), (-5.55, 1.2)])
    l.stella_usa(-3.95, .0, .30)
    l.invecchia(.6)
    return t, g, l


def derive(M, v, x):
    """Deriva ovale a cavallo della trave."""
    st = []
    for q in np.linspace(-1, 1, 17):
        z = .36 + q * .98
        k = max(.04, 1 - abs(q) ** 2.4) ** .55
        m = -5.38
        st.append((z, m + .66 * k, m - .65 * k, x, .11))
    F.ala(st, v, specchia=False, verticale=True, nome='deriva')


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.22)
    ciano = B.materiale('ciano', CIANO, .32, .25, .3)
    brunito = B.materiale('turbo', '#54483f', .5, .75)
    # gondola centrale
    F.fusoliera([(5.5, .06, .08, -.08, 2), (5.38, .27, .24, -.24, 2.1), (4.95, .43, .37, -.41, 2.2), (4.0, .56, .47, -.57, 2.3), (3.0, .63, .53, -.68, 2.4),
                 (1.9, .65, .57, -.72, 2.4), (.8, .59, .56, -.62, 2.2), (0, .45, .47, -.46, 2.1), (-.7, .25, .35, -.22, 2), (-1.25, .03, .18, .06, 2)], v)
    # ala: piatta fra le travi, diedro all'esterno
    F.ala(F.pianta_trapezia(7.925, 3.05, 1.30, 3.15, freccia=.52, z0=-.08, ginocchio=(.33, 5.5), spess=(.15, .10), punta=.15), v)
    for s in (-1, 1):
        x = s * XB
        F.fusoliera([(4.46, .34, .34, -.36, 2), (4.1, .43, .45, -.60, 2.2), (3.4, .47, .50, -.78, 2.4), (2.2, .46, .52, -.76, 2.4), (.6, .43, .46, -.68, 2.3),
                     (-.6, .39, .42, -.54, 2.2), (-1.8, .31, .36, -.38, 2.1), (-3.2, .26, .32, -.26, 2), (-4.8, .19, .28, -.14, 2), (-5.85, .04, .16, .06, 2)],
                    v, x0=x, nome='trave')
        A.fai_ogiva(M, x, 4.44, 0, .355, .72, ciano)
        F.anello(x, 4.44, 0, .35, .022, M.brunito, 'y')
        # presa d'aria sotto l'ogiva
        F.sfera(x, 4.0, -.55, .22, v, (1, 2.2, .9), 'presa')
        F.sfera(x, 4.43, -.57, .13, M.scuro, (1.1, .5, .7), 'bocca_presa')
        # turbocompressore sul dorso
        F.cilindro((x, -.55, .36), (x, -.55, .47), .30, brunito, r2=.27, nome='turbo')
        F.anello(x, -.55, .475, .20, .032, M.acciaio)
        F.cilindro((x, -.55, .47), (x, -.55, .50), .12, M.scuro)
        for i in range(8):
            a = i * np.pi / 4
            F.cilindro((x, -.55, .49), (x + np.cos(a) * .18, -.55 + np.sin(a) * .18, .48), .018, M.acciaio)
        F.sfera(x, .05, .43, .13, brunito, (1, 2.0, .65), 'presa_turbo')
        F.sfera(x, .29, .45, .08, M.scuro, (1.1, .5, .6), 'bocca_turbo')
        # collettore di scarico lungo il lato esterno
        F.cilindro((x + s * .40, 2.9, .12), (x + s * .36, .2, .24), .075, M.bruciato)
        F.cilindro((x + s * .36, .2, .24), (x + s * .16, -.45, .40), .075, M.bruciato)
        # radiatori del liquido ai due lati della trave
        for q in (-1, 1):
            xr = x + q * .33
            F.fusoliera([(-1.85, .17, .14, -.30, 3), (-2.2, .24, .19, -.36, 3), (-2.9, .20, .14, -.30, 2.5), (-3.55, .03, 0, -.1, 2)], v, x0=xr, nome='radiatore')
            F.scatola(xr + q * .01, -1.845, -.24, .26, .06, .32, M.scuro, .02, nome='bocca_rad')
        derive(M, v, x)
        F.sfera(s * 7.86, 2.1, .46, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
        F.cilindro((x, -5.45, 1.33), (x, -5.9, 1.33), .02, M.brunito)
        # contrappesi dell'equilibratore
        F.cilindro((s * .78, -5.35, .2), (s * .78, -4.98, .40), .025, M.brunito)
        F.sfera(s * .78, -4.96, .41, .06, M.brunito, (1, 2.2, .8), 'contrappeso')
    # piano di coda fra le derive, con le punte che sporgono
    mezza = [(0, -4.55, -5.98), (.7, -4.56, -5.97), (1.4, -4.57, -5.96), (2.0, -4.58, -5.95), (2.6, -4.62, -5.9), (2.9, -4.7, -5.83), (3.1, -4.83, -5.73), (3.23, -5.0, -5.6), (3.3, -5.2, -5.42)]
    F.ala([(x, le, te, .16, .085) for x, le, te in [(-q[0], q[1], q[2]) for q in mezza[:0:-1]] + mezza], v, specchia=False, camber=0, nome='coda')
    # abitacolo
    A.abitacolo(M, 2.95, 1.0, .40, .53)
    A.pilota(M, 1.95, .90)
    tel = B.materiale('telaio', '#a5acae', .4, .7)
    A.tettuccio(M, [(3.22, .14, .55, .36, 2.2), (2.85, .36, .92, .3, 2.4), (2.35, .43, 1.14, .3, 2.5), (1.75, .42, 1.13, .3, 2.5), (1.2, .34, .94, .3, 2.3), (.55, .16, .65, .35, 2.1), (.2, .05, .52, .4, 2)],
                montanti=(2.85, 2.35, 1.55, 1.0), correnti=(58, 122, 12, 168), mat_telaio=tel, spessore=.055)
    # quattro mitragliatrici e il cannone
    for gx, y1, z in ((-.20, 5.78, .12), (-.09, 5.9, .19), (.09, 5.9, .19), (.20, 5.78, .12)):
        F.cilindro((gx, 5.0, z), (gx, y1, z), .036, M.brunito)
    F.cilindro((0, 5.3, -.04), (0, 6.0, -.02), .055, M.brunito)
    F.cilindro((0, 1.0, .9), (0, .9, 1.55), .03, M.brunito, r2=.015)
    return dict(META)
