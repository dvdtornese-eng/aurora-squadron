"""Seconda livrea di sei nemici: stesse forme, stesse misure, vernice diversa.

Modulo sottile: non tocca i moduli base. Mentre si costruisce, al posto della loro Tela mette una Tela che ridipinge
(colori sostituiti, un fondo prima dei dettagli, le macchie grandi per ultime) e poi rimette tutto com'era.
Le livree originali restano identiche.

    SPRITE_THREAD=1 python produci.py livree2        (SOLO=raptor_verde,... per farne solo alcune)

Storia: sono livree "di famiglia" plausibili, non ritratti di singoli aerei. Bande, fulmini e la loro posizione
sono scelte di leggibilita' [DA VERIFICARE].
"""
import contextlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from tela import Tela
from mezzi import zero_a6m2 as A2, zero_a6m3 as A3, alf_e7k as E7, hayabusa_ki43 as KI, kate_b5n as KA, betty_g4m as BE

BIANCO, GIALLO, ROSSO = '#efece0', '#e8b224', '#b02a1e'


# ---------- la Tela che ridipinge ----------
def _tela(mappa, fondo, sopra):
    """mappa: colore originale -> nuovo; fondo e sopra: {seme della tela: funzione(tela)}."""
    class Ridipinta(Tela):
        def __init__(self, *a, **kw):
            if 'colore' in kw:
                kw['colore'] = mappa.get(kw['colore'], kw['colore'])
            elif len(a) > 5:
                a = a[:5] + (mappa.get(a[5], a[5]),) + a[6:]
            super().__init__(*a, **kw)
            if self.seme in fondo:
                fondo[self.seme](self)

        def incolla(self, colore, maschera, alfa=1.0):
            if isinstance(colore, str):
                colore = mappa.get(colore, colore)
            super().incolla(colore, maschera, alfa)

        def invecchia(self, *a, **kw):
            if self.seme in sopra:
                sopra[self.seme](self)
            super().invecchia(*a, **kw)
    return Ridipinta


@contextlib.contextmanager
def _al_posto(*cambi):
    """(modulo, nome, valore): sostituisce e alla fine ripristina."""
    vecchi = [(m, n, getattr(m, n)) for m, n, _ in cambi]
    try:
        for m, n, v in cambi:
            setattr(m, n, v)
        yield
    finally:
        for m, n, v in vecchi:
            setattr(m, n, v)


def pennellate(t, colore, quante, lungo, largo, seme, angolo=35, sparso=22, alfa=.96):
    """Colpi di pennellone dati a mano: strisce tozze, inclinate, con i bordi sfrangiati."""
    rng = np.random.default_rng(seme)
    m = Image.new('L', (t.w, t.h), 0)
    d = ImageDraw.Draw(m)
    nx = max(1, int(np.sqrt(quante * (t.xmax - t.xmin) / (t.ymax - t.ymin))))
    ny = max(1, quante // nx)
    for i in range(nx):
        for j in range(ny):       # a griglia sfalsata: coprono dappertutto, senza grumi
            x = t.xmin + (i + rng.uniform(.1, .9)) * (t.xmax - t.xmin) / nx
            y = t.ymin + (j + rng.uniform(.1, .9)) * (t.ymax - t.ymin) / ny
            a = np.radians(angolo + rng.normal(0, sparso))
            L, W = rng.uniform(*lungo), rng.uniform(*largo)
            for k in (-.3, 0, .3):     # tre passate affiancate
                ll = L * rng.uniform(.7, 1.1)
                cx, cy = x - np.sin(a) * W * k, y + np.cos(a) * W * k
                p = [(cx + np.cos(a) * ll * u, cy + np.sin(a) * ll * u + rng.normal(0, W * .08)) for u in (-.5, 0, .5)]
                d.line(t.pp(p), fill=255, width=max(1, round(W * .55 * t.ppm)), joint='curve')
                for q in (p[0], p[-1]):
                    X, Y = t.p(*q)
                    R = W * .27 * t.ppm
                    d.ellipse([X - R, Y - R, X + R, Y + R], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(.022 * t.ppm))
    t.incolla(colore, m, alfa)


# ---------- A6M2: grigio con verde scuro a pennellate (campo di Rabaul) ----------
def _raptor():
    def fondo(t):
        lato = t.seme == 23
        n = int((t.xmax - t.xmin) * (t.ymax - t.ymin) * 1.05)
        pennellate(t, '#2c4226', n, (.55, 1.6), (.38, .72), 521, sparso=48)
        pennellate(t, '#41562f', n // 4, (.4, 1.0), (.2, .36), 522, angolo=-30, sparso=40, alfa=.85)
        if lato:
            t.rettangolo(t.xmin, t.ymin, 2.9, -.22, '#a9ab9c', sfuma=.06)
    T = _tela({'#a3a892': '#b3b5a4'}, {21: fondo, 23: fondo}, {})
    return [(A2, 'Tela', T)]


# ---------- A6M3: grigio-verde uniforme invecchiato, bande di comando e numeri di coda ----------
def _wasp():
    def chiazze(t):      # niente mimetica: solo vernice stinta e rifatta a toppe
        t.macchie('#66705a', 2.2, .55, .5, seme=611, alfa=.5)
        t.macchie('#8b8a70', 1.0, .66, .2, seme=612, alfa=.45)

    def sopra(t):
        t.rettangolo(-.75, -2.6, .75, -1.0, '#14170f')
        t.rettangolo(-.75, -2.5, .75, -1.1, GIALLO)
        for s in (-1, 1):
            t.rettangolo(min(s * .55, s * 2.4), -5.2, max(s * .55, s * 2.4), -3.75, GIALLO)      # meta' posteriore dei piani di coda
            t.rettangolo(min(s * .55, s * 2.4), -3.75, max(s * .55, s * 2.4), -3.6, '#14170f')

    def fianco(l):
        l.rettangolo(-2.55, -1.2, -1.15, 1.9, GIALLO)
        l.rettangolo(-5.2, .95, -3.3, 1.35, GIALLO)
        l.testo(-4.2, .62, '2-190', .3, '#14170f')
    T = _tela({'#a3a892': '#777f66'}, {}, {21: sopra, 23: fianco})
    return [(A2, 'Tela', T), (A3, 'chiazze', chiazze)]


# ---------- E7K: grigio chiaro navale, coda rossa ----------
def _hornet():
    grigio = '#c3c7c4'

    def coda(t):
        t.rettangolo(-2.8, -6.2, 2.8, -3.95, '#b3261c')
        t.rettangolo(-.65, -3.95, .65, -3.78, BIANCO)

    def fianco(l):
        l.rettangolo(-6.2, -1.3, -3.95, 2.2, '#b3261c')
        l.testo(-5.0, 1.1, 'ZI-12', .2, BIANCO)
    T = _tela({'#4a5933': '#aeb4b2'}, {}, {31: coda, 32: coda, 33: fianco})
    return [(E7, 'Tela', T), (E7, 'OLIVA', grigio), (E7, 'ARGENTO', '#b4b9b8')]


# ---------- Ki-43: verde oliva pieno, bande bianche sulle ali, fulmine in coda ----------
def _viper():
    oliva = '#6d6a2c'

    def fulmine(t, s):
        p = [(.28, -2.85), (1.25, -3.35), (.98, -3.45), (1.95, -4.0), (.75, -3.62), (1.02, -3.48), (.28, -3.25)]
        t.poligono([(s * x, y) for x, y in p], BIANCO)

    def sopra(t):
        for s in (-1, 1):
            t.rettangolo(min(s * 1.95, s * 2.95), -.7, max(s * 1.95, s * 2.95), 2.3, BIANCO)
            # piani di coda bianchi con il fulmine rosso
            t.rettangolo(min(s * .28, s * 2.2), -4.8, max(s * .28, s * 2.2), -2.5, BIANCO)
            p = [(.3, -2.95), (1.35, -3.3), (1.1, -3.45), (2.1, -3.95), (.8, -3.7), (1.05, -3.52), (.3, -3.4)]
            t.poligono([(s * x, y) for x, y in p], ROSSO)

    def fianco(l):
        l.poligono([(-3.2, 1.3), (-4.0, .9), (-3.8, .82), (-4.55, .25), (-3.6, .65), (-3.85, .75)], BIANCO)
    T = _tela({}, {}, {43: sopra, 45: fianco})
    base = KI.livrea

    def livrea(**kw):
        t, g, l = base(**kw)
        t.linea = t.poligono = lambda *a, **k: None      # la freccia rossa del modulo base non si ridipinge sopra
        return t, g, l
    return [(KI, 'Tela', T), (KI, 'METALLO', oliva), (KI, 'chiazze', lambda t, densita=1.0: None),
            (KI, 'freccia', lambda l: None), (KI, 'livrea', livrea)]


# ---------- B5N: verde scuro a chiazze su metallo nudo, cofano nero, bande gialle ----------
def _lancer():
    metallo, verde = '#c2c6c4', '#263c27'

    def chiazze(t):
        t.macchie('#a9aeae', 1.2, .55, .3, seme=711, alfa=.7)
        t.macchie(verde, 1.65, .43, .05, seme=712)
        t.spruzzi(verde, int((t.xmax - t.xmin) * (t.ymax - t.ymin) * 1.1), (.1, .28), seme=713, alfa=.95)

    def fondo_l(l):
        chiazze(l)

    def sopra(t):
        t.rettangolo(-.75, -3.05, .75, -1.85, GIALLO)
        for s in (-1, 1):
            t.rettangolo(min(s * 3.95, s * 4.6), -2.4, max(s * 3.95, s * 4.6), 2.0, GIALLO)
            t.rettangolo(min(s * 1.45, s * 2.05), -6.2, max(s * 1.45, s * 2.05), -3.55, GIALLO)

    def fianco(l):
        l.rettangolo(-3.05, -.6, -1.85, 2.4, GIALLO)
        l.rettangolo(-6.2, 1.15, -4.3, 1.5, GIALLO)
    T = _tela({'#48593f': '#b0b5b2', '#33432f': '#cbcecc', KA.ROSSO: '#b9bebc'}, {31: chiazze, 33: fondo_l}, {31: sopra, 33: fianco})
    return [(KA, 'Tela', T), (KA, 'VERDE', metallo), (KA, 'VENTRE', '#b2b6b4')]


# ---------- G4M: verde scuro pieno usurato, ventre e bordi in metallo, coda con banda bianca ----------
def _titan():
    verde, metallo = '#2b472c', '#9da4a2'

    def bordo(t, pts, largo, seme):
        """Striscia di metallo nudo lungo un bordo: la vernice se n'e' andata a strappi."""
        t.linea(pts, largo, metallo, .93)
        rng = np.random.default_rng(seme)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for u in rng.uniform(0, 1, int(np.hypot(x1 - x0, y1 - y0) * 5)):
                t.cerchio(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u - rng.uniform(0, largo * .8), rng.uniform(.05, .17), metallo, .9, .02)

    def sopra(t):
        for s in (-1, 1):
            bordo(t, [(s * 7.6, 1.34), (s * 11.0, .79), (s * 12.3, .4)], .42, 800 + s)
            # il giallo di riconoscimento resta, largo e continuo
            t.poligono([(s * 1.1, 2.5), (s * 7.7, 1.42), (s * 7.7, .98), (s * 1.1, 2.04)], '#d8a526')
            bordo(t, [(s * .5, -7.6), (s * 2.6, -8.1), (s * 4.55, -8.6)], .28, 810 + s)
            t.poligono([(s * 11.45, 1.0), (s * 12.6, .6), (s * 12.6, -1.6), (s * 11.45, -1.6)], metallo)     # punte d'ala
            t.rettangolo(min(s * 2.1, s * 3.25), -11.0, max(s * 2.1, s * 3.25), -7.2, BIANCO)                # banda sui piani di coda
        t.rettangolo(-1.25, -7.55, 1.25, -5.75, BIANCO)

    def fianco(l):
        l.rettangolo(-7.55, -1.8, -5.75, 1.4, BIANCO)
    T = _tela({'#c79a2c': '#d8a526'}, {}, {41: sopra, 43: fianco})
    return [(BE, 'Tela', T), (BE, 'GRIGIO', verde), (BE, 'VERDE', '#2b472c'), (BE, 'MARRONE', '#31492d'), (BE, 'VENTRE', metallo)]


# ---------- schede ----------
def _voce(ident, base, cambi):
    meta = dict(base.META, id=ident)

    def costruisci(stato=None, **kw):
        with _al_posto(*cambi()):
            if stato:
                base.costruisci(stato=stato)
            else:
                base.costruisci()
        return dict(meta)
    return meta, costruisci


PEZZI = {k: _voce(k, b, c) for k, b, c in (
    ('raptor_verde', A2, _raptor), ('wasp_grigio', A3, _wasp), ('hornet_grigio', E7, _hornet),
    ('viper_oliva', KI, _viper), ('lancer_metallo', KA, _lancer), ('titan_verde', BE, _titan))}
