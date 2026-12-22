"""Douglas TBD-1 Devastator di Rafael Costa. Apertura 15,24 m, lunghezza 10,67 m: aerosilurante largo, ala corrugata, serra per tre."""
import numpy as np
from PIL import Image, ImageDraw
import forme as F
import aereo as A
import banco as B
from tela import Tela

K = 52 / 15.24     # unita' per metro
META = dict(id='devastator', cartella='aircraft', nome='TBD DEVASTATOR', apertura_m=15.24, apertura_u=52, riquadro_u=(56, 42), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=5.17, z=0, r=1.68, pale=3)],
            bocche=[(.33, 4.95)], punte_ala=[(-7.5, 1.3), (7.5, 1.3)], fumo=[(0, 3.4)],
            extra=dict(bocca_coda_u=[0, round(3.15 * K, 2)], siluro_u=[round(.12 * K, 2), round(-1.2 * K, 2)]))

GIALLO, ARGENTO, TINTA, BIANCO = '#e0a92e', '#b9bfc0', '#2a9d8f', '#eceae2'
SEMI, LE, SWEEP, CR, CT = 7.62, 2.85, .55, 3.3, 1.65


def insegna(t, x, y, r):
    """I colori del Brasile: stella verde e gialla con il cuore azzurro. Il bordo scuro la stacca dalle ali gialle."""
    t.cerchio(x, y, r * 1.02, '#eceae2')
    t.stella(x, y, r * .98, '#1f7d43')
    t.stella(x, y, r * .70, '#f3cf3a')
    t.coccarda(x, y, r * .30, [(1, '#eceae2'), (.80, '#24508f')])


def bordo(x, f):
    """y del punto a frazione f della corda, alla distanza x dall'asse."""
    t = abs(x) / SEMI
    return LE - SWEEP * t - f * (CR + (CT - CR) * t)


def rett(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def corruga(t, forza=1.0):
    """Lamiera ondulata: creste e gole lungo l'apertura, nel colore e nel rilievo."""
    for s in (-1, 1):
        for f in np.arange(.14, .80, .085):
            xs = np.linspace(.68, 7.0, 24)
            gola = [(s * x, bordo(x, f)) for x in xs]
            cresta = [(s * x, bordo(x, f - .038)) for x in xs]
            t.linea(gola, .065, '#4a3508', .36 * forza)
            t.linea(cresta, .06, '#ffeaa0', .34 * forza)
            d = ImageDraw.Draw(t.ril)
            w = max(1, round(.07 * t.ppm))
            d.line(t.pp(gola), fill=62, width=w)
            d.line(t.pp(cresta), fill=196, width=w)


def vestita(t, colore_ala):
    """Ali e coda della livrea prebellica (usata sopra e sotto)."""
    for s in (-1, 1):
        t.poligono([(s * .6, 3.3), (s * 8, 3.3), (s * 8, -1.6), (s * .6, -1.6)], colore_ala)
    t.rettangolo(-3.3, -6, 3.3, -3.2, TINTA)


def livrea():
    t = Tela(-7.8, 7.8, -5.9, 5.5, 100, ARGENTO, seme=61)
    t.met = Image.new('L', t.col.size, 50)
    t.lucido = Image.new('L', t.col.size, 105)
    vestita(t, GIALLO)
    corruga(t)
    for s in (-1, 1):
        for x in (1.5, 2.6, 4.9, 6.0, 6.9):
            t.pannello([(s * x, bordo(x, .02)), (s * x, bordo(x, .98))], forza=.3)
        t.pannello([(s * .65, bordo(.65, .12)), (s * 7.2, bordo(7.2, .12))])
        # linea di ripiegamento
        t.fessura([(s * 3.75, bordo(3.75, -.02)), (s * 3.75, bordo(3.75, 1.02))], .11)
        t.linea([(s * 3.87, bordo(3.87, .03)), (s * 3.87, bordo(3.87, .97))], .05, '#fff0b8', .7)
        t.fessura([(s * 3.9, bordo(3.9, .98)), (s * 3.9, bordo(3.9, .76)), (s * 6.9, bordo(6.9, .73)), (s * 7.05, bordo(7.05, .95))], .065)
        t.fessura([(s * .75, bordo(.75, .80)), (s * 3.6, bordo(3.6, .79))], .055)
        t.rettangolo(min(s * .62, s * .95), bordo(.8, .85), max(s * .62, s * .95), bordo(.8, .12), '#24221c', .7)
        t.graffi([(s * .65, bordo(.65, 0)), (s * 7.2, bordo(7.2, 0)), (s * 7.2, bordo(7.2, .09)), (s * .65, bordo(.65, .08))], .34)
        # gallone di sezione sull'ala, nel colore di Rafael
        g = [(s * .6, 2.55), (s * .6, 1.9), (s * 2.55, .15), (s * 2.95, .15), (s * 2.95, .55)]
        t.poligono(g, TINTA)
        t.pannello(g, True, .04, .7)
        insegna(t, s * 5.35, bordo(5.35, .47), .92)
        t.fessura([(s * .25, -4.82), (s * 2.65, -4.72)], .06)
        t.pannello([(s * 1.4, -3.8), (s * 1.4, -5.2)], forza=.35)
        t.fuliggine(s * .55, 3.6, 2.6, .17, .6)
    # cappottatura e fusoliera
    t.rettangolo(-.8, 4.66, .8, 5.3, TINTA)
    t.rettangolo(-.8, 4.56, .8, 4.66, '#1c2628')
    for y in (4.1, 3.6, 2.85, -2.2, -3.1, -4.1):
        t.pannello([(-.65, y), (.65, y)])
    t.pannello([(-.3, 4.0), (-.3, 2.6)])
    t.pannello([(.3, 4.0), (.3, 2.6)])
    t.linea([(.3, 4.55), (.3, 3.4)], .09, '#101416')                 # solco della mitragliatrice
    t.rettangolo(-.6, -3.05, .6, -2.45, TINTA)
    t.rettangolo(-.6, -2.45, .6, -2.36, '#1c2628')
    t.rettangolo(-.6, -3.14, .6, -3.05, '#1c2628')
    for s in (-1, 1):
        t.rivetti([(s * .22, -2.1), (s * .1, -4.6)], .18)
    t.invecchia(.65, .8)
    g = Tela(-7.8, 7.8, -5.9, 5.5, 50, '#aeb4b6', seme=62)
    vestita(g, '#b4babb')
    for s in (-1, 1):
        for x in (1.5, 3.75, 4.9, 6.0):
            g.pannello([(s * x, bordo(x, .02)), (s * x, bordo(x, .98))])
        insegna(g, s * 5.35, bordo(5.35, .47), .92)
        g.cerchio(s * 1.95, 1.45, .52, '#2a2d2f')
    g.rettangolo(-.8, 4.66, .8, 5.3, TINTA)
    g.fuliggine(0, 3.6, 3.4, .4, .6)
    g.invecchia(.9)
    l = Tela(-5.9, 5.5, -1.5, 2.6, 100, ARGENTO, seme=63)
    l.met = Image.new('L', l.col.size, 50)
    l.rettangolo(4.66, -1.5, 5.5, 2.6, TINTA)
    l.rettangolo(4.56, -1.5, 4.66, 2.6, '#1c2628')
    l.rettangolo(-5.9, -1.5, -3.55, 2.6, TINTA)
    l.rettangolo(-3.05, -1.5, -2.45, 2.6, TINTA)
    for y in (4.1, 3.6, 2.85, -2.2, -3.1, -4.1):
        l.pannello([(y, -.9), (y, .8)])
    for z in (-.35, .05):
        l.pannello([(3.6, z), (-3.4, z * .4)], forza=.3)
    insegna(l, -1.5, -.05, .52)
    l.fessura([(-4.82, .2), (-4.82, 1.9)])
    l.invecchia(.6)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.18)
    tinta = B.materiale('tinta', TINTA, .4, .15, .2)
    A.motore_radiale(M, 5.05, .70, 1.25, v, ogiva=(.19, .24), mat_ogiva=M.alluminio, cilindri=14)
    F.fusoliera([(3.85, .66, .70, -.72, 2.1), (3.0, .64, .72, -.88, 2.3), (1.8, .62, .70, -.95, 2.5), (.2, .60, .70, -.92, 2.5), (-1.4, .52, .68, -.72, 2.3),
                 (-2.6, .38, .60, -.48, 2.1), (-3.8, .22, .48, -.24, 2), (-4.7, .11, .38, -.06, 2), (-5.4, .025, .24, .1, 2)], v)
    F.ala(F.pianta_trapezia(SEMI, CR, CT, LE, freccia=SWEEP, z0=-.40, ginocchio=(.28, 6), spess=(.14, .09), punta=.14), v)
    F.fusoliera([(3.0, .4, -.3, -.7, 2.2), (2.0, .78, -.22, -.8, 2.4), (0, .76, -.22, -.8, 2.4), (-1.2, .45, -.2, -.6, 2)], v, nome='raccordo')
    # coda
    mezza = [(0, -3.6, -5.25), (.8, -3.72, -5.22), (1.7, -3.86, -5.17), (2.2, -3.96, -5.13), (2.45, -4.05, -5.09), (2.65, -4.19, -5.02), (2.78, -4.36, -4.93), (2.86, -4.58, -4.8)]
    F.ala([(x, le, te, .30, .09) for x, le, te in [(-q[0], q[1], q[2]) for q in mezza[:0:-1]] + mezza], v, specchia=False, camber=0, nome='coda')
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.2, -3.3, -5.35), (.6, -3.85, -5.5), (1.1, -4.2, -5.55), (1.6, -4.45, -5.5), (1.9, -4.7, -5.35), (2.02, -5.0, -5.15))],
          v, specchia=False, verticale=True, nome='deriva')
    # tre posti sotto la serra
    A.abitacolo(M, 2.25, -1.9, .38, .72)
    for y in (1.45, .0, -1.35):
        A.pilota(M, y, 1.07, scala=.95)
    tel = B.materiale('telaio', '#a9b2b4', .4, .6)
    A.tettuccio(M, [(2.55, .16, .80, .60, 2.2), (2.2, .34, 1.15, .50, 2.4), (1.7, .43, 1.38, .45, 2.5), (.2, .43, 1.40, .45, 2.5), (-1.2, .40, 1.34, .45, 2.4), (-1.9, .31, 1.10, .45, 2.2), (-2.35, .12, .76, .50, 2)],
                montanti=(2.2, 1.7, 1.12, .56, .0, -.56, -1.15, -1.75), correnti=(62, 118, 14, 166), mat_telaio=tel, spessore=.055)
    # mitragliatrice di prua e quella brandeggiabile in coda
    F.cilindro((.33, 4.4, .62), (.33, 4.98, .62), .045, M.brunito)
    F.cilindro((0, -1.85, 1.05), (0, -2.75, 1.12), .045, M.brunito)
    F.cilindro((0, -2.7, 1.12), (0, -3.15, 1.15), .025, M.brunito)
    # siluro Mk 13 seminascosto sotto la pancia
    sil = B.materiale('siluro', '#4b5358', .4, .7)
    F.fusoliera([(3.45, .03, -.91, -.99, 2), (3.3, .2, -.76, -1.14, 2), (2.9, .285, -.67, -1.23, 2), (.2, .285, -.67, -1.23, 2), (-.6, .14, -.82, -1.1, 2)],
                sil, x0=.12, nome='siluro')
    F.anello(.12, 2.55, -.95, .288, .022, M.acciaio, 'y')
    F.anello(.12, 3.0, -.95, .27, .03, tinta, 'y')
    F.scatola(.12, -.62, -.965, .66, .34, .035, M.brunito, .008, nome='alette')
    F.scatola(.12, -.62, -1.27, .035, .34, .62, M.brunito, .008, nome='alette')
    for s in (-1, 1):
        # carrello a ruote mezze fuori sotto l'ala
        F.cilindro((s * 1.83, 1.45, -.74), (s * 2.07, 1.45, -.74), .39, M.gomma)
        F.cilindro((s * 1.81, 1.45, -.74), (s * 2.09, 1.45, -.74), .16, M.alluminio)
        F.sfera(s * 7.45, 1.3, .29, .06, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, -2.3, .6), (0, -2.42, 1.75), .035, M.brunito, r2=.015)
    F.cilindro((-6.4, 2.2, -.05), (-6.4, 2.85, -.05), .022, M.brunito)
    return dict(META)
