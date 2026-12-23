"""Oggetti del CASTELLO GIAPPONESE (posto 26): torri, mura, case, portali, ponti, pini e ciliegi. Tutto procedurale, nessun file esterno.

Uso:  python3 giappone.py                 rigenera tutto
      python3 giappone.py tenshu mura     solo gli oggetti che cominciano cosi'
Uscita: $SCENARI/out/giappone/   (variabile SCENARI, altrimenti ~/scenari). Misure e sole in comune.py.

La vista e' dall'alto: per mostrare i muri bianchi sotto i tetti le costruzioni sono inclinate di poco verso nord (PIEGA),
cosi' una torre si legge come una torre e non come quadrati uno dentro l'altro.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from natura import caso, mix, nrm, rgb, BASE, CAMP, SU
from mondi import Banco, PI2
USCITA = f'{BASE}/out/giappone'

PIEGA = .80                                  # di quanto si sposta a nord un punto per ogni metro di altezza
TEGOLA, COLMO = rgb(.060, .082, .105), rgb(.125, .145, .165)
INTONACO, LEGNO, NERO = rgb(.80, .77, .68), rgb(.095, .052, .028), rgb(.016, .014, .014)
VERMIGLIO, BRONZO, PIETRA = rgb(.34, .052, .028), rgb(.27, .185, .055), rgb(.175, .165, .140)
RAME = rgb(.070, .185, .155)                 # tetti dei santuari, rame verde
PAGLIA = rgb(.180, .130, .065)

def inclina(objs):
    """sposta a nord ogni punto in proporzione alla quota"""
    for o in objs:
        m = o.data; v = np.zeros(len(m.vertices) * 3, 'f'); m.vertices.foreach_get('co', v); v = v.reshape(-1, 3); v[:, 1] += np.maximum(v[:, 2], 0) * PIEGA
        m.vertices.foreach_set('co', v.ravel()); m.update()
    return objs

def tetto(b, c, w, l, alto, col=TEGOLA, punta=None, orlo=True, pinne=False, passo=.85):
    """tetto a quattro falde incurvate con gli angoli all'insu', file di coppi e colmi; c = centro alla quota di gronda, w lungo x, l lungo y"""
    c = np.asarray(c, float); colmo = col * 1.9 if punta is None else punta
    lungo_x = w >= l; A, B = (w, l) if lungo_x else (l, w)                     # A = lato del colmo
    cresta = max(A - B, A * .16)
    def mondo(a, q, z): return np.stack([a, q, z] if lungo_x else [q, a, z], -1) + c
    su = lambda t: alto * t ** 1.55                                             # falda concava
    alza = lambda u, t: .13 * min(B, 14) * np.abs(u) ** 5 * (1 - t) ** 2          # angoli rialzati
    T = np.linspace(0, 1, 9)
    falde = []                                                                  # (funzione(u, t) -> punto, larghezza della gronda)
    for s in (-1, 1):
        falde.append((lambda u, t, s=s: mondo(u * (A / 2 * (1 - t) + cresta / 2 * t), s * B / 2 * (1 - t) + 0 * u, su(t) + alza(u, t)), A))
        falde.append((lambda u, t, s=s: mondo(s * (A / 2 * (1 - t) + cresta / 2 * t) + 0 * u, u * B / 2 * (1 - t), su(t) + alza(u, t)), B))
    for f, largo in falde:
        u = np.linspace(-1, 1, 15); P = np.stack([f(u, t + 0 * u) for t in T]); b.M.griglia(P[None], np.stack([col * (.82 + .30 * t) for t in T])[None, :, None, :], None)
        n = max(3, int(largo / passo))
        for i in range(n):                                                      # i coppi scendono lungo la falda
            k = -1 + 2 * (i + .5) / n; t = np.linspace(0, .97, 8); P = f(k + 0 * t, t) + SU * .06; b.M.tubo(P, np.full(8, passo * .19), np.tile(col * (1.55 if i % 2 else 1.25), (8, 1)), 5)
        u = np.linspace(-1, 1, 25); P = f(u, 0 * u)
        b.M.tubo(P + SU * .04, np.full(25, .17), np.tile(colmo * .95, (25, 1)), 6)
        if orlo: b.M.tubo(P - SU * .34, np.full(25, .20), np.tile(INTONACO * 1.05, (25, 1)), 6)
    for sa in (-1, 1):                                                          # colmi sugli spigoli
        for sb in (-1, 1):
            t = np.linspace(0, 1, 14); P = mondo(sa * (A / 2 * (1 - t) + cresta / 2 * t), sb * B / 2 * (1 - t), su(t) + alza(1, t) + .12); b.M.tubo(P, np.full(14, .24), np.tile(colmo, (14, 1)), 7)
            b.M.sfera(P[0], (.34, .34, .34), colmo * 1.1, 8)
    P = mondo(np.linspace(-cresta / 2, cresta / 2, 9), np.zeros(9), np.full(9, alto + .22)); b.M.tubo(P, np.full(9, .42), np.tile(colmo, (9, 1)), 10)
    for s in (-1, 1):
        e = mondo(np.array(s * cresta / 2), np.array(0.), np.array(alto + .35))
        if pinne:                                                               # shachihoko: i pesci di bronzo ai capi del colmo
            d = np.array([1., 0, 0] if lungo_x else [0, 1., 0]) * s
            P = b.curva([e - d * .5, e + d * .1 + SU * .45, e + d * .2 + SU * 1.2, e - d * .25 + SU * 1.75], 14); b.M.tubo(P, np.linspace(.42, .10, 14), np.tile(BRONZO, (14, 1)), 8)
        else: b.M.sfera(e, (.45, .45, .45), colmo, 8)

def frontone(b, c, w, alto, verso):
    """il timpano triangolare sul fianco sud di un tetto: legno e intonaco"""
    c = np.asarray(c, float); u = np.linspace(-1, 1, 13); h = alto * (1 - np.abs(u)) ** .85
    basso = np.stack([u * w / 2, 0 * u, 0 * u], -1) + c; cima = np.stack([u * w / 2, verso * h * .2, h], -1) + c
    b.D.griglia(np.stack([basso, cima])[None], INTONACO * .95, None)
    for s in (-1, 1):
        q = np.linspace(0, 1, 10); P = np.stack([s * w / 2 * (1 - q), verso * alto * q ** .85 * .2, alto * q ** .85 + .15], -1) + c; b.M.tubo(P, np.full(10, .30), np.tile(COLMO, (10, 1)), 6)
    b.M.sfera(c + SU * alto * .45, (.34, .12, .34), BRONZO, 8)

def piano(b, c, w, l, h, finestre=True, col=INTONACO, fascia=LEGNO):
    """un piano di muro: intonaco, fascia di legno e finestre strette sui quattro lati"""
    c = np.asarray(c, float); b.scatola(c, (w, l, h), col, sopra=1.0)
    b.scatola(c + SU * .05, (w + .12, l + .12, .45), fascia, sopra=1.2)
    if not finestre: return
    n = max(1, int((w - 1.6) / 2.1))
    for i in range(n):
        x = -w / 2 + .8 + (i + .5) * (w - 1.6) / n
        for y in (-l / 2 - .02, l / 2 + .02): b.scatola(c + [x, y, h * .30], (.85, .16, h * .42), NERO, sopra=1.6)
    n = max(1, int((l - 1.6) / 2.4))
    for i in range(n):
        y = -l / 2 + .8 + (i + .5) * (l - 1.6) / n
        for x in (-w / 2 - .02, w / 2 + .02): b.scatola(c + [x, y, h * .30], (.16, .85, h * .42), NERO, sopra=1.6)

def muraglia(b, c, w, l, h, scarpa=.75, sasso=1.25):
    """basamento di pietra a scarpa (ishigaki), pietra per pietra"""
    c = np.asarray(c, float); r = b.r
    def lato(z):                                                                # semilati alla quota z: la curva si fa ripida in cima
        q = 1 - z / h; return w / 2 + scarpa * h * .5 * q ** 1.7, l / 2 + scarpa * h * .5 * q ** 1.7
    zz = np.linspace(0, h, 7)
    anello = []
    for z in zz:
        a, bb = lato(z); anello.append(np.array([[-a, -bb, z], [a, -bb, z], [a, bb, z], [-a, bb, z], [-a, -bb, z]]))
    b.D.griglia((np.stack(anello) + c)[None], PIETRA * .42, None)                   # fondo scuro: le fughe
    b.scatola(c + SU * (h - .25), (w, l, .3), PIETRA * .95, sopra=1.1)
    righe = max(2, int(h / sasso))
    for k in range(righe):
        z = (k + .5) * h / righe; a, bb = lato(z)
        for ax, semi, fisso in ((0, a, -bb), (0, a, bb), (1, bb, -a), (1, bb, a)):
            u = -semi
            while u < semi - .3:
                lun = min(r.uniform(.8, 1.9) * sasso, semi - u); m = u + lun / 2; u += lun
                P = [m, fisso, z] if ax == 0 else [fisso, m, z]; t = r.uniform(.72, 1.30); tinta = mix(PIETRA, rgb(.150, .160, .125), r.random() * .7) * t
                d = (lun * .47, sasso * .34, h / righe * .52) if ax == 0 else (sasso * .34, lun * .47, h / righe * .52)
                b.D.sfera(np.asarray(P) + c, d, tinta, 6)

def torre(nome, base, piani, hb, pinne=True, frontoni=True, col=TEGOLA):
    """torre maestra: basamento di pietra e piani che si stringono, ognuno con il suo tetto"""
    b = Banco(nome); muraglia(b, (0, 0, 0), base[0], base[1], hb); z = hb
    for i, (w, l, h) in enumerate(piani):
        h *= 1.3; piano(b, (0, 0, z), w, l, h); z += h; ultimo = i == len(piani) - 1
        if ultimo:
            tetto(b, (0, 0, z), w + 2.6, l + 2.6, l * .42, col, pinne=pinne)
        else:
            tetto(b, (0, 0, z), w + 2.2, l + 2.2, 1.7, col)
            if frontoni and i % 2 == 0: frontone(b, (0, -l / 2 - .6, z + .35), w * .40, 2.2, 1)
            z += 1.15
    b.scatola((0, -base[1] / 2 - hb * .30, 0), (3.2, 2.4, 1.2), PIETRA * 1.1); b.scatola((0, -base[1] / 2 - .1, hb * .12), (2.2, .5, 2.4), NERO)
    return inclina(b.fine(liscio=(.55, .35, 4., .12, 0.), duro=(.85, .15, 3., .20, .05)))

def mura(nome, L, verso, hb=3.2):
    """tratto di mura: pietra sotto, parete bianca con le feritoie, coppi sopra; verso = 0 lungo x, 1 lungo y"""
    b = Banco(nome); dim = (lambda a, c: (a, c)) if verso == 0 else (lambda a, c: (c, a))
    muraglia(b, (0, 0, 0), *dim(L, 2.6), hb, .55, 1.1); b.scatola((0, 0, hb), (*dim(L, 1.5), 3.3), INTONACO, sopra=1.0); b.scatola((0, 0, hb + .1), (*dim(L, 1.62), .4), LEGNO)
    n = int(L / 2.6)
    for i in range(n):
        u = -L / 2 + (i + .5) * L / n; s = (.5, .5)
        for q in (-.78, .78): b.scatola((*((u, q) if verso == 0 else (q, u)), hb + 1.3), (.55, .55, .95 if i % 2 else .7), NERO)
    z = hb + 3.3
    for s in (-1, 1):                                                            # le due falde del coperchio
        t = np.linspace(0, 1, 5); u = np.linspace(-L / 2, L / 2, 25)
        P = np.stack([np.stack([u, s * 1.15 * (1 - k) + 0 * u, z + .85 * k ** 1.4 + 0 * u], -1) for k in t])
        if verso: P = P[..., [1, 0, 2]]
        b.M.griglia(P[None], TEGOLA * 1.05, None)
        for i in range(int(L / .8)):
            x = -L / 2 + (i + .5) * .8; Q = np.array([[x, s * 1.15 * (1 - k), z + .85 * k ** 1.4 + .06] for k in t])
            if verso: Q = Q[:, [1, 0, 2]]
            b.M.tubo(Q, np.full(5, .15), np.tile(TEGOLA * (1.6 if i % 2 else 1.3), (5, 1)), 5)
    P = np.array([[x, 0, z + .95] for x in np.linspace(-L / 2, L / 2, 9)])
    if verso: P = P[:, [1, 0, 2]]
    b.M.tubo(P, np.full(9, .28), np.tile(COLMO, (9, 1)), 8)
    return inclina(b.fine(liscio=(.55, .35, 4., .12, 0.), duro=(.85, .15, 3., .20, .05)))

def cancello(nome, verso=0):
    """porta fortificata: due corpi di pietra, un piano sopra il passaggio e il suo tetto"""
    b = Banco(nome)
    for s in (-1, 1): muraglia(b, (s * 8, 0, 0), 5.5, 6.5, 3.6, .5, 1.1)
    for s in (-1, 1): b.scatola((s * 4.6, 0, 0), (1.3, 5.6, 4.4), LEGNO, sopra=1.5)
    b.scatola((0, 0, .05), (8.2, 9., .2), PIETRA * 1.25)
    piano(b, (0, 0, 4.2), 19., 6.5, 3.0); tetto(b, (0, 0, 7.2), 22., 9.4, 3.6, pinne=True); frontone(b, (0, -4.1, 7.9), 7., 2.2, 1)
    return inclina(b.fine(liscio=(.55, .35, 4., .12, 0.), duro=(.85, .15, 3., .20, .05)))

def palazzina(nome, corpi, col=TEGOLA):
    """palazzo basso del signore (goten): sale lunghe con verande di legno; corpi = [(x, y, larghezza, profondita')]"""
    b = Banco(nome)
    for x, y, w, l in corpi:
        b.scatola((x, y, 0), (w + 2.4, l + 2.4, .7), LEGNO * 1.9, sopra=1.15)
        for i in range(int(w / 2.6) + 1):
            for s in (-1, 1): b.prisma((x - w / 2 - .9 + i * (w + 1.8) / max(1, int(w / 2.6)), y + s * (l / 2 + 1.0), .6), .16, 3., LEGNO * 1.3, 6)
        piano(b, (x, y, .7), w, l, 3.0); tetto(b, (x, y, 3.7), w + 3., l + 3., min(w, l) * .40, col)
    return inclina(b.fine(liscio=(.55, .35, 4., .12, 0.), duro=(.85, .15, 3., .20, .05)))

def minka(nome, w, l, paglia=False):
    """casa del borgo: tetto di tegole grigie o di paglia"""
    b = Banco(nome); piano(b, (0, 0, 0), w, l, 2.8, col=INTONACO * .8)
    if paglia:
        tetto(b, (0, 0, 2.8), w + 1.8, l + 1.8, min(w, l) * .50, PAGLIA, punta=PAGLIA * 1.5, orlo=False, passo=.55)
    else:
        tetto(b, (0, 0, 2.8), w + 1.8, l + 1.8, min(w, l) * .36, TEGOLA * 1.25, orlo=False)
    b.scatola((0, -l / 2 - .1, 0), (1.3, .3, 1.9), NERO)
    return inclina(b.fine(liscio=(.7, .2, 5., .22, .1), duro=(.85, .15, 3., .20, .05)))

def pagoda(nome, piani=5, w=10.):
    b = Banco(nome); muraglia(b, (0, 0, 0), w * 1.15, w * 1.15, 1.6, .5, .8); z = 1.6
    for i in range(piani):
        lato = w * (1 - .11 * i); piano(b, (0, 0, z), lato * .60, lato * .60, 2.4, col=VERMIGLIO * 1.05, fascia=INTONACO); z += 2.4
        tetto(b, (0, 0, z), lato, lato, 1.5 if i < piani - 1 else 3., orlo=False, passo=.7); z += .75
    z += 2.
    b.prisma((0, 0, z), .22, 4.6, BRONZO, 8)
    for k in range(5): b.giro(b.M, (0, 0, z + .8 + k * .62), [(.75 - k * .07, 0), (.82 - k * .07, .14), (.2, .2)], BRONZO * 1.2, 14)
    b.M.sfera((0, 0, z + 4.8), (.34, .34, .5), BRONZO * 1.4, 10)
    return inclina(b.fine(liscio=(.45, .45, 4., .10, 0.), duro=(.8, .2, 3., .15, .05)))

def santuario(nome):
    """santuario col tetto di rame verde, su piattaforma di pietra con la scala"""
    b = Banco(nome); muraglia(b, (0, 0, 0), 15., 12., 1.6, .4, .8)
    for i in range(4): b.scatola((0, -6.2 - i * .7, 0), (4.6, .8, 1.5 - i * .35), PIETRA * 1.2)
    piano(b, (0, 0, 1.6), 9., 7., 3., col=VERMIGLIO * 1.1, fascia=INTONACO); tetto(b, (0, 0, 4.6), 13.5, 11., 4.2, RAME, pinne=True, orlo=True, passo=.7)
    frontone(b, (0, -4.7, 5.2), 5.6, 2.2, 1)
    return inclina(b.fine(liscio=(.45, .45, 4., .14, 0.), duro=(.85, .15, 3., .20, .05)))

def torii(nome, verso=0):
    """portale rosso dei santuari"""
    b = Banco(nome)
    for s in (-1, 1):
        b.prisma((s * 3.6, 0, 0), .55, 6.4, VERMIGLIO, 12, .88); b.prisma((s * 3.6, 0, 0), .8, .7, NERO * 2.5, 12)
    u = np.linspace(-1, 1, 25)
    P = np.stack([u * 5.6, 0 * u, 6.7 + .75 * np.abs(u) ** 3], -1); b.M.tubo(P, np.full(25, .48), np.tile(NERO * 2.2, (25, 1)), 8)
    b.M.tubo(P - SU * .55, np.full(25, .42), np.tile(VERMIGLIO * 1.15, (25, 1)), 8)
    b.scatola((0, 0, 4.9), (9.0, .5, .55), VERMIGLIO)
    b.scatola((0, 0, 5.4), (.6, .5, 1.2), VERMIGLIO)
    return inclina(b.fine(liscio=(.35, .5, 3., .08, 0.), duro=(.5, .4, 3., .1, 0.)))

def ponte(nome, L, verso):
    """ponte rosso ad arco sul fossato; verso = 0 lungo x, 1 lungo y"""
    b = Banco(nome); u = np.linspace(-1, 1, 33); z = .5 + 2.3 * (1 - u ** 2)
    G = (lambda P: P) if verso == 0 else (lambda P: P[..., [1, 0, 2]])
    P = np.stack([np.stack([u * L / 2, q + 0 * u, z], -1) for q in (-2.3, 0, 2.3)]); b.M.griglia(G(P)[None], LEGNO * 2.1, None)
    for i in range(int(L / .9)):
        k = -1 + 2 * (i + .5) / int(L / .9); h = .5 + 2.3 * (1 - k * k)
        b.M.tubo(G(np.array([[k * L / 2, -2.3, h + .05], [k * L / 2, 2.3, h + .05]])), np.full(2, .13), np.tile(LEGNO * (2.9 if i % 2 else 2.3), (2, 1)), 5)
    for q in (-2.35, 2.35):
        R = np.stack([u * L / 2, q + 0 * u, z + 1.15], -1); b.M.tubo(G(R), np.full(33, .24), np.tile(VERMIGLIO * 1.2, (33, 1)), 7)
        for i in range(9):
            k = -1 + 2 * i / 8; h = .5 + 2.3 * (1 - k * k); b.M.tubo(G(np.array([[k * L / 2, q, h - .4], [k * L / 2, q, h + 1.5]])), np.full(2, .27), np.tile(VERMIGLIO, (2, 1)), 8)
            b.M.sfera(G(np.array([[k * L / 2, q, h + 1.62]]))[0], (.34, .34, .30), BRONZO, 8)
    return b.fine(liscio=(.5, .35, 4., .14, .05))

def ciliegio(nome, n, R, rosa):
    """ciliegio in fiore: chioma a nuvole di petali su un tronco scuro contorto"""
    b = Banco(nome); r = b.r
    cime = [np.array([math.cos(i * 2.4) * R * math.sqrt((i + .3) / n) * .9, math.sin(i * 2.4) * R * math.sqrt((i + .3) / n) * .9, 3.2 + (1 - (i + .3) / n) * 2.4 + r.uniform(-.4, .4)]) for i in range(n)]
    for p in cime:
        P = b.curva([(0, 0, -.3), (p[0] * .3 + r.normal(0, .3), p[1] * .3 + r.normal(0, .3), 1.8), p * [.75, .75, .9], p], 12); b.tubo(P, np.linspace(.42, .09, 12), LEGNO * .8, 7)
    for p in cime:
        rr = R * .40 * r.uniform(.8, 1.15)
        for _ in range(95):
            d = nrm(r.normal(0, 1, 3)); d[2] = abs(d[2]) * .8 - .15; q = p + d * rr * r.uniform(.72, 1.05) * [1, 1, .7]
            t = r.random(); col = mix(rosa * .72, mix(rosa, INTONACO * 1.25, .55), t * t) * (.85 + .4 * max(d[2], 0))
            s_ = r.uniform(.20, .38); b.D.sfera(q, (s_, s_, s_ * .7), col, 5)
    for _ in range(70):                                                          # petali per terra
        a, d = r.uniform(0, PI2), R * r.uniform(.6, 1.4); b.D.sfera((math.cos(a) * d, math.sin(a) * d, .06), (.17, .17, .05), rosa * r.uniform(.7, 1.05), 4)
    return b.fine(liscio=(.8, .15, 5., .25, .1), duro=(.75, .2, 6., .12, 0.))

def pino(nome, cuscini):
    """pino giapponese: rami a mensola con cuscini di aghi; cuscini = [(x, y, quota, raggio)]"""
    b = Banco(nome); r = b.r; verde = rgb(.030, .095, .048)
    for x, y, z, R in cuscini:
        P = b.curva([(0, 0, -.3), (x * .25 + r.normal(0, .5), y * .25 + r.normal(0, .5), z * .55), (x * .7, y * .7, z - .6), (x, y, z - .2)], 14); b.tubo(P, np.linspace(.50, .12, 14), LEGNO * .9, 7)
        for i in range(int(R * R * 26)):
            q = math.sqrt(r.random()); a = r.uniform(0, PI2); h = z + .9 * (1 - q * q) + r.uniform(-.18, .18)
            s_ = r.uniform(.22, .40); b.D.sfera((x + math.cos(a) * q * R, y + math.sin(a) * q * R * .9, h), (s_, s_, s_ * .45), verde * r.uniform(.65, 1.55) * (1.15 - .35 * q), 5)
    return b.fine(liscio=(.85, .1, 5., .25, .1), duro=(.8, .15, 7., .2, 0.))

def lanterna(nome):
    """lanterna di pietra (spenta: una lucina gialla sembrerebbe una moneta)"""
    b = Banco(nome); b.prisma((0, 0, 0), .9, .45, PIETRA * 1.2, 6); b.prisma((0, 0, .45), .35, 1.5, PIETRA * 1.3, 6, .85); b.prisma((0, 0, 1.95), .75, .3, PIETRA * 1.25, 6)
    b.prisma((0, 0, 2.25), .48, .75, NERO * 3, 6); b.prisma((0, 0, 3.0), 1.05, .35, PIETRA * 1.35, 6, .5); b.prisma((0, 0, 3.35), .25, .4, PIETRA, 6)
    return inclina(b.fine(duro=(.9, .1, 4., .25, .15)))

def sassi(nome, pietre):
    b = Banco(nome); tav = dict(c=rgb(.155, .150, .130), ch=rgb(.290, .280, .245), sc=rgb(.050, .050, .045))
    for x, y, d, e, h in pietre: b.masso((x, y, 0), (d, e, h), tav, 60, muschio=.55)
    return b.fine(duro=(.95, .08, 4., .2, .35))

SAKURA = rgb(.54, .185, .255)
CATALOGO = {
    'tenshu_01': lambda n: torre(n, (27., 23.), [(21., 17., 4.2), (16., 13., 3.6), (11.5, 9.5, 3.3), (8., 6.6, 3.2)], 6.5),
    'tenshu_02': lambda n: torre(n, (19., 17.), [(14.5, 12.5, 3.8), (10., 8.6, 3.2), (6.8, 5.8, 3.)], 5.),
    'yagura_01': lambda n: torre(n, (11., 11.), [(8.2, 8.2, 3.2), (5.6, 5.6, 2.8)], 3.6, pinne=False),
    'mura_01': lambda n: mura(n, 26., 0), 'mura_02': lambda n: mura(n, 26., 1), 'mura_03': lambda n: mura(n, 13., 0), 'mura_04': lambda n: mura(n, 13., 1),
    'porta_01': cancello,
    'goten_01': lambda n: palazzina(n, [(0, 0, 22., 9.)]), 'goten_02': lambda n: palazzina(n, [(-4, 3, 18., 8.), (6.5, -6, 8., 11.)]), 'goten_03': lambda n: palazzina(n, [(0, 0, 9., 18.)]),
    'minka_01': lambda n: minka(n, 8., 5.5), 'minka_02': lambda n: minka(n, 6., 8.5, True), 'minka_03': lambda n: minka(n, 9., 6., True), 'minka_04': lambda n: minka(n, 5., 5.),
    'pagoda_01': pagoda, 'santuario_01': santuario, 'torii_01': torii, 'ponterosso_01': lambda n: ponte(n, 26., 0), 'ponterosso_02': lambda n: ponte(n, 26., 1),
    'sakura_01': lambda n: ciliegio(n, 9, 4.6, SAKURA), 'sakura_02': lambda n: ciliegio(n, 6, 3.4, SAKURA * 1.08), 'sakura_03': lambda n: ciliegio(n, 7, 3.8, mix(SAKURA, INTONACO, .45)),
    'pino_01': lambda n: pino(n, [(0, 0, 7., 2.8), (-3.2, 1.2, 4.6, 2.2), (3.0, -1.4, 3.6, 2.0), (1.2, 2.8, 5.4, 1.7)]), 'pino_02': lambda n: pino(n, [(.6, .4, 5.6, 2.3), (-2.2, -1.8, 3.4, 1.8), (2.8, 1.6, 3.0, 1.5)]), 'pino_03': lambda n: pino(n, [(0, 0, 4.4, 1.9), (-1.8, 1.4, 2.8, 1.4)]),
    'lanterna_01': lanterna,
    'sasso_01': lambda n: sassi(n, [(0, 0, 4.4, 3.4, 2.6), (2.8, -1.4, 1.8, 1.5, 1.1), (-2.2, 1.6, 1.3, 1.1, .8)]), 'sasso_02': lambda n: sassi(n, [(0, 0, 2.6, 2.2, 1.5), (1.7, .9, 1.2, 1., .7)])}

# quante volte piu' grande del vero, come negli altri mondi
GRANDE = dict(tenshu=2.05, yagura=1.85, mura=1.55, porta=1.7, goten=1.65, minka=1.65, pagoda=1.9, santuario=1.75, torii=1.7, ponterosso=1.35, sakura=2.0, pino=1.9, lanterna=1.8, sasso=1.6)

def main(arg):
    import comune, time
    for n in [n for n in CATALOGO if not arg or any(n.startswith(a) for a in arg)]:
        t = time.time(); comune.scena_vuota(); k = GRANDE[n.split('_')[0]]; comune.PX_M, comune.UNITA_M = 8 * k, 2 * k; comune.rendi(CATALOGO[n](n), n, USCITA, CAMP); print(n, round(time.time() - t, 1), 's', flush=True)

if __name__ == '__main__': main(sys.argv[1:])
