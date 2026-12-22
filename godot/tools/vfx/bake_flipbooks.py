#!/usr/bin/env python3
"""Genera i flipbook delle esplosioni di Aurora Squadron con una simulazione di fluidi 3D.

Ogni variante è una nube di gas caldo simulata su una griglia 3D (avvezione, spinta, vorticità, espansione
del combustibile) e vista dall'alto, come nel gioco. Il risultato NON è un'immagine colorata: ogni fotogramma
contiene dati di luce che lo shader ricompone in tempo reale, così la stessa esplosione vale per ogni scenario.

  luce.png  R = luce del sole ricevuta dal fumo   G = calore emesso (fuoco)   B = luce ambiente   A = opacità
  moto.png  RG = spostamento verso il fotogramma successivo (serve a fondere i fotogrammi senza scatti)

Uso:  python3 bake_flipbooks.py sim VARIANTE [--n 192]     simula una variante in --cache
      python3 bake_flipbooks.py pack                       impacchetta le varianti in assets/effects/
      python3 bake_flipbooks.py bounds                     rifà solo i limiti dei fotogrammi (scripts/vfx/vfx_flipbook_bounds.gd)
Dipendenze: numpy, scipy, numba, Pillow. Nessuna risorsa esterna: tutto il materiale è originale.
"""
import argparse
import os
import sys
import time

os.environ.setdefault("NUMBA_CACHE_DIR", "/tmp/vfx-cache/numba")   # niente file compilati dentro il progetto

import numpy as np
from numba import njit, prange
from PIL import Image
from scipy import fft as sfft
from scipy.ndimage import gaussian_filter, map_coordinates

GRID = 6                 # fotogrammi per lato
FRAMES = GRID * GRID
FRAME_PX = 128           # oltre, il guadagno a schermo non si vede e il gioco pesa di più da scaricare
MOTION_PX = 64
MOTION_RANGE = 0.10      # spostamento massimo codificato, in frazione di fotogramma
BOUNDS_PAD = 5.0 / FRAME_PX      # copre il secondo livello ridotto (mipmaps/limit=2: un texel ne vale 4), usato dagli sbuffi piccoli

# Ordine = indice dello strato nella Texture2DArray (vedi VfxFlipbookLayer.Book)
VARIANTS = {
    # lobes: bolle della sorgente; expand: espansione; cool: raffreddamento; rise: spinta verso la camera
    "fireball_a": dict(seed=11, lobes=14, spread=.060, radius=.046, expand=5.0, cool=1.9, rise=1.5, turb=1.0, sigma=46, fade=.55, heat=1.0),
    "fireball_b": dict(seed=29, lobes=20, spread=.080, radius=.038, expand=4.9, cool=2.3, rise=1.3, turb=1.35, sigma=46, fade=.50, heat=1.0),
    "fireball_mega": dict(seed=53, lobes=34, spread=.110, radius=.036, expand=4.5, cool=1.35, rise=1.9, turb=1.5, sigma=54, fade=.62, heat=1.15),
    "dust": dict(seed=71, lobes=30, spread=.110, radius=.036, expand=4.1, even=1, cool=9.0, rise=.5, turb=1.2, sigma=26, fade=.40, heat=.0, flat=.45),
    "smoke": dict(seed=97, lobes=12, spread=.050, radius=.055, expand=4.4, cool=9.0, rise=.9, turb=.9, sigma=30, fade=.25, heat=.0),
    "water": dict(seed=131, lobes=44, spread=.085, radius=.024, expand=4.6, even=1, cool=9.0, rise=.3, turb=1.7, sigma=34, fade=.30, heat=.0, jets=1.0),
}


@njit(parallel=True, fastmath=True, cache=True)
def advect(q, u, v, w, dt, out):
    nx, ny, nz = q.shape
    for i in prange(nx):
        for j in range(ny):
            for k in range(nz):
                x = i - dt * u[i, j, k]
                y = j - dt * v[i, j, k]
                z = k - dt * w[i, j, k]
                x = min(max(x, 0.0), nx - 1.001)
                y = min(max(y, 0.0), ny - 1.001)
                z = min(max(z, 0.0), nz - 1.001)
                a, b, c = int(x), int(y), int(z)
                fx, fy, fz = x - a, y - b, z - c
                c00 = q[a, b, c] * (1 - fx) + q[a + 1, b, c] * fx
                c10 = q[a, b + 1, c] * (1 - fx) + q[a + 1, b + 1, c] * fx
                c01 = q[a, b, c + 1] * (1 - fx) + q[a + 1, b, c + 1] * fx
                c11 = q[a, b + 1, c + 1] * (1 - fx) + q[a + 1, b + 1, c + 1] * fx
                out[i, j, k] = (c00 * (1 - fy) + c10 * fy) * (1 - fz) + (c01 * (1 - fy) + c11 * fy) * fz


@njit(parallel=True, fastmath=True, cache=True)
def limit(q, corr, lo_src, u, v, w, dt):
    """MacCormack: toglie la sfocatura dell'avvezione e taglia ai valori vicini per non creare aloni."""
    nx, ny, nz = q.shape
    for i in prange(nx):
        for j in range(ny):
            for k in range(nz):
                x = min(max(i - dt * u[i, j, k], 0.0), nx - 1.001)
                y = min(max(j - dt * v[i, j, k], 0.0), ny - 1.001)
                z = min(max(k - dt * w[i, j, k], 0.0), nz - 1.001)
                a, b, c = int(x), int(y), int(z)
                mn = 1e9
                mx = -1e9
                for da in range(2):
                    for db in range(2):
                        for dc in range(2):
                            s = lo_src[a + da, b + db, c + dc]
                            mn = min(mn, s)
                            mx = max(mx, s)
                q[i, j, k] = min(max(corr[i, j, k], mn), mx)


@njit(parallel=True, fastmath=True, cache=True)
def confine(u, v, w, eps):
    """Vorticity confinement: restituisce energia ai vortici piccoli, cioè i riccioli del fumo."""
    nx, ny, nz = u.shape
    ox = np.zeros_like(u)
    oy = np.zeros_like(u)
    oz = np.zeros_like(u)
    m = np.zeros_like(u)
    for i in prange(1, nx - 1):
        for j in range(1, ny - 1):
            for k in range(1, nz - 1):
                a = .5 * ((w[i, j + 1, k] - w[i, j - 1, k]) - (v[i, j, k + 1] - v[i, j, k - 1]))
                b = .5 * ((u[i, j, k + 1] - u[i, j, k - 1]) - (w[i + 1, j, k] - w[i - 1, j, k]))
                c = .5 * ((v[i + 1, j, k] - v[i - 1, j, k]) - (u[i, j + 1, k] - u[i, j - 1, k]))
                ox[i, j, k], oy[i, j, k], oz[i, j, k] = a, b, c
                m[i, j, k] = np.sqrt(a * a + b * b + c * c)
    for i in prange(2, nx - 2):
        for j in range(2, ny - 2):
            for k in range(2, nz - 2):
                gx = m[i + 1, j, k] - m[i - 1, j, k]
                gy = m[i, j + 1, k] - m[i, j - 1, k]
                gz = m[i, j, k + 1] - m[i, j, k - 1]
                l = np.sqrt(gx * gx + gy * gy + gz * gz) + 1e-5
                gx, gy, gz = gx / l, gy / l, gz / l
                u[i, j, k] += eps * (gy * oz[i, j, k] - gz * oy[i, j, k])
                v[i, j, k] += eps * (gz * ox[i, j, k] - gx * oz[i, j, k])
                w[i, j, k] += eps * (gx * oy[i, j, k] - gy * ox[i, j, k])


@njit(parallel=True, fastmath=True, cache=True)
def shadow(d, lx, ly, sigma):
    """Trasmittanza verso una luce inclinata: si scende a fette dall'alto, spostando la fetta sopra."""
    nx, ny, nz = d.shape
    t = np.ones_like(d)
    for k in range(nz - 2, -1, -1):
        for i in prange(nx):
            for j in range(ny):
                x = min(max(i + lx, 0.0), nx - 1.001)
                y = min(max(j + ly, 0.0), ny - 1.001)
                a, b = int(x), int(y)
                fx, fy = x - a, y - b
                s = ((t[a, b, k + 1] * (1 - fx) + t[a + 1, b, k + 1] * fx) * (1 - fy)
                     + (t[a, b + 1, k + 1] * (1 - fx) + t[a + 1, b + 1, k + 1] * fx) * fy)
                dd = ((d[a, b, k + 1] * (1 - fx) + d[a + 1, b, k + 1] * fx) * (1 - fy)
                      + (d[a, b + 1, k + 1] * (1 - fx) + d[a + 1, b + 1, k + 1] * fx) * fy)
                t[i, j, k] = s * np.exp(-sigma * dd)
    return t


def fbm(shape, rng, scales, amps):
    """Rumore periodico a bande: ogni ottava ha dettagli grandi circa quanto `scale` celle. Media 0, deviazione 1 per ampiezza."""
    k = np.sqrt(sum(np.square(a) for a in np.meshgrid(sfft.fftfreq(shape[0]), sfft.fftfreq(shape[1]), sfft.rfftfreq(shape[2]), indexing="ij", sparse=True)))
    W = sfft.rfftn(rng.standard_normal(shape).astype(np.float32), workers=4)
    out = np.zeros(shape, np.float32)
    for s, a in zip(scales, amps):
        f0 = .5 / s
        z = sfft.irfftn(W * np.exp(-((k - f0) / (f0 * .45)) ** 2).astype(np.float32), s=shape, workers=4)
        out += (a / z.std()) * z.astype(np.float32)
    return out


class Sim:
    def __init__(self, p, n):
        self.p, self.n = p, n
        self.shape = (n, n, int(n * .8125))
        nz = self.shape[2]
        rng = self.rng = np.random.default_rng(p["seed"])
        x, y, z = np.meshgrid((np.arange(n) + .5) / n - .5, (np.arange(n) + .5) / n - .5, (np.arange(nz) + .5) / n - .27, indexing="ij", sparse=True)
        self.xyz = (x, y, z)
        src = np.zeros(self.shape, np.float32)
        self.u, self.v, self.w = (np.zeros(self.shape, np.float32) for _ in range(3))
        flat = p.get("flat", 1.0)
        for li in range(p["lobes"]):
            dr = rng.standard_normal(3)
            dr /= np.linalg.norm(dr)
            if p.get("even"):                    # getti distribuiti a raggiera, non tutti da un lato
                a, e = li * 2.39996 + rng.uniform(-.25, .25), rng.uniform(.1, .9)
                dr = np.array([np.cos(a) * np.cos(e), np.sin(a) * np.cos(e), np.sin(e)])
            dr[2] = abs(dr[2]) * .8 * flat
            c = dr * p["spread"] * rng.uniform(.25, 1.0) ** .6
            r = p["radius"] * rng.uniform(.55, 1.15)
            if li == 0:                          # massa centrale: evita buchi in mezzo ai lobi
                c, r = c * 0, p["spread"] * .9 + p["radius"] * .4
            d2 = (x - c[0]) ** 2 + (y - c[1]) ** 2 + ((z - c[2]) / max(flat, .6)) ** 2
            b = np.clip(1.6 - 1.6 * np.sqrt(d2) / r, 0, 1).astype(np.float32)
            src = np.maximum(src, b)
            k = rng.uniform(.4, 1.6) * (1 + 2.2 * p.get("jets", 0))
            for q, a in zip((self.u, self.v, self.w), dr):
                q += (a * k * b).astype(np.float32)
        noise = fbm(self.shape, rng, [n / 14, n / 30], [.55, .35])
        src = np.clip(src * (1 + .45 * noise), 0, 1.25)
        self.d, self.T, self.f = src.copy(), src.copy(), src.copy()
        # La temperatura parte a macchie: le zone che si raffreddano prima diventano le crepe scure del fumo.
        self.cooln = np.clip(1 + .75 * fbm(self.shape, rng, [n / 34, n / 70], [.42, .30]), .2, 3).astype(np.float32)
        k = [sfft.fftfreq(n) * 2 * np.pi, sfft.fftfreq(n) * 2 * np.pi, sfft.rfftfreq(nz) * 2 * np.pi]
        self.k = np.meshgrid(*[a.astype(np.float32) for a in k], indexing="ij", sparse=True)
        self.k2 = self.k[0] ** 2 + self.k[1] ** 2 + self.k[2] ** 2
        self.k2[0, 0, 0] = 1
        self.tmp = [np.zeros(self.shape, np.float32) for _ in range(3)]
        # Pochi volumi di rumore, riusati a ogni passo con uno scorrimento casuale: il risultato è vario e il conto è breve.
        self.noise = [fbm(self.shape, rng, sc, [1.0, .9, .7]) for sc in ([n / 11, n / 20, n / 40], [n / 14, n / 26, n / 52]) for _ in range(2)]
        self.t = 0.0

    def adv(self, q, dt, sharp):
        n = self.n
        a, b, c = self.tmp
        advect(q, self.u, self.v, self.w, dt * n, a)
        if not sharp:
            return a.copy()
        advect(a, self.u, self.v, self.w, -dt * n, b)
        np.multiply(q - b, .5, out=c)
        advect(q + c, self.u, self.v, self.w, dt * n, b)
        out = np.empty_like(q)
        limit(out, b, q, self.u, self.v, self.w, dt * n)
        return out

    def step(self, dt):
        p, n = self.p, self.n
        self.d, self.T, self.f, self.cooln = (self.adv(q, dt, True) for q in (self.d, self.T, self.f, self.cooln))
        self.u, self.v, self.w = (self.adv(q, dt, False) for q in (self.u, self.v, self.w))
        # Turbolenza: spinte casuali dove c'è gas, più fini col passare del tempo.
        env = np.clip(self.d * 1.5, 0, 1)
        amp = p["turb"] * (26.0 * np.exp(-self.t * 9.0) + 3.0 * np.exp(-self.t * 2.0)) * dt
        for q in (self.u, self.v, self.w):
            r = self.rng
            z = self.noise[r.integers(len(self.noise))]
            q += env * np.float32(amp * r.choice((-1, 1))) * np.roll(z, tuple(int(r.integers(m)) for m in self.shape), (0, 1, 2))
        self.w += p["rise"] * 1.5 * dt * self.T * env
        confine(self.u, self.v, self.w, np.float32(.30 * p["turb"] * np.exp(-self.t * 1.2)))
        # Espansione: il combustibile bruciando moltiplica il volume del gas.
        rate = p["expand"] * (np.exp(-self.t / .045) / .045 * .62 + np.exp(-self.t / .22) / .22 * .38)
        div = self.f * rate
        U = [sfft.rfftn(q, workers=4) for q in (self.u, self.v, self.w)]
        S = sfft.rfftn(div.astype(np.float32) / n, workers=4)
        kd = (self.k[0] * U[0] + self.k[1] * U[1] + self.k[2] * U[2] + 1j * S) / self.k2
        kd[0, 0, 0] = 0
        self.u, self.v, self.w = (sfft.irfftn(Ui - ki * kd, s=self.shape, workers=4).astype(np.float32) for Ui, ki in zip(U, self.k))
        drag = np.exp(-dt * 1.6)
        for q in (self.u, self.v, self.w):
            q *= drag
        # Raffreddamento più veloce ai bordi, dove il gas si mescola con l'aria.
        edge = 1 + 2.4 * np.clip(1 - self.d, 0, 1)
        self.T *= np.exp(-dt * p["cool"] * self.cooln * edge)
        self.f *= np.exp(-dt * .5)
        self.t += dt
        # Dissolvenza a brandelli: il fumo si mangia dai punti deboli, non sbiadisce tutto insieme.
        late = np.clip((self.t - .30) / .70, 0, 1)
        holes = np.clip(.5 + .9 * self.noise[0], .05, 3)
        self.d = np.clip(self.d - dt * p["fade"] * (.12 + 3.6 * late) * holes * (.5 + .5 * self.cooln), 0, None)

    def render(self, dt_frame):
        p, n = self.p, self.n
        scale = p["sigma"] / n
        x, y, _ = self.xyz
        mask = np.clip((.495 - np.sqrt(x * x + y * y)) / .045, 0, 1).astype(np.float32)
        nz = self.shape[2]
        top = np.clip((nz - 3 - np.arange(nz)) / (nz * .08), 0, 1).astype(np.float32)   # niente tagli netti contro il soffitto
        d = np.clip(self.d, 0, 1.3) ** 1.25 * mask * top
        T = np.clip(self.T, 0, 1.2)
        # Sole in alto a sinistra, esattamente sulla diagonale (lo shader specchia scambiando gli assi): asse 0 = x schermo, asse 1 = y schermo (verso il basso).
        sun = shadow(d, np.float32(-.70), np.float32(-.70), np.float32(scale * .62))
        amb = np.exp(-gaussian_filter(d, n / 26) * scale * n * .055) * (.45 + .55 * shadow(d, np.float32(0), np.float32(0), np.float32(scale * .35)))
        e = np.clip((T - .16) / .84, 0, 1) ** 2.1 * p["heat"] * np.clip(d * 2.2, 0, 1)
        glow = gaussian_filter(e, n / 34) * d       # il fuoco illumina il fumo dall'interno
        ext = d * scale * (1 + .4 * (1 - np.clip(T, 0, 1)))
        tau = np.cumsum(ext[:, :, ::-1], 2)[:, :, ::-1]
        tr = np.exp(-(tau - ext))
        wgt = tr * (1 - np.exp(-ext))
        a = wgt.sum(2)
        sa = np.maximum(a, 1e-4)
        R = (wgt * sun).sum(2) / sa
        B = (wgt * amb).sum(2) / sa
        G = (tr * (e * 1.0 + glow * .55)).sum(2) * scale * .80
        wm = wgt + tr * e * scale
        wm_s = np.maximum(wm.sum(2), 1e-4)
        mx = (wm * self.u).sum(2) / wm_s * dt_frame
        my = (wm * self.v).sum(2) / wm_s * dt_frame
        return np.stack([R, G, B, a, mx, my], -1).astype(np.float32)


def simulate(name, n, cache):
    p = VARIANTS[name]
    s = Sim(p, n)
    # Fotogrammi fitti all'inizio (l'espansione è violenta) e radi alla fine.
    total, steps = 1.0, 110
    marks = np.unique(np.round(steps * (np.arange(FRAMES) / (FRAMES - 1)) ** 1.45).astype(int) + np.arange(FRAMES) * 0)
    want = np.maximum(np.round(steps * (np.arange(FRAMES) / (FRAMES - 1)) ** 1.45).astype(int), np.arange(FRAMES))
    times = [0.0]
    for i in range(want[-1]):
        times.append(times[-1] + (.0032 if i < 12 else .0062 if i < 30 else .0105))
    total = times[-1]
    out, t0, step = [], time.time(), 0
    for fi, target in enumerate(want):
        while step < target:
            s.step((times[step + 1] - times[step]))
            step += 1
        nxt = times[want[fi + 1]] if fi + 1 < FRAMES else times[target]
        out.append(s.render(nxt - times[target]))
    arr = np.stack(out)
    fade = np.clip((FRAMES - 1 - np.arange(FRAMES)) / 8, 0, 1)
    arr[..., 3] *= fade[:, None, None]
    arr[..., 1] *= fade[:, None, None]
    os.makedirs(cache, exist_ok=True)
    np.save(f"{cache}/{name}.npy", arr)
    print(f"{name}: n={n} durata simulata={total:.2f} in {time.time() - t0:.0f}s  alfa max={arr[..., 3].max():.2f} calore max={arr[..., 1].max():.2f} moto max={np.abs(arr[..., 4:]).max():.3f}", flush=True)


def resize(img, px):
    """img (n, n) con asse 0 = x: ridimensiona e gira in ordine riga/colonna."""
    return np.asarray(Image.fromarray(img.T).resize((px, px), Image.BICUBIC if px >= img.shape[0] else Image.BOX))


def sharp(img, px):
    """Come resize, ma restituisce in anticipo la nitidezza che la lettura bilineare della scheda grafica toglie."""
    t = Image.fromarray(img.T.astype(np.float32))
    v = np.asarray(t.resize((px, px), Image.LANCZOS))
    lost = np.asarray(t) - np.asarray(Image.fromarray(v).resize(t.size, Image.BILINEAR))
    return v + np.asarray(Image.fromarray(lost).resize((px, px), Image.BOX))


def crop(arr):
    """Ritaglia sul massimo ingombro della nube, così ogni fotogramma usa tutti i suoi pixel."""
    n = arr.shape[1]
    ext = np.maximum(arr[..., 3], arr[..., 1]).max(0) > .02
    xs, ys = np.where(ext.any(1))[0], np.where(ext.any(0))[0]
    cx, cy = (xs[0] + xs[-1]) / 2, (ys[0] + ys[-1]) / 2
    half = min(n / 2, max(xs[-1] - xs[0], ys[-1] - ys[0]) / 2 * 1.06)
    x0, y0 = int(np.clip(cx - half, 0, n - 2 * half)), int(np.clip(cy - half, 0, n - 2 * half))
    size = int(2 * half)
    out = arr[:, x0:x0 + size, y0:y0 + size].copy()
    out[..., 4:] *= n / size
    return out


def sheet(arr):
    arr = crop(arr)
    light = np.zeros((GRID * FRAME_PX, GRID * FRAME_PX, 4), np.uint8)
    motion = np.zeros((GRID * MOTION_PX, GRID * MOTION_PX, 3), np.uint8)
    for f in range(FRAMES):
        r, c = divmod(f, GRID)
        ch = [sharp(arr[f, ..., i], FRAME_PX) for i in range(4)]
        ch[1] = np.sqrt(np.clip(ch[1] / 2.2, 0, 1))      # radice: più precisione nei rossi scuri
        px = np.stack(ch, -1)
        light[r * FRAME_PX:(r + 1) * FRAME_PX, c * FRAME_PX:(c + 1) * FRAME_PX] = (np.clip(px, 0, 1) * 255 + .5).astype(np.uint8)
        a = arr[f, ..., 3]
        mv = [gaussian_filter(arr[f, ..., i] * a, 2.5) / (gaussian_filter(a, 2.5) + 2e-3) for i in (4, 5)]
        mv = np.stack([resize(m.astype(np.float32), MOTION_PX) for m in mv] + [np.zeros((MOTION_PX, MOTION_PX), np.float32)], -1)
        motion[r * MOTION_PX:(r + 1) * MOTION_PX, c * MOTION_PX:(c + 1) * MOTION_PX] = (np.clip(mv / MOTION_RANGE * .5 + .5, 0, 1) * 255 + .5).astype(np.uint8)
    return light, motion


def bounds(out):
    """Ottagono che racchiude ciò che ogni coppia di fotogrammi disegna davvero: lo shader non paga il vuoto attorno.

    Segue la lettura di flipbook.gdshader (moto compreso, per più istanti della fusione). Per ogni (strato, fotogramma)
    due vettori: (xmin, ymin, xmax, ymax) e (min x+y, max x+y, min x−y, max x−y), in coordinate di texture 0..1.
    """
    L = np.asarray(Image.open(f"{out}/flipbook_light.webp").convert("RGBA"))[..., 3].astype(np.float32) / 255
    M = np.asarray(Image.open(f"{out}/flipbook_motion.png").convert("RGB"))[..., :2].astype(np.float32) / 255
    y, x = (np.mgrid[0:FRAME_PX, 0:FRAME_PX] + .5) / FRAME_PX

    def cell(img, layer, f, px):
        r, c = divmod(f, GRID)
        r += layer * GRID
        return img[r * px:(r + 1) * px, c * px:(c + 1) * px]

    def sample(img, u, v, px):
        return map_coordinates(img, [np.clip(v, .004, .996) * px - .5, np.clip(u, .004, .996) * px - .5], order=1, mode="nearest")

    data = []
    for layer in range(len(VARIANTS)):
        for f in range(FRAMES):
            a0, a1 = (cell(L, layer, g, FRAME_PX) for g in (f, min(f + 1, FRAMES - 1)))
            mv = [(sample(cell(M, layer, f, MOTION_PX)[..., i], x, y, MOTION_PX) - .5) * 2 * MOTION_RANGE for i in (0, 1)]
            used = (sample(a0, x, y, FRAME_PX) > .5 / 255) | (sample(a1, x, y, FRAME_PX) > .5 / 255)     # senza fusione
            for k in (0, .25, .5, .75, 1):
                al = sample(a0, x - mv[0] * k, y - mv[1] * k, FRAME_PX) * (1 - k) + sample(a1, x + mv[0] * (1 - k), y + mv[1] * (1 - k), FRAME_PX) * k
                used |= al > .5 / 255
            if not used.any():
                data += [(.5, .5, .5, .5), (1., 1., 0., 0.)]     # fotogramma vuoto: poligono di area nulla
                continue
            u, v = x[used], y[used]
            h, p = .5 / FRAME_PX + BOUNDS_PAD, BOUNDS_PAD * 2 + 1 / FRAME_PX
            x0, y0, x1, y1 = max(u.min() - h, 0), max(v.min() - h, 0), min(u.max() + h, 1), min(v.max() + h, 1)
            data.append((x0, y0, x1, y1))
            data.append((max((u + v).min() - p, x0 + y0), min((u + v).max() + p, x1 + y1),
                         max((u - v).min() - p, x0 - y1), min((u - v).max() + p, x1 - y0)))
    path = os.path.join(out, "../../scripts/vfx/vfx_flipbook_bounds.gd")
    with open(os.path.normpath(path), "w") as fh:
        fh.write("class_name VfxFlipbookBounds\n## Generato da tools/vfx/bake_flipbooks.py (comando bounds): non modificare a mano.\n"
                 "## Due vettori per (strato, fotogramma): riquadro e diagonali di ciò che il flipbook disegna.\n\n"
                 "const DATA: Array[Vector4] = [\n")
        for i in range(0, len(data), 2):
            fh.write("\t" + " ".join("Vector4(%.4f, %.4f, %.4f, %.4f)," % tuple(q) for q in data[i:i + 2]) + "\n")
        fh.write("]\n")
    print(os.path.normpath(path))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["sim", "pack", "bounds"])
    ap.add_argument("variant", nargs="*")
    ap.add_argument("--n", type=int, default=192)
    ap.add_argument("--cache", default="/tmp/vfx-cache")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/effects"))
    a = ap.parse_args()
    if a.cmd == "sim":
        for v in a.variant or VARIANTS:
            simulate(v, a.n, a.cache)
        return
    if a.cmd == "bounds":
        bounds(a.out)
        return
    L, M = zip(*[sheet(np.load(f"{a.cache}/{v}.npy")) for v in VARIANTS])
    os.makedirs(a.out, exist_ok=True)
    Image.fromarray(np.concatenate(L)).save(f"{a.out}/flipbook_light.webp", lossless=True, method=6, exact=True)
    Image.fromarray(np.concatenate(M)).save(f"{a.out}/flipbook_motion.png")
    for f in ("flipbook_light.webp", "flipbook_motion.png"):
        print(f, os.path.getsize(f"{a.out}/{f}") // 1024, "KB")
    bounds(a.out)


if __name__ == "__main__":
    sys.exit(main())
