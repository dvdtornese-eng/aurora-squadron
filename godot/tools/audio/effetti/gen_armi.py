"""Armi: mitragliatrici, razzi, siluro, bomba, contraerea, cannone navale."""
import numpy as np
from lib import *
import lib

MG43 = 'Red_Library_Guns_Machine/R30-43'
MG20 = 'Red_Library_Guns_Machine/R30-20'
MG18 = 'Red_Library_Guns_Machine/R12-18'
M50 = 'SSE_Library_GUNS/50 cal Browning machine gun_CS'
BREN = 'SSE_Library_GUNS/Bren machine gun with canyon'
MGR = 'SSE_Library_GUNS/50 cal machine gun with ric'
CLIC = 'SSE_Library_MECHANICAL/Metal clicks'


def evento(n):
    lib._evento[0] = n


def corpo(chiave, t, dur, tau, semi=0.0, tieni=0.025):
    """Un colpo vero: attacco intatto, poi decadimento esponenziale."""
    x = pezzo(chiave, t, dur * 1.3, pulisci=1.0)
    x = intona(x, semi)[:n_(dur)]
    e = np.exp(-np.maximum(0, np.arange(len(x)) / SR - tieni) / tau)
    return sfuma(norm(x) * e, 0.0003, 0.02)


def mitragliatrice():
    evento('arma_mitragliatrice')
    #      sorgente, istante, semitoni, sub_f0, seme
    V = [(MG43, 4.506, 0.0, 190), (MG43, 17.99, 1.0, 205), (MG43, 24.58, -0.6, 178), (MG43, 29.06, 0.5, 198),
         (MG20, 10.41, 1.6, 215), (MG20, 10.66, 0.2, 184), (M50, 9.08, 2.0, 200), (MG18, 0.355, -1.2, 172)]
    fatti = []
    for i, (k, t, semi, f0) in enumerate(V, 1):
        r = rng('mg', i)
        c = corpo(k, t, 0.20, 0.045 + 0.004 * (i % 3), semi)
        c = eq(eq(c, 420, 3.0, 0.8), 3200, 2.0, 0.9)
        tr = transiente(r, 2200 + 150 * i, 9500, 0.0022, 0.03)
        s = sub(0.13, f0, 75, 0.022, 0.032, (1, 0.45, 0.15), 1.8, 0.001)
        m = transiente(r, 1500, 6000, 0.0035, 0.03)
        clic = pezzo(CLIC, [12.69, 6.49, 15.80, 19.50][i % 4], 0.06, pulisci=1.0)
        y = mix(0.25, (c, 0), (tr, -8), (s, -4), (m, -20, 0.028 + 0.002 * i), (clic, -22, 0.035))
        y = satura(y, 1.7, 0.05)
        y = riverbero(y, 0.25 + 0.02 * i, 0.7, 0.07, 0.03)[:n_(0.26 + 0.008 * (i % 4))]
        fatti.append(filtro(y, 'lp', 10500, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_mitragliatrice_{i}', y, -21, coda=0.09, rilascio=0.03, taglio=55)


def pesante():
    evento('arma_pesante')
    V = [(M50, 3.085, -2.0, MG43, 29.06, 150), (MG43, 29.06, -3.5, MG20, 10.78, 160), (M50, 9.08, -1.0, MG43, 4.506, 140),
         (MG43, 24.58, -4.5, M50, 10.55, 168), (MGR, 1.335, -2.5, MG43, 17.99, 132)]
    fatti = []
    for i, (k1, t1, s1, k2, t2, f0) in enumerate(V, 1):
        r = rng('pes', i)
        a = corpo(k1, t1, 0.30, 0.07, s1, 0.035)
        b = corpo(k2, t2, 0.22, 0.05, s1 + 3.0, 0.02)
        tr = transiente(r, 1700 + 120 * i, 9000, 0.003, 0.04)
        s = sub(0.24, f0, 55, 0.035, 0.065, (1, 0.6, 0.3), 2.4, 0.001)
        clic = pezzo(CLIC, [8.18, 12.69, 6.49, 15.80, 10.49][i - 1], 0.08, pulisci=1.0)
        y = mix(0.33, (a, 0), (b, -4, 0.007 + 0.0015 * i), (tr, -7), (s, -1.5), (clic, -21, 0.05))
        y = satura(eq(y, 300, 3.0, 0.7), 2.3, 0.08)
        y = comprimi(y, -14, 3, 2, 60)
        y = riverbero(y, 0.38 + 0.02 * i, 0.6, 0.10, 0.05)[:n_(0.34 + 0.006 * i)]
        fatti.append(y)
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_pesante_{i}', y, -19, coda=0.11, rilascio=0.04, taglio=45)


def nemica():
    evento('nemico_mitragliatrice')
    V = [(BREN, 0.23, -3.0), (MG43, 18.0, -5.0), (MG20, 10.53, -4.0), (MG18, 1.77, -3.5), (M50, 6.71, -5.5)]
    fatti = []
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('nem', i)
        c = corpo(k, t, 0.24, 0.055, semi, 0.02)
        s = sub(0.12, 150 + 8 * i, 70, 0.02, 0.03, (1, 0.5, 0.2), 1.5)
        tr = transiente(r, 900, 3500, 0.004, 0.04)
        y = mix(0.26, (c, 0), (tr, -9), (s, -7))
        y = filtro(y, 'lp', 2600 + 220 * i, 3)
        y = eq(y, 650, 3.0, 0.9)
        # lontananza: un rimbalzo e un po' d'aria
        eco = filtro(y, 'lp', 1400)
        y = mix(0.34, (y, 0), (eco, -13, 0.055 + 0.006 * i))
        y = riverbero(y, 0.45, 0.8, 0.16, 0.0)[:n_(0.31 + 0.006 * i)]
        fatti.append(filtro(y, 'hp', 80, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'nemico_mitragliatrice_{i}', y, -25, coda=0.12, rilascio=0.05, taglio=80)


def contraerea():
    evento('nemico_contraerea')
    V = [('SSE_Library_EXPLOSIONS/small muffled', 0.0, 2.5), ('SSE_Library_EXPLOSIONS/small muffled', 3.76, 1.0),
         ('SSE_Library_EXPLOSIONS/Medium distant', 0.07, 3.0), ('GOLD_TAPE_43/G43-14', 14.13, 4.0),
         ('GOLD_TAPE_33/G33-32', 15.41, 5.0)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('flak', i)
        c = intona(pezzo(k, t, 1.0, pulisci=1.0), semi)[:n_(0.75)]
        c = norm(c) * np.exp(-np.maximum(0, np.arange(len(c)) / SR - 0.05) / (0.16 + 0.015 * i))
        c = filtro(c, 'lp', 2100 + 250 * (i % 3), 2)
        s = sub(0.45, 130 + 9 * i, 52, 0.05, 0.11, (1, 0.55, 0.25), 2.2)
        tr = transiente(r, 600, 4200, 0.008, 0.08)
        # lo sbuffo di fumo nero: soffio che si chiude
        soffio = filtro(rumore(0.5, r), 'bp', [350 + 40 * i, 1500], 2) * env_exp(0.5, 0.13, 0.02)
        y = mix(0.8 + 0.03 * i, (c, 0), (tr, -5), (s, -3), (soffio, -13, 0.01))
        y = eq(satura(y, 1.8, 0.05), 520, 3.5, 0.8)
        y = riverbero(y, 0.55, 0.75, 0.14, 0.05)[:n_(0.82 + 0.03 * i)]
        colpo(f'nemico_contraerea_{i}', y, -20, coda=0.35, rilascio=0.08, taglio=45)


def cannone():
    evento('nemico_cannone')
    V = [('SSE_Library_GUNS/6 inch', 0.26, -1.0, 120), ('SSE_Library_GUNS/8 inch', 0.42, -2.0, 100),
         ('GOLD_TAPE_33/G33-05', 18.38, -3.0, 112)]
    for i, (k, t, semi, f0) in enumerate(V, 1):
        r = rng('cann', i)
        c = intona(pezzo(k, t, 2.6, pulisci=1.0), semi)[:n_(2.1)]
        c = norm(c) * np.exp(-np.maximum(0, np.arange(len(c)) / SR - 0.12) / (0.55 + 0.08 * i))
        tr = transiente(r, 800 + 200 * i, 7000, 0.012, 0.1)
        s = sub(1.3, f0, 36, 0.09, 0.35, (1, 0.6, 0.35), 3.0)
        cupo = filtro(rumore_colore(n_(1.9), -6, r), 'lp', 420) * env_exp(1.9, 0.5, 0.04)
        y = mix(2.15, (c, 0), (tr, -5), (s, -2), (cupo, -12, 0.03))
        y = comprimi(satura(eq(y, 280, 3.0, 0.7), 2.0, 0.08), -16, 3, 4, 150)
        y = riverbero(y, 0.72, 0.6, 0.12, 0.1)[:n_(2.1 + 0.12 * i)]
        colpo(f'nemico_cannone_{i}', y, -16, coda=0.8, rilascio=0.12, taglio=34)


def razzo(r, k, t, semi, dur):
    """Un razzo che parte: vampata vera + soffio sintetico che sale e si allontana."""
    c = intona(pezzo(k, t, dur * 1.5, pulisci=1.0), semi)[:n_(dur)]
    c = norm(c) * np.exp(-np.arange(len(c)) / SR / (dur * 0.38))
    n = n_(dur)
    x = rumore(dur, r)
    out = np.zeros(n)
    blocco = 512
    f0, f1 = 500 * r.uniform(0.85, 1.2), 3600 * r.uniform(0.85, 1.2)
    for a in range(0, n, blocco // 2):
        seg = x[a:a + blocco]
        f = f0 * (f1 / f0) ** min(1.0, a / n * 1.8)
        y = filtro(seg, 'bp', [f * 0.7, f * 1.4], 1)
        out[a:a + len(seg)] += y * np.hanning(len(seg) + 2)[1:-1]
    t_v = np.arange(n) / SR
    out *= np.minimum(1, t_v / 0.03) * np.exp(-t_v / (dur * 0.33))
    return mix(dur, (c, 0), (out, -6))


def missili():
    evento('arma_missili')
    B = 'SSE_Library_GUNS/Bazooka shooting'
    V = [[(B, 1.34, 1.0), ('SSE_Library_AIRCRAFT/Small rocket', 0.02, 3.0), (B, 6.18, 3.5)],
         [('SSE_Library_GUNS/Bazooka shot_', 0.01, 2.0), (B, 11.02, 0.0), (B, 15.85, 4.0), ('SSE_Library_AIRCRAFT/Small rocket', 0.02, 5.0)],
         [('GOLD_TAPE_33/G33-25', 18.09, 3.0), (B, 15.85, 2.0), (B, 6.18, 5.5)]]
    for i, salva in enumerate(V, 1):
        r = rng('razzi', i)
        strati = []
        q = 0.0
        for j, (k, t, semi) in enumerate(salva):
            strati.append((razzo(r, k, t, semi, 0.95), -1.5 * j, q))
            strati.append((transiente(r, 1800, 9000, 0.006, 0.05), -7 - j, q))
            strati.append((sub(0.22, 170 - 12 * j, 60, 0.03, 0.06, (1, 0.5, 0.25), 2.0), -6 - j, q))
            q += r.uniform(0.075, 0.11)
        y = mix(1.25 + 0.08 * i, *strati)
        y = comprimi(satura(y, 1.8, 0.04), -16, 2.5, 3, 90)
        y = riverbero(y, 0.5, 0.6, 0.08, 0.0)
        # la salva si allontana: decadimento unico, così non finisce a muro
        y *= np.exp(-np.maximum(0, np.arange(len(y)) / SR - q - 0.12) / (0.27 + 0.03 * i))
        colpo(f'arma_missili_{i}', y, -18, coda=0.4, rilascio=0.08, taglio=45)


def siluro():
    evento('arma_siluro')
    ACQ = 'SSE_Library_BULLETS/Bullets hitting water'
    V = [(2.45, 0.84, 4.215, -7.0, ('SSE_Library_EXPLOSIONS/Depth charge', 0.53), 0.46),
         (7.13, 16.65, 13.66, -5.5, ('SSE_Library_EXPLOSIONS/Depth charge', 12.05), 0.52)]
    for i, (clic, tfuori, tspl, semi, (kd, td), q) in enumerate(V, 1):
        r = rng('siluro', i)
        g = pezzo('SSE_Library_MECHANICAL/Lock opens', clic, 0.3, pulisci=1.0)
        g = intona(g, -5 - i)
        tonfo = sub(0.2, 190, 80, 0.02, 0.05, (1, 0.6, 0.3), 2.0)
        # caduta: soffio che scende
        cad = filtro(rumore(q, r), 'bp', [300, 1800], 2) * np.sin(np.linspace(0, np.pi, n_(q))) ** 2
        spl = intona(pezzo(ACQ, tspl, 0.9, pulisci=1.0), semi)[:n_(1.0)]
        spl2 = intona(pezzo(ACQ, tfuori, 0.8, pulisci=1.0), semi - 3)[:n_(0.9)]
        prof = filtro(intona(pezzo(kd, td, 1.2, pulisci=1.0), 3), 'lp', 1500)[:n_(0.8)]
        prof *= np.exp(-np.arange(len(prof)) / SR / 0.25)
        spruzzo = filtro(rumore(0.8, r), 'bp', [700, 7000], 2) * env_exp(0.8, 0.2, 0.03)
        y = mix(1.45 + 0.08 * i, (g, -5), (tonfo, -7), (transiente(r, 1500, 7000, 0.004), -9), (cad, -13, 0.04),
                (spl, 0, q), (spl2, -4, q + 0.05), (prof, -3, q), (spruzzo, -10, q + 0.02),
                (sub(0.5, 120, 45, 0.06, 0.13, (1, 0.6, 0.3), 2.5), -4, q))
        y = riverbero(satura(y, 1.5), 0.4, 0.6, 0.07, 0.0)
        colpo(f'arma_siluro_{i}', y, -18, coda=0.45, rilascio=0.1, taglio=40)


def bomba_sgancio():
    evento('bomba_sgancio')
    V = [(12.69, 'GOLD_TAPE_33/G33-07', 10.35, 1850, 800), (8.69, 'GOLD_TAPE_33/G33-07', 23.02, 1600, 700)]
    for i, (clic, kw, tw, f0, f1) in enumerate(V, 1):
        r = rng('sgancio', i)
        chiave_clic = 'SSE_Library_MECHANICAL/Metal clicks' if i == 1 else 'SSE_Library_MECHANICAL/Lock opens'
        g = intona(pezzo(chiave_clic, clic, 0.25, pulisci=1.0), -6)
        dur = 0.95 + 0.08 * i
        t = t_(dur)
        f = f0 * (f1 / f0) ** (t / dur) * (1 + 0.006 * np.sin(2 * np.pi * 9 * t))
        fis = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / SR)
        aria = np.zeros(len(t))
        for a in range(0, len(t), 256):
            seg = rumore(512 / SR, r)[:len(t) - a]
            aria[a:a + len(seg)] += filtro(seg, 'bp', [f[a] * 0.9, f[a] * 1.12], 2) * np.hanning(len(seg) + 2)[1:-1]
        inv = np.minimum(1, t / 0.18) * np.clip((dur - t) / 0.35, 0, 1)
        vero = intona(pezzo(kw, tw, dur + 0.2, pulisci=1.0, attacco=False), 2.0 * i)[:len(t)]
        vero = np.pad(vero, (0, len(t) - len(vero)))
        y = mix(dur + 0.05, (g, -1), (sub(0.15, 210, 90, 0.015, 0.04, (1, 0.5, 0.3)), -6), (transiente(r, 2000, 8000, 0.003), -8),
                (fis * inv, -13, 0.05), (aria * inv, -6, 0.05), (vero * inv, -11, 0.05))
        colpo(f'bomba_sgancio_{i}', y, -20, coda=0.3, rilascio=0.08, taglio=70)


def tutto():
    for f in (mitragliatrice, pesante, nemica, contraerea, cannone, missili, siluro, bomba_sgancio):
        f()


if __name__ == '__main__':
    tutto()
