"""Immagini singole per effetti e proiettili (numpy, con sovracampionamento 4x)."""
import sys
import numpy as np
from scipy.ndimage import gaussian_filter, distance_transform_edt
import effetti_volumi as V
import effetti_comune as C

VOCI = {}
def g(W, H=None, ss=4):
    H = H or W
    y, x = np.mgrid[0:H * ss, 0:W * ss].astype(np.float32) + .5
    return (x - W * ss / 2) / (W * ss / 2), (y - H * ss / 2) / (H * ss / 2)
def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def rgba(rgb, a):
    a = np.clip(a, 0, 1).astype(np.float32)
    if not isinstance(rgb, np.ndarray) or rgb.ndim == 1: rgb = np.broadcast_to(np.asarray(rgb, np.float32), a.shape + (3,))
    return np.dstack([np.clip(rgb, 0, 1).astype(np.float32), a])
def rampa(t, punti):
    xs = [p[0] for p in punti]; return np.stack([np.interp(t, xs, [p[1][i] for p in punti]) for i in range(3)], -1).astype(np.float32)
def esa(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def metti(nome, im, W, H=None, w=None, h=None, blend="mix", **k):
    H = H or W
    o = C.riduci(im, W, H) if im.shape[1] != W else im
    ext = "webp"
    b = C.salva(o, f"{C.EFFETTI}/{nome}.{ext}")
    VOCI[nome] = dict(file=f"{nome}.{ext}", w=w or W / 4, h=h or (w or W / 4) * H / W, blend=blend, **k)
    return o

def luci():
    x, y = g(128); r = np.hypot(x, y)
    # alone: nucleo + coda morbida, zero esatto al bordo
    a = (.55 * np.exp(-(r / .20) ** 2) + .30 * np.exp(-(r / .42) ** 2) + .15 * np.clip(1 - r, 0, 1) ** 2) * liscio(1.0, .75, r)
    metti("glow_soft", rgba((1, 1, 1), a), 128, w=32, blend="add", note="radiale, da tingere; usare in additivo")
    def lama(u, v, l, s): return np.exp(-np.abs(v) / (s * np.clip(1 - np.abs(u) / l, 1e-3, 1))) * np.clip(1 - np.abs(u) / l, 0, 1) ** 1.6
    q = np.sqrt(.5); a = lama(x, y, .98, .018) + lama(y, x, .98, .018) + .35 * (lama((x + y) * q, (x - y) * q, .5, .014) + lama((x - y) * q, (x + y) * q, .5, .014)) + .9 * np.exp(-(r / .10) ** 2) + .22 * np.exp(-(r / .28) ** 2)
    metti("glow_star", rgba((1, 1, 1), a * liscio(1, .9, np.maximum(abs(x), abs(y)))), 128, w=32, blend="add", note="croce di luce sottile")
    x, y = g(256, ss=3); r = np.hypot(x, y); an = np.arctan2(y, x)
    n = V.rumore(np.cos(an) * 2, np.sin(an) * 2, r * 3, 2.5, 4, 0, 5) * 1.5
    d = r - .93
    a = np.where(d > 0, np.exp(-(d / .010) ** 2), np.exp(-(np.abs(d) / .030) ** 1.2)) * (.92 + .25 * n) + .20 * np.exp(-np.clip(-d, 0, 9) / .13) * (d < 0) * (1 + .8 * n)
    metti("ring_shock", rgba((1, 1, 1), a), 256, w=96, blend="add", note="onda d'urto: scalare da 0.1 a 1 e sfumare")
    a = np.exp(-((r - .72) / .115) ** 2) * (1 + .25 * n) * liscio(1, .94, r)
    metti("ring_soft", rgba((1, 1, 1), a * .9), 256, w=96, blend="add", note="anello morbido")

def tracce():
    x, y = g(32, 128); X = x * 16; Y = (y + 1) * 64      # px finali
    # testa in alto, coda che si assottiglia
    t = np.clip((Y - 16) / 108, 0, 1); lar = 5.2 * (1 - t) ** .75 + .2
    d = np.where(Y < 16, np.hypot(X, (Y - 16) * .9), np.abs(X)); lar = np.where(Y < 16, 5.2, lar)
    corpo = np.exp(-(d / lar) ** 2 * 1.3); alone = np.exp(-(d / (lar * 2.1 + .5)) ** 2) * .45
    f = (1 - t) ** 1.25; a = np.clip(corpo * 1.25 + alone, 0, 1) * f * liscio(0, 7, Y)
    col = rampa(np.clip(corpo * 1.1 * (1 - t * .75), 0, 1), [(0, (1, .55, .15)), (.45, (1, .80, .36)), (.8, (1, .97, .82)), (1, (1, 1, 1))])
    metti("streak", rgba(col, a), 32, 128, w=6, blend="add", note="scia di tracciante, testa in alto")
    # proiettile alleato: giallo-bianco, bordo netto
    x, y = g(32, 96); X = x * 16; Y = (y + 1) * 48
    t = np.clip((Y - 13) / 76, 0, 1); lar = np.where(Y < 13, 0, 0) + 6.4 * np.clip(1 - t, 0, 1) ** .62
    d = np.where(Y < 13, np.hypot(X, (Y - 13) * .62) , np.abs(X)); L = np.where(Y < 13, 6.4, np.maximum(lar, .05)); u = d / L
    corpo = liscio(1.06, .90, u); nucleo = liscio(.72, .30, u)
    al = np.exp(-(np.clip(d - L * .8, 0, 99) / 3.6) ** 2) * .55 * (1 - t) ** .8 * liscio(0, 6, Y)
    col = rampa(np.clip(nucleo * (1.05 - .55 * t), 0, 1), [(0, (1, .66, .10)), (.4, (1, .86, .30)), (.8, (1, .98, .80)), (1, (1, 1, 1))])
    a = np.maximum(corpo * (1 - t ** 2.2), al)
    metti("bullet_player", rgba(np.where((corpo > .5)[..., None], col, np.array((1, .70, .18), np.float32)), a), 32, 96, w=7, blend="mix", note="tracciante alleato, punta in alto")

def nemici():
    for nome, W, w in (("bullet_enemy", 48, 12), ("bullet_enemy_heavy", 64, 17)):
        x, y = g(W, ss=6); r = np.hypot(x, y); R = .66
        bordo = liscio(R + .035, R - .02, r)
        # rim scuro, corona rosso-arancio, cuore bianco spostato verso la luce
        t = np.hypot(x + .05, y + .05) / R
        col = rampa(t, [(0, (1, 1, 1)), (.36, (1, .99, .90)), (.50, (1, .80, .38)), (.66, (1, .40, .10)), (.80, (.95, .17, .06)), (.90, (.62, .05, .04)), (1.0, (.30, .02, .03)), (1.4, (.25, .02, .03))])
        if "heavy" in nome:
            an = np.arctan2(y, x); f = .5 + .5 * np.cos(an * 6)
            col = col * (1 - .22 * f * np.exp(-((t - .74) / .10) ** 2))[..., None]
            col = col + (np.exp(-((t - .74) / .035) ** 2) * (1 - f) * .55)[..., None] * np.array((1, .75, .4))
        al = np.exp(-(np.clip(r - R, 0, 9) / .15) ** 1.6) * .62 * liscio(1, .88, r)
        a = np.maximum(bordo, al); c2 = col * bordo[..., None] + np.array((1, .30, .08)) * (1 - bordo[..., None])
        metti(nome, rgba(c2, a), W, w=w, blend="mix", note="sfera nemica: cuore bianco, corona arancio-rossa, bordo scuro")

def schegge():
    rng = np.random.default_rng(17); px, ss = 32, 8
    def poli(n, sx, sy, dente):
        an = np.sort(rng.uniform(0, 2 * np.pi, n)); rr = rng.uniform(1 - dente, 1, n)
        return np.c_[np.cos(an) * rr * sx, np.sin(an) * rr * sy]
    from PIL import Image, ImageDraw
    def maschera(p, rot):
        c, s = np.cos(rot), np.sin(rot); q = p @ np.array([[c, s], [-s, c]]) * px * ss / 2 + px * ss / 2
        I = Image.new("L", (px * ss, px * ss)); ImageDraw.Draw(I).polygon([tuple(v) for v in q], fill=255); return np.asarray(I) / 255.
    x, y = g(px, ss=ss); L = np.array((-.55, -.55, .63))
    for nome, metallo in (("debris_metal", True), ("debris_wood", False)):
        fr = []
        for i in range(8):
            rot = rng.uniform(0, 6.28); u = x * np.cos(rot) + y * np.sin(rot); v = -x * np.sin(rot) + y * np.cos(rot)
            if metallo:
                sx, sy = rng.uniform(.55, .88), rng.uniform(.28, .62); m = maschera(poli(rng.integers(7, 12), sx, sy, .55), rot)
                piega = np.tanh((u - rng.uniform(-.25, .25)) * 9) * rng.uniform(.35, .75) + .35 * np.sin(v * rng.uniform(3, 7) + i)
                base = np.array(((.44, .48, .52), (.38, .45, .40), (.50, .52, .53), (.34, .39, .47))[i % 4])
                gr = V.rumore(x, y, 0 * x + i, 6, 4, 0, i) * 1.5
            else:
                sx, sy = rng.uniform(.75, .93), rng.uniform(.12, .26); n = 6
                xs = np.linspace(-sx, sx, n); p = np.r_[np.c_[xs, -sy + rng.uniform(-.05, .05, n)], np.c_[xs[::-1], sy + rng.uniform(-.05, .05, n)]]
                p = np.r_[p, [[-sx - .05, .5 * sy], [-sx + .12, 0], [-sx - .02, -.5 * sy]]]; p[n - 1:n + 1, 0] += rng.uniform(-.15, .05, 2)
                m = maschera(p, rot); piega = .35 * np.sin(v * 30 + 2 * np.sin(u * 5))
                base = np.array(((.55, .40, .25), (.46, .33, .21), (.62, .49, .33), (.36, .26, .18))[i % 4]); gr = V.rumore(u * .5, v * 9, 0 * x + i, 4, 3, 0, i) * 1.4
            nx = piega * np.cos(rot); ny = piega * np.sin(rot); nz = np.ones_like(nx); nn = np.sqrt(nx ** 2 + ny ** 2 + 1)
            dl = np.clip((nx * L[0] + ny * L[1] + nz * L[2]) / nn, 0, 1)
            dist = distance_transform_edt(m > .5) / ss
            gy, gx = np.gradient(gaussian_filter(m, ss * .5)); orlo = np.clip((gx + gy) * ss * 1.6, -1, 1) * np.exp(-dist / 1.2)
            c = base[None, None] * (.30 + 1.05 * dl + .28 * gr)[..., None]
            if metallo: c = c + (np.clip(dl - .82, 0, 1) * 2.0)[..., None] * np.array((1, .97, .9)); c = c * (1 - .65 * np.clip(gr * 1.6 - .25, 0, 1) * np.exp(-dist / 3))[..., None]
            c = c * (1 - .55 * np.clip(-orlo, 0, 1))[..., None] + np.clip(orlo, 0, 1)[..., None] * np.array((.62, .60, .55))
            fr.append(C.riduci(rgba(c, m), px))
        C.salva(C.foglio(fr, 8), f"{C.EFFETTI}/{nome}.webp")
        VOCI[nome] = dict(file=f"{nome}.webp", w=8, h=8, frame_px=px, cols=8, rows=1, frames=8, variants=True, blend="mix", note="8 schegge diverse, da far ruotare")
        C.provino(fr, nome + ".png", cella=128, cols=8, scala=4)

def suolo():
    W = 256; x, y = g(W, ss=3); r = np.hypot(x, y); an = np.arctan2(y, x)
    wx = V.rumore(x, y, 0 * x, 3, 4, 0, 1) * .3; wy = V.rumore(x, y, 0 * x + 5, 3, 4, 0, 2) * .3
    rag = V.rumore(np.cos(an) * 3, np.sin(an) * 3, r * .8, 2.6, 4, 0, 9) * 1.7; fi = V.rumore(x + wx, y + wy, 0 * x + 9, 9, 5, 0, 3) * 1.7
    rr = r * (1 - .28 * rag * liscio(.2, .8, r)) - .07 * fi
    a = liscio(.92, .30, rr) ** 1.2 * (.80 + .35 * fi); raggi = liscio(.98, .45, r) * np.clip(rag * 1.8 - .1, 0, 1) * .55; a = np.clip(np.maximum(a, raggi), 0, .94)
    # cratere: labbro chiaro verso la luce, conca scura
    h = np.exp(-((rr - .40) / .09) ** 2) * .5 - np.exp(-(rr / .33) ** 2) * .7 + .05 * fi
    gy, gx = np.gradient(gaussian_filter(h, 3)); s = -(gx + gy) * W * .055 * -1
    ce = np.clip(1 - rr / .5, 0, 1)
    c = np.stack([.115 + .10 * liscio(.3, .9, rr), .095 + .085 * liscio(.3, .9, rr), .080 + .065 * liscio(.3, .9, rr)], -1)
    c = c * (1 + .5 * fi)[..., None] * (1 - .55 * ce)[..., None] + np.clip(s, 0, 1)[..., None] * np.array((.55, .47, .36)) * .8 - np.clip(-s, 0, 1)[..., None] * .10
    metti("scorch", rgba(c, a * liscio(1, .93, r)), W, w=48, note="cratere bruciato, da stampare sul terreno")
    # anello di schiuma
    r = np.hypot(x + .8 * wx * .25, y + .8 * wy * .25)
    cre = np.clip(V.rumore(x + wx, y + wy, 0 * x + 2, 7, 5, 3, 63, gain=.6) * .9 + .45, 0, 1.2); gro = V.rumore(x + wx, y + wy, 0 * x + 7, 8, 4, 0, 5) * 1.7
    d = (r - .78) / .10; fr = np.where(d > 0, np.exp(-(d * 1.7) ** 2), np.exp(-(d * .62) ** 2))
    a = fr * np.clip((.55 + .6 * gro + .6 * cre) * 1.5 - .25, 0, 1) + np.clip((.78 - r) / .1, 0, 1) * np.clip((cre + .4 * gro - .62) * 2, 0, 1) * .55 * liscio(.05, .75, r)
    om = np.clip(.93 + .12 * gro, .75, 1)
    metti("foam_ring", rgba(np.stack([.90 * om, .965 * om, .985 * om], -1), np.clip(a, 0, 1) * liscio(1, .94, r)), W, w=64, note="anello di schiuma sul mare")

def bolla():
    x, y = g(256, ss=3); r = np.hypot(x, y); R = .93; z = np.sqrt(np.clip(1 - (r / R) ** 2, 0, 1)); d = liscio(R + .008, R - .008, r)
    fres = (1 - z) ** 2.6
    nx, ny = x / R, y / R; l = np.array((-.48, -.52, .70)); sp = np.clip(nx * l[0] + ny * l[1] + z * l[2], 0, 1)
    # riflesso a finestra allungato e luce di rimbalzo opposta
    arco = np.exp(-((r / R - .84) / .045) ** 2) * np.exp(-(np.angle(np.exp(1j * (np.arctan2(y, x) + 2.35))) / .52) ** 2)
    arco2 = np.exp(-((r / R - .90) / .03) ** 2) * np.exp(-(np.angle(np.exp(1j * (np.arctan2(y, x) - .80))) / .38) ** 2)
    filo = np.exp(-((r - R + .012) / .008) ** 2)
    irid = .5 + .5 * np.sin(6 * fres + 2.2 * np.arctan2(y, x)); a = (.045 + .60 * fres + .55 * filo + .80 * arco + .45 * arco2 + .55 * sp ** 60) * d
    c = np.stack([.42 + .18 * irid, .78 + .08 * irid, 1.0 + 0 * r], -1); w = np.clip(filo * .55 + arco + arco2 * .8 + sp ** 60, 0, 1)[..., None]
    metti("shield_bubble", rgba(c * (1 - w) + w, a), 256, w=64, blend="mix", note="bolla sottile; va bene anche in additivo")

def ordigni():
    """bomba e razzo dall'alto, muso in su: solidi di rivoluzione illuminati per normale"""
    x, y = g(24, 64, ss=8); X = x * 12; Y = (y + 1) * 32; L = np.array((-.4545, -.4545, .766))
    def corpo(prof, col, lucido=.6):
        R = np.interp(Y, [p[0] for p in prof], [p[1] for p in prof], left=0, right=0); dR = np.gradient(R, axis=0) * 8
        u = np.clip(X / np.maximum(R, 1e-3), -1.2, 1.2); m = liscio(1.0 + .06, 1.0 - .06, np.abs(X) / np.maximum(R, 1e-3)) * (R > .15)
        nx = np.clip(u, -1, 1); nz = np.sqrt(1 - nx ** 2); ny = -np.clip(dR, -1.5, 1.5); n = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
        dl = np.clip((nx * L[0] + ny * L[1] + nz * L[2]) / n, 0, 1); h = np.array((L[0], L[1], L[2] + 1)); h /= np.linalg.norm(h)
        sp = np.clip((nx * h[0] + ny * h[1] + nz * h[2]) / n, 0, 1) ** 40 * lucido
        return m, col * (.26 + 1.0 * dl)[..., None] + sp[..., None]
    def pila(strati):
        c = np.zeros(X.shape + (3,)); a = np.zeros(X.shape)
        for m, q in strati: c = q * m[..., None] + c * (1 - m[..., None]); a = m + a * (1 - m)
        return rgba(c, a)
    def aletta(x0, x1, y0, y1, incl, col, l=.85):
        m = liscio(x0 - .25, x0 + .25, X) * liscio(x1 + .25, x1 - .25, X) * liscio(y0 - .3, y0 + .3, Y - np.abs(X) * incl) * liscio(y1 + .3, y1 - .3, Y)
        return m, np.broadcast_to(np.array(col) * l, X.shape + (3,)) * (1 + .25 * np.sign(-X))[..., None]
    ver = np.array((.36, .41, .27)); q = np.broadcast_to(ver, X.shape + (3,)).copy()
    q[(Y > 13) & (Y < 16.5)] = (.86, .66, .16); q[Y < 5.5] = (.55, .55, .52); q[(Y > 40) & (Y < 41)] *= .6
    b = [aletta(-9.5, 9.5, 46, 60, .55, (.33, .38, .26)), corpo([(3, 0), (4, 2.2), (7, 4.6), (12, 6.8), (20, 7.8), (30, 7.4), (42, 4.8), (52, 2.6), (60, 2.2), (60.5, 0)], q, .45), aletta(-.7, .7, 44, 61, 0, (.55, .60, .44), 1.0), aletta(-9.5, 9.5, 57.2, 60.2, 0, (.42, .47, .33))]
    metti("bomb", pila(b), 24, 64, w=6, note="bomba, muso in alto")
    q = np.broadcast_to(np.array((.66, .68, .68)), X.shape + (3,)).copy(); q[Y < 17] = (.36, .41, .28); q[(Y > 17) & (Y < 19.5)] = (.84, .30, .14); q[(Y > 52)] = (.28, .27, .27); q[(Y > 34) & (Y < 35)] *= .6
    b = [aletta(-9.5, 9.5, 40, 57, .8, (.40, .44, .46)), corpo([(2, 0), (4, 1.5), (9, 3.2), (15, 4.0), (19, 4.0), (19.2, 3.3), (52, 3.3), (57, 2.6), (59, 3.0), (59.5, 0)], q, .55), aletta(-.6, .6, 42, 57, 0, (.75, .78, .78), 1.0)]
    metti("rocket", pila(b), 24, 64, w=6, note="razzo, muso in alto; la fiamma si aggiunge a parte")

def fiammate():
    px, ss = 64, 4; W = px * ss; x, y = g(px, ss=ss); fr = []
    rng = np.random.default_rng(12)
    for i in range(4):
        # origine in basso al centro; petalo principale verso l'alto, due laterali
        Y = (.68 - y) / 1.60; X = x / 1.0
        n1 = V.rumore(X * 1.6, Y * 1.3, 0 * X + i * 3.3, 3.2, 4, 0, 20 + i) * 1.6; n2 = V.rumore(X, Y, 0 * X + i * 2.1, 8, 3, 0, 40 + i) * 1.5
        f = np.zeros_like(X)
        for (an, l, la, k) in ((rng.normal(0, .04), rng.uniform(.86, 1.0), .20, 1.0), (.62 + rng.normal(0, .08), rng.uniform(.42, .58), .13, .9), (-.62 + rng.normal(0, .08), rng.uniform(.42, .58), .13, .9), (1.25, .30, .10, .8), (-1.25, .30, .10, .8)):
            c, s = np.cos(an), np.sin(an); u = (X * s * 1.0 + Y * c) / l; v = (X * c - Y * s)
            prof = la * np.sin(np.pi * np.clip(u, 0, 1) ** .55) ** .9 * (1 - .35 * np.clip(u, 0, 1))
            d = 1 - np.abs(v + .10 * n1 * u) / np.maximum(prof, 1e-3)
            f = np.maximum(f, np.clip(d, 0, 1) * k * (1 - .55 * np.clip(u, 0, 1) ** 1.5) * (u > 0) * (u < 1))
        f = f * (1 + .45 * n2 + .35 * n1); nuc = np.exp(-((X / .16) ** 2 + ((Y - .07) / .13) ** 2)); f = np.maximum(f, nuc * 1.2)
        a = liscio(.03, .30, f); c = rampa(np.clip(f, 0, 1.1), [(0, (1, .28, .04)), (.22, (1, .46, .08)), (.45, (1, .76, .26)), (.72, (1, .95, .72)), (1, (1, 1, 1))])
        al = gaussian_filter(a, ss * 4) * .42 * liscio(1, .85, np.maximum(abs(x), abs(y))); at = np.maximum(a, al)
        c = np.where((a > al)[..., None], c, np.array((1, .55, .16), np.float32))
        fr.append(C.riduci(rgba(c, at), px))
    C.salva(C.foglio(fr, 4), f"{C.EFFETTI}/muzzle_flash.webp")
    VOCI["muzzle_flash"] = dict(file="muzzle_flash.webp", w=16, h=16, frame_px=px, cols=4, rows=1, frames=4, variants=True, blend="add", anchor=[.5, .84], note="4 varianti verso l'alto; bocca dell'arma a 0.84 dall'alto")
    C.provino(fr, "muzzle_flash.png", cella=128, cols=4, scala=2)

def scintilla():
    px, ss, n = 64, 4, 8; W = px * ss; rng = np.random.default_rng(3); q = 26
    a = rng.uniform(0, 2 * np.pi, q); v = rng.uniform(.35, 1, q) ** .8; l = rng.uniform(.6, 1.2, q); fr = []
    x, y = g(px, ss=ss); r = np.hypot(x, y)
    for k in range(n):
        t = (k + .5) / n; I = np.zeros_like(x)
        for i in range(q):
            r1 = v[i] * .92 * (1 - np.exp(-3.2 * t)) / .96; r0 = v[i] * .92 * (1 - np.exp(-3.2 * max(0, t - .22))) / .96; u = np.clip(x * np.cos(a[i]) + y * np.sin(a[i]), r0, r1)
            d = np.hypot(x - u * np.cos(a[i]), y - u * np.sin(a[i])); w = .034 * l[i] * (1 - t * .75); h = np.clip((u - r0) / max(r1 - r0, 1e-3), .15, 1)
            I = np.maximum(I, np.exp(-(d / w) ** 2) * h * np.clip(1.25 - t * 1.15 / l[i], 0, 1))
        nuc = np.exp(-(r / (.13 + .22 * t)) ** 2) * np.interp(t, [0, .15, .45, 1], [1.3, 1.1, .25, 0]); I = I + nuc
        c = rampa(np.clip(I * (1.15 - .5 * t), 0, 1.2), [(0, (1, .34, .05)), (.35, (1, .58, .14)), (.65, (1, .87, .48)), (1, (1, 1, .95))])
        al = gaussian_filter(np.clip(I, 0, 1), ss * 3) * .5
        fr.append(C.riduci(rgba(c, np.maximum(liscio(.02, .5, I), al) * liscio(1, .9, np.maximum(abs(x), abs(y)))), px))
    C.salva(C.foglio(fr, 8), f"{C.EFFETTI}/impact_spark.webp")
    VOCI["impact_spark"] = dict(file="impact_spark.webp", w=16, h=16, frame_px=px, cols=8, rows=1, frames=8, fps=30, loop=False, blend="add", note="scintille d'impatto")
    C.provino(fr, "impact_spark.png", cella=128, cols=8, scala=2)

if __name__ == "__main__":
    for f in (luci, tracce, nemici, schegge, suolo, bolla, ordigni, fiammate, scintilla): f()
    C.manifest(C.EFFETTI, VOCI)
    from PIL import Image
    nomi = ["glow_soft", "glow_star", "ring_shock", "ring_soft", "streak", "scorch", "foam_ring", "shield_bubble"]
    ap = lambda n: np.asarray(Image.open(f"{C.EFFETTI}/{n}.webp").convert("RGBA"))
    C.provino([ap(n) for n in nomi], "singole.png", cella=256, cols=8, fondi=("mare", "sabbia"))
    C.provino([ap(n) for n in ("bullet_enemy", "bullet_enemy_heavy", "bullet_player", "bomb", "rocket")], "colpi.png", cella=200, cols=5, scala=2.0)
    # grandezza vera sul telefono: 3 px per unita'
    C.provino([np.asarray(Image.fromarray(ap(n)).resize((round(VOCI[n]["w"] * 3), round(VOCI[n]["h"] * 3)), Image.LANCZOS)) for n in ("bullet_enemy", "bullet_enemy_heavy", "bullet_player", "bomb", "rocket")], "colpi_telefono.png", cella=64, cols=5)
