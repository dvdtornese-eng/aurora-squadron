"""Octopus, l'avversario che muove tutto dall'ombra: un polpo vero, molto intelligente, con un elmo da palombaro in ottone, dentro una
macchina volante a otto bracci. Ottone, blu notte e viola. Non un uomo con le braccia meccaniche: deve essere solo nostro."""
import numpy as np
from cuoci import soggetto
import pezzi  # noqa: F401  (aloni)

DIR = 'enemies/invasion'


class Polpo:
    def __init__(s, k, seme=1):
        s.notte = k.vernice('#26365f', chiaro='#93a8dc', usura=.55, pannelli=(8.0, 9.0), sporco=.55, metallo=.45, seme=seme)
        s.notte_liscia = k.vernice('#1c2848', chiaro='#8296c8', usura=.6, sporco=.5, metallo=.45, seme=seme + 1)
        s.ottone = k.vernice('#d39a35', chiaro='#fff0b8', usura=.8, sporco=.65, ruvido=.28, metallo=.8, scala=6, seme=seme + 2, lustro=.4)
        s.bronzo = k.vernice('#93602a', chiaro='#e9bd78', usura=.7, sporco=.7, ruvido=.35, metallo=.75, seme=seme + 3)
        s.ferro = k.metallo('#6d7488')
        s.pelle = k.pelle('#c25ae8', '#5a1c8c', macchie='#f08ad0', scaglie=0, grana=1.6, scala=8, umido=1.0, bordo='#f0b8ff', seme=seme + 4)
        s.ventosa = k.pelle('#f2b8dc', '#a45a92', grana=1.0, umido=.8, bordo='#ffffff', seme=seme + 5)
        s.viola = k.acceso('#7a1cff', .8, '#c06cff')
        s.occhio = k.acceso('#a02cff', .95, '#e08cff')
        s.nero = k.B.materiale('nero', '#08060f', .7)
        s.vetro = k.velo('#9fd0ff', .06, .0)


def _chiodi(k, m, r, n, z, x=0, y=0, g=1.3, fase=0.0):
    for i in range(n):
        a = 2 * np.pi * (i + fase) / n
        k.palla(x + np.cos(a) * r, y + np.sin(a) * r, z, g, m.ottone, (1, 1, .7), seg=14)


def _ingranaggio(k, mat, x, y, z, r, denti, alto=2.4):
    pts = []
    for i in range(denti):
        for d, q in ((-.30, .84), (-.17, 1.0), (.17, 1.0), (.30, .84)):
            a = 2 * np.pi * (i + d) / denti
            pts.append((x + np.cos(a) * r * q, y + np.sin(a) * r * q))
    k.piastra(pts, z, z + alto, mat, .3)


@soggetto('octopus_arm', DIR, 30, 36, pxu=4, verso=1, detriti=False, voce=dict(anello=9.0, gomito='octopus_elbow'))
def octopus_arm(k):
    """Un segmento del braccio (macchina a sinistra): tamburo blu notte, collare d'ottone, una luce e le ventose ai lati."""
    m = Polpo(k, seme=3)
    k.cil((-7, 0, -2), (6, 0, -2), 9.2, m.nero, r2=8.4)
    k.cil((-6, 0, 0), (5, 0, 0), 9.6, m.notte, r2=8.6)
    k.anello(6.2, 0, 0, 7.8, 2.4, m.ottone, asse='x')
    k.anello(-5.6, 0, 0, 9.4, 1.2, m.bronzo, asse='x')
    k.palla(-.4, 0, 8.6, 2.6, m.viola, (1.8, 1, .7))
    for x in (-3.4, 2.6):
        k.palla(x, 0, 9.2, 1.0, m.ottone, seg=12)
    for q in (-1, 1):
        k.palla(-.4, q * 9.2, 1.4, 3.2, m.ottone, (1.1, .8, .9), seg=16)
        k.palla(-.4, q * 10.8, 2.6, 1.5, m.ventosa, (1, 1, .8), seg=14)


@soggetto('octopus_elbow', DIR, 34, 34, pxu=4, verso=1, detriti=False)
def octopus_elbow(k):
    """Il giunto a meta' braccio: un ingranaggio d'ottone con il perno acceso."""
    m = Polpo(k, seme=9)
    _ingranaggio(k, m.bronzo, 0, 0, 7, 13, 12, 3.0)
    k.palla(0, 0, 9, 8.6, m.notte, (1, 1, .7))
    k.anello(0, 0, 13.4, 5.6, 1.5, m.ottone)
    k.palla(0, 0, 13, 4.0, m.viola, (1, 1, .7))
    _chiodi(k, m, 7.4, 6, 12.6, 0, 0, .9)


@soggetto('octopus_claw', DIR, 46, 50, pxu=3, verso=1, perno=(0, 17), detriti=False, relitto=True)
def octopus_claw(k):
    """La tenaglia in punta al braccio, la parte da colpire: polso in basso, tre dita d'ottone verso +y."""
    m = Polpo(k, seme=5)
    k.cil((0, -23, 0), (0, -12, 0), 5.6, m.notte_liscia, r2=7.4)
    k.anello(0, -12.6, 0, 6.8, 1.8, m.ottone, asse='y')
    k.palla(0, -3, 0, 10.6, m.notte, (1, 1, .8))
    k.anello(0, -3, 6.6, 7.2, 1.7, m.ottone)
    k.palla(0, -3, 5.4, 5.8, m.viola, (1, 1, .7))
    _chiodi(k, m, 9.6, 8, 4.4, 0, -3, 1.0)
    for q in (-1, 1):
        k.tubo([(q * 8, 1, 1), (q * 17, 8, 2), (q * 17, 17, 2), (q * 8, 24, 1)], [4.6, 4.0, 3.0, .3], m.ottone)
        k.palla(q * 16.6, 9, 3, 3.8, m.bronzo)
        for x, y in ((14.4, 11), (14, 16), (11, 20)):
            k.palla(q * x, y, 2, 1.7, m.ventosa, (1, 1, .8), seg=14)
    k.tubo([(0, 6, 4), (0, 14, 7), (0, 22, 3)], [3.8, 3.0, .3], m.bronzo)


@soggetto('octopus_gear', DIR, 34, 34, pxu=3, verso=1, detriti=False)
def octopus_gear(k):
    m = Polpo(k, seme=6)
    _ingranaggio(k, m.bronzo, 0, 0, 0, 16, 14)
    k.anello(0, 0, 2.4, 9.4, 1.0, m.ottone)
    for i in range(5):
        a = 2 * np.pi * i / 5
        k.palla(np.cos(a) * 6, np.sin(a) * 6, 2.0, 2.3, m.nero, (1, 1, .4), seg=16)
    k.cil((0, 0, 2), (0, 0, 5), 3.0, m.ottone, r2=2.2)


@soggetto('octopus_visor', DIR, 32, 58, pxu=3, verso=1, perno=(-14, 0), detriti=False)
def octopus_visor(k):
    """Mezza celata d'ottone, il battente destro: chiusa nasconde chi c'e' dentro, con una fessura da cui filtra il viola."""
    m = Polpo(k, seme=8)
    arco = [(np.cos(a) * 26 - 14.0, np.sin(a) * 26) for a in np.linspace(-np.pi / 2, np.pi / 2, 22)]
    k.piastra(arco, 0, 5, m.ottone, 1.6, alto=.88)
    k.piastra([(-13.2, -21), (-10.6, -21), (-10.6, 21), (-13.2, 21)], 4, 7, m.bronzo, .5)
    for y in (-13, -6.5, 0, 6.5, 13):
        l = np.sqrt(max(0, 21 ** 2 - y * y))
        k.piastra([(-8.6, y - 1.1), (l - 15, y - 1.1), (l - 15.6, y + 1.1), (-8.6, y + 1.1)], 4.6, 5.6, m.nero, .3)
        k.piastra([(-7.4, y - .4), (l - 17, y - .4), (l - 17, y + .4), (-7.4, y + .4)], 5.4, 5.9, m.viola, .1)
    for a in np.linspace(-1.25, 1.25, 7):
        k.palla(np.cos(a) * 22.6 - 14, np.sin(a) * 22.6, 4.8, 1.2, m.bronzo, (1, 1, .7), seg=14)


@soggetto('octopus_ink', DIR, 30, 34, pxu=4, verso=1, detriti=False, relitto=True)
def octopus_ink(k):
    """Bocchettone dell'inchiostro: ampolla viola in gabbia d'ottone e l'ugello verso +y."""
    m = Polpo(k, seme=11)
    k.cil((0, -4, 0), (0, -4, 4), 11, m.bronzo, r2=10, lati=28)
    k.palla(0, -4, 7, 7.6, k.velo('#c06cff', .5, .25))
    k.palla(0, -4, 6, 4.2, m.viola, (1, 1, .8))
    for a in (0, 60, 120):
        t = np.radians(a)
        c, s = np.cos(t), np.sin(t)
        k.tubo([(c * 9, -4 + s * 9, 4), (0, -4, 15.4), (-c * 9, -4 - s * 9, 4)], .9, m.ottone)
    k.cil((0, 3, 5), (0, 11, 5), 4.4, m.ottone, r2=3.6)
    k.anello(0, 11, 5, 4.6, 1.5, m.bronzo, asse='y')
    k.cil((0, 11, 5), (0, 12.6, 5), 2.8, m.nero)
    _chiodi(k, m, 10, 6, 3.4, 0, -4, 1.1)


SPALLE = [(np.cos(np.radians(a)) * 56, np.sin(np.radians(a)) * 50) for a in (-22, -62, 22, 62)]
CORTI = ((40, -34, -34, 0), (54, -10, -4, .25), (54, 12, 24, .5), (38, 38, 52, .75))


@soggetto('octopus', DIR, 176, 176, pxu=3, verso=1, detriti=True, relitto=False,
          voce=dict(parti=[], nucleo=[0, 10, 24]),
          rig=[*[dict(sprite='octopus_arm', x=q * x, y=y, angolo=a if q > 0 else 180 - a, scala=.62, lungo=128, moto='frusta', ritmo=.38, fase=f + (.4 if q < 0 else 0), ampiezza=46, sotto=True)
                 for x, y, a, f in CORTI[1:3] for q in (1, -1)],
               dict(sprite='octopus_gear', x=36, y=-36, z=4, moto='gira', ritmo=.16),
               dict(sprite='octopus_gear', x=-36, y=-36, z=4, moto='gira', ritmo=-.16, fase=.04),
               dict(sprite='octopus_gear', x=0, y=-56, z=4, scala=.72, moto='gira', ritmo=-.22),
               dict(sprite='glow_violet', x=0, y=-4, z=-6, scala=8.5, moto='pulsa', ritmo=.5, ampiezza=.08, somma=True, sotto=True),
               dict(sprite='octopus_visor', x=1.2, y=10, z=20, moto='fermo', porta=True),
               dict(sprite='octopus_visor', x=-1.2, y=10, z=20, moto='fermo', porta=True, specchio=True),
               dict(sprite='octopus_ink', x=-14, y=62, z=30, parte=4, morto='octopus_ink_dead'),
               dict(sprite='octopus_ink', x=14, y=62, z=30, parte=5, morto='octopus_ink_dead')])
def octopus(k):
    m = Polpo(k, seme=2)
    # scafo: disco blu notte a otto lobi, bordo d'ottone
    giro = np.linspace(0, 2 * np.pi, 96, endpoint=False)
    lobi = lambda r, e=.055: [(np.cos(a) * r * 1.06 * (1 + e * np.cos(8 * a + np.pi)), np.sin(a) * r * (1 + e * np.cos(8 * a + np.pi))) for a in giro]
    k.piastra(lobi(66), -10, -3, m.bronzo, 1.6)
    k.piastra(lobi(63), -4, 5, m.notte, 3.4, alto=.9)
    k.piastra(lobi(49, .03), 4, 6.6, m.ottone, .8)
    k.piastra(lobi(46, .03), 6, 8.6, m.notte_liscia, 1.0)
    # otto spalle con il loro snodo, dove nascono i bracci
    for i in range(8):
        a = np.radians(22.5 + i * 45)
        x, y = np.cos(a) * 62, np.sin(a) * 58
        k.cil((x, y, -4), (x, y, 8), 10.4, m.bronzo, r2=9.6)
        k.anello(x, y, 8, 8.2, 1.8, m.ottone)
        k.palla(x, y, 7, 6.2, m.notte_liscia, (1, 1, .7))
        k.palla(x, y, 11.4, 2.4, m.viola, (1, 1, .7))
        # raggio che lega la spalla al centro
        k.tubo([(x * .84, y * .84, 7), (x * .62, y * .62, 9.6)], [3.2, 2.6], m.ottone, morbido=False)
    # pozzi scuri dove girano gli ingranaggi (coordinate kit: y verso l'alto)
    for x, y, r in ((36, 36, 17.6), (-36, 36, 17.6), (0, 56, 13)):
        k.cil((x, y, 6), (x, y, 9.2), r, m.nero, lati=40)
        k.anello(x, y, 9.2, r, 1.5, m.ottone)
    # finestrelle viola lungo il bordo e tubi d'ottone
    for i in range(16):
        a = np.radians(11.25 + i * 22.5)
        if i % 2 == 0:
            continue
        k.palla(np.cos(a) * 57, np.sin(a) * 53, 4.4, 2.6, m.viola, (1.2, 1, .6))
    for q in (-1, 1):
        k.tubo([(q * 20, 30, 12), (q * 17, 46, 15), (q * 26, 58, 11), (q * 40, 58, 6)], 2.3, m.ottone)
        k.tubo([(q * 30, -14, 12), (q * 46, -20, 13), (q * 50, -4, 11), (q * 47, 12, 8)], 2.1, m.bronzo)
        k.cil((q * 14, -52, 4), (q * 14, -66, 3), 5.0, m.ottone, r2=6.4)      # bocche da cui parte l'inchiostro
        k.cil((q * 14, -65.6, 3), (q * 14, -66.4, 3), 4.6, m.nero)
    # l'elmo da palombaro: collare, calotta, valvola, oblo' laterali
    k.cil((0, -4, 6), (0, -4, 13), 38, m.ottone, r2=36, lati=64)
    _chiodi(k, m, 36.6, 24, 12.6, 0, -4, 1.7)
    k.palla(0, -4, 8, 34, m.ottone, (1, 1, .78), seg=48)
    k.anello(0, 24, 25, 6.0, 1.8, m.bronzo)
    k.palla(0, 24, 25, 5.0, m.ottone, (1, 1, .6))
    for a in range(0, 360, 60):
        t = np.radians(a)
        k.palla(np.cos(t) * 6.6, 24 + np.sin(t) * 6.6, 26, 1.5, m.bronzo, seg=14)
    for q in (-1, 1):
        k.cil((q * 26, 2, 20), (q * 34, 4, 24), 7.4, m.bronzo, r2=7.0)
        k.palla(q * 33.4, 3.8, 23.6, 5.2, m.viola, (.7, 1, .8))
    # il grande oblo': dentro c'e' lui
    k.cil((0, -10, 24), (0, -10, 37), 27.5, m.bronzo, r2=26.4, lati=56)
    k.anello(0, -10, 37, 25.0, 2.6, m.ottone)
    _chiodi(k, m, 25.2, 16, 39, 0, -10, 1.4, .5)
    k.cil((0, -10, 37.2), (0, -10, 37.6), 23.4, m.nero, lati=56)
    k.carne([(0, 2, 38, 17, (1.0, 1.0, .5)), (0, -9, 38.6, 14, (1.35, .8, .45)), (0, -18, 38, 10, (1.3, .7, .4))], m.pelle, passo=.7, rilievo=.7, scala=3)
    for q in (-1, 1):
        # occhi enormi con la pupilla orizzontale, sotto palpebre pesanti
        k.palla(q * 10.2, -10.4, 45.0, 7.2, m.nero, (1.05, 1, .5))
        k.palla(q * 10.2, -10.6, 46.4, 6.2, m.occhio, (1.05, 1, .55))
        k.palla(q * 10.0, -11.0, 49.6, 1.3, m.nero, (3.0, 1, .5))
        k.tubo([(q * 3.0, -8.4, 48), (q * 10, -4.4, 51), (q * 17.8, -5.4, 47)], [1.4, 2.9, .9], m.pelle)
        # due braccia arrotolate contro il vetro
        k.tubo([(q * 3, -20, 43), (q * 10, -25, 44), (q * 18, -22, 44), (q * 19.6, -16, 44), (q * 15.6, -16.4, 44.6)], [3.4, 2.8, 2.1, 1.4, .6], m.pelle)
        for x, y in ((7.4, -25.6), (12.4, -25.8), (17.4, -23.6)):
            k.palla(q * x, y + .8, 46.4, 1.15, m.ventosa, (1, 1, .6), seg=14)
    for x, y, r in ((-5, 7, 1.6), (3, 9.6, 1.2), (7, 4, 1.5), (-1, 3.4, 1.0), (-8.6, 2.6, 1.0)):
        k.palla(x, y, 45.4, r, m.ventosa, (1, 1, .5), seg=14)
    k.palla(0, -10, 38, 23, m.vetro, (1, 1, .62), seg=40)
    # riflesso sul vetro
    k.piastra([(-15, 4), (-11, 8.6), (-5, 10.8), (-6, 8.4), (-10.4, 6), (-13.6, 2)], 52.6, 52.7, k.velo('#ffffff', .5, .3), .05)
