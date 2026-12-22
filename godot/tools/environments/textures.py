"""Prepara le texture ripetibili degli scenari: suoli, acqua, rumore, nuvole, piste e strade.

Uso: python3 textures.py CARTELLA_POLYHAVEN CARTELLA_OGGETTI  (vedi README.md)
Ogni suolo e' un quadrato 1024x1024 = 256x256 unita' di gioco, con la luce del sole gia' cotta e l'altezza nell'alfa.
"""
import sys, os, numpy as np
from PIL import Image
from scipy import ndimage as nd

QUI = os.path.dirname(os.path.abspath(__file__)); RADICE = os.path.join(QUI, '..', '..', 'assets', 'environments')
PH = sys.argv[1] if len(sys.argv) > 1 else ''; OGG = sys.argv[2] if len(sys.argv) > 2 else ''
SOLE = np.array([-0.48, 0.58, 0.66]); SOLE /= np.linalg.norm(SOLE)     # x destra, y su
N = 1024

def carica(p, modo='RGB'): return np.asarray(Image.open(p).convert(modo)).astype(np.float32) / 255
def salva(a, p, q=None):
    os.makedirs(os.path.dirname(p), exist_ok=True); im = Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    im.save(p, **({'quality': q, 'method': 6, 'exact': True} if q else {})); print(os.path.basename(p), im.size, im.mode, os.path.getsize(p) // 1024, 'KB', flush=True)

def rumore(n, freq, ottave, seme, cresta=False):
    """fbm ripetibile di gradienti, n x n, valori circa 0..1"""
    r = np.random.default_rng(seme); y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n; s = np.zeros((n, n), np.float32); a = 1.; tot = 0
    for o in range(ottave):
        f = freq * 2 ** o; g = r.uniform(0, 2 * np.pi, (f, f)); gx, gy = np.cos(g), np.sin(g)
        X, Y = x * f, y * f; i, j = X.astype(int), Y.astype(int); u, v = X - i, Y - j; i1, j1 = (i + 1) % f, (j + 1) % f; i %= f; j %= f
        fu, fv = u * u * u * (u * (u * 6 - 15) + 10), v * v * v * (v * (v * 6 - 15) + 10)
        d = lambda jj, ii, du, dv: gx[jj, ii] * du + gy[jj, ii] * dv
        k = (d(j, i, u, v) * (1 - fu) + d(j, i1, u - 1, v) * fu) * (1 - fv) + (d(j1, i, u, v - 1) * (1 - fu) + d(j1, i1, u - 1, v - 1) * fu) * fv
        s += a * (1 - 2 * np.abs(k) if cresta else k); tot += a; a *= .5
    s = s / tot; lo, hi = np.percentile(s, [.5, 99.5]); return np.clip((s - lo) / (hi - lo), 0, 1)

def cellule(n, k, seme):
    """distanza dalla cella piu' vicina e differenza fra le prime due (bordi), ripetibile"""
    r = np.random.default_rng(seme); p = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + r.uniform(.1, .9, (k * k, 2))) / k
    q = np.concatenate([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
    from scipy.spatial import cKDTree
    y, x = np.mgrid[0:n, 0:n] / n; d, _ = cKDTree(q).query(np.stack([x.ravel(), y.ravel()], 1), k=2)
    return (d[:, 0].reshape(n, n) * k).astype(np.float32), ((d[:, 1] - d[:, 0]).reshape(n, n) * k).astype(np.float32)

def suolo(nome, rip, forza=1.0, media=None, sat=1.0, contrasto=1.0):
    """Texture Poly Haven -> suolo ripetibile: tre copie traslate e fuse a macchie, luce del sole dalla mappa delle normali."""
    d = f'{PH}/tex_{nome}'; c = carica(d + '/Diffuse.jpg'); nn = carica(d + '/nor_gl.jpg') * 2 - 1
    f = [k for k in ('Displacement', 'AO') if os.path.exists(f'{d}/{k}.jpg')]; h = carica(f'{d}/{f[0]}.jpg', 'L'); ao = carica(d + '/AO.jpg', 'L') if os.path.exists(d + '/AO.jpg') else 1
    nn[..., :2] *= forza; nn /= np.linalg.norm(nn, axis=-1, keepdims=True); luce = np.clip(nn @ SOLE, 0, 1) / SOLE[2]
    c = c * (0.35 + 0.65 * luce)[..., None] * (0.5 + 0.5 * ao)[..., None] if np.ndim(ao) else c * (0.35 + 0.65 * luce)[..., None]
    lato = N // rip
    def rid(a): return np.stack([np.asarray(Image.fromarray(a[..., i]).resize((lato, lato), Image.LANCZOS)) for i in range(a.shape[-1])], -1)
    a = rid(np.dstack([c, h]).astype(np.float32)); a = np.tile(a, (rip, rip, 1))
    m1, m2 = rumore(N, 3, 4, 11), rumore(N, 3, 4, 23)
    b1 = np.rot90(a, 1); b2 = np.roll(a, (lato // 3, lato // 2), (0, 1))[:, ::1]
    # rot90 cambierebbe la direzione della luce: si usa la copia traslata, piu' una versione riflessa sulla diagonale del sole
    b1 = np.roll(np.transpose(a[::-1, ::-1], (1, 0, 2)), (lato // 4, lato // 5), (0, 1))
    w = lambda m: np.clip((m - .5) * 6 + .5, 0, 1)[..., None]
    o = a * (1 - w(m1)) + b1 * w(m1); o = o * (1 - w(m2)) + b2 * w(m2)
    # la macchia media della texture si appiattisce: le variazioni grandi le decide lo shader
    bassa = nd.gaussian_filter(o[..., :3], (90, 90, 0), mode='wrap'); o[..., :3] *= (o[..., :3].mean((0, 1)) / bassa) ** .7
    g = o[..., :3].mean(-1, keepdims=True); o[..., :3] = g + (o[..., :3] - g) * sat; m = o[..., :3].mean((0, 1))
    o[..., :3] = m + (o[..., :3] - m) * contrasto
    if media is not None: o[..., :3] *= np.array(media) / 255 / m
    al = o[..., 3]; lo, hi = np.percentile(al, [1, 99]); o[..., 3] = np.clip((al - lo) / (hi - lo + 1e-6), 0, 1)
    return o

SUOLI = {   # nome: (poly haven, ripetizioni, rilievo, colore medio, saturazione, contrasto)
    'sand':        ('aerial_beach_02', 4, 1.4, (216, 203, 172), .8, .95),
    'sand_grey':   ('coast_sand_01', 4, 1.6, (150, 146, 134), .7, 1.0),
    'grass':       ('rocky_terrain_02', 2, 1.4, (100, 112, 70), .50, .92),
    'grass_dry':   ('grass_ground', 2, 1.8, (142, 142, 86), .75, 1.1),
    'tundra':      ('aerial_rocks_04', 2, 1.1, (112, 112, 82), .55, .85),
    'rock':        ('aerial_rocks_02', 2, 1.0, (126, 126, 116), .30, .9),
    'rock_dark':   ('mossy_rock', 2, 1.6, (92, 96, 92), .45, .9),
    'dirt':        ('dirt_aerial_03', 2, 1.8, (150, 130, 104), .75, 1.2),
    'mud':         ('brown_mud_leaves_01', 2, 1.4, (112, 100, 78), .55, .9),
    'coral':       ('coral_gravel', 4, 1.0, (206, 196, 172), .35, .8),
    'snow':        ('snow_field_aerial', 2, 1.4, (226, 232, 240), .5, .8),
    # mondi dopo l'esplosione
    'ash':         ('burned_ground_01', 2, 1.6, (74, 70, 70), .35, .9),
    'basalt':      ('rock_boulder_cracked', 2, 2.6, (70, 64, 64), .12, 1.5),
    'cracked':     ('mud_cracked_dry_03', 4, 2.0, (190, 150, 106), .8, 1.1),
    'rubble':      ('concrete_debris', 2, 2.4, (134, 128, 120), .8, 1.1),
    'asphalt':     ('aerial_asphalt_01', 2, 1.6, (86, 86, 92), .5, 1.2),
    'rust':        ('red_mud_stones', 2, 1.8, (126, 82, 58), .8, 1.1),
}
def _pronto(h, col, forza=1.0):
    """Suolo disegnato: altezza (0..1) e colore -> luce del sole cotta dentro, altezza nell'alfa."""
    gy, gx = [(np.roll(h, -1, a) - np.roll(h, 1, a)) / 2 * N / 40 * forza for a in (0, 1)]; k = 1 / np.sqrt(1 + gx * gx + gy * gy)
    luce = np.clip((-gx * k * SOLE[0] + gy * k * SOLE[1] + k * SOLE[2]) / SOLE[2], 0, 1.6); return np.dstack([np.clip(col * (.35 + .65 * luce)[..., None], 0, 1), h])
def _storto(a, wx, wy): yy, xx = np.mgrid[0:N, 0:N]; return nd.map_coordinates(a, [yy + wy, xx + wx], order=1, mode='grid-wrap')
def suolo_ice():
    """ghiaccio vivo: lastre azzurre con crepe bianche e profondita' blu"""
    wx, wy = (rumore(N, 5, 4, 71) - .5) * 60, (rumore(N, 5, 4, 72) - .5) * 60; b1, b2 = [_storto(cellule(N, k, 73 + k)[1], wx, wy) for k in (6, 15)]; m, f = rumore(N, 3, 6, 74), rumore(N, 20, 4, 75)
    crepa = np.exp(-b1 * 16) + .5 * np.exp(-b2 * 14); c = np.array([.50, .72, .84]) * (1 - m[..., None] * .55) + np.array([.88, .95, .99]) * m[..., None] * .55
    c = c + (np.array([.96, .99, 1.]) - c) * np.clip(crepa * .75 + (f > .72) * .12, 0, 1)[..., None]; return _pronto(np.clip(.45 + m * .35 + f * .08 - np.exp(-b1 * 30) * .22, 0, 1), c, .8)
def suolo_regolith():
    """polvere lunare: crateri di ogni misura, uno sull'altro"""
    r = np.random.default_rng(81); h = rumore(N, 4, 6, 82) * .30 + rumore(N, 32, 3, 83) * .05; yy, xx = np.mgrid[0:N, 0:N]
    for i in range(900):
        R = 3.2 * r.pareto(1.55) + 3
        if R > 74: continue
        x, y = r.integers(0, N, 2); q = int(R * 2) + 1; ii, jj = np.arange(y - q, y + q + 1) % N, np.arange(x - q, x + q + 1) % N; gy, gx = np.mgrid[-q:q + 1, -q:q + 1]; d = np.hypot(gx, gy) / R
        h[ii[:, None], jj] += R / 74 * .34 * (np.where(d < 1, d * d * 1.5 - 1.05, .45 * np.exp(-(d - 1) * 3.2)))
    h = (h - h.min()) / (h.max() - h.min()); m = rumore(N, 3, 5, 84); return _pronto(h, np.array([.62, .61, .60]) * (.82 + .36 * m)[..., None], 1.5)
def suolo_flesh():
    """pelle aliena: cuscinetti viola fra nervature lucide"""
    wx, wy = (rumore(N, 4, 4, 91) - .5) * 90, (rumore(N, 4, 4, 92) - .5) * 90; (a1, b1), (a2, b2) = [cellule(N, k, 93 + k) for k in (9, 26)]; a1, b1, a2, b2 = [_storto(v, wx, wy) for v in (a1, b1, a2, b2)]; m, f = rumore(N, 3, 5, 94), rumore(N, 24, 3, 95)
    n1, n2 = np.exp(-b1 * 11), np.exp(-b2 * 9); h = np.clip(.30 + .34 * np.sqrt(np.clip(b1, 0, 1)) + .16 * np.sqrt(np.clip(b2, 0, 1)) + .05 * f, 0, 1) - .10 * n1
    c = np.array([.34, .20, .38]) * (.7 + .6 * m)[..., None]; c = c + (np.array([.52, .27, .42]) - c) * np.clip(b1 * 1.1 - .25, 0, .8)[..., None]; c = c * (1 - .55 * n1 - .25 * n2)[..., None]; return _pronto(np.clip(h, 0, 1), c, 1.5)
def suolo_desert():
    """sabbia del deserto: increspature del vento che si biforcano, ciottoli sparsi"""
    y, x = np.mgrid[0:N, 0:N] / N; a, b, m, f = rumore(N, 4, 4, 101) - .5, rumore(N, 7, 3, 102) - .5, rumore(N, 3, 5, 103), rumore(N, 90, 3, 104)
    onda = lambda kx, ky, s: (lambda q: np.where(q < .68, q / .68, (1 - q) / .32))((kx * x + ky * y + s) % 1.); t = np.clip((rumore(N, 5, 3, 105) - .5) * 5 + .5, 0, 1); h = onda(9, 31, a * 1.9 + b * .8) * (1 - t) + onda(11, 28, a * 2.2 + b * .8 + .4) * t
    h = nd.gaussian_filter(h, 1.8, mode='wrap') * (.12 + 1.15 * np.clip(m * 1.7 - .45, 0, 1)) + .10 * f; r = np.random.default_rng(106)
    for i in range(260):
        cx, cy = r.integers(0, N, 2); R = r.uniform(1.6, 4.5); q = 8; ii, jj = np.arange(cy - q, cy + q + 1) % N, np.arange(cx - q, cx + q + 1) % N; gy, gx = np.mgrid[-q:q + 1, -q:q + 1]; h[ii[:, None], jj] += .8 * np.clip(1 - np.hypot(gx, gy) / R, 0, 1) ** .5
    c = np.array([.80, .55, .33]) * (.84 + .30 * m)[..., None] * (.90 + .16 * h)[..., None]; return _pronto(np.clip(h, 0, 1.6), c, .22)
def suolo_steel():
    """ponte delle macchine: lastre d'acciaio, griglie, condotti nelle trincee, bulloni, colature di ruggine"""
    r = np.random.default_rng(111); g = 32; P = N // g; occ = np.zeros((g, g), bool); h = np.full((N, N), .5, np.float32); k = np.ones((N, N), np.float32); yy, xx = np.mgrid[0:N, 0:N]
    for j in range(g):
        for i in range(g):
            if occ[j, i]: continue
            w, l = [(4, 4), (6, 4), (4, 6), (2, 6), (6, 2), (2, 2), (8, 4), (3, 3)][r.integers(8)]; w, l = min(w, g - i), min(l, g - j)
            while occ[j:j + l, i:i + w].any(): w, l = (w - 1, l) if w > 1 else (w, l - 1)
            occ[j:j + l, i:i + w] = True; s_ = (slice(j * P, (j + l) * P), slice(i * P, (i + w) * P)); y, x = yy[s_] - j * P, xx[s_] - i * P; W, H = w * P, l * P; b = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y)); q = .40 + .22 * r.random(); a = np.clip((b - 2) / 4, 0, 1) * q; tipo = r.random(); tono = r.uniform(.78, 1.16)
            if w > 1 and l > 1:
                if tipo < .16: a = a - .22 * (b > 12) * (((x if W > H else y) % 14) < 7); tono *= .8                     # griglia d'aria
                elif tipo < .27: d = np.abs((x - W / 2) if H > W else (y - H / 2)); a = np.where(b > 9, .10 + .42 * np.sqrt(np.clip(1 - ((d % 22 - 11) / 9.) ** 2, 0, 1)), a); tono *= .72  # tubi in trincea
                elif tipo < .36: a = a + .16 * (np.hypot(x - W / 2, y - H / 2) < min(W, H) * .30) - .1 * (np.abs(np.hypot(x - W / 2, y - H / 2) - min(W, H) * .22) < 2)                # botola
                for cx in (9, W - 10):
                    for cy in (9, H - 10): a = a + .14 * (np.hypot(x - cx, y - cy) < 2.6)
            h[s_] = a; k[s_] = tono
    m, f, z = rumore(N, 4, 5, 112), rumore(N, 40, 3, 113), rumore(N, 7, 5, 114); c = np.array([.40, .42, .46]) * (k * (.80 + .40 * m) * (.9 + .2 * f))[..., None]; ru = np.clip((z - .56) * 4.5, 0, .75)[..., None]; c = c * (1 - ru) + np.array([.42, .24, .14]) * (.7 + .6 * f)[..., None] * ru
    return _pronto(np.clip(h + .04 * f, 0, 1), c, 1.1)
DISEGNATI = {'ice': suolo_ice, 'regolith': suolo_regolith, 'flesh': suolo_flesh, 'desert': suolo_desert, 'steel': suolo_steel}

def fai_suoli(solo=None):
    for k, (n, r, f, m, s, c) in SUOLI.items():
        if solo and k not in solo: continue
        salva(suolo(n, r, f, m, s, c), f'{RADICE}/ground/{k}.webp', 90)
    for k, f in DISEGNATI.items():
        if not solo or k in solo: salva(f(), f'{RADICE}/ground/{k}.webp', 90)
def fai_tessere():
    for k, src in (('canopy', 'chioma_giungla'), ('reef', 'barriera')):
        a = carica(f'{OGG}/natura/{src}.png'); h = carica(f'{OGG}/natura/{src}_h.png', 'L')
        if k == 'canopy': a = np.clip(a, 0, 1) ** .86 * 1.10     # la giungla deve restare leggibile sul telefono
        salva(np.dstack([a, h]), f'{RADICE}/ground/{k}.webp', 90)

def fai_rumore():
    """noise: R macchie grandi, G dettaglio, B creste, A cellule (usato per coste, foschia, schiuma)"""
    c, b = cellule(512, 14, 5)
    salva(np.dstack([rumore(512, 4, 5, 1), rumore(512, 16, 4, 2), rumore(512, 5, 5, 3, True), np.clip(c, 0, 1)]), f'{RADICE}/ground/noise.png')

def fai_acqua():
    """water: RG pendenza delle onde, B caustiche, A trama della schiuma"""
    n = 512; r = np.random.default_rng(9); k = np.fft.fftfreq(n, 1 / n); kx, ky = np.meshgrid(k, k); kk = np.hypot(kx, ky); kk[0, 0] = 1
    # spettro alla Phillips, vento verso il basso a destra: creste corte e lunghe insieme
    d = (kx * .55 + ky * .83) / kk; sp = np.exp(-(5. / kk) ** 2) / kk ** 3.3 * (0.05 + d ** 4) * np.exp(-(kk / 74) ** 2)
    H = np.fft.ifft2((r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))) * np.sqrt(sp) * n).real; H /= H.std()
    # creste appuntite e cavi larghi, senza spigoli nella pendenza
    H = H + .16 * H * np.abs(H) + .10 * H ** 2; gy, gx = [(np.roll(H, -1, a) - np.roll(H, 1, a)) / 2 for a in (0, 1)]; s = 1 / (np.hypot(gx, gy).std() * 7)
    c1, b1 = cellule(n, 9, 31); c2, b2 = cellule(n, 13, 47); wx = (rumore(n, 6, 3, 8) - .5) * 26; wy = (rumore(n, 6, 3, 9) - .5) * 26; yy, xx = np.mgrid[0:n, 0:n]
    dist = lambda a: nd.map_coordinates(a, [yy + wy, xx + wx], order=1, mode='grid-wrap')
    ca = np.exp(-dist(b1) * 9) * .75 + np.exp(-dist(b2) * 8) * .5; ca = nd.gaussian_filter(np.clip(ca, 0, 1), .8, mode='wrap')
    c3, b3 = cellule(n, 34, 77); c4, b4 = cellule(n, 17, 78); f = np.exp(-dist(b4) * 5) * .7 + np.exp(-dist(b3) * 5) * .5; f = f * (.45 + .75 * rumore(n, 6, 4, 12)); f = np.clip(f / np.percentile(f, 99), 0, 1)
    salva(np.dstack([np.clip(gx * s + .5, 0, 1), np.clip(gy * s + .5, 0, 1), ca, f]), f'{RADICE}/ground/water.png')

def fai_piste():
    """Strisce ripetibili in verticale (asse di marcia = y): pista di corallo battuto, piastre d'acciaio, sterrato, ferrovia. 4 px per unita'."""
    def pezzo(k, w, h): return np.tile(np.asarray(Image.open(f'{RADICE}/ground/{k}.webp').convert('RGBA')).astype(np.float32) / 255, (2, 2, 1))[:h, :w]
    def periodico(w, h, f, o, s): return np.tile(rumore(1024, f, o, s), (1, 2))[:h, :w]
    # la scala verticale e' 1024: coincide con la ripetizione delle texture
    def bordo(w, h, m, s, amp=.5):
        x = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :] / m; return np.clip((x + (periodico(w, h, 12, 4, s) - .5) * amp * 2 - .35) * 3, 0, 1)
    def ruote(w, h, posti, larg, s):
        x = np.arange(w)[None, :]; o = np.zeros((h, w), np.float32); r = np.random.default_rng(s); y = np.arange(h) / h * 2 * np.pi
        for p in posti:
            cx = p + 5 * np.sin(y + r.uniform(0, 6)) + 3 * np.sin(2 * y + r.uniform(0, 6)); o += np.exp(-((x - cx[:, None]) / larg) ** 2)
        return np.clip(o, 0, 1) * (.55 + .6 * periodico(w, h, 8, 4, s + 1))
    w, h = 352, 1024                                         # pista larga 88 unita'
    c = pezzo('coral', w, h)[..., :3] * .96; g = ruote(w, h, [w * .38, w * .43, w * .57, w * .62], 9, 3); c = c * (1 - .30 * g[..., None]); c *= (.88 + .24 * periodico(w, h, 3, 4, 7))[..., None]
    toppe = np.clip((periodico(w, h, 7, 3, 21) - .72) * 9, 0, 1)[..., None]; c = c * (1 - toppe * .22)
    salva(np.dstack([c, bordo(w, h, 26, 4)]), f'{RADICE}/ground/strip_coral.png')
    p = 64; yy, xx = np.mgrid[0:h, 0:w]; riga = yy // 16; gi = ((yy % 16 < 1.5) | (((xx + (riga % 2) * 32) % p) < 1.5)); fx, fy = (xx + (riga % 2) * 32) % 8 - 4, yy % 16 % 8 - 4
    fori = (np.hypot(fx, fy) < 1.9) & (yy % 16 > 2) & (yy % 16 < 14); r = np.random.default_rng(4); tinta = r.uniform(.88, 1.1, (h // 16, w // p + 2))[riga, (xx + (riga % 2) * 32) // p]
    m = np.array([.50, .53, .52]) * tinta[..., None] * (.86 + .28 * periodico(w, h, 5, 5, 31))[..., None]; m = np.where(fori[..., None], m * .72, m); m = np.where(gi[..., None], m * .62, m)
    fango = np.clip((periodico(w, h, 4, 5, 33) - .52) * 3.2, 0, .85)[..., None]; m = m * (1 - fango) + pezzo('dirt', w, h)[..., :3] * .95 * fango; m *= 1 - .25 * ruote(w, h, [w * .38, w * .43, w * .57, w * .62], 9, 8)[..., None]
    salva(np.dstack([m, bordo(w, h, 14, 5, .35)]), f'{RADICE}/ground/strip_steel.png')
    w = 80                                                    # sterrato largo 20 unita'
    c = pezzo('dirt', w, h)[..., :3]; g = ruote(w, h, [26, 54], 7, 13); erba = np.exp(-((np.arange(w) - 40) / 6.) ** 2)[None, :] * np.clip(periodico(w, h, 10, 3, 14) * 1.6 - .5, 0, 1)
    c = c * (1.06 - .26 * g[..., None]); c = c * (1 - .55 * erba[..., None]) + pezzo('grass', w, h)[..., :3] * .55 * erba[..., None]
    salva(np.dstack([c, bordo(w, h, 13, 15, .8)]), f'{RADICE}/ground/strip_road.png')
    w = 64                                                    # binario largo 16 unita', traverse ogni 4 unita'
    xx = np.arange(w)[None, :]; yy = np.arange(h)[:, None]; c = pezzo('sand_grey', w, h)[..., :3] * .82; a = bordo(w, h, 11, 16, .7)
    tr = ((yy % 16 >= 4) & (yy % 16 < 11) & (np.abs(xx - 31.5) < 21)); so = ((yy % 16 >= 11) & (yy % 16 < 13) & (np.abs(xx - 30.5) < 21))
    c = np.where(so[..., None], c * .6, c); leg = np.array([.36, .32, .27]) * (.8 + .5 * periodico(w, h, 32, 3, 17))[..., None]; c = np.where(tr[..., None], leg, c)
    for cx in (20, 44):
        c = np.where((np.abs(xx - cx - 2.5) < 1.6)[..., None], c * .55, c); c = np.where((np.abs(xx - cx) < 1.6)[..., None], np.array([.62, .64, .66]), c); c = np.where((np.abs(xx - cx + 1) < .6)[..., None], np.array([.86, .87, .86]), c)
    a = np.maximum(a, tr * 1.); salva(np.dstack([c, a]), f'{RADICE}/ground/strip_rail.png')

def fai_asfalto():
    """strada di citta' larga 26 unita': asfalto crepato, mezzeria tratteggiata consumata, marciapiedi"""
    w, h = 104, 1024; p = lambda k: np.tile(np.asarray(Image.open(f'{RADICE}/ground/{k}.webp').convert('RGB')).astype(np.float32) / 255, (1, 1, 1))[:h, :w]; per = lambda f, o, s: rumore(1024, f, o, s)[:h, :w]; x = np.arange(w)[None, :]; y = np.arange(h)[:, None]
    c = p('asphalt') * .92 * (.86 + .28 * per(5, 4, 121))[..., None]; usura = np.clip(per(11, 4, 122) * 1.9 - .45, 0, 1); linea = ((np.abs(x - 51.5) < 2.) & (y % 64 < 36)) | (np.abs(np.abs(x - 51.5) - 35) < 1.2); c = c * (1 - (linea * usura * .75)[..., None]) + np.array([.80, .74, .56]) * (linea * usura * .75)[..., None]
    lato = np.abs(x - 51.5) > 40; giunto = (y % 16 < 1.4) | (np.abs(np.abs(x - 51.5) - 40.5) < 1.2); m = np.array([.50, .49, .46]) * (.80 + .4 * per(9, 4, 123))[..., None] * np.where(giunto, .6, 1.)[..., None]; c = np.where(lato[..., None], m, c)
    a = np.clip((np.minimum(x, w - 1 - x) / 5 + (per(12, 4, 124) - .5) * 1.6 + .3) * 2.5, 0, 1); buco = np.clip((per(6, 5, 125) - .80) * 9, 0, 1); salva(np.dstack([c, a * (1 - buco * .9)]), f'{RADICE}/ground/strip_asphalt.png')

def nuvola(seme, n, larg, spess, copertura, freq=3):
    """Cumulo visto dall'alto: griglia di densita' 3D, luce del sole che l'attraversa, diffusione multipla approssimata."""
    nz = 56; r = np.random.default_rng(seme); y, x = (np.mgrid[0:n, 0:n] / n - .5) * 2
    blob = np.full((n, n), -9., np.float32); k = r.integers(7, 12)
    for i in range(k):
        a, d = r.uniform(0, 6.28), r.uniform(0, .42) ** .8; cx, cy, rr = np.cos(a) * d * larg, np.sin(a) * d, r.uniform(.16, .36); blob = np.logaddexp(blob * 7, (rr - np.hypot((x - cx) / larg, y - cy)) * 7 * 3) / 7
    d1, d2, d3 = rumore(n, freq, 6, seme + 1), rumore(n, freq * 2, 5, seme + 2), rumore(n, freq * 2, 5, seme + 3, True)
    alto = np.clip(blob * .9 + (d1 - .5) * .75 + (d3 - .5) * .28 + copertura, 0, None) ** .72 * spess      # spessore della nube in ogni punto
    dens = np.zeros((nz, n, n), np.float32)
    for z in range(nz):
        q = z / nz; dz = np.roll(d2, (z * 3, z * 2), (0, 1)) - .5; dens[z] = np.clip((alto * (1 + dz * .55) - q) * 7, 0, 1) * np.clip(q * 9 + .25, 0, 1)
    passo = 1.0; sx, sy = SOLE[0] / SOLE[2] * (n / nz / 6), -SOLE[1] / SOLE[2] * (n / nz / 6)            # spostamento per strato andando verso il sole
    tau = np.zeros((n, n), np.float32); T = np.ones((n, n), np.float32); C = np.zeros((n, n, 3), np.float32); taus = np.zeros_like(dens)
    for z in range(nz - 1, -1, -1):
        tau = nd.shift(tau, (-sy, -sx), order=1, mode='constant'); taus[z] = tau; tau = tau + dens[z] * .16
    for z in range(nz - 1, -1, -1):
        t = taus[z]; q = z / nz; diretta = .62 * np.exp(-t * 1.1) + .38 * np.exp(-t * .22); amb = .35 + .65 * q; a = 1 - np.exp(-dens[z] * .20)
        L = np.stack([diretta * 1.02 + amb * .17, diretta * .98 + amb * .22, diretta * .92 + amb * .30], -1); C += (T * a)[..., None] * L; T *= 1 - a
    al = 1 - T; col = C / np.maximum(al, 1e-3)[..., None]; bordo = np.clip((1 - np.maximum(np.abs(x), np.abs(y))) * 12, 0, 1); al = al * bordo
    return np.dstack([np.clip(col, 0, 1), np.clip(al * 1.04, 0, 1)])

def fai_cielo():
    celle = []
    for i in range(8):
        g = i >= 5; celle.append(nuvola(100 + i * 13, 512, [1.0, 1.25, .8, 1.1, .95, 1., 1.1, .9][i], .5 if g else .8, -.10 if g else -.02, 4 if g else 3))
    A = np.vstack([np.hstack(celle[:4]), np.hstack(celle[4:])]); salva(A, f'{RADICE}/sky/clouds.webp', 92)
    # coltre ripetibile: R nuvole sparse (ombre a terra), G velo sfilacciato, B banco di nebbia, A fumo sottile
    n = 512; a = np.clip((rumore(n, 3, 6, 61) - .55) * 3.2, 0, 1); b = rumore(n, 4, 6, 62, True) ** 1.6 * rumore(n, 2, 4, 63); c = rumore(n, 2, 6, 64) ** 1.2; d = rumore(n, 8, 5, 65)
    salva(np.dstack([nd.gaussian_filter(a, 2.5, mode='wrap'), b / b.max(), c, d]), f'{RADICE}/sky/veil.png')

if __name__ == '__main__':
    cosa = sys.argv[3:] or ['suoli', 'tessere', 'rumore', 'acqua', 'piste', 'cielo']
    for c in cosa: globals()['fai_' + c]() if 'fai_' + c in globals() else fai_suoli([c])
