"""Mitsubishi F1M2 "Pete": biplano compatto a scarpone centrale e galleggianti alari. Apertura 11,0 m, lunghezza 9,5 m."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela
from mezzi import alf_e7k as K

META = dict(id='gunship', cartella='enemies', nome='F1M PETE', apertura_m=11.0, apertura_u=40, riquadro_u=(44, 40), verso=-1, virata=3, tonneau=False,
            eliche=[dict(x=0, y=4.0, z=0, r=1.4, pale=3)],
            bocche=[(-.22, 3.35), (.22, 3.35), (0, -2.45)], punte_ala=[(-5.45, .75), (5.45, .75)], fumo=[(0, 2.6)])

VERDE, GRIGIO, NERO_BLU = '#3d4f3a', '#9aa096', '#1c2126'
SU_Y, SU_Z, GIU_Y, GIU_Z = 1.95, 1.28, .80, -.52


def livrea():
    f = Tela(-2.6, 2.6, -4.9, 4.2, 120, VERDE, seme=41)
    f.rettangolo(-.9, 2.42, .9, 4.2, NERO_BLU)
    for y in (2.42, 1.8, 1.0, -.9, -2.6, -3.3):
        f.pannello([(-.65, y), (.65, y)])
    for s in (-1, 1):
        f.pannello([(s * .3, 2.4), (s * .3, 1.0)])
        f.rivetti([(s * .2, -2.5), (s * .1, -4.2)], .18)
        f.fessura([(s * .2, -3.95), (s * 2.0, -3.85)], .06)
        for x in (.75, 1.4):
            f.linea([(s * x, -3.0), (s * x, -4.6)], .035, '#0c120c', .35)
        f.graffi([(s * .3, -3.05), (s * 1.9, -3.35), (s * 1.9, -3.5), (s * .3, -3.25)], .3)
        f.fuliggine(s * .5, 2.3, 2.4, .15, .7)
    f.rettangolo(-.6, -3.05, .6, -2.8, '#e9e4d6')
    f.invecchia(1.0)
    v = Tela(-2.6, 2.6, -4.9, 4.2, 60, GRIGIO, seme=42)
    v.rettangolo(-.9, 2.42, .9, 4.2, NERO_BLU)
    v.invecchia(.9)
    l = Tela(-4.9, 4.2, -1.3, 2.3, 100, VERDE, seme=43)
    l.rettangolo(-4.9, -1.3, 2.42, -.18, GRIGIO, sfuma=.05)
    l.rettangolo(2.42, -1.3, 4.2, 2.3, NERO_BLU)
    l.hinomaru(-1.95, .06, .38, .07)
    l.rettangolo(-3.05, -.6, -2.8, .7, '#e9e4d6')
    for y in (1.8, 1.0, -.9, -2.6):
        l.pannello([(y, -.8), (y, .7)])
    l.fessura([(-4.05, .2), (-4.05, 1.7)])
    l.testo(-3.82, 1.15, 'R-5', .28, '#e6e2d4')
    l.invecchia(1.0)

    cen = [x * .55 + .9 for x in range(8)]

    def alett(y_le, k=1.0):
        return [(2.7 * k, y_le - 1.5), (2.8 * k, y_le - 1.12), (4.7 * k, y_le - 1.15), (5.1 * k, y_le - 1.3)]
    su = K.tela_ala(5.5, -.5, 2.2, VERDE, 44, cen, alett(SU_Y), (3.75, SU_Y - .80, .58, .11))
    for s in (-1, 1):
        su.poligono([(s * .7, SU_Y - .05), (s * 4.6, SU_Y - .22), (s * 4.6, SU_Y - .38), (s * .7, SU_Y - .2)], '#c79a2c')
        su.graffi([(s * .2, SU_Y + .05), (s * 4.8, SU_Y - .2), (s * 4.8, SU_Y - .4), (s * .2, SU_Y - .25)], .26)
        su.pannello([(s * .7, SU_Y), (s * .7, SU_Y - 1.5)])
    su.invecchia(1.0)
    giu = K.tela_ala(4.7, -1.2, 1.0, '#354533', 45, cen, alett(GIU_Y, .85))
    giu.invecchia(1.0)
    sotto_su = K.tela_ala(5.5, -.5, 2.2, GRIGIO, 46, cen, alett(SU_Y), ppm=50)
    sotto_su.invecchia(.8)
    sotto_giu = K.tela_ala(4.7, -1.2, 1.0, GRIGIO, 47, cen, alett(GIU_Y, .85), (3.0, GIU_Y - .75, .55, .09), ppm=60)
    sotto_giu.invecchia(.8)
    g = Tela(-4.7, 4.7, -3.0, 5.3, 100, GRIGIO, seme=48)
    for y in (4.2, 3.0, 1.4, -.4, -1.6):
        g.pannello([(-.7, y), (.7, y)])
    g.linea([(0, 4.6), (0, -2.0)], .1, '#4c534a', .75)
    g.rettangolo(-.32, 4.42, .32, 4.6, '#3a403a', .85)
    for s in (-1, 1):
        g.pannello([(s * 3.75, .5), (s * 4.55, .5)])
        g.rettangolo(s * 4.15 - .22, 1.42, s * 4.15 + .22, 1.56, '#3a403a', .85)
    g.invecchia(1.2)
    return (f, v, l), (su, sotto_su), (giu, sotto_giu), g


def scarpone(x, z, stazioni, mat):
    """stazioni: (y, mezza_larghezza, z_alto, z_basso) riferite al centro z."""
    F.fusoliera([(y, w, z + a, z + b, 2.5) for y, w, a, b in stazioni], mat, x0=x, nome='galleggiante')


def costruisci(**kw):
    M = A.Materiali()
    (f, fv, fl), su, giu, g = livrea()
    v = B.vernice('fus', f, fv, fl)
    vs, vg = B.vernice('ala_su', *su), B.vernice('ala_giu', *giu)
    vgal = B.vernice('gall', g)
    A.motore_radiale(M, 3.85, .72, 1.15, v, ogiva=(.24, .40), mat_ogiva=B.materiale('ogiva', '#5a3426', .4, .3), cilindri=7)
    F.fusoliera([(2.75, .66, .68, -.68, 2.0), (2.0, .58, .66, -.76, 2.1), (1.0, .55, .62, -.78, 2.3), (-.4, .52, .58, -.72, 2.3), (-1.6, .43, .52, -.58, 2.2),
                 (-2.8, .27, .42, -.34, 2.1), (-3.8, .13, .34, -.10, 2.0), (-4.55, .025, .22, .08, 2.0)], v)
    # ali ellittiche
    F.ala(K.profilo_ala(5.5, 1.82, .95, SU_Y, freccia=.30, diedro=1.0, z=SU_Z, punta=.20, ellisse=.9, incavo=(.34, .45), spess=(.12, .08)), vs, nome='ala_su')
    F.ala(K.profilo_ala(4.65, 1.60, .85, GIU_Y, freccia=.20, diedro=3.0, z=GIU_Z, punta=.20, ellisse=.9, x0=.3, spess=(.12, .08)), vg, nome='ala_giu')
    # coda
    F.ala(K.profilo_ala(2.2, 1.50, .85, -3.05, freccia=.40, z=.32, spess=(.10, .08), punta=.40, ellisse=.7), v, camber=0)
    K.deriva(((.2, -2.7, -4.45), (.7, -3.25, -4.72), (1.2, -3.55, -4.78), (1.6, -3.8, -4.70), (1.9, -4.05, -4.55), (2.0, -4.3, -4.4)), v)
    # scarpone centrale, sporge ben oltre il muso
    scarpone(0, -1.85, [(5.15, .04, .12, .02), (4.75, .34, .24, -.14), (4.0, .50, .32, -.34), (2.4, .56, .36, -.44), (.4, .54, .36, -.44),
                        (-1.2, .36, .32, -.16), (-2.6, .05, .28, .14)], vgal)
    for y0, y1 in ((2.15, 2.1), (.1, -.05)):
        F.scatola(0, y1, -1.55, .16, .55, .95, v, .05, nome='pilone')
    # montanti, tiranti, galleggianti alle punte
    for s in (-1, 1):
        a, b = (s * 3.25, .42, GIU_Z + .18), (s * 3.45, 1.45, SU_Z + .04)
        c, d = (s * 3.25, -.38, GIU_Z + .18), (s * 3.45, .60, SU_Z + .04)
        for p, q in ((a, b), (c, d), (a, d)):
            K.montante(p, q, .065, M.acciaio)
        for p, q in ((a, (s * .5, 1.5, SU_Z)), (d, (s * .55, .1, GIU_Z + .1))):
            K.montante(p, q, .014, M.brunito)
        K.montante((s * .42, 1.6, .55), (s * .66, 1.55, SU_Z), .06, M.acciaio)
        K.montante((s * .42, .65, .55), (s * .66, .70, SU_Z), .06, M.acciaio)
        K.montante((s * .42, .65, .55), (s * .66, 1.55, SU_Z), .03, M.acciaio)
        K.montante((s * .25, -3.9, -.1), (s * 1.4, -3.8, .28), .035, M.acciaio)
        scarpone(s * 4.15, -1.40, [(1.85, .02, .08, .02), (1.4, .21, .18, -.14), (.6, .29, .22, -.28), (-.3, .22, .2, -.18), (-1.35, .03, .14, .08)], vgal)
        for y in (.55, -.15):
            K.montante((s * 4.15, y, -1.3), (s * 4.1, y - .1, GIU_Z + .22), .05, M.acciaio)
        K.montante((s * 4.15, .2, -1.35), (s * .5, .3, -.7), .025, M.brunito)
        K.montante((s * .58, 2.75, -.34), (s * .64, 2.4, -.38), .07, M.bruciato)
        F.sfera(s * 5.42, SU_Y - .9, SU_Z + .12, .06, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
        F.cilindro((s * .2, 2.4, .66), (s * .2, 1.3, .62), .045, M.brunito)          # mitragliatrici sul cofano
    # due posti
    tel = B.materiale('telaio', '#63765f', .5)
    K.posto(M, -.32, .605, .37, .50, M.cuoio)
    K.posto(M, -1.52, .545, .34, .52, M.cuoio)
    A.pilota(M, -.38, .90, schienale=False, scala=1.05)
    A.pilota(M, -1.50, .84, casco=B.materiale('casco2', '#6b4a2c', .55), schienale=False)
    K.parabrezza(M, .17, .66, .36, tel)
    A.tettuccio(M, [(-.80, .30, .80, .45, 2.2), (-1.0, .36, .98, .40, 2.3), (-1.18, .36, .96, .40, 2.3)], montanti=(-.82, -1.16), correnti=(90, 40, 140),
                mat_telaio=tel, spessore=.04)
    K.mitragliera(M, -2.0, .66, lungo=.75)
    return dict(META)
