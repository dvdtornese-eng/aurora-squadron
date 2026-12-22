"""Douglas SBD-3 Dauntless di Kofi Mensah. Apertura 12,66 m, lunghezza 10,09 m: sezione centrale dritta, freni di picchiata forati."""
import bpy
import numpy as np
from mathutils import Matrix
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='dauntless', cartella='aircraft', nome='SBD DAUNTLESS', apertura_m=12.66, apertura_u=48, riquadro_u=(54, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=4.50, z=0, r=1.65, pale=3)],
            bocche=[(-.23, 3.75), (.23, 3.75)], punte_ala=[(-6.28, .5), (6.28, .5)], fumo=[(0, 2.8)],
            tagli_u=dict(muso=.215))

BLU, VENTRE, MENTA, BIANCO = '#6f8797', '#b4b8b4', '#3a9a7a', '#eceae2'
# ala: (x, bordo d'entrata, bordo d'uscita, quota, spessore): centro piatto, pannelli esterni rastremati con diedro
ALA = [(0, 2.1, -.9, -.50, .15), (1.0, 2.1, -.9, -.50, .15), (2.1, 2.1, -.9, -.50, .14), (2.2, 2.09, -.90, -.49, .14), (3.2, 1.90, -.76, -.37, .125),
       (4.2, 1.70, -.61, -.25, .115), (5.2, 1.50, -.45, -.13, .105), (5.75, 1.36, -.32, -.06, .10), (6.05, 1.20, -.15, -.02, .095),
       (6.22, .98, .05, 0, .09), (6.33, .62, .40, .02, .09)]


def insegna(t, x, y, r):
    """I colori del Ghana: tondo rosso, verde e oro con la stella nera."""
    t.coccarda(x, y, r, [(1, '#c8352b'), (.80, '#2c7a45'), (.62, '#f0c33c')])
    t.stella(x, y, r * .56, '#1b1c1e')


def uscita(x):
    return float(np.interp(x, [a[0] for a in ALA], [a[2] for a in ALA]))


def freni(t, s, tinta):
    """Freni di picchiata: fascia sul bordo d'uscita con due file di grandi fori sfalsati."""
    xs = [.82, 2.1, 3.85]
    fascia = [(s * x, uscita(x) + .66) for x in xs] + [(s * x, uscita(x) + .03) for x in xs[::-1]]
    t.poligono(fascia, tinta)
    t.fessura(fascia, .045, True)
    for riga, dy in enumerate((.20, .47)):
        for x in np.arange(.98 + riga * .12, 3.76, .25):
            y = uscita(x) + dy
            t.cerchio(s * x, y - .014, .098, '#c3d0d6')      # labbro in luce
            t.cerchio(s * x, y + .008, .086, '#10171d')


def livrea():
    t = Tela(-6.6, 6.6, -5.7, 4.8, 120, BLU, seme=61)
    t.macchie('#7b93a2', 2.6, .5, .5, alfa=.5)
    for s in (-1, 1):
        t.pannello([(s * .7, 1.25), (s * 2.1, 1.25), (s * 5.9, .85)])
        t.pannello([(s * .7, .35), (s * 2.1, .35), (s * 5.9, .35)])
        for x in (1.45, 2.85, 3.45, 4.7, 5.35):
            t.pannello([(s * x, 1.95), (s * x, uscita(x) + .7)], forza=.3)
            t.rivetti([(s * (x + .1), 1.7), (s * (x + .1), uscita(x) + .8)], .2)
        t.fessura([(s * 2.15, 2.1), (s * 2.15, -.2)], .06)                              # attacco del pannello esterno
        t.fessura([(s * 3.9, uscita(3.9)), (s * 3.9, .18), (s * 5.7, .28), (s * 5.98, -.05)])   # alettone
        t.rettangolo(s * .68, -.20, s * 1.02, 1.55, '#2a343a', .65)                     # passerella
        t.graffi([(s * .7, 2.1), (s * 2.1, 2.1), (s * 5.9, 1.3), (s * 5.9, 1.14), (s * 2.1, 1.82), (s * .7, 1.82)], .32)
        t.graffi([(s * .66, 1.5), (s * 1.3, 1.5), (s * 1.3, 0), (s * .66, 0)], .36)
        freni(t, s, '#849dab')
        t.fessura([(s * .25, -4.72), (s * 2.1, -4.62)], .065)                           # equilibratore
        t.pannello([(s * 1.2, -3.95), (s * 1.2, -5.0)], forza=.35)
        t.poligono([(s * 5.45, 2.4), (s * 6.6, 2.4), (s * 6.6, -1), (s * 5.45, -1)], MENTA)
        t.poligono([(s * 5.30, 2.4), (s * 5.39, 2.4), (s * 5.39, -1), (s * 5.30, -1)], BIANCO)
    insegna(t, -4.45, .72, .72)
    insegna(t, 4.45, .72, .72)
    t.rettangolo(-.9, 3.90, .9, 4.8, MENTA)                                            # anello del cofano
    t.rettangolo(-.9, 3.78, .9, 3.90, BIANCO)
    for y in (3.12, 2.45, 1.85, -2.35, -3.0, -4.1):
        t.pannello([(-.75, y), (.75, y)])
    t.rettangolo(-.34, 1.9, .34, 3.05, '#263139', .7)                                  # antiriflesso davanti al pilota
    for s in (-1, 1):
        t.linea([(s * .23, 3.66), (s * .23, 2.8)], .09, '#0e1214')                     # incavi delle mitragliatrici
        t.fuliggine(s * .23, 2.7, 1.2, .08, .5)
        t.fuliggine(s * .62, 2.95, 2.6, .14, .65)
    t.rettangolo(-.6, -3.62, .6, -3.14, BIANCO)                                        # fascia di coda
    t.rettangolo(-.6, -3.56, .6, -3.20, MENTA)
    t.rivetti([(-.2, -2.4), (-.1, -4.4)], .18)
    t.rivetti([(.2, -2.4), (.1, -4.4)], .18)
    t.invecchia(.9)

    g = Tela(-6.6, 6.6, -5.7, 4.8, 80, VENTRE, seme=62)
    for s in (-1, 1):
        freni(g, s, '#a2a8a6')
        for x in (2.85, 4.7):
            g.pannello([(s * x, 1.9), (s * x, uscita(x) + .7)])
        g.poligono([(s * 5.45, 2.4), (s * 6.6, 2.4), (s * 6.6, -1), (s * 5.45, -1)], MENTA)
        insegna(g, s * 4.45, .72, .72)
        g.cerchio(s * 1.45, 1.1, .46, '#4a5052')                                        # ruote rientrate nel centro
        g.cerchio(s * 1.45, 1.1, .30, '#1d1f20')
    g.rettangolo(-.9, 3.78, .9, 4.8, MENTA)
    g.fuliggine(0, 3.0, 4.0, .35, .5)
    g.invecchia(1.0)

    l = Tela(-5.7, 4.8, -1.4, 2.2, 110, BLU, seme=63)
    onda = [(x, -.28 + .05 * np.sin(x * 2.1)) for x in np.linspace(-5.7, 4.8, 40)]
    l.poligono(onda + [(4.8, -1.4), (-5.7, -1.4)], VENTRE, sfuma=.06)
    l.rettangolo(3.90, -1.4, 4.8, 2, MENTA)
    l.rettangolo(3.78, -1.4, 3.90, 2, BIANCO)
    for y in (3.12, 1.85, -2.35, -3.0, -4.1):
        l.pannello([(y, -.9), (y, .7)])
    l.rettangolo(-3.62, -1.4, -3.14, 1.0, BIANCO)
    l.rettangolo(-3.56, -1.4, -3.20, 1.0, MENTA)
    insegna(l, -2.35, .02, .46)
    l.testo(-1.15, .10, '8', .50)
    l.fessura([(-4.85, .1), (-4.85, 1.8)])
    l.testo(-4.45, 1.05, '8', .30)
    l.fuliggine(0, 0, .01, .01, 0)
    l.poligono([(3.0, .0), (1.0, -.22), (1.0, .12)], '#241e18', .4, sfuma=.06)          # fumo dello scarico
    l.invecchia(.8)
    return t, g, l


def mitragliere(M, y, z):
    """Pilota costruito e poi girato verso la coda."""
    prima = set(bpy.context.scene.objects)
    A.pilota(M, y, z, casco=B.materiale('casco2', '#4f3a26', .6), scala=.95, schienale=False)
    bpy.context.view_layer.update()
    giro = Matrix.Translation((0, y, z)) @ Matrix.Rotation(np.pi, 4, 'Z') @ Matrix.Translation((0, -y, -z))
    for o in set(bpy.context.scene.objects) - prima:
        o.matrix_world = giro @ o.matrix_world


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.16)
    A.motore_radiale(M, 4.36, .72, 1.22, v, ogiva=(.19, .30), mat_ogiva=M.acciaio, cilindri=9)
    F.fusoliera([(3.15, .68, .69, -.72, 2.1), (2.4, .63, .68, -.80, 2.2), (1.5, .60, .64, -.85, 2.3), (0, .57, .62, -.82, 2.3), (-1.2, .52, .62, -.72, 2.2),
                 (-2.2, .40, .56, -.52, 2.0), (-3.2, .27, .46, -.28, 2.0), (-4.2, .15, .36, -.06, 2.0), (-5.1, .03, .22, .08, 2.0)], v)
    F.ala(ALA, v)
    F.fusoliera([(2.3, .50, -.45, -.68, 2.2), (1.4, .78, -.36, -.86, 2.4), (-.3, .74, -.36, -.82, 2.4), (-1.3, .45, -.20, -.66, 2.0), (-2.0, .18, -.1, -.46, 2)], v, nome='raccordo')
    # impennaggi: piani larghi, deriva tonda con la sua pinna dorsale
    F.ala(F.pianta_trapezia(2.40, 1.55, .85, -3.65, freccia=.34, z0=.22, spess=(.10, .07), punta=.30), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.15, -2.55, -5.20), (.42, -3.55, -5.36), (.70, -3.92, -5.45), (1.15, -4.20, -5.45), (1.55, -4.42, -5.32), (1.75, -4.75, -5.05))],
          v, specchia=False, verticale=True, nome='deriva')
    # posto del pilota e serra
    A.abitacolo(M, 1.60, -.70, .40, .66)
    A.pilota(M, .68, 1.00, casco=B.materiale('casco', '#6b4a2c', .55))
    F.scatola(0, -.28, .66, .42, .30, .24, M.brunito, .03, nome='radio')
    tel = B.materiale('telaio', '#86a0ad', .5)
    A.tettuccio(M, [(1.88, .16, .70, .50, 2.2), (1.50, .36, 1.03, .40, 2.4), (1.05, .43, 1.25, .35, 2.5), (.3, .43, 1.26, .35, 2.5), (-.45, .42, 1.22, .35, 2.5), (-.72, .41, 1.17, .36, 2.4)],
                montanti=(1.50, 1.05, .52, .10, -.32, -.70), correnti=(90, 52, 128, 14, 166), mat_telaio=tel, spessore=.05)
    # posto del mitragliere, aperto, rivolto alla coda con la binata
    A.abitacolo(M, -.72, -1.85, .40, .63)
    F.anello(0, -1.30, .68, .42, .045, M.brunito, nome='ralla')
    mitragliere(M, -1.12, 1.02)
    for s in (-1, 1):
        x = s * .085
        F.scatola(x, -1.78, .94, .10, .42, .13, M.brunito, .02, nome='arma')
        F.cilindro((x, -1.95, 1.01), (x, -2.78, 1.08), .040, M.acciaio, lati=10, nome='canna')
        F.scatola(s * .22, -1.72, .90, .13, .24, .16, B.materiale('cassetta', '#59603f', .7), .02, nome='nastro')
    F.cilindro((0, -1.72, .62), (0, -1.75, .96), .05, M.brunito)
    # collimatore a tubo, armi di muso, scarichi, antenna, pitot, luci
    F.cilindro((0, 1.78, .98), (0, 2.35, .92), .05, M.brunito, lati=12)
    for s in (-1, 1):
        F.cilindro((s * .23, 3.0, .63), (s * .23, 3.72, .70), .038, M.brunito, lati=10)
        F.cilindro((s * .60, 3.15, -.36), (s * .72, 2.80, -.38), .09, M.bruciato)
        F.sfera(s * 6.25, .72, .03, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.cilindro((0, 1.95, .65), (0, 2.0, 1.55), .035, M.brunito, r2=.015)
    F.cilindro((-5.0, 1.45, -.12), (-5.0, 2.15, -.12), .022, M.brunito)
    # bomba da 454 kg sulla forcella sotto la pancia
    bomba = B.materiale('bomba', '#4c5433', .5, .2)
    F.fusoliera([(1.85, .02, -1.12, -1.16, 2), (1.62, .19, -.95, -1.33, 2), (1.25, .24, -.90, -1.38, 2), (.35, .24, -.90, -1.38, 2),
                 (-.2, .13, -1.01, -1.27, 2), (-.42, .08, -1.06, -1.22, 2)], bomba, nome='bomba', passi=30)
    F.fusoliera([(1.55, .215, -.925, -1.355, 2), (1.42, .238, -.902, -1.378, 2)], B.materiale('fascia_bomba', '#e2b32c', .5), nome='fascia', chiudi=False, passi=4)
    for a in range(4):
        c, s = np.cos(np.pi / 4 + a * np.pi / 2), np.sin(np.pi / 4 + a * np.pi / 2)
        F.cilindro((c * .08, -.10, -1.14 + s * .08), (c * .27, -.48, -1.14 + s * .27), .035, bomba, lati=6, nome='aletta')
    F.anello(0, -.47, -1.14, .26, .022, bomba, asse='y', nome='anello_coda')
    for s in (-1, 1):
        F.cilindro((s * .34, 1.25, -.82), (s * .22, .75, -1.12), .035, M.brunito, nome='forcella')
    return dict(META)
