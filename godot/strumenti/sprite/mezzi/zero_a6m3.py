"""Mitsubishi A6M3 Zero modello 32 "Hamp", Rabaul 1942. Apertura 11,0 m, lunghezza 9,06 m, punte tagliate.

Qui sta anche cellula(): la forma dello Zero con ala, ogiva e scarichi a scelta (serve a A6M5 e agli assi).
"""
import forme as F
import aereo as A
import banco as B
from mezzi import zero_a6m2 as Z

VERDE, GRIGIO = '#3d4f3a', Z.GRIGIO

META = dict(id='wasp', cartella='enemies', nome='A6M3 ZERO', apertura_m=11.0, apertura_u=34, riquadro_u=(38, 34), verso=-1, virata=3, tonneau=True,
            eliche=[dict(x=0, y=4.33, z=0, r=1.5, pale=3)],
            bocche=[(-2.3, 2.15), (2.3, 2.15), (-.22, 3.9), (.22, 3.9)], punte_ala=[(-5.48, .7), (5.48, .7)], fumo=[(0, 2.6)])

# semiapertura, corda alla punta, freccia del bordo d'entrata, raccordo, tipo di punta
ALI = dict(a6m2=(6.0, 1.28, .52, .20, 'tonda'), quadra=(5.5, 1.40, .48, .02, 'quadra'), tonda=(5.5, 1.48, .48, .17, 'tonda'))


def chiazze(t):
    """Verde di campo dato a mano, fitto, sul grigio di fabbrica."""
    t.macchie(VERDE, .9, .50, .10, seme=311, alfa=.92)
    t.spruzzi(VERDE, int((t.xmax - t.xmin) * (t.ymax - t.ymin) * 3.4), (.07, .22), seme=312, alfa=.9)
    t.spruzzi('#2f3f2e', int((t.xmax - t.xmin) * (t.ymax - t.ymin) * .8), (.05, .14), seme=313, alfa=.6)


def pianta(tipo):
    semi, est, freccia, punta, forma = ALI[tipo]
    st = F.pianta_trapezia(semi, 2.62, est, 2.22, freccia=freccia, diedro=5.7, z0=-.42, spess=(.145, .09), punta=punta, forma=forma)
    if forma == 'quadra':       # taglio dritto con gli spigoli appena smussati
        x, le, te, z, tc = st[-1]
        st = [s for s in st if s[0] < semi - .14] + [(semi - .13, le + .006, te - .006, z - .012, tc), (semi - .04, le - .03, te + .03, z - .004, tc), (semi, le - .13, te + .10, z, tc * .7)]
    return st


def cellula(M, v, ala='quadra', ogiva=(.21, .42), col_ogiva='#8d2b22', singoli=False, presa=False):
    """Forma dello Zero. singoli = scarichi a tubetti attorno al cofano; presa = presa d'aria sopra il cofano."""
    semi = ALI[ala][0]
    A.motore_radiale(M, 4.20, .60, 1.22, v, ogiva=ogiva, mat_ogiva=B.materiale('ogiva', col_ogiva, .4, 0, .3), cilindri=7)
    F.fusoliera([(3.0, .55, .56, -.56, 2.0), (2.4, .545, .57, -.60, 2.1), (1.6, .54, .55, -.66, 2.2), (.6, .53, .50, -.66, 2.2), (-.6, .47, .46, -.58, 2.1),
                 (-1.8, .36, .42, -.42, 2.0), (-3.0, .23, .36, -.22, 2.0), (-4.0, .11, .28, -.02, 2.0), (-4.75, .025, .16, .08, 2.0)], v)
    F.ala(pianta(ala), v)
    F.fusoliera([(2.1, .50, -.30, -.52, 2.2), (1.2, .74, -.22, -.60, 2.2), (0, .72, -.22, -.58, 2.2), (-.9, .45, -.10, -.48, 2.0), (-1.7, .2, 0, -.3, 2)], v, nome='raccordo')
    F.ala(F.pianta_trapezia(2.28, 1.30, .62, -3.18, freccia=.38, diedro=0, z0=.20, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.1, -2.9, -4.55), (.4, -3.2, -4.72), (.8, -3.5, -4.80), (1.15, -3.78, -4.78), (1.35, -4.0, -4.68), (1.43, -4.2, -4.5))],
          v, specchia=False, verticale=True, nome='deriva')
    A.abitacolo(M, 1.45, -.95, .36, .50)
    A.pilota(M, .35, .86)
    tel = B.materiale('telaio', '#7d8877', .5)
    A.tettuccio(M, [(1.75, .20, .52, .30, 2.2), (1.42, .34, .82, .25, 2.3), (.95, .385, 1.02, .2, 2.3), (.2, .39, 1.05, .2, 2.3), (-.5, .37, .96, .2, 2.2), (-1.1, .30, .74, .2, 2.1), (-1.6, .15, .52, .25, 2)],
                montanti=(1.42, .95, .55, .15, -.25, -.62, -.98), correnti=(90, 48, 132, 14, 166), mat_telaio=tel, spessore=.035)
    if presa:      # presa del carburatore sul dorso del cofano (modelli dal 32 in poi)
        F.fusoliera([(4.02, .13, .66, .46, 2.6), (3.6, .14, .70, .46, 2.6), (3.0, .09, .62, .46, 2.2), (2.7, .03, .57, .50, 2)], v, nome='presa')
        F.scatola(0, 4.01, .53, .18, .05, .10, M.scuro, .02, nome='bocca_presa')
    for s in (-1, 1):
        F.cilindro((s * 2.3, 1.9, -.20), (s * 2.3, 2.5, -.20), .048, M.brunito)
        if singoli:
            for i, (x, z) in enumerate(((.50, .34), (.575, .17), (.60, -.02), (.575, -.22))):
                F.cilindro((s * (x - .04), 3.05 - i * .03, z), (s * (x + .13), 2.66 - i * .03, z), .062, M.bruciato, nome='scarico')
                F.cilindro((s * (x + .128), 2.665 - i * .03, z), (s * (x + .14), 2.64 - i * .03, z), .045, M.scuro, nome='foro')
        else:
            F.cilindro((s * .56, 2.95, -.28), (s * .64, 2.62, -.30), .06, M.bruciato)
        F.sfera(s * (semi - .2), .75 if ala != 'a6m2' else .95, .08 if ala != 'a6m2' else .13, .05, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, -.95, .7), (0, -1.05, 1.5), .035, M.brunito, r2=.015)
    F.cilindro((-4.25 if ala != 'a6m2' else -4.6, 1.45, .0), (-4.25 if ala != 'a6m2' else -4.6, 2.2, .0), .022, M.brunito)


def costruisci(**kw):
    M = A.Materiali()
    t, g, l = Z.livrea(macchie=chiazze, codice='', bordo_hino=.07, ventre='#a3a58f')
    l.testo(-4.22, .92, 'T2-190', .19, '#a8261f')
    v = B.vernice('vernice', t, g, l)
    cellula(M, v, 'quadra', presa=True)
    return META
