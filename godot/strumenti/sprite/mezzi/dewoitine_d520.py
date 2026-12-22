"""Dewoitine D.520 di Colette Marchand. Apertura 10,20 m, lunghezza 8,60 m: piccolo, muso lungo, abitacolo molto indietro."""
import forme as F
import aereo as A
import banco as B
import caccia_kit as K

META = dict(id='dewoitine', cartella='aircraft', nome='DEWOITINE D.520', apertura_m=10.2, apertura_u=42, riquadro_u=(48, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=3.98, z=0, r=1.52, pale=3)],
            bocche=[(0, 4.5), (-2.3, 1.2), (2.3, 1.2)], punte_ala=[(-4.95, .1), (4.95, .1)], fumo=[(0, 2.4)])

GRIGIO, KAKI, BRUNO, VENTRE, VIOLA, BIANCO, BLU, ROSSO = '#66747c', '#57603f', '#54402f', '#9fb0b8', '#8a7bff', '#eceae2', '#24478f', '#d8323f'
ALI = dict(semi=5.1, corda_int=2.22, corda_est=1.02, y_int=1.22, freccia=.58, diedro=4.5, z0=-.44, spess=(.145, .09), punta=.18)
CODA = dict(semi=1.62, corda_int=1.10, corda_est=.62, y_int=-3.42, freccia=.38, z0=.16, spess=(.09, .07), punta=.36)


def insegna(t, x, y, r):
    t.coccarda(x, y, r, [(1, ROSSO), (.70, BIANCO), (.38, BLU)])


def livrea():
    t, g, l = K.livrea((5.4, -5.0, 4.5), ALI, CODA, GRIGIO, [(KAKI, 1.7, .55), (BRUNO, 1.5, .62)], VENTRE, VIOLA, insegna, (3.55, .10, .60), (-2.05, .06, .36),
                       (-3.02, -2.66), 4.42, larga=.55, ppm=124, seme=221)
    for s in (-1, 1):
        t.fuliggine(s * .38, 2.6, 2.8, .09, .7)
        t.rettangolo(s * 2.3 - .08, .7, s * 2.3 + .08, 1.12, '#a8322a', .85)
        # saetta viola lungo l'ala: è una pilota acrobatica
        t.poligono([(s * 1.0, .20), (s * 2.1, .02), (s * 1.95, -.16), (s * 2.95, -.34), (s * 1.75, -.34), (s * 1.9, -.14), (s * 1.0, .02)], VIOLA)
    t.poligono([(-.30, 3.5), (0, 2.5), (.30, 3.5), (.18, 3.6), (0, 3.0), (-.18, 3.6)], VIOLA)
    l.testo(-1.38, .05, '7', .42, BIANCO)
    for i, c in enumerate((BLU, BIANCO, ROSSO)):                                              # timone tricolore
        l.rettangolo(-3.98 - (i + 1) * .24, .36, -3.98 - i * .24, 2.2, c)
    l.poligono([(3.6, .02), (.9, .20), (.9, .06), (3.6, -.08)], VIOLA)
    for q, f in ((t, .7), (g, .8), (l, .6)):
        q.invecchia(f)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.22)
    F.fusoliera([(3.78, .31, .31, -.32, 2), (3.5, .38, .38, -.42, 2.1), (2.6, .42, .45, -.56, 2.2), (1.5, .45, .50, -.64, 2.2), (.4, .46, .52, -.64, 2.2),
                 (-.6, .44, .58, -.58, 2.1), (-1.5, .38, .66, -.48, 2), (-2.4, .27, .46, -.32, 2), (-3.3, .16, .32, -.14, 2), (-4.2, .05, .22, .02, 2), (-4.6, .02, .16, .08, 2)], v)
    A.fai_ogiva(M, 0, 3.78, 0, .31, .66, B.materiale('ogiva', VIOLA, .3, .1, .4))
    F.cilindro((0, 4.35, 0), (0, 4.66, 0), .06, M.brunito)                                    # cannone nel mozzo
    K.ala(ALI, v)
    K.ala(CODA, v, camber=0)
    K.deriva(v, [(.15, -3.10, -4.55), (.45, -3.45, -4.72), (.8, -3.68, -4.76), (1.15, -3.92, -4.70), (1.4, -4.14, -4.56), (1.48, -4.3, -4.44)])
    F.fusoliera([(1.4, .36, -.36, -.58, 2.2), (.6, .72, -.30, -.68, 2.2), (-.5, .72, -.3, -.64, 2.2), (-1.3, .4, -.2, -.5, 2)], v, nome='raccordo')
    F.scatola(0, .05, -.80, .62, 1.05, .30, v, .08, nome='radiatore')
    A.abitacolo(M, -.10, -1.38, .30, .58)
    A.pilota(M, -.82, .94, casco=B.materiale('casco', '#7a4a2a', .55), scala=.92)
    A.tettuccio(M, [(.22, .13, .62, .44, 2.2), (-.12, .28, .96, .36, 2.3), (-.55, .33, 1.12, .32, 2.3), (-1.05, .33, 1.12, .32, 2.3), (-1.5, .25, .92, .38, 2.1), (-1.9, .10, .72, .46, 2)],
                montanti=(-.12, -.58, -1.45), correnti=(62, 118, 14, 166), mat_telaio=B.materiale('telaio', '#5d6a72', .5), spessore=.05)
    K.scarichi(M, .37, 3.05, .16, 6, .24, .05)
    for s in (-1, 1):
        for x in (2.15, 2.45):
            F.cilindro((s * x, .7, -.44 + x * .079), (s * x, 1.16, -.44 + x * .079), .036, M.brunito, lati=12)
    K.luci(M, ALI)
    F.cilindro((0, -2.05, .55), (0, -2.12, 1.25), .032, M.brunito, r2=.013)
    return dict(META)
