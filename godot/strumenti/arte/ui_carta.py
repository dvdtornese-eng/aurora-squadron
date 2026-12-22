#!/usr/bin/env python3
"""Carta nautica incisa della campagna (assets/ui/map/).

Uso:  python ui_carta.py [pacific] [solomons] [extra] [json]   (senza argomenti: tutto)
Serve: pycairo shapely numpy pillow scipy fonttools.
I dati si scaricano da soli nella cache (variabile CARTA_CACHE, predefinita /opt/gen/map/dl):
  - Natural Earth 10m (pubblico dominio): terre, isole minori, barriere, fiumi
  - Terrain Tiles su AWS, formato terrarium (SRTM, GMTED2010, ETOPO1): rilievo e fondali
  - IM Fell English, roman / italic / small caps (SIL OFL 1.1), da google/fonts
Proiezione di Mercatore: x = (lon - lon0) * pi/180 * R ;  y = (m(latN) - m(lat)) * R
con m(lat) = ln tan(45 + lat/2) e le longitudini contate verso est (0..360).
"""
import io, json, math, os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor

import cairo
import numpy as np
from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont
from PIL import Image
from scipy import ndimage
from shapely.geometry import box, shape
from shapely.affinity import translate
from shapely.validation import make_valid

QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.normpath(os.path.join(QUI, "..", "..", "assets", "ui", "map"))
CACHE = os.environ.get("CARTA_CACHE", "/opt/gen/map/dl")

INK = (42 / 255, 52 / 255, 64 / 255)          # #2A3440
CARTA = np.array([230, 216, 180], np.float32)  # #E6D8B4


# ---------------------------------------------------------------- sorgenti
def scarica(url, nome):
    p = os.path.join(CACHE, nome)
    if not os.path.exists(p) or os.path.getsize(p) == 0:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        req = urllib.request.Request(url, headers={"User-Agent": "carta-build/1.0"})
        dati = urllib.request.urlopen(req, timeout=120).read()
        open(p, "wb").write(dati)
    return p


def natural_earth(nome):
    u = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/"
    return json.load(open(scarica(u + nome + ".geojson", nome + ".geojson")))["features"]


class Font:
    FILE = {"r": "imfellenglish/IMFeENrm28P.ttf", "i": "imfellenglish/IMFeENit28P.ttf",
            "sc": "imfellenglishsc/IMFeENsc28P.ttf"}

    def __init__(self, k):
        u = "https://raw.githubusercontent.com/google/fonts/main/ofl/"
        f = TTFont(scarica(u + self.FILE[k], "font_%s.ttf" % k))
        self.gs, self.cmap = f.getGlyphSet(), f.getBestCmap()
        self.upm = f["head"].unitsPerEm

    def glifo(self, ch):
        return self.cmap.get(ord(ch), self.cmap.get(32))

    def avanzi(self, s, size, spazio):
        k = size / self.upm
        a = [self.gs[self.glifo(c)].width * k + spazio * size for c in s]
        return a, sum(a) - spazio * size


class Penna(BasePen):
    def __init__(self, ctx, gs):
        super().__init__(gs)
        self.c = ctx

    def _moveTo(self, p): self.c.move_to(*p)
    def _lineTo(self, p): self.c.line_to(*p)
    def _curveToOne(self, a, b, c): self.c.curve_to(*a, *b, *c)
    def _closePath(self): self.c.close_path()


FONT = {}


def testo(c, s, x, y, size, f="r", spazio=0.0, ang=0.0, curva=0.0, ancora="c",
          alfa=0.92, alone=0.75, colore=INK):
    """Testo disegnato come tracciati. curva = freccia dell'arco in px (positiva: verso l'alto)."""
    if f not in FONT:
        FONT[f] = Font(f)
    F = FONT[f]
    av, tot = F.avanzi(s, size, spazio)
    x0 = {"c": -tot / 2, "l": 0, "r": -tot}[ancora]
    k = size / F.upm
    c.save()
    c.translate(x, y)
    c.rotate(math.radians(ang))
    c.new_path()
    px = x0
    for ch, a in zip(s, av):
        g = F.glifo(ch)
        w = F.gs[g].width * k
        c.save()
        u = (px + w / 2) / (tot / 2 + 1e-6)
        dy = -curva * (1 - u * u)
        pend = math.atan2(2 * curva * u, tot / 2 + 1e-6) if curva else 0
        c.translate(px + w / 2, dy)
        c.rotate(pend)
        c.translate(-w / 2, size * 0.34)
        c.scale(k, -k)
        F.gs[g].draw(Penna(c, F.gs))
        c.restore()
        px += a
    if alone:
        c.set_source_rgba(*(CARTA / 255), alone)
        c.set_line_width(max(3.0, size * 0.16))
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        c.stroke_preserve()
    c.set_source_rgba(*colore, alfa)
    c.fill()
    c.restore()
    return tot


# ---------------------------------------------------------------- foglio
def merc(lat):
    return np.log(np.tan(np.pi / 4 + np.radians(lat) / 2))


class Foglio:
    def __init__(self, nome, lon0, latN, latS, W, H, z):
        self.nome, self.lon0, self.latN, self.latS, self.W, self.H, self.z = nome, lon0, latN, latS, W, H, z
        self.R = H / float(merc(latN) - merc(latS))
        self.ym = float(merc(latN))
        self.lon1 = lon0 + math.degrees(W / self.R)

    def x(self, lon):
        return (lon - self.lon0) * math.pi / 180 * self.R

    def y(self, lat):
        return (self.ym - float(merc(lat))) * self.R

    def xy(self, lon, lat):
        return self.x(lon), self.y(lat)

    def lat_di(self, y):
        return math.degrees(2 * math.atan(math.exp(self.ym - y / self.R)) - math.pi / 2)


# latS calcolate perché le dimensioni siano intere
PACIFICO = Foglio("pacific", 118.0, 58.0, -25.0, 4096, 4096, 6)
SALOMONE = Foglio("solomons", 144.0, -2.5, -19.0, 4096, 2762, 8)


def poligoni(g):
    if g.geom_type == "Polygon":
        yield g
    elif hasattr(g, "geoms"):
        for s in g.geoms:
            yield from poligoni(s)


def linee(g):
    if g.geom_type == "LineString":
        yield g
    elif hasattr(g, "geoms"):
        for s in g.geoms:
            yield from linee(s)


def ritaglia(f, nomi, fn):
    fin = box(f.lon0 - 1, f.latS - 1, f.lon1 + 1, f.latN + 1)
    out = []
    for n in nomi:
        for ft in natural_earth(n):
            g = shape(ft["geometry"])
            for dx in (0, 360):
                h = translate(g, xoff=dx) if dx else g
                b = h.bounds
                if b[2] < fin.bounds[0] or b[0] > fin.bounds[2] or b[3] < fin.bounds[1] or b[1] > fin.bounds[3]:
                    continue
                if not h.is_valid:
                    h = make_valid(h)
                out.extend(fn(h.intersection(fin)))
    return out


def anello(f, coords, rng, tremito=0.45, passo=3.0):
    """Coordinate geografiche -> pixel, con il lieve tremito della mano."""
    a = np.asarray(coords, float)[:, :2]
    p = np.empty_like(a)
    p[:, 0] = np.radians(a[:, 0] - f.lon0) * f.R
    p[:, 1] = (f.ym - merc(a[:, 1])) * f.R
    if len(p) < 3 or not tremito:
        return p
    seg = np.hypot(*np.diff(p, axis=0).T)
    s = np.concatenate([[0], np.cumsum(seg)])
    if s[-1] < passo * 6:
        return p
    n = int(s[-1] / passo)
    u = np.linspace(0, s[-1], n)
    q = np.stack([np.interp(u, s, p[:, 0]), np.interp(u, s, p[:, 1])], 1)
    j = ndimage.gaussian_filter1d(rng.normal(0, 1, (n, 2)), 1.0, axis=0) * tremito
    j[0] = j[-1] = 0
    return q + j


def traccia(c, p, chiudi=False):
    c.move_to(*p[0])
    for q in p[1:]:
        c.line_to(*q)
    if chiudi:
        c.close_path()


def superficie(W, H):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    return s, cairo.Context(s)


def componi(img, s):
    """Sovrappone una superficie cairo (premoltiplicata) all'immagine RGB float."""
    s.flush()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(s.get_height(), s.get_stride() // 4, 4)
    a = b[..., 3:4].astype(np.float32) / 255
    img *= 1 - a
    img += b[..., 2::-1]


def rumore(W, H, cella, seme):
    r = np.random.default_rng(seme)
    g = r.random((H // cella + 3, W // cella + 3)).astype(np.float32)
    z = ndimage.zoom(g, cella, order=3, prefilter=True)
    return z[:H, :W] - 0.5


def fondo_carta(W, H, seme):
    img = np.empty((H, W, 3), np.float32)
    img[:] = CARTA
    m = rumore(W, H, 420, seme) * 1.0 + rumore(W, H, 130, seme + 1) * 0.5 + rumore(W, H, 37, seme + 2) * 0.22
    img += m[..., None] * np.array([17, 18, 20], np.float32)
    g = np.random.default_rng(seme + 3).normal(0, 1, (H, W)).astype(np.float32)
    g = ndimage.gaussian_filter(g, 0.7)
    img += g[..., None] * 4.2
    return img


def rilievo(f):
    """Quote in metri (negative in mare) ricampionate sul foglio, dalle Terrain Tiles."""
    n = 2 ** f.z
    cache = os.path.join(CACHE, "dem_%s.npy" % f.nome)
    if os.path.exists(cache):
        return np.load(cache)
    tx = lambda lon: (lon + 180) / 360 * n
    ty = lambda m: (1 - m / math.pi) / 2 * n
    x0, x1 = int(tx(f.lon0)), int(tx(f.lon1))
    y0, y1 = int(ty(f.ym)), int(ty(f.ym - f.H / f.R))

    def uno(t):
        i, j = t
        u = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png" % (f.z, i % n, j)
        a = np.asarray(Image.open(scarica(u, "tiles/%d_%d_%d.png" % (f.z, i % n, j))).convert("RGB"), np.float32)
        return i, j, a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768

    mos = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256), np.float32)
    with ThreadPoolExecutor(8) as ex:
        for i, j, a in ex.map(uno, [(i, j) for i in range(x0, x1 + 1) for j in range(y0, y1 + 1)]):
            mos[(j - y0) * 256:(j - y0 + 1) * 256, (i - x0) * 256:(i - x0 + 1) * 256] = a
    lon = f.lon0 + np.degrees((np.arange(f.W) + 0.5) / f.R)
    m = f.ym - (np.arange(f.H) + 0.5) / f.R
    cx = (tx(lon) - x0) * 256 - 0.5
    cy = (ty(m) - y0) * 256 - 0.5
    yy, xx = np.meshgrid(cy, cx, indexing="ij")
    d = ndimage.map_coordinates(mos, [yy, xx], order=1, mode="nearest").astype(np.float32)
    np.save(cache, d)
    return d


# ---------------------------------------------------------------- ornamenti
def rosa(c, x, y, r, alfa=0.8, lettere=True):
    c.save()
    c.translate(x, y)
    c.set_line_cap(cairo.LINE_CAP_BUTT)
    ink = lambda a: c.set_source_rgba(*INK, a * alfa)
    lw = r / 260
    for rr, w in ((1.0, 2.0), (0.955, 0.8), (0.86, 1.4), (0.56, 0.8), (0.53, 1.6), (0.14, 1.4)):
        c.new_path(); c.arc(0, 0, r * rr, 0, 2 * math.pi)
        ink(0.9); c.set_line_width(max(0.7, w * lw * 1.2)); c.stroke()
    for g in range(0, 360, 2):
        a = math.radians(g)
        r0 = 0.875 if g % 10 == 0 else 0.915
        c.move_to(math.cos(a) * r * r0, math.sin(a) * r * r0)
        c.line_to(math.cos(a) * r * 0.955, math.sin(a) * r * 0.955)
        ink(0.75); c.set_line_width(max(0.6, lw * (1.6 if g % 10 == 0 else 0.8))); c.stroke()

    def punta(g, lung, largo, base):
        a = math.radians(g - 90)
        tip = (math.cos(a) * r * lung, math.sin(a) * r * lung)
        for lato, pieno in ((-1, True), (1, False)):
            b = a + lato * math.radians(largo)
            c.move_to(0, 0)
            c.line_to(math.cos(b) * r * base, math.sin(b) * r * base)
            c.line_to(*tip)
            c.close_path()
            if pieno:
                ink(0.92); c.fill_preserve()
            else:
                c.set_source_rgba(0.93, 0.87, 0.72, alfa); c.fill_preserve()
            ink(0.95); c.set_line_width(max(0.7, lw * 1.2)); c.stroke()

    for g in np.arange(11.25, 360, 22.5):
        punta(g, 0.55, 5.6, 0.2)
    for g in np.arange(22.5, 360, 45):
        punta(g, 0.70, 11, 0.24)
    for g in range(45, 360, 90):
        punta(g, 0.83, 17, 0.27)
    for g in range(0, 360, 90):
        punta(g, 1.10 if g == 0 else 1.03, 22, 0.30)
    c.new_path(); c.arc(0, 0, r * 0.085, 0, 2 * math.pi)
    c.set_source_rgba(0.93, 0.87, 0.72, alfa); c.fill_preserve(); ink(0.95); c.set_line_width(lw * 2); c.stroke()
    c.new_path(); c.arc(0, 0, r * 0.03, 0, 2 * math.pi); ink(0.95); c.fill()
    # giglio del nord
    c.save(); c.translate(0, -r * 1.14); s = r / 100; c.scale(s, s); ink(0.95)
    c.move_to(0, -20); c.curve_to(9, -9, 8, -2, 2.5, 7); c.line_to(-2.5, 7); c.curve_to(-8, -2, -9, -9, 0, -20); c.fill()
    for k in (-1, 1):
        c.move_to(k * 2, 7); c.curve_to(k * 5, -8, k * 19, -9, k * 15, 3)
        c.curve_to(k * 13, -3, k * 8, -2, k * 4, 8); c.close_path(); c.fill()
    c.rectangle(-9, 6, 18, 3.2); c.fill()
    c.restore()
    c.restore()
    if lettere:
        for t, g in (("E", 90), ("S", 180), ("W", 270)):
            a = math.radians(g - 90)
            testo(c, t, x + math.cos(a) * r * 1.15, y + math.sin(a) * r * 1.15, r * 0.17, "r", alfa=alfa, alone=0)


def rombi(c, f, x, y):
    lung = math.hypot(f.W, f.H)
    for k in range(32):
        a = k * math.pi / 16
        c.move_to(x, y)
        c.line_to(x + math.cos(a) * lung, y + math.sin(a) * lung)
        al, w = (0.30, 1.0) if k % 4 == 0 else (0.20, 0.8) if k % 2 == 0 else (0.13, 0.7)
        c.set_source_rgba(*((0.50, 0.24, 0.18) if k % 2 else INK), al)
        c.set_line_width(w)
        c.stroke()


def graticola(c, f, m):
    c.set_source_rgba(*INK, 0.25)
    c.set_line_width(0.9)
    for lon in range(int(f.lon0 // 5 + 1) * 5, int(f.lon1) + 1, 5):
        c.move_to(f.x(lon), m); c.line_to(f.x(lon), f.H - m); c.stroke()
    for lat in range(-25, 61, 5):
        y = f.y(lat)
        if m < y < f.H - m:
            c.move_to(m, y); c.line_to(f.W - m, y); c.stroke()


def cornice(c, f):
    W, H = f.W, f.H
    a, b, est = 52, 66, 16   # filetto interno, barra a scacchi, filetto esterno
    c.set_source_rgba(*(CARTA / 255), 0.94)
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    c.rectangle(0, 0, W, H); c.rectangle(b, b, W - 2 * b, H - 2 * b); c.fill()
    c.set_fill_rule(cairo.FILL_RULE_WINDING)
    c.set_source_rgba(*INK, 0.9)
    for d, w in ((est, 4.0), (est + 8, 1.0), (a, 1.2), (b, 2.0)):
        c.set_line_width(w); c.rectangle(d, d, W - 2 * d, H - 2 * d); c.stroke()
    # barre: un grado pieno e uno vuoto, con tacche ogni 10'
    sotto = 1 / 6
    lon = math.floor(f.lon0)
    while lon < f.lon1:
        x0, x1 = max(b, f.x(lon)), min(W - b, f.x(lon + 1))
        if x1 > x0:
            for y in (a, H - b):
                if int(lon) % 2 == 0:
                    c.rectangle(x0, y, x1 - x0, b - a); c.fill()
                for i in range(6):
                    xx = f.x(lon + i * sotto)
                    if b < xx < W - b:
                        ya, yb = (y - 7, y) if y == a else (y + b - a, y + b - a + 7)
                        c.set_line_width(0.9); c.move_to(xx, ya + (3 if i and y == a else 0)); c.line_to(xx, yb - (3 if i and y != a else 0)); c.stroke()
        lon += 1
    for lat in range(int(f.latS) - 2, int(f.latN) + 2):
        y0, y1 = max(b, f.y(lat + 1)), min(H - b, f.y(lat))
        if y1 > y0:
            for x in (a, W - b):
                if lat % 2 == 0:
                    c.rectangle(x, y0, b - a, y1 - y0); c.fill()
    for lon in range(int(f.lon0 // 5 + 1) * 5, int(f.lon1) + 1, 5):
        x = f.x(lon)
        if 140 < x < W - 140:
            t = "%d\u00b0 E" % lon if lon < 180 else "180\u00b0" if lon == 180 else "%d\u00b0 W" % (360 - lon)
            testo(c, t, x, 38, 25, "r", alone=1.0)
            testo(c, t, x, H - 38, 25, "r", alone=1.0)
    for lat in range(-25, 61, 5):
        y = f.y(lat)
        if 140 < y < H - 140:
            t = "%d\u00b0 %s" % (abs(lat), "N" if lat > 0 else "S") if lat else "Equator"
            testo(c, t, 38, y, 25, "r", ang=-90, alone=1.0)
            testo(c, t, W - 38, y, 25, "r", ang=90, alone=1.0)


def cartiglio(c, x, y, w, h, righe, f, miglia, lat):
    c.save()
    c.set_source_rgba(*(CARTA / 255), 0.95)
    c.rectangle(x - w / 2, y - h / 2, w, h); c.fill()
    for d, l in ((0, 3.2), (9, 1.0), (15, 1.0)):
        c.set_source_rgba(*INK, 0.9); c.set_line_width(l)
        c.rectangle(x - w / 2 + d, y - h / 2 + d, w - 2 * d, h - 2 * d); c.stroke()
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = x + sx * (w / 2 - 15), y + sy * (h / 2 - 15)
            c.arc(px, py, 14, 0, 2 * math.pi); c.set_source_rgba(*(CARTA / 255), 1); c.fill_preserve()
            c.set_source_rgba(*INK, 0.9); c.set_line_width(1.2); c.stroke()
            c.arc(px, py, 4, 0, 2 * math.pi); c.fill()
    yy = y - h / 2 + 30
    for t, size, font, sp in righe:
        yy += size * 0.62
        if t == "-":
            c.move_to(x - w * 0.22, yy); c.line_to(x + w * 0.22, yy); c.set_line_width(1.1); c.stroke()
            c.save(); c.translate(x, yy); c.rotate(math.pi / 4); c.rectangle(-5, -5, 10, 10); c.fill(); c.restore()
        else:
            testo(c, t, x, yy, size, font, sp, alone=0)
        yy += size * 0.62
    # scala in miglia nautiche
    lung = math.radians(miglia / 60.0) * f.R / math.cos(math.radians(lat))
    x0, ys = x - lung / 2, y + h / 2 - 62
    for i in range(5):
        c.rectangle(x0 + lung * i / 5, ys, lung / 5, 9)
        c.set_source_rgba(*INK, 0.9)
        if i % 2 == 0:
            c.fill_preserve()
        c.set_line_width(1.0); c.stroke()
        testo(c, str(int(miglia * i / 5)), x0 + lung * i / 5, ys - 13, 19, "r", alone=0)
    testo(c, str(miglia), x0 + lung, ys - 13, 19, "r", alone=0)
    testo(c, "Nautical Miles (at %s)" % ("Lat. %d\u00b0 %s" % (abs(lat), "N" if lat > 0 else "S") if lat else "the Equator"), x, ys + 30, 22, "i", alone=0)
    c.restore()


# ---------------------------------------------------------------- teatri (dati storici)
TEATRI = [
    # stage, nome, foglio, lat, lon, zoom, nota
    (1, "CORAL SEA · MAY 1942", "solomons", -15.60, 156.00, 1.0,
     "Carrier action of 7-8 May 1942 south-east of the Louisiades (about 15.5-16 S, 155.5-156 E); approximate."),
    (2, "PORT MORESBY · MAY 1942", "solomons", -9.44, 147.18, 1.0, "Port Moresby harbour and airfields."),
    (3, "MIDWAY · JUNE 1942", "pacific", 28.21, 182.62, 1.0,
     "Midway Atoll (28.2 N, 177.4 W). The carrier action was fought north-west of the atoll."),
    (4, "ALEUTIAN APPROACH · JUNE 1942", "pacific", 52.60, 189.60, 1.0,
     "South-west approach to Dutch Harbor, where the Japanese carriers launched the 3-4 June 1942 raids; approximate."),
    (5, "GUADALCANAL · AUGUST 1942", "solomons", -9.72, 160.40, 1.5,
     "Pin on the island itself; the landing beaches (about 9.42 S, 160.10 E) are moved about 45 km south-east to keep it clear of Henderson Field."),
    (6, "EASTERN SOLOMONS · AUGUST 1942", "solomons", -8.60, 163.50, 1.0,
     "Carrier action of 24 August 1942 north-east of Malaita; approximate."),
    (7, "HENDERSON FIELD · SEPTEMBER 1942", "solomons", -9.43, 160.05, 1.5, "Henderson Field at Lunga Point."),
    (8, "SANTA CRUZ · OCTOBER 1942", "solomons", -8.75, 166.40, 1.0,
     "Carrier action of 26 October 1942 north of the Santa Cruz Islands; approximate."),
    (9, "CAPE ESPERANCE · OCTOBER 1942", "solomons", -9.12, 159.62, 1.5,
     "Night action of 11-12 October 1942 off the north-west tip of Guadalcanal, near Savo; a few km of nudge for pin spacing."),
    (10, "BUNA–GONA · NOVEMBER 1942", "solomons", -8.65, 148.35, 1.0, "Between Buna and Gona on the Papuan coast."),
    (11, "IRONBOTTOM SOUND · NOVEMBER 1942", "solomons", -9.05, 160.10, 1.5,
     "Waters between Savo, Guadalcanal and Florida Island (battle of 13-15 November 1942); nudged a few km east for pin spacing."),
]
FOGLI = {"pacific": PACIFICO, "solomons": SALOMONE}


def spilli(f):
    return [f.xy(t[4], t[3]) for t in TEATRI if t[2] == f.nome]


# ---------------------------------------------------------------- nomi
# (testo, lon, lat, corpo, font, opzioni)
def S(t, lon, lat, size, font="i", **k):
    return (t, lon, lat, size, font, k)


NOMI_P = [
    S("NORTH  PACIFIC  OCEAN", 166, 33.2, 74, "r", spazio=0.34, curva=60),
    S("SOUTH PACIFIC OCEAN", 187, -8.5, 54, "r", spazio=0.3, curva=30),
    S("Bering Sea", 178, 55.6, 62, "i", spazio=0.22),
    S("Sea of Okhotsk", 148.5, 53.5, 48, "i", spazio=0.12),
    S("Philippine Sea", 133.5, 18, 56, "i", spazio=0.18, curva=24),
    S("Coral Sea", 155.5, -18.2, 56, "i", spazio=0.2, curva=20),
    S("East China Sea", 125.8, 29.3, 32, "i", ang=-32), 
    S("Aleutian Islands", 183, 49.6, 42, "sc", spazio=0.25, curva=-34),
    S("KAMCHATKA", 158.6, 56.2, 30, "sc", spazio=0.16, ang=62),
    S("Kuril Islands", 153.6, 45.2, 28, "i", ang=-40), S("Hokkaido", 143, 43.6, 28, "sc"),
    S("Honshu", 138.0, 36.4, 30, "sc", ang=-28),
    S("Attu", 172.9, 54.1, 25), S("Kiska", 177.5, 53.2, 25), S("Adak", 183.4, 53.0, 25),
    S("Dutch Harbor", 193.5, 54.9, 27),
    S("Midway Islands", 182.6, 26.0, 36), S("Hawaiian Islands", 201.5, 22.8, 36, "i", ang=20),
    S("Oahu", 202.0, 20.2, 24), S("Wake I.", 166.6, 20.5, 27), S("Marcus I.", 154.0, 25.3, 24),
    S("Bonin Is.", 144.4, 27.2, 24), S("Iwo Jima", 143.7, 24.6, 24),
    S("Mariana Is.", 148.6, 17.2, 28, ang=75), S("Guam", 146.8, 13.3, 26), S("Saipan", 148.0, 15.3, 24),
    S("CAROLINE  ISLANDS", 148, 5.6, 34, "sc", spazio=0.22), S("Truk", 151.8, 8.7, 25), S("Palau", 134.5, 8.9, 25),
    S("MARSHALL ISLANDS", 171.5, 12.8, 34, "sc", spazio=0.18), S("Kwajalein", 164.9, 8.9, 24),
    S("Gilbert Is.", 176.2, 2.6, 28), S("Tarawa", 174.6, 1.4, 23), S("Ellice Is.", 180.8, -6.2, 28),
    S("NEW GUINEA", 138.3, -4.6, 40, "sc", spazio=0.3, ang=14),
    S("New Britain", 150.3, -7.1, 25), S("New Ireland", 154.6, -2.7, 23),
    S("Bougainville", 154.0, -7.7, 22), S("Guadalcanal", 160.2, -11.6, 30),
    S("New Hebrides", 171.2, -15.8, 30, ang=62), S("New Caledonia", 164.0, -20.0, 28, ang=31),
    S("Viti Levu", 178.0, -19.6, 24), S("QUEENSLAND", 142.6, -20.5, 36, "sc", spazio=0.26),
    S("Luzon", 121.3, 16.6, 28, "sc"), S("Formosa", 120.9, 23.6, 24, ang=-72),
    S("Mindanao", 125.2, 7.7, 24, "sc"),
    S("Ryukyu Is.", 129.6, 25.3, 24, ang=-40),
]

NOMI_S = [
    S("CORAL  SEA", 153.4, -13.3, 92, "r", spazio=0.42, curva=44),
    S("SOLOMON  SEA", 154.4, -8.35, 50, "i", spazio=0.3, curva=16),
    S("Bismarck Sea", 148.6, -3.7, 44, "i", spazio=0.18),
    S("SOUTH PACIFIC OCEAN", 160.75, -3.55, 44, "r", spazio=0.26, curva=26),
    S("NEW GUINEA", 145.55, -6.2, 48, "sc", spazio=0.18, ang=22),
    S("PAPUA", 146.55, -7.6, 34, "sc", spazio=0.4, ang=31),
    S("Owen Stanley Range", 147.2, -8.82, 25, "i", spazio=0.16, ang=40, alone=0.85),
    S("Port Moresby", 147.1, -9.9, 36, "r"), S("Kokoda", 147.85, -8.98, 22, ancora="l"),
    S("Buna", 148.55, -8.62, 27, "r", ancora="l"), S("Gona", 148.22, -8.34, 27, "r"),
    S("Lae", 147.0, -6.55, 27, "r"), S("Salamaua", 146.95, -7.12, 23, ancora="r"),
    S("Huon Gulf", 147.75, -7.15, 25), S("Vitiaz Strait", 147.0, -5.35, 23, ang=40),
    S("Gulf of Papua", 145.0, -8.45, 33),
    S("Milne Bay", 150.45, -10.75, 26), S("Samarai", 150.95, -10.95, 20, ancora="l"),
    S("NEW BRITAIN", 150.2, -5.35, 32, "sc", spazio=0.22, ang=-14),
    S("New Ireland", 152.0, -3.5, 26, "sc", ang=40), S("Rabaul", 151.75, -4.12, 27, "r", ancora="r"),
    S("Trobriand Is.", 151.2, -8.15, 25), S("Woodlark I.", 152.8, -9.45, 24),
    S("D'Entrecasteaux Is.", 152.0, -9.9, 24), S("Louisiade Archipelago", 153.0, -12.15, 29, spazio=0.08),
    S("Rossel I.", 154.5, -11.55, 22), S("Jomard Passage", 152.0, -11.0, 20),
    S("Buka", 154.25, -5.1, 23, ancora="r"), S("Green Is.", 154.2, -4.2, 22),
    S("BOUGAINVILLE", 156.1, -5.75, 29, "sc", spazio=0.12, ang=36),
    S("Kieta", 155.95, -6.35, 20, ancora="l"), S("Shortland Is.", 155.3, -7.15, 21, ancora="r"),
    S("Choiseul", 157.5, -6.75, 30, "sc", ang=30), S("Vella Lavella", 156.25, -7.72, 21, ancora="r"),
    S("NEW GEORGIA", 157.0, -8.95, 28, "sc", spazio=0.1, ang=18), S("The Slot", 158.0, -7.72, 27, ang=28, spazio=0.12),
    S("SANTA ISABEL", 159.55, -7.85, 29, "sc", spazio=0.14, ang=30),
    S("Russell Is.", 158.75, -9.1, 20, ancora="r"), S("Savo I.", 159.3, -8.82, 18, ancora="r"),
    S("Cape Esperance", 159.38, -9.45, 20, ancora="r"),
    S("Ironbottom Sound", 160.3, -9.36, 19, ang=-6, ancora="l"),
    S("Florida Is.", 160.55, -8.6, 19, ancora="l"), S("Lunga Pt.  ·  Henderson Fd.", 159.6, -9.88, 20, ancora="r"),
    S("GUADALCANAL", 159.85, -10.5, 38, "sc", spazio=0.14, ang=14),
    S("MALAITA", 161.55, -9.25, 30, "sc", spazio=0.14, ang=48),
    S("Indispensable Strait", 161.15, -9.85, 18, ang=30),
    S("San Cristobal", 161.8, -11.15, 29, "sc", ang=24),
    S("Rennell I.", 160.3, -12.15, 26), S("Indispensable Reefs", 160.4, -13.0, 22),
    S("Ontong Java Atoll", 159.4, -4.75, 26), S("Stewart Is.", 162.8, -8.0, 20),
    S("Santa Cruz Islands", 166.5, -11.35, 34, spazio=0.08), S("Ndeni", 165.9, -10.35, 22),
    S("Vanikoro", 166.9, -12.05, 22), S("Reef Is.", 166.2, -9.85, 21),
    S("Torres Is.", 166.2, -13.3, 23, ancora="r"), S("Banks Is.", 168.0, -13.3, 24),
    S("Espiritu Santo", 165.95, -15.3, 27, ancora="r"), S("NEW HEBRIDES", 169.15, -16.2, 28, "sc", spazio=0.18, ang=70),
    S("Malekula", 166.8, -16.45, 22, ancora="r"),
    S("Great Barrier Reef", 146.75, -15.6, 40, "i", spazio=0.16, ang=62, curva=14),
    S("QUEENSLAND", 144.75, -17.3, 32, "sc", spazio=0.2, ang=62),
    S("Cairns", 146.05, -16.92, 24, "r", ancora="l"), S("Cooktown", 145.4, -15.47, 22, ancora="l"),
    S("Osprey Reef", 146.8, -13.6, 22),
    S("Mellish Reef", 155.9, -17.75, 22), S("Lihou Reef", 151.8, -17.75, 22),
]
# località segnate con un cerchietto
LUOGHI_S = [(147.16, -9.47), (148.40, -8.68), (148.27, -8.62), (147.74, -8.88), (147.0, -6.73), (147.05, -7.05),
            (150.68, -10.6), (152.17, -4.2), (155.63, -6.22), (145.77, -16.92), (145.25, -15.47), (160.05, -9.43)]
LUOGHI_P = [(193.47, 53.89), (202.0, 21.35), (147.2, -9.47), (151.85, 7.42), (144.75, 13.45)]


# ---------------------------------------------------------------- carta
def carta(f):
    P = f is PACIFICO
    W, H = f.W, f.H
    rng = np.random.default_rng(1942 if P else 807)
    terre = ritaglia(f, ["ne_10m_land", "ne_10m_minor_islands"], poligoni)
    anelli = []
    for p in terre:
        anelli.append([anello(f, p.exterior.coords, rng)] + [anello(f, i.coords, rng) for i in p.interiors])
    ms, mc = superficie(W, H)
    mc.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    mc.set_source_rgba(1, 1, 1, 1)
    for gruppo in anelli:
        for p in gruppo:
            if len(p) > 2:
                traccia(mc, p, True)
        mc.fill()
    ms.flush()
    maschera = np.frombuffer(ms.get_data(), np.uint8).reshape(H, W, 4)[..., 3].astype(np.float32) / 255
    del ms, mc
    q = rilievo(f)
    terra = maschera > 0.5
    mare = 1 - maschera

    img = fondo_carta(W, H, 11 if P else 23)
    # mare: carta appena più fredda; acque basse tinte d'azzurro
    fondo = ndimage.gaussian_filter(np.where(terra, 0, q), 2.0)
    img *= 1 - mare[..., None] * np.array([0.055, 0.022, 0.0], np.float32)
    basso = np.clip((fondo + 260) / 160, 0, 1)
    molto = np.clip((fondo + 60) / 40, 0, 1)
    tinta = ndimage.gaussian_filter((basso * 0.75 + molto * 0.25).astype(np.float32), 2.5) * mare
    tinta *= 1 + rumore(W, H, 60, 5) * 0.5
    img += (np.array([150, 188, 188], np.float32) - img) * (tinta * 0.55)[..., None]
    dist = ndimage.distance_transform_edt(~terra).astype(np.float32)
    dist = dist + rumore(W, H, 14, 8) * 1.1
    ink = np.array(INK, np.float32) * 255

    def vela(a):
        img[:] += (ink - img) * np.clip(a, 0, 1)[..., None]

    # isobate punteggiate (200 e 1000 m)
    gy, gx = np.mgrid[0:H, 0:W]
    punti = ((gx % 5 < 2) & (gy % 5 < 2)) | (((gx + 2) % 5 < 2) & ((gy + 3) % 5 < 2))
    for liv, al in ((-200, 0.36), (-1000 if not P else -3000, 0.20)):
        s = ndimage.gaussian_filter(q, 3.5) > liv
        bordo = (s ^ ndimage.binary_erosion(s, iterations=1)) & (dist > 9)
        vela(ndimage.binary_dilation(bordo) * punti * al)
        del s, bordo
    # rigatura del mare sotto costa e linee d'acqua sfumanti
    riga = np.clip(1 - np.abs((gy % 5) - 2.0), 0, 1).astype(np.float32)
    vela(riga * np.clip(1 - dist / (26 if P else 40), 0, 1) ** 1.3 * 0.30 * mare)
    linee_acqua = ((3.6, 0.62), (8.2, 0.44), (14.0, 0.30), (21.5, 0.18)) if not P else ((3.2, 0.55), (7.0, 0.34), (12.0, 0.18))
    for d0, al in linee_acqua:
        vela(np.clip(1.15 - np.abs(dist - d0), 0, 1) * al * mare)
    del punti, riga, gx, gy

    # rombi e graticola sotto le terre
    s, c = superficie(W, H)
    rose = [(f.xy(170.0, 41.5), 250), (f.xy(196.0, 6.0), 185)] if P else [(f.xy(163.1, -15.6), 270), (f.xy(150.2, -16.3), 150)]
    for (x, y), _ in rose:
        rombi(c, f, x, y)
    graticola(c, f, 66)
    componi(img, s)

    # terre: velatura ocra chiara, orlo acquerellato, ombra del rilievo
    buff = fondo_carta(W, H, 31) * np.array([1.012, 0.962, 0.83], np.float32)
    dentro = ndimage.distance_transform_edt(terra).astype(np.float32)
    orlo = np.exp(-dentro / (7 if P else 13))
    buff += (np.array([193, 146, 84], np.float32) - buff) * (orlo * 0.55)[..., None]
    h = ndimage.gaussian_filter(np.maximum(q, 0), 1.3)
    dy, dx = np.gradient(h)
    mpp = 111320.0 / (f.R * math.pi / 180) * math.cos(math.radians(20 if P else 10))
    dx /= mpp
    dy /= mpp
    pend = np.hypot(dx, dy)
    luce = (-dx - dy) / math.sqrt(2)          # positivo sui versanti in ombra
    ombra = np.clip(-luce * (7 if P else 4.5), -0.35, 1.0)
    buff *= 1 - (np.clip(ombra, 0, 1) * 0.19)[..., None] * np.array([0.75, 0.9, 1.0], np.float32)
    buff += (np.clip(-ombra, 0, 1) * 30)[..., None]
    img += (buff - img) * (maschera * 0.96)[..., None]
    del buff, orlo

    s, c = superficie(W, H)
    # tratteggio del rilievo (lumeggiatura da nord-ovest) e puntinato
    passo = 4.6 if not P else 4.0
    soglia = 0.035 if not P else 0.012
    pieno = 0.30 if not P else 0.11
    xs, ys = np.meshgrid(np.arange(0, W, passo), np.arange(0, H, passo))
    xs = (xs + rng.uniform(-1.7, 1.7, xs.shape)).ravel()
    ys = (ys + rng.uniform(-1.7, 1.7, ys.shape)).ravel()
    xi = np.clip(xs.astype(int), 0, W - 1)
    yi = np.clip(ys.astype(int), 0, H - 1)
    buono = (dentro[yi, xi] > 2.5) & (pend[yi, xi] > soglia)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for x, y, i, j in zip(xs[buono], ys[buono], xi[buono], yi[buono]):
        p = pend[j, i]
        t = min(1.0, (p - soglia) / pieno)
        om = 0.5 + 0.5 * luce[j, i] / -p
        forza = t * (0.22 + 0.78 * om)
        if forza < 0.07:
            continue
        ux, uy = dx[j, i] / p, dy[j, i] / p
        l = 2.2 + 3.0 * t
        c.set_source_rgba(0.24, 0.17, 0.11, min(0.82, 0.18 + forza * 0.8))
        c.set_line_width(0.55 + 1.15 * forza)
        c.move_to(x - ux * l, y - uy * l)
        c.line_to(x + ux * l, y + uy * l)
        c.stroke()
    piano = (dentro[yi, xi] > 3) & (~buono) & (rng.random(xi.shape) < 0.085)
    c.set_source_rgba(0.30, 0.22, 0.12, 0.34)
    for x, y in zip(xs[piano], ys[piano]):
        c.rectangle(x, y, 1.4, 1.4)
    c.fill()
    del dentro, pend, dx, dy, h, luce, ombra

    # fiumi
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    for ft in natural_earth("ne_10m_rivers_lake_centerlines"):
        if P and ft["properties"].get("scalerank", 9) > 5:
            continue
        for l in linee(shape(ft["geometry"]).intersection(box(f.lon0, f.latS, f.lon1, f.latN))):
            if len(l.coords) < 2:
                continue
            traccia(c, anello(f, l.coords, rng, 0.6))
            c.set_source_rgba(*INK, 0.55); c.set_line_width(1.0); c.stroke()

    # linea di costa a inchiostro
    for gruppo in anelli:
        for p in gruppo:
            if len(p) < 2:
                continue
            traccia(c, p, True)
            piccolo = np.ptp(p[:, 0]) + np.ptp(p[:, 1]) < 14
            c.set_source_rgba(*INK, 0.96)
            c.set_line_width((0.95 if P else 1.2) if piccolo else (1.35 if P else 1.9))
            c.stroke()

    # barriere coralline: puntini e crocette
    for l in ritaglia(f, ["ne_10m_reefs"], linee):
        p = anello(f, l.coords, rng, 0.0)
        if len(p) < 2:
            continue
        lung = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        for n, u in enumerate(np.arange(0, lung[-1] + 0.1, 5.0 if P else 6.5)):
            x, y = np.interp(u, lung, p[:, 0]), np.interp(u, lung, p[:, 1])
            x += rng.uniform(-2, 2); y += rng.uniform(-2, 2)
            if n % 3 == 0:
                c.set_source_rgba(*INK, 0.7); c.set_line_width(0.9)
                c.move_to(x - 2.8, y); c.line_to(x + 2.8, y); c.move_to(x, y - 2.8); c.line_to(x, y + 2.8); c.stroke()
            else:
                c.arc(x, y, 1.1, 0, 2 * math.pi); c.set_source_rgba(*INK, 0.6); c.fill()

    # atollo di Midway (troppo piccolo per i dati a questa scala): segno da carta
    if P:
        x, y = f.xy(182.63, 28.22)
        c.arc(x, y, 19, 0, 2 * math.pi); c.set_source_rgba(0.59, 0.74, 0.74, 0.6); c.fill()
        for k in range(40):
            a = k / 40 * 2 * math.pi
            c.arc(x + 20 * math.cos(a), y + 18 * math.sin(a), 1.4, 0, 2 * math.pi)
            c.set_source_rgba(*INK, 0.85); c.fill()
        for r, al in ((27, 0.4), (34, 0.22)):
            c.arc(x, y, r, 0, 2 * math.pi); c.set_source_rgba(*INK, al); c.set_line_width(1.0); c.stroke()
        for ox, oy, r in ((5, 5, 5.5), (-7, 6, 4.0)):
            c.arc(x + ox, y + oy, r, 0, 2 * math.pi); c.set_source_rgba(0.82, 0.68, 0.45, 1); c.fill_preserve()
            c.set_source_rgba(*INK, 0.95); c.set_line_width(1.2); c.stroke()

    # occupazione: nomi, spilli, rose, cartiglio
    occ_s, oc = superficie(W, H)
    oc.set_source_rgba(1, 1, 1, 1)
    nomi = NOMI_P if P else NOMI_S
    lista_luoghi = LUOGHI_P if P else LUOGHI_S
    s2, c2 = superficie(W, H)
    for lon, lat in lista_luoghi:
        x, y = f.xy(lon, lat)
        c2.arc(x, y, 5.2, 0, 2 * math.pi); c2.set_source_rgba(*(CARTA / 255), 1); c2.fill_preserve()
        c2.set_source_rgba(*INK, 0.95); c2.set_line_width(1.6); c2.stroke()
        c2.arc(x, y, 1.8, 0, 2 * math.pi); c2.fill()
    for t, lon, lat, size, font, k in nomi:
        x, y = f.xy(lon, lat)
        if font not in FONT:
            FONT[font] = Font(font)
        tot = FONT[font].avanzi(t, size, k.get("spazio", 0))[1]
        if P and size < 34:
            size = round(size * 1.16)
            tot = FONT[font].avanzi(t, size, k.get("spazio", 0))[1]
        testo(c2, t, x, y, size, font, **k)
        a = math.radians(k.get("ang", 0))
        anc = k.get("ancora", "c")
        x0 = {"c": -tot / 2, "l": 0, "r": -tot}[anc]
        oc.save(); oc.translate(x, y); oc.rotate(a)
        cur = k.get("curva", 0)
        for i in range(24):
            u = (i + 0.5) / 24
            v = 2 * u - 1
            oc.rectangle(x0 + tot * u - tot / 48 - 8, -cur * (1 - v * v) - size * 0.55 - 6, tot / 24 + 16, size * 1.1 + 12)
        oc.fill(); oc.restore()
    for x, y in spilli(f):
        oc.arc(x, y, 34, 0, 2 * math.pi); oc.fill()
    for (x, y), r in rose:
        oc.arc(x, y, r * 1.32, 0, 2 * math.pi); oc.fill()
    if P:
        cx, cy, cw, ch = (*f.xy(195.0, -15.5), 760, 450)
    else:
        cx, cy, cw, ch = (*f.xy(165.55, -4.85), 760, 450)
    oc.rectangle(cx - cw / 2 - 20, cy - ch / 2 - 20, cw + 40, ch + 40); oc.fill()
    occ_s.flush()
    occ = np.frombuffer(occ_s.get_data(), np.uint8).reshape(H, W, 4)[..., 3] > 0

    # scandagli in braccia, dalle quote reali
    g = 205 if P else 150
    fq = ndimage.gaussian_filter(q, 2.0)
    for gy0 in range(120, H - 110, g):
        for gx0 in range(120, W - 110, g):
            x = int(gx0 + rng.uniform(-g * 0.42, g * 0.42))
            y = int(gy0 + rng.uniform(-g * 0.42, g * 0.42))
            if not (90 < x < W - 90 and 90 < y < H - 90) or rng.random() < 0.25:
                continue
            if dist[y, x] < 30 or occ[max(0, y - 16):y + 17, max(0, x - 34):x + 35].any() or fq[y, x] > -4:
                continue
            br = int(round(-fq[y, x] / 1.8288))
            testo(c, str(br), x, y, 19 if P else 21, "i", alfa=0.62, alone=0)
    # scandagli fitti sulle acque basse
    for gy0 in range(100, H - 100, 62):
        for gx0 in range(100, W - 100, 62):
            x = int(gx0 + rng.uniform(-24, 24)); y = int(gy0 + rng.uniform(-24, 24))
            if dist[y, x] < 16 or not (-190 < fq[y, x] < -6) or occ[y - 10:y + 11, x - 18:x + 19].any() or rng.random() < (0.65 if P else 0.35):
                continue
            testo(c, str(max(1, int(-fq[y, x] / 1.8288))), x, y, 17, "i", alfa=0.6, alone=0)

    for i, ((x, y), r) in enumerate(rose):
        c.arc(x, y, r * 0.955, 0, 2 * math.pi); c.set_source_rgba(*(CARTA / 255), 0.55); c.fill()
        rosa(c, x, y, r, 0.82)
    componi(img, s)
    componi(img, s2)

    s, c = superficie(W, H)
    if P:
        cartiglio(c, cx, cy, cw, ch, [("A CHART of the", 36, "i", 0), ("PACIFIC OCEAN", 66, "sc", 0.08), ("-", 14, "r", 0),
                                      ("Theatre of Operations, 1942", 34, "r", 0), ("Soundings in Fathoms · Mercator's Projection", 26, "i", 0)], f, 600, 0)
    else:
        cartiglio(c, cx, cy, cw, ch, [("The", 32, "i", 0), ("CORAL & SOLOMON SEAS", 52, "sc", 0.04), ("-", 14, "r", 0),
                                      ("with the Coasts of New Guinea, 1942", 32, "r", 0), ("Soundings in Fathoms · Mercator's Projection", 26, "i", 0)], f, 150, -10)
    cornice(c, f)
    componi(img, s)
    invecchia(img, rng, P)
    salva(img, f.nome)


def invecchia(img, rng, P):
    H, W = img.shape[:2]
    X = np.arange(W, dtype=np.float32)[None, :]
    Y = np.arange(H, dtype=np.float32)[:, None]
    # pieghe: una cresta chiara e un solco scuro, consumati
    usura = 1 + rumore(W, H, 90, 71) * 1.4
    tremo = rumore(W, H, 60, 72) * 3.0
    pieghe = [(X, W / 3, 1), (X, 2 * W / 3, -1), (Y, H / 2, 1)]
    for asse, pos, verso in pieghe:
        d = (asse + tremo) - pos
        luce = np.exp(-((d + 3 * verso) / 3.0) ** 2) * 13 - np.exp(-((d - 2 * verso) / 2.4) ** 2) * 17
        largo = np.tanh(d / 14) * np.exp(-np.abs(d) / 110) * 7 * verso
        img += ((luce + largo) * usura)[..., None]
    # macchie di caffè: alone tenue e bordo irregolare
    nr = rumore(W, H, 45, 73)
    macchie = [(0.86, 0.30, 190, 1.0), (0.89, 0.335, 120, 0.5), (0.14, 0.80, 95, 0.55)] if P else \
              [(0.205, 0.80, 210, 1.0), (0.235, 0.845, 130, 0.45), (0.71, 0.10, 80, 0.4)]
    for fx, fy, r, k in macchie:
        d = np.hypot(X - fx * W, Y - fy * H) + nr * r * 0.16
        bordo = np.exp(-((d - r) / 4.5) ** 2) * 0.75 + np.exp(-((d - r + 16) / 17) ** 2) * 0.3 + np.clip((r - d) / 12, 0, 1) * 0.2
        ang = np.arctan2(Y - fy * H, X - fx * W)
        bordo *= k * (0.65 + 0.35 * np.sin(ang + fx * 9))
        img -= (bordo[..., None] * np.array([22, 40, 58], np.float32))
    # punti di muffa (foxing)
    for _ in range(420):
        x, y = rng.integers(20, W - 20), rng.integers(20, H - 20)
        r = float(rng.gamma(1.6, 1.3)) + 0.7
        n = int(r * 3) + 2
        yy, xx = np.mgrid[-n:n + 1, -n:n + 1]
        a = np.exp(-((xx ** 2 + yy ** 2) / r ** 2) ** 1.5) * rng.uniform(0.12, 0.42)
        if n < 20:
            img[y - n:y + n + 1, x - n:x + n + 1] += (np.array([140, 92, 45], np.float32) - img[y - n:y + n + 1, x - n:x + n + 1]) * a[..., None]
    # bordi ingialliti e vignettatura morbida
    bx = np.minimum(X, W - 1 - X)
    by = np.minimum(Y, H - 1 - Y)
    b = (np.exp(-bx / 130) + np.exp(-by / 130)) * (1 + rumore(W, H, 110, 74) * 1.2)
    img -= np.clip(b, 0, 1.3)[..., None] * np.array([28, 42, 56], np.float32)
    r2 = ((X - W / 2) / (W / 2)) ** 2 + ((Y - H / 2) / (H / 2)) ** 2
    img *= 1 - np.clip((r2 - 0.45) / 1.55, 0, 1)[..., None] * np.array([0.11, 0.15, 0.21], np.float32)


def salva(a, nome):
    os.makedirs(USCITA, exist_ok=True)
    im = Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8))
    p = os.path.join(USCITA, nome + ".webp")
    im.save(p, "WEBP", quality=90, method=6)
    print(p, im.size, os.path.getsize(p))


# ---------------------------------------------------------------- accessori
def periodico(n, sigma, seme):
    g = np.random.default_rng(seme).normal(0, 1, (n, n))
    g = ndimage.gaussian_filter(g, sigma, mode="wrap")
    return (g - g.mean()) / g.std()


def extra():
    n = 512
    img = np.empty((n, n, 3), np.float32)
    img[:] = CARTA
    m = periodico(n, 48, 1) * 2.6 + periodico(n, 16, 2) * 2.2 + periodico(n, 4, 3) * 1.6
    img += m[..., None] * np.array([1.0, 1.05, 1.2], np.float32)
    img += periodico(n, 0.7, 4)[..., None] * 3.2
    s, c = superficie(n, n)
    r = np.random.default_rng(5)
    for _ in range(900):
        x, y, a, l = r.uniform(0, n), r.uniform(0, n), r.uniform(0, math.pi), r.uniform(4, 13)
        chiaro = r.random() < 0.5
        col = (1.0, 0.97, 0.86) if chiaro else (0.40, 0.31, 0.19)
        al = r.uniform(0.12, 0.30)
        k = r.uniform(-0.3, 0.3)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                c.move_to(x + ox, y + oy)
                c.rel_curve_to(math.cos(a + k) * l / 3, math.sin(a + k) * l / 3, math.cos(a - k) * l * .66, math.sin(a - k) * l * .66,
                               math.cos(a) * l, math.sin(a) * l)
                c.set_source_rgba(*col, al); c.set_line_width(0.8); c.stroke()
    componi(img, s)
    salva(img, "paper_tile")

    s, c = superficie(n, n)
    rosa(c, n / 2, n / 2, 196, 0.95)
    s.flush()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(n, n, 4).astype(np.float32)
    a = b[..., 3:4]
    rgb = np.where(a > 0, b[..., 2::-1] * 255 / np.maximum(a, 1), 0)
    out = np.clip(np.concatenate([rgb, a], 2) + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(os.path.join(USCITA, "compass_rose.webp"), "WEBP", quality=92, method=6, exact=True)

    # ombra dello spillo: ellisse sfumata, allungata verso il basso a destra (luce da alto sinistra)
    n = 128
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) - n / 2 + 0.5
    ca, sa = math.cos(math.radians(30)), math.sin(math.radians(30))
    u, v = xx * ca + yy * sa, -xx * sa + yy * ca
    d = np.hypot(u / 40, v / 24)
    al = np.clip(1 - d, 0, 1)
    al = al * al * (3 - 2 * al) * 0.62 * 255
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = (16, 24, 40)
    out[..., 3] = al.astype(np.uint8)
    Image.fromarray(out, "RGBA").save(os.path.join(USCITA, "pin_shadow.webp"), "WEBP", quality=92, method=6, exact=True)


def rotta(a, b, verso):
    """Cubica morbida da a a b, incurvata di lato."""
    a, b = np.array(a), np.array(b)
    d = b - a
    n = np.array([-d[1], d[0]]) * 0.2 * verso
    c1, c2 = a + d * 0.3 + n, a + d * 0.7 + n
    k = max(16, min(64, int(np.hypot(*d) / 25)))
    t = np.linspace(0, 1, k)[:, None]
    p = (1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * c1 + 3 * (1 - t) * t ** 2 * c2 + t ** 3 * b
    return [[round(float(x), 1), round(float(y), 1)] for x, y in p]


def teatri_json():
    out, prima = [], None
    for st, nome, foglio, lat, lon, zoom, nota in TEATRI:
        f = FOGLI[foglio]
        x, y = f.xy(lon, lat)
        r = rotta(prima[1], (x, y), 1 if st % 2 else -1) if prima and prima[0] == foglio else []
        out.append({"stage": st, "name": nome, "sheet": foglio, "x": round(x, 1), "y": round(y, 1), "zoom": zoom,
                    "route": r, "lat": lat, "lon": round(lon if lon <= 180 else lon - 360, 3), "note": nota})
        prima = (foglio, (x, y))
    for a in out:
        for b in out:
            if a["stage"] < b["stage"] and a["sheet"] == b["sheet"]:
                d = math.hypot(a["x"] - b["x"], a["y"] - b["y"]) * min(a["zoom"], b["zoom"])
                assert d >= 90, "spilli troppo vicini: %d-%d %.0f px" % (a["stage"], b["stage"], d)
                if d < 160:
                    print("spilli", a["stage"], b["stage"], round(d), "px a schermo")
    os.makedirs(USCITA, exist_ok=True)
    righe = ",\n".join(" " + json.dumps(o, ensure_ascii=False) for o in out)
    open(os.path.join(USCITA, "theatres.json"), "w", encoding="utf-8").write("[\n" + righe + "\n]\n")


if __name__ == "__main__":
    cosa = sys.argv[1:] or ["pacific", "solomons", "extra", "json"]
    if "json" in cosa:
        teatri_json()
    if "extra" in cosa:
        os.makedirs(USCITA, exist_ok=True)
        extra()
    for n in ("solomons", "pacific"):
        if n in cosa:
            carta(FOGLI[n])
    for f in (PACIFICO, SALOMONE):
        print(f.nome, f.W, f.H, "lon", f.lon0, round(f.lon1, 4), "lat", f.latS, f.latN, "R", round(f.R, 4),
              "latS reale", round(f.lat_di(f.H), 5))
