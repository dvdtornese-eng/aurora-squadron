"""Capitolo 3, le Macchine: mezzi autonomi costruiti per ripulire il mondo. Corazza bianco sporco su meccanica grafite,
giallo di pericolo con parsimonia, occhi e bobine rossi (l'unica luce accesa)."""
import bpy
import numpy as np
import kit as K
from cuoci import soggetto, figura  # noqa: F401
import pezzi  # noqa: F401  (rotori e aloni)

CART = 'enemies/machines'
VIR = (-34, -17, 0, 17, 34)
BIANCO, GIALLO = '#b4b7b1', '#e0a81e'


# ---------- attrezzi di casa ----------
def vernici(k, pannelli=(6.0, 7.0), seme=3):
    M = k.Vernici(scocca=BIANCO, segno=GIALLO, pannelli=pannelli, seme=seme)
    M.grafite = k.vernice('#41474e', usura=.45, metallo=.55, ruvido=.38, seme=seme + 7)
    M.avorio = k.vernice('#cdccc2', pannelli=pannelli, seme=seme + 8)
    M.rosso = k.acceso('#ff0c04', 1.25, '#ff6a48')
    M.brace = k.acceso('#c80a02', 1.0, '#ff5a1e')
    M.lacca = k.vernice('#c22a20', usura=.5, seme=seme + 9)
    return M


def occhio(k, M, x, y, z, r, spec=False):
    """Occhio visto dall'alto: ghiera di grafite, calotta rossa accesa, riflesso."""
    k.anello(x, y, z, r * 1.18, r * .34, M.brunito, spec=spec)
    k.palla(x, y, z - r * .25, r, M.rosso, (1, 1, .75), spec=spec)
    k.palla(x - r * .3, y + r * .32, z + r * .42, r * .18, k.acceso('#fff0e8', 2.0), spec=spec)


def ottagono(w, h, t, y=0.0):
    """Pianta rettangolare con gli angoli smussati."""
    return [(-w + t, y + h), (w - t, y + h), (w, y + h - t), (w, y - h + t), (w - t, y - h), (-w + t, y - h), (-w, y - h + t), (-w, y + h - t)]


def regolare(r, n, giro=0.0, x=0.0, y=0.0):
    return [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, n, endpoint=False) + np.radians(giro)]


def bulloni(k, M, punti, z, r=.4, spec=False):
    for x, y in punti:
        k.palla(x, y, z, r, M.brunito, (1, 1, .6), spec=spec, seg=10)


def luce_rossa(x, y, r, ritmo=1.0, **altro):
    """Voce di rig: bagliore rosso di raggio r (in unita' di gioco, y in giu')."""
    return dict(dict(sprite='glow_red', x=x, y=y, z=8, scala=r / 8.0, moto='pulsa', ritmo=ritmo, ampiezza=.22, somma=True), **altro)


def ruota(k, obs, centro, gradi):
    """ruota_pezzi vuole le matrici gia' calcolate: senza l'aggiornamento chi ha una posizione sua (scatole) la perde."""
    bpy.context.view_layer.update()
    return k.ruota_pezzi(obs, centro, gradi)


# ---------- nemici ----------
ELICHE_DRONE = [dict(sprite='rotor3', x=q * 10.6, y=p * 10.2, z=2, scala=.26, moto='gira', ritmo=3.4 * q * p, fase=.1 * q + .05 * p) for q in (-1, 1) for p in (-1, 1)]


@soggetto('drone', CART, 36, 36, pxu=5, virate=VIR, rig=ELICHE_DRONE + [luce_rossa(0, -6.6, 3.6, 1.4)])
def drone(k):
    """Quadricottero: quattro anelli intubati, guscio corazzato, un occhio solo."""
    M = vernici(k, None)
    for q in (1, -1):
        for p in (1, -1):
            k.tubo([(q * 2, p * 2, 0), (q * 10.6, p * 10.2, -.6)], 1.5, M.grafite, morbido=False)
            k.ventola(q * 10.6, p * 10.2, 0, 5.2, M, 2.6, guscio=M.scocca)
            # tacca gialla sul bordo esterno dell'anello
            k.tubo([(q * 10.6 + q * 5.9 * np.cos(a), p * 10.2 + p * 5.9 * np.sin(a), 1.25) for a in np.linspace(.35, 1.2, 7)], .5, M.segno)
    k.piastra(ottagono(5.6, 7.2, 2.8), -2, 1.6, M.grafite, .6)
    k.piastra([(-2.6, 8.4), (2.6, 8.4), (5, 3), (4.2, -4.6), (2, -6.4), (-2, -6.4), (-4.2, -4.6), (-5, 3)], 1.2, 3.4, M.scocca, .7, alto=.86)
    k.piastra([(-2.9, -1.2), (0, .8), (2.9, -1.2), (2.9, -3), (0, -1), (-2.9, -3)], 3.4, 3.6, M.pericolo, .1)
    k.piastra([(-1.6, -4), (1.6, -4), (1.2, -5.6), (-1.2, -5.6)], 3.4, 3.9, M.brunito, .2)
    occhio(k, M, 0, 6.4, 4.0, 2.3)
    k.cil((0, 7, -.6), (0, 15.4, -.6), .95, M.brunito)
    k.cil((0, 13.6, -.6), (0, 15.8, -.6), 1.35, M.grafite)
    k.cil((3, -5, 1), (5.4, -8.2, 2.4), .25, M.ferro, spec=True, lati=8)


@soggetto('gyro', CART, 60, 64, pxu=4, virate=VIR,
          rig=[dict(sprite='rotor5', x=0, y=-1, z=9, scala=1.34, moto='gira', ritmo=2.2),
               dict(sprite='rotor3', x=4.6, y=27, z=3, scala=.30, moto='gira', ritmo=5.0),
               luce_rossa(0, -23.5, 5.0, 1.2)])
def gyro(k):
    """Elicottero d'attacco senza pilota: testa sensore, alette con i razzi, coda sottile."""
    M = vernici(k)
    k.scafo([(19, 2.4, 1.6, -1.6, 2.6), (14, 5.2, 3.4, -3, 3), (5, 6.4, 4.2, -3.6, 3), (-5, 5.2, 3.6, -3, 3), (-12, 2.2, 2.0, -1.6, 2.4), (-27, 1.1, 1.0, -.8, 2.2), (-30, .5, .7, -.4, 2)], M.scocca)
    # testa sensore: grafite sfaccettata, occhio grande
    k.piastra(regolare(5.6, 8, 22.5, 0, 22.5), -2.4, 2.2, M.grafite, .7, alto=.8)
    k.piastra([(-6.6, 22), (-4.6, 26.6), (-3.6, 22.5), (-3.6, 18)], -1, 1.4, M.scocca, .3, spec=True)
    occhio(k, M, 0, 23.5, 3.2, 3.0)
    k.palla(3.4, 20.4, 2.4, .75, M.rosso, spec=True, seg=10)
    k.cil((0, 24, -3.2), (0, 31, -3.2), .8, M.brunito)
    # dorso: prese d'aria, scarichi, mozzo
    k.scatola(4.6, 2, 3.2, 3.4, 9, 3.0, M.grafite, .9, spec=True)
    k.palla(4.6, 6.6, 3.2, 1.3, M.nero, (1.1, .6, 1.1), spec=True, seg=12)
    k.cil((4.6, -2.2, 3.4), (5.8, -6, 3.2), 1.25, M.brunito, spec=True)
    k.piastra([(-2.2, 15), (2.2, 15), (3, 8), (1.6, -9), (-1.6, -9), (-3, 8)], 3.6, 4.5, M.avorio, .4)
    k.piastra([(-2.6, 12.4), (2.6, 12.4), (2.8, 10), (-2.8, 10)], 4.5, 4.65, M.pericolo, .1)
    k.cil((0, -1, 3.5), (0, -1, 8), 1.5, M.ferro)
    # alette e lanciarazzi
    k.piastra([(4.5, 6.4), (19, 2.8), (19, -2.4), (4.5, -3)], -1.4, .1, M.scocca, .4, spec=True)
    k.piastra([(8, 5.4), (10.4, 4.8), (10.4, -2.7), (8, -2.8)], .1, .25, M.segno, .1, spec=True)
    k.scatola(20.4, .6, -.6, 6.4, 11, 4.4, M.grafite, 1.3, spec=True)
    k.scatola(20.4, .4, 1.9, 4.4, 7, .8, M.scocca, .3, spec=True)
    for dx in (-1.7, 1.7):
        k.cil((20.4 + dx, 5, -.2), (20.4 + dx, 7.2, -.2), 1.25, M.brunito, spec=True, lati=12)
        k.cil((20.4 + dx, 6.6, -.2), (20.4 + dx, 7.5, -.2), .8, M.lacca if dx > 0 else M.nero, r2=.1, spec=True, lati=10)
    # coda: impennaggi e perno dell'elichetta
    k.piastra([(1, -21), (10.5, -25.4), (10.5, -28.4), (1, -25.5)], -.2, .6, M.scocca, .3, spec=True)
    k.piastra([(8.4, -24.4), (11, -25.6), (11, -29), (8.4, -28)], .6, 1.6, M.segno, .2, spec=True)
    k.piastra([(-.5, -22), (.5, -23), (.7, -31), (-.7, -31)], .6, 4.4, M.grafite, .2)
    k.cil((.5, -27, 2.6), (4.8, -27, 2.6), .7, M.ferro)


@soggetto('razor', CART, 44, 46, pxu=5, virate=VIR,
          rig=[dict(sprite='glow_orange', x=q * 4.3, y=17.6, z=0, scala=.56, moto='pulsa', ritmo=5.0, ampiezza=.2, fase=.25 * (q + 1), somma=True) for q in (-1, 1)]
          + [luce_rossa(0, -8.6, 3.4, 1.6)])
def razor(k):
    """Drone a reazione: una lama a freccia, muso a scalpello, due scarichi, nessun abitacolo."""
    M = vernici(k, (7.0, 6.0))
    # ala a lama, col bordo d'uscita a denti
    k.piastra([(1.5, 11), (20.6, -9.6), (20.2, -13), (12, -8.6), (9, -13.4), (5, -10), (1, -10)], -.9, .4, M.scocca, .5, spec=True)
    k.piastra([(4, 7), (18.4, -9), (16.4, -9.2), (4.6, 2.6)], .4, .75, M.grafite, .2, spec=True)
    k.piastra([(14.4, -4.8), (17.2, -7.9), (16.6, -10.9), (13.2, -9.3)], .5, .9, M.segno, .1, spec=True)
    k.piastra([(19.4, -7), (21, -9), (20.8, -16), (19.6, -14)], -.4, 1.4, M.grafite, .2, spec=True)
    k.scafo([(21.6, .25, .2, -.2, 2), (17, 2.4, 1.2, -1.2, 2.6), (9, 3.2, 2.4, -2, 3), (-2, 3.0, 2.6, -2, 3), (-9, 1.4, 1.6, -1.2, 2.4), (-11, .5, .6, -.4, 2)], M.avorio)
    k.piastra([(0, 20), (1.7, 15), (0, 13.4), (-1.7, 15)], 1.4, 1.9, M.grafite, .2)
    # fessura dell'occhio
    k.piastra([(-3, 11.4), (0, 9.4), (3, 11.4), (2.2, 7), (0, 5.8), (-2.2, 7)], 2, 2.9, M.brunito, .3)
    k.piastra([(-2.2, 10.2), (0, 8.6), (2.2, 10.2), (1.6, 8), (0, 7), (-1.6, 8)], 2.9, 3.35, M.rosso, .15)
    # gondole dei motori
    k.scafo([(5, .4, 1.2, -.6, 2.4), (1, 2.5, 2.8, -1.8, 3), (-10, 2.6, 2.8, -1.8, 3), (-15, 2.0, 2.0, -1.4, 2.4)], M.grafite, x=4.3, spec=True)
    k.piastra([(2.9, 1.6), (5.7, 1.6), (5.4, -.4), (3.2, -.4)], 2.4, 3.1, M.nero, .2, spec=True)
    k.cil((4.3, -14, .3), (4.3, -17.4, .3), 2.1, M.ferro, r2=1.75, spec=True)
    k.cil((4.3, -17.3, .3), (4.3, -17.7, .3), 1.5, k.acceso('#ff6a18', 3.0, '#fff0c0'), spec=True)
    k.piastra([(6.2, -7), (10.6, -16), (9.8, -19), (5.6, -13)], 1.2, 1.9, M.scocca, .3, spec=True)
    k.piastra([(8.6, -12.6), (10.6, -16.4), (9.9, -18.6), (8.2, -16)], 1.9, 2.1, M.segno, .1, spec=True)


# gambe del camminatore: anca a sinistra, ginocchio alto, piede a destra
ZAMPE_W = [dict(sprite='walker_leg', x=q * 8, y=p * 7.5, z=-2, angolo=p * 43, specchio=q < 0, moto='passo', ritmo=1.6, ampiezza=15,
                fase=0.0 if q * p < 0 else .5, sotto=True) for q in (1, -1) for p in (-1, 1)]


@soggetto('walker', CART, 30, 32, pxu=5, virate=(0,), relitto=True, fondo='terra',
          rig=ZAMPE_W + [dict(sprite='walker_gun', x=0, y=1, z=6, moto='mira'), luce_rossa(0, -11.6, 3.0, 1.3)])
def walker(k):
    """Quadrupede: scafo corazzato basso; le zampe e la torretta sono pezzi a parte."""
    M = vernici(k, None)
    k.piastra(ottagono(10.4, 12.4, 4.6), -2.5, 1.2, M.grafite, .8)
    for q in (1, -1):
        for p in (1, -1):
            k.cil((q * 8, p * 7.5, -2.4), (q * 8, p * 7.5, 2.2), 3.0, M.brunito)
            k.palla(q * 8, p * 7.5, 2.2, 1.6, M.ferro, (1, 1, .6))
    k.piastra([(-4.6, 13.4), (4.6, 13.4), (6.4, 8), (5.4, 5), (-5.4, 5), (-6.4, 8)], 1, 3.6, M.scocca, .7, alto=.88)
    k.piastra([(-6, -5), (6, -5), (6.6, -9.4), (3.8, -13.4), (-3.8, -13.4), (-6.6, -9.4)], 1, 3.6, M.scocca, .7, alto=.88)
    k.piastra([(5.4, 4), (10.2, 2.6), (10.2, -2.6), (5.4, -4)], .8, 2.4, M.avorio, .5, spec=True)
    k.piastra([(-4.6, -8.6), (4.6, -8.6), (4.4, -11.2), (-4.4, -11.2)], 3.6, 3.8, M.pericolo, .1)
    k.anello(0, -1, 1.4, 6.4, .7, M.ferro)
    occhio(k, M, 0, 11.4, 4.0, 1.7)


@soggetto('walker_leg', CART, 28, 16, pxu=5, virate=(0,), detriti=False, fondo='terra', perno=(-9, 0))
def walker_leg(k):
    """Zampa piegata in due pezzi, orizzontale, con l'anca in (-9, 0)."""
    M = vernici(k, None)
    k.tubo([(-9, 0, -1), (-.6, 3.2, 2)], [1.6, 1.3], M.ferro, morbido=False)
    k.tubo([(-.6, 3.2, 2), (8.4, -1.4, -2.5)], [1.3, .95], M.ferro, morbido=False)
    k.piastra([(-7.4, -.9), (-6.4, 2.6), (-1.6, 5.2), (.2, 2.4), (-5.6, -1.2)], 1.2, 3.2, M.scocca, .55)
    k.piastra([(1.4, 3.8), (7.4, .8), (8, -1.6), (5.8, -1.8), (.6, .8)], 0, 1.8, M.scocca, .5)
    k.palla(-.6, 3.3, 2.8, 2.1, M.grafite, (1, 1, .8))
    k.palla(-.6, 3.3, 4.2, .8, M.segno, seg=12)
    k.cil((-9, 0, -2), (-9, 0, 1.4), 2.1, M.brunito)
    k.piastra(regolare(2.8, 6, 0, 8.6, -1.6), -4, -1.4, M.grafite, .5, alto=.7)
    k.spina(10.6, -2, -3, 1.8, .9, M.brunito, (1, -.25, 0))


@soggetto('walker_gun', CART, 16, 28, pxu=5, virate=(0,), detriti=False, fondo='terra')
def walker_gun(k):
    """Torretta del camminatore: cupola bianca e due canne (verso +y)."""
    M = vernici(k, None)
    k.cil((0, 0, -1), (0, 0, 1.2), 6, M.brunito)
    k.piastra(ottagono(5, 5.4, 2.4, -.6), 1, 3.8, M.avorio, .8, alto=.82)
    k.cil((2.1, 2, 2.2), (2.1, 12.4, 2.2), .9, M.grafite, spec=True)
    k.cil((2.1, 10.6, 2.2), (2.1, 12.8, 2.2), 1.25, M.brunito, spec=True)
    k.scatola(2.1, 4, 2.6, 2.4, 3.4, 2.4, M.grafite, .5, spec=True)
    k.piastra([(-2.6, -3.4), (2.6, -3.4), (2.2, -5.2), (-2.2, -5.2)], 3.7, 4.0, M.segno, .1)
    occhio(k, M, 0, .4, 4.4, 1.7)


@soggetto('pylon', CART, 36, 36, pxu=5, virate=(0,), relitto=True, fondo='terra',
          rig=[dict(sprite='pylon_head', x=0, y=0, z=6, scala=.84, moto='mira'), dict(sprite='glow_red', x=0, y=0, z=9, scala=1.0, moto='spara', somma=True)])
def pylon(k):
    """Basamento esagonale della torre laser: sei piedi, piastre, cavi."""
    M = vernici(k, None)
    k.piastra(regolare(14.6, 6, 0), -3, -.6, M.grafite, .8)
    for i, a in enumerate(range(0, 360, 60)):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        piede = [k.scatola(14.4 * c, 14.4 * s, -1.4, 4.2, 5.4, 2.8, M.scocca, .7)[0]]
        ruota(k, piede, (14.4 * c, 14.4 * s, 0), a)
        piastra = k.piastra([(8.2, -4.2), (12.2, -5.6), (13.0, 0), (12.2, 5.6), (8.2, 4.2)], -.8, 1.2, M.scocca if i % 3 else M.pericolo, .4)
        ruota(k, piastra, (0, 0, 0), a + 30)
        k.tubo([(7 * c, 7 * s, .6), (10.4 * c, 10.4 * s, 1.2), (14 * c, 14 * s, .4)], .65, M.brunito)
        bulloni(k, M, [(14.6 * c, 14.6 * s)], .2, .8)
    k.cil((0, 0, -1), (0, 0, 1.6), 8.6, M.brunito)
    k.anello(0, 0, 1.6, 7.6, .6, M.ferro)


@soggetto('pylon_head', CART, 20, 36, pxu=5, virate=(0,), detriti=False, fondo='terra')
def pylon_head(k):
    """Emettitore girevole: bobine rosse sul collo, lente in punta (verso +y)."""
    M = vernici(k, None)
    k.piastra([(-4, 4), (4, 4), (7.4, 0), (6, -6.4), (2.6, -9), (-2.6, -9), (-6, -6.4), (-7.4, 0)], 1.6, 5, M.avorio, 1.0, alto=.78)
    k.cil((0, 2, 4), (0, 13, 4), 1.7, M.grafite)
    for y in (5.6, 8.2, 10.8):
        k.anello(0, y, 4, 2.5, .62, M.rosso, asse='y')
        k.anello(0, y + 1.25, 4, 2.1, .5, M.brunito, asse='y')
    k.cil((0, 12.6, 4), (0, 15, 4), 3.0, M.brunito, r2=2.5)
    k.palla(0, 15, 4.4, 2.1, M.rosso, (1, .8, .8))
    k.tubo([(4.8, -1, 4), (5, 7, 4.4), (2.8, 13.4, 4.8)], .55, M.ferro, spec=True)
    k.piastra([(-3.6, -4), (3.6, -4), (3.2, -6.2), (-3.2, -6.2)], 5, 5.2, M.pericolo, .1)
    occhio(k, M, 0, -.6, 5.6, 2.0)
    k.cil((3.4, -7.6, 3.4), (5.4, -12, 4.4), .35, M.ferro, spec=True, lati=8)


@soggetto('gyro_heavy', CART, 84, 70, pxu=4, virate=VIR,
          rig=[dict(sprite='rotor3', x=0, y=-18, z=11, scala=1.1, moto='gira', ritmo=2.0),
               dict(sprite='rotor3', x=0, y=19, z=13, scala=1.1, moto='gira', ritmo=-2.0, fase=.17),
               luce_rossa(0, -27.5, 5.6, 1.0), luce_rossa(-7, -25, 2.6, 1.0, fase=.5), luce_rossa(7, -25, 2.6, 1.0, fase=.5)])
def gyro_heavy(k):
    """Elicottero pesante a due rotori in fila, con le rastrelliere di missili ai lati."""
    M = vernici(k, (7.0, 8.0))
    k.piastra([(-5, 31), (5, 31), (10.6, 23), (10.6, -24), (7, -31), (-7, -31), (-10.6, -24), (-10.6, 23)], -4, 2.4, M.scocca, 2.0, alto=.88)
    k.piastra(ottagono(5.6, 17, 3, -.5), 2.4, 4.4, M.avorio, .8, alto=.85)
    for y in (18, -19):
        k.piastra(regolare(7.6, 8, 22.5, 0, y), 2, 6, M.grafite, 1.0, alto=.75)
        k.cil((0, y, 5), (0, y, 9), 2.2, M.ferro)
    # muso sensore
    k.piastra([(-5.4, 30), (-3.4, 33.6), (3.4, 33.6), (5.4, 30), (4, 26), (-4, 26)], -1, 3.2, M.grafite, .8)
    occhio(k, M, 0, 27.5, 4.2, 3.0)
    occhio(k, M, 7, 25, 2.8, 1.3, spec=True)
    k.cil((3.4, 30, -2.4), (3.4, 34.4, -2.4), .9, M.brunito, spec=True)
    # motori laterali
    k.scafo([(-8, .8, 1.5, -.5, 2.4), (-12, 3.8, 4.4, -2.2, 3), (-23, 3.6, 4.0, -2, 3), (-28, 2.4, 2.8, -1.2, 2.4)], M.grafite, x=12.4, spec=True)
    k.palla(12.4, -10.6, 1.4, 2.2, M.nero, (1, .55, 1), spec=True, seg=14)
    k.cil((12.4, -27, .8), (12.4, -31.4, .8), 2.4, M.brunito, r2=2.0, spec=True)
    # ali e rastrelliere
    k.piastra([(10, 12), (38, 8), (38, -2), (10, -6)], -2.2, -.4, M.scocca, .5, spec=True)
    k.piastra([(16, 11.2), (19.4, 10.7), (19.4, -4.6), (16, -5.1)], -.4, -.2, M.pericolo, .1, spec=True)
    for x in (24.5, 35.5):
        k.scatola(x, 3, .2, 8.6, 15, 3.6, M.grafite, .9, spec=True)
        for dx in (-2.1, 2.1):
            k.cil((x + dx, -5, 2.4), (x + dx, 10, 2.4), 1.55, M.avorio, spec=True, lati=14)
            k.cil((x + dx, 10, 2.4), (x + dx, 13.6, 2.4), 1.55, M.lacca, r2=.2, spec=True, lati=14)
            k.piastra([(x + dx - 1.9, -5.4), (x + dx + 1.9, -5.4), (x + dx, -2)], 2.4, 2.7, M.brunito, .1, spec=True)
        k.scatola(x, 1.5, 4.2, 8.8, 2.2, .8, M.segno, .25, spec=True)
    # coda con derive
    k.piastra([(3, -27), (19, -30), (19, -34), (3, -32)], 0, 1.4, M.scocca, .4, spec=True)
    k.piastra([(16.6, -28.4), (19.8, -29.4), (19.8, -34.4), (16.6, -33.6)], 1.4, 3.4, M.segno, .4, spec=True)


@soggetto('foundry', CART, 96, 84, pxu=3, virate=(-20, -10, 0, 10, 20),
          rig=[dict(sprite='rotor5', x=q * 34, y=p * 24, z=2, scala=.56, moto='gira', ritmo=2.4 * q * p) for q in (-1, 1) for p in (-1, 1)]
          + [luce_rossa(0, 0, 15, .8, z=6, ampiezza=.16)])
def foundry(k):
    """Fabbrica volante: corpo grasso, quattro ventole, la bocca del forno in mezzo."""
    M = vernici(k, (7.0, 7.0), seme=5)
    for q in (1, -1):
        for p in (1, -1):
            k.tubo([(q * 14, p * 12, -1), (q * 33, p * 24, -1)], 4.0, M.grafite, morbido=False)
            k.ventola(q * 34, p * 24, 0, 11.2, M, 5.0, guscio=M.scocca)
            k.tubo([(q * 34 + q * 12.6 * np.cos(a), p * 24 + p * 12.6 * np.sin(a), 2.4) for a in np.linspace(.2, 1.35, 9)], 1.0, M.pericolo)
    k.piastra(ottagono(22, 36, 12), -6, 2, M.grafite, 2.0)
    k.piastra([(-13, 39), (13, 39), (21, 27), (21, 16), (-21, 16), (-21, 27)], 1, 7, M.scocca, 2.2, alto=.86)
    k.piastra([(-21, -16), (21, -16), (21, -27), (13, -39), (-13, -39), (-21, -27)], 1, 7, M.scocca, 2.2, alto=.86)
    k.piastra([(16, 16), (25, 10), (25, -10), (16, -16)], 0, 5.4, M.avorio, 1.6, spec=True, alto=.86)
    # bocca del forno: ghiera, pozzo acceso, saracinesche
    k.anello(0, 0, 5, 13.4, 2.4, M.brunito)
    k.cil((0, 0, 0), (0, 0, 3.4), 12.4, M.brace)
    for y in (-7.5, -2.5, 2.5, 7.5):
        k.scatola(0, y, 4.2, 2 * np.sqrt(12.4 ** 2 - y * y), 1.3, 1.2, M.nero, .3)
    k.scatola(0, 0, 4.8, 1.8, 25, 1.4, M.brunito, .4)
    for a in range(45, 360, 90):
        dente = k.scatola(14, 0, 6.2, 5.6, 4.2, 2.4, M.segno, .7)
        ruota(k, dente, (0, 0, 0), a)
    # ciminiere e antenne in coda, occhio e rampa sul muso
    for x in (6.5, 14.5):
        k.cil((x, 28.5, 5), (x, 28.5, 12), 3.2, M.grafite, spec=True)
        k.anello(x, 28.5, 12, 2.9, .65, M.ferro, spec=True)
        k.cil((x, 28.5, 12), (x, 28.5, 12.3), 2.3, M.nero, spec=True)
    k.piastra([(-10, -22), (10, -22), (8, -33), (-8, -33)], 7, 8.4, M.grafite, .8)
    occhio(k, M, 0, -27, 9.4, 3.4)
    k.piastra([(-8, -19), (8, -19), (8, -17), (-8, -17)], 7, 7.3, M.pericolo, .1)
    k.piastra([(-9, 21), (9, 21), (9, 19), (-9, 19)], 7, 7.3, M.pericolo, .1)
    bulloni(k, M, [(9, -36), (18, -26), (18, -19), (18, 19), (18, 26), (9, 36)], 7.2, .9, spec=True)
    k.cil((3, 34, 6), (6, 41, 12), .5, M.ferro, spec=True, lati=8)


@soggetto('skimmer', CART, 34, 48, pxu=5, virate=(0,), relitto=True,
          rig=[dict(sprite='rotor5', x=q * 7, y=13.4, z=4, scala=.30, moto='gira', ritmo=3.4 * q) for q in (-1, 1)]
          + [dict(sprite='skimmer_gun', x=0, y=-4, z=6, moto='mira'), luce_rossa(0, -16, 3.2, 1.4)])
def skimmer(k):
    """Hovercraft armato: gonna di gomma, ponte corazzato, due ventole di spinta a poppa."""
    M = vernici(k, (5.0, 6.0))
    pianta = [(-5, 20.6), (5, 20.6), (10.6, 16.6), (13.4, 9), (13.4, -15), (10, -19.6), (-10, -19.6), (-13.4, -15), (-13.4, 9), (-10.6, 16.6)]
    k.piastra(pianta, -5, -1.6, M.gomma, 1.6)
    k.tubo([(x, y, -2.2) for x, y in pianta + pianta[:2]], 2.0, M.grafite, morbido=False)
    k.piastra([(x * .8, y * .86) for x, y in pianta], -2, .6, M.scocca, 1.0)
    k.piastra([(-3.6, 17.4), (3.6, 17.4), (6.6, 11), (4.4, 8.6), (-4.4, 8.6), (-6.6, 11)], .6, 2.8, M.avorio, .8, alto=.8)
    occhio(k, M, 0, 15, 3.4, 1.9)
    k.piastra([(7.4, 7), (10.4, 5.4), (10.4, -6), (7.4, -7)], .6, 2.2, M.grafite, .6, spec=True)
    for y in (3.4, -.2, -3.8):
        k.scatola(8.9, y, 2.4, 1.8, 2.2, .5, M.nero, .1, spec=True)
    k.anello(0, 4, .9, 6, .65, M.ferro)
    k.piastra([(-9, -5.6), (-5, -7.6), (5, -7.6), (9, -5.6), (9, -6.8), (5, -8.8), (-5, -8.8), (-9, -6.8)], .6, 1, M.pericolo, .1)
    for q in (1, -1):
        k.ventola(q * 7, -13.4, 2.6, 5.4, M, 3.6, guscio=M.avorio)
    k.scatola(0, -13.4, 1.6, 2.2, 8, 3, M.brunito, .5)
    k.scatola(12.2, -13.4, 1, 1.4, 6, 2.6, M.segno, .4, spec=True)


@soggetto('skimmer_gun', CART, 16, 26, pxu=5, virate=(0,), detriti=False)
def skimmer_gun(k):
    """Cannoncino dell'hovercraft (canna verso +y)."""
    M = vernici(k, None)
    k.cil((0, 0, -1), (0, 0, 1.4), 4.4, M.brunito)
    k.anello(0, 0, .5, 4.3, 1.2, M.brunito)          # orlo tondo del basamento
    k.piastra([(-2.6, 3.8), (2.6, 3.8), (4.6, .4), (3.4, -4.4), (-3.4, -4.4), (-4.6, .4)], 1, 3.6, M.avorio, .7, alto=.8)
    k.cil((0, 2.5, 2.2), (0, 11.4, 2.2), 1.05, M.grafite)
    k.cil((0, 9.4, 2.2), (0, 11.8, 2.2), 1.55, M.brunito)
    k.cil((0, 4, 2.2), (0, 5.6, 2.2), 1.6, M.segno)
    k.palla(0, -1.2, 3.8, 1.4, M.rosso, (1, 1, .7))


# ---------- boss ----------
# Si disegnano come si vedono: davanti verso -y. Un punto (x, y) del gioco qui e' (x, -y).
def G(x, y):
    return (x, -y)


def voce(parti, nucleo):
    return dict(parti=[list(p) for p in parti], nucleo=list(nucleo))


def bruciacchiato(k, M, r, seme=2):
    """Ceppo bruciato: metallo contorto, monconi e braci."""
    nero = k.vernice('#26221f', usura=.9, metallo=.6, ruvido=.6, seme=seme + 20)
    rng = np.random.default_rng(seme)
    k.piastra(regolare(r * .82, 9, 7), -4, 0, nero, 1.0)
    for i in range(11):
        a = i / 11 * 2 * np.pi + rng.uniform(-.2, .2)
        d, lungo = r * rng.uniform(.45, .66), r * rng.uniform(.2, .4)
        p0 = (d * np.cos(a), d * np.sin(a), 0)
        k.piastra([(p0[0] + np.cos(a + q) * s, p0[1] + np.sin(a + q) * s) for q, s in ((0, lungo), (2.4, lungo * .45), (-2.4, lungo * .45))],
                  0, rng.uniform(1, 3), nero if i % 3 else M.brunito, .2)
    k.anello(0, 0, .6, r * .45, r * .09, M.brunito)
    k.palla(0, 0, -1, r * .36, k.lucido('#050404', .5), (1, 1, .5))
    for i in range(7):
        a, d = rng.uniform(0, 2 * np.pi), r * rng.uniform(.15, .65)
        k.palla(d * np.cos(a), d * np.sin(a), 1.2, r * rng.uniform(.04, .08), k.acceso('#ff5a10', 1.8), seg=10)
    k.tubo([(-r * .5, r * .2, 1), (-r * .1, -r * .1, 3), (r * .4, -r * .5, 1)], r * .06, M.ferro)


# ----- hammerhead -----
H_PARTI = [[-66, -14, 16], [66, -14, 16], [-28, 40, 11], [28, 40, 11]]


@soggetto('hammerhead', CART, 224, 172, pxu=3, virate=(0,), verso=1, detriti=False,
          voce=voce(H_PARTI, [0, 52, 15]),
          rig=[dict(sprite='rotor_big', x=-66, y=-14, z=12, scala=1.04, moto='gira', ritmo=1.7, parte=0),
               dict(sprite='rotor_big', x=66, y=-14, z=12, scala=1.04, moto='gira', ritmo=-1.7, fase=.11, parte=1),
               dict(sprite='hammer_pod', x=-28, y=40, z=8, moto='mira', parte=2, morto='hammer_pod_dead'),
               dict(sprite='hammer_pod', x=28, y=40, z=8, moto='mira', parte=3, morto='hammer_pod_dead'),
               luce_rossa(0, 52, 18, .9, ampiezza=.12), luce_rossa(-13, -77, 6, 3.0), luce_rossa(13, -77, 6, 3.0, fase=.5)])
def hammerhead(k):
    """Cannoniera a due grandi rotori affiancati, col muso largo da pesce martello."""
    M = vernici(k, (11.0, 13.0), seme=11)
    # ali: longheroni grafite sotto, pelle bianca sopra
    k.piastra([(10, 40 - 8), (62, 30), (66, 0), (12, -8)], -7, -1, M.scocca, 1.6, spec=True)
    k.tubo([(12, 34, -5), (58, 30, -4)], 3.2, M.grafite, spec=True, morbido=False)
    k.tubo([(12, -12, -5), (58, 0, -4)], 3.2, M.grafite, spec=True, morbido=False)
    k.piastra([(34, 27), (44, 26), (44, -1), (34, -3)], -1, -.6, M.pericolo, .2, spec=True)
    for x in (20, 26):
        k.piastra([(x, 24), (x + 3, 23.6), (x + 3, 2), (x, 1.6)], -1, -.5, M.nero, .2, spec=True)
    # gondole dei rotori
    gx, gy = G(66, -14)
    k.palla(gx, gy, -6, 24, M.grafite, (1, 1, .32), spec=True, seg=40)
    for a0 in (-55, 35, 125, 215):
        arco = [(gx + 27 * np.cos(np.radians(a)), gy + 27 * np.sin(np.radians(a))) for a in np.linspace(a0, a0 + 70, 9)]
        dentro = [(gx + 19 * np.cos(np.radians(a)), gy + 19 * np.sin(np.radians(a))) for a in np.linspace(a0 + 70, a0, 9)]
        k.piastra(arco + dentro, -4, 1.5, M.pericolo if a0 == 35 else M.scocca, 1.1, spec=True)
        bulloni(k, M, [(gx + 23 * np.cos(np.radians(a0 + 12)), gy + 23 * np.sin(np.radians(a0 + 12)))], 1.6, 1.1, spec=True)
    k.anello(gx, gy, 2, 16, 2.2, M.brunito, spec=True)
    k.piastra(regolare(12, 8, 22.5, gx, gy), -1, 6, M.avorio, 1.6, spec=True, alto=.7)
    k.cil((gx, gy, 5), (gx, gy, 10), 4.5, M.ferro, spec=True)
    # spina dorsale: dal collo (in basso) alla coda (in alto)
    k.scafo([(76, 2, 2, -2, 2), (66, 6, 3, -3, 2.4), (40, 10, 5, -5, 2.8), (6, 17, 7, -8, 3.2), (-20, 22, 8, -9, 3.2), (-40, 12, 3, -6, 3)], M.grafite)
    k.piastra([(-10, -32), (10, -32), (18, -18), (16, -2), (-16, -2), (-18, -18)], 3, 10, M.scocca, 2.6, alto=.82)
    k.piastra([(-13, 1), (13, 1), (10, 28), (-10, 28)], 3, 8.6, M.avorio, 2.0, alto=.82)
    k.piastra([(-9, 31), (9, 31), (6, 56), (-6, 56)], 1, 6.6, M.scocca, 1.6, alto=.8)
    for y in (-24, -18, -12):
        k.scatola(0, y, 10.4, 17, 2.6, 1.2, M.nero, .4)
    k.piastra([(-13, -7), (13, -7), (13, -2.4), (-13, -2.4)], 9.9, 10.3, M.pericolo, .1)
    for y in (9, 21):
        k.cil((0, y, 8), (0, y, 10.4), 4.6, M.brunito)
        k.cil((0, y, 10.4), (0, y, 10.8), 3.4, M.nero)
        k.anello(0, y, 10.6, 4.0, .7, M.ferro)
    k.tubo([(10, -28, 9), (19, -8, 6), (13, 24, 7), (8, 46, 6)], 1.3, M.brunito, spec=True)
    # coda: impennaggi e motori
    k.piastra([(5, 50), (36, 64), (36, 75), (5, 68)], -1, 2, M.scocca, 1.2, spec=True)
    k.piastra([(28, 58), (37, 62), (37, 79), (28, 74)], 2, 6, M.segno, 1.0, spec=True)
    k.scafo([(72, 5, 8, 0, 3), (58, 6, 9, -1, 3), (50, 2, 6, 2, 2.4)], M.avorio, x=13, spec=True)
    k.cil((13, 70, 4), (13, 76, 4), 4.4, M.ferro, r2=3.6, spec=True)
    k.cil((13, 75.6, 4), (13, 76.4, 4), 2.9, M.brace, spec=True)
    # la testa a martello
    k.piastra([(-20, -36), (20, -36), (48, -41), (53, -50), (48, -62), (30, -66), (20, -74), (8, -78), (-8, -78), (-20, -74), (-30, -66), (-48, -62), (-53, -50), (-48, -41)],
              -8, 0, M.grafite, 2.6)
    k.piastra([(19, -34), (46, -40), (50, -50), (45, -59), (28, -61), (19, -52)], -1, 4, M.scocca, 2.0, spec=True, alto=.9)
    k.piastra([(42, -42), (48, -43), (51, -50), (47, -58), (42, -58)], 4, 4.5, M.pericolo, .3, spec=True)
    for x, y in (G(28, 40), G(-28, 40)):
        k.cil((x, y, 2), (x, y, 6), 9.5, M.brunito)
        k.anello(x, y, 6, 8, 1.3, M.ferro)
    # il sensore rosso
    ex, ey = G(0, 52)
    k.piastra(regolare(20, 10, 0, ex, ey), -1, 6, M.scocca, 2.4, alto=.84)
    k.anello(ex, ey, 6.4, 14.6, 2.4, M.brunito)
    occhio(k, M, ex, ey, 6.6, 10.8)
    for a in range(30, 360, 60):
        bulloni(k, M, [(ex + 18 * np.cos(np.radians(a)), ey + 18 * np.sin(np.radians(a)))], 5.6, 1.0)
    for a in (-1, 1):
        k.piastra([(ex + a * 22, ey + 4), (ex + a * 10, ey + 19), (ex + a * 3, ey + 21), (ex + a * 4, ey + 25), (ex + a * 16, ey + 22), (ex + a * 26, ey + 8)], 4, 7.4, M.avorio, 1.0)
        k.cil((a * 7, -72, -1), (a * 7, -81, -1), 2.2, M.brunito)


@soggetto('hammer_pod', CART, 26, 44, pxu=3, virate=(0,), detriti=False)
def hammer_pod(k):
    """Gondola d'armi con tre canne (verso +y)."""
    M = vernici(k, None)
    k.cil((0, 0, -2), (0, 0, 2), 10.4, M.brunito)
    k.piastra([(-5, 8), (5, 8), (9.6, 3), (9, -8), (5, -12), (-5, -12), (-9, -8), (-9.6, 3)], 1, 6, M.scocca, 1.6, alto=.78)
    for x, z, fino in ((-4.4, 3.5, 17), (4.4, 3.5, 17), (0, 5.8, 19)):
        k.cil((x, 4, z), (x, fino, z), 1.7, M.grafite)
        k.cil((x, fino - 2.4, z), (x, fino + .6, z), 2.2, M.brunito)
        k.cil((x, fino + .5, z), (x, fino + .9, z), 1.1, M.nero)
    k.scatola(0, 13, 3.4, 12, 2.4, 2.4, M.ferro, .6)
    k.piastra([(-5, -6.4), (5, -6.4), (4.2, -9.6), (-4.2, -9.6)], 6, 6.3, M.pericolo, .2)
    occhio(k, M, 0, -.6, 6.8, 2.8)


@soggetto('hammer_pod_dead', CART, 28, 28, pxu=3, virate=(0,), detriti=False)
def hammer_pod_dead(k):
    M = vernici(k, None)
    bruciacchiato(k, M, 12, 4)
    k.cil((-3, 2, 1), (-8, 11, 3), 1.6, M.brunito)


# ----- arachne -----
A_PARTI = [[-44, -26, 12], [44, -26, 12], [-40, 30, 12], [40, 30, 12]]
GINOCCHIO = 36.0


def zampe_aracne():
    """Quattro zampe per lato. Le due con la ginocchiera partono in modo che il ginocchio cada sul punto del boss."""
    zampe = []
    anche = []
    for (px, py, _), angolo in ((A_PARTI[1], -27), (A_PARTI[3], 35)):
        a = np.radians(angolo)
        anche.append((px - GINOCCHIO * np.cos(a), py - GINOCCHIO * np.sin(a), angolo))
    tutte = [(14, -22, -57, .94), (*anche[0], 1.0), (*anche[1], 1.0), (13, 17, 64, .9)]
    for i, (x, y, angolo, scala) in enumerate(tutte):
        for q in (1, -1):
            zampe.append(dict(sprite='arachne_leg', x=round(q * x, 1), y=round(y, 1), z=-4, angolo=angolo, scala=scala, specchio=q < 0,
                              sotto=True, moto='passo', ritmo=1.0, ampiezza=4, fase=.5 * ((i + (q < 0)) % 2)))
    return zampe


@soggetto('arachne_tail', CART, 36, 40, pxu=4, virate=(0,), verso=1, detriti=False, relitto=True, fondo='terra')
def arachne_tail(k):
    """Il lanciaragnatele di coda: tamburo corazzato, bobina di cavo rosso e tre ugelli (verso +y)."""
    M = k.Vernici(scocca='#c9c6ba', seme=71)
    k.cil((0, 0, 0), (0, 0, 4), 14, M.brunito, r2=13, lati=36)
    k.piastra([(-11, -9), (-6, -14), (6, -14), (11, -9), (10, 7), (5, 11), (-5, 11), (-10, 7)], 3.6, 11, M.scocca, 2.2, alto=.86)
    k.cil((-7, -4, 12), (7, -4, 12), 4.6, M.ferro)
    for x in range(-5, 6, 2):
        k.anello(x, -4, 12, 4.8, .7, k.acceso('#d8261c', .7, '#ff8a70'), asse='x')
    for x, g in ((-6, -.25), (0, 0), (6, .25)):
        k.cil((x, 6, 9), (x + g * 10, 16, 9), 2.4, M.brunito, r2=2.0)
        k.cil((x + g * 8, 14, 9), (x + g * 10.6, 17, 9), 2.8, M.ferro)
        k.palla(x + g * 10.8, 17.4, 9, 1.3, k.acceso('#ff2a18', 1.4, '#ffd0c0'))
    for q in (-1, 1):
        k.piastra([(q * 10, -8), (q * 15, -5), (q * 15, 3), (q * 10, 6)], 5, 9, M.pericolo, .8)


@soggetto('overseer_hatch', CART, 48, 40, pxu=4, virate=(0,), verso=1, detriti=False, relitto=True)
def overseer_hatch(k):
    """Portello dei droni: cornice a strisce, due battenti aperti e un drone che sale dal buio."""
    M = k.Vernici(scocca='#c9c6ba', seme=73)
    k.piastra([(-19, -15), (19, -15), (22, -10), (22, 10), (19, 15), (-19, 15), (-22, 10), (-22, -10)], 0, 5, M.scocca, 1.6, alto=.94)
    k.piastra([(-15, -11), (15, -11), (15, 11), (-15, 11)], 4.6, 5.4, M.nero, .3)
    for q in (-1, 1):
        k.piastra([(q * 14, -12), (q * 21, -11), (q * 21, 11), (q * 14, 12)], 6, 9, M.pericolo, .8)
        for y in (-11, 11):
            k.tubo([(q * 3, y * .3, 7.4), (q * 9, y * .8, 8.4)], 1.1, M.ferro)
            k.cil((q * 9, y * .8, 7), (q * 9, y * .8, 9.4), 4.2, M.brunito, lati=24)
            k.cil((q * 9, y * .8, 9.4), (q * 9, y * .8, 10), 3.2, M.nero, lati=24)
    k.palla(0, 0, 9, 5.6, M.chiara, (1, 1.15, .8))
    k.palla(0, -3, 13, 2.4, k.acceso('#ff2a18', 1.4, '#ffd0c0'))


@soggetto('arachne', CART, 112, 136, pxu=3, virate=(0,), verso=1, detriti=False, fondo='terra',
          voce=voce(A_PARTI, [0, 40, 17]),
          rig=zampe_aracne()
          + [dict(sprite='arachne_joint', x=x, y=y, z=2, parte=i, morto='arachne_joint_dead') for i, (x, y, _) in enumerate(A_PARTI)]
          + [dict(sprite='arachne_tail', x=0, y=-34, z=12, moto='mira', parte=4, morto='arachne_tail_dead'), luce_rossa(0, 41, 18, 1.1, ampiezza=.14)])
def arachne(k):
    """Ragno meccanico: addome con le griglie in alto, testa piena di occhi in basso."""
    M = vernici(k, (10.0, 12.0), seme=17)
    # addome
    k.palla(0, 27, -6, 30, M.grafite, (1.04, 1.1, .34), seg=48)
    for q in (1, -1):
        k.piastra([(q * 5, 58), (q * 17, 55), (q * 28, 45), (q * 34, 31), (q * 24, 30), (q * 15, 40), (q * 5, 44)], 0, 6, M.scocca, 2.4, alto=.86)
        k.piastra([(q * 24, 26), (q * 34, 26), (q * 32, 9), (q * 22, -1), (q * 14, 3), (q * 16, 14)], 0, 6, M.scocca, 2.4, alto=.86)
        k.piastra([(q * 24, 49), (q * 29, 43), (q * 24, 38), (q * 19, 44)], 6, 6.5, M.pericolo, .3)
        # sfiatatoi col calore dentro
        for i, y in enumerate((31, 24.5, 18)):
            k.scatola(q * 16, y, 3.6, 12, 4, 2.4, M.nero, .8, rot=q * 16)
            k.scatola(q * 16, y, 4.7, 9, 1.2, .8, M.brace, .2, rot=q * 16)
            k.scatola(q * 16, y - 3.1, 4.4, 12.6, 1.8, 2.8, M.ferro, .5, rot=q * 16)
        k.tubo([(q * 6, 52, 4), (q * 9, 36, 7), (q * 7, 12, 8), (q * 12, -6, 5)], 1.7, M.brunito)
        k.cil((q * 9, 56, 0), (q * 14, 64, 2), 3.4, M.brunito, r2=2.6)
    k.piastra([(-5.4, 44), (5.4, 44), (6, 8), (3, 2), (-3, 2), (-6, 8)], 1, 7.6, M.avorio, 1.8, alto=.8)
    k.cil((0, 34, 4), (0, 34, 9), 12, M.brunito)
    k.anello(0, 34, 9, 10.4, 1.3, M.ferro)
    for a in range(0, 360, 45):
        bulloni(k, M, [(10.4 * np.cos(np.radians(a)), 34 + 10.4 * np.sin(np.radians(a)))], 10, .9)
    # torace
    k.piastra(ottagono(20, 16, 8, -10), -7, 2, M.grafite, 2.0)
    k.piastra(ottagono(13, 13, 7, -10), 1, 8, M.scocca, 2.6, alto=.8)
    k.piastra([(-7, -10), (0, -15), (7, -10), (7, -6), (0, -11), (-7, -6)], 8, 8.5, M.pericolo, .2)
    k.piastra([(-7, -3), (0, -8), (7, -3), (7, 1), (0, -4), (-7, 1)], 8, 8.5, M.pericolo, .2)
    for x, y in ((14, 16), (20, -3), (20, -10), (16, -20)):
        for q in (1, -1):
            k.cil((q * x, y, -5), (q * x, y, -.5), 4.2, M.brunito)
            k.palla(q * x, y, -.5, 2.2, M.ferro, (1, 1, .6))
    # testa: scudo e grappolo d'occhi
    ex, ey = G(0, 40)
    k.piastra([(-13, -23), (13, -23), (23, -33), (22, -45), (13, -55), (-13, -55), (-22, -45), (-23, -33)], -5, 1, M.grafite, 2.0)
    k.piastra([(-11, -21), (11, -21), (20, -31), (14, -34), (6, -28), (-6, -28), (-14, -34), (-20, -31)], 1, 6, M.scocca, 1.8, alto=.88)
    k.cil((ex, ey, 0), (ex, ey, 4), 17, M.brunito)
    occhio(k, M, ex, ey, 6, 8.6)
    for x, y, r in ((13, -36.5, 4.2), (13.6, -46.5, 3.2), (6, -52.5, 2.6)):
        for q in (1, -1):
            occhio(k, M, q * x, y, 4.6, r)
    # zanne
    for q in (1, -1):
        k.tubo([(q * 13, -50, 0), (q * 18, -60, 0), (q * 12, -65, 0), (q * 5, -64.5, 0)], [3.6, 3.0, 1.9, .3], M.ferro)
        k.palla(q * 13.6, -52, 1.5, 4.0, M.scocca, (1, 1.2, .8))


@soggetto('arachne_leg', CART, 98, 26, pxu=3, virate=(0,), detriti=False, fondo='terra', perno=(-45, 0))
def arachne_leg(k):
    """Zampa lunga orizzontale: anca a sinistra (-45, 0), ginocchio a 36 unita', artiglio a destra."""
    M = vernici(k, None)
    a, b, c, d = (-45, 0), (-9, 0), (21, 3.0), (46, -1.2)
    k.cil((*a, -1), (*b, 1), 3.4, M.brunito)
    k.piastra([(-41, -5), (-30, -7), (-14, -5), (-12, 0), (-14, 5), (-30, 7), (-41, 5)], 0, 6, M.scocca, 2.0, alto=.72)
    k.piastra([(-28, -5.6), (-23, -5.6), (-21, 5.6), (-26, 5.6)], 6, 6.4, M.pericolo, .2)
    k.tubo([(-40, 6.4, 1), (-24, 9, 2), (-10, 3, 1)], .9, M.ferro)
    k.cil((*b, -2), (*b, 3), 5.2, M.grafite)
    k.tubo([(*b, 1), (*c, 1)], 2.4, M.ferro, morbido=False)
    k.piastra([(-5, -4.2), (6, -3.4), (17, -.8), (17, 5), (6, 6), (-5, 4.4)], 1, 5, M.scocca, 1.6, alto=.7)
    k.cil((*c, -2), (*c, 4), 4.2, M.grafite)
    k.palla(*c, 4, 2.2, M.segno, (1, 1, .6))
    k.tubo([(*c, 1), (34, 2.2, 0), (*d, -2)], [3.0, 2.2, 1.2], M.grafite)
    k.piastra([(24, 0), (35, -.6), (41, .6), (34, 4.6), (25, 5)], 2, 4.4, M.avorio, 1.0, alto=.7)
    k.tubo([(41, .4, -1), (46, -1.4, -2), (48, -5, -3)], [2.0, 1.3, .2], M.ferro)


@soggetto('arachne_joint', CART, 28, 28, pxu=3, virate=(0,), verso=1, detriti=False, fondo='terra')
def arachne_joint(k):
    """Ginocchiera corazzata con lo stantuffo e un punto rosso: si vede che si puo' colpire."""
    M = vernici(k, None)
    k.cil((0, 0, -2), (0, 0, 2), 11.0, M.brunito)
    k.anello(0, 0, 0, 10.6, 2.2, M.brunito)          # orlo tondo del basamento
    for a in (45, 135, 225, 315):
        arco = [(11.8 * np.cos(np.radians(q)), 11.8 * np.sin(np.radians(q))) for q in np.linspace(a - 39, a + 39, 8)]
        dentro = [(6.4 * np.cos(np.radians(q)), 6.4 * np.sin(np.radians(q))) for q in np.linspace(a + 36, a - 36, 6)]
        k.piastra(arco + dentro, 1, 5.4, M.scocca if a != 45 else M.pericolo, 1.2, alto=.92)
        bulloni(k, M, [(9.2 * np.cos(np.radians(a)), 9.2 * np.sin(np.radians(a)))], 5.6, .9)
    k.anello(0, 0, 4, 5.6, 1.1, M.ferro)
    occhio(k, M, 0, 0, 5.4, 4.0)


@soggetto('arachne_joint_dead', CART, 28, 28, pxu=3, virate=(0,), verso=1, detriti=False, fondo='terra')
def arachne_joint_dead(k):
    bruciacchiato(k, vernici(k, None), 12, 9)


@soggetto('arachne_gun', CART, 30, 60, pxu=3, virate=(0,), detriti=False, fondo='terra')
def arachne_gun(k):
    """Cannone di coda (verso +y), col perno al centro."""
    M = vernici(k, None)
    k.cil((0, 0, -2), (0, 0, 2), 11.4, M.brunito)
    k.piastra([(-6, 8), (6, 8), (10.6, 2), (10, -9), (6, -14), (-6, -14), (-10, -9), (-10.6, 2)], 1, 7, M.avorio, 2.0, alto=.76)
    k.cil((0, 6, 5), (0, 24, 5), 3.4, M.grafite)
    for y in (12, 16.4):
        k.anello(0, y, 5, 3.8, 1.0, M.rosso, asse='y')
    k.cil((0, 21, 5), (0, 27, 5), 4.8, M.brunito, r2=4.2)
    k.cil((0, 26.8, 5), (0, 27.4, 5), 2.8, M.nero)
    k.cil((6.4, -2, 4), (6.4, 13, 4), 1.4, M.ferro, spec=True)
    k.scatola(0, -12, 6, 11, 6, 4, M.grafite, 1.4)
    k.piastra([(-7, -3.6), (7, -3.6), (6.4, -7), (-6.4, -7)], 7, 7.4, M.pericolo, .2)
    occhio(k, M, 0, 2.4, 7.8, 3.0)


# ----- overseer -----
O_PARTI = [[-88, -50, 17], [88, -50, 17], [-88, 50, 17], [88, 50, 17]]
VENTOLE = [G(x, y) for x, y, _ in O_PARTI]


@soggetto('overseer', CART, 264, 204, pxu=3, virate=(0,), verso=1, detriti=False,
          voce=voce(O_PARTI, [0, 14, 21]),
          rig=[dict(sprite='rotor_big', x=x, y=y, z=6, scala=.62, moto='gira', ritmo=1.9 * (1 if x * y > 0 else -1), parte=i, morto='overseer_fan_dead')
               for i, (x, y, _) in enumerate(O_PARTI)]
          + [dict(sprite='overseer_ring', x=0, y=14, z=12, moto='gira', ritmo=.12),
             luce_rossa(0, 14, 28, .7, z=13, ampiezza=.1)]
          + [luce_rossa(q * 30, -79, 5, 1.6, fase=.25 * (q + 1)) for q in (-1, 1)]
          + [dict(sprite='overseer_hatch', x=0, y=70, z=30, parte=4, morto='overseer_hatch_dead')])
def overseer(k):
    """Fortezza-fabbrica: quattro grandi ventole agli angoli, hangar coi nastri, antenne, un occhio enorme."""
    M = vernici(k, (13.0, 15.0), seme=23)
    # bracci delle ventole
    for vx, vy in VENTOLE:
        sx, sy = np.sign(vx), np.sign(vy)
        k.piastra([(sx * 34, sy * 62), (sx * 76, sy * 68), (sx * 92, sy * 40), (sx * 70, sy * 16), (sx * 40, sy * 14)], -12, -4, M.grafite, 2.6)
        k.tubo([(sx * 40, sy * 22, -2), (sx * 64, sy * 36, -2)], 6.0, M.brunito, morbido=False)
        k.piastra([(sx * 40, sy * 56), (sx * 62, sy * 70), (sx * 70, sy * 62), (sx * 48, sy * 44)], -4, 2, M.scocca, 2.0, alto=.86)
        # ventola con la sua corazza
        k.ventola(vx, vy, 0, 31, M, 11, guscio=M.scocca)
        for a0 in (0, 90, 180, 270):
            a = np.radians(np.linspace(a0 + 30, a0 + 60, 7))
            k.tubo([(vx + 34.4 * np.cos(q), vy + 34.4 * np.sin(q), 5) for q in a], 2.3, M.pericolo)
        k.anello(vx, vy, 4.4, 36, 1.6, M.brunito)
        for a in (0, 90, 180, 270):
            blocco = k.scatola(vx + 36, vy, 2, 7, 10, 7, M.grafite, 2.0)
            ruota(k, blocco, (vx, vy, 0), a)
    # corpo centrale
    k.piastra([(-30, 82), (30, 82), (60, 52), (64, -44), (40, -76), (-40, -76), (-64, -44), (-60, 52)], -14, -2, M.grafite, 4.0)
    k.piastra(ottagono(46, 56, 22, 4), -3, 5, M.scocca, 3.4, alto=.93)
    # spalle: hangar coi nastri e i droni in uscita
    for q in (1, -1):
        k.piastra([(q * 46, 30), (q * 66, 24), (q * 70, -14), (q * 46, -20)], -2, 4, M.avorio, 2.4, alto=.9)
        k.scatola(q * 57, 5, 4.4, 15, 34, 1.4, M.nero, .6)
        for y in range(-10, 22, 5):
            k.cil((q * 50.5, y, 5.2), (q * 63.5, y, 5.2), 1.2, M.ferro, lati=10)
        for y in (-6, 11):
            k.piastra(regolare(3.8, 6, 30, q * 57, y), 5.6, 9, M.scocca, 1.0, alto=.7)
            for dx in (-1, 1):
                for dy in (-1, 1):
                    k.anello(q * 57 + dx * 4.4, y + dy * 4.2, 7, 2.2, .7, M.brunito)
            occhio(k, M, q * 57, y - .6, 9.4, 1.3)
        k.piastra([(q * 46, 30), (q * 66, 24), (q * 66.4, 20), (q * 46, 25)], 4, 4.6, M.pericolo, .2)
        k.piastra([(q * 46, -15), (q * 69.6, -10), (q * 70, -14), (q * 46, -20)], 4, 4.6, M.pericolo, .2)
    # ponte di prua (in alto): ciminiere, radiatori, antenne, parabola
    k.piastra([(-26, 76), (26, 76), (40, 54), (26, 42), (-26, 42), (-40, 54)], 4, 11, M.scocca, 3.0, alto=.87)
    for x in (-16, 0, 16):
        k.cil((x, 62, 9), (x, 62, 20), 6.2, M.grafite)
        k.anello(x, 62, 20, 5.6, 1.3, M.ferro)
        k.cil((x, 62, 20), (x, 62, 20.4), 4.6, M.nero)
        k.anello(x, 62, 15, 6.4, .8, M.segno)
    for q in (1, -1):
        for y in range(46, 58, 4):
            k.scatola(q * 30, y, 11, 11, 2, 2, M.nero, .4)
        k.tubo([(q * 24, 72, 8), (q * 36, 88, 14), (q * 40, 97, 16)], [1.6, 1.0, .5], M.ferro)
        k.palla(q * 40, 97, 16, 2.0, M.rosso)
        k.tubo([(q * 8, 76, 6), (q * 9, 95, 10)], .9, M.ferro)
        k.scatola(q * 9, 88, 9, 9, 1.4, 1.4, M.ferro, .4)
    k.palla(-34, 66, 9, 9, M.avorio, (1, 1, .35))
    k.anello(-34, 66, 11, 8.4, 1.0, M.brunito)
    k.cil((-34, 66, 10), (-34, 66, 17), .9, M.ferro)
    k.palla(-34, 66, 17, 1.6, M.rosso)
    for i in range(3):
        k.cil((28 + i * 5.4, 70 - i * 4, 6), (28 + i * 5.4, 70 - i * 4, 15 - i * 2), 2.0, M.brunito)
    # condotti dorsali
    for q in (1, -1):
        k.tubo([(q * 20, 56, 9), (q * 36, 34, 9), (q * 40, -12, 8), (q * 30, -44, 8)], 3.0, M.brunito)
        k.tubo([(q * 12, 46, 9), (q * 30, 26, 8), (q * 33, -4, 8)], 1.6, M.ferro)
        for y in (18, 0, -18):
            k.scatola(q * (38.6 if y else 39.6), y, 9, 9, 4, 4, M.avorio, 1.2)
    # poppa (in basso, verso chi gioca): portello dei droni e cannoni
    k.piastra([(-38, -46), (38, -46), (46, -60), (30, -82), (-30, -82), (-46, -60)], 0, 8, M.scocca, 3.0, alto=.9)
    k.scatola(0, -67, 8.4, 38, 24, 1.6, M.nero, .8)
    for y in (-59, -65, -71, -77):
        k.scatola(0, y, 9.4, 34, 1.6, 1.2, M.ferro, .4)
    k.scatola(0, -68, 9.6, 3, 22, 1.4, M.brunito, .4)
    for q in (1, -1):
        k.piastra([(q * 20, -54), (q * 24, -54), (q * 24, -80), (q * 20, -80)], 8, 10.4, M.pericolo, .6)
        k.palla(q * 30, -79, 8, 3.0, M.rosso)
        for x in (31, 37):
            k.cil((q * x, -58, 7), (q * x, -86 + (x - 31), 7), 2.0, M.grafite)
            k.cil((q * x, -82 + (x - 31), 7), (q * x, -87 + (x - 31), 7), 2.7, M.brunito)
        k.piastra(regolare(8.4, 8, 22.5, q * 34, -55), 7, 12, M.avorio, 1.8, alto=.75)
    k.piastra([(-20, -48), (20, -48), (20, -53), (-20, -53)], 8, 8.6, M.pericolo, .2)
    # l'occhio
    ex, ey = G(0, 14)
    k.cil((ex, ey, 0), (ex, ey, 9), 37, M.grafite, lati=48)
    for a in range(0, 360, 45):
        spicchio = k.piastra([(ex + 28, ey - 11), (ex + 40, ey - 14), (ex + 42, ey), (ex + 40, ey + 14), (ex + 28, ey + 11)], 7, 12, M.pericolo if a % 180 == 90 else M.scocca, 2.0, alto=.9)
        ruota(k, spicchio, (ex, ey, 0), a + 22.5)
    k.anello(ex, ey, 10, 27, 3.0, M.brunito)
    k.anello(ex, ey, 12.6, 25.4, .9, M.ferro)
    occhio(k, M, ex, ey, 10, 17)
    k.palla(ex, ey, 20.5, 6.4, k.lucido('#1a0000', .1), (1, 1, .45))
    k.palla(ex, ey, 22.6, 2.4, M.rosso, (1, 1, .5))


@soggetto('overseer_ring', CART, 58, 58, pxu=3, virate=(0,), verso=1, detriti=False)
def overseer_ring(k):
    """L'iride meccanica che gira attorno alla pupilla: quattro lame e le tacche."""
    M = vernici(k, None)
    for a0 in range(0, 360, 90):
        a = np.radians(np.linspace(a0, a0 + 56, 12))
        fuori = [(24.6 * np.cos(q), 24.6 * np.sin(q)) for q in a]
        dentro = [(r * np.cos(q), r * np.sin(q)) for q, r in zip(a[::-1], np.linspace(19.8, 13.6, 12))]
        k.piastra(fuori + dentro, 0, 2.4, M.ferro if a0 % 180 else M.scocca, .8)
        b = np.radians(a0 + 10)
        k.palla(22 * np.cos(b), 22 * np.sin(b), 2.6, 1.5, M.avorio, (1, 1, .6))
        for d in (66, 78):
            t = k.scatola(23.4, 0, 1.2, 4.0, 2.4, 2.0, M.segno, .5)
            ruota(k, t, (0, 0, 0), a0 + d)


@soggetto('overseer_fan_dead', CART, 76, 76, pxu=3, virate=(0,), verso=1, detriti=False)
def overseer_fan_dead(k):
    """Tappo bruciato che copre una ventola distrutta."""
    M = vernici(k, None)
    k.cil((0, 0, -5), (0, 0, -2), 30.4, k.lucido('#0a0807', .6), lati=40)
    bruciacchiato(k, M, 33, 14)
    for a, rotta in ((20, 27), (135, 20), (250, 30)):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        k.tubo([(0, 0, 1), (rotta * .6 * c - 3 * s, rotta * .6 * s + 3 * c, 3), (rotta * c, rotta * s, 0)], [2.4, 1.8, .6], M.brunito)
