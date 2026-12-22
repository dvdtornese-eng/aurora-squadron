"""Dornier Do 335 di Greta Falk. Apertura 13,80 m, lunghezza 13,85 m: un'elica davanti e una dietro, coda a croce."""
import numpy as np
import forme as F
import aereo as A
import banco as B
import caccia_kit as K

META = dict(id='pfeil', cartella='aircraft', nome='DO 335 PFEIL', apertura_m=13.8, apertura_u=52, riquadro_u=(58, 62), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=6.02, z=0, r=1.75, pale=3), dict(x=0, y=-6.72, z=0, r=1.62, pale=3)],
            bocche=[(0, 6.7), (-.26, 5.2), (.26, 5.2)], punte_ala=[(-6.7, -.7), (6.7, -.7)], fumo=[(0, 3.8)])

BRUNO, VERDE, VENTRE, LIMA, BIANCO, ORO, ROSSO, NERO = '#4a5444', '#6d7a4c', '#9fb2b6', '#d6ff4a', '#eceae2', '#f3c62f', '#cf2a27', '#1b1b1b'
ALI = dict(semi=6.9, corda_int=3.35, corda_est=1.52, y_int=1.62, freccia=1.86, diedro=5.5, z0=-.40, spess=(.14, .09), punta=.10)
CODA = dict(semi=2.75, corda_int=1.75, corda_est=.98, y_int=-4.02, freccia=.62, z0=.10, spess=(.10, .07), punta=.24)


def insegna(t, x, y, r):
    """Coccarda con i colori della bandiera di oggi."""
    t.coccarda(x, y, r, [(1.08, BIANCO), (1, ORO), (.68, ROSSO), (.36, NERO)])


def livrea():
    t, g, l = K.livrea((7.2, -7.6, 6.9), ALI, CODA, BRUNO, [(VERDE, 2.6, .50)], VENTRE, LIMA, insegna, (4.75, -.95, .72), (-2.35, .08, .50),
                       (-3.86, -3.42), 6.12, larga=.8, ppm=104, seme=241)
    le, te = K.bordi(ALI)
    for s in (-1, 1):
        t.fuliggine(s * .6, 3.4, 2.4, .11, .8)
        t.fuliggine(s * .5, -2.4, 2.0, .11, .8)
        for i in range(4):                                                                     # frecce da «prototipo» lungo l'ala
            x = 1.5 + i * .44
            y = le(x) - 1.15
            t.poligono([(s * x, y), (s * (x + .22), y - .18), (s * x, y - .36), (s * (x + .16), y - .36), (s * (x + .38), y - .18), (s * (x + .16), y)], LIMA)
    t.rettangolo(-.8, 4.9, .8, 5.05, BIANCO)
    t.rettangolo(-.8, 5.05, .8, 5.55, LIMA)
    l.rettangolo(4.9, -1.4, 5.05, 1.4, BIANCO)
    l.rettangolo(5.05, -1.4, 5.55, 1.4, LIMA)
    l.testo(-1.15, .06, '35', .56, LIMA)
    for i, c in enumerate((NERO, ROSSO, ORO)):
        l.rettangolo(-5.7, 1.32 - i * .16, -5.0, 1.48 - i * .16, c)
    for q, f in ((t, .8), (g, .9), (l, .7)):
        q.invecchia(f)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.2)
    lima = B.materiale('ogiva', LIMA, .34, .1, .3)
    F.fusoliera([(5.72, .60, .60, -.62, 2.0), (5.5, .68, .66, -.70, 2.0), (4.6, .72, .70, -.80, 2.1), (3.2, .70, .74, -.86, 2.2), (1.8, .70, .80, -.88, 2.3), (.4, .72, .84, -.90, 2.3),
                 (-1.2, .74, .84, -.92, 2.2), (-2.8, .66, .72, -.80, 2.1), (-4.4, .48, .54, -.54, 2.0), (-5.6, .32, .36, -.34, 2.0), (-6.3, .25, .26, -.26, 2.0)], v)
    F.cilindro((0, 5.70, 0), (0, 5.76, 0), .56, M.scuro)                                       # bocca anulare del radiatore
    F.anello(0, 5.72, 0, .59, .045, lima, 'y')
    A.fai_ogiva(M, 0, 5.72, 0, .36, .72, lima)
    F.cilindro((0, 6.4, 0), (0, 6.8, 0), .06, M.brunito)
    q = np.linspace(0, 1, 9)
    F.fusoliera([(-6.32 - .82 * a, .27 * np.sqrt(max(1e-4, 1 - a * a)), .27 * np.sqrt(max(1e-4, 1 - a * a)), -.27 * np.sqrt(max(1e-4, 1 - a * a)), 2) for a in q], lima, nome='ogiva', passi=20)
    K.ala(ALI, v)
    K.ala(CODA, v, camber=0)
    K.deriva(v, [(.2, -3.85, -5.85), (.7, -4.42, -6.02), (1.2, -4.82, -6.05), (1.6, -5.12, -5.98), (1.85, -5.36, -5.8), (1.92, -5.5, -5.66)])
    K.deriva(v, [(-1.45, -5.10, -5.85), (-1.2, -4.85, -5.98), (-.7, -4.45, -6.0), (-.2, -3.95, -5.85)])
    F.fusoliera([(1.9, .5, -.36, -.74, 2.2), (.8, 1.05, -.24, -.84, 2.2), (-1.0, 1.05, -.24, -.80, 2.2), (-2.2, .55, -.2, -.66, 2)], v, nome='raccordo')
    F.fusoliera([(-1.2, .20, -.80, -1.18, 2.4), (-1.6, .36, -.72, -1.26, 2.6), (-2.6, .30, -.62, -1.08, 2.4), (-3.6, .08, -.55, -.8, 2)], v, nome='presa')
    A.abitacolo(M, 2.72, 1.05, .38, .84)
    A.pilota(M, 1.78, 1.24, casco=B.materiale('casco', '#2d2a28', .5), scala=1.05)
    A.tettuccio(M, [(3.12, .16, .88, .66, 2.2), (2.72, .36, 1.26, .56, 2.4), (2.2, .43, 1.48, .52, 2.4), (1.5, .43, 1.50, .52, 2.4), (.95, .32, 1.26, .58, 2.2), (.40, .12, .98, .7, 2)],
                montanti=(2.72, 2.2, 1.0), correnti=(60, 120, 14, 166), mat_telaio=B.materiale('telaio', '#5c674f', .5), spessore=.055)
    for s in (-1, 1):
        F.sfera(s * .40, 2.15, 1.18, .10, v, (1, 1.8, 1), 'bolla')
        F.cilindro((s * .26, 4.3, .62), (s * .26, 5.25, .62), .042, M.brunito, lati=12)        # due cannoncini sopra il motore
        for i in range(4):                                                                     # razzi sotto le ali
            x = 2.6 + i * .42
            le = K.bordi(ALI)[0](x)
            z = -.40 + x * .096 - .16
            F.cilindro((s * x, le - 1.0, z), (s * x, le + .18, z), .075, M.acciaio, lati=12)
            F.cilindro((s * x, le + .18, z), (s * x, le + .46, z), .075, lima, r2=.01, lati=12)
    K.scarichi(M, .64, 4.5, .20, 6, .25, .06)
    K.scarichi(M, .58, -1.9, .24, 6, .25, .06)
    K.luci(M, ALI)
    return dict(META)
