"""Esplosioni, impatti e danni al giocatore."""
import numpy as np
from lib import *
import lib

EX = 'SSE_Library_EXPLOSIONS/'
R06 = 'Red_Library_Explosions/R30-06'
R07 = 'Red_Library_Explosions/R30-07'
R48 = 'Red_Library_Explosions/R09-48'
R52 = 'Red_Library_Explosions/R09-52'
R53 = 'Red_Library_Explosions/R09-53'
G3 = 'GOLD_TAPE_33/G33-03'
G30 = 'GOLD_TAPE_33/G33-30'
BERS = 'SSE_Library_BULLETS/Shooting gallery; hitting'
INC = 'SSE_Library_METAL/anvil with hammer'
MHIT = 'SSE_Library_METAL/Metal hits against'
MISC = 'SSE_Library_METAL/Misc metal hitting'
TRAVI = 'SSE_Library_METAL/GIRDERS'
CADUTA = 'SSE_Library_METAL/objets crashing'
VETRI = 'SSE_Library_METAL/Small metal and glass'
LEGNO = 'SSE_Library_DESTRUCTION/Wood and glass'
ROCCE = 'GOLD_TAPE_43/G43-03'


def evento(n):
    lib._evento[0] = n


def corpo(k, t, dur, semi=0.0, tieni=0.1, tau=0.3):
    x = pezzo(k, t, dur * 2 ** (semi / 12) + 0.1, pulisci=0.9)
    x = intona(x, semi)[:n_(dur)]
    e = np.exp(-np.maximum(0, np.arange(len(x)) / SR - tieni) / tau)
    return sfuma(norm(x) * e, 0.0003, min(0.2, dur * 0.3))


def rottami(tipo='metallo'):
    """Frammenti da spargere nella coda."""
    if tipo == 'metallo':
        return [pezzo(CADUTA, 0.0, 2.5, 1.0, False), pezzo(VETRI, 0.0, 2.0, 1.0, False), pezzo(MHIT, 0.55, 0.5), pezzo(INC, 7.73, 0.3)]
    return [pezzo(LEGNO, 0.0, 2.5, 1.0, False), pezzo(ROCCE, 6.0, 4.0, 1.0, False), pezzo(VETRI, 0.0, 2.0, 1.0, False)]


def rimbombo(r, dur, tau, taglio=340):
    x = filtro(rumore_colore(n_(dur), -6, r), 'lp', taglio, 2)
    onda = 1 + 0.45 * filtro(rumore(dur, r), 'lp', 7, 2) / 0.02
    return norm(x * np.clip(onda, 0.2, 2.0) * env_exp(dur, tau, 0.06))


def botto(r, c, dur, f0=140, f1=48, tau_sub=0.12, detriti=None, quanti=18, lv_det=-13, tau_rim=0.35, lv_rim=-11,
          drive=2.0, stanza=0.55):
    """Esplosione a strati: schiocco, registrazione vera, colpo grave, rottami, rimbombo."""
    tr = transiente(r, 1400 * r.uniform(0.8, 1.3), 11000, 0.008, 0.09)
    crepa = filtro(rumore(0.25, r), 'bp', [700, 5000], 2) * env_exp(0.25, 0.045, 0.001)
    s = sub(min(dur, tau_sub * 7), f0, f1, tau_sub * 0.45, tau_sub, (1, 0.6, 0.35), 3.0, 0.001)
    strati = [(c, 0), (tr, -5), (crepa, -9), (s, -3), (rimbombo(r, dur, tau_rim), lv_rim, 0.02)]
    if detriti:
        d = grani(dur, detriti, r, quanti, t0=0.09, tau=dur * 0.22, lung=(0.03, 0.14))
        strati.append((d, lv_det))
    y = mix(dur, *strati)
    y = satura(eq(eq(y, 330, 2.5, 0.7), 3000, 1.5, 0.8), drive, 0.07)
    y = comprimi(y, -15, 3.0, 2, 120)
    y = riverbero(y, stanza, 0.65, 0.10, 0.0)
    return y


def piccola():
    evento('esplosione_piccola')
    V = [(EX + 'Grenade explodes', 0.03, -0.5), (EX + 'Hand grenade', 0.03, 1.5), (EX + 'Hand grenade', 1.62, 3.0),
         (EX + 'Dull explosion', 0.0, 1.0), (G3, 7.87, 2.0), (EX + 'with falling debris', 0.01, 0.0)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('piccola', i)
        dur = 0.82 + 0.05 * (i % 4)
        c = corpo(k, t, dur, semi, 0.09, 0.19)
        y = botto(r, c, dur, f0=185 - 9 * i, f1=62, tau_sub=0.075 + 0.006 * (i % 3), detriti=rottami('metallo' if i % 2 else 'legno'),
                  quanti=8 + i, lv_det=-14, tau_rim=0.18, lv_rim=-14, stanza=0.35 + 0.03 * i)
        colpo(f'esplosione_piccola_{i}', y, -18, coda=0.3, rilascio=0.07)


def media():
    evento('esplosione_media')
    V = [(EX + 'Single explosion; medium', 0.09, 0.0), (EX + 'Single heavy explosions 2', 0.02, -1.0), (R06, 3.17, 1.0),
         (EX + 'Heavy explosion with rev', 0.30, -2.0), (EX + 'bomb or shell', 0.04, 0.5), (G30, 48.65, -1.0)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('media', i)
        dur = 1.55 + 0.07 * (i % 4)
        c = corpo(k, t, dur, semi, 0.18, 0.40)
        y = botto(r, c, dur, f0=145 - 6 * i, f1=46, tau_sub=0.15 + 0.012 * (i % 3), detriti=rottami('metallo' if i % 2 == 0 else 'legno'),
                  quanti=18 + 2 * i, lv_det=-13, tau_rim=0.40, stanza=0.5 + 0.03 * i)
        colpo(f'esplosione_media_{i}', y, -16, coda=0.55, rilascio=0.1)


def grande():
    evento('esplosione_grande')
    V = [(EX + 'Large explosion with', 0.05, 0.0), (EX + 'Violent', 0.60, -1.0), (R48, 1.16, -1.5),
         (EX + 'Several large', 31.17, -2.0), (EX + 'Dynamite', 0.05, -3.0)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('grande', i)
        dur = 2.7 + 0.1 * i
        c = corpo(k, t, dur, semi, 0.35, 0.8)
        y = botto(r, c, dur, f0=118 - 6 * i, f1=34, tau_sub=0.36, detriti=rottami('metallo'), quanti=36 + 3 * i, lv_det=-11,
                  tau_rim=0.85, lv_rim=-9, drive=2.2, stanza=0.68)
        # un secondo schianto, subito dietro, dà massa
        c2 = corpo(G3 if i % 2 else EX + 'Grenade explodes', 1.3 if i % 2 else 0.03, 0.9, -5.0 + i, 0.05, 0.2)
        y = mix(len(y) / SR, (y, 0), (c2, -10, 0.13 + 0.025 * i))
        colpo(f'esplosione_grande_{i}', y, -14, coda=1.0, rilascio=0.14, taglio=34)


def boss():
    evento('esplosione_boss')
    # L'agonia del boss nel gioco dura 2,8 s: lì cade il colpo finale, che poi lascia il posto alla fanfara.
    # (quando, tipo, sorgente, istante, semitoni, livello)
    V = [
        [(0.0, EX + 'Grenade explodes', 0.03, -2, -5), (0.42, R06, 9.77, -1, -4), (0.95, EX + 'Single heavy explosions 1', 0.03, -3, -3),
         (1.6, EX + 'Several large', 46.96, -1, -4), (2.8, R53, 0.17, -4, 0)],
        [(0.0, EX + 'Heavy explosions; 2', 5.22, 0, -4), (0.55, EX + 'Hand grenade', 0.8, -4, -6), (0.9, G30, 40.86, -1, -3),
         (1.55, EX + 'Single explosion; medium', 0.09, -2, -4), (2.15, EX + 'Heavy explosions; 2', 0.13, -3, -3),
         (2.8, R52, 0.16, -3, 0)],
        [(0.0, R07, 4.22, -1, -4), (0.7, EX + 'Single heavy explosions 2', 0.02, -4, -3), (1.2, R07, 12.57, -2, -3),
         (1.75, EX + 'Grenade explodes', 0.03, -6, -6), (2.8, EX + 'Violent', 12.65, -4, 0)],
    ]
    for i, catena in enumerate(V, 1):
        r = rng('boss', i)
        dur = 5.4
        strati = []
        for j, (q, k, t, semi, lv) in enumerate(catena):
            ultimo = j == len(catena) - 1
            d = dur - q if ultimo else 1.5
            c = corpo(k, t, d, semi, 0.7 if ultimo else 0.2, 1.1 if ultimo else 0.4)
            b = botto(r, c, d, f0=130 - 8 * j if not ultimo else 105, f1=30 if ultimo else 45, tau_sub=0.55 if ultimo else 0.14,
                      detriti=rottami('metallo') if ultimo else None, quanti=60, lv_det=-10, tau_rim=1.1 if ultimo else 0.3,
                      lv_rim=-8, stanza=0.6)
            strati.append((b, lv, q))
        # lamiere che cedono sotto la catena
        travi = intona(pezzo(TRAVI, [2.6, 10.3, 31.0][i - 1], 4.5, 1.0, False), -5 - i)[:n_(dur - 0.6)]
        travi = sfuma(travi, 0.4, 1.5)
        strati.append((travi, -13, 0.5))
        strati.append((grani(dur, rottami('metallo'), r, 40, t0=catena[-1][0] + 0.3, tau=0.8, semi=(-9, 2)), -14, 0.0))
        strati.append((rimbombo(r, dur, 2.2, 260), -12, 0.1))
        y = mix(dur, *strati)
        y = comprimi(satura(y, 1.7, 0.04), -14, 3, 3, 180)
        dopo = np.maximum(np.arange(len(y)) / SR - catena[-1][0] - 0.5, 0.0)
        y = y * 10 ** (-12 * dopo / 20)
        colpo(f'esplosione_boss_{i}', y, -12, coda=1.5, rilascio=0.18, taglio=34)


def acqua():
    evento('esplosione_acqua')
    DC = EX + 'Depth charge'
    SPL = 'SSE_Library_BULLETS/Bullets hitting water'
    V = [(DC, 0.53, 1.0, 4.215, -8), (DC, 5.63, 2.5, 13.66, -10), (DC, 18.37, 0.0, 0.95, -9), (EX + 'Underwater expl', 6.71, 3.0, 16.68, -7)]
    for i, (k, t, semi, ts, semis) in enumerate(V, 1):
        r = rng('acqua', i)
        dur = 1.9 + 0.1 * i
        c = corpo(k, t, dur, semi, 0.25, 0.55)
        spl = intona(pezzo(SPL, ts, 0.9, 1.0), semis)[:n_(1.1)]
        # colonna d'acqua: sale frusciando e ricade a gocce
        tv = t_(dur)
        colonna = filtro(rumore(dur, r), 'bp', [500 + 60 * i, 7500], 2) * np.minimum(1, tv / (0.10 + 0.02 * i)) * np.exp(-tv / 0.42)
        pioggia = filtro(rumore(dur, r), 'bp', [1500, 9000], 2)
        gocce = np.zeros(len(tv))
        for _ in range(260):
            p = n_(min(dur - 0.02, 0.35 + r.gamma(2.5, 0.16)))
            L = n_(r.uniform(0.002, 0.007))
            gocce[p:p + L] += pioggia[p:p + L][:len(gocce) - p] * r.uniform(0.2, 1) * np.hanning(L)[:len(gocce) - p]
        gocce *= np.exp(-np.maximum(0, tv - 0.6) / 0.45)
        y = mix(dur, (c, 0), (spl, -5, 0.015), (transiente(r, 900, 6000, 0.012, 0.1), -9), (sub(0.9, 115 - 6 * i, 38, 0.07, 0.22, (1, 0.6, 0.35), 3.0), -3),
                (colonna, -8, 0.03), (gocce, -12))
        y = comprimi(satura(y, 1.7, 0.05), -16, 2.5, 3, 130)
        y = riverbero(y, 0.55, 0.55, 0.09, 0.0)
        colpo(f'esplosione_acqua_{i}', y, -18, coda=0.6, rilascio=0.1)


def bomba():
    evento('bomba_giocatore')
    V = [[(R52, 0.16, -3.0, 0.0, 0), (EX + 'Several large', 56.25, -4.0, 0.0, -3), (EX + 'Grenade explodes', 0.03, -6.0, 0.0, -6),
          (R06, 24.32, -2.0, 0.55, -6)],
         [(EX + 'Violent', 0.60, -3.0, 0.0, 0), ('GOLD_TAPE_33/G33-24', 3.3, -2.0, 0.0, -2), (R07, 40.13, -5.0, 0.04, -3),
          (EX + 'Single heavy explosions 1', 0.03, -7.0, 0.0, -5)]]
    for i, strati_c in enumerate(V, 1):
        r = rng('bomba', i)
        dur = 3.7 + 0.15 * i
        strati = [(corpo(k, t, dur - q, semi, 0.9, 1.0), lv, q) for k, t, semi, q, lv in strati_c]
        base = mix(dur, *strati)
        y = botto(r, base, dur, f0=95 - 8 * i, f1=26, tau_sub=0.75, detriti=rottami('metallo' if i == 1 else 'legno'), quanti=70,
                  lv_det=-12, tau_rim=1.3, lv_rim=-6, drive=2.4, stanza=0.8)
        # onda d'urto che si allarga
        tv = t_(dur)
        onda = filtro(rumore(dur, r), 'bp', [180, 1400], 2) * np.minimum(1, tv / 0.12) * np.exp(-tv / 0.6)
        y = mix(dur, (y, 0), (onda, -11, 0.05))
        y = comprimi(satura(y, 1.5), -15, 3, 4, 200)
        colpo(f'bomba_giocatore_{i}', y, -12, coda=1.4, rilascio=0.2, taglio=32)


def metallo():
    evento('impatto_metallo')
    V = [(BERS, 1.62, 3.0), (BERS, 5.34, 6.0), (INC, 7.73, 4.0), (INC, 9.63, 7.0), (MHIT, 0.57, 5.0), (MHIT, 5.14, 8.5),
         (MISC, 2.24, 2.0), (BERS, 2.84, 9.0)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('metallo', i)
        dur = 0.09 + 0.012 * (i % 4)
        c = corpo(k, t, dur, semi, 0.012, 0.028)
        tr = transiente(r, 3000, 12000, 0.0018, 0.02)
        toc = sub(0.05, 420 + 30 * i, 230, 0.008, 0.012, (1, 0.3, 0), 1.2)
        y = mix(dur + 0.015, (c, 0), (tr, -6), (toc, -10))
        colpo(f'impatto_metallo_{i}', satura(y, 1.4), -25, coda=0.045, rilascio=0.03, taglio=180)


def corazza():
    evento('impatto_corazza')
    RIC = 'SSE_Library_BULLETS/Rifle ricochets'
    BON = 'SSE_Library_BULLETS/from Bonanza'
    V = [(RIC, 0.19, 0.0, INC, 7.73, -4), (RIC, 3.61, -1.0, INC, 9.63, -5), (BON, 8.47, 1.0, MISC, 4.25, -5),
         (BON, 10.66, 3.0, MHIT, 2.90, -8), (RIC, 5.19, 2.0, BERS, 5.34, -4)]
    for i, (k, t, semi, km, tm, sm) in enumerate(V, 1):
        r = rng('corazza', i)
        ric = corpo(k, t, 0.42 + 0.015 * i, semi, 0.07, 0.16)
        clang = corpo(km, tm, 0.3, sm, 0.02, 0.08)
        s = sub(0.12, 260 - 10 * i, 110, 0.015, 0.03, (1, 0.6, 0.3), 2.0)
        y = mix(0.45 + 0.012 * i, (clang, 0), (ric, -3, 0.008), (transiente(r, 2500, 11000, 0.0025), -6), (s, -7))
        colpo(f'impatto_corazza_{i}', satura(y, 1.5), -22, coda=0.14, rilascio=0.05, taglio=90)


def klaxon(dur, f, r):
    """Cicalino di bordo: lamella che vibra (armoniche con ampiezza 1/k, martelletto a 38 Hz), non un bip."""
    t = t_(dur)
    fase = 2 * np.pi * np.cumsum(f * (1 + 0.012 * np.sin(2 * np.pi * 38 * t))) / SR
    x = sum(np.sin(k * fase + r.uniform(0, 6.3)) / k for k in range(1, 9))
    x *= 0.7 + 0.3 * np.sin(2 * np.pi * 38 * t)
    x = eq(eq(filtro(x, 'bp', [280, 4200], 2), 900, 5, 1.5), 2300, 4, 2.0)
    return sfuma(norm(x), 0.008, 0.04)


def colpito():
    evento('giocatore_colpito')
    CR = 'SSE_Library_DESTRUCTION/Big heavy car crash'
    SW = 'SSE_Library_DESTRUCTION/side swipes'
    SC = 'SSE_Library_METAL/sideswiping'
    V = [(CR, 0.79, 0.0, SC, 0.02, 395), (SW, 40.25, 2.0, SC, 1.16, 350), (CR, 1.36, -1.5, SW, 42.79, 440)]
    for i, (k, t, semi, k2, t2, f) in enumerate(V, 1):
        r = rng('colpito', i)
        a = corpo(k, t, 0.6, semi, 0.15, 0.2)
        b = corpo(k2, t2, 0.55, -2.0 + i, 0.1, 0.18)
        al = np.concatenate([klaxon(0.17, f, r), np.zeros(n_(0.06)), klaxon(0.22, f, r)])
        y = mix(0.92 + 0.02 * i, (a, 0), (b, -4, 0.03), (transiente(r, 1800, 10000, 0.006, 0.05), -4),
                (sub(0.35, 165 - 10 * i, 50, 0.04, 0.09, (1, 0.6, 0.35), 3.0), -2),
                (grani(0.8, [pezzo(CADUTA, 0.0, 2.5, 1.0, False)], r, 9, 0.06, 0.15), -14), (al, -9, 0.30))
        y = comprimi(satura(y, 1.8, 0.05), -14, 3, 2, 80)
        colpo(f'giocatore_colpito_{i}', y, -14, coda=0.1, rilascio=0.07)


def abbattuto():
    evento('giocatore_abbattuto')
    MOT = ['Red_Library_Aircraft_Props/R02-40', 'SSE_Library_AIRCRAFT/sputters; dive']
    for i in (1, 2):
        r = rng('abbattuto', i)
        dur = [2.85, 3.0][i - 1]
        schianto_t = [1.75, 1.95][i - 1]
        # motore che tossisce e cala di giri
        sorg = pezzo(MOT[i - 1], [20.0, 1.0][i - 1], 4.5, 0.8, False)
        n = n_(schianto_t + 0.15)
        vel = np.linspace(1.12, 0.62, n)
        mot = leggi_a(sorg, vel)
        tv = np.arange(n) / SR
        singhiozzo = np.ones(n)
        q = 0.18
        while q < schianto_t:
            a = n_(q); L = n_(r.uniform(0.035, 0.09))
            singhiozzo[a:a + L] = 0.12
            q += r.uniform(0.11, 0.26)
        singhiozzo = np.convolve(singhiozzo, np.ones(200) / 200, 'same')
        mot = sfuma(norm(mot) * singhiozzo * np.clip(1.1 - 0.5 * tv / schianto_t, 0, 1), 0.01, 0.1)
        # sibilo della picchiata che sale
        f = [420, 520][i - 1] * (1 + 1.5 * (tv / tv[-1]) ** 1.7)
        urlo = sum(np.sin(k * 2 * np.pi * np.cumsum(f * (1 + 0.01 * np.sin(2 * np.pi * 23 * tv))) / SR) / k ** 1.5 for k in (1, 2, 3))
        aria = filtro(rumore(n / SR, r), 'bp', [700, 3000], 2)[:n]
        sal = (tv / tv[-1]) ** 1.6
        urlo = sfuma(norm(urlo) * sal, 0.05, 0.05)
        aria = sfuma(norm(aria) * sal, 0.05, 0.05)
        c = corpo(EX + ('Violent' if i == 1 else 'Large explosion with'), 0.60 if i == 1 else 0.05, dur - schianto_t, -3.0, 0.3, 0.45)
        fine = botto(r, c, dur - schianto_t, f0=130, f1=36, tau_sub=0.3, detriti=rottami('metallo'), quanti=30, tau_rim=0.5, lv_rim=-9)
        inizio = corpo('SSE_Library_DESTRUCTION/Big heavy car crash', 0.79, 0.5, -1.0 - i, 0.1, 0.12)
        y = mix(dur, (inizio, -2), (transiente(r, 1600, 9000, 0.008, 0.08), -5), (sub(0.4, 150, 48, 0.05, 0.11, (1, 0.6, 0.35), 3.0), -4),
                (mot, -5, 0.05), (urlo, -12), (aria, -13), (fine, 0, schianto_t))
        y = comprimi(satura(y, 1.6, 0.04), -16, 3, 3, 120)
        colpo(f'giocatore_abbattuto_{i}', y, -12, coda=0.7, rilascio=0.12, taglio=34)


def tutto():
    for f in (piccola, media, grande, boss, acqua, bomba, metallo, corazza, colpito, abbattuto):
        f()


if __name__ == '__main__':
    tutto()
