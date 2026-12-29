"""Esplosioni volumetriche: simulazione di fluido 3D (espansione, vorticita', galleggiamento) resa dall'alto.

uso: python effetti_esplosioni.py [explosion_a explosion_b explosion_big explosion_air] [--prova]
"""
import sys, time
import numpy as np
from scipy.ndimage import gaussian_filter, zoom
import effetti_volumi as V
import effetti_comune as C

def corpo_nero(T):
    """rampa di fuoco (lineare): rosso cupo -> arancio -> giallo -> bianco caldo"""
    xs = [0.0, .14, .26, .40, .56, .74, .95, 1.25]
    R = [0.0, .06, .55, 1.9, 3.4, 5.2, 7.5, 11.0]
    G = [0.0, .002, .045, .27, .80, 1.9, 4.2, 9.0]
    B = [0.0, .0, .002, .012, .05, .22, 1.0, 5.0]
    return [np.interp(T, xs, q).astype(np.float32) for q in (R, G, B)]

def griglia(N, Nz):
    z, y, x = np.meshgrid(np.arange(Nz), np.arange(N), np.arange(N), indexing="ij")
    c = (N - 1) / 2; cz = (Nz - 1) / 2
    return ((x - c) / c).astype(np.float32), ((y - c) / c).astype(np.float32), ((z - cz) / c).astype(np.float32)

def scintille(rng, n, vmin, vmax, vita, spinta=1.0):
    a = rng.uniform(0, 2 * np.pi, n); v = rng.uniform(vmin, vmax, n) * spinta
    return dict(a=a, v=v, vita=rng.uniform(vita[0], vita[1], n), w=rng.uniform(.6, 1.3, n), k=rng.uniform(.5, 1.0, n), curva=rng.normal(0, .12, n))

def disegna_scintille(img, s, t, dt, drag=3.0, colore=(6, 2.6, .7), larg=1.0):
    """tracce sottili additive; img lineare premoltiplicata (H,W,4)"""
    H, W = img.shape[:2]; c = W / 2
    for i in range(len(s["a"])):
        if t > s["vita"][i]: continue
        f = lambda q: s["v"][i] * (1 - np.exp(-drag * q)) / drag
        r1 = f(t); r0 = f(max(0, t - dt)); vv = 1 - t / s["vita"][i]
        a = s["a"][i]; a1 = a + s["curva"][i] * r1; a0 = a + s["curva"][i] * r0
        p1 = np.array([np.cos(a1), np.sin(a1)]) * r1 * c + c; p0 = np.array([np.cos(a0), np.sin(a0)]) * r0 * c + c
        L = np.hypot(*(p1 - p0)); w = larg * s["w"][i] * (0.45 + .55 * vv) * W / 384
        x0, x1 = int(min(p0[0], p1[0]) - 4 * w - 1), int(max(p0[0], p1[0]) + 4 * w + 2)
        y0, y1 = int(min(p0[1], p1[1]) - 4 * w - 1), int(max(p0[1], p1[1]) + 4 * w + 2)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
        if x1 <= x0 or y1 <= y0: continue
        yy, xx = np.mgrid[y0:y1, x0:x1] + .5
        d = (p1 - p0) / max(L, 1e-3)
        u = np.clip((xx - p0[0]) * d[0] + (yy - p0[1]) * d[1], 0, L)
        q = np.hypot(xx - p0[0] - u * d[0], yy - p0[1] - u * d[1])
        testa = (u / max(L, 1e-3)) ** 1.5 if L > 1 else 1
        g = np.exp(-(q / w) ** 2) * testa * s["k"][i] * vv ** .7
        for j in range(3): img[y0:y1, x0:x1, j] += g * colore[j]
        img[y0:y1, x0:x1, 3] = np.maximum(img[y0:y1, x0:x1, 3], np.clip(g * 1.2, 0, .9))

def simula(P, prova=False, seme=1):
    """generatore: ad ogni fotogramma restituisce densita', temperatura e coordinate materiali (per il dettaglio fine)"""
    N = P["N"] if not prova else int(P["N"] * .62); Nz = int(N * P.get("zf", .8))
    X, Y, Z = griglia(N, Nz)
    k = N / 144.0
    f = V.Fluido(N, N, Nz)
    rng = np.random.default_rng(seme)
    grumo = V.rumore(X, Y, Z, P.get("fgr", 9.0), 3, 0, seme) * 1.6
    fino = V.rumore(X, Y, Z, P.get("ffi", 20.0), 3, 0, seme + 7) * 1.6
    # piu' cariche: ognuna si accende al suo istante t0, il campo "innesco" si trasporta col fluido
    fuel = np.zeros_like(X); inn = np.zeros_like(X)
    for (cx, cy, cz, r, t0) in P["semi"]:
        d = np.sqrt((X - cx) ** 2 + (Y - cy) ** 2 + (Z - cz) ** 2) / r
        m = np.clip((1 + P.get("lob", .55) * grumo + .25 * fino - d) * 6, 0, 1)
        inn = np.where(m > fuel, t0, inn); fuel = np.maximum(fuel, m)
    inn = V.F(V.sfuma(inn, 1)); molti = inn.max() > 0
    f.f = V.F(fuel * np.clip(.72 + .75 * grumo + .45 * fino, .10, 1.5))
    f.d = V.F(fuel)
    f.t = V.F(fuel * np.clip(1.05 + .30 * fino + .25 * grumo, .5, 1.4))
    m = [V.F(X), V.F(Y), V.F(Z)]
    turb = [V.sfuma(rng.standard_normal(X.shape).astype(np.float32), P.get("turb_s", 4) * k) for _ in range(3)]
    turb = [V.F(t / t.std()) for t in turb]
    n = P["frames"]; sp = P["sub"]; t = 0.0; dt = 1.0 / sp
    for fr in range(n):
        for s in range(sp):
            eta = np.maximum(t - inn, 0); acc = (t >= inn) if molti else 1
            S = V.F(P["S0"] * np.exp(-eta / P["tau"])) * f.f * acc if molti else float(P["S0"] * np.exp(-t / P["tau"])) * f.f
            am = float(P["turb"] * np.exp(-t / P["turb_tau"]) + P.get("turb_f", 0))
            dens = np.clip(f.d, 0, 1)
            forza = [am * k * dens * q for q in turb]
            forza[2] = forza[2] + P["sale"] * k * dens * np.clip(f.t, 0, 1.2)
            if "vento" in P: forza[1] = forza[1] + P["vento"] * k * dens
            f.passo(dt, S=S, eps=P["vort"], iter=P.get("iter", 30), attrito=P["attrito"], forza=forza)
            m = [f._adv(q, dt, 0) for q in m]
            if molti: inn = f._adv(inn, dt, 0)
            t += dt
            T = np.maximum(f.t, 0); att = np.clip((np.maximum(t - inn, 0) - P["raf_da"]) / 1.5, 0.12, 1)
            f.t = V.F(np.maximum(T - dt * (P["raf"] * T ** 2 + P["raf0"]) * att, 0))
        yield f.d, f.t, m, (X, Y, Z), inn if molti else None

def rendi_fotogramma(P, d, T, m, gr, fr, W, seme, inn):
    n = P["frames"]; q = fr / (n - 1); I = lambda c: float(np.interp(q, *P[c])) if isinstance(P[c], tuple) else P[c]
    N = d.shape[2]; k = 144.0 / N; sig = k
    largo = V.sfuma(d, 6.0 / k, 2.5)
    ix = np.nonzero(largo > .01)
    prof = largo[ix]
    mm = [c[ix] for c in m]
    # dettaglio a cavolfiore ancorato alla materia: gonfia le creste, incide i solchi
    b1 = V.rumore(*mm, P["fd"], 3, 1, seme + 40, gain=.5); b1 = np.clip((b1 - .42) * 2.4, -.3, 1.2)
    b2 = V.rumore(*mm, P["fd"] * .8, 3, 0, seme + 90) * 1.7
    morb = V.sfuma(d, P.get("sfuma", 1.6) / k, 2.5)[ix]
    th = I("eros")
    g = morb - (1 - b1) * I("incidi") - .08 * b2 - th * np.clip(1.25 - .75 * prof + 1.1 * b2, .15, 2)
    dv = np.clip(g / I("morb"), 0, 1) * I("opac")
    b3 = V.rumore(*mm, P["fd"] * 1.5, 4, 3, seme + 70, gain=.6)          # creste sottili = filamenti di fiamma
    # il guscio esterno si raffredda per primo: fuliggine sulle creste, brace nei solchi
    Tv = np.clip(T[ix] * (1 + .25 * b2) - I("fuligg") * (np.clip(1.0 - prof, 0, 1) * 1.1 + .55 * (b1 - .45) + .45 * b2 - P.get('filam', .75) * (b3 - .12)), 0, 2) * I("calore")
    if inn is not None: dv = dv * np.clip((fr - inn[ix]) * 1.0, 0, 1)
    fumo = np.clip(1.10 - Tv * 1.6, .10, 1)
    ext = np.zeros_like(d); ext[ix] = dv * (P["ext_f"] + (P["ext_s"] - P["ext_f"]) * fumo)
    Ts = V.spazza(ext, .6 * sig, V.SOLE); Ta = V.cielo(ext, .5 * sig)
    E = []
    for e in corpo_nero(Tv):
        z = np.zeros_like(d); z[ix] = e * dv * P["fuoco"] * k; E.append(z)
    giu = 4; L = []
    alb = P["albedo"]; sole = P.get("sole", (3.6, 3.2, 2.6)); cielo = P.get("cielo", (.75, .95, 1.25))
    zz = [s // giu * giu for s in d.shape]
    for i in range(3):
        e = E[i][:zz[0], :zz[1], :zz[2]].reshape(zz[0] // giu, giu, zz[1] // giu, giu, zz[2] // giu, giu).mean((1, 3, 5))
        g = V.sfuma(e, 1.2) * 1.0 + V.sfuma(e, 3.0) * 1.2
        g = zoom(g, giu, order=1)
        G = np.zeros_like(d); G[:g.shape[0], :g.shape[1], :g.shape[2]] = g[:d.shape[0], :d.shape[1], :d.shape[2]]
        L.append(V.F(alb[i] * (sole[i] * Ts ** .8 + cielo[i] * Ta) + G * P["riflesso"] * (.3 + .7 * Ta)))
    # l'inquadratura segue il baricentro: la nuvola resta al centro del fotogramma
    mg = P.get("inq", 1.0); c = N / 2; pr = ext.sum(0); tot = pr.sum() + 1e-6
    ax = np.arange(N) + .5
    ox = float((pr.sum(0) * ax).sum() / tot - c) * .9; oy = float((pr.sum(1) * ax).sum() / tot - c) * .9
    return V.rendi(ext, L, E, sig, W, W, (c + ox - c * mg, c + oy - c * mg, c + ox + c * mg, c + oy + c * mg), sub=2)

def cuoci(nome, P, prova=False, seme=3, sim=None):
    t0 = time.time()
    W = P["px"] * 2
    rng = np.random.default_rng(seme + 5)
    sc = scintille(rng, *P["scint"]) if P.get("scint") else None
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32); r = np.hypot(xx - W / 2 + .5, yy - W / 2 + .5) / (W / 2); a = np.arctan2(yy - W / 2, xx - W / 2)
    na = V.rumore(np.cos(a) * 3, np.sin(a) * 3, 0 * a + seme, 2.2, 2, 0, seme) * 2
    raggi = np.clip(na * 1.8, 0, 1) ** 1.5
    out = []
    for fr, (d, T, m, gr, inn) in enumerate(sim or simula(P, prova, seme)):
        if d is None: continue
        im = rendi_fotogramma(P, d, T, m, gr, fr, W, seme, inn)
        if fr < len(P["lampo"]):
            A, s = P["lampo"][fr]
            g = A * (np.exp(-(r / s) ** 2) + .5 * np.exp(-(r / (s * 2.0)) ** 2) * raggi + .10 * np.exp(-(r / (s * 2)) ** 2)) * np.clip((1 - r) * 5, 0, 1)
            for j, cc in enumerate((1.0, .74, .36)): im[..., j] += g * cc
        alone = im[..., :3] * np.clip(im[..., :3].max(-1, keepdims=True) - .8, 0, 3) / 3
        alone = sum(gaussian_filter(alone, (W * q, W * q, 0)) * w for q, w in ((.012, .22), (.045, .16)))
        im[..., :3] += alone * np.array([1, .72, .45])
        if sc: disegna_scintille(im, sc, (fr + .7) / P["frames"], 1.5 / P["frames"], larg=P.get("sc_l", 1.4))
        o = C.dritto(im, esp=P.get("esp", .95), tinta=P.get("tinta", .62))
        lum = o[..., :3].max(-1, keepdims=True); sat = 1 - o[..., :3].min(-1, keepdims=True) / np.maximum(lum, 1e-3)
        g = 1 + .42 * np.clip(sat * 2.2 - .35, 0, 1) * np.clip(1.25 - lum * .35, 0, 1)        # il fuoco piu' saturo, il fumo neutro
        o[..., :3] = np.clip(lum - (lum - o[..., :3]) * g, 0, 1)
        o[..., 3] *= np.clip((1 - np.maximum(np.abs(xx - W / 2 + .5), np.abs(yy - W / 2 + .5)) / (W / 2)) * 14, 0, 1)
        o[..., 3] *= np.interp(fr / (P["frames"] - 1), *P["fine"])
        out.append(C.riduci(o, P["px"]))
    print(nome, "s", round(time.time() - t0, 1), flush=True)
    return out

BASE = dict(N=160, zf=.8, frames=36, sub=3, px=192,
            semi=[(0, 0, 0, .135, 0)], S0=5.3, tau=1.0, iter=64, inq=.90, vort=.55, attrito=.12, turb=1.3, turb_tau=6, turb_f=.08, turb_s=5, sale=.06,
            raf=.050, raf0=.012, raf_da=2.0, fd=19.0, incidi=([0, .1, .3, .7, 1], [.34, .42, .38, .32, .25]), morb=([0, .4, .8, 1], [.14, .18, .35, .5]),
            fuligg=([0, .05, .14, .3, .5, 1], [.10, .42, .56, .64, .82, .9]),
            eros=([0, .4, .6, .8, 1], [.0, .0, .10, .34, .62]), opac=([0, .5, .8, 1], [1, .9, .6, .3]),
            calore=([0, .06, .12, .3, .5, 1], [1.2, .96, .93, 1.22, 1.35, .9]), ext_f=.14, ext_s=.42, fuoco=.075, riflesso=.55, albedo=(.052, .047, .045),
            lampo=[(9, .20), (5, .30), (1.6, .36)], scint=(46, 1.4, 4.2, (.25, .75)), fine=([0, .88, 1], [1, 1, 0]), w=64, fps=30)

RICETTE = {
    "explosion_a": (dict(BASE, note="palla di fuoco singola con fumo nero"), 3),
    "explosion_b": (dict(BASE, semi=[(-.05, .04, 0, .118, 0), (.17, -.15, .05, .096, 1.4), (-.18, -.13, 0, .086, 2.8), (.10, .19, .06, .092, 4.2)], inq=1.0, ext_s=.52,
                         scint=(60, 1.5, 4.4, (.3, .8)), note="scoppio multiplo: quattro cariche in successione"), 11),
    "explosion_big": (dict(BASE, N=176, frames=48, px=256, w=150, fps=30, fd=21.0,
                           semi=[(0, 0, 0, .112, 0), (.21, -.11, .05, .088, 2.0), (-.18, -.18, 0, .084, 3.4), (-.15, .20, .05, .082, 5.0), (.18, .20, 0, .078, 6.8), (.02, -.02, .20, .074, 9.0)], inq=1.0, ext_s=.50,
                           scint=(110, 1.4, 4.6, (.3, .85)), sc_l=1.8, lampo=[(10, .24), (7, .36), (3.4, .44), (1.2, .5)], note="boss e bomba: scoppi secondari a catena"), 21),
    "explosion_air": (dict(BASE, N=128, frames=24, px=128, w=44, fps=30, sub=3, semi=[(0, 0, 0, .135, 0)], S0=6.0, tau=.9, iter=48, inq=.85, raf=.12, raf0=.03, raf_da=.6, turb=1.6, turb_tau=4, fd=16.0,
                           fuligg=([0, .05, .12, .3, 1], [0, .25, .65, .95, 1]), lampo=[(12, .22), (8, .34), (3, .40), (.9, .42)],
                           scint=(54, 3.4, 6.2, (.18, .5)), sc_l=2.6, albedo=(.045, .043, .044), eros=([0, .4, .7, 1], [0, .04, .30, .70]), note="scoppio in aria, tipo contraerea"), 8),
}

def principale(nomi, prova):
    for nome in nomi:
        P, seme = RICETTE[nome]
        fr = cuoci(nome, P, prova, seme)
        cols = 6 if P["frames"] == 24 else (8 if P["frames"] == 48 else 6)
        passo = max(1, len(fr) // 16)
        C.provino(fr[::max(1, len(fr) // 12)][:12], f"{nome}.png", cella=P["px"], cols=6, fondi=("mare", "sabbia"))
        if not prova:
            f = C.foglio(fr, cols); b = C.salva(f, f"{C.EFFETTI}/{nome}.webp", 90)
            C.manifest(C.EFFETTI, {nome: dict(file=f"{nome}.webp", w=P["w"], h=P["w"], frame_px=P["px"], cols=cols, rows=f.shape[0] // P["px"], frames=P["frames"], fps=P["fps"], loop=False, blend="mix", note=P.get("note", ""))})
            print(nome, b // 1024, "KB", flush=True)

if __name__ == "__main__":
    a = [q for q in sys.argv[1:] if not q.startswith("--")]
    principale(a or list(RICETTE), "--prova" in sys.argv)
