"""Motore delle mappe: rilievo, coste, erosione, ombre. Usato da build_levels.py.

Griglia: 512 colonne x 4096 righe, 1 cella = 2 unita' di gioco (mondo 1024 x 8192). La riga 0 e' il fondo della mappa (distanza 0):
l'asse y dei calcoli cresce in avanti (verso l'alto dello schermo). La mappa si ripete lungo y.
"""
import os, numpy as np, numba as nb
from scipy import ndimage as nd

LX, LY, CELLA = 512, int(os.environ.get('RIGHE', 4096)), 2.0
SOLE = (-0.48, 0.58, 0.66)

@nb.njit(cache=True)
def _h(i, j, s):
    n = (i * 374761393 + j * 668265263 + s * 974634777) & 0xFFFFFFFF; n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF; return (n ^ (n >> 16)) & 0xFFFFFFFF

@nb.njit(cache=True, fastmath=True)
def _grad(x, y, per, s):
    """rumore di gradiente; ripetuto lungo y ogni `per` celle"""
    i, j = int(np.floor(x)), int(np.floor(y)); u, v = x - i, y - j; o = 0.
    fu, fv = u * u * u * (u * (u * 6 - 15) + 10), v * v * v * (v * (v * 6 - 15) + 10)
    for a in (0, 1):
        for b in (0, 1):
            t = _h(i + a, (j + b) % per, s) * (6.283185307 / 4294967296.); k = np.cos(t) * (u - a) + np.sin(t) * (v - b)
            o += k * (fu if a else 1 - fu) * (fv if b else 1 - fv)
    return o * 1.5

@nb.njit(parallel=True, cache=True, fastmath=True)
def fbm(lx, ly, cella, lung, ottave, s, modo=0, guad=.5):
    """lung: lunghezza d'onda della prima ottava, divisore di ly*cella. modo 0 normale (-1..1), 1 creste (0..1), 2 gobbe (0..1)"""
    o = np.empty((ly, lx), np.float32)
    for r in nb.prange(ly):
        for c in range(lx):
            f = 1. / lung; a = 1.; t = 0.; w = 1.; tot = 0.
            for k in range(ottave):
                n = _grad((c - lx / 2 + .5) * cella * f + 37.3 * k, (r + .5) * cella * f, int(round(ly * cella * f)), s + k * 101)
                if modo == 1: n = 1 - abs(n) * 1.6; n = max(n, 0.) ** 2 * w; w = min(max(n * 1.7, 0.), 1.)
                elif modo == 2: n = min(abs(n) * 1.6, 1.)
                t += a * n; tot += a; a *= guad; f *= 2
            t = t / tot; o[r, c] = min(max(t * 1.75, -1.), 1.) if modo == 0 else t
    return o

def griglia():
    x = (np.arange(LX) - LX / 2 + .5) * CELLA; y = (np.arange(LY) + .5) * CELLA
    return np.meshgrid(x.astype(np.float32), y.astype(np.float32))

def dy(y, y0):
    """distanza lungo y sulla mappa che si ripete"""
    L = LY * CELLA; return (y - y0 + L / 2) % L - L / 2

def distanza(campo):
    """distanza con segno dalla costa (positiva a terra), in unita', liscia"""
    P = 80; f = np.concatenate([campo[-P:], campo, campo[:P]]); m = f > 0
    d = np.where(m, nd.distance_transform_edt(m) - .5, -(nd.distance_transform_edt(~m) - .5)) * CELLA
    gy, gx = np.gradient(f, CELLA); vicino = np.clip(f / np.maximum(np.hypot(gx, gy), .15), -3 * CELLA, 3 * CELLA)
    k = np.clip((np.abs(d) - CELLA) / (2 * CELLA), 0, 1); d = vicino * (1 - k) + d * k
    return nd.gaussian_filter(d, .6)[P:-P].astype(np.float32)

@nb.njit(cache=True, fastmath=True)
def _fiumi(h, ordine, k, su, passi_max):
    """un passo di erosione fluviale: portata lungo la massima pendenza, taglio proporzionale a portata^.5 * pendenza"""
    ly, lx = h.shape; n = ly * lx; A = np.ones(n, np.float32); rec = np.empty(n, np.int32); ds = np.empty(n, np.float32)
    for q in range(n):
        r, c = q // lx, q % lx; best = 0.; b = q; bd = 1.
        for a in (-1, 0, 1):
            for e in (-1, 0, 1):
                if a == 0 and e == 0: continue
                c2 = c + e
                if c2 < 0 or c2 >= lx: continue
                r2 = (r + a) % ly; d = 1.41421356 if a != 0 and e != 0 else 1.; s = (h[r, c] - h[r2, c2]) / d
                if s > best: best = s; b = r2 * lx + c2; bd = d
        rec[q] = b; ds[q] = bd
    for z in range(n - 1, -1, -1):
        q = ordine[z]
        if rec[q] != q: A[rec[q]] += A[q]
    for z in range(n):                                  # dal basso verso l'alto: schema implicito, sempre stabile
        q = ordine[z]; b = rec[q]
        if b == q or su.flat[q] <= 0: continue
        r, c = q // lx, q % lx; f = k * np.sqrt(A[q]) / ds[q]; h[r, c] = (h[r, c] + f * h[b // lx, b % lx]) / (1 + f)
    return A

def erodi(h, terra, passi=45, k=.055, scala=2):
    """scava valli e creste. h in unita'; terra = maschera (0..1) di dove si puo' scavare. Lavora a risoluzione ridotta."""
    s = scala; H = h.reshape(LY // s, s, LX // s, s).mean((1, 3)).astype(np.float32); M = terra.reshape(LY // s, s, LX // s, s).mean((1, 3)).astype(np.float32)
    base = H.copy(); alz = base / passi * 1.5; r = np.random.default_rng(1); H = H * .35 + r.uniform(0, .25, H.shape).astype(np.float32) * (M > 0)
    for i in range(passi):
        H += alz * (M > 0); o = np.argsort(H, axis=None).astype(np.int32); _fiumi(H, o, k, M, 0)
        H = np.where(M > 0, H * .80 + .20 * nd.uniform_filter(H, 3, mode=('wrap', 'nearest')), base)
    su = lambda a: nd.zoom(np.concatenate([a[-4:], a, a[:4]]), s, order=1, grid_mode=True, mode='nearest')[4 * s:-4 * s]
    H *= np.percentile(base[M > 0], 99.5) / max(np.percentile(H[M > 0], 99.5), 1e-3)      # stessa altezza di prima dello scavo
    return su(H).astype(np.float32)

@nb.njit(parallel=True, cache=True, fastmath=True)
def ombra(h, cella, sx, sy, sz, passi):
    """ombra portata del rilievo: 0 al sole, 1 in ombra, con penombra"""
    ly, lx = h.shape; o = np.zeros((ly, lx), np.float32); m = np.hypot(sx, sy); ux, uy, t = sx / m, sy / m, sz / m
    for r in nb.prange(ly):
        for c in range(lx):
            v = 0.
            for p in range(1, passi):
                x = c + ux * p; y = r + uy * p; i = int(np.floor(x)); j = int(np.floor(y))
                if i < 0 or i >= lx - 1: break
                fx, fy = x - i, y - j; j0, j1 = j % ly, (j + 1) % ly
                q = (h[j0, i] * (1 - fx) + h[j0, i + 1] * fx) * (1 - fy) + (h[j1, i] * (1 - fx) + h[j1, i + 1] * fx) * fy
                k = (q - h[r, c] - t * p * cella) / (1.2 + .10 * p * cella)
                if k > v: v = k
            o[r, c] = min(v * 1.4, 1.)
    return o

def luce(h, esag=1.0):
    """normale (x, y verso l'alto) e occlusione ambientale del rilievo"""
    p = 4; f = np.concatenate([h[-p:], h, h[:p]]) * esag; gy, gx = np.gradient(f, CELLA); gx, gy = gx[p:-p], gy[p:-p]
    n = 1 / np.sqrt(1 + gx * gx + gy * gy); ao = np.zeros_like(h)
    for s, w in ((3, .5), (8, .6), (20, .5)): ao += w * np.clip((nd.gaussian_filter(h, s, mode=('wrap', 'nearest')) - h) / (s * CELLA), -.3, 1)
    return -gx * n, -gy * n, np.clip(1 - ao * 1.1, .35, 1.12)

@nb.njit(parallel=True, cache=True, fastmath=True)
def polilinea(xs, ys, px, py, L):
    """distanza da una linea spezzata (py cresce, coordinate non ripetute) e indice del punto piu' vicino"""
    ly, lx = xs.shape; o = np.empty((ly, lx), np.float32); q = np.empty((ly, lx), np.float32)
    for r in nb.prange(ly):
        for c in range(lx):
            b = 1e12; bi = 0.
            for i in range(len(px) - 1):
                for g in (-L, 0., L):
                    y0, y1 = py[i] + g, py[i + 1] + g; y = ys[r, c]
                    if min(y0, y1) - 260 > y or max(y0, y1) + 260 < y: continue
                    vx, vy = px[i + 1] - px[i], y1 - y0; t = ((xs[r, c] - px[i]) * vx + (y - y0) * vy) / (vx * vx + vy * vy + 1e-9); t = min(max(t, 0.), 1.)
                    d = (xs[r, c] - px[i] - t * vx) ** 2 + (y - y0 - t * vy) ** 2
                    if d < b: b = d; bi = i + t
            o[r, c] = np.sqrt(b) if b < 1e11 else 999.; q[r, c] = bi
    return o, q
