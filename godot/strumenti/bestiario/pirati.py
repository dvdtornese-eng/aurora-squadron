"""I pirati della Black Tide e il Kraken (voli 211-220): veliero corsaro, galeone, la testa del mostro e i pezzi dei suoi tentacoli.
I tentacoli non sono un'immagine intera: il gioco li piega con `TentacleSkin` (scripts/view), che usa la pelle e le ventose cotte qui.
    python cuoci.py pirati
"""
import numpy as np
from PIL import Image
import kit as K
from cuoci import soggetto, figura
import pezzi  # noqa: F401  (aloni)

ARIA = 'enemies/raiders'


class Legni:
    """Le tinte delle navi, rifatte a ogni scena."""

    def __init__(s, k):
        s.scafo = k.pelle('#6a3f22', '#2c180d', macchie='#83532c', grana=.5, scala=3, umido=.15, seme=61)
        s.bordo = k.pelle('#8d5a2e', '#47281a', grana=.5, scala=3, umido=.2, seme=62)
        s.ponte = k.pelle('#b58750', '#6d4a2a', macchie='#c99c62', grana=.4, scala=2.5, umido=.05, seme=63)
        s.asse = k.pelle('#5c3a20', '#33200f', grana=.4, umido=.1, seme=64)
        s.vela = k.pelle('#3a3a40', '#141418', macchie='#4a4850', grana=1.2, scala=8, umido=.05, seme=65)
        s.corda = k.pelle('#c9a870', '#7a5c34', grana=.3, umido=.05, seme=66)
        s.oro = k.vernice('#e0a330', chiaro='#ffe9a0', usura=.5, sporco=.5, metallo=.75, ruvido=.3, seme=67)
        s.ferro = k.metallo('#3f4448', .35, seme=68)
        s.arancio = k.vernice(K.ARANCIO, usura=.6, sporco=.5, metallo=.05, seme=69)
        s.nero = k.B.materiale('nero', '#08090a', .8)
        s.osso = k.pelle('#efe8d2', '#b7a988', grana=.8, umido=.2, seme=70)
        s.lume = k.acceso('#ffb22e', 1.5, '#fff2b0')


def _teschio(k, m, x, y, z, r):
    """Il teschio con le ossa incrociate, in rilievo sulla tela: da lontano dice «pirati»."""
    for a in (38, -38):
        c, s = np.cos(np.radians(a)) * r * 2.0, np.sin(np.radians(a)) * r * 2.0
        k.cil((x - c, y - s, z), (x + c, y + s, z), r * .22, m.osso, lati=8)
        for q in (-1, 1):
            k.palla(x + q * c, y + q * s, z, r * .34, m.osso, (1, 1, .7))
    k.palla(x, y + r * .18, z + r * .3, r, m.osso, (1, .95, .7))
    k.palla(x, y - r * .72, z + r * .2, r * .55, m.osso, (1.1, .8, .65))
    for q in (-1, 1):
        k.palla(x + q * r * .4, y + r * .02, z + r * .95, r * .27, m.nero, (1, 1, .5))
    k.palla(x, y - r * .38, z + r * .9, r * .14, m.nero, (1, 1, .5))


def _vela(k, m, y, mezza, alta, z, teschio=0.0):
    """Una vela quadra gonfia vista dall'alto: un arco spesso con la pancia verso prua, il pennone e le cuciture."""
    def arco(u, avanti):
        return y + avanti * (1 - u * u)
    n = 14
    davanti = [(mezza * u, arco(u, alta)) for u in np.linspace(-1, 1, n)]
    dietro = [(mezza * u, arco(u, alta * .12) - alta * .28) for u in np.linspace(1, -1, n)]
    k.piastra(davanti + dietro, z, z + .9, m.vela, .3, gonfio=.55)
    for u in (-.62, -.3, .3, .62):
        k.tubo([(mezza * u, arco(u, alta * .12) - alta * .2, z + 1.2), (mezza * u, arco(u, alta * .55), z + 2.4), (mezza * u, arco(u, alta) - .3, z + 1.3)],
               .18, m.corda)
    k.cil((-mezza * 1.08, y - alta * .24, z + .9), (mezza * 1.08, y - alta * .24, z + .9), .55, m.asse, lati=10)
    for q in (-1, 1):
        k.palla(q * mezza * 1.08, y - alta * .24, z + .9, .8, m.oro)
    if teschio:
        _teschio(k, m, 0, y + alta * .42, z + 2.6, teschio)


def _albero(k, m, y, z, r=1.2):
    """La coffa e la testa dell'albero, sopra la vela."""
    k.cil((0, y, 0), (0, y, z + 2.2), r * .7, m.asse, lati=10)
    k.anello(0, y, z + 1.4, r * 1.5, .45, m.bordo)
    k.palla(0, y, z + 2.4, r * .8, m.oro)


def _bandiera(k, m, y, z, lunga):
    """Lo stendardo nero e arancio a poppa, con la coda a due punte."""
    k.cil((0, y, z - 4), (0, y, z), .35, m.asse, lati=8)
    k.piastra([(0, y), (.9, y - lunga * .4), (2.2, y - lunga), (.9, y - lunga * .72), (-.4, y - lunga * 1.05), (-1.1, y - lunga * .5)],
              z - .2, z + .25, m.arancio, .15, gonfio=.3)
    k.palla(.4, y - lunga * .34, z + .7, .55, m.nero, (1, 1, .5))


def _cannone(k, m, x, y, z, lungo, r):
    q = 1 if x > 0 else -1
    k.scatola(x - q * lungo * .2, y, z - .5, lungo * .6, r * 3.0, 1.2, m.asse)
    k.cil((x - q * lungo * .3, y, z + .3), (x + q * lungo * .7, y, z + .3), r, m.ferro, r2=r * .8, lati=12)
    k.anello(x + q * lungo * .7, y, z + .3, r * .8, r * .3, m.ferro, asse='x')
    k.palla(x - q * lungo * .3, y, z + .3, r * 1.15, m.ferro)


def _scafo(k, m, mezza, prua, poppa, murata):
    """Scafo di legno: fianchi bombati, ponte incassato, murata tonda tutto intorno."""
    meta = [(0, prua), (mezza * .42, prua - (prua - poppa) * .09), (mezza * .84, prua * .5), (mezza, prua * .08), (mezza * .98, poppa * .38),
            (mezza * .84, poppa * .82), (mezza * .62, poppa)]
    pianta = meta + [(-x, y) for x, y in reversed(meta[1:])]
    k.piastra(pianta, -3.0, 1.2, m.scafo, 1.6, gonfio=.55)
    dentro = [(x * .8, y * .9) for x, y in pianta]
    k.piastra(dentro, 2.0, 2.7, m.ponte, .2, gonfio=.12)
    for i in range(1, 6):
        x = mezza * .8 * (i / 3 - 1)
        k.cil((x, poppa * .76, 3.15), (x, prua * (.72 - abs(x) / mezza * .34), 3.15), .09, m.asse, lati=6)
    giro = [(x * .9, y * .95, 3.3) for x, y in pianta]
    k.tubo(giro + giro[:1], .9, m.bordo, morbido=False)
    k.tubo([(0, prua - 2, 2.6), (0, prua + mezza * .34, 3.2), (0, prua + mezza * .72, 3.6)], [.9, .55, .3], m.asse)


@soggetto('sloop', ARIA, 34, 54, pxu=5, virate=(0,), detriti=False, relitto=True)
def sloop(k):
    """Il veliero corsaro: piccolo e svelto, una vela nera col teschio e due cannoni."""
    m = Legni(k)
    _scafo(k, m, 8.2, 21.0, -19.0, 2.0)
    for q in (-1, 1):
        for y in (3.0, -8.0):
            _cannone(k, m, q * 7.2, y, 4.0, 5.0, .85)
    k.scatola(0, -13.0, 4.0, 8.0, 6.5, 2.6, m.scafo, 1.0)
    k.piastra([(-3.4, -10.4), (3.4, -10.4), (3.0, -15.6), (-3.0, -15.6)], 5.3, 5.9, m.ponte, .3, gonfio=.3)
    for q in (-1, 1):
        k.palla(q * 2.3, -15.8, 5.6, .75, m.lume)
    _vela(k, m, 2.0, 13.6, 6.0, 8.4, teschio=2.1)
    _albero(k, m, .6, 9.6, 1.0)
    _bandiera(k, m, -14.0, 10.5, 7.0)


@soggetto('galleon', ARIA, 60, 116, pxu=4, virate=(0,), detriti=False, relitto=True)
def galleon(k):
    """Il galeone: la nave grossa dei predoni. Tre alberi, sei cannoni per fiancata, il castello di poppa dorato."""
    m = Legni(k)
    _scafo(k, m, 16.0, 46.0, -45.0, 3.0)
    for q in (-1, 1):
        for y in (20.0, 10.0, 0.0, -10.0, -20.0):
            _cannone(k, m, q * 14.0, y, 4.2, 9.0, 1.3)
    # castello di poppa: due gradoni, finestre accese e fregi dorati
    k.scatola(0, -32.0, 4.6, 22.0, 17.0, 3.6, m.scafo, 1.6)
    k.scatola(0, -34.0, 7.4, 17.0, 11.0, 2.6, m.bordo, 1.2)
    k.piastra([(-7.0, -30.0), (7.0, -30.0), (6.4, -38.0), (-6.4, -38.0)], 8.7, 9.3, m.ponte, .3, gonfio=.25)
    k.tubo([(-11.0, -23.6, 6.6), (0, -22.6, 7.2), (11.0, -23.6, 6.6)], .7, m.oro)
    for x in (-7.5, -2.5, 2.5, 7.5):
        k.palla(x, -40.4, 7.6, 1.25, m.lume, (1, .8, .8))
    k.tubo([(-9.5, -40.6, 9.0), (0, -42.0, 9.4), (9.5, -40.6, 9.0)], .75, m.oro)
    k.palla(0, -24.0, 8.4, 1.6, m.oro)
    # boccaporti e polena
    for y in (14.0, -12.0):
        k.scatola(0, y, 3.4, 8.0, 6.0, 1.0, m.asse, .4)
        for x in (-2.0, 0.0, 2.0):
            k.cil((x, y - 2.6, 4.0), (x, y + 2.6, 4.0), .22, m.nero, lati=6)
    _teschio(k, m, 0, 42.0, 5.4, 2.6)
    _vela(k, m, 24.0, 21.0, 7.5, 10.0)
    _albero(k, m, 22.0, 11.0, 1.4)
    _vela(k, m, 1.0, 27.0, 9.5, 13.0, teschio=3.6)
    _albero(k, m, -1.6, 15.0, 1.8)
    _vela(k, m, -19.0, 18.0, 6.5, 14.0)
    _albero(k, m, -20.8, 15.0, 1.3)
    _bandiera(k, m, -36.0, 17.0, 10.0)


# ====================================================================== il Kraken
class Abisso:
    def __init__(s, k):
        s.rosso = k.pelle('#b23a44', '#4a0f26', macchie='#d8604a', scaglie=0.0, grana=2.4, scala=13, bordo='#ffb0a0', umido=.8, seme=81)
        s.scuro = k.pelle('#7c2038', '#2c0618', macchie='#a63a44', grana=2.0, scala=10, bordo='#e88890', umido=.8, seme=82)
        s.ventre = k.pelle('#efc3a4', '#a5605a', macchie='#d98a78', grana=1.4, bordo='#fff0dc', umido=.6, seme=83)
        s.occhio = k.acceso('#ffb000', 1.3, '#fff27a')
        s.pupilla = k.B.materiale('pupilla', '#140308', .3)
        s.becco = k.lucido('#3a2418', .2, bordo='#c79a6a')
        s.cirripede = k.pelle('#d9d2bc', '#7a7260', grana=.7, umido=.2, seme=84)
        s.alga = k.pelle('#4f8a3a', '#173a20', grana=.8, umido=.5, seme=85)


def ventosa(k, m, x, y, z, r):
    k.anello(x, y, z, r, r * .36, m.ventre)
    k.palla(x, y, z - r * .2, r * .66, m.scuro, (1, 1, .45))


@soggetto('kraken', 'enemies/mutation', 190, 214, pxu=3, verso=1, detriti=False,
          voce=dict(nucleo=[0, 46, 20]),
          rig=[dict(sprite='glow_orange', x=q, y=20, z=8, scala=2.2, moto='pulsa', ritmo=.45, ampiezza=.14, somma=True) for q in (-33, 33)])
def kraken(k):
    """La testa del Kraken che esce dall'acqua: il mantello a punta verso l'alto, due grandi occhi d'ambra, il becco verso chi gioca e,
    addosso, i resti di chi ha provato a fermarlo."""
    m = Abisso(k)
    # mantello, fronte e guance
    k.carne([(0, 62, -8, 26, (1, 1.25, .8)), (0, 38, -2, 38, (1.1, 1.05, .72)), (0, 8, 0, 42, (1.2, .9, .7)), (0, -20, -4, 32, (1.25, .8, .6))],
            m.rosso, passo=1.5, rilievo=2.6, scala=10)
    # pinne sulla punta
    for q in (-1, 1):
        k.piastra([(q * 12, 92), (q * 34, 82), (q * 52, 58), (q * 40, 56), (q * 30, 48), (q * 18, 62)], -6, -2, m.scuro, 1.4, gonfio=.4)
        for a, b in (((q * 16, 76, 0), (q * 46, 61, -1)), ((q * 16, 68, 2), (q * 36, 54, -1))):
            k.tubo([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 3, 1.5), b], [1.6, 1.0, .5], m.rosso)
    # occhi: orbita in rilievo, bulbo acceso, pupilla a fessura, palpebra cattiva
    for q in (-1, 1):
        x, y = q * 33, -20
        k.palla(x, y, 17, 17.0, m.scuro, (1, .92, .75))
        k.palla(x, y, 25, 12.4, m.occhio, (1, .9, .7))
        k.palla(x - q * 1.5, y - 1, 33.4, 7.0, m.pupilla, (.34, 1, .45))
        k.palla(x - q * 5.5, y + 4.5, 34.6, 2.0, k.acceso('#ffffff', 1.4))
        k.tubo([(x - q * 15, y + 6, 27), (x - q * 2, y + 12.5, 34), (x + q * 13, y + 13, 27)], [2.0, 4.6, 2.4], m.rosso)
    # il becco, verso il basso dell'immagine
    k.carne([(0, -38, 6, 17, (1.25, 1, .7)), (0, -52, 4, 12, (1.2, 1, .7))], m.scuro, passo=1.2)
    for y, l, z in ((-46, 17, 19), (-58, 10, 12)):
        k.spina(0, y, z, l, l * .42, m.becco, (0, -1, -.12))
    k.anello(0, -47, 17, 9.0, 2.2, m.ventre)
    # monconi delle braccia sotto la testa, con le ventose
    for q in (-1, 1):
        for x0, y0, x1, y1, x2, y2, r in ((24, -34, 46, -58, 66, -66, 10.0), (38, -10, 66, -28, 80, -54, 9.0), (10, -44, 16, -72, 34, -88, 8.0),
                                          (38, 14, 68, 6, 84, -10, 7.5)):
            k.tubo([(q * x0, y0, -2), (q * x1, y1, 1), (q * x2, y2, -3)], [r, r * .66, r * .2], m.rosso)
            for t in (.32, .54, .76):
                a, b, c = np.array([x0, y0]), np.array([x1, y1]), np.array([x2, y2])
                p = (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c
                ventosa(k, m, q * p[0], p[1], r * (1 - t * .55) + 1.2, r * .26)
    # venature scure, cirripedi, alghe
    for q in (-1, 1):
        k.tubo([(q * 3, 78, 20), (q * 9, 52, 28.5), (q * 6, 22, 30), (q * 12, 2, 28)], [.9, 1.8, 1.5, .5], m.scuro)
    g = np.random.default_rng(5)
    for cx, cy, cz, n in ((-22, 50, 22, 9), (26, 22, 26, 7), (-12, 72, 18, 5)):
        for _ in range(n):
            x, y, r = cx + g.normal(0, 5), cy + g.normal(0, 5), g.uniform(1.6, 3.4)
            k.anello(x, y, cz + 2, r, r * .45, m.cirripede)
            k.palla(x, y, cz + 1.4, r * .6, m.pupilla, (1, 1, .5))
    for x, y in ((-40, 24), (44, 44), (16, 84)):
        k.tubo([(x, y, 10), (x * 1.18, y - 8, 6), (x * 1.14, y - 24, 2)], [2.2, 1.4, .4], m.alga)
    # un'ancora piantata in fronte
    ferro = k.vernice('#5f6b70', usura=.9, sporco=.8, metallo=.8, ruvido=.45, seme=86)
    k.cil((12, 62, 26), (27, 36, 34), 2.0, ferro)
    k.anello(10.2, 65, 27, 4.2, 1.3, ferro)
    k.cil((20, 58, 30), (7, 48, 30), 1.5, ferro)
    k.tubo([(16, 34, 30), (22, 31, 34), (27, 36, 34), (36, 38, 33), (38, 46, 28)], [.9, 2.0, 2.4, 2.0, .9], ferro)


@soggetto('tentacle', ARIA, 30, 44, pxu=5, virate=(0,), detriti=False)
def tentacle(k):
    """Il tentacolo arricciato: l'immagine che lo annuncia. In gioco lo disegna `TentacleSkin`."""
    m = Abisso(k)
    pts = [(2, -19, -2), (4, -8, 1), (-3, 2, 4), (-2, 11, 5), (5, 14, 4), (8, 9, 3), (5, 6, 3)]
    k.tubo(pts, [7.0, 5.6, 4.2, 3.2, 2.2, 1.4, .5], m.rosso)
    for (x, y, z), r in zip(((0.4, -13, 5.4), (-.4, -5, 6.6), (-3.6, 2.5, 7.8), (-3.4, 8.6, 8.2), (.6, 12.6, 7.0)), (1.9, 1.6, 1.3, 1.0, .75)):
        ventosa(k, m, x, y, z, r)


@soggetto('sucker', ARIA, 10, 10, pxu=6, virate=(0,), verso=1, detriti=False)
def sucker(k):
    m = Abisso(k)
    ventosa(k, m, 0, 0, 0, 3.2)


@figura('tentacle_skin', ARIA, 64, 32, pxu=4)
def tentacle_skin(px):
    """La pelle da stendere lungo il tentacolo: chiazze e rughe che si ripetono senza giunte. La luce la mette il gioco."""
    w, h = px
    g = np.random.default_rng(3)

    def rumore(passo):
        fx, fy = np.fft.fftfreq(w), np.fft.fftfreq(h)
        f = np.fft.ifft2(np.fft.fft2(g.standard_normal((h, w))) * np.exp(-(fx[None, :] ** 2 + fy[:, None] ** 2) * passo ** 2 * 20)).real
        return (f - f.min()) / (f.max() - f.min())

    a, b, c = rumore(16), rumore(6), rumore(2.4)
    base = np.array([178, 58, 68]) * (.62 + .55 * a)[..., None]
    macchie = np.clip((b - .60) * 5, 0, 1)[..., None]
    base = base * (1 - macchie) + np.array([96, 22, 52]) * macchie
    chiare = np.clip((c - .72) * 6, 0, 1)[..., None]
    base = base * (1 - chiare * .8) + np.array([238, 140, 112]) * chiare * .8
    rughe = .88 + .12 * np.cos(np.arange(w) / w * 2 * np.pi * 9 + b * 5)
    base = base * rughe[..., None]
    return Image.fromarray(np.dstack([np.clip(base, 0, 255), np.full((h, w), 255)]).astype(np.uint8), 'RGBA')
