"""Armi raccolte in volo, mosse speciali e colpi con più corpo (docs/ARMI.md).
Raggio e fiamma non hanno un ciclo: sono colpi brevi e diversi fra loro, che `game_audio.gd` suona a intervalli mai uguali."""
import numpy as np
from lib import *
import lib
from gen_capitoli import evento, voce, cade, scivola, fm

FI = 'SSE_Library_FIRE/'
EL = 'Library_ELECTRICITY/'
EX = 'SSE_Library_EXPLOSIONS/'
GU = 'SSE_Library_GUNS/'
TU = 'SSE_Library_WEATHER/'
SW = 'SSE_Library_SWOOSHES/'
P51 = 'GOLD_TAPE_04/G04-03'
SMORZATA = EX + '2 small muffled'
SORDA = EX + 'Dull explosion'
SECCA = EX + 'Heavy sharp'
DETRITI = EX + 'Explosion with falling'
LATTA = 'SSE_Library_DOORS/Elevator doors'
TESLA = EL + 'Tesla coil sparking'
ARCO = EL + 'Electrical arcing and sparking'
SCINTILLE = EL + 'Huge hissing electric'
FULMINE = EL + 'Machine made electrical'


def spazza(x, da, a, q=1.2, curva=1.0):
    """Banda che si sposta da `da` ad `a` hertz lungo il suono: un soffio che si apre o si chiude."""
    n = len(x)
    out = np.zeros(n + 512)
    fin = np.hanning(513)[:512]
    for i in range(0, n, 256):
        f = da * (a / da) ** ((i / n) ** curva)
        s = np.pad(x[max(0, i - 256):i + 512], (max(0, 256 - i), 0))
        s = filtro(s, 'bp', [f / q, min(f * q, 19000)], 1)[256:]
        s = np.pad(s, (0, 512 - len(s)))
        out[i:i + 512] += s * fin
    return norm(out[:n])


def colata(f0, f1, tau, dur):
    """Curva di tono che cade da `f0` a `f1` hertz."""
    return f1 + (f0 - f1) * np.exp(-t_(dur) / tau)


def tonfo(r, f0=230, f1=78, tau=0.1, dur=0.4):
    """Il colpo basso. Il fondamentale lo sente chi ha le cuffie; sull'altoparlante di un telefono lo portano il legno e le armoniche,
    fra 300 e 900 Hz, che durano un terzo: se restassero quanto il basso sarebbero un ronzio."""
    basso = sub(dur, f0, f1, 0.035, tau, (1, 0.25, 0.1), 1.5)
    nocca = sub(dur, f0 * 2.3, f1 * 3.6, 0.02, tau * 0.38, (1, 0.5, 0.3), 2.6)
    legno = filtro(rumore(dur, r), 'bp', [380, 950], 2) * env_exp(dur, tau * 0.36, 0.001)
    return mix(dur, (basso, 0), (nocca, 0), (legno, 0), (transiente(r, 900, 4200, 0.004, 0.04), -9))


def sparo(r, dur=0.12):
    """Un colpo di mitragliatrice leggera, tutto di sintesi: lo schiocco, la canna che risuona e il gas che si spegne."""
    canna = sum(filtro(rumore(dur, r), 'bp', [f / 1.25, f * 1.25], 2) * g for f, g in ((230, 1.0), (430, 1.25), (880, 1.5), (1750, 0.6)))
    gas = filtro(rumore(dur, r), 'bp', [900, 4200], 1) * env_exp(dur, 0.011, 0.0004)
    return norm(norm(canna * env_exp(dur, 0.019, 0.0006)) + 0.6 * norm(gas))


def schianto(r, dur=0.5):
    """La scarica di un fulmine vicino, tutta di sintesi: una manciata di strappi sempre più radi sopra al rombo che si apre."""
    y = filtro(rumore(dur, r), 'bp', [90, 1400], 1) * env_exp(dur, 0.09, 0.002)
    for k in range(14):
        t = 0.2 * r.random() ** 2.2
        n = n_(t)
        q = dur - t
        f = 700 * 2 ** (2.6 * r.random())
        y[n:] += (filtro(rumore(q, r), 'bp', [f / 1.8, f * 1.8], 1) * env_exp(q, 0.006 + 0.02 * r.random(), 0.0004))[:len(y) - n] * (1.6 - 5 * t)
    return norm(y)


# ---------------------------------------------------------------- armi raccolte
def armi():
    evento('arma_laser')      # un colpo di luce rotondo che si chiude: quattro note, così non è mai lo stesso ronzio
    for i, f in enumerate((220.0, 246.9, 196.0, 293.7), 1):
        r = rng('arma_laser', i)
        dur = 0.36
        tv = t_(dur)
        corpo = sum(a * fm(f * d * (1 + 1.6 * np.exp(-tv / 0.018)), 1.0, 2.6 * np.exp(-tv / 0.07), dur) for d, a in ((1, 1), (1.5, 0.6), (2.01, 0.5)))
        corpo *= env_exp(dur, 0.09, 0.002)
        luce = fm(colata(5200, 1500, 0.05, dur), 1.5, 0.8, dur) * env_exp(dur, 0.035, 0.001)
        y = mix(0.38, (corpo, 0), (luce, -9), (spazza(rumore(0.3, r), 6000, 900) * env_exp(0.3, 0.06, 0.002), -13), (sub(0.25, 260, 90, 0.03, 0.06, (1, 0.6, 0.3), 2.2), -3))
        y = riverbero(satura(y, 1.4), 0.45, 0.4, 0.13, 0.05)
        colpo(f'arma_laser_{i}', filtro(y, 'lp', 7500, 2), -21, coda=0.12, rilascio=0.05, taglio=70)

    evento('arma_sfrigolio')      # dove il raggio o la fiamma toccano: una manciata di scintille e poi niente
    scin = [filtro(voce(SCINTILLE, 0.18, 0.5), 'hp', 900, 2), filtro(voce(ARCO, 7.0, 0.8), 'hp', 1100, 2), filtro(voce(FI + 'Dynamic fuse', 0.88, 0.8), 'hp', 1400, 2)]
    fatti = []
    for i in range(1, 5):
        r = rng('arma_sfrigolio', i)
        y = mix(0.26, (grani(0.25, scin, r, 16, 0.0, 0.045, (0.008, 0.035), (-4, 4)), 0), (transiente(r, 1800, 8000, 0.006, 0.05), -5),
                (filtro(rumore(0.2, r), 'bp', [450, 1500], 1) * env_exp(0.2, 0.035, 0.001), -5))
        fatti.append(filtro(y, 'lp', 8000, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_sfrigolio_{i}', y, -26, coda=0.08, rilascio=0.04, taglio=200)

    evento('arma_fiamma')      # una vampata: si accende, ruggisce, si spegne
    V = [(FI + 'Flame thrower', 1.11, 0), (FI + 'Flame thrower', 7.11, 2), (FI + 'Flame thrower', 18.19, -2), (FI + 'Flame thrower', 25.83, 1)]
    fatti = []
    crep = [filtro(voce(FI + 'Heavy fire crackle', 2.0, 2.0), 'hp', 700, 2)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('arma_fiamma', i)
        dur = 0.78
        tv = t_(dur)
        vampa = filtro(voce(k, t, dur, semi - 3), 'lp', 4200, 2) * np.minimum(1, tv / 0.006) * np.exp(-np.maximum(0, tv - 0.16) / 0.13)
        soffio_ = spazza(rumore(dur, r), 1700, 330, 2.0, 0.6) * np.minimum(1, tv / 0.02) * np.exp(-tv / 0.17)
        y = mix(0.8, (vampa, 0), (soffio_, -2), (tonfo(r, 190, 62, 0.1), -4), (grani(0.75, crep, r, 18, 0.1, 0.16, (0.01, 0.04), (-3, 3)), -10))
        fatti.append(eq(satura(y, 1.6, 0.05), 420, 2.5, 0.8))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_fiamma_{i}', filtro(y, 'lp', 6500, 2), -20, coda=0.25, rilascio=0.08, taglio=50)

    evento('arma_tesla')      # schiocchi a salti, come il fulmine che passa da uno all'altro
    fatti = []
    for i, (k, t) in enumerate(((TESLA, 2.0), (ARCO, 3.4), (TESLA, 7.5), (ARCO, 21.6), (TESLA, 12.2)), 1):
        r = rng('arma_tesla', i)
        dur = 0.32
        y = np.zeros(n_(dur))
        arco = norm(filtro(voce(k, t, dur, 2), 'hp', 700, 2))
        q = 0.0
        for salto in range(int(r.integers(3, 6))):      # ogni salto più piano, a distanze mai uguali
            p = n_(q)
            s = arco[p:] * env_exp((len(arco) - p) / SR, 0.016, 0.0004)[:len(arco) - p] + 0.8 * norm(filtro(fm(colata(3400 - 350 * salto, 320, 0.012, dur), 1.41, 3.0, dur), 'hp', 250, 2) * env_exp(dur, 0.02, 0.0004))[:len(y) - p]
            y[p:] += s * 0.72 ** salto
            q += r.uniform(0.028, 0.062)
        y = mix(dur + 0.02, (y, 0), (sub(0.2, 300, 95, 0.02, 0.045, (1, 0.6, 0.3), 2.4), -5), (transiente(r, 2500, 10000, 0.002, 0.03), -4))
        fatti.append(filtro(satura(y, 1.7), 'lp', 9000, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_tesla_{i}', y, -22, coda=0.08, rilascio=0.04, taglio=90)

    evento('arma_razzo')      # il tubo che spara e il razzo che accelera
    V = [(GU + 'Bazooka shot', 0.04, 3, SW + 'Fireworks', 0.25), (GU + 'Bazooka shot', 0.04, 5, SW + 'Fireworks', 3.32), (GU + 'Bazooka shot', 0.04, 1, 'AIRCRAFT/Small rocket', 1.15)]
    fatti = []
    for i, (k, t, semi, fischio, tf) in enumerate(V, 1):
        r = rng('arma_razzo', i)
        dur = 0.58
        via = filtro(cade(voce(fischio, tf, 0.5, -3), 0.16, 0.12), 'hp', 300, 2)
        soffio_ = spazza(rumore(0.5, r), 500, 2800, 1.7, 0.7) * np.minimum(1, t_(0.5) / 0.03) * np.exp(-t_(0.5) / 0.15)
        y = mix(dur, (cade(voce(k, t, 0.5, semi), 0.07), 0), (tonfo(r, 260, 85, 0.075), -1), (via, -5, 0.03), (soffio_, -6, 0.02))
        fatti.append(satura(y, 1.7, 0.04))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_razzo_{i}', filtro(y, 'lp', 7500, 2), -18, coda=0.2, rilascio=0.07, taglio=50)

    evento('arma_gregari')      # due mitragliatrici leggere, più acute di quella del pilota
    fatti = []
    for i in range(1, 5):
        r = rng('arma_gregari', i)
        s = cade(sparo(r), 0.018, 0.006)
        y = mix(0.15, (s, 0), (s, -3, 0.031), (sub(0.1, 420, 190, 0.012, 0.018, (1, 0.5, 0.2), 2.0), -4), (transiente(r, 2500, 9000, 0.0025, 0.03), -9))
        fatti.append(filtro(y, 'lp', 8000, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_gregari_{i}', y, -23, coda=0.04, rilascio=0.03, taglio=170)

    evento('esplosione_razzo')      # rotonda e corta: ne scoppiano due al secondo
    V = [(EX + 'Heavy explosions; 2', 0.14, 2, 1.0), (EX + 'Heavy explosions; 2', 5.24, 3, 0.9), (SECCA, 0.05, 1, 1.0)]
    fatti = []
    for i, (k, t, semi, dur) in enumerate(V, 1):
        r = rng('esplosione_razzo', i)
        detriti = grani(1.0, [pezzo(DETRITI, 0.6, 1.4, 1.0, False)], r, 16, 0.12, 0.22, (0.02, 0.09), (0, 6))
        y = mix(1.15, (cade(voce(k, t, dur, semi), 0.17, 0.05), 0), (tonfo(r, 250, 60, 0.15, 0.6), 0), (cade(voce(SORDA, 0.05, 0.6, 3), 0.15), -4),
                (spazza(rumore(0.7, r), 2600, 260, 2.0, 0.5) * np.exp(-t_(0.7) / 0.15), -8), (detriti, -13))
        fatti.append(satura(eq(y, 380, 2.5, 0.8), 2.0, 0.05))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'esplosione_razzo_{i}', filtro(y, 'lp', 7000, 2), -16, coda=0.4, rilascio=0.09, taglio=42)

    evento('arma_presa')      # la cassa si apre e l'arma si aggancia: ferro, poi un accordo che sale
    for i, base in enumerate((220.0, 246.9), 1):
        r = rng('arma_presa', i)
        ferro = cade(voce(LATTA, [13.43, 2.73][i - 1], 0.35, 3), 0.06, 0.03)
        otturatore = voce(GU + 'Cocking a rifle', 0.67, 0.3, 0)
        y = [(ferro, 0), (otturatore, -4, 0.09), (tonfo(r, 210, 85, 0.07), -3)]
        for k, q in enumerate((1.0, 1.5, 2.0, 2.52)):
            d = 0.62 - 0.05 * k
            nota = (fm(base * q, 1.0, 1.6 * np.exp(-t_(d) / 0.15), d) + 0.5 * fm(base * q * 2.005, 1.0, 0.6, d)) * env_exp(d, 0.17, 0.006)
            y.append((nota, -5 - k, 0.16 + 0.055 * k))
        colpo(f'arma_presa_{i}', filtro(riverbero(mix(0.95, *y), 0.5, 0.4, 0.14, 0.1), 'lp', 8000, 2), -19, coda=0.3, rilascio=0.08, taglio=60)

    evento('arma_finita')      # l'energia che cala e l'arma che si sgancia
    r = rng('arma_finita')
    giu = fm(colata(620, 120, 0.16, 0.6), 1.0, 1.4, 0.6) * env_exp(0.6, 0.2, 0.004)
    y = mix(0.75, (giu, 0), (spazza(rumore(0.5, r), 2400, 350, 1.5) * env_exp(0.5, 0.14, 0.01), -9), (cade(voce(LATTA, 18.73, 0.3, 2), 0.05), -2, 0.3), (tonfo(r, 180, 80, 0.06), -6, 0.3))
    colpo('arma_finita_1', filtro(riverbero(y, 0.4, 0.5, 0.1, 0.1), 'lp', 5500, 2), -21, coda=0.25, rilascio=0.07, taglio=70)


# ---------------------------------------------------------------- mosse speciali
def squillo(f, dur, r, tau=0.4):
    """Ottoni sintetici: denti di sega scordati di poco, con il filtro che si apre."""
    tv = t_(dur)
    x = sum(signal.sawtooth(2 * np.pi * f * d * tv + r.uniform(0, 6)) for d in (0.996, 1.0, 1.005))
    x = 0.6 * filtro(x, 'lp', 900, 2) + filtro(x, 'lp', 2800, 2) * np.minimum(1, tv / 0.05)
    return norm(x * np.minimum(1, tv / 0.012) * np.exp(-np.maximum(0, tv - 0.12) / tau))


def mosse():
    evento('arma_carica_pronta')      # due squilli e una scia: «adesso»
    r = rng('arma_carica_pronta')
    y = [(spazza(rumore(0.3, r), 500, 5000, 1.5) * np.linspace(0.1, 1, n_(0.3)) ** 1.5, -9)]
    for f, q, d in ((293.7, 0.0, 0.3), (440.0, 0.0, 0.3), (392.0, 0.2, 0.9), (587.3, 0.2, 0.9), (784.0, 0.2, 0.9)):
        y.append((squillo(f, d, r, 0.09 if q == 0 else 0.24), -3, q))
    y += [(sub(0.5, 200, 98, 0.03, 0.14, (1, 0.6, 0.3), 2.2), -3, 0.2), (fm(1568.0, 3.01, 1.0, 0.8) * env_exp(0.8, 0.22, 0.003), -13, 0.22)]
    colpo('arma_carica_pronta_1', filtro(riverbero(mix(1.15, *y), 0.6, 0.4, 0.16, 0.15), 'lp', 7500, 2), -19, coda=0.35, rilascio=0.09, taglio=70)

    evento('arma_mossa_lance')      # la colonna di luce: si carica in un attimo, scoppia, e resta un accordo che pulsa e svanisce
    r = rng('arma_mossa_lance')
    dur = 2.7
    tv = t_(dur)
    pulsa = 0.5 + 0.5 * np.cos(2 * np.pi * np.cumsum(6.5 - 3.5 * tv / dur) / SR)
    coro = sum(a * fm(f * (1 + 0.004 * np.sin(2 * np.pi * v * tv)), 1.0, 0.9 * np.exp(-tv / 0.8), dur) for f, a, v in ((146.8, 1, 4.1), (220.0, 0.9, 5.3), (293.7, 0.7, 4.7), (440.0, 0.5, 6.1), (587.3, 0.35, 5.7)))
    coro *= (0.25 + 0.75 * pulsa) * np.exp(-np.maximum(0, tv - 0.4) / 0.75)
    aria = spazza(rumore(dur, r), 5200, 700, 1.8, 0.6) * (0.2 + 0.8 * pulsa) * np.exp(-tv / 0.7)
    y = mix(dur + 0.2, (coro, 0, 0.06), (aria, -11, 0.05), (tonfo(r, 300, 52, 0.28, 1.0), 1), (cade(voce(EX + 'Single heavy explosions 1', 0.25, 1.4, 2), 0.3), -3),
            (fm(colata(4200, 440, 0.09, 0.7), 1.5, 1.2, 0.7) * env_exp(0.7, 0.16, 0.001), -7))
    colpo('arma_mossa_lance_1', filtro(riverbero(satura(y, 1.6), 0.7, 0.35, 0.2, 0.2), 'lp', 8000, 2), -15, coda=0.7, rilascio=0.12, taglio=42)

    evento('arma_mossa_strike')      # la squadriglia: tre passaggi radenti, uno dopo l'altro. Le bombe le fa sentire chi viene colpito
    r = rng('arma_mossa_strike')
    dur = 2.5
    strati = []
    for k, (t, semi, q) in enumerate(((0.12, -2, 0.0), (1.31, 1, 0.42), (47.32, -4, 0.85))):
        d = 1.5
        u = t_(d) - 0.5
        x = leggi_a(voce(P51, t, d * 1.3, semi), 1.0 - 0.17 * np.tanh(u / 0.12))[:n_(d)]
        x = filtro(np.pad(x, (0, n_(d) - len(x))), 'lp', 2600, 2) * (0.05 + 0.95 / (1 + (u / 0.2) ** 2))
        w = spazza(rumore(d, r), 700, 1900, 2.0) * np.exp(-(u / 0.17) ** 2)
        strati += [(x, -2 - k, q), (w, -4 - k, q), (tonfo(r, 170, 62, 0.14), -5, q + 0.48)]
    segnale = [(squillo(f, 0.5, r, 0.12), -8, 0.0) for f in (293.7, 440.0)]
    y = satura(mix(dur, *strati, *segnale), 1.6, 0.03)
    colpo('arma_mossa_strike_1', filtro(riverbero(y, 0.6, 0.5, 0.12, 0.0), 'lp', 7000, 2), -16, coda=0.6, rilascio=0.12, taglio=45)

    evento('arma_mossa_storm')      # il cielo si apre
    r = rng('arma_mossa_storm')
    dur = 2.8
    y = mix(dur, (voce(TU + 'strong but dull', 1.45, 2.6, 2) * np.exp(-t_(2.6) / 0.9), 0, 0.03), (cade(voce(FULMINE, 0.06, 1.2, 0), 0.25), -1), (tonfo(r, 280, 50, 0.25, 0.9), 0),
            (cade(filtro(voce(TESLA, 4.0, 1.6, 0), 'hp', 900, 2), 0.35), -8), (transiente(r, 1500, 10000, 0.012, 0.1), -3))
    colpo('arma_mossa_storm_1', filtro(riverbero(satura(eq(y, 400, 2.0, 0.7), 1.8, 0.04), 0.8, 0.4, 0.15, 0.0), 'lp', 9000, 2), -15, coda=0.8, rilascio=0.12, taglio=42)

    evento('arma_saetta')      # ogni fulmine della tempesta: uno schianto secco con il colpo a terra
    fatti = []
    for i, inizio in enumerate(((0.06, 3), (2.58, 4), None, None), 1):
        r = rng('arma_saetta', i)
        scarica = voce(FULMINE, inizio[0], 0.5, inizio[1]) if inizio else schianto(r)
        y = mix(0.55, (cade(scarica, 0.08, 0.02), 0), (tonfo(r, 290, 75, 0.09), -1), (cade(filtro(voce(ARCO, 3.4 + 4 * i, 0.4, 0), 'hp', 1200, 2), 0.06), -5), (transiente(r, 2000, 11000, 0.004, 0.05), -2))
        fatti.append(satura(y, 1.9, 0.04))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'arma_saetta_{i}', filtro(y, 'lp', 9000, 2), -18, coda=0.2, rilascio=0.06, taglio=50)

    evento('arma_mossa_chrono')      # il nastro che rallenta, una campana e tre rintocchi d'orologio
    r = rng('arma_mossa_chrono')
    dur = 2.6
    acc = sum(squillo(f, 1.6, r, 0.9) for f in (293.7, 440.0, 587.3))
    nastro = leggi_a(acc, np.exp(-t_(1.0) / 0.42))[:n_(1.0)] * np.clip((1.0 - t_(1.0)) / 0.3, 0, 1)
    campana = sum(a * np.sin(2 * np.pi * 146.8 * k * t_(2.0)) * np.exp(-t_(2.0) / d) for k, a, d in ((1, 1, 0.8), (2.0, 0.7, 0.6), (2.76, 0.6, 0.4), (4.07, 0.4, 0.25), (5.4, 0.25, 0.15)))
    y = [(nastro, 0), (spazza(rumore(1.0, r), 4000, 200, 1.7) * np.exp(-t_(1.0) / 0.5), -8), (campana * np.minimum(1, t_(2.0) / 0.003), -1, 0.5), (tonfo(r, 190, 55, 0.22, 0.8), -1, 0.5)]
    for k, q in enumerate((1.1, 1.6, 2.1)):
        tic = norm(filtro(rumore(0.09, r), 'bp', [1300, 2600], 2) * env_exp(0.09, 0.008, 0.0005))
        y += [(tic, -6 - 3 * k, q), (sub(0.15, 420, 300, 0.01, 0.03, (1, 0.3, 0.1)), -8 - 3 * k, q)]
    colpo('arma_mossa_chrono_1', filtro(riverbero(mix(dur, *y), 0.85, 0.35, 0.22, 0.0), 'lp', 6500, 2), -17, coda=0.4, rilascio=0.12, taglio=45)

    evento('arma_mossa_ritorno')      # il tempo riparte: il nastro riprende velocità
    r = rng('arma_mossa_ritorno')
    acc = sum(squillo(f, 1.6, r, 0.9) for f in (293.7, 440.0, 587.3))
    u = t_(0.75) / 0.75
    su = leggi_a(acc, 0.12 + 1.0 * u ** 1.5)[:n_(0.75)] * u ** 0.7 * np.clip((1 - u) / 0.08, 0, 1)
    y = mix(1.05, (su, 0), (spazza(rumore(0.75, r), 250, 4200, 1.7) * u ** 1.6, -6), (tonfo(r, 230, 85, 0.08), 0, 0.73), (transiente(r, 1500, 8000, 0.01, 0.1), -7, 0.73))
    y = porta_a(sfuma(telefono(filtro(riverbero(y, 0.5, 0.4, 0.12, 0.05), 'hp', 60, 2)), 0.004, 0.25), -19, rilascio=0.08)
    scrivi('arma_mossa_ritorno_1', y)      # niente taglio della testa: sale piano

    evento('arma_mossa_swarm')      # sei mandate di razzi, ognuna un gradino più su
    r = rng('arma_mossa_swarm')
    y = [(tonfo(r, 260, 70, 0.14), 0)]
    for k in range(6):
        q = 0.16 * k
        s = cade(voce(SW + 'Fireworks', [0.25, 3.32][k % 2], 0.4, -4 + 1.5 * k), 0.08, 0.05)
        y += [(s, -1 - 0.6 * k, q), (cade(voce(GU + 'Bazooka shot', 0.04, 0.3, 6 + k), 0.035), -3 - 0.6 * k, q), (sub(0.15, 330 + 25 * k, 120, 0.02, 0.04, (1, 0.6, 0.3), 2.4), -3, q),
              (spazza(rumore(0.5, r), 600 + 100 * k, 3400, 1.6) * np.exp(-t_(0.5) / 0.14), -9, q)]
    colpo('arma_mossa_swarm_1', filtro(riverbero(satura(mix(1.6, *y), 1.6, 0.03), 0.5, 0.5, 0.1, 0.0), 'lp', 8000, 2), -16, coda=0.4, rilascio=0.09, taglio=50)

    evento('arma_mossa_nova')      # l'aria si ritira, poi l'onda: il più grande di tutti
    r = rng('arma_mossa_nova')
    dur = 2.6
    q = 0.1
    onda = spazza(rumore(2.0, r), 3800, 180, 2.2, 0.55) * np.minimum(1, t_(2.0) / 0.02) * np.exp(-t_(2.0) / 0.5)
    scudo = sum(fm(f, 2.0, 0.7, 1.3) for f in (440.0, 587.3, 880.0)) * np.sin(np.pi * np.minimum(1, t_(1.3) / 1.3)) ** 1.5 * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t_(1.3)))
    y = mix(dur, (spazza(rumore(q + 0.02, r), 700, 6000, 1.8) * np.linspace(0.25, 1, n_(q + 0.02)), -8), (tonfo(r, 330, 42, 0.4, 1.4), 2, q),
            (cade(voce(EX + 'Single heavy explosions 1', 0.25, 2.0, -2), 0.5), 0, q), (onda, -3, q), (scudo, -13, 1.0), (transiente(r, 1200, 9000, 0.02, 0.15), -4, q))
    colpo('arma_mossa_nova_1', filtro(riverbero(satura(eq(y, 380, 2.0, 0.7), 2.0, 0.04), 0.85, 0.45, 0.16, 0.0), 'lp', 8000, 2), -14, coda=0.8, rilascio=0.14, taglio=38)

    evento('arma_mossa_fine')      # si posa: un soffio che si chiude
    r = rng('arma_mossa_fine')
    y = mix(0.8, (spazza(rumore(0.75, r), 1900, 240, 1.8) * env_exp(0.75, 0.2, 0.004), 0), (fm(colata(440, 146.8, 0.15, 0.7), 1.0, 0.8, 0.7) * env_exp(0.7, 0.2, 0.004), -1), (sub(0.4, 150, 80, 0.05, 0.1, (1, 0.6, 0.3)), -5))
    colpo('arma_mossa_fine_1', filtro(riverbero(y, 0.6, 0.5, 0.15, 0.05), 'lp', 5000, 2), -22, coda=0.3, rilascio=0.08, taglio=70)


# ---------------------------------------------------------------- colpi con più corpo
def tonfi():
    evento('impatto_tonfo')      # sotto il metallo, la carne o lo scudo: il peso di un nemico medio o grande
    fatti = []
    for i in range(1, 5):
        r = rng('impatto_tonfo', i)
        y = mix(0.24, (tonfo(r, 250 + 18 * i, 98 + 5 * i, 0.045, 0.22), 0), (cade(voce(SORDA, 0.05 + 0.04 * i, 0.2, 7), 0.035), -5))
        fatti.append(filtro(satura(y, 1.8), 'lp', 3600, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'impatto_tonfo_{i}', y, -23, coda=0.08, rilascio=0.04, taglio=60)

    evento('impatto_abbattuto')      # il nemico cede: davanti all'esplosione
    fatti = []
    for i, (k, t, semi) in enumerate(((SMORZATA, 0.0, 4), (SECCA, 0.05, 5), (SMORZATA, 3.76, 3), (EX + 'Heavy explosions; 2', 5.24, 6)), 1):
        r = rng('impatto_abbattuto', i)
        y = mix(0.55, (tonfo(r, 290 - 12 * i, 66 + 3 * i, 0.13, 0.5), 1), (cade(voce(k, t, 0.45, semi), 0.07), -3), (transiente(r, 700, 3500, 0.008, 0.06), -8))
        fatti.append(filtro(satura(eq(y, 420, 2.0, 0.8), 2.0, 0.04), 'lp', 4500, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'impatto_abbattuto_{i}', y, -17, coda=0.2, rilascio=0.07, taglio=48)


def tutto():
    for f in (armi, mosse, tonfi):
        f()


if __name__ == '__main__':
    import sys
    for f in sys.argv[1:] or ['tutto']:
        globals()[f]()
