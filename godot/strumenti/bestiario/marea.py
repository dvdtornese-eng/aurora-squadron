"""Capitolo 1, la Black Tide: predoni con macchine rubate e rimontate. Antracite, arancio, tubi a vista."""
import numpy as np
from PIL import Image
import kit as K
from cuoci import soggetto, figura
import pezzi  # noqa: F401  (rotori e aloni)

ARIA = 'enemies/raiders'
VIR = (-34, -17, 0, 17, 34)


# ---------- equipaggi umani, e gli stessi aerei rifatti a macchina ----------
def _pilota(k, x, y, z, r=1.5):
    """La testa di chi pilota, vista dall'alto: casco di cuoio e occhialoni sulla fronte."""
    k.palla(x, y - .9, z - r * .9, r * 1.15, k.pelle('#8a6a44', '#4a3520', grana=.7, umido=.2), (1.35, .9, .7))
    k.palla(x, y, z, r, k.pelle('#a8743c', '#5c3a1c', grana=.6, umido=.3))
    for q in (-1, 1):
        k.palla(x + q * r * .5, y + r * .72, z + r * .35, r * .36, k.lucido('#c8ecff', bordo='#ffffff'))


def _abitacolo(k, M, x, y, z, mezzo, lungo, umano=True):
    """Umano: pozzetto aperto con chi pilota sotto una calotta. Rifatto: lamiera imbullonata e un occhio rosso."""
    k.palla(x, y, z - 1.0, mezzo, M.nero, (1, lungo / mezzo, .45))
    if umano:
        _pilota(k, x, y - .2, z + .6)
        k.palla(x, y, z - .3, mezzo * 1.08, k.velo('#bfe4ff', .24, .02), (1, lungo / mezzo, .95))
        k.tubo([(x, y + lungo * .98, z - .1), (x, y + lungo * .1, z + mezzo * .98), (x, y - lungo * .98, z - .1)], .2, M.ferro)
    else:
        k.palla(x, y, z - .5, mezzo * 1.12, k.vernice('#8d949a', usura=.95, sporco=.8, metallo=.85, seme=41), (1, lungo / mezzo, .9))
        k.anello(x, y + lungo * .2, z + mezzo * .62, mezzo * .58, .42, M.brunito)
        k.palla(x, y + lungo * .2, z + mezzo * .5, mezzo * .46, k.acceso('#ff2a20', 2.0, '#ffd0c0'), (1, 1, .7))
        for q in (-1, 1):
            k.palla(x + q * mezzo * .8, y - lungo * .35, z + mezzo * .2, .45, M.ferro)


def _rattoppi(k, M, pezzi, seme=0):
    """Lamiere nude imbullonate di traverso: pezzi = (lista di punti, z)."""
    lamiera = k.vernice('#9ca3a8', usura=.95, sporco=.75, metallo=.8, scala=3.5, seme=50 + seme)
    ruggine = k.vernice('#8a5232', usura=.9, sporco=.8, metallo=.5, scala=3, seme=60 + seme)
    for i, (pts, z) in enumerate(pezzi):
        k.piastra(pts, z, z + .45, lamiera if i % 3 != 2 else ruggine, .15)
        cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        for x, y in pts:
            k.palla(x + (cx - x) * .24, y + (cy - y) * .24, z + .5, .32, M.brunito, seg=10)


def _caccia(k, M, umano):
    k.scafo([(15.2, 1.7, 1.7, -1.6, 2), (13.4, 3.0, 2.9, -2.5, 2.1), (9, 3.2, 3.1, -2.7, 2.2), (1, 2.7, 2.8, -2.3, 2.4),
             (-9, 1.4, 1.7, -1.3, 2.3), (-15, .6, .9, -.6, 2)], M.scocca)
    k.anello(0, 13.6, 0, 3.0, .42, M.segno, asse='y')
    k.cil((0, 14.8, 0), (0, 17.2, 0), 1.25, M.chiara, r2=.25)
    for q in (-1, 1):
        for i in range(3):
            k.cil((q * 2.7, 11 - i * 1.5, .6), (q * 3.7, 10 - i * 1.5, .6), .45, M.brunito, lati=8)
    k.piastra([(2.4, 6.4), (18.6, 3.6), (19.6, 1.4), (17.8, -.8), (2.4, -3.8)], -.8, .5, M.scocca, .35, spec=True)
    k.piastra([(15.2, 3.8), (18.6, 3.4), (19.3, 1.6), (17.8, -.4), (15.2, -.9)], .5, .62, M.segno, .1, spec=True)
    k.emblema(11.0, 1.4, .72, 2.6, spec=True)
    k.cil((7.4, 9.0, -.1), (7.4, 4.6, -.1), .42, M.brunito, spec=True)
    k.piastra([(.8, -10.6), (8.0, -12.6), (7.8, -14.8), (.8, -14.0)], 0, .7, M.chiara, .25, spec=True)
    k.piastra([(-.42, -8.6), (.42, -8.6), (.42, -15.8), (-.42, -15.8)], .8, 4.4, M.segno, .2)


def _bimotore(k, M, umano):
    k.scafo([(19.4, .6, .8, -.5, 2), (15, 2.1, 2.3, -1.7, 2.2), (6, 2.8, 2.9, -2.3, 2.3), (-6, 2.1, 2.2, -1.7, 2.4), (-18, .7, 1.1, -.7, 2)], M.scocca)
    k.piastra([(2.2, 6.4), (21.6, 4.0), (22.8, 1.6), (20.8, -.6), (2.2, -4.6)], -.8, .4, M.scocca, .35, spec=True)
    k.piastra([(18.2, 4.3), (21.4, 3.8), (22.4, 1.8), (20.8, -.2), (18.2, -.8)], .4, .52, M.segno, .1, spec=True)
    for q in (-1, 1):
        k.scafo([(10.8, 1.3, 1.5, -1.3, 2), (8.6, 2.6, 2.7, -2.3, 2.2), (1, 2.3, 2.4, -2.0, 2.3), (-7.4, .7, 1.0, -.7, 2)], M.chiara, x=q * 9.2)
        k.anello(q * 9.2, 8.8, 0, 2.55, .38, M.segno, asse='y')
        k.cil((q * 9.2, 10.4, 0), (q * 9.2, 12.4, 0), .95, M.brunito, r2=.2)
    k.emblema(15.0, 1.8, .6, 2.4, spec=True)
    k.piastra([(.8, -12.6), (11.6, -13.4), (11.4, -16.2), (.8, -16.0)], .1, .7, M.scocca, .25, spec=True)
    k.piastra([(10.4, -11.6), (11.2, -11.6), (11.2, -18.4), (10.4, -18.4)], .5, 4.6, M.segno, .2, spec=True)
    for q in (-1, 1):
        k.cil((q * 1.1, 21.0, -.2), (q * 1.1, 16.4, -.2), .38, M.brunito)


def _elica(*posti):
    return [dict(x=x, y=y, z=0, d=d) for x, y, d in posti]


@soggetto('hornet', ARIA, 42, 38, pxu=5, virate=VIR, voce=dict(props=_elica((0, -16.6, 13.5))))
def hornet(k):
    """Caccia a elica con il suo pilota: un aereo di uomini, come ne ha chi e' appena cominciata la guerra."""
    M = k.Vernici()
    _caccia(k, M, True)
    _abitacolo(k, M, 0, 2.6, 3.0, 2.1, 3.7)


@soggetto('raptor', ARIA, 50, 46, pxu=5, virate=VIR, voce=dict(props=_elica((-9.2, -12.0, 11.5), (9.2, -12.0, 11.5))))
def raptor(k):
    """Caccia a due motori con pilota e mitragliere di coda."""
    M = k.Vernici()
    _bimotore(k, M, True)
    _abitacolo(k, M, 0, 7.6, 2.8, 2.0, 3.4)
    _abitacolo(k, M, 0, -2.6, 2.6, 1.8, 2.4)
    k.cil((0, -4.6, 3.0), (0, -10.2, 3.0), .42, M.brunito)


def _occhi_rossi(y, x=0.0):
    return dict(sprite='glow_red', x=x, y=y, z=7, scala=.62, moto='pulsa', ritmo=2.2, ampiezza=.28, somma=True)


@soggetto('hornet_mk2', ARIA, 42, 38, pxu=5, virate=VIR, rig=[_occhi_rossi(-3.4)], voce=dict(props=_elica((0, -16.6, 13.5))))
def hornet_mk2(k):
    """Lo stesso caccia senza piu' il pilota: al suo posto lamiera, cavi e un occhio rosso."""
    M = k.Vernici(seme=21)
    _caccia(k, M, False)
    _abitacolo(k, M, 0, 2.6, 3.0, 2.3, 3.7, umano=False)
    _rattoppi(k, M, (([(4, 4.6), (12, 3.6), (11, -.6), (4.6, -1.4)], .55), ([(-13.6, 3.4), (-7, 4.6), (-6, .4), (-12, -.2)], .55),
                     ([(-2.2, -4.2), (2.6, -5.0), (1.8, -9.6), (-1.8, -8.8)], 2.2), ([(12.6, 2.8), (17, 2.2), (16, -.4), (12, -.2)], .55)), 1)
    for q in (-1, 1):
        k.tubo([(q * 1.6, .2, 3.4), (q * 4.8, -1.4, 2.0), (q * 7.4, 2.6, 1.0), (q * 7.4, 6.6, .4)], .42, M.brunito)
        k.palla(q * 19.2, 1.4, .6, .75, k.acceso('#ff2a20', 2.4, '#ffd0c0'))
    k.cil((0, -3.4, 2.4), (0, -5.0, 6.6), .28, M.ferro, lati=8)
    k.palla(0, -5.0, 6.7, .6, k.acceso('#ff2a20', 2.4, '#ffd0c0'))


@soggetto('raptor_mk2', ARIA, 50, 46, pxu=5, virate=VIR, rig=[_occhi_rossi(-8.4)], voce=dict(props=_elica((-9.2, -12.0, 11.5), (9.2, -12.0, 11.5))))
def raptor_mk2(k):
    """Il bimotore rifatto: niente equipaggio, un occhio rosso in prua e una torretta a occhio dietro."""
    M = k.Vernici(seme=23)
    _bimotore(k, M, False)
    _abitacolo(k, M, 0, 7.6, 2.8, 2.2, 3.4, umano=False)
    _abitacolo(k, M, 0, -2.6, 2.6, 1.9, 2.4, umano=False)
    k.cil((0, -4.6, 3.0), (0, -10.2, 3.0), .62, M.brunito)
    _rattoppi(k, M, (([(3.4, 4.8), (8, 4.2), (6, -2.6), (2.8, -3.2)], .45), ([(-19.6, 3.6), (-13, 4.6), (-12.4, .8), (-18.4, .2)], .45),
                     ([(11.6, 3.8), (17.6, 3.2), (16.4, -.2), (11.8, .4)], .45), ([(-1.8, -9), (1.8, -10), (1.4, -15), (-1.4, -14.4)], 1.6)), 4)
    for q in (-1, 1):
        k.tubo([(q * 1.7, 2.4, 3.2), (q * 5.2, .6, 2.6), (q * 9.2, 3.8, 3.0), (q * 9.2, 7.4, 2.4)], .5, M.brunito)
        k.palla(q * 22.4, 1.6, .6, .75, k.acceso('#ff2a20', 2.4, '#ffd0c0'))


@soggetto('soldier', ARIA, 12, 12, pxu=6, verso=1, detriti=False)
def soldier(k):
    """Un soldato della Black Tide visto dall'alto: elmetto, spalle, zaino e fucile, modellati. Il gioco lo fa camminare."""
    divisa = k.vernice('#66747e', usura=.3, sporco=.5, ruvido=.8, metallo=0, scala=1.5, seme=31)
    zaino = k.vernice('#75633f', usura=.3, sporco=.5, ruvido=.85, metallo=0, scala=1.2, seme=32)
    elmo = k.vernice('#87959d', usura=.6, ruvido=.3, metallo=.6, scala=1.2, seme=33)
    mano = k.pelle('#dea87e', '#9a6446', grana=.5, umido=.2)
    nero = k.metallo('#2a2e32', .4)
    k.palla(0, -.9, 0, 1.0, divisa, (3.5, 2.0, 1.5))                  # spalle
    k.scatola(0, -2.7, .4, 3.4, 2.2, 1.7, zaino, .5)
    k.tubo([(-2.9, -.8, .9), (-3.5, .3, .8), (-2.8, 1.2, .9)], .75, divisa)        # braccia
    k.tubo([(2.9, -.8, .9), (3.4, .6, .9), (2.4, 1.9, 1.0)], .75, divisa)
    for x, y in ((-2.8, 1.3), (2.4, 2.1)):
        k.palla(x, y, 1.1, .8, mano)
    k.cil((1.8, -2.8, 1.4), (3.1, 4.4, 1.7), .42, nero)                # fucile
    k.palla(0, .1, 2.0, 2.2, elmo, (1, 1, .85))
    k.anello(0, .1, 1.9, 2.15, .28, k.vernice(k.ARANCIO, usura=.5, seme=34, metallo=0))


@soggetto('wasp', ARIA, 48, 40, pxu=5, virate=VIR,
          rig=[dict(sprite='rotor5', x=0, y=3.4, z=1, scala=.27, moto='gira', ritmo=3.6)])
def wasp(k):
    """Falce volante: un'ala sola ad arco, due rostri con le armi e una ventola nel ventre."""
    M = k.Vernici(seme=8)
    k.piastra([(0, 8.4), (6, 8.2), (12, 10.4), (17.6, 15.6), (21.2, 8), (20.2, -.6), (15.6, -8.4), (8.4, -11.4), (0, -8.8)], -1.2, .8, M.scocca, .5, spec=True)
    k.piastra([(16.6, 10.2), (19.9, 9.3), (19.2, 1.2), (15.0, 1.6)], .8, 1.0, M.segno, .15, spec=True)
    k.piastra([(9.4, 7.4), (13.2, 9.2), (13.6, -6.2), (9.4, -8.8)], .8, 1.5, M.chiara, .3, spec=True)
    # rostri
    k.scafo([(18.6, .4, .6, -.4, 2), (13, 1.3, 1.5, -1.0, 2.2), (4, 1.6, 1.9, -1.2, 2.4), (-6, 1.1, 1.4, -.8, 2.2)], M.scura, x=6.6, spec=True)
    k.cil((6.6, 16, .2), (6.6, 19.4, .2), .5, M.brunito, spec=True)
    k.cil((17.4, 13, -.2), (17.4, 18.4, -.2), .5, M.brunito, spec=True)
    # abitacolo a goccia
    k.scafo([(13.4, .5, .9, -.6, 2), (10, 2.5, 2.9, -1.4, 2.3), (4.4, 3.0, 3.2, -1.6, 2.4), (1.2, 2.2, 2.0, -1.0, 2.4)], M.chiara)
    k.scafo([(10.6, .4, 2.6, 2.0, 2), (8.4, 1.7, 4.2, 2, 2), (5.4, 1.7, 4.3, 2, 2), (3, .5, 3.2, 2, 2)], k.lucido('#2a1a10', bordo='#ffb066'))
    k.ventola(0, -3.4, .9, 5.3, M, 2.6)
    k.piastra([(5.8, -8.6), (7.4, -9.2), (8.2, -14.4), (6.2, -14.8)], .6, 3.4, M.segno, .2, spec=True)
    k.cil((3.0, -8.4, .4), (3.0, -12.2, .4), 1.25, M.ferro, r2=1.0, spec=True)
    k.cil((3.0, -12, .4), (3.0, -12.4, .4), .85, k.acceso('#ff8a2a', 3.0, '#fff2c0'), spec=True)
    # bordo d'attacco blindato, nervature in rilievo e piastre a squame: l'ala prende luce a gradini
    for q in (1, -1):
        k.tubo([(q * 3.6, 9.0, .9), (q * 12, 10.6, .9), (q * 17.4, 15.2, .9), (q * 20.6, 8.4, .9), (q * 19.8, .2, .9)], [1.0, 1.0, .5, .9, .7], M.brunito, morbido=False)
        for x, y0, y1 in ((11.6, 9.4, -9.0), (15.6, 11.0, -6.6)):
            k.tubo([(q * x, y0, .8), (q * (x + .4), y1, .8)], [.8, .35], M.scura, morbido=False)
            rivetti(k, M, (q * (x - 1.3), y0 - 1.6), (q * (x - 1.0), y1 + 1.4), .9, 2.4, .36)
        for i, (y, m) in enumerate(((3.6, M.chiara), (.2, M.scocca), (-3.2, M.chiara))):
            k.piastra([(q * 16.4, y + 1.8), (q * 20.4, y + .9), (q * 19.4, y - 2.0), (q * 15.8, y - 1.3)], 1.0 + i * .1, 1.9 + i * .1, m, .25, alto=.9)
        # motore annegato nell'ala, coi cilindri fuori, e il tamburo delle munizioni dietro il rostro
        k.cil((q * 10.6, -1.0, .8), (q * 10.6, -1.0, 2.0), 3.0, M.brunito, r2=2.7, lati=24)
        for j in range(8):
            t = 2 * np.pi * j / 8 + .2
            k.cil((q * 10.6 + np.cos(t) * 1.0, -1.0 + np.sin(t) * 1.0, 2.2), (q * 10.6 + np.cos(t) * 2.8, -1.0 + np.sin(t) * 2.8, 2.2), .55, M.ferro, lati=10)
        k.palla(q * 10.6, -1.0, 2.4, 1.1, M.segno, (1, 1, .7), seg=16)
        k.cil((q * 4.8, 1.4, 2.0), (q * 8.4, 1.4, 2.0), 1.5, M.ferro, lati=18)
        for x in (5.6, 6.6, 7.6):
            k.anello(q * x, 1.4, 2.0, 1.5, .28, M.brunito, asse='x')
        k.tubo([(q * 6.6, 2.6, 2.6), (q * 6.6, 7, 2.6), (q * 6.6, 11, 1.8)], .45, M.ferro)
        k.scatola(q * 8.2, -6.4, 1.0, 2.6, 3.2, 1.2, M.scura, .4)
        for i in range(3):
            k.scatola(q * 8.2, -7.4 + i * 1.0, 1.9, 2.2, .45, .6, M.ferro, .15)


@soggetto('gunship', ARIA, 56, 80, pxu=4, virate=VIR,
          rig=[dict(sprite='rotor_big', x=0, y=-16, z=9, scala=.40, moto='gira', ritmo=2.1), dict(sprite='rotor_big', x=0, y=19, z=12, scala=.40, moto='gira', ritmo=-2.1, fase=.12)])
def gunship(k):
    """Cannoniera a due rotori in fila: fusoliera da rimorchio, mitragliere ai fianchi, casse legate sul dorso."""
    M = k.Vernici(pannelli=(5.0, 6.0), seme=14)
    k.scafo([(35, 1.4, 1.6, -1.2, 2), (31, 5.4, 4.4, -3.6, 2.4), (24, 8.2, 6.0, -5, 3), (4, 8.6, 6.0, -5, 3.4), (-18, 7.6, 5.6, -4.4, 3), (-30, 4.6, 5.0, -2.8, 2.6), (-35, 2.0, 3.4, -1.4, 2.2)], M.scocca)
    k.scafo([(33, 1.6, 3.0, 1, 2), (30, 5.0, 5.6, 2, 2.6), (25.4, 5.8, 7.4, 3, 2.8), (22.6, 4.4, 6.9, 3, 2.6)], k.lucido('#20333c', bordo='#9fc4d2'))
    for x in (0, 3.4):
        k.scatola(x, 28, 6.7, .7, 9, .8, M.scura, .2, spec=x > 0)
    # fianchi: sponson con le mitragliere
    k.piastra([(7.6, 14), (13.4, 11), (14, -3), (7.6, -7)], -2, 2.6, M.chiara, .8, spec=True, alto=.92)
    k.piastra([(9, 6), (13.6, 6), (13.7, 2.6), (9, 2.6)], 2.6, 3.0, M.pericolo, .1, spec=True)
    for x in (10.2, 12.8):
        k.cil((x, 9, .6), (x, 20.5, .6), .8, M.brunito, spec=True)
        k.cil((x, 18.6, .6), (x, 21, .6), 1.1, M.ferro, spec=True)
    # torri dei rotori
    for y, z in ((16, 6), (-19, 8)):
        k.piastra([(-3.4, y + 5), (3.4, y + 5), (4.4, y), (3, y - 6), (-3, y - 6), (-4.4, y)], 4, z + 1.4, M.scura, 1.0, alto=.8)
        k.cil((0, y, z), (0, y, z + 3), 1.3, M.ferro)
    k.scafo([(-10, 1, 6, 4, 2.4), (-14, 3.4, 8.6, 4, 2.6), (-26, 3.2, 9.4, 3, 2.6), (-33, 1.6, 8.0, 2, 2.4)], M.chiara)
    k.piastra([(-7.9, 4.6), (7.9, 4.6), (7.9, 1), (-7.9, 1)], 5.6, 6.1, M.segno, .2)
    k.scatola(-2.6, -4.6, 6.6, 6, 5, 3, k.vernice('#6d5a3c', usura=.7, metallo=0), .4, rot=6)
    k.scatola(3.6, -5.4, 6.4, 4.4, 4, 2.6, M.segno, .4, rot=-9)
    k.tubo([(-6.6, -5, 6), (0, -4.4, 8.6), (6.6, -5, 6)], .28, M.nero)
    # scarichi e coda
    k.cil((6.2, -21, 3), (8.6, -30, 3.6), 1.7, M.ferro, r2=1.4, spec=True)
    k.cil((8.55, -29.8, 3.6), (8.7, -30.4, 3.6), 1.1, k.acceso('#ff8a2a', 2.6, '#fff2c0'), spec=True)
    k.piastra([(3, -28), (12.6, -33), (12.6, -37), (2.4, -34.6)], 2, 3, M.scocca, .3, spec=True)
    k.piastra([(10.6, -32), (12.8, -33), (12.8, -38), (10.6, -37)], 3, 5.4, M.segno, .25, spec=True)


# ================= boss =================
def voce(parti, nucleo):
    return dict(parti=[list(p) for p in parti], nucleo=list(nucleo))


def G(x, y):
    """Dalle coordinate del gioco (y in giu') a quelle del kit."""
    return x, -y


def luce(x, y, r, ritmo=1.0, **altro):
    return dict(dict(sprite='glow_orange', x=x, y=y, z=8, scala=r / 8.0, moto='pulsa', ritmo=ritmo, ampiezza=.2, somma=True), **altro)


def casse(k, M, posti, seme=0):
    """Bottino legato sul ponte: casse, bidoni, teli."""
    rng = np.random.default_rng(seme)
    legno, telo = k.vernice('#6d5a3c', usura=.7, metallo=0, seme=5), k.vernice('#5b5f45', usura=.3, metallo=0, seme=6)
    for x, y, z in posti:
        tipo = rng.integers(0, 3)
        if tipo == 0:
            for dx, dy in ((-2.2, 0), (2.4, .6), (0, 4)):
                k.cil((x + dx, y + dy, z), (x + dx, y + dy, z + 4.6), 2.0, M.segno if dy else M.scura)
                k.anello(x + dx, y + dy, z + 4.6, 1.6, .3, M.ferro)
        else:
            k.scatola(x, y, z + 2, 8, 6.4, 4.4, telo if tipo == 1 else legno, .7, rot=float(rng.uniform(-14, 14)))
            k.scatola(x + 1.4, y + .4, z + 4.6, 1.1, 7.0, .5, M.nero, .1, rot=float(rng.uniform(-14, 14)))


# ---------- minuteria di bordo: e' lei che dice quanto e' grande un mezzo ----------
def rivetti(k, M, a, b, z, passo=4.0, r=.55):
    """Fila di teste di bullone da a a b."""
    n = max(2, int(np.hypot(b[0] - a[0], b[1] - a[1]) / passo) + 1)
    for t in np.linspace(0, 1, n):
        k.palla(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z, r, M.ferro, (1, 1, .7), seg=8)


def ringhiera(k, M, punti, z, alta=3.2, passo=7.0):
    """Paletti e corrimano lungo una spezzata."""
    for a, b in zip(punti, punti[1:]):
        n = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1]) / passo))
        for t in np.linspace(0, 1, n + 1):
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            k.cil((x, y, z), (x, y, z + alta), .5, M.brunito, lati=8)
        k.tubo([(a[0], a[1], z + alta), (b[0], b[1], z + alta)], .45, M.ferro, morbido=False)


def portello(k, M, x, y, z, r=4.0, rosso=False):
    k.cil((x, y, z), (x, y, z + 1.4), r, M.brunito, r2=r * .92, lati=24)
    k.cil((x, y, z + 1.2), (x, y, z + 2.2), r * .72, M.segno if rosso else M.scocca, r2=r * .6, lati=24)
    k.tubo([(x - r * .4, y, z + 2.3), (x, y, z + 3.1), (x + r * .4, y, z + 2.3)], .45, M.ferro)
    for i in range(6):
        a = 2 * np.pi * i / 6 + .3
        k.palla(x + np.cos(a) * r * .82, y + np.sin(a) * r * .82, z + 1.4, .45, M.ferro, seg=8)


def griglia(k, M, x, y, z, w, h, n=5):
    """Presa d'aria: cornice alta, fondo nero, lamelle inclinate."""
    k.scatola(x, y, z + .2, w + 2.4, h + 2.4, 1.2, M.scocca, .5)
    k.scatola(x, y, z + .9, w, h, .4, M.nero, .1)
    for i in range(n):
        k.scatola(x, y - h / 2 + (i + .5) * h / n, z + 1.4, w - .6, h / n * .5, 1.0, M.ferro, .3)


def sacchetti(k, mat, x, y, z, r, da, a, n, seme=0):
    """Sacchi di sabbia in arco (gradi nel sistema del kit), su due file."""
    rng = np.random.default_rng(seme)
    for fila, q in enumerate((n, n - 1)):
        for i in range(q):
            t = np.radians(da + (a - da) * (i + .5 * fila) / max(1, n - 1))
            k.palla(x + np.cos(t) * r, y + np.sin(t) * r, z + fila * 2.0, 2.0, mat,
                    (1.25 + rng.uniform(-.1, .1), 1.0, .62), seg=12)


Z_PARTI = [[-52, -30, 13], [52, -30, 13], [-52, 40, 13], [52, 40, 13]]


@soggetto('zeppelin', ARIA, 150, 252, pxu=3, virate=(0,), verso=1, detriti=False, voce=voce(Z_PARTI, [0, 70, 18]),
          rig=[dict(sprite='rotor5', x=x, y=y, z=6, scala=.60, moto='gira', ritmo=2.6 * (1 if x > 0 else -1), parte=i, morto='zeppelin_engine_dead') for i, (x, y, _) in enumerate(Z_PARTI)]
          + [dict(sprite='zeppelin_bay', x=0, y=-40, z=30, parte=4, morto='zeppelin_bay_dead'),
             luce(0, 70, 22, .8, z=4), dict(sprite='zeppelin_gun', x=0, y=70, z=12, moto='mira'),
             luce(-15, -117, 5, 2.2), luce(15, -117, 5, 2.2, fase=.5)])
def zeppelin(k):
    """Dirigibile corazzato: involucro rattoppato a costole, quattro ventole sui bracci, la cupola col cannone verso prua (in basso)."""
    M = k.Vernici(scocca='#59626a', pannelli=(11.0, 15.0), seme=31)
    tela = k.vernice('#4c555c', usura=.35, metallo=.05, ruvido=.7, pannelli=(9.0, 18.0), seme=33)
    k.scafo([(112, 3, 4, -4, 2), (104, 12, 12, -12, 2), (86, 24, 24, -22, 2), (54, 36, 32, -30, 2), (10, 41, 36, -34, 2), (-36, 40, 35, -34, 2), (-74, 31, 28, -28, 2), (-98, 17, 16, -16, 2), (-110, 5, 5, -5, 2)], tela, giri=72, passi=110)

    def largo(y):
        return float(np.interp(y, [-110, -98, -74, -36, 10, 54, 86, 104, 112], [5, 17, 31, 40, 41, 36, 24, 12, 3]))

    def alto(y):
        return float(np.interp(y, [-110, -98, -74, -36, 10, 54, 86, 104, 112], [5, 16, 28, 35, 36, 32, 24, 12, 4]))

    def fascia(y, r, mat, da=-88, a=88):
        q = np.radians(np.linspace(da, a, 25))
        k.tubo([(largo(y) * np.sin(v), y, alto(y) * np.cos(v)) for v in q], r, mat)
    for y in (90, 66, 42, 18, -8, -34, -92):
        fascia(y, 1.0, M.scura)
    for y in (76, 72):
        fascia(y, 2.0, M.segno)
    # costole per il lungo
    for v in (-62, -31, 31, 62):
        k.tubo([(largo(y) * np.sin(np.radians(v)), y, alto(y) * np.cos(np.radians(v)) + .3) for y in range(98, -97, -12)], .7, M.ferro)
    # toppe di lamiera rubata
    for x, y, w, h, g, m in ((-17, 56, 13, 10, 12, M.chiara), (22, 26, 14, 11, -8, M.segno), (-25, -20, 12, 15, 6, M.chiara), (20, -30, 11, 9, 14, M.scura), (-12, 90, 9, 7, -10, M.scura)):
        z = alto(y) * np.sqrt(max(0, 1 - (x / largo(y)) ** 2))
        o = k.scatola(0, 0, 0, w, h, 1.0, m, .4)
        for q in (o if isinstance(o, (list, tuple)) else [o]):
            q.rotation_euler = (0, np.arcsin(np.clip(x / largo(y), -1, 1)), np.radians(g))
            q.location = (x, y, z + .4)
    k.emblema(0, 20, 37.6, 15)
    # dorso: passerella, botola, contraerea finta e antenne
    k.piastra([(-3.6, 66), (3.6, 66), (3.6, 38), (-3.6, 38)], 33, 36, M.brunito, .5)
    for y in range(40, 66, 4):
        k.scatola(0, y, 36.4, 7.6, .8, .7, M.ferro, .1)
    casse(k, M, [(-7, 44, 34), (8, 55, 32)], 4)
    k.piastra([(-5, -4), (5, -4), (5, -40), (-5, -40)], 34, 37.4, M.brunito, .6)
    for y in range(-38, -4, 4):
        k.scatola(0, y, 37.8, 10.4, .8, .7, M.ferro, .1)
    casse(k, M, [(-11, -14, 34), (11, -24, 34)], 9)
    k.tubo([(13, 60, 28), (16, 66, 40), (17, 74, 46)], [.8, .5, .3], M.ferro)
    # bracci e ventole
    for x, y, _ in Z_PARTI:
        gx, gy = G(x, y)
        s = 1 if gx > 0 else -1
        k.tubo([(s * 30, gy + 9, 10), (gx, gy + 4, 2)], 2.0, M.brunito, morbido=False)
        k.tubo([(s * 30, gy - 9, 10), (gx, gy - 4, 2)], 2.0, M.brunito, morbido=False)
        k.piastra([(s * 32, gy + 4), (gx, gy + 4), (gx, gy - 4), (s * 32, gy - 4)], 4, 8, M.scocca, .8)
        k.ventola(gx, gy, 2, 12.4, M, 7, guscio=M.scocca)
        for a0 in (20, 200):
            k.tubo([(gx + 13.8 * np.cos(a), gy + 13.8 * np.sin(a), 5.6) for a in np.radians(np.linspace(a0, a0 + 70, 9))], 1.5, M.segno)
        k.cil((gx + s * 4, gy + 14, 2), (gx + s * 4, gy + 21, 2), 2.4, M.ferro, r2=1.8)
    # impennaggi (in alto)
    k.piastra([(12, 84), (46, 104), (54, 118), (50, 121), (30, 116), (8, 112)], -2, 2.4, M.scocca, .9, spec=True)
    k.piastra([(33, 100), (46, 106), (52, 117), (40, 115)], 2.4, 3.2, M.segno, .3, spec=True)
    k.piastra([(-1.6, 82), (1.6, 82), (1.6, 120), (-1.6, 120)], 10, 34, M.scura, .8, alto=.9)
    k.piastra([(-1.8, 108), (1.8, 108), (1.8, 120.5), (-1.8, 120.5)], 20, 35, M.segno, .5, alto=.95)
    k.cil((15, 104, 6), (15, 117, 6), 4.2, M.ferro, r2=3.4, spec=True)
    k.cil((15, 116.6, 6), (15, 117.6, 6), 2.7, k.acceso('#ff8a2a', 2.6, '#fff2c0'), spec=True)
    # la cupola di prua
    gx, gy = G(0, 70)
    k.cil((gx, gy, 20), (gx, gy, 31), 19, M.brunito, r2=17, lati=48)
    for a in range(0, 360, 45):
        k.scatola(gx + 16.4 * np.cos(np.radians(a)), gy + 16.4 * np.sin(np.radians(a)), 31, 7, 5.4, 4, M.pericolo if a % 90 else M.scocca, 1.0, rot=a)
    k.cil((gx, gy, 30.5), (gx, gy, 31.4), 13, k.acceso('#ff7a1e', 1.1, '#ffd08a'), lati=40)
    # sperone
    k.cil((0, -106, 0), (0, -121, 0), 3.4, M.ferro, r2=.5)
    k.anello(0, -106, 0, 4.4, 1.2, M.segno, asse='y')


@soggetto('zeppelin_gun', ARIA, 30, 50, pxu=3, virate=(0,), detriti=False)
def zeppelin_gun(k):
    """Cupola con due canne lunghe (verso +y)."""
    M = k.Vernici(seme=35)
    k.palla(0, 0, 0, 10.6, M.chiara, (1, 1, .62), seg=40)
    k.anello(0, 0, .6, 10.6, 1.3, M.brunito)
    k.piastra([(-4.4, 9.8), (4.4, 9.8), (3.4, -3), (-3.4, -3)], 4, 7.6, M.segno, .8, alto=.8)
    for x in (-3, 3):
        k.cil((x, 6, 3.4), (x, 21, 3.4), 1.5, M.brunito)
        k.cil((x, 18, 3.4), (x, 22.6, 3.4), 2.1, M.ferro)
        k.cil((x, 22.5, 3.4), (x, 22.9, 3.4), 1.1, M.nero)
    k.cil((0, -5, 5), (0, -5, 7), 2.4, M.nero)


@soggetto('zeppelin_engine_dead', ARIA, 30, 30, pxu=3, virate=(0,), verso=1, detriti=False)
def zeppelin_engine_dead(k):
    M = k.Vernici()
    k.cil((0, 0, 0), (0, 0, 1.2), 12.2, k.lucido('#0a0807', .6), lati=36)
    for a, r in ((15, 11.4), (100, 8), (170, 11), (255, 9.4), (320, 7)):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        k.tubo([(0, 0, 2), (r * .6 * c - 2 * s, r * .6 * s + 2 * c, 4), (r * c, r * s, 1.6)], [1.6, 1.1, .4], M.brunito)
    k.palla(1, -1, 1.4, 3.0, k.acceso('#c83a0a', 1.4, '#ffb050'), (1, 1, .4))


@soggetto('zeppelin_bay', ARIA, 40, 44, pxu=4, virate=(0,), verso=1, detriti=False, relitto=True)
def zeppelin_bay(k):
    """Stiva delle bombe aperta sul dorso: telaio a strisce, portelloni alzati, tre bombe nel buio."""
    M = k.Vernici(seme=36)
    k.piastra([(-13, -17), (13, -17), (16, -12), (16, 12), (13, 17), (-13, 17), (-16, 12), (-16, -12)], 0, 5, M.scocca, 1.6, alto=.94)
    k.piastra([(-11, -13), (11, -13), (11, 13), (-11, 13)], 4.6, 5.4, M.nero, .3)
    for y in (-15, 15):
        k.piastra([(-13, y - 2), (13, y - 2), (13, y + 2), (-13, y + 2)], 5, 6.4, M.pericolo, .3)
    for q in (-1, 1):
        k.piastra([(q * 12, -13), (q * 17.6, -12), (q * 17.6, 12), (q * 12, 13)], 6, 8.4, M.chiara, .8)
        for y in (-8, 0, 8):
            k.cil((q * 11, y, 7), (q * 14, y, 8), 1.2, M.ferro)
    for x in (-6.4, 0, 6.4):
        k.palla(x, 0, 6.4, 3.0, M.brunito, (1, 3.4, 1))
        k.palla(x, -9, 6.6, 2.2, M.segno, (1, 1.3, 1))
        k.anello(x, 2, 6.4, 3.0, .6, M.segno, asse='y')
        k.piastra([(x - 3, 11.6), (x + 3, 11.6), (x + 1, 7), (x - 1, 7)], 7, 8, M.scura, .2)


@soggetto('cruiser_mortar', ARIA, 42, 46, pxu=4, virate=(0,), verso=1, detriti=False, relitto=True, fondo='terra')
def cruiser_mortar(k):
    """Rampa di razzi: piattaforma tonda, cassone inclinato, sei tubi con le ogive fuori."""
    M = k.Vernici(seme=47)
    k.cil((0, 0, 0), (0, 0, 4), 18, M.brunito, r2=16.6, lati=40)
    k.anello(0, 0, 4, 15.4, 1.3, M.ferro)
    k.piastra([(-13, -13), (13, -13), (14, 12), (-14, 12)], 3.6, 11, M.scocca, 1.8, alto=.9)
    for x in (-7.6, 0, 7.6):
        k.cil((x, -12, 12.4), (x, 12, 14.6), 3.6, M.chiara, r2=3.4)
        for y in (-8, 2):
            k.anello(x, y, 13.4 + y * .09, 3.7, .7, M.brunito, asse='y')
        k.cil((x, -16.6, 12), (x, -11.6, 12.4), .5, M.segno, r2=2.8)
        k.cil((x, 11.6, 14.6), (x, 13, 14.8), 2.6, M.nero)
    k.piastra([(-13, 5), (13, 5), (13, 9), (-13, 9)], 15.4, 17, M.pericolo, .3)
    for q in (-1, 1):
        k.tubo([(q * 12, 6, 8), (q * 17, 12, 7), (q * 12, 17, 5)], 1.3, M.ferro)


@soggetto('flagship_catapult', ARIA, 40, 40, pxu=4, virate=(0,), verso=1, detriti=False, relitto=True)
def flagship_catapult(k):
    """Catapulta con il caccia pronto al lancio (muso verso -y) e il paragetto dietro."""
    M = k.Vernici(seme=60)
    k.piastra([(-15, -17), (15, -17), (17, 14), (-17, 14)], 0, 2.6, M.brunito, .8)
    for q in (-1, 1):
        k.piastra([(q * 3.4, -17), (q * 5, -17), (q * 5, 12), (q * 3.4, 12)], 2.4, 3.6, M.ferro, .3)
    k.piastra([(-16, 13), (16, 13), (13, 18), (-13, 18)], 2, 11, M.pericolo, .8, alto=.7)
    k.scafo([(12, 1.2, 8, 5, 2), (7, 2.6, 10, 4, 2), (-4, 3.6, 12, 4, 2), (-12, 2.4, 10, 4, 2), (-16, .6, 7.4, 6, 2)], M.chiara)
    k.piastra([(-14, 1), (-3, -5), (3, -5), (14, 1), (14, 4.6), (3, 3), (-3, 3), (-14, 4.6)], 6, 8, M.chiara, .6)
    k.piastra([(-6, 11), (6, 11), (5, 14), (-5, 14)], 7, 8.6, M.segno, .4)
    for q in (-1, 1):
        k.piastra([(q * 9, -1), (q * 14, 1.4), (q * 14, 4), (q * 9, 3)], 7.8, 8.6, M.segno, .2)
        k.cil((q * 7.4, -4, 7), (q * 7.4, -9, 7), 1.0, M.brunito)
    k.palla(0, -4, 11.6, 2.2, k.lucido('#20333c', bordo='#ffb066'), (1, 2, .8))


# ----- cingolato -----
L_PARTI = [[-44, -58, 13], [44, -58, 13], [-44, 40, 13], [44, 40, 13]]


def torretta(x, y, i, **k):
    return dict(dict(sprite='tide_turret', x=x, y=y, z=6, moto='mira', parte=i, morto='tide_turret_dead'), **k)


@figura('tread', ARIA, 18, 40, pxu=3)
def tread(px):
    """Cingolo visto dall'alto: otto maglie, si ripete in altezza."""
    w, h = px
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    passo = h / 8.0
    u, v = (x + .5) / w, np.mod(y, passo) / passo
    c = 46 + 30 * np.exp(-((v - .28) / .12) ** 2) - 26 * np.exp(-((v - .92) / .10) ** 2) - 20 * np.exp(-((v + .08) / .10) ** 2)
    c = c * (.62 + .38 * np.clip(np.minimum(u, 1 - u) * 9, 0, 1))
    dente = (np.abs(u - .5) < .09) & (v > .1) & (v < .7)
    c = np.where(dente, c + 42, c)
    c = np.where((np.abs(np.abs(u - .5) - .3) < .05) & (v > .2) & (v < .6), c - 20, c)
    rgb = np.dstack([c * 1.04, c, c * .94])
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.full_like(c, 255)]).astype(np.uint8), 'RGBA')


@soggetto('land_cruiser', ARIA, 142, 214, pxu=3, virate=(0,), verso=1, detriti=False, relitto=True, fondo='terra', voce=voce(L_PARTI, [0, 10, 21]),
          rig=[dict(sprite='tread', x=q * 55, y=0, z=0, sotto=True, moto='scorre', lungo=184, ritmo=1.0) for q in (-1, 1)]
          + [torretta(x, y, i) for i, (x, y, _) in enumerate(L_PARTI)]
          + [luce(0, 10, 25, .7, z=4, ampiezza=.12), dict(sprite='cruiser_gun', x=0, y=10, z=14, moto='mira')]
          + [luce(q * 17, -88, 6, 1.8, fase=.25 * (q + 1)) for q in (-1, 1)]
          + [dict(sprite='cruiser_mortar', x=0, y=-40, z=30, parte=4, morto='cruiser_mortar_dead')])
def land_cruiser(k):
    """Corazzata di terra: due cingoli, ponte a gradoni, ciminiere dietro (in alto), vomere chiodato davanti (in basso)."""
    M = k.Vernici(scocca='#59626a', pannelli=(10.0, 12.0), seme=41)
    # telaio in mezzo ai cingoli, e gli archi che li scavalcano
    k.piastra([(-45, 84), (45, 84), (45, -82), (-45, -82)], -10, 2, M.brunito, 1.6)
    k.piastra([(-42, 80), (-26, 92), (26, 92), (42, 80), (42, -70), (28, -86), (-28, -86), (-42, -70)], 0, 7, M.scocca, 2.2, alto=.96)
    for q in (1, -1):
        k.piastra([(q * 63.4, 90), (q * 66.6, 86), (q * 66.6, -86), (q * 63.4, -90)], -8, 3, M.scocca, .9)
        for x, y, w, h, m in ((54, 86, 24, 13, M.scocca), (54, 58, 24, 25, M.chiara), (54, -40, 24, 25, M.chiara), (54, -86, 24, 13, M.pericolo), (54, 8, 24, 9, M.segno)):
            k.scatola(q * x, y, 4, w, h, 3.4, m, 1.2)
        for y in range(-78, 84, 12):
            k.palla(q * 65, y, 3, 1.1, M.ferro, (1, 1, .6), seg=10)
    # gradoni e basamenti delle torrette
    k.piastra([(-30, 66), (30, 66), (36, 54), (36, 20), (-36, 20), (-36, 54)], 6, 13, M.chiara, 2.0, alto=.93)
    k.piastra([(-26, 26), (26, 26), (34, 12), (34, -36), (24, -50), (-24, -50), (-34, -36), (-34, 12)], 6, 11, M.scocca, 2.0, alto=.95)
    for x, y, _ in L_PARTI:
        gx, gy = G(x, y)
        k.cil((gx, gy, 5), (gx, gy, 9), 13.4, M.brunito, r2=12.4, lati=40)
        k.anello(gx, gy, 9, 11.6, 1.1, M.ferro)
    # dietro: ciminiere, griglie, tubi
    for x in (-17, 17):
        k.cil((x, 88, 4), (x, 88, 20), 6.0, M.brunito)
        k.anello(x, 88, 20, 5.4, 1.2, M.ferro)
        k.cil((x, 88, 20), (x, 88, 20.4), 4.4, k.acceso('#ff7a1e', 1.6, '#ffe0a0'))
        k.tubo([(x, 80, 8), (x * 1.3, 72, 9), (x * 1.5, 56, 14)], 2.4, M.ferro)
    for y in range(42, 64, 4):
        k.scatola(0, y, 13.4, 26, 2, 1.8, M.nero, .3)
    k.piastra([(-20, 38), (20, 38), (20, 34), (-20, 34)], 12.6, 13.4, M.pericolo, .2)
    k.piastra([(-7, 82), (7, 82), (9, 70), (-9, 70)], 7, 16, M.scocca, 1.4, alto=.8)
    k.cil((0, 76, 15), (0, 76, 18), 3.2, M.segno)
    # torre del pezzo grosso
    gx, gy = G(0, 10)
    k.cil((gx, gy, 9), (gx, gy, 16), 25, M.scocca, r2=23.4, lati=56)
    k.anello(gx, gy, 16, 22.6, 1.6, M.brunito)
    k.cil((gx, gy, 15.6), (gx, gy, 16.4), 21.2, k.acceso('#e8641a', .9, '#ffc070'), lati=48)
    for a in range(0, 360, 30):
        k.palla(gx + 24 * np.cos(np.radians(a)), gy + 24 * np.sin(np.radians(a)), 15.6, 1.1, M.ferro, (1, 1, .6), seg=10)
    # davanti: vomere e chiodi
    k.piastra([(-60, -90), (60, -90), (66, -97), (36, -101), (0, -103), (-36, -101), (-66, -97)], -8, 6, M.segno, 1.4)
    k.piastra([(-52, -88), (52, -88), (50, -93), (-50, -93)], 6, 8, M.pericolo, .4)
    for x in range(-54, 55, 18):
        k.cil((x, -97, 2), (x, -105.6, 0), 2.6, M.ferro, r2=.3)
    for x in (-30, 30):
        k.tubo([(x, -78, 6), (x, -90, 6)], 3.0, M.brunito, morbido=False)
    k.emblema(0, -66, 7.6, 12)
    casse(k, M, [(-30, -64, 6), (31, -70, 6), (-28, 74, 7)], 12)
    for q in (1, -1):
        k.tubo([(q * 38, 30, 8), (q * 40, 4, 10), (q * 36, -22, 9)], 1.5, M.ferro)
    # corazza a piastre sovrapposte sui fianchi, ognuna col suo bordo bullonato
    for q in (1, -1):
        for i, y in enumerate((66, 48, -18, -36, -54)):
            m = M.chiara if i % 2 else M.scocca
            k.piastra([(q * 36, y + 8), (q * 46, y + 6), (q * 46, y - 8), (q * 36, y - 9)], 7 + i % 2, 10.4 + i % 2, m, .8, alto=.93)
            rivetti(k, M, (q * 43.6, y + 5), (q * 43.6, y - 6), 10.8 + i % 2, 3.6)
        ringhiera(k, M, [(q * 29, 63), (q * 34, 52), (q * 34, 24)], 13)
        # marmitte lunghe lungo il ponte, con le fascette e la bocca calda
        k.cil((q * 31, 6, 13), (q * 31, -30, 13), 3.0, M.brunito)
        for y in (0, -11, -22):
            k.anello(q * 31, y, 13, 3.0, .6, M.ferro, asse='y')
        k.cil((q * 31, -30, 13), (q * 33, -38, 14), 2.6, M.ferro, r2=3.1)
        k.cil((q * 33, -37.6, 14), (q * 33.2, -38.4, 14.1), 2.0, k.acceso('#ff7a1e', 1.4, '#ffe0a0'))
        portello(k, M, q * 17, -44, 11, 5.0)
        griglia(k, M, q * 14, -57, 7, 13, 11, 5)
        portello(k, M, q * 24, 46, 13, 4.2, rosso=True)
        for a, b in (((q * 25, 78), (q * 25, 68)), ((q * 40, 76), (q * 40, -66))):
            rivetti(k, M, a, b, 7.6, 4.4)
    # catene e ruote di scorta sul muso e in coda
    for q in (1, -1):
        k.anello(q * 19, -80, 9, 5.0, 1.8, M.nero)
        k.anello(q * 19, -80, 9, 2.0, .7, M.ferro)
        for i in range(7):
            k.anello(q * (8 + i * 3.6), -88 - (i % 2) * .7, 9.4, 1.6, .5, M.ferro, asse='z' if i % 2 else 'y')
    sacco = k.vernice('#8a7a55', usura=.5, metallo=0, ruvido=.9, seme=47)
    for x, y, _ in L_PARTI:
        gx, gy = G(x, y)
        esterno = np.degrees(np.arctan2(gy - 10, gx))
        sacchetti(k, sacco, gx, gy, 9.5, 15.6, esterno - 62, esterno + 62, 6, int(abs(x + y)))
    # antenne a frusta e fari
    for q in (1, -1):
        k.tubo([(q * 9, 70, 16), (q * 13, 84, 30), (q * 20, 92, 36)], [.8, .55, .35], M.brunito)
        k.palla(q * 20, 92, 36, 1.3, k.acceso('#ff2a20', 2.0, '#ffd0c0'))


@soggetto('cruiser_gun', ARIA, 44, 112, pxu=3, virate=(0,), detriti=False, fondo='terra')
def cruiser_gun(k):
    """La torre del pezzo grosso: una canna sola, lunga (verso +y)."""
    M = k.Vernici(seme=44)
    k.piastra([(-10, 17), (10, 17), (18, 8), (19, -8), (12, -18), (-12, -18), (-19, -8), (-18, 8)], -3, 8, M.chiara, 2.4, alto=.84)
    k.piastra([(-8, 13), (8, 13), (10, -2), (-10, -2)], 7.4, 10.4, M.segno, 1.2, alto=.84)
    k.cil((0, 12, 4), (0, 26, 4), 6.0, M.brunito, r2=5.2)
    k.cil((0, 24, 4), (0, 50, 4), 3.9, M.scura, r2=3.3)
    for y in (30, 36):
        k.anello(0, y, 4, 3.9, .7, M.segno, asse='y')
    k.cil((0, 46, 4), (0, 54, 4), 5.0, M.brunito)
    k.cil((0, 53.9, 4), (0, 54.4, 4), 2.7, M.nero)
    k.scatola(0, 50, 4, 12.4, 2.0, 5, M.ferro, .5)
    k.cil((-8, -9, 7), (-8, -9, 10.4), 3.6, M.brunito)
    k.cil((-8, -9, 10.4), (-8, -9, 10.8), 2.6, k.lucido('#2a1a10', bordo='#ffb066'))
    k.scatola(8, -10, 8.4, 7, 8, 3, M.scura, .8)
    k.tubo([(10, -14, 8), (13, -22, 14)], [.6, .3], M.ferro)


@soggetto('tide_turret', ARIA, 26, 40, pxu=3, virate=(0,), detriti=False)
def tide_turret(k):
    """Torretta a due canne della Black Tide (verso +y), per navi e corazzate di terra."""
    M = k.Vernici(seme=46)
    k.piastra([(-5, 9.6), (5, 9.6), (9.6, 4), (9.4, -6), (5.4, -10.4), (-5.4, -10.4), (-9.4, -6), (-9.6, 4)], 0, 6, M.chiara, 1.6, alto=.8)
    k.piastra([(-2, 8), (2, 8), (2, -9), (-2, -9)], 5.6, 6.6, M.segno, .4)
    for x in (-4, 4):
        k.cil((x, 6, 3), (x, 17, 3), 1.5, M.brunito)
        k.cil((x, 14.6, 3), (x, 18.4, 3), 2.0, M.ferro)
        k.cil((x, 18.3, 3), (x, 18.7, 3), 1.0, M.nero)
        k.palla(x * 1.2, -3, 5.6, 1.6, M.brunito, (1, 1, .7))


@soggetto('tide_turret_dead', ARIA, 26, 26, pxu=3, virate=(0,), verso=1, detriti=False)
def tide_turret_dead(k):
    M = k.Vernici()
    k.cil((0, 0, 0), (0, 0, 1), 10.4, k.lucido('#0c0a09', .7), lati=32)
    k.piastra([(-7, 6), (2, 9), (8, 1), (3, -8), (-6, -7)], .6, 2.6, M.scura, .8, alto=.7)
    k.cil((-2, 2, 3), (-8.6, 7.6, 2), 1.4, M.brunito)
    k.cil((3, 1, 3), (9.4, 5.4, 1.4), 1.4, M.brunito)
    k.palla(1, -2, 2.4, 2.4, k.acceso('#c83a0a', 1.4, '#ffb050'), (1, 1, .4))


# ----- ammiraglia -----
F_PARTI = [[-34, -78, 11], [34, -78, 11], [-34, 6, 11], [34, 6, 11], [-34, 84, 11], [34, 84, 11]]


@soggetto('flagship', ARIA, 104, 292, pxu=3, virate=(0,), verso=1, detriti=False, relitto=True, voce=voce(F_PARTI, [0, -6, 21]),
          rig=[torretta(x, y, i, z=5, scala=.92) for i, (x, y, _) in enumerate(F_PARTI)]
          + [dict(sprite='flagship_clamp', x=q * 14, y=-6, z=8, specchio=q < 0, porta=True) for q in (-1, 1)]
          + [luce(0, -6, 24, 1.1, z=9, ampiezza=.25), dict(sprite='tide_radar', x=35, y=-36, z=22, moto='gira', ritmo=.35)]
          + [dict(sprite='flagship_catapult', x=0, y=-112, z=30, parte=6, morto='flagship_catapult_dead')])
def flagship(k):
    """Portaerei dei predoni: ponte rattoppato, isola a dritta, la bomba stretta nelle morse al centro. Prua in basso."""
    M = k.Vernici(scocca='#59626a', pannelli=(12.0, 12.0), seme=51)
    ponte = k.vernice('#4b4d4c', usura=.55, metallo=.1, ruvido=.75, pannelli=(7.0, 20.0), seme=52)
    legno = k.vernice('#6a5a45', usura=.6, metallo=0, ruvido=.8, pannelli=(3.0, 16.0), seme=53)
    # scafo sotto e ponte sopra
    k.piastra([(-30, 136), (30, 136), (37, 120), (38, -70), (28, -112), (8, -139), (0, -142), (-8, -139), (-28, -112), (-38, -70), (-37, 120)], -14, -2, M.scura, 2.0)
    k.piastra([(-32, 132), (32, 132), (36, 124), (36, -84), (24, -124), (-24, -124), (-36, -84), (-36, 124)], -3, 2, ponte, .9)
    k.piastra([(-22, 126), (22, 126), (22, 44), (-22, 44)], 2, 2.5, legno, .2)
    k.piastra([(-22, -40), (22, -40), (19, -112), (-19, -112)], 2, 2.5, legno, .2)
    for y in list(range(52, 124, 12)) + list(range(-108, -40, 12)):
        k.scatola(0, y, 2.7, 1.6, 6.4, .3, k.vernice('#d9d2bd', usura=.8, metallo=0), .05)
    k.piastra([(-24, 130.4), (24, 130.4), (24, 126.8), (-24, 126.8)], 2, 2.7, M.pericolo, .1)
    k.piastra([(-21, -114), (21, -114), (19, -119.6), (-19, -119.6)], 2, 2.7, M.segno, .1)
    k.emblema(0, -88, 2.9, 13)
    # galleria e mensole delle torrette
    for x, y, _ in F_PARTI:
        gx, gy = G(x, y)
        k.cil((gx, gy, -2), (gx, gy, 4), 12.4, M.scocca, r2=11.6, lati=36)
        k.anello(gx, gy, 4, 10.6, 1.0, M.ferro)
    for q in (1, -1):
        for y in (104, 52, 34, -28, -46, -60):
            k.scatola(q * 37, y, -1, 7, 9, 4, M.brunito, .9)
            k.cil((q * 38, y - 2, 1), (q * 43, y - 5, 3), .8, M.ferro)
    # toppe
    for x, y, w, h, g, m in ((-24, 112, 13, 10, 5, M.segno), (25, 60, 10, 14, -6, M.chiara), (-26, -58, 11, 12, 8, M.chiara), (22, -72, 12, 9, -5, M.scura), (13, 110, 12, 9, 7, M.scura)):
        k.scatola(x, y, 2.8, w, h, .9, m, .3, rot=g)
    # isola a dritta: torre a gradoni, ciminiera inclinata
    k.piastra([(26, 58), (42, 58), (44, 48), (44, 24), (38, 18), (27, 20)], 1, 12, M.scocca, 1.6, alto=.94)
    k.piastra([(29, 46), (41, 46), (41, 28), (30, 28)], 11, 19, M.chiara, 1.4, alto=.9)
    k.piastra([(29.4, 30.6), (41, 30.6), (40, 26.6), (30.6, 26.6)], 13, 17, k.lucido('#20333c', bordo='#ffb066'), .5)
    k.cil((35, 36, 18), (35, 36, 23), 1.4, M.ferro)
    k.cil((36, 54, 10), (41, 57, 20), 5.2, M.brunito, r2=4.6)
    k.anello(41, 57, 20, 4.4, 1.0, M.segno)
    k.cil((41, 57, 20), (41.2, 57.1, 20.4), 3.6, M.nero)
    # la bomba: culla, corpo, alette, bande di pericolo
    gx, gy = G(0, -6)
    k.cil((gx, gy, 1), (gx, gy, 3.4), 25, M.brunito, lati=48)
    k.piastra([(gx + 24.6 * np.cos(a), gy + 24.6 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 40, endpoint=False)], 3, 3.8, M.pericolo, .2)
    k.cil((gx, gy, 3.6), (gx, gy, 4.4), 20.6, M.nero, lati=48)
    k.scafo([(gy + 19, 3, 7, 3, 2), (gy + 13, 7, 13, 2, 2), (gy + 4, 11, 20, 2, 2), (gy - 6, 11.6, 21, 2, 2), (gy - 14, 8, 16, 3, 2), (gy - 19.4, 1.6, 10, 7, 2)], k.vernice('#7d858a', usura=.5, metallo=.6, ruvido=.3, seme=57))
    for y in (gy + 8, gy - 2, gy - 10):
        k.anello(0, y, 11, 11.0 if y != gy - 10 else 9.6, .8, M.segno, asse='y')
    k.cil((0, gy - 2, 20), (0, gy - 2, 21.6), 4.6, k.acceso('#ff5a12', 2.2, '#ffe8a8'), lati=32)
    k.anello(0, gy - 2, 21, 5.2, .9, M.brunito)
    k.piastra([(4, gy + 12), (13, gy + 17), (13, gy + 22), (3, gy + 19)], 8, 9.4, M.segno, .3, spec=True)
    k.piastra([(-.7, gy + 11), (.7, gy + 11), (.7, gy + 22), (-.7, gy + 22)], 8, 18, M.segno, .2)
    for q in (1, -1):
        k.tubo([(q * 12, gy + 14, 4), (q * 18, gy + 28, 4), (q * 16, 40, 4), (q * 26, 44, 5)], 1.3, M.brunito)
    # bottino sul ponte
    casse(k, M, [(14, 92, 2.4), (-15, 74, 2.4), (15, 72, 2.4), (-15, -52, 2.4), (13, -56, 2.4), (15, 118, 2.4)], 21)
    # corsi di fasciame e parabordi lungo le murate
    for q in (1, -1):
        for i, y in enumerate(range(112, -66, -16)):
            k.piastra([(q * 31, y + 7), (q * (35 + (i % 2)), y + 6), (q * (35 + (i % 2)), y - 6), (q * 31, y - 7)], 1.6, 3.6 + (i % 2) * .6, M.chiara if i % 3 == 0 else M.scocca, .6, alto=.94)
            rivetti(k, M, (q * 33.4, y + 4.6), (q * 33.4, y - 4.6), 4.2 + (i % 2) * .6, 3.0, .5)
        for y in (118, 92, 66, -12, -86):
            k.anello(q * (38.4 if y > -80 else 34), y, -1, 3.4, 1.5, M.nero, asse='x')
        ringhiera(k, M, [(q * 30, 134), (q * 35.4, 124), (q * 35.4, 100)], 2)
        ringhiera(k, M, [(q * 35.4, 66), (q * 35.4, 58)], 2)
        ringhiera(k, M, [(q * 35.4, -90), (q * 24, -123)], 2)
        # bitte e catene d'ancora a prua
        for x, y in ((q * 17, -118), (q * 28, -96), (q * 26, 126)):
            for dy in (-2.2, 2.2):
                k.cil((x, y + dy, 2), (x, y + dy, 6), 1.6, M.brunito, r2=1.9)
        for i in range(9):
            k.anello(q * (6 + i * .9), -116 - i * 2.4, 3.2, 1.7, .55, M.ferro, asse='z' if i % 2 else 'x')
    # tavole del ponte di volo, a tratti sollevate, e ferramenta di appontaggio
    scura = k.vernice('#4e4233', usura=.7, metallo=0, ruvido=.85, seme=54)
    for y in (116, 100, 70, 58, -52, -68, -100):
        k.scatola(0, y, 2.6, 43 if y > -90 else 38, 1.4, .7, scura, .2)
        k.tubo([(-21 if y > -90 else -18, y - 3.4, 3.4), (21 if y > -90 else 18, y - 3.4, 3.4)], .4, M.nero, morbido=False)
        for x in (-19, 19):
            k.scatola(x if y > -90 else x * .88, y - 3.4, 2.6, 3, 3, 1.6, M.brunito, .5)
    # portelli, prese d'aria e funghi di ventilazione nei tratti di ferro
    for q in (1, -1):
        portello(k, M, q * 29, 45, 2, 4.0, rosso=q < 0)
        griglia(k, M, q * 29, -33, 2, 8, 12, 5)
        for y in (-22, 26, 46):
            x = q * 25 if q < 0 or y < 0 else -25 + y * .01
            k.cil((x, y, 2), (x, y, 7), 2.0, M.brunito)
            k.cil((x, y, 6.6), (x, y, 8.2), 3.6, M.scocca, r2=2.4)
    # gru di dritta e scialuppa a sinistra
    k.cil((31, 12, 2), (31, 12, 12), 2.6, M.brunito)
    for dz in (0, 3.6):
        k.tubo([(31, 12, 11 + dz), (20, -30, 17 + dz * .3)], .8, M.segno, morbido=False)
    for i in range(1, 7):
        t = i / 7
        k.tubo([(31 - 11 * t, 12 - 42 * t, 11 + 6 * t), (31 - 11 * t, 12 - 42 * t, 14.6 + 3.3 * t)], .45, M.ferro, morbido=False)
    k.tubo([(20, -30, 17), (20, -30, 9)], .3, M.nero, morbido=False)
    k.anello(20, -30, 8, 1.6, .55, M.ferro, asse='y')
    legno2 = k.vernice('#8a6b42', usura=.7, metallo=0, seme=55)
    for y0 in (34, 62):
        k.scafo([(y0 + 9, .5, 7, 5, 2), (y0 + 4, 3.6, 8, 3, 2.4), (y0 - 6, 3.6, 8, 3, 2.6), (y0 - 9, 2.0, 7.4, 4, 2.4)], legno2, x=-30)
        for dy in (-4, 2):
            k.scatola(-30, y0 + dy, 8.1, 6.4, 1.2, .8, M.scura, .2)
    # postazioni con i sacchi attorno alle torrette
    sacco = k.vernice('#8a7a55', usura=.5, metallo=0, ruvido=.9, seme=56)
    for x, y, _ in F_PARTI:
        gx, gy = G(x, y)
        esterno = 0 if gx > 0 else 180
        sacchetti(k, sacco, gx, gy, 4.0, 13.6, esterno - 70, esterno + 70, 6, int(abs(x + y)))
    # albero sull'isola
    k.cil((34, 26, 19), (34, 26, 34), 1.2, M.brunito, r2=.6)
    for z, l in ((26, 9), (31, 6)):
        k.tubo([(34 - l, 26, z), (34 + l, 26, z)], .55, M.ferro, morbido=False)
    k.palla(34, 26, 35, 1.4, k.acceso('#ff2a20', 2.0, '#ffd0c0'))
    # sperone di prua
    k.cil((0, -136, -4), (0, -145, -6), 4.0, M.ferro, r2=.4)
    for q in (1, -1):
        k.cil((q * 14, -126, -4), (q * 17, -134, -5), 2.4, M.ferro, r2=.3)


@soggetto('flagship_clamp', ARIA, 26, 48, pxu=3, virate=(0,), verso=1, detriti=False)
def flagship_clamp(k):
    """Una delle due morse che tengono la bomba: arco di acciaio a destra, dita verso il centro."""
    M = k.Vernici(seme=58)
    a = np.radians(np.linspace(-62, 62, 15))
    k.piastra([(-10 + 21 * np.cos(q), 21 * np.sin(q)) for q in a] + [(-10 + 15 * np.cos(q), 15 * np.sin(q)) for q in a[::-1]], 0, 6, M.pericolo, 1.0)
    for y in (-14, 0, 14):
        k.piastra([(9, y + 2.6), (9, y - 2.6), (-1 if y == 0 else -5, y * .72 - 1.4), (-1 if y == 0 else -5, y * .72 + 1.4)], 5, 9, M.scocca, .8)
        k.palla(8, y, 7, 2.0, M.ferro, (1, 1, .7))


@soggetto('tide_radar', ARIA, 24, 24, pxu=3, virate=(0,), verso=1, detriti=False)
def tide_radar(k):
    M = k.Vernici(seme=59)
    k.cil((0, 0, 0), (0, 0, 3), 1.8, M.brunito)
    k.piastra([(-10.4, 2.4), (-8, 0), (8, 0), (10.4, 2.4), (9.4, 3.6), (-9.4, 3.6)], 2, 5, M.segno, .4)
    for x in range(-8, 9, 4):
        k.scatola(x, 1.6, 5.2, .6, 3.4, .5, M.nero, .05)
    k.tubo([(0, 0, 3), (0, -7, 4)], .6, M.ferro)
    k.palla(0, -7, 4, 1.4, M.ferro)
