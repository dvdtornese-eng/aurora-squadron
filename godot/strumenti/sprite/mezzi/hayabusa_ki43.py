"""Nakajima Ki-43-I Hayabusa dell'esercito. Apertura 11,44 m, lunghezza 8,83 m.
Fusoliera sottile, bordo d'entrata quasi dritto, tettuccio corto, elica a due pale."""
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='viper', cartella='enemies', nome='KI-43 HAYABUSA', apertura_m=11.44, apertura_u=38, riquadro_u=(42, 34), verso=-1, virata=3, tonneau=True,
            eliche=[dict(x=0, y=4.0, z=0, r=1.45, pale=2)],
            bocche=[(-.2, 3.6), (.2, 3.6)], punte_ala=[(-5.68, .65), (5.68, .65)], fumo=[(0, 2.4)])

METALLO, VERDE, ROSSO = '#b4b7b0', '#4d5b3c', '#a5231f'


def chiazze(t, densita=1.0):
    """Verde a spugnate sul metallo nudo."""
    n = (t.xmax - t.xmin) * (t.ymax - t.ymin) * densita
    t.macchie(VERDE, .8, .53, .08, seme=431, alfa=.93)
    t.spruzzi(VERDE, int(n * 3.0), (.07, .2), seme=432, alfa=.95)
    t.spruzzi('#3d4931', int(n * .9), (.05, .13), seme=433, alfa=.75)


def freccia(l):
    """Freccia rossa sulla deriva, punta in avanti e in alto (vista di fianco: x = y del mezzo, y = quota)."""
    l.linea([(-4.45, .4), (-3.78, .9)], .16, ROSSO)
    l.poligono([(-3.45, 1.14), (-3.95, 1.16), (-3.68, .72)], ROSSO)


def livrea(densita=1.0, fasce=((-1.95, -1.55), (-1.34, -1.14))):
    t = Tela(-5.9, 5.9, -4.8, 4.5, 120, METALLO, seme=43)
    chiazze(t, densita)
    for s in (-1, 1):
        t.poligono([(s * .55, 2.0), (s * 3.4, 1.92), (s * 3.4, 1.70), (s * .55, 1.76)], '#d0a12e')   # identificazione
        t.hinomaru(s * 3.9, .80, .60, .07)
        t.pannello([(s * .5, 1.3), (s * 5.4, 1.1)])
        t.pannello([(s * .5, .35), (s * 5.45, .55)])
        for x in (1.2, 2.0, 2.8, 3.6, 4.5, 5.1):
            t.pannello([(s * x, 1.95), (s * x, -.2)], forza=.35)
            t.rivetti([(s * (x + .12), 1.75), (s * (x + .12), .05)], .2)
        t.fessura([(s * 2.9, -.28), (s * 2.9, .18), (s * 5.25, .48), (s * 5.45, .30)])
        t.fessura([(s * .7, -.10), (s * 2.8, .10)], .05)
        t.portello(s * 1.45, .65, s * 1.95, 1.2)
        t.linea([(s * .68, 1.7), (s * .68, -.2)], .04, '#8d2b22', .8)
        t.fessura([(s * .2, -3.5), (s * 1.9, -3.55)], .06)
        t.pannello([(s * .95, -2.95), (s * .95, -3.9)], forza=.4)
        t.graffi([(s * .6, 2.05), (s * 5.3, 1.8), (s * 5.3, 1.6), (s * .6, 1.6)], .35)
        t.graffi([(s * .5, 1.5), (s * 1.2, 1.5), (s * 1.2, -.3), (s * .5, -.3)], .45)
    # antiriflesso sul muso, fasce bianche
    t.poligono([(-.36, 1.6), (.36, 1.6), (.44, 2.75), (-.44, 2.75)], '#262c22')
    t.rettangolo(-.75, 2.75, .75, 2.9, '#2d3328')
    for y0, y1 in fasce:
        t.rettangolo(-.6, y0, .6, y1, '#eeebe0')
    for y in (2.75, 1.5, -.9, -1.4, -2.25, -3.0):
        t.pannello([(-.6, y), (.6, y)])
    t.rivetti([(-.16, -1.0), (-.08, -3.8)], .18)
    t.rivetti([(.16, -1.0), (.08, -3.8)], .18)
    for s in (-1, 1):
        t.linea([(s * .14, 3.75), (s * .14, 2.2)], .065, '#0a0c0d')
        t.fuliggine(s * .55, 2.6, 2.6, .15, .75)
    t.invecchia(1.05)
    g = Tela(-5.9, 5.9, -4.8, 4.5, 50, '#a7aaa4', seme=44)
    for s in (-1, 1):
        g.hinomaru(s * 3.9, .80, .60)
        for x in (1.2, 2.8, 4.5):
            g.pannello([(s * x, 1.95), (s * x, -.2)])
    g.cerchio(0, .9, .3, '#6f7468')
    g.invecchia(1.0)
    l = Tela(-4.8, 4.5, -1.2, 1.9, 110, METALLO, seme=45)
    chiazze(l, densita)
    l.rettangolo(-4.8, -1.2, 2.7, -.2, '#a7aaa4', sfuma=.07)
    for y0, y1 in fasce:
        l.rettangolo(y0, -1, y1, .8, '#eeebe0')
    for y in (2.75, 1.5, -.9, -2.25, -3.0):
        l.pannello([(y, -.7), (y, .6)])
    l.fessura([(-3.85, .1), (-3.85, 1.4)])
    freccia(l)
    l.invecchia(1.0)
    return t, g, l


def cellula(M, v):
    A.motore_radiale(M, 3.88, .575, 1.08, v, ogiva=(.21, .40), mat_ogiva=B.materiale('ogiva', '#7a3424', .45, 0, .3), cilindri=7)
    F.fusoliera([(2.85, .51, .53, -.53, 2.0), (2.2, .49, .55, -.57, 2.1), (1.3, .46, .50, -.62, 2.2), (.4, .43, .47, -.60, 2.1), (-.6, .36, .44, -.52, 2.0),
                 (-1.8, .25, .39, -.34, 2.0), (-2.9, .16, .33, -.14, 2.0), (-3.8, .08, .26, .02, 2.0), (-4.5, .018, .16, .09, 2.0)], v)
    # ala: entrata quasi dritta, uscita che risale verso la punta
    F.ala(F.pianta_trapezia(5.72, 2.50, 1.22, 2.0, freccia=.14, diedro=6, z0=-.42, spess=(.145, .085), punta=.17), v)
    F.fusoliera([(1.9, .42, -.28, -.50, 2.2), (1.1, .62, -.22, -.58, 2.2), (0, .60, -.22, -.56, 2.2), (-.8, .38, -.10, -.46, 2.0), (-1.5, .18, 0, -.3, 2)], v, nome='raccordo')
    # piano di coda avanzato rispetto al timone
    F.ala(F.pianta_trapezia(2.05, 1.28, .62, -2.68, freccia=.34, diedro=0, z0=.20, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.1, -2.75, -4.30), (.4, -3.0, -4.50), (.8, -3.3, -4.56), (1.15, -3.62, -4.53), (1.33, -3.85, -4.45), (1.42, -4.05, -4.25))],
          v, specchia=False, verticale=True, nome='deriva')
    A.abitacolo(M, 1.2, -.45, .31, .48)
    A.pilota(M, .34, .82, scala=.95)
    tel = B.materiale('telaio', '#828c72', .5)
    A.tettuccio(M, [(1.45, .18, .52, .30, 2.2), (1.12, .30, .80, .25, 2.3), (.7, .34, 1.02, .2, 2.3), (.15, .34, 1.05, .2, 2.3), (-.3, .29, .90, .2, 2.2), (-.85, .12, .55, .28, 2)],
                montanti=(1.12, .68, .18, -.3), correnti=(90, 45, 135, 14, 166), mat_telaio=tel, spessore=.035)
    F.cilindro((0, 1.05, .80), (0, 1.95, .80), .048, M.brunito)       # collimatore a cannocchiale
    for s in (-1, 1):
        F.cilindro((s * .52, 2.75, -.28), (s * .60, 2.42, -.30), .06, M.bruciato)
        F.sfera(s * 5.46, .9, .17, .05, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, -.55, .65), (0, -.65, 1.4), .032, M.brunito, r2=.014)
    F.cilindro((-4.4, 1.35, .0), (-4.4, 2.1, .0), .022, M.brunito)


def costruisci(**kw):
    M = A.Materiali()
    t, g, l = livrea(**kw)
    for s in (-1, 1):      # freccia rossa anche sul piano di coda, perche' si legga dall'alto
        t.linea([(s * .45, -3.75), (s * 1.3, -3.2)], .15, ROSSO)
        t.poligono([(s * 1.62, -2.98), (s * 1.12, -3.02), (s * 1.38, -3.44)], ROSSO)
    cellula(M, B.vernice('vernice', t, g, l))
    return META
