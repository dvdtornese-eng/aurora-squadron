"""Colonna d'acqua, sbuffo di fumo e fiamma ciclica: stesso nucleo volumetrico delle esplosioni.

uso: python effetti_fumo_acqua.py [splash smoke_puff fire_loop]
"""
import sys, time
import numpy as np
from scipy.ndimage import gaussian_filter, zoom
import effetti_volumi as V
import effetti_comune as C
from effetti_esplosioni import griglia, corpo_nero, disegna_scintille

SOLE_C = np.array((3.4, 3.1, 2.65)); CIELO_C = np.array((.80, 1.0, 1.28))

def luce(ext, alb, ks=.6, ka=.5, extra=None):
    Ts = V.spazza(ext, ks, V.SOLE); Ta = V.cielo(ext, ka)
    return [V.F(alb[i] * (SOLE_C[i] * (.8 * Ts + .2 * Ts ** .3) + CIELO_C[i] * Ta) + (0 if extra is None else extra[i])) for i in range(3)]

def splash():
    """scoppio d'acqua visto dall'alto: corona a dita, colonna che ricade, schiuma che si apre e si sfrangia"""
    n, px = 24, 128; W = px * 2; N = 200; Nz = 104
    z, y, x = np.meshgrid(np.arange(Nz), np.arange(N), np.arange(N), indexing="ij")
    c = (N - 1) / 2; X = ((x - c) / c).astype(np.float32); Y = ((y - c) / c).astype(np.float32); Z = (z / c).astype(np.float32)
    r2 = np.hypot(X, Y); R3 = np.sqrt(X ** 2 + Y ** 2 + Z ** 2) + 1e-4
    dx, dy, dz = X / R3, Y / R3, Z / R3
    dita = np.clip(V.rumore(dx, dy, dz * .7, 3.3, 4, 3, 8, gain=.62) * 1.9 + .18, 0, 1.15) * np.clip(1 + V.rumore(dx, dy, dz, 1.6, 2, 0, 9) * 1.5, .45, 1.45)     # creste per direzione = dita d'acqua
    grana = V.rumore(dx * 9, dy * 9, dz * 6, 2.6, 3, 0, 31) * 1.6
    rng = np.random.default_rng(4)
    yy, xx = (np.mgrid[0:W, 0:W].astype(np.float32) + .5 - W / 2) / (W / 2); r = np.hypot(xx, yy); a = np.arctan2(yy, xx)
    wx = V.rumore(xx, yy, 0 * xx, 4, 3, 0, 61) * .22; wy = V.rumore(xx, yy, 0 * xx + 4, 4, 3, 0, 62) * .22
    merl = np.clip(V.rumore(xx + wx, yy + wy, 0 * xx + 2, 6.5, 4, 3, 63, gain=.6) * .9 + .42, 0, 1.2)
    gro = V.rumore(xx + wx, yy + wy, 0 * xx + 7, 7, 4, 0, 5) * 1.7
    ond = V.rumore(np.cos(a), np.sin(a), 0 * a, 3.0, 4, 0, 12) * 1.5
    q = 300; gocce = dict(a=rng.uniform(0, 2 * np.pi, q), v=rng.uniform(1.6, 4.4, q), vita=rng.uniform(.25, .85, q), w=rng.uniform(.8, 2.0, q), k=rng.uniform(.5, 1, q), curva=rng.normal(0, .05, q))
    out = []
    for k in range(n):
        t = (k + .7) / n
        ap = 1 - np.exp(-5.0 * t); Rm = .10 + .66 * ap
        H = np.interp(t, [0, .12, .3, .6, .9, 1], [.35, 1.0, 1.0, .55, .18, .1])                # la corona sale e ricade
        Rt = Rm * (.30 + .72 * dita) * (1 - .18 * dz)
        q3 = np.sqrt(r2 ** 2 + (Z / H) ** 2)
        esci = np.interp(t, [0, .08, .40, .8], [0, 0, .62, 1.0]) * Rm                                  # si svuota dal centro
        flu = V.rumore(dx * 5, dy * 5, q3 * 5 - t * 7, 1.7, 3, 0, 77) * 1.6
        er = np.interp(t, [0, .12, .4, .7, 1], [-.35, -.05, .25, .75, 1.35])
        v = np.clip((Rt - q3) / .05, 0, 1) * np.clip((q3 - esci) / .16 + .15, 0, 1) * np.clip((.50 + .80 * flu + .45 * grana - er) * 2.6, 0, 1)
        col = np.exp(-(r2 / (.13 + .10 * t)) ** 2) * np.clip((np.interp(t, [0, .15, .45, .7], [.3, .55, .45, 0]) - Z) * 8, 0, 1) * np.clip((.8 + .9 * grana + .5 * flu - er) * 2, 0, 1)
        v = V.F(np.maximum(v, col) * np.interp(t, [0, .7, 1], [1, .8, .3]))
        L = [V.F(q * .40) for q in luce(v, (.90, .955, 1.0), .16, .15)]
        im = V.rendi(v, L, None, .30, W, W, sub=2)
        # schiuma piatta
        R0 = (.16 + .72 * (1 - np.exp(-4.2 * t))) * (1 + .13 * ond); d = (r - R0) / np.interp(t, [0, 1], [.07, .13])
        fronte = np.where(d > 0, np.exp(-(d * 1.6) ** 2), np.exp(-(d * .75) ** 2))
        dentro = np.clip((R0 - r) / .10, 0, 1) * (1 - .45 * np.clip(r / R0, 0, 1))
        so = np.interp(t, [0, .2, .6, 1], [-.1, .16, .46, .95])
        sch = fronte * np.clip((.62 + .55 * gro + .45 * merl - so) * 2.0, 0, 1) + dentro * np.clip((merl + .40 * gro - so - .08) * 2.4, 0, 1) * .9
        A2 = np.clip(sch, 0, 1) * np.interp(t, [0, .06, .55, .85, 1], [0, 1, .92, .45, 0])
        om = np.clip(.88 + .16 * gro, .62, 1.0)
        sc = np.stack([.76 * om, .88 * om, .94 * om], -1)
        colr = im[..., :3] + sc * (A2 * (1 - im[..., 3]))[..., None]; al = im[..., 3] + A2 * (1 - im[..., 3])
        g4 = np.dstack([colr, al]).astype(np.float32); sp = np.zeros_like(g4)
        disegna_scintille(sp, gocce, t, 1.6 / n, drag=3.2, colore=(1, 1, 1), larg=1.5)
        ga = np.clip(sp[..., 0:1] * 1.2, 0, .95); g4 = np.concatenate([g4[..., :3] * (1 - ga) + np.array([.90, .96, 1.0]) * ga, g4[..., 3:] * (1 - ga) + ga], -1)
        q = np.clip(g4[..., :3] / np.maximum(g4[..., 3:], 1e-4), 0, 1)
        o = np.dstack([C.srgb(q), g4[..., 3] * np.clip((1 - np.maximum(abs(xx), abs(yy))) * 14, 0, 1)]).astype(np.float32)
        out.append(C.riduci(o, px))
    return out, dict(w=44, fps=24, cols=6, loop=False, note="colonna d'acqua: anello di schiuma e spruzzo")

def smoke_puff():
    """sbuffo grigio neutro illuminato da in alto a sinistra: si gonfia, rotola e svanisce"""
    n, px = 16, 128; W = px * 2; N = 112; Nz = 92
    X, Y, Z = griglia(N, Nz)
    f = V.Fluido(N, N, Nz); rng = np.random.default_rng(2)
    g = V.rumore(X, Y, Z, 7, 3, 0, 3) * 1.6
    d = np.sqrt(X ** 2 + Y ** 2 + (Z * 1.1) ** 2) / .27
    f.d = V.F(np.clip((1 + .6 * g - d) * 5, 0, 1)); f.f = V.F(f.d * np.clip(.8 + .7 * g, .2, 1.4))
    m = [V.F(X), V.F(Y), V.F(Z)]
    turb = [gaussian_filter(rng.standard_normal(X.shape).astype(np.float32), 5) for _ in range(3)]; turb = [q / q.std() for q in turb]
    out = []
    for k in range(n):
        for s in range(3):
            t = k + s / 3
            f.passo(1 / 3, S=1.25 * np.exp(-t / 1.9) * f.f, eps=.5, iter=26, attrito=.10, forza=[(.55 * np.exp(-t / 5) + .06) * f.d * q for q in turb])
            m = [f._adv(q, 1 / 3, 0) for q in m]
        b1 = np.clip((V.rumore(*m, 11, 3, 1, 9) - .42) * 2.4, -.3, 1.2); b2 = V.rumore(*m, 8, 3, 0, 4) * 1.7
        q = k / (n - 1)
        th = np.interp(q, [0, .35, .7, 1], [0, .03, .30, .72]); inc = np.interp(q, [0, 1], [.30, .24])
        prof = gaussian_filter(f.d, 5)
        v = V.F(np.clip((gaussian_filter(f.d, 2.6) - (1 - b1) * inc - th * np.clip(1.25 - .8 * prof + 1.1 * b2, .15, 2)) / np.interp(q, [0, .3, 1], [.34, .50, .75]), 0, 1) ** 1.3 * np.interp(q, [0, .4, 1], [1, .70, .30]))
        L = luce(v * .15, (.46, .46, .46), 1.5, 1.3)
        media = [V.F((L[0] + L[1] + L[2]) / 3 * w) for w in (1.0, 1.0, 1.0)]
        c = N / 2; mg = .80
        im = V.rendi(v, media, None, .15, W, W, (c - c * mg, c - c * mg, c + c * mg, c + c * mg), sub=2)
        o = C.dritto(im, esp=.80, emiss=False)
        o[..., 3] *= np.interp(q, [0, .8, 1], [1, .9, 0])
        out.append(C.riduci(o, px))
    return out, dict(w=26, fps=18, cols=4, loop=False, note="grigio neutro, da tingere con modulate")

def fire_loop():
    """fiamma e fumo continui (mezzi danneggiati): il ciclo si chiude sfumando i volumi"""
    n, px = 16, 96; W = px * 2; N = 104; Nz = 110; giro = n
    X, Y, Z = griglia(N, Nz)
    f = V.Fluido(N, N, Nz); rng = np.random.default_rng(6)
    turb = [gaussian_filter(rng.standard_normal((Nz, N, N)).astype(np.float32), 5) for _ in range(3)]; turb = [q / q.std() for q in turb]
    rit = 30; volumi = []; m = [V.F(X), V.F(Y), V.F(Z)]
    zb = -.72
    for k in range(rit + 2 * giro):
        for s in range(3):
            t = k + s / 3; w = 2 * np.pi * t / giro
            sorg = np.zeros_like(X)
            for (ox, oy, r, ph) in ((0, -.48, .17, 0), (.14, -.43, .11, 1.7), (-.14, -.51, .11, 3.6)):
                rr = r * (1 + .25 * np.sin(2 * w + ph) + .15 * np.sin(5 * w + 2 * ph))
                dd = np.sqrt((X - ox - .03 * np.sin(3 * w + ph)) ** 2 + (Y - oy) ** 2 + (Z - zb) ** 2) / rr
                sorg = np.maximum(sorg, np.clip((1.1 - dd) * 5, 0, 1))
            f.d = V.F(np.maximum(f.d, sorg)); f.t = V.F(np.maximum(f.t, sorg * 1.25))
            dens = np.clip(f.d, 0, 1)
            fo = [1.0 * dens * np.roll(q, int(t * 3), 0) for q in turb]
            fo[2] = fo[2] + .75 * dens * np.clip(f.t + .10, 0, 1); fo[1] = fo[1] + 1.15 * dens
            f.passo(1 / 3, S=.16 * sorg, eps=.6, iter=24, attrito=.10, forza=fo)
            f.t = V.F(np.maximum(f.t - (1 / 3) * (.11 * f.t ** 2 + .045), 0)); f.d = V.F(f.d * float(np.exp(-.030 / 3 * (1 + 2 * (k > 0)))))
        if k >= rit: volumi.append((f.d.copy(), f.t.copy()))
    out = []
    for k in range(n):
        a = (k + .5) / n
        d = volumi[k + n][0] * (1 - a) + volumi[k][0] * a; T = volumi[k + n][1] * (1 - a) + volumi[k][1] * a
        ph = 2 * np.pi * k / n
        b = V.rumore(X * 1.0 + .12 * np.cos(ph), Y - .12 * np.sin(ph), Z + .1 * np.cos(ph), 9, 3, 0, 5) * 1.7
        alto = np.clip((Y - .15) / .85, 0, 1) ** 1.4
        dv = np.clip((gaussian_filter(d, 1.0) - .10 - .17 * b - .62 * alto) / .26, 0, 1) * np.clip(gaussian_filter(d, 1.0) * 9 - .5, 0, 1)
        prof = gaussian_filter(d, 4)
        Tv = np.clip(T * (1 + .25 * b) - .30 * (1 - prof) - .10 * b, 0, 2) * 1.25
        fumo = np.clip(1.1 - Tv * 1.6, .1, 1)
        ext = V.F(dv * (.10 + .22 * fumo))
        E = [V.F(e * dv * .10) for e in corpo_nero(Tv)]
        G = [V.F(gaussian_filter(e, 5) * 5 * .5) for e in E]
        L = luce(ext, (.05, .046, .045), .9, .7, G)
        im = V.rendi(ext, L, E, 1.25, W, W, sub=2)
        al = im[..., :3] * np.clip(im[..., :3].max(-1, keepdims=True) - .6, 0, 3) / 3
        im[..., :3] += gaussian_filter(al, (6, 6, 0)) * .25 * np.array([1, .7, .4])
        o = C.dritto(im, esp=1.0, tinta=.6)
        g = np.linspace(-1, 1, W); m2 = np.clip((1 - np.maximum(np.abs(g)[None], np.abs(g)[:, None])) * 9, 0, 1)
        o[..., 3] *= m2
        out.append(C.riduci(o, px))
    return out, dict(w=26, fps=16, cols=4, loop=True, anchor=[0.5, 0.27], note="origine della fiamma a 0.27 dall'alto; il fumo va verso il basso (vento)")

if __name__ == "__main__":
    for nome in sys.argv[1:] or ["splash", "smoke_puff", "fire_loop"]:
        t = time.time(); fr, voce = globals()[nome]()
        px = fr[0].shape[0]; cols = voce.pop("cols"); w = voce.pop("w")
        f = C.foglio(fr, cols); b = C.salva(f, f"{C.EFFETTI}/{nome}.webp", 90)
        C.manifest(C.EFFETTI, {nome: dict(file=f"{nome}.webp", w=w, h=w, frame_px=px, cols=cols, rows=f.shape[0] // px, frames=len(fr), blend="mix", **voce)})
        C.provino(fr, f"{nome}.png", cella=px, cols=8, fondi=("mare", "sabbia") if nome != "fire_loop" else ("mare", "sabbia", "giungla"))
        print(nome, round(time.time() - t, 1), "s", b // 1024, "KB", flush=True)
