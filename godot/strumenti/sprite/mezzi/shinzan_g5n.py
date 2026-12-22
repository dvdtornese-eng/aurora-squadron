"""Nakajima G5N "Shinzan" (1941), bombardiere quadrimotore: il boss 'nightwing'. Apertura 42,14 m, muso vetrato,
doppia deriva, torrette dorsali e di coda. Due livree dalla stessa forma: 'nightwing' (giungla di Henderson Field)
e 'nightwing_nord' (Aleutine); stato 'distrutto'.

Il centro del riquadro e' l'origine del modello. Le gondole sono centrate sui punti «engines» che il gioco usa
(±52, 8) e (±96, -2) unita', y in giu' nel foglio.

python produci.py shinzan_g5n        -> fogli, normali, danni, detriti e voci del manifest
python mezzi/shinzan_g5n.py          -> la gondola bruciata 'nightwing_engine_dead'
"""
import os
import sys
if __name__ == '__main__':
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import forme as F
import aereo as A
import banco as B
from tela import Tela, rumore, rgb

UPM = 276 / 42.14                     # unita' di gioco per metro
PXU = 819 / 278                       # 5 fotogrammi da 819 px = 4095, sotto il limite dei telefoni
MOTORI_U = [(-96, -2), (-52, 8), (52, 8), (96, -2)]
MEZZA_G = 30 / UPM                    # mezza lunghezza di una gondola
R_COFANO = 1.22
SEMI, DIEDRO, Z_ALA = 21.07, 3.5, .15

LIM = (-21.6, 21.6, -17.2, 17.2)
BIANCO, NERO, CARBONE, GIALLO = '#ece8da', '#171a1d', '#15120f', '#e2a81f'

LIVREE = {
    'giungla': dict(base='#556f3f', macchia='#8d6a3e', scura='#27361f', ventre='#9da294', telaio='#8a9a7c',
                    cofano='#1b2026', ogiva='#8c3a26', alettone='#566b42'),
    'nord': dict(base='#a3ad9d', macchia='#4a5f4d', scura='#344539', ventre='#b4bab4', telaio='#c3cbbd',
                 cofano='#232a30', ogiva='#7e3b2a', alettone='#8f9a8b'),
}


def centro_motore(i):
    x, y = MOTORI_U[i]
    return x / UPM, -y / UPM


def _ala_in(x):
    """Bordo d'entrata, bordo d'uscita e quota dell'ala alla distanza x dall'asse."""
    t = min(abs(x) / SEMI, 1)
    le = 3.25 - 3.25 * t
    return le, le - (7.7 - 5.1 * t), Z_ALA + abs(x) * np.tan(np.radians(DIEDRO))


def _dorso(x):
    """Quota della superficie superiore dell'ala, dove la corda e' piu' spessa."""
    le, te, z = _ala_in(x)
    return z + (le - te) * (.16 - .07 * abs(x) / SEMI) * .55


META = dict(id='nightwing', cartella='bosses', nome='G5N SHINZAN', apertura_m=42.14, apertura_u=276, riquadro_u=(278, 224),
            verso=-1, tonneau=False, stati=('distrutto',), pxu=PXU, virate=[-12, -6, 0, 6, 12],
            eliche=[dict(x=centro_motore(i)[0], y=centro_motore(i)[1] + MEZZA_G + .13, z=_ala_in(centro_motore(i)[0])[2], r=30.9 / UPM / 2, pale=4)
                    for i in (0, 1, 3, 2)],
            bocche=[(0, 15.1 / UPM, 12.8 / UPM), (0, -46.7 / UPM, 11.3 / UPM), (0, 109.1 / UPM, 0), (0, -111.7 / UPM, 2.6 / UPM)],
            scarichi=[(centro_motore(i)[0], centro_motore(i)[1] + 14 / UPM, 5.9 / UPM) for i in (0, 1, 3, 2)],
            punte_ala=[(-SEMI + .08, -9.6 / UPM, 8.9 / UPM), (SEMI - .08, -9.6 / UPM, 8.9 / UPM)],
            fumo=[(centro_motore(i)[0], centro_motore(i)[1], .8) for i in range(4)] + [(0, -5.0, 1.2)],
            tagli_u=dict(ala=20, muso=.25, coda=.70),
            pezzi_extra=[('engine', 96, -20, 11.5, 19)],
            voce=dict(engines=[dict(x=x, y=y, z=round(_ala_in(x / UPM)[2] * UPM, 1), r=13) for x, y in MOTORI_U],
                      engine_dead='nightwing_engine_dead'))
META_NORD = dict(META, id='nightwing_nord', nome='G5N SHINZAN (ALEUTINE)')


# ---------- pittura ----------
class _Tela(Tela):
    """La tela e' grande e i segni sono tanti: qui ognuno lavora solo nel suo riquadro, stessi risultati."""

    def _riquadro(self, q, margine):
        xs, ys = [p[0] for p in q], [p[1] for p in q]
        return (max(0, int(min(xs) - margine)), max(0, int(min(ys) - margine)),
                min(self.w, int(max(xs) + margine) + 2), min(self.h, int(max(ys) + margine) + 2))

    def _segno(self, punti, colore, alfa, margine, disegna, sfuma=0.0):
        b = self._riquadro(punti, margine)
        if b[2] <= b[0] or b[3] <= b[1]:
            return
        m = Image.new('L', (b[2] - b[0], b[3] - b[1]), 0)
        disegna(ImageDraw.Draw(m), [(x - b[0], y - b[1]) for x, y in punti])
        if sfuma:
            m = m.filter(ImageFilter.GaussianBlur(sfuma * self.ppm))
        if alfa < 1:
            m = m.point(lambda v: int(v * alfa))
        self.col.paste(rgb(colore), b[:2], m)

    def poligono(self, pts, colore, alfa=1.0, sfuma=0.0):
        self._segno(self.pp(pts), colore, alfa, 3 * sfuma * self.ppm, lambda d, q: d.polygon(q, fill=255), sfuma)

    def cerchio(self, x, y, r, colore, alfa=1.0, sfuma=0.0, ry=None):
        cx, cy = self.p(x, y)
        R, RY = r * self.ppm, (ry or r) * self.ppm
        self._segno([(cx - R, cy - RY), (cx + R, cy + RY)], colore, alfa, 3 * sfuma * self.ppm,
                    lambda d, q: d.ellipse([*q[0], *q[1]], fill=255), sfuma)

    def linea(self, pts, larghezza, colore, alfa=1.0):
        w = max(1, round(larghezza * self.ppm))
        self._segno(self.pp(pts), colore, alfa, w, lambda d, q: d.line(q, fill=255, width=w, joint='curve'))

    def pannello(self, pts, chiuso=False, larghezza=.03, forza=.42):
        q = self.pp(pts + [pts[0]] if chiuso else pts)
        w = max(1, round(larghezza * self.ppm))
        ImageDraw.Draw(self.ril).line(q, fill=int(128 - 100 * forza), width=w, joint='curve')
        self._segno(q, '#14181a', 1.0, w, lambda d, r: d.line(r, fill=int(255 * forza * .75), width=w, joint='curve'))

    def fuliggine(self, x, y, lungo, largo, forza=.7, colore='#17140f'):
        cx, cy = self.p(x, y)
        b = self._riquadro([(cx - 3 * largo * self.ppm, cy), (cx + 3 * largo * self.ppm, cy + lungo * self.ppm)], 2)
        if b[2] <= b[0] or b[3] <= b[1]:
            return
        yy, xx = np.arange(b[1], b[3], dtype=np.float32), np.arange(b[0], b[2], dtype=np.float32)
        t = np.clip((yy - cy) / (lungo * self.ppm), 0, 1)
        prof = np.where((yy >= cy) & (t < 1), (1 - t) ** 1.4, 0)
        lar = (largo * self.ppm) * (.35 + .65 * t)
        m = prof[:, None] * np.exp(-((xx[None, :] - cx) / np.maximum(lar[:, None], 1)) ** 2)
        m *= .6 + .4 * rumore(b[3] - b[1], b[2] - b[0], .3 * self.ppm, self._s(), 2, (6, 1))
        self.col.paste(rgb(colore), b[:2], Image.fromarray((np.clip(m * forza, 0, 1) * 255).astype(np.uint8)))


_FATTE = {}


def _tele(nome, rotto):
    """Le livree si dipingono una volta sola per processo."""
    if (nome, rotto) not in _FATTE:
        _FATTE[nome, rotto] = livrea(nome, rotto)
    return _FATTE[nome, rotto]


def _strappo(x, y, r, seme, n=21):
    rng = np.random.default_rng(seme)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + rng.uniform(-.12, .12, n)
    q = r * rng.uniform(.5, 1.25, n) * (1 + .3 * np.cos(a - rng.uniform(0, 6)))
    return [(x + q[i] * np.cos(a[i]) * 1.15, y + q[i] * np.sin(a[i]) * .8) for i in range(n)]


# squarci del mezzo colpito: x, y, raggio
SQUARCI = [(-10.9, -1.3, 1.45), (-18.3, -1.6, .75), (4.6, -1.0, 1.15), (11.4, -2.0, .8), (.5, -5.4, 1.0), (-3.4, -12.6, .8), (-3.9, .9, .8)]
SVELTI = [(-6.4, -3.0, -4.6, -1.2), (12.6, -1.4, 13.5, .1), (-16.6, -.8, -15.4, .1), (1.9, -12.9, 3.2, -11.9)]   # pannelli strappati


def _buco(t, x, y, r, seme):
    bordo = _strappo(x, y, r, seme)
    t.cerchio(x, y, r * 1.9, CARBONE, .9, .3)
    t.poligono([(px - .09, py + .14) for px, py in bordo], '#a7a79d')          # lamiera nuda sul labbro
    t.poligono(bordo, '#050403')
    ImageDraw.Draw(t.lucido).polygon(t.pp(bordo), fill=255)
    ImageDraw.Draw(t.ril).polygon(t.pp(bordo), fill=30)
    for k in (-.55, -.1, .35):                                                  # centine a vista
        t.linea([(x + k * r, y - r * .55), (x + k * r + .2, y + r * .5)], .08, '#57503f')
    t.linea([(x - r * .8, y), (x + r * .8, y + .05)], .08, '#3a382f')
    for px, py in bordo[1::4]:
        t.cerchio(px, py, .1, '#ef7a1e', .9, .05)


def _ghiaccio(t, zona, seme, forza=.9):
    """Brina: chiazze chiare azzurrine e granulose."""
    z, d = t._maschera()
    d.polygon(t.pp(zona), fill=255)
    n = rumore(t.h, t.w, .55 * t.ppm, seme, 4)
    g = rumore(t.h, t.w, .09 * t.ppm, seme + 1, 2)
    a = np.clip((n * .7 + g * .5 - .62) * 3.2, 0, 1) * forza
    m = Image.composite(Image.fromarray((a * 255).astype(np.uint8)), Image.new('L', z.size, 0), z)
    t.incolla('#e3edf2', m)


def livrea(nome, distrutto=False):
    c = LIVREE[nome]
    nord = nome == 'nord'
    t = _Tela(*LIM, 50, c['base'], seme=51)
    if nord:
        t.macchie(c['macchia'], 6.6, .55, .05, seme=511)
        t.macchie(c['scura'], 3.0, .76, .05, seme=512, alfa=.85)
        t.macchie('#c2c9bd', 2.2, .72, .25, seme=513, alfa=.55)       # vernice slavata
    else:
        t.macchie(c['macchia'], 5.4, .54, .025, seme=521)
        t.macchie(c['scura'], 4.2, .60, .025, seme=522)
        t.macchie('#66784a', 2.0, .72, .06, seme=523, alfa=.75)

    def giunto(pts, forza=.6, chiuso=False, l=.085):
        t.pannello(pts, chiuso, l, forza)

    for s in (-1, 1):
        def S(pts):
            return [(s * x, y) for x, y in pts]
        # parti mobili: alettoni e flap, di tinta appena diversa
        for x0, x1, k in ((13.3, 19.6, .28), (2.1, 6.6, .27), (9.3, 13.0, .27)):
            q = [(x, _ala_in(x)[1] + (_ala_in(x)[0] - _ala_in(x)[1]) * k) for x in np.linspace(x0, x1, 8)]
            coda = [(x, _ala_in(x)[1] - .1) for x in np.linspace(x1, x0, 8)]
            t.poligono(S(q + coda), c['alettone'], .55)
            t.fessura(S([(x0, _ala_in(x0)[1])] + q + [(x1, _ala_in(x1)[1])]), .15)
            t.linea(S([(x, y + .14) for x, y in q]), .06, '#d5d8c8', .35)
            for x in np.linspace(x0 + .4, x1 - .4, 6):                # centine sotto la tela
                t.linea(S([(x, _ala_in(x)[1]), (x, _ala_in(x)[1] + (_ala_in(x)[0] - _ala_in(x)[1]) * (k - .03))]), .05, '#101410', .35)
        t.fessura(S([(16.4, _ala_in(16.4)[1]), (16.4, _ala_in(16.4)[1] + .9)]), .1)
        # longheroni e centine
        for k in (.17, .42, .62):
            giunto([(s * x, _ala_in(x)[0] - (_ala_in(x)[0] - _ala_in(x)[1]) * k) for x in (1.7, 8.0, 14.0, 20.3)], .55)
        for x in (3.1, 4.6, 6.1, 9.7, 11.2, 12.7, 16.2, 19.0):
            le, te, _ = _ala_in(x)
            giunto([(s * x, le - .15), (s * x, te + (le - te) * .28)], .42, l=.07)
            t.rivetti(S([(x + .17, le - .3), (x + .17, te + (le - te) * .3)]), .3, .05)
        for k in (.1, .5):
            t.rivetti([(s * x, _ala_in(x)[0] - (_ala_in(x)[0] - _ala_in(x)[1]) * k) for x in (1.9, 8.0, 14.0, 20.0)], .3, .048)
        # bocchettoni, sportelli dei serbatoi, fari, camminamenti
        for x, dy in ((4.3, 1.9), (5.5, 1.9), (10.4, 1.3), (11.9, 1.3)):
            y = _ala_in(x)[0] - dy
            t.cerchio(s * x, y, .2, '#191d1b')
            t.cerchio(s * x, y, .11, '#8f948a')
        for x0, x1 in ((2.6, 5.6), (10.0, 12.4)):
            y = _ala_in(x0)[0] - 2.6
            t.portello(s * x0, y - 1.1, s * x1, y, '#c4c8b4' if nord else '#7c8c62')
        t.cerchio(s * 15.9, _ala_in(15.9)[0] - .35, .22, '#e8e6c8')
        t.linea(S([(2.15, _ala_in(2.15)[0] - .9), (2.15, -2.6), (3.6, -2.55)]), .11, '#a8463a', .55)
        t.linea(S([(2.15, _ala_in(2.15)[0] - .9), (3.6, _ala_in(3.6)[0] - .9)]), .11, '#a8463a', .55)
        # bordo d'entrata: giallo fra fusoliera e motori interni, scrostato altrove
        t.poligono(S([(x, _ala_in(x)[0] + .2) for x in np.linspace(1.5, 7.6, 9)] + [(x, _ala_in(x)[0] - .72) for x in np.linspace(7.6, 1.5, 9)]), NERO, .7)
        t.poligono(S([(x, _ala_in(x)[0] + .2) for x in np.linspace(1.5, 7.6, 9)] + [(x, _ala_in(x)[0] - .6) for x in np.linspace(7.6, 1.5, 9)]), GIALLO)
        for x0, x1 in ((1.6, 7.4), (9.2, 13.6), (15.8, 20.6)):
            t.graffi(S([(x0, _ala_in(x0)[0] + .1), (x1, _ala_in(x1)[0] + .1), (x1, _ala_in(x1)[0] - .42), (x0, _ala_in(x0)[0] - .42)]), .5)
        t.graffi(S([(1.6, 2.2), (3.0, 2.0), (3.0, -3.6), (1.6, -3.8)]), .46)
        # insegna sulle semiali
        le, te, _ = _ala_in(17.6)
        t.hinomaru(s * 17.55, (le + te) / 2 - .02, 1.36, .24, colore='#bd241d', bordo_col=BIANCO)
        # fumo di scarico e colature dietro i motori
        for i in ((0, 1) if s < 0 else (2, 3)):
            x, y = centro_motore(i)
            for dx, lun, lar, f in ((-1.0, 8.0, .34, .9), (1.0, 7.0, .3, .85), (0, 9.0, .75, .5), (-1.6, 3.6, .1, .7), (1.7, 3.0, .09, .65)):
                t.fuliggine(x + dx, y + 2.0, lun, lar, f, '#140f0a')
        # piani di coda
        t.poligono(S([(x, -13.55 - .02 * x) for x in (.6, 3.5, 6.4)] + [(6.4, -14.7), (.6, -15.0)]), c['alettone'], .5)
        t.fessura(S([(.6, -13.55), (6.45, -13.68)]), .14)
        t.fessura(S([(3.4, -13.6), (3.4, -14.9)]), .09)
        for x in (1.6, 3.0, 4.4, 5.6):
            giunto([(s * x, -11.0), (s * x, -13.5)], .42, l=.07)
        giunto(S([(.6, -12.2), (6.6, -12.8)]), .5)
        t.rivetti(S([(.8, -11.5), (6.4, -12.35)]), .28, .048)
        t.graffi(S([(.8, -10.3), (6.8, -11.5), (6.8, -11.95), (.8, -10.9)]), .48)
        if nord:                                            # bande bianche di coda
            t.rettangolo(s * 3.9 - .5, -15.4, s * 3.9 + .5, -10.0, BIANCO)
    # fusoliera
    for y in (12.6, 11.0, 9.4, 6.2, 4.6, 1.0, -.9, -2.7, -4.0, -5.9, -8.6, -9.8, -11.4, -12.8):
        giunto([(-1.75, y), (1.75, y)], .55, l=.075)
        t.rivetti([(-1.3, y - .2), (1.3, y - .2)], .26, .045)
    for x in (-.8, .8):
        giunto([(x, 6.2), (x * .5, -13)], .4, l=.065)
        t.rivetti([(x * 1.35, 6.0), (x * .5, -12.6)], .3, .042)
    t.portello(-.55, 4.0, .55, 5.4, '#c4c8b4' if nord else '#7c8c62')
    t.portello(-.5, -.7, .5, .5)
    t.portello(-.45, -10.3, .45, -9.0, '#c4c8b4' if nord else '#7c8c62')
    t.cerchio(0, -2.0, .34, '#171b18')
    t.cerchio(0, -2.0, .17, '#8b9186')
    t.cerchio(0, 6.0, .2, '#171b18')
    if nord:
        for y0 in (-9.7, -11.0):
            t.rettangolo(-2.0, y0, 2.0, y0 + .75, BIANCO)
    else:
        t.rettangolo(-2.0, -10.1, 2.0, -9.1, BIANCO)
        t.rettangolo(-2.0, -10.55, 2.0, -10.28, '#bd241d')
    t.invecchia(1.0, 1.25)
    if nord:                                                # ghiaccio e sporco
        for s in (-1, 1):
            _ghiaccio(t, [(s * x, _ala_in(x)[0] + .3) for x in (7.0, 14, 20.9)] + [(s * x, _ala_in(x)[0] - .85) for x in (20.9, 14, 7.0)], 601 + s, .8)
            _ghiaccio(t, [(s * 13, -.2), (s * 21, -.4), (s * 21, -3), (s * 13, -3.5)], 611 + s, .3)
            _ghiaccio(t, [(s * .5, -9.9), (s * 7, -11.0), (s * 7, -11.9), (s * .5, -11.0)], 621 + s)
        _ghiaccio(t, [(-1.6, 12), (1.6, 12), (1.6, -2), (-1.6, -2)], 631, .5)
        t.macchie('#3d3a30', 1.0, .80, .2, seme=514, alfa=.35)

    g = _Tela(*LIM, 22, c['ventre'], seme=52)
    for s in (-1, 1):
        g.hinomaru(s * 17.55, -1.15, 1.36, .2)
        for x in (3.5, 10.6, 16):
            g.pannello([(s * x, 3), (s * x, -4)], False, .1)
    g.pannello([(-.9, 4), (-.9, -5), (.9, -5), (.9, 4)], True, .14)
    g.invecchia(1)

    l = _Tela(-17.2, 17.2, -2.6, 5.0, 50, c['base'], seme=53)
    l.macchie(c['macchia'], 4.6 if nord else 3.8, .56, .03, seme=531)
    l.macchie(c['scura'], 2.8, .66, .03, seme=532)
    l.rettangolo(-17.2, -2.6, 17.2, -.55, c['ventre'], sfuma=.16)
    for y in (12.6, 9.4, 4.6, -.9, -4.0, -8.6, -11.4):
        l.pannello([(y, -1.8), (y, 1.8)], False, .08)
    l.hinomaru(-7.3, .15, .95, .15)
    l.rettangolo(-10.1, -2.6, -9.1, 2.0, BIANCO)
    l.rivetti([(12, .8), (-13, .8)], .3, .045)
    # derive: timone, fascia e numero di coda
    l.fessura([(-14.0, .8), (-14.0, 4.6)], .13)
    l.pannello([(-12.4, .8), (-12.4, 4.4)], False, .07)
    l.rettangolo(-15.2, 2.95 if nord else 3.25, -10.6, 3.75, BIANCO)
    l.testo(-13.15, 1.95, 'Z2-371' if not nord else 'U-308', .76, BIANCO)
    l.invecchia(1.0)

    if distrutto:
        for tl, a in ((t, 1.0), (g, .7), (l, .9)):
            tl.macchie('#3a2a1e', 2.8, .55, .3, seme=71, alfa=.8 * a)
            tl.macchie(CARBONE, 3.0, .74, .12, seme=72, alfa=.9 * a)
        x, y = centro_motore(0)
        t.cerchio(x, y + .6, 2.3, CARBONE, .96, .35, ry=4.2)
        t.fuliggine(x, y + 2.5, 11.0, 1.6, 1.0, '#080605')
        t.fuliggine(.3, -5.6, 8.0, 1.1, .95, '#080605')
        for i, (x, y, r) in enumerate(SQUARCI):
            _buco(t, x, y, r, 80 + i)
            t.fuliggine(x, y, 4.0, r * .55, .7, '#0b0908')
        for i, (x0, y0, x1, y1) in enumerate(SVELTI):
            rng = np.random.default_rng(40 + i)
            q = [(x + rng.uniform(-.25, .25), y + rng.uniform(-.25, .25)) for x, y in ((x0, y0), ((x0 + x1) / 2, y0), (x1, y0), (x1, y1), ((x0 + x1) / 2, y1), (x0, y1))]
            t.poligono(q, '#2b2a22')
            for k in np.arange(x0 + .3, x1, .55):                      # centine storte, alcune spezzate
                t.linea([(k, y0 + .1), (k + rng.uniform(-.15, .15), y0 + (y1 - y0) * rng.uniform(.45, .95))], .09, '#6f6d5a')
            t.linea([(x0, y0 + (y1 - y0) * .62), (x1, y0 + (y1 - y0) * .45)], .07, '#565445')
            t.linea([(x0, y1), ((x0 + x1) / 2, y1 - .08)], .1, '#b4b4aa')      # lamiera nuda sul bordo strappato
            t.pannello(q, True, .12, .9)
    return t, g, l


# ---------- pezzi ----------
def _inclina(ob, asse_x, z0, gradi):
    """Inclina una deriva verso l'esterno (nei vertici, cosi' la vernice resta al suo posto): dall'alto se ne vede il fianco."""
    k = np.tan(np.radians(gradi))
    for v in ob.data.vertices:
        v.co.x += np.sign(asse_x) * max(0, v.co.z - z0) * k
    ob.data.update()


def _lembi(M, x, y, r, z, seme):
    rng = np.random.default_rng(seme)
    m = B.materiale('lembo', '#9a9d98', .42, .8)
    for a in rng.uniform(0, 2 * np.pi, 4):
        c, s = np.cos(a), np.sin(a) * .8
        punta = (x + c * r * .4, y + s * r * .4, z + r * rng.uniform(.3, .55))
        F.cilindro((x + c * r - s * r * .25, y + s * r + c * r * .25, z), punta, .09, m, r2=.015, lati=4, nome='lembo')
        F.cilindro((x + c * r + s * r * .25, y + s * r - c * r * .25, z), punta, .06, m, r2=.015, lati=4, nome='lembo')


def gondola(M, x, y, z, v, cof, ogiva, bruciata=False):
    """Gondola motore centrata in (x, y): cofano stellare, flabelli, presa del carburatore, scarichi e coda affusolata."""
    y0, y1 = y + MEZZA_G, y - MEZZA_G
    r = R_COFANO
    A.motore_radiale(M, y0, r, 2.25, cof, x=x, z=z, ogiva=(.34, .62), mat_ogiva=ogiva, cilindri=14, bocca=.84)
    F.anello(x, y0 - .02, z, r * .90, .075, M.acciaio if bruciata else M.alluminio, asse='y', nome='labbro')
    F.fusoliera([(y0 - 2.2, r * .93, z + r * .93, z - r * .93, 2), (y0 - 3.4, r * .86, z + r * .9, z - r * .86, 2.1), (y - .9, r * .72, z + r * .80, z - r * .70, 2),
                 (y - 2.6, r * .52, z + r * .60, z - r * .44, 2), (y - 3.6, r * .32, z + r * .42, z - r * .2, 2), (y1 + .45, .08, z + .24, z + .06, 2)], v, x0=x, nome='gondola')
    for d in (-.55, -1.75):                                              # fascette del cofano
        F.anello(x, y0 + d, z, r * 1.0, .03, M.brunito, asse='y', nome='fascetta')
    # prese d'aria sul dorso
    F.fusoliera([(y0 - 1.55, .34, z + r + .2, z + r - .35, 3.5), (y0 - 2.4, .3, z + r + .14, z + r - .4, 3), (y0 - 3.5, .05, z + r - .12, z + r - .3, 2)], v, x0=x, nome='presa')
    F.cilindro((x, y0 - 1.50, z + r + .02), (x, y0 - 1.57, z + r + .02), .22, M.scuro, nome='bocca_presa')
    # scarichi a mazzetti dietro i flabelli
    for s in (-1, 1):
        for k, ang in enumerate((8, 34, 60)):
            a = np.radians(ang)
            p = (x + s * np.cos(a) * r * .96, y0 - 2.15 - k * .06, z + np.sin(a) * r * .96)
            q = (x + s * np.cos(a) * r * 1.12, y0 - 3.0 - k * .12, z + np.sin(a) * r * 1.02)
            F.cilindro(p, q, .12, M.bruciato, r2=.10, lati=10, nome='scarico')
            F.cilindro(q, (q[0], q[1] - .12, q[2]), .085, M.scuro, lati=10, nome='bocca_scarico')


def torretta(M, y, z, r, tel, verso=1, rotta=False):
    F.anello(0, y, z - .05, r * 1.08, .14, tel)
    F.cilindro((0, y, z - .5), (0, y, z - .02), r * 1.05, M.scuro, nome='pozzo')
    F.sfera(0, y - .1 * verso, z - .08, r * .34, M.cuoio, nome='artigliere')
    for s in (-1, 1):
        F.scatola(s * .22, y + verso * r * .15, z + r * .30, .16, .7, .18, M.acciaio, .04, nome='culatta')
        F.cilindro((s * .22, y + verso * .4, z + r * .55), (s * .24, y + verso * (r + 1.15), z + r * .62), .10, M.brunito, nome='canna')
        F.cilindro((s * .24, y + verso * (r + 1.15), z + r * .62), (s * .245, y + verso * (r + 1.55), z + r * .63), .13, M.scuro, nome='spegnifiamma')
    F.sfera(0, y, z, r, M.vetro_t, (1, 1, .68), 'cupola')
    for ang in (0, 60, 120):
        a = np.radians(ang)
        A._nastro([(np.cos(a) * r * np.sin(q), y + np.sin(a) * r * np.sin(q), z + r * .7 * np.cos(q)) for q in np.linspace(-1.45, 1.45, 24)], .085, tel)
    if not rotta:                                                        # riflesso del sole sulla cupola
        A._nastro([(r * .6 * np.cos(q), y + r * .6 * np.sin(q), z + r * .62) for q in np.radians(np.linspace(205, 275, 10))], .075, M.riflesso)


def _costruisci(stato=None, nome='giungla'):
    rotto = stato == 'distrutto'
    c = LIVREE[nome]
    M = A.Materiali()
    M.vetro = B.vetro('vetro_g', (.30, .62, .80), .42)
    M.vetro_t = B.vetro('vetro_t', (.34, .66, .84), .36)
    M.riflesso = B.materiale('riflesso', '#eaf6ff', .1, luce_propria=.85)
    if rotto:
        M.vetro = B.vetro('vetro_nero', (.05, .08, .09), .7)
    v = B.vernice('vernice', *_tele(nome, rotto), rilievo=.03, lustro=.04 if rotto else .16)
    tel = B.materiale('telaio', c['telaio'], .5, .2)
    cof = B.materiale('cofano', c['cofano'], .35, .45)
    ogiva = B.materiale('ogiva_c', c['ogiva'], .35, .4)
    arso = B.materiale('cofano_arso', '#130e0b', .75, .3)
    # fusoliera alta e squadrata
    F.fusoliera([(13.2, 1.20, 1.12, -1.20, 2.1), (11.8, 1.45, 1.38, -1.55, 2.2), (9.5, 1.66, 1.56, -1.82, 2.4), (5.0, 1.76, 1.66, -1.95, 2.6), (.5, 1.76, 1.66, -1.92, 2.6),
                 (-3.5, 1.56, 1.55, -1.55, 2.4), (-7.0, 1.20, 1.36, -1.02, 2.3), (-10.5, .84, 1.16, -.45, 2.2), (-13.0, .60, 1.05, -.1, 2.1), (-14.3, .52, 1.00, .0, 2.0)], v, passi=130)
    # muso vetrato: serra, puntatore, mitragliatrice
    F.cilindro((0, 13.24, -.04), (0, 13.14, -.04), 1.18, M.scuro, nome='paratia')
    F.scatola(0, 13.9, -.75, 1.4, 1.5, .14, M.interno, .03, nome='piano')
    F.scatola(.3, 14.5, -.6, .5, .5, .35, M.brunito, .06, nome='mirino')
    F.sfera(-.2, 13.85, -.2, .36, M.tela_volo, nome='puntatore')
    F.sfera(-.2, 14.05, .14, .19, M.cuoio, nome='casco')
    A.tettuccio(M, [(15.9, .14, .22, -.22, 2), (15.65, .58, .58, -.62, 2), (15.0, .95, .90, -.96, 2), (14.2, 1.14, 1.07, -1.12, 2.1), (13.2, 1.21, 1.14, -1.22, 2.1)],
                montanti=(15.62, 14.95, 14.15, 13.25), correnti=(20, 55, 90, 125, 160, 200, 340), mat_telaio=tel, spessore=.13)
    F.cilindro((0, 15.6, -.1), (0, 16.66, -.1), .11, M.brunito, nome='canna')
    # cabina a gradino con due piloti
    A.abitacolo(M, 11.2, 7.4, 1.08, 1.60)
    for s in (-1, 1):
        A.pilota(M, 9.6, 1.95, x=s * .55, scala=1.45, schienale=False)
    A.tettuccio(M, [(12.0, .30, 1.55, 1.1, 2.3), (11.0, 1.02, 2.20, .92, 2.5), (9.4, 1.17, 2.42, .92, 2.8), (7.8, 1.05, 2.26, .98, 2.6), (6.6, .34, 1.72, 1.2, 2.2)],
                montanti=(11.05, 10.2, 9.3, 8.4, 7.6), correnti=(50, 90, 130, 14, 166), mat_telaio=tel, spessore=.14)
    for y in (10.55, 8.9):
        if not rotto:
            A._nastro([(-.80, y - .1, 2.30), (-.50, y + .25, 2.45), (-.25, y + .45, 2.47)], .09, M.riflesso)
    # carenatura dorsale dietro la cabina
    F.fusoliera([(7.0, .62, 1.95, 1.3, 2.2), (5.0, .42, 1.92, 1.3, 2.4), (3.6, .1, 1.72, 1.4, 2)], v, nome='dorso')
    # torrette dorsali e di coda
    torretta(M, 2.3, 1.82, .98, tel, 1, rotto)
    torretta(M, -7.15, 1.52, .90, tel, -1, rotto)
    A.tettuccio(M, [(-14.2, .54, 1.02, -.02, 2), (-14.8, .50, .97, .02, 2), (-15.25, .38, .86, .14, 2), (-15.45, .14, .62, .34, 2)],
                montanti=(-14.25, -14.75, -15.2), correnti=(40, 90, 140, 0, 180), mat_telaio=tel, spessore=.12)
    for s in (-1, 1):
        F.cilindro((s * .14, -15.1, .42), (s * .16, -17.02, .42), .09, M.brunito, nome='canna')
    # cupole laterali
    for s in (-1, 1):
        F.sfera(s * 1.42, -4.7, .35, .62, M.vetro_t, (.9, 1.7, .9), 'goccia')
        A._nastro([(s * (1.42 + .60 * np.sin(q)), -4.7 + 1.05 * np.cos(q), .35) for q in np.linspace(.08, np.pi - .08, 18)], .12, tel)
        A._nastro([(s * 1.45, -4.7, .35 + .6), (s * 2.0, -4.7, .35)], .1, tel)
        F.cilindro((s * 1.85, -4.85, .45), (s * 2.95, -5.9, .5), .08, M.brunito, nome='canna')
        for k in (10.6, 9.9, 5.6, 1.0, -3.0):                              # finestrini
            F.sfera(s * (1.64 if k < 9 else 1.56), k, .55, .2, M.scuro, (.4, 1.1, 1), 'oblo')
    # ala media a freccia, raccordi
    F.ala(F.pianta_trapezia(SEMI, 7.7, 2.6, 3.25, freccia=3.25, diedro=DIEDRO, z0=Z_ALA, spess=(.16, .09), punta=.13), v)
    for i in range(4):
        x, y = centro_motore(i)
        giu = rotto and i == 0
        gondola(M, x, y, _ala_in(x)[2], arso if giu else v, arso if giu else cof, M.brunito if giu else ogiva, giu)
    # luci di via, tubo di Pitot, scaricatori
    for s in (-1, 1):
        F.sfera(s * 20.85, -1.0, Z_ALA + 20.85 * np.tan(np.radians(DIEDRO)) + .18, .16, M.scuro if rotto else (M.rosso_luce if s < 0 else M.verde_luce), (1, 2.2, 1))
        for x in (14.5, 16.0, 17.5, 19.0):
            le, te, z = _ala_in(x)
            F.cilindro((s * x, te + .1, z), (s * x, te - .42, z), .028, M.brunito, nome='scaricatore')
    F.cilindro((-19.4, -.5, 1.4), (-19.4, 1.25, 1.4), .06, M.acciaio, nome='pitot')
    # impennaggi: piano orizzontale e due derive alle estremita'
    F.ala(F.pianta_trapezia(6.9, 5.0, 2.9, -9.9, freccia=1.45, z0=.72, spess=(.11, .08), punta=.10), v, camber=0)
    for s in (-1, 1):
        for o in F.ala([(z, le, te, s * 6.85, .13) for z, le, te in ((-.35, -12.7, -14.3), (.2, -11.6, -14.9), (.72, -11.0, -15.15), (1.9, -11.3, -15.3), (3.0, -11.9, -15.3), (3.7, -12.6, -15.1), (4.1, -13.5, -14.7))],
                       v, specchia=False, verticale=True, nome='deriva'):
            _inclina(o, s, .72, 34)
        F.cilindro((s * 6.85, -15.1, .9), (s * 6.85, -15.65, .9), .045, M.brunito, nome='scaricatore')
    # antenne: albero, fili verso le derive, anello del radiogoniometro
    F.cilindro((0, 5.3, 1.6), (0, 4.9, 3.9), .1, M.brunito, r2=.05, nome='albero')
    if not rotto:
        for s in (-1, 1):
            F.cilindro((0, 4.9, 3.9), (s * 8.5, -13.2, 3.45), .018, M.acciaio, lati=6, nome='filo')
    else:
        F.cilindro((0, 4.9, 3.9), (-3.2, -4.0, 1.9), .028, M.brunito, lati=6, nome='filo')
    F.anello(0, 3.9, 2.3, .36, .06, M.brunito, asse='x')
    if rotto:
        for i, (x, y, r) in enumerate(SQUARCI[:4]):
            _lembi(M, x, y, r, _dorso(x) - .05, 90 + i)
        _lembi(M, .5, -5.4, 1.0, 1.5, 96)
        x, y = centro_motore(0)
        _lembi(M, x, y + 1.0, 1.1, _ala_in(x)[2] + R_COFANO - .1, 97)
    bpy.context.view_layer.update()


def costruisci(stato=None, **kw):
    _costruisci(stato, 'giungla')
    return dict(META)


def costruisci_nord(stato=None, **kw):
    _costruisci(stato, 'nord')
    return dict(META_NORD)


PEZZI = {'nightwing': (META, costruisci), 'nightwing_nord': (META_NORD, costruisci_nord)}


# ---------- la gondola bruciata, da stendere sul motore distrutto ----------
def motore_morto():
    import produci as P
    t_w, t_h = 40, 76
    B.nuovo(int(os.environ.get('CAMP', 32)))
    M = A.Materiali()
    n = _Tela(-2.0, 2.0, -5.5, 5.5, 90, '#2a2521', seme=61)
    n.macchie('#5d3d28', 1.3, .55, .1, seme=611)
    n.macchie('#8d857a', .7, .76, .05, seme=612, alfa=.8)           # lamiera nuda
    n.macchie('#0b0807', 1.0, .55, .08, seme=613)
    for y in (2.6, .9, -.9, -2.6):
        n.pannello([(-1.6, y), (1.6, y)], False, .09, .8)
    for i, (x, y, r) in enumerate(((.25, 1.1, .62), (-.4, -1.2, .5))):
        _buco(n, x, y, r, 30 + i)
    v = B.vernice('arsa', n, rilievo=.05, lustro=0)
    cof = B.materiale('cofano_arso', '#1a1310', .7, .4)
    M.acciaio = B.materiale('acciaio_arso', '#3a2e26', .6, .6)
    M.alluminio = B.materiale('lamiera_arsa', '#6a5c50', .5, .7)
    gondola(M, 0, 0, 0, v, cof, M.acciaio, True)
    _lembi(M, .2, 1.1, .75, R_COFANO - .12, 5)
    _lembi(M, -.35, -1.2, .6, .72, 6)
    for a in (.7, 2.6, 4.4):                                          # pale piegate
        c, s = np.cos(a), np.sin(a)
        F.cilindro((c * .2, MEZZA_G + .2, s * .2), (c * 1.55, MEZZA_G + .15, s * 1.55), .12, M.brunito, r2=.09, nome='pala')
        F.cilindro((c * 1.55, MEZZA_G + .15, s * 1.55), (c * 2.0 - s * .4, MEZZA_G - .5, s * 2.0 + c * .4), .09, M.acciaio, r2=.03, nome='pala')
    bpy.context.view_layer.update()
    B.luce(-1)
    vecchio, B.PXU = B.PXU, 3
    foto = B.nitido(B.scatta(t_w, t_h, 1 / UPM, ss=3, normali=False)[0])
    B.PXU = vecchio
    W, H = t_w * 3, t_h * 3
    yy, xx = np.mgrid[0:H, 0:W]
    x, y = (xx + .5) / 3 - t_w / 2, (yy + .5) / 3 - t_h / 2
    q = rumore(H, W, 22, 12, 4) - .5
    so = np.clip((1.2 - np.hypot(x / 13, (y - 4) / 30) - q * .7) / .6, 0, 1) * .75
    so *= np.clip((t_w / 2 - np.abs(x)) / 3, 0, 1) * np.clip((t_h / 2 - np.abs(y)) / 7, 0, 1)
    bg = Image.fromarray(np.dstack([np.full((H, W), 17), np.full((H, W), 14), np.full((H, W), 12), so * 255]).astype(np.uint8), 'RGBA')
    bg.alpha_composite(foto)
    bg = B.sbordo(bg)
    bg.save(os.path.join(P.RADICE, 'assets', 'enemies/air', 'nightwing_engine_dead.webp'), lossless=True, method=6)
    P.manifest('enemies/air', 'nightwing_engine_dead', dict(file='nightwing_engine_dead.webp', w=t_w, h=t_h, scale=3, frames=1,
               note='gondola bruciata con fuliggine: si mette col centro sul punto «engines» del nightwing (stesso verso, muso in alto), e si spegne il disco dell’elica di quel motore'))


if __name__ == '__main__':
    motore_morto()
