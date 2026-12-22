"""Voci dei capitoli: mutanti, macchine, alieni e zombie. Per ogni famiglia sparo, morte, sciame, passaggio e verso del boss;
poi i posti, i raggi e gli arti dei boss, le rocce, e le armi dei due piloti che non sono del tutto umani."""
import numpy as np
from lib import *
import lib
from gen_ambiente import livella, anello, scrivi_ciclo, tratto, soffio

CR = 'CREATURES/'
AN = 'SSE_Library_ANIMALS/'
AM = 'Animals_Misc/'
SF = 'SCIFI/'
EL = 'Library_ELECTRICITY/'
G32 = 'GOLD_TAPE_32/'
MET = 'SSE_Library_METAL/'
TRAVI = MET + 'GIRDERS'
CADUTA = MET + 'objets crashing'
MHIT = MET + 'Metal hits against'
BARCA = 'SSE_Library_BOATS/Creak and roll of old sailing boat; closer'
ROCCIA = 'SSE_Library_ROCKS/Heavy stone'
SMORZATA = 'SSE_Library_EXPLOSIONS/small muffled'


def evento(n):
    lib._evento[0] = n


def voce(k, t, dur, semi=0.0, pulisci=1.0):
    """Un pezzo di registrazione intonato, lungo `dur` secondi dopo il cambio di tono."""
    x = intona(pezzo(k, t, dur * 2 ** (semi / 12) + 0.05, pulisci), semi)[:n_(dur)]
    return norm(np.pad(sfuma(x, 0, dur * 0.12), (0, n_(dur) - len(x))))


def gola(x, sale=0.12, piena=0.55):
    """Il fiato di un verso: monta, tiene fino a `piena` parti del suono, poi si spegne."""
    u = np.linspace(0, 1, len(x))
    return x * np.minimum(1, u / sale) ** 0.7 * np.exp(-np.maximum(0, u - piena) / 0.17)


def cade(x, tau, tieni=0.05):
    return x * np.exp(-np.maximum(0, np.arange(len(x)) / SR - tieni) / tau)


def scivola(x, da, a, curva=1.0):
    """Rilegge il suono con il tono che passa da `da` ad `a` semitoni."""
    n = int(len(x) / 2 ** (max(da, a) / 12))
    u = np.linspace(0, 1, n) ** curva
    return leggi_a(x, 2 ** ((da + (a - da) * u) / 12))


def fm(f, rapporto, indice, dur):
    """Voce sintetica a modulazione di frequenza; `f` e `indice` sono numeri o curve lunghe `dur`."""
    n = n_(dur)
    f = np.broadcast_to(f, n)
    fase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(fase + indice * np.sin(rapporto * fase))


def bolle(dur, r, quante, f_lo=180, f_hi=900, tau=0.35, sparse=False):
    """Liquido denso: bolle che scoppiano, ognuna un breve fischio che sale. Rade con `sparse`, se no fitte all'inizio."""
    out = np.zeros(n_(dur))
    for _ in range(quante):
        q = r.uniform(0, dur) if sparse else r.exponential(tau)
        L = r.uniform(0.02, 0.09)
        t = t_(L)
        f0 = np.exp(r.uniform(np.log(f_lo), np.log(f_hi)))
        g = np.sin(2 * np.pi * np.cumsum(f0 * (1 + r.uniform(0.4, 1.4) * (t / L) ** 2)) / SR) * np.sin(np.pi * t / L) ** 0.6 * np.exp(-t / (L * 0.4))
        p, m = n_(q), min(len(g), len(out) - n_(q))
        if m > 0:
            out[p:p + m] += g[:m] * r.uniform(0.25, 1.0)
    return out


def spiaccica(r, dur=0.35):
    """Carne e melma: rumore che passa in una bocca che si apre e si chiude, più bolle."""
    n = n_(dur)
    x = rumore(dur, r)
    out = np.zeros(n)
    for a in range(0, n, 128):
        u = a / n
        f = 350 + 1500 * np.sin(np.pi * min(1, u * 2.2)) * r.uniform(0.6, 1.2)
        s = x[a:a + 256]
        out[a:a + len(s)] += filtro(s, 'bp', [f * 0.7, f * 1.5], 1) * np.hanning(len(s) + 2)[1:-1]
    return norm(out * env_exp(dur, dur * 0.28, 0.004)) + 0.6 * norm(bolle(dur, r, 14, 200, 1100, dur * 0.2))


def ferraglia(r, dur, quanti=14):
    return grani(dur, [pezzo(CADUTA, 0.0, 2.5, 1.0, False), pezzo(MHIT, 0.55, 0.5)], r, quanti, 0.05, dur * 0.22, (0.03, 0.12))


def scarica(r, k, t, dur, semi=0.0):
    x = filtro(voce(k, t, dur, semi), 'hp', 500, 2)
    return norm(cade(x, dur * 0.35, 0.02))


# ---------------------------------------------------------------- spari
def spari():
    # mutanti: uno sputo
    evento('sparo_mutante')
    V = [(AM + 'R28-18', 0.8, -9), (AM + 'R28-18', 4.3, -7), (AM + 'R28-20', 1.1, -10), (AM + 'R01-47', 2.6, -8)]
    fatti = []
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('sparo_mutante', i)
        gola = cade(voce(k, t, 0.22, semi), 0.05)
        colpo_ = sub(0.2, 330 - 20 * i, 95, 0.03, 0.05, (1, 0.5, 0.2), 2.0)
        aria = filtro(rumore(0.2, r), 'bp', [900, 3200], 2) * env_exp(0.2, 0.035, 0.006)
        y = mix(0.3, (gola, -3), (colpo_, 0), (aria, -10), (spiaccica(r, 0.2), -5, 0.015))
        fatti.append(filtro(satura(y, 1.4), 'lp', 5200, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'sparo_mutante_{i}', y, -25, coda=0.08, rilascio=0.05, taglio=80)

    # macchine: uno scatto elettrico, netto e corto
    evento('sparo_macchina')
    fatti = []
    for i, (f0, t) in enumerate(((2300, 0.25), (2000, 2.05), (2600, 3.65), (1800, 5.75)), 1):
        r = rng('sparo_macchina', i)
        dur = 0.24
        tv = t_(dur)
        laser = fm(210 + f0 * np.exp(-tv / 0.022), 1.41, 1.8 * np.exp(-tv / 0.03), dur) * env_exp(dur, 0.05, 0.001)
        elett = scarica(r, EL + 'space gun', t, 0.16, 3)
        clic = pezzo('SSE_Library_MECHANICAL/Metal clicks', [12.69, 6.49, 15.80, 19.50][i - 1], 0.06, 1.0)
        y = mix(0.27, (laser, 0), (elett, -9), (clic, -12), (sub(0.16, 260, 90, 0.02, 0.035, (1, 0.5, 0.2)), -3))
        fatti.append(filtro(satura(y, 1.6), 'lp', 7500, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'sparo_macchina_{i}', y, -25, coda=0.06, rilascio=0.04, taglio=90)

    # alieni: una goccia di luce che scende, rotonda
    evento('sparo_alieno')
    for i, (f0, f1) in enumerate(((1250, 330), (1050, 290), (1450, 390)), 1):
        dur = 0.3
        tv = t_(dur)
        f = f1 + (f0 - f1) * np.exp(-tv / 0.06)
        a = fm(f, 0.5, 1.1, dur) * env_exp(dur, 0.075, 0.004)
        b = fm(f * 1.012, 2.0, 0.6 * np.exp(-tv / 0.05), dur) * env_exp(dur, 0.055, 0.004)
        y = mix(0.34, (a, 0), (b, -5, 0.004), (sub(0.2, 240, 110, 0.03, 0.05, (1, 0.4, 0.1)), -6))
        y = riverbero(y, 0.5, 0.3, 0.22, 0.12)
        colpo(f'sparo_alieno_{i}', filtro(y, 'lp', 6500, 2), -25, coda=0.12, rilascio=0.06, taglio=90)

    # zombie: un colpo arrugginito e bagnato
    evento('sparo_zombie')
    V = [('SSE_Library_GUNS/Bren machine gun with canyon', 0.23, -8.0, 3.2), ('Red_Library_Guns_Machine/R30-43', 18.0, -9.0, 5.3),
         ('Red_Library_Guns_Machine/R12-18', 1.77, -8.0, 9.9)]
    fatti = []
    for i, (k, t, semi, rana) in enumerate(V, 1):
        r = rng('sparo_zombie', i)
        c = filtro(cade(voce(k, t, 0.26, semi), 0.06), 'lp', 1900, 2)
        y = mix(0.34, (c, 0), (cade(voce(AM + 'R28-18', rana, 0.2, -13), 0.06), -5, 0.01), (spiaccica(r, 0.2), -8, 0.02),
                (sub(0.2, 170, 60, 0.03, 0.05, (1, 0.6, 0.3), 2.5), -4))
        fatti.append(filtro(satura(y, 2.0, 0.1), 'lp', 3600, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'sparo_zombie_{i}', y, -25, coda=0.1, rilascio=0.05, taglio=75)


# ---------------------------------------------------------------- morti
def morti():
    evento('morte_mutante')
    V = [(CR + 'Creature scream (parrot', 1.3, -7), (CR + 'Small monster or bats', 0.8, -4), (CR + 'Creature scream (parrot', 5.1, -9),
         (CR + 'Small monster or bats', 19.3, -6)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('morte_mutante', i)
        urlo = cade(scivola(voce(k, t, 0.75, semi), 1, -6, 1.4), 0.24, 0.12)
        boato = cade(voce(SMORZATA, [0.0, 3.76][i % 2], 0.7, 4), 0.13)
        y = mix(0.95, (boato, -1), (spiaccica(r, 0.45), 0), (urlo, -4, 0.02), (sub(0.4, 210, 60, 0.04, 0.1, (1, 0.5, 0.25), 2.2), -3),
                (bolle(0.9, r, 26, 160, 900, 0.3), -12, 0.12), (transiente(r, 900, 5000, 0.006, 0.05), -9))
        y = riverbero(satura(eq(y, 420, 2.5, 0.8), 1.7, 0.05), 0.4, 0.6, 0.1, 0.0)
        colpo(f'morte_mutante_{i}', y, -20, coda=0.3, rilascio=0.08, taglio=50)

    evento('morte_macchina')
    V = [(EL + 'Electrical arcing and sparking', 7.0, 1900), (EL + 'Huge hissing electric', 0.1, 1500), (EL + 'Electrical arcing and sparking', 21.6, 2300),
         (EL + 'Huge hissing electric', 2.8, 1700)]
    for i, (k, t, f0) in enumerate(V, 1):
        r = rng('morte_macchina', i)
        dur = 1.0
        tv = t_(dur)
        # il motore che perde giri
        giu = fm(70 + f0 * np.exp(-tv / 0.23), 1.005, 2.2, dur) * env_exp(dur, 0.24, 0.02) * (1 + 0.6 * np.sign(np.sin(2 * np.pi * np.cumsum(9 + 34 * np.exp(-tv / 0.3)) / SR)))
        boato = cade(voce(SMORZATA, [3.76, 0.0][i % 2], 0.7, 5), 0.12)
        y = mix(1.05, (boato, 0), (scarica(r, k, t, 0.6, 0), -4), (ferraglia(r, 0.9), -6, 0.03), (filtro(giu, 'lp', 4200, 2), -11, 0.05),
                (sub(0.4, 190, 55, 0.04, 0.1, (1, 0.6, 0.3), 2.5), -3), (transiente(r, 1800, 9000, 0.004, 0.05), -6))
        y = riverbero(satura(y, 1.8, 0.05), 0.45, 0.5, 0.09, 0.0)
        colpo(f'morte_macchina_{i}', y, -20, coda=0.3, rilascio=0.08, taglio=50)

    evento('morte_alieno')
    for i, (fa, inv) in enumerate(((392.0, 0.13), (330.0, 0.16), (466.0, 0.11)), 1):
        r = rng('morte_alieno', i)
        dur = 1.05
        tv = t_(dur)
        risucchio = filtro(rumore(inv, r), 'bp', [500, 3500], 2) * np.linspace(0, 1, n_(inv)) ** 2.5
        # vetro che canta: parziali che non stanno in una scala, con il tono che si piega
        canto = np.zeros(len(tv))
        for k_, a, d in ((1, 1, 0.3), (1.483, 0.7, 0.24), (2.12, 0.5, 0.18), (2.97, 0.35, 0.12), (4.21, 0.22, 0.08)):
            canto += a * np.sin(2 * np.pi * np.cumsum(fa * k_ * (1 - 0.22 * tv / dur + 0.012 * np.sin(2 * np.pi * 11 * tv))) / SR) * np.exp(-tv / d)
        boato = cade(voce(SMORZATA, [0.0, 3.76][i % 2], 0.7, 2), 0.14)
        sfrig = filtro(rumore(0.9, r), 'hp', 3500, 2) * env_exp(0.9, 0.18, 0.01) * np.clip(1 + 14 * filtro(rumore(0.9, r), 'lp', 40, 2), 0, 2.5)
        y = mix(1.15, (risucchio, -7), (canto, -2, inv * 0.8), (boato, 0, inv * 0.8), (sub(0.45, 260, 50, 0.06, 0.12, (1, 0.5, 0.2), 2.0), -2, inv * 0.8),
                (sfrig, -14, inv))
        y = riverbero(satura(y, 1.4), 0.65, 0.35, 0.18, 0.1)
        colpo(f'morte_alieno_{i}', y, -20, coda=0.35, rilascio=0.1, taglio=50)

    evento('morte_zombie')
    V = [(AM + 'R01-06', 0.6, -2), (AM + 'R01-06', 6.0, -4), (AM + 'R01-06', 11.3, -1), (AM + 'R01-06', 16.7, -5)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('morte_zombie', i)
        lamento = cade(scivola(voce(k, t, 0.85, semi), 0, -5), 0.3, 0.15)
        boato = cade(voce(SMORZATA, [0.0, 3.76][i % 2], 0.8, 0), 0.15)
        y = mix(1.05, (boato, 0), (lamento, -3, 0.03), (spiaccica(r, 0.4), -4), (ferraglia(r, 0.9, 10), -10, 0.05),
                (sub(0.4, 160, 48, 0.05, 0.12, (1, 0.6, 0.3), 2.6), -3), (transiente(r, 800, 4500, 0.007, 0.06), -10))
        y = riverbero(satura(eq(y, 380, 2.5, 0.8), 1.9, 0.08), 0.5, 0.7, 0.12, 0.0)
        colpo(f'morte_zombie_{i}', filtro(y, 'lp', 7000, 2), -20, coda=0.32, rilascio=0.08, taglio=45)


# ---------------------------------------------------------------- sciami, al posto dei motori nemici
def sciami():
    evento('sciame_mutante_ciclo')
    api = livella(tratto(AN + 'Bees swarming', 2.0, 14.0, 0.5), 0.8, 0.7)
    grosse = intona(livella(tratto(AN + 'Bees swarming', 14.0, 27.0, 0.5), 0.8, 0.7), -12)
    r = rng('sciame_mutante')
    n = n_(9.0)
    ali = filtro(rumore_colore(n, -4, r), 'lp', 420, 2) * (0.35 + 0.65 * np.maximum(0, np.sin(2 * np.pi * np.cumsum(5.3 + 0.8 * np.sin(2 * np.pi * np.arange(n) / SR / 3)) / SR)) ** 2)
    m = min(n, len(api), len(grosse))
    x = 0.55 * norm(filtro(api[:m], 'lp', 2600, 2)) + norm(grosse[:m]) + 0.8 * norm(ali[:m])
    scrivi_ciclo('sciame_mutante_ciclo', anello(norm(eq(filtro(x, 'hp', 70, 2), 380, 2.0, 0.8)), 6.6, 1.2), -30)

    evento('sciame_macchina_ciclo')
    # quattro rotori appena scordati, più il fischio di una turbina vera
    r = rng('sciame_macchina')
    n = n_(9.0)
    tv = np.arange(n) / SR
    rot = np.zeros(n)
    for f0 in (92.0, 94.6, 118.0, 121.5):
        f = f0 * (1 + 0.012 * np.sin(2 * np.pi * r.uniform(0.2, 0.5) * tv + r.uniform(0, 6)))
        fase = 2 * np.pi * np.cumsum(f) / SR
        rot += sum(np.sin(k * fase + r.uniform(0, 6)) / k ** 0.9 for k in range(1, 15)) * (1 + 0.3 * np.sin(fase / 3))
    turb = livella(tratto('MOTORS/high whine from turbines', 3.0, 13.0, 0.6), 0.8, 0.6)
    m = min(n, len(turb))
    x = norm(rot[:m]) + 0.3 * norm(filtro(turb[:m], 'hp', 700, 2))
    x = np.tanh(1.5 * norm(filtro(x, 'lp', 3600, 2)))
    scrivi_ciclo('sciame_macchina_ciclo', anello(filtro(x, 'hp', 80, 2), 6.4, 1.2), -30)

    evento('sciame_alieno_ciclo')
    dis = livella(tratto(SF + 'Flying saucer; in & steady', 30.0, 42.0, 0.6), 1.2, 0.6)
    ron = livella(tratto(SF + 'Alien hum', 4.0, 16.0, 0.6), 1.2, 0.6)
    n = min(len(dis), len(ron), n_(9.0))
    tv = np.arange(n) / SR
    vib = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * v * tv))) / SR) for f, v in ((196.0, 5.1), (293.7, 4.3), (311.1, 6.2)))
    x = 0.6 * norm(filtro(dis[:n], 'lp', 1500, 2)) + 0.9 * norm(ron[:n]) + 0.35 * norm(vib) * (0.6 + 0.4 * np.sin(2 * np.pi * 1.7 * tv))
    scrivi_ciclo('sciame_alieno_ciclo', anello(norm(filtro(filtro(x, 'hp', 75, 2), 'lp', 5000, 2)), 6.8, 1.2), -30)

    evento('sciame_zombie_ciclo')
    # motori d'epoca che girano a fatica, un tono sotto, e un fiato
    mot = intona(livella(tratto('Aircraft_Props/R02-40', 2.0, 12.0, 0.8), 0.5, 0.7), -6)
    fia = livella(tratto(CR + 'Monster breathing and heartbeat', 1.0, 14.0, 0.6), 0.8, 0.5)
    n = min(len(mot), len(fia), n_(9.0))
    x = norm(filtro(mot[:n], 'lp', 1700, 2)) + 0.6 * norm(eq(fia[:n], 500, 5.0, 0.8))
    scrivi_ciclo('sciame_zombie_ciclo', anello(norm(eq(filtro(x, 'hp', 60, 2), 420, 3.0, 0.8)), 6.6, 1.3), -30)


# ---------------------------------------------------------------- passaggi e picchiate
def passa(i, chi, sorg, dur, tc, dop, voce_db=0):
    """Una voce che arriva, passa e se ne va: Doppler, soffio, lontananza."""
    r = rng(chi, i)
    n = n_(dur)
    tv = np.arange(n) / SR
    y = leggi_a(sorg, 1.0 - dop * np.tanh((tv - tc) / 0.12))[:n]
    y = y * (0.06 + 0.94 / (1 + ((tv - tc) / 0.22) ** 2))
    m = np.clip((tv - tc - 0.1) / 0.5, 0, 1)
    y = y * (1 - m) + filtro(y, 'lp', 1500, 2) * m
    return mix(dur, (y, voce_db), (soffio(r, dur, tc, 0.16, 450, 3000), -7))


def passaggi():
    evento('passaggio_mutante')
    V = [(CR + 'Creature scream (parrot', 3.0, -3, 0.5), (CR + 'Small monster or bats', 12.8, -1, 0.55), (CR + 'Small monster or bats', 29.6, -3, 0.5)]
    for i, (k, t, semi, tc) in enumerate(V, 1):
        ali = np.tile(voce(CR + 'Giant fantasy bird wings', 0.2, 0.42, 5), 4)
        x = voce(k, t, 1.5, semi)
        n = min(len(ali), len(x))
        colpo(f'passaggio_mutante_{i}', satura(passa(i, 'passaggio_mutante', norm(x[:n]) + 0.8 * ali[:n], 1.2, tc, 0.16), 1.3), -21, coda=0.35, rilascio=0.1, taglio=70)

    evento('passaggio_macchina')
    for i, (f0, tc) in enumerate(((620.0, 0.45), (760.0, 0.5), (540.0, 0.42)), 1):
        r = rng('passaggio_macchina_sorg', i)
        n = n_(1.9)
        tv = np.arange(n) / SR
        get = norm(filtro(rumore(1.9, r), 'bp', [f0 * 0.6, f0 * 5], 1)) + 0.5 * fm(f0, 1.503, 1.2, 1.9) + 0.35 * fm(f0 * 2.51, 1.0, 0.8, 1.9)
        get += 0.8 * norm(filtro(voce('MOTORS/high whine from turbines', 4.0 + 3 * i, 1.9, 2 * i - 4), 'hp', 300, 2))
        colpo(f'passaggio_macchina_{i}', satura(passa(i, 'passaggio_macchina', norm(get), 1.15, tc, 0.22), 1.3), -21, coda=0.35, rilascio=0.1, taglio=80)

    evento('passaggio_alieno')
    for i, (f0, tc) in enumerate(((540.0, 0.4), (430.0, 0.45), (660.0, 0.38)), 1):
        n = n_(1.8)
        tv = np.arange(n) / SR
        ondula = f0 * (1 + 0.09 * np.sin(2 * np.pi * (13 + 2 * i) * tv))
        x = fm(ondula, 0.5, 1.4, 1.8) + 0.6 * fm(ondula * 1.5, 1.0, 0.7, 1.8)
        dis = voce(SF + 'Flying saucer; in & steady', 33.0 + 4 * i, 1.8, 5)
        y = riverbero(passa(i, 'passaggio_alieno', norm(x) + 0.9 * dis, 1.05, tc, 0.28), 0.6, 0.35, 0.2, 0.15)
        colpo(f'passaggio_alieno_{i}', filtro(y, 'lp', 7000, 2), -21, coda=0.35, rilascio=0.1, taglio=80)

    # chi urla prima di tuffarsi: qui il grido è anche l'avviso
    evento('urlo_zombie')
    V = [(CR + 'Dragon screams (slowed horses', 9.1, 0), (CR + 'Dragon screams (slowed horses', 17.0, 2), (CR + 'Dragon screams (slowed horses', 25.2, -2)]
    for i, (k, t, semi) in enumerate(V, 1):
        r = rng('urlo_zombie', i)
        x = scivola(voce(k, t, 1.7, semi), -2, 4, 0.7)[:n_(1.35)]
        x = x * np.minimum(1, np.arange(len(x)) / SR / 0.05) * np.clip((1.35 - np.arange(len(x)) / SR) / 0.5, 0, 1)
        y = mix(1.4, (x, 0), (filtro(x, 'lp', 900, 2) * np.sin(2 * np.pi * 31 * np.arange(len(x)) / SR), -6), (soffio(r, 1.35, 0.85, 0.4, 500, 2600), -9))
        y = riverbero(satura(eq(y, 1500, 2.0, 0.8), 1.8, 0.05), 0.6, 0.5, 0.16, 0.0)
        colpo(f'urlo_zombie_{i}', filtro(y, 'lp', 7000, 2), -20, coda=0.35, rilascio=0.1, taglio=90)


# ---------------------------------------------------------------- versi dei boss
def versi():
    evento('verso_mutante')
    V = [((CR + 'Monster Growls and roars', 56.3, -3), (CR + 'Elephant grunt and squeal', 19.0, 2), 2.4),
         ((CR + 'Half grown monster', 2.4, -3), (CR + 'Two dragons scream', 2.9, -1), 2.2),
         ((CR + 'Monster Growls and roars', 1.3, -5), (CR + 'Panther growl slowed', 7.2, 1), 2.5)]
    for i, (a, b, dur) in enumerate(V, 1):
        r = rng('verso_mutante', i)
        x, z = voce(*a[:2], dur, a[2]), voce(*b[:2], dur, b[2])
        y = mix(dur + 0.2, (gola(x), 0), (gola(z), -3, 0.06), (gola(bolle(dur, r, 40, 120, 500, dur, True)), -16), (gola(filtro(x, 'lp', 260, 2)), -5))
        y = riverbero(satura(eq(y, 600, 3.0, 0.7), 2.0, 0.06), 0.75, 0.5, 0.2, 0.3)
        colpo(f'verso_mutante_{i}', y, -18, coda=0.7, rilascio=0.15, taglio=45)

    evento('verso_macchina')
    # una sirena da stabilimento con dentro il ferro che stride
    V = [(55.0, (1, 1.5, 2), 31.0), (49.0, (1, 1.335, 2), 10.0), (61.7, (1, 1.5, 1.89), 20.0)]
    for i, (f0, acc, tt) in enumerate(V, 1):
        r = rng('verso_macchina', i)
        dur = 2.2
        tv = t_(dur)
        x = np.zeros(len(tv))
        for q in acc:
            for d in (-0.06, 0.05, 0.12):
                f = f0 * q * 2 ** (d / 12) * (1 - 0.03 * np.exp(-tv / 0.05))
                x += signal.sawtooth(2 * np.pi * np.cumsum(f) / SR + r.uniform(0, 6))
        apre = filtro(x, 'lp', 700, 2) + filtro(x, 'bp', [700, 3200], 1) * np.minimum(1, tv / 0.35) ** 2
        apre *= np.minimum(1, tv / 0.03) * np.clip((dur - tv) / 0.7, 0, 1) * (1 + 0.35 * np.sign(np.sin(2 * np.pi * 14 * tv)) * (tv > 0.9))
        stride = filtro(voce(TRAVI, tt, dur, -2), 'hp', 300, 2)
        scar = scarica(r, G32 + 'G32-10', 3.0 + 2 * i, 0.9)
        y = mix(dur + 0.2, (np.tanh(1.8 * norm(apre)), 0), (stride, -7, 0.1), (scar, -9), (sub(0.6, 120, 45, 0.08, 0.2, (1, 0.6, 0.3), 2.5), -5))
        y = riverbero(satura(y, 1.5), 0.7, 0.4, 0.16, 0.25)
        colpo(f'verso_macchina_{i}', y, -18, coda=0.7, rilascio=0.15, taglio=45)

    evento('verso_alieno')
    V = [(150.0, 1.7, 3.0), (118.0, 2.1, 8.0), (175.0, 1.45, 15.0)]
    for i, (f0, sale, tt) in enumerate(V, 1):
        dur = 2.4
        tv = t_(dur)
        u = tv / dur
        f = f0 * (1 + (sale - 1) * np.sin(np.pi * u ** 0.7) ** 2) * (1 + 0.014 * np.sin(2 * np.pi * 6.3 * tv) * np.clip(u * 3 - 0.6, 0, 1))
        canto = fm(f, 2.0, 1.6 * np.sin(np.pi * u), dur) + 0.7 * fm(f * 1.5, 1.0, 0.9, dur) + 0.5 * fm(f * 0.5, 3.0, 1.2, dur)
        canto *= np.minimum(1, tv / 0.12) * np.clip((dur - tv) / 0.8, 0, 1)
        eco = voce(SF + 'Alien spacecraft (tape delay', tt, dur, -5)
        y = mix(dur + 0.2, (canto, 0), (gola(eco), -7), (sub(0.9, 90, 42, 0.15, 0.35, (1, 0.6, 0.25), 2.0), -6))
        y = riverbero(satura(y, 1.4), 0.85, 0.3, 0.3, 0.4)
        colpo(f'verso_alieno_{i}', filtro(y, 'lp', 7500, 2), -18, coda=0.8, rilascio=0.15, taglio=45)

    evento('verso_zombie')
    V = [((CR + 'Mythical beast groans and screams; lower', 5.8, 3), 26.0), ((CR + 'Mythical beast groans and screams; lower', 12.8, 1), 14.0)]
    for i, ((k, t, semi), tt) in enumerate(V, 1):
        dur = 2.6
        x = voce(k, t, dur, semi)
        fiato = voce(CR + 'Deep throated growls', [11.2, 21.9][i - 1], dur, 3)
        y = mix(dur + 0.2, (gola(eq(x, 550, 6.0, 0.7)), 0), (gola(eq(fiato, 700, 5.0, 0.8)), -4, 0.05), (gola(filtro(voce(TRAVI, tt, dur, -7), 'hp', 200, 2)), -11, 0.15))
        y = riverbero(satura(y, 2.4, 0.1), 0.8, 0.6, 0.22, 0.3)
        colpo(f'verso_zombie_{i}', filtro(y, 'lp', 6500, 2), -18, coda=0.8, rilascio=0.15, taglio=45)


# ---------------------------------------------------------------- attacchi dei boss
def attacchi_boss():
    evento('raggio_carica')      # dura quanto la linea sottile che avvisa: circa un secondo
    for i, f1 in enumerate((1500.0, 1250.0), 1):
        r = rng('raggio_carica', i)
        dur = 1.05
        tv = t_(dur)
        u = tv / dur
        f = 160 + (f1 - 160) * u ** 1.7
        y = fm(f, 1.007, 2.0 * u, dur) * u ** 1.3 * (1 + 0.45 * np.sin(2 * np.pi * np.cumsum(7 + 26 * u) / SR))
        crep = filtro(voce(EL + 'Tesla coil sparking', 3.0 + 5 * i, dur, 0), 'hp', 1200, 2) * u ** 2
        aria = filtro(rumore(dur, r), 'bp', [600, 4000], 1) * u ** 3
        y = filtro(mix(dur + 0.03, (y, 0), (crep, -7), (aria, -10)), 'hp', 90, 2)
        # niente taglio della testa: deve finire quando il raggio brucia
        scrivi(f'raggio_carica_{i}', porta_a(sfuma(y, 0.02, 0.04), -23, rilascio=0.08))

    evento('raggio_fuoco')
    for i, (f0, t) in enumerate(((98.0, 12.0), (82.0, 30.0)), 1):
        r = rng('raggio_fuoco', i)
        dur = 1.7
        tv = t_(dur)
        x = sum(signal.sawtooth(2 * np.pi * f0 * d * tv + r.uniform(0, 6)) for d in (1, 1.006, 1.5, 2.008))
        x = filtro(x, 'lp', 1500 + 200 * i, 2) * (1 + 0.3 * np.sin(2 * np.pi * 47 * tv))
        arco = filtro(voce(EL + 'Huge electrical arcs', t, dur, 0), 'hp', 250, 2)
        inv = np.minimum(1, tv / 0.012) * np.exp(-np.maximum(0, tv - 0.9) / 0.3)
        y = mix(dur, (np.tanh(1.6 * norm(x)) * inv, 0), (arco * inv, -3), (transiente(r, 1200, 9000, 0.02, 0.15), -5), (sub(0.7, 160, 48, 0.07, 0.22, (1, 0.6, 0.3), 2.5), -3))
        y = riverbero(satura(y, 1.7), 0.5, 0.5, 0.12, 0.0)
        colpo(f'raggio_fuoco_{i}', y, -18, coda=0.4, rilascio=0.1, taglio=50)

    evento('sferzata')      # tentacoli e chele: 0,8 secondi di carica, poi il colpo
    for i, (t, semi) in enumerate(((0.5, 4), (3.5, 6)), 1):
        r = rng('sferzata', i)
        tende = scivola(voce(CR + 'Giant tree groans', t, 1.1, semi), 0, 5)[:n_(0.8)]
        tende = tende * np.linspace(0.15, 1, len(tende)) ** 1.4
        frusta = np.zeros(n_(0.3))
        x = rumore(0.3, r)
        for a in range(0, len(frusta), 128):
            f = 500 + 3600 * np.sin(np.pi * min(1, a / len(frusta) * 1.2)) ** 2
            s = x[a:a + 256]
            frusta[a:a + len(s)] += filtro(s, 'bp', [f * 0.7, f * 1.4], 1) * np.hanning(len(s) + 2)[1:-1]
        frusta *= np.sin(np.linspace(0, np.pi, len(frusta))) ** 1.5
        botta = cade(voce(SMORZATA, [0.0, 3.76][i - 1], 0.5, 6), 0.1)
        y = mix(1.4, (tende, -8), (frusta, -1, 0.68), (botta, -1, 0.86), (spiaccica(r, 0.35), -4, 0.86), (sub(0.4, 180, 50, 0.04, 0.1, (1, 0.6, 0.3), 2.5), -2, 0.86))
        # niente taglio della testa: il colpo deve cadere a 0,86 secondi
        y = porta_a(sfuma(telefono(filtro(satura(y, 1.5), 'hp', 50, 2)), 0.01, 0.3), -19, rilascio=0.08)
        scrivi(f'sferzata_{i}', y)


# ---------------------------------------------------------------- impatti e rocce
def impatti():
    evento('impatto_carne')
    fatti = []
    for i in range(1, 4):
        r = rng('impatto_carne', i)
        y = mix(0.17, (spiaccica(r, 0.13), 0), (sub(0.12, 230 + 25 * i, 100, 0.015, 0.025, (1, 0.4, 0.1)), -3), (transiente(r, 700, 3000, 0.003, 0.03), -8))
        fatti.append(filtro(y, 'lp', 3800, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'impatto_carne_{i}', y, -27, coda=0.05, rilascio=0.04, taglio=100)

    evento('impatto_scudo')
    for i, f in enumerate((1180.0, 1390.0, 980.0), 1):
        dur = 0.2
        tv = t_(dur)
        x = sum(a * np.sin(2 * np.pi * f * k * tv) * np.exp(-tv / d) for k, a, d in ((1, 1, 0.045), (1.52, 0.6, 0.03), (2.31, 0.35, 0.02)))
        y = mix(0.22, (x, 0), (transiente(rng('impatto_scudo', i), 2500, 9000, 0.002, 0.02), -9), (sub(0.1, 300, 150, 0.012, 0.02, (1, 0.3, 0.1)), -7))
        colpo(f'impatto_scudo_{i}', y, -27, coda=0.08, rilascio=0.04, taglio=120)

    evento('impatto_roccia')
    fatti = []
    for i, (t, semi) in enumerate(((0.2, 5), (2.6, 7), (6.6, 6)), 1):
        r = rng('impatto_roccia', i)
        y = mix(0.2, (cade(voce(ROCCIA, t, 0.16, semi), 0.03, 0.01), 0), (transiente(r, 1500, 6000, 0.003, 0.03), -7))
        fatti.append(filtro(y, 'lp', 6000, 2))
    for i, y in enumerate(uniforma(fatti), 1):
        colpo(f'impatto_roccia_{i}', y, -27, coda=0.06, rilascio=0.04, taglio=110)

    evento('roccia')
    for i, (t, semi, frana) in enumerate(((0.2, 0, 6.0), (4.5, 1, 9.0), (8.5, -1, 12.0)), 1):
        r = rng('roccia', i)
        sassi = grani(0.9, [pezzo('GOLD_TAPE_43/G43-03', frana, 3.0, 1.0, False), pezzo(ROCCIA, 6.6, 0.6)], r, 26, 0.03, 0.18, (0.03, 0.13), (-3, 4))
        y = mix(0.95, (cade(voce(ROCCIA, t, 0.6, semi), 0.12), 0), (sassi, -2, 0.02), (cade(voce(SMORZATA, 0.0, 0.5, 5), 0.09), -4), (sub(0.35, 170, 55, 0.04, 0.08, (1, 0.6, 0.3), 2.3), -3))
        colpo(f'roccia_{i}', satura(y, 1.6, 0.04), -21, coda=0.3, rilascio=0.08, taglio=50)


# ---------------------------------------------------------------- posti
def allunga(x, dur, X=0.5):
    """Ripete una registrazione corta fino a `dur` secondi, con le giunte sfumate."""
    y, k = x, n_(X)
    while len(y) < n_(dur):
        th = np.linspace(0, np.pi / 2, k)
        y = np.concatenate([y[:-k], y[-k:] * np.cos(th) + x[:k] * np.sin(th), x[k:]])
    return y[:n_(dur)]


def fondi(*strati, L=8.0, X=1.4):
    """Somma cicli già chiusi e di uguale lunghezza: ogni strato è (segnale, guadagno)."""
    fatti = [(anello(norm(allunga(x, L + X + 0.3)), L, X, 0.0), g) for x, g in strati]
    n = min(len(x) for x, _ in fatti)
    return sum(g * x[:n] / x[:n].std() for x, g in fatti)


def mono(nome, x):
    scrivi_ciclo(nome, filtro_giro(x, 60), -30)


def filtro_giro(x, f):
    """Passa-alto calcolato in tondo: il ciclo resta senza giunta."""
    n = len(x)
    return filtro(np.concatenate([x[-n_(0.5):], x]), 'hp', f, 2)[-n:]


def posti():
    evento('palude_ciclo')
    r = rng('palude')
    mare = livella(filtro(tratto('WATER/loopable', 10.5, 21.0, 0.5), 'hp', 120, 2), 2.0, 0.5)
    rane = tratto(AM + 'R01-44', 3.0, 13.5, 1.0)
    grilli = livella(tratto(AM + 'R27-36', 4.0, 14.5, 0.5), 1.0, 0.5)
    lava = tratto('GEOTHERMAL/Scifi lava bubbling', 39.6, 50.0, 0.8)
    mono('palude_ciclo', fondi((mare, 0.8), (intona(rane, -5), 0.5), (filtro(grilli, 'lp', 3500, 2), 0.45), (eq(lava, 500, 5.0, 0.8), 0.9),
                               (bolle(10.4, r, 60, 150, 700, sparse=True), 0.5)))

    evento('relitti_ciclo')
    mare = livella(filtro(tratto('WATER/loopable', 12.0, 23.0, 0.5), 'hp', 70, 2), 2.0, 0.5)
    scafi = intona(tratto(BARCA, 3.0, 11.0, 1.0), -7)
    ferro = tratto(TRAVI, 8.0, 18.4, 1.0)
    vento = livella(tratto('SSE_Library_WIND/Steady wind', 1.0, 11.5, 0.6), 1.5, 0.4)
    mono('relitti_ciclo', fondi((mare, 1.0), (eq(scafi, 400, 4.0, 0.8), 0.6), (filtro(ferro, 'lp', 1400, 2), 0.35), (vento, 0.5)))

    evento('fabbrica_ciclo')
    sala = livella(tratto('MACHINES/Generator building', 2.0, 13.0, 0.4), 1.0, 0.6)
    ronzio = livella(tratto(EL + 'Tesla coil hum', 5.0, 16.0, 0.4), 1.0, 0.6)
    n = n_(10.4)
    presse = np.zeros(n)
    maglio = mix(0.6, (cade(voce(MHIT, 0.55, 0.6, -14), 0.12), 0), (sub(0.5, 100, 45, 0.05, 0.12, (1, 0.6, 0.3), 2.5), -3))
    for q in np.arange(0.0, 10.4, 1.0):      # un colpo al secondo: il ciclo dura 8 secondi, la giunta cade su un colpo
        p = n_(q)
        m = min(len(maglio), n - p)
        presse[p:p + m] += maglio[:m] * (1.0 if int(q) % 2 == 0 else 0.55)
    mono('fabbrica_ciclo', fondi((filtro(sala, 'lp', 2600, 2), 0.8), (ronzio, 0.6), (presse, 0.55)))

    evento('pianeta_ciclo')
    vento = tratto('MAGIC/Spooky eerie ghost wind', 5.0, 16.0, 0.5)
    insetti = intona(livella(tratto(AM + 'R19-14', 0.8, 9.0, 0.6), 1.0, 0.5), -6)
    campo = livella(tratto(G32 + 'G32-15', 10.0, 21.0, 0.5), 1.0, 0.6)
    mono('pianeta_ciclo', fondi((filtro(livella(vento, 1.5, 0.4), 'lp', 2600, 2), 0.7), (filtro(insetti, 'lp', 3000, 2), 0.35), (filtro(campo, 'lp', 900, 2), 0.9)))

    evento('vuoto_ciclo')
    # nel vuoto non si sente niente: è l'abitacolo, con la radio che prende disturbi da lontano
    aria = livella(tratto('BOATS/Submarine control room', 3.0, 14.0, 0.4), 1.0, 0.7)
    radio = tratto('COMMUNICATIONS/Muffled Intersteller', 3.0, 14.0, 0.6)
    ronzio = livella(tratto(SF + 'Power drone', 4.0, 15.0, 0.4), 1.0, 0.7)
    mono('vuoto_ciclo', fondi((filtro(aria, 'lp', 1800, 2), 0.8), (filtro(radio, 'bp', [350, 2600], 2), 0.3), (ronzio, 0.7)))

    evento('lava_ciclo')
    colata = tratto('GEOTHERMAL/Volcano and lava flow', 4.0, 15.0, 0.4)
    bolle_ = tratto('GEOTHERMAL/Scifi lava bubbling', 19.1, 30.0, 0.6)
    mono('lava_ciclo', fondi((eq(livella(colata, 1.5, 0.5), 400, 4.0, 0.7), 1.0), (eq(bolle_, 450, 5.0, 0.8), 0.8)))

    evento('cimitero_ciclo')
    vento = livella(tratto('MAGIC/Spooky eerie ghost wind', 4.6, 15.5, 0.5), 1.5, 0.4)
    lamenti = intona(tratto(CR + 'Big baby monster calling out; dull', 5.0, 16.0, 1.0), -4)
    onde = livella(filtro(tratto('WATER/loopable', 11.0, 22.0, 0.5), 'hp', 90, 2), 2.0, 0.5)
    mono('cimitero_ciclo', fondi((filtro(vento, 'lp', 2600, 2), 0.8), (filtro(riverbero(lamenti, 0.9, 0.5, 0.6, 0.0, 0.3), 'lp', 1300, 2), 0.35), (onde, 0.6)))


# ---------------------------------------------------------------- piloti: Ooma (aliena) e Marsh (mezzo creatura marina)
def piloti():
    evento('arma_energia')
    for i, (f0, f1) in enumerate(((1900, 620), (1700, 560), (2100, 690), (1800, 600)), 1):
        r = rng('arma_energia', i)
        dur = 0.2
        tv = t_(dur)
        x = fm(f1 + (f0 - f1) * np.exp(-tv / 0.03), 2.0, 0.9 * np.exp(-tv / 0.04), dur) * env_exp(dur, 0.045, 0.002)
        y = mix(0.24, (x, 0), (sub(0.14, 280, 120, 0.02, 0.035, (1, 0.5, 0.2), 2.0), -2), (transiente(r, 2500, 9000, 0.002, 0.02), -11))
        y = riverbero(y, 0.35, 0.4, 0.12, 0.03)
        colpo(f'arma_energia_{i}', filtro(y, 'lp', 7000, 2), -21, coda=0.07, rilascio=0.04, taglio=80)

    evento('arma_onde')
    for i, f0 in enumerate((520, 470, 560, 500), 1):
        r = rng('arma_onde', i)
        dur = 0.22
        tv = t_(dur)
        x = np.sin(2 * np.pi * np.cumsum(f0 * (0.45 + 1.1 * np.exp(-tv / 0.05))) / SR) * env_exp(dur, 0.06, 0.004)
        schizzo = filtro(rumore(dur, r), 'bp', [1200, 5200], 2) * env_exp(dur, 0.03, 0.006)
        y = mix(0.26, (x, 0), (schizzo, -9), (bolle(0.2, r, 7, 400, 1400, 0.05), -7), (sub(0.15, 220, 85, 0.02, 0.04, (1, 0.5, 0.2)), -2))
        colpo(f'arma_onde_{i}', filtro(satura(y, 1.3), 'lp', 6500, 2), -21, coda=0.07, rilascio=0.04, taglio=70)

    evento('motore_alieno_ciclo')
    dis = livella(tratto(SF + 'Flying saucer; in & steady', 24.0, 35.0, 0.6), 1.0, 0.8)
    ron = livella(tratto(SF + 'Power drone', 5.0, 16.0, 0.5), 1.0, 0.8)
    n = min(len(dis), len(ron))
    x = 0.35 * norm(filtro(dis[:n], 'lp', 700, 2)) + norm(ron[:n])
    scrivi_ciclo('motore_alieno_ciclo', anello(norm(eq(filtro(x, 'hp', 60, 2), 350, 3.0, 0.8)), 6.8, 1.2), -27)


def tutto():
    for f in (spari, morti, sciami, passaggi, versi, attacchi_boss, impatti, posti, piloti):
        f()


if __name__ == '__main__':
    import sys
    for f in sys.argv[1:] or ['tutto']:
        globals()[f]()
