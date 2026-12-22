"""Ilyushin Il-2 di Misha Volkov. Apertura 14,60 m, lunghezza 11,65 m: una vasca corazzata con le ali, i carrelli in due gondole e il mitragliere dietro."""
import forme as F
import aereo as A
import banco as B
import caccia_kit as K

META = dict(id='sturmovik', cartella='aircraft', nome='IL-2 STURMOVIK', apertura_m=14.6, apertura_u=54, riquadro_u=(60, 52), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=5.02, z=0, r=1.72, pale=3)],
            bocche=[(-2.75, 2.7), (2.75, 2.7), (-3.4, 1.6), (3.4, 1.6)], punte_ala=[(-7.1, .1), (7.1, .1)], fumo=[(0, 3.2)])

VERDE, SCURO, SABBIA, VENTRE, ROSSO, BIANCO = '#5a6a40', '#34422f', '#7b6d4b', '#9eb3bd', '#e0334c', '#eceae2'
ALI = dict(semi=7.3, corda_int=2.95, corda_est=1.36, y_int=1.92, freccia=1.02, diedro=3.2, z0=-.52, spess=(.15, .09), punta=.12)
CODA = dict(semi=2.35, corda_int=1.62, corda_est=.90, y_int=-4.62, freccia=.44, z0=.22, spess=(.10, .07), punta=.30)


ROSSA = '#c92a2a'


def insegna(t, x, y, r):
    """La stella di oggi, con i fili bianco, blu e rosso della bandiera."""
    for k, c in ((1.34, ROSSA), (1.24, '#2b55b0'), (1.0, '#eceae2'), (.78, ROSSA)):
        t.stella(x, y, r * k, c)


def livrea():
    t, g, l = K.livrea((7.6, -6.7, 5.7), ALI, CODA, VERDE, [(SCURO, 2.4, .52), (SABBIA, 1.7, .64)], VENTRE, ROSSO, insegna, (5.15, .30, .78), (-2.75, .06, .56),
                       (-4.22, -3.74), 6.50, larga=.75, ppm=104, seme=231)
    for s in (-1, 1):
        t.fuliggine(s * .55, 3.0, 2.6, .13, .9)
        t.fuliggine(s * 2.75, 1.8, 1.7, .10, .7)
        for i in range(3):                                                                     # rotaie dei razzi e tacche dei carri
            t.pannello([(s * (3.9 + i * .34), 1.0), (s * (3.9 + i * .34), .1)], forza=.4)
        for i in range(5):
            t.rettangolo(s * (1.12 + i * .20) - .05, -.62, s * (1.12 + i * .20) + .05, -.34, BIANCO)
    t.rettangolo(-.72, 3.55, .72, 3.75, BIANCO)
    t.rettangolo(-.72, 3.75, .72, 4.5, ROSSO)
    l.rettangolo(3.55, -1.4, 3.75, 1.2, BIANCO)
    l.rettangolo(3.75, -1.4, 4.7, 1.2, ROSSO)
    l.testo(-1.55, .06, '12', .58, BIANCO)
    insegna(l, -5.72, 1.10, .40)
    for q, f in ((t, 1.15), (g, 1.0), (l, 1.0)):
        q.invecchia(f)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.08)
    F.fusoliera([(4.72, .42, .40, -.44, 2.1), (4.4, .54, .50, -.62, 2.3), (3.4, .62, .58, -.82, 2.6), (2.2, .66, .64, -.92, 2.6), (1.0, .68, .70, -.92, 2.6),
                 (-.4, .66, .70, -.86, 2.4), (-1.8, .56, .58, -.68, 2.2), (-3.2, .40, .46, -.44, 2.1), (-4.6, .24, .36, -.20, 2), (-5.8, .08, .28, .0, 2), (-6.25, .02, .2, .1, 2)], v)
    A.fai_ogiva(M, 0, 4.74, 0, .38, .66, B.materiale('ogiva', ROSSO, .34, .1, .3))
    K.ala(ALI, v)
    K.ala(CODA, v, camber=0)
    K.deriva(v, [(.15, -4.35, -6.05), (.55, -4.85, -6.35), (1.0, -5.10, -6.42), (1.4, -5.34, -6.36), (1.7, -5.58, -6.18), (1.8, -5.78, -6.02)])
    F.fusoliera([(2.1, .5, -.40, -.76, 2.3), (1.1, 1.0, -.34, -.88, 2.3), (-.5, 1.0, -.34, -.84, 2.3), (-1.5, .6, -.24, -.64, 2)], v, nome='raccordo')
    F.fusoliera([(3.35, .10, .74, .52, 2.4), (3.1, .17, .84, .50, 2.6), (2.3, .15, .78, .5, 2.4), (1.7, .04, .68, .5, 2)], v, nome='presa')
    F.scatola(0, 3.33, .70, .22, .05, .12, M.scuro, .02, nome='bocca_presa')
    for s in (-1, 1):
        # gondole dei carrelli: la sagoma inconfondibile dell'Il-2
        F.fusoliera([(2.35, .06, -.30, -.52, 2), (2.05, .27, -.12, -.74, 2.3), (1.0, .32, -.06, -.84, 2.4), (-.4, .28, -.10, -.72, 2.3), (-1.4, .12, -.2, -.5, 2), (-1.8, .03, -.28, -.4, 2)], v, x0=s * 1.98, nome='gondola')
        z = -.52 + 2.75 * .056
        F.cilindro((s * 2.75, 1.2, z), (s * 2.75, 2.1, z), .10, M.brunito, r2=.075, lati=16)   # cannoni da 23 mm
        F.cilindro((s * 2.75, 2.0, z), (s * 2.75, 2.75, z), .048, M.brunito, lati=12)
        F.cilindro((s * 3.4, 1.1, z + .04), (s * 3.4, 1.75, z + .04), .038, M.brunito, lati=12)
        for i in range(3):                                                                     # razzi sotto le ali
            x = 3.9 + i * .34
            F.cilindro((s * x, .1, z - .12), (s * x, 1.35, z - .12), .07, M.acciaio, lati=12)
            F.cilindro((s * x, 1.35, z - .12), (s * x, 1.62, z - .12), .07, M.brunito, r2=.01, lati=12)
    A.abitacolo(M, 1.45, -1.65, .42, .72)
    A.pilota(M, .72, 1.12, casco=B.materiale('casco', '#4a3322', .6), scala=1.05)
    A.pilota(M, -.92, 1.04, casco=B.materiale('casco2', '#5b4630', .6), scala=.95, schienale=False)
    A.tettuccio(M, [(1.85, .18, .76, .56, 2.3), (1.45, .40, 1.14, .46, 2.5), (.9, .45, 1.34, .42, 2.5), (.1, .46, 1.36, .42, 2.5), (-.7, .44, 1.28, .44, 2.4), (-1.35, .32, 1.04, .5, 2.2)],
                montanti=(1.45, .86, .14, -.52), correnti=(60, 120, 14, 166), mat_telaio=B.materiale('telaio', '#4b5a38', .5), spessore=.065)
    F.cilindro((0, -1.25, 1.12), (.28, -2.45, 1.32), .045, M.brunito, lati=12)                 # mitragliera di coda
    K.scarichi(M, .58, 3.95, .20, 6, .25, .062)
    K.luci(M, ALI)
    F.cilindro((0, -2.2, .55), (0, -2.3, 1.45), .034, M.brunito, r2=.014)
    return dict(META)
