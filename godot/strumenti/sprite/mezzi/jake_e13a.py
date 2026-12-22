"""Aichi E13A "Jake": monoplano ad ala bassa a due scarponi, serra lunga per tre. Apertura 14,5 m, lunghezza 11,3 m."""
import numpy as np
from PIL import ImageDraw
import forme as F
import aereo as A
import banco as B
from tela import Tela
from mezzi import alf_e7k as K

META = dict(id='hammer', cartella='enemies', nome='E13A JAKE', apertura_m=14.5, apertura_u=48, riquadro_u=(52, 42), verso=-1, virata=3, tonneau=False,
            stati=('distrutto',),
            eliche=[dict(x=0, y=5.3, z=0, r=1.55, pale=3)],
            bocche=[(.25, 4.3), (0, -2.85)], punte_ala=[(-7.2, .15), (7.2, .15)], fumo=[(0, 3.8), (-2.4, .9), (2.4, .9)])

VERDE, GRIGIO, NERO_BLU, GIALLO = '#33432f', '#9ca196', '#1c2126', '#d3a62c'
LE = 2.15   # bordo d'entrata alla radice


def squarcio(t, x, y, r, seme):
    """Foro nella lamiera: buco nero frastagliato, qualche lembo di metallo nudo piegato in fuori, alone di bruciato."""
    rng = np.random.default_rng(seme)
    a = np.linspace(0, 2 * np.pi, 15, endpoint=False) + rng.uniform(-.15, .15, 15)
    q = rng.uniform(.45, 1.2, 15)
    bordo = [(x + np.cos(i) * r * k * 1.15, y + np.sin(i) * r * k * .8) for i, k in zip(a, q)]
    t.cerchio(x, y, r * 2.1, '#241a12', .75, sfuma=r * .5)
    t.poligono(bordo, '#080605')
    ImageDraw.Draw(t.ril).polygon(t.pp(bordo), fill=45)
    for n, i in enumerate(rng.choice(15, 5, replace=False)):
        p, p2 = bordo[i], bordo[(i + 1) % 15]
        m = ((p[0] + p2[0]) / 2, (p[1] + p2[1]) / 2)
        k = rng.uniform(1.25, 1.75) if n < 3 else .35           # fuori (piegato) o dentro il buco
        l = [p, (x + (m[0] - x) * k, y + (m[1] - y) * k), p2]
        t.poligono(l, '#aeb0aa' if n % 2 == 0 else '#6e716d')
        ImageDraw.Draw(t.met).polygon(t.pp(l), fill=190)
        ImageDraw.Draw(t.ril).line(t.pp(l), fill=205, width=3)


def brucia(t, seme):
    """Vernice carbonizzata a chiazze."""
    t.macchie('#4a2e1e', 1.2, .60, .25, seme=seme, alfa=.7)
    t.macchie('#14100d', 1.7, .58, .22, seme=seme + 1, alfa=.9)
    t.macchie('#77726a', .3, .84, .08, seme=seme + 2, alfa=.45)


def cofano_arso(t, x0, y0, x1, y1):
    zona = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    t.macchie('#6b3d22', .5, .42, .15, seme=91, zona=zona)
    t.macchie('#0d0a08', .6, .52, .1, seme=92, zona=zona)
    t.macchie('#8a857c', .25, .78, .05, seme=93, zona=zona)


def livrea(rotto=False):
    f = Tela(-2.8, 2.8, -5.7, 5.2, 120, VERDE, seme=51)
    f.rettangolo(-.9, 3.3, .9, 5.2, NERO_BLU)
    for y in (3.3, 2.6, -2.0, -3.0, -4.6):
        f.pannello([(-.7, y), (.7, y)])
    for s in (-1, 1):
        f.pannello([(s * .3, 3.25), (s * .3, 2.0)])
        f.rivetti([(s * .25, -2.4), (s * .1, -5.0)], .18)
        f.fessura([(s * .25, -4.72), (s * 2.35, -4.65)], .065)
        for x in (.85, 1.6):
            f.linea([(s * x, -3.8), (s * x, -5.4)], .035, '#080e08', .4)
        f.graffi([(s * .3, -3.8), (s * 2.3, -4.1), (s * 2.3, -4.28), (s * .3, -4.0)], .3)
        f.fuliggine(s * .55, 3.1, 3.0, .18, .7)
    f.rettangolo(-.7, -3.55, .7, -2.95, GIALLO)
    f.invecchia(1.0)
    v = Tela(-2.8, 2.8, -5.7, 5.2, 60, GRIGIO, seme=52)
    v.rettangolo(-.9, 3.3, .9, 5.2, NERO_BLU)
    v.invecchia(.9)
    l = Tela(-5.7, 5.2, -1.3, 2.3, 100, VERDE, seme=53)
    l.rettangolo(-5.7, -1.3, 3.3, -.16, GRIGIO, sfuma=.05)
    l.rettangolo(3.3, -1.3, 5.2, 2.3, NERO_BLU)
    l.rettangolo(-3.55, -1.3, -2.95, .8, GIALLO)
    l.hinomaru(-2.25, .02, .42, .08)
    for y in (2.6, -2.0, -4.0):
        l.pannello([(y, -.8), (y, .7)])
    l.fessura([(-4.85, .2), (-4.85, 1.9)])
    l.testo(-4.55, 1.2, 'Y1-3', .25, '#e6e2d4')
    l.invecchia(1.0)
    # ala: la stessa tela sopra e sotto cambia solo tinta
    ali = []
    for k, (base, ppm) in enumerate(((VERDE, 110), (GRIGIO, 55))):
        t = Tela(-7.4, 7.4, -1.7, 2.7, ppm, base, seme=54 + k)
        for s in (-1, 1):
            for x in (1.1, 2.5, 3.4, 4.3, 5.3, 6.2):
                t.pannello([(s * x, 2.5), (s * x, -1.5)], forza=.3)
            t.pannello([(s * .7, LE - .9), (s * 6.8, LE - 1.3)])
            t.fessura([(s * 4.0, -1.5), (s * 4.0, -.20), (s * 6.55, -.02), (s * 6.9, -.35)], .06)
            t.fessura([(s * .9, -.35), (s * 3.9, -.20)], .055)
            t.pannello([(s * 2.45, LE + .2), (s * 2.45, -1.5)], larghezza=.05, forza=.6)     # cerniera dell'ala ripiegabile
            t.hinomaru(s * 4.95, LE - 1.55, .80, .11)
            if not k:
                t.poligono([(s * .7, LE + .02), (s * 3.9, LE - .48), (s * 3.9, LE - .70), (s * .7, LE - .24)], GIALLO)
                t.graffi([(s * .3, LE + .1), (s * 6.8, LE - .8), (s * 6.8, LE - 1.05), (s * .3, LE - .25)], .22)
                t.graffi([(s * .6, LE - .4), (s * 1.3, LE - .4), (s * 1.3, -.6), (s * .6, -.6)], .4)
                t.fuliggine(s * .85, .1, 1.6, .18, .5)
        t.invecchia(1.0)
        ali.append(t)
    g = Tela(-2.8, 2.8, -3.4, 5.4, 100, GRIGIO, seme=56)
    for s in (-1, 1):
        for y in (4.3, 2.8, 1.0, -.6, -2.0):
            g.pannello([(s * 1.3, y), (s * 2.6, y)])
        g.linea([(s * 1.95, 4.7), (s * 1.95, -2.5)], .11, '#4c534a', .75)
        g.rettangolo(s * 1.95 - .34, 4.6, s * 1.95 + .34, 4.8, '#3a403a', .85)
    g.invecchia(1.2)
    if rotto:
        for i, t in enumerate((f, l, ali[0], ali[1], g)):
            brucia(t, 60 + 5 * i)
        cofano_arso(f, -.9, 3.3, .9, 5.2)
        cofano_arso(l, 3.3, -1.3, 5.2, 2.3)
        for i, (x, y, r) in enumerate(((-3.3, .75, .52), (-5.7, .1, .34), (2.1, -.15, .46), (4.2, 1.0, .30), (6.0, .35, .26), (1.15, 1.35, .24))):
            squarcio(ali[0], x, y, r, 70 + i)
        for i, (x, y, r) in enumerate(((-.2, -2.45, .30), (1.3, -4.25, .34), (-1.6, -4.0, .22), (.25, 3.9, .28))):
            squarcio(f, x, y, r, 80 + i)
        squarcio(g, -1.95, 3.3, .24, 88)
    return (f, v, l), ali, g


def costruisci(stato=None):
    rotto = stato == 'distrutto'
    M = A.Materiali()
    (f, fv, fl), ali, g = livrea(rotto)
    v = B.vernice('fus', f, fv, fl)
    va = B.vernice('ala', *ali)
    vgal = B.vernice('gall', g)
    A.motore_radiale(M, 5.05, .72, 1.3, v, ogiva=(.24, .46), mat_ogiva=M.bruciato if rotto else B.materiale('ogiva', '#4a5048', .4, .4), cilindri=14)
    F.fusoliera([(3.85, .68, .70, -.70, 2.0), (3.0, .66, .68, -.80, 2.2), (1.6, .66, .62, -.86, 2.5), (-.6, .62, .60, -.82, 2.5), (-2.2, .48, .56, -.62, 2.3),
                 (-3.5, .30, .48, -.36, 2.1), (-4.6, .15, .38, -.12, 2.0), (-5.45, .025, .24, .08, 2.0)], v)
    # ala bassa quasi ellittica
    F.ala(K.profilo_ala(7.25, 3.0, 1.25, LE, freccia=.95, diedro=5.0, z=-.55, punta=.22, ellisse=.8, spess=(.15, .08)), va)
    F.fusoliera([(2.6, .50, -.40, -.75, 2.2), (1.6, .86, -.34, -.86, 2.3), (-.2, .82, -.34, -.82, 2.2), (-1.4, .42, -.20, -.66, 2.0)], v, nome='raccordo')
    # coda
    F.ala(K.profilo_ala(2.6, 1.70, .90, -3.65, freccia=.50, z=.30, spess=(.10, .08), punta=.36, ellisse=.7), v, camber=0)
    K.deriva(((.2, -3.35, -5.3), (.7, -3.95, -5.55), (1.3, -4.35, -5.62), (1.8, -4.65, -5.55), (2.1, -4.95, -5.38), (2.2, -5.15, -5.25)), v)
    # serra lunga per tre
    A.abitacolo(M, 2.0, -2.35, .42, .63)
    casco2 = B.materiale('casco2', '#6b4a2c', .55)
    for y, c, z in ((1.05, None, .97), (-.25, casco2, .95), (-1.55, None, .91)):
        A.pilota(M, y, z, casco=c, schienale=False)
    tel = B.materiale('telaio', '#1d1a17' if rotto else '#6a7c62', .5)
    A.tettuccio(M, [(2.45, .22, .72, .48, 2.3), (2.05, .42, 1.08, .42, 2.5), (1.4, .48, 1.24, .4, 2.6), (-.6, .47, 1.22, .4, 2.6), (-1.6, .42, 1.12, .4, 2.5),
                    (-2.35, .30, .86, .42, 2.3), (-2.7, .14, .64, .45, 2.0)],
                montanti=(2.05, 1.55, .95, .35, -.25, -.85, -1.45, -2.05), correnti=(90, 52, 128, 14, 166), mat_telaio=tel, spessore=.05,
                vetro=B.vetro('vetro_rotto', (.05, .04, .03), .6) if rotto else None)
    K.mitragliera(M, -2.75, .60, lungo=.75)
    # scarponi
    for s in (-1, 1):
        x = s * 1.95
        A.galleggiante(M, x, 5.25, -3.05, -2.35, .47, .84, vgal)
        for y, yala in ((2.15, 1.55), (-.25, -.3)):
            K.montante((x, y, -2.05), (x - s * .1, yala, -.45), .09, M.acciaio)
            K.montante((x, y, -2.05), (s * .45, y - .05, -.8), .06, M.acciaio)
        K.montante((x, 2.15, -2.05), (x - s * .1, -.3, -.45), .045, M.acciaio)
        K.montante((s * .62, 3.95, -.34), (s * .70, 3.5, -.4), .08, M.bruciato)
        F.sfera(s * 7.18, LE - 1.7, .09, .06, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    for y in (2.15, -.25):
        K.montante((-1.95, y, -2.05), (1.95, y, -2.05), .055, M.acciaio)
    # bombe sotto la pancia
    bomba = B.materiale('bomba', '#5f6468', .45, .5)
    for x, y in ((0, .9), (-.42, -.35), (.42, -.35)):
        F.fusoliera([(y + .65, .02, -1.08, -1.12, 2), (y + .45, .17, -.93, -1.27, 2), (y, .19, -.91, -1.29, 2), (y - .45, .11, -.99, -1.21, 2), (y - .65, .03, -1.07, -1.13, 2)],
                    bomba, x0=x, nome='bomba', passi=20)
        for dx, dz in ((.34, .03), (.03, .34)):
            F.scatola(x, y - .55, -1.10 - dz / 2, dx, .22, dz, bomba, 0, nome='aletta')
        F.cilindro((x, y, -.95), (x * .8, y, -.75), .04, M.brunito)
    F.cilindro((0, -2.6, .55), (0, -2.7, 1.4), .035, M.brunito, r2=.015)
    return dict(META)
