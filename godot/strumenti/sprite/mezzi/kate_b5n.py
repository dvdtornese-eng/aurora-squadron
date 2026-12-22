"""Nakajima B5N2 "Kate", aerosilurante imbarcato. Apertura 15,52 m, lunghezza 10,3 m: serra lunga per tre e siluro Tipo 91."""
import numpy as np
from mathutils import Matrix, Vector
import bpy
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='lancer', cartella='enemies', nome='B5N KATE', apertura_m=15.52, apertura_u=44, riquadro_u=(48, 37), verso=-1, virata=3, tonneau=True,
            eliche=[dict(x=0, y=4.42, z=0, r=1.60, pale=3)],
            bocche=[(0, -2.7), (-.2, 4.0), (.2, 4.0)], punte_ala=[(-7.7, .0), (7.7, .0)], fumo=[(0, 2.8)], luci=[(0, -.6)])

VERDE, NERO, ROSSO, VENTRE, GIALLO = '#3d4f3a', '#1c2126', '#a8322a', '#9a9c8c', '#c79a2c'
LIM = (-8, 8, -6.2, 5)


def livrea():
    t = Tela(*LIM, 100, VERDE, seme=31)
    t.macchie('#48593f', 2.4, .55, .6, alfa=.6)
    t.macchie('#33432f', 1.4, .62, .2, alfa=.55)
    for s in (-1, 1):
        # bordo d'entrata giallo di riconoscimento (metà interna)
        t.poligono([(s * .62, 1.62), (s * 3.9, 1.18), (s * 3.9, .92), (s * .62, 1.30)], GIALLO)
        t.hinomaru(s * 5.45, -.20, .82, .09)
        t.pannello([(s * .7, .55), (s * 7.3, .05)])
        t.pannello([(s * .7, -.6), (s * 7.3, -.55)])
        for x in (1.5, 2.4, 4.4, 6.55, 7.1):
            t.pannello([(s * x, 1.6), (s * x, -1.9)], forza=.32)
            t.rivetti([(s * (x + .13), 1.0), (s * (x + .13), -1.2)], .22)
        t.fessura([(s * 3.95, 1.4), (s * 3.95, -1.8)], .07)                       # cerniera dell'ala ripiegabile
        t.fessura([(s * 4.1, -1.62), (s * 4.1, -.92), (s * 7.1, -.62), (s * 7.4, -.85)])
        t.fessura([(s * .8, -1.05), (s * 3.9, -.98)], .055)
        t.portello(s * 1.65, -.3, s * 2.25, .6, '#56684c')
        t.graffi([(s * .7, 1.62), (s * 7.2, .75), (s * 7.2, .55), (s * .7, 1.1)], .3)
        t.graffi([(s * .66, 1.1), (s * 1.3, 1.1), (s * 1.3, -1.4), (s * .66, -1.4)], .42)
    for y in (3.0, 2.45, -2.45, -3.1):
        t.pannello([(-.66, y), (.66, y)])
    # coda rossa: piani orizzontali e tronco di poppa, con filetto chiaro davanti
    t.rettangolo(-3, -6.2, 3, -3.55, ROSSO)
    t.rettangolo(-.65, -3.55, .65, -3.40, '#e9e4d6')
    for s in (-1, 1):
        t.fessura([(s * .25, -4.93), (s * 2.65, -4.95)], .065)
        t.pannello([(s * 1.3, -4.0), (s * 1.3, -5.5)], forza=.4)
        t.graffi([(s * .5, -3.8), (s * 2.6, -4.3), (s * 2.6, -4.45), (s * .5, -4.0)], .28)
        t.fuliggine(s * .55, 2.85, 3.4, .17, .75)
    t.rettangolo(-.8, 3.02, .8, 5, NERO)
    t.linea([(-.2, 4.1), (-.2, 3.05)], .07, '#05070a')
    t.linea([(.2, 4.1), (.2, 3.05)], .07, '#05070a')
    t.invecchia(.95)
    g = Tela(*LIM, 45, VENTRE, seme=32)
    for s in (-1, 1):
        g.hinomaru(s * 5.45, -.20, .82)
        for x in (1.5, 3.95, 6.55):
            g.pannello([(s * x, 1.6), (s * x, -1.9)])
    g.rettangolo(-.8, 3.02, .8, 5, NERO)
    g.fuliggine(.1, 2.9, 5, .3, .5)
    g.invecchia(1)
    l = Tela(-6.2, 5, -1.6, 2.4, 100, VERDE, seme=33)
    l.macchie('#48593f', 1.8, .55, .5, alfa=.6)
    l.rettangolo(-6.2, -1.6, 3.0, -.35, VENTRE, sfuma=.07)
    l.rettangolo(3.02, -1.6, 5, 2.4, NERO)
    l.rettangolo(-6.2, -1.6, -3.55, 2.4, ROSSO)
    l.rettangolo(-3.55, -.6, -3.40, 1.0, '#e9e4d6')
    l.hinomaru(-2.40, .06, .40, .06)
    for y in (2.45, 1.3, -1.6, -3.1):
        l.pannello([(y, -.8), (y, .7)])
    l.fessura([(-5.15, .15), (-5.15, 1.95)])
    l.testo(-4.82, 1.05, 'AI-311', .25)
    l.invecchia(.95)
    return t, g, l


def siluro(M):
    """Siluro Tipo 91 appeso leggermente a destra, con le alette di legno in coda."""
    x, z = .10, -1.10
    acc = B.materiale('siluro', '#777c7e', .3, .85)
    testa = B.materiale('testa', '#8d3b2a', .4, .4)
    legno = B.materiale('legno', '#9a7440', .7)
    F.fusoliera([(3.05, .02, z + .02, z - .02, 2), (2.95, .15, z + .15, z - .15, 2), (2.65, .225, z + .225, z - .225, 2),
                 (-1.2, .225, z + .225, z - .225, 2), (-2.2, .07, z + .07, z - .07, 2)], acc, x0=x, nome='siluro', passi=40)
    F.anello(x, 2.3, z, .222, .025, testa, asse='y')
    F.cilindro((x, 2.35, z), (x, 2.75, z), .232, testa, r2=.215, tappi=False, nome='banda')
    F.scatola(x, -2.0, z - .02, .86, .50, .045, legno, .01, nome='alette')
    F.scatola(x, -2.0, z - .40, .045, .50, .80, legno, .01, nome='alette_v')
    for y in (1.2, -.9):
        for s in (-1, 1):
            F.cilindro((x + s * .34, y, -.66), (x + s * .18, y, z + .12), .04, M.brunito, nome='forcella')


def voltato(fatti, x, y):
    """Gira di 180 gradi attorno alla verticale gli oggetti appena creati (mitragliere rivolto in coda)."""
    bpy.context.view_layer.update()
    m = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(np.pi, 4, 'Z') @ Matrix.Translation((-x, -y, 0))
    for o in bpy.context.scene.objects:
        if o not in fatti:
            o.matrix_world = m @ o.matrix_world


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.16)
    A.motore_radiale(M, 4.30, .66, 1.30, v, ogiva=(.24, .42), mat_ogiva=B.materiale('ogiva', '#5a5f60', .35, .8), cilindri=14)
    F.fusoliera([(3.05, .62, .62, -.66, 2.0), (2.4, .63, .63, -.76, 2.15), (1.4, .63, .62, -.84, 2.3), (.2, .61, .60, -.82, 2.3), (-1.2, .54, .57, -.70, 2.2),
                 (-2.4, .43, .52, -.50, 2.1), (-3.6, .28, .44, -.26, 2.0), (-4.7, .14, .36, -.04, 2.0), (-5.55, .025, .24, .14, 2.0)], v)
    F.ala(F.pianta_trapezia(7.76, 3.35, 1.85, 1.55, freccia=.80, diedro=5.5, z0=-.46, spess=(.14, .08), punta=.30), v)
    F.fusoliera([(2.0, .5, -.3, -.55, 2.2), (1.2, .82, -.24, -.68, 2.2), (-.8, .80, -.24, -.66, 2.2), (-1.9, .45, -.12, -.5, 2), (-2.6, .2, -.02, -.3, 2)], v, nome='raccordo')
    F.ala(F.pianta_trapezia(2.85, 1.75, .95, -3.72, freccia=.50, z0=.20, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.15, -3.3, -5.5), (.5, -3.9, -5.72), (.95, -4.25, -5.78), (1.4, -4.55, -5.75), (1.75, -4.8, -5.62), (1.92, -5.1, -5.4))],
          v, specchia=False, verticale=True, nome='deriva')
    # tre posti sotto la serra: pilota, navigatore, mitragliere girato verso la coda
    A.abitacolo(M, 1.85, -2.2, .38, .66)
    A.pilota(M, 1.15, .98)
    A.pilota(M, -.25, .94, schienale=False)
    fatti = set(bpy.context.scene.objects)
    A.pilota(M, -1.65, .92, schienale=False)
    voltato(fatti, 0, -1.65)
    tel = B.materiale('telaio', '#5f7058', .5)
    A.tettuccio(M, [(2.30, .16, .68, .45, 2.2), (1.90, .36, 1.00, .38, 2.3), (1.40, .43, 1.20, .33, 2.4), (.0, .43, 1.18, .33, 2.4), (-1.4, .40, 1.12, .3, 2.3), (-2.2, .30, .90, .3, 2.2), (-2.75, .10, .62, .38, 2)],
                montanti=(1.90, 1.40, .85, .35, -.15, -.65, -1.15, -1.70, -2.2), correnti=(62, 118, 14, 166), mat_telaio=tel, spessore=.045)
    # mitragliera Tipo 92 da 7,7 mm in coda alla serra
    F.cilindro((0, -2.0, .9), (0, -2.55, 1.08), .07, M.brunito)
    F.cilindro((0, -2.5, 1.06), (0, -3.15, 1.26), .032, M.brunito)
    F.cilindro((0, -2.22, .98), (0, -2.22, 1.13), .11, M.acciaio, nome='caricatore')
    siluro(M)
    for s in (-1, 1):
        F.cilindro((s * .60, 3.0, -.34), (s * .66, 2.55, -.40), .08, M.bruciato)
        F.sfera(s * 7.62, -.05, .24, .06, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, 3.45, -.62), (0, 2.9, -.66), .17, M.brunito, nome='radiatore_olio')
    F.cilindro((0, 2.45, .55), (0, 2.35, 1.6), .035, M.brunito, r2=.018)
    F.cilindro((-6.3, .75, .1), (-6.3, 1.45, .1), .022, M.brunito)
    return dict(META)
