"""Le nove mosse speciali nate col negozio dei poteri (docs/POTERI.md). Tutto sintetico: nessuna registrazione, nessun credito da dare."""
import numpy as np
from lib import *
from gen_capitoli import evento, fm, bolle
from gen_arsenale import spazza, colata, tonfo, squillo


def fischio(r, f0, f1, dur, tau):
    """Lama d'aria: una banda stretta che scende e un filo di metallo sopra."""
    aria = spazza(rumore(dur, r), f0, f1, 2.4, 0.7) * env_exp(dur, tau, 0.004)
    filo = fm(colata(f0 * 0.55, f1 * 0.9, tau * 0.7, dur), 2.76, 0.7, dur) * env_exp(dur, tau * 0.6, 0.002)
    return mix(dur, (aria, 0), (filo, -9))


def guard():
    evento('arma_mossa_guard')      # la scorta arriva: due squilli da campo e tre motori che si mettono in cerchio
    r = rng('arma_mossa_guard')
    dur = 2.3
    y = [(squillo(f, d, r, 0.2), -4 - k, q) for k, (f, d, q) in enumerate(((392.0, 0.4, 0.0), (523.3, 0.4, 0.13), (659.3, 1.1, 0.26)))]
    for k, q in enumerate((0.25, 0.6, 0.95)):
        d = 1.2
        u = t_(d) - 0.42
        giri = 96.0 * (1 + 0.12 * k) * (1.0 - 0.13 * np.tanh(u / 0.14))
        motore = sum(a * np.sin(2 * np.pi * np.cumsum(giri * h) / SR + h) for h, a in ((1, 0.5), (2, 1), (3, 0.8), (4, 0.7), (6, 0.5), (8, 0.35)))
        motore = satura(motore * (0.7 + 0.3 * filtro(rumore(d, r), 'lp', 60, 1)), 2.2) * (0.04 + 0.96 / (1 + (u / 0.2) ** 2)) * np.clip((d - t_(d)) / 0.2, 0, 1)
        y += [(filtro(motore, 'lp', 2400, 2), -4, q), (spazza(rumore(d, r), 700, 1900, 2.0) * np.exp(-(u / 0.17) ** 2), -5 - k, q)]
    colpo('arma_mossa_guard_1', filtro(riverbero(satura(mix(dur, *y), 1.5), 0.6, 0.45, 0.13, 0.0), 'lp', 7000, 2), -16, coda=0.5, rilascio=0.12, taglio=50)


def slash():
    evento('arma_mossa_slash')      # la spada esce dal fodero, un istante di silenzio, cinque tagli
    r = rng('arma_mossa_slash')
    fodero = spazza(rumore(0.34, r), 900, 7200, 2.6, 0.8) * np.linspace(0.15, 1, n_(0.34)) ** 1.6
    lama = sum(a * np.sin(2 * np.pi * f * t_(1.1)) * np.exp(-t_(1.1) / d) for f, a, d in ((1174.7, 1, 0.32), (1769.0, 0.6, 0.24), (2637.0, 0.45, 0.17), (3951.0, 0.25, 0.1)))
    y = [(fodero, -5), (lama * np.minimum(1, t_(1.1) / 0.002), -7, 0.3)]
    for k in range(5):
        q = 0.42 + 0.29 * k
        y += [(fischio(r, 5200 - 350 * k, 700, 0.36, 0.075), -1, q), (tonfo(r, 300, 92, 0.05, 0.25), -5, q + 0.05), (transiente(r, 2500, 11000, 0.004, 0.05), -4, q + 0.04)]
    colpo('arma_mossa_slash_1', filtro(riverbero(satura(mix(2.1, *y), 1.6), 0.6, 0.4, 0.14, 0.0), 'lp', 9000, 2), -16, coda=0.4, rilascio=0.1, taglio=60)


def dragon():
    evento('arma_mossa_dragon')      # un gong, poi la gola del drago che sale con lui
    r = rng('arma_mossa_dragon')
    dur = 2.9
    tv = t_(2.6)
    gong = sum(a * np.sin(2 * np.pi * 110.0 * k * tv + 0.5 * np.sin(2 * np.pi * 3.1 * tv)) * np.exp(-tv / d) * (1 - np.exp(-tv / (0.004 + 0.05 * (k > 2))))
               for k, a, d in ((1, 1, 1.1), (1.52, 0.6, 0.9), (2.0, 0.7, 0.8), (2.73, 0.6, 0.6), (3.62, 0.45, 0.5), (4.9, 0.35, 0.35), (6.7, 0.2, 0.2)))
    d = 1.9
    u = t_(d) / d
    tono = 92.0 * (1 + 1.1 * np.sin(np.pi * u ** 0.7)) * (1 + 0.02 * filtro(rumore(d, r), 'lp', 25, 1))
    voce = np.tanh(3.0 * np.sin(2 * np.pi * np.cumsum(tono) / SR) + 1.6 * np.sin(2 * np.pi * np.cumsum(tono * 1.5) / SR)) + 0.9 * filtro(rumore(d, r), 'bp', [250, 2600], 1)
    gola = sum(g * filtro(voce, 'bp', [f * 0.8, f * 1.25], 2) for f, g in ((420, 1.0), (980, 0.8), (2100, 0.45)))
    gola = gola * np.sin(np.pi * u) ** 0.7 * (0.75 + 0.25 * np.sign(np.sin(2 * np.pi * np.cumsum(tono / 3) / SR)))
    y = mix(dur, (gong, -2), (tonfo(r, 260, 55, 0.25, 0.9), -1), (norm(gola), 0, 0.3), (spazza(rumore(d, r), 300, 2600, 1.8) * np.sin(np.pi * u) ** 1.5, -8, 0.35))
    colpo('arma_mossa_dragon_1', filtro(riverbero(satura(y, 1.7, 0.03), 0.85, 0.35, 0.18, 0.0), 'lp', 7000, 2), -15, coda=0.7, rilascio=0.14, taglio=45)


def tide():
    evento('arma_mossa_tide')      # il mare si tira indietro, si alza e si rovescia due volte
    r = rng('arma_mossa_tide')
    dur = 2.9
    y = [(spazza(rumore(0.3, r), 2600, 400, 1.6) * np.linspace(0.2, 1, n_(0.3)), -9)]
    for k, q in enumerate((0.18, 1.05)):
        d = 1.7
        u = t_(d)
        gonfia = np.minimum(1, u / 0.45) ** 1.6 * np.exp(-np.maximum(0, u - 0.5) / 0.42)
        massa = spazza(rumore(d, r), 160, 900, 1.2, 0.8) * gonfia
        schiuma = filtro(rumore(d, r), 'bp', [1500, 6500], 1) * np.minimum(1, u / 0.5) ** 3 * np.exp(-np.maximum(0, u - 0.52) / 0.3)
        y += [(massa, -k, q), (schiuma, -9 - k, q), (tonfo(r, 210, 58, 0.24, 0.8), -1 - k, q + 0.46), (bolle(1.0, r, 26, 220, 1100, 0.3), -9 - k, q + 0.5)]
    colpo('arma_mossa_tide_1', filtro(riverbero(satura(mix(dur, *y), 1.6), 0.8, 0.45, 0.16, 0.0), 'lp', 7500, 2), -15, coda=0.7, rilascio=0.14, taglio=42)


def rift():
    evento('arma_mossa_rift')      # la luce cade dentro: tutto scende di tono e gira sempre più in fretta
    r = rng('arma_mossa_rift')
    dur = 2.8
    d = 2.5
    u = t_(d) / d
    giro = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(3.0 + 11.0 * u ** 2) / SR)
    coro = sum(a * fm(f * (1.0 - 0.45 * u ** 1.3), 1.414, 1.2 + 1.6 * u, d) for f, a in ((233.1, 1), (311.1, 0.8), (466.2, 0.6), (622.3, 0.35)))
    coro *= (0.35 + 0.65 * giro) * np.minimum(1, t_(d) / 0.03) * (1 - u) ** 0.6
    risucchio = spazza(rumore(d, r), 5600, 240, 2.2, 0.7) * (0.3 + 0.7 * giro) * (1 - u) ** 0.8
    y = mix(dur, (coro, 0, 0.05), (risucchio, -5, 0.05), (tonfo(r, 340, 40, 0.4, 1.3), 1), (fm(colata(3600, 180, 0.16, 0.9), 1.5, 1.4, 0.9) * env_exp(0.9, 0.2, 0.001), -6))
    colpo('arma_mossa_rift_1', filtro(riverbero(satura(y, 1.6), 0.85, 0.3, 0.2, 0.05), 'lp', 7000, 2), -15, coda=0.7, rilascio=0.14, taglio=40)


def rain():
    evento('arma_mossa_rain')      # razzi che partono lontano in fila, e il fischio di quelli che arrivano
    r = rng('arma_mossa_rain')
    y = [(tonfo(r, 240, 66, 0.12), -1)]
    for k in range(8):
        q = 0.105 * k
        soffio = spazza(rumore(0.45, r), 420 + 60 * k, 2600, 1.6) * env_exp(0.45, 0.11, 0.006)
        y += [(soffio, -3 - 0.4 * k, q), (sub(0.16, 300 + 18 * k, 110, 0.02, 0.05, (1, 0.6, 0.3), 2.4), -3, q), (transiente(r, 900, 6000, 0.006, 0.05), -7, q)]
    for k, q in enumerate((0.7, 0.95, 1.15)):
        d = 0.75
        fischia = fm(2300.0 - 1500.0 * (t_(d) / d) ** 1.4 + 90 * k, 1.0, 0.25, d) * np.sin(np.pi * t_(d) / d) ** 1.2
        y += [(fischia, -11 - k, q), (tonfo(r, 230 - 15 * k, 62, 0.13), -2 - k, q + d - 0.05)]
    colpo('arma_mossa_rain_1', filtro(riverbero(satura(mix(2.2, *y), 1.7, 0.03), 0.65, 0.45, 0.15, 0.0), 'lp', 8000, 2), -16, coda=0.5, rilascio=0.12, taglio=48)


def ice():
    evento('arma_mossa_ice')      # il freddo corre sul metallo: crepe fitte, cristalli e un colpo di ferro
    r = rng('arma_mossa_ice')
    dur = 2.6
    y = [(spazza(rumore(1.2, r), 7600, 1400, 2.0, 0.6) * env_exp(1.2, 0.3, 0.01), -7), (tonfo(r, 270, 60, 0.18, 0.7), 0)]
    for q in np.sort(0.9 * r.random(46) ** 1.5):
        f = float(r.uniform(1100, 3900))
        crepa = filtro(rumore(0.06, r), 'bp', [f * 0.7, min(f * 1.6, 9000)], 2) * env_exp(0.06, 0.006, 0.0004)
        y.append((norm(crepa), float(r.uniform(-15, -6)), float(q)))
    for k, f in enumerate((1318.5, 1760.0, 2093.0, 2637.0, 1568.0)):
        cristallo = (np.sin(2 * np.pi * f * t_(1.5)) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t_(1.5))) * np.exp(-t_(1.5) / 0.33) * np.minimum(1, t_(1.5) / 0.003)
        y.append((cristallo, -10 - k, 0.12 + 0.13 * k))
    ferro = sum(a * np.sin(2 * np.pi * 196.0 * k * t_(1.8)) * np.exp(-t_(1.8) / d) for k, a, d in ((1, 1, 0.6), (2.41, 0.8, 0.4), (3.9, 0.5, 0.25), (5.7, 0.3, 0.14)))
    y.append((ferro * np.minimum(1, t_(1.8) / 0.002), -4, 0.02))
    colpo('arma_mossa_ice_1', filtro(riverbero(satura(mix(dur, *y), 1.4), 0.85, 0.25, 0.2, 0.0), 'lp', 9500, 2), -16, coda=0.7, rilascio=0.12, taglio=50)


def cyclone():
    evento('arma_mossa_cyclone')      # il vento che gira: due bande che si rincorrono, con un brontolio sotto
    r = rng('arma_mossa_cyclone')
    dur = 2.8
    d = 2.6
    u = t_(d) / d
    y = [(tonfo(r, 220, 56, 0.22, 0.8), -1)]
    for k, (basso, alto) in enumerate(((260, 1300), (520, 2600))):
        fase = 2 * np.pi * np.cumsum(1.6 + 2.2 * u + 0.5 * k) / SR + k * 1.9
        vento = np.zeros(n_(d) + 512)
        x = rumore(d, r)
        for i in range(0, n_(d), 256):      # la banda sale e scende col giro
            f = basso * (alto / basso) ** (0.5 + 0.5 * np.sin(fase[i]))
            s = filtro(np.pad(x[max(0, i - 256):i + 512], (max(0, 256 - i), 0)), 'bp', [f / 1.35, f * 1.35], 1)[256:]
            vento[i:i + 512] += np.pad(s, (0, 512 - len(s))) * np.hanning(513)[:512]
        vento = norm(vento[:n_(d)]) * (0.45 + 0.55 * np.sin(fase) ** 2) * np.minimum(1, t_(d) / 0.12) * (1 - u) ** 0.5
        y.append((vento, -4 * k, 0.03))
    y.append((satura(filtro(rumore(d, r), 'bp', [70, 260], 2), 2.5) * np.minimum(1, t_(d) / 0.3) * (1 - u) ** 0.7, -5))
    colpo('arma_mossa_cyclone_1', filtro(riverbero(satura(mix(dur, *y), 1.6), 0.75, 0.4, 0.15, 0.0), 'lp', 7000, 2), -15, coda=0.7, rilascio=0.14, taglio=45)


def bloom():
    evento('arma_mossa_bloom')      # un giro di valzer su un carillon, e il fruscio dei petali
    r = rng('arma_mossa_bloom')
    dur = 2.7
    y = [(tonfo(r, 230, 80, 0.1), -4), (spazza(rumore(2.0, r), 900, 5200, 1.8) * np.sin(np.pi * t_(2.0) / 2.0) ** 1.4, -9)]
    for k, (f, q) in enumerate(((440.0, 0.0), (659.3, 0.16), (880.0, 0.32), (740.0, 0.48), (987.8, 0.64), (1318.5, 0.80), (1108.7, 0.96), (1760.0, 1.14))):
        d = 1.3
        nota = sum(a * np.sin(2 * np.pi * f * h * t_(d)) * np.exp(-t_(d) / (0.42 / h)) for h, a in ((1, 1), (2.0, 0.35), (3.01, 0.3), (5.4, 0.12))) * np.minimum(1, t_(d) / 0.002)
        y.append((nota, -3 - 0.4 * k, q))
        if k % 3 == 0:
            y.append((sub(0.4, f * 0.5, f * 0.5, 0.1, 0.14, (1, 0.5, 0.25), 1.6), -5, q))
    colpo('arma_mossa_bloom_1', filtro(riverbero(satura(mix(dur, *y), 1.3), 0.85, 0.35, 0.22, 0.05), 'lp', 8000, 2), -17, coda=0.7, rilascio=0.12, taglio=60)


def tutto():
    for f in (guard, slash, dragon, tide, rift, rain, ice, cyclone, bloom):
        f()


if __name__ == '__main__':
    import sys
    for f in sys.argv[1:] or ['tutto']:
        globals()[f]()
