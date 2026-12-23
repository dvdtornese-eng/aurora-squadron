"""Capitolo 2, la Mutazione: natura stravolta dal lampo atomico e saldata a rottami di aerei e navi.

Verde bile, viola livido e osso; una sola luce accesa, verde acido. Strani e belli, mai splatter.
"""
import numpy as np
import kit as K
from cuoci import soggetto
import pezzi  # noqa: F401  (aloni)

M_ = 'enemies/mutation'
VIR = (-34, -17, 0, 17, 34)


class Mut:
    """Le tinte della famiglia, rifatte a ogni scena."""

    def __init__(s, k, seme=1):
        s.viola = k.pelle('#8a4c9e', '#3a1c4c', macchie='#b76bb0', scaglie=2.6, bordo='#e7a8ff', seme=seme)
        s.viola_liscio = k.pelle('#9a57aa', '#4a2460', macchie='#c9829f', bordo='#f0b8ff', seme=seme + 1)
        s.bile = k.pelle('#b4c43a', '#566a18', macchie='#d9d86a', scaglie=2.2, bordo='#f4ff9a', seme=seme + 2)
        s.bile_liscia = k.pelle('#a9bd34', '#4d6016', macchie='#7a3f80', bordo='#eeff8c', seme=seme + 3)
        s.osso = k.pelle('#e8e0c6', '#9b8c6c', grana=1.4, umido=.3, bordo='#ffffff', seme=seme + 4)
        s.membrana = k.velo('#b85cc8', .72, .12, ('#efe2ff', 3.4))
        s.membrana_v = k.velo('#c6e04a', .7, .15, ('#3f5a10', 3.0))
        s.acido = k.acceso('#46f50c', 1.15, '#d4ff6a')
        s.gola = k.acceso('#3fd81c', 1.5, '#d8ff70')
        s.latta = k.vernice('#aab3b5', usura=.95, pannelli=(3.2, 4.0), sporco=.7, metallo=.55, seme=seme + 5)
        s.latta_scura = k.vernice('#5d6a70', usura=.85, pannelli=(3.0, 3.6), sporco=.8, metallo=.5, seme=seme + 6)
        s.ruggine = k.vernice('#a55a2c', chiaro='#d9b184', usura=.8, sporco=.8, ruvido=.6, metallo=.35, scala=3.5, seme=seme + 7)
        s.ferro = k.metallo('#8a8f92')
        s.buio = k.B.materiale('buio', '#12070f', .7)


def occhio(k, m, x, y, z, r, spec=False):
    """Occhio acceso con la sua orbita scura."""
    k.palla(x, y, z - r * .25, r * 1.3, m.buio, spec=spec)
    k.palla(x, y, z + r * .25, r, m.acido, spec=spec)


def zanne(k, m, punti, lunga, r, spec=False):
    """Fila di denti: punti = (x, y, z, dx, dy)."""
    for x, y, z, dx, dy in punti:
        k.spina(x, y, z, lunga, r, m.osso, (dx, dy, .15), spec=spec)


def coppia(sprite, x, y, angolo=0.0, sfasa=0.0, fase=0.0, **p):
    """Il pezzo di destra e il suo gemello specchiato a sinistra."""
    return [dict(sprite=sprite, x=x, y=y, angolo=angolo, fase=fase, **p),
            dict(sprite=sprite, x=-x, y=y, angolo=angolo, fase=fase + sfasa, specchio=True, **p)]


def membrana(k, m, radice, dita, z=0.0, mat=None, r=.55, smerlo=.3, artigli=True):
    """Ala di pipistrello: dita d'osso che partono dalla radice e pelle smerlata tesa fra le punte."""
    rx, ry = radice
    pts = [radice, dita[0]]
    for (ax, ay), (bx, by) in zip(dita, dita[1:]):
        mx, my = (ax + bx) / 2, (ay + by) / 2
        pts += [(mx + (rx - mx) * smerlo, my + (ry - my) * smerlo), (bx, by)]
    k.piastra(pts, z - .25, z, mat or m.membrana, .08, gonfio=-.5)
    for i, (x, y) in enumerate(dita):
        gomito = (rx + (x - rx) * .55, ry + (y - ry) * .55 + (r * 1.6 if i == 0 else r * .5))
        k.tubo([(rx, ry, z + .3), (*gomito, z + .9), (x, y, z + .2)], [r * 1.9 if i == 0 else r, r * 1.2 if i == 0 else r * .65, r * .3], m.osso)
        if artigli:
            k.spina(x, y, z + .2, r * 3.2, r * .55, m.osso, (x - rx, y - ry, 0))


# ====================================================================== nemici
# ---------- spora ----------
@soggetto('spore_petal', M_, 11, 15, pxu=5, perno=(0, 5.5), detriti=False)
def spore_petal(k):
    m = Mut(k)
    k.piastra([(-.8, -6), (-4.4, -.5), (-4.6, 3), (-2.6, 5.4), (0, 4.2), (2.6, 6.4), (4.4, 2.4), (3.6, -1.6), (.8, -6)], -.3, 0, m.membrana, .08, gonfio=-.5)
    for punta, r in (((-3.6, 3.6), .4), ((2.6, 6.2), .55), ((3.8, 1.4), .35)):
        k.tubo([(0, -6, .3), (punta[0] * .45, punta[1] * .45 - 1.4, .7), (*punta, .2)], [.85, .5, .15], m.osso)
    k.palla(2.6, 6.0, .5, .75, m.acido)


@soggetto('spore', M_, 20, 20, pxu=5, detriti=True,
          rig=[dict(sprite='spore_petal', x=0, y=0, angolo=a, scala=.92, moto='gira', ritmo=.3, sotto=True) for a in (45, 135, 225, 315)]
          + [dict(sprite='glow_green', x=0, y=0, z=6, scala=.62, moto='pulsa', ritmo=1.6, ampiezza=.28, somma=True)])
def spore(k):
    """Baccello volante: guscio a spicchi aperto sul cuore acceso."""
    m = Mut(k)
    k.palla(0, 0, 0, 5.0, m.viola, (1, 1, .8))
    for i in range(6):
        a = np.radians(i * 60 + 30)
        c, s = np.cos(a), np.sin(a)
        k.tubo([(c * 6.6, s * 6.6, -.5), (c * 5.0, s * 5.0, 3.0), (c * 2.7, s * 2.7, 4.6)], [.35, 1.65, .75], m.bile)
        b = a + np.pi / 6
        k.spina(np.cos(b) * 4.6, np.sin(b) * 4.6, 1.6, 2.8, .6, m.osso, (np.cos(b), np.sin(b), .2))
    k.anello(0, 0, 4.0, 2.5, .6, m.osso)
    k.palla(0, 0, 3.4, 2.3, m.acido)


# ---------- pungiglione ----------
@soggetto('stinger_vela', M_, 24, 15, pxu=5, perno=(-10.5, 1.5), detriti=False)
def stinger_vela(k):
    m = Mut(k)
    fuori = [(-11, -1.2), (-3, 3.6), (6, 5.8), (10.4, 4.6), (11, 1.4), (7.6, -1.6), (0, -3.4), (-7, -3.6)]
    k.piastra(fuori, -.2, .05, k.velo('#dfeaf2', .34, .12, ('#6a3a80', 4.4)), .08, gonfio=-.4)
    k.tubo([(-11, -1.2, .4), (-3, 3.6, .5), (6, 5.8, .4), (10.4, 4.6, .3)], [.75, .55, .4, .2], m.viola_liscio)
    k.tubo([(-11, -1.6, .3), (-2, .4, .4), (10.2, 1.6, .2)], [.4, .28, .12], m.viola_liscio)
    k.tubo([(-9, -2, .2), (-1, -2.2, .3), (7, -1.4, .2)], [.35, .25, .1], m.viola_liscio)


@soggetto('stinger_abdomen', M_, 17, 24, pxu=5, perno=(0, -9.5), detriti=False)
def stinger_abdomen(k):
    m = Mut(k)
    for y, rx, ry, mat in ((8.2, 3.4, 2.4, m.viola), (4.8, 5.3, 2.9, m.bile), (1.0, 6.2, 2.8, m.viola), (-2.8, 5.3, 2.7, m.bile), (-6.0, 3.6, 2.3, m.viola)):
        k.palla(0, y, y * .12, 1.0, mat, (rx, ry, rx * .7))
    k.cil((0, -6.6, -.6), (0, -11.2, -.6), 1.7, m.osso, r2=.1)
    k.palla(0, -7.4, .9, 1.2, m.acido)
    k.palla(4.3, .6, 3.4, 1.15, m.acido, spec=True)
    k.palla(3.2, -3.2, 3.0, .85, m.acido, spec=True)


@soggetto('stinger', M_, 46, 46, pxu=5, virate=VIR,
          rig=coppia('stinger_vela', 3.2, -3.5, angolo=-52, z=4, moto='batte', ritmo=10, ampiezza=.55, scala=.82)
          + coppia('stinger_vela', 3.2, -.5, angolo=50, fase=.4, z=3, moto='batte', ritmo=9, ampiezza=.55, scala=.6)
          + [dict(sprite='stinger_abdomen', x=0, y=3.6, z=0, moto='ondeggia', ritmo=1.1, ampiezza=11, sotto=True)])
def stinger(k):
    """Vespa gigante con due ali strappate a un aereo saldate al torace."""
    m = Mut(k)
    # ali di lamiera, spezzate in modo diverso: una con l'alettone, l'altra con l'ossatura a nudo
    k.piastra([(3, 4.6), (22, 2.0), (22.4, -1.6), (19, -2.2), (20, -6.4), (15.8, -4.8), (13.6, -9.4), (10.8, -6.4), (3, -6)], -.5, .7, m.latta, .3)
    k.piastra([(16.6, 2.9), (21.6, 2.1), (21.8, -1.4), (17.2, -1.4)], .7, .82, m.ruggine, .1)
    k.piastra([(-3, 4.6), (-15.5, 2.4), (-18.6, .4), (-14.6, -1.2), (-16.4, -4.4), (-11.4, -4.6), (-10.4, -8.4), (-3, -6)], -.5, .7, m.latta, .3)
    for x, y in ((-20, -1.4), (-21.4, 1.8), (-19, -5.0)):
        k.tubo([(-11, y * .5 - 1, .4), (x, y, .5)], [.5, .3], m.ferro)
    k.piastra([(6, 2.4), (11, 1.6), (11.4, -4.6), (6.4, -4.2)], .7, .82, m.latta_scura, .1, spec=True)
    k.tubo([(3, 4.6, .8), (12, 3.4, .9), (21.8, 2.0, .6)], [.55, .45, .3], m.osso)
    k.tubo([(-3, 4.6, .8), (-10, 3.4, .9), (-15.6, 2.3, .6)], [.55, .45, .3], m.osso)
    # torace, collare e testa
    k.palla(0, -.8, .8, 1.0, m.viola, (5.0, 6.0, 4.4))
    k.piastra([(-2.6, 2.6), (2.6, 2.6), (3.4, -1), (0, -5), (-3.4, -1)], 4.4, 5.6, m.ruggine, .4)
    k.palla(0, -1, 5.6, 1.5, m.acido)
    k.palla(0, 7.6, 1.0, 1.0, m.bile_liscia, (3.9, 3.6, 3.2))
    k.palla(3.0, 8.4, 2.6, 1.0, m.acido, (2.0, 2.7, 1.7), spec=True)
    k.palla(0, 9.6, 3.2, 1.1, m.osso, (.9, 2.0, .9))
    k.tubo([(1.2, 10, 1.2), (3.6, 12.6, 1.0), (2.0, 15.4, .6), (.5, 14.6, .5)], [1.0, .75, .45, .15], m.osso, spec=True)
    k.tubo([(1.6, 9.6, 3.0), (5.2, 13.6, 4.0), (8.8, 14.4, 3.0)], [.45, .35, .2], m.osso, spec=True)
    # zampe raccolte
    for y0, x1, y1, x2, y2 in ((3, 8, 7, 9.4, 11), (-2, 8.6, -5.5, 10.4, -9.6)):
        k.tubo([(3, y0, -1), (x1, y1, -1), (x2, y2, -1.6)], [.95, .7, .2], m.osso, spec=True)


# ---------- manta ----------
def _ala_manta(k, m):
    k.ala([(0, 14, -13, .6, .24), (6, 12.6, -11.5, .5, .21), (12, 8.4, -8.8, .2, .19), (19, 3.6, -7.0, 0, .17), (20.5, 2.6, -6.6, 0, .14)], m.viola_liscio, camber=.08)
    for y, x in ((7, 17), (1, 18), (-5, 14)):
        k.tubo([(3, y * .6 + 1, 3.2), (x * .55, y, 2.4), (x, y * .5, .6)], [1.1, .7, .2], m.viola, spec=True)


@soggetto('manta_tip', M_, 20, 20, pxu=4, perno=(-7.5, .5), detriti=False)
def manta_tip(k):
    """La punta dell'ala: il gioco la batte piano."""
    m = Mut(k)
    k.ala([(-8.6, 3.8, -6.8, 0, .17), (-2, .2, -7.2, .1, .18), (4, -3.6, -8.2, .2, .18), (8.8, -7.4, -8.8, .3, .14)], m.viola_liscio, spec=False, camber=.08)
    k.tubo([(-8.6, 3.8, .5), (-2, .3, .7), (4, -3.6, .6), (9.2, -8.0, .4)], [1.0, .8, .55, .15], m.osso)
    for x, y in ((-5, -2.6), (0, -4.4), (4.4, -6.2)):
        k.palla(x, y, .7, .85 - x * .03, m.acido)
    k.tubo([(-8.6, -1, .5), (-1, -5.2, .7), (6, -8.0, .4)], [.45, .35, .12], m.bile_liscia)


@soggetto('manta_tail', M_, 28, 7, pxu=4, detriti=False)
def manta_tail(k):
    m = Mut(k)
    k.tubo([(-13, 0, 0), (-4, 0, 0), (5, 0, 0), (10.4, 0, 0)], [1.7, 1.1, .65, .4], m.viola_liscio)
    for x in (-10, -6, -2, 2, 6):
        k.spina(x, 0, .8, 2.6 - (x + 10) * .09, .75, m.osso, (-.8, 0, .6))
    k.cil((9.4, 0, 0), (13, 0, 0), 1.5, m.osso, r2=.1)
    k.palla(9.4, 0, .4, 1.15, m.acido)


@soggetto('manta', M_, 48, 48, pxu=4, virate=VIR,
          rig=coppia('manta_tip', 16.6, 1.8, z=0, moto='batte', ritmo=.8, ampiezza=.34)
          + [dict(sprite='manta_tail', x=0, y=11, z=0, angolo=90, moto='frusta', ritmo=.9, ampiezza=30, lungo=23, sotto=True)])
def manta(k):
    """Manta volante: l'ombra del mare salita in cielo, con un timone d'aereo piantato sul dorso."""
    m = Mut(k)
    _ala_manta(k, m)
    k.palla(0, 1, .8, 1.0, m.viola, (6.0, 12, 3.6))
    # bordo d'attacco d'osso e corna cefaliche
    k.tubo([(3.0, 13.6, 1.4), (7.5, 11.6, 1.2), (13, 7.6, .8), (19.4, 3.5, .5)], [1.2, 1.0, .8, .6], m.osso, spec=True)
    k.tubo([(3.6, 12.6, .6), (5.6, 17.6, .8), (4.0, 21.2, 1.0), (1.8, 20.4, 1.0)], [2.0, 1.45, .9, .35], m.osso, spec=True)
    occhio(k, m, 5.2, 10.6, 2.8, 1.45, spec=True)
    # branchie accese sul dorso
    for i in range(3):
        k.tubo([(4.4 + i * .5, 4.4 - i * 3.2, 4.0), (8.6 + i * .4, 2.6 - i * 3.4, 3.0)], [.75, .3], m.acido, spec=True)
    for x, y, r in ((12, 1.4, 1.2), (15.6, -1.8, .95), (11, -4.6, .85), (7.6, -7.4, .7)):
        k.palla(x, y, 1.4, r, m.acido, (1, 1, .55), spec=True)
    for y in (7.5, 3.5, -.5, -4.5, -8.5):
        k.spina(0, y, 3.8, 3.4, 1.15, m.osso, (0, -1, .55))
    # muscoli a raggiera sotto la pelle, piastre cornee in fila e spine sui nervi: l'ala ha un dorso, non e' un telo
    for q in (1, -1):
        for (x1, y1), (x2, y2), r in (((11, 7.2), (20.6, 2.6), 1.5), ((11.5, 1.0), (19.0, -.6), 1.35), ((10, -4.4), (15.4, -5.6), 1.15)):
            mx, my = (4 + x2) / 2, (y1 + y2) / 2 + 1.2
            k.tubo([(q * 4, y1 - 2.4, 2.4), (q * mx, my, 2.5), (q * x1, (my + y2) / 2, 2.0), (q * x2, y2, .9)], [r * 1.25, r, r * .7, .25], m.viola)
            for t in (.35, .58, .8):
                px, py = 4 + (x2 - 4) * t, y1 - 2.4 + (y2 - y1 + 2.4) * t + 1.0 * np.sin(np.pi * t)
                k.spina(q * px, py, 2.6 - t, 1.8, .55, m.osso, (q * .5, -1, .6))
        for i in range(6):
            x, y = 6.6 + i * .25, 7.6 - i * 2.7
            k.palla(q * x, y, 3.2 - i * .12, 1.5 - i * .1, m.viola_liscio, (1.15, .8, .55))
            k.palla(q * x, y - .5, 3.8 - i * .12, .55 - i * .03, m.osso, (1, 1.2, .8), seg=10)
    # rottame: una deriva strappata, piantata di sbieco
    k.piastra([(-10.5, -1), (-3.4, -4.6), (-2.6, -9.4), (-5, -8), (-6.4, -10), (-11, -5.6)], 2.2, 3.0, m.latta, .3)
    k.piastra([(-9.6, -2.4), (-7.8, -3.3), (-8.4, -7.6), (-10, -6.2)], 3.0, 3.12, m.ruggine, .1)


# ---------- serpente marino ----------
def _pinna(k, m, pts, z=0.0):
    k.piastra(pts, z - .25, z, m.membrana, .08, gonfio=-.5)
    for x, y in pts[1:-1]:
        k.tubo([(pts[0][0], pts[0][1], z + .2), (x, y, z + .2)], [.55, .14], m.osso)


@soggetto('serpent_fin', M_, 14, 12, pxu=5, perno=(-5.5, 0), detriti=False)
def serpent_fin(k):
    m = Mut(k)
    _pinna(k, m, [(-5.8, 0), (-1, 4.6), (6.2, 3.0), (3.0, 1.0), (6.0, -2.6), (1.6, -2.4), (2.4, -5.2), (-5.4, -1.4)])


@soggetto('serpent', M_, 30, 40, pxu=5, detriti=True,
          rig=coppia('serpent_fin', 5.0, 4.0, angolo=18, moto='ondeggia', ritmo=1.2, ampiezza=16, sotto=True)
          + [dict(sprite='glow_green', x=x, y=-7.6, z=5, scala=.42, moto='pulsa', ritmo=1.3, ampiezza=.2, somma=True) for x in (-4.3, 4.3)])
def serpent(k):
    """Testa e collo del serpente: scaglie verde bile, cresta d'osso, collare di lamiera."""
    m = Mut(k)
    k.tubo([(0, -15, -1), (0, -10, -.4), (0, -4, .2), (0, 1, .6)], [4.0, 4.8, 4.4, 4.4], m.bile)
    k.palla(0, -15, -1, 4.0, m.bile)
    k.anello(0, -11.6, -.6, 4.5, .8, m.viola_liscio, asse='y')
    k.scafo([(17.4, .7, 1.4, -1, 2), (15, 2.9, 2.8, -2, 2.2), (10, 3.6, 3.6, -2.6, 2.3), (6.6, 6.4, 4.6, -3, 2.2), (2.6, 6.8, 4.4, -3, 2.2), (-.6, 3.6, 3, -2.4, 2.2)], m.bile)
    # arcate, occhi, narici
    occhio(k, m, 4.3, 7.6, 3.6, 1.75, spec=True)
    k.tubo([(2.2, 10.6, 4.4), (5.0, 9.6, 5.6), (6.6, 6.2, 4.8), (9.4, 1.0, 3.4), (10.8, -3.6, 2.6)], [.5, 1.25, 1.25, .75, .15], m.osso, spec=True)
    k.palla(1.3, 15.4, 2.8, .6, m.buio, spec=True)
    zanne(k, m, [(3.0, 14.4, 0, .9, .5), (3.6, 11.6, 0, 1, .25), (5.4, 8.4, 0, 1, .1)], 2.6, .7, spec=True)
    k.tubo([(2.0, 16.8, 0), (3.6, 19.0, .4), (6.0, 17.4, .6)], [.55, .35, .1], m.osso, spec=True)
    # cresta lungo il dorso
    for y, l, r in ((9.5, 3.4, 1.0), (5.4, 4.6, 1.35), (1.2, 5.2, 1.5), (-4, 4.6, 1.35), (-9, 3.8, 1.15), (-13.6, 3.0, .95)):
        k.spina(0, y, 3.6, l, r, m.viola_liscio, (0, -1, .5))
    k.palla(0, 6.6, 4.4, 1.1, m.acido)
    k.palla(0, 2.8, 4.6, .9, m.acido)
    # collare: lamiera avvolta al collo
    k.piastra([(-5.8, -3), (-1.6, -4.4), (0, -3.4), (5.6, -2.6), (6.2, -6.8), (3, -6.2), (1, -8.0), (-5.6, -7)], 3.6, 4.5, m.latta, .35)
    k.palla(3.8, -4.6, 4.6, .55, m.ferro, spec=True)


@soggetto('serpent_body', M_, 24, 22, pxu=5, detriti=False,
          voce=dict(catena='serpent'))
def serpent_body(k):
    """Una gobba del serpente: si ripete in catena."""
    m = Mut(k, seme=4)
    _pinna(k, m, [(4.6, 2.4), (10.6, 1.4), (11.0, -3.0), (8.4, -2.6), (9.6, -6.6), (4.4, -3.6)], -.6)
    _pinna(k, m, [(-4.6, 2.4), (-10.6, 1.4), (-11.0, -3.0), (-8.4, -2.6), (-9.6, -6.6), (-4.4, -3.6)], -.6)
    k.palla(0, 0, 0, 1.0, m.bile, (6.6, 8.2, 5.2))
    for y, r, z in ((5.6, 4.9, .2), (-5.0, 5.2, .2)):
        k.tubo([(-r - .2, y - .6, z), (-r * .6, y, z + r * .72), (0, y + .3, z + r * .9), (r * .6, y, z + r * .72), (r + .2, y - .6, z)], [.35, .6, .7, .6, .35], m.osso)
    k.tubo([(-6.4, 2.0, .6), (-4.6, 2.6, 4.0), (0, 3.2, 5.3), (4.6, 2.6, 4.0), (6.4, 2.0, .6)], [.5, .85, 1.0, .85, .5], m.viola_liscio)
    k.spina(0, 1.0, 4.6, 6.0, 1.6, m.osso, (0, -1, .42))
    k.palla(4.0, -1.8, 3.8, .95, m.acido, spec=True)
    k.palla(2.6, -5.0, 3.0, .65, m.acido, spec=True)


@soggetto('serpent_tail', M_, 18, 31, pxu=5, detriti=False, voce=dict(catena='serpent'))
def serpent_tail(k):
    m = Mut(k, seme=4)
    k.tubo([(0, 10, 0), (0, 4, .2), (.4, -2, 0), (0, -6.6, 0)], [4.4, 3.2, 1.8, .9], m.bile)
    k.palla(0, 10, 0, 4.4, m.bile)
    _pinna(k, m, [(0, -3.4), (3.6, -4.8), (7.4, -11.4), (2.6, -9.2), (0, -12), (-2.6, -9.2), (-7.4, -11.4), (-3.6, -4.8), (0, -3.4)], .8)
    for y, l in ((8, 3.6), (3.6, 3.0), (-.4, 2.4)):
        k.spina(0, y, 2.8, l, 1.0, m.osso, (0, -1, .5))
    k.palla(0, -5.2, 1.8, 1.2, m.acido)


# ---------- granchio corazzato ----------
@soggetto('crawler_leg', M_, 18, 12, pxu=5, perno=(-7, 0), detriti=False)
def crawler_leg(k):
    m = Mut(k)
    k.tubo([(-7, 0, 0), (-1.4, 2.6, 2.0)], [1.75, 1.45], m.viola, morbido=False)
    k.tubo([(-1.4, 2.6, 2.0), (4.4, .8, 1.4)], [1.45, 1.0], m.bile_liscia, morbido=False)
    k.tubo([(4.4, .8, 1.4), (7.4, -3.8, -.6)], [1.0, .15], m.osso, morbido=False)
    k.palla(-1.4, 2.6, 2.2, 1.55, m.osso)
    k.palla(4.4, .8, 1.6, 1.05, m.osso)


@soggetto('crawler_claw', M_, 15, 22, pxu=5, perno=(-1.5, 8.5), detriti=False)
def crawler_claw(k):
    """Chela destra, punta verso il muso."""
    m = Mut(k)
    k.tubo([(-1.5, -8.5, 0), (2.6, -5, .6), (1.6, -1, .8)], [1.7, 1.9, 1.5], m.viola)
    k.palla(1.2, 1.8, 1.0, 1.0, m.bile_liscia, (3.7, 4.4, 2.6))
    k.tubo([(3.0, 3.6, 1.0), (4.6, 7.0, 1.0), (2.6, 9.6, 1.0), (.2, 9.8, 1.0)], [1.9, 1.5, .8, .15], m.osso)
    k.tubo([(-1.0, 3.8, .8), (-3.2, 6.4, .8), (-1.8, 9.0, .8)], [1.35, 1.0, .15], m.osso)
    zanne(k, m, [(3.0, 6.4, 1, -1, -.1), (-2.2, 5.8, .8, 1, .2)], 1.6, .5)
    k.palla(1.4, 1.2, 3.4, .9, m.acido)


@soggetto('crawler_gun', M_, 14, 24, pxu=5, detriti=False)
def crawler_gun(k):
    """Torretta da carro fusa nel guscio: canna verso +y."""
    m = Mut(k)
    k.cil((0, 0, -1), (0, 0, 1.4), 5.4, m.ruggine, r2=4.6)
    k.piastra([(-3.4, 3.2), (3.4, 3.2), (4.0, -2.8), (1.6, -4.8), (-1.6, -4.8), (-4.0, -2.8)], 1.4, 3.4, m.latta_scura, .6)
    k.cil((0, 3, 2.4), (0, 10.4, 2.4), 1.15, m.ferro)
    k.cil((0, 9.2, 2.4), (0, 11.2, 2.4), 1.65, m.latta)
    k.cil((0, 11.0, 2.4), (0, 11.35, 2.4), 1.0, m.acido)
    k.palla(0, -1.6, 3.6, 1.6, m.acido, (1, 1, .7))
    k.tubo([(-3.6, -3, 2), (-5.2, -1, 2.6), (-3.8, 2, 3.2), (-1.4, 4.6, 3.4)], [.9, .75, .5, .2], m.bile_liscia)


@soggetto('crawler', M_, 34, 34, pxu=5, relitto=True,
          rig=[p for y, a, f in ((-4.6, -28, 0), (1.0, 2, .5), (6.4, 32, 0)) for p in coppia('crawler_leg', 9.2, y, angolo=a, fase=f, sfasa=.5, moto='passo', ritmo=1.0, ampiezza=13, sotto=True)]
          + coppia('crawler_claw', 6.2, -8.0, angolo=8, sfasa=.5, moto='ondeggia', ritmo=.7, ampiezza=12, sotto=True)
          + [dict(sprite='crawler_gun', x=0, y=1.0, z=6, moto='mira')])
def crawler(k):
    """Granchio con la corazza di lamiera: il carro armato che si e' preso in casa."""
    m = Mut(k)
    k.carne([(0, 0, 0, 7.0, (1.25, .95, .6)), (8.0, 1.0, -.4, 4.0), (5.6, -4.6, -.6, 3.8)], m.viola, passo=.5, rilievo=.7, scala=3, spec=True)
    # orlo d'osso a punte
    for x, y, dx, dy in ((12.0, 3.6, 1, .45), (13.0, -.6, 1, 0), (11.2, -5.4, .9, -.6), (7.0, -8.6, .5, -1), (2.4, -9.6, .15, -1)):
        k.spina(x * .93, y * .93, 1.2, 4.0, 1.35, m.osso, (dx, dy, .15), spec=True)
    k.piastra([(3.4, 7.6), (11.0, 4.2), (10.4, -.6), (6.4, -.2), (4.2, 3.4)], 3.4, 4.6, m.latta, .5)
    k.piastra([(-3.0, 7.8), (-11.0, 3.6), (-9.4, .4), (-4.4, 2.6)], 3.4, 4.5, m.bile, .5)
    k.piastra([(-4.6, -2.4), (-10.8, -2.0), (-9.6, -6.4), (-4.4, -7.4)], 3.2, 4.4, m.ruggine, .4)
    k.piastra([(4.0, -3.2), (10.2, -3.6), (7.8, -7.6), (3.4, -7.0)], 3.0, 4.2, m.bile, .5)
    k.anello(0, -1, 4.6, 5.8, .95, m.ferro)
    occhio(k, m, 2.6, 9.0, 3.4, 1.35, spec=True)
    zanne(k, m, [(1.0, 9.4, 0, -.2, 1), (4.6, 8.8, 0, .3, 1)], 2.6, .7, spec=True)
    for x, y in ((8.4, 2.6), (-7.4, -4.4), (-6.8, 3.6)):
        k.palla(x, y, 4.8, .75, m.acido)


# ---------- fauci volanti ----------
@soggetto('maw_wing', M_, 43, 47, pxu=4, perno=(-17, -3), detriti=False)
def maw_wing(k):
    """Ala destra: radice a sinistra."""
    m = Mut(k)
    membrana(k, m, (-17, 3), [(1, 17.6), (17.6, 9.0), (15.6, -5.6), (5.0, -16.6), (-13, -12)], mat=k.velo('#a94fbe', .84, .12, ('#f1dcff', 4.6)), r=1.15, smerlo=.34)
    k.piastra([(-6, 6), (1, 9.4), (4.6, 4.4), (-1.6, 1.6)], .2, .7, m.latta, .25)
    for x, y in ((3.6, -4.4), (8.4, 3.0), (-4.6, -6.6)):
        k.palla(x, y, .4, 1.05, m.acido, (1, 1, .35))


@soggetto('maw_sac', M_, 17, 17, pxu=4, detriti=False)
def maw_sac(k):
    m = Mut(k)
    k.anello(0, 0, 0, 5.4, 1.5, m.viola)
    k.palla(0, 0, .2, 5.2, k.pelle('#b9d93c', '#5b7a14', vene=('#eaffa0', 3.0, 1.6), bordo='#f6ff9e', umido=.9), (1, 1, .8))
    for i in range(3):
        a = np.radians(i * 120 + 40)
        k.palla(np.cos(a) * 2.4, np.sin(a) * 2.4, 3.6, 1.15, m.acido)


@soggetto('maw', M_, 56, 80, pxu=4, virate=VIR,
          rig=coppia('maw_wing', 9.0, 2.0, angolo=2, z=1, moto='batte', ritmo=.9, ampiezza=.3, sotto=True, scala=1.15)
          + [dict(sprite='maw_sac', x=-7.4, y=3.4, z=9, moto='pulsa', ritmo=.8, ampiezza=.12),
             dict(sprite='maw_sac', x=7.8, y=6.4, z=9, moto='pulsa', ritmo=.8, fase=.35, ampiezza=.12, scala=.9),
             dict(sprite='maw_sac', x=-.6, y=14.4, z=8, moto='pulsa', ritmo=.8, fase=.7, ampiezza=.14, scala=.74)])
def maw(k):
    """Bestia da assalto: tutta bocca, con le sacche di spore sulla schiena."""
    m = Mut(k)
    # corpo e coda
    k.carne([(0, 2, 0, 9.6, (1, 1.15, .7)), (0, -10, -1, 7.4), (0, -18, -1.6, 5.0), (8.4, 2, -1, 5.2)], m.viola, passo=.7, rilievo=1.0, scala=4, spec=True)
    k.tubo([(0, -19, -1), (1.8, -27, -1), (-1.6, -33, -1), (.6, -37, -1)], [3.6, 2.2, 1.2, .3], m.viola_liscio)
    k.piastra([(0, -30), (7.8, -37.6), (2.2, -35.4), (.4, -39), (-2.2, -35.4), (-7.8, -37.6)], -1.4, -.6, m.membrana_v, .1, gonfio=-.7)
    for y in (-12, -18, -24):
        k.spina(0, y, 4.0 + (y + 12) * .25, 6.0, 1.7, m.osso, (0, -1, .45))
    # la bocca: gola accesa fra due mandibole
    k.palla(0, 17, -1.6, 1.0, m.buio, (9.6, 14, 2.4))
    k.palla(0, 16.0, .2, 1.0, m.gola, (4.4, 7.0, 1.6))
    k.palla(0, 14.4, 1.6, 1.0, m.acido, (2.0, 3.2, 1.0))
    for y in (19.4, 23.0):
        k.tubo([(-4.6, y + 1.6, 1.2), (0, y, 1.8), (4.6, y + 1.6, 1.2)], [.5, .65, .5], m.viola_liscio)
    k.tubo([(7.6, 7.5, .5), (13.4, 16, 1.2), (12.2, 26.0, 1.4), (6.8, 33.0, 1.2), (2.2, 35.2, .8)], [5.0, 4.4, 3.2, 2.0, .7], m.bile, spec=True)
    for x, y, l, dx, dy in ((9.6, 13.0, 5.0, -1, .15), (9.8, 18.2, 6.2, -1, 0), (8.6, 23.4, 5.4, -1, -.1), (6.4, 28.4, 4.4, -1, -.35), (3.4, 33.0, 3.8, -.35, -1)):
        k.spina(x, y, 2.6, l, 1.35, m.osso, (dx, dy, .1), spec=True)
    for x, y, dx, dy in ((13.6, 15.0, 1, .2), (13.6, 22.4, 1, .45), (10.0, 30.4, .8, .7)):
        k.spina(x, y, 2.0, 5.0, 1.5, m.osso, (dx, dy, .1), spec=True)
    # testa: elmo di lamiera e tre paia d'occhi
    k.piastra([(-8.4, 7.4), (-4.6, 10.6), (0, 8.2), (4.6, 10.6), (8.4, 7.4), (6.0, .4), (0, -1.6), (-6.0, .4)], 6.0, 7.8, m.latta_scura, .8)
    occhio(k, m, 6.4, 9.6, 6.4, 2.2, spec=True)
    occhio(k, m, 10.6, 11.6, 4.8, 1.2, spec=True)
    occhio(k, m, 12.6, 19.6, 5.0, 1.0, spec=True)


# ---------- fiore carnivoro ----------
@soggetto('bloom_petals', M_, 34, 34, pxu=5, detriti=False)
def bloom_petals(k):
    m = Mut(k)
    carne = k.pelle('#c04f9a', '#5a1c58', macchie='#ef9ac0', bordo='#ffd0ee', seme=8)
    chiaro = k.pelle('#d670ae', '#7a2a6e', bordo='#ffd8f0', seme=9)
    for i in range(6):
        a = np.radians(i * 60 + 90)

        def p(r, t, z):
            return (r * np.cos(a) - t * np.sin(a), r * np.sin(a) + t * np.cos(a), z)
        pts = [p(r, t, 0)[:2] for r, t in ((4, -2.4), (9, -5.6), (13.4, -4.4), (15.6, 0), (13.4, 4.4), (9, 5.6), (4, 2.4))]
        k.piastra(pts, -.9 + (i % 2) * .25, .2 + (i % 2) * .25, carne if i % 2 else chiaro, .4)
        k.tubo([p(4, 0, .8), p(10, .4, 1.4), p(14.8, 0, .8)], [.9, .6, .15], m.osso)
        for q in (-1, 1):
            k.spina(*p(11.8, q * 4.7, .2), 2.2, .7, m.osso, (p(1, q * .9, 0)[0], p(1, q * .9, 0)[1], .1))
        k.palla(*p(8.4, 2.6, .8), .8, m.acido)
        k.palla(*p(11, -1.8, .8), .6, m.acido)


@soggetto('bloom_head', M_, 18, 24, pxu=5, detriti=False)
def bloom_head(k):
    """Bulbo che sputa acido: la bocca guarda verso +y."""
    m = Mut(k)
    k.palla(0, -1, 1, 1.0, m.bile, (5.4, 6.0, 4.6))
    for q in (-1, 1):
        k.tubo([(q * 4.4, -2.0, 2.6), (q * 5.4, 3.4, 3.4), (q * 2.6, 8.4, 3.0)], [1.7, 1.45, .7], m.bile)
    k.tubo([(0, -6.0, 3.6), (0, -.6, 6.0), (0, 3.6, 4.8)], [.8, 1.0, .4], m.viola_liscio)
    k.palla(0, 6.0, 2.0, 1.0, m.buio, (3.3, 3.3, 2.0))
    k.palla(0, 6.2, 3.0, 2.0, m.acido)
    for x, y, dx, dy in ((2.9, 7.0, -.8, .55), (3.4, 4.6, -1, .15), (1.9, 9.0, -.35, 1)):
        k.spina(x, y, 3.6, 2.6, .7, m.osso, (dx, dy, .1), spec=True)
    occhio(k, m, 3.3, .4, 4.8, .95, spec=True)


@soggetto('bloom', M_, 38, 38, pxu=5, relitto=True,
          rig=[dict(sprite='bloom_petals', x=0, y=0, moto='pulsa', ritmo=.7, ampiezza=.07),
               dict(sprite='bloom_head', x=0, y=0, z=6, moto='mira')])
def bloom(k):
    """Pianta carnivora radicata in un rottame: la torretta del terreno."""
    m = Mut(k)
    for i, (l, piega) in enumerate(((17, 3), (15, -3), (17.6, 2), (14.6, -2), (17, 3.4), (15.6, -3))):
        a = np.radians(i * 60 + 62)

        def p(r, t, z):
            return (r * np.cos(a) - t * np.sin(a), r * np.sin(a) + t * np.cos(a), z)
        k.tubo([p(4, 0, -1), p(l * .6, piega, -1), p(l, -piega * .4, -1.6)], [2.6, 1.5, .25], m.bile_liscia)
        k.spina(*p(l * .6, piega, -.4), 2.6, .8, m.osso, p(.4, 1 if piega > 0 else -1, .2))
    k.piastra([(-13, -2), (-6, -10), (-2, -7), (-5, 1)], -2, -1.2, m.latta_scura, .3)
    k.piastra([(5, 6), (13.4, 3), (12, -2), (6, -1)], -2, -1.2, m.ruggine, .3)
    k.anello(0, 0, 0, 7.2, 2.2, m.viola)
    k.palla(0, 0, -1, 6.5, m.viola, (1, 1, .4))
    for i in range(8):
        a = np.radians(i * 45 + 20)
        k.spina(np.cos(a) * 7.6, np.sin(a) * 7.6, 1.4, 2.8, .9, m.osso, (np.cos(a), np.sin(a), .3))


# ====================================================================== boss
# Si disegnano come si vedono: il muso e' verso -y del kit, e il gioco conta y verso il basso (y gioco = -y kit).
def _ventose(k, m, punti, r):
    """Ventose: anello d'osso col fondo scuro."""
    for x, y, z, q in punti:
        k.anello(x, y, z, r * q, r * q * .42, m.osso)
        k.palla(x, y, z - .4, r * q * .7, m.viola_liscio, (1, 1, .5))


def _squarcio(k, m, pts, r=.9):
    """Crepa accesa che corre sulla pelle."""
    k.tubo(pts, [r * .25] + [r] * (len(pts) - 2) + [r * .25], m.acido, morbido=False)


def _lamiera(k, m, pts, z0, z1, mat=None, chiodi=True):
    """Lastra di nave con i bulloni ai vertici."""
    k.piastra(pts, z0, z1, mat or m.latta, .5)
    if chiodi:
        cx, cy = np.mean([p[0] for p in pts]), np.mean([p[1] for p in pts])
        for x, y in pts:
            k.palla(x + (cx - x) * .18, y + (cy - y) * .18, z1, .75, m.ferro)


# ---------- l'atollo che cammina ----------
class Atollo(Mut):
    """Magnatoll ha i suoi colori: pelle d'abisso, corallo e sabbia. Di mutante conserva la luce verde acida."""

    def __init__(s, k, seme=1):
        super().__init__(k, seme)
        s.mare = k.pelle('#2f8a92', '#0c2c3a', macchie='#1c5a70', scaglie=6.0, grana=3.0, scala=15, bordo='#9ff5ec', seme=seme + 20)
        s.mare_liscio = k.pelle('#3b97a0', '#123a48', macchie='#8fd6bd', bordo='#b4fff2', seme=seme + 21)
        s.ventre = k.pelle('#e3c79a', '#8a5a4a', macchie='#d98f74', grana=1.8, bordo='#fff2d0', seme=seme + 22)
        s.velo_mare = k.velo('#f0784a', .82, .10, ('#ffe0b0', 5.0))
        s.roccia = k.pelle('#77705f', '#35302a', macchie='#5d6a50', grana=2.6, scala=6, umido=.1, seme=seme + 23)
        s.sabbia = k.pelle('#efd9a4', '#c9a56c', grana=1.0, scala=9, umido=.05, seme=seme + 24)
        s.corallo = k.pelle('#f0603a', '#9c2c22', grana=1.2, umido=.3, bordo='#ffc2a0', seme=seme + 25)
        s.rosa = k.pelle('#f08cb4', '#a8486e', grana=1.2, umido=.3, bordo='#ffe0ee', seme=seme + 26)
        s.giallo = k.pelle('#f4bf45', '#a86c1c', grana=1.2, umido=.3, bordo='#fff0b0', seme=seme + 27)
        s.palma = k.pelle('#58b03c', '#1d5524', grana=1.0, umido=.3, bordo='#d6ff8a', seme=seme + 28)
        s.tronco = k.pelle('#a07a4c', '#5a3e22', grana=.8, umido=.1, seme=seme + 29)
        s.ambra = k.acceso('#ff9a14', 1.25, '#fff0a0')


def _corallo(k, mat, x, y, z, alto, giro, r=1.5):
    """Un ramo di corallo: tre bracci che si aprono."""
    for a, l in ((-38, .8), (4, 1.0), (44, .75)):
        t = np.radians(giro + a)
        c, s = np.cos(t), np.sin(t)
        meta, cima = alto * l * .55, alto * l
        k.tubo([(x, y, z), (x + c * meta, y + s * meta, z + 3), (x + c * cima, y + s * cima, z + 5)], [r, r * .8, r * .6], mat)
        k.palla(x + c * cima, y + s * cima, z + 5, r * .8, mat)


def _palma(k, m, x, y, z, r, giro):
    """Palma vista dall'alto: tronco piegato e otto foglie."""
    a = np.radians(giro)
    tx, ty = x + np.cos(a) * r * .5, y + np.sin(a) * r * .5
    k.tubo([(x, y, z), ((x + tx) / 2, (y + ty) / 2, z + 6), (tx, ty, z + 12)], [1.5, 1.2, 1.0], m.tronco)
    for i in range(8):
        t = np.radians(giro + i * 45 + (i % 3) * 7)
        c, s = np.cos(t), np.sin(t)
        l = r * (1.0 if i % 2 else .84)
        k.piastra([(tx + c * p * l - s * q * l, ty + s * p * l + c * q * l) for p, q in ((0, .03), (.3, .15), (.66, .13), (1, 0), (.66, -.13), (.3, -.15), (0, -.03))],
                  z + 12 + (i % 2) * .8, z + 12.6 + (i % 2) * .8, m.palma, .15)
    k.palla(tx, ty, z + 13, r * .14, m.tronco)


def _scudo(k, m, x0, x1, largo, z, alto, mat):
    """Placca a goccia bombata, punta verso +x, con la costa chiara in mezzo."""
    l = x1 - x0
    pts = [(x0 + l * u, v * largo) for u, v in ((0, -.62), (.3, -1.0), (.68, -.66), (1, 0), (.68, .66), (.3, 1.0), (0, .62), (.14, 0))]
    k.piastra(pts, z, z + alto, mat, 1.2, gonfio=1.0)
    k.tubo([(x0 + l * .2, 0, z + alto + 1.6), (x0 + l * .6, 0, z + alto + 2.2), (x1 - l * .06, 0, z + alto * .5)], [1.3, 1.1, .2], m.mare_liscio)


@soggetto('magnatoll_arm', M_, 36, 48, pxu=4, verso=1, detriti=False, voce=dict(anello=10.5, gomito='magnatoll_elbow'))
def magnatoll_arm(k):
    """Un anello del braccio (spalla a sinistra): il gioco ne infila tanti, sovrapposti, lungo la curva."""
    m = Atollo(k, seme=3)
    k.carne([(-4, 0, -2, 14.5, (1, 1, .72)), (4, 0, -2, 13.5, (1, 1, .72))], m.mare, passo=.8, rilievo=1.0, scala=6)
    _scudo(k, m, -11, 13, 11.5, 6.5, 3.0, m.mare)
    for v in (-1, 1):
        # fascio di muscolo lungo il fianco e, sotto, il ventre chiaro che fa capire che il braccio e' tondo
        k.tubo([(-10, 10.5 * v, 1), (0, 12.6 * v, 2.5), (10, 10 * v, 1)], [1.4, 3.6, 1.0], m.mare_liscio)
        k.spina(-3, 12.5 * v, 1, 6.0, 2.2, m.osso, (-.7, v, .1))
    _cirripedi(k, m, [(-7, 4, 10.5, 1.6)])


@soggetto('magnatoll_elbow', M_, 48, 50, pxu=4, verso=1, detriti=False)
def magnatoll_elbow(k):
    """Il gomito: un nodo di roccia e muscolo con lo sperone all'indietro."""
    m = Atollo(k, seme=5)
    k.carne([(0, 0, -1, 14, (1.05, 1.0, .8))], m.mare, passo=.8, rilievo=1.4, scala=5)
    for x, y, r in ((0, 0, 8.2), (-5, 4, 4.8), (4, -5, 4.4), (5, 4, 3.6)):
        k.bozzi(k.palla(x, y, 8, r, m.roccia, (1, 1, .7), seg=24)[0], 1.2, 2.6)
    _squarcio(k, m, [(-6, -4, 13), (-1, 1, 15), (6, 2, 12)], .9)
    for v in (-1, 1):
        k.spina(-6, 9 * v, 6, 14, 3.8, m.osso, (-.6, .75 * v, .2))
        k.spina(5, 10 * v, 4, 8, 2.6, m.osso, (.2, v, .2))
    _corallo(k, m.corallo, -9, 2, 8, 9, 172, 1.3)


@soggetto('magnatoll_hand', M_, 78, 84, pxu=4, verso=1, perno=(0, 26), detriti=False, relitto=True)
def magnatoll_hand(k):
    """La mano palmata, la parte da colpire: polso in basso (y -26), dita verso +y, tre falangi e artiglio per dito."""
    m = Atollo(k, seme=7)
    # (nocca, mezzo, punta, grosso)
    dita = [((-10, -4), (-21, 3), (-27, 11), 4.2), ((-8, 2), (-13, 16), (-14, 27), 4.6), ((0, 4), (1, 19), (0, 31), 5.0),
            ((8, 2), (14, 16), (15, 27), 4.6), ((10, -4), (22, 3), (28, 11), 4.2)]
    # membrana fra le dita, a smerlo, con le stecche
    pts = [(-8, -14)]
    for i, (_a, _b, (cx, cy), _g) in enumerate(dita):
        pts.append((cx, cy))
        if i < 4:
            nx, ny = dita[i + 1][2]
            pts.append(((cx + nx) * .34, (cy + ny) * .34))
    k.piastra(pts + [(8, -14)], -3, -1.6, m.velo_mare, .2, gonfio=-.6)
    for _a, _b, (cx, cy), _g in dita:
        for d in (-5, 5):
            k.tubo([(0, -8, -1), (cx * .55 + d * .6, cy * .55, -.6), (cx * .82 + d * .3, cy * .82, -1)], [.9, .6, .2], m.corallo)
    for i, (a, b, c, g) in enumerate(dita):
        z = 3 + (2 - abs(i - 2))
        k.tubo([(a[0] * .4, -9, z - 1), (a[0], a[1], z + 2), (b[0], b[1], z + 3), (c[0], c[1], z)],
               [g * 1.15, g, g * .8, g * .52], m.mare)
        for (x, y), r, su in ((a, g * 1.22, 2), (b, g * .98, 3)):      # nocche gonfie con la placca sopra
            k.palla(x, y, z + su, r, m.mare_liscio, (1, 1, .85))
            k.palla(x, y, z + su + r * .62, r * .55, m.roccia, (1.1, .9, .6))
        dx, dy = c[0] - b[0], c[1] - b[1]
        n = np.hypot(dx, dy)
        dx, dy = dx / n, dy / n
        k.anello(c[0], c[1], z + .5, g * .55, g * .22, m.ventre)
        # artiglio a uncino, in tre punti
        k.tubo([(c[0], c[1], z + .5), (c[0] + dx * 5, c[1] + dy * 5, z + 2), (c[0] + dx * 9 - dy * 2.2 * np.sign(c[0] or 1) * -1, c[1] + dy * 9, z - 1)],
               [g * .56, g * .36, .15], m.osso)
    # dorso: placche, gemma nel collare, polso corazzato
    k.carne([(0, -8, 0, 13.5, (1.15, .95, .62)), (0, -19, -1, 9.5, (1, 1, .7))], m.mare, passo=.8, rilievo=1.2, scala=6)
    for x, y, r, a in ((-10, -7, 6.4, 150), (10, -7, 6.4, 30), (0, 2, 6.0, 90)):
        t = np.radians(a)
        c, s = np.cos(t), np.sin(t)
        k.piastra([(x + c * u * r - s * v * r, y + s * u * r + c * v * r) for u, v in ((-.8, -.8), (.2, -.9), (1.2, 0), (.2, .9), (-.8, .8))],
                  5, 8, m.mare, 1.4, gonfio=1.0)
    k.anello(0, -8, 10, 7.2, 2.2, m.ventre)
    for a in range(0, 360, 45):
        t = np.radians(a)
        k.palla(np.cos(t) * 7.2, -8 + np.sin(t) * 7.2, 12, 1.1, m.roccia)
    k.palla(0, -8, 9, 5.8, m.acido, (1, 1, .7))
    k.palla(0, -8, 12.6, 2.4, k.lucido('#123018', .05), (.5, 1.35, .5))      # la pupilla: la mano guarda
    for y, r in ((-18, 10.4), (-24, 9.2)):
        k.tubo([(-r, y + 2.5, 2), (-r * .5, y - 1, 7.5), (0, y - 2.2, 8.8), (r * .5, y - 1, 7.5), (r, y + 2.5, 2)], [1.2, 2.3, 2.5, 2.3, 1.2], m.mare_liscio)
    for v in (-1, 1):
        k.spina(9 * v, -18, 4, 9, 2.8, m.osso, (v, -.6, .2))
    _cirripedi(k, m, [(-6, -16, 9, 2.0), (6, -20, 8, 1.6)])
    _corallo(k, m.corallo, 10, -14, 6, 8, 10, 1.2)


@soggetto('magnatoll_lure', M_, 50, 92, pxu=3, verso=1, perno=(-14, -32), detriti=False, relitto=True)
def magnatoll_lure(k):
    """La lanterna che pende dalla fronte: attacco in alto a sinistra, sfera in basso."""
    m = Atollo(k, seme=9)
    k.tubo([(-14, 32, 2), (-3, 27, 8), (9, 14, 12), (11, -4, 12), (7, -12, 11)], [4.2, 3.2, 2.4, 1.8, 2.4], m.mare_liscio)
    for x, y in ((-6, 29), (5, 20), (10.6, 8)):
        k.anello(x, y, 9, 3.0, .9, m.ventre)
    k.palla(6, -21, 10, 11.4, k.velo('#d8ff9a', .5, .35))
    k.palla(6, -21, 10, 7.6, k.acceso('#5dff1e', 1.5, '#fbffd8'))
    for a in range(0, 360, 60):
        t = np.radians(a + 15)
        k.tubo([(6 + np.cos(t) * 4, -21 + np.sin(t) * 4, 20), (6 + np.cos(t) * 10, -21 + np.sin(t) * 10, 15), (6 + np.cos(t) * 12, -21 + np.sin(t) * 12, 9)], [.5, 1.1, .8], m.mare_liscio)
    for x, l in ((-1, 9), (6, 12), (13, 8)):
        k.tubo([(x, -31, 8), (x + 1.5, -31 - l * .5, 7), (x - .5, -31 - l, 6)], [1.2, .8, .2], m.corallo)


@soggetto('magnatoll_volcano', M_, 54, 54, pxu=4, verso=1, detriti=False, relitto=True)
def magnatoll_volcano(k):
    """Il vulcano che cresce nella laguna: cono di roccia a gradoni, colate e cratere acceso. E' una parte che si rompe."""
    m = Atollo(k, seme=13)
    q = np.random.default_rng(17)
    for raggio, z0, z1 in ((20, 0, 8), (16, 8, 15), (12, 15, 21), (9, 21, 26)):
        orlo = q.uniform(.86, 1.14, 18)
        k.piastra([(np.cos(t) * raggio * o, np.sin(t) * raggio * o) for t, o in zip(np.linspace(0, 2 * np.pi, 18, endpoint=False), orlo)],
                  z0, z1, m.roccia, 1.6, alto=.82)
    k.anello(0, 0, 27, 6.6, 2.6, m.roccia)
    k.palla(0, 0, 25.5, 5.6, m.acido, (1, 1, .45))
    for a, l in ((20, 1.0), (105, .8), (170, .95), (235, .7), (315, .9)):
        t = np.radians(a)
        c, d = np.cos(t), np.sin(t)
        k.tubo([(c * 6, d * 6, 28), (c * 11 - d * 2, d * 11 + c * 2, 22), (c * 15, d * 15, 16), (c * 21 * l + d * 2, d * 21 * l - c * 2, 8)], [2.2, 1.9, 1.4, .4], m.acido)
        b = t + .55
        k.spina(np.cos(b) * 14, np.sin(b) * 14, 10, 11, 3.4, m.roccia, (np.cos(b) * .5, np.sin(b) * .5, .8))
    for a, mat in ((60, m.corallo), (205, m.rosa), (280, m.giallo)):
        t = np.radians(a)
        _corallo(k, mat, np.cos(t) * 18, np.sin(t) * 18, 5, 7, a, 1.2)


@soggetto('magnatoll', M_, 226, 244, pxu=3, verso=1, detriti=False,
          voce=dict(parti=[[42, 75, 14]], nucleo=[0, 72, 20]),
          rig=[dict(sprite='glow_green', x=0, y=-44, z=6, scala=3.0, moto='pulsa', ritmo=.32, ampiezza=.10, somma=True),
               dict(sprite='glow_green', x=0, y=72, z=6, scala=3.0, moto='pulsa', ritmo=.7, ampiezza=.14, somma=True),
               dict(sprite='magnatoll_lure', x=22, y=22, z=14, moto='ondeggia', ritmo=.22, ampiezza=5, parte=4, morto='magnatoll_lure_dead'),
               dict(sprite='magnatoll_volcano', x=0, y=-50, z=34, parte=5, morto='magnatoll_volcano_dead')])
def magnatoll(k):
    """Una bestia d'abisso che porta un atollo sulla schiena: l'isola che dormiva li' da sempre era lei. Quattro braccia palmate,
    fauci larghe da pescatrice, una lanterna sulla fronte. Niente dinosauri in piedi e niente creste a foglia: deve essere solo nostra."""
    m = Atollo(k, seme=2)
    # corpo: groppa larga, collo, spalle davanti e dietro
    k.carne([(0, 44, -10, 74, (1.12, .98, .42)), (0, 0, -8, 66, (1.1, .8, .42)), (0, -34, -4, 46, (1.15, .8, .5)),
             (66, -2, -8, 26, (1.1, 1, .6)), (62, 54, -10, 22, (1.1, 1, .6))], m.mare, passo=2.0, rilievo=4.0, scala=14, spec=True)
    # placche sui fianchi e corallo che cresce fra una e l'altra
    for x, y, r, a in ((84, 22, 13, 0), (80, 44, 12, 14), (70, 76, 13, 34), (50, 98, 12, 58), (20, 109, 11, 78), (78, -22, 11, -24)):
        t = np.radians(a)
        c, d = np.cos(t), np.sin(t)
        # placca a scudo, larga verso l'isola e a punta verso fuori
        k.piastra([(x + c * u * r - d * v * r, y + d * u * r + c * v * r) for u, v in ((-1.0, -.7), (-.2, -.95), (.7, -.5), (1.25, 0), (.7, .5), (-.2, .95), (-1.0, .7))],
                  -4, 7, m.mare, 2.6, spec=True, alto=.72)
        k.spina(x + c * r * .3, y + d * r * .3, 6, r * 1.05, 3.6, m.osso, (c, d, .2), spec=True)
    # l'atollo: scogliera, sabbia, laguna che brilla
    def bordo(rx, ry, ampio, seme, n=46):
        q = np.random.default_rng(seme)
        f = q.uniform(0, 6.28, 5)
        return [(np.cos(t) * rx * (1 + ampio * sum(np.sin(t * (j + 2) + f[j]) / (j + 1.4) for j in range(5))),
                 44 + np.sin(t) * ry * (1 + ampio * sum(np.sin(t * (j + 2) + f[j]) / (j + 1.4) for j in range(5)))) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)]
    k.piastra(bordo(70, 57, .11, 3), 8, 24, m.roccia, 2.4, alto=.95)
    k.piastra(bordo(62, 49, .11, 3), 23, 27, m.sabbia, 1.8, alto=.96)
    k.piastra(bordo(41, 27, .17, 8), 26.4, 27.4, k.lucido('#1d9c98', .1, bordo='#8ff0e0'), .3)
    k.piastra(bordo(31, 19, .19, 8), 27.2, 27.9, k.lucido('#0d6470', .1), .3)
    k.piastra(bordo(20, 11, .22, 8), 27.8, 28.4, k.acceso('#1fae4a', .55, '#7dff6a'), .3)
    k.piastra(bordo(10, 5, .24, 5), 28.3, 28.8, k.acceso('#8dff34', 1.0, '#f4ffc0'), .3)
    # boscaglia
    q = np.random.default_rng(11)
    for cx, cy, n, largo in ((-44, 70, 9, 11), (38, 80, 8, 10), (50, 48, 8, 9), (-56, 46, 6, 7), (6, 87, 6, 9)):
        for _i in range(n):
            x, y, g = cx + q.normal(0, largo * .5), cy + q.normal(0, largo * .5), q.uniform(3.2, 5.6)
            k.bozzi(k.palla(x, y, 27, g, m.palma, (1, 1, .8), seg=20)[0], 1.8, 1.6)
    # crepe accese che dalla laguna scendono fino alla pelle
    for pts in ([(24, 24, 28), (34, 16, 28), (38, 4, 27), (50, -4, 22), (56, -16, 16)], [(-26, 26, 28), (-32, 14, 28), (-42, 8, 27), (-46, -6, 22)],
                [(-30, 60, 28), (-42, 66, 28), (-48, 78, 26), (-60, 82, 18)], [(18, 70, 28), (22, 82, 28), (18, 94, 26), (26, 104, 14)]):
        _squarcio(k, m, pts, 1.6)
    # corallo tutto intorno
    colori = (m.corallo, m.rosa, m.giallo)
    q = np.random.default_rng(4)
    for i, a in enumerate(range(4, 364, 17)):
        t = np.radians(a)
        x, y = np.cos(t) * (66 + q.uniform(-3, 5)), 44 + np.sin(t) * (54 + q.uniform(-3, 5))
        mat = colori[i % 3]
        if i % 4 == 0:
            k.bozzi(k.palla(x, y, 22, q.uniform(6, 8.5), mat, (1, 1, .7))[0], 1.6, 2.0)
        elif i % 4 == 2:
            for d in range(3):
                k.cil((x + d * 3.4 - 3, y + (d % 2) * 4, 18), (x + d * 3.4 - 3, y + (d % 2) * 4, 27 + d), 2.4, mat, r2=2.9, lati=14)
                k.palla(x + d * 3.4 - 3, y + (d % 2) * 4, 27 + d, 1.7, m.buio, (1, 1, .4))
        else:
            _corallo(k, mat, x, y, 21, q.uniform(9, 13), a, 1.9)
    for x, y, r, g in ((-40, 78, 15, 200), (-28, 86, 12, 120), (44, 68, 14, 30), (47, 26, 13, 330), (-50, 34, 12, 170)):
        _palma(k, m, x, y, 26, r, g)
    # un mercantile infilato nella scogliera e un caccia caduto sulla spiaggia
    fuori = [k.piastra([(-9, -30), (0, -40), (9, -30), (10, 8), (7, 22), (2, 16), (-3, 25), (-10, 14)], 16, 31, m.ruggine, 1.2)[0],
             k.piastra([(-6.6, -26), (0, -34), (6.6, -26), (7.6, 6), (-7.6, 6)], 31, 32, k.vernice('#8a7a5e', usura=.9, sporco=.8, seme=40), .3)[0],
             k.scatola(0, -6, 35, 12, 11, 7, m.latta, 1.0)[0], k.cil((0, 3, 32), (0, 3, 44), 3.4, m.corallo, r2=3.0)[0],
             k.cil((0, 3, 44), (0, 3, 44.4), 2.4, m.buio)[0], k.scatola(0, -20, 32.6, 8, 8, 2, m.buio, .4)[0]]
    k.ruota_pezzi(fuori, (0, 0, 0), 62)
    for o in fuori:
        o.location.x -= 34
        o.location.y += 12
    aereo = [k.scatola(0, 0, 30, 3.4, 20, 3, m.latta, 1.2)[0], k.scatola(0, 3, 30, 25, 5.4, 1.2, m.latta, .5)[0], k.scatola(0, -9, 30, 9, 3, 1, m.latta, .4)[0]]
    k.ruota_pezzi(aereo, (0, 0, 0), -34)
    for o in aereo:
        o.location.x += 26
        o.location.y += 82
    # testa larga e bassa
    k.carne([(0, -52, 4, 36, (1.35, .75, .5)), (30, -56, 4, 22, (1.1, 1, .6)), (0, -36, 6, 34, (1.2, .8, .5))], m.mare, passo=1.5, rilievo=2.4, scala=9, spec=True)
    # la bocca: mascella di sotto, gola accesa, mascella di sopra
    def arco(rx, ry, cy, z, n=17, da=200, a=340):
        return [(np.cos(np.radians(t)) * rx, cy + np.sin(np.radians(t)) * ry, z) for t in np.linspace(da, a, n)]
    k.piastra([(x, y) for x, y, _ in arco(50, 50, -60, 0, 25, 180, 360)], -6, 4, m.mare_liscio, 3.0)
    k.piastra([(x, y) for x, y, _ in arco(43, 42, -60, 0, 25, 180, 360)], 3, 6, m.ventre, 1.2)
    k.piastra([(x, y) for x, y, _ in arco(37, 35, -60, 0, 25, 180, 360)], 5, 7, m.buio, .4)
    k.palla(0, -72, 3, 17, k.acceso('#35d41a', .95, '#eaff8c'), (1.25, .95, .5))
    k.palla(0, -72, 8, 8.4, k.acceso('#9bff34', 1.2, '#fdffd8'), (1.2, 1, .6))
    k.tubo([(-52, -60, 8), (-44, -86, 8), (-24, -104, 8), (0, -110, 8), (24, -104, 8), (44, -86, 8), (52, -60, 8)], [5, 5.4, 5, 4.6, 5, 5.4, 5], m.mare)
    k.tubo([(-56, -52, 5), (-34, -58, 18), (-14, -54, 20), (0, -57, 21), (14, -54, 20), (34, -58, 18), (56, -52, 5)], [3, 7, 7, 6, 7, 7, 3], m.mare)
    for i, (x, y, z) in enumerate(arco(42, 41, -61, 9, 13, 196, 344)):
        k.spina(x, y, z, 15 if i % 2 else 10, 2.5, k.lucido('#f3f0da', .15, bordo='#ffffff'), (-x * .5, -(y + 66) * .8, .5))
    for i, x in enumerate(np.linspace(-43, 43, 12)):
        k.spina(x, -60 - abs(np.sin(i * 1.3)) * 2, 17, 17 if i % 2 else 11, 2.7, k.lucido('#f3f0da', .15, bordo='#ffffff'), (-x * .006, -1, -.1))
    # occhi: due grandi e due piccoli, d'ambra
    for x, y, r in ((33, -42, 9.0), (49, -36, 5.4)):
        k.anello(x, y, 19, r * 1.05, r * .34, m.mare_liscio, spec=True)
        k.palla(x, y, 17, r, m.ambra, (1, 1, .7), spec=True)
        k.palla(x, y - r * .2, 17 + r * .56, r * .3, m.buio, (2.0, .8, .6), spec=True)
    k.tubo([(18, -40, 22), (32, -30, 25), (50, -26, 21), (60, -32, 14)], [3.0, 5.0, 4.4, 1.6], m.mare, spec=True)
    # sopracciglia di corallo e barbigli
    for x, y, g, c in ((26, -28, 80, 0), (40, -24, 60, 1), (54, -24, 30, 2)):
        for s in (1, -1):
            _corallo(k, colori[c], s * x, y, 24, 13, g if s > 0 else 180 - g, 2.0)
    for x, y, dx in ((40, -92, 12), (22, -106, 6)):
        k.tubo([(x, y, 2), (x + dx * .7, y - 10, 1), (x + dx, y - 6, 0)], [2.2, 1.4, .3], m.corallo, spec=True)
    # narici, cicatrici, cirripedi
    k.palla(9, -46, 21, 2.4, m.buio, (1.5, .8, .5), spec=True)
    _squarcio(k, m, [(-14, -30, 24), (-20, -38, 24), (-16, -46, 23)], 1.2)
    _cirripedi(k, m, [(4, -34, 24, 3.2), (-3, -30, 24, 2.2), (10, -29, 24, 2.0), (-46, -50, 17, 2.4), (64, -8, 10, 3.4), (70, -2, 9, 2.4), (-66, -14, 10, 3.0), (-72, -6, 8, 2.0)])


# ---------- regina ----------
@soggetto('queen_wing', M_, 96, 42, pxu=3, verso=1, perno=(-38, 0), detriti=False)
def queen_wing(k):
    """Ala destra: radice a sinistra."""
    m = Mut(k, seme=5)
    fuori = [(-39, -2), (-24, 7), (-4, 14), (20, 18), (36, 15), (41, 7), (37, -1), (24, -8), (8, -10), (-4, -15), (-16, -10), (-28, -8)]
    k.piastra(fuori, -.3, 0, k.velo('#cf7ad8', .66, .18, ('#f6e6ff', 8.5)), .1, gonfio=-.7)
    k.piastra([(-26, -2), (-8, 3), (14, 7), (30, 6), (14, -2), (-6, -5)], 0, .15, k.velo('#c4e646', .42, .2), .1, gonfio=-.6)
    k.tubo([(-40, -1, .8), (-24, 7.6, 1.2), (-4, 14.6, 1.2), (20, 18.4, 1.0), (37, 15, .8), (41.6, 6.6, .6)], [3.4, 2.6, 2.0, 1.5, 1.0, .4], m.osso)
    for pts, r in (([(-38, -1, .8), (-10, 6, 1), (16, 9, .9), (38, 8, .6)], 1.7), ([(-38, -2, .8), (-12, -1, 1), (8, -3, .9), (26, -8, .5)], 1.5),
                   ([(-38, -3, .6), (-20, -7, .8), (-6, -12, .6), (-4, -15, .4)], 1.3), ([(-10, 6, .9), (6, 13, .8), (18, 17, .5)], .9)):
        k.tubo(pts, [r, r * .7, r * .45, r * .2][:len(pts)], m.viola_liscio)
    for x, y in ((41.6, 6.6), (24, -8), (-4, -15)):
        k.spina(x, y, .6, 4.4, 1.0, m.osso, (x + 30, y, 0))
    # la macchia accesa dell'ala: il punto da colpire
    k.anello(-15, 1.5, 1.4, 5.2, 1.2, m.bile_liscia)
    k.palla(-15, 1.5, .6, 4.6, m.acido, (1, 1, .4))
    k.piastra([(8, 0), (17, 2), (15, -5), (9, -5.6)], .4, 1.0, m.latta, .2)


@soggetto('queen_abdomen', M_, 70, 100, pxu=3, verso=1, perno=(0, 42), detriti=False)
def queen_abdomen(k):
    """L'addome, radice in basso (y -42) e pungiglione in alto."""
    m = Mut(k, seme=3)
    k.palla(0, -40, 0, 8, m.viola_liscio)
    fasce = ((-31, 17, 9, m.viola), (-20, 24, 10.5, m.bile), (-6, 28.5, 11.5, m.viola), (9, 27, 11, m.bile), (22, 21, 10, m.viola), (33, 13.5, 8, m.bile))
    for y, rx, ry, mat in fasce:
        k.palla(0, y, y * .03, 1.0, mat, (rx, ry, rx * .6))
    for y, rx, ry, mat in fasce[1:-1]:
        # finestre accese lungo ogni anello
        for q in (-1, 1):
            k.palla(q * rx * .66, y + 1.5, rx * .45, 3.6, m.acido, (1, 1.5, .55))
            k.spina(q * rx * .94, y, 3, 8, 2.4, m.osso, (q, .55, .1))
    for y, l in ((-20, 8), (-6, 10), (9, 10), (22, 9)):
        k.spina(0, y, 16, l, 2.8, m.osso, (0, 1, .5))
    k.cil((0, 38, 0), (0, 48.5, 0), 4.2, m.osso, r2=.15)
    k.tubo([(5, 36, 0), (9.4, 42, 0), (7, 47, 0)], [2.4, 1.6, .2], m.osso, spec=True)
    k.palla(0, 39.4, 4.6, 2.8, m.acido)
    _lamiera(k, m, [(-20, 4), (-8, 10), (-6, -2), (-17, -6)], 14, 16)
    _lamiera(k, m, [(7, -12), (19, -10), (16, -22), (8, -23)], 14, 15.8, m.ruggine)


@soggetto('queen_leg', M_, 56, 30, pxu=3, verso=1, perno=(-23, -4), detriti=False)
def queen_leg(k):
    m = Mut(k, seme=8)
    k.tubo([(-23, 4, 0), (-4, 11, 2)], [4.0, 3.0], m.viola, morbido=False)
    k.tubo([(-4, 11, 2), (14, 4, 1)], [3.0, 2.0], m.bile_liscia, morbido=False)
    k.tubo([(14, 4, 1), (22, -5, 0), (24.6, -12, -.5)], [2.0, 1.2, .2], m.osso)
    k.palla(-4, 11, 2.2, 3.4, m.osso)
    k.palla(14, 4, 1.2, 2.4, m.osso)
    for x, y in ((4, 8), (9, 6)):
        k.spina(x, y, 2, 4.4, 1.0, m.osso, (.4, 1, 0))


def _ali_regina():
    out = []
    for i, (x, y, ang, s, f) in enumerate(((-15, -9, -16, 1.0, 0), (15, -9, -16, 1.0, 0), (-14, 10, 30, .78, .25), (14, 10, 30, .78, .25))):
        sx = x < 0
        out.append(dict(sprite='queen_wing', x=x, y=y, angolo=ang, scala=s, z=5 if i < 2 else 3, moto='batte', ritmo=5.5, fase=f, ampiezza=.26, parte=i, specchio=sx))
    return out


@soggetto('queen_sac', M_, 44, 44, pxu=4, verso=1, detriti=False, relitto=True)
def queen_sac(k):
    """La sacca delle uova sul dorso: grappolo lucido con l'embrione acceso dentro, legato da filamenti."""
    m = Mut(k, seme=21)
    k.carne([(0, 0, -2, 13, (1.1, 1.15, .6))], m.viola, passo=.7, rilievo=1.4, scala=4)
    for x, y, r in ((0, 0, 8), (-10, 6, 5.6), (10, 5, 5.8), (-8, -9, 5.2), (9, -9, 5.4), (0, 12.6, 4.6), (0, -13.4, 4.4)):
        z = 8 if r > 6 else 5
        k.palla(x, y, z + r * .5, r * .5, k.acceso('#8dff34', .9, '#f4ffc0'), (1, 1.3, 1))
        k.palla(x, y, z + r * .2, r, k.velo('#d8ff9a', .38, .12))
        k.anello(x, y, z - 1.2, r * .95, .9, m.viola_liscio)
    for a in range(20, 380, 60):
        t = np.radians(a)
        c, s = np.cos(t), np.sin(t)
        k.tubo([(c * 8, s * 8, 12), (c * 15 - s * 3, s * 15 + c * 3, 8), (c * 20, s * 20, 1)], [1.6, 1.0, .3], m.bile_liscia)


@soggetto('queen', M_, 96, 150, pxu=3, verso=1, detriti=True,
          voce=dict(parti=[[-40, -14, 14], [40, -14, 14], [-34, 22, 13], [34, 22, 13]], nucleo=[0, 44, 17]),
          rig=[dict(sprite='queen_abdomen', x=0, y=-19, moto='ondeggia', ritmo=.45, ampiezza=7, sotto=True)]
          + coppia('queen_leg', 17, -4, angolo=-30, sfasa=.5, scala=.95, moto='ondeggia', ritmo=.8, ampiezza=8, sotto=True)
          + coppia('queen_leg', 17, 9, angolo=8, fase=.3, sfasa=.5, moto='ondeggia', ritmo=.8, ampiezza=8, sotto=True)
          + coppia('queen_leg', 13, 22, angolo=52, fase=.6, sfasa=.5, scala=.85, moto='ondeggia', ritmo=.8, ampiezza=8, sotto=True)
          + _ali_regina()
          + [dict(sprite='queen_sac', x=0, y=-45, z=30, parte=4, morto='queen_sac_dead')])
def queen(k):
    """La regina dell'alveare: testa incoronata e torace corazzato di rottami. Le ali sono le parti da abbattere."""
    m = Mut(k, seme=4)
    # torace e vita
    k.carne([(0, 4, 0, 18, (1.1, 1, .65)), (0, -12, 0, 13, (1.1, 1, .65)), (14, 6, -2, 9)], m.viola, passo=.9, rilievo=1.4, scala=6, spec=True)
    k.palla(0, 21, -1, 8.5, m.viola_liscio)
    # corazza: lamiere d'aereo sulle spalle
    _lamiera(k, m, [(4, 18), (17, 16), (26, 6), (20, -2), (8, 2)], 9, 12.6)
    _lamiera(k, m, [(-4, 18), (-16, 15), (-25, 8), (-18, -3), (-8, 1)], 9, 12.4, m.latta_scura)
    _lamiera(k, m, [(6, -4), (18, -8), (13, -19), (4, -17)], 9, 11.8, m.ruggine)
    _lamiera(k, m, [(-6, -4), (-19, -6), (-14, -18), (-4, -17)], 9, 11.6)
    k.anello(0, 3, 12, 8.4, 2.0, m.ferro)
    k.palla(0, 3, 11, 7.2, m.bile_liscia, (1, 1, .7))
    k.palla(0, 3, 15.4, 3.6, m.acido)
    # attacchi delle ali
    for x, y in ((16, 9), (16, -10)):
        k.palla(x, y, 6, 6.0, m.viola_liscio, spec=True)
        k.anello(x, y, 9.6, 3.8, 1.3, m.osso, spec=True)
        k.palla(x, y, 8.6, 2.8, m.acido, spec=True)
    for y, l in ((22, 9), (13, 10), (-8, 8)):
        k.spina(0, y, 11, l, 2.6, m.osso, (0, 1, .5))
    # collo e testa (il nucleo, y kit -44)
    k.tubo([(0, -15, 2), (0, -30, 3)], [8.4, 7.6], m.bile)
    k.anello(0, -27, 3, 9, 1.6, m.osso, asse='y')
    k.scafo([(-25, 5, 8, -5, 2.2), (-33, 15.5, 12, -7, 2.2), (-43, 17, 12.6, -7, 2.2), (-52, 11, 10, -5, 2.2), (-61, 4.4, 5, -3, 2.0)][::-1], m.bile)
    # occhi composti
    for q in (-1, 1):
        k.palla(q * 12.6, -43, 7.4, 1.0, m.buio, (7.2, 10.4, 5.4))
        k.palla(q * 13.0, -43.4, 8.8, 1.0, k.pelle('#6dff1e', '#1c7a06', scaglie=2.3, vene=None, luce=('#e6ff90', 1.6), bordo='#f4ffc0', umido=1), (5.8, 8.8, 5.6))
        k.palla(q * 11.2, -46, 14.0, 1.6, m.acido)
    k.palla(0, -43, 11.6, 1.0, m.viola_liscio, (5.0, 9, 3.4))
    k.palla(0, -47, 14.4, 3.0, m.acido)
    # corona d'osso
    for x, y, l, dx, dy in ((0, -33, 13, 0, 1), (7, -33, 14, .5, 1), (13, -35, 11, 1, .8)):
        k.spina(x, y, 12, l, 3.0, m.osso, (dx, dy, .35), spec=True)
    # mandibole e antenne
    k.tubo([(7, -56, 2), (13, -63, 2), (10, -70, 2), (3, -69, 2)], [4.0, 3.2, 2.0, .3], m.osso, spec=True)
    zanne(k, m, [(10, -61, 3, -1, -.1), (10, -66, 3, -.9, .2)], 4, 1.1, spec=True)
    k.tubo([(8, -53, 9), (21, -60, 12), (31, -62, 9), (35, -68, 6)], [1.6, 1.3, .9, .5], m.viola_liscio, spec=True)
    k.palla(35, -68, 6, 2.0, m.acido, spec=True)


# ---------- il re annegato ----------
def _cirripedi(k, m, punti):
    for x, y, z, r in punti:
        k.cil((x, y, z - 1), (x, y, z + r), r, m.osso, r2=r * .55, lati=10)
        k.palla(x, y, z + r, r * .4, m.buio, (1, 1, .4))


def _alga(k, m, punti, r=1.4):
    k.tubo(punti, [r * 1.2] + [r] * (len(punti) - 2) + [r * .2], k.pelle('#3f9a4a', '#123f22', bordo='#b6f27a', seme=11))


@soggetto('king_claw', M_, 60, 66, pxu=3, verso=1, perno=(0, 25), detriti=False)
def king_claw(k):
    """Chela gigante: polso in basso (y -25), pinze verso +y."""
    m = Mut(k, seme=9)
    k.tubo([(0, -31, -1), (0, -23, 0), (0, -16, 0)], [7.4, 8.6, 10], m.viola)
    k.anello(0, -23, 0, 8.8, 2.0, m.osso, asse='y')
    k.carne([(-2, -8, 0, 14, (1.1, 1, .6)), (4, 1, 0, 12, (1, 1, .6))], m.bile, passo=.8, rilievo=1.2, scala=5)
    # pinza fissa (esterna) e mobile
    k.tubo([(8, 0, 0), (19, 9, 0), (20, 21, 0), (13, 29, 0), (5, 31, 0)], [8.6, 7.4, 5.4, 3.0, .4], m.bile)
    k.tubo([(-8, 0, 1), (-17, 9, 1), (-16, 20, 1), (-7, 27, 1), (-1, 27.6, 1)], [6.4, 5.4, 3.8, 2.0, .3], m.viola)
    k.tubo([(20, 9, 6), (22, 20, 4.6), (14, 30, 3), (5, 31.4, 2)], [1.6, 2.0, 1.4, .3], m.osso)
    k.tubo([(-18, 9, 5), (-17.6, 20, 4), (-8, 27.6, 2.6), (-1, 28, 2)], [1.2, 1.6, 1.0, .2], m.osso)
    for x, y in ((12.6, 8), (13.6, 15), (11.6, 21.6), (7.6, 27)):
        k.spina(x, y, 3, 6.0, 1.7, m.osso, (-1, .1, .1))
    for x, y in ((-11, 8), (-11, 15), (-8, 21.6)):
        k.spina(x, y, 3, 5.0, 1.5, m.osso, (1, .15, .1))
    for x, y in ((12, -10), (16, -2), (-15, -8)):
        k.spina(x, y, 3, 7, 2.2, m.osso, (x, -4, .3))
    _lamiera(k, m, [(-12, -4), (0, 1), (6, -10), (-8, -16)], 8, 10.6, m.ruggine)
    k.anello(1, -1, 9.6, 4.8, 1.5, m.viola_liscio)
    k.palla(1, -1, 8.4, 4.2, m.acido, (1, 1, .7))
    _squarcio(k, m, [(6, 0, 8), (13, 7, 8), (15, 16, 6.4)], 1.0)
    _cirripedi(k, m, [(8, -16, 7, 2.2), (11.4, -12.6, 6.6, 1.4), (-13, 2, 7, 1.7)])


@soggetto('king_arm', M_, 32, 38, pxu=4, verso=1, detriti=False, voce=dict(anello=9.0, gomito='king_elbow'))
def king_arm(k):
    """Un anello del braccio corazzato (scafo a sinistra): il gioco ne infila tanti fino alla chela."""
    m = Mut(k, seme=10)
    k.carne([(-4, 0, -2, 9.5, (1, 1, .75)), (3, 0, -2, 9, (1, 1, .75))], m.viola, passo=.7, rilievo=1.0, scala=5)
    pts = [(-8, -7.6), (-1, -9.4), (5, -6.4), (10, 0), (5, 6.4), (-1, 9.4), (-8, 7.6), (-5, 0)]
    k.piastra(pts, 4, 7.4, m.bile, 1.2, gonfio=1.0)
    k.tubo([(-6, 0, 9.6), (1, 0, 10.4), (8, 0, 7.6)], [1.1, 1.0, .2], m.osso)
    for q in (-1, 1):
        k.tubo([(-8, 8 * q, 1), (0, 9.6 * q, 2.4), (8, 7.6 * q, 1)], [1.2, 2.8, .9], m.viola_liscio)
        k.spina(-2, 9.6 * q, 2, 6.4, 2.0, m.osso, (-.6, q, .1))
    k.palla(1.5, 4.6, 8.4, 1.5, m.acido)


@soggetto('king_elbow', M_, 36, 38, pxu=4, verso=1, detriti=False)
def king_elbow(k):
    """Il gomito del Re Annegato: un nodo d'osso con la lamiera inchiodata sopra."""
    m = Mut(k, seme=14)
    k.carne([(0, 0, -1, 10.5, (1.05, 1, .8))], m.viola, passo=.7, rilievo=1.2, scala=5)
    k.anello(0, 0, 5.4, 7.2, 2.0, m.osso)
    _lamiera(k, m, [(-6, -4.6), (3.6, -6), (6.4, 3), (-3.6, 6)], 7, 9.6, m.ruggine)
    for q in (-1, 1):
        k.spina(-4, 7.6 * q, 5, 10, 2.8, m.osso, (-.6, .75 * q, .2))
    _cirripedi(k, m, [(3, 4, 10, 1.6)])


@soggetto('king_leg', M_, 52, 28, pxu=3, verso=1, perno=(-21, 0), detriti=False)
def king_leg(k):
    m = Mut(k, seme=12)
    k.tubo([(-21, 0, 0), (-4, 7, 3)], [5.6, 4.6], m.viola, morbido=False)
    k.tubo([(-4, 7, 3), (13, 2, 2)], [4.6, 3.2], m.bile, morbido=False)
    k.tubo([(13, 2, 2), (21, -4, 0), (23, -12, -1)], [3.2, 2.0, .2], m.osso)
    k.palla(-4, 7, 3.4, 5.0, m.osso)
    k.palla(13, 2, 2.4, 3.6, m.osso)
    for x, y, dx in ((3, 6.4, .2), (8, 5, .4)):
        k.spina(x, y, 4, 5.4, 1.5, m.osso, (dx, 1, 0))
    k.palla(4.6, 4.4, 6.4, 1.6, m.acido, (1.6, 1, .6))


def _torretta(k, m, viva):
    k.cil((0, 0, -2), (0, 0, 1), 12.2, m.buio, r2=11.6)
    k.anello(0, 0, 1, 11.4, 1.3, m.osso if viva else m.ruggine)
    guscio = k.vernice('#3f4a5c', chiaro='#c8d2dc', usura=.85, sporco=.7, seme=30, metallo=.4) if viva else k.vernice('#2a2624', usura=.9, sporco=.9, seme=31, metallo=.3)
    k.piastra([(-6, 10), (6, 10), (10.4, 3), (10.4, -6), (6, -10), (-6, -10), (-10.4, -6), (-10.4, 3)], 1, 6, guscio, 1.4, alto=.82)
    if viva:
        for q in (-1, 1):
            k.cil((q * 4, 8, 4), (q * 4, 20, 4), 2.1, m.ferro)
            k.cil((q * 4, 17.4, 4), (q * 4, 21, 4), 2.9, m.ruggine)
            k.cil((q * 4, 20.8, 4), (q * 4, 21.3, 4), 1.7, m.acido)
        k.piastra([(-8.6, -2), (-2, -1), (-3, -8), (-7.6, -7)], 5.6, 6.6, m.ruggine, .3)
        k.palla(3.4, -3.6, 6, 3.0, m.bile_liscia, (1, 1, .7))
        k.palla(3.4, -3.6, 8, 1.5, m.acido)
        k.tubo([(-10, -7, 3), (-11, 0, 5.4), (-6, 4, 7), (-1, 2, 7.4)], [1.6, 1.3, .9, .3], m.viola_liscio)
        _cirripedi(k, m, [(6.4, 4.6, 6, 1.7), (8, 1, 5.6, 1.1)])
    else:
        # sventrata: canne mozze e piegate, buco sul tetto, braci
        k.tubo([(-4, 8, 4), (-4.6, 13, 3.4), (-7.6, 16, 1)], 1.9, m.latta_scura, morbido=False)
        k.cil((4, 8, 4), (4.4, 12.4, 3.6), 1.9, m.latta_scura)
        k.palla(1, -1, 4.8, 6.0, m.buio, (1, .9, .4))
        for a, l in ((0, 6), (55, 4), (130, 7), (200, 4.6), (290, 6)):
            t = np.radians(a)
            def p(q, w):
                return (1 + np.cos(t) * q - np.sin(t) * w, -1 + np.sin(t) * q + np.cos(t) * w)
            k.piastra([p(4.6, -2.6), p(4.6 + l, -.4), p(6.4, .2), p(3.8 + l * .8, 2.4), p(4.4, 2.6)], 5.6, 6.6, m.latta_scura if a % 2 else m.ruggine, .2)
        for x, y, r in ((-1, -2, 1.4), (3.4, 1, .9), (1, 3, .7)):
            k.palla(x, y, 7, r, k.acceso('#ff7a14', 1.6, '#ffd060'))


@soggetto('king_turret', M_, 32, 46, pxu=3, verso=1, detriti=False)
def king_turret(k):
    _torretta(k, Mut(k, seme=13), True)


@soggetto('king_turret_dead', M_, 32, 40, pxu=3, verso=1, detriti=False)
def king_turret_dead(k):
    _torretta(k, Mut(k, seme=13), False)


@soggetto('drowned_king', M_, 136, 222, pxu=3, verso=1, detriti=True, relitto=False,
          voce=dict(parti=[[-74, 50, 19], [74, 50, 19], [0, -62, 13], [0, -34, 13]], nucleo=[0, 14, 18]),
          rig=[p for y, a, f, s in ((-10, -28, 0, 1.0), (10, 2, .5, 1.05), (27, 32, 0, 1.0))
               for p in coppia('king_leg', 43, y, angolo=a, fase=f, sfasa=.5, scala=s, moto='passo', ritmo=.6, ampiezza=9, sotto=True)]
          + [dict(sprite='king_turret', x=0, y=y, z=20, moto='mira', parte=i, morto='king_turret_dead') for i, y in ((2, -62), (3, -34))])
def drowned_king(k):
    """Una corazzata affondata che un granchio ha indossato: plancia spezzata per corona, gola accesa a mezza nave."""
    m = Mut(k, seme=14)
    ponte = k.vernice('#6e6a5e', chiaro='#d8ceae', usura=.9, pannelli=(8.5, 13.0), sporco=.9, ruvido=.6, metallo=.35, seme=21, strisce=('#6e5442', 11.0, 90))
    # scafo: prua in basso (y kit -108), poppa squarciata in alto
    fianco = [(0, -108), (10, -97), (22, -76), (31, -48), (34, -10), (34, 50), (30, 82), (23, 101), (15, 96), (9, 106), (3, 97),
              (-5, 108), (-11, 99), (-21, 103), (-30, 81), (-34, 50), (-34, -10), (-31, -48), (-22, -76), (-10, -97)]
    k.piastra(fianco, -12, -2, m.ruggine, 2.0)
    k.piastra([(x * .86, y * .95) for x, y in fianco], -2, 3, ponte, 1.0)
    for q in (-1, 1):
        k.tubo([(0, -104, 3), (q * 19, -74, 3), (q * 28, -40, 3), (q * 30.4, 30, 3), (q * 26, 76, 3)], 1.2, m.latta_scura)
        for y in range(-66, 90, 13):
            x = q * float(np.interp(y, [-76, -48, -10, 50, 82], [21, 30, 33, 33, 29]))
            k.anello(x, y, 3.2, 2.0, .8, m.ferro)
            k.palla(x, y, 2.4, 1.4, m.acido if (y // 13) % 3 else m.buio, (1, 1, .5))
    # carapace del granchio che esce dai fianchi, a mezza nave
    k.carne([(35, -16, -2, 15, (1.05, 1.1, .5)), (41, 4, -2, 14, (1, 1, .5)), (35, 26, -2, 14, (1.05, 1, .5)), (27, 42, -2, 9)],
            m.viola, passo=1.1, rilievo=2.0, scala=7, spec=True)
    for x, y, dx, dy in ((48, -28, 1, -.6), (56, -6, 1, -.2), (56, 12, 1, .2), (50, 32, 1, .5), (38, 46, .6, 1)):
        k.spina(x * .96, y * .96, 2, 11, 3.6, m.osso, (dx, dy, .2), spec=True)
    for x, y in ((41, -16), (44, 4), (38, 26)):
        k.palla(x, y, 8, 1.0, m.bile, (7, 8.4, 4), spec=True)
        k.palla(x + 1, y, 11.6, 1.9, m.acido, spec=True)
    # prua: rostro, argani, catene, ancora
    k.tubo([(0, -84, 3), (0, -100, 4), (0, -110, 3)], [4.6, 3.0, .3], m.osso)
    for q in (-1, 1):
        k.cil((q * 7, -74, 3), (q * 7, -74, 7), 4.0, m.ferro, r2=3.2)
        for i in range(9):
            k.anello(q * (7 + i * 1.3), -77 - i * 2.4, 3.8, 1.5, .55, m.ferro)
    k.piastra([(-13, -66), (13, -66), (11, -55), (-11, -55)], 3, 8, m.latta_scura, 1.2)
    for x in (-6, 0, 6):
        k.cil((x, -61, 7), (x, -70, 7), 1.5, m.ferro)
    # la gola accesa (nucleo, y kit -14)
    k.anello(0, -14, 5, 17, 4.6, m.bile)
    k.palla(0, -14, -1, 17, m.buio, (1, 1, .4))
    k.palla(0, -14, 1.6, 12.6, k.acceso('#3fe00c', .85, '#c8ff60'), (1, 1, .55))
    k.palla(0, -14, 7, 5.0, k.acceso('#8cff30', 1.0, '#eaffa0'), (1, 1, .6))
    for i in range(12):
        a = np.radians(i * 30 + 15)
        c, s = np.cos(a), np.sin(a)
        k.spina(c * 16.4, -14 + s * 16.4, 9, 9.6 if i % 2 else 7, 2.6, m.osso, (-c, -s, .1))
    # occhi sui peduncoli, davanti alla gola
    k.tubo([(11, -28, 5), (18, -38, 11), (19, -45, 14)], [3.8, 2.8, 2.6], m.viola_liscio, spec=True)
    k.palla(19, -46, 15, 5.6, m.buio, spec=True)
    k.palla(19, -46.8, 16.6, 4.6, k.acceso('#46f50c', 1.1, '#e4ff70'), spec=True)
    k.palla(19, -47.4, 20.6, 1.0, m.buio, (.9, 2.8, .8), spec=True)
    # la corona: plancia spezzata ad arco dietro la gola, torri scure con le finestre accese e punte d'osso
    torre = k.vernice('#3c4656', chiaro='#c8d2dc', usura=.8, sporco=.7, seme=33, metallo=.4)
    k.tubo([(-28, -13, 8), (-21, 2, 10), (0, 10, 11), (21, 2, 10), (28, -13, 8)], 4.6, torre, morbido=False)
    for x, y, h, l, lato in ((0, 11, 20, 20, 11), (13, 7, 17, 18, 10), (23.4, -1, 14, 15, 9), (29, -13, 12, 11, 8)):
        dx, dy = x * .9, y + 14
        n = np.hypot(dx, dy)
        dx, dy = dx / n, dy / n
        k.scatola(x, y, h * .5 + 1, lato, lato, h - 4, torre, 1.6, spec=x > 0)
        k.spina(x + dx * 2, y + dy * 2, h, l, 4.2, m.osso, (dx, dy, .4), spec=x > 0)
        k.anello(x, y, h, 3.4, 1.2, m.osso, spec=x > 0)
        k.palla(x, y, h, 2.8, m.acido, spec=x > 0)
    # ciminiere abbattute e alberi ai lati delle torrette
    for x, y in ((19, 18), (-18, 76)):
        k.cil((x, y, 2), (x, y, 11), 6.0, m.ruggine, r2=5.2)
        k.anello(x, y, 11, 4.6, 1.2, m.latta_scura)
        k.palla(x, y, 9.6, 3.8, m.buio, (1, 1, .4))
    k.tubo([(-14, 16, 6), (-30, 30, 9), (-44, 52, 6)], [2.4, 1.8, 1.0], m.ferro, morbido=False)
    k.tubo([(-28, 36, 8), (-40, 34, 7)], 1.0, m.ferro, morbido=False)
    _lamiera(k, m, [(15, 48), (27, 54), (25, 72), (16, 68)], 3, 6, m.latta)
    _lamiera(k, m, [(-25, 14), (-15, 24), (-20, 42), (-28, 36)], 3, 5.6, m.ruggine)
    _lamiera(k, m, [(-22, -76), (-13, -70), (-19, -58), (-27, -60)], 3, 4.6, m.ruggine, False)
    _lamiera(k, m, [(6, 68), (13, 76), (7, 86), (-4, 78)], 3, 4.4, m.latta_scura)
    _lamiera(k, m, [(14, -55), (26, -52), (24, -38), (17, -42)], 3, 4.6, m.ruggine, False)
    # crepe accese nello scafo
    _squarcio(k, m, [(-4, -35, 4), (-13, -43, 4), (-10, -51, 4), (-18, -59, 4)], 1.3)
    _squarcio(k, m, [(8, 14, 4), (4, 22, 4), (13, 28, 4), (10, 42, 4), (18, 46, 4)], 1.2)
    _squarcio(k, m, [(-8, 82, 4), (2, 88, 4), (-3, 98, 4)], 1.5)
    _squarcio(k, m, [(10, -68, 4), (15, -60, 4), (22, -56, 4)], 1.0)
    # alghe e cirripedi
    for pts in ([(22, -66, 4), (31, -54, 4), (33, -62, 1), (41, -66, -1)], [(-26, -52, 4), (-36, -40, 3), (-42, -46, 1), (-50, -42, -1)],
                [(-20, 62, 5), (-32, 68, 3), (-36, 82, 1), (-44, 86, -1)], [(24, 74, 5), (33, 84, 2), (31, 96, 0), (38, 104, -1)],
                [(-6, 100, 3), (-12, 106, 1), (-8, 110, 0)], [(6, 90, 4), (16, 82, 4), (12, 70, 4), (20, 62, 4)]):
        _alga(k, m, pts, 1.8)
    _cirripedi(k, m, [(-21, -68, 4, 2.6), (-17, -72, 4, 1.7), (26, -30, 4, 2.4), (23, -34, 4, 1.5), (-27, -22, 4, 2.0),
                      (21, 90, 4, 2.8), (17, 86, 4, 1.8), (-24, 90, 4, 2.2), (28, 62, 4, 1.8), (-12, 48, 4, 1.6)])
