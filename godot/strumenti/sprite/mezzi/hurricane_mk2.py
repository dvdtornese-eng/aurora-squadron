"""Hawker Hurricane Mk IIB di Arjan Rathore. Apertura 12,19 m, lunghezza 9,81 m: ala spessa, gobba, dodici mitragliatrici."""
import forme as F
import aereo as A
import banco as B
import caccia_kit as K

META = dict(id='hurricane', cartella='aircraft', nome='HURRICANE MK II', apertura_m=12.19, apertura_u=47, riquadro_u=(53, 46), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=4.02, z=0, r=1.68, pale=3)],
            bocche=[(-2.3, 1.5), (2.3, 1.5), (-3.1, 1.4), (3.1, 1.4), (-4.1, 1.2), (4.1, 1.2)], punte_ala=[(-5.95, .1), (5.95, .1)], fumo=[(0, 2.5)])

VERDE, TERRA, VENTRE, ZAFFERANO, BIANCO, SMERALDO, BLU = '#48563a', '#7a6242', '#a9b4b0', '#ff9a2e', '#eceae2', '#1f8a45', '#23318a'
ALI = dict(semi=6.09, corda_int=2.72, corda_est=1.42, y_int=1.72, freccia=.62, diedro=3.5, z0=-.56, spess=(.165, .11), punta=.17)
CODA = dict(semi=1.70, corda_int=1.34, corda_est=.86, y_int=-3.80, freccia=.34, z0=.20, spess=(.10, .07), punta=.36)


def insegna(t, x, y, r):
    """Coccarda con i colori della bandiera di oggi, e il cerchio blu nel mezzo."""
    t.coccarda(x, y, r, [(1, ZAFFERANO), (.72, BIANCO), (.44, SMERALDO), (.17, BLU)])


def livrea():
    t, g, l = K.livrea((6.4, -5.7, 4.7), ALI, CODA, VERDE, [(TERRA, 2.5, .50)], VENTRE, ZAFFERANO, insegna, (4.35, .25, .78), (-1.75, .02, .48),
                       (-3.42, -2.98), 5.38, larga=.62, seme=211)
    for s in (-1, 1):
        for x in (2.1, 2.45, 2.8, 3.15):
            t.rettangolo(s * x - .08, 1.1, s * x + .08, 1.62, '#a8322a', .85)                # tela rossa sulle armi
        t.fuliggine(s * .44, 2.2, 2.6, .10, .8)
        # due nuvole di pioggia stilizzate: il suo reparto si chiama Monsoon
        for dx, dy, r in ((0, 0, .26), (.27, .05, .20), (-.27, .04, .20)):
            t.cerchio(s * (1.62 + dx), .12 + dy, r, BIANCO)
        for i in range(4):
            t.linea([(s * (1.36 + i * .18), -.18), (s * (1.28 + i * .18), -.44)], .045, BIANCO)
    t.fessura([(-.44, 1.15), (-.44, -.4)], .04)
    l.testo(-.75, .02, 'A', .46, '#d7d2c0')
    l.testo(-2.52, .04, 'R', .42, '#d7d2c0')
    for i, c in enumerate((ZAFFERANO, BIANCO, SMERALDO)):
        l.rettangolo(-4.32 - i * .18, .50, -4.14 - i * .18, 1.05, c)
    for q, f in ((t, .95), (g, 1.0), (l, .85)):
        q.invecchia(f)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.14)
    F.fusoliera([(3.78, .36, .36, -.38, 2), (3.55, .44, .40, -.52, 2.1), (2.8, .48, .46, -.68, 2.2), (1.9, .50, .56, -.78, 2.3), (1.1, .52, .72, -.78, 2.3),
                 (.2, .52, .80, -.76, 2.2), (-.7, .49, .84, -.70, 2.1), (-1.6, .41, .68, -.56, 2.0), (-2.8, .29, .48, -.36, 2), (-3.9, .17, .36, -.16, 2),
                 (-4.9, .06, .28, .02, 2), (-5.3, .02, .2, .1, 2)], v)
    A.fai_ogiva(M, 0, 3.80, 0, .35, .66, B.materiale('ogiva', ZAFFERANO, .34, .1, .3))
    K.ala(ALI, v)
    K.ala(CODA, v, camber=0)
    K.deriva(v, [(.15, -3.45, -5.2), (.5, -3.85, -5.42), (.9, -4.08, -5.48), (1.25, -4.28, -5.42), (1.5, -4.5, -5.28), (1.6, -4.72, -5.1)])
    F.fusoliera([(1.9, .4, -.46, -.72, 2.2), (1.0, .82, -.40, -.84, 2.2), (-.3, .86, -.38, -.80, 2.2), (-1.2, .5, -.3, -.62, 2)], v, nome='raccordo')
    F.scatola(0, -.35, -.98, .78, 1.25, .36, v, .08, nome='radiatore')
    A.abitacolo(M, 1.05, -.42, .34, .74)
    A.pilota(M, .22, 1.12, casco=B.materiale('turbante', ZAFFERANO, .8), scala=1.0)
    A.tettuccio(M, [(1.38, .14, .78, .58, 2.2), (1.05, .31, 1.14, .5, 2.3), (.6, .37, 1.32, .46, 2.3), (.0, .38, 1.34, .46, 2.3), (-.45, .33, 1.22, .5, 2.2), (-.92, .16, .96, .6, 2)],
                montanti=(1.05, .62, .24, -.14, -.5), correnti=(62, 118, 14, 166), mat_telaio=B.materiale('telaio', '#6f7b66', .5), spessore=.055)
    K.scarichi(M, .43, 3.05, .20, 3, .32, .065)
    for s in (-1, 1):
        for x in (2.1, 2.45, 2.8, 3.15, 3.8, 4.15):
            z = -.56 + x * .061
            le = K.bordi(ALI)[0](x)
            F.cilindro((s * x, le - .3, z), (s * x, le + .14, z), .038, M.brunito, lati=12)
    K.luci(M, ALI)
    F.cilindro((0, -1.35, .75), (0, -1.42, 1.62), .034, M.brunito, r2=.014)
    return dict(META)
