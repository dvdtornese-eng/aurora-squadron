"""Tela: la livrea di un mezzo dipinta in 2D, in metri (x a destra, y verso il muso).

Ogni mezzo ha fino a tre tele (sopra, sotto, lato). La forma 3D serve solo a dare luce e volume
allo sprite finale: colori, pannelli, insegne e usura sono dipinti qui.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, zoom

FONT = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'


def rgb(c):
    """'#aabbcc' oppure terna 0-255 -> terna di interi."""
    if isinstance(c, str):
        c = c.lstrip('#')
        return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(v) for v in c)


def rumore(h, w, passo, seme, ottave=4, allunga=(1, 1)):
    """Rumore morbido 0..1; passo = grandezza delle macchie in pixel; allunga = (y, x)."""
    rng = np.random.default_rng(seme)
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(ottave):
        p = max(1.5, passo / 2 ** o)
        gy, gx = int(h / (p * allunga[0])) + 4, int(w / (p * allunga[1])) + 4
        g = rng.random((gy, gx), dtype=np.float32)
        z = zoom(g, (h / (gy - 3), w / (gx - 3)), order=3 if o < 2 else 1)[:h, :w]
        out[:z.shape[0], :z.shape[1]] += z * amp
        tot += amp
        amp *= .5
    out /= tot
    lo, hi = np.percentile(out, 1), np.percentile(out, 99)
    return np.clip((out - lo) / (hi - lo + 1e-6), 0, 1)


class Tela:
    def __init__(self, xmin, xmax, ymin, ymax, ppm=110, colore='#808080', seme=1):
        self.xmin, self.xmax, self.ymin, self.ymax, self.ppm, self.seme = xmin, xmax, ymin, ymax, ppm, seme
        self.w, self.h = int((xmax - xmin) * ppm), int((ymax - ymin) * ppm)
        self.col = Image.new('RGB', (self.w, self.h), rgb(colore))
        self.ril = Image.new('L', (self.w, self.h), 128)      # rilievo: 128 = piano, piu' scuro = incavo
        self.met = Image.new('L', (self.w, self.h), 0)        # metallo nudo (graffi)
        self.lucido = Image.new('L', (self.w, self.h), 118)   # ruvidita' 0-255
        self.scritte = []                                     # riquadri delle scritte, per il fianco sinistro
        self._n = 0

    # --- coordinate ---
    def p(self, x, y):
        return ((x - self.xmin) * self.ppm, (self.ymax - y) * self.ppm)

    def pp(self, pts):
        return [self.p(*q) for q in pts]

    def _s(self):
        self._n += 1
        return self.seme * 1000 + self._n

    def _maschera(self):
        m = Image.new('L', (self.w, self.h), 0)
        return m, ImageDraw.Draw(m)

    def incolla(self, colore, maschera, alfa=1.0):
        if alfa < 1:
            maschera = maschera.point(lambda v: int(v * alfa))
        self.col.paste(rgb(colore), (0, 0), maschera)

    # --- pittura ---
    def poligono(self, pts, colore, alfa=1.0, sfuma=0.0):
        m, d = self._maschera()
        d.polygon(self.pp(pts), fill=255)
        if sfuma:
            m = m.filter(ImageFilter.GaussianBlur(sfuma * self.ppm))
        self.incolla(colore, m, alfa)

    def rettangolo(self, x0, y0, x1, y1, colore, alfa=1.0, sfuma=0.0):
        self.poligono([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], colore, alfa, sfuma)

    def cerchio(self, x, y, r, colore, alfa=1.0, sfuma=0.0, ry=None):
        m, d = self._maschera()
        cx, cy = self.p(x, y)
        R, RY = r * self.ppm, (ry or r) * self.ppm
        d.ellipse([cx - R, cy - RY, cx + R, cy + RY], fill=255)
        if sfuma:
            m = m.filter(ImageFilter.GaussianBlur(sfuma * self.ppm))
        self.incolla(colore, m, alfa)

    def macchie(self, colore, scala=1.6, soglia=.5, bordo=.03, seme=None, alfa=1.0, allunga=(1, 1), zona=None):
        """Mimetica a chiazze: scala in metri, soglia 0..1 = quanta superficie resta scoperta."""
        n = rumore(self.h, self.w, scala * self.ppm, seme or self._s(), 3, allunga)
        a = np.clip((n - soglia) / max(bordo, 1e-3) + .5, 0, 1)
        m = Image.fromarray((a * 255 * alfa).astype(np.uint8))
        if zona:
            z, d = self._maschera()
            d.polygon(self.pp(zona), fill=255)
            m = Image.composite(m, Image.new('L', m.size, 0), z)
        self.incolla(colore, m)

    def spruzzi(self, colore, n=400, r=(.08, .28), seme=None, alfa=.85, zona=None):
        """Mimetica da campo giapponese: chiazze date a mano, fitte e irregolari."""
        rng = np.random.default_rng(seme or self._s())
        m, d = self._maschera()
        for _ in range(n):
            x, y = rng.uniform(self.xmin, self.xmax), rng.uniform(self.ymin, self.ymax)
            for _k in range(3):
                q = rng.uniform(*r)
                cx, cy = self.p(x + rng.normal(0, q * .7), y + rng.normal(0, q * .9))
                R = q * self.ppm * .6
                d.ellipse([cx - R, cy - R * 1.3, cx + R, cy + R * 1.3], fill=255)
        m = m.filter(ImageFilter.GaussianBlur(.025 * self.ppm))
        if zona:
            z, dz = self._maschera()
            dz.polygon(self.pp(zona), fill=255)
            m = Image.composite(m, Image.new('L', m.size, 0), z)
        self.incolla(colore, m, alfa)

    def linea(self, pts, larghezza, colore, alfa=1.0):
        m, d = self._maschera()
        d.line(self.pp(pts), fill=255, width=max(1, round(larghezza * self.ppm)), joint='curve')
        self.incolla(colore, m, alfa)

    # --- superficie ---
    def pannello(self, pts, chiuso=False, larghezza=.03, forza=.42):
        """Giunto fra pannelli: solco nel rilievo + filo scuro nel colore (serve a leggerlo in piccolo)."""
        q = self.pp(pts + [pts[0]] if chiuso else pts)
        w = max(1, round(larghezza * self.ppm))
        ImageDraw.Draw(self.ril).line(q, fill=int(128 - 100 * forza), width=w, joint='curve')
        m, d = self._maschera()
        d.line(q, fill=int(255 * forza * .75), width=w, joint='curve')
        self.incolla('#14181a', m)

    def fessura(self, pts, larghezza=.07, chiuso=False):
        """Bordo di una parte mobile (alettoni, ipersostentatori, timoni): solco largo e scuro."""
        self.pannello(pts, chiuso, larghezza, .8)

    def rivetti(self, pts, passo=.16, r=.018):
        d, dc = ImageDraw.Draw(self.ril), ImageDraw.Draw(self.col, 'RGBA')
        R = max(.7, r * self.ppm)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            L = max(1e-6, float(np.hypot(x1 - x0, y1 - y0)))
            for i in range(int(L / passo) + 1):
                t = i * passo / L
                cx, cy = self.p(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)
                d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=170)
                dc.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(10, 14, 12, 60))

    def portello(self, x0, y0, x1, y1, tinta=None):
        if tinta:
            self.rettangolo(x0, y0, x1, y1, tinta, .35)
        self.pannello([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], True)

    # --- insegne ---
    def hinomaru(self, x, y, r, bordo=0.0, colore='#b3221f', bordo_col='#e9e4d6'):
        if bordo:
            self.cerchio(x, y, r + bordo, bordo_col)
        self.cerchio(x, y, r, colore)

    def stella_usa(self, x, y, r, ang=0.0, bordo=0.0):
        """Insegna americana dopo il maggio 1942: disco blu e stella bianca, senza il tondo rosso."""
        if bordo:
            self.cerchio(x, y, r + bordo, '#e8e6dc')
        self.cerchio(x, y, r, '#1d3158')
        pts = []
        for i in range(10):
            a = np.pi / 2 + ang + i * np.pi / 5
            q = r * (1.0 if i % 2 == 0 else .382)
            pts.append((x + q * np.cos(a), y + q * np.sin(a)))
        self.poligono(pts, '#eeece4')

    def coccarda(self, x, y, r, anelli, ry=None):
        """Insegna a cerchi: anelli = [(frazione del raggio, colore)] dal più largo al più stretto."""
        for k, c in anelli:
            self.cerchio(x, y, r * k, c, ry=ry and ry * k)

    def stella(self, x, y, r, colore, ang=0.0, bordo=0.0, bordo_col='#eceae2'):
        """Stella a cinque punte, con un filo di bordo se serve."""
        for q, c in ([(r + bordo * 2.2, bordo_col)] if bordo else []) + [(r, colore)]:
            self.poligono([(x + q * (1 if i % 2 == 0 else .40) * np.cos(np.pi / 2 + ang + i * np.pi / 5),
                            y + q * (1 if i % 2 == 0 else .40) * np.sin(np.pi / 2 + ang + i * np.pi / 5)) for i in range(10)], c)

    def testo(self, x, y, s, alto, colore='#e8e6dc', ang=0.0, alfa=1.0, font=FONT, specchio=False):
        f = ImageFont.truetype(font, max(6, int(alto * self.ppm * 1.38)))
        b = f.getbbox(s)
        t = Image.new('L', (b[2] - b[0] + 8, b[3] - b[1] + 8), 0)
        ImageDraw.Draw(t).text((4 - b[0], 4 - b[1]), s, fill=int(255 * alfa), font=f)
        if specchio:
            t = t.transpose(Image.FLIP_LEFT_RIGHT)
        t = t.rotate(ang, expand=True, resample=Image.BICUBIC)
        cx, cy = self.p(x, y)
        x0, y0 = int(cx - t.width / 2), int(cy - t.height / 2)
        self.col.paste(rgb(colore), (x0, y0), t)
        self.scritte.append((max(0, x0), max(0, y0), min(self.w, x0 + t.width), min(self.h, y0 + t.height)))

    def fianco_sinistro(self):
        """La tela di fianco vista dall'altro lato: stessa livrea, ma con le scritte rigirate perche' si leggano."""
        im = self.col.copy()
        for q in self.scritte:
            if q[2] > q[0] and q[3] > q[1]:
                im.paste(self.col.crop(q).transpose(Image.FLIP_LEFT_RIGHT), q[:2])
        return im

    # --- vita vissuta ---
    def fuliggine(self, x, y, lungo, largo, forza=.7, colore='#17140f'):
        """Scia di scarico o di sparo che parte da (x, y) e va verso la coda (y che scende)."""
        m = np.zeros((self.h, self.w), np.float32)
        cx, cy = self.p(x, y)
        yy = np.arange(self.h, dtype=np.float32)
        t = np.clip((yy - cy) / (lungo * self.ppm), 0, 1)
        prof = np.where((yy >= cy) & (t < 1), (1 - t) ** 1.4, 0)
        xx = np.arange(self.w, dtype=np.float32)
        lar = (largo * self.ppm) * (.35 + .65 * t)
        m = prof[:, None] * np.exp(-((xx[None, :] - cx) / np.maximum(lar[:, None], 1)) ** 2)
        m *= .6 + .4 * rumore(self.h, self.w, .3 * self.ppm, self._s(), 2, (6, 1))
        self.incolla(colore, Image.fromarray((np.clip(m * forza, 0, 1) * 255).astype(np.uint8)))

    def graffi(self, zona, forza=.5, scala=.09, seme=None):
        """Vernice saltata: sotto si vede l'alluminio. zona = poligono in metri."""
        n = rumore(self.h, self.w, scala * self.ppm, seme or self._s(), 3)
        z, d = self._maschera()
        d.polygon(self.pp(zona), fill=255)
        zf = np.asarray(z.filter(ImageFilter.GaussianBlur(.06 * self.ppm)), np.float32) / 255
        a = ((n * zf) > (1 - forza * .5)).astype(np.float32)
        m = Image.fromarray((gaussian_filter(a, .6) * 255).astype(np.uint8))
        self.col.paste((176, 180, 178), (0, 0), m)
        self.met.paste(255, (0, 0), m)

    def invecchia(self, forza=1.0, colature=1.0):
        """Ultimo passo: sbiadito, sporco lungo il vento, variazioni fra le lamiere."""
        c = np.asarray(self.col, np.float32)
        n = rumore(self.h, self.w, 1.4 * self.ppm, self._s(), 4) - .5
        s = rumore(self.h, self.w, .22 * self.ppm, self._s(), 3, (9, 1)) - .5
        k = 1 + forza * (.20 * n + .14 * colature * s)
        c = c * k[..., None]
        g = c.mean(-1, keepdims=True)
        vel = np.clip(.10 * forza * (n[..., None] + .3), 0, 1)
        c = c * (1 - vel) + (g * .6 + 70) * vel
        self.col = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8))
        r = np.asarray(self.lucido, np.float32) * (1 + .35 * s + .2 * n)
        self.lucido = Image.fromarray(np.clip(r, 0, 255).astype(np.uint8))
