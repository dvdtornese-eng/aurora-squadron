"""Costruttore parametrico di aerei (Blender come modulo Python) per gli sprite di Aurora Squadron.

Ogni pezzo dell'aereo è una griglia (superficie parametrica): la stessa griglia dà la maglia 3D e la mappa delle
posizioni con cui si dipinge la texture «nello spazio» (mimetica, coccarde, pannelli, sporco), senza file esterni.
Misure in metri: x = destra, s = distanza dal muso verso la coda (y di Blender = -s), z = alto.
"""
import math
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image, ImageDraw, ImageFont

TAU = 2 * math.pi


# ------------------------------------------------------------------ utilità numeriche
def ss(a, b, x):
    """smoothstep"""
    t = np.clip((x - a) / (b - a + 1e-12), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, m):
    return a + (b - a) * m


def hexc(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], dtype=np.float32)


_LAT = {}


def noise(x, y, scale, seed=0, octaves=4, gain=.5):
    """rumore frattale in metri, circa −1..1"""
    out = np.zeros(np.broadcast(x, y).shape, np.float32)
    amp = 1.
    tot = 0.
    for o in range(octaves):
        k = (seed * 17 + o) % 9973
        if k not in _LAT:
            _LAT[k] = np.random.default_rng(k + 5).uniform(-1, 1, (96, 96)).astype(np.float32)
        f = 2 ** o / scale
        out += amp * map_coordinates(_LAT[k], [np.broadcast_to(y, out.shape) * f + 31.7 * o + seed, np.broadcast_to(x, out.shape) * f + 11.3 * o + seed * .37],
                                     order=1, mode='grid-wrap', prefilter=False)
        tot += amp
        amp *= gain
    return out / tot * 1.9


# ------------------------------------------------------------------ decalcomanie (PIL)
def font(px):
    for f in ('/usr/share/fonts/truetype/liberation/LiberationSansNarrow-Bold.ttf',
              '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',
              '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'):
        try:
            return ImageFont.truetype(f, px)
        except OSError:
            pass
    return ImageFont.load_default(px)


def dec_star(blue='#1d3a63', white='#f6f6f0'):
    n = 1024
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((8, 8, n - 8, n - 8), fill=blue)
    r1 = (n / 2 - 8) * .985
    r2 = r1 * .381966
    p = [(n / 2 + (r1 if i % 2 == 0 else r2) * math.sin(i * math.pi / 5),
          n / 2 - (r1 if i % 2 == 0 else r2) * math.cos(i * math.pi / 5)) for i in range(10)]
    d.polygon(p, fill=white)
    return im


def dec_hino(red='#d5201f', white='#f4f1e8', ring=.13):
    n = 1024
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((8, 8, n - 8, n - 8), fill=white if ring else red)
    k = n / 2 * ring
    d.ellipse((8 + k, 8 + k, n - 8 - k, n - 8 - k), fill=red)
    return im


def dec_text(t, col='#f2f2ec', px=300):
    f = font(px)
    b = f.getbbox(t)
    im = Image.new('RGBA', (b[2] - b[0] + 20, b[3] - b[1] + 20), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((10 - b[0], 10 - b[1]), t, font=f, fill=col)
    return im


# ------------------------------------------------------------------ griglie
class Grid:
    """superficie parametrica: pos[nu, nv, 3] in (x, s, z)"""

    def __init__(self, name, pos, fields=None, mat=None, flip=False):
        self.name, self.pos, self.fields, self.mat, self.flip = name, np.asarray(pos, np.float32), fields or {}, mat, flip
        self.paint = None
        self.tex = (512, 512)

    def maps(self, W, H):
        """mappe alla risoluzione della texture: U lungo nu (larghezza), V lungo nv (altezza)"""
        nu, nv, _ = self.pos.shape
        u = (np.arange(W) + .5) / W
        v = (np.arange(H) + .5) / H
        VV, UU = np.meshgrid(v, u, indexing='ij')
        co = [UU * (nu - 1), VV * (nv - 1)]
        f = lambda a: map_coordinates(a.astype(np.float32), co, order=1, mode='nearest', prefilter=False)
        T = Tex(W, H)
        T.U, T.V = UU.astype(np.float32), VV.astype(np.float32)
        T.X, T.S, T.Z = (f(self.pos[..., i]) for i in range(3))
        for k, a in self.fields.items():
            setattr(T, k, f(np.broadcast_to(a, (nu, nv))))
        return T


class Tex:
    """texture in lavorazione: colore, ruvidità, metallo, altezza"""

    def __init__(self, W, H):
        self.W, self.H = W, H
        self.col = np.ones((H, W, 3), np.float32) * .5
        self.rough = np.full((H, W), .5, np.float32)
        self.metal = np.zeros((H, W), np.float32)
        self.h = np.zeros((H, W), np.float32)
        self.D = np.full((H, W), 9., np.float32)   # distanza dalla linea di pannello più vicina (m)
        self.D2 = np.full((H, W), 9., np.float32)  # linee minori, solo da vicino
        self.alpha = np.ones((H, W), np.float32)
        self.LW = .02
        self.wear, self.pl = 1., None
        self.fine = False      # True per l'hangar: linee sottili e più marcate

    def put(self, c, m, rough=None, metal=None):
        c = hexc(c) if isinstance(c, str) else np.asarray(c, np.float32)
        m = np.clip(m, 0, 1).astype(np.float32)
        self.col += (c - self.col) * m[..., None]
        if rough is not None:
            self.rough += (rough - self.rough) * m
        if metal is not None:
            self.metal += (metal - self.metal) * m

    def line(self, d, on=None, k=1.):
        """linea di pannello; k = peso (sotto 1 si vede solo da vicino)"""
        d = np.abs(d)
        if on is not None:
            d = np.where(on, d, 9.)
        if k < 1:
            if self.fine:
                self.D2 = np.minimum(self.D2, d)
            return
        self.D = np.minimum(self.D, d)

    def cut(self, d, on=None, w=None, dark=.72):
        """solco marcato (cerniere delle parti mobili)"""
        w = w or self.LW * 1.25
        m = 1 - ss(w * .35, w, np.abs(d))
        if on is not None:
            m = m * on
        self.col *= (1 - dark * m)[..., None]
        self.h -= m * .012

    def decal(self, im, u, v, size, on=None, wear=0., seed=3, rough=None, aspect=None):
        """timbra un'immagine RGBA: u verso destra, v verso il basso, in metri dal centro; size = altezza"""
        a = np.asarray(im.convert('RGBA'), np.float32) / 255
        h, w = a.shape[:2]
        k = h / size
        co = [v * k + h / 2, u * k + w / 2]
        al = map_coordinates(a[..., 3], co, order=1, mode='constant', cval=0, prefilter=False)
        if on is not None:
            al = al * on
        if wear:
            n = noise(self.X * 1 + self.Z, self.S, .16, seed, 4)
            al = al * (1 - wear * ss(.35, .75, n))
        for i in range(3):
            c = map_coordinates(a[..., i], co, order=1, mode='nearest', prefilter=False)
            self.col[..., i] += (c - self.col[..., i]) * al
        if rough is not None:
            self.rough += (rough - self.rough) * al

    def finish(self):
        """linee di pannello con lavaggio scuro largo e solco sottile, bordo chiaro accanto"""
        w = self.LW
        for d, wash, ww, line in (((self.D, .10, 3.2, .46), (self.D2, .05, 3., .26)) if self.fine else ((self.D, .13, 2.6, .30),)):
            self.col *= (1 - wash * np.exp(-(d / (w * ww)) ** 2))[..., None]
            m = 1 - ss(w * .3, w * .75, d)
            self.col *= (1 - line * m)[..., None]
            self.h -= m * .01 * line * 2
            e = np.exp(-((d - w * 1.25) / (w * .55)) ** 2)
            self.col += (1 - self.col) * (.10 * e * line * 2)[..., None]
        self.col = np.clip(self.col, 0, 1)


def grid_mesh(g):
    import bpy
    nu, nv, _ = g.pos.shape
    co = g.pos.reshape(-1, 3).copy()
    co[:, 1] *= -1
    i = np.arange(nu * nv).reshape(nu, nv)
    a, b, c, d = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    q = np.stack([a, b, c, d] if not g.flip else [a, d, c, b], 1)
    me = bpy.data.meshes.new(g.name)
    me.vertices.add(len(co))
    me.vertices.foreach_set('co', co.ravel())
    me.loops.add(q.size)
    me.loops.foreach_set('vertex_index', q.ravel())
    me.polygons.add(len(q))
    me.polygons.foreach_set('loop_start', np.arange(0, q.size, 4))
    me.polygons.foreach_set('loop_total', np.full(len(q), 4))
    uvl = me.uv_layers.new(name='uv')
    uu = np.repeat(np.linspace(0, 1, nu), nv)
    vv = np.tile(np.linspace(0, 1, nv), nu)
    uvl.data.foreach_set('uv', np.stack([uu[q.ravel()], vv[q.ravel()]], 1).ravel())
    me.polygons.foreach_set('use_smooth', np.ones(len(q), bool))
    me.update(calc_edges=True)
    me.validate()
    return me


# ------------------------------------------------------------------ forme
def loft(name, st, nu=110, nv=65, cap0=0., cap1=0., x0=0., arc=(0, 1), keys=None):
    """corpo a sezioni superellittiche. st: righe (s, mezza larghezza, z alto, z basso, z della linea larga, n alto, n basso)"""
    st = np.array([list(r) + [0, 2, 2][len(r) - 4:] if len(r) < 7 else r for r in st], float)
    s0, s1 = st[0, 0], st[-1, 0]
    u = np.linspace(0, 1, nu)
    s = s0 + (s1 - s0) * (u - .28 * np.sin(TAU * u) / TAU * 2)  # più fitto alle estremità
    s = np.sort(np.concatenate([s, st[:, 0]]))
    f = [PchipInterpolator(st[:, 0], st[:, k])(s) for k in range(1, 7)]
    w, zt, zb, zc, nt, nb = f
    k = np.ones_like(s)
    if cap0:
        t = np.clip((s - s0) / cap0, 0, 1)
        k *= np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1))
    if cap1:
        t = np.clip((s1 - s) / cap1, 0, 1)
        k *= np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1))
    a = np.linspace(arc[0], arc[1], nv) * TAU - math.pi / 2   # parte dal ventre, sale a destra
    ca, sa = np.cos(a), np.sin(a)
    P = np.zeros((len(s), nv, 3))
    for i in range(len(s)):
        n = np.where(sa >= 0, nt[i], nb[i])
        x = np.sign(ca) * np.abs(ca) ** (2 / n) * w[i] * k[i]
        z = np.sign(sa) * np.abs(sa) ** (2 / n)
        z = zc[i] + np.where(sa >= 0, z * (zt[i] - zc[i]), z * (zc[i] - zb[i])) * k[i]
        P[i] = np.stack([x0 + x, np.full(nv, s[i]), z], 1)
    g = Grid(name, P, {'A': np.broadcast_to(np.degrees(a) % 360, (len(s), nv)), 'W': np.broadcast_to(w[:, None], (len(s), nv)),
                       'NZ': np.broadcast_to(sa, (len(s), nv))})
    g.f = lambda q: [PchipInterpolator(st[:, 0], st[:, k])(q) for k in range(1, 7)]
    return g


def rev(name, prof, x0=0., z0=0., nv=49, sx=1., sz=1., n=60, smooth=True):
    """solido di rotazione attorno all'asse del volo. prof: (s, r) in ordine lungo il profilo"""
    p = np.array(prof, float)
    if smooth:
        t = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        q = np.linspace(0, t[-1], n)
        p = np.stack([PchipInterpolator(t, p[:, 0])(q), PchipInterpolator(t, p[:, 1])(q)], 1)
    a = np.linspace(0, TAU, nv) - math.pi / 2
    P = np.stack([x0 + p[:, 1:2] * np.cos(a) * sx, np.repeat(p[:, :1], nv, 1), z0 + p[:, 1:2] * np.sin(a) * sz], 2)
    return Grid(name, P, {'A': np.broadcast_to(np.degrees(a) % 360, P.shape[:2]), 'R': np.repeat(p[:, 1:2], nv, 1)}, flip=p[0, 0] > p[-1, 0])


def surface(name, pts, tip0, z=0., dihedral=None, tc=(.15, .10), n_tip=2.2, m_tip=.42, nx=121, nc=26, vert=False,
            x0=0., fillet=0., camber=.03, half=False, thick=1.75):
    """ala o piano di coda. pts: (x, s bordo d'attacco, s bordo d'uscita); da tip0 in poi l'estremità si arrotonda.
    vert=True: deriva (x = altezza)."""
    p = np.array(pts, float)
    b = p[-1, 0]
    u = np.linspace(0 if (vert or half) else -1, 1, nx)
    x = b * np.sin(u * math.pi / 2)
    ax = np.abs(x)
    ax = np.minimum(ax, b * .99995)
    le = PchipInterpolator(p[:, 0], p[:, 1])(ax) if len(p) > 2 else np.interp(ax, p[:, 0], p[:, 1])
    te = PchipInterpolator(p[:, 0], p[:, 2])(ax) if len(p) > 2 else np.interp(ax, p[:, 0], p[:, 2])
    if fillet:
        te = te + fillet * np.exp(-((ax / .8) ** 2))
    m = le + (te - le) * m_tip
    t = np.clip((ax - tip0) / (b - tip0), 0, 1)
    f = (1 - t ** n_tip) ** (1 / n_tip)
    le, te = m + (le - m) * f, m + (te - m) * f
    ch = te - le
    c = .5 - .5 * np.cos(np.linspace(0, math.pi, nc))
    c2 = np.concatenate([c[::-1], c[1:]])
    up = np.concatenate([np.ones(nc), -np.ones(nc - 1)])
    yt = 5 * (.2969 * np.sqrt(c2) - .126 * c2 - .3516 * c2 ** 2 + .2843 * c2 ** 3 - .1036 * c2 ** 4)
    th = np.interp(ax, [0, b], tc) * thick
    root = np.exp(-(ax / .75) ** 2) if fillet else 0
    zz = np.zeros_like(ax)
    if dihedral:
        for a0, deg in dihedral:                 # (x da cui parte, gradi)
            zz += np.maximum(ax - a0, 0) * math.tan(math.radians(deg))
    P = np.zeros((nx, len(c2), 3))
    cam = 4 * camber * c2 * (1 - c2)
    Zs = (up * yt)[None] * (th * ch)[:, None] * (1 + .25 * np.asarray(root))[..., None] + (0 if vert else cam[None] * ch[:, None])
    Ss = le[:, None] + c2[None] * ch[:, None]
    if vert:
        P[..., 0], P[..., 1], P[..., 2] = x0 + Zs, Ss, z + x[:, None]
    else:
        P[..., 0], P[..., 1], P[..., 2] = x0 + np.repeat(x[:, None], len(c2), 1), Ss, z + zz[:, None] + Zs
    F = {'c': np.repeat(c2[None], nx, 0), 'chord': np.repeat(ch[:, None], len(c2), 1), 'up': np.repeat(up[None], nx, 0),
         'q': np.repeat(x[:, None], len(c2), 1), 'le': np.repeat(le[:, None], len(c2), 1), 'te': np.repeat(te[:, None], len(c2), 1)}
    g = Grid(name, P, F, flip=vert)
    g.span = b
    g.at = lambda q: (np.interp(abs(q), ax[ax.argsort()], le[ax.argsort()]), np.interp(abs(q), ax[ax.argsort()], te[ax.argsort()]),
                      z + np.interp(abs(q), ax[ax.argsort()], zz[ax.argsort()]))
    return g


def tube(name, p0, p1, r0, r1=None, nv=14, sx=1.):
    """tubo tra due punti (x, s, z), con le estremità chiuse; sx schiaccia lungo la direzione trasversale (montanti profilati)"""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    r1 = r0 if r1 is None else r1
    d = p1 - p0
    d /= np.linalg.norm(d)
    ref = np.array([0, 1., 0]) if abs(d[1]) < .9 else np.array([1., 0, 0])
    e1 = ref - d * ref.dot(d)
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(d, e1)
    a = np.linspace(0, TAU, nv)
    ring = lambda p, r: p + r * (np.cos(a)[:, None] * e1 + np.sin(a)[:, None] * e2 * sx)
    return Grid(name, np.stack([ring(p0, 1e-4), ring(p0, r0), ring(p0, r0), ring(p1, r1), ring(p1, r1), ring(p1, 1e-4)]))


def blob(name, c, r, nu=17, nv=25):
    """ellissoide"""
    a = np.linspace(0, math.pi, nu)[:, None]
    b = np.linspace(0, TAU, nv)[None]
    r = np.broadcast_to(r, 3)
    return Grid(name, np.stack([c[0] + r[0] * np.sin(a) * np.cos(b), c[1] - r[1] * np.cos(a) * np.ones_like(b), c[2] + r[2] * np.sin(a) * np.sin(b)], 2))
