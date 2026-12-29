"""Capitolo 4, l'Invasione: macchine aliene un po' coltivate e un po' costruite. Gusci nero-viola iridescenti, costole di perla,
luci ciano e viola. Solo curve, mezzelune, anelli e cristalli: niente bulloni, eliche o pannelli umani."""
import numpy as np
from PIL import Image
from cuoci import soggetto, figura
import pezzi  # noqa: F401  (aloni ciano e viola)

DIR = 'enemies/invasion'
VIR = (-34, -17, 0, 17, 34)


# ---------- la famiglia ----------
class Alieni:
    def __init__(s, k):
        s.guscio = k.lucido('#24143f', ruvido=.16, metallo=.35, bordo='#8d74ff')
        s.fondo = k.lucido('#100920', ruvido=.3, bordo='#4a3a9a')
        s.scaglie = k.pelle('#4a2c7e', '#160b2a', macchie='#1f4a78', scaglie=2.4, grana=1.6, umido=1.0, bordo='#8f86ff', seme=3)
        s.perla = k.lucido('#cfc6e4', ruvido=.28, bordo='#a8ecff')
        s.ambra = k.lucido('#6b3fb0', ruvido=.1, metallo=.4, bordo='#ff9cf0')
        s.ciano = k.acceso('#1fd4ff', 1.5, '#d8fbff')
        s.viola = k.acceso('#8a18ff', 1.0, '#f4a8ff')
        s.bianco = k.acceso('#c8f6ff', 1.6, '#ffffff')
        s.cri_c = cristallo(k, '#3fc4e8', .55)
        s.cri_v = cristallo(k, '#8a4ee8', .5)


def cristallo(k, colore, luce):
    s = k.Nodi('cristallo')
    fr = s.n('ShaderNodeLayerWeight')
    fr.inputs[0].default_value = .4
    s.l(s.mesci(colore, '#eaffff', s.rampa(fr.outputs['Facing'], .25, .9)), s.b.inputs['Base Color'])
    s.b.inputs['Emission Color'].default_value = k.lin(colore)
    s.b.inputs['Emission Strength'].default_value = luce
    s.b.inputs['Roughness'].default_value = .08
    s.b.inputs['Metallic'].default_value = .3
    s.b.inputs['Coat Weight'].default_value = 1
    return s.m


def curva(ctrl, n=24):
    """Curva morbida (Catmull-Rom) che passa per i punti (x, y) o (x, y, z)."""
    p = np.array(ctrl, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-2])
    return np.array(out)


def ricampiona(p, n):
    p = np.array(p, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    u = np.linspace(0, d[-1], n)
    return np.stack([np.interp(u, d, p[:, i]) for i in range(p.shape[1])], 1)


def lama(k, a, b, z, h, mat, n=40, tondo=.6, spec=False):
    """Guscio bombato steso fra due bordi a e b (liste di punti x, y): mezzelune, petali, ali, piastre curve."""
    a, b = ricampiona(curva(a), n), ricampiona(curva(b), n)
    for q in ((1, -1) if spec else (1,)):
        righe = []
        for p0, p1 in zip(a, b):
            m = 14
            su = [(p0 + (p1 - p0) * s, z + h * np.sin(np.pi * s) ** tondo) for s in np.linspace(0, 1, m)]
            giu = [(p0 + (p1 - p0) * s, z - h * .35 * np.sin(np.pi * s)) for s in np.linspace(1, 0, m)[1:-1]]
            righe.append([(q * p[0], p[1], zz) for p, zz in su + giu])
        v, f = k.F._griglia(righe)
        k.F._maglia('lama', v, f, mat)


def gemma(k, pts, z, h, mat, cresta=None, spec=False):
    """Scheggia sfaccettata: pianta (x, y) e una punta (o piu') in rilievo al centro."""
    for q in ((1, -1) if spec else (1,)):
        p = [(q * x, y) for x, y in pts]
        area = sum(p[i - 1][0] * p[i][1] - p[i][0] * p[i - 1][1] for i in range(len(p)))
        p = p if area > 0 else p[::-1]
        c = cresta or tuple(np.mean(np.array(pts, float), 0))
        n = len(p)
        v = [(x, y, z) for x, y in p] + [(q * c[0], c[1], z + h), (q * c[0], c[1], z - h * .4)]
        f = [(i, (i + 1) % n, n) for i in range(n)] + [((i + 1) % n, i, n + 1) for i in range(n)]
        k.F._maglia('gemma', v, f, mat, liscio=False)


def arco(cx, cy, rx, ry, a0, a1, n=24, z=None, ruota=0.0):
    a = np.radians(np.linspace(a0, a1, n))
    x, y = np.cos(a) * rx, np.sin(a) * ry
    c, s = np.cos(np.radians(ruota)), np.sin(np.radians(ruota))
    x, y = cx + x * c - y * s, cy + x * s + y * c
    return [(float(u), float(v)) if z is None else (float(u), float(v), z) for u, v in zip(x, y)]


def filo(k, punti, raggi, mat, spec=False):
    """Tubo morbido per punti fitti, col raggio interpolato lungo il percorso."""
    p = np.array(punti, float)
    r = np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(np.atleast_1d(raggi))), np.atleast_1d(raggi))
    k.tubo([tuple(float(v) for v in q) for q in p], [float(v) for v in r], mat, spec=spec, morbido=False)


def polare(r, gradi):
    a = np.radians(gradi)
    return float(r * np.cos(a)), float(r * np.sin(a))


# ---------- wisp: scheggia di luce viva ----------
@soggetto('wisp', DIR, 26, 26, pxu=5, virate=(0,), detriti=False,
          rig=[*[dict(sprite='wisp_blade', x=0, y=0, z=2, angolo=a, moto='gira', ritmo=.9) for a in (0, 120, 240)],
               dict(sprite='glow_cyan', x=0, y=0, z=5, scala=.95, moto='pulsa', ritmo=2.2, ampiezza=.3, somma=True)])
def wisp(k):
    A = Alieni(k)
    gemma(k, [(0, 6.2), (2.4, 1.8), (3.4, 0), (2.2, -2.4), (0, -4.6), (-2.2, -2.4), (-3.4, 0), (-2.4, 1.8)], .5, 3.0, A.cri_c)
    for q in (1, -1):
        p = curva([(q * 1.0, -5.6, 1), (q * 4.0, -3.2, 2), (q * 4.4, .6, 2.2), (q * 2.6, 3.6, 2)])
        filo(k, p, [.35, 1.05, .9, .15], A.guscio)
        filo(k, p + np.array([q * .5, 0, .6]), [.1, .3, .25, .05], A.perla)
    k.palla(0, 0, 3.3, 1.15, A.bianco)


@soggetto('wisp_blade', DIR, 18, 10, pxu=5, virate=(0,), perno=(0, 7.4), detriti=False)
def wisp_blade(k):
    A = Alieni(k)
    fuori = [(-7.4, -2.4), (-3.5, 1.6), (1.5, 2.8), (7.6, .2)]
    dentro = [(-7.4, -2.4), (-3.0, -.7), (1.6, -.3), (7.6, .2)]
    lama(k, fuori, dentro, 0, 1.3, A.guscio)
    filo(k, curva([(x, y, 1.0) for x, y in fuori]), [.1, .55, .55, .08], A.perla)
    filo(k, curva([(-4.6, -.6, 1.5), (-1, .9, 1.7), (3.6, .9, 1.4)]), [.1, .42, .1], A.ciano)


# ---------- saucer: disco volante ----------
@soggetto('saucer', DIR, 44, 44, pxu=5, virate=(0,), rig=[dict(sprite='saucer_ring', x=0, y=0, z=1, moto='gira', ritmo=.45)])
def saucer(k):
    A = Alieni(k)
    k.palla(0, 0, 0, 13.2, A.guscio, (1, 1, .30))
    k.anello(0, 0, .3, 12.9, .75, A.perla)
    for a in range(0, 360, 60):
        p = [(*polare(r, a + 30 + (r - 6) * 2.6), 4.2 - (r - 6) * .42) for r in (6.6, 8.6, 10.6, 12.4)]
        filo(k, curva(p, 8), [.75, .55, .2], A.perla)
        k.palla(*polare(10.2, a + 4), 3.0, .95, A.ciano)
    k.anello(0, 0, 3.6, 6.6, .9, A.scaglie)
    k.palla(0, 0, 3.4, 5.9, A.cri_c, (1, 1, .82))
    for a in (0, 120, 240):
        filo(k, curva([(*polare(r, a + r * 9), z) for r, z in ((6.0, 4.6), (4.2, 7.4), (2.0, 8.6))]), [.55, .4, .2], A.guscio)
    k.palla(0, 0, 8.2, 1.5, A.viola)


@soggetto('saucer_ring', DIR, 46, 46, pxu=5, virate=(0,), detriti=False)
def saucer_ring(k):
    A = Alieni(k)
    k.anello(0, 0, 0, 18.0, 1.45, A.guscio)
    k.anello(0, 0, 1.3, 18.0, .28, A.perla)
    for a in (90, 210, 330):
        lama(k, arco(0, 0, 21.6, 21.6, a - 26, a + 30, 7), arco(0, 0, 17.6, 17.6, a - 26, a + 30, 7), .2, 1.6, A.scaglie)
        filo(k, arco(0, 0, 21.4, 21.4, a - 25, a + 29, 30, z=.6), [.15, .6, .2], A.perla)
        k.palla(*polare(19.0, a + 4), 1.6, 1.5, A.ciano)
        k.palla(*polare(18.0, a + 62), 1.2, 1.05, A.viola)


# ---------- strider: tripode ----------
@soggetto('strider', DIR, 40, 40, pxu=5, virate=(0,), relitto=True, voce=dict(ground=True),
          rig=[*[dict(sprite='strider_leg', x=round(8.6 * float(np.cos(np.radians(a))), 1), y=round(8.6 * float(np.sin(np.radians(a))), 1), z=0,
                      angolo=a, scala=.84, moto='passo', fase=f, ampiezza=11, sotto=True) for a, f in ((90, 0.0), (210, .33), (330, .66))],
               dict(sprite='strider_eye', x=0, y=0, z=8, moto='mira')])
def strider(k):
    A = Alieni(k)
    # tre spalle che escono dal carapace verso le zampe (in disegno: indietro, avanti a sinistra, avanti a destra)
    for a in (270, 150, 30):
        d = lambda r, da=0: polare(r, a + da)
        lama(k, [d(5, -38), d(10, -20), d(13, -6), d(13.6, 0)], [d(5, 38), d(10, 20), d(13, 6), d(13.6, 0)], 1.0, 3.4, A.guscio)
        filo(k, [(*d(r), z) for r, z in ((6, 5.4), (9, 4.9), (11.5, 3.8), (13.4, 2))], [.8, .7, .35], A.perla)
        k.palla(*d(10.4, 0), 4.6, 1.0, A.ciano)
    k.palla(0, 0, 1.0, 9.4, A.scaglie, (1, 1, .55))
    k.anello(0, 0, 4.6, 7.0, .8, A.perla)
    for a in (90, 210, 330):
        lama(k, arco(0, 0, 10.6, 10.6, a - 36, a + 36, 8), arco(0, 0, 7.6, 7.6, a - 36, a + 36, 8), 4.0, 1.7, A.guscio)
    k.palla(0, 0, 5.0, 5.2, A.fondo, (1, 1, .4))


@soggetto('strider_leg', DIR, 32, 16, pxu=5, virate=(0,), perno=(-13, 0), detriti=False)
def strider_leg(k):
    A = Alieni(k)
    p = curva([(-13, 0, 1), (-7, 3.0, 3), (-1, 4.4, 4), (6, 2.0, 2.5), (11, -2.0, 1), (14.6, -5.2, 0)])
    filo(k, p, [2.3, 1.7, 2.0, 1.2, .9, .12], A.guscio)
    filo(k, p[8:80] + np.array([0, .5, 1.6]), [.25, .75, .5, .15], A.perla)
    k.palla(-1, 4.4, 4.2, 2.3, A.scaglie)
    k.palla(-1, 4.6, 6.2, .95, A.ciano)
    k.palla(-13, 0, 1.6, 2.5, A.perla)
    gemma(k, [(10, -1), (13.4, -2.6), (15.4, -6.6), (11.4, -3.4)], 1.0, 1.4, A.cri_c)


@soggetto('strider_eye', DIR, 18, 18, pxu=5, virate=(0,), detriti=False)
def strider_eye(k):
    A = Alieni(k)
    k.palla(0, 0, 0, 5.0, A.guscio, (1, 1, .65))
    k.anello(0, 0, 2.2, 4.1, .65, A.perla)
    for q in (1, -1):
        filo(k, curva([(q * 3.4, 2.0, 2), (q * 3.4, 5.2, 2.2), (q * 1.4, 7.8, 2)]), [1.0, .7, .12], A.perla)
    k.palla(0, .8, 2.4, 2.8, A.viola, (1, 1, .7))
    k.palla(0, 1.5, 4.5, .9, A.bianco, (.6, 1.3, .6))


# ---------- orbiter: sfera con anelli a giroscopio ----------
@soggetto('orbiter', DIR, 52, 52, pxu=4, virate=(0,), rig=[dict(sprite='orbiter_ring_a', x=0, y=0, z=2, moto='gira', ritmo=.4),
                                                          dict(sprite='orbiter_ring_b', x=0, y=0, z=3, angolo=90, moto='gira', ritmo=-.55),
                                                          dict(sprite='glow_violet', x=0, y=0, z=12, scala=.85, moto='pulsa', ritmo=1.3, ampiezza=.3, somma=True)])
def orbiter(k):
    A = Alieni(k)
    k.palla(0, 0, 0, 12.6, A.guscio)
    for a in range(0, 360, 45):
        p = [(*polare(r, a + (r - 5) * 3.5), float(np.sqrt(12.9 ** 2 - r * r))) for r in (5.6, 8, 10, 11.6, 12.7)]
        filo(k, curva(p, 8), [.85, .65, .2], A.perla)
        k.palla(*polare(10.6, a + 44), 7.4, .8, A.ciano)
    k.anello(0, 0, 11.6, 5.4, 1.15, A.perla)
    k.palla(0, 0, 10.4, 4.6, A.cri_v, (1, 1, .7))
    for a in (90, 210, 330):
        gemma(k, [polare(4.6, a - 16), polare(1.6, a - 50), polare(1.6, a + 50), polare(4.6, a + 16)], 12.6, 1.4, A.guscio)
    k.palla(0, 0, 13.2, 1.7, A.viola)
    k.palla(-.4, .4, 14.6, .55, A.bianco)


def _anello_ellisse(k, A, rx, ry, luce, perle):
    p = arco(0, 0, rx, ry, 0, 360, 120)
    filo(k, [(x, y, 2.6 * np.sin(np.radians(i * 3))) for i, (x, y) in enumerate(p)], 1.05, perle)
    for a in (0, 180):
        q = arco(0, 0, rx, ry, a - 24, a + 24, 20, z=0)
        filo(k, [(x, y, 2.6 * np.sin(np.radians(a))) for x, y, _ in q], [.6, 1.7, .6], A.guscio)
        x, y = arco(0, 0, rx, ry, a, a, 1)[0]
        k.palla(x, y, 1.8, 1.55, luce)
    for a in (90, 270):
        x, y = arco(0, 0, rx, ry, a, a, 1)[0]
        gemma(k, [(x - 2.6, y), (x, y + 1.8), (x + 2.6, y), (x, y - 1.8)], 2.6 * np.sin(np.radians(a)), 1.8, A.cri_c if luce is A.ciano else A.cri_v)


@soggetto('orbiter_ring_a', DIR, 52, 52, pxu=4, virate=(0,), detriti=False)
def orbiter_ring_a(k):
    A = Alieni(k)
    _anello_ellisse(k, A, 23.4, 10.6, A.ciano, A.perla)


@soggetto('orbiter_ring_b', DIR, 52, 52, pxu=4, virate=(0,), detriti=False)
def orbiter_ring_b(k):
    A = Alieni(k)
    _anello_ellisse(k, A, 20.0, 13.6, A.viola, A.ambra)


# ---------- obelisk: torretta di cristallo ----------
@soggetto('obelisk', DIR, 34, 40, pxu=5, virate=(0,), relitto=True, voce=dict(ground=True),
          rig=[dict(sprite='obelisk_head', x=0, y=0, z=10, moto='mira'), dict(sprite='glow_violet', x=0, y=0, z=13, scala=1.15, moto='spara', somma=True)])
def obelisk(k):
    A = Alieni(k)
    # radici: quattro artigli curvi che si piantano nel terreno
    for q in (1, -1):
        for s in (1, -1):
            p = curva([(q * 6, s * 7, 2), (q * 11.5, s * 10.5, 2.5), (q * 14, s * 15, 1.2), (q * 12, s * 18.4, 0)])
            filo(k, p, [2.6, 1.9, 1.0, .12], A.guscio)
            filo(k, p[:60] + np.array([0, 0, 1.9]), [.6, .5, .12], A.perla)
    gemma(k, [(0, 14), (9, 9), (12, 0), (9, -9), (0, -14), (-9, -9), (-12, 0), (-9, 9)], .5, 4.4, A.scaglie)
    for x, y, lx, ly in ((11.0, 0, 15.6, 0), (0, 13.4, 0, 18.6), (0, -13.4, 0, -18.6)):
        for q in ((1, -1) if x else (1,)):
            u = np.array([lx - x, ly - y], float)
            u /= np.linalg.norm(u)
            v = np.array([-u[1], u[0]])
            c = np.array([q * x, y])
            u = u * (q, 1)
            gemma(k, [tuple(c - u * 2.5), tuple(c + v * 2.4), tuple(np.array([q * lx, ly])), tuple(c - v * 2.4)], 2.6, 2.6, A.cri_c)
    k.anello(0, 0, 4.6, 8.6, 1.25, A.perla)
    for a in range(45, 360, 90):
        k.palla(*polare(8.6, a), 5.8, 1.15, A.ciano)
    k.palla(0, 0, 3.4, 7.4, A.scaglie, (1, 1, .4))


@soggetto('obelisk_head', DIR, 20, 28, pxu=5, virate=(0,), detriti=False)
def obelisk_head(k):
    A = Alieni(k)
    gemma(k, [(0, 12.6), (3.4, 5), (7.2, 0), (4.4, -6), (0, -9), (-4.4, -6), (-7.2, 0), (-3.4, 5)], 0, 5.6, A.cri_v, cresta=(0, -.5))
    for q in (1, -1):
        filo(k, curva([(q * 2.2, -9.0, 2), (q * 7.4, -4.4, 3), (q * 7.6, 1.4, 3.4), (q * 4.4, 6.4, 3)]), [.5, 1.25, 1.0, .12], A.perla)
    k.anello(0, -.4, 5.0, 2.9, .65, A.guscio)
    k.palla(0, -.4, 4.8, 2.4, A.viola)
    k.palla(0, .3, 6.9, .85, A.bianco, (.6, 1.4, .6))


# ---------- reaver: incrociatore a mezzaluna ----------
def _reaver_bordi():
    u = np.linspace(-1, 1, 11)
    fuori = [(float(45 * v + 5 * np.sin(np.pi * v)), float(-37 + 75 * abs(v) ** 2.4)) for v in u]
    dentro = [(float(45 * v), float(-3 + 41 * abs(v) ** 2.0)) for v in u]
    return fuori, dentro


@soggetto('reaver', DIR, 102, 88, pxu=4, virate=(-20, -10, 0, 10, 20), tagli=dict(ala=15, muso=.3, coda=.68),
          rig=[dict(sprite='reaver_blade', x=-13, y=-9, z=4, angolo=-8, moto='ondeggia', ritmo=.45, ampiezza=11),
               dict(sprite='reaver_blade', x=13, y=-9, z=4, angolo=-8, specchio=True, moto='ondeggia', ritmo=.45, ampiezza=11),
               *[dict(sprite='glow_violet', x=x, y=y, z=1, scala=s, moto='pulsa', ritmo=1.6, fase=f, ampiezza=.25, somma=True)
                 for x, y, s, f in ((0, 37.5, 1.15, 0), (-17, 32.5, .9, .3), (17, 32.5, .9, .3), (-31, 19, .7, .6), (31, 19, .7, .6))]])
def reaver(k):
    A = Alieni(k)
    fuori, dentro = _reaver_bordi()
    lama(k, fuori, dentro, 0, 7.0, A.scaglie, n=90, tondo=.55)
    filo(k, curva([(x, y, 1.0) for x, y in fuori]), [.3, 1.2, 1.7, 1.2, .3], A.perla)
    filo(k, curva([(x, y + .2, 1.6) for x, y in dentro]), [.1, .75, .9, .75, .1], A.ciano)
    cf, cd = ricampiona(curva(fuori), 101), ricampiona(curva(dentro), 101)
    # costole di perla a cavallo del guscio, curve verso le punte
    for i in (13, 22, 31, 40):
        for j, q in ((i, -1), (100 - i, 1)):
            a, b = cd[j], cf[j + q * 5]
            p = [(*(a + (b - a) * t + np.array([q * 3.2 * np.sin(np.pi * t), 0])), 7.0 * np.sin(np.pi * t) ** .55 + 1.0) for t in np.linspace(.04, .98, 14)]
            filo(k, p, [.35, 1.35, 1.1, .5], A.perla)
    # piastre scure fra le costole e creste sulle punte
    for q in (1, -1):
        lama(k, [(q * 10, -30), (q * 26, -19), (q * 35, -2), (q * 39, 14)], [(q * 10, -30), (q * 21, -15), (q * 29, -1), (q * 39, 14)], 6.4, 2.4, A.guscio)
        filo(k, curva([(q * 40, 24, 3), (q * 46.5, 33, 3), (q * 45, 42, 2)]), [2.0, 1.2, .1], A.guscio)
        k.palla(q * 33, 6, 8.2, 1.7, A.ciano)
        k.palla(q * 24, -11, 9.4, 1.9, A.ciano)
        k.cil((q * 17, -31, 2), (q * 17, -34.6, 2), 3.2, A.perla, r2=2.6)
        k.palla(q * 17, -34.2, 2.2, 2.3, A.viola)
    k.cil((0, -35, 2), (0, -40, 2), 4.2, A.perla, r2=3.4)
    k.palla(0, -39.4, 2.2, 3.1, A.viola)
    # la testa: cupola con l'occhio, fra due petali
    k.palla(0, -18, 6, 10.5, A.guscio, (1, 1.28, .7))
    lama(k, [(2, -35), (13, -24), (14, -11), (5, -1)], [(2, -35), (7, -24), (8.5, -13), (5, -1)], 8.0, 3.0, A.guscio, spec=True)
    filo(k, curva([(2.4, -34.5, 9), (12, -24, 11), (13, -12, 11), (5, -1.4, 8)]), [.4, 1.0, 1.0, .2], A.perla, spec=True)
    k.anello(0, -15, 12.6, 5.6, 1.2, A.perla)
    k.palla(0, -15, 11.6, 5.0, A.viola, (1, 1, .7))
    k.palla(0, -14.4, 15.0, 1.7, A.bianco, (.55, 1.6, .6))
    gemma(k, [(0, 9), (2.8, 1.5), (0, -4), (-2.8, 1.5)], 8, 3.4, A.cri_c)
    gemma(k, [(0, -25), (2.4, -28.5), (0, -34), (-2.4, -28.5)], 9.6, 2.6, A.cri_c)


@soggetto('reaver_blade', DIR, 16, 32, pxu=4, virate=(0,), perno=(1.5, 12), detriti=False)
def reaver_blade(k):
    A = Alieni(k)
    fuori = [(1.5, -13), (-4.6, -5), (-4.4, 5), (1, 14.6)]
    dentro = [(1.5, -13), (.6, -4), (1.6, 6), (1, 14.6)]
    lama(k, fuori, dentro, 0, 2.6, A.guscio)
    filo(k, curva([(x, y, 1.0) for x, y in fuori]), [.3, .85, .8, .1], A.perla)
    filo(k, curva([(.4, -8, 2.4), (-1.8, 0, 3.0), (-.6, 9, 2.2)]), [.15, .65, .1], A.ciano)
    k.palla(1.5, -12, 1.4, 2.1, A.perla)
    k.palla(1.5, -12, 3.2, .9, A.viola)


# ---------- lance: dardo in picchiata ----------
@soggetto('lance', DIR, 36, 56, pxu=5, virate=VIR,
          rig=[dict(sprite='glow_violet', x=0, y=22, z=0, scala=1.0, moto='pulsa', ritmo=3.0, ampiezza=.28, somma=True)])
def lance(k):
    A = Alieni(k)
    k.scafo([(17, .15, .3, -.2, 2), (11, 1.6, 2.0, -1.4, 2), (3, 3.2, 3.6, -2.6, 2.2), (-6, 3.8, 4.0, -3, 2.3), (-13, 2.6, 2.8, -2, 2.2), (-19, 1.5, 1.6, -1.2, 2)], A.guscio)
    # rostri che si aprono davanti, attorno all'ago
    for q in (1, -1):
        p = curva([(q * 2.6, 1, 0), (q * 6.4, 8, .6), (q * 7.2, 16, .8), (q * 5.0, 22, .6), (q * 2.6, 26.2, .2)])
        filo(k, p, [1.9, 1.7, 1.3, .7, .1], A.perla)
        k.palla(q * 6.6, 9.4, 2.0, 1.0, A.ciano)
        # ali a falce rivolte indietro
        av = [(q * 2.8, 4), (q * 9, -3), (q * 13.6, -12), (q * 14.6, -23.6)]
        di = [(q * 2.8, -11), (q * 7, -12.4), (q * 11, -17), (q * 14.6, -23.6)]
        lama(k, av, di, -.6, 1.8, A.scaglie)
        filo(k, curva([(x, y, .2) for x, y in av]), [.9, .8, .6, .08], A.perla)
        filo(k, curva([(q * 4.4, -6, 2), (q * 9, -10.5, 1.4), (q * 12.6, -18, .8)]), [.55, .45, .08], A.viola)
    filo(k, curva([(0, 25.8, .4), (0, 17, 1.2), (0, 9, 2.2)]), [.08, .55, .9], A.cri_v)
    k.palla(0, 1.0, 3.2, 2.0, A.ciano, (.72, 2.3, .7))
    filo(k, curva([(0, -5, 4.2), (0, -12, 3.2), (0, -18, 1.6)]), [1.0, .7, .2], A.perla)
    k.anello(0, -18.6, 0, 1.9, .65, A.perla, asse='y')
    k.palla(0, -19.6, 0, 1.8, A.viola, (1, 1.3, .9))


# ---------- harvester: il disco che risucchia la terra ----------
NODI_H = [[-86, 0, 13], [86, 0, 13], [0, -86, 13], [0, 86, 13]]


@soggetto('harvester', DIR, 140, 140, pxu=3, verso=1, virate=(0,), relitto=True,
          voce=dict(parti=NODI_H, nucleo=[0, 0, 22]),
          rig=[dict(sprite='harvester_ring', x=0, y=0, z=0, moto='gira', ritmo=.06, sotto=True),
               dict(sprite='harvester_eye', x=0, y=0, z=18, moto='fermo'),
               dict(sprite='harvester_iris', x=0, y=0, z=19, moto='fermo', porta=True)])
def harvester(k):
    A = Alieni(k)
    k.palla(0, 0, 0, 61, A.guscio, (1, 1, .17))
    k.anello(0, 0, 1, 61.5, 2.6, A.perla)
    k.anello(0, 0, 5.0, 54, 1.0, A.ciano)
    for i in range(8):
        a = i * 45
        # petali del guscio avvolti a spirale verso il centro
        fuori = [(*polare(r, a + g),) for r, g in ((29, 46), (39, 29), (49, 17), (57, 2))]
        dentro = [(*polare(r, a + g),) for r, g in ((29, 46), (38, 57), (48, 48), (57, 2))]
        lama(k, fuori, dentro, 8.0, 5.0, A.scaglie if i % 2 == 0 else A.guscio, n=40)
        filo(k, curva([(*polare(r, a + g), z) for r, g, z in ((28, 48, 14), (39, 29, 13), (49, 17, 11.5), (58, 1, 8))]), [1.0, 2.1, 1.9, .4], A.perla)
        for r, g, q in ((45, 36, 2.3), (37, 45, 1.7), (51.5, 28, 1.5)):
            k.palla(*polare(r, a + g), 15.0 - (r - 35) * .2, q, A.ciano if i % 2 == 0 else A.viola)
        gemma(k, [polare(57.5, a + 17), polare(64.5, a + 22.5), polare(57.5, a + 28), polare(53, a + 22.5)], 7.5, 4.0, A.cri_v if i % 2 else A.cri_c)
    # la corona che tiene la lente
    k.anello(0, 0, 13, 28.6, 2.8, A.perla)
    k.anello(0, 0, 14.6, 32.6, 1.0, A.viola)
    k.palla(0, 0, 6, 27.5, A.fondo, (1, 1, .3))
    for i in range(6):
        a = i * 60 + 30
        filo(k, curva([(*polare(r, a + g), z) for r, g, z in ((28, -8, 15), (33, 0, 18), (40, 10, 16), (44, 20, 13))]), [2.6, 2.2, 1.0, .15], A.guscio)
        k.palla(*polare(31.5, a), 19.5, 1.5, A.bianco)


@soggetto('harvester_ring', DIR, 220, 220, pxu=3, verso=1, virate=(0,), detriti=False)
def harvester_ring(k):
    A = Alieni(k)
    k.anello(0, 0, 0, 73, 1.9, A.perla)
    for i in range(8):
        a = i * 45 + 22.5
        # otto spicchi separati, con la lama che si arriccia in fuori
        lama(k, arco(0, 0, 100, 100, a - 19.5, a + 19.5, 9), arco(0, 0, 76, 76, a - 18, a + 18, 9), 0, 7.0, A.scaglie if i % 2 == 0 else A.guscio, n=34)
        filo(k, arco(0, 0, 99.6, 99.6, a - 19, a + 19, 40, z=2.0), [.4, 1.7, .4], A.perla)
        filo(k, arco(0, 0, 80, 80, a - 15, a + 15, 30, z=6.6), [.3, 1.0, .3], A.ciano)
        artiglio = [(*polare(r, a + g), z) for r, g, z in ((96, -12, 4), (105, -3, 4), (108, 8, 3), (103, 19, 2))]
        filo(k, curva(artiglio), [3.6, 3.0, 1.7, .15], A.guscio)
        filo(k, curva([(x, y, z + 2.4) for x, y, z in artiglio]), [.6, 1.1, .7, .1], A.perla)
        for g, r in ((-9, 89), (9, 89)):
            filo(k, curva([(*polare(77.5, a + g * .5), 6), (*polare(r, a + g * .9), 9), (*polare(98, a + g), 5)]), [1.6, 1.4, .7], A.perla)
        k.palla(*polare(89, a), 7.5, 3.4, A.viola)
        k.anello(*polare(89, a), 8.0, 4.6, .9, A.perla)
    # quattro culle per gli emettitori e i filamenti verso il mozzo
    for a in (0, 90, 180, 270):
        c = polare(86, a)
        k.palla(*c, 3, 13.0, A.fondo, (1, 1, .55))
        k.anello(*c, 9.0, 13.2, 1.9, A.perla)
        for q in (-1, 1):
            gemma(k, [polare(99, a + q * 7), polare(110, a + q * 4.5), polare(99, a + q * 2)], 7, 3.5, A.cri_c)
    for i in range(12):
        a = i * 30 + 15
        filo(k, curva([(*polare(r, a + g), -2) for r, g in ((55, -14), (64, -5), (73, 0))]), [.5, 1.3, 1.9], A.guscio)


@soggetto('harvester_node', DIR, 30, 30, pxu=3, verso=1, virate=(0,), relitto=True)
def harvester_node(k):
    A = Alieni(k)
    k.palla(0, 0, 0, 10.6, A.guscio, (1, 1, .55))
    k.palla(0, 0, 4.0, 6.6, A.cri_v)
    k.palla(0, 0, 10.0, 2.8, A.viola)
    k.palla(-.7, .7, 12.6, 1.0, A.bianco)
    for a in range(45, 360, 90):
        p = curva([(*polare(r, a + g), z) for r, g, z in ((13.4, -8, 3), (11, 6, 8), (7, 14, 10.6), (3.6, 16, 11.4))])
        filo(k, p, [2.4, 1.9, 1.0, .12], A.perla)
        k.palla(*polare(10.6, a + 45), 4.5, 1.5, A.ciano)


@soggetto('harvester_iris', DIR, 52, 52, pxu=3, verso=1, virate=(0,), detriti=False)
def harvester_iris(k):
    A = Alieni(k)
    k.palla(0, 0, -2, 23.6, A.fondo, (1, 1, .16))
    for i in range(6):
        a = i * 60
        fuori = [polare(23.6, a + g) for g in (0, 20, 40, 62)]
        dentro = [polare(23.6, a), polare(13, a + 18), polare(5.5, a + 50), polare(1.0, a + 92)]
        lama(k, fuori, dentro + [], 1.0 + i * .12, 3.2, A.scaglie if i % 2 else A.guscio, n=30)
        filo(k, curva([(*polare(r, a + g), z) for r, g, z in ((23.6, 0, 2), (13, 18, 4.6), (5.5, 50, 5), (1.4, 90, 4.6))]), [1.2, 1.0, .7, .15], A.perla)
        k.palla(*polare(18.0, a + 30), 4.6, 1.25, A.viola)
    k.anello(0, 0, 3.0, 23.6, 1.5, A.perla)
    k.palla(0, 0, 5.4, 2.0, A.ciano)


@soggetto('harvester_eye', DIR, 50, 50, pxu=3, verso=1, virate=(0,), detriti=False)
def harvester_eye(k):
    A = Alieni(k)
    k.anello(0, 0, 0, 22.0, 1.6, A.guscio)
    k.palla(0, 0, -1, 21.5, cristallo(k, '#5a1ed0', .45), (1, 1, .3))
    for r, z, m in ((17.0, 4.6, A.viola), (12.2, 6.0, A.ciano)):
        k.anello(0, 0, z, r, .75, m)
    for a in range(0, 360, 30):
        gemma(k, [polare(16, a - 5), polare(7, a), polare(16, a + 5), polare(20.5, a)], 4.4, 2.0, A.cri_v if a % 60 else A.cri_c)
    k.palla(0, 0, 4.0, 9.0, A.ciano, (1, 1, .45))
    k.palla(0, 0, 8.0, 5.2, A.bianco, (1, 1, .4))
    k.palla(-6, 6, 9.5, 1.6, A.bianco)


@figura('harvester_beam', DIR, 60, 200, pxu=3)
def harvester_beam(px):
    """Raggio traente da sommare allo sfondo: stretto e vivo sotto la nave, largo e leggero in fondo, con due spirali."""
    W, H = px
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = (x + .5) / W * 2 - 1, (y + .5) / H
    mezzo = .50 + .46 * v
    d = u / mezzo
    corpo = np.clip(1 - np.abs(d), 0, 1) ** .7
    orlo = np.exp(-((np.abs(d) - .82) / .09) ** 2)
    cuore = np.exp(-(d / .28) ** 2)
    spire = sum(np.exp(-((d - .8 * np.sin(v * 17 + f)) / .10) ** 2) * (.6 + .4 * np.cos(v * 17 + f)) for f in (0.0, np.pi))
    bande = .5 + .5 * np.sin(v * 62 + 2.2 * d * d)
    forza = np.clip((corpo * (.30 + .14 * bande) + orlo * .28 + cuore * .22 + spire * .30) * np.clip(1 - np.abs(d) ** 6, 0, 1), 0, 1)
    forza *= np.clip((1 - v) ** .75 * 1.15, 0, 1) * np.clip(v * 30, 0, 1)
    ciano, viola = np.array([60, 224, 255], np.float32), np.array([166, 72, 255], np.float32)
    m = np.clip(np.abs(d) * 1.1 + .25 * v, 0, 1)[..., None]
    c = ciano * (1 - m) + viola * m
    c += (np.array([235, 255, 255], np.float32) - c) * np.clip(cuore * (1 - v) * .8 + spire * .25, 0, 1)[..., None]
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), forza * 215]).astype(np.uint8), 'RGBA')


# ---------- hive_mind: nave madre e cervello vivo ----------
PARTI_M = [[-104, -10, 14], [104, -10, 14], [-74, 44, 14], [74, 44, 14], [-40, -62, 13], [40, -62, 13]]
_BRACCI = [(-58, 58, 104, 92, 0.0), (-22, 74, 96, 78, .35), (22, 74, 84, 78, .6), (58, 58, 76, 92, .85)]


@soggetto('hive_mind', DIR, 284, 214, pxu=3, verso=1, virate=(0,), relitto=True,
          voce=dict(parti=PARTI_M, nucleo=[0, 18, 24]),
          rig=[*[dict(sprite='hive_arm', x=x, y=y, z=0, angolo=a, lungo=L, moto='frusta', fase=f, ritmo=.45, ampiezza=42, sotto=True)
                 for x, y, a, L, f in _BRACCI],
               *[dict(sprite='hive_node', x=p[0], y=p[1], z=20, moto='pulsa', ritmo=1.1, fase=i / 6, ampiezza=.07, parte=i, morto='hive_node_dead')
                 for i, p in enumerate(PARTI_M)],
               dict(sprite='hive_eye', x=0, y=18, z=24, moto='mira'),
               dict(sprite='hive_shell', x=31, y=18, z=26, moto='fermo', porta=True),
               dict(sprite='hive_shell', x=-31, y=18, z=26, moto='fermo', porta=True, specchio=True)])
def hive_mind(k):
    A = Alieni(k)
    # ali: due grandi mezzelune che chiudono verso il giocatore
    lama(k, [(0, 66), (52, 80), (108, 62), (134, 18), (126, -34), (102, -76)],
         [(0, 6), (46, 24), (84, 18), (101, -8), (108, -40), (102, -76)], 0, 13, A.scaglie, n=80, spec=True)
    filo(k, curva([(x, y, 3) for x, y in ((0, 66), (52, 80), (108, 62), (134, 18), (126, -34), (102, -76))]), [1.5, 2.6, 3.0, 2.4, .5], A.perla, spec=True)
    filo(k, curva([(x, y, 6) for x, y in ((46, 24), (84, 18), (101, -8), (108, -40), (103, -70))]), [.4, 1.4, 1.4, 1.0, .2], A.ciano, spec=True)
    # piastre alte delle ali
    lama(k, [(50, 62), (92, 58), (118, 26), (116, -26)], [(50, 36), (80, 34), (92, 8), (116, -26)], 10, 7, A.guscio, spec=True)
    for a, b, c in (((48, 34), (74, 64), (86, 76)), ((74, 24), (105, 42), (122, 50)), ((92, 2), (119, 4), (135, 2)), ((99, -28), (116, -32), (127, -40))):
        filo(k, curva([(*a, 9), (*b, 17), (*c, 5)]), [2.4, 2.8, .8], A.perla, spec=True)
    for x, y in ((60, 62), (99, 50), (121, 17), (119, -22), (111, -48), (84, 45)):
        k.palla(x, y, 14, 2.8, A.ciano, spec=True)
    # lobi inferiori, che portano le culle basse
    lama(k, [(18, -26), (58, -18), (94, -38), (94, -76)], [(18, -64), (46, -60), (72, -70), (94, -76)], 5, 10, A.guscio, spec=True)
    filo(k, curva([(18, -64, 8), (46, -60, 9), (72, -70, 9), (94, -76, 6)]), [2.4, 2.2, 1.6, .4], A.perla, spec=True)
    # corona di guglie
    for base, mezzo, punta, r in (((12, 62), (18, 88), (8, 104), 5.0), ((34, 68), (46, 88), (38, 103), 4.6), ((62, 70), (80, 86), (78, 101), 4.4),
                                   ((92, 60), (112, 72), (118, 92), 4.2), ((118, 34), (135, 42), (139, 62), 3.6)):
        p = curva([(*base, 2), (*mezzo, 6), (*punta, 4)])
        filo(k, p, [r * 1.25, r * .85, .2], A.guscio, spec=True)
        filo(k, p[2:] + np.array([0, 0, r * .8]), [1.5, 1.1, .1], A.perla, spec=True)
        k.palla(*base, 9, r * .55, A.viola, spec=True)
    gemma(k, [(0, 106), (5.5, 80), (0, 64), (-5.5, 80)], 8, 7, A.cri_c)
    # la culla del cervello
    k.palla(0, 36, -2, 40, A.fondo, (1.28, 1.02, .28))
    cervello = k.pelle('#c23fa8', '#3a0c52', macchie='#6a35d8', vene=('#8ff4ff', 5.0, 2.0), grana=1.4, umido=1.0, bordo='#ffb0f4', scala=9, seme=11)
    piega = k.pelle('#f06ccc', '#7a1e80', macchie='#a050e8', grana=1.0, umido=1.0, bordo='#ffd8fa', scala=7, seme=12)
    # due emisferi, con le circonvoluzioni che serpeggiano sopra
    cx, cy, rx, ry, cz, rz = 20.0, 40.0, 20.5, 27.0, 8.0, 17.0
    for q in (1, -1):
        k.palla(q * cx, cy, cz, 1.0, cervello, (rx, ry, rz))
        for giro, (kk, onda, quanti) in enumerate(((.84, .10, 11), (.55, .15, 7), (.24, .22, 4))):
            a = np.linspace(0, 2 * np.pi, 150)
            m = kk * (1 + onda * np.sin(a * quanti + giro * 2 + q))
            x, y = q * cx + rx * m * np.cos(a), cy + ry * m * np.sin(a)
            z = cz + rz * np.sqrt(np.clip(1 - m * m, .03, 1)) + .4
            filo(k, np.stack([x, y, z], 1), [2.1 - giro * .15] * 2, piega)
    filo(k, curva([(0, 68, 21), (1.6, 56, 24), (-1.4, 46, 24), (0, 36, 22)]), [1.0, 1.5, 1.5, .8], A.viola)
    # cranio: l'arco di perla e le costole che scavalcano il cervello
    arcata = curva([(47, 8, 12), (52, 32, 16), (46, 57, 18), (27, 72, 18), (0, 76, 17)])
    filo(k, arcata, [2.4, 3.8, 4.0, 3.4, 3.0], A.perla, spec=True)
    filo(k, arcata * (1.13, 1.04, 1) + np.array([0, 1.5, -3]), [3.0, 5.0, 5.0, 4.0, 3.4], A.guscio, spec=True)
    for a, b, c, d in (((50, 46), (38, 46), (24, 52), (12, 47)), ((52, 28), (44, 30), (36, 24), (29, 34)), ((36, 66), (28, 58), (15, 64), (5, 60))):
        filo(k, curva([(*a, 15), (*b, 25), (*c, 27), (*d, 20)]), [2.6, 2.1, 1.3, .2], A.perla, spec=True)
    # l'orbita dell'occhio
    k.palla(0, -18, 4, 31, A.fondo, (1, 1, .36))
    k.anello(0, -18, 13, 31.5, 4.2, A.guscio)
    k.anello(0, -18, 16.4, 29.6, 1.6, A.perla)
    k.anello(0, -18, 14, 35.6, .9, A.viola)
    for q in (1, -1):
        # zigomi e sopracciglia del teschio
        lama(k, [(q * 6, 18), (q * 30, 12), (q * 48, -6), (q * 46, -30)], [(q * 6, 13), (q * 24, 3), (q * 34, -12), (q * 46, -30)], 15, 6, A.guscio)
        filo(k, curva([(q * 5, 18.5, 20), (q * 30, 12.5, 23), (q * 48, -6, 22), (q * 46, -30, 18)]), [1.6, 2.6, 2.2, .4], A.perla)
        filo(k, curva([(q * 34, -12, 14), (q * 66, -8, 16), (q * 92, -10, 15)]), [3.6, 2.8, 2.0], A.guscio)
        filo(k, curva([(q * 36, -8, 17), (q * 64, -2, 19), (q * 90, -5, 17)]), [.7, 1.0, .5], A.ciano)
        filo(k, curva([(q * 32, -34, 12), (q * 52, -40, 14), (q * 66, -43, 14)]), [4.2, 3.2, 2.4], A.guscio)
        # zanne che si chiudono davanti
        zanna = curva([(q * 22, -45, 10), (q * 46, -62, 13), (q * 46, -86, 11), (q * 30, -100, 8), (q * 12, -103, 5)])
        filo(k, zanna, [8.0, 6.6, 4.6, 2.6, .2], A.guscio)
        filo(k, zanna[4:] + np.array([0, 0, 4.2]), [2.2, 2.2, 1.5, .8, .1], A.perla)
        for x, y, x1, y1 in ((10, -52, 7, -72), (20, -55, 22, -79), (32, -63, 30, -84)):
            filo(k, curva([(q * x, y, 10), (q * (x + x1) / 2 + q * 1.5, (y + y1) / 2, 11), (q * x1, y1, 8)]), [3.0, 1.9, .1], A.perla)
        k.palla(q * 45, -67, 18, 2.6, A.viola)
        k.palla(q * 42, -84, 15, 2.0, A.viola)
    gemma(k, [(0, -47), (8, -56), (0, -79), (-8, -56)], 11, 7, A.cri_c)
    # culle delle sei parti
    for x, y, r in PARTI_M:
        k.palla(x, -y, 10, r + 2.5, A.fondo, (1, 1, .42))
        k.anello(x, -y, 16, r + 2.4, 2.2, A.perla)
        for a in (30, 150, 270):
            b = (lambda s, g: (x + polare(s, a + g)[0], -y + polare(s, a + g)[1]))
            filo(k, curva([(*b(r + 10, -14), 10), (*b(r + 6, 0), 17), (*b(r + 1, 16), 18)]), [2.8, 2.0, .2], A.guscio)


@soggetto('hive_node', DIR, 37, 37, pxu=3, verso=1, virate=(0,), relitto=True)
def hive_node(k):
    A = Alieni(k)
    sacco = k.pelle('#d03cc0', '#4a0e6a', vene=('#9ff6ff', 3.4, 3.0), grana=1.2, umido=1.0, bordo='#ffc4ff', scala=6, seme=21)
    k.anello(0, 0, 1, 11.6, 2.3, A.guscio)
    k.palla(0, 0, 1.0, 10.4, sacco, (1, 1, .7))
    gemma(k, [(0, 9.6), (4.4, 2), (0, -6), (-4.4, 2)], 8.6, 4.6, A.cri_c)
    for x, y, s in ((-6.0, -3.2, .75), (6.2, -3.6, .65)):
        gemma(k, [(x, y + 5 * s), (x + 3 * s, y), (x, y - 4.4 * s), (x - 3 * s, y)], 8.0, 3.0, A.cri_v)
    k.palla(0, 2.0, 13.4, 1.7, A.bianco)
    for a in (90, 210, 330):
        p = curva([(*polare(r, a + g), z) for r, g, z in ((15.4, -12, 3), (12.6, 4, 8), (8.6, 15, 10))])
        filo(k, p, [2.2, 1.6, .15], A.perla)
        k.palla(*polare(12.6, a + 60), 3.6, 1.5, A.ciano)


@soggetto('hive_eye', DIR, 56, 56, pxu=3, verso=1, virate=(0,), detriti=False)
def hive_eye(k):
    A = Alieni(k)
    bulbo = k.pelle('#d9cdf2', '#6b4a9c', vene=('#ff3fc0', 5.0, 1.6), grana=3.0, umido=1.0, bordo='#8a4ee8', scala=12, seme=31)
    k.palla(0, 0, 0, 26.4, bulbo, (1, 1, .55))
    k.palla(0, 2.6, 8.4, 17.0, cristallo(k, '#3a10a0', .25), (1, 1, .46))
    for a in range(0, 360, 15):
        x0, y0 = polare(7.0, a)
        x1, y1 = polare(14.6 if a % 30 else 16.0, a + 4)
        filo(k, [(x0, y0 + 2.6, 16.0), ((x0 + x1) / 2, (y0 + y1) / 2 + 2.6, 15.8), (x1, y1 + 2.6, 13.2)], [.9, .55, .1], A.ciano if a % 30 else A.viola)
    k.anello(0, 2.6, 13.2, 16.6, 1.0, A.viola)
    k.palla(0, 2.8, 13.6, 7.6, A.viola, (1, 1, .45))
    k.palla(0, 3.0, 17.0, 6.2, k.lucido('#05010c', ruvido=.04), (.34, 1.12, .2))
    k.palla(-6.0, 8.6, 17.6, 2.2, A.bianco)
    k.palla(-3.0, 11.0, 17.2, 1.0, A.bianco)


@soggetto('hive_shell', DIR, 40, 68, pxu=3, verso=1, virate=(0,), perno=(15.5, 0), detriti=False)
def hive_shell(k):
    """Mezza palpebra di guscio, quella di destra: bordo dritto verso il centro (a sinistra), cerniera sul bordo di fuori."""
    A = Alieni(k)
    curvo = [(-15.6, 31.4), (0, 28), (11, 17), (16, 0), (11, -17), (0, -28), (-15.6, -31.4)]
    mezzo = [(-15.6, 31.4), (-15.4, 18), (-15.2, 8), (-15.6, 0), (-15.2, -8), (-15.4, -18), (-15.6, -31.4)]
    lama(k, curvo, mezzo, 0, 9.5, A.scaglie, n=50, tondo=.55)
    filo(k, curva([(x, y, 1.0) for x, y in curvo]), [.6, 1.6, 2.0, 2.3, 2.0, 1.6, .6], A.perla)
    filo(k, curva([(x + .6, y * .97, 1.6) for x, y in mezzo]), [.3, 1.0, 1.0, 1.0, .3], A.viola)
    for i, (y, yf) in enumerate(((27, 12), (18, -2), (7, -17), (-5, -27))):
        filo(k, curva([(-14.0, y, 4), (-6, y - 2, 11.2), (3, (y + yf) * .5 - 1, 11.8), (13.0 - i * .2, yf * .55, 5)]), [2.6, 2.2, 1.3, .2], A.perla)
        k.palla(-10.5, y - 7.0, 9.6, 1.25, A.ciano)
    gemma(k, [(1, 9), (6.5, 0), (1, -11), (-2.5, 0)], 10.6, 3.4, A.cri_c)
    k.palla(13.6, 0, 3.0, 3.4, A.guscio)
    k.palla(13.6, 0, 6.0, 1.5, A.ciano)


@soggetto('hive_arm', DIR, 130, 22, pxu=3, verso=1, virate=(0,), detriti=False)
def hive_arm(k):
    """Cavo biomeccanico: radice a sinistra, punta a destra."""
    A = Alieni(k)
    x = np.linspace(-64, 55, 90)
    filo(k, [(v, 0, 0) for v in x], [6.6, 5.6, 4.2, 2.8, 1.7], A.guscio)
    for q in (1, -1):
        filo(k, [(v, q * (6.4 - (v + 64) * .035) * (.82 + .18 * np.sin(v * .5 + q)), 1.0) for v in x], [1.4, 1.1, .8, .5], A.fondo)
    for i in range(11):
        u = -61 + i * 10.6
        h = 8.6 - i * .55
        # vertebre di perla a freccia, con una luce fra l'una e l'altra
        for q in (1, -1):
            filo(k, curva([(u + 4.6, q * .5, h * .9), (u + 1.6, q * h * .72, h * .62), (u - 2.6, q * h, 1.0)], 8), [2.1 - i * .12, 1.5 - i * .08, .25], A.perla)
        k.palla(u + 7.0, 0, h * .62 + 1.4, 1.9 - i * .09, A.viola if i % 2 else A.ciano)
    for q in (1, -1):
        filo(k, curva([(52, q * 1.0, 1), (58, q * 5.0, 1.4), (64.4, q * 1.6, 1)]), [1.8, 1.3, .1], A.perla)
    k.palla(57.4, 0, 2, 2.6, A.viola)
