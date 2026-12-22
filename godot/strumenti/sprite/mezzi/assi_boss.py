"""I tre assi: lo Zero del Tainan, l'A6M3 di Lunga e il Ki-43 della pattuglia, grandi il doppio e passa (336 px).
Prova: BOSS=reapers_zero|reapers_lunga|reapers_ki43 python prova.py assi_boss"""
import os
import numpy as np
import aereo as A
import banco as B
from mezzi import zero_a6m2 as Z, zero_a6m3 as M3, hayabusa_ki43 as K

COMUNE = dict(cartella='bosses', apertura_u=84, verso=-1, virata=3, tonneau=True, colonne=5, stati=())


def meta_boss(base, **kw):
    m = {k: v for k, v in base.items() if k not in ('cartella', 'apertura_u', 'riquadro_u', 'id', 'nome')}
    return {**m, **COMUNE, **kw}


def finezze(t, semi, seme=7):
    """Segni minuti che si vedono solo a questa misura: rivetti fitti, tappi, sportelli, scritte, colature."""
    rng = np.random.default_rng(seme)
    for s in (-1, 1):
        for y in (1.72, 1.18, .62, .12):
            t.rivetti([(s * .8, y), (s * (semi - .5), y * .7 + .25)], .11, .013)
        for x in (1.62, 3.1, 3.9, 4.7):
            t.rivetti([(s * x, 1.95), (s * x, .0)], .12, .012)
        # tappi dei serbatoi con anello rosso, sportelli delle munizioni, occhielli
        for x, y in ((1.05, 1.45), (1.7, .45)):
            t.cerchio(s * x, y, .085, '#8d2b22')
            t.cerchio(s * x, y, .055, '#8a8f88')
        for x in (2.95, 3.3):
            t.portello(s * x - .13, .95, s * x + .13, 1.45)
            t.cerchio(s * x, 1.2, .025, '#22282a')
        # trattini di "non calpestare" al bordo degli alettoni e colature dietro gli sportelli
        for x in np.arange(3.2, semi - .5, .22):
            t.linea([(s * x, .02 + (x - 3) * .09), (s * (x + .1), .03 + (x - 3) * .09)], .028, '#8d2b22', .8)
        for x in (1.05, 2.3, 3.1):
            t.fuliggine(s * x, 1.0, 1.1, .045, .55)
        for _ in range(12):     # sbeccature sparse
            x, y = rng.uniform(.8, semi - .6), rng.uniform(.1, 1.9)
            t.cerchio(s * x, y, rng.uniform(.01, .022), '#aeb3b0', .55)
    for y in np.arange(-3.6, -1.0, .42):
        t.rivetti([(-.34, y), (.34, y)], .09, .012)
    for y in (-1.45, -2.5):
        t.portello(-.16, y - .15, .16, y + .15)


def vittorie(tl, x, y, n, per_riga=5, dx=.11, dy=.3, lato=False):
    """Tacche delle vittorie: aeroplanini bianchi in fila (lato=True: sulla fiancata, muso verso +x)."""
    for i in range(n):
        cx, cy = x + (i % per_riga) * dx * 1.5, y - (i // per_riga) * dy
        forma = [(0, .11), (.022, .035), (.075, 0), (.022, -.005), (.015, -.07), (.045, -.1), (-.045, -.1), (-.015, -.07), (-.022, -.005), (-.075, 0), (-.022, .035)]
        pts = [(cx + (v if lato else u), cy + (u if lato else v)) for u, v in forma]
        tl.poligono(pts, '#f0ede2')


# ---------- Zero del Tainan ----------
def zero_tainan():
    M = A.Materiali()
    t, g, l = Z.livrea(codice='', bordo_hino=0.0)
    GIALLO, BLU = '#d8a526', '#27477a'
    for col, y in ((GIALLO, -2.42), (BLU, -2.94)):          # due fasce in diagonale, dietro il disco
        t.poligono([(-.62, y + .2), (.62, y - .2), (.62, y - .62), (-.62, y - .22)], col)
        l.poligono([(y - .42, -1), (y - .02, -1), (y + .14, .7), (y - .26, .7)], col)
    finezze(t, 5.9, 11)
    for s in (-1, 1):       # bande di comandante sulle estremita' e filetti sulla coda
        t.rettangolo(min(s * 5.02, s * 5.22), -.6, max(s * 5.02, s * 5.22), 2.2, GIALLO)
        t.rettangolo(min(s * 1.62, s * 1.78), -4.7, max(s * 1.62, s * 1.78), -3.2, BLU)
    t.testo(-1.02, -3.87, 'V-107', .25, '#1c2126')
    t.testo(1.02, -3.87, 'V-107', .25, '#1c2126')
    l.testo(-4.2, .92, 'V-107', .22, '#1c2126')
    vittorie(l, -.35, .34, 14, 7, .11, .26, lato=True)
    # tacche anche sul dorso dell'ala sinistra, accanto alla radice: si leggono dall'alto
    t.rettangolo(-1.82, .0, -.82, .82, '#3a434a', .9)
    vittorie(t, -1.70, .66, 15, 5, .17 / 1.5 * 1.7, .25)
    t.invecchia(.3)
    l.invecchia(.3)
    M3.cellula(M, B.vernice("vernice", t, g, l), 'a6m2')
    return META_ZERO


# ---------- A6M3 di Lunga ----------
def zero_lunga():
    M = A.Materiali()
    t, g, l = Z.livrea(macchie=M3.chiazze, codice='', bordo_hino=.09, ventre='#a3a58f')
    BIANCO = '#ebe8dc'
    for y0, y1 in ((-2.62, -2.28), (-2.98, -2.78)):
        t.rettangolo(-.62, y0, .62, y1, BIANCO)
        l.rettangolo(y0, -1, y1, .75, BIANCO)
    finezze(t, 5.4, 12)
    for s in (-1, 1):
        t.poligono([(s * 4.85, -.6), (s * 5.05, -.6), (s * 5.05, 2.2), (s * 4.85, 2.2)], BIANCO)
        t.linea([(s * 1.05, -4.4), (s * 1.85, -3.3)], .2, BIANCO)
    t.testo(-1.05, -3.9, '2-163', .26, '#f0ede2')
    l.testo(-4.22, .92, 'T2-163', .2, '#a8261f')
    vittorie(l, -.35, .34, 11, 6, .11, .26, lato=True)
    t.rettangolo(-1.82, .2, -.82, .82, '#1f2a22', .9)
    vittorie(t, -1.70, .66, 9, 5, .19, .28)
    t.invecchia(.3)
    l.invecchia(.3)
    M3.cellula(M, B.vernice("vernice", t, g, l), 'quadra', presa=True)
    return META_LUNGA


# ---------- Ki-43 della pattuglia ----------
def aquila(tl, x, y, k, ang=0.0, colore=K.ROSSO):
    """Aquila stilizzata ad ali spiegate, testa verso +y (poi ruotata di ang gradi)."""
    mezza = [(0, .50), (.07, .43), (.05, .30), (.12, .20), (.30, .30), (.55, .42), (.82, .44), (.66, .32), (.80, .24), (.60, .16), (.72, .06), (.50, .03), (.58, -.09),
             (.32, -.08), (.14, -.12), (.10, -.24), (.22, -.45), (.08, -.37), (0, -.50)]
    pts = mezza + [(-u, v) for u, v in mezza[-2:0:-1]]
    c, s = np.cos(np.radians(ang)), np.sin(np.radians(ang))
    q = [(x + k * (c * u - s * v), y + k * (s * u + c * v)) for u, v in pts]
    tl.poligono(q, colore)
    tl.linea(q + q[:1], .028, '#f0ead6')


def ki43_patrol():
    M = A.Materiali()
    fasce = ((-1.62, -1.25), (-2.02, -1.82))
    t, g, l = K.livrea(1.0, fasce)
    finezze(t, 5.6, 13)
    for s in (-1, 1):
        aquila(t, s * .98, -3.45, .84, -s * 12)
        t.rettangolo(min(s * 4.78, s * 5.02), -.6, max(s * 4.78, s * 5.02), 2.2, '#eeebe0')
    # sulla deriva: la freccia lascia il posto all'aquila
    l.rettangolo(-4.7, .25, -3.3, 1.45, K.METALLO)
    l.spruzzi(K.VERDE, 22, (.07, .14), seme=611, zona=[(-4.7, .25), (-3.3, .25), (-3.3, 1.45), (-4.7, 1.45)])
    aquila(l, -4.02, .82, .66)
    vittorie(l, -.3, .3, 12, 6, .11, .25, lato=True)
    t.rettangolo(-1.72, .1, -.74, .78, '#262c22', .9)
    vittorie(t, -1.60, .62, 10, 5, .185, .3)
    t.invecchia(.3)
    l.invecchia(.3)
    K.cellula(M, B.vernice("vernice", t, g, l))
    return META_KI43


META_ZERO = meta_boss(Z.META, id='reaper_ace', nome='ZERO FIGHTER ESCORT', riquadro_u=(88, 72))
META_LUNGA = meta_boss(M3.META, id='reaper_ace_lunga', nome='LUNGA AIR STRIKE', riquadro_u=(88, 76))
META_KI43 = meta_boss(K.META, id='reaper_ace_ki43', nome='KI-43 HAYABUSA PATROL', riquadro_u=(88, 70))


def _solo(fn):
    return lambda **kw: fn()


PEZZI = {m['id']: (m, _solo(f)) for m, f in ((META_ZERO, zero_tainan), (META_LUNGA, zero_lunga), (META_KI43, ki43_patrol))}
costruisci = PEZZI[os.environ.get('BOSS', 'reaper_ace')][1]
