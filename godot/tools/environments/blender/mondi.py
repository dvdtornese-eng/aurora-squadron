"""Oggetti dei MONDI INVENTATI di Aurora Squadron 2D: vulcano, mutazione, ghiacci, macchine, Luna, alieni. Tutto procedurale, nessun file esterno.

Uso:  python3 mondi.py                 rigenera tutto
      python3 mondi.py fungo palazzo   solo gli oggetti che cominciano cosi'
      python3 mondi.py foglio          foglio di contatto _foglio.png
Uscita: $SCENARI/out/mondi/   (variabile SCENARI, altrimenti ~/scenari). Misure e sole in comune.py.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import natura
from natura import Maglia, maglia_bl, mat_colore, caso, mix, nrm, rgb, masso, colore_roccia, taglia_sotto, rumore, cor_ramoso, cor_tavola, _mat, ORO, SU, BASE, CAMP
USCITA = f'{BASE}/out/mondi'; PI2 = 2 * math.pi

def mat_luce(forza=1.15):
    """superficie che fa luce: colore per vertice"""
    m, nt, p, u = _mat('luce'); e = nt.nodes.new('ShaderNodeEmission'); a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; e.inputs[1].default_value = forza
    nt.links.new(a.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], u.inputs[0]); return m

class Banco:
    """Tre maglie: M liscia, D a facce piane, G luminosa."""
    def __init__(s, nome): s.r = caso(nome); s.M, s.D, s.G = Maglia(), Maglia(), Maglia(); s.altri = []
    def giro(s, dove, c, prof, col, lati=24, onda=None, gira=0., asse=None):
        """solido di rotazione: prof = [(raggio, quota)], col = un colore o uno per punto; onda(angolo, i) moltiplica il raggio"""
        p = np.asarray(prof, float); w = np.linspace(0, PI2, lati, endpoint=False) + gira; R = p[:, 0, None] * np.ones(lati)
        if onda is not None: R = R * np.stack([onda(w, i) for i in range(len(p))])
        P = np.stack([R * np.cos(w), R * np.sin(w), p[:, 1, None] * np.ones(lati)], -1)
        if asse is not None:
            z = nrm(np.asarray(asse, float)); x = nrm(np.cross(z, [.31, .95, 0.])); y = np.cross(z, x); P = P[..., :1] * x + P[..., 1:2] * y + P[..., 2:] * z
        C = np.asarray(col, float); C = C[None, :, None, :] if C.ndim == 2 else C if C.ndim == 1 else C[None]
        dove.griglia((P + np.asarray(c, float))[None], C, None, True)
    def prisma(s, c, r, h, col, lati=6, cima=1., punta=0., gira=0., asse=None, dove=None):
        """colonna a facce piane; cima = raggio in alto, punta = altezza della punta"""
        col = np.asarray(col, float); s.giro(dove or s.D, c, [(r, 0), (r * cima, h), (r * cima * .02, h + punta)] if punta else [(r, 0), (r * cima, h), (r * cima, h), (.01, h)], [col * .8, col * 1.05, col * 1.3] if punta else [col * .7, col, col * 1.18, col * 1.18], lati, None, gira, asse)
    def scatola(s, c, dim, col, gira=0., dove=None, sopra=1.2, piega=(0., 0.)):
        """parallelepipedo: c = centro della base; piega = inclinazione lungo x e y (radianti)"""
        x, y, z = np.asarray(dim, float) / [2, 2, 1]; Q = np.array([[-x, -y], [x, -y], [x, y], [-x, y]]); a, b = math.cos(gira), math.sin(gira); P = []
        for q, h in ((1, 0), (1, z), (1, z), (0, z)):
            u = Q * q; e = np.full(4, h) + u[:, 0] * math.tan(piega[0]) + u[:, 1] * math.tan(piega[1]); P.append(np.stack([u[:, 0] * a - u[:, 1] * b, u[:, 0] * b + u[:, 1] * a, e], -1))
        col = np.asarray(col, float); (dove or s.D).griglia((np.stack(P) + np.asarray(c, float))[None], np.stack([col * .7, col, col * sopra, col * sopra])[None, :, None, :], None, True)
    def masso(s, c, dim, tav, n=52, muschio=0., m=None, **k):
        V, F, cav = masso(s.r, c, dim, n, **k); C, N = colore_roccia(V, F, cav, s.r, tav, muschio); F = taglia_sotto(V, F, -.12); s.altri.append((V, F, C, m)); return V, F, C
    def tubo(s, P, R, C, lati=10, dove=None):
        C = np.asarray(C, float); (dove or s.M).tubo(P, np.broadcast_to(R, len(P)), np.broadcast_to(C, (len(P), 3)), lati)
    def curva(s, punti, n=40):
        from scipy.interpolate import CubicSpline
        p = np.asarray(punti, float); return CubicSpline(np.linspace(0, 1, len(p)), p, axis=0)(np.linspace(0, 1, n))
    def fine(s, liscio=(.7, .3, 5., .16, .15), duro=(.85, .2, 4., .2, .1), luce=1.15):
        o = []; a = mat_colore(*liscio); b = mat_colore(*duro)
        if s.M.v: o.append(s.M.oggetto('liscio', a))
        if s.D.v: V, F, C, N = s.D.dati(); o.append(maglia_bl('duro', V, F, C, b, None, False))
        if s.G.v: V, F, C, N = s.G.dati(); g = mat_luce(luce); o.append(maglia_bl('luce', V, F, C, g, None, True)); o[-1].visible_shadow = False
        for V, F, C, m in s.altri: o.append(maglia_bl('masso', V, F, C, m or b))
        return o

# --------------------------------------------------------------- vulcano
BASALTO = dict(c=rgb(.050, .049, .054), ch=rgb(.105, .100, .104), sc=rgb(.016, .015, .018))
def colonne(nome, n, R, h):
    """colonne di basalto a sei lati, alte a gradoni"""
    b = Banco(nome); p = .62
    for i in range(-9, 10):
        for j in range(-9, 10):
            x, y = (i + j * .5) * p * 1.74, j * p * 1.51; d = math.hypot(x, y * 1.25) / R + b.r.normal(0, .10)
            if d < 1: k = b.r.uniform(.85, 1.25); b.prisma((x, y, 0), p * .98, max(.3, h * (1 - max(d, 0) ** 1.6) + round(b.r.normal(0, .5) * 2) / 2), rgb(.060, .058, .064) * k, 6, gira=PI2 / 12)
    for i in range(n): a = b.r.uniform(0, PI2); b.prisma((math.cos(a) * R * 1.15, math.sin(a) * R, .3), .5, b.r.uniform(1, 2), rgb(.05, .049, .053), 6, asse=(math.cos(a), math.sin(a), .25))
    return b.fine(duro=(.75, .3, 3., .22, .1))
def bomba(nome, massi):
    """masso scagliato dal vulcano: crosta nera e crepe ancora accese"""
    b = Banco(nome)
    for x, y, d in massi:
        st = b.r.bit_generator.state; b.masso((x, y, 0), (d, d * .86, d * .74), BASALTO, 72, crepe=.30, ruvido=.06); b.r.bit_generator.state = st
        V, F, k = masso(b.r, (x, y, 0), (d * .93, d * .80, d * .69), 40, crepe=0, ruvido=.0); q = np.clip(.5 + rumore(V, 1.1, 3, 5), 0, 1)[:, None]; b.G.v.append(V); b.G.f.append(taglia_sotto(V, F, -.1) + b.G.k); b.G.c.append(mix(rgb(.9, .10, .01), rgb(1., .50, .08), q)); b.G.n.append(np.zeros_like(V)); b.G.k += len(V)
    return b.fine()
def fumarola(nome):
    b = Banco(nome); on = lambda w, i: 1 + .10 * np.sin(5 * w + i) + .07 * np.sin(11 * w + 2 * i)
    b.giro(b.M, (0, 0, 0), [(4.6, 0), (3.6, .7), (2.5, 1.9), (1.6, 3.0), (1.15, 3.2), (.85, 2.7), (.7, 1.4)], [rgb(.06, .058, .06), rgb(.075, .07, .07), rgb(.12, .10, .075), rgb(.34, .27, .10), rgb(.42, .32, .09), rgb(.30, .08, .02), rgb(.2, .03, .01)], 40, on)
    b.giro(b.G, (0, 0, 1.6), [(.95, 0), (.01, .1)], rgb(1., .36, .05), 20); return b.fine(liscio=(.95, .1, 3., .3, .5))

# --------------------------------------------------------------- cristalli
TAV = dict(ossidiana=(rgb(.022, .020, .030), rgb(.075, .070, .095), None), tossico=(rgb(.06, .26, .05), rgb(.42, .95, .22), rgb(.30, 1., .16)), alieno=(rgb(.10, .03, .26), rgb(.55, .24, .95), rgb(.62, .22, 1.)),
           ghiaccio=(rgb(.20, .44, .60), rgb(.72, .88, .96), None), ciano=(rgb(.02, .15, .26), rgb(.20, .75, .95), rgb(.12, .85, 1.)))
def cristalli(nome, tav, n, R, h, larg=.62):
    b = Banco(nome); a0, a1, lum = TAV[tav]
    for i in range(n):
        q = (i + .3) / n; a = i * ORO + b.r.normal(0, .3); d = R * math.sqrt(q) * .72; H = h * (1.15 - .75 * q) * b.r.uniform(.75, 1.2); r = larg * (1.2 - .6 * q) * b.r.uniform(.8, 1.25); asse = (math.cos(a) * (.10 + .75 * q), math.sin(a) * (.10 + .75 * q), 1.)
        c = mix(a0, a1, b.r.uniform(.25, .8)); b.prisma((math.cos(a) * d, math.sin(a) * d, -.3), r, H * .78, c, 6, .86, H * .22, b.r.uniform(0, 1), asse, b.G if lum is not None and i % 3 == 1 else None)
    for i in range(n): a = b.r.uniform(0, PI2); d = R * b.r.uniform(.8, 1.2); b.prisma((math.cos(a) * d, math.sin(a) * d, 0), .22, .7, mix(a0, a1, .4), 5, .5, .3, 0, (math.cos(a), math.sin(a), .8))
    return b.fine(duro=(.18, .75, 2., .10, 0.), luce=.9)

# --------------------------------------------------------------- mutazione
CARNE = rgb(.30, .075, .13)
def fungo(nome, funghi, cap, sotto, macchie):
    """funghi giganti: cappello a cupola con macchie luminose; funghi = [(x, y, raggio, altezza)]"""
    b = Banco(nome)
    for x, y, R, h in funghi:
        inc = b.r.normal(0, .10, 2) * h; P = b.curva([(x, y, 0), (x + inc[0] * .4, y + inc[1] * .4, h * .5), (x + inc[0], y + inc[1], h)], 14); b.tubo(P, np.linspace(R * .26, R * .17, 14), mix(rgb(.34, .31, .24), sotto, .3), 14)
        f = b.r.uniform(0, 6); on = lambda w, i, f=f: 1 + .035 * np.sin(6 * w + f) + .02 * np.sin(13 * w + 2 * f); c = np.array([x + inc[0], y + inc[1], h - R * .12])
        t = np.linspace(0, 1, 12); prof = np.stack([R * np.cos(t * math.pi / 2) ** .8, R * .52 * np.sin(t * math.pi / 2)], 1); prof[-1, 0] = .01
        b.giro(b.M, c, np.concatenate([[(R * .55, .02), (R * .93, -.10 * R)], prof]), np.concatenate([[sotto * .5, sotto], np.stack([mix(cap * .55, cap * 1.25, u ** .7) for u in t])]), 40, on)
        for i in range(int(7 + R * 2.4)):
            q = math.sqrt((i + .5) / (7 + R * 2.4)) * .86; a = i * ORO + f; e = math.acos(min(q ** (1 / .8), 1)); p = c + np.array([math.cos(a) * R * q, math.sin(a) * R * q, R * .52 * math.sin(e)]); s_ = R * b.r.uniform(.055, .13); b.G.sfera(p, (s_, s_, s_ * .6), macchie * b.r.uniform(.75, 1.), 8)
    return b.fine(liscio=(.42, .45, 2.5, .14, .2), luce=.95)
def tentacolo(nome, giro, L, R, pelle, ventosa, n=1):
    b = Banco(nome)
    for k in range(n):
        a0 = b.r.uniform(0, PI2) + k * PI2 / n; t = np.linspace(0, 1, 60); a = a0 + giro * t ** 1.5 * (1 if k % 2 else -1); passo = L / 59 * (1 - .45 * t); r = R * (1 - t) ** .8 * b.r.uniform(.8, 1) + .10
        x = np.cumsum(np.cos(a) * passo) + math.cos(a0) * .4; y = np.cumsum(np.sin(a) * passo) + math.sin(a0) * .4; z = -.4 + 4.2 * R * np.sin(np.clip(t * 1.25, 0, 1) * math.pi) ** .9 + .5 * r
        P = np.stack([x, y, z], -1); q = .5 + .5 * np.sin(t * 90); b.tubo(P, r * (1 + .05 * np.sin(t * 90)), mix(pelle * .55, pelle * 1.3, (q * .5 + .5 * t)[:, None]), 18)
        lat = np.stack([-np.sin(a), np.cos(a), 0 * a], -1) * (1 if k % 2 else -1)
        for i in range(5, 57, 3): s_ = r[i] * .34; b.G.sfera(P[i] + lat[i] * r[i] * .80 + SU * r[i] * .55, (s_, s_, s_), ventosa * (.65 + .35 * t[i]), 8)
    if n > 1: b.giro(b.M, (0, 0, -.2), [(R * 3.1, 0), (R * 2.5, R * .9), (R * 1.4, R * 1.5), (.01, R * 1.6)], [pelle * .4, pelle * .7, pelle, pelle * 1.1], 30, lambda w, i: 1 + .12 * np.sin(5 * w))
    return b.fine(liscio=(.30, .6, 3., .18, .1), luce=.8)
def bulbi(nome, n, R, pelle, dentro):
    """grappolo di uova o pustole: buccia scura, cuore acceso in cima"""
    b = Banco(nome)
    for i in range(n):
        q = i / n; a = i * ORO; d = R * math.sqrt(q); r = R * (.46 - .28 * q) * b.r.uniform(.8, 1.2); c = np.array([math.cos(a) * d, math.sin(a) * d, r * .55]); f = b.r.uniform(0, 6); t = np.linspace(.0, 1, 10)
        prof = np.stack([r * np.sin(math.pi * (.62 - .50 * t)), r * 1.15 * -np.cos(math.pi * (.62 + .30 * t)) - r * .3], 1); b.giro(b.M, c, prof, np.stack([mix(pelle * .5, pelle * 1.5, u) for u in t]), 26, lambda w, i, f=f: 1 + .07 * np.sin(6 * w + f)); b.G.sfera(c + SU * r * .42, (r * .50, r * .50, r * .42), dentro * b.r.uniform(.7, 1.), 14)
    for i in range(n * 2): a = b.r.uniform(0, PI2); P = b.curva([(math.cos(a) * R * .4, math.sin(a) * R * .4, .4), (math.cos(a + .3) * R, math.sin(a + .3) * R, .35), (math.cos(a + .1) * R * 1.55, math.sin(a + .1) * R * 1.55, -.05)], 14); b.tubo(P, np.linspace(R * .075, .05, 14), pelle * .8, 7)
    return b.fine(liscio=(.32, .55, 3., .2, .15), luce=.85)
def rovo(nome, n, L, R, col, spina):
    """radici mutate ad arco, coperte di spine"""
    b = Banco(nome)
    for i in range(n):
        a = i * ORO + b.r.normal(0, .3); d = np.array([math.cos(a), math.sin(a), 0]); q = np.array([-d[1], d[0], 0]) * b.r.uniform(-.5, .5) * L; c = b.r.normal(0, L * .12, 3) * [1, 1, 0]; l = L * b.r.uniform(.6, 1.)
        P = b.curva([c - d * l * .5 - SU * .3, c - d * l * .25 + q * .4 + SU * l * .22, c + q * .6 + SU * l * .33, c + d * l * .3 + q * .2 + SU * l * .18, c + d * l * .55 - SU * .3], 50); r = R * (.55 + .45 * np.sin(np.linspace(0, math.pi, 50))); b.tubo(P, r, mix(col * .6, col * 1.3, (.5 + .5 * np.sin(np.linspace(0, 40, 50)))[:, None]), 10)
        for j in range(4, 47, 3): w = b.r.uniform(0, PI2); v = nrm(q / L * math.cos(w) + d * math.sin(w) * .7 + SU * .8); b.prisma(P[j], r[j] * .42, r[j] * 1.1, spina, 5, .3, r[j] * 1.6, 0, v)
    return b.fine(liscio=(.6, .3, 4., .3, .3))
def corallone(nome, r, colori, tavola):
    b = Banco(nome)
    for i, c in enumerate(colori): a = i * ORO; d = r * .62 * math.sqrt(i / max(len(colori), 1)); (cor_tavola if tavola else cor_ramoso)(b.M, b.r, np.array([math.cos(a) * d, math.sin(a) * d, 0]), r * (.75 if i else 1), c, r * .35)
    return b.fine(liscio=(.55, .35, 3., .15, .15))

# --------------------------------------------------------------- macchine
RUGG, ACC, SCURO, GIALLO, ROSSO = rgb(.215, .085, .035), rgb(.150, .160, .175), rgb(.035, .036, .040), rgb(.52, .33, .045), rgb(.38, .055, .035)
def ruota(b, c, R, spess, denti, col, asse=None, dove=None):
    n = denti * 4; on = lambda w, i: np.where((np.round((w % PI2) / PI2 * n) % 4) < 2, 1.0, .84) if i in (1, 2, 3) else np.ones_like(w)
    b.giro(dove or b.D, c, [(R * .52, 0), (R, 0), (R, spess), (R, spess), (R * .52, spess), (R * .52, 0)], [col * .5, col * .7, col, col * 1.2, col * 1.15, col * .3], n, on, .001, asse)
    for i in range(3):
        a = i * math.pi / 3
        if asse is None: b.scatola(np.asarray(c, float) + [0, 0, spess * .3], (R * 1.1, R * .16, spess * .4), col * .9, a)
def rottami(nome, n, R, h):
    """catasta di ferraglia: travi, lamiere, tubi, ingranaggi"""
    b = Banco(nome); T = [RUGG, RUGG * .6, ACC, ACC * .6, SCURO * 1.6, RUGG * 1.3, GIALLO * .7, ROSSO * .7]
    b.giro(b.D, (0, 0, 0), [(R, 0), (R * .8, h * .22), (R * .5, h * .5), (.01, h * .62)], RUGG * .35, 18, lambda w, i: 1 + .16 * np.sin(3 * w + i) + .08 * np.sin(7 * w))
    for i in range(n):
        q = math.sqrt(b.r.uniform(0, 1)); a = b.r.uniform(0, PI2); c = np.array([math.cos(a) * R * q, math.sin(a) * R * q, h * (1 - q) * .7]); col = T[int(b.r.integers(len(T)))] * b.r.uniform(.7, 1.2); k = b.r.random(); g = b.r.uniform(0, PI2); p = b.r.normal(0, .28, 2)
        if k < .40: b.scatola(c, (b.r.uniform(1.5, 4.5), b.r.uniform(.25, .6), b.r.uniform(.25, .5)), col, g, piega=p)
        elif k < .66: b.scatola(c, (b.r.uniform(1.2, 3.2), b.r.uniform(1., 2.4), .12), col, g, piega=p)
        elif k < .80: b.scatola(c, (b.r.uniform(1., 2.2), b.r.uniform(.9, 1.6), b.r.uniform(.6, 1.3)), col, g, piega=p * .5)
        elif k < .93: d = np.array([math.cos(g), math.sin(g), p[0]]); b.tubo([c - d * 1.4, c, c + d * 1.4], .24, col, 9)
        else: ruota(b, c, b.r.uniform(.8, 1.5), .3, 9, col, (p[0], p[1], 1.))
    return b.fine(duro=(.6, .4, 6., .35, .1))
def ingranaggio(nome, R, denti):
    b = Banco(nome); ruota(b, (0, 0, -.2), R, R * .20, denti, RUGG * 1.1, (.10, .16, 1.)); b.giro(b.D, (0, 0, .1), [(R * .26, 0), (R * .26, R * .26), (.01, R * .26)], ACC * .8, 20, None, 0, (.10, .16, 1.))
    for i in range(5): a = i * PI2 / 5; d = np.array([math.cos(a), math.sin(a), 0]); b.scatola(d * R * .4 + SU * (.1 - .0 * i), (R * .40, R * .13, R * .13), RUGG * .8, a, piega=(-.1 * math.cos(a) - .16 * math.sin(a), 0))
    return b.fine(duro=(.6, .4, 5., .35, .1))
def palazzo(nome, w, l, h, passo=1.5, giu=.35, gira=0., col=rgb(.235, .225, .205), tetto=rgb(.16, .155, .145)):
    """palazzo sventrato: muri a pezzi, solaio a triangoli storti (i buchi hanno il bordo rotto, mai a quadretti), macerie dentro e ai piedi"""
    b = Banco(nome); ca, sa = math.cos(gira), math.sin(gira); G = lambda x, y, z: (x * ca - y * sa, x * sa + y * ca, z); nx, ny = max(4, round(w / passo)), max(4, round(l / passo)); px, py = w / nx, l / ny; angolo = b.r.uniform(-1, 1, 2)
    nodi = np.stack(np.meshgrid(np.arange(nx + 1) * px - w / 2, np.arange(ny + 1) * py - l / 2, indexing='ij'), -1); j_ = b.r.uniform(-.30, .30, nodi.shape) * [px, py]; j_[[0, -1], :, 0] = 0; j_[:, [0, -1], 1] = 0; nodi = nodi + j_
    fasi = b.r.uniform(0, PI2, 6); onda = lambda x, y: (math.sin(x * .55 + fasi[0]) * math.sin(y * .47 + fasi[1]) + .6 * math.sin((x + y) * .31 + fasi[2]) + .35 * math.sin((x - y) * 1.1 + fasi[3])) * .32
    danno = lambda x, y: (x / w * 2 * np.sign(angolo[0]) + y / l * 2 * np.sign(angolo[1])) * .5 + onda(x, y); piani = max(1, round(h / 3.4)); alti = np.zeros((nx, ny))
    def lastra(tre, z, c):
        q = np.asarray(tre); cen = q.mean(0); anelli = [np.c_[q, np.zeros(3)], np.c_[q, np.full(3, z)], np.c_[q, np.full(3, z)], np.c_[np.tile(cen, (3, 1)), np.full(3, z)]]
        P = np.stack([np.array([G(*v) for v in a]) for a in anelli]); b.D.griglia(P[None], np.stack([c * .7, c, c, c])[None, :, None, :], None, True)
    for i in range(nx):
        for j in range(ny):
            v = [nodi[i, j], nodi[i + 1, j], nodi[i + 1, j + 1], nodi[i, j + 1]]; tagli = ((0, 1, 2), (0, 2, 3)) if b.r.random() < .5 else ((0, 1, 3), (1, 2, 3)); quote = []
            for t in tagli:
                x, y = np.mean([v[k] for k in t], 0); k = int(np.clip(round(piani * (1 - max(danno(x, y) - (1 - 2 * giu), 0) * 2.2)), 0, piani)); quote.append(k)
                sporco = 1 + .09 * onda(x * 2.3 + 7, y * 2.1)
                if k: lastra([v[m] for m in t], k * h / piani, tetto * sporco * (1 if k == piani else .62))
                else: lastra([v[m] for m in t], .3, tetto * .4 * sporco)
            alti[i, j] = min(quote); x, y = np.mean(v, 0)
            if min(quote) < piani:
                for _ in range(b.r.integers(1, 4)): d = b.r.uniform(.25, .9); b.scatola(G(x + b.r.normal(0, .5), y + b.r.normal(0, .5), min(quote) * h / piani), (d, d * b.r.uniform(.3, 1), d * .5), col * b.r.uniform(.45, .95), b.r.uniform(0, 3), piega=b.r.normal(0, .5, 2))
    k_at = lambda x, y: alti[min(nx - 1, max(0, int((x + w / 2) / px))), min(ny - 1, max(0, int((y + l / 2) / py)))]
    for lato, lungo, n in (((0, -1), w, nx), ((0, 1), w, nx), ((-1, 0), l, ny), ((1, 0), l, ny)):
        passi = np.linspace(-lungo / 2, lungo / 2, n + 1)
        for a0, a1 in zip(passi[:-1], passi[1:]):
            m = (a0 + a1) / 2; x = m if lato[0] == 0 else lato[0] * (w / 2 - .15); y = m if lato[1] == 0 else lato[1] * (l / 2 - .15); k = k_at(x, y)
            if b.r.random() < .9: H = max(k * h / piani + (.8 if k == piani else b.r.uniform(-.5, 2.6)), b.r.uniform(.6, 2.4)); b.scatola(G(x, y, 0), (a1 - a0, .30, H) if lato[0] == 0 else (.30, a1 - a0, H), col * b.r.uniform(.9, 1.08), gira, sopra=1.35)
    for i in range(int(w * l / 40) + 2):
        x, y = b.r.uniform(-.38, .38) * w, b.r.uniform(-.38, .38) * l
        if k_at(x, y) == piani: b.scatola(G(x, y, h), (b.r.uniform(1, 2.2), b.r.uniform(1, 1.8), b.r.uniform(.5, 1.3)), ACC * b.r.uniform(.7, 1.3), gira + b.r.normal(0, .1))
    for i in range(int((w + l) * 2.2)):
        a = b.r.uniform(0, PI2); x, y = math.cos(a) * (w / 2 + b.r.uniform(-1.5, 2.2)), math.sin(a) * (l / 2 + b.r.uniform(-1.5, 2.2)); s_ = b.r.uniform(.4, 1.5); b.scatola(G(np.clip(x, -w / 2 - 2, w / 2 + 2), np.clip(y, -l / 2 - 2, l / 2 + 2), -.1), (s_, s_ * b.r.uniform(.5, 1), s_ * .5), col * b.r.uniform(.6, 1.1), b.r.uniform(0, 3), piega=b.r.normal(0, .25, 2))
    return b.fine(duro=(.92, .1, 1.6, .22, .1))
def automobile(nome, col, gira):
    b = Banco(nome); c, s_ = math.cos(gira), math.sin(gira); G = lambda x, y, z: (x * c - y * s_, x * s_ + y * c, z); b.scatola(G(0, 0, .3), (4.4, 1.9, .75), col, gira); b.scatola(G(-.25, 0, 1.0), (2.2, 1.65, .62), SCURO, gira); b.scatola(G(-.25, 0, 1.62), (1.7, 1.5, .08), col * 1.1, gira)
    for x in (-1.4, 1.4):
        for y in (-.95, .95): b.prisma(G(x, y - .12, .4), .42, .24, SCURO * .6, 10, asse=(-s_, c, 0.))
    return b.fine(duro=(.6, .4, 5., .4, .1))
def ciminiera(nome, R, h):
    b = Banco(nome); z = np.linspace(0, h, 9); r = R * (1 - .32 * z / h); C = [ROSSO if i % 2 else rgb(.42, .40, .36) for i in range(9)]
    for i in range(8): b.giro(b.M, (0, 0, 0), [(r[i], z[i]), (r[i + 1], z[i + 1])], C[i] * .9, 28)
    b.giro(b.M, (0, 0, 0), [(r[-1], h), (r[-1] * .74, h), (r[-1] * .70, h - 5)], [rgb(.22, .21, .19), rgb(.12, .11, .10), SCURO * .3], 28)
    for i in range(12): a = i * PI2 / 12; b.scatola((math.cos(a) * R * 1.05, math.sin(a) * R * 1.05, 0), (R * .5, .4, 1.6), rgb(.20, .19, .17), a)
    return b.fine(liscio=(.85, .15, 2., .25, .1))
def server(nome, w, l, h, luce, gira=0.):
    """torre del nucleo: lamiera scura, canali di luce sul tetto e ai bordi"""
    b = Banco(nome); g = gira; c, s_ = math.cos(g), math.sin(g); G = lambda x, y, z: (x * c - y * s_, x * s_ + y * c, z); b.scatola(G(0, 0, 0), (w + 1.2, l + 1.2, .8), SCURO * 1.5, g); b.scatola(G(0, 0, .8), (w, l, h), rgb(.055, .062, .075), g, sopra=1.6)
    for i in range(int(w // 1.6)):
        x = -w / 2 + 1.1 + i * 1.6
        for y in np.arange(-l / 2 + .9, l / 2 - .8, 1.9):
            k = b.r.random(); b.scatola(G(x, y, h + .8), (1.0, 1.4, .18 + .5 * (k > .7)), rgb(.085, .095, .115) * b.r.uniform(.7, 1.4), g)
            if k < .34: b.scatola(G(x, y, h + 1.0), (.26, 1.0, .06), luce * b.r.uniform(.6, 1.), g, b.G, 1.)
    for u, v, a, e in ((0, l / 2, w, .16), (0, -l / 2, w, .16), (w / 2, 0, .16, l), (-w / 2, 0, .16, l)): b.scatola(G(u, v, h + .72), (a, e, .14), luce, g, b.G, 1.)
    return b.fine(duro=(.42, .55, 4., .15, .05), luce=.9)
def nucleo(nome, R, luce, h=3.):
    """reattore: anelli concentrici, raggi, cuore acceso"""
    b = Banco(nome); T = rgb(.075, .082, .098)
    for r0, r1, z in ((1., .80, .9), (.72, .52, 1.8), (.44, .26, h)): b.giro(b.D, (0, 0, 0), [(R * r0, 0), (R * r0, z), (R * r0, z), (R * r1, z), (R * r1, 0)], [T * .5, T, T * 1.7, T * 1.5, T * .4], 40)
    b.giro(b.G, (0, 0, .3), [(R * .82, 0), (R * .70, .02)], luce * .7, 40); b.giro(b.G, (0, 0, 1.2), [(R * .53, 0), (R * .43, .02)], luce * .85, 40); b.G.sfera((0, 0, h * .7), (R * .25, R * .25, R * .22), mix(luce, rgb(1, 1, 1), .45), 20)
    for i in range(12): a = i * PI2 / 12; b.scatola((math.cos(a) * R * .76, math.sin(a) * R * .76, 0), (R * .46, R * .07, 2.2), T * 1.3, a)
    for i in range(6): a = i * PI2 / 6 + .26; b.prisma((math.cos(a) * R * 1.06, math.sin(a) * R * 1.06, 0), R * .10, 2.6, T * 1.5, 8); b.G.sfera((math.cos(a) * R * 1.06, math.sin(a) * R * 1.06, 2.7), (R * .05,) * 3, luce, 8)
    return b.fine(duro=(.42, .55, 4., .15, .05), luce=.95)
def traliccio(nome, L, w, gira, col=ACC):
    """traliccio abbattuto"""
    b = Banco(nome); d = np.array([math.cos(gira), math.sin(gira), 0]); q = np.array([-d[1], d[0], 0]); n = int(L / w); V = lambda t, a, z: d * (t - .5) * L + q * a * w * .5 * (1 - .65 * t) + SU * (.2 + z * w * (1 - .65 * t))
    for a, z in ((1, 0), (-1, 0), (1, 1), (-1, 1)): b.tubo([V(t, a, z) for t in (0, .5, 1)], .13, col, 5)
    for i in range(n):
        t, u = i / n, (i + 1) / n
        for x, y in (((1, 0), (-1, 0)), ((1, 1), (-1, 1)), ((1, 0), (1, 1)), ((-1, 0), (-1, 1))): b.tubo([V(t, *x), (V(t, *x) + V(u, *y)) / 2, V(u, *y)], .07, col * 1.2, 4)
    for t in (.62, .80): b.tubo([V(t, -5, .5), V(t, 0, .5), V(t, 5, .5)], .13, col, 5)
    return b.fine(liscio=(.6, .4, 4., .35, .1))
def torre_macchina(nome, luce):
    """antenna del capitolo Machines: base larga, stelo, disco con occhio acceso"""
    b = Banco(nome); T = rgb(.085, .090, .105)
    for i in range(3): a = i * PI2 / 3 + .4; b.scatola((math.cos(a) * 2.6, math.sin(a) * 2.6, 0), (3.6, 1.0, 1.2), T, a); b.prisma((math.cos(a) * 4.2, math.sin(a) * 4.2, 0), .8, 1.6, T * 1.4, 8)
    b.prisma((0, 0, 0), 1.6, 9., T * .9, 12, .55); b.giro(b.D, (0, 0, 9.), [(1.0, 0), (2.7, .5), (2.7, .8), (1.7, 1.1), (1.7, .9)], [T * .5, T, T * 1.6, T * 1.4, T * .3], 28); b.giro(b.G, (0, 0, 9.85), [(1.65, 0), (.9, .05)], luce * .8, 28); b.G.sfera((0, 0, 9.8), (.75, .75, .5), mix(luce, rgb(1, 1, 1), .5), 12)
    return b.fine(duro=(.45, .5, 4., .18, .05))

# --------------------------------------------------------------- basi: ghiacci e Luna
BIANCO = rgb(.50, .51, .52)
def cupola(nome, R, neve, luce=rgb(1., .72, .30)):
    """base abitata: cupola a spicchi, corridoi, moduli"""
    b = Banco(nome); t = np.linspace(0, 1, 8); b.giro(b.D, (0, 0, .6), np.stack([R * np.cos(t * math.pi / 2) + .01, R * .72 * np.sin(t * math.pi / 2)], 1), BIANCO, 16); b.giro(b.D, (0, 0, 0), [(R * 1.12, 0), (R * 1.12, .7), (R, .75)], ACC * 1.3, 32)
    for i in range(8): a = i * PI2 / 8 + .196; u = np.linspace(.05, .97, 10); b.tubo(np.stack([np.cos(u * math.pi / 2) * R * 1.015 * math.cos(a), np.cos(u * math.pi / 2) * R * 1.015 * math.sin(a), .6 + R * .735 * np.sin(u * math.pi / 2)], -1), .10, ACC * .9, 5)
    for i in range(3):
        a = .5 + i * 2.2; d = np.array([math.cos(a), math.sin(a), 0]); b.scatola(d * R * 1.35, (R * .7, 1.5, 1.3), ACC * 1.8, a); c = d * R * 2.05; b.scatola(c, (R * .95, R * .62, 1.9), BIANCO * .92, a); b.scatola(c + SU * 1.9, (R * .5, R * .16, .10), luce, a, b.G, 1.)
        if i == 1: b.prisma(c + SU * 1.9, .9, .5, ROSSO, 12)
    b.G.sfera((0, 0, .6 + R * .73), (.35, .35, .35), rgb(1., .2, .1), 8)
    return b.fine(duro=(.5, .4, 1.5, .10, .02))
def lander(nome):
    b = Banco(nome); O = rgb(.62, .36, .07); b.prisma((0, 0, 1.4), 2.3, 1.7, O, 8, 1., gira=.39); b.prisma((0, 0, 3.1), 1.5, 1.5, BIANCO, 8, .7, gira=.39); b.scatola((.9, .6, 3.2), (1.1, .9, 1.3), BIANCO * .8, .5); b.giro(b.D, (-.7, .7, 4.6), [(.1, 0), (.8, .35), (.75, .37), (.1, .06)], BIANCO, 16)
    for i in range(4): a = i * PI2 / 4 + .78; d = np.array([math.cos(a), math.sin(a), 0]); b.tubo([d * 2.1 + SU * 2.8, d * 3.3 + SU * 1.5, d * 4.3 + SU * .2], .13, ACC * 1.4, 6); b.tubo([d * 2.0 + SU * 1.5, d * 3.1 + SU * .9, d * 4.3 + SU * .25], .09, ACC, 6); b.prisma(d * 4.3, .62, .16, O * .8, 12)
    return b.fine(duro=(.4, .6, 5., .22, .1))
def pannelli(nome, gira):
    b = Banco(nome); c, s_ = math.cos(gira), math.sin(gira); G = lambda x, y, z: (x * c - y * s_, x * s_ + y * c, z); b.prisma((0, 0, 0), .8, 2., BIANCO * .8, 8)
    for sg in (-1, 1):
        b.tubo([G(0, 0, 1.9), G(sg * 2, 0, 1.9), G(sg * 9, 0, 1.9)], .12, ACC, 6)
        for i in range(3): x = sg * (2.4 + i * 2.7); b.scatola(G(x, 0, 1.9), (2.5, 4.6, .12), rgb(.028, .055, .16), gira); [b.scatola(G(x, y, 2.02), (2.4, .07, .03), ACC * 1.5, gira) for y in np.arange(-2., 2.1, .8)]
    return b.fine(duro=(.25, .7, 3., .12, 0.))
def parabola(nome, R, asse):
    b = Banco(nome); T = np.linspace(0, 1, 9); b.prisma((0, 0, 0), R * .34, R * .5, BIANCO * .7, 10, .7); c = np.array([0, 0, R * .55]); a = nrm(np.array(asse, float)); b.giro(b.M, c, np.stack([R * T + .01, R * .34 * T ** 2], 1), np.stack([mix(BIANCO * .75, BIANCO * 1.1, u) for u in T]), 36, None, 0, a); f = c + a * R * .75; b.prisma(f, R * .08, .4, ACC, 8)
    x = nrm(np.cross(a, [.3, .9, .1])); y = np.cross(a, x)
    for i in range(3): w = i * PI2 / 3; b.tubo([c + (x * math.cos(w) + y * math.sin(w)) * R * .95 + a * R * .3, (c + f) / 2 + (x * math.cos(w) + y * math.sin(w)) * R * .55 + a * R * .16, f], .07, ACC, 5)
    return b.fine(liscio=(.5, .4, 2., .08, 0.))
LUNA = dict(c=rgb(.155, .155, .158), ch=rgb(.290, .288, .285), sc=rgb(.045, .045, .048)); GHIACCIO = dict(c=rgb(.36, .55, .66), ch=rgb(.72, .82, .87), sc=rgb(.08, .24, .36))
def massi(nome, pietre, tav, **k):
    b = Banco(nome)
    for x, y, d, e, h in pietre: b.masso((x, y, 0), (d, e, h), tav, 70 if d > 3 else 44, **k)
    return b.fine(duro=(.30, .6, 1.5, .08, .2) if tav is GHIACCIO else (.95, .08, 4., .2, .35))

# --------------------------------------------------------------- alieni
VIOLA, TEAL = rgb(.115, .040, .150), rgb(.03, .16, .17)
def corno(nome, pezzi, col, luce):
    """guglie ricurve, coste ad anello, solco acceso; pezzi = [(x, y, altezza, raggio, verso, piega)]"""
    b = Banco(nome)
    for x, y, h, R, v, piega in pezzi:
        d = np.array([math.cos(v), math.sin(v), 0]); q = np.array([-d[1], d[0], 0]); c = np.array([x, y, 0]); P = b.curva([c - SU * .4, c + d * piega * .18 + SU * h * .42, c + d * piega * .55 + SU * h * .78, c + d * piega + SU * h], 60); t = np.linspace(0, 1, 60); k = .5 + .5 * np.sin(t * 60)
        b.tubo(P, R * (1 - t) ** .75 * (1 + .10 * k) + .04, mix(col * .5, col * 1.9, (k * .55 + t * .45)[:, None]), 16); r = R * (1 - t) ** .75
        for sg in (1, -1): b.tubo(P[3:52] + (q * sg * .72 + SU * .55)[None] * r[3:52, None], np.maximum(r[3:52] * .12, .03), luce * (.55 + .45 * t[3:52, None]), 6, b.G)
    return b.fine(liscio=(.28, .65, 2.5, .15, .1), luce=.95)
def alveare(nome, R, col, luce):
    """cupola viva con celle esagonali accese"""
    b = Banco(nome); t = np.linspace(0, 1, 12); prof = np.stack([R * np.cos(t * math.pi / 2) ** .7 + .01, R * .62 * np.sin(t * math.pi / 2)], 1); b.giro(b.M, (0, 0, 0), prof, np.stack([mix(col * .5, col * 1.4, u) for u in t]), 48, lambda w, i: 1 + .04 * np.sin(7 * w + i * .8))
    n = 46
    for i in range(n):
        q = math.sqrt((i + .5) / n) * .93; a = i * ORO; e = math.acos(min(q ** (1 / .7), 1)); p = np.array([math.cos(a) * R * q, math.sin(a) * R * q, R * .62 * math.sin(e)]); v = nrm(p * [1, 1, 1.7]); r = R * .066 * b.r.uniform(.8, 1.2); b.prisma(p - v * .1, r * 1.35, .28, col * 1.7, 6, .85, asse=v)
        b.prisma(p, r, .22, luce * b.r.uniform(.35, 1.), 6, 1., asse=v, dove=b.G)
    for i in range(9): a = i * PI2 / 9 + .2; P = b.curva([(math.cos(a) * R * .8, math.sin(a) * R * .8, R * .25), (math.cos(a + .12) * R * 1.2, math.sin(a + .12) * R * 1.2, .5), (math.cos(a) * R * 1.6, math.sin(a) * R * 1.6, -.2)], 16); b.tubo(P, np.linspace(R * .11, .08, 16), col * 1.1, 9)
    return b.fine(liscio=(.30, .6, 2.5, .15, .1), luce=.9)
def portale(nome, R, col, luce):
    """anello sospeso su tre denti, membrana di luce"""
    b = Banco(nome); w = np.linspace(0, PI2, 81); k = .5 + .5 * np.sin(w * 20); P = np.stack([np.cos(w) * R, np.sin(w) * R, 2.2 + 0 * w], -1); b.tubo(P, R * .15 * (1 + .10 * k), mix(col * .6, col * 2., k[:, None]), 14)
    r = np.linspace(.05, .90, 14); a = np.linspace(0, PI2, 48, endpoint=False); S = .5 + .5 * np.sin(a[None] * 3 + r[:, None] * 13); b.G.griglia(np.stack([r[:, None] * R * np.cos(a), r[:, None] * R * np.sin(a), 1.6 + 0 * S], -1)[None], mix(luce * .18, mix(luce, rgb(1, 1, 1), .25), (S * (1 - r[:, None] * .5))[..., None])[None], None, True)
    for i in range(3): v = i * PI2 / 3 + .5; d = np.array([math.cos(v), math.sin(v), 0]); q = b.curva([d * R * 1.55 - SU * .3, d * R * 1.45 + SU * 2.6, d * R * 1.08 + SU * 3.8, d * R * .78 + SU * 3.4], 24); b.tubo(q, np.linspace(R * .20, .08, 24), col * 1.2, 10)
    return b.fine(liscio=(.28, .65, 2.5, .15, .1), luce=.95)
def fiore(nome, R, n, col, punta, cuore, strati=2):
    """pianta aliena: petali carnosi a stella, cuore acceso"""
    b = Banco(nome)
    for s_ in range(strati):
        for i in range(n):
            a = (i + s_ * .5) * PI2 / n + b.r.normal(0, .06); L = R * (1 - .34 * s_) * b.r.uniform(.88, 1.08); d = np.array([math.cos(a), math.sin(a), 0]); t = np.linspace(0, 1, 16); P = d * (t * L)[:, None] + SU * (.4 + s_ * .7 + L * .34 * np.sin(t * 2.6))[:, None]; W = np.array([-d[1], d[0], 0])[None] * (L * .20 * np.sin(np.clip(t * 1.02 + .10, 0, 1) * math.pi) ** .8 + .03)[:, None]
            q = np.linspace(-1, 1, 7); S = P[:, None] + W[:, None] * q[None, :, None] + SU * (np.abs(q)[None, :, None] ** 2 * L * .07); b.M.griglia(S[None], mix(col * .55, mix(col, punta, t[:, None, None] ** 1.6), (1 - .45 * (np.abs(q) < .2))[None, :, None])[None])
    b.G.sfera((0, 0, 1.3 + strati * .4), (R * .15, R * .15, R * .13), cuore, 14); [b.G.sfera((math.cos(i * ORO) * R * .22, math.sin(i * ORO) * R * .22, 1.4 + strati * .4), (R * .035,) * 3, cuore * .9, 7) for i in range(9)]
    return b.fine(liscio=(.40, .5, 3., .12, .1), luce=.95)

# --------------------------------------------------------------- spazio
def asteroide(nome, d, tav, vena=None):
    """masso sospeso con crateri; vena = colore dei cristalli che affiorano"""
    b = Banco(nome); V, F, k = masso(b.r, (0, 0, 0), (d, d * b.r.uniform(.66, .9), d * .8), 90, tagli=22, spigolo=11, affonda=.5, onda=.16, ruvido=.09)
    for i in range(12):
        c = V[int(b.r.integers(len(V)))]; r = d * b.r.uniform(.07, .17); q = np.linalg.norm(V - c, axis=1) / r; V = V - nrm(V) * (r * .42 * np.clip(1 - q ** 2, 0, 1) - r * .13 * np.exp(-((q - 1.1) / .22) ** 2))[:, None]; k = k * (1 - .30 * np.clip(1 - q ** 2, 0, 1))
    C, N = colore_roccia(V, F, k, b.r, tav); b.altri.append((V, F, C, None))
    if vena is not None:
        for i in range(9): c = V[int(b.r.choice(np.where(V[:, 2] > d * .1)[0]))]; [b.prisma(c * .9, d * b.r.uniform(.025, .05), d * b.r.uniform(.06, .14), vena * b.r.uniform(.6, 1.), 6, .7, d * .06, 0, nrm(c) + b.r.normal(0, .35, 3), b.G) for _ in range(3)]
    return b.fine(duro=(.92, .1, 2.5, .2, .4))
def stazione(nome, intera):
    """stazione orbitale: moduli, pannelli, anello (spezzato se non e' intera)"""
    b = Banco(nome); b.tubo([(-9, 0, 2), (0, 0, 2), (9, 0, 2)], 1.3, BIANCO, 16); b.tubo([(0, -7, 2), (0, 0, 2), (0, 7, 2)], 1.1, BIANCO * .85, 16); w = np.linspace(.3, PI2 if intera else 4.4, 70); b.tubo(np.stack([np.cos(w) * 7, np.sin(w) * 7, 2.6 + 0 * w], -1), .75, BIANCO * .95, 12); b.G.sfera((0, 0, 3.3), (.9, .9, .5), AZZ, 12)
    for i in range(14 if intera else 9): a = .4 + i * .42; b.scatola((math.cos(a) * 7, math.sin(a) * 7, 3.3), (.7, .3, .08), rgb(1., .72, .30), a + 1.57, b.G, 1.)
    for sg in (-1, 1):
        for j in range(4):
            if intera or (sg, j) not in ((1, 2), (1, 3)): b.scatola((sg * (11.2 + j * 2.6), 0, 2 + (0 if intera else .3 * j * sg)), (2.4, 8, .15), rgb(.028, .055, .16), 0 if intera else .05 * j * sg); [b.scatola((sg * (11.2 + j * 2.6), y, 2.2), (2.3, .08, .05), ACC * 1.5) for y in np.arange(-3.5, 3.6, 1.)]
    return b.fine(liscio=(.45, .4, 3., .12, .05), duro=(.25, .7, 3., .12, 0.))

V_AC, V_GI, AZZ, FUX, MEN = rgb(.45, 1., .20), rgb(.85, 1., .25), rgb(.18, .80, 1.), rgb(1., .22, .72), rgb(.25, 1., .72)
CATALOGO = {
    'colonne_01': lambda n: colonne(n, 5, 5.2, 4.6), 'colonne_02': lambda n: colonne(n, 3, 3.4, 3.2), 'colonne_03': lambda n: colonne(n, 7, 7.4, 6.6),
    'bomba_01': lambda n: bomba(n, [(0, 0, 4.2)]), 'bomba_02': lambda n: bomba(n, [(-1.4, .4, 2.6), (1.6, -.7, 1.7)]), 'fumarola_01': fumarola, 'ossidiana_01': lambda n: cristalli(n, 'ossidiana', 13, 2.6, 5.), 'ossidiana_02': lambda n: cristalli(n, 'ossidiana', 8, 1.6, 3.),
    'fungo_01': lambda n: fungo(n, [(0, 0, 5.2, 6.)], rgb(.34, .05, .20), rgb(.45, .30, .28), V_GI), 'fungo_02': lambda n: fungo(n, [(-2, .8, 3.4, 5.), (2.6, -1.2, 2.2, 3.), (.8, 3.2, 1.5, 2.)], rgb(.10, .20, .30), rgb(.35, .40, .40), MEN), 'fungo_03': lambda n: fungo(n, [(0, 0, 2.6, 3.6), (2.8, .6, 1.3, 1.8)], rgb(.42, .13, .04), rgb(.45, .32, .22), V_GI), 'fungo_04': lambda n: fungo(n, [(-1.8, -1, 4.2, 7.), (3., 1.8, 3., 4.4)], rgb(.20, .07, .32), rgb(.40, .30, .42), MEN),
    'tentacolo_01': lambda n: tentacolo(n, 3.6, 15., 1.0, rgb(.17, .05, .16), V_AC), 'tentacolo_02': lambda n: tentacolo(n, -5.4, 13., .85, rgb(.20, .07, .09), V_GI), 'tentacolo_03': lambda n: tentacolo(n, 2.6, 13., 1.05, rgb(.14, .05, .17), V_AC, 5),
    'bulbi_01': lambda n: bulbi(n, 9, 3.4, CARNE, V_AC), 'bulbi_02': lambda n: bulbi(n, 5, 2.1, CARNE * .8, V_GI), 'rovo_01': lambda n: rovo(n, 6, 13., .55, rgb(.10, .055, .075), rgb(.42, .34, .24)), 'rovo_02': lambda n: rovo(n, 4, 9., .42, rgb(.075, .070, .045), rgb(.42, .34, .24)),
    'cristallo_tox_01': lambda n: cristalli(n, 'tossico', 12, 2.7, 5.4), 'cristallo_tox_02': lambda n: cristalli(n, 'tossico', 7, 1.6, 3.2), 'corallone_01': lambda n: corallone(n, 4., [rgb(.45, .07, .22), rgb(.50, .16, .05), rgb(.20, .08, .34)], False), 'corallone_02': lambda n: corallone(n, 4.4, [rgb(.10, .30, .26), rgb(.34, .10, .30)], True),
    'rottami_01': lambda n: rottami(n, 90, 6.5, 4.), 'rottami_02': lambda n: rottami(n, 45, 4., 2.4), 'rottami_03': lambda n: rottami(n, 150, 9.5, 5.5), 'ingranaggio_01': lambda n: ingranaggio(n, 6., 16), 'ingranaggio_02': lambda n: ingranaggio(n, 3.4, 12), 'traliccio_01': lambda n: traliccio(n, 26., 3., .6), 'traliccio_02': lambda n: traliccio(n, 20., 2.4, 2.2, RUGG),
    'palazzo_01': lambda n: palazzo(n, 20, 30, 17), 'palazzo_02': lambda n: palazzo(n, 26, 18, 10, giu=.45), 'palazzo_03': lambda n: palazzo(n, 16, 16, 26, giu=.25), 'palazzo_04': lambda n: palazzo(n, 32, 22, 7, 1.7, .55, col=rgb(.26, .15, .10)), 'palazzo_05': lambda n: palazzo(n, 14, 24, 13, giu=.5, col=rgb(.25, .19, .14)),
    'auto_01': lambda n: automobile(n, RUGG * 1.2, .3), 'auto_02': lambda n: automobile(n, ACC * 1.4, 1.9), 'auto_03': lambda n: automobile(n, GIALLO * .8, 2.7), 'ciminiera_01': lambda n: ciminiera(n, 3.4, 26.),
    'server_01': lambda n: server(n, 13, 20, 7, rgb(1., .16, .08)), 'server_02': lambda n: server(n, 9, 11, 11, rgb(1., .42, .06)), 'server_03': lambda n: server(n, 21, 12, 5, rgb(1., .16, .08)), 'nucleo_01': lambda n: nucleo(n, 12., rgb(1., .22, .06)), 'nucleo_02': lambda n: nucleo(n, 6.5, rgb(1., .46, .08)), 'torre_macchina_01': lambda n: torre_macchina(n, rgb(1., .14, .06)),
    'cupola_01': lambda n: cupola(n, 6., False), 'lander_01': lander, 'pannelli_01': lambda n: pannelli(n, .35), 'pannelli_02': lambda n: pannelli(n, 1.8), 'parabola_01': lambda n: parabola(n, 5.5, (-.45, .30, 1.)),
    'masso_luna_01': lambda n: massi(n, [(0, 0, 7., 5.6, 4.6), (4.2, -2.4, 2., 1.7, 1.2)], LUNA), 'masso_luna_02': lambda n: massi(n, [(0, 0, 3.6, 3., 2.4), (-2.4, 1.2, 1.4, 1.2, .9), (1.9, 1.7, 1., .9, .6)], LUNA), 'masso_luna_03': lambda n: massi(n, [(-1, 0, 2., 1.7, 1.2), (1.4, .8, 1.3, 1.1, .8), (.6, -1.4, .9, .8, .5)], LUNA),
    'seracco_01': lambda n: massi(n, [(0, 0, 10., 7., 6.5), (5.6, -2.6, 4., 3.2, 3.), (-4.6, 3.4, 3.2, 2.8, 2.4)], GHIACCIO, spigolo=26, ruvido=.02, onda=.05, tagli=12), 'seracco_02': lambda n: massi(n, [(0, 0, 5., 4., 3.8), (2.8, 1.8, 2.2, 1.8, 1.5)], GHIACCIO, spigolo=26, ruvido=.02, onda=.05, tagli=12), 'cristallo_ice_01': lambda n: cristalli(n, 'ghiaccio', 14, 3.4, 7., .8), 'cristallo_ice_02': lambda n: cristalli(n, 'ghiaccio', 8, 1.9, 4., .6),
    'corno_01': lambda n: corno(n, [(0, 0, 15., 1.7, .8, 6.), (-2.8, 1., 9., 1.1, 2.6, 4.), (1.2, -2.6, 7., .9, -1.2, 3.4)], VIOLA, FUX), 'corno_02': lambda n: corno(n, [(0, 0, 9., 1.2, 2.2, 4.4), (1.9, .4, 6., .8, .1, 2.8)], VIOLA, FUX), 'corno_03': lambda n: corno(n, [(math.cos(i * PI2 / 6) * 5.4, math.sin(i * PI2 / 6) * 5.4, 11., 1.2, i * PI2 / 6 + math.pi, 4.6) for i in range(6)], TEAL, MEN),
    'cristallo_al_01': lambda n: cristalli(n, 'alieno', 13, 3.0, 7.), 'cristallo_al_02': lambda n: cristalli(n, 'alieno', 7, 1.7, 3.8), 'cristallo_al_03': lambda n: cristalli(n, 'ciano', 10, 2.4, 5.4), 'alveare_01': lambda n: alveare(n, 7., VIOLA * 1.1, FUX), 'alveare_02': lambda n: alveare(n, 4.2, TEAL, MEN), 'portale_01': lambda n: portale(n, 8., VIOLA, AZZ),
    'uova_01': lambda n: bulbi(n, 7, 3., TEAL * 1.3, AZZ), 'uova_02': lambda n: bulbi(n, 12, 4.2, VIOLA * 1.2, FUX), 'fiore_01': lambda n: fiore(n, 5.5, 8, rgb(.05, .24, .26), rgb(.50, .10, .55), MEN), 'fiore_02': lambda n: fiore(n, 3.6, 6, rgb(.26, .05, .28), rgb(.95, .35, .20), V_GI), 'fiore_03': lambda n: fiore(n, 7.5, 11, rgb(.06, .10, .30), rgb(.20, .75, .80), FUX, 3)}
_roc = lambda c: dict(c=rgb(*c), ch=rgb(*c) * 1.9, sc=rgb(*c) * .28)
CATALOGO |= {'asteroide_01': lambda n: asteroide(n, 15., _roc((.12, .10, .095))), 'asteroide_02': lambda n: asteroide(n, 9.5, _roc((.13, .115, .12))), 'asteroide_03': lambda n: asteroide(n, 24., _roc((.10, .085, .10)), AZZ), 'asteroide_04': lambda n: asteroide(n, 6., _roc((.14, .10, .08))), 'asteroide_05': lambda n: asteroide(n, 12., _roc((.09, .085, .11)), FUX),
             'asteroide_06': lambda n: asteroide(n, 4., _roc((.13, .12, .12))), 'asteroide_07': lambda n: asteroide(n, 33., _roc((.105, .09, .085))), 'stazione_01': lambda n: stazione(n, True), 'stazione_02': lambda n: stazione(n, False)}

# quante volte piu' grande del vero: da un aereo un fungo deve sembrare un palazzo. Cambia la misura dello sprite, non il disegno.
GRANDE = dict(colonne=1.5, bomba=1.7, fumarola=1.7, ossidiana=1.9, fungo=2.7, tentacolo=1.9, bulbi=2.1, rovo=2., cristallo=2.2, corallone=2., rottami=1.35, ingranaggio=1.8, traliccio=1.2, palazzo=1.35, auto=1.25, ciminiera=1.3, server=1.5, nucleo=1.7, torre=2., cupola=1.5,
              lander=1.8, pannelli=1.4, parabola=1.6, masso=1.8, seracco=2., corno=2.2, alveare=1.9, portale=1.9, uova=2., fiore=2.1, asteroide=1.5, stazione=1.4)

def main(arg):
    if arg and arg[0] == 'foglio': natura.USCITA = USCITA; natura.foglio([n for n in CATALOGO if len(arg) == 1 or any(n.startswith(a) for a in arg[1:])], f'{USCITA}/_foglio.png', 2); return
    import comune, time
    for n in [n for n in CATALOGO if not arg or any(n.startswith(a) for a in arg)]:
        t = time.time(); comune.scena_vuota(); k = GRANDE[n.split('_')[0]]; comune.PX_M, comune.UNITA_M = 8 * k, 2 * k; comune.rendi(CATALOGO[n](n), n, USCITA, CAMP); print(n, round(time.time() - t, 1), 's', flush=True)

if __name__ == '__main__': main(sys.argv[1:])
