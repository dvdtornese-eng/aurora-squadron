"""Interfaccia (suoni fisici d'epoca) e raccolte (note vere in Do maggiore / La minore)."""
import numpy as np
from lib import *
import lib
from gen_ambiente import scrivi_ciclo

SW = 'SSE_Library_MECHANICAL/light switches'
CLIC = 'SSE_Library_MECHANICAL/Metal clicks'
LOCK = 'SSE_Library_MECHANICAL/Lock opens'
LATCH = 'SSE_Library_DOORS/door latch'
NAVE = 'SSE_Library_BELLS/time bells'
VETRO = 'SSE_Library_BELLS/Glass bell'


def evento(n):
    lib._evento[0] = n


def fine(nome, y, bersaglio=-22, coda=0.03, taglio=90):
    y = filtro(y, 'hp', taglio, 2)
    a = np.abs(y)
    y = y[max(0, int(np.argmax(a > 0.1 * a.max())) - n_(0.001)):]
    y = porta_a(sfuma(y, 0.0004, coda), bersaglio, rilascio=0.05)
    scrivi(nome, sfuma(y, 0, coda * 0.5))


def interruttore(t, semi=0.0, dur=0.09):
    x = intona(pezzo(SW, t, dur * 2, 1.0), semi)[:n_(dur)]
    return sfuma(norm(x), 0.0002, dur * 0.6)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def campanello(nota, dur, tau=0.25, r=None, lucido=1.0):
    """Barretta/campana intonata: fondamentale esatta più i parziali inarmonici, ognuno col suo decadimento."""
    r = r or rng('camp', nota, dur)
    t = t_(dur)
    f = midi(nota)
    y = np.zeros(len(t))
    for k, a, d in ((1.0, 1.0, 1.0), (1.0017, 0.45, 0.9), (2.0, 0.16, 0.6), (2.756, 0.26 * lucido, 0.4), (5.404, 0.13 * lucido, 0.18)):
        if f * k < 15000:
            y += a * np.sin(2 * np.pi * f * k * t + r.uniform(0, 0.5)) * np.exp(-t / (tau * d))
    y *= np.minimum(1, t / 0.001)
    bat = transiente(r, min(9000, f * 3), 12000, 0.0018, 0.015)
    y[:len(bat)] += 0.3 * bat
    return sfuma(y, 0, min(0.08, dur * 0.3))


def tromba(nota, dur, r=None, sordina=False):
    """Ottone: armoniche che si aprono con l'attacco, leggero glissando iniziale e vibrato."""
    r = r or rng('tromba', nota, dur)
    t = t_(dur)
    f = midi(nota) * (1 - 0.025 * np.exp(-t / 0.018)) * (1 + 0.005 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.15) / 0.2, 0, 1))
    fase = 2 * np.pi * np.cumsum(f) / SR
    apre = np.minimum(1, t / 0.035)
    y = np.zeros(len(t))
    for k in range(1, 15):
        if midi(nota) * k > 9000:
            break
        a = (1 / k ** 0.7) * apre ** (0.4 * k) * np.exp(-((k * midi(nota) - 1300) / 2600) ** 2)
        y += a * np.sin(k * fase + r.uniform(0, 0.3))
    env = np.minimum(1, t / 0.014) * (0.85 + 0.15 * np.exp(-t / 0.08)) * np.clip((dur - t) / 0.07, 0, 1)
    y += 0.05 * filtro(rumore(dur, r), 'bp', [900, 4000], 2)[:len(t)] * (0.3 + np.exp(-t / 0.03))
    y = y * env
    if sordina:
        y = filtro(y, 'bp', [350, 2200], 2)
    return satura(y, 1.3)


def nave(semi, dur, colpo_n=0):
    """La campana vera di bordo, spostata d'intonazione (650 Hz + `semi`)."""
    t = [4.98, 12.30, 8.28][colpo_n]
    x = intona(pezzo(NAVE, t, dur * 1.6, 0.8), semi)[:n_(dur)]
    return sfuma(norm(x), 0.0003, dur * 0.5)


MI_NAVE = 0.24   # 650 Hz -> Mi5 (659,3 Hz)


def vetro(nota, dur):
    """Campanella di vetro vera (803 Hz), intonata sulla nota voluta."""
    semi = 12 * np.log2(midi(nota) / 803.0)
    x = intona(pezzo(VETRO, 0.16, dur * 2 ** (semi / 12) + 0.1, 1.0), semi)[:n_(dur)]
    return sfuma(norm(x), 0.0003, dur * 0.5)


def interfaccia():
    evento('ui_sposta')
    for i, (t, semi, tc) in enumerate([(1.55, 3.0, 4.37), (2.28, 4.0, 6.49), (3.08, 5.0, 8.18)], 1):
        r = rng('sposta', i)
        c = sfuma(norm(intona(pezzo(CLIC, tc, 0.1, 1.0), 2 + i)[:n_(0.05)]), 0.0002, 0.03)
        y = mix(0.085, (interruttore(t, semi, 0.075), 0), (c, -12), (transiente(r, 2500, 9000, 0.0015, 0.02), -12),
                (sub(0.05, 330 + 30 * i, 190, 0.008, 0.012), -12))
        fine(f'ui_sposta_{i}', y, coda=0.03, taglio=150)

    evento('ui_conferma')
    for i, (t, tl, nota) in enumerate([(3.83, 2.45, 84), (4.44, 7.13, 79)], 1):
        clunk = sfuma(norm(pezzo(LOCK, tl, 0.14, 1.0)), 0.0002, 0.07)
        y = mix(0.55, (interruttore(t, -1.0, 0.1), 0), (clunk, -5, 0.012), (campanello(nota, 0.5, 0.13), -9, 0.035),
                (vetro(nota, 0.45), -13, 0.035), (sub(0.09, 220, 110, 0.012, 0.025), -8))
        fine(f'ui_conferma_{i}', y, coda=0.2)

    evento('ui_indietro')
    for i, (t, t2, semi) in enumerate([(2.28, 3.08, -5.0), (3.83, 1.55, -7.0)], 1):
        y = mix(0.2 + 0.02 * i, (interruttore(t, semi, 0.09), 0), (interruttore(t2, semi - 3, 0.11), -4, 0.06 + 0.012 * i),
                (sub(0.09, 190, 95, 0.012, 0.025), -7, 0.06 + 0.012 * i))
        fine(f'ui_indietro_{i}', filtro(y, 'lp', 4200, 2), coda=0.06)

    evento('ui_errore')
    a = intona(pezzo(LATCH, 0.02, 0.12, 1.0), -6)
    b = intona(pezzo(LATCH, 0.33, 0.14, 1.0), -8)
    t = t_(0.09)
    ronzio = filtro(sum(np.sin(2 * np.pi * 110 * k * t) / k for k in range(1, 12)), 'bp', [180, 1400], 2)
    ronzio = sfuma(norm(ronzio), 0.005, 0.03)
    y = mix(0.34, (sfuma(a, 0, 0.05), 0), (ronzio, -7), (sfuma(b, 0, 0.06), -1, 0.13), (ronzio, -6, 0.13))
    fine('ui_errore_1', y, coda=0.08)

    evento('ui_pausa')
    r = rng('pausa')
    leva = sfuma(norm(intona(pezzo(LOCK, 8.69, 0.3, 1.0), -4)), 0, 0.12)
    t = t_(0.35)
    giu = np.sin(2 * np.pi * np.cumsum(260 * np.exp(-t / 0.16) + 70) / SR) * np.exp(-t / 0.11)
    y = mix(0.45, (leva, 0), (interruttore(4.44, -4, 0.12), -3, 0.02), (sub(0.2, 160, 70, 0.02, 0.05), -5), (giu, -10, 0.03))
    fine('ui_pausa_1', y, coda=0.15, taglio=70)

    evento('ui_carta')
    for i, dur in enumerate([0.42, 0.55], 1):
        r = rng('carta', i)
        n = n_(dur)
        # fruscio di foglio: rumore a grani (le pieghe che schioccano) sotto un gesto in due tempi
        base = filtro(rumore(dur, r), 'bp', [900, 8500], 2)
        g = np.zeros(n)
        q = 0
        while q < n:
            L = int(r.integers(n_(0.002), n_(0.012)))
            g[q:q + L] = r.gamma(1.3, 1.0)
            q += L
        g = np.convolve(g, np.hanning(128) / 64, 'same')
        tv = np.arange(n) / SR
        gesto = np.exp(-((tv - 0.05) / 0.04) ** 2) + 0.8 * np.exp(-((tv - dur * 0.55) / (dur * 0.2)) ** 2) + 0.15
        y = base * g * gesto
        schiocchi = np.zeros(n)
        for _ in range(14):
            p = int(r.integers(n - 400))
            tr = transiente(r, 2000, 9000, 0.0012, 0.008)
            schiocchi[p:p + len(tr)] += tr * r.uniform(0.2, 1)
        corpo_ = filtro(rumore(dur, r), 'bp', [250, 900], 2) * gesto
        y = mix(dur, (y, 0), (schiocchi * gesto, -9), (corpo_, -15), (transiente(r, 1500, 7000, 0.004), -6))
        fine(f'ui_carta_{i}', y, coda=0.15, taglio=200)

    def scarica(r, dur, t_nastro):
        n = n_(dur)
        h = filtro(rumore(dur, r), 'bp', [450, 3200], 3)
        imp = np.zeros(n)
        for _ in range(int(dur * 110)):
            p = int(r.integers(n - 60))
            imp[p:p + 40] += np.exp(-np.arange(40) / 7) * r.standard_normal() * r.uniform(0.3, 1.5)
        imp = filtro(imp, 'bp', [500, 3800], 2)
        vero = filtro(pezzo('SSE_Library_COMMUNICATIONS/Shortwave', t_nastro, dur + 0.05, 0.0, False), 'bp', [400, 3400], 3)[:n]
        return h / h.std() * 0.6 + imp / (imp.std() + 1e-9) * 0.5 + vero / (vero.std() + 1e-9) * 0.7

    evento('ui_radio_apri')
    for i, (tn, fw) in enumerate([(1.3, 2100), (2.0, 1650)], 1):
        r = rng('radio_a', i)
        dur = 0.34 + 0.03 * i
        t = t_(dur)
        s = scarica(r, dur, tn) * np.minimum(1, t / 0.006) * (0.35 + 0.65 * np.exp(-t / 0.12)) * np.clip((dur - t) / 0.06, 0, 1)
        het = np.sin(2 * np.pi * np.cumsum(fw * (1 - 0.35 * t / dur)) / SR) * np.exp(-((t - 0.07) / 0.05) ** 2)
        y = mix(dur, (interruttore([1.55, 3.08][i - 1], 2.0, 0.06), 0), (s, -5, 0.004), (het, -15), (sub(0.05, 300, 150, 0.008, 0.012), -12))
        fine(f'ui_radio_apri_{i}', y, coda=0.07, taglio=250)

    evento('ui_radio_chiudi')
    for i, tn in enumerate([2.6, 4.6], 1):
        r = rng('radio_c', i)
        dur = 0.24 + 0.03 * i
        t = t_(dur - 0.07)
        s = scarica(r, len(t) / SR, tn) * np.minimum(1, t / 0.003) * np.exp(-t / (0.07 + 0.02 * i))
        y = mix(dur, (s, -2), (interruttore([2.28, 4.44][i - 1], -2.0, 0.07), 0, dur - 0.1),
                (transiente(r, 700, 3500, 0.004, 0.03), -6), (sub(0.05, 260, 130, 0.008, 0.012), -10, dur - 0.1))
        fine(f'ui_radio_chiudi_{i}', y, coda=0.03, taglio=250)


def avvia():
    """Scatto del magnete, volano d'avviamento che sale, due colpi di tosse, il radiale che prende."""
    evento('ui_avvia')
    r = rng('avvia')
    dur = 2.5
    t = t_(1.48)
    f = 90 + 560 * np.minimum(1, t / 1.15) ** 0.7
    fase = 2 * np.pi * np.cumsum(f) / SR
    volano = sum(np.sin(k * fase) / k for k in (1, 2, 3, 5, 7)) * (0.75 + 0.25 * np.sign(np.sin(fase / 9)))
    volano = filtro(volano, 'lp', 3200, 2) * np.minimum(1, t / 0.25) * np.clip((t[-1] - t) / 0.4, 0, 1)
    ingr = filtro(rumore(1.48, r), 'bp', [700, 3500], 2)[:len(t)] * (0.5 + 0.5 * np.sin(fase / 4)) ** 4 * np.minimum(1, t / 0.2) * np.clip((t[-1] - t) / 0.4, 0, 1)
    strati = [(interruttore(3.83, -2, 0.1), -3), (sfuma(norm(pezzo(CLIC, 12.69, 0.12, 1.0)), 0, 0.06), -10, 0.02),
              (volano, -11, 0.08), (ingr, -12, 0.08)]
    botto_ = pezzo('Red_Library_Guns_Machine/R30-43', 4.506, 0.09, 1.0)
    for j, (q, semi, lv) in enumerate([(1.12, -13, -7), (1.34, -14, -5), (1.50, -12, -4), (1.62, -13, -3)]):
        c = filtro(intona(botto_, semi), 'lp', 1600, 2)
        strati.append((sfuma(norm(c), 0, 0.05), lv, q))
        strati.append((sub(0.16, 120 + 8 * j, 55, 0.02, 0.04, (1, 0.6, 0.3), 2.5), lv - 3, q))
    mot = pezzo('Fighters/G04-14', 3.0, 1.2, 1.0, False)
    mot = leggi_a(mot, np.linspace(0.6, 1.08, n_(0.95)))
    mot = sfuma(norm(mot) * np.linspace(0.35, 1.0, len(mot)) ** 0.8, 0.25, 0.35)
    strati.append((mot, 0, 1.55))
    scoppi = pezzo('2_Engine/G05-05', 27.0, 1.0, 1.0, False)[:n_(0.95)]
    strati.append((sfuma(norm(scoppi), 0.3, 0.35), -7, 1.55))
    y = comprimi(satura(mix(dur, *strati), 1.5), -15, 2.5, 4, 120)
    y = porta_a(telefono(filtro(y, 'hp', 50, 2)), -22, rilascio=0.1)
    scrivi('ui_avvia_1', sfuma(y, 0.0005, 0.3))


def raccolte():
    evento('raccolta_potenziamento')
    for i, note in enumerate([(72, 76, 79, 84), (69, 72, 76, 81)], 1):
        strati = []
        for j, n in enumerate(note):
            strati.append((campanello(n, 0.6, 0.2 + 0.03 * j), -3 + j * 0.8, 0.065 * j))
        strati.append((tromba(note[0] - 12, 0.16), -10, 0.0))
        strati.append((tromba(note[2] - 12, 0.34), -9, 0.13))
        strati.append((vetro(note[3], 0.6), -12, 0.195))
        y = riverbero(mix(0.85, *strati), 0.35, 0.5, 0.10, 0.05)
        fine(f'raccolta_potenziamento_{i}', y, -20, coda=0.3)

    evento('raccolta_moneta')
    for i, n in enumerate([84, 86, 88, 91], 1):   # Do6 Re6 Mi6 Sol6
        y = mix(0.34, (campanello(n, 0.32, 0.085), 0), (vetro(n, 0.3), -9), (campanello(n - 12, 0.2, 0.05), -12),
                (interruttore(1.55, 6, 0.04), -16), (sub(0.05, midi(n - 24), midi(n - 24) * 0.9, 0.01, 0.015), -14))
        fine(f'raccolta_moneta_{i}', y, -20, coda=0.14, taglio=220)

    evento('scudo_attivo')
    r = rng('scudo')
    strati = [(campanello(n, 0.9, 0.35), -4 - j * 0.5, 0.07 * j) for j, n in enumerate((69, 72, 76, 81, 84))]
    t = t_(0.9)
    fase = 2 * np.pi * np.cumsum(midi(45) + (midi(57) - midi(45)) * np.clip(t / 0.35, 0, 1)) / SR
    ronzio = sum(np.sin(k * fase) / k for k in (1, 2, 3, 4, 6)) * np.minimum(1, t / 0.2) * np.exp(-t / 0.45) * (0.8 + 0.2 * np.sin(2 * np.pi * 17 * t))
    aria = soffio_su = filtro(rumore(0.45, r), 'bp', [1200, 6000], 2) * np.linspace(0, 1, n_(0.45)) ** 2
    strati += [(ronzio, -8), (sfuma(aria, 0, 0.1), -14), (interruttore(4.44, 0, 0.1), -5)]
    y = riverbero(mix(1.1, *strati), 0.5, 0.4, 0.14, 0.0)
    fine('scudo_attivo_1', y, -20, coda=0.4)

    evento('scudo_fine')
    strati = [(campanello(n, 0.4, 0.14, lucido=0.5), -2 - j, 0.1 * j) for j, n in enumerate((81, 76, 72, 69))]
    t = t_(0.55)
    giu = np.sin(2 * np.pi * np.cumsum(midi(57) * np.exp(-t / 0.7)) / SR) * np.exp(-t / 0.2)
    strati += [(giu, -9), (interruttore(2.28, -5, 0.09), -6, 0.38)]
    fine('scudo_fine_1', riverbero(mix(0.75, *strati), 0.35, 0.6, 0.1, 0.0), -20, coda=0.25)

    evento('potenza_fine')
    y = mix(0.6, (tromba(69, 0.17, sordina=True), 0), (tromba(64, 0.34, sordina=True), 0, 0.17),
            (campanello(76, 0.3, 0.09, lucido=0.4), -12), (interruttore(3.08, -4, 0.08), -10, 0.48))
    fine('potenza_fine_1', riverbero(y, 0.3, 0.6, 0.09, 0.02), -20, coda=0.15)

    evento('combo')
    for i, (a, b) in enumerate([(72, 76), (76, 79), (79, 83), (81, 84)], 1):
        strati = [(tromba(a - 12, 0.085), -3), (tromba(b - 12, 0.2 + 0.03 * i), -2, 0.085),
                  (campanello(a, 0.3, 0.08), -5), (campanello(b, 0.42, 0.13 + 0.02 * i), -3, 0.085)]
        if i >= 3:
            strati.append((campanello(b + 12, 0.3, 0.08), -12, 0.17))
        if i == 4:
            strati.append((vetro(88, 0.35), -11, 0.17))
        y = riverbero(mix(0.42 + 0.04 * i, *strati), 0.3, 0.5, 0.08, 0.03)
        fine(f'combo_{i}', y, -20, coda=0.14, taglio=180)

    evento('squadriglia')
    strati = []
    for q, n, d in ((0.0, 67, 0.11), (0.12, 72, 0.11), (0.24, 76, 0.11), (0.36, 79, 0.55)):
        strati.append((tromba(n, d), 0, q))
        strati.append((tromba(n - 12, d, rng('t2', n)), -7, q + 0.004))
    strati.append((tromba(72, 0.55, rng('t3')), -5, 0.365))
    strati += [(campanello(84, 0.7, 0.22), -11, 0.36), (campanello(91, 0.6, 0.18), -15, 0.40)]
    fine('squadriglia_1', riverbero(mix(1.05, *strati), 0.45, 0.5, 0.12, 0.05), -20, coda=0.3, taglio=120)

    evento('record')
    strati = []
    for q, note, d in ((0.0, (67, 64), 0.13), (0.15, (67, 64), 0.13), (0.30, (67, 64), 0.13), (0.45, (72, 67), 0.40),
                       (0.90, (76, 72), 0.18), (1.10, (79, 76), 0.95)):
        for j, n in enumerate(note):
            strati.append((tromba(n, d, rng('rec', q, n)), -j * 3, q + 0.006 * j))
        strati.append((tromba(note[0] - 12, d, rng('rec2', q)), -8, q + 0.003))
    for q in (1.10, 1.38):
        strati.append((nave(MI_NAVE - 4, 0.9, 0), -8, q))      # Do5
    for j, n in enumerate((84, 88, 91, 96)):
        strati.append((campanello(n, 0.8, 0.25), -13, 1.12 + 0.08 * j))
    for q in (0.0, 0.45, 1.10):
        strati.append((sub(0.3, midi(48), midi(36), 0.04, 0.08, (1, 0.6, 0.3), 2.0), -7, q))
    y = riverbero(mix(2.3, *strati), 0.55, 0.5, 0.13, 0.15)
    fine('record_1', y, -20, coda=0.6, taglio=60)


def quadra(nota, dur, tau, scende=0.0):
    """Voce da sala giochi: onda quadra addolcita, col tono che può scendere di `scende` semitoni."""
    t = t_(dur)
    fase = 2 * np.pi * np.cumsum(midi(nota - scende * t / dur)) / SR
    y = sum(np.sin(k * fase) / k for k in (1, 3, 5, 7, 9) if midi(nota) * k < 14000)
    return sfuma(y * np.minimum(1, t / 0.002) * np.exp(-t / tau), 0, dur * 0.25)


def personaggi():
    """La firma di chi parla alla radio: uno scatto e poche note, diverse per ognuno. E la gabbia che si apre."""
    scatto = interruttore(1.55, 2.0, 0.06)
    # Nova: sveglia, tre note che salgono
    evento('radio_nova')
    strati = [(scatto, -4)] + [(campanello(n, 0.34, 0.12), -2 + j, 0.05 + 0.065 * j) for j, n in enumerate((81, 84, 88))]
    strati += [(quadra(n, 0.07, 0.05), -13, 0.05 + 0.065 * j) for j, n in enumerate((81, 84, 88))]
    fine('radio_nova_1', riverbero(mix(0.52, *strati), 0.3, 0.5, 0.08, 0.02), coda=0.12, taglio=200)
    # Doc: calmo, due note di vibrafono che scendono
    evento('radio_doc')
    strati = [(scatto, -6), (campanello(76, 0.4, 0.2, lucido=0.3), -1, 0.05), (campanello(72, 0.38, 0.22, lucido=0.3), 0, 0.19),
              (campanello(60, 0.38, 0.2, lucido=0.2), -9, 0.19)]
    fine('radio_doc_1', riverbero(mix(0.56, *strati), 0.35, 0.6, 0.1, 0.02), coda=0.16, taglio=150)
    # Bolt: meccanico e veloce, quattro colpi storti
    evento('radio_bolt')
    strati = [(scatto, -3)] + [(quadra(n, d, 0.05, s), -2, q) for n, d, s, q in ((69, 0.06, 0, 0.04), (69, 0.05, 0, 0.115), (76, 0.07, 0, 0.17), (72, 0.17, 5, 0.255))]
    strati += [(interruttore(3.08, 5, 0.05), -5, 0.115), (interruttore(2.28, 7, 0.05), -5, 0.255)]
    fine('radio_bolt_1', filtro(mix(0.45, *strati), 'lp', 7500, 2), coda=0.08, taglio=200)
    # Octopus: un tritono basso che scivola, sotto un gorgoglio
    evento('radio_octopus')
    r = rng('octopus')
    t = t_(0.8)
    gorgo = filtro(rumore(0.8, r), 'bp', [180, 900], 2)[:len(t)] * (0.5 + 0.5 * np.sin(2 * np.pi * (9 + 7 * t) * t)) ** 3 * np.exp(-t / 0.35)
    strati = [(scatto, -8), (tromba(45, 0.3), -2, 0.04), (tromba(51, 0.5), 0, 0.2), (quadra(39, 0.62, 0.3, 3), -7, 0.16), (gorgo, -9)]
    fine('radio_octopus_1', satura(riverbero(mix(0.8, *strati), 0.5, 0.5, 0.14, 0.02), 1.6), coda=0.25, taglio=70)

    # La gabbia si apre: serratura, ferro che sbatte, e un «evviva» di trombe
    evento('prigioniero_libero')
    for i, (note, ferro) in enumerate([((67, 72, 76, 79), 'a'), ((69, 74, 78, 81), 'b')], 1):
        serratura = sfuma(norm(pezzo(LOCK, 0.4 * i, 0.22, 1.0)), 0, 0.08)
        colpo_ = sfuma(norm(intona(pezzo(CLIC, 12.69, 0.3, 1.0), -7)[:n_(0.2)]), 0, 0.12)
        strati = [(serratura, -4), (colpo_, -5, 0.09)]
        for j, n in enumerate(note):
            q = 0.13 + 0.075 * j
            lungo = 0.42 if j == 3 else 0.09
            strati += [(tromba(n, lungo), -3 + j * 0.7, q), (tromba(n - 5 if j == 3 else n - 12, lungo), -8, q), (campanello(n + 12, 0.4, 0.12), -9, q)]
        fine(f'prigioniero_libero_{i}', riverbero(mix(1.0, *strati), 0.4, 0.5, 0.1, 0.12), -20, coda=0.25)


def vita_bassa():
    """Battito lento e campana di bordo smorzata: un richiamo al secondo, discreto. Il ciclo è circolare per costruzione."""
    evento('vita_bassa_ciclo')
    dur = 8.0
    out = np.zeros(n_(dur))

    def poni(x, q, db):
        x = norm(x) * 10 ** (db / 20)
        p = n_(q)
        idx = (p + np.arange(len(x))) % len(out)
        out[idx] += x
    campana = filtro(nave(MI_NAVE - 7, 0.8, 1), 'lp', 2600, 2)   # La4
    # il battito deve sentirsi anche dall'altoparlante del telefono: armoniche e un tocco di pelle
    batte = telefono(sub(0.22, 150, 70, 0.02, 0.05, (1, 0.7, 0.5), 3.0), 0.4)
    batte = norm(batte) + 0.25 * norm(filtro(rumore(0.22, rng('battito')), 'bp', [250, 900], 2) * env_exp(0.22, 0.018))[:len(batte)]
    for k in range(8):
        poni(batte, k + 0.02, 0)
        poni(batte, k + 0.24, -5)
        if k % 2 == 0:
            poni(sfuma(campana * np.exp(-t_(0.8)[:len(campana)] / 0.3), 0.001, 0.2), k + 0.02, -1)
    scrivi_ciclo('vita_bassa_ciclo', out, -28)


def tutto():
    for f in (interfaccia, avvia, raccolte, personaggi, vita_bassa):
        f()


if __name__ == '__main__':
    tutto()
