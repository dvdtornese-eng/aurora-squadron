"""Pezzi comuni degli aerei (cofani, motori, tettucci, piloti, eliche) e la verniciatura con lo sporco."""
import math
import numpy as np
from aerei_base import *

STAR = dec_star()
HINO = dec_hino('#b8130f', ring=0)
HINO_W = dec_hino('#b8130f', ring=.12)


class Plane:
    def __init__(self, name, span, length, **kw):
        self.name, self.span, self.length = name, span, length
        self.parts = []          # griglie con pittura
        self.props = []          # (x, s, z, raggio, pale, nazione, ogiva)
        self.guns, self.exh, self.info = [], [], {}
        self.wear = 1.
        self.rim = .36
        self.LW = kw.get('LW', .035)
        self.TS = kw.get('TS', 1.)        # scala della texture
        self.hangar = kw.get('hangar', False)

    def add(self, g, paint=None, tex=(512, 256), mat=None):
        """paint(T) dipinge; mat = (colore, ruvidità, metallo) per i pezzi in tinta unita"""
        g.paint, g.tex, g.mat = paint, (max(32, int(tex[0] * self.TS)), max(32, int(tex[1] * self.TS))), mat
        self.parts.append(g)
        return g


# ------------------------------------------------------------------ verniciatura
def base_coat(T, lv, up, x, seed=0):
    T.pl.rim = lv.get('rim', .36)
    _base_coat(T, lv, up, x, seed)


def _base_coat(T, lv, up, x, seed=0):
    """colore di sopra e di sotto, con variazioni di tono; up = maschera 0..1 della faccia superiore"""
    top = hexc(lv['top'])
    T.col[:] = hexc(lv['bot'])
    c = np.broadcast_to(top, T.col.shape).copy()
    if lv.get('camo'):
        for col, m in lv['camo'](x, T.S, T.Z, T):
            c += (hexc(col) - c) * np.clip(m, 0, 1)[..., None]
    T.col += (c - T.col) * up[..., None]
    T.rough[:] = lv.get('rough', .46)
    T.metal[:] = lv.get('metal', 0.)


def tone(T, x, y, seed, amt=.09):
    """sole e macchie grandi: rende viva la superficie"""
    n = noise(x, y, 1.9, seed, 4)
    n2 = noise(x * 2.2, y * .35, .5, seed + 9, 4)     # striature nel verso dell'aria
    T.col *= (1 + amt * n + amt * .55 * n2)[..., None]
    T.rough += .07 * noise(x, y, .6, seed + 4, 3)


def panels(T, u, v, ub, vb, seed, amt=.05):
    """ogni pannello ha un tono appena diverso"""
    r = np.random.default_rng(seed)
    iu, iv = np.digitize(u, ub), np.digitize(v, vb)
    k = r.uniform(-1, 1, (len(ub) + 1, len(vb) + 1)).astype(np.float32)
    T.col *= (1 + amt * k[iu, iv])[..., None]
    T.rough += .05 * k[iu, iv]


def chips(T, m, x, y, seed, col='#b9bfc0', th=.62, scale=.16):
    m = m * T.wear
    """scrostature: metallo scoperto dove la maschera m è alta"""
    n = noise(x, y, scale, seed, 4) + m * .95 - .55
    k = ss(th - .06, th + .05, n) * (m > .02)
    T.put(col, k * .9, .34, .85)


def wing_paint(lv, b, ribs=(), chords=(.16, .36, .64), ail=None, flap=None, hinge=.76, roundel=None, seed=1, walk=None,
               guns=(), stain=(), extra=None, wear=1., tip=None, lead=None, rivets=True, var=.05, trim=True):
    """ali e piani di coda. ribs: posizioni in apertura; ail/flap: (x1, x2); roundel: (img, x, c, diametro, anche sotto)"""

    def f(T):
        x, ax = T.q, np.abs(T.q)
        up = ss(-.02, .02, T.up * (T.c * T.chord - .015 * 0) + (T.c < .004) * .0)
        up = np.where(T.up > 0, 1., 0.)
        base_coat(T, lv, up, x, seed)
        side = np.sign(x)
        ub = np.concatenate([-np.array(ribs)[::-1], ribs]) if len(ribs) else np.array([0.])
        vb = np.array(chords)
        key = np.where(T.up > 0, T.c, T.c + 2)
        panels(T, x, key, ub, np.concatenate([vb, [1.5], vb + 2]), seed + 3, var)
        tone(T, x, T.S, seed)
        fwd = T.c < hinge
        for i, r in enumerate(ribs):
            T.line(ax - r, fwd, .5 if i % 3 else 1)
        for i, c in enumerate(chords):
            T.line((T.c - c) * T.chord, ax < b * .97, .5 if i % 2 else 1)
        if rivets:
            d = np.full_like(ax, 9)
            for i, c in enumerate(np.arange(.08, hinge, .085)):
                d = np.minimum(d, np.abs(T.c - c) * T.chord)
            dots = (1 - ss(.006, .014, d)) * (.5 + .5 * np.cos(x * TAU / .055))
            T.col *= (1 - .16 * dots)[..., None]
        # parti mobili
        for seg, fabric in ((ail, True), (flap, False)):
            if not seg:
                continue
            a, z = seg
            on = (ax > a) & (ax < z) & (T.c > hinge - .06)
            inn = (ax > a) & (ax < z) & (T.c > hinge)
            T.cut((T.c - hinge) * T.chord, on, T.LW * 1.5, .62)
            for e in (a, z):
                T.cut(ax - e, T.c > hinge, T.LW * 1.2, .55)
            if fabric:                              # tela sulle centine
                T.col *= (1 + inn * (.035 + .045 * np.cos(ax * TAU / .30)))[..., None]
                T.rough += inn * .12
                if trim:
                    T.cut((T.c - hinge - .5 * (1 - hinge)) * T.chord, inn & (ax > a) & (ax < a + (z - a) * .35), T.LW, .5)
        if walk:                                    # passerella antiscivolo alla radice
            a, z = walk
            m = ss(a, a + .03, ax) * (1 - ss(z - .03, z, ax)) * (T.c < hinge) * (T.c > .05) * (T.up > 0)
            T.put('#33393d', m * (.5 if T.fine else .30), .85)
        if tip:
            T.put(tip[0], ss(tip[1], tip[1] + .02, ax))
        if lead:                                    # bordo d'attacco giallo giapponese
            col, a, z, cc = lead
            m = (ax > a) * (ax < z) * (1 - ss(cc - .01, cc, T.c))
            T.put(col, m)
        for im, rx, rc, dia, under in ([] if roundel is None else roundel):
            for sgn in (-1, 1):
                i = np.argmin(np.abs(T.X[0] - 0)) if False else None
                on = np.where(T.up > 0, 1., 1. if under else 0.) * (np.sign(x) == sgn)
                sc = f.center(rx, rc)
                T.decal(im, (x - sgn * rx), (T.S - sc), dia, on, wear=.22 * wear * T.wear ** 2, seed=seed + 7, rough=.5)
        if extra:
            extra(T, x, ax)
        T.finish()
        # sporco, usura, gas di scarico
        for (sx, w, c0, k) in stain:
            d = np.abs(x - sx) / w
            n = 1 + .5 * noise(x * 3, T.S * .4, .5, seed + 21, 3)
            m = np.exp(-(d * (1.15 - .35 * T.c)) ** 2) * ss(c0, c0 + .08, T.c) * (1 - .55 * ss(.5, 1.05, T.c)) * n * k * (T.up > 0)
            T.put('#23211f', np.clip(m, 0, .8), .8)
        for gx in guns:
            d = np.hypot((ax - gx), np.maximum(0, .0))
            m = (np.abs(ax - gx) < .035) * (T.c < (.004 if T.fine else .02))
            T.put('#0e0f10', m)
            if T.fine:                              # da vicino: solo un velo di fumo dietro la bocca
                m = np.exp(-((ax - gx) / .045) ** 2) * (T.up > 0) * (1 - ss(.0, .16, T.c)) * .30
            else:
                m = np.exp(-((ax - gx) / .05) ** 2) * (T.c < .35) * (T.up > 0) * (1 - ss(.05, .35, T.c)) * .5
            T.put('#1d1d1e', m)
        grime = ss(.1, .9, noise(x, T.S, .7, seed + 31, 5))
        T.col *= (1 - .10 * grime)[..., None]
        T.col *= (1 - .30 * np.exp(-(ax / (b * .15)) ** 2))[..., None]     # più scuro alla radice
        T.col *= (1.05 - .20 * T.c ** 1.5)[..., None]                       # sfuma verso il bordo d'uscita
        m = np.exp(-T.c * T.chord / .055)
        chips(T, m * wear, x * 1., T.S * .7, seed + 41, th=.50, scale=.22)
        if walk:
            chips(T, .36 * wear * np.exp(-((ax - (walk[0] + walk[1]) / 2) / .4) ** 2) * (T.up > 0), x, T.S, seed + 43, th=.64, scale=.09)
        chips(T, .28 * wear * np.exp(-(T.D / .05) ** 2), x, T.S, seed + 47, th=.66, scale=.1)
        T.col *= (1 + .16 * np.exp(-T.c * T.chord / .12) * (T.up > 0))[..., None]   # filo di luce sul bordo d'attacco
    f.center = None
    return f


def fus_paint(lv, rings=(), angs=(20, 55, 125, 160, 200, 340), split=-.12, seed=2, cockpit=None, bands=(), roundel=None,
              decals=(), stain=(), extra=None, wear=1., anti=None, var=.05, soft=.10, belly_grime=True):
    """fusoliere, gondole, galleggianti. split: seno dell'angolo dove finisce il colore di sopra"""

    def f(T):
        n = noise(T.S, T.Z, .5, seed, 3)
        up = ss(split - soft, split + soft, T.NZ + .06 * n)
        base_coat(T, lv, up, T.X, seed)
        panels(T, T.S, T.A, np.array(rings) if len(rings) else np.array([0.]), np.array(sorted(angs)), seed + 3, var)
        tone(T, T.X + T.Z * .7, T.S, seed)
        for i, r in enumerate(rings):
            T.line(T.S - r, None, .5 if i % 2 else 1)
        for a in angs:
            T.line(np.abs((T.A - a + 180) % 360 - 180) * T.W * math.pi / 180, None, .5 if a not in (20, 160) else 1)
        for (a, z, col) in bands:
            T.put(col, (T.S > a) * (T.S < z) * 1., .5)
        if anti:                                 # antiriflesso nero davanti al parabrezza
            a, z, wd = anti
            T.put('#2c3338', .8 * ss(a, a + .02, T.S) * (1 - ss(z - .02, z, T.S)) * (T.NZ > 0) * (1 - ss(wd - .03, wd, np.abs(T.X - f.x0))), .75)
        for im, sc, zc, dia in ([] if roundel is None else roundel):
            for sgn in (-1, 1):
                T.decal(im, sgn * (sc - T.S), -(T.Z - zc), dia, (np.sign(T.X - f.x0) == sgn) * 1., wear=.3 * wear, seed=seed + 5)
        for (im, sc, zc, h, sides) in decals:
            for sgn in sides:
                T.decal(im, sgn * (sc - T.S) * 1., -(T.Z - zc), h, (np.sign(T.X - f.x0) == sgn) * 1., wear=.25 * wear, seed=seed + 6)
        if extra:
            extra(T)
        if cockpit:
            a, z, wd = cockpit
            m = ss(a, a + .05, T.S) * (1 - ss(z - .05, z, T.S)) * (T.NZ > 0) * (1 - ss(wd - .02, wd, np.abs(T.X - f.x0)))
            T.put('#161b18', m, .8)
        T.finish()
        for (s0, z0, w, L, k) in stain:          # scie di scarico sulle fiancate
            d = np.abs(T.Z - z0 - .02 * (T.S - s0)) / (w * (1 + .5 * np.clip(T.S - s0, 0, 9)))
            nn = 1 + .5 * noise(T.S * .4, T.Z * 3, .5, seed + 21, 3)
            m = np.exp(-d ** 2) * ss(s0, s0 + .06, T.S) * np.exp(-np.clip(T.S - s0, 0, 99) / L) * k * nn
            T.put('#211f1d', np.clip(m, 0, .85), .8)
        if belly_grime:
            T.put('#3a372f', .45 * ss(.35, 1., -T.NZ) * ss(-.3, .8, noise(T.X * 2, T.S * .3, .5, seed + 23, 4)))
        T.col *= (1 - .10 * ss(.1, .9, noise(T.X + T.Z, T.S, .7, seed + 31, 5)))[..., None]
        chips(T, .30 * wear * np.exp(-(T.D / .05) ** 2), T.X + T.Z, T.S, seed + 47, th=.66, scale=.1)
    f.x0 = 0.
    return f


def wing_with(pl, g, paint, tex):
    """collega il centro delle coccarde alla pianta vera dell'ala"""
    def center(x, c):
        a, b, _ = g.at(x)
        return a + (b - a) * c
    paint.center = center
    pl.add(g, paint, tex)
    return g


# ------------------------------------------------------------------ motore stellare, cofano, scarichi
def radial_engine(pl, x, s, z, R, col=('#8b8f8e', .42, .55), n=9):
    pl.add(rev('eng_back', [(s + .32, .01), (s + .30, R * .98)], x, z, smooth=False), mat=('#1c1e1f', .8, 0))
    s -= .10
    for i in range(n):
        a = i * TAU / n + .2
        c, si = math.cos(a), math.sin(a)
        pl.add(tube('cyl', (x + c * R * .34, s + .17, z + si * R * .34), (x + c * R * .90, s + .17, z + si * R * .90), R * .17, R * .15), mat=col)
        pl.add(tube('rod', (x + c * R * .30, s + .06, z + si * R * .30), (x + c * R * .86, s + .09, z + si * R * .86), R * .026), mat=('#1c1c1d', .4, .5))
    pl.add(rev('gear', [(s - .06, .005), (s - .04, R * .16), (s + .02, R * .28), (s + .16, R * .36), (s + .25, R * .38)], x, z), mat=('#77807f', .42, .5))


def cowl(pl, x, z, prof, paint, tex=(384, 512), sx=1., sz=1., rin=None):
    """cofano: profilo esterno da dietro verso il labbro e poi dentro"""
    g = rev('cowl', prof, x, z, sx=sx, sz=sz, n=70, nv=73)
    paint.x0 = x
    pl.add(g, paint, tex)
    return g


def cowl_paint(lv, s0, s1, col=None, lip=None, flaps=None, rings=(), seed=5, wear=1., band=None, extra=None, split=-.12, rin=0., n_ang=6, z0=0.):
    """flaps=(s, n): flabelli di raffreddamento; lip=(s, colore) labbro d'altro colore"""

    def f(T):
        nz = np.sin(np.radians(T.A))
        T.NZ = nz
        T.W = T.R
        L = dict(lv)
        if col:
            L['top'] = L['bot'] = col
            L['camo'] = None
        base_coat(T, L, ss(split - .1, split + .1, nz), T.X, seed)
        tone(T, T.X + T.Z * .7, T.S, seed, .07)
        for r in rings:
            T.line(T.S - r)
        for i in range(n_ang):
            T.line(np.abs((T.A - (30 + 360 / n_ang * i) + 180) % 360 - 180) * T.R * math.pi / 180, T.S < (flaps[0] if flaps else 99), .5)
        if flaps:
            a, n = flaps
            T.cut(T.S - a, None, T.LW * 1.5, .75)
            k = np.abs(((T.A / 360 * n) % 1) - .5) * 360 / n * T.R * math.pi / 180
            k = (180 / n * T.R * math.pi / 180) - k
            T.cut(k, T.S > a, T.LW, .65)
            T.col *= (1 - .18 * (T.S > a))[..., None]
        if band:
            T.put(band[2], (T.S > band[0]) * (T.S < band[1]) * 1.)
        if lip:
            T.put(lip[1], 1 - ss(lip[0] - .01, lip[0] + .01, T.S), .35, lip[2] if len(lip) > 2 else 0)
        if extra:
            extra(T)
        T.finish()
        chips(T, .5 * wear * np.exp(-np.clip(T.S - s0, 0, 9) / .10), T.X * 1.3 + T.Z, T.S, seed + 41, th=.52, scale=.14)
        chips(T, .30 * wear * np.exp(-(T.D / .05) ** 2), T.X + T.Z, T.S, seed + 47, th=.66, scale=.1)
        inside = T.U > f.uin
        T.put('#1b1d1c', inside * 1., .8, 0)
    f.x0 = 0.
    f.uin = .84
    return f


def stub(pl, x, s, z, out, L=.28, r=.055, ang=0., sx=1.):
    """tubo di scarico che esce verso dietro; out = ±1 lato"""
    pl.add(tube('scarico', (x, s, z), (x + out * L * .35, s + L, z + ang * L), r, r * 1.05, sx=sx), mat=('#4a3527', .6, .75))
    pl.add(blob('scarico_b', (x + out * L * .36, s + L * 1.02, z + ang * L), (r * .8, .01, r * .8 * sx), 7, 11), mat=('#0b0a0a', .9, 0))
    pl.exh.append((x + out * L * .35, s + L, z))


# ------------------------------------------------------------------ pilota, tettuccio, elica
def pilot(pl, x, s, z, k=1., nat='us', gunner=False):
    """busto e testa; k ingrandisce un poco perché si legga da piccolo"""
    vest = ('#c9a531', .8, 0) if nat == 'us' else ('#6d5a38', .85, 0)
    suit = ('#7c6c48', .9, 0) if nat == 'us' else ('#4f4630', .9, 0)
    pl.add(blob('busto', (x, s + .02, z + .02), (.25 * k, .15 * k, .20 * k)), mat=suit)
    pl.add(blob('giub', (x, s - .05, z + .06), (.17 * k, .13 * k, .16 * k)), mat=vest)
    pl.add(blob('testa', (x, s, z + .30 * k), (.115 * k, .135 * k, .15 * k)), mat=('#5a3b24', .6, 0))
    d = 1 if gunner else -1
    pl.add(blob('viso', (x, s + d * .062 * k, z + .28 * k), (.085 * k, .09 * k, .105 * k)), mat=('#c08f6c', .6, 0))
    pl.add(blob('occh', (x, s + d * .10 * k, z + .335 * k), (.095 * k, .055 * k, .035 * k)), mat=('#1d2a2f', .15, .2))
    if nat == 'jp':
        pl.add(blob('scia', (x, s + .12 * k, z + .17 * k), (.10 * k, .05 * k, .05 * k)), mat=('#ddd8cc', .9, 0))
    pl.add(tube('schienale', (x, s + d * -.19 * k, z - .15), (x, s + d * -.21 * k, z + .36 * k), .17 * k, .13 * k, sx=.25), mat=('#2e3a30', .7, .2))


def canopy(pl, st, frames, longs, lv, fw=.045, x0=0., arc=(.25, .75), cap0=0., cap1=0., base=.05, solid=(), tex=(640, 256), nu=80, fcol=None, tint=None):
    """vetri con telaio dipinto. frames: ordinate s dei montanti; longs: angoli in gradi (0 destra, 90 alto, 180 sinistra)"""
    st = [(r[0], r[1], r[2], r[3] - .05, r[3], r[4] if len(r) > 4 else 2.3, 2) for r in st]
    g = loft('vetro', st, nu=nu, nv=41, arc=(arc[0], arc[1]), x0=x0, cap0=cap0, cap1=cap1)
    # bordo che scende dentro la fusoliera: chiude lo spazio sotto i vetri
    lo = g.pos[:, [0, -1]].copy()
    lo[..., 2] -= .22 * float(np.max(g.pos[..., 0].max(1) - x0)) / .45
    g.pos = np.concatenate([lo[:, :1], g.pos, lo[:, 1:]], 1)
    g.fields = {k: np.concatenate([a[:, :1], a, a[:, -1:]], 1) for k, a in g.fields.items()}

    def f(T):
        c = hexc(fcol or lv['top'])
        T.col[:] = c
        tone(T, T.X, T.S, 5, .05)
        m = np.zeros_like(T.S)
        for q in frames:
            m = np.maximum(m, 1 - ss(fw * .42, fw * .58, np.abs(T.S - q)))
        for a in longs:
            m = np.maximum(m, 1 - ss(fw * .38, fw * .55, np.abs(T.A - a) * math.pi / 180 * T.W))
        m = np.maximum(m, 1 - ss(base * .9, base * 1.1, np.minimum(T.A, 180 - T.A) * math.pi / 180 * T.W))
        for a, z in solid:
            m = np.maximum(m, ss(a - .01, a + .01, T.S) * (1 - ss(z - .01, z + .01, T.S)))
        T.alpha = m
        T.col *= (.86 + .30 * m)[..., None]
        T.col = np.clip(T.col, 0, 1)
    pl.add(g, f, tex)
    g.glass = tint or (.34, .46, .50)
    return g


def blade_set(pl, x, s, z, R, n=3, ph=0., nat='us', wide=1., tipc=None):
    """pale ferme, solo per l'hangar"""
    tipc = tipc or ('#d9a521' if nat == 'us' else '#c23a22')
    body = '#2e3135' if nat == 'us' else '#5a3a2a'

    def f(T):
        T.col[:] = hexc(body)
        T.rough[:] = .34
        T.put(tipc, T.U > .905)
        chips(T, .5 * np.exp(-((T.V - .5) / .06) ** 2) * (T.U > .3), T.X + T.Z, T.Z * .6 - T.X, 7, th=.55, scale=.1)
    for i in range(n):
        a = ph + i * TAU / n
        r = np.linspace(.07, 1, 40)
        w = np.interp(r, [.07, .16, .35, .62, .86, .97, 1], [.05, .055, .098, .112, .088, .05, .004]) * R * wide
        tw = np.radians(np.interp(r, [0, .3, 1], [68, 46, 22]))
        t = np.interp(r, [.07, .2, .5, 1], [.5, .30, .12, .07]) * w
        q = np.linspace(0, TAU, 21)
        cs, th = np.cos(q), np.sin(q)
        P = np.zeros((40, 21, 3))
        for j in range(40):
            u = cs * w[j] * .5
            v = th * t[j] * .5
            tx, ty = u * math.cos(tw[j]) - v * math.sin(tw[j]), u * math.sin(tw[j]) + v * math.cos(tw[j])
            P[j, :, 0] = x + math.cos(a) * r[j] * R - math.sin(a) * tx
            P[j, :, 2] = z + math.sin(a) * r[j] * R + math.cos(a) * tx
            P[j, :, 1] = s + ty
        g = Grid('pala', P)
        g.blade = True
        pl.add(g, f, (256, 64))


def spinner(pl, x, z, prof, col, rough=.3, metal=.0, back=None):
    pl.add(rev('ogiva', prof, x, z, nv=37), mat=(col, rough, metal))


def fin(pl, pts, tip0, z, lv, x0=0., tc=(.10, .07), n_tip=2.3, rud=.62, seed=9, extra=None, tex=(512, 512), m_tip=.5, col=None):
    g = surface('deriva', pts, tip0, z, tc=tc, vert=True, x0=x0, nx=50, nc=18, n_tip=n_tip, m_tip=m_tip, camber=0)

    def f(T):
        base_coat(T, lv, np.ones_like(T.S), T.X, seed)
        if col:
            T.put(col, np.ones_like(T.S))
        tone(T, T.S, T.Z, seed)
        T.up = T.up * -1
        if extra:
            extra(T)
        T.line((T.c - .25) * T.chord, T.q < g.span * .9)
        for h in np.arange(.3, g.span, .42):
            T.line(T.q - h, T.c < rud)
        T.cut((T.c - rud) * T.chord, None, T.LW * 1.6, .75)
        T.col *= (1 + (T.c > rud) * (.02 + .04 * np.cos(T.q * TAU / .28)))[..., None]
        T.finish()
        chips(T, .8 * np.exp(-T.c * T.chord / .05), T.S, T.Z, seed + 3, th=.52)
    pl.add(g, f, tex)
    return g


def mast(pl, p0, p1, r=.02, col=('#3b4247', .5, .3)):
    pl.add(tube('asta', p0, p1, r, r * .6, nv=8), mat=col)


def glaze(T, m, ss_f=(), an_f=(), fw=.05, fcol='#6d776c', glass='#1b3440'):
    """vetrate dipinte sul corpo (musi e code dei bombardieri): m = zona, ss_f/an_f = telai"""
    T.put(glass, m, .10)
    fr = np.zeros_like(T.S)
    for q in ss_f:
        fr = np.maximum(fr, 1 - ss(fw * .4, fw * .6, np.abs(T.S - q)))
    for a in an_f:
        fr = np.maximum(fr, 1 - ss(fw * .4, fw * .6, np.abs((T.A - a + 180) % 360 - 180) * math.pi / 180 * T.W))
    T.put(fcol, fr * m, .5)


def float_body(pl, x, s0, s1, w, z, h, lv, seed=11, paint=None):
    """galleggiante: chiglia affilata, gradino, coda che sale"""
    L = s1 - s0
    st = [(s0, w * .55, z + h * .34, z - h * .10, z + h * .12, 2.6, 1.7), (s0 + .12 * L, w * .92, z + h * .5, z - h * .40, z + h * .1, 2.6, 1.6), (s0 + .35 * L, w, z + h * .55, z - h * .5, z + h * .05, 2.6, 1.6),
          (s0 + .60 * L, w * .92, z + h * .52, z - h * .42, z + h * .05, 2.6, 1.6), (s0 + .82 * L, w * .58, z + h * .44, z - h * .10, z + h * .1, 2.4, 1.7), (s1, w * .10, z + h * .32, z + h * .12, z + h * .2, 2, 2)]
    f = paint or fus_paint(lv, rings=np.arange(s0 + .6, s1, .9), angs=(90, 20, 160), split=-.5, seed=seed, belly_grime=False)
    f.x0 = x
    return pl.add(loft('galleggiante', st, cap0=.16 * L, cap1=.05 * L, x0=x, nu=80, nv=33), f, (512, 256))


def strut(pl, p0, p1, r=.06, col=('#7d8784', .5, .1)):
    pl.add(tube('montante', p0, p1, r, sx=.4), mat=col)


def nacelle(pl, x, z, s0, R, s1, lv, cowlc=None, spin='#8f9698', nat='jp', pr=None, w1=.25, stain=.7, tail_z=None, ztop=1., seed=13, flaps=True, n=9, flc=1.6):
    """gondola con motore stellare: cofano da s0, corpo rastremato fino a s1"""
    a = s0 + R * flc
    g = [(a - .35 * R, R * .92, z + R * .92, z - R * .92, z), (a + .2 * (s1 - a), R * .93, z + R * .90, z - R * 1.02, z), (a + .55 * (s1 - a), R * .80, z + R * .74, z - R * .95, z),
         (a + .82 * (s1 - a), R * .52, z + R * .45, z - R * .62, z), (s1, R * w1 * .5, z + R * .10, z - R * .18, z)]
    f = fus_paint(lv, rings=np.arange(a + .3, s1, max(.5, R * .9)), split=-.4, seed=seed, stain=[(a, z + R * .35, R * .30, (s1 - a) * .8, stain), (a, z - R * .4, R * .3, (s1 - a) * .8, stain)])
    f.x0 = x
    pl.add(loft('gondola', g, x0=x, nu=70, nv=41, cap1=.1 * (s1 - a)), f, (512, 256))
    p = [(a, R * .98), (a - R * .35, R * 1.03), (s0 + R * .75, R * 1.04), (s0 + R * .35, R * .98), (s0 + R * .08, R * .84), (s0, R * .74), (s0 + R * .06, R * .67), (s0 + R * .3, R * .63), (s0 + R * .9, R * .62)]
    cowl(pl, x, z, p, cowl_paint(lv, s0, a, col=cowlc, flaps=(a - R * .32, 14) if flaps else None, rings=(s0 + R * .8,), split=-.4), tex=(256, 384))
    radial_engine(pl, x, s0 + R * .35, z, R * .64, n=n)
    spinner(pl, x, z, [(s0 - R * .55, .01), (s0 - R * .48, R * .12), (s0 - R * .25, R * .26), (s0 + R * .1, R * .34), (s0 + R * .4, R * .34)], spin, .3, .6)
    pr = pr or R * 2.3
    pl.props.append((x, s0 - R * .12, z, pr))
    blade_set(pl, x, s0 - R * .12, z, pr, 3, .4 + x, nat)
